-- =====================================================================
--  09.12.2026 · 2026.12.09-15  KENDİ MESAJINI SÜRE SINIRI OLMADAN HERKESTEN SİLME
--  İstek (Ercan): "Oyuncular kendi yazdıkları istedikleri mesajları silebilsin."
--
--  Önceki kural (04.12): özel mesajda "Herkesten sil" yalnız gönderildikten sonraki 1 saat içinde.
--  Yeni kural:
--    · Oyuncu KENDİ özel mesajını ne zaman yazmış olursa olsun "Herkesten sil" ile iki tarafın ekranından kaldırabilir.
--    · Sohbet kanallarında (Türkiye, il, parti, gruplar) kendi mesajını silmek zaten süresizdi; aynen kalır.
--    · Değişmeyen istisnalar: şikâyet edilmiş özel mesaj herkesten silinemez (şikâyet süreci bozulmasın);
--      Genel Kurul konuşmaları tutanaktır; yönetim adına yazılanlar "Yönetim mesajımı sil" ile silinir.
--    · Satır silinmez (gizli + herkesten_sildi): moderasyon kanıtı saklama süresince kalır, küfredip silen kaçamaz.
--  Uygulama güncellemesi gerekmez: ekran "Herkesten sil" seçeneğini sunucunun 'herkesten' alanına göre gösterir.
--  Yük: yalnız iki fonksiyonun gövdesindeki zaman koşulu kalkar; sorgular ve dizinler aynı.
-- =====================================================================

do $yama$
declare d text; s text;
begin
  -- 1) Konuşma ekranı: kendi mesajın için "Herkesten sil" her zaman sunulsun
  if to_regprocedure('public.ozel_oku(text,bigint)') is not null then
    d := pg_get_functiondef('public.ozel_oku(text,bigint)'::regprocedure);
    s := 'x.gonderen = p.id and x.zaman > oyun.simdi() - interval ''1 hour''';
    if position(s in d) > 0 then
      d := replace(d, s, 'x.gonderen = p.id /* mesaj_sil_suresiz */');
      execute d;
    elsif position('mesaj_sil_suresiz' in d) = 0 then
      raise notice 'ozel_oku: yama noktası bulunamadı, atlandı';
    end if;
  end if;

  -- 2) Silme RPC'si: 1 saat sınırı kalksın
  if to_regprocedure('public.ozel_mesaj_sil(bigint,boolean)') is not null then
    d := pg_get_functiondef('public.ozel_mesaj_sil(bigint,boolean)'::regprocedure);
    s := 'if o.zaman <= t - interval ''1 hour'' then';
    if position(s in d) > 0 then
      d := replace(d, s, 'if false /* mesaj_sil_suresiz: süre sınırı yok */ then');
      execute d;
    elsif position('mesaj_sil_suresiz' in d) = 0 then
      raise notice 'ozel_mesaj_sil: yama noktası bulunamadı, atlandı';
    end if;
  end if;
end $yama$;
