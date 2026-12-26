-- 26.12.2026 · İki banka hatası (oyuncu bildirimi, Ercan iletti)
-- 1) Kart iptali: kart_iptal kartı 'iptal' yapıyordu ama durum listesinde 'iptal' yoktu, ayrıca limiti 0 yapmak
--    limit_tl > 0 kuralına takılıyordu. Hiçbir kart iptal edilemiyordu. Liste genişledi; limit artık değişmez.
-- 2) Devlet bankası kredisi ara ödemesi: ödenen kısmın işlememiş faizi silinmiyordu (şirket kredisinde 24.12'de düzelmişti).
--    Artık ara ödeme (>= 1.000 TL) kredinin o oranda erken kapatılmasıdır. Tamamını kapatma bedeli tam ödenen kadar azalır.
--    Vade değişmez, günlük taksit aynı oranda düşer. Gecikmiş taksit önce ve indirimsiz kapanır.
alter table oyun.kredi_kartlari drop constraint if exists kredi_kartlari_durum_check;
alter table oyun.kredi_kartlari add constraint kredi_kartlari_durum_check
  check (durum = any (array['aktif','donduruldu','nakit_kapali','kapali','takip','iptal']));

do $yama$
declare y jsonb; f text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    jsonb_build_array('kart_iptal', $a$SET durum='iptal',limit_tl=0 WHERE$a$, $a$SET durum='iptal' WHERE$a$),
    jsonb_build_array('kart_panel', $a$left join oyun.sirketler s on s.id=k.banka_id where k.user_id=u;$a$,
                                    $a$left join oyun.sirketler s on s.id=k.banka_id where k.user_id=u and k.durum<>'iptal';$a$)))
  loop
    select pg_get_functiondef(p.oid) into strict f from pg_proc p
      where p.pronamespace = 'public'::regnamespace and p.proname = y->>0;
    if position(y->>1 in f) > 0 then execute replace(f, y->>1, y->>2);
    elsif position(y->>2 in f) = 0 then raise exception 'Yama yeri bulunamadı: %', y->>0;
    end if;
  end loop;
end $yama$;

create or replace function public.kredi_ode(p_miktar numeric default null::numeric)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare
  p oyun.profiller := oyun.profilim();
  t timestamptz := oyun.simdi();
  k oyun.krediler;
  c oyun.cuzdan;
  v oyun.banka_musteri;
  m numeric; mevcut numeric; c_odeme numeric; v_odeme numeric;
  kapama boolean := p_miktar is null;
  aciklama text;
  /* KREDI_ARA_20261226 */
  tam numeric; gec_od numeric; ara numeric; n_borc numeric; n_kapama numeric; hedef numeric;
  q numeric; kalan_y numeric; taksit_y numeric; toplam_y numeric; faiz_y numeric; n numeric; indirim numeric := 0;
begin
  if p_miktar is not null and (p_miktar < 0.01 or p_miktar <> round(p_miktar, 2)) then
    raise exception 'En az 0,01 TL gir; kuruş için en fazla iki ondalık kullan.';
  end if;

  select * into k from oyun.krediler
   where user_id = p.id and durum in ('aktif','takip') for update;
  if k.id is null then raise exception 'Ödenecek kredin yok.'; end if;

  tam := round(oyun.erken_kapama(k), 2);
  m := case when kapama then tam else least(p_miktar, round(k.kalan, 2)) end;
  if m is null or m < 0.01 then raise exception 'Ödeme tutarı en az 0,01 TL olmalı.'; end if;
  if m >= tam then kapama := true; m := tam; end if;

  c := oyun.cuzdanim(p.id);
  v := oyun.vadesiz_isle(p.id, t);
  mevcut := greatest(0, coalesce(c.para, 0)) + greatest(0, coalesce(v.vadesiz, 0));
  if mevcut < m then
    raise exception 'Bu ödeme için % TL gerekiyor; cüzdanında ve vadesiz hesabında toplam % TL var.',
      trim(to_char(m, 'FM999999999999990D00')), trim(to_char(mevcut, 'FM999999999999990D00'));
  end if;

  aciklama := case when kapama then 'Kredi erken kapama' else 'Kredi ara ödemesi' end;
  c_odeme := least(m, greatest(0, coalesce(c.para, 0)));
  if c_odeme > 0 then
    update oyun.cuzdan set para = para - c_odeme where user_id = p.id and para >= c_odeme;
    if not found then raise exception 'Cüzdan bakiyesi yetersiz.'; end if;
    insert into oyun.hesap_hareket(user_id, zaman, tutar, vergi, tur, aciklama)
      values(p.id, t, -c_odeme, 0, 'kredi', aciklama);
  end if;

  v_odeme := round(m - c_odeme, 2);
  if v_odeme > 0 then
    update oyun.banka_musteri set vadesiz = vadesiz - v_odeme where user_id = p.id and vadesiz >= v_odeme;
    if not found then raise exception 'Vadesiz hesap bakiyesi yetersiz.'; end if;
    insert into oyun.banka_hareket(user_id, zaman, hesap, tutar, aciklama)
      values(p.id, t, 'vadesiz', -v_odeme, 'Kredi borcuna mahsup edildi');
  end if;

  if not kapama then
    gec_od := least(m, k.gecikmis);
    ara := m - gec_od;
    n_borc := k.kalan - k.gecikmis;
    n_kapama := tam - k.gecikmis;
    if ara >= 1000 and n_borc > n_kapama and n_kapama > ara and k.toplam > k.anapara then
      q := ara / n_kapama;
      hedef := n_kapama - ara;                       -- ödemeden sonra "tamamını kapat" bedeli tam bu olur
      kalan_y := greatest(ceil(hedef), round(n_borc * (1 - q)));
      taksit_y := greatest(1, ceil(k.taksit * (1 - q)));
      toplam_y := greatest(kalan_y, round(k.toplam * (1 - q)));
      n := floor(kalan_y / taksit_y);
      if n < 1 then kalan_y := ceil(hedef); faiz_y := 0;
      else faiz_y := round((kalan_y - hedef) * k.gun / n, 2); end if;
      if toplam_y - faiz_y > 0 then
        indirim := round(n_borc - ara - kalan_y, 2);
      end if;
    end if;
    if indirim > 0 then
      update oyun.krediler set kalan = kalan_y, gecikmis = 0, gecikme_gun = 0,
             taksit = taksit_y, toplam = toplam_y, anapara = toplam_y - faiz_y
       where id = k.id;
    else
      indirim := 0;
      update oyun.krediler
         set kalan = greatest(0, round(kalan - m, 2)),
             gecikmis = greatest(0, round(gecikmis - m, 2)),
             gecikme_gun = case when gecikmis - m <= 0 then 0 else gecikme_gun end
       where id = k.id;
    end if;
  end if;

  -- Kuruşlar kaybolmasın diye kayıt doğrudan yazılır (banka_kayit tam liraya yuvarlar).
  insert into oyun.banka_hareket(user_id, zaman, hesap, tutar, aciklama)
    values(p.id, t, 'kredi', -m, case when kapama then 'Erken kapama'
      when indirim > 0 then format('Ara ödeme · %s ₺ faiz silindi, günlük taksit %s ₺', oyun.tl(indirim), oyun.tl(taksit_y))
      else 'Ara ödeme' end);

  if kapama then perform oyun.kredi_kapat(k, t); end if;
  return public.banka();
end $function$;
