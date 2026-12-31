-- 27.12.2026 · MAĞAZA: GÖRÜNÜM DEĞİŞTİRME (₺79,99) ve PARTİ GEÇMİŞİNİ TEMİZLEME (₺149,99) (Ercan: "İşle")
-- · İki ürün SATIŞA KAPALI eklenir (paketler.aktif=false). App Store ve Google Play'de ürünler onaylanınca aktif=true yapılır.
-- · Görünüm Değiştirme: 1 hak = yüz, ten, saç, sakal ve göz bir kez yeniden seçilir. Cinsiyet değişmez (dolap cinsiyete bağlı).
-- · Parti Geçmişini Temizleme: kayıt SİLİNMEZ, oyunculardan gizlenir. Moderatör ve yönetici görmeye devam eder; parti geçiş ve
--   bağış kuralları (mv_gecis_engeli, parti_bagis_engel) ham kayda bakmayı sürdürür. Özgeçmişte "temizlendi" notu çıkar.
--   Şimdiki parti ve görevler kalır. Aday olan ya da genel seçim süreci süren dönemde kullanılamaz; hak durur.
create table if not exists oyun.parti_gecmis_temizlik (
  id bigint generated always as identity primary key,
  user_id uuid not null references oyun.profiller(id) on delete cascade,
  zaman timestamptz not null
);
create index if not exists parti_gecmis_temizlik_u on oyun.parti_gecmis_temizlik(user_id, zaman desc);
alter table oyun.parti_gecmis_temizlik enable row level security;
revoke all on oyun.parti_gecmis_temizlik from public, anon, authenticated;

insert into oyun.paketler(urun_id, ad, miktar, sira, tur, gun, hak, aciklama, fiyat, aktif) values
  ('secimonline.appearance_change', 'Görünüm Değiştirme', 0, -1, 'jeton', 0, 'gorunum_degis',
   'Karakterinin yüzünü, tenini, saçını, sakalını ve göz rengini bir kez yeniden seçersin. Cinsiyet değişmez; kıyafetlerin ve eşyaların sende kalır.', '₺79,99', false),
  ('secimonline.party_history_reset', 'Parti Geçmişini Temizleme', 0, -2, 'jeton', 0, 'parti_gecmis_sil',
   'Eski partilerin oyuncu kartında ve özgeçmişinde görünmez. Şimdiki partin ve görevlerin kalır; özgeçmişinde "Parti geçmişi temizlendi" notu çıkar. Adayken ve seçim sürecinde kullanılamaz.', '₺149,99', false)
on conflict (urun_id) do update set ad = excluded.ad, sira = excluded.sira, tur = excluded.tur, hak = excluded.hak, aciklama = excluded.aciklama;

-- Oyuncunun son temizlik anı; hiç temizlemediyse -infinity (bütün kayıtlar görünür)
create or replace function oyun.pgt(u uuid) returns timestamptz language sql stable set search_path to '' as $f$
  select coalesce((select max(x.zaman) from oyun.parti_gecmis_temizlik x where x.user_id = u), '-infinity'::timestamptz)
$f$;
revoke all on function oyun.pgt(uuid) from public, anon, authenticated;

-- Olağan genel/yerel seçim süreci: ön seçim başvurusunun açılmasından o dönemin son sonucuna kadar. Ara seçimler süreci başlatmaz.
create or replace function oyun.pgt_secim_bitis(t timestamptz) returns timestamptz language sql stable set search_path to '' as $f$
  select max(s.sonuc_at) from oyun.secimler s
   where not s.ara and s.durum = 'bekliyor' and s.tur in ('mv', 'bel', 'cb', 'cb2', 'mv_on', 'bel_on', 'cb_on')
     and exists (select 1 from oyun.secimler o where o.donem = s.donem and not o.ara and o.durum <> 'iptal' and o.tur in ('mv_on', 'bel_on', 'cb_on') and o.basvuru_bas <= t)
$f$;
revoke all on function oyun.pgt_secim_bitis(timestamptz) from public, anon, authenticated;

create or replace function public.parti_gecmis_temizle() returns jsonb
 language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b timestamptz;
begin
  perform 1 from oyun.profiller where id = p.id for update;
  if oyun.m2_jeton(p.id, 'parti_gecmis_sil') < 1 then raise exception 'Parti geçmişini temizleme hakkın yok.'; end if;
  if exists (select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id where a.user_id = p.id and s.durum = 'bekliyor')
     or exists (select 1 from oyun.aday_teklif x where x.hedef = p.id and x.durum = 'bekliyor' and x.son_tarih > t)
     or exists (select 1 from oyun.bel_aday_teklif x where x.hedef = p.id and x.durum = 'bekliyor' and x.son_tarih > t) then
    raise exception 'Aday olduğun seçim sonuçlanmadan parti geçmişini temizleyemezsin. Hakkın duruyor.';
  end if;
  b := oyun.pgt_secim_bitis(t);
  if b is not null then
    raise exception 'Seçim süreci sürerken parti geçmişi temizlenemez. % sonrasında kullanabilirsin; hakkın duruyor.', to_char(b at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
  end if;
  if not exists (select 1 from oyun.parti_gecis g where g.user_id = p.id and g.eski_parti is not null and g.zaman > oyun.pgt(p.id)) then
    raise exception 'Temizlenecek bir parti geçmişin yok. Hakkın duruyor.';
  end if;
  update oyun.magaza_jeton set adet = adet - 1 where user_id = p.id and kod = 'parti_gecmis_sil' and adet > 0;
  if not found then raise exception 'Parti geçmişini temizleme hakkın yok.'; end if;
  insert into oyun.parti_gecmis_temizlik(user_id, zaman) values (p.id, t);
  delete from oyun.kalkan2_yanit where anahtar = 'oyuncu_parti_gecmisi|' || md5(row(p.kad)::text);
  perform oyun.bildir(p.id, 'Parti geçmişin temizlendi. Eski partilerin artık oyuncu kartında ve özgeçmişinde görünmüyor.', t);
  return jsonb_build_object('temizlendi', true, 'zaman', t);
end $f$;
revoke all on function public.parti_gecmis_temizle() from public, anon;
grant execute on function public.parti_gecmis_temizle() to authenticated, service_role;

-- Var olan işlevlere yerinde yama: her parça tam bir kez bulunmazsa durur; ikinci çalıştırmada dokunmaz.
create or replace function pg_temp.yama(p_fn regprocedure, p_isaret text, p_cift text[]) returns void language plpgsql as $f$
declare d text := pg_get_functiondef(p_fn); i int; n int;
begin
  if strpos(d, p_isaret) > 0 then return; end if;
  for i in 1 .. array_length(p_cift, 1) / 2 loop
    n := (length(d) - length(replace(d, p_cift[2 * i - 1], ''))) / length(p_cift[2 * i - 1]);
    if n <> 1 then raise exception 'Yama % parça %: % kez bulundu', p_fn, i, n; end if;
    d := replace(d, p_cift[2 * i - 1], p_cift[2 * i]);
  end loop;
  if strpos(d, p_isaret) = 0 then raise exception 'Yama işareti yok: %', p_fn; end if;
  execute d;
end $f$;

do $do$ begin
  perform pg_temp.yama('public.krk_yenile(text,integer,text,integer,text,integer)', '/*GORUNUM_HAK*/', array[
    $a$if not k.hak then raise exception 'Yeniden seçme hakkın yok. Cinsiyet ve görünüş değiştirilemez.'; end if;$a$,
    $b$if not k.hak and oyun.m2_jeton(p.id, 'gorunum_degis') < 1 then raise exception 'Yeniden seçme hakkın yok.'; end if; /*GORUNUM_HAK*/$b$,
    $a$raise exception 'Cinsiyet değiştirilemez.'; end if;$a$,
    $b$raise exception 'Cinsiyet değiştirilemez.'; end if;
  if row(y.kod, p_ten, p_sac, p_sac_renk, coalesce(p_sakal, ''), nullif(p_goz, -1)) is not distinct from row(k.yuz, k.ten::int, k.sac, k.sac_renk::int, coalesce(k.sakal, ''), k.goz::int) then
    raise exception 'Hiçbir şeyi değiştirmedin. Hakkın duruyor.';
  end if;
  if not k.hak then -- önce ücretsiz hak, o yoksa mağazadan alınan hak düşer
    update oyun.magaza_jeton set adet = adet - 1 where user_id = p.id and kod = 'gorunum_degis' and adet > 0;
    if not found then raise exception 'Yeniden seçme hakkın yok.'; end if;
  end if;$b$]);

  perform pg_temp.yama('oyun.krk_ozet(uuid)', 'gorunum_satis', array[
    $a$'hak', coalesce(k.hak, false),$a$,
    $b$'hak', coalesce(k.hak, false) or (k.user_id is not null and oyun.m2_jeton(u, 'gorunum_degis') > 0), 'hak_ucretsiz', coalesce(k.hak, false),
    'gorunum_hak', oyun.m2_jeton(u, 'gorunum_degis'), 'gorunum_satis', exists (select 1 from oyun.paketler pk where pk.hak = 'gorunum_degis' and pk.aktif),$b$]);

  perform pg_temp.yama('oyun.oyuncu_parti_gecmisi_asil(text)', '/*PGT*/', array[
    $a$'rozet', g.rozet_at is not null) order by$a$, $b$'rozet', g.rozet_at is not null, 'gizli', g.zaman <= oyun.pgt(h.id)) order by$b$,
    $a$where user_id = h.id order by zaman desc limit 20$a$,
    $b$where user_id = h.id and (zaman > oyun.pgt(h.id) or coalesce(p.yonetici, false) or exists (select 1 from oyun.moderatorler m where m.user_id = p.id)) /*PGT*/ order by zaman desc limit 20$b$]);

  perform pg_temp.yama('public.parti_gecisleri(integer)', '/*PGT*/', array[
    $a$where g.onemli order by g.zaman desc$a$, $b$where g.onemli and not exists (select 1 from oyun.parti_gecmis_temizlik pt where pt.user_id = g.user_id and pt.zaman >= g.zaman) /*PGT*/ order by g.zaman desc$b$]);

  perform pg_temp.yama('oyun.muze_merak()', '/*PGT*/', array[
    $a$where g.yeni_parti is not null group by g.user_id order by 2 desc$a$, $b$where g.yeni_parti is not null and not exists (select 1 from oyun.parti_gecmis_temizlik pt where pt.user_id = g.user_id and pt.zaman >= g.zaman) /*PGT*/ group by g.user_id order by 2 desc$b$]);

  perform pg_temp.yama('public.oyuncu_kart(text)', '/*PGT*/', array[
    $a$from oyun.parti_gorev_gecmis pg where pg.user_id = h.id$a$, $b$from oyun.parti_gorev_gecmis pg where pg.user_id = h.id and (pg.bas > oyun.pgt(h.id) or pg.parti_id = h.parti_id) /*PGT*/$b$]);

  perform pg_temp.yama('public.milletvekili_ozgecmis(text)', '/*PGT*/', array[
    $a$from oyun.parti_gorev_gecmis pg where pg.user_id = pr.id$a$, $b$from oyun.parti_gorev_gecmis pg where pg.user_id = pr.id and (pg.bas > oyun.pgt(pr.id) or pg.parti_id = pr.parti_id) /*PGT*/$b$,
    $a$'il', i.ad, 'parti', oyun.parti_json(m.parti_id),$a$,
    $b$'il', i.ad, 'parti', case when m.bas > oyun.pgt(pr.id) or m.parti_id = pr.parti_id then oyun.parti_json(m.parti_id) end,
          'parti_gizli', m.parti_id is not null and m.bas <= oyun.pgt(pr.id) and m.parti_id is distinct from pr.parti_id,$b$,
    $a$'secildigi', oyun.parti_json(mvm.parti_id),$a$,
    $b$'secildigi', case when mvm.bas > oyun.pgt(pr.id) or mvm.parti_id = pr.parti_id then oyun.parti_json(mvm.parti_id) end,$b$]);

  perform pg_temp.yama('public.gbm_cv(text)', '/*PGT*/', array[
    $a$g7 int; g14 int; g30 int;$a$, $b$g7 int; g14 int; g30 int; tz timestamptz; /*PGT*/$b$,
    $a$  hesap_gun := greatest(0,$a$, $b$  tz := oyun.pgt(h.id);
  hesap_gun := greatest(0,$b$,
    $a$g0.user_id = h.id order by$a$, $b$g0.user_id = h.id and g0.zaman > tz order by$b$,
    $a$g.user_id = h.id and g.yeni_parti is not null)$a$, $b$g.user_id = h.id and g.yeni_parti is not null and g.zaman > tz)$b$,
    $a$g.user_id = h.id and g.eski_parti is not null)$a$, $b$g.user_id = h.id and g.eski_parti is not null and g.zaman > tz), 'parti_temiz', nullif(tz, '-infinity'::timestamptz)$b$,
    $a$'parti', (select kisa from oyun.partiler where id = m.parti_id)$a$, $b$'parti', case when m.bas > tz or m.parti_id = h.parti_id then (select kisa from oyun.partiler where id = m.parti_id) end$b$,
    $a$where i0.user_id = h.id order by$a$, $b$where i0.user_id = h.id and (i0.bas > tz or i0.parti_id = h.parti_id) order by$b$,
    $a$where k0.user_id = h.id order by$a$, $b$where k0.user_id = h.id and (k0.bas > tz or k0.parti_id = h.parti_id) order by$b$,
    $a$'parti', (select kisa from oyun.partiler where id = a.parti_id),$a$,
    $b$'parti', case when a.basvuru_at > tz or a.parti_id = h.parti_id then (select kisa from oyun.partiler where id = a.parti_id) end,
                          'parti_gizli', a.parti_id is not null and a.basvuru_at <= tz and a.parti_id is distinct from h.parti_id,$b$]);
end $do$;
