-- 24.12.2026 · Ercan: "Tüm ara seçimlerde normal genel seçimdeki gibi oy açıklama ekranı olsun"
-- Belediye ara/tekrar seçimleri zaten canlı yayındaydı. Milletvekili ara seçiminde (tur 'mv_ara') sayım
-- hazırlanıyor ama public.secim_yayini "Seçim bulunamadı" dediği için ekran eski sonuç ekranına düşüyordu.
-- Artık mv_ara da canlı yayında; istemciye tur 'mv' + ara_neden 'mv_ara' olarak bildirilir (durum_takvim ile aynı).
select oyun.yama_tek('public.secim_yayini(bigint)'::regprocedure, 'ara_mv_yayin_20261224',
  array[
    $a$s.tur not in ('mv','cb','cb2','bel') then raise exception$a$,
    $a$where (s.tur in ('cb2','bel') and y.id = s.id)$a$,
    $a$'secim_id', r.id, 'tur', r.tur, 'ara', r.ara, 'donem', r.donem, 'durum', durum, 'mod', g.mod,$a$
  ],
  array[
    $b$s.tur not in ('mv','mv_ara','cb','cb2','bel') then raise exception$b$,
    $b$where (s.tur in ('cb2','bel','mv_ara') and y.id = s.id)$b$,
    $b$'secim_id', r.id, 'tur', case when r.tur = 'mv_ara' then 'mv' else r.tur end /* ara_mv_yayin_20261224 */, 'ara_neden', r.ara_neden, 'ara', r.ara, 'donem', r.donem, 'durum', durum, 'mod', g.mod,$b$
  ],
  array[1, 1, 1]);
select oyun.yama_tek('public.secim_yayini_tekrar(bigint)'::regprocedure, 'ara_mv_yayin_20261224',
  array[
    $a$s.tur not in ('mv','cb','cb2','bel') then raise exception$a$,
    $a$where (s.tur in ('cb2','bel') and y.id = s.id)$a$,
    $a$'secim_id', r.id, 'tur', r.tur, 'ara', r.ara, 'donem', r.donem,$a$
  ],
  array[
    $b$s.tur not in ('mv','mv_ara','cb','cb2','bel') then raise exception$b$,
    $b$where (s.tur in ('cb2','bel','mv_ara') and y.id = s.id)$b$,
    $b$'secim_id', r.id, 'tur', case when r.tur = 'mv_ara' then 'mv' else r.tur end /* ara_mv_yayin_20261224 */, 'ara_neden', r.ara_neden, 'ara', r.ara, 'donem', r.donem,$b$
  ],
  array[1, 1, 1]);
select oyun.yama_tek('oyun.secim_yayini_yaris(bigint,numeric)'::regprocedure, 'ara_mv_yayin_20261224',
  array[
    $a$  if s.tur = 'mv' then$a$,
    $a$       where o.tur = 'mv_on' and o.donem = s.donem and a.parti_id is not null and a.sira is not null
      union select substr(k, 2)::bigint$a$,
    $a$'mv', coalesce(i.mv_secim, i.mv),$a$,
    $a$'baraj', case when s.tur = 'mv' then (select baraj from oyun.ayarlar where id = 1) end,$a$,
    $a$'sandalye_toplam', case when s.tur = 'mv' then (select coalesce(sum(coalesce(mv_secim, mv)), 600) from oyun.iller) end)$a$
  ],
  array[
    $b$  if s.tur in ('mv', 'mv_ara') then /* ara_mv_yayin_20261224 */$b$,
    $b$       where o.tur = 'mv_on' and o.donem = s.donem and a.parti_id is not null and a.sira is not null
      union select a2.parti_id from oyun.adaylar a2 where s.tur = 'mv_ara' and a2.secim_id = s.id and a2.parti_id is not null
      union select substr(k, 2)::bigint$b$,
    $b$'mv', case when s.tur = 'mv_ara' then (select x.sandalye from oyun.ara_mv_il x where x.secim_id = p_secim and x.il_id = sd.il_id) else coalesce(i.mv_secim, i.mv) end,$b$,
    $b$'baraj', case when s.tur in ('mv', 'mv_ara') then (select baraj from oyun.ayarlar where id = 1) end,$b$,
    $b$'sandalye_toplam', case when s.tur = 'mv' then (select coalesce(sum(coalesce(mv_secim, mv)), 600) from oyun.iller)
                            when s.tur = 'mv_ara' then (select coalesce(sum(x.sandalye), 0) from oyun.ara_mv_il x where x.secim_id = p_secim) end)$b$
  ],
  array[1, 1, 1, 1, 1]);
select oyun.yama_tek('oyun.secim_yayini_kesin(bigint)'::regprocedure, 'ara_mv_yayin_20261224',
  array[$a$  if s.tur = 'mv' then$a$],
  array[$b$  if s.tur in ('mv', 'mv_ara') then /* ara_mv_yayin_20261224 */$b$],
  array[1]);
-- Gündem'deki "CANLI · Seçim gecesi" bandı
select oyun.yama_tek('public.secim_gecesi_aktif()'::regprocedure, 'ara_mv_yayin_20261224',
  array[
    $a$'secim_id', g.secim_id, 'tur', s.tur, 'mod', g.mod,$a$,
    $a$and s.tur in ('mv','cb','cb2');$a$
  ],
  array[
    $b$'secim_id', g.secim_id, 'tur', case when s.tur = 'mv_ara' then 'mv' else s.tur end /* ara_mv_yayin_20261224 */, 'ara_neden', s.ara_neden, 'mod', g.mod,$b$,
    $b$and s.tur in ('mv','mv_ara','cb','cb2');$b$
  ],
  array[1, 1]);
