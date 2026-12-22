-- 22.12.2026 (Ercan: "Yılın enlerine yılın valisi, yılın partisi vs ekle"): 4 yeni dal — Vali, Parti, Şirket, İl Başkanı. Toplam 18 dal.
-- Parti ödülünün rozeti genel başkana, şirketinki en büyük ortağa gider. Aday gösterme başlamadan eklendi.
alter table oyun.ye_dal drop constraint if exists ye_dal_tur_check;
alter table oyun.ye_dal add constraint ye_dal_tur_check check (tur in ('oyuncu','gazete','tv','kitap','dernek','kursu','parti','sirket'));
create index if not exists icisleri_atama_hedef_tur on oyun.icisleri_atama (hedef, tur);
create index if not exists il_baskanlik_user on oyun.il_baskanlik (user_id);

do $yama$
declare d text; r record; i int;
begin
  for r in select * from (values
    ('oyun.ye_oyuncu_uygun(text,uuid,oyun.ye_etkinlik)', $a$when 'vali' then$a$, array[
      $a$when 'muhalefet' then$a$,
      $a$when 'vali' then exists (select 1 from oyun.icisleri_atama v where v.hedef = u and v.tur = 'vali' and v.bas is not null)
    when 'il_bsk' then exists (select 1 from oyun.il_baskanlik b where b.user_id = u)
    when 'muhalefet' then$a$]),
    ('oyun.ye_hedef(text,text,text,oyun.ye_etkinlik)', $a$p_tur = 'parti'$a$, array[
      $a$d.baskan from oyun.dernekler d where d.id = n and not coalesce(d.kapali, false);$a$,
      $a$d.baskan from oyun.dernekler d where d.id = n and not coalesce(d.kapali, false);
  elsif p_tur = 'parti' then
    return query select pt.ad, concat_ws(' · ', pt.kisa, 'Genel Başkanı ' || oyun.gorunen_ad(pt.gb)), pt.gb from oyun.partiler pt where pt.id = n and not coalesce(pt.kapali, false);
  elsif p_tur = 'sirket' then
    return query select s.ad, 'Şirket · en büyük ortağı ' || oyun.gorunen_ad(o.user_id), o.user_id
      from oyun.sirketler s cross join lateral (select x.user_id from oyun.sirket_ortaklari x where x.sirket_id = s.id order by x.pay desc, x.user_id limit 1) o
     where s.id = n and s.aktif;$a$]),
    ('public.yilin_enleri_ara(text,text)', $a$d.tur = 'parti'$a$, array[
      $a$'gb', 'bel', 'bakan')$a$, $a$'gb', 'bel', 'bakan', 'vali')$a$,
      $a$where not coalesce(k.kapali, false) and (q = '' or position(q in oyun.arama_katla(k.ad)) > 0) order by k.ad limit 40) x;$a$,
      $a$where not coalesce(k.kapali, false) and (q = '' or position(q in oyun.arama_katla(k.ad)) > 0) order by k.ad limit 40) x;
  elsif d.tur = 'parti' then
    select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.ad), '[]'::jsonb) into r from (
      select pt.id, pt.ad, concat_ws(' · ', pt.kisa, 'Genel Başkanı ' || oyun.gorunen_ad(pt.gb)) as alt from oyun.partiler pt
       where not coalesce(pt.kapali, false) and (q = '' or position(q in oyun.arama_katla(pt.ad)) > 0 or position(q in oyun.arama_katla(pt.kisa)) > 0) order by pt.ad limit 40) x;
  elsif d.tur = 'sirket' then
    select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.ad), '[]'::jsonb) into r from (
      select s.id, s.ad, 'En büyük ortağı ' || oyun.gorunen_ad((select o.user_id from oyun.sirket_ortaklari o where o.sirket_id = s.id order by o.pay desc, o.user_id limit 1)) as alt
        from oyun.sirketler s where s.aktif and (q = '' or position(q in oyun.arama_katla(s.ad)) > 0) order by s.ad limit 40) x;$a$])
  ) v(fn, isaret, c) loop
    d := pg_get_functiondef(r.fn::regprocedure);
    if strpos(d, r.isaret) > 0 then continue; end if;
    for i in 1..array_length(r.c, 1) / 2 loop
      if strpos(d, r.c[2*i-1]) = 0 then raise exception 'yilin_enleri_yeni_dallar: % içinde % bulunamadı', r.fn, r.c[2*i-1]; end if;
      d := replace(d, r.c[2*i-1], r.c[2*i]);
    end loop;
    execute d;
  end loop;
end $yama$;

do $dal$
declare e oyun.ye_etkinlik;
begin
  select * into e from oyun.ye_etkinlik where yil = 2026 for update;
  if e.id is null or e.finalist_tamam or exists (select 1 from oyun.ye_dal where etkinlik_id = e.id and kod = 'vali') then return; end if;
  update oyun.ye_dal set sira = sira + 100 where etkinlik_id = e.id;
  insert into oyun.ye_dal (etkinlik_id, kod, sira, ad, aciklama, tur, kural, finalist) values
    (e.id, 'sirket',     201, 'Yılın Şirketi',    'Yılın en başarılı şirketi',                              'sirket', 'herkes', 3),
    (e.id, 'il_baskani', 202, 'Yılın İl Başkanı', 'Bu yıl bir partinin il başkanlığını yapanlar arasından', 'oyuncu', 'il_bsk', 3),
    (e.id, 'vali',       203, 'Yılın Valisi',     'Bu yıl valilik yapanlar arasından',                      'oyuncu', 'vali',   3),
    (e.id, 'parti',      204, 'Yılın Partisi',    'Yılın en başarılı siyasi partisi',                       'parti',  'herkes', 3);
  update oyun.ye_dal x set sira = z.s
    from unnest(array['cikis','kursu','kitap','gazete','tv','dernek','avukat','sirket','is_insani','il_baskani','vali','belediye','milletvekili','bakan','muhalefet','genel_baskan','parti','siyasetci'])
         with ordinality z(kod, s) where x.etkinlik_id = e.id and x.kod = z.kod;
  delete from oyun.genel_onbellek where anahtar = 'ye:ortak:' || e.id;
end $dal$;
