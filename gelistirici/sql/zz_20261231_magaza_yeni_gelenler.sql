-- 31.12.2026 · MAĞAZANIN EN ÜSTÜNDE "YENİ GELENLER" (Ercan: "Mağazaya en üste yeni gelen fırsatlar diye bunu koysak")
-- · İçerik sunucudadır: başlık, ürünler ve bitiş oyun.uygulama_ayar 'magaza_yeni'. Kapatmak: 'acik' false ya da 'bit' geçmiş tarih.
-- · Bölümde olan ürün Hizmetler listesinde ikinci kez gösterilmez; bölüm kapanınca oraya döner.
-- · Oyuncuya boşa satış yapılmaz: ücretsiz görünüm hakkı, temizlenecek eski parti sayısı ve seçim kilidi birlikte gider.
insert into oyun.uygulama_ayar(anahtar, deger, aciklama, herkese_acik) values
  ('magaza_yeni', '{"acik": true, "baslik": "Mağazaya yeni geldi", "urunler": ["secimonline.appearance_change", "secimonline.party_history_reset"], "bit": "2027-02-01T00:00:00+03:00"}'::jsonb,
   'Mağazanın en üstündeki yeni ürünler bölümü: başlık, ürünler, bitiş', false)
on conflict (anahtar) do nothing;

create or replace function oyun.magaza_yeni(u uuid, t timestamptz) returns jsonb language sql stable set search_path to '' as $f$
  select jsonb_build_object('baslik', a.deger ->> 'baslik', 'urunler', a.deger -> 'urunler', 'bit', a.deger ->> 'bit',
    'kod', (select g.kod from oyun.krk_giyim g where g.user_id = u),
    'gorunum', case when k.user_id is null then 'yok' when k.hak then 'ucretsiz' else 'var' end,
    'eski_parti', (select count(distinct g.eski_parti) from oyun.parti_gecis g where g.user_id = u and g.eski_parti is not null and g.zaman > oyun.pgt(u)),
    'kilit_bit', oyun.pgt_secim_bitis(t),
    'kilit_bas', (select min(s.basvuru_bas) from oyun.secimler s where s.durum = 'bekliyor' and not s.ara and s.tur in ('mv_on', 'bel_on', 'cb_on') and s.basvuru_bas > t))
  from oyun.uygulama_ayar a left join oyun.krk k on k.user_id = u
  where a.anahtar = 'magaza_yeni' and jsonb_typeof(a.deger) = 'object' and coalesce((a.deger ->> 'acik')::boolean, false)
    and t < coalesce((a.deger ->> 'bit')::timestamptz, 'infinity'::timestamptz)
$f$;
revoke all on function oyun.magaza_yeni(uuid, timestamptz) from public, anon, authenticated;

do $do$
declare d text := pg_get_functiondef('public.magaza_durum()'::regprocedure); p text := 'oyun.m2_magaza_ek(p.id) /*M2D*/;';
begin
  if strpos(d, '/*YENI*/') > 0 then return; end if;
  if (length(d) - length(replace(d, p, ''))) / length(p) <> 1 then raise exception 'magaza_durum: yama yeri bulunamadı'; end if;
  execute replace(d, p, 'oyun.m2_magaza_ek(p.id) /*M2D*/ || jsonb_build_object(''yeni'', oyun.magaza_yeni(p.id, t)) /*YENI*/;');
end $do$;
