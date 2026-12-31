-- 31.12.2026 · CUMHURBAŞKANLIĞI MAKAM ODALARI + CUMHURBAŞKANI BAŞDANIŞMANI
-- Ercan: "Cumhurbaşkanı ve cb yardımcıları için yeni makam odaları oluştur, cb ninki çok şaşalı olsun. Bir de cb başdanışmanı diye makam oluştur: görevi cb nin randevuları,
--   görüşmeleri; teklif geldiğinde kabul et / reddet olsun; başka görevi olmasın veya görevden istifa etme hakkı olsun. Cumhurbaşkanına ve atayacağı kişiye makam anlatılsın."
-- • Makam türü 'cb_basdanisman'. Tek kişilik; yalnız görevdeki Cumhurbaşkanı teklif eder, oyuncu 48 saatte kabul/ret verir. Cumhurbaşkanı değişince (yeniden seçilme hariç) biter.
-- • Tek görev: kabulde devlet ve parti görevleri (açık onayla) bırakılır; sonradan başka görev alan başdanışmanlıktan düşer. Genel başkan, Yüksek Mahkeme üyesi, Merkez Bankası ve
--   Baro başkanı önce o görevden ayrılır. Dernek/sendika başkanlığı ve şirket sahipliği engel değildir.
-- • Yetki yalnız randevu: Cumhurbaşkanına (sıfat 'cb') gelen talepleri kabul/ret/başka saat; Cumhurbaşkanı adına görüşme isteme; kesinleşmiş görüşmeyi gerekçeyle iptal.
--   Kurallar tek yerde kalsın diye var olan gorusme_* işlevleri Cumhurbaşkanı adına çağrılır (oyun.basd_adina); her işlem deftere yazılır ve Cumhurbaşkanına bildirilir.
-- • Cumhurbaşkanı görüşme günlerini/saatlerini ve talimatını belirler; başdanışman bu saatlerin dışına çıkamaz.
-- Aç/kapa: Canlı Oyun Yönetimi › "Cumhurbaşkanlığı makam odaları ve Başdanışman" (kapalıyken hiçbir ekran görünmez). Bağımlı: gorusme (22.12), cb_sozcusu (03.12), oneri_paketi_1 (oyun_yonetim.yama). Listenin SONUNDA.
set local lock_timeout = '4s';

/* ================= tablolar ================= */
alter table oyun.makamlar drop constraint if exists makamlar_tur_check;
alter table oyun.makamlar add constraint makamlar_tur_check check (tur in ('mv','bel','cb','bakan','tbmm','bskv','grup_bskv','cb_yardimcisi','hukumet_sozcu','cb_sozcu','elci','cb_basdanisman'));
create unique index if not exists makamlar_cb_basdanisman_tek on oyun.makamlar ((tur)) where tur = 'cb_basdanisman' and bit is null;
create table if not exists oyun.basd_teklif(id bigint generated always as identity primary key, teklif_eden uuid not null references oyun.profiller(id) on delete cascade, aday uuid not null references oyun.profiller(id) on delete cascade,
  zaman timestamptz not null, durum text not null default 'bekliyor' check (durum in ('bekliyor', 'kabul', 'ret', 'iptal')), yanit_at timestamptz);
create index if not exists basd_teklif_aday on oyun.basd_teklif(aday) where durum = 'bekliyor';
create table if not exists oyun.basd_ayar(cb uuid primary key references oyun.profiller(id) on delete cascade, gunler smallint[] not null default '{1,2,3,4,5,6,7}', bas smallint not null default 0 check (bas between 0 and 1435),
  bit smallint not null default 1440 check (bit between 5 and 1440), talimat text, zaman timestamptz not null);
create table if not exists oyun.basd_defter(id bigint generated always as identity primary key, danisman uuid not null references oyun.profiller(id) on delete cascade, cb uuid not null references oyun.profiller(id) on delete cascade,
  islem text not null, gorusme_id bigint, metin text not null, zaman timestamptz not null);
create index if not exists basd_defter_cb on oyun.basd_defter(cb, id desc);
create table if not exists oyun.basd_tanitim(user_id uuid primary key references oyun.profiller(id) on delete cascade, zaman timestamptz not null);
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('kulliye', 'Cumhurbaşkanlığı makam odaları ve Başdanışman', false,
  'Cumhurbaşkanı, yardımcıları ve başdanışmanın makam odaları ile başdanışmanlık görevi. Kapatılınca ekranlar görünmez; atama, randevu ve kayıtlar silinmez.') on conflict (kod) do nothing;

/* ================= yardımcılar ================= */
create or replace function oyun.basd_cb() returns uuid language sql stable set search_path = '' as $f$ select user_id from oyun.makamlar where tur = 'cb' and bit is null order by bas desc limit 1 $f$;
create or replace function oyun.basd_kim() returns uuid language sql stable set search_path = '' as $f$ select user_id from oyun.makamlar where tur = 'cb_basdanisman' and bit is null limit 1 $f$;
create or replace function oyun.basd_acik() returns void language plpgsql stable set search_path = '' as $f$
begin if not oyun.uzaktan_modul_acik('kulliye') then raise exception 'Cumhurbaşkanlığı makam odaları şu an kapalı.'; end if; end $f$;
create or replace function oyun.basd_cb_denetle(p oyun.profiller) returns void language plpgsql stable set search_path = '' as $f$
begin perform oyun.basd_acik(); if p.id is null or oyun.basd_cb() is distinct from p.id then raise exception 'Bu işlemi yalnız Cumhurbaşkanı yapabilir.'; end if; end $f$;
/* başdanışman mı? Cumhurbaşkanının kimliğini döndürür */
create or replace function oyun.basd_denetle(p oyun.profiller) returns uuid language plpgsql stable set search_path = '' as $f$
declare c uuid := oyun.basd_cb();
begin
  perform oyun.basd_acik();
  if p.id is null or oyun.basd_kim() is distinct from p.id then raise exception 'Bu işlemi yalnız Cumhurbaşkanı Başdanışmanı yapabilir.'; end if;
  if c is null then raise exception 'Cumhurbaşkanlığı makamı şu an boş; randevu işlemi yapılamaz.'; end if;
  return c;
end $f$;

/* Başka görevler. oto=true: kabul ederken bırakılır · oto=false: önce o görevden ayrılması gerekir */
create or replace function oyun.basd_gorevler(u uuid) returns table(kod text, ad text, oto boolean) language sql stable set search_path = '' as $f$
  select 'makam:' || m.id, case m.tur when 'mv' then (select i.ad from oyun.iller i where i.id = m.il_id) || ' milletvekilliği' when 'bel' then (select i.ad from oyun.iller i where i.id = m.il_id) || ' belediye başkanlığı'
      when 'bakan' then coalesce((select b.ad from oyun.bakanliklar b where b.kod = m.bakanlik), 'bakanlık') when 'cb' then 'Cumhurbaşkanlığı' when 'cb_yardimcisi' then 'Cumhurbaşkanı Yardımcılığı' when 'tbmm' then 'TBMM Başkanlığı'
      when 'bskv' then 'TBMM Başkanvekilliği' when 'grup_bskv' then 'grup başkanvekilliği' when 'hukumet_sozcu' then 'Hükümet Sözcülüğü' when 'cb_sozcu' then 'Cumhurbaşkanlığı Sözcülüğü' when 'elci' then 'büyükelçilik' else m.tur end, m.tur <> 'cb'
    from oyun.makamlar m where m.user_id = u and m.bit is null and m.tur <> 'cb_basdanisman'
  union all select 'vali', coalesce((select i.ad from oyun.iller i where i.id = a.il_id) || ' valiliği', 'valilik'), true from oyun.icisleri_atama a where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
  union all select 'yrd:' || y.id, oyun.makam_yrd_ad(y.tur, y.bakanlik, y.il_id) || ' görevi', true from oyun.makam_yardimci y where y.user_id = u and y.bitis is null
  union all select 'oda:' || o.il_id, 'ticaret odası başkanlığı', true from oyun.oda o where o.baskan = u
  union all select 'gby', pa.kisa || ' genel başkan yardımcılığı', true from oyun.parti_gby g join oyun.partiler pa on pa.id = g.parti_id and not pa.kapali where g.user_id = u
  union all select 'psoz', pa.kisa || ' parti sözcülüğü', true from oyun.parti_sozcu s join oyun.partiler pa on pa.id = s.parti_id and not pa.kapali where s.user_id = u
  union all select 'ilb', pa.kisa || ' il başkanlığı', true from oyun.il_baskanlik b join oyun.partiler pa on pa.id = b.parti_id and not pa.kapali where b.user_id = u and b.aktif
  union all select 'kol:' || k.parti_id || ':' || k.tur, pa.kisa || ' ' || oyun.kol_ad(k.tur) || ' başkanlığı', true from oyun.parti_kol k join oyun.partiler pa on pa.id = k.parti_id and not pa.kapali where k.baskan = u
  union all select 'gb', pa.kisa || ' genel başkanlığı', false from oyun.partiler pa where pa.gb = u and not pa.kapali
  union all select 'ym', 'Yüksek Mahkeme üyeliği', false from oyun.mahkeme_uye y where y.user_id = u
  union all select 'tcmb', 'Merkez Bankası Başkanlığı', false from oyun.merkez_bankasi b where b.id = 1 and b.baskan = u
  union all select 'baro', 'Baro Başkanlığı', false from oyun.baro b where b.id = 1 and b.baskan = u
$f$;
create or replace function oyun.basd_gorev_json(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('ad', g.ad, 'oto', g.oto) order by g.oto, g.ad), '[]'::jsonb) from oyun.basd_gorevler(u) g $f$;

/* Kabul anında görevleri bırakır (çağıran oyuncunun kendisi; var olan istifa yolları kullanılır) */
create or replace function oyun.basd_gorev_birak(p oyun.profiller, t timestamptz) returns void language plpgsql set search_path = '' as $f$
declare g record; m oyun.makamlar; d text[];
begin
  /* önce Meclis Başkanlığı/başkanvekilliği, sonra vekillik */
  for m in select * from oyun.makamlar x where x.user_id = p.id and x.bit is null and x.tur <> 'cb_basdanisman' order by case x.tur when 'tbmm' then 1 when 'bskv' then 2 when 'grup_bskv' then 3 else 4 end, x.id loop
    if m.tur in ('tbmm', 'bskv', 'grup_bskv') then perform public.meclis_gorev_birak(m.tur);
    elsif m.tur in ('mv', 'bakan') then perform public.istifa(m.tur);
    elsif m.tur = 'bel' then perform oyun.makam_bitir(m.id, t, 'istifa'); perform oyun.olay('makam', format('%s, %s görevinden istifa etti.', p.kad, oyun.makam_ad(m.tur, m.il_id, null)), m.il_id, p.parti_id, t); /* boşalan belediyenin seçimini belediye_bosaldi_ara_secim tetiği açar */
    elsif m.tur = 'cb_yardimcisi' then perform public.cb_yardimcisi_istifa();
    elsif m.tur = 'hukumet_sozcu' then perform public.hukumet_sozcu_istifa();
    elsif m.tur = 'cb_sozcu' then perform public.cb_sozcu_istifa();
    else perform oyun.makam_bitir(m.id, t, 'istifa'); end if;
  end loop;
  for g in select * from oyun.basd_gorevler(p.id) x where x.oto loop
    d := string_to_array(g.kod, ':');
    case d[1]
      when 'vali' then perform public.vali_istifa();
      when 'yrd' then update oyun.makam_yardimci set bitis = t, bitis_neden = 'istifa' where id = d[2]::bigint and bitis is null;
      when 'gby' then perform public.istifa('gby');
      when 'psoz' then delete from oyun.parti_sozcu where user_id = p.id;
      when 'ilb' then perform public.il_baskan_istifa('Cumhurbaşkanı Başdanışmanlığı görevini kabul etti.');
      when 'kol' then perform oyun.kol_baskan_birak(d[2]::bigint, d[3], 'Cumhurbaşkanı Başdanışmanı oldun.', t);
      else null; /* oda başkanlığı: makam başlayınca oda_tek_gorev tetiği düşürür */
    end case;
  end loop;
end $f$;

/* var olan gorusme_* işlevini Cumhurbaşkanı adına çağırmak için oturum kimliğini işlem boyunca değiştirir; hata olursa işlemle birlikte geri alınır */
create or replace function oyun.basd_adina(u uuid) returns void language plpgsql set search_path = '' as $f$
begin
  perform set_config('oyun.basd', case when u is null then '' else '1' end, true);
  if u is not null then
    perform set_config('oyun.basd_eski1', coalesce(current_setting('request.jwt.claim.sub', true), ''), true); perform set_config('oyun.basd_eski2', coalesce(current_setting('request.jwt.claims', true), ''), true);
    perform set_config('request.jwt.claim.sub', u::text, true); perform set_config('request.jwt.claims', (coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb || jsonb_build_object('sub', u))::text, true);
  else
    perform set_config('request.jwt.claim.sub', coalesce(current_setting('oyun.basd_eski1', true), ''), true); perform set_config('request.jwt.claims', coalesce(current_setting('oyun.basd_eski2', true), ''), true);
  end if;
end $f$;
create or replace function oyun.basd_yaz(p uuid, c uuid, p_islem text, p_gorusme bigint, p_metin text, t timestamptz) returns void language sql set search_path = '' as $f$
  insert into oyun.basd_defter(danisman, cb, islem, gorusme_id, metin, zaman) values (p, c, p_islem, p_gorusme, left(p_metin, 400), t);
  select oyun.bildir(c, 'Başdanışmanın ' || oyun.gorunen_ad(p) || ': ' || p_metin || ' Devlet › Cumhurbaşkanlığı makam odaları.', t); $f$;
create or replace function oyun.basd_saat_uygun(c uuid, p_bas timestamptz, p_dk int) returns void language plpgsql stable set search_path = '' as $f$
declare a oyun.basd_ayar; y timestamp := p_bas at time zone 'Europe/Istanbul'; d int := extract(hour from y)::int * 60 + extract(minute from y)::int;
begin
  select * into a from oyun.basd_ayar where cb = c;
  if a.cb is null then return; end if;
  if not extract(isodow from y)::smallint = any(a.gunler) then raise exception 'Cumhurbaşkanı o gün görüşme kabul etmiyor. Görüşme saatlerine uygun bir gün öner.'; end if;
  if d < a.bas or d + p_dk > a.bit then raise exception 'Cumhurbaşkanının görüşme saatleri % – %. Bu saatlerin içinde bir saat öner.', to_char(make_interval(mins => a.bas), 'HH24.MI'), case when a.bit = 1440 then '24.00' else to_char(make_interval(mins => a.bit), 'HH24.MI') end; end if;
end $f$;

/* ================= görev ne işe yarar (Cumhurbaşkanı ve aday aynı metni okur) ================= */
create or replace function oyun.basd_tarif() returns jsonb language sql immutable set search_path = '' as $f$
  select jsonb_build_object(
    'ozet', 'Cumhurbaşkanının randevularını ve görüşmelerini düzenleyen kişi. Makamın kapısı ondan sorulur.',
    'yapar', jsonb_build_array('Cumhurbaşkanından istenen randevuları görür; kabul eder, başka saat önerir ya da reddeder.', 'Cumhurbaşkanı adına bakandan, validen, genel başkandan ya da dernekten görüşme ister.',
      'Kesinleşen görüşmelerin günlük programını tutar, programı Cumhurbaşkanına iletir.', 'Heyet görüşmelerinde istenirse Cumhurbaşkanının yanında oturur.'),
    'yapamaz', jsonb_build_array('Kararname, atama, bütçe ya da ekonomi kararı veremez.', 'Cumhurbaşkanı adına açıklama yapamaz; o iş Cumhurbaşkanlığı Sözcüsünündür.', 'Cumhurbaşkanının özel mesajlarını ve kişisel görüşmelerini göremez.'),
    'sart', jsonb_build_array('Başka görevi olamaz. Görevi olan, kabul ederken o görevlerden istifa eder.', 'Dilediği an istifa edebilir. Cumhurbaşkanı da görevden alabilir.', 'Cumhurbaşkanı değişince görev biter.'))
$f$;

/* ================= teklif, kabul, istifa ================= */
create or replace function public.basd_adaylari(p_ara text default '') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); a text := lower(btrim(coalesce(p_ara, ''))); q text;
begin
  perform oyun.basd_cb_denetle(p); if char_length(a) < 2 then return '[]'::jsonb; end if;
  q := replace(replace(replace(a, '\', '\\'), '%', '\%'), '_', '\_');
  return coalesce((select jsonb_agg(jsonb_build_object('kad', z.kad, 'ad', oyun.gorunen_ad(z.id), 'unvan', oyun.unvan(z.id), 'il', (select i.ad from oyun.iller i where i.id = z.il_id), 'parti', oyun.parti_json(z.parti_id), 'son', z.son_gorulme, 'gorevler', oyun.basd_gorev_json(z.id)) order by z.o desc, z.son_gorulme desc nulls last)
    from (select pr.*, (lower(pr.kad) like q || '%' or lower(coalesce(pr.ad_soyad, '')) like q || '%') o from oyun.profiller pr where not pr.yasakli and pr.id <> p.id and pr.id is distinct from oyun.basd_kim()
            and (lower(pr.kad) like '%' || q || '%' or lower(coalesce(pr.ad_soyad, '')) like '%' || q || '%') order by o desc, pr.son_gorulme desc nulls last limit 20) z), '[]'::jsonb);
end $f$;

create or replace function public.basd_ata(p_kad text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; t timestamptz := oyun.simdi(); x record; tid bigint; v_engel text;
begin
  perform oyun.basd_cb_denetle(p); h := oyun.profil_bul(p_kad);
  if h.yasakli then raise exception 'Bu oyuncuya teklif gönderilemez.'; end if;
  if h.id = p.id then raise exception 'Kendini başdanışman atayamazsın.'; end if;
  if oyun.basd_kim() = h.id then raise exception 'Bu oyuncu zaten başdanışmanın.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  select string_agg(g.ad, ', ') into v_engel from oyun.basd_gorevler(h.id) g where not g.oto;
  if v_engel is not null then raise exception '% şu an başdanışman olamaz: % sürüyor. Önce o görevden ayrılması gerekir.', oyun.gorunen_ad(h.id), v_engel; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('cb_basdanisman'));
  if (select count(*) from oyun.basd_teklif where teklif_eden = p.id and zaman > t - interval '1 hour') >= 10 then raise exception 'Bir saatte en çok 10 teklif gönderebilirsin.'; end if;
  for x in select id, aday from oyun.basd_teklif where durum = 'bekliyor' for update loop
    if x.aday = h.id and exists (select 1 from oyun.basd_teklif y where y.id = x.id and y.teklif_eden = p.id and y.zaman > t - interval '48 hours') then raise exception 'Bu oyuncuya gönderdiğin teklif zaten yanıt bekliyor.'; end if;
    update oyun.basd_teklif set durum = 'iptal', yanit_at = t where id = x.id;
    if x.aday <> h.id then perform oyun.bildir(x.aday, 'Cumhurbaşkanı, Başdanışmanlık teklifini geri çekti.', t); end if;
  end loop;
  insert into oyun.basd_teklif(teklif_eden, aday, zaman) values (p.id, h.id, t) returning id into tid;
  perform oyun.bildir(h.id, format('Cumhurbaşkanı %s sana Cumhurbaşkanı Başdanışmanlığı teklif etti. Görevin onun randevularını ve görüşmelerini düzenlemek olur. Görevin ayrıntılarını oku, 48 saat içinde kabul et ya da reddet: Devlet › Cumhurbaşkanlığı makam odaları.', oyun.gorunen_ad(p.id)), t);
  return jsonb_build_object('tamam', true, 'id', tid);
end $f$;

create or replace function public.basd_teklif_geri() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x record; n int := 0;
begin
  perform oyun.basd_cb_denetle(p);
  for x in update oyun.basd_teklif set durum = 'iptal', yanit_at = t where durum = 'bekliyor' returning aday loop perform oyun.bildir(x.aday, 'Cumhurbaşkanı, Başdanışmanlık teklifini geri çekti.', t); n := n + 1; end loop;
  if n = 0 then raise exception 'Bekleyen teklif yok.'; end if; return jsonb_build_object('tamam', true);
end $f$;

create or replace function public.basd_yanit(p_teklif bigint, p_kabul boolean, p_istifa boolean default false) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); x oyun.basd_teklif; t timestamptz := oyun.simdi(); v_engel text; v_oto text; m record;
begin
  perform oyun.basd_acik(); if p_kabul is null then raise exception 'Kabul ya da ret seçmelisin.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('cb_basdanisman'));
  select * into x from oyun.basd_teklif where id = p_teklif for update;
  if x.id is null or x.aday <> p.id then raise exception 'Teklif sana ait değil.'; end if;
  if x.durum <> 'bekliyor' then raise exception 'Teklif artık geçerli değil.'; end if;
  if x.zaman <= t - interval '48 hours' then raise exception 'Teklifin 48 saatlik süresi doldu.'; end if;
  if oyun.basd_cb() is distinct from x.teklif_eden then raise exception 'Cumhurbaşkanı değiştiği için teklif geçersiz.'; end if;
  if not p_kabul then
    update oyun.basd_teklif set durum = 'ret', yanit_at = t where id = x.id;
    perform oyun.bildir(x.teklif_eden, format('%s, Başdanışmanlık teklifini kabul etmedi. Devlet › Cumhurbaşkanlığı makam odaları ekranından başka birine teklif gönderebilirsin.', oyun.gorunen_ad(p.id)), t);
    return jsonb_build_object('tamam', true, 'durum', 'ret');
  end if;
  select string_agg(g.ad, ', ') filter (where not g.oto), string_agg(g.ad, ', ') filter (where g.oto) into v_engel, v_oto from oyun.basd_gorevler(p.id) g;
  if v_engel is not null then raise exception 'Önce şu görevinden ayrılman gerekiyor: %. Başdanışmanın başka görevi olamaz.', v_engel; end if;
  if v_oto is not null then
    if not coalesce(p_istifa, false) then raise exception 'Başdanışmanın başka görevi olamaz. Kabul etmek için şu görevlerinden istifa etmeyi onayla: %.', v_oto; end if;
    perform oyun.basd_gorev_birak(p, t);
  end if;
  for m in select id, user_id from oyun.makamlar where tur = 'cb_basdanisman' and bit is null loop
    perform oyun.makam_bitir(m.id, t, 'atama_degisti'); perform oyun.bildir(m.user_id, 'Yeni bir başdanışman atandığı için Cumhurbaşkanı Başdanışmanlığı görevin sona erdi.', t);
  end loop;
  insert into oyun.makamlar(tur, user_id, parti_id, kaynak, bas) values ('cb_basdanisman', p.id, (select z.parti_id from oyun.profiller z where z.id = p.id), 'atama', t);
  update oyun.basd_teklif set durum = 'kabul', yanit_at = t where id = x.id;
  perform oyun.bildir(x.teklif_eden, format('%s, Cumhurbaşkanı Başdanışmanlığını kabul etti ve göreve başladı. Randevu taleplerini artık o da yanıtlayabilir. Görüşme saatlerini Devlet › Cumhurbaşkanlığı makam odaları ekranından belirle.', oyun.gorunen_ad(p.id)), t);
  perform oyun.bildir(p.id, 'Cumhurbaşkanı Başdanışmanlığı görevin başladı. Cumhurbaşkanından istenen randevular sana da düşer. Masan: Devlet › Cumhurbaşkanlığı makam odaları.', t);
  perform oyun.olay('makam', format('%s, Cumhurbaşkanı Başdanışmanı oldu.', oyun.gorunen_ad(p.id)), null, p.parti_id, t);
  return jsonb_build_object('tamam', true, 'durum', 'kabul');
end $f$;

create or replace function public.basd_istifa() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar; t timestamptz := oyun.simdi(); c uuid := oyun.basd_cb();
begin
  select * into m from oyun.makamlar where tur = 'cb_basdanisman' and user_id = p.id and bit is null for update;
  if m.id is null then raise exception 'Cumhurbaşkanı Başdanışmanı değilsin.'; end if;
  perform oyun.makam_bitir(m.id, t, 'istifa');
  if c is not null then perform oyun.bildir(c, format('Başdanışmanın %s görevinden istifa etti. Randevu talepleri yeniden yalnız sana düşüyor. Devlet › Cumhurbaşkanlığı makam odaları ekranından yeni birini atayabilirsin.', oyun.gorunen_ad(p.id)), t); end if;
  perform oyun.olay('makam', format('%s, Cumhurbaşkanı Başdanışmanlığından istifa etti.', oyun.gorunen_ad(p.id)), null, p.parti_id, t); return jsonb_build_object('tamam', true);
end $f$;
create or replace function public.basd_gorevden_al() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar; t timestamptz := oyun.simdi();
begin
  perform oyun.basd_cb_denetle(p); select * into m from oyun.makamlar where tur = 'cb_basdanisman' and bit is null for update;
  if m.id is null then raise exception 'Başdanışmanlık zaten boş.'; end if;
  perform oyun.makam_bitir(m.id, t, 'gorevden_alindi'); perform oyun.olay('makam', format('%s, Cumhurbaşkanı Başdanışmanlığından alındı.', oyun.gorunen_ad(m.user_id)), null, null, t); return jsonb_build_object('tamam', true);
end $f$;

/* ================= randevu masası ================= */
create or replace function public.basd_saat_ayarla(p_gunler int[], p_bas int, p_bit int, p_talimat text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g smallint[]; v_t text; d uuid := oyun.basd_kim();
begin
  perform oyun.basd_cb_denetle(p);
  select array_agg(distinct x::smallint order by x::smallint) into g from unnest(coalesce(p_gunler, '{}')) x where x between 1 and 7;
  if g is null then raise exception 'En az bir gün seç.'; end if;
  if p_bas is null or p_bit is null or p_bas not between 0 and 1435 or p_bit not between 5 and 1440 or p_bit - p_bas < 30 then raise exception 'Bitiş saati, başlangıçtan en az 30 dakika sonra olmalı.'; end if;
  v_t := oyun.gr_metin(p_talimat, 500, 'Talimat');
  insert into oyun.basd_ayar(cb, gunler, bas, bit, talimat, zaman) values (p.id, g, p_bas, p_bit, v_t, t) on conflict (cb) do update set gunler = excluded.gunler, bas = excluded.bas, bit = excluded.bit, talimat = excluded.talimat, zaman = excluded.zaman;
  if d is not null then perform oyun.bildir(d, 'Cumhurbaşkanı görüşme saatlerini ve talimatını güncelledi. Devlet › Cumhurbaşkanlığı makam odaları ekranından bak.', t); end if;
  return jsonb_build_object('tamam', true);
end $f$;

create or replace function public.basd_masa() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c uuid := oyun.basd_cb(); a oyun.gorusme_ayar := oyun.gr_ayar(); s oyun.basd_ayar; d uuid := oyun.basd_kim();
begin
  perform oyun.basd_acik();
  if c is null or (p.id is distinct from c and p.id is distinct from d) then raise exception 'Cumhurbaşkanlığı randevu masasını yalnız Cumhurbaşkanı ve Başdanışmanı görür.'; end if;
  select * into s from oyun.basd_ayar where cb = c;
  return jsonb_build_object('simdi', t, 'ben', case when p.id = c then 'cb' else 'basd' end, 'cb', oyun.gr_kisi(c), 'danisman', case when d is not null then oyun.gr_kisi(d) end,
    'ayar', jsonb_build_object('randevu_dk', a.randevu_dk, 'heyet_dk', a.heyet_dk, 'en_erken_dk', a.en_erken_dk, 'en_gec_gun', a.en_gec_gun, 'gunluk', a.gunluk_gorusme),
    'saat', case when s.cb is not null then jsonb_build_object('gunler', to_jsonb(s.gunler), 'bas', s.bas, 'bit', s.bit, 'talimat', s.talimat) end,
    'kapali', exists (select 1 from oyun.gorusme_kapali k where k.user_id = c),
    'gelen', coalesce((select jsonb_agg(oyun.gr_ozet(g, c, t) || jsonb_build_object('aciklama', g.aciklama, 'dolu', oyun.gr_cakisma(c, g.bas, g.bit, g.id),
          'heyet', (select jsonb_agg(oyun.gorunen_ad(k.user_id)) from oyun.gorusme_katilimci k where k.gorusme_id = g.id and k.taraf = 'acan' and not k.bas)) order by g.bas)
        from oyun.gorusme g where g.muhatap = c and g.muhatap_sifat = 'cb' and g.tur in ('randevu', 'heyet') and g.durum = 'bekliyor' and g.son_tarih > t), '[]'::jsonb),
    'giden', coalesce((select jsonb_agg(oyun.gr_ozet(g, c, t) || jsonb_build_object('yanit_not', g.yanit_not) order by g.bas)
        from oyun.gorusme g where g.tur in ('randevu', 'heyet') and g.durum in ('bekliyor', 'karsi') and g.son_tarih > t and ((g.acan = c and g.acan_sifat = 'cb') or (g.durum = 'karsi' and g.muhatap = c and g.muhatap_sifat = 'cb'))), '[]'::jsonb),
    /* kişisel görüşmenin konusu başdanışmana gösterilmez; yalnız saatin dolu olduğu görünür */
    'program', coalesce((select jsonb_agg(case when p.id = c or (g.tur in ('randevu', 'heyet') and ((g.acan = c and g.acan_sifat = 'cb') or (g.muhatap = c and g.muhatap_sifat = 'cb'))) or g.tur in ('kriz', 'ziyaret')
          then oyun.gr_ozet(g, c, t) || jsonb_build_object('iptal', g.tur in ('randevu', 'heyet') and t < g.bas, 'yanimda', exists (select 1 from oyun.gorusme_katilimci q where q.gorusme_id = g.id and q.user_id = d))
          else jsonb_build_object('id', null, 'tur', 'dolu', 'bas', g.bas, 'bit', g.bit) end order by g.bas)
        from (select y.* from oyun.gorusme y join oyun.gorusme_katilimci k on k.gorusme_id = y.id and k.user_id = c and k.taraf <> 'konuk' where y.durum = 'kabul' and y.bit > t order by y.bas limit 60) g), '[]'::jsonb),
    'defter', coalesce((select jsonb_agg(jsonb_build_object('metin', z.metin, 'zaman', z.zaman, 'kisi', oyun.gorunen_ad(z.danisman)) order by z.id desc) from (select * from oyun.basd_defter f where f.cb = c order by f.id desc limit 15) z), '[]'::jsonb),
    'ay', jsonb_build_object('gorusme', (select count(*) from oyun.gorusme g where g.sonuc = 'gerceklesti' and g.bas > t - interval '30 days' and ((g.acan = c and g.acan_sifat = 'cb') or (g.muhatap = c and g.muhatap_sifat = 'cb'))),
      'yanitsiz', (select count(*) from oyun.gorusme g where g.durum = 'suresi_doldu' and g.muhatap = c and g.muhatap_sifat = 'cb' and g.olusturma > t - interval '30 days')));
end $f$;

create or replace function public.basd_randevu_yanit(p_id bigint, p_karar text, p_not text default null, p_bas timestamptz default null, p_katil boolean default false) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c uuid := oyun.basd_denetle(p); g oyun.gorusme; r jsonb; v_dk int; v_m text;
begin
  select * into g from oyun.gorusme where id = p_id;
  if g.id is null or g.muhatap is distinct from c or g.muhatap_sifat <> 'cb' or g.tur not in ('randevu', 'heyet') then raise exception 'Bu talep Cumhurbaşkanlığı makamına ait değil.'; end if;
  if p_karar not in ('kabul', 'karsi', 'red') then raise exception 'Geçersiz yanıt.'; end if;
  v_dk := extract(epoch from (g.bit - g.bas))::int / 60;
  if p_karar = 'kabul' then perform oyun.basd_saat_uygun(c, g.bas, v_dk); elsif p_karar = 'karsi' and p_bas is not null then perform oyun.basd_saat_uygun(c, oyun.gr_saat(p_bas), v_dk); end if;
  if p_karar = 'red' and char_length(btrim(coalesce(p_not, ''))) < 5 then raise exception 'Cumhurbaşkanı adına ret yazarken kısa bir gerekçe ekle.'; end if;
  perform oyun.basd_adina(c);
  r := public.gorusme_yanit(p_id, p_karar, p_not, p_bas, case when coalesce(p_katil, false) and g.tur = 'heyet' and p_karar = 'kabul' then array[p.kad::text] end);
  perform oyun.basd_adina(null);
  if coalesce((r ->> 'tamam')::boolean, false) then
    v_m := case p_karar when 'kabul' then format('%s ile %s görüşmeni kabul etti. Konu: %s.', oyun.gorunen_ad(g.acan), oyun.gr_tr(g.bas), g.konu) when 'karsi' then format('%s için yeni saat önerdi: %s.', oyun.gorunen_ad(g.acan), oyun.gr_tr(oyun.gr_saat(p_bas)))
      else format('%s adlı oyuncunun görüşme talebini reddetti. Gerekçe: %s.', oyun.gorunen_ad(g.acan), rtrim(btrim(p_not), '.')) end;
    perform oyun.basd_yaz(p.id, c, p_karar, g.id, v_m, t);
  end if;
  return r;
end $f$;

create or replace function public.basd_randevu_iste(p_kad text, p_muhatap_sifat text, p_konu text, p_not text, p_bas timestamptz) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c uuid := oyun.basd_denetle(p); r jsonb; h oyun.profiller := oyun.profil_bul(p_kad);
begin
  if h.id = p.id then raise exception 'Cumhurbaşkanı adına kendinle görüşme isteyemezsin.'; end if;
  if p_bas is null then raise exception 'Görüşme gününü ve saatini seç.'; end if;
  perform oyun.basd_saat_uygun(c, oyun.gr_saat(p_bas), (oyun.gr_ayar()).randevu_dk);
  perform oyun.basd_adina(c); r := public.gorusme_iste(p_kad, p_muhatap_sifat, 'cb', p_konu, p_not, p_bas, null); perform oyun.basd_adina(null);
  perform oyun.basd_yaz(p.id, c, 'iste', (r ->> 'id')::bigint, format('%s ile %s için senin adına görüşme istedi. Konu: %s.', oyun.gorunen_ad(h.id), oyun.gr_tr(oyun.gr_saat(p_bas)), btrim(p_konu)), t);
  return r;
end $f$;

create or replace function public.basd_oneri_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c uuid := oyun.basd_denetle(p); g oyun.gorusme; r jsonb;
begin
  select * into g from oyun.gorusme where id = p_id;
  if g.id is null or g.acan is distinct from c or g.acan_sifat <> 'cb' or g.durum <> 'karsi' then raise exception 'Yanıt bekleyen bir saat önerisi bulunamadı.'; end if;
  if coalesce(p_kabul, false) then perform oyun.basd_saat_uygun(c, g.oneri_bas, extract(epoch from (g.bit - g.bas))::int / 60); end if;
  perform oyun.basd_adina(c); r := public.gorusme_karsi_yanit(p_id, p_kabul); perform oyun.basd_adina(null);
  if coalesce((r ->> 'tamam')::boolean, false) then perform oyun.basd_yaz(p.id, c, 'oneri', g.id, case when p_kabul then format('%s ile görüşmen %s olarak kesinleşti.', oyun.gorunen_ad(g.muhatap), oyun.gr_tr(g.oneri_bas)) else format('%s önerilen saati uygun bulmadı; talep kapandı.', oyun.gorunen_ad(g.muhatap)) end, t); end if;
  return r;
end $f$;

create or replace function public.basd_randevu_iptal(p_id bigint, p_neden text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c uuid := oyun.basd_denetle(p); g oyun.gorusme; r jsonb; k uuid;
begin
  select * into g from oyun.gorusme where id = p_id;
  if g.id is null or g.tur not in ('randevu', 'heyet') or not ((g.acan = c and g.acan_sifat = 'cb') or (g.muhatap = c and g.muhatap_sifat = 'cb')) then raise exception 'Bu görüşme Cumhurbaşkanlığı makamına ait değil.'; end if;
  if char_length(btrim(coalesce(p_neden, ''))) < 5 then raise exception 'Karşı tarafa iletilecek kısa bir gerekçe yaz.'; end if;
  k := case when g.acan = c then g.muhatap else g.acan end;
  perform oyun.basd_adina(c); r := public.gorusme_iptal(p_id, p_neden); perform oyun.basd_adina(null);
  perform oyun.basd_yaz(p.id, c, 'iptal', g.id, format('%s ile %s görüşmeni iptal etti. Gerekçe: %s.', oyun.gorunen_ad(k), oyun.gr_tr(g.bas), rtrim(btrim(p_neden), '.')), t); return r;
end $f$;

create or replace function public.basd_program_ilet() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c uuid := oyun.basd_denetle(p); l text; v_son timestamptz;
begin
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('basd_program'));
  select max(f.zaman) into v_son from oyun.basd_defter f where f.cb = c and f.islem = 'program';
  if v_son > t - interval '3 hours' then raise exception 'Programı en son % ilettin. 3 saatte bir iletebilirsin.', to_char(v_son at time zone 'Europe/Istanbul', 'HH24.MI'); end if;
  select string_agg(z.s, '; ' order by z.bas) into l from (select g.bas, to_char(g.bas at time zone 'Europe/Istanbul', 'DD.MM HH24.MI') || ' ' || case when g.tur in ('randevu', 'heyet') then oyun.gorunen_ad(case when g.acan = c then g.muhatap else g.acan end) else oyun.gr_baslik(g.id) end s
      from oyun.gorusme g join oyun.gorusme_katilimci k on k.gorusme_id = g.id and k.user_id = c and k.taraf <> 'konuk' where g.durum = 'kabul' and g.bit > t and g.bas < t + interval '36 hours' order by g.bas limit 8) z;
  if l is null then raise exception 'Önümüzdeki 36 saatte kesinleşmiş görüşme yok.'; end if;
  perform oyun.basd_yaz(p.id, c, 'program', null, 'görüşme programını iletti: ' || l || '.', t); return jsonb_build_object('tamam', true);
end $f$;

/* ================= odalar: bütün oyuncular gezer ================= */
create or replace function public.kulliye_odalar() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); c uuid := oyun.basd_cb(); d uuid := oyun.basd_kim(); v_t oyun.basd_teklif; b oyun.basd_teklif;
begin
  if not oyun.uzaktan_modul_acik('kulliye') then return jsonb_build_object('acik', false); end if;
  select * into v_t from oyun.basd_teklif x where x.aday = p.id and x.durum = 'bekliyor' and x.zaman > t - interval '48 hours' and x.teklif_eden = c order by x.id desc limit 1;
  if p.id = c then select * into b from oyun.basd_teklif x where x.teklif_eden = c and x.durum = 'bekliyor' and x.zaman > t - interval '48 hours' order by x.id desc limit 1; end if;
  return jsonb_build_object('acik', true, 'simdi', t, 'ben', case when p.id = c then 'cb' when p.id = d then 'basd' when exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'cb_yardimcisi' and m.bit is null) then 'cby' end,
    'odalar', (select jsonb_agg(jsonb_build_object('oda', z.oda, 'bas', z.bas, 'kisi', case when z.u is not null then oyun.gr_kisi(z.u) end, 'kod', (select g.kod from oyun.krk_giyim g where g.user_id = z.u), 'ben', coalesce(z.u = p.id, false)) order by z.s)
      from (select 1 s, 'cb' oda, c u, (select max(m.bas) from oyun.makamlar m where m.tur = 'cb' and m.bit is null) bas
            union all select 1 + q.n, 'cby' || q.n, m.user_id, m.bas from (values (1), (2)) q(n) left join oyun.makamlar m on m.tur = 'cb_yardimcisi' and m.bakanlik = q.n::text and m.bit is null
            union all select 4, 'basd', d, (select m.bas from oyun.makamlar m where m.tur = 'cb_basdanisman' and m.bit is null)) z),
    'tarif', oyun.basd_tarif(),
    'teklifim', case when v_t.id is not null then jsonb_build_object('id', v_t.id, 'kim', oyun.gr_kisi(v_t.teklif_eden), 'zaman', v_t.zaman, 'son', v_t.zaman + interval '48 hours', 'gorevler', oyun.basd_gorev_json(p.id)) end,
    'bekleyen', case when b.id is not null then jsonb_build_object('id', b.id, 'kisi', oyun.gr_kisi(b.aday), 'son', b.zaman + interval '48 hours') end,
    'tanit', p.id = c and d is null and b.id is null and not exists (select 1 from oyun.basd_tanitim z where z.user_id = p.id),
    'gelen', case when p.id = c or p.id = d then (select count(*) from oyun.gorusme g where g.muhatap = c and g.muhatap_sifat = 'cb' and g.tur in ('randevu', 'heyet') and g.durum = 'bekliyor' and g.son_tarih > t) end);
end $f$;
create or replace function public.basd_tanitim_gordum() returns void language sql security definer set search_path = '' as $f$ insert into oyun.basd_tanitim(user_id, zaman) select (oyun.profilim()).id, oyun.simdi() on conflict do nothing $f$;

/* ================= tetikler ================= */
/* Cumhurbaşkanı değişince görev biter (yeniden seçilip kesintisiz süren hariç) */
create or replace function oyun.basd_cb_degisti_tg() returns trigger language plpgsql security definer set search_path = '' as $f$
declare m record; t timestamptz := coalesce(new.bit, oyun.simdi());
begin
  begin
    if new.bitis_neden = 'donem_bitti' and exists (select 1 from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id where s.tur in ('cb', 'cb2') and s.durum = 'sonuclandi' and k.user_id = new.user_id and s.goreve_bas is not null and s.goreve_bas <= t) then return null; end if;
    for m in select id, user_id from oyun.makamlar where tur = 'cb_basdanisman' and bit is null loop
      perform oyun.makam_bitir(m.id, t, 'cb_degisti'); perform oyun.bildir(m.user_id, 'Cumhurbaşkanı değiştiği için Cumhurbaşkanı Başdanışmanlığı görevin sona erdi.', t);
    end loop;
    update oyun.basd_teklif set durum = 'iptal', yanit_at = t where durum = 'bekliyor';
  exception when others then raise warning 'basd_cb_degisti: %', sqlerrm; end;
  return null;
end $f$;
drop trigger if exists basd_cb_degisti on oyun.makamlar;
create trigger basd_cb_degisti after update of bit on oyun.makamlar for each row when (old.tur = 'cb' and old.bit is null and new.bit is not null) execute function oyun.basd_cb_degisti_tg();

/* Göreve başlayan yeni Cumhurbaşkanına makam anlatılır */
create or replace function oyun.basd_yeni_cb_tg() returns trigger language plpgsql security definer set search_path = '' as $f$
begin
  begin if oyun.uzaktan_modul_acik('kulliye') then perform oyun.basd_cb_bilgi(new.user_id, new.bas); end if; exception when others then raise warning 'basd_yeni_cb: %', sqlerrm; end; return null;
end $f$;
create or replace function oyun.basd_cb_bilgi(u uuid, t timestamptz) returns void language sql set search_path = '' as $f$
  select oyun.bildir(u, 'Cumhurbaşkanlığı makam odan hazır. Randevularını ve görüşmelerini düzenlemesi için bir Cumhurbaşkanı Başdanışmanı atayabilirsin: gelen talepleri senin adına yanıtlar, programını tutar. Kararname, atama ve açıklama yetkisi olmaz. Görevin ayrıntısı ve atama: Devlet › Cumhurbaşkanlığı makam odaları.', t) $f$;
drop trigger if exists basd_yeni_cb on oyun.makamlar;
create trigger basd_yeni_cb after insert on oyun.makamlar for each row when (new.tur = 'cb' and new.bit is null and new.kaynak is distinct from 'vekalet') execute function oyun.basd_yeni_cb_tg();

/* Başdanışman başka görev alırsa başdanışmanlığı biter. Kabul işlemi sırasında (oyun.basd_kabul) çalışmaz. */
create or replace function oyun.basd_tek_gorev_tg() returns trigger language plpgsql security definer set search_path = '' as $f$
declare u uuid := (to_jsonb(new) ->> tg_argv[0])::uuid; m record; t timestamptz := oyun.simdi(); g text;
begin
  if u is null then return null; end if;
  select x.id into m from oyun.makamlar x where x.user_id = u and x.tur = 'cb_basdanisman' and x.bit is null;
  if m.id is null then return null; end if;
  begin
    select z.ad into g from oyun.basd_gorevler(u) z order by z.oto limit 1; if g is null then return null; end if;
    perform oyun.makam_bitir(m.id, t, 'yeni_gorev_aldi'); perform oyun.bildir(u, format('Başka bir göreve (%s) geldiğin için Cumhurbaşkanı Başdanışmanlığı görevin sona erdi.', g), t);
    if oyun.basd_cb() is not null then perform oyun.bildir(oyun.basd_cb(), format('Başdanışmanın %s başka bir göreve geldi (%s); başdanışmanlık boşaldı. Devlet › Cumhurbaşkanlığı makam odaları ekranından yeni birini atayabilirsin.', oyun.gorunen_ad(u), g), t); end if;
  exception when others then raise warning 'basd_tek_gorev %: %', u, sqlerrm; end;
  return null;
end $f$;
drop trigger if exists basd_tek_gorev on oyun.makamlar;
create trigger basd_tek_gorev after insert on oyun.makamlar for each row when (new.tur <> 'cb_basdanisman' and new.bit is null) execute function oyun.basd_tek_gorev_tg('user_id');
do $g$ declare r record; begin
  for r in select * from (values ('parti_gby', 'user_id'), ('parti_sozcu', 'user_id'), ('il_baskanlik', 'user_id'), ('partiler', 'gb'), ('icisleri_atama', 'hedef'), ('makam_yardimci', 'user_id'), ('mahkeme_uye', 'user_id'), ('merkez_bankasi', 'baskan'), ('oda', 'baskan'), ('baro', 'baskan'), ('parti_kol', 'baskan')) v(tab, kol) loop
    execute format('drop trigger if exists basd_tek_gorev on oyun.%I', r.tab);
    execute format('create trigger basd_tek_gorev after insert or update of %I on oyun.%I for each row when (new.%I is not null) execute function oyun.basd_tek_gorev_tg(%L)', r.kol, r.tab, r.kol, r.kol);
  end loop;
  drop trigger if exists basd_tek_gorev_vali on oyun.icisleri_atama; create trigger basd_tek_gorev_vali after update of durum on oyun.icisleri_atama for each row when (new.tur = 'vali' and new.durum = 'aktif' and old.durum is distinct from 'aktif') execute function oyun.basd_tek_gorev_tg('hedef');
end $g$;

/* Cumhurbaşkanlığına gelen talep ve gelen yanıt başdanışmana da bildirilir (kendi yaptığı işlem hariç) */
create or replace function oyun.basd_gorusme_tg() returns trigger language plpgsql security definer set search_path = '' as $f$
declare d uuid;
begin
  if coalesce(current_setting('oyun.basd', true), '') = '1' then return null; end if;
  if tg_op = 'INSERT' then if new.muhatap_sifat is distinct from 'cb' then return null; end if; elsif new.acan_sifat <> 'cb' and new.muhatap_sifat is distinct from 'cb' then return null; end if;
  d := oyun.basd_kim(); if d is null then return null; end if;
  begin
    if tg_op = 'INSERT' then perform oyun.bildir(d, format('Cumhurbaşkanından randevu istendi: %s (%s), %s. Konu: %s. Yanıtla: Devlet › Cumhurbaşkanlığı makam odaları.', oyun.gorunen_ad(new.acan), new.acan_unvan, oyun.gr_tr(new.bas), new.konu), oyun.simdi());
    elsif new.acan_sifat = 'cb' and new.durum in ('kabul', 'karsi', 'red') then perform oyun.bildir(d, format('Cumhurbaşkanı adına istenen görüşmeye yanıt geldi: %s %s. Devlet › Cumhurbaşkanlığı makam odaları.', oyun.gorunen_ad(new.muhatap), case new.durum when 'kabul' then 'kabul etti' when 'karsi' then 'başka saat önerdi' else 'kabul etmedi' end), oyun.simdi());
    elsif new.muhatap_sifat = 'cb' and new.durum = 'iptal' and old.durum = 'kabul' then perform oyun.bildir(d, format('Cumhurbaşkanlığı programı değişti: %s görüşmesi (%s) iptal edildi.', oyun.gr_tr(new.bas), oyun.gorunen_ad(new.acan)), oyun.simdi()); end if;
  exception when others then raise warning 'basd_gorusme: %', sqlerrm; end;
  return null;
end $f$;
drop trigger if exists basd_gorusme_yeni on oyun.gorusme; create trigger basd_gorusme_yeni after insert on oyun.gorusme for each row when (new.tur in ('randevu', 'heyet')) execute function oyun.basd_gorusme_tg();
drop trigger if exists basd_gorusme_degis on oyun.gorusme; create trigger basd_gorusme_degis after update of durum on oyun.gorusme for each row when (new.tur in ('randevu', 'heyet') and old.durum is distinct from new.durum) execute function oyun.basd_gorusme_tg();

/* ================= var olan işlevlere bağlantı ================= */
select oyun_yonetim.yama('oyun.makam_maasi(text,smallint)', $a$when 'cb_sozcu' then 280000$a$, $b$when 'cb_sozcu' then 280000 when 'cb_basdanisman' then 280000$b$);
select oyun_yonetim.yama('oyun.makam_ad(text,smallint,text)', $a$ when 'grup_bskv' then 'grup başkanvekilliği'$a$, $b$ when 'grup_bskv' then 'grup başkanvekilliği' when 'cb_basdanisman' then 'Cumhurbaşkanı Başdanışmanlığı' when 'cb_sozcu' then 'Cumhurbaşkanlığı Sözcülüğü' when 'hukumet_sozcu' then 'Hükümet Sözcülüğü'$b$);
select oyun_yonetim.yama('oyun.unvan_hesap_asil(uuid)', $a$    (select 'Hükümet Sözcüsü' from oyun.makamlar m$a$, $b$    (select 'Cumhurbaşkanı Başdanışmanı' from oyun.makamlar m where m.user_id=u and m.tur='cb_basdanisman' and m.bit is null limit 1),
    (select 'Hükümet Sözcüsü' from oyun.makamlar m$b$);
select oyun_yonetim.yama('oyun.oda_siyasi_gorev_asil(uuid)', $a$when 'cb_sozcu' then 'Cumhurbaşkanlığı Sözcülüğü'$a$, $b$when 'cb_sozcu' then 'Cumhurbaşkanlığı Sözcülüğü' when 'cb_basdanisman' then 'Cumhurbaşkanı Başdanışmanlığı'$b$);
select oyun_yonetim.yama('oyun.ara_mv_gorev_uyari(uuid)', $a$      when 'elci' then 'büyükelçiliğin' end ad$a$, $b$      when 'cb_basdanisman' then 'Cumhurbaşkanı Başdanışmanlığın' when 'elci' then 'büyükelçiliğin' end ad$b$);
select oyun_yonetim.yama('oyun.ara_mv_gorev_uyari(uuid)', $a$'hukumet_sozcu','cb_sozcu','elci')$a$, $b$'hukumet_sozcu','cb_sozcu','cb_basdanisman','elci')$b$);
select oyun_yonetim.yama('public.profil_gorevlerim()', $a$when 'elci' then 'Büyükelçi' when 'bakan' then 'Bakan' else$a$, $b$when 'elci' then 'Büyükelçi' when 'cb_basdanisman' then 'Cumhurbaşkanı Başdanışmanı' when 'cb_sozcu' then 'Cumhurbaşkanlığı Sözcüsü' when 'hukumet_sozcu' then 'Hükümet Sözcüsü' when 'bakan' then 'Bakan' else$b$);
/* Cumhurbaşkanı heyet görüşmesine başdanışmanını da alabilir */
select oyun_yonetim.yama('oyun.gr_ekip(uuid,text)', $a$m.tur in ('cb', 'cb_yardimcisi', 'bakan')$a$, $b$m.tur in ('cb', 'cb_yardimcisi', 'bakan', 'cb_basdanisman')$b$);
select oyun_yonetim.yama('oyun_yonetim.cb_bakan_ayni_kisi_yasak_tg()', $a$'hukumet_sozcu','cb_sozcu')$a$, $b$'hukumet_sozcu','cb_sozcu','cb_basdanisman')$b$);

/* ================= izinler ================= */
do $g$ declare r text; f regprocedure; begin
  foreach r in array array['basd_teklif', 'basd_ayar', 'basd_defter', 'basd_tanitim'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname like 'basd\_%' or p.proname = 'kulliye_odalar') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'basd\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
