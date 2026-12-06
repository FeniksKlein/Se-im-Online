-- 07.12.2026 (Destek #1481): Bağımsız adaylık partiye katılınca zaten düşüyor (oyun.bagimsiz_parti_kilidi).
-- Ekran eski kalıp "Bağımsız adaylıktan çekil" düğmesi görününce oyuncu "Bu seçimde bağımsız adaylığın yok"
-- hatasına takılıyordu. Artık düşmüş/olmayan adaylıkta hata verilmez; güncel durum döner, ekran yenilenir.
CREATE OR REPLACE FUNCTION public.bagimsiz_adaylik_geri_cek(p_on_secim bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'oyun', 'public', 'pg_temp'
AS $function$
declare
  p oyun.profiller:=oyun.profilim();
  t timestamptz:=oyun.simdi();
  o oyun.secimler;
  h oyun.secimler;
begin
  /*ara_mv_eski_istemci*/
  if exists (select 1 from oyun.secimler x where x.id = p_on_secim and x.tur = 'mv_ara') then
    perform public.ara_mv_geri_cek(); return public.durum();
  end if;
  select * into o from oyun.secimler
  where id=p_on_secim and tur in ('mv_on','bel_on','cb_on');
  if o.id is null then raise exception 'Seçim bulunamadı.'; end if;

  select * into h from oyun.secimler where id=oyun.bagimsiz_hedef_secim(o.id);

  if h.id is null or not exists (select 1 from oyun.adaylar
                                  where secim_id=h.id and user_id=p.id and parti_id is null)
     and not exists (select 1 from oyun.cb_bagimsiz_kampanya
                      where secim_id=h.id and aday=p.id and durum in ('imza','onay')) then
    return public.durum();
  end if;

  if h.durum<>'bekliyor' or t>=h.oy_bas then
    raise exception 'Bu bağımsız adaylık artık geri çekilemez.';
  end if;

  if o.tur='cb_on' and oyun.gercekci_siyaset() then
    update oyun.cb_bagimsiz_kampanya set durum='iptal'
    where secim_id=h.id and aday=p.id and durum in ('imza','onay');
    if found then
      delete from oyun.adaylar where secim_id=h.id and user_id=p.id and parti_id is null;
      return public.durum();
    end if;
  end if;
  delete from oyun.adaylar
   where secim_id=h.id and user_id=p.id and parti_id is null;

  return public.durum();
end $function$;
