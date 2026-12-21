-- 22.12.2026 · MODERASYON MERKEZİ: "EKİP ÇEVRİMİÇİ" KUTUSU TIKLANIR (Ercan: "Kimin çevrimiçi olduğunu tüm modlar görebilsin tıklayınca")
--  mod_merkez() yanıtına 'ekip_liste' eklenir: bütün moderatörler (birimi olsun olmasın), çevrimiçi olanlar üstte.
--  Sayı ('istatistik.cevrimici' / 'istatistik.ekip') ile liste aynı kaynaktan (oyun.moderatorler) ve aynı ölçüyle (son 15 dk) gelir.
--  Yetki değişmez: fonksiyonu zaten yalnız moderatörler ve kurucu çağırabilir (oyun.mod_uye_zorunlu).
--  Görev kodu (G-xx) listeye KONMAZ: kimin hangi kodla yazdığını yalnız kurucu ve baş moderatörler görür.
--  Var olan fonksiyon yerinde yamalanır (tanımın geri kalanına dokunulmaz); dosya tekrar çalıştırılabilir.

do $yama$
declare d text; eski text; yeni text;
begin
  d := pg_get_functiondef('public.mod_merkez()'::regprocedure);
  if position('''ekip_liste''' in d) = 0 then
    eski := '''son_islemlerim'', coalesce(';
    yeni := '''ekip_liste'', coalesce((select jsonb_agg(jsonb_build_object(''kad'', pr.kad, ''ad_soyad'', pr.ad_soyad, ''birim'', x.ana_gorev,
                   ''rutbe'', coalesce(x.rutbe, ''moderator''), ''cevrimici'', coalesce(pr.son_gorulme > t - interval ''15 minutes'', false),
                   ''son_gorulme'', pr.son_gorulme, ''ben'', x.user_id = p.id)
                 order by coalesce(pr.son_gorulme > t - interval ''15 minutes'', false) desc, pr.son_gorulme desc nulls last, pr.kad)
               from oyun.moderatorler x join oyun.profiller pr on pr.id = x.user_id), ''[]''::jsonb), /* ekip_liste_20261222 */
    ' || eski;
    if position(eski in d) = 0 then raise exception 'mod_merkez: yama noktası bulunamadı'; end if;
    if length(d) - length(replace(d, eski, '')) <> length(eski) then raise exception 'mod_merkez: yama noktası tek değil'; end if;
    execute replace(d, eski, yeni);
  end if;
end $yama$;
