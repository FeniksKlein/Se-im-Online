-- 22.12.2026 · GİZLİ BAŞ MODERATÖR 2 (Ercan: "hiçbir şeyde MEÇ'in baş mod olduğunu diğerleri görmesin, göreceği yerlerde yazmasın")
--  zz_20261222_mod_bas_gizli.sql'den SONRA çalışır. oyun.moderatorler.rutbe_gizli = true olan kişinin rütbesi ve yönetici
--  yetkisi artık yalnız KENDİSİNE ve KURUCUYA (moderatör tablosunda olmayan yönetici) görünür; diğer baş moderatörlere de görünmez.
--  Yetkileri değişmez. Ek kapatılan yerler: yaptırım ve kurum durdurma listeleri (adının yanında "kurucu" yazıyordu → "Oyun Yönetimi"),
--  eski oyuncu paneli (admin_oyuncu), oyuncu listesi (yp_oyuncular), Ekip yönetimi (admin_mod_ekip, basmod_ekip), ret iletileri.

create or replace function oyun.mod_gizli_mi(p_hedef uuid, p_bakan oyun.profiller)
 returns boolean language sql stable set search_path to '' as $f$
  select coalesce(
        p_hedef is distinct from p_bakan.id
    and not (coalesce(p_bakan.yonetici, false) and not exists (select 1 from oyun.moderatorler b where b.user_id = p_bakan.id))
    and exists (select 1 from oyun.moderatorler m where m.user_id = p_hedef and m.rutbe = 'bas' and m.rutbe_gizli), false)
$f$;

-- Kararı verenin adı: gizli baş moderatörse "Oyun Yönetimi".
create or replace function oyun.mod_gizli_ad(p_kisi uuid, p_bakan uuid)
 returns text language sql stable set search_path to '' as $f$
  select case when p_kisi is not null and exists (select 1 from oyun.moderatorler m where m.user_id = p_kisi and m.rutbe_gizli)
                   and oyun.mod_gizli_mi(p_kisi, (select b from oyun.profiller b where b.id = p_bakan)) then 'Oyun Yönetimi'
              else oyun.kad(p_kisi) end
$f$;
revoke all on function oyun.mod_gizli_mi(uuid, oyun.profiller) from public, anon, authenticated;
revoke all on function oyun.mod_gizli_ad(uuid, uuid) from public, anon, authenticated;

do $yama$
declare r record; d text; n int; f regprocedure;
begin
  for r in select * from (values
    ('oyun','mod_kisit_json', $e$'veren', oyun.kad(k.veren)$e$, $y$'veren', case when k.veren_yonetici then oyun.mod_gizli_ad(k.veren, ben) else oyun.kad(k.veren) end$y$),
    ('oyun','mod_kisit_json', $e$'onaylayan', oyun.kad(k.onaylayan)$e$, $y$'onaylayan', case when k.veren_yonetici then oyun.mod_gizli_ad(k.onaylayan, ben) else oyun.kad(k.onaylayan) end$y$),
    ('oyun','mkd_json', $e$'veren', oyun.kad(d.veren)$e$, $y$'veren', case when d.veren_yonetici then oyun.mod_gizli_ad(d.veren, p.id) else oyun.kad(d.veren) end$y$),
    ('oyun','mkd_json', $e$'onaylayan', oyun.kad(d.onaylayan)$e$, $y$'onaylayan', case when d.veren_yonetici then oyun.mod_gizli_ad(d.onaylayan, p.id) else oyun.kad(d.onaylayan) end$y$),
    ('public','admin_oyuncu', $e$'yonetici', h.yonetici,$e$, $y$'yonetici', (h.yonetici and not oyun.mod_gizli_mi(h.id, p)),$y$),
    ('public','yp_oyuncular', $e$'yonetici', coalesce(y.yonetici, false),$e$, $y$'yonetici', (coalesce(y.yonetici, false) and not oyun.mod_gizli_mi(y.id, p)),$y$),
    ('public','basmod_ekip', $e$'rutbe', m.rutbe,$e$, $y$'rutbe', case when oyun.mod_gizli_mi(m.user_id, p) then 'moderator' else m.rutbe end,$y$),
    ('public','basmod_ekip', $e$order by (m.rutbe = 'bas') desc$e$, $y$order by (m.rutbe = 'bas' and not oyun.mod_gizli_mi(m.user_id, p)) desc$y$),
    ('public','admin_mod_ekip', $e$'rutbe', m.rutbe,$e$, $y$'rutbe', case when oyun.mod_gizli_mi(m.user_id, p) then 'moderator' else m.rutbe end,$y$),
    ('public','admin_mod_ekip', $e$'yetkiler', to_jsonb(m.yetkiler),$e$, $y$'yetkiler', to_jsonb(case when oyun.mod_gizli_mi(m.user_id, p) then oyun.mod_gizli_yetkiler(m.ana_gorev) else m.yetkiler end),$y$),
    ('public','admin_mod_ekip', $e$'ek', to_jsonb(case when$e$, $y$'ek', to_jsonb(case when oyun.mod_gizli_mi(m.user_id, p) then '{}'::text[] when$y$),
    ('public','admin_mod_ekip', $e$'kritik', to_jsonb(array(select x from unnest(m.yetkiler) x where$e$, $y$'kritik', to_jsonb(array(select x from unnest(m.yetkiler) x where not oyun.mod_gizli_mi(m.user_id, p) and$y$),
    ('public','admin_mod_ekip', $e$order by (m.rutbe = 'bas') desc$e$, $y$order by (m.rutbe = 'bas' and not oyun.mod_gizli_mi(m.user_id, p)) desc$y$),
    ('public','admin_mod_kaydet', $e$if h.yonetici then raise$e$, $y$if oyun.mod_gizli_mi(h.id, p) then raise exception 'Bu moderatörün görevini yalnız oyun kurucusu değiştirir.'; end if;
  if h.yonetici then raise$y$),
    ('public','admin_moderator_ayarla', $e$if h.yonetici then raise$e$, $y$if oyun.mod_gizli_mi(h.id, p) then raise exception 'Bu moderatörün görevini yalnız oyun kurucusu değiştirir.'; end if;
  if h.yonetici then raise$y$),
    ('oyun','bas_hedef_mod', $e$raise exception 'Baş moderatörün görevini yalnız kurucu değiştirir.'$e$, $y$raise exception 'Bu moderatörün görevini yalnız oyun kurucusu değiştirir.'$y$),
    ('oyun','mod_koruma', $e$'Yöneticiye işlem yapamazsın;$e$, $y$'Oyun yönetimi ekibinin hesabına işlem yapamazsın;$y$),
    ('oyun','mod_kucuk_ceza_hazirla', $e$'Yönetici hesabına uygulanamaz.'$e$, $y$'Oyun yönetimi ekibinin hesabına uygulanamaz.'$y$),
    ('public','mod_kisit_uygula', $e$'Yönetici hesabına uygulanamaz.'$e$, $y$'Oyun yönetimi ekibinin hesabına uygulanamaz.'$y$),
    ('public','yk_engelle', $e$'Yönetici hesabı engellenemez.'$e$, $y$'Oyun yönetimi ekibinin hesabı engellenemez.'$y$)
  ) v(s, fn, eski, yeni) loop
    select p.oid::regprocedure into strict f from pg_proc p join pg_namespace ns on ns.oid = p.pronamespace where ns.nspname = r.s and p.proname = r.fn;
    d := pg_get_functiondef(f);
    if position(r.yeni in d) > 0 then continue; end if;
    n := (length(d) - length(replace(d, r.eski, ''))) / length(r.eski);
    if n <> 1 then raise exception '%: yama noktası % kez bulundu: %', f, n, left(r.eski, 60); end if;
    execute replace(d, r.eski, r.yeni);
  end loop;
end $yama$;
