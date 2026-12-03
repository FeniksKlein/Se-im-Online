-- 03.12.2026 — Milletvekili ara seçiminde "milletvekili olmayanlar aday olamıyor" şikâyeti
-- 1) Hesap yaşı (3 gün) ara seçim adaylığında SANDIK AÇILIŞINA göre hesaplanır: başvuru günü 3 günü dolduran
--    ama sandık açılmadan dolduracak oyuncu da aday olabilir. Oy kullanma kuralı DEĞİŞMEDİ.
-- 2) Mağazadaki eski uygulama: ara seçim başvuru süresince takvimde "milletvekili aday adaylığı" kartı olarak
--    görünür; eski düğmeler (aday ol / bağımsız aday ol / geri çek) ara seçim başvurusuna yönlenir.
-- Hepsi yerinde yama (oyun._ara_mv_yama: işaret varsa ikinci kez uygulanmaz).

select oyun._ara_mv_yama('oyun.ara_mv_uygunluk(oyun.profiller,smallint,timestamptz)'::regprocedure, '/*ara_mv_yas_sandik*/',
$e$  e := oyun.uyari(pr, t);
  if e is not null then return e; end if;$e$,
$y$  /*ara_mv_yas_sandik*/
  e := oyun.uyari(pr, greatest(t, coalesce((select s.oy_bas from oyun.ara_mv_aktif() s where s.durum = 'bekliyor'), t)));
  if e is not null then
    if e like 'Hesabın en az %' then
      return e || ' Ara seçimde bu süre sandığın açıldığı ' || coalesce(oyun.tr_tarih_saat((select s.oy_bas from oyun.ara_mv_aktif() s)), 'ana') || ' anına göre sayılır; hesabın o saate kadar doldurmuyor.';
    end if;
    return e;
  end if;$y$);

-- Takvim: başvuru süresince eski uygulamada aday olma kartı çıksın
select oyun._ara_mv_yama('oyun.durum_takvim(oyun.profiller,timestamptz)'::regprocedure, '/*ara_mv_eski_istemci*/',
$e$'tur', /* ara_mv */ case when s.tur = 'mv_ara' then 'mv' else s.tur end,$e$,
$y$'tur', /* ara_mv */ /*ara_mv_eski_istemci*/ case when s.tur = 'mv_ara' and v.a = 'basvuru' then 'mv_on' when s.tur = 'mv_ara' then 'mv' else s.tur end,$y$);
select oyun._ara_mv_yama('oyun.durum_takvim(oyun.profiller,timestamptz)'::regprocedure, '/*ara_mv_adayim*/',
$e$'adayim', exists(select 1 from oyun.adaylar x where x.secim_id = s.id and x.user_id = p.id),$e$,
$y$'adayim', /*ara_mv_adayim*/ exists(select 1 from oyun.adaylar x where x.secim_id = s.id and x.user_id = p.id)
          or (s.tur = 'mv_ara' and exists(select 1 from oyun.ara_mv_basvuru b where b.secim_id = s.id and b.user_id = p.id and b.durum = 'aktif' and b.parti_id is not null)),$y$);
select oyun._ara_mv_yama('oyun.durum_takvim(oyun.profiller,timestamptz)'::regprocedure, '/*ara_mv_bagimsiz*/',
$e$'bagimsiz_adayim', case when v.bagimsiz then exists($e$,
$y$'bagimsiz_adayim', /*ara_mv_bagimsiz*/ case when s.tur = 'mv_ara' then exists(select 1 from oyun.ara_mv_basvuru b where b.secim_id = s.id and b.user_id = p.id and b.durum = 'aktif' and b.parti_id is null)
          when v.bagimsiz then exists($y$);
select oyun._ara_mv_yama('oyun.durum_takvim(oyun.profiller,timestamptz)'::regprocedure, '/*ara_mv_ucret*/',
$e$'bagimsiz_ucret', case when v.bagimsiz then$e$,
$y$'bagimsiz_ucret', /*ara_mv_ucret*/ case when s.tur = 'mv_ara' and p.parti_id is null then oyun.ara_mv_net_ucret(null, p.il_id) when v.bagimsiz then$y$);

-- Eski "Milletvekili aday adayı ol" düğmesi → ara seçim başvurusu (oturduğu il)
select oyun._ara_mv_yama('public.aday_ol(text)'::regprocedure, '/*ara_mv_eski_istemci*/',
$e$    raise exception 'Geçersiz adaylık türü.';
  end if;
$e$,
$y$    raise exception 'Geçersiz adaylık türü.';
  end if;
  /*ara_mv_eski_istemci*/
  if p_tur = 'mv_on' and not exists (select 1 from oyun.secimler x where x.tur = 'mv_on' and x.durum = 'bekliyor'
                                     and t >= x.basvuru_bas and t < x.basvuru_bit) then
    s := oyun.ara_mv_aktif();
    if s.id is not null and s.durum = 'bekliyor' and t >= s.basvuru_bas and t < s.basvuru_bit then
      if coalesce(oyun.ara_mv_bos(p.il_id), 0) <= 0 then
        raise exception 'Milletvekili ara seçimi başvurusu açık, ama % ilinde boş sandalye yok. Gündem''deki "Milletvekili Ara Seçimi" kartını açıp boş sandalyesi olan bir il seçerek başvurabilirsin; oturduğun il önemli değil.',
          (select ad from oyun.iller where id = p.il_id);
      end if;
      perform public.ara_mv_basvur(p.il_id::int);
      return public.durum();
    end if;
  end if;
$y$);

select oyun._ara_mv_yama('public.bagimsiz_aday_ol(bigint)'::regprocedure, '/*ara_mv_eski_istemci*/',
$e$begin
  select * into o
  from oyun.secimler
  where id=p_on_secim$e$,
$y$begin
  /*ara_mv_eski_istemci*/
  if exists (select 1 from oyun.secimler x where x.id = p_on_secim and x.tur = 'mv_ara') then
    if p.parti_id is not null then raise exception 'Bağımsız aday olmak için herhangi bir partiye üye olmamalısın.'; end if;
    if coalesce(oyun.ara_mv_bos(p.il_id), 0) <= 0 then
      raise exception 'Milletvekili ara seçimi başvurusu açık, ama % ilinde boş sandalye yok. Gündem''deki "Milletvekili Ara Seçimi" kartını açıp boş sandalyesi olan bir il seçerek başvurabilirsin; oturduğun il önemli değil.',
        (select ad from oyun.iller where id = p.il_id);
    end if;
    perform public.ara_mv_basvur(p.il_id::int);
    return public.durum();
  end if;
  select * into o
  from oyun.secimler
  where id=p_on_secim$y$);

select oyun._ara_mv_yama('public.adaylik_geri_cek(bigint)'::regprocedure, '/*ara_mv_eski_istemci*/',
$e$  select * into s from oyun.secimler where id = p_secim;
$e$,
$y$  select * into s from oyun.secimler where id = p_secim;
  /*ara_mv_eski_istemci*/
  if s.tur = 'mv_ara' then perform public.ara_mv_geri_cek(); return public.durum(); end if;
$y$);

select oyun._ara_mv_yama('public.bagimsiz_adaylik_geri_cek(bigint)'::regprocedure, '/*ara_mv_eski_istemci*/',
$e$begin
  select * into o from oyun.secimler$e$,
$y$begin
  /*ara_mv_eski_istemci*/
  if exists (select 1 from oyun.secimler x where x.id = p_on_secim and x.tur = 'mv_ara') then
    perform public.ara_mv_geri_cek(); return public.durum();
  end if;
  select * into o from oyun.secimler$y$);
