-- 23.12.2026 · YILIN ENLERİ: BÜTÜN dallarda tam aday listesi (Ercan: "diğer tüm adaylıklarda böyle bir listeleme olabilsin, kalanı göremiyoruz").
--  • Yeni RPC yilin_enleri_liste(dal, arama, ofset, adet): 50'şer sayfa + toplam sayı. Hiçbir aday gizli kalmaz.
--  • Sıra: son 7 günde oyuna girenler önce; içinde her oyuncuya göre karışık ama sabit. Kitaplar en çok satandan başlar.
--  • Arama: ad, kullanıcı adı, il, bakanlık, parti; gazete/kanal/kitap/dernek/şirkette sahip adı da.
--  • Eski uygulamalar yilin_enleri_ara'yı çağırmaya devam eder (artık 300 satıra kadar). Verilmiş önerilere dokunulmaz.

create or replace function oyun.ye_makam_liste(p_kural text, p_u uuid default null)
 returns table(user_id uuid, yazi text, arama text) language sql stable security definer set search_path to ''
as $f$
  with g as (
    select m.user_id, m.bit is null acik, m.bas, concat_ws(' ', i.ad, case m.tur when 'bel' then 'Belediye Başkanı' else 'Milletvekili' end) y, i.ad a
      from oyun.makamlar m left join oyun.iller i on i.id = m.il_id
     where p_kural in ('bel', 'mv') and m.tur = p_kural and (p_u is null or m.user_id = p_u)
    union all
    select b.user_id, coalesce(b.aktif, false), b.bas, i.ad || ' İl Başkanı', i.ad
      from oyun.il_baskanlik b join oyun.iller i on i.id = b.il_id
     where p_kural = 'il_bsk' and (p_u is null or b.user_id = p_u)
    union all
    select v.hedef, v.durum = 'aktif' and v.bitis is null, v.bas, i.ad || ' Valisi', i.ad
      from oyun.icisleri_atama v join oyun.iller i on i.id = v.il_id
     where p_kural = 'vali' and v.tur = 'vali' and v.bas is not null and (p_u is null or v.hedef = p_u)
    union all
    select m.user_id, m.bit is null, m.bas, regexp_replace(b.ad, 'Bakanlığı$', 'Bakanı'), b.ad
      from oyun.makamlar m join oyun.bakanliklar b on b.kod = m.bakanlik
     where p_kural = 'bakan' and m.tur = 'bakan' and (p_u is null or m.user_id = p_u)
    union all
    select pt.gb, true, pt.kurulus, pt.kisa || ' Genel Başkanı', pt.ad || ' ' || pt.kisa
      from oyun.partiler pt
     where p_kural = 'gb' and pt.gb is not null and not coalesce(pt.kapali, false) and (p_u is null or pt.gb = p_u)
    union all
    select k.user_id, false, s.sonuc_at, pt.kisa || ' Genel Başkanı', pt.ad || ' ' || pt.kisa
      from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id join oyun.partiler pt on pt.id = k.parti_id
     where p_kural = 'gb' and s.tur = 'kurultay' and (p_u is null or k.user_id = p_u))
  select g.user_id,
         (array_agg(case when g.acik then g.y else 'Eski ' || g.y end order by g.acik desc, g.bas desc nulls last))[1],
         string_agg(distinct g.a, ' ')
    from g where g.user_id is not null group by g.user_id
$f$;
revoke all on function oyun.ye_makam_liste(text, uuid) from public, anon, authenticated;

create or replace function public.yilin_enleri_liste(p_dal text, p_q text default '', p_ofset integer default 0, p_adet integer default 50)
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare u uuid := auth.uid(); e oyun.ye_etkinlik := oyun.ye_gecerli(); d oyun.ye_dal; t timestamptz := oyun.simdi();
  q text := oyun.arama_katla(left(btrim(regexp_replace(coalesce(p_q, ''), '^@+|\s+', ' ', 'g')), 40));
  v_of int := greatest(0, coalesce(p_ofset, 0)); v_ad int := greatest(1, least(coalesce(p_adet, 50), 500));
  v_cb uuid; v_cbp bigint; r jsonb; v_top int;
begin
  if u is null or not exists (select 1 from oyun.profiller pr where pr.id = u and not pr.yasakli) then raise exception 'Oyuncu oturumu gerekli.'; end if;
  if e.id is null then raise exception 'Etkinlik bulunamadı.'; end if;
  select * into d from oyun.ye_dal where etkinlik_id = e.id and kod = p_dal;
  if d.kod is null or d.tur = 'kursu' then raise exception 'Bu dalda aday gösterilmez.'; end if;
  if d.kural = 'muhalefet' then
    v_cb := oyun.cb_kim(); select pr.parti_id into v_cbp from oyun.profiller pr where pr.id = v_cb;
  end if;
  with ml as materialized (
    select l.* from oyun.ye_makam_liste(d.kural) l where d.tur = 'oyuncu' and d.kural in ('gb', 'bel', 'bakan', 'vali', 'mv', 'il_bsk')
  ), h as (
    select pr.id::text hedef, coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) ad, pr.kad kad,
           coalesce(ml.arama, i.ad) ek, case when pr.son_gorulme > t - interval '7 days' then 0 else 1 end grup, 0::numeric satilan,
           case when d.kural in ('gb', 'vali') and ml.yazi is not null then ml.yazi
                else concat_ws(' · ', coalesce(pt.kisa, 'Bağımsız'), coalesce(ml.yazi, i.ad)) end alt
      from oyun.profiller pr left join ml on ml.user_id = pr.id
      left join oyun.partiler pt on pt.id = pr.parti_id left join oyun.iller i on i.id = pr.il_id
     where d.tur = 'oyuncu' and not pr.yasakli
       and case d.kural
         when 'herkes' then true
         when 'cikis' then pr.olusturma >= e.toren - make_interval(days => e.cikis_gun)
         when 'muhalefet' then pr.id is distinct from v_cb and coalesce(pr.parti_id, -1) is distinct from coalesce(v_cbp, -2)
           and not exists (select 1 from oyun.makamlar m where m.user_id = pr.id and m.bit is null and m.tur in ('cb', 'bakan', 'cb_yardimcisi'))
         when 'is_insani' then exists (select 1 from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id where o.user_id = pr.id and s.aktif and o.pay >= 25)
         when 'avukat' then exists (select 1 from oyun.avukat_ruhsat a where a.user_id = pr.id and a.durum = 'aktif')
         else ml.user_id is not null end
    union all
    select g.id::text, g.ad, null, oyun.gorunen_ad(g.sahip), 0, 0, 'Sahibi ' || oyun.gorunen_ad(g.sahip) from oyun.oyuncu_gazeteleri g where d.tur = 'gazete' and g.aktif
    union all
    select k.id::text, k.ad, null, oyun.gorunen_ad(k.sahip), 0, 0, 'Sahibi ' || oyun.gorunen_ad(k.sahip) from oyun.tv_kanal k where d.tur = 'tv' and k.aktif
    union all
    select b.id::text, b.baslik, null, oyun.gorunen_ad(b.yazar), 0, coalesce(b.satilan, 0), 'Yazarı ' || oyun.gorunen_ad(b.yazar) from oyun.uc_kitap b where d.tur = 'kitap' and b.durum = 'yayinda'
    union all
    select k.id::text, k.ad, null, oyun.gorunen_ad(k.baskan), 0, 0, nullif(btrim(k.alan), '') from oyun.dernekler k where d.tur = 'dernek' and not coalesce(k.kapali, false)
    union all
    select pt.id::text, pt.ad, pt.kisa, oyun.gorunen_ad(pt.gb), 0, 0, concat_ws(' · ', pt.kisa, 'Genel Başkanı ' || oyun.gorunen_ad(pt.gb)) from oyun.partiler pt where d.tur = 'parti' and not coalesce(pt.kapali, false)
    union all
    select s.id::text, s.ad, null, oyun.gorunen_ad(o.user_id), 0, 0, 'En büyük ortağı ' || oyun.gorunen_ad(o.user_id)
      from oyun.sirketler s left join lateral (select x.user_id from oyun.sirket_ortaklari x where x.sirket_id = s.id order by x.pay desc, x.user_id limit 1) o on true
     where d.tur = 'sirket' and s.aktif
  ), z as (
    select h.*, case when q = '' then 0
                     when oyun.arama_katla(h.ad) = q or oyun.arama_katla(h.kad) = q then 0
                     when oyun.arama_katla(h.ad) like q || '%' or oyun.arama_katla(h.kad) like q || '%' then 1
                     when position(q in oyun.arama_katla(h.ad)) > 0 or position(q in oyun.arama_katla(h.kad)) > 0 then 2 else 3 end sira
      from h
     where q = '' or position(q in oyun.arama_katla(h.ad)) > 0 or position(q in oyun.arama_katla(h.kad)) > 0 or position(q in oyun.arama_katla(h.ek)) > 0
  ), s as (
    select z.hedef, z.ad, z.alt, row_number() over (order by z.sira, z.grup, z.satilan desc, md5(u::text || d.kod || z.hedef)) no, count(*) over () toplam from z
  )
  select coalesce(jsonb_agg(jsonb_build_object('hedef', s.hedef, 'ad', s.ad, 'alt', s.alt) order by s.no) filter (where s.no > v_of and s.no <= v_of + v_ad), '[]'::jsonb),
         coalesce(max(s.toplam), 0) into r, v_top from s;
  return jsonb_build_object('liste', r, 'toplam', v_top, 'ofset', v_of, 'yaz', false);
end $f$;

create or replace function public.yilin_enleri_ara(p_dal text, p_q text default ''::text)
 returns jsonb language sql stable security definer set search_path to ''
as $f$ /*ye_makam_liste_20261223*/ select public.yilin_enleri_liste(p_dal, p_q, 0, 300) $f$;

revoke all on function public.yilin_enleri_liste(text, text, integer, integer), public.yilin_enleri_ara(text, text) from public, anon, authenticated;
grant execute on function public.yilin_enleri_liste(text, text, integer, integer), public.yilin_enleri_ara(text, text) to authenticated, service_role;
do $k$ begin
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma (ad, kaynak) values ('yilin_enleri_liste', 'elle') on conflict (ad) do nothing;
  end if;
end $k$;
