-- =====================================================================
--  11.12.2026 · BANKA GENEL MÜDÜRLÜĞÜ: TÜM MÜŞTERİLER + OTOMATİK İCRA
--  Banka sahibinin bildirimi:
--   1) "Müşteriler (200)" asla 200'ü geçmiyor; bankanın ~500 müşterisi var ama göstermiyor.
--      Sebep: banka_genel_mudurluk müşteri listesini en yeni 200 hesapla kesiyordu; arama da
--      yalnız bu 200 içinde yapıldığı için eski müşteriler hiç bulunamıyordu.
--      Çözüm: liste 5.000'e çıkarıldı (pratikte tüm müşteriler) + gerçek toplam 'musteri_sayisi'.
--   2) "Her gün 20-30 kişiye icra talebi göndermek yorucu, otomatiğe alınsın."
--      Çözüm: banka ayarına 'icra_otomatik' (varsayılan AÇIK). Açık bankalarda taksiti vadesinden
--      24 saat geçmiş, henüz icra dosyası olmayan aktif krediler için sistem 15 dakikada bir
--      icra dosyasını banka adına kendisi açar (haciz türü: hepsi). Elle icra (12 saat) aynen durur.
--      Kapatmak için banka_yonetim_ayar_kaydet(..., p_icra := false) — uygulamada "Otomatik onay"
--      kutusundaki "İcra" düğmesi.
--  Tekrar çalıştırılabilir. Eski uygulama aynı çağrılarla çalışmaya devam eder.
-- =====================================================================

alter table oyun.banka_yonetim_ayar add column if not exists icra_otomatik boolean not null default true;

-- 1) Genel Müdürlük çıktısı: 200 sınırı → 5000, toplam sayı, otomatik icra durumu
do $$
declare d text := pg_get_functiondef('public.banka_genel_mudurluk(bigint)'::regprocedure);
begin
  if position('musteri_sayisi' in d) = 0 then
    d := replace(d, 'order by h.acilis desc limit 200) q), ''[]''::jsonb),',
      'order by h.acilis desc limit 5000) q), ''[]''::jsonb),
    ''musteri_sayisi'', (select count(*) from oyun.oyb_hesap h2 where h2.banka_id = p_banka and h2.kapanis is null and h2.user_id <> u),');
    d := replace(d, '''kredi'', coalesce(ay.kredi_otomatik, false))',
      '''kredi'', coalesce(ay.kredi_otomatik, false), ''icra'', coalesce(ay.icra_otomatik, true))');
    if position('musteri_sayisi' in d) = 0 or position('''icra'', coalesce(ay.icra_otomatik' in d) = 0 then
      raise exception 'banka_genel_mudurluk beklenen biçimde değil; güncelleme durduruldu';
    end if;
    execute d;
  end if;
end $$;

-- 2) Ayar kaydı: yeni isteğe bağlı p_icra (boş = değiştirme). Eski 7 parametreli çağrılar aynen çalışır.
drop function if exists public.banka_yonetim_ayar_kaydet(bigint, boolean, boolean, boolean, integer, numeric, numeric);
create or replace function public.banka_yonetim_ayar_kaydet(p_banka bigint, p_pos boolean, p_kart boolean, p_kredi boolean,
  p_min_not integer default 850, p_kart_max numeric default 500000, p_kredi_max numeric default 500000, p_icra boolean default null)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid:=auth.uid(); b oyun.sirketler; cid bigint; lid bigint;
begin
 if u is null then raise exception 'Giriş gerekli'; end if;
 select * into b from oyun.sirketler where id=p_banka and sektor='banka' and aktif;
 if b.id is null or not (coalesce(b.yonetici=u,false) or exists(select 1 from oyun.sirket_ortaklari x where x.sirket_id=b.id and x.user_id=u and x.pay>=50)) then
 raise exception 'Bu bankanın yönetim yetkisi sende değil'; end if;
 if p_pos is null or p_kart is null or p_kredi is null then
 raise exception 'POS, kredi kartı ve kredi için manuel veya otomatik karar seçiniz.'; end if;
 if p_min_not is null or p_min_not not between 650 and 1900 then
 raise exception 'Asgari kredi notu 650 ile 1.900 arasında olmalı. Girdiğiniz: %',coalesce(p_min_not::text,'boş'); end if;
 if p_kart_max is null or p_kart_max not between 1000 and 50000000 then
 raise exception 'Otomatik azami kart limiti 1.000–50.000.000 TL arasında olmalı. Girdiğiniz: %',coalesce(p_kart_max::text,'boş'); end if;
 if p_kredi_max is null or p_kredi_max not between 1000 and 50000000 then
 raise exception 'Otomatik azami kredi 1.000–50.000.000 TL arasında olmalı. Girdiğiniz: %',coalesce(p_kredi_max::text,'boş'); end if;
 insert into oyun.banka_yonetim_ayar(banka_id,kart_otomatik,kredi_otomatik,asgari_not,kart_azami,kredi_azami,icra_otomatik)
 values(p_banka,p_kart,p_kredi,p_min_not,p_kart_max,p_kredi_max,coalesce(p_icra,true))
 on conflict(banka_id) do update set kart_otomatik=excluded.kart_otomatik,
 kredi_otomatik=excluded.kredi_otomatik,asgari_not=excluded.asgari_not,
 kart_azami=excluded.kart_azami,kredi_azami=excluded.kredi_azami,
 icra_otomatik=coalesce(p_icra, oyun.banka_yonetim_ayar.icra_otomatik),guncelleme=now();
 perform public.pos_banka_otomatik(p_banka,p_pos);
 if p_kart then
  for cid in select id from oyun.kart_basvurular
   where banka_id=p_banka and durum='bekliyor' and izin ? 'kredi_notu' order by id loop
    begin
     perform oyun.banka_otokart_isle(cid);
    exception when others then null;
    end;
  end loop;
 end if;
 if p_kredi then
  for lid in select id from oyun.oyb_kredi
   where banka_id=p_banka and durum='basvuru' order by id loop
    begin
     perform oyun.banka_otokredi_isle(lid);
    exception when others then null;
    end;
  end loop;
 end if;
 return jsonb_build_object('ok',true);
end $function$;
revoke all on function public.banka_yonetim_ayar_kaydet(bigint, boolean, boolean, boolean, integer, numeric, numeric, boolean) from public, anon;
grant execute on function public.banka_yonetim_ayar_kaydet(bigint, boolean, boolean, boolean, integer, numeric, numeric, boolean) to authenticated, service_role;

-- 3) Otomatik icra işleyicisi (15 dakikada bir; tek seferde en çok 300 dosya)
create or replace function oyun.banka_oto_icra_tick()
returns integer language plpgsql security definer set search_path to '' as $function$
declare t timestamptz := oyun.simdi(); r record; x bigint; n integer := 0; bv uuid;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.banka_oto_icra_tick')) then return 0; end if;
  for r in
    select k.id, k.banka_id, k.borclu
      from oyun.oyb_kredi k
      join oyun.sirketler s on s.id = k.banka_id and s.sektor = 'banka' and s.aktif
      left join oyun.banka_yonetim_ayar ay on ay.banka_id = k.banka_id
     where k.durum = 'aktif' and k.kalan > 0
       and coalesce(ay.icra_otomatik, true)
       and exists (select 1 from oyun.oyb_kredi_taksit tk where tk.kredi_id = k.id and tk.odenen < tk.tutar
                     and tk.vade + interval '24 hours' <= t)
       and not exists (select 1 from oyun.oyb_icra i where i.kredi_id = k.id)
     order by k.id
     limit 300
     for update of k skip locked
  loop
    -- dosyayı banka adına açan: yönetici (yoksa en büyük ≥%50 ortak); borçlunun kendisi olamaz
    select coalesce(
             (select s.yonetici from oyun.sirketler s where s.id = r.banka_id and s.yonetici is not null and s.yonetici <> r.borclu),
             (select o.user_id from oyun.sirket_ortaklari o where o.sirket_id = r.banka_id and o.pay >= 50 and o.user_id <> r.borclu
               order by o.pay desc limit 1))
      into bv;
    continue when bv is null;
    insert into oyun.oyb_icra(kredi_id, banka_id, borclu, basvuran, tur, gerekce, acilis, savunma_son)
    values (r.id, r.banka_id, r.borclu, bv, 'karma',
            'Otomatik icra: kredi taksiti vadesinde ödenmedi ve 24 saatlik ek ödeme süresi de doldu.', t, t + interval '24 hours')
    returning id into x;
    perform oyun.bildir(r.borclu, 'Adliyede kredi icra dosyasi #' || x || ' acildi. Savunma icin 24 saatin var.', t);
    n := n + 1;
  end loop;
  return n;
end $function$;
revoke all on function oyun.banka_oto_icra_tick() from public, anon, authenticated;

select cron.unschedule('banka-oto-icra') where exists (select 1 from cron.job where jobname = 'banka-oto-icra');
select cron.schedule('banka-oto-icra', '7-59/15 * * * *', 'select oyun.banka_oto_icra_tick()');
