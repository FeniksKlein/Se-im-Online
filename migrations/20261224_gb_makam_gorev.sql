-- =====================================================================
-- 24.12.2026 · GENEL BAŞKANLIK MAKAMI GÖREVLERİ
-- Oyuncu bildirimi: "Yardımcımda Genel Merkezde kabul, Parti Hizmet Beratı… var; bende Genel Başkanlık makamı yok,
--   yalnız Milletvekilliği var." Sebep: 22.12'deki oyun.rp_makamlar listesine gby/il_bsk eklenmiş, genel başkan (gb) unutulmuş.
-- Kural (Ercan, 17.12.2026): yardımcıların yaptığı bütün işleri genel başkan da yapabilir.
-- Çözüm: 'gb' makamı (partiler.gb) + kendi görev kataloğu. "bakanlik" = parti kimliği (gby ile aynı).
-- zz_20261222_makam_gorev_anket.sql'den SONRA. Tekrar çalıştırılabilir; oyuncu verisine dokunmaz.
-- =====================================================================
do $yama$
declare r record; d text; y text;
begin
  for r in select * from (values
    ('oyun', 'rp_makamlar', '/*MG_GB*/',
      $a$  select 'gby', null::smallint, g.parti_id::text,$a$,
      $b$  /*MG_GB*/ select 'gb', null::smallint, pa.id::text, pa.kisa || ' Genel Başkanı'
  from oyun.partiler pa join oyun.profiller p on p.id = pa.gb and p.parti_id = pa.id
  where pa.gb = u and not pa.kapali
  union all
  select 'gby', null::smallint, g.parti_id::text,$b$),
    ('oyun', 'resmi_program_panel_asil', $a$'mv','gb','gby'$a$, $a$'mv','gby'$a$, $a$'mv','gb','gby'$a$),
    ('oyun', 'rp_ek_once_tg', $a$('gb', 'gby', 'il_bsk')$a$, $a$('gby', 'il_bsk')$a$, $a$('gb', 'gby', 'il_bsk')$a$),
    ('oyun', 'rp_ek_sonra_tg', $a$('gb', 'gby', 'il_bsk')$a$, $a$('gby', 'il_bsk')$a$, $a$('gb', 'gby', 'il_bsk')$a$),
    ('public', 'resmi_program_yap', $a$('gb', 'gby', 'il_bsk', 'oda_bsk', 'baro_bsk')$a$,
      $a$('gby', 'il_bsk', 'oda_bsk', 'baro_bsk')$a$, $a$('gb', 'gby', 'il_bsk', 'oda_bsk', 'baro_bsk')$a$)
  ) v(sema, ad, isaret, eski, yeni)
  loop
    select pg_get_functiondef(p.oid) into d from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where n.nspname = r.sema and p.proname = r.ad;
    if d is null then raise exception '%.% bulunamadı.', r.sema, r.ad; end if;
    continue when position(r.isaret in d) > 0;
    y := replace(d, r.eski, r.yeni);
    if y = d then raise exception '%.%: yama noktası bulunamadı.', r.sema, r.ad; end if;
    begin
      insert into bakim.fonksiyon_yedek(zaman, aciklama, ad, tanim) values (now(), '2026-12-24 gb makam görev', r.sema || '.' || r.ad, d);
    exception when undefined_table or invalid_schema_name then null;
    end;
    execute y;
  end loop;
end $yama$;

insert into oyun.resmi_program_tur(kod, makam, kategori, ad, aciklama, sira, bekleme_saat, kaynak, maliyet, il_mod, hedef, katilim_saat, etki, il_etki, kidem_yapan, kidem_hedef, kidem_katilim, nisan, secenekler, metin_ipucu, ek)
select v.kod, 'gb', v.kategori, v.ad, v.aciklama, v.sira, v.bekleme_saat, 'yok', 0, v.il_mod, v.hedef, v.katilim_saat, '{}'::jsonb, '{}'::jsonb,
       v.kidem_yapan, v.kidem_hedef, v.kidem_katilim, v.nisan, null, v.metin_ipucu, v.ek::jsonb
from (values
  ('gb_genis', 'Program', 'Genişletilmiş parti toplantısı', 'Bütün parti üyelerini genel merkezde toplar, yol haritasını anlatırsın. Üyeler 6 saat içinde katılabilir; katılanlar kıdem kazanır.', 1, 120, 'yok', false, 6, 0.2, 0, 0.25, null, 'Toplantının gündemi', '{"kitle":"parti","kurum_bekleme":24}'),
  ('gb_il', 'Program', 'İl teşkilatı buluşması', 'Seçtiğin ilde partinin üyeleriyle buluşursun. O ilde yaşayan parti üyeleri 4 saat içinde katılabilir; katılanlar kıdem kazanır. Partinin o ilde teşkilatı olmalı.', 2, 48, 'sec', false, 4, 0.15, 0, 0.25, null, 'Buluşmanın gündemi', '{"kitle":"parti_il","il_sart":"teskilat","kurum_bekleme":12}'),
  ('gb_saha', 'Ziyaret', 'Saha çalışması', 'Seçtiğin ilde teşkilatı ve sahayı yerinde görür, vatandaşı dinlersin. Partinin o ilde teşkilatı olmalı.', 3, 48, 'sec', false, 0, 0.15, 0, 0, null, 'Sahada görülenler', '{"il_sart":"teskilat"}'),
  ('gb_kabul', 'Kabul', 'Genel merkezde kabul', 'Bir oyuncuyu partinin genel merkezinde kabul edersin. Kabul edilen kıdem kazanır.', 4, 12, 'yok', true, 0, 0.1, 0.3, 0, null, 'Görüşmenin konusu', '{}'),
  ('gb_berat', 'Nişan', 'Genel Başkanlık Onur Beratı', 'Partiye emek veren bir üyeye Genel Başkanlık adına onur beratı verirsin. Oyuncu kartında görünür. Yalnız kendi partinin üyesine verilebilir.', 5, 72, 'yok', true, 0, 0, 0.5, 0, 'Genel Başkanlık Onur Beratı', 'Beratın gerekçesi', '{"hedef_sart":"parti"}')
) as v(kod, kategori, ad, aciklama, sira, bekleme_saat, il_mod, hedef, katilim_saat, kidem_yapan, kidem_hedef, kidem_katilim, nisan, metin_ipucu, ek)
on conflict (kod) do update set makam = excluded.makam, kategori = excluded.kategori, ad = excluded.ad, aciklama = excluded.aciklama, sira = excluded.sira,
  bekleme_saat = excluded.bekleme_saat, il_mod = excluded.il_mod, hedef = excluded.hedef, katilim_saat = excluded.katilim_saat,
  kidem_yapan = excluded.kidem_yapan, kidem_hedef = excluded.kidem_hedef, kidem_katilim = excluded.kidem_katilim, nisan = excluded.nisan,
  metin_ipucu = excluded.metin_ipucu, ek = excluded.ek;
