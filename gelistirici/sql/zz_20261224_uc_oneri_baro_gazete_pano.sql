-- 24.12.2026 — destekten gelen üç öneri (Ercan: "Hepsini yap"). Baro resen soruşturma (#3532),
-- gazete sahibinin yazıyı geri çekmesi (#3529), aday olan pano işletmecisine tek pano (#3526).

-- ============ 1) BARO: BAŞKAN KENDİLİĞİNDEN (RESEN) SORUŞTURMA AÇAR ============
alter table oyun.baro_disiplin add column if not exists resen boolean not null default false;
alter table oyun.baro_disiplin add column if not exists kanit text;
alter table oyun.baro_disiplin add column if not exists savunma_son timestamptz;
alter table oyun.baro_disiplin add column if not exists savunma text;
alter table oyun.baro_disiplin add column if not exists savunma_at timestamptz;

create or replace function public.baro_sorusturma_ac(p_avukat uuid, p_metin text, p_kanit text)
returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); sid bigint; m text := btrim(coalesce(p_metin, '')); k text := btrim(coalesce(p_kanit, '')); son timestamptz := now() + interval '24 hours';
begin
  if oyun.baro_baskan() is distinct from p.id or not oyun.baro_uyesi(p.id) then raise exception 'Kendiliğinden soruşturmayı yalnız baro başkanı açabilir.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('baro_sorusturma'));
  if p_avukat is null or p_avukat = p.id then raise exception 'Kendin hakkında soruşturma açamazsın.'; end if;
  if not oyun.baro_uyesi(p_avukat) then raise exception 'Bu kişi baro levhasına kayıtlı değil.'; end if;
  if char_length(m) not between 30 and 4000 then raise exception 'Soruşturma konusu 30-4000 karakter olmalı.'; end if;
  if char_length(k) not between 20 and 2000 then raise exception 'Kanıt 20-2000 karakter olmalı: ne, nerede, ne zaman yazıldı ya da yapıldı?'; end if;
  if oyun.kufurlu(m) or oyun.kufurlu(k) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
  if exists (select 1 from oyun.baro_disiplin where avukat_id = p_avukat and resen and durum = 'bekliyor') then raise exception 'Bu avukat hakkında süren bir soruşturma zaten var.'; end if;
  if exists (select 1 from oyun.baro_disiplin where avukat_id = p_avukat and sikayetci = p.id and durum = 'bekliyor') then raise exception 'Bu avukat hakkında bekleyen bir şikâyetin var; önce o sonuçlanmalı.'; end if;
  if (select count(*) from oyun.baro_disiplin where resen and zaman > now() - interval '24 hours') >= 3 then raise exception 'Baro 24 saatte en çok 3 kendiliğinden soruşturma açabilir.'; end if;
  insert into oyun.baro_disiplin(avukat_id, sikayetci, dava_id, metin, resen, kanit, savunma_son)
  values (p_avukat, p.id, null, m, true, k, son) returning id into sid;
  perform oyun.bildir(p_avukat, format('Türkiye Barosu hakkında kendiliğinden disiplin soruşturması açtı. Konuyu ve kanıtı görmek, savunma vermek için: Adliye › Türkiye Barosu › Disiplin. Son savunma: %s.',
    to_char(son at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')), oyun.simdi());
  return jsonb_build_object('tamam', true, 'id', sid, 'savunma_son', son);
end $f$;

create or replace function public.baro_savunma_ver(p_id bigint, p_metin text)
returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); x oyun.baro_disiplin; m text := btrim(coalesce(p_metin, ''));
begin
  select * into x from oyun.baro_disiplin where id = p_id for update;
  if x.id is null or not x.resen or x.avukat_id <> p.id then raise exception 'Savunma verebileceğin bir soruşturma bulunamadı.'; end if;
  if x.durum <> 'bekliyor' then raise exception 'Bu soruşturma karara bağlandı.'; end if;
  if x.savunma is not null then raise exception 'Savunmanı zaten verdin.'; end if;
  if char_length(m) not between 20 and 3000 then raise exception 'Savunma 20-3000 karakter olmalı.'; end if;
  if oyun.kufurlu(m) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
  update oyun.baro_disiplin set savunma = m, savunma_at = now() where id = x.id;
  if oyun.baro_baskan() is not null then
    perform oyun.bildir(oyun.baro_baskan(), format('Av. %s disiplin soruşturmasında savunmasını verdi. Karar için: Adliye › Türkiye Barosu › Disiplin.', p.kad), oyun.simdi());
  end if;
  return jsonb_build_object('tamam', true);
end $f$;

select oyun.yama_tek('public.baro_sikayet_karar(bigint,text,text)'::regprocedure, 'baro_resen_20261224',
  array[
    $a$ if char_length(trim(coalesce(p_gerekce,''))) not between 20 and 3000$a$,
    $a$ perform oyun.bildir(x.sikayetci,format('Av. %s hakkındaki şikâyetin sonuçlandı: %s.',oyun.kad(x.avukat_id),ad),oyun.simdi());$a$
  ], array[
    $b$ /* baro_resen_20261224 */
 if x.resen and x.savunma is null and x.savunma_son > now() then raise exception 'Avukatın savunma süresi % tarihine kadar sürüyor. Savunma verilince ya da süre dolunca karar verebilirsin.',to_char(x.savunma_son at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI'); end if;
 if x.resen and p_ceza='isten_yasak_7' then raise exception 'Baronun kendiliğinden açtığı soruşturmada en ağır ceza 3 gün işten yasaklamadır.'; end if;
 if char_length(trim(coalesce(p_gerekce,''))) not between 20 and 3000$b$,
    $b$ if not x.resen then perform oyun.bildir(x.sikayetci,format('Av. %s hakkındaki şikâyetin sonuçlandı: %s.',oyun.kad(x.avukat_id),ad),oyun.simdi()); end if;$b$
  ], array[1, 1]);

select oyun.yama_tek('oyun.baro_durum_asil()'::regprocedure, 'baro_resen_20261224',
  array[
    $a$      'karar_verebilirim',x.durum='bekliyor' and ($a$
  ], array[
    $b$      'resen',x.resen, /* baro_resen_20261224 */
      'savunma_son',x.savunma_son,
      'kanit',case when bas is not distinct from p.id or coalesce(p.yonetici,false) or x.avukat_id=p.id then x.kanit end,
      'savunma',case when bas is not distinct from p.id or coalesce(p.yonetici,false) or x.avukat_id=p.id then x.savunma end,
      'savunma_verebilirim',x.resen and x.durum='bekliyor' and x.avukat_id=p.id and x.savunma is null,
      'savunma_bekleniyor',x.resen and x.durum='bekliyor' and x.savunma is null and x.savunma_son>now(),
      'karar_verebilirim',x.durum='bekliyor' and not (x.resen and x.savunma is null and x.savunma_son>now()) and ($b$
  ], array[1]);

-- ============ 2) GAZETE: SAHİBİ YAZIYI GERİ ÇEKER ============
create or replace function public.gazete_yazi_geri_cek(p_yayin bigint)
returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); y oyun.gazete_yayinlari; g oyun.oyuncu_gazeteleri;
begin
  select * into y from oyun.gazete_yayinlari where id = p_yayin for update;
  select * into g from oyun.oyuncu_gazeteleri where id = y.gazete_id and aktif;
  if y.id is null or g.id is null then raise exception 'Yazı bulunamadı.'; end if;
  if g.sahip is distinct from p.id then raise exception 'Yazıyı yalnız gazetenin sahibi geri çekebilir.'; end if;
  if oyun.mmd_kaldirildi('gazete_yazi', y.id) then raise exception 'Bu yazı zaten yayından kaldırılmış.'; end if;
  -- Eski metin moderatör arşivinde kalır (şikâyet ve dava incelemesi için).
  insert into oyun.mod_icerik_arsiv(tur, kayit_id, kurum_tur, kurum_id, baslik, sahip, veri, kaldiran, gerekce, zaman)
  values ('gazete_yazi', y.id, 'gazete', g.id, y.baslik, y.yazar, jsonb_build_object('baslik', y.baslik, 'metin', y.metin), p.id, 'Gazete sahibi yazıyı kendisi geri çekti.', t);
  perform set_config('oyun.mkd_sistem', '1', true);
  update oyun.gazete_yayinlari set baslik = 'Yayından kaldırıldı', metin = 'Bu yazı gazetenin sahibi tarafından yayından kaldırıldı.' where id = y.id;
  update oyun.yayinlar set gizli = true where gonderen = y.yazar and tur = 'sistem' and zaman = y.zaman and unvan like 'Oyuncu gazetesi%' and not coalesce(gizli, false);
  perform set_config('oyun.mkd_sistem', '', true);
  if y.yazar <> p.id then
    perform oyun.bildir(y.yazar, format('%s gazetesinin sahibi "%s" başlıklı yazını yayından kaldırdı.', g.ad, left(y.baslik, 80)), t);
  end if;
  return public.gazete_detay(g.id);
end $f$;

select oyun.yama_tek('public.gazete_detay(bigint)'::regprocedure, '''kaldirildi''',
  array[$a$          'yazar', oyun.kad(y.yazar),$a$],
  array[$b$          'kaldirildi', oyun.mmd_kaldirildi('gazete_yazi', y.id),
          'yazar', oyun.kad(y.yazar),$b$], array[1]);

-- ============ 3) PANO: ADAY OLAN İŞLETMECİYE KENDİ İLİNDE TEK PANO ============
alter table oyun.pano_yayin add column if not exists aday_hakki boolean not null default false;

create or replace function oyun.pano_aday_mi(u uuid, p_il smallint)
returns boolean language sql stable security definer set search_path = '' as $f$
  select p_il is not null and exists (
    select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
     where a.user_id = u and coalesce(a.il_id, s.hedef_il_id) = p_il
       and s.tur in ('mv', 'mv_on', 'mv_ara', 'bel', 'bel_on') and s.durum = 'bekliyor' and s.oy_bit > now())
$f$;
revoke all on function oyun.pano_aday_mi(uuid, smallint) from public, anon, authenticated;

select oyun.yama_tek('public.pano_kirala_v2(bigint,text,integer,integer,text,numeric,integer)'::regprocedure, 'v_aday boolean',
  array[
    $a$sonraki timestamptz; ilad text;$a$,
    $a$      raise exception 'Kendi işlettiğin ya da ortağı olduğun şirketin işlettiği panoyu kiralayamazsın. (Pano kirası, kendi paranı bir hesaptan diğerine taşımak için kullanılamaz.)';$a$,
    $a$    gunluk := least((isl.fiyatlar ->> (s - 1))::numeric, oyun.pano_fiyat_tavan(p_kapsam, il));$a$,
    $a$    v_vergi := round(toplam * a.reklam_vergisi);$a$,
    $a$kapsam, il_id, slot, bas, bit, gun, gunluk, tutar, isletme_id, vergi)$a$,
    $a$p_gun, gunluk, toplam, isl.id, v_vergi)$a$,
    $a$  if isl.id is not null then
    perform oyun.pano_odeme($a$
  ], array[
    $b$sonraki timestamptz; ilad text; v_aday boolean := false;$b$,
    $b$      if p_kapsam = 'il' and odeme = 'oyuncu' and f.sahip_tur = 'oyuncu' and oyun.pano_aday_mi(p.id, il) then
        if exists (select 1 from oyun.pano_yayin y where y.odeyen = p.id and y.il_id = il and y.kapsam = 'il' and y.aday_hakki and y.durum = 'aktif' and y.bit > now()) then
          raise exception 'Aday olarak kendi işlettiğin panolarda aynı anda tek afişin olabilir. Süresi dolunca yenisini verebilirsin.';
        end if;
        v_aday := true;
      else
        raise exception 'Kendi işlettiğin ya da ortağı olduğun şirketin işlettiği panoyu kiralayamazsın. (Pano kirası, kendi paranı bir hesaptan diğerine taşımak için kullanılamaz.) İstisna: o ilde milletvekili ya da belediye başkanı adayıysan, kendi adına hazırladığın afişle cüzdanından ödeyerek tek pano kiralayabilirsin.';
      end if;$b$,
    $b$    gunluk := case when v_aday then (oyun.pano_fiyat(p_kapsam, il) ->> 'devlet_gunluk')::numeric
                   else least((isl.fiyatlar ->> (s - 1))::numeric, oyun.pano_fiyat_tavan(p_kapsam, il)) end;$b$,
    $b$    v_vergi := case when v_aday then 0 else round(toplam * a.reklam_vergisi) end;$b$,
    $b$kapsam, il_id, slot, bas, bit, gun, gunluk, tutar, isletme_id, vergi, aday_hakki, devir_isletme)$b$,
    $b$p_gun, gunluk, toplam, case when not v_aday then isl.id end, v_vergi, v_aday, case when v_aday then isl.id end)$b$,
    $b$  if isl.id is not null and not v_aday then
    perform oyun.pano_odeme($b$
  ], array[1, 1, 1, 1, 1, 1, 1]);

select oyun.yama_tek('public.pano_teklif_v2(text,integer,integer,integer)'::regprocedure, 'v_ilgili boolean',
  array[
    $a$sonraki timestamptz; azami int;$a$,
    $a$    gunluk := (isl.fiyatlar ->> (s - 1))::numeric; ind := 0;$a$,
    $a$  if bas > now() + make_interval(days => a.sira_gun) and neden is null$a$,
    $a$    'gelir_yeri', case when isl.id is not null then$a$,
    $a$    'yasak_uyari', a.secim_gunu_yasak);$a$
  ], array[
    $b$sonraki timestamptz; azami int; v_ilgili boolean := false; v_aday boolean := false;$b$,
    $b$    v_ilgili := oyun.pano_ilgili_taraf(isl, p.id, 'oyuncu', 'oyuncu', null);
    v_aday := v_ilgili and p_kapsam = 'il' and oyun.pano_aday_mi(p.id, il);
    gunluk := case when v_aday then (f ->> 'devlet_gunluk')::numeric else (isl.fiyatlar ->> (s - 1))::numeric end; ind := 0;$b$,
    $b$  if v_ilgili and not v_aday then
    neden := 'Bu panoları sen ya da ortağı olduğun şirket işletiyor; kendi panonu kiralayamazsın. Bu ilde milletvekili ya da belediye başkanı adayı olursan tek pano kiralayabilirsin.';
  elsif v_aday and exists (select 1 from oyun.pano_yayin y where y.odeyen = p.id and y.il_id = il and y.kapsam = 'il' and y.aday_hakki and y.durum = 'aktif' and y.bit > now()) then
    neden := 'Aday hakkınla verdiğin afiş hâlâ panoda. Süresi dolunca yenisini verebilirsin.';
  end if;
  if bas > now() + make_interval(days => a.sira_gun) and neden is null$b$,
    $b$    'aday_hakki', v_aday,
    'gelir_yeri', case when v_aday then (select i.ad from oyun.iller i where i.id = il) || ' Belediyesi (aday hakkı, resmî tarife)' when isl.id is not null then$b$,
    $b$    'ilgili', v_ilgili, 'yasak_uyari', a.secim_gunu_yasak);$b$
  ], array[1, 1, 1, 1, 1]);

-- ============ İZİNLER ============
revoke all on function public.baro_sorusturma_ac(uuid, text, text) from public, anon;
revoke all on function public.baro_savunma_ver(bigint, text) from public, anon;
revoke all on function public.gazete_yazi_geri_cek(bigint) from public, anon;
grant execute on function public.baro_sorusturma_ac(uuid, text, text), public.baro_savunma_ver(bigint, text), public.gazete_yazi_geri_cek(bigint) to authenticated, service_role;
