-- 22.12.2026 (Ercan: "Bunu acil düzenle meclis devam ediyor yayına al" — Destek #3330, Meclis Başkanvekili):
-- 1) Gündem dışı: Başkanlık birleşim sürerken de (gündem dışı bölümü geçtikten sonra da) seçtiği vekili söz sırasına alır.
--    Seçili olduğu hâlde söz sırası düşmüş istem aynı düğmeyle yeniden sıraya girer. Sınır (3) konuşanları da sayar.
-- 2) Devamsızlık (Anayasa m.84): Başkanlık oylamayı başlatamıyordu; oylama yalnız söz sırası boşalınca açılıyordu ve
--    "Sonraki maddeye geç" maddeyi oylanmadan kapatıyordu. Artık "Sonraki maddeye geç" ve "Oylamaya sun" oylamayı açar;
--    otomatik akış da madde başladıktan 2 dakika sonra söz sırasını beklemeden oylamaya geçer.
-- Canlıda: gk_baskanlik_gundem_disi_ve_devamsizlik_oylamasi.
create or replace function public.gk_gundem_disi_sec(p_id bigint, p_sec boolean default true)
 returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.gk_gundem_disi; n int;
  b oyun.gk_birlesim := oyun.gk_su_an(); v_lim int := (select gundem_disi_sayi from oyun.gk_ayar where id = 1);
  v_canli boolean; s oyun.meclis_soz;
begin
  if not (oyun.gk_yonetebilir(p.id)) then raise exception 'Gündem dışı konuşmacıları Meclis Başkanlığı seçer.'; end if;
  select * into d from oyun.gk_gundem_disi where id = p_id for update;
  if d.id is null or d.durum not in ('bekliyor', 'secildi') then raise exception 'İstem bulunamadı.'; end if;
  -- Canlı: birleşim sürüyor ve gündem dışı bölümü başlamış ya da geçmiş; seçilen vekil doğrudan söz sırasına girer.
  v_canli := coalesce(b.id is not null and b.gun = d.gun and b.durum in ('acik', 'yoklama', 'arada')
             and not exists (select 1 from oyun.gk_gundem g where g.birlesim_id = b.id and g.tur = 'gundem_disi' and g.durum = 'bekliyor'), false);
  if b.id is not null then
    select * into s from oyun.meclis_soz x
     where x.birlesim_id = b.id and x.gk and x.tur = 'gundem_disi' and x.user_id = d.user_id and x.durum in ('bekliyor', 'verildi')
     order by x.id desc limit 1;
  end if;
  if coalesce(p_sec, true) or (v_canli and d.durum = 'secildi' and s.id is null) then
    -- Seç; seçili olduğu hâlde söz sırası düşmüş istem yeniden sıraya alınır.
    if d.durum <> 'secildi' then
      select count(*) into n from oyun.gk_gundem_disi x where x.gun = d.gun and x.id <> d.id and x.durum in ('secildi', 'konustu');
      if n >= v_lim then raise exception 'Bir birleşimde en çok % gündem dışı konuşma yapılır.', v_lim; end if;
      update oyun.gk_gundem_disi set durum = 'secildi', secen = p.id where id = d.id;
    end if;
    if v_canli and s.id is null then
      if not oyun.gk_vekil(d.user_id) then raise exception 'İstem sahibi artık milletvekili değil.'; end if;
      insert into oyun.meclis_soz(user_id, tur, istek, otomatik, gk, birlesim_id, gundem_id, sira_no, konu)
      values (d.user_id, 'gundem_disi', t, oyun.gk_bitis(b), true, b.id, b.aktif_gundem,
              (select coalesce(max(x.sira_no), 0) + 1 from oyun.meclis_soz x where x.birlesim_id = b.id and x.gk and x.tur = 'gundem_disi'), d.konu);
      perform oyun.bildir(d.user_id, format('Başkanlık gündem dışı söz istemini kabul etti: "%s". Söz sırasındasın; Genel Kurul salonuna gir.', d.konu), t);
    end if;
  else
    if s.durum = 'verildi' then raise exception 'Konuşmacı kürsüde; önce konuşmanın bitmesini bekle ya da sözü kes.'; end if;
    if s.id is not null then update oyun.meclis_soz set durum = 'geri' where id = s.id; end if;
    update oyun.gk_gundem_disi set durum = 'bekliyor', secen = null where id = d.id;
  end if;
  perform oyun.gk_degisti();
  return jsonb_build_object('tamam', true);
end $f$;

do $d$
declare d text; y text;
begin
  -- "Sonraki maddeye geç": devamsızlık maddesi oylanmadan geçilmez, oylama açılır.
  d := pg_get_functiondef('public.gk_gundem_gec(bigint)'::regprocedure);
  if position('DEVAMSIZLIK_BASKAN' in d) = 0 then
    y := replace(d, $x$    if g.tur in ('grup_onerisi', 'genel_gorusme_on') and not exists (select 1 from oyun.gk_oylama o where o.gundem_id = g.id and o.durum <> 'iptal') and p_madde is null then$x$,
$x$    /*DEVAMSIZLIK_BASKAN*/ if g.tur = 'devamsizlik' and p_madde is null and not exists (select 1 from oyun.gk_oylama o where o.gundem_id = g.id and o.durum <> 'iptal') then
      perform oyun.mv_devamsizlik_oylama_ac(b.id, g.id, t);
      return jsonb_build_object('tamam', true, 'oylama', true);
    end if;
    if g.tur in ('grup_onerisi', 'genel_gorusme_on') and not exists (select 1 from oyun.gk_oylama o where o.gundem_id = g.id and o.durum <> 'iptal') and p_madde is null then$x$);
    if y = d then raise exception 'gk_gundem_gec çapası yok'; end if;
    execute y;
  end if;

  -- "Oylamaya sun": devamsızlık maddesi de sunulabilir.
  d := pg_get_functiondef('public.gk_oylamaya_sun(text)'::regprocedure);
  if position($x$'devamsizlik'$x$ in d) = 0 then
    y := replace(d, $x$g.tur not in ('grup_onerisi', 'genel_gorusme_on') then raise exception$x$,
                    $x$g.tur not in ('grup_onerisi', 'genel_gorusme_on', 'devamsizlik') then raise exception$x$);
    if y = d then raise exception 'gk_oylamaya_sun çapası (1) yok'; end if;
    d := y;
    y := replace(d, $x$  if g.tur = 'grup_onerisi' then$x$, $x$  if g.tur = 'devamsizlik' then
    v_id := oyun.mv_devamsizlik_oylama_ac(b.id, g.id, t);
  elsif g.tur = 'grup_onerisi' then$x$);
    if y = d then raise exception 'gk_oylamaya_sun çapası (2) yok'; end if;
    execute y;
  end if;

  -- Otomatik akış: devamsızlık maddesinde, başladıktan 2 dakika sonra söz sırası beklenmeden oylamaya geçilir.
  d := pg_get_functiondef('oyun.gk_ilerlet(timestamptz)'::regprocedure);
  if position('DEVAMSIZLIK_ONCE' in d) = 0 then
    y := replace(d, 'if q.id is not null then',
      $x$if q.id is not null and not /*DEVAMSIZLIK_ONCE*/ coalesce(g.tur = 'devamsizlik' and t >= g.bas + interval '2 minutes' and not exists (select 1 from oyun.gk_oylama x where x.gundem_id = g.id), false) then$x$);
    if y = d then raise exception 'gk_ilerlet çapası yok'; end if;
    execute y;
  end if;
end $d$;
