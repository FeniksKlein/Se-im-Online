
-- 22.12.2026 · GİZLİ BAŞ MODERATÖR (Ercan: "MEÇ'in baş mod olduğu, baş mod olmayanlar tarafından bilinmesin; sakla, mesela ekip listesinde gözükmesin")
--  oyun.moderatorler.rutbe_gizli = true olan baş moderatörün rütbesi ve yönetici yetkisi,
--  kurucu ve diğer baş moderatörler DIŞINDAKİ moderatörlere gösterilmez; onlara masasının sıradan bir moderatörü gibi görünür.
--  Yetkileri DEĞİŞMEZ: yalnız başkalarına gösterilen bilgi maskelenir. Kişi kendi ekranında her şeyi olduğu gibi görür.
--  Maskelenen yerler:
--    1) mod_merkez › ekip_liste  (Ekip · kimler çevrimiçi)      → "Baş moderatör" yazısı çıkmaz
--    2) mod_merkez › birimler.uyeler (Birim arkadaşların / masa listeleri) → rütbe ve sıralama sıradan moderatör gibi
--    3) yk_oyuncu / mod_dosya (oyuncu dosyası)                   → "Oyun kurucusu / yönetici" rozeti çıkmaz, yetki listesi masanın standart listesi görünür
--    4) yk_oyuncular (oyuncu arama listesi)                      → yönetici işareti çıkmaz
--    5) basmod_talimat (ekibe talimat bildirimi)                 → imza "Baş Moderatör G-xx" yerine "Oyun Yönetimi G-xx"
--  Var olan fonksiyonlar yerinde yamalanır (tanımın geri kalanına dokunulmaz); dosya tekrar çalıştırılabilir.

alter table oyun.moderatorler add column if not exists rutbe_gizli boolean not null default false;
comment on column oyun.moderatorler.rutbe_gizli is 'true: baş moderatörlüğü (ve yönetici yetkisi) kurucu ile baş moderatörler dışındaki moderatörlere gösterilmez.';

-- Bakan kişi (p_bakan), hedefin gizli baş moderatör olduğunu GÖRMEMELİ mi?
create or replace function oyun.mod_gizli_mi(p_hedef uuid, p_bakan oyun.profiller)
 returns boolean language sql stable set search_path to '' as $f$
  select coalesce(
        p_hedef is distinct from p_bakan.id
    and not coalesce(p_bakan.yonetici, false)
    and not exists (select 1 from oyun.moderatorler b where b.user_id = p_bakan.id and b.rutbe = 'bas')
    and exists (select 1 from oyun.moderatorler m where m.user_id = p_hedef and m.rutbe = 'bas' and m.rutbe_gizli), false)
$f$;

-- Ekip ve masa listelerinde gösterilecek rütbe. 22.12.2026 10:40 (Ercan: "o yazıyı kaldır"): gizli baş moderatörün rütbesi HİÇ KİMSEYE yazılmaz
-- (kurucu ve diğer baş moderatörler dahil). Canlı migration: mod_bas_gizli_herkese_20261222.
create or replace function oyun.mod_rutbe_goster(p_mod oyun.moderatorler, p_bakan oyun.profiller)
 returns text language sql stable set search_path to '' as $f$
  select case when p_mod.rutbe = 'bas' and p_mod.rutbe_gizli then 'moderator'
              else coalesce(p_mod.rutbe, 'moderator') end
$f$;

-- Gizli baş moderatör için başkalarına gösterilecek yetki listesi: masasının sıradan moderatörününki.
create or replace function oyun.mod_gizli_yetkiler(p_birim text)
 returns text[] language sql stable set search_path to '' as $f$
  select array(select distinct x from (
    select unnest(b.yetkiler) x from oyun.mod_birim_tanim() b where b.kod = p_birim
    union all select unnest(array['kayit', 'sohbet_resmi', 'sohbet_tum'])) s order by 1)
$f$;

revoke all on function oyun.mod_gizli_mi(uuid, oyun.profiller) from public, anon, authenticated;
revoke all on function oyun.mod_rutbe_goster(oyun.moderatorler, oyun.profiller) from public, anon, authenticated;
revoke all on function oyun.mod_gizli_yetkiler(text) from public, anon, authenticated;

do $yama$
declare
  r record; d text; n int;
begin
  for r in select * from (values
    -- 1) ekip_liste
    ('public.mod_merkez()',
     $e$'rutbe', coalesce(x.rutbe, 'moderator'), 'cevrimici'$e$,
     $y$'rutbe', oyun.mod_rutbe_goster(x, p) /* bas_gizli_20261222 */, 'cevrimici'$y$),
    -- 2) birimler.uyeler: rütbe
    ('public.mod_merkez()',
     $e$'kad', pr.kad, 'rutbe', x.rutbe,$e$,
     $y$'kad', pr.kad, 'rutbe', oyun.mod_rutbe_goster(x, p),$y$),
    -- 2) birimler.uyeler: sıralama (gizli baş mod en üste çıkıp kendini ele vermesin)
    ('public.mod_merkez()',
     $e$order by (x.rutbe = 'bas') desc /* bas_mod */, (x.rutbe = 'sorumlu') desc, (x.rutbe = 'kidemli') desc, pr.kad$e$,
     $y$order by (oyun.mod_rutbe_goster(x, p) = 'bas') desc /* bas_mod */, (x.rutbe = 'sorumlu') desc, (x.rutbe = 'kidemli') desc, pr.kad$y$),
    -- 3) oyuncu dosyası
    ('public.yk_oyuncu(text)',
     $e$'yonetici', h.yonetici,$e$,
     $y$'yonetici', (h.yonetici and not oyun.mod_gizli_mi(h.id, p)) /* bas_gizli_20261222 */,$y$),
    ('public.yk_oyuncu(text)',
     $e$'moderator', (select to_jsonb(yetkiler) from oyun.moderatorler where user_id = h.id),$e$,
     $y$'moderator', (select to_jsonb(case when oyun.mod_gizli_mi(h.id, p) then oyun.mod_gizli_yetkiler(mg.ana_gorev) else mg.yetkiler end) from oyun.moderatorler mg where mg.user_id = h.id),$y$),
    -- 4) oyuncu arama listesi
    ('public.yk_oyuncular(text,text,text,integer,integer)',
     $e$'yonetici', y.yonetici,$e$,
     $y$'yonetici', (y.yonetici and not oyun.mod_gizli_mi(y.id, p)) /* bas_gizli_20261222 */,$y$),
    -- 5) talimat imzası
    ('public.basmod_talimat(text,text)',
     $e$else 'Baş Moderatör ' || coalesce(oyun.mod_kod(p.id), p.kad) end;$e$,
     $y$when exists (select 1 from oyun.moderatorler mg where mg.user_id = p.id and mg.rutbe_gizli) then btrim('Oyun Yönetimi ' || coalesce(oyun.mod_kod(p.id), '')) /* bas_gizli_20261222 */
                 else 'Baş Moderatör ' || coalesce(oyun.mod_kod(p.id), p.kad) end;$y$)
  ) as v(fn, eski, yeni)
  loop
    d := pg_get_functiondef(r.fn::regprocedure);
    if position(r.yeni in d) > 0 then continue; end if;           -- zaten yamalı
    n := (length(d) - length(replace(d, r.eski, ''))) / length(r.eski);
    if n = 0 then raise exception '%: yama noktası bulunamadı (%)', r.fn, left(r.eski, 40); end if;
    if n > 1 then raise exception '%: yama noktası tek değil (%)', r.fn, left(r.eski, 40); end if;
    execute replace(d, r.eski, r.yeni);
  end loop;
end $yama$;

-- MEÇ (mehmetemincelik): baş moderatörlüğü gizli.
update oyun.moderatorler m set rutbe_gizli = true
  from oyun.profiller pr
 where pr.id = m.user_id and lower(pr.kad) = 'mehmetemincelik' and m.rutbe = 'bas' and not m.rutbe_gizli;
