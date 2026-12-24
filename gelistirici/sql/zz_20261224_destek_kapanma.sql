-- 24.12.2026 · Destek talepleri (Ercan: "Destek taleplerinde bug varmış kontrol etsene")
-- 1) mod_kutu: "Yanıtla" denince talep "Yanıt bekleyen" listesinden düşüyor, görevli kapandı sanıyordu.
--    p_durum = 'yanitlandi' yanıtlanmış ama açık talepleri verir; 'yanitlanan' sayısı eklendi. Eski uygulama etkilenmez.
select oyun.yama_tek('public.mod_kutu(text)'::regprocedure, 'kutu_yanitlanan_20261224',
  array[
    $a$v_acik boolean := coalesce(p_durum, 'acik') <> 'tum';$a$,
    $a$((v_acik and d.durum = 'yeni') or (not v_acik and d.zaman > t - interval '30 days'))$a$,
    $a$    'talepler', coalesce($a$
  ],
  array[
    $b$v_acik boolean := coalesce(p_durum, 'acik') not in ('tum', 'yanitlandi'); v_yan boolean := coalesce(p_durum, '') = 'yanitlandi'; /* kutu_yanitlanan_20261224 */$b$,
    $b$((v_acik and d.durum = 'yeni') or (v_yan and d.durum = 'yanitlandi') or (not v_acik and not v_yan and d.zaman > t - interval '30 days'))$b$,
    $b$    'yanitlanan', (select count(*) from oyun.destek_talep z where z.durum = 'yanitlandi' and oyun.mod_kutu_gorur(p, z)),
    'talepler', coalesce($b$
  ],
  array[1, 1, 1]);
-- 2) Web yönetim portalından yazılan yanıt talep sohbetine işlenmiyor, oyuncu yalnız bildirimi görüyordu.
select oyun.yama_tek('oyun.yp_uy_destek_yanitla(jsonb)'::regprocedure, 'portal_mesaj_20261224',
  array[
    $a$end, okundu = false
    where id = dt.id returning * into dy;$a$
  ],
  array[
    $b$end, okundu = false, son_hareket = t
    where id = dt.id returning * into dy;
    if v_metin is not null then insert into oyun.destek_mesaj (talep_id, yazan, gorevli, metin, zaman) values (dt.id, ri.user_id, true, v_metin, t); end if; /* portal_mesaj_20261224 */$b$
  ],
  array[1]);
