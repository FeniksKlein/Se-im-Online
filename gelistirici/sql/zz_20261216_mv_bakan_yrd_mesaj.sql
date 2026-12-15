-- 2026-12-16: Milletvekili bakan / belediye başkan / vali yardımcısı olamaz (Anayasa m.82).
-- Kural zaten işliyordu; oyuncuya gösterilen gerekçe gerçek kurala göre netleştirildi.
create or replace function oyun.makam_yrd_engel(u uuid, p_tur text, p_amir uuid)
 returns text language plpgsql stable set search_path to ''
as $function$
declare h oyun.profiller; g text;
begin
  select * into h from oyun.profiller where id = u;
  if h.id is null or coalesce(h.yasakli, false) then return 'Oyuncu bulunamadı.'; end if;
  if h.olusturma > oyun.simdi() - interval '24 hours' then return 'Yardımcı olmak için hesabın en az 24 saatlik olması gerekir.'; end if;
  if p_amir is not null and oyun.bagli_hesap_mi(p_amir, u) then return 'Bağlantılı hesaplar birbirinin yardımcısı olamaz.'; end if;
  g := coalesce(oyun.oda_siyasi_gorev(u), oyun.vali_devlet_gorevi(u));
  if g = 'milletvekilliği' then
    return format('%s milletvekili. Anayasa''nın 82. maddesine göre milletvekilleri kamu görevi alamaz; %s yardımcılığı ancak milletvekili olmayan birine verilebilir.',
                  h.kad, case p_tur when 'bakan' then 'bakan' when 'bel' then 'belediye başkan' when 'vali' then 'vali' else 'makam' end);
  end if;
  if g is not null then return format('%s başka bir görevde (%s); yardımcılık ayrı bir oyuncuya verilir.', h.kad, g); end if;
  if exists (select 1 from oyun.oda where baskan = u) then return format('%s ticaret odası başkanı; yardımcılık ayrı bir oyuncuya verilir.', h.kad); end if;
  if p_tur = 'vali' and h.parti_id is not null then return 'Vali yardımcısı partisiz olmalı (valilik tarafsızdır).'; end if;
  return null;
end $function$;
revoke all on function oyun.makam_yrd_engel(uuid,text,uuid) from public, anon, authenticated;
