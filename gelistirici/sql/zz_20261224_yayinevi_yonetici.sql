-- 24.12.2026 · Destek #3503: yayınevinde genel kurulun atadığı yönetici (CEO) kitap basamıyordu.
-- Kitap işlemleri yalnız %50+ paya bakıyordu; büyük ortak oyuna girmeyince yayınevi kilitleniyordu.
-- Artık şirketin geri kalanıyla aynı kural: oyun.sirket_yonetici_mi (atanmış yönetici ya da %50+ ortak). Paylar değişmez.
create or replace function oyun.yayinevlerim(u uuid)
returns bigint[] language sql stable set search_path to '' as $f$
  select coalesce(array_agg(s.id), '{}'::bigint[]) from oyun.sirketler s
   where s.sektor = 'medya'
     and (s.yonetici = u or exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = u))
     and oyun.sirket_yonetici_mi(s.id, u)
$f$;
revoke all on function oyun.yayinevlerim(uuid) from public, anon, authenticated;

create or replace function oyun.kitap_yayinevi_bildir(p_yayinevi bigint, p_metin text)
returns void language sql security definer set search_path to '' as $f$
  /* yayinevi_yonetici_20261224 */
  select oyun.bildir(q.user_id, p_metin, oyun.simdi())
  from (select so.user_id from oyun.sirket_ortaklari so where so.sirket_id = p_yayinevi and so.pay >= 50
        union select s.yonetici from oyun.sirketler s where s.id = p_yayinevi and s.yonetici is not null) q;
$f$;

select oyun.yama_tek('public.uc_kitap_islem(text,bigint,jsonb)'::regprocedure, 'yayinevi_yonetici_20261224',
  array[$a$if s.id is null or not exists (
    select 1 from oyun.sirket_ortaklari
    where sirket_id=s.id and user_id=u and pay>=50
  ) then raise exception 'Yayınevini yönetme yetkin yok'; end if;$a$],
  array[$b$/* yayinevi_yonetici_20261224 */ if s.id is null or not coalesce(oyun.sirket_yonetici_mi(s.id, u), false)
  then raise exception 'Yayınevini yalnız şirketin yöneticisi (CEO) ya da en az %%50 pay sahibi yönetebilir'; end if;$b$],
  array[1]);

select oyun.yama_tek('public.kitap_imza_islem(text,bigint,jsonb)'::regprocedure, 'yayinevi_yonetici_20261224',
  array[$a$yonetici := exists(select 1 from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id and s.aktif
                        where o.sirket_id = k.yayinevi and o.user_id = u and o.pay >= 50);$a$],
  array[$b$yonetici := exists(select 1 from oyun.sirketler s where s.id = k.yayinevi and s.aktif)
                and coalesce(oyun.sirket_yonetici_mi(k.yayinevi, u), false); /* yayinevi_yonetici_20261224 */$b$],
  array[1]);

select oyun.yama_tek('public.uc_kitap_panel()'::regprocedure, 'yayinevi_yonetici_20261224',
  array[
    $a$saat int := oyun.kitap_inceleme_saat(); r record;$a$,
    $a$k.yayinevi in (select so.sirket_id from oyun.sirket_ortaklari so where so.user_id=u and so.pay>=50)$a$,
    $a$from oyun.sirketler s join oyun.sirket_ortaklari o on o.sirket_id=s.id
  where s.aktif and s.sektor='medya' and o.user_id=u and o.pay>=50)$a$,
    $a$or exists(select 1 from oyun.sirket_ortaklari o
     where o.sirket_id=k.yayinevi and o.user_id=u and o.pay>=50)$a$,
    $a$k.yayinevi = any(array(select so9.sirket_id from oyun.sirket_ortaklari so9 where so9.user_id=u and so9.pay>=50))$a$,
    $a$or exists(
    select 1 from oyun.sirket_ortaklari o where o.sirket_id=k.yayinevi
    and o.user_id=u and o.pay>=50)$a$
  ],
  array[
    $b$saat int := oyun.kitap_inceleme_saat(); r record; yv bigint[] := oyun.yayinevlerim(auth.uid()); /* yayinevi_yonetici_20261224 */$b$,
    $b$k.yayinevi = any(yv)$b$,
    $b$from oyun.sirketler s where s.aktif and s.id = any(yv))$b$,
    $b$or k.yayinevi = any(yv)$b$,
    $b$k.yayinevi = any(yv)$b$,
    $b$or k.yayinevi = any(yv)$b$
  ],
  array[1, 1, 1, 1, 2, 1]);

select oyun.yama_tek('oyun.kitap_rekabet_asil()'::regprocedure, 'yayinevi_yonetici_20261224',
  array[
    $a$  hd date := oyun.hafta_bas(oyun.simdi());$a$,
    $a$exists(select 1 from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = u and o.pay >= 50)$a$,
    $a$exists(select 1 from oyun.sirket_ortaklari o where o.sirket_id = k.yayinevi and o.user_id = u and o.pay >= 50)$a$
  ],
  array[
    $b$  yv bigint[] := oyun.yayinevlerim(p.id); /* yayinevi_yonetici_20261224 */
  hd date := oyun.hafta_bas(oyun.simdi());$b$,
    $b$(s.id = any(yv))$b$,
    $b$(k.yayinevi = any(yv))$b$
  ],
  array[1, 1, 2]);
