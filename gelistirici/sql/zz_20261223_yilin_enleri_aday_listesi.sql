-- 23.12.2026 · YILIN ENLERİ: makam dallarında (belediye başkanı, vali, bakan, genel başkan) aday listesi TAM ve ADİL (Ercan: "Yayına al").
--  • Eskiden alfabetik ilk 25 kişi görünüyordu (97 belediye başkanının 72'si, 156 valinin 131'i gizliydi).
--  • Artık şartı taşıyan herkes listelenir; sıra her oyuncuda farklıdır (aynı oyuncuda sabit kalır), kimse hep başta çıkmaz.
--  • Adın altında o dalın makamı yazar: "MKP · Kars Belediye Başkanı", görevi bittiyse "Eski …". Finalist kartında da aynısı.
--  • Oyuncu adı, kullanıcı adı, il, bakanlık ve parti adıyla aranır. Verilmiş adaylık önerilerine dokunulmaz.

create or replace function oyun.ye_makam_liste(p_kural text, p_u uuid default null)
 returns table(user_id uuid, yazi text, arama text) language sql stable security definer set search_path to ''
as $f$
  with g as (
    select m.user_id, m.bit is null acik, m.bas, i.ad || ' Belediye Başkanı' y, i.ad a
      from oyun.makamlar m join oyun.iller i on i.id = m.il_id
     where p_kural = 'bel' and m.tur = 'bel' and (p_u is null or m.user_id = p_u)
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

do $yama$
declare f text; y text;
begin
  f := pg_get_functiondef('public.yilin_enleri_ara(text,text)'::regprocedure);
  if position('ye_makam_liste' in f) = 0 then
    y := replace(f, $a$    if length(q) < 2 and d.kural not in ('gb', 'bel', 'bakan', 'vali') then$a$, $b$    if d.kural in ('gb', 'bel', 'bakan', 'vali') then /*ye_makam_liste_20261223*/
      select coalesce(jsonb_agg(jsonb_build_object('hedef', x.id, 'ad', x.ad, 'alt', x.alt) order by x.sira, x.karma), '[]'::jsonb) into r from (
        select pr.id, oyun.gorunen_ad(pr.id) as ad,
               case when d.kural in ('gb', 'vali') and l.yazi is not null then l.yazi
                    else concat_ws(' · ', coalesce((select pt.kisa from oyun.partiler pt where pt.id = pr.parti_id), 'Bağımsız'), l.yazi) end as alt,
               case when q = '' then 3
                    when oyun.arama_katla(pr.kad) = q or oyun.arama_katla(pr.ad_soyad) = q then 0
                    when oyun.arama_katla(pr.kad) like q || '%' or oyun.arama_katla(pr.ad_soyad) like q || '%' then 1 else 2 end as sira,
               md5(u::text || d.kod || pr.id::text) as karma
          from oyun.ye_makam_liste(d.kural) l join oyun.profiller pr on pr.id = l.user_id
         where not pr.yasakli and oyun.ye_oyuncu_uygun(d.kural, pr.id, e)
           and (q = '' or position(q in oyun.arama_katla(pr.kad)) > 0 or position(q in oyun.arama_katla(pr.ad_soyad)) > 0
                or position(q in oyun.arama_katla(l.arama)) > 0)
         order by 4, 5 limit 500) x;
      return jsonb_build_object('liste', r, 'yaz', false);
    end if;
    if length(q) < 2 and d.kural not in ('gb', 'bel', 'bakan', 'vali') then$b$);
    if y = f then raise exception 'yilin_enleri_ara: yama yeri bulunamadı'; end if;
    execute y;
  end if;

  f := pg_get_functiondef('oyun.ye_hedef(text,text,text,oyun.ye_etkinlik)'::regprocedure);
  if position('ye_makam_liste' in f) = 0 then
    y := replace(f, $a$'Bağımsız'), (select i.ad from oyun.iller i where i.id = pr.il_id)),$a$,
      $b$'Bağımsız'), coalesce((select l.yazi from oyun.ye_makam_liste(p_kural, pr.id) l), (select i.ad from oyun.iller i where i.id = pr.il_id))),$b$);
    if y = f then raise exception 'ye_hedef: yama yeri bulunamadı'; end if;
    execute y;
  end if;
end $yama$;
