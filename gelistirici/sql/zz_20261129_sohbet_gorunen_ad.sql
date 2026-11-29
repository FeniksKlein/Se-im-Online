-- 29.11.2026 · Sohbetlerde görünen ad = profildeki Ad Soyad (24.11 kararının sohbet ayağı)
-- Kullanıcı adı (kad) teknik hesap adı olarak kalır; sohbet yanıtlarına EK bir 'ad' alanı (profiller.ad_soyad) eklenir.
-- 'kad' alanı hiçbir yerde değişmez: eski mağaza uygulaması aynen çalışır (dokunma, özel mesaj, rozet, mod işlemleri kad ile).
-- Yeni uygulama 'ad' doluysa onu kalın, '@kad'ı yanında küçük gösterir; boşsa eskisi gibi kad gösterir.
-- Ad mesaja kopyalanmaz, okurken profilden gelir: ad değişince eski mesajlarda da yeni ad görünür.
-- Kapsam: kanal/grup sohbeti (sohbet_oku), alıntılı yanıt (mesaj_alinti, ozel_alinti), özel mesaj ekranı (ozel_oku),
-- özel mesaj kutusu (ozel_liste_asil), sohbet listesi son mesaj (sohbet_ozet_asil). Yönetim mesajlarında 'ad' boş (G-xx imzası kalır).
-- İşaretli yama: her işlev canlıdaki hâlinden okunur, yalnız işaret yoksa ve hedef metin bulunursa yeniden yazılır (tekrar çalıştırılabilir).
-- Bu yüzden sohbet işlevlerini yeniden yazan bütün dosyalardan (parti_duyuru dahil) SONRA, listenin en sonunda kalmalı.

do $y$
declare d text; d2 text;
begin
  -- 1) Kanal ve grup sohbeti: her mesaja 'ad'
  d := pg_get_functiondef('public.sohbet_oku(text,bigint,bigint)'::regprocedure);
  if position('/* gorunen_ad */' in d) = 0 then
    d2 := replace(d, '''metin'', x.metin, ''zaman'', x.zaman,',
                     '''ad'', case when x.gorevli then null else nullif(btrim(pr.ad_soyad), '''') end, ''metin'', x.metin, ''zaman'', x.zaman,');
    if d2 = d then raise warning 'gorunen_ad: sohbet_oku hedef metni bulunamadı, atlandı'; else
      execute replace(d2, 'AS $function$', 'AS $function$' || E'\n' || '/* gorunen_ad */'); end if;
  end if;

  -- 2) Kanal mesajı alıntısı
  d := pg_get_functiondef('oyun.mesaj_alinti(oyun.profiller,bigint)'::regprocedure);
  if position('/* gorunen_ad */' in d) = 0 then
    d2 := replace(d, '''kad'', case when y.user_id = p.id then ''Sen'' else coalesce(pr.kad, ''(silinmiş)'') end,',
                     '''kad'', case when y.user_id = p.id then ''Sen'' else coalesce(pr.kad, ''(silinmiş)'') end, ''ad'', case when y.user_id = p.id then null else nullif(btrim(pr.ad_soyad), '''') end,');
    if d2 = d then raise warning 'gorunen_ad: mesaj_alinti hedef metni bulunamadı, atlandı'; else
      execute replace(d2, 'AS $function$', 'AS $function$' || E'\n' || '/* gorunen_ad */'); end if;
  end if;

  -- 3) Özel mesaj alıntısı
  d := pg_get_functiondef('oyun.ozel_alinti(oyun.profiller,bigint)'::regprocedure);
  if position('/* gorunen_ad */' in d) = 0 then
    d2 := replace(d, 'else oyun.kad(y.gonderen) end,',
                     'else oyun.kad(y.gonderen) end, ''ad'', case when y.gonderen = p.id then null else (select nullif(btrim(z.ad_soyad), '''') from oyun.profiller z where z.id = y.gonderen) end,');
    if d2 = d then raise warning 'gorunen_ad: ozel_alinti hedef metni bulunamadı, atlandı'; else
      execute replace(d2, 'AS $function$', 'AS $function$' || E'\n' || '/* gorunen_ad */'); end if;
  end if;

  -- 4) Özel mesaj ekranı başlığı
  d := pg_get_functiondef('public.ozel_oku(text,bigint)'::regprocedure);
  if position('/* gorunen_ad */' in d) = 0 then
    d2 := replace(d, 'jsonb_build_object(''kad'', h.kad, ''parti''',
                     'jsonb_build_object(''kad'', h.kad, ''ad'', nullif(btrim(h.ad_soyad), ''''), ''parti''');
    if d2 = d then raise warning 'gorunen_ad: ozel_oku hedef metni bulunamadı, atlandı'; else
      execute replace(d2, 'AS $function$', 'AS $function$' || E'\n' || '/* gorunen_ad */'); end if;
  end if;

  -- 5) Özel mesaj kutusu (liste)
  d := pg_get_functiondef('oyun.ozel_liste_asil()'::regprocedure);
  if position('/* gorunen_ad */' in d) = 0 then
    d2 := replace(d, 'jsonb_build_object(''kad'', pr.kad, ''parti''',
                     'jsonb_build_object(''kad'', pr.kad, ''ad'', nullif(btrim(pr.ad_soyad), ''''), ''parti''');
    if d2 = d then raise warning 'gorunen_ad: ozel_liste_asil hedef metni bulunamadı, atlandı'; else
      execute replace(d2, 'AS $function$', 'AS $function$' || E'\n' || '/* gorunen_ad */'); end if;
  end if;

  -- 6) Sohbet listesi: kanalların son mesajı
  d := pg_get_functiondef('oyun.sohbet_ozet_asil()'::regprocedure);
  if position('/* gorunen_ad */' in d) = 0 then
    d2 := replace(d, '''metin'', m.metin, ''zaman'', m.zaman, ''gorevli'', m.gorevli) into son',
                     '''ad'', case when m.gorevli then null else nullif(btrim(pr.ad_soyad), '''') end, ''metin'', m.metin, ''zaman'', m.zaman, ''gorevli'', m.gorevli) into son');
    if d2 = d then raise warning 'gorunen_ad: sohbet_ozet_asil hedef metni bulunamadı, atlandı'; else
      execute replace(d2, 'AS $function$', 'AS $function$' || E'\n' || '/* gorunen_ad */'); end if;
  end if;
end $y$;
