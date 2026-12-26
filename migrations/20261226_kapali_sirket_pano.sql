-- 26.12.2026 (Destek #3749): kapanan şirketin pano geliri şirket kasasında takılı kalıyordu.
-- 1) Kapalı şirkete gelen pano parası (kira, teklif iadesi) ortaklara payı oranında ödenir.
-- 2) Tek ortaklı şirket kapanınca sürmekte olan pano işletme hakkı ortağın kendisine geçer (Panolarım'da görünür, fiyatını değiştirebilir).
do $y$
declare d text := pg_get_functiondef((select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'pano_odeme'));
  eski text := '  elsif p_tur = ''sirket'' then
';
begin
  if position('KAPALI_SIRKET' in d) > 0 then return; end if;
  if (length(d) - length(replace(d, eski, ''))) / length(eski) <> 1 then raise exception 'pano_odeme yama yeri bulunamadı'; end if;
  execute replace(d, eski, '  elsif p_tur = ''sirket'' and p_tutar > 0 and exists (select 1 from oyun.sirketler s where s.id = p_id and not s.aktif)
        and exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_id and o.pay > 0) then /*KAPALI_SIRKET*/
    perform oyun.para_islem(o.user_id, round(p_tutar * o.pay / (select sum(z.pay) from oyun.sirket_ortaklari z where z.sirket_id = p_id), 2), ''sirket'',
              p_aciklama || '' (kapanan şirketindeki payın)'', t)
      from oyun.sirket_ortaklari o where o.sirket_id = p_id and round(p_tutar * o.pay / (select sum(z.pay) from oyun.sirket_ortaklari z where z.sirket_id = p_id), 2) > 0;
' || eski);
end $y$;

create or replace function oyun.tg_kapanan_sirket_pano() returns trigger language plpgsql security definer set search_path = '' as $f$
declare u uuid; n int;
begin
  if old.aktif and not new.aktif then
    select o.user_id into u from oyun.sirket_ortaklari o where o.sirket_id = new.id and o.pay >= 100 limit 1;
    if u is not null then
      update oyun.pano_isletme set isletmeci_tur = 'oyuncu', isletmeci_id = null, isletmeci_user = u, isletmeci_ad = oyun.kad(u)
       where isletmeci_tur = 'sirket' and isletmeci_id = new.id and durum = 'aktif' and bit > oyun.simdi();
      get diagnostics n = row_count;
      if n > 0 then perform oyun.bildir(u, format('%s kapandığı için pano işletme hakkın sana geçti. Panolarım ekranında görünür; kira geliri cüzdanına yatar.', new.ad), oyun.simdi()); end if;
    end if;
  end if;
  return null;
end $f$;
revoke all on function oyun.tg_kapanan_sirket_pano() from public, anon, authenticated;
drop trigger if exists kapanan_sirket_pano_tg on oyun.sirketler;
create trigger kapanan_sirket_pano_tg after update of aktif on oyun.sirketler for each row execute function oyun.tg_kapanan_sirket_pano();
