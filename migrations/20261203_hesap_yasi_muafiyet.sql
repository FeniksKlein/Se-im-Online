-- 03.12.2026 — Kurucu kararı (Ercan): 2 Aralık 2026 23:59'a (TR) kadar üye olanlar için
-- OY KULLANMA ve ADAY OLMA hesap yaşı şartı kalkar. Sonra açılan hesaplarda kurallar aynen.
-- Yalnız hesap yaşı kalkar; e-posta/cihaz doğrulaması, şüpheli (aynı cihaz) hesap ve kıdem şartı sürer.
-- Para gönderme, kredi, parti/dernek kurma gibi diğer işlerde hesap yaşı şartı DEĞİŞMEZ.
-- Kesim yönetimden değiştirilebilir: update oyun.ayarlar set hesap_yasi_muaf_kesim = null where id = 1;  (kapatır)

alter table oyun.ayarlar add column if not exists hesap_yasi_muaf_kesim timestamptz;
update oyun.ayarlar set hesap_yasi_muaf_kesim = timestamptz '2026-12-02 23:59:59+03'
 where id = 1 and hesap_yasi_muaf_kesim is null;

create or replace function oyun.hesap_yasi_muaf(p oyun.profiller)
returns boolean language sql stable set search_path to '' as $$
  select coalesce(p.olusturma <= (select a.hesap_yasi_muaf_kesim from oyun.ayarlar a where a.id = 1), false)
$$;

-- Oy kullanma: sandıktan önce en az X saat şartı muaf hesaplarda aranmaz
select oyun._ara_mv_yama('oyun.oy_uyari(oyun.profiller,timestamptz)'::regprocedure, '/*hesap_yasi_muaf*/',
$e$    case when p.olusturma > ref - make_interval(hours => a.oy_min_hesap_saat)$e$,
$y$    case when /*hesap_yasi_muaf*/ not oyun.hesap_yasi_muaf(p) and p.olusturma > ref - make_interval(hours => a.oy_min_hesap_saat)$y$);

-- Aday olma: uyari ile aynı, hesap yaşı muaf hesaplarda aranmaz
create or replace function oyun.uyari_aday(p oyun.profiller, ref timestamptz)
returns text language sql stable set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
  select case when oyun.hesap_yasi_muaf(p)
              then oyun.uyari(p, 'infinity'::timestamptz) else oyun.uyari(p, ref) end
$$;
-- uyari(p, infinity): yaş koşulu (olusturma > infinity - gün) hiçbir zaman doğru olmaz; diğer şartlar aynen.

-- Adaylık fonksiyonları uyari yerine uyari_aday kullanır
do $$
declare f regprocedure; d text;
begin
  foreach f in array array[
    'oyun.ara_mv_uygunluk(oyun.profiller,smallint,timestamptz)',
    'public.aday_ol(text)',
    'public.bagimsiz_aday_ol(bigint)',
    'public.il_kongre_aday_ol(bigint,text)',
    'public.cb_aday_belirle(text,text)',
    'public.cb_aday_teklif_cevap(text,bigint,boolean)',
    'public.parti_aday_ata(text,integer,text[])',
    'public.parti_aday_uye_ara(text)',
    'oyun._liste_tamamla_ata(integer,text[])',
    'oyun._liste_tamamla_il(integer)',
    'oyun.yp_mv_uygunluk(oyun.profiller,oyun.secimler,timestamptz)'
  ]::regprocedure[] loop
    d := pg_get_functiondef(f);
    if position('oyun.uyari(' in d) > 0 then
      execute replace(d, 'oyun.uyari(', 'oyun.uyari_aday(');
    end if;
  end loop;
end $$;
