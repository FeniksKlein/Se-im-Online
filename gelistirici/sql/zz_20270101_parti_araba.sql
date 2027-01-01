-- 01.01.2027 · PARTİ ARABALARI (Ercan 21.27: "partiler bütçeleri varsa araba alabilsin … paraları yettiği kadar … istedikleri kişilere tahsis edebilsin sonra da geri alabilsin")
-- KALICI KURALLAR
--  1) Genel başkan ya da mali yetkili genel başkan yardımcısı parti kasasıyla bayiden sıfır araba alır. Toplam sayı sınırı yok, kasa yettiği kadar. Kendi bayisinden alamaz. Kayıt parti kasa defterinde (tur 'arac'); MASAK ve günlük mali sınır tetikleyicileri aynen işler.
--  2) crs_arac.sahip_parti = arabanın partisi, user_id = arabanın tahsis edildiği üye (boştaysa null). Bir üyeye aynı anda bir parti arabası. Garajdaki 3 araba sınırına sayılmaz. Üye satamaz, ilana koyamaz.
--  3) Geri almak serbesttir. Partiden ayrılanın arabası 10 dakika içinde partiye döner (oto_tick). Plaka hep üyede kalır.
--  4) Haftalık %1 vergi ve bakımı parti kasası öder; para yoksa araba borçlu kalır ve makama gelmez, kasa yetince kendiliğinden ödenir.
--  5) Parti birleşince arabalar yeni partiye geçer; parti kapanırsa arabalar silinir.
-- otomotiv'den SONRA çalışır, iki kez çalıştırmak güvenlidir.
set local lock_timeout = '4s';
alter table oyun.crs_arac add column if not exists sahip_parti bigint references oyun.partiler(id) on delete cascade;
alter table oyun.crs_arac add column if not exists tahsis_zaman timestamptz;
create index if not exists crs_arac_parti on oyun.crs_arac(sahip_parti) where sahip_parti is not null;
select oyun_yonetim.yama('oyun.oto_json(oyun.crs_arac)', $a$'sirket', (select s.ad$a$, $b$'parti', (select q.kisa from oyun.partiler q where q.id = x.sahip_parti), 'sirket', (select s.ad$b$);
select oyun_yonetim.yama('oyun.plk_araclar(uuid)', $a$x.model is not null and x.kira_bitis is null,$a$, $b$x.model is not null and x.kira_bitis is null and x.sahip_parti is null,$b$);
select oyun_yonetim.yama('oyun.plk_gider_tick()', $a$x.user_id is not null and x.kira_bitis is null$a$, $b$x.user_id is not null and x.sahip_parti is null and x.kira_bitis is null$b$);
select oyun_yonetim.yama('oyun.plk_galeri_al(oyun.profiller,text,integer,integer,numeric,bigint)', $a$where user_id = p.id and (kira_bitis$a$, $b$where user_id = p.id and sahip_parti is null and (kira_bitis$b$);
select oyun_yonetim.yama('oyun.oto_alici(bigint,uuid)', $a$where user_id = u and (kira_bitis$a$, $b$where user_id = u and sahip_parti is null and (kira_bitis$b$);
select oyun_yonetim.yama('public.oto_kirala(bigint,integer,numeric)', $a$where user_id = p.id and (kira_bitis$a$, $b$where user_id = p.id and sahip_parti is null and (kira_bitis$b$);
select oyun_yonetim.yama('public.carsi_arac_sat(bigint)', $a$if x.kira_bitis is not null or x.sahip_sirket$a$, $b$if x.sahip_parti is not null then raise exception 'Bu araba partinin, satamazsın.'; end if; if x.kira_bitis is not null or x.sahip_sirket$b$);
select oyun_yonetim.yama('oyun.oto_ilan_engel(bigint,uuid)', $a$then 'Bu araba satılamaz.' when$a$, $b$then 'Bu araba satılamaz.' when x.sahip_parti is not null then 'Bu araba partinin, satamazsın.' when$b$);
select oyun_yonetim.yama('public.ilan_varliklarim()', $a$x.kira_bitis is null and x.sahip_sirket is null$a$, $b$x.kira_bitis is null and x.sahip_sirket is null and x.sahip_parti is null$b$);
select oyun_yonetim.yama('oyun.parti_birlesme_uygula(bigint,bigint,timestamptz)', $a$  update oyun.partiler set kasa=kasa+para where id=h.id;$a$, $b$  update oyun.partiler set kasa=kasa+para where id=h.id; update oyun.crs_arac set sahip_parti=h.id where sahip_parti=k.id;$b$);
select oyun_yonetim.yama('public.carsi_garajim()', $a$'filo', coalesce($a$, $b$'parti', (select jsonb_build_object('id', q.id, 'ad', q.ad, 'kisa', q.kisa, 'yetki', coalesce(oyun.parti_gorevli(p.id, array['mali']) = q.id, false), 'adet', (select count(*) from oyun.crs_arac x where x.sahip_parti = q.id)) from oyun.partiler q where q.id = p.parti_id and not q.kapali), 'filo', coalesce($b$);

create or replace function oyun.oto_partim(u uuid, p_yetki boolean) returns oyun.partiler language plpgsql stable set search_path = '' as $f$
declare q oyun.partiler;
begin
  select x.* into q from oyun.partiler x join oyun.profiller p on p.parti_id = x.id where p.id = u and not x.kapali; if q.id is null then raise exception 'Bir partiye üye değilsin.'; end if;
  if p_yetki and oyun.parti_gorevli(u, array['mali']) is distinct from q.id then raise exception 'Parti arabalarını genel başkan ya da mali yetkisi olan genel başkan yardımcısı yönetir.'; end if; return q;
end $f$;
create or replace function public.oto_parti() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); q oyun.partiler := oyun.oto_partim(p.id, false); a oyun.plk_ayar;
begin
  select * into a from oyun.plk_ayar where id;
  return jsonb_build_object('id', q.id, 'ad', q.ad, 'kisa', q.kisa, 'kasa', floor(q.kasa), 'yetki', coalesce(oyun.parti_gorevli(p.id, array['mali']) = q.id, false), 'gider', a.gider_oran,
    'arac', coalesce((select jsonb_agg(oyun.oto_json(x) || jsonb_build_object('borc', x.borc, 'kisi', case when x.user_id is not null then oyun.crs_kisi(x.user_id) end, 'tahsis', x.tahsis_zaman, 'hizli', oyun.oto_geri(x) - round(oyun.oto_geri(x) * a.noter_oran)) order by x.user_id is null desc, x.id) from oyun.crs_arac x where x.sahip_parti = q.id and x.model is not null), '[]'));
end $f$;
create or replace function public.oto_parti_uyeler(p_ara text) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); q oyun.partiler := oyun.oto_partim(p.id, true); v text := oyun.arama_katla(left(btrim(coalesce(p_ara, '')), 40));
begin
  return coalesce((select jsonb_agg(jsonb_build_object('kad', z.kad, 'ad', z.ad_soyad, 'araba', z.ar) order by z.son_gorulme desc nulls last) from (select u.kad, u.ad_soyad, u.son_gorulme, exists (select 1 from oyun.crs_arac x where x.user_id = u.id and x.sahip_parti = q.id) ar from oyun.profiller u
    where u.parti_id = q.id and not coalesce(u.yasakli, false) and (v = '' or position(v in oyun.arama_katla(u.kad)) > 0 or position(v in oyun.arama_katla(coalesce(u.ad_soyad, ''))) > 0) order by u.son_gorulme desc nulls last limit 25) z), '[]');
end $f$;
create or replace function public.oto_parti_al(p_model text, p_renk int, p_adet int, p_fiyat numeric, p_bayi bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); q oyun.partiler := oyun.oto_partim(p.id, true); m oyun.plk_model; b oyun.sirketler; x oyun.npc_stok; k int; net numeric := 0; h uuid; sip int; top numeric;
begin
  if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba satışı şu an kapalı.'; end if;
  select * into m from oyun.plk_model where kod = p_model and satilik; if m.kod is null then raise exception 'Bu araba satılmıyor.'; end if; if p_renk is null or p_renk not between 0 and (case m.kod when 'makam' then 0 else 2 end) then raise exception 'Bir renk seç.'; end if; if p_adet is null or p_adet not between 1 and 10 then raise exception 'Bir seferde 1 ile 10 araba alabilirsin.'; end if;
  if p_bayi is null or oyun.crs_yasak(p_bayi, p.id) or coalesce(oyun.crs_yasak(p_bayi, q.gb), false) then raise exception 'Bu bayiden araba alamazsın. Senin ya da genel başkanın ortağı olmadığı bir bayi seç.'; end if;
  perform pg_advisory_xact_lock(98763, hashtext(p_bayi::text)); select * into b from oyun.sirketler where id = p_bayi and aktif and sektor = 'oto_galeri' for update; if b.id is null then raise exception 'Bu bayi kapanmış. Başka bir bayi seç.'; end if;
  select * into q from oyun.partiler where id = q.id for update; select * into x from oyun.npc_stok where sirket_id = b.id and urun = m.urun for update; if x.sirket_id is null or x.adet < p_adet or x.satis_fiyati <= 0 then raise exception 'Bu bayide % adet % yok.', p_adet, m.ad; end if;
  if p_fiyat is distinct from x.satis_fiyati then raise exception 'Fiyat değişti: % ₺. Yeniden bak.', oyun.tl(x.satis_fiyati); end if; top := x.satis_fiyati * p_adet; if q.kasa < top then raise exception 'Parti kasasında % ₺ var, toplam % ₺.', oyun.tl(floor(q.kasa)), oyun.tl(top); end if;
  update oyun.partiler set kasa = kasa - top where id = q.id; insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (q.id, t, -top, format('Parti arabası: %s %s (%s)', p_adet, m.ad, b.ad), 'arac');
  update oyun.npc_stok set adet = adet - p_adet, son_guncelleme = t where sirket_id = b.id and urun = m.urun;
  for k in 1..p_adet loop
    net := net + oyun.plk_gelir(b, m.urun, x.satis_fiyati, x.alis_ortalama, 0, format('Araba satışı: %s, %s', m.ad, q.ad), t);
    insert into oyun.crs_arac(user_id, sirket_id, sahip_parti, tip, fiyat, zaman, ilk_zaman, model, renk, vergi_son) values (null, b.id, q.id, m.tip, x.satis_fiyati, t, t, m.kod, p_renk, t);
  end loop;
  sip := oyun.plk_oto_siparis(b.id, m.kod, t); h := oyun.sirket_karar_sahibi(b.id); if h is not null then perform oyun.bildir(h, format('%s, %s bayinden %s adet %s aldı. Bayiye net %s ₺ kaldı, stokta %s var.', q.ad, b.ad, p_adet, m.ad, oyun.tl(net), x.adet - p_adet + sip), t); end if;
  delete from oyun.genel_onbellek where anahtar = 'crs_vitrin'; return jsonb_build_object('adet', p_adet);
end $f$;
-- p_kad null: geri al. Başkasındaki araba doğrudan yeni üyeye de verilebilir
create or replace function public.oto_parti_tahsis(p_arac bigint, p_kad text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); q oyun.partiler := oyun.oto_partim(p.id, true); x oyun.crs_arac; h oyun.profiller; ad text;
begin
  perform pg_advisory_xact_lock(hashtext('oto_parti'), hashtext(q.id::text)); select * into x from oyun.crs_arac where id = p_arac and sahip_parti = q.id for update; if x.id is null then raise exception 'Bu araba partinin değil.'; end if; select m.ad into ad from oyun.plk_model m where m.kod = x.model;
  if p_kad is not null then
    h := oyun.profil_bul(p_kad); if h.id is null or h.parti_id is distinct from q.id then raise exception 'Araba yalnız partinin üyelerine verilir.'; end if; if h.id = x.user_id then raise exception 'Bu araba zaten onda.'; end if;
    if exists (select 1 from oyun.crs_arac c where c.sahip_parti = q.id and c.user_id = h.id) then raise exception 'Bu üyede zaten bir parti arabası var. Önce onu geri al.'; end if;
  elsif x.user_id is null then raise exception 'Bu araba zaten boşta.'; end if;
  update oyun.plk_plaka set arac_id = null where arac_id = x.id; update oyun.crs_arac set user_id = h.id, tahsis_zaman = case when h.id is not null then t end where id = x.id;
  if x.user_id is not null then perform oyun.bildir(x.user_id, format('%s, sana verdiği %s arabasını geri aldı. Plakan sende duruyor.', q.ad, ad), t); end if;
  if h.id is not null then perform oyun.plk_oto(h.id, null, x.id); perform oyun.bildir(h.id, format('%s sana %s tahsis etti. Araban Ekonomi › Otomotiv › Garajım''da; vergisini ve bakımını parti öder.', q.ad, ad), t); end if;
  return jsonb_build_object('tamam', true);
end $f$;
create or replace function public.oto_parti_sat(p_arac bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); q oyun.partiler := oyun.oto_partim(p.id, true); x oyun.crs_arac; a oyun.plk_ayar; b numeric; nt numeric; od numeric; ad text;
begin
  select * into x from oyun.crs_arac where id = p_arac and sahip_parti = q.id for update; if x.id is null then raise exception 'Bu araba partinin değil.'; end if; if x.user_id is not null then raise exception 'Önce arabayı üyeden geri al.'; end if;
  select * into a from oyun.plk_ayar where id; select m.ad into ad from oyun.plk_model m where m.kod = x.model; b := oyun.oto_geri(x); nt := round(b * a.noter_oran); od := greatest(0, b - nt - x.borc); delete from oyun.crs_arac where id = x.id;
  update oyun.partiler set kasa = kasa + od where id = q.id; insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (q.id, t, od, format('Parti arabası satıldı: %s', ad), 'arac');
  perform oyun.hazine_kaydet('dolayli_vergi', (nt + least(x.borc, b - nt)) / oyun.pazar_tl_milyar(), 'Araç noter harcı'); return jsonb_build_object('tutar', od);
end $f$;

-- oto_tick'in içinden çağrılır
create or replace function oyun.oto_parti_tick() returns int language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); r record; n int := 0; a oyun.plk_ayar; g numeric;
begin
  for r in select x.id, x.user_id, m.ad from oyun.crs_arac x join oyun.plk_model m on m.kod = x.model join oyun.profiller u on u.id = x.user_id where x.sahip_parti is not null and u.parti_id is distinct from x.sahip_parti limit 500 loop
    update oyun.plk_plaka set arac_id = null where arac_id = r.id; update oyun.crs_arac set user_id = null, tahsis_zaman = null where id = r.id; perform oyun.bildir(r.user_id, format('Partiden ayrıldığın için %s partiye geri döndü. Plakan sende duruyor.', r.ad), t); n := n + 1;
  end loop;
  delete from oyun.crs_arac x where x.sahip_parti is not null and exists (select 1 from oyun.partiler q where q.id = x.sahip_parti and q.kapali);
  select * into a from oyun.plk_ayar where id;
  update oyun.crs_arac x set borc = least(x.borc + round(x.fiyat * a.gider_oran), round(x.fiyat * a.gider_oran) * a.borc_hafta), vergi_son = t where x.sahip_parti is not null and coalesce(x.vergi_son, x.zaman) <= t - interval '7 days';
  for r in select x.sahip_parti id, sum(x.borc) borc, count(*) c from oyun.crs_arac x where x.sahip_parti is not null and x.borc > 0 group by 1 loop
    begin
      update oyun.partiler set kasa = kasa - r.borc where id = r.id and kasa >= r.borc; if not found then continue; end if;
      update oyun.crs_arac set borc = 0 where sahip_parti = r.id and borc > 0; insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (r.id, t, -r.borc, format('Parti arabalarının vergi ve bakımı (%s araba)', r.c), 'arac');
      perform oyun.hazine_kaydet('dolayli_vergi', r.borc / oyun.pazar_tl_milyar(), 'Araç vergi ve bakım');
    exception when others then raise warning 'oto_parti %: %', r.id, sqlerrm; end;
  end loop;
  return n;
end $f$;
select oyun_yonetim.yama('oyun.oto_tick()', $a$  delete from oyun.crs_arac x where x.user_id is null and not exists$a$, $b$  n := n + oyun.oto_parti_tick();
  delete from oyun.crs_arac x where x.user_id is null and x.sahip_parti is null and not exists$b$);
do $g$ declare f regprocedure; begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('oto_parti','oto_parti_uyeler','oto_parti_al','oto_parti_tahsis','oto_parti_sat') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'oto\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
notify pgrst, 'reload schema';
