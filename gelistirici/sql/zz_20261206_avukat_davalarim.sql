-- 06.12.2026 — 2026.12.06-3 AVUKAT "DAVALARIM / MÜVEKKİLLERİM" + BİLDİRİMDEN DOSYAYA GİTME
-- Öneri #1366 (Emreuysal): "Avukatların kabul aldıkları davaların göründüğü yer olsun; bildirime tıklayınca davaya gitmiyor,
-- tek tek bildirimden bakıp dosyayı bulmak gerekiyor. Müvekkillerim gibi bir yer olsa iyi olur."
-- (1) uyap_portal(): bekleyen teklifler artık müvekkil, karşı taraf ve dava türüyle gelir; son 14 günde kabul/ret edilen
--     teklifler ayrı 'teklif_sonuc' anahtarında (eski ekran 'teklifler'i yalnız bekleyen sanıyor; o anahtar değişmedi).
-- (2) Telefon bildirimi: metinde dava numarası varsa ("Dava #12", "Adliye #12", "#12 numaralı davada", "dava açtı (#12)")
--     push verisine 'dava' eklenir. Eski uygulama bu anahtarı yok sayar (bildirim ekranı açılır); yeni uygulama dosyayı açar.
-- Oyuncu verisine dokunmaz. Yerinde yama: /* AVUKAT_DAVALARIM */

create or replace function oyun.bildirim_dava_id(p_metin text) returns bigint
language plpgsql stable security definer set search_path to '' as $f$
declare t text := lower(coalesce(p_metin, '')); s text; v bigint;
begin
  if t !~ '#' or t ~ '(gözaltı|gozalti|ifade|hukuki iş|hukuki is|gözaltında)' then return null; end if;
  s := coalesce(substring(t from '(?:dava|adliye|dosya)\s*#\s*([0-9]{1,12})'),
                substring(t from '#([0-9]{1,12}) numaral[ıi] dava'),
                substring(t from 'dava açt[ıi] \(#([0-9]{1,12})\)'));
  if s is null then return null; end if;
  select d.id into v from oyun.adliye_davalar d where d.id = s::bigint;
  return v;
exception when others then return null; -- bildirim hiçbir koşulda bu yüzden düşmesin
end $f$;
revoke all on function oyun.bildirim_dava_id(text) from public, anon, authenticated;

create or replace function oyun.tg_bildirim_push_toplu()
 returns trigger language plpgsql set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $function$
declare r record; a oyun.push_ayar; dv bigint;
begin
  if not oyun.push_acik() then return null; end if;
  select * into a from oyun.push_ayar where id = 1;
  for r in
    select x.user_id, x.metin, x.es from (
      select y.user_id, y.metin, count(*) over (partition by y.metin) es from yeni y where y.user_id is not null) x
    where exists (select 1 from oyun.cihazlar c where c.user_id = x.user_id)
  loop
    dv := oyun.bildirim_dava_id(r.metin); /* AVUKAT_DAVALARIM */
    perform oyun.push_kisiye_tur(r.user_id, 'kisisel',
      case when r.es >= coalesce(a.toplu_esik, 20) and not (r.metin ~* coalesce(a.onemli_toplu, '$^')) then 'toplu' else 'kisisel' end,
      'Seçim Online', r.metin,
      case when dv is null then '{"ekran":"bildirim"}'::jsonb else jsonb_build_object('ekran', 'bildirim', 'dava', dv) end);
  end loop;
  return null;
end $function$;
revoke all on function oyun.tg_bildirim_push_toplu() from public, anon, authenticated;

-- uyap_portal: teklifler bloğu yerinde değiştirilir (fonksiyonun geri kalanı 20261203 dosyasındaki gibidir).
do $$
declare d text; eski text; yeni text;
begin
  d := pg_get_functiondef('public.uyap_portal()'::regprocedure);
  if position('AVUKAT_DAVALARIM' in d) > 0 then return; end if;
  eski := $e$'teklifler', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'dava', x.dava_id, 'taraf', x.taraf, 'tutar', x.tutar, 'prim', x.prim_orani, 'olusturma', x.olusturma) order by x.id desc), '[]'::jsonb)
       from (select * from oyun.avukat_teklifleri x where x.avukat_id = p.id and x.durum = 'bekliyor' order by x.id desc limit 20) x),$e$;
  yeni := $y$'teklifler', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'dava', x.dava_id, 'taraf', x.taraf, 'tutar', x.tutar, 'prim', x.prim_orani, 'olusturma', x.olusturma,
         /* AVUKAT_DAVALARIM */ 'tur', dd.tur, 'muvekkil', oyun.dava_taraf_ad(dd, x.taraf), 'karsi', oyun.dava_taraf_ad(dd, case when x.taraf = 'davali' then 'davaci' else 'davali' end),
         'dava_durum', dd.durum) order by x.id desc), '[]'::jsonb)
       from (select * from oyun.avukat_teklifleri x where x.avukat_id = p.id and x.durum = 'bekliyor' order by x.id desc limit 30) x
       join oyun.adliye_davalar dd on dd.id = x.dava_id),
    'teklif_sonuc', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'dava', x.dava_id, 'taraf', x.taraf, 'tutar', x.tutar, 'prim', x.prim_orani,
         'durum', x.durum, 'olusturma', x.olusturma, 'kabul_at', x.kabul_at, 'tur', dd.tur, 'muvekkil', oyun.dava_taraf_ad(dd, x.taraf)) order by x.id desc), '[]'::jsonb)
       from (select * from oyun.avukat_teklifleri x where x.avukat_id = p.id and x.durum in ('kabul', 'ret') and coalesce(x.kabul_at, x.olusturma) > now() - interval '14 days'
             order by x.id desc limit 30) x
       join oyun.adliye_davalar dd on dd.id = x.dava_id),$y$;
  if position(eski in d) = 0 then raise exception 'uyap_portal teklifler bloğu beklenen biçimde değil; yama uygulanmadı.'; end if;
  execute replace(d, eski, yeni);
end $$;
