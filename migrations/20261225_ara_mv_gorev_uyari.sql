-- 25.12.2026 (Destek #3565): Belediye başkanı, bakan vb. milletvekili ara seçimine başvurunca,
-- seçilirse mevcut görevinin biteceği hemen bildirilir (eski uygulama sürümlerinde de çalışır).
create or replace function oyun.ara_mv_gorev_uyari(u uuid) returns text
language sql stable set search_path to '' as $f$
  select string_agg(x.ad, ' ve ' order by x.ad) from (
    select distinct case m.tur
      when 'bel' then coalesce((select i.ad || ' ' from oyun.iller i where i.id = m.il_id), '') || 'belediye başkanlığın'
      when 'bakan' then 'bakanlığın'
      when 'cb_yardimcisi' then 'Cumhurbaşkanı Yardımcılığın'
      when 'hukumet_sozcu' then 'Hükümet Sözcülüğün'
      when 'cb_sozcu' then 'Cumhurbaşkanlığı Sözcülüğün'
      when 'elci' then 'büyükelçiliğin' end ad
    from oyun.makamlar m
    where m.user_id = u and m.bit is null
      and m.tur in ('bel','bakan','cb_yardimcisi','hukumet_sozcu','cb_sozcu','elci')) x
$f$;
revoke all on function oyun.ara_mv_gorev_uyari(uuid) from public, anon, authenticated;

do $yama$
declare d text := pg_get_functiondef('public.ara_mv_basvur(integer)'::regprocedure); y text;
begin
  if d like '%ara_mv_gorev_uyari%' then return; end if;
  y := replace(d, '  return public.ara_mv_durum();',
$k$  /*ara_mv_gorev_uyari 25.12.2026*/
  if oyun.ara_mv_gorev_uyari(p.id) is not null then
    perform oyun.bildir(p.id, format('Dikkat: %s milletvekilliği ara seçimine başvurdun. Seçilirsen %s sona erer ve geri verilmez. Vazgeçersen %s tarihine kadar Gündem › Milletvekili Ara Seçimi ekranından başvurunu geri çekebilirsin.',
      (select ad from oyun.iller where id = p_il), oyun.ara_mv_gorev_uyari(p.id), oyun.tr_tarih_saat(s.basvuru_bit)), t);
  end if;
  return public.ara_mv_durum();$k$);
  if y = d then raise exception 'ara_mv_basvur yamalanamadı'; end if;
  execute y;
end $yama$;
