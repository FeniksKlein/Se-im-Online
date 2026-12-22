-- 22.12.2026 · GENEL KURUL DEVAM CETVELİ (2026.12.22-5)
-- Ercan: "milletvekillerinin mecliste genel kuruldayken meclisi daha ciddiye alabileceği … yenilikler özellikler getir".
-- Her birleşimin yoklamasında "Buradayım" diyen milletvekilleri herkese açık bir cetvelde görünür:
-- grup grup devam oranı + hazır bulunanların adları. Yalnız okuma; oyuncu verisine dokunmaz, ceza/ödül yok.
-- Ekran: gelistirici/www/tbmm_salon.js › devamAc (tutanak arşivi, son birleşim kartı, Sıram sekmesi).
-- Grup üye sayıları BUGÜNKÜ Meclis dağılımıdır (eski birleşimde o günkü dağılım saklanmıyor); ekranda böyle yazar.
create or replace function public.gk_devam_cetveli(p_birlesim bigint)
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.gk_birlesim; j jsonb;
begin
  select * into b from oyun.gk_birlesim where id = p_birlesim;
  if b.id is null or b.acilis is null then raise exception 'Birleşim bulunamadı.'; end if;
  with yk as (select distinct k.user_id from oyun.gk_yoklama y join oyun.gk_yoklama_kayit k on k.yoklama_id = y.id where y.birlesim_id = b.id),
       mv as (select m.user_id, coalesce(pr.parti_id, 0) pid from oyun.makamlar m join oyun.profiller pr on pr.id = m.user_id where m.tur = 'mv' and m.bit is null),
       hz as (select pr.id, coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) ad, coalesce(pr.parti_id, 0) pid,
                     (select i.ad from oyun.makamlar m join oyun.iller i on i.id = m.il_id
                       where m.user_id = pr.id and m.tur = 'mv' order by (m.bit is null) desc, m.bas desc limit 1) il
                from yk join oyun.profiller pr on pr.id = yk.user_id),
       ps as (select pid, count(*) n from mv group by pid),
       ph as (select pid, count(*) n from hz group by pid),
       pt as (select coalesce(ps.pid, ph.pid) pid, coalesce(ps.n, 0) vekil, coalesce(ph.n, 0) hazir from ps full join ph on ph.pid = ps.pid)
  select jsonb_build_object(
    'birlesim', jsonb_build_object('id', b.id, 'no', b.no, 'tur', b.tur, 'durum', b.durum, 'acilis', b.acilis, 'kapanis', b.kapanis),
    'yoklama_var', exists (select 1 from oyun.gk_yoklama y where y.birlesim_id = b.id),
    'vekil', (select count(*) from mv),
    'hazir_sayi', (select count(*) from hz),
    'ben', case when exists (select 1 from mv where mv.user_id = p.id) or exists (select 1 from yk where yk.user_id = p.id)
                then exists (select 1 from yk where yk.user_id = p.id) end,
    'partiler', coalesce((select jsonb_agg(jsonb_build_object('kisa', coalesce(pa.kisa, 'Bağımsız'), 'renk', coalesce(pa.renk, '#8E97B5'), 'vekil', pt.vekil, 'hazir', pt.hazir)
                                 order by (pt.pid = 0), pt.vekil desc, pt.pid)
                          from pt left join oyun.partiler pa on pa.id = pt.pid where pt.vekil > 0 or pt.hazir > 0), '[]'::jsonb),
    'hazir', coalesce((select jsonb_agg(jsonb_build_object('ad', x.ad, 'il', x.il, 'kisa', x.kisa) order by x.sira_pid, x.ad)
                       from (select hz.ad, hz.il, pa.kisa, (hz.pid = 0)::int * 1000000 + hz.pid sira_pid
                               from hz left join oyun.partiler pa on pa.id = hz.pid order by 4, 1 limit 700) x), '[]'::jsonb))
    into j;
  return j;
end $f$;

revoke all on function public.gk_devam_cetveli(bigint) from public, anon;
grant execute on function public.gk_devam_cetveli(bigint) to authenticated;
