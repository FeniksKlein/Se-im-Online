-- 30.12.2026 · ÖNERİ PAKETİ 1 (Ercan: 37 öneriden seçti, ön izlemeyi görünce "Kuaför hariç yayına al")
-- 2 bildirim türleri · 7 taşınma karşılaştırması · 10 sohbet sabitleme · 12 gruba davet · 13 parti sohbeti gece kilidi · 16 takipçi çıkarma ·
-- 21 il başkanı istifası · 22 il başkanı teklifi · 35 reddedilen teklif 14/30 gün · 36 fezleke kurası · 39 eski dava arama · 57 kitap satış dökümü
-- (23 üye hareketleri, sunucusu 29.12'de hazırdı; 49 vali yardımcısı Kürsü'de 29.12'de açıldı.)
set local lock_timeout = '4s';

-- Yürürlükteki işlevde tek yeri değiştirir: yeni metin zaten varsa geçer, aranan yer bir kez bulunmazsa durur, eskisini yedekler.
create or replace function oyun_yonetim.yama(p_fn text, p_eski text, p_yeni text) returns void language plpgsql set search_path = '' as $f$
declare d text := pg_get_functiondef(p_fn::regprocedure); n int;
begin
  if position(p_yeni in d) > 0 then return; end if;
  n := (length(d) - length(replace(d, p_eski, ''))) / length(p_eski);
  if n <> 1 then raise exception '% içinde aranan yer % kez bulundu: %', p_fn, n, left(p_eski, 70); end if;
  insert into oyun_yonetim.fonksiyon_yedek(ad, tanim, at) values (p_fn || ' (öneri paketi)', d, now());
  execute replace(d, p_eski, p_yeni);
end $f$;
revoke all on function oyun_yonetim.yama(text, text, text) from public, anon, authenticated;

create table if not exists oyun.oyuncu_tercih(user_id uuid primary key references oyun.profiller(id) on delete cascade, grup_dogrudan boolean not null default false);
alter table oyun.oyuncu_tercih enable row level security; revoke all on oyun.oyuncu_tercih from public, anon, authenticated;

/* ================= 2 · BİLDİRİM TÜRLERİ =================
   profiller.bildirim_ayar: eski dört anahtar aynen durur; 't' altında tür tür kapatılanlar (false). Kapalı tür telefona gelmez, oyundaki listede durur.
   'hesap' (para, ceza, uyarı, görev teklifi) kapatılamaz. */
create or replace function oyun.bildirim_turu(m text) returns text language sql immutable parallel safe set search_path = '' as $f$
  /* Önce cümlenin başına bakılır (oyuncunun yazdığı başlık türü değiştirmesin), sonra kelimelere. Gerçek bildirimlerle ölçüldü (30.12.2026, 60.000 bildirim). */
  select case
    when m ~* '^(Sponsorlu|[^ ]+ (Büyükşehir )?Belediye(si|sinde)?\M|[^ ]+ (Valisi|Valiliği)|.{3,60} ilimizde:|.{0,3}İlinde\M)' then 'il'
    when m ~ '^.{1,40} parti duyurusu \(' or m ~* '^.{1,60} partimiz(e katıldı|den ayrıldı)' or (m ~ '^[^ ]+ .{0,60}Genel Başkan' and m !~* '\m(sana|seni|görev)') then 'parti'
    when m ~* '(^[^ ]+ grup kararı:|^.{0,3}Zil çaldı|^.{0,3}Söz sende|^.{0,3}Yeni kanun teklifi|^.{0,3}Anayasa değişikliği|oyunu bekliyor)' then 'meclis'
    when m ~* '^.{0,3}İmza günü' then 'kitap' when m ~* '^.{0,3}Kürsü:' then 'kursu'
    when m ~* '(mitingi başladı|mitingine ücretsiz|meydanında:)' then 'miting' when m ~* '^.{0,3}Takip ettiğin .{1,60} canlı yayında' then 'tv'
    when m ~* 'toptan satışta' then 'sirket' when m ~* '^.{2,80} (Derneği|Vakfı|Sendikası) (şu an|yeni)' then 'dernek'
    when m ~* '(uyarı|ceza|susturul|uzaklaştır|gözaltı|ihtar|haciz|icra|dava|mahkeme|istinaf|MASAK|hesabın|yönetim|talebin|teklif ett|göreve|atandı|görevlendir|görevin|görevinden|yetkisi verdi|sohbet grubu|gönderdi|sana .{0,80}₺)' then 'hesap'
    when m ~* '(kitab|kitap|yayınev|baskı|telif)' then 'kitap'
    when m ~* '(takip etmeye|gönderin)' then 'kursu'
    when m ~* '(miting|otobüs)' then 'miting'
    when m ~* '(kanun|genel kurulda|meclis|birleşim|komisyon|yoklama|fezleke)' then 'meclis'
    when m ~* '(kanal|canlı yayın|programı|stüdyo)' then 'tv'
    when m ~* 'derne' then 'dernek'
    when m ~* '(şirket|dükkân|mağaza|market|fabrika|şube|bilanço|hisse|temettü|ortak|stok|sipariş|A\.Ş)' then 'sirket'
    when m ~* '(aday|oy ver|sandık|ön seçim|seçim)' then 'aday'
    when m ~* '(partin|partiniz|kurultay|genel başkan|genel merkez|teşkilat|il başkan)' then 'parti'
    else 'hesap' end $f$;

select oyun_yonetim.yama('oyun.push_kisiye_tur(uuid,text,text,text,text,jsonb)',
 $a$ select * into a from oyun.push_ayar where id = 1;$a$,
 $b$ /*BILDIRIM_TURU_20261230*/ if tercih = 'kisisel' and p_tur <> 'ozel' and exists (select 1 from oyun.profiller pt where pt.id = u and pt.bildirim_ayar ? 't'
   and (pt.bildirim_ayar -> 't' ->> oyun.bildirim_turu(p_govde)) = 'false') then return; end if;
  select * into a from oyun.push_ayar where id = 1;$b$)
 where position('BILDIRIM_TURU_20261230' in pg_get_functiondef('oyun.push_kisiye_tur(uuid,text,text,text,text,jsonb)'::regprocedure)) = 0;

create or replace function public.bildirim_ayar_kaydet(p_ayar jsonb) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); yeni jsonb := '{}'; tr jsonb := coalesce(p.bildirim_ayar -> 't', '{}'); k text;
begin
  foreach k in array array['secim','ozel','propaganda','kisisel'] loop
    yeni := yeni || jsonb_build_object(k, coalesce((p_ayar ->> k)::boolean, (p.bildirim_ayar ->> k)::boolean, true));
  end loop;
  if jsonb_typeof(p_ayar -> 't') = 'object' then
    foreach k in array array['il','aday','meclis','parti','miting','tv','sirket','dernek','kitap','kursu'] loop
      if p_ayar -> 't' ? k then tr := tr || jsonb_build_object(k, coalesce((p_ayar -> 't' ->> k)::boolean, true)); end if;
    end loop;
  end if;
  update oyun.profiller set bildirim_ayar = yeni || case when tr = '{}'::jsonb then '{}'::jsonb else jsonb_build_object('t', tr) end where id = p.id;
  return public.durum();
end $f$;

/* ================= 7 · TAŞINIRKEN İLLERİN RAKİP SAYISI =================
   Tahmin işlevi "o ilde olsaydı" diye çalıştırılır; hiçbir kayıt değişmez. Sonuç 12 saat saklanır. */
select oyun_yonetim.yama('oyun.pazar_tahmin_ic(bigint,smallint,smallint,text,timestamptz,numeric)',
 $a$select * into k from oyun.pazar_sektor where kod = s.sektor;$a$,
 $b$/*TASI_DENE_20261230*/ if nullif(current_setting('oyun.tahmin_il', true), '') is not null and current_setting('oyun.tahmin_il', true)::smallint <> ps.il_id then ps.il_id := current_setting('oyun.tahmin_il', true)::smallint; ps.marka := ps.marka * 0.4; end if;
  select * into k from oyun.pazar_sektor where kod = s.sektor;$b$);

create or replace function public.pazar_tasi_iller(p_sirket bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; ps oyun.pazar_sirket; t timestamptz := oyun.simdi(); j jsonb; l jsonb := '[]'; x record; h jsonb; a text;
begin
  select * into s from oyun.sirketler where id = p_sirket and aktif; select * into ps from oyun.pazar_sirket where sirket_id = p_sirket;
  if s.id is null or ps.sirket_id is null then raise exception 'Rekabetçi şirket bulunamadı.'; end if;
  if not exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = p.id) and not oyun.sirket_yonetici_mi(s.id, p.id) then raise exception 'Bu listeyi şirketin ortakları görür.'; end if;
  a := 'tasi_il_' || s.id || '_' || ps.il_id; j := oyun.onbellek_oku(a);
  if j is null then
    perform pg_advisory_xact_lock(74120, hashtext(p.id::text));
    if (select count(*) from oyun.genel_onbellek g where g.anahtar like 'tasi\_kisi\_' || p.id || '\_%' and g.bitis > clock_timestamp()) >= 12 then raise exception 'Bugün çok fazla şirket karşılaştırdın; birkaç saat sonra tekrar dene.'; end if;
    for x in select id, ad from oyun.iller order by id loop
      perform set_config('oyun.tahmin_il', x.id::text, true); h := oyun.pazar_tahmin_ic(s.id, null, null, null, t, 0);
      l := l || jsonb_build_object('il', x.id, 'ad', x.ad, 'rakip', (h ->> 'rakip')::int, 'net', (h ->> 'net')::numeric);
    end loop;
    perform set_config('oyun.tahmin_il', '', true);
    j := jsonb_build_object('il', ps.il_id, 'liste', l, 'zaman', t);
    perform oyun.onbellek_yaz(a, j, interval '12 hours'); perform oyun.onbellek_yaz('tasi_kisi_' || p.id || '_' || s.id || '_' || ps.il_id, 'true', interval '12 hours');
  end if;
  return j || jsonb_build_object('bedel', round(s.sermaye * 0.10), 'kasa', round(s.kasa), 'serbest', case when ps.son_tasima > t - interval '7 days' then ps.son_tasima + interval '7 days' end);
end $f$;

/* ================= 10 · SOHBET SABİTLEME ================= */
create table if not exists oyun.sohbet_ust(user_id uuid not null references oyun.profiller(id) on delete cascade, tur text not null check (tur in ('ozel','grup')),
  kisi uuid references oyun.profiller(id) on delete cascade, grup bigint references oyun.sohbet_grup(id) on delete cascade, zaman timestamptz not null default clock_timestamp(),
  check ((tur = 'ozel') = (kisi is not null) and (tur = 'grup') = (grup is not null)));
create unique index if not exists sohbet_ust_k on oyun.sohbet_ust(user_id, kisi) where kisi is not null;
create unique index if not exists sohbet_ust_g on oyun.sohbet_ust(user_id, grup) where grup is not null;
create index if not exists sohbet_ust_kisi on oyun.sohbet_ust(kisi); create index if not exists sohbet_ust_grup on oyun.sohbet_ust(grup);
alter table oyun.sohbet_ust enable row level security; revoke all on oyun.sohbet_ust from public, anon, authenticated;
create or replace function public.sohbet_ustlerim() returns jsonb language sql stable security definer set search_path = '' as $f$
  select coalesce(jsonb_agg(case when x.tur = 'ozel' then 'ozel:' || p.kad else 'og:' || x.grup end order by x.zaman), '[]'::jsonb)
  from oyun.sohbet_ust x left join oyun.profiller p on p.id = x.kisi where x.user_id = auth.uid() $f$;
create or replace function public.sohbet_ust_ayarla(p_anahtar text, p_ac boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; g bigint;
begin
  perform pg_advisory_xact_lock(74121, hashtext(p.id::text));
  if p_anahtar like 'ozel:%' then h := oyun.profil_bul(substr(p_anahtar, 6)); elsif p_anahtar ~ '^og:[0-9]{1,15}$' then g := substr(p_anahtar, 4)::bigint; else raise exception 'Bu sohbet sabitlenemez.'; end if;
  delete from oyun.sohbet_ust where user_id = p.id and (kisi = h.id or grup = g);
  if p_ac then
    if g is not null and not oyun.sgrup_uye_mi(g, p.id) then raise exception 'Bu grubun üyesi değilsin.'; end if;
    if (select count(*) from oyun.sohbet_ust where user_id = p.id) >= 5 then raise exception 'En çok 5 sohbet sabitleyebilirsin. Önce birini kaldır.'; end if;
    insert into oyun.sohbet_ust(user_id, tur, kisi, grup) values (p.id, case when g is null then 'ozel' else 'grup' end, h.id, g);
  end if;
  return public.sohbet_ustlerim();
end $f$;

/* ================= 12 · GRUBA DAVETLE GİRME ================= */
create table if not exists oyun.sohbet_grup_davet(id bigint generated always as identity primary key, grup_id bigint not null references oyun.sohbet_grup(id) on delete cascade,
  davetli uuid not null references oyun.profiller(id) on delete cascade, davet_eden uuid references oyun.profiller(id) on delete set null, zaman timestamptz not null, son timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','engel')), yanit_at timestamptz);
create unique index if not exists sohbet_grup_davet_tek on oyun.sohbet_grup_davet(grup_id, davetli) where durum = 'bekliyor';
create index if not exists sohbet_grup_davet_kisi on oyun.sohbet_grup_davet(davetli, durum); create index if not exists sohbet_grup_davet_eden on oyun.sohbet_grup_davet(davet_eden);
alter table oyun.sohbet_grup_davet enable row level security; revoke all on oyun.sohbet_grup_davet from public, anon, authenticated;

-- Kendi isteğiyle gelen (katılma isteği onaylanan) ve "herkes ekleyebilsin" diyen doğrudan girer; ötekine davet gider.
select oyun_yonetim.yama('oyun.sgrup_uye_ekle_ic(oyun.profiller,oyun.sohbet_grup,oyun.profiller)', $a$insert into oyun.sohbet_grup_uye(grup_id, user_id, ekleyen, katilma, aktif, ayrilma, cikaran)$a$,
$b$/*GRUP_DAVET_20261230*/ if coalesce(current_setting('oyun.grup_davetsiz', true), '') <> '1' and not exists (select 1 from oyun.oyuncu_tercih o where o.user_id = h.id and o.grup_dogrudan)
     and not exists (select 1 from oyun.sohbet_grup_istek i where i.grup_id = s.id and i.user_id = h.id and i.durum = 'bekliyor') then
    if exists (select 1 from oyun.sohbet_grup_davet d where d.grup_id = s.id and d.davetli = h.id and d.durum = 'engel') then raise exception '% bu gruptan davet almak istemiyor.', oyun.gorunen_ad(h.id); end if;
    if exists (select 1 from oyun.sohbet_grup_davet d where d.grup_id = s.id and d.davetli = h.id and d.durum = 'ret' and d.yanit_at > t - interval '7 days') then raise exception '% daveti yeni reddetti; 7 gün geçmeden yeniden davet edilemez.', oyun.gorunen_ad(h.id); end if;
    delete from oyun.sohbet_grup_davet where grup_id = s.id and davetli = h.id and durum = 'bekliyor' and son <= t;
    if exists (select 1 from oyun.sohbet_grup_davet d where d.grup_id = s.id and d.davetli = h.id and d.durum = 'bekliyor') then raise exception '% için davet zaten gönderildi, cevabı bekleniyor.', oyun.gorunen_ad(h.id); end if;
    if (select count(*) from oyun.sohbet_grup_davet d where d.davet_eden = p.id and d.zaman > t - interval '24 hours') >= 100 then raise exception 'Bir günde en çok 100 kişiyi gruba davet edebilirsin.'; end if;
    insert into oyun.sohbet_grup_davet(grup_id, davetli, davet_eden, zaman, son) values (s.id, h.id, p.id, t, t + interval '72 hours');
    perform oyun.bildir(h.id, format('%s seni "%s" sohbet grubuna çağırıyor. Sohbet ekranının üstünden katılabilir ya da reddedebilirsin.', oyun.gorunen_ad(p.id), s.ad), t);
    perform oyun.canli_sinyal('kutu:' || h.id::text);
    return;
  end if;
  insert into oyun.sohbet_grup_uye(grup_id, user_id, ekleyen, katilma, aktif, ayrilma, cikaran)$b$)
 where position('GRUP_DAVET_20261230' in pg_get_functiondef('oyun.sgrup_uye_ekle_ic(oyun.profiller,oyun.sohbet_grup,oyun.profiller)'::regprocedure)) = 0;

create or replace function public.sohbet_davetlerim() returns jsonb language sql stable security definer set search_path = '' as $f$
  select jsonb_build_object('dogrudan', coalesce((select o.grup_dogrudan from oyun.oyuncu_tercih o where o.user_id = auth.uid()), false), 'liste', coalesce((
    select jsonb_agg(jsonb_build_object('id', d.id, 'grup', g.ad, 'uye', (select count(*) from oyun.sohbet_grup_uye u where u.grup_id = g.id and u.aktif), 'eden', oyun.gorunen_ad(d.davet_eden), 'son', d.son) order by d.zaman desc)
    from oyun.sohbet_grup_davet d join oyun.sohbet_grup g on g.id = d.grup_id and not g.kapali where d.davetli = auth.uid() and d.durum = 'bekliyor' and d.son > oyun.simdi()), '[]'::jsonb)) $f$;
-- Sohbet ekranı açılırken tek istek: sabitlediklerim + bekleyen davetlerim
create or replace function public.sohbet_ekim() returns jsonb language sql stable security definer set search_path = '' as $f$ select public.sohbet_davetlerim() || jsonb_build_object('ust', public.sohbet_ustlerim()) $f$;
create or replace function public.sohbet_davet_yanit(p_id bigint, p_yanit text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); d oyun.sohbet_grup_davet; g oyun.sohbet_grup; k oyun.profiller; t timestamptz := oyun.simdi();
begin
  if p_yanit is null or p_yanit not in ('kabul','ret','engel') then raise exception 'Geçersiz cevap.'; end if;
  select * into d from oyun.sohbet_grup_davet where id = p_id and davetli = p.id for update;
  if d.id is null or d.durum <> 'bekliyor' or d.son <= t then raise exception 'Bu davetin süresi dolmuş.'; end if;
  if p_yanit = 'kabul' then
    select * into g from oyun.sohbet_grup where id = d.grup_id; if g.id is null or g.kapali then raise exception 'Bu grup kapanmış.'; end if;
    select * into k from oyun.profiller where id = g.kurucu; perform set_config('oyun.grup_davetsiz', '1', true); perform oyun.sgrup_uye_ekle_ic(k, g, p); perform set_config('oyun.grup_davetsiz', '', true);
    if d.davet_eden is not null then perform oyun.bildir(d.davet_eden, format('%s "%s" sohbet grubuna katıldı.', oyun.gorunen_ad(p.id), g.ad), t); end if;
  end if;
  update oyun.sohbet_grup_davet set durum = p_yanit, yanit_at = t where id = d.id;
  return public.sohbet_davetlerim();
end $f$;
create or replace function public.sohbet_davet_tercih(p_dogrudan boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim();
begin insert into oyun.oyuncu_tercih(user_id, grup_dogrudan) values (p.id, coalesce(p_dogrudan, false)) on conflict (user_id) do update set grup_dogrudan = excluded.grup_dogrudan; return public.sohbet_davetlerim(); end $f$;

/* ================= 13 · PARTİ SOHBETİNE GECE KİLİDİ ================= */
create table if not exists oyun.parti_gece(parti_id bigint primary key references oyun.partiler(id) on delete cascade, acik boolean not null default false, bas smallint not null default 0 check (bas between 0 and 23),
  bit smallint not null default 8 check (bit between 0 and 23), yapan uuid references oyun.profiller(id) on delete set null, zaman timestamptz not null default clock_timestamp(), check (mod(bit - bas + 24, 24) between 1 and 10));
create index if not exists parti_gece_yapan on oyun.parti_gece(yapan);
alter table oyun.parti_gece enable row level security; revoke all on oyun.parti_gece from public, anon, authenticated;
create or replace function oyun.parti_gece_kilitli(p_parti bigint, t timestamptz) returns text language sql stable set search_path = '' as $f$
  /* kilitliyse açılış saati ("08.00"), değilse null. Kurultay ve parti seçimi günlerinde çalışmaz. */
  select lpad(g.bit::text, 2, '0') || '.00' from oyun.parti_gece g, lateral (select extract(hour from t at time zone 'Europe/Istanbul')::int h) s
  where g.parti_id = p_parti and g.acik and mod(s.h - g.bas + 24, 24) < mod(g.bit - g.bas + 24, 24)
    and not exists (select 1 from oyun.secimler x where x.tur in ('kurultay','mv_on','cb_on','bel_on') and (x.hedef_parti_id is null or x.hedef_parti_id = p_parti) and coalesce(x.sonuc ->> 'iptal', '') = ''
      and x.oy_bas < t + interval '12 hours' and coalesce(x.sonuc_at, x.oy_bit) > t - interval '12 hours') $f$;
create or replace function oyun.parti_gece_muaf(u uuid, p_parti bigint) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.partiler where id = p_parti and (gb = u or gb_vekil = u)) or exists (select 1 from oyun.parti_gby where parti_id = p_parti and user_id = u) or exists (select 1 from oyun.parti_sozcu where parti_id = p_parti and user_id = u) $f$;
select oyun_yonetim.yama('public.sohbet_yaz(text,text)', $a$perform oyun.yazabilir_mi(p, t);$a$,
$b$/*GECE_KILIDI_20261230*/ if p_kanal = 'parti' and p.parti_id is not null and oyun.parti_gece_kilitli(p.parti_id, t) is not null and not oyun.parti_gece_muaf(p.id, p.parti_id) then
    raise exception 'Parti sohbeti gece kilidinde. Saat %''e kadar yalnız okuyabilirsin.', oyun.parti_gece_kilitli(p.parti_id, t); end if;
  perform oyun.yazabilir_mi(p, t);$b$) where position('GECE_KILIDI_20261230' in pg_get_functiondef('public.sohbet_yaz(text,text)'::regprocedure)) = 0;
create or replace function public.parti_gece_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); g oyun.parti_gece; t timestamptz := oyun.simdi();
begin
  if p.parti_id is null then return null; end if; select * into g from oyun.parti_gece where parti_id = p.parti_id;
  return jsonb_build_object('acik', coalesce(g.acik, false), 'bas', coalesce(g.bas, 0), 'bit', coalesce(g.bit, 8), 'yetkili', oyun.teskilat_yonetici(p.id, p.parti_id),
    'kilitli', oyun.parti_gece_kilitli(p.parti_id, t), 'muaf', oyun.parti_gece_muaf(p.id, p.parti_id));
end $f$;
create or replace function public.parti_gece_ayar(p_acik boolean, p_bas integer, p_bit integer) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  if p.parti_id is null or not oyun.teskilat_yonetici(p.id, p.parti_id) then raise exception 'Gece kilidini genel başkan ya da teşkilattan sorumlu yardımcısı ayarlar.'; end if;
  if p_bas is null or p_bit is null or p_bas not between 0 and 23 or p_bit not between 0 and 23 or mod(p_bit - p_bas + 24, 24) not between 1 and 10 then raise exception 'Kilit en az 1, en çok 10 saat sürebilir.'; end if;
  insert into oyun.parti_gece(parti_id, acik, bas, bit, yapan, zaman) values (p.parti_id, coalesce(p_acik, false), p_bas, p_bit, p.id, t)
  on conflict (parti_id) do update set acik = excluded.acik, bas = excluded.bas, bit = excluded.bit, yapan = excluded.yapan, zaman = excluded.zaman;
  perform oyun.parti_yetki_log(p.parti_id, p.id, 'teskilat', 'sohbet_gece_kilidi', null, case when p_acik then format('%s.00 - %s.00', p_bas, p_bit) else 'kapatıldı' end);
  return public.parti_gece_durum();
end $f$;

/* ================= 16 · TAKİPÇİ ÇIKARMA ================= */
create table if not exists oyun.kursu_takip_yasak(sahip uuid not null references oyun.profiller(id) on delete cascade, takipci uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, primary key (sahip, takipci));
create index if not exists kursu_takip_yasak_t on oyun.kursu_takip_yasak(takipci);
alter table oyun.kursu_takip_yasak enable row level security; revoke all on oyun.kursu_takip_yasak from public, anon, authenticated;
select oyun_yonetim.yama('public.kursu_takip_et(text,boolean)', $a$if (select count(*) from oyun.kursu_takip where takipci = p.id$a$,
$b$if exists (select 1 from oyun.kursu_takip_yasak y where y.sahip = v_u and y.takipci = p.id) then raise exception 'Bu oyuncu takip isteğini kabul etmiyor.'; end if; /*TAKIPCI_CIKAR_20261230*/
    if (select count(*) from oyun.kursu_takip where takipci = p.id$b$);
create or replace function public.kursu_takipci_cikar(p_kad text, p_yasak boolean default false) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller := oyun.profil_bul(p_kad);
begin
  if h.id = p.id then raise exception 'Kendini çıkaramazsın.'; end if;
  delete from oyun.kursu_takip where takipci = h.id and takip_edilen = p.id;
  if p_yasak then insert into oyun.kursu_takip_yasak(sahip, takipci, zaman) values (p.id, h.id, oyun.simdi()) on conflict do nothing;
  elsif p_yasak is null then delete from oyun.kursu_takip_yasak where sahip = p.id and takipci = h.id; end if;
  return jsonb_build_object('tamam', true, 'takipci', (select count(*) from oyun.kursu_takip where takip_edilen = p.id));
end $f$;

/* ================= 21, 22 · İL BAŞKANI: İSTİFA VE ONAYLI ATAMA ================= */
create table if not exists oyun.il_baskan_teklif(id bigint generated always as identity primary key, parti_id bigint not null references oyun.partiler(id) on delete cascade, il_id smallint not null references oyun.iller(id),
  hedef uuid not null references oyun.profiller(id) on delete cascade, eden uuid references oyun.profiller(id) on delete set null, zaman timestamptz not null, son timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','dustu')), yanit_at timestamptz);
create unique index if not exists il_baskan_teklif_tek on oyun.il_baskan_teklif(parti_id, il_id, hedef) where durum = 'bekliyor';
create index if not exists il_baskan_teklif_hedef on oyun.il_baskan_teklif(hedef, durum); create index if not exists il_baskan_teklif_eden on oyun.il_baskan_teklif(eden); create index if not exists il_baskan_teklif_il on oyun.il_baskan_teklif(il_id);
alter table oyun.il_baskan_teklif enable row level security; revoke all on oyun.il_baskan_teklif from public, anon, authenticated;

-- Kabul edilince düşecek görev (kabul düğmesinin üstünde yazılır). parti_teskilat_gorev tetikleri bakan yardımcılığını düşürür.
create or replace function oyun.il_baskan_dusecek(u uuid) returns text language sql stable set search_path = '' as $f$
  select string_agg(x.ad, ', ') from (select coalesce(b.ad || ' Yardımcılığı', 'Bakan Yardımcılığı') ad from oyun.makam_yardimci y left join oyun.bakanliklar b on b.kod = y.bakanlik where y.user_id = u and y.tur = 'bakan' and y.bitis is null) x $f$;

-- Eski il_baskan_ata gövdesinin son kısmı: görev gerçekten burada başlar.
create or replace function oyun.il_baskan_ata_ic(p_parti bigint, p_il smallint, h uuid, p_yapan uuid, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare pa oyun.partiler; ilad text; yontem text := oyun.il_yontem(p_parti); eski uuid := oyun.il_baskani(p_parti, p_il); st text;
begin
  select * into pa from oyun.partiler where id = p_parti; select ad into ilad from oyun.iller where id = p_il;
  if yontem = 'secim' and exists (select 1 from oyun.il_baskanlik b where b.parti_id = pa.id and b.il_id = p_il and b.aktif and b.statu = 'secilmis') then raise exception 'Bu ilde kongrede seçilmiş bir il başkanı var.'; end if;
  st := case when yontem = 'atama' then 'atanmis' else 'gecici' end;
  if yontem = 'atama' then update oyun.il_kongre set durum = 'iptal', kapanis = t, sonuc = jsonb_build_object('neden', 'Genel merkez il başkanı atadı') where parti_id = pa.id and il_id = p_il and durum in ('aday', 'oy'); end if;
  perform oyun.il_baskan_yaz(pa.id, p_il, h, st, null, p_yapan, case when eski is not null then 'genel_merkez_degistirdi' end);
  if oyun.il_baskani(pa.id, p_il) is distinct from h then raise exception 'Görev başlatılamadı.'; end if;
  perform oyun.bildir(h, format(case when yontem = 'atama' then '🏛️ %s %s İl Başkanı oldun. İl Başkanlığı Masası artık senin: yönetim kurulunu kur, miting ve stant düzenle, açıklama yap, genel merkeze yaz.'
    else '🏛️ %s %s GEÇİCİ İl Başkanı oldun. İl başkanını kongre haftasında üyeler seçecek; aday olabilirsin. İl Başkanlığı Masası şimdiden senin.' end, pa.kisa, ilad), t);
  if eski is not null then perform oyun.bildir(eski, format('Genel merkez kararıyla %s il başkanlığın sona erdi; yerine %s görevlendirildi.', ilad, oyun.ilm_ad(h)), t); end if;
  perform oyun.olay('parti', format('%s %s İl Başkanlığına %s %s.', pa.kisa, ilad, oyun.ilm_ad(h), case when yontem = 'atama' then 'atandı' else 'geçici olarak görevlendirildi' end), p_il, pa.id, t);
  perform oyun.parti_yetki_log(pa.id, p_yapan, 'teskilat', 'il_baskani_atandi', null, format('il %s, %s (%s, kendi onayıyla)', p_il, oyun.kad(h), st));
end $f$;

select oyun_yonetim.yama('public.il_baskan_ata(integer,text)', $a$st := case when yontem = 'atama' then 'atanmis' else 'gecici' end;$a$,
$b$/*IL_BASKAN_TEKLIF_20261230*/ if h.id <> p.id then
    update oyun.il_baskan_teklif set durum = 'dustu', yanit_at = t where parti_id = pa.id and il_id = p_il and durum = 'bekliyor' and son <= t;
    if exists (select 1 from oyun.il_baskan_teklif where parti_id = pa.id and il_id = p_il and hedef = h.id and durum = 'bekliyor') then raise exception '% için teklif zaten gönderildi, cevabı bekleniyor.', oyun.ilm_ad(h.id); end if;
    if exists (select 1 from oyun.il_baskanlik ib where ib.parti_id = pa.id and ib.il_id = p_il and ib.user_id = h.id and not ib.aktif and ib.bitis_neden like 'istifa%' and ib.bitis > t - interval '24 hours') then raise exception '% bu görevden yeni istifa etti; 24 saat geçmeden aynı ile yeniden önerilemez.', oyun.ilm_ad(h.id); end if;
    if (select count(*) from oyun.il_baskan_teklif where parti_id = pa.id and il_id = p_il and durum = 'bekliyor') >= 3 then raise exception 'Bu il için cevap bekleyen 3 teklif var. Biri sonuçlanınca yenisini gönderebilirsin.'; end if;
    insert into oyun.il_baskan_teklif(parti_id, il_id, hedef, eden, zaman, son) values (pa.id, p_il, h.id, p.id, t, t + interval '48 hours');
    perform oyun.bildir(h.id, format('🏛️ %s sana %s İl Başkanlığını teklif etti. Kabul edersen görevin başlar. 48 saat içinde cevap ver: Parti › İl Başkanlığı.', pa.kisa, ilad), t);
    perform oyun.parti_yetki_log(pa.id, p.id, 'teskilat', 'il_baskani_teklif', null, format('il %s, %s', p_il, h.kad));
    return public.il_masa(pa.id, p_il) || jsonb_build_object('teklif_gitti', oyun.ilm_ad(h.id));
  end if;
  st := case when yontem = 'atama' then 'atanmis' else 'gecici' end;$b$) where position('IL_BASKAN_TEKLIF_20261230' in pg_get_functiondef('public.il_baskan_ata(integer,text)'::regprocedure)) = 0;

create or replace function public.il_baskan_tekliflerim() returns jsonb language sql stable security definer set search_path = '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'parti', pa.ad, 'kisa', pa.kisa, 'il', i.ad, 'eden', oyun.gorunen_ad(x.eden), 'son', x.son, 'dusecek', oyun.il_baskan_dusecek(x.hedef)) order by x.zaman desc), '[]'::jsonb)
  from oyun.il_baskan_teklif x join oyun.partiler pa on pa.id = x.parti_id and not pa.kapali join oyun.profiller p on p.id = x.hedef and p.parti_id = x.parti_id join oyun.iller i on i.id = x.il_id
  where x.hedef = auth.uid() and x.durum = 'bekliyor' and x.son > oyun.simdi() $f$;
create or replace function public.il_baskan_teklif_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); x oyun.il_baskan_teklif; t timestamptz := oyun.simdi(); ilad text; kisi uuid;
begin
  select * into x from oyun.il_baskan_teklif where id = p_id and hedef = p.id; if x.id is null then raise exception 'Teklif bulunamadı.'; end if;
  perform 1 from oyun.partiler where id = x.parti_id for update; select * into x from oyun.il_baskan_teklif where id = p_id for update;
  if x.durum <> 'bekliyor' or x.son <= t then raise exception 'Bu teklifin süresi dolmuş.'; end if;
  select ad into ilad from oyun.iller where id = x.il_id;
  if coalesce(p_kabul, false) then
    if p.parti_id is distinct from x.parti_id then raise exception 'Bu partinin üyesi değilsin.'; end if;
    if p.il_id <> x.il_id then raise exception 'İl başkanı görev yapacağı ilde oturmalı. Teklif % için.', ilad; end if;
    perform oyun.il_baskan_ata_ic(x.parti_id, x.il_id, p.id, coalesce(x.eden, p.id), t);
    for kisi in update oyun.il_baskan_teklif set durum = 'dustu', yanit_at = t where parti_id = x.parti_id and il_id = x.il_id and durum = 'bekliyor' and id <> x.id returning hedef loop
      perform oyun.bildir(kisi, format('%s İl Başkanlığı teklifin sona erdi, görevi başka bir üye üstlendi.', ilad), t); end loop;
  end if;
  update oyun.il_baskan_teklif set durum = case when p_kabul then 'kabul' else 'ret' end, yanit_at = t where id = x.id;
  if x.eden is not null then perform oyun.bildir(x.eden, format('%s, %s İl Başkanlığı teklifini %s.', oyun.gorunen_ad(p.id), ilad, case when p_kabul then 'kabul etti' else 'geri çevirdi' end), t); end if;
  return public.il_baskan_tekliflerim();
end $f$;

create or replace function public.il_baskan_istifa(p_not text default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); g oyun.parti_teskilat_gorev; pa oyun.partiler; t timestamptz := oyun.simdi(); ilad text; nt text; v_st text; kisi uuid;
begin
  select * into g from oyun.parti_teskilat_gorev where user_id = p.id and aktif limit 1; if g.parti_id is null then raise exception 'İl başkanı değilsin.'; end if;
  select * into pa from oyun.partiler where id = g.parti_id for update; select ad into ilad from oyun.iller where id = g.il_id;
  select statu into v_st from oyun.il_baskanlik where parti_id = g.parti_id and il_id = g.il_id and user_id = p.id and aktif limit 1;
  nt := nullif(btrim(coalesce(p_not, '')), ''); if nt is not null then nt := oyun.metin_temizle(nt, 200); end if;
  perform oyun.il_baskan_yaz(g.parti_id, g.il_id, null, null, null, p.id, 'istifa' || coalesce(': ' || nt, ''));
  perform oyun.parti_yetki_log(g.parti_id, p.id, 'teskilat', 'il_baskani_istifa', null, format('il %s%s', g.il_id, coalesce(': ' || nt, '')));
  perform oyun.olay('parti', format('%s %s İl Başkanı %s görevinden istifa etti.', pa.kisa, ilad, oyun.ilm_ad(p.id)), g.il_id, pa.id, t);
  for kisi in select pa.gb where pa.gb is not null and pa.gb <> p.id union select y.user_id from oyun.parti_gby y where y.parti_id = pa.id and y.user_id <> p.id and oyun.gby_yetkili(y.user_id, pa.id, 'teskilat') loop
    perform oyun.bildir(kisi, format('%s İl Başkanı %s görevinden istifa etti.%s', ilad, oyun.ilm_ad(p.id), coalesce(' Notu: "' || nt || '"', '')), t); end loop;
  if v_st = 'secilmis' and oyun.il_yontem(pa.id) = 'secim' then perform oyun.il_kongre_ac_ic(pa.id, g.il_id, 'olaganustu', p.id); end if;
  return jsonb_build_object('tamam', true, 'il', ilad, 'kongre', v_st = 'secilmis' and oyun.il_yontem(pa.id) = 'secim');
end $f$;

-- Meydan'daki "Seni bekleyenler" satırı
select oyun_yonetim.yama('oyun.bekleyen_islerim_asil()', $a$ cb := exists(select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'cb' and m.bit is null);$a$,
$b$ /*IL_TEKLIF_IS_20261230*/ l := l || coalesce((select jsonb_agg(jsonb_build_object('tur', 'il_teklif', 'oncelik', 1, 'baslik', (select ad from oyun.iller where id = x.il_id) || ' İl Başkanlığı teklifi',
    'alt', 'Kabul et ya da geri çevir', 'bit', x.son, 'id', x.id, 'git', 'il_teklif')) from oyun.il_baskan_teklif x where x.hedef = p.id and x.durum = 'bekliyor' and x.son > t and x.parti_id = p.parti_id), '[]'::jsonb);
 cb := exists(select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'cb' and m.bit is null);$b$) where position('IL_TEKLIF_IS_20261230' in pg_get_functiondef('oyun.bekleyen_islerim_asil()'::regprocedure)) = 0;

/* ================= 35 · REDDEDİLEN TEKLİF 14 / 30 GÜN =================
   Meclis'in reddettiği birebir aynı teklif: ilk retten sonra 14, ikinci ve sonrakinde 30 gün. Düşen/kadük olan için eski 7 gün sürer. Genel seçimden önceki retler sayılmaz. */
create or replace function oyun.kanun_ret_bekleme(p_konu text, p_deger text, t timestamptz, out no bigint, out baslik text, out bitis timestamptz, out kacinci int) language sql stable set search_path = '' as $f$
  with s as (select max(oy_bas) z from oyun.secimler where tur = 'mv' and not coalesce(ara, false) and durum in ('sonuclandi','tamam') and coalesce(sonuc ->> 'iptal', '') = '' and oy_bas < t),
   r as (select coalesce(k.no, k.id) no, k.baslik, coalesce(k.sonuc_at, k.oy_bit) z, k.durum from oyun.kanunlar k, s where k.durum in ('ret','dustu','kaduk','aym_iptal')
     and coalesce(k.sonuc_at, k.oy_bit) > greatest(t - interval '60 days', coalesce(s.z, '-infinity')) and oyun.kanun_konu(k.tur, k.baslik, k.veri) = p_konu and oyun.kanun_deger(k.veri)::text = p_deger),
   n as (select count(*) filter (where durum = 'ret')::int n from r)
  select r.no, r.baslik, r.z + case when r.durum <> 'ret' then interval '7 days' when n.n >= 2 then interval '30 days' else interval '14 days' end, n.n from r, n order by 3 desc limit 1 $f$;
select oyun_yonetim.yama('oyun.kanun_teklif_denetim()', $a$  -- Bütçe (Anayasa gereği Cumhurbaşkanı sunar) kotaya tabi değil$a$,
$b$  /*RET_BEKLEME_20261230*/ select * into ex from oyun.kanun_ret_bekleme(konu, oyun.kanun_deger(new.veri)::text, new.teklif_at);
  if ex.no is not null and ex.bitis > new.teklif_at then
    raise exception 'Aynı içerikteki teklif (#% "%") Meclis''te kabul edilmedi. % tarihine kadar yeniden verilemez. (İlk retten sonra 14, ikinciden sonra 30 gün beklenir.)', ex.no, ex.baslik, to_char(ex.bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
  end if;

  -- Bütçe (Anayasa gereği Cumhurbaşkanı sunar) kotaya tabi değil$b$);

/* ================= 36 · FEZLEKE KURASI =================
   Şikâyet edenin ve hakkında dosya olanın partisinden kimse seçilmez; bir partiden en çok 2 üye. Yeterli vekil kalmazsa önce ikinci kural, sonra birinci kural esner. */
create or replace function oyun.mvf_kura(p_hedef uuid, p_yazan uuid, t timestamptz) returns table(user_id uuid, parti_id bigint) language sql volatile set search_path = '' as $f$
  with a as (select k.user_id, p.parti_id, (p.son_gorulme > t - interval '3 days') aktif, random() z,
      (p.parti_id is not null and p.parti_id in (select x.parti_id from oyun.profiller x where x.id in (p_hedef, p_yazan) and x.parti_id is not null)) taraf
    from oyun.mvf_karma(p_hedef) k join oyun.profiller p on p.id = k.user_id where k.user_id <> p_hedef and k.user_id is distinct from p_yazan),
   b as (select a.*, row_number() over (partition by coalesce(a.parti_id::text, a.user_id::text) order by a.aktif desc nulls last, a.z) sr from a)
  select b.user_id, b.parti_id from b order by b.taraf, (b.sr > 2), b.aktif desc nulls last, b.z limit 5 $f$;
select oyun_yonetim.yama('oyun.mvf_ilerlet(bigint,timestamptz)', r.eski, $b$select f.id, 'hazirlik', q.user_id, q.parti_id from oyun.mvf_kura(f.hedef, f.yazan, t) q on conflict do nothing; /*KURA_PARTI_20261230*/$b$)
 from (select (regexp_match(pg_get_functiondef('oyun.mvf_ilerlet(bigint,timestamptz)'::regprocedure), $r$select f\.id, 'hazirlik', q\.user_id, q\.parti_id from \(select k\.user_id.*?limit 5\) q on conflict do nothing;$r$))[1] eski) r where r.eski is not null;

/* ================= 37 · GRUP BAŞKANVEKİLLERİ EN ÖNDE =================
   Salon haritasına "g" işareti; koltuğu telefon yerleştirir (meclis_salonu.js). */
select oyun_yonetim.yama('public.gk_salon_harita()', $a$jsonb_build_object('m', v.mk, 'k', v.kad, 'a', v.ad, 'p', nullif(v.pid, 0), 'i', v.il)$a$,
$b$jsonb_build_object('m', v.mk, 'k', v.kad, 'a', v.ad, 'p', nullif(v.pid, 0), 'i', v.il) || case when exists (select 1 from oyun.makamlar gb where gb.user_id = v.user_id and gb.tur = 'grup_bskv' and gb.bit is null) then '{"g":1}'::jsonb else '{}'::jsonb end /*GRUP_BSKV_ONDE*/$b$);

/* ================= 39 · ESKİ DAVALARI NUMARAYLA YA DA ADLA ARAMA ================= */
select oyun_yonetim.yama('oyun.adliye_durum_asil()', r.eski, $b$from (select * from oyun.adliye_davalar x where case when coalesce(current_setting('oyun.dava_ara', true), '') <> '' then x.id = any(string_to_array(current_setting('oyun.dava_ara', true), ',')::bigint[]) /*DAVA_ARA_20261230*/
        else (x.id in (select id from oyun.adliye_davalar order by id desc limit 100) or x.durum = 'acik' or not coalesce(x.kesin, false) or x.davaci = p.id or x.davali = p.id) end /*KENDI_DAVALARIM_20261230*/) d$b$)
 from (select (regexp_match(pg_get_functiondef('oyun.adliye_durum_asil()'::regprocedure), $r$from \(select \* from oyun\.adliye_davalar x where x\.id in \(select id from oyun\.adliye_davalar order by id desc limit 100\).*?/\*KENDI_DAVALARIM_20261230\*/\) d$r$))[1] eski) r where r.eski is not null;
create or replace function public.adliye_dava_ara(p_q text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); s text := btrim(coalesce(p_q, '')); l bigint[]; r jsonb;
begin
  if s ~ '^#?[0-9]{1,9}$' then l := array(select id from oyun.adliye_davalar where id = ltrim(s, '#')::bigint);
  else
    if char_length(s) < 3 then raise exception 'Dava numarasını ya da en az 3 harf yaz.'; end if;
    s := '%' || replace(replace(replace(lower(translate(s, 'İIŞĞÜÖÇ', 'iışğüöç')), '\', ''), '%', ''), '_', '') || '%';
    l := array(select d.id from oyun.adliye_davalar d where exists (select 1 from oyun.profiller x where x.id in (d.davaci, d.davali) and (lower(x.kad) like s or lower(translate(coalesce(x.ad_soyad, ''), 'İIŞĞÜÖÇ', 'iışğüöç')) like s)) order by d.id desc limit 12);
  end if;
  if cardinality(l) = 0 then return '[]'::jsonb; end if;
  perform set_config('oyun.dava_ara', array_to_string(l, ','), true); r := oyun.adliye_durum_asil(); perform set_config('oyun.dava_ara', '', true);
  return coalesce(r -> 'davalar', '[]'::jsonb);
end $f$;

/* ================= 57 · KİTAP SATIŞ DÖKÜMÜ ================= */
create or replace function public.kitap_satis_dokum(p_id bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.uc_kitap; g timestamptz := date_trunc('day', oyun.simdi() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul';
begin
  select * into k from oyun.uc_kitap where id = p_id; if k.id is null then raise exception 'Kitap bulunamadı.'; end if;
  if k.yazar <> p.id and not oyun.sirket_yonetici_mi(k.yayinevi, p.id) and not exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = k.yayinevi and o.user_id = p.id) then raise exception 'Bu dökümü kitabın yazarı ve yayınevi görür.'; end if;
  return (select jsonb_build_object('baslik', k.baslik, 'bugun_oyuncu', coalesce(sum(adet) filter (where alici is not null and zaman >= g), 0), 'bugun_npc', coalesce(sum(adet) filter (where alici is null and zaman >= g), 0),
    'bugun_telif', round(coalesce(sum(telif) filter (where zaman >= g), 0)), 'oyuncu', coalesce(sum(adet) filter (where alici is not null), 0), 'npc', coalesce(sum(adet) filter (where alici is null), 0), 'telif', round(coalesce(sum(telif), 0)))
    from oyun.uc_kitap_satis where kitap_id = k.id);
end $f$;

do $y$ declare r record; begin
  for r in select p.oid::regprocedure f, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace where (n.nspname = 'public' and p.proname in ('bildirim_ayar_kaydet','pazar_tasi_iller','sohbet_ustlerim','sohbet_ust_ayarla','sohbet_davetlerim','sohbet_ekim','sohbet_davet_yanit','sohbet_davet_tercih',
     'parti_gece_durum','parti_gece_ayar','kursu_takipci_cikar','il_baskan_tekliflerim','il_baskan_teklif_yanit','il_baskan_istifa','adliye_dava_ara','kitap_satis_dokum'))
     or (n.nspname = 'oyun' and p.proname in ('bildirim_turu','parti_gece_kilitli','parti_gece_muaf','il_baskan_dusecek','il_baskan_ata_ic','kanun_ret_bekleme','mvf_kura')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f); if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.f); end if;
  end loop; end $y$;
