-- =====================================================================
--  20.12.2026 · KIDEM YÜKSELDİKÇE KAZANÇ AZALIR (Ercan: "Kıdem puanı yükseldikçe yenisini kazanmak daha zor olsun")
--  Her kıdem artışı, oyuncunun o anki kıdem puanına (cüzdan kıdemi + 3 × oy) göre çarpanla işlenir:
--   • 0–29 (Yeni Gelen, Vatandaş) tam · 30–74 %75 · 75–149 %50 · 150–299 %30 · 300+ %20
--  Oranlar oyun.kidem_carpan tablosundan değiştirilebilir. Düşüşler (cezalar) etkilenmez.
--  Ceza iadeleri, itiraz iadeleri ve yönetici/portal kıdem işlemleri tam işlenir (oyun.kidem_ham bayrağı).
--  Mevcut kıdemlere dokunulmaz; yalnız bundan sonraki kazançlara uygulanır.
-- =====================================================================

create table if not exists oyun.kidem_carpan(
  alt numeric primary key,
  carpan numeric not null check (carpan > 0 and carpan <= 1),
  aciklama text
);
insert into oyun.kidem_carpan(alt, carpan, aciklama) values
 (0,   1.00, 'Yeni Gelen / Vatandaş (0-29): tam kazanç'),
 (30,  0.75, 'Saygın Vatandaş (30-74)'),
 (75,  0.50, 'Kanaat Önderi (75-149)'),
 (150, 0.30, 'Duayen (150-299)'),
 (300, 0.20, 'Yaşayan Efsane (300+)')
on conflict (alt) do nothing;
alter table oyun.kidem_carpan enable row level security;

create or replace function oyun.kidem_artis_carpani(k numeric)
returns numeric language sql stable set search_path to '' as $$
  select coalesce((select c.carpan from oyun.kidem_carpan c where c.alt <= coalesce(k,0) order by c.alt desc limit 1), 1)
$$;

create or replace function oyun.kidem_azalan_tg()
returns trigger language plpgsql set search_path to '' as $$
declare taban numeric; m numeric;
begin
  if coalesce(current_setting('oyun.kidem_ham', true), '') = '1' then return new; end if;
  taban := coalesce(old.kidem, 0) + 3 * ((select count(*) from oyun.oylar where secmen = old.user_id)
                                        + (select count(*) from oyun.referandum_katilim where secmen = old.user_id));
  m := oyun.kidem_artis_carpani(taban);
  if m < 1 then
    new.kidem := old.kidem + (new.kidem - old.kidem) * m;
  end if;
  return new;
end $$;

drop trigger if exists kidem_azalan on oyun.cuzdan;
create trigger kidem_azalan before update of kidem on oyun.cuzdan
  for each row when (new.kidem > old.kidem) execute function oyun.kidem_azalan_tg();

-- İadeler ve yönetici işlemleri tam miktarla işlensin (çarpan uygulanmasın)
do $do$
declare r record; d text;
begin
  for r in select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace
           where (n.nspname, p.proname) in (('oyun','kidem_ceza_iade'),('public','icisleri_itiraz_karar'),('public','icisleri_itiraz'),
                                            ('public','yk_kidem'),('public','yk_kidem_ceza_iade'),('oyun','yp_uy_oyuncu_kidem'))
  loop
    d := pg_get_functiondef(r.oid);
    if d !~ 'oyun.kidem_ham' then
      d := regexp_replace(d, '(?i)\mbegin\M', E'BEGIN\n  perform pg_catalog.set_config(''oyun.kidem_ham'', ''1'', true);');
      execute d;
    end if;
  end loop;
end $do$;

-- Fiyat Tarifesi › statü merdiveni: her basamakta "Kıdem kazancı: %…" satırı (mağaza güncellemesi gerekmez)
do $do$
declare d text; eski text := $q$'acilan', coalesce((select jsonb_agg(e ->> 1) from jsonb_array_elements(kilitler) e where oyun.tf(e ->> 0)::int = i), '[]'::jsonb)$q$;
begin
  d := pg_get_functiondef('oyun.fiyat_tarifesi_asil'::regproc);
  if strpos(d, 'KIDEM_AZALAN') = 0 and strpos(d, eski) > 0 then
    d := replace(d, eski, $q$'acilan', /*KIDEM_AZALAN*/ jsonb_build_array(case when oyun.kidem_artis_carpani(oyun.statu_esik(i)) >= 1 then 'Kıdem kazancı: tam'
             else 'Kıdem kazancı: %' || round(oyun.kidem_artis_carpani(oyun.statu_esik(i)) * 100) end)
           || coalesce((select jsonb_agg(e ->> 1) from jsonb_array_elements(kilitler) e where oyun.tf(e ->> 0)::int = i), '[]'::jsonb)$q$);
    execute d;
  end if;
end $do$;

-- Fiyat Tarifesi › "Kıdem neyle düşer?" metnine kural notu
create or replace function public.kidem_ceza_kurallari()
 returns jsonb language sql stable security definer set search_path to '' as $function$
  select jsonb_build_object(
    'kurallar', coalesce((select jsonb_agg(jsonb_build_object('kod', kod, 'ad', ad, 'oran', oran, 'grup', grup, 'aciklama', aciklama) order by sira)
                          from oyun.kidem_ceza_tur where aktif and oran > 0), '[]'::jsonb),
    'tekrar', '30 gün içinde 2. ceza 1,5 kat, 3. ve sonrakiler 2 kat uygulanır; 30 gün temiz kalanın sicili sıfırlanır.',
    'sinir', 'Tek cezada en fazla bir statü basamağı düşülür. Şirketin, partin ve makamın elinden alınmaz; kıdemin yeniden yükselene kadar yeni kuruluş ve adaylık hakların kapanır.',
    'iade', 'Ceza istinafta bozulur, MASAK işlemi geri alınır ya da Meclis cezası kaldırılırsa düşen kıdem geri verilir.',
    'dusmez', 'Oyuna girmemek, seçim kaybetmek, adaylıktan çekilmek, partiden kendi isteğinle ayrılmak ve ilk iki sohbet susturması kıdem düşürmez. Oyuncular birbirinin kıdemini doğrudan düşüremez. '
      || 'Kıdemin yükseldikçe yeni kıdem kazanmak zorlaşır: her işten kazandığın kıdem Saygın Vatandaş''ta %75, Kanaat Önderi''nde %50, Duayen''de %30, Yaşayan Efsane''de %20 olarak işlenir (Yeni Gelen ve Vatandaş tam alır). Kıdemin bu yüzden hiç düşmez; yalnız yükselişin yavaşlar.')
$function$;
