-- =====================================================================
--  04.12.2026 · 2026.12.04-2  ÖĞRETİCİ GÖREVLER ("Oyunu öğren" görev zinciri)
--  İstek (Ercan): "Yeni başlayan oyuncular oyunu anlamıyor; onları yönlendiren tutorial tarzı yeni görevler ve
--  neyin nerede olduğunu gösteren karşılamalar ekleyelim."
--  · İlk adımların (maaş, portre, selam, partiler, ek iş, anket, oy) DEVAMI: 4 bölüm × 4-5 görev.
--    Her görev oyunun bir köşesini açtırır; ekranda "Göster" düğmesi oyuncuyu adım adım (ışıklı) oraya götürür.
--  · Görev türleri: 'ziyaret' (ekranı açmak; istemci ogretici_isaretle ile yazar, kod sunucudaki katalogla doğrulanır)
--    ve 'eylem' (sunucu tablolardan doğrular: miting, ek iş, banka, Kürsü, takip, özel mesaj).
--  · Bölüm ödülü: zorunlu görevler bitince oyuncu "Ödülü al" der; ayar tablosundan (varsayılan 2.500 ₺ + 1 kıdem).
--    Toplam 4 bölüm = 10.000 ₺ + 4 kıdem. Çift ödeme kilidi: oyun.ogretici_odul birincil anahtarı (user_id, bolum).
--  · Kapsam: hesabın ilk `gun` günü (varsayılan 30). Daha eski hesapta ya da 4 ödül alınmışsa hiçbir tablo taranmaz.
--  · Yük (binlerce oyuncu): okuma Gündem'den 60 sn önbellekle; tüm "eylem" denetimleri dizinli exists.
-- =====================================================================

create table if not exists oyun.ogretici_ayar (
  id boolean primary key default true check (id),
  aktif boolean not null default true,
  gun integer not null default 30 check (gun between 1 and 365),
  odul_tl numeric not null default 2500 check (odul_tl >= 0),
  odul_kidem numeric not null default 1 check (odul_kidem >= 0)
);
insert into oyun.ogretici_ayar (id) values (true) on conflict (id) do nothing;
alter table oyun.ogretici_ayar enable row level security;

create table if not exists oyun.ogretici_odul (
  user_id uuid not null,
  bolum smallint not null check (bolum between 1 and 9),
  zaman timestamptz not null default now(),
  tutar numeric not null default 0,
  kidem numeric not null default 0,
  primary key (user_id, bolum)
);
alter table oyun.ogretici_odul enable row level security;

-- "Bir mitinge katıl" denetimi için (miting_katilim'in birincil anahtarı miting_id ile başlıyor)
create index if not exists miting_katilim_user_idx on oyun.miting_katilim (user_id);

-- Katalog: tek yerde. (kod, bolum, sira, tur, zorunlu, ad, nerede)
create or replace function oyun.ogretici_katalog()
returns table (kod text, bolum smallint, sira smallint, tur text, zorunlu boolean, ad text, nerede text)
language sql immutable
set search_path to ''
as $function$
  select * from (values
    ('sandik',  1::smallint, 1::smallint, 'ziyaret', true,  'Sandık''ı aç: seçim takvimi ve sonuçlar', 'Gündem''in en üstündeki Sandık kartına dokun. Açık sandıklar, başvuru tarihleri ve sonuçlanan seçimler burada.'),
    ('sonuc',   1, 2, 'ziyaret', true,  'Bir seçimin sonucunu incele', 'Sandık › Sonuçlananlar › "Sonuçlar ›". İl il oylar, kazananlar ve katılım burada görünür.'),
    ('meclis',  1, 3, 'ziyaret', true,  'Meclis''te sandalye dağılımına bak', 'Alt menüde ortadaki Menü › Meclis. Hangi partinin kaç vekili var, Meclis Başkanı kim, il il vekiller.'),
    ('aday',    1, 4, 'ziyaret', true,  'Aday Vitrini''ne göz at', 'Menü › Aday Vitrini. Partilerin il il milletvekili adayları ve tanıtımları; sen de ileride burada olabilirsin.'),
    ('miting',  1, 5, 'eylem',   false, 'Bir mitinge katıl', 'Gündem''de "Mitingler" bölümünde süren mitinge katıl. Katılım +0,5 kıdem getirir. Miting yoksa sonra dene.'),
    ('devlet',  2, 1, 'ziyaret', true,  'Devlet''te ülkeyi kimin yönettiğine bak', 'Alt menüde Devlet. Cumhurbaşkanı, kabine, bakanlıklar, kanunlar ve Resmî Gazete.'),
    ('harita',  2, 2, 'ziyaret', true,  'Türkiye haritasında illeri incele', 'Menü › Türkiye. 81 ilin belediye başkanları, oy dağılımı ve oyuncu sayıları.'),
    ('adliye',  2, 3, 'ziyaret', true,  'Adliye''yi tanı', 'Menü › Adliye. Davalar, mahkeme kararları, istinaf, baro ve avukatlar.'),
    ('dernek',  2, 4, 'ziyaret', true,  'Dernekleri incele', 'Menü › Dernekler. Dernekler protesto, basın açıklaması ve bağış kampanyası yapar; üye olabilir ya da kurabilirsin.'),
    ('kurallar',2, 5, 'ziyaret', true,  'Oyun kurallarını oku', 'Menü › Nasıl yapılır? › Kurallar. Nelerin yasak olduğunu bilmek hesabını korur.'),
    ('hayat',   3, 1, 'ziyaret', true,  'Hayat''ta maaşını ve kıdemini gör', 'Menü › Hayat. Maaşın, kıdemin, statün ve ek işlerin. Kıdem arttıkça maaşın ve hakların artar.'),
    ('tarife',  3, 2, 'ziyaret', true,  'Şirket türlerini ve kurma şartlarını öğren', 'Ekonomi › Fiyat Tarifesi. Hangi statüde hangi şirketi kurabilirsin, kuruluş sermayesi ne kadar, getiri nasıl hesaplanır.'),
    ('ekonomi', 3, 3, 'ziyaret', true,  'Ekonomi''de şirketlere ve piyasaya bak', 'Alt menüde Ekonomi. Şirketlerim, diğer şirketler, ticaret, bankalar ve borsa sekmeleri.'),
    ('ek_is3',  3, 4, 'eylem',   true,  '3 ek iş tamamla', 'Gündem''deki Ek İşler. Günde 5 hakkın var, gece 00.00''da yenilenir. En hızlı para kaynağın.'),
    ('banka',   3, 5, 'eylem',   false, 'Bankaya para yatır', 'Menü › Mobil Şube. Vadesiz hesaba para koy; faiz kazanır ve maaşın bankaya yatabilir.'),
    ('kursu',   4, 1, 'eylem',   true,  'Kürsü''de ilk paylaşımını yap', 'Menü › Kürsü (oyunun sosyal ağı). Görüşünü yaz; siyasetçiler ve seçmenler burada konuşuyor.'),
    ('takip',   4, 2, 'eylem',   true,  'Kürsü''de bir oyuncuyu takip et', 'Kürsü''de bir paylaşımın sahibine dokun › Takip et. Takip ettiklerinin paylaşımları akışında öne çıkar.'),
    ('ozel',    4, 3, 'eylem',   true,  'Bir oyuncuya özel mesaj gönder', 'Alt menüde Sohbet › Özel › Yeni mesaj. Pazarlık, ittifak ve kabine kulislerde yapılır.'),
    ('basin',   4, 4, 'ziyaret', true,  'Gazeteleri oku', 'Menü › Gazeteler ve Dergiler. Oyuncuların çıkardığı gazeteler; sen de köşe yazarı olabilirsin.'),
    ('yardim',  4, 5, 'ziyaret', true,  '"Nasıl yapılır?" ekranını aç', 'Menü''nün en üstündeki "Nasıl yapılır? · Nerede ne var?". Aradığını yaz; seni oraya götürür.')
  ) as k(kod, bolum, sira, tur, zorunlu, ad, nerede)
$function$;

create or replace function oyun.ogretici_bolum_adi(b smallint)
returns text language sql immutable set search_path to ''
as $function$ select case b when 1 then 'Seçimler ve sandık' when 2 then 'Devlet ve hukuk' when 3 then 'Para ve ekonomi' when 4 then 'Toplum ve medya' else '' end $function$;

-- Görev durumları (yalnız kapsamdaki hesap için çağrılır)
create or replace function oyun.ogretici_tamam(p oyun.profiller)
returns jsonb
language plpgsql stable security definer
set search_path to ''
as $function$
declare z jsonb := coalesce(p.rehber->'gorev', '[]'::jsonb);
begin
  return jsonb_build_object(
    'sandik', z ? 'sandik', 'sonuc', z ? 'sonuc', 'meclis', z ? 'meclis', 'aday', z ? 'aday',
    'miting', exists (select 1 from oyun.miting_katilim m where m.user_id = p.id),
    'devlet', z ? 'devlet', 'harita', z ? 'harita', 'adliye', z ? 'adliye', 'dernek', z ? 'dernek', 'kurallar', z ? 'kurallar',
    'hayat', z ? 'hayat', 'tarife', z ? 'tarife', 'ekonomi', z ? 'ekonomi',
    'ek_is3', (select count(*) from (select 1 from oyun.ek_is_kayit k where k.user_id = p.id and k.odendi_at is not null limit 3) x) >= 3,
    'banka', exists (select 1 from oyun.banka_musteri b where b.user_id = p.id and b.vadesiz > 0)
             or exists (select 1 from oyun.banka_mevduat m where m.user_id = p.id),
    'kursu', exists (select 1 from oyun.akis a where a.user_id = p.id),
    'takip', exists (select 1 from oyun.kursu_takip k where k.takipci = p.id),
    'ozel', exists (select 1 from oyun.ozel o where o.gonderen = p.id),
    'basin', z ? 'basin', 'yardim', z ? 'yardim');
end $function$;

create or replace function public.ogretici_durum()
returns jsonb
language plpgsql security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.ogretici_ayar; d jsonb; alinan smallint[]; bolumler jsonb;
begin
  select * into a from oyun.ogretici_ayar where id;
  if p.id is null or not coalesce(a.aktif, false) or p.olusturma <= t - make_interval(days => a.gun) then
    return jsonb_build_object('aktif', false);
  end if;
  select coalesce(array_agg(o.bolum), '{}') into alinan from oyun.ogretici_odul o where o.user_id = p.id;
  if (select count(distinct k.bolum) from oyun.ogretici_katalog() k) <= coalesce(array_length(alinan, 1), 0) then
    return jsonb_build_object('aktif', false, 'bitti', true);
  end if;
  d := oyun.ogretici_tamam(p);
  select jsonb_agg(jsonb_build_object('no', b.bolum, 'ad', oyun.ogretici_bolum_adi(b.bolum),
      'odul_alindi', b.bolum = any(alinan),
      'hazir', not (b.bolum = any(alinan)) and not exists (select 1 from oyun.ogretici_katalog() k where k.bolum = b.bolum and k.zorunlu and not (d->>k.kod)::boolean),
      'gorevler', (select jsonb_agg(jsonb_build_object('kod', k.kod, 'ad', k.ad, 'nerede', k.nerede, 'tur', k.tur, 'zorunlu', k.zorunlu, 'tamam', (d->>k.kod)::boolean) order by k.sira)
                   from oyun.ogretici_katalog() k where k.bolum = b.bolum)) order by b.bolum)
    into bolumler
    from (select distinct k.bolum from oyun.ogretici_katalog() k) b;
  return jsonb_build_object('aktif', true, 'bolumler', bolumler, 'odul_tl', a.odul_tl, 'odul_kidem', a.odul_kidem,
    'bitis', p.olusturma + make_interval(days => a.gun), 'gizli', coalesce(p.rehber, '{}'::jsonb) ? 'gorev_gizle');
end $function$;

-- Ziyaret görevini işaretle (yalnız katalogdaki 'ziyaret' kodları) ya da kartı gizle/göster.
create or replace function public.ogretici_isaretle(p_kod text)
returns jsonb
language plpgsql security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); a text := lower(btrim(coalesce(p_kod, ''))); r jsonb;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  r := coalesce(p.rehber, '{}'::jsonb);
  if a = 'gizle' then r := r || jsonb_build_object('gorev_gizle', oyun.simdi());
  elsif a = 'goster' then r := r - 'gorev_gizle';
  elsif exists (select 1 from oyun.ogretici_katalog() k where k.kod = a and k.tur = 'ziyaret') then
    if coalesce(r->'gorev', '[]'::jsonb) ? a then return jsonb_build_object('tamam', true); end if;
    r := jsonb_set(r, '{gorev}', coalesce(r->'gorev', '[]'::jsonb) || to_jsonb(a));
  else
    raise exception 'Geçersiz görev.';
  end if;
  update oyun.profiller set rehber = r where id = p.id and rehber is distinct from r;
  return jsonb_build_object('tamam', true);
end $function$;

create or replace function public.ogretici_odul_al(p_bolum integer)
returns jsonb
language plpgsql security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.ogretici_ayar; d jsonb; k numeric := 0;
begin
  select * into a from oyun.ogretici_ayar where id;
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if not coalesce(a.aktif, false) then raise exception 'Öğretici görevler şu an kapalı.'; end if;
  if p.olusturma <= t - make_interval(days => a.gun) then raise exception 'Öğretici görev ödülleri hesabın ilk % gününde alınabilir.', a.gun; end if;
  if p.yasakli then raise exception 'Hesabın kısıtlı.'; end if;
  if not exists (select 1 from oyun.ogretici_katalog() c where c.bolum = p_bolum) then raise exception 'Böyle bir bölüm yok.'; end if;
  d := oyun.ogretici_tamam(p);
  if exists (select 1 from oyun.ogretici_katalog() c where c.bolum = p_bolum and c.zorunlu and not (d->>c.kod)::boolean) then
    raise exception 'Önce bu bölümün görevlerini tamamla (isteğe bağlı olanlar hariç).'; end if;
  insert into oyun.ogretici_odul (user_id, bolum, zaman, tutar, kidem) values (p.id, p_bolum, t, a.odul_tl, a.odul_kidem) on conflict do nothing;
  if not found then raise exception 'Bu bölümün ödülünü zaten aldın.'; end if;
  if a.odul_tl > 0 then
    perform oyun.para_islem(p.id, a.odul_tl, 'ogretici_odul', format('Öğretici görevler · %s. bölüm: %s', p_bolum, oyun.ogretici_bolum_adi(p_bolum::smallint)), t);
  end if;
  if a.odul_kidem > 0 then
    perform oyun.cuzdanim(p.id);
    update oyun.cuzdan set kidem = kidem + a.odul_kidem where user_id = p.id;
    k := a.odul_kidem;
  end if;
  return jsonb_build_object('tamam', true, 'odul_tl', a.odul_tl, 'kidem', k, 'para', (select c.para from oyun.cuzdan c where c.user_id = p.id));
end $function$;

revoke all on function public.ogretici_durum() from public, anon;
revoke all on function public.ogretici_isaretle(text) from public, anon;
revoke all on function public.ogretici_odul_al(integer) from public, anon;
revoke all on function oyun.ogretici_tamam(oyun.profiller) from public, anon, authenticated;
grant execute on function public.ogretici_durum() to authenticated;
grant execute on function public.ogretici_isaretle(text) to authenticated;
grant execute on function public.ogretici_odul_al(integer) to authenticated;
