-- 22.12.2026 (Ercan): parti kararlarında (ideoloji, tüzük, ad) son 3 günde oyuna girmiş üyelerin
-- yarısından fazlasının Evet oyu aranır; pasif üyeler sayım dışıdır. Birleşme oylaması zaten böyleydi.
-- Pasif üye oylama sürerken geri dönerse oy verebilir ve sayıma girer.

create or replace function oyun.parti_karar_aktif(p_parti bigint, p_bas timestamptz, p_t timestamptz)
returns integer language sql stable set search_path to '' as $f$
  select count(*)::int from oyun.profiller p
   where p.parti_id = p_parti and p.parti_at <= p_bas and not coalesce(p.yasakli,false)
     and p.son_gorulme > p_t - interval '3 days'
$f$;

create or replace function oyun.ideoloji_sayim(p_teklif bigint, p_t timestamptz, out aktif int, out evet int, out hayir int, out gerekli int)
language sql stable set search_path to '' as $f$
  select a, e, h, a/2+1 from (
    select count(*) filter (where v.oy is not null or p.son_gorulme > p_t - interval '3 days')::int a,
           count(*) filter (where v.oy)::int e, count(*) filter (where not v.oy)::int h
      from oyun.ideoloji_secmen v join oyun.ideoloji_teklif o on o.id = v.teklif_id
      join oyun.profiller p on p.id = v.user_id and p.parti_id = o.parti_id and not coalesce(p.yasakli,false)
     where v.teklif_id = p_teklif) s
$f$;

create or replace function oyun.ideoloji_karar(p_teklif bigint, t timestamptz)
returns text language plpgsql set search_path to '' as $f$
declare o oyun.ideoloji_teklif; s record; karar text; v_ad text; v_kapali boolean;
begin
  select * into o from oyun.ideoloji_teklif where id = p_teklif for update;
  if o.id is null or o.durum <> 'acik' then return o.durum; end if;
  select * into s from oyun.ideoloji_sayim(o.id, t);
  select ad, kapali into v_ad, v_kapali from oyun.partiler where id = o.parti_id;
  if coalesce(v_kapali, true) then karar := 'red';
  elsif s.evet * 2 > s.aktif then karar := 'kabul';
  elsif (s.aktif > 0 and s.hayir * 2 >= s.aktif) or t >= o.bit then karar := 'red';
  else return 'acik'; end if;
  update oyun.ideoloji_teklif set durum = karar where id = o.id;
  if karar = 'kabul' then
    insert into oyun.parti_kimlik(parti_id, ideolojiler, guncelleme) values (o.parti_id, o.ideolojiler, t)
    on conflict (parti_id) do update set ideolojiler = excluded.ideolojiler, guncelleme = t;
    perform oyun.olay('parti', format('%s, aktif üyelerinin çoğunluk oyuyla yeni ideolojilerini kabul etti.', v_ad), null, o.parti_id, t);
  end if;
  if not coalesce(v_kapali, true) then
    insert into oyun.bildirimler(user_id, zaman, metin)
    select p.id, t, format('Parti ideolojisi oylaması sonuçlandı: %s (%s Evet, %s Hayır; aktif üye %s, kabul için gereken %s Evet).',
             case when karar = 'kabul' then 'KABUL' else 'RET' end, s.evet, s.hayir, s.aktif, s.gerekli)
      from oyun.profiller p where p.parti_id = o.parti_id and not coalesce(p.yasakli,false);
  end if;
  return karar;
end $f$;

create or replace function oyun.ideoloji_tick(t timestamptz)
returns void language plpgsql set search_path to '' as $f$
declare r record;
begin
  for r in select id from oyun.ideoloji_teklif where durum = 'acik' order by id limit 200 loop
    begin perform oyun.ideoloji_karar(r.id, t);
    exception when others then raise warning 'ideoloji_tick %: %', r.id, sqlerrm; end;
  end loop;
end $f$;

revoke all on function oyun.parti_karar_aktif(bigint,timestamptz,timestamptz), oyun.ideoloji_sayim(bigint,timestamptz),
  oyun.ideoloji_karar(bigint,timestamptz), oyun.ideoloji_tick(timestamptz) from public;

-- Kural değişmeden önce süresi dolmuş, "açık" görünüp kalmış eski teklifler (ekranda zaten Reddedildi yazıyordu)
update oyun.ideoloji_teklif set durum = 'red' where durum = 'acik' and bit <= now() and bas < timestamptz '2026-12-20 00:00+03';

create or replace function public.ideoloji_oyla(p_teklif bigint, p_evet boolean)
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller:=oyun.profilim(); o oyun.ideoloji_teklif; s record; d text; t timestamptz:=oyun.simdi();
begin
 select * into o from oyun.ideoloji_teklif where id=p_teklif for update;
 if o.id is null or o.durum<>'acik' or o.bit<=t then raise exception 'Bu oylama kapanmış.'; end if;
 if p.parti_id is distinct from o.parti_id then raise exception 'Yalnızca parti üyesi oy kullanabilir.'; end if;
 if p_evet is null then raise exception 'Geçerli bir EVET veya HAYIR oyu seçmelisin.'; end if;
 update oyun.ideoloji_secmen set oy=p_evet,zaman=t where teklif_id=o.id and user_id=p.id and oy is null;
 if not found then raise exception 'Bu oylamada oy hakkın yok veya oyunu zaten kullandın.'; end if;
 d := oyun.ideoloji_karar(o.id,t);
 select * into s from oyun.ideoloji_sayim(o.id,t);
 return jsonb_build_object('evet',s.evet,'hayir',s.hayir,'gerekli',s.gerekli,'aktif',s.aktif,'durum',d);
end $f$;

create or replace function public.ideoloji_durum(p_parti bigint)
returns jsonb language sql stable security definer set search_path to '' as $f$
 select jsonb_build_object(
 'ideolojiler',coalesce((select ideolojiler from oyun.parti_kimlik where parti_id=p_parti),'{}'::text[]),
 'teklif',(select jsonb_build_object('id',o.id,'ideolojiler',o.ideolojiler,'bit',o.bit,
   'gerekli',s.gerekli,'aktif',s.aktif,'evet',s.evet,'hayir',s.hayir,
   'benim_oyum',(select v.oy from oyun.ideoloji_secmen v where v.teklif_id=o.id and v.user_id=auth.uid()),
   'oy_hakkim',exists(select 1 from oyun.ideoloji_secmen v where v.teklif_id=o.id and v.user_id=auth.uid()),
   'durum',case when o.durum='acik' and o.bit<=oyun.simdi() then 'red' else o.durum end)
  from (select * from oyun.ideoloji_teklif where parti_id=p_parti order by id desc limit 1) o
  cross join lateral oyun.ideoloji_sayim(o.id, least(oyun.simdi(), o.bit)) s))
$f$;

-- Tüzük oylaması
create or replace function oyun.parti_tuzuk_tick(t timestamptz)
returns void language plpgsql set search_path to '' as $f$
declare x oyun.parti_tuzuk_teklifleri; e int; h int; k int; a int; kabul boolean;
begin
  /* kimlik_oylama */
  perform oyun.parti_kimlik_tick(t);
  for x in
    select * from oyun.parti_tuzuk_teklifleri tt
    where tt.durum = 'oylama' and tt.bit <= t
      and not exists (select 1 from oyun.parti_kimlik_degisim kd where kd.teklif_id = tt.id)
    order by tt.id
    for update
  loop
    select count(*) filter(where o.oy='evet'), count(*) filter(where o.oy='hayir'), count(*)
      into e, h, k
    from oyun.parti_tuzuk_oylari o join oyun.profiller pr on pr.id = o.user_id
    where o.teklif_id = x.id and pr.parti_id = x.parti_id and pr.parti_at <= x.bas and not coalesce(pr.yasakli,false);
    a := greatest(oyun.parti_karar_aktif(x.parti_id, x.bas, t), k);
    kabul := e * 2 > a;
    update oyun.parti_tuzuk_teklifleri
       set durum = case when kabul then 'kabul' else 'ret' end, evet = e, hayir = h, katilim = k, sonuc_at = t
     where id = x.id;
    if kabul then
      update oyun.partiler set tuzuk = x.metin, tuzuk_at = t where id = x.parti_id;
    end if;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select id, t, format('Parti tüzük oylaması sonuçlandı: %s — %s Evet, %s Hayır (aktif üye %s, kabul için gereken %s Evet).',
      case when kabul then 'KABUL' else 'RET' end, e, h, a, a/2+1)
    from oyun.profiller where parti_id = x.parti_id;
    perform oyun.olay('parti', format('%s tüzük oylaması sonuçlandı: %s (%s Evet / %s Hayır).',
        (select kisa from oyun.partiler where id = x.parti_id), case when kabul then 'kabul' else 'ret' end, e, h), null, x.parti_id, t);
  end loop;
end $f$;

-- Ad oylaması: süren oylama eski kuralıyla biter, yeni açılanlar aktif çoğunlukla
alter table oyun.parti_kimlik_degisim add column if not exists aktif_kural boolean not null default false;

do $yama$
declare d text; r record; i int;
begin
  for r in select * from (values
    ('oyun.parti_karar_tick()', array[
      E'begin\n  for r in', E'begin\n  perform oyun.ideoloji_tick(t);\n  for r in']),
    ('public.parti_tuzuk(bigint)', array[
      $a$(select count(*) from oyun.profiller pr where pr.parti_id=x.parti_id and pr.parti_at<=x.bas and not pr.yasakli)$a$,
      $a$oyun.parti_karar_aktif(x.parti_id,x.bas,t),
        'gerekli',oyun.parti_karar_aktif(x.parti_id,x.bas,t)/2+1$a$]),
    ('oyun.parti_kimlik_json(oyun.parti_kimlik_degisim)', array[
      $a$'uye_sayisi', k.uye_sayisi,$a$, $a$'aktif_kural', k.aktif_kural, 'uye_sayisi', k.uye_sayisi,$a$]),
    ('public.parti_kimlik_durum(bigint)', array[
      $a$'kural', jsonb_build_object($a$, $a$'kural', jsonb_build_object('aktif_cogunluk', true, $a$]),
    ('public.parti_kimlik_teklif(text,text,text,text)', array[
      $a$select count(*) into v_uye from oyun.profiller where parti_id = pa.id and parti_at <= t and not yasakli;$a$,
      $a$v_uye := oyun.parti_karar_aktif(pa.id, t, t);$a$,
      $a$v_yeter := greatest(least(3, v_uye), ceil(v_uye * 0.15)::int);$a$, $a$v_yeter := v_uye/2 + 1;$a$,
      $a$En az %s üye (oy hakkı olanların %%15''i) oy kullanmalı; Evet oyları Hayır oylarından fazla olursa değişiklik yürürlüğe girer. Oy hakkı olan %s üyenin yarısından fazlası Evet derse oylama erken kabul edilir.$a$,
      $a$Son 3 günde oyuna girmiş üyelerin yarısından fazlası Evet demeli (bugün en az %s Evet; aktif üye %s). Çoğunluk sağlanınca değişiklik hemen yürürlüğe girer. Oyuna girmeyen üyeler sayılmaz.$a$,
      'gerekce, bas, bit, uye_sayisi, yeter)', 'gerekce, bas, bit, uye_sayisi, yeter, aktif_kural)',
      'v_uye, v_yeter)' || E'\n  returning id into v_id', 'v_uye, v_yeter, true)' || E'\n  returning id into v_id',
      'en az %s üyenin katılımı gerekiyor.', 'kabul için aktif üyelerden en az %s Evet gerekiyor.']),
    ('oyun.parti_kimlik_tick(timestamptz)', array[
      'v_durum := null; v_not := null;',
      $a$v_durum := null; v_not := null;
      if k.aktif_kural then
        k.uye_sayisi := greatest(oyun.parti_karar_aktif(k.parti_id, k.bas, t), c); k.yeter := k.uye_sayisi/2 + 1;
      end if;$a$,
      'if c < k.yeter then v_durum',
      $a$if k.aktif_kural and e * 2 > k.uye_sayisi then v_durum := 'kabul';
        elsif k.aktif_kural and e <= h then v_durum := 'ret';
        elsif k.aktif_kural then v_durum := 'yetersiz';
          v_not := format('Aktif üye çoğunluğu sağlanamadı: %s Evet çıktı, en az %s gerekiyordu.', e, k.yeter);
        elsif c < k.yeter then v_durum$a$,
      'set evet = e, hayir = h, katilim = c where id = k.id',
      'set evet = e, hayir = h, katilim = c, uye_sayisi = k.uye_sayisi, yeter = k.yeter where id = k.id',
      'katilim = c, sonuc_at = t, sonuc_not = v_not', 'katilim = c, uye_sayisi = k.uye_sayisi, yeter = k.yeter, sonuc_at = t, sonuc_not = v_not'])
  ) v(fn, c) loop
    d := pg_get_functiondef(r.fn::regprocedure);
    if d ~ '(parti_karar_aktif|ideoloji_tick|aktif_kural|aktif_cogunluk)' then continue; end if;
    for i in 1..array_length(r.c,1)/2 loop
      if strpos(d, r.c[2*i-1]) = 0 then raise exception 'parti_aktif_cogunluk: % içinde % bulunamadı', r.fn, r.c[2*i-1]; end if;
      d := replace(d, r.c[2*i-1], r.c[2*i]);
    end loop;
    execute d;
  end loop;
end $yama$;
