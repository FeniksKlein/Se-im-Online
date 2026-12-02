-- =====================================================================
-- 2026.12.02-3 · OLAĞANÜSTÜ KURULTAY İMZASI — GENEL SEÇİM İSTİSNASI (Ercan, 02.12.2026)
-- "Oyunda her partiye genel seçimden 2 gün sonra kurultay için imza toplama yetkisi ver."
-- Kalıcı kural: her genel seçimin (milletvekili genel seçimi, erken seçim dahil; ara seçim hariç) oy gününden
-- 2 gün sonra 00.00'dan itibaren, bütün partilerde olağanüstü kurultay imza kampanyası açılabilir:
--   * "Son kurultaydan sonra 10 gün" ve "yeni partide ilk 14 gün" beklemeleri, kurultayı o genel seçimden
--     ÖNCE yapılmış partilerde uygulanmaz.
--   * Genel seçimden önce başarısız olmuş kampanyanın 14 günlük soğuması da uygulanmaz.
-- Değişmeyenler: imza eşiği (≥3 günlük üyelerin yarısından fazlası), kampanyayı ≥7 gündür üye olanın açması,
-- olağan kurultaya 7 günden az kala imza alınmaması, genel seçimden SONRA başarısız olan kampanyanın 14 gün soğuması,
-- genel seçimden sonra kurultay yapan partide yine 10 gün bekleme.
-- Önceki gövde: zz_20261126_kurultay_imza_devir.sql.
-- =====================================================================

-- Son genel seçimin imza serbestliği başlangıcı (oy günü + 2 gün, 00.00); yoksa null
create or replace function oyun.pkd_genel_secim_serbest(p_t timestamptz) returns timestamptz
language sql stable set search_path = '' as $$
  select max(oyun.tr_an(((s.oy_bas at time zone 'Europe/Istanbul')::date) + 2, 0))
  from oyun.secimler s
  where s.tur = 'mv' and s.durum in ('sonuclandi', 'tamam') and not coalesce(s.sonuc ? 'iptal', false)
    and oyun.tr_an(((s.oy_bas at time zone 'Europe/Istanbul')::date) + 2, 0) <= p_t
$$;

create or replace function oyun.pkd_imza_kilit(p_parti bigint, p_t timestamptz, p_acma boolean)
returns jsonb language plpgsql stable set search_path = '' as $$
declare v_son timestamptz; v_olagan timestamptz; v_bas timestamptz; v_kur timestamptz; v_gs timestamptz;
begin
 select max(goreve_bas) into v_son from oyun.secimler
  where tur='kurultay' and durum='tamam' and goreve_bas<=p_t and (hedef_parti_id=p_parti or hedef_parti_id is null);
 select kurulus into v_kur from oyun.partiler where id=p_parti;
 select min(oy_bas) into v_olagan from oyun.secimler
  where tur='kurultay' and not ara and durum<>'tamam' and oy_bas>p_t;
 if v_olagan is not null and v_olagan-interval '7 days'<=p_t then
   return jsonb_build_object('neden','Olağan kurultaya 7 günden az kaldığı için olağanüstü kurultay imzası alınmıyor.','bit',v_olagan);
 end if;
 if p_acma then
   -- Genel seçim istisnası: oy gününden 2 gün sonra, kurultayını seçimden önce yapmış her partide beklemeler kalkar
   v_gs := oyun.pkd_genel_secim_serbest(p_t);
   if v_gs is null or (v_son is not null and v_son >= v_gs) then
     -- Henüz kurultay yapmamış yeni partide kuruluştan itibaren 14 gün
     if v_son is null and v_kur is not null and v_kur+interval '14 days'>p_t then
       return jsonb_build_object('neden','Yeni kurulan partide ilk 14 gün olağanüstü kurultay imza kampanyası açılamaz.','bit',v_kur+interval '14 days');
     end if;
     if v_son is not null and v_son+interval '10 days'>p_t then
       return jsonb_build_object('neden','Son kurultaydan sonraki 10 gün içinde olağanüstü kurultay imza kampanyası açılamaz.','bit',v_son+interval '10 days');
     end if;
   end if;
   select max(bit) into v_bas from oyun.sos_parti_imza where parti_id=p_parti and durum='sure_doldu';
   if v_bas is not null and v_bas+interval '14 days'>p_t and (v_gs is null or v_bas >= v_gs) then
     return jsonb_build_object('neden','Son imza kampanyası yeterli desteğe ulaşamadığı için 14 gün yeni kampanya açılamaz.','bit',v_bas+interval '14 days');
   end if;
 end if;
 return null;
end $$;

revoke all on function oyun.pkd_genel_secim_serbest(timestamptz), oyun.pkd_imza_kilit(bigint, timestamptz, boolean) from public, anon, authenticated;
