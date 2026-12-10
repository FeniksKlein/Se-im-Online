-- 10.12.2026 — Borsada küsuratlı pay satışı/alımı (canlıda uygulandı)
-- Şikâyet: %1,976823 payı olan oyuncu payının tamamını satamıyordu. Ekran değeri iki ondalığa
-- yuvarlıyor (%1,98), bu da eldeki payı aştığı için "Satabileceğin pay %1.976823s ..." hatası dönüyordu
-- (mesajdaki "s" de '%%%s' biçim hatasıydı). Alıcı tarafında da küsuratlı kalan tamamen alınamıyordu.
-- Düzeltme: istenen pay boştaki payı (ya da emir kalanını) 0,01'den az aşıyorsa tamamı satılır/alınır;
-- tam kalan için iki ondalık şartı aranmaz. Diğer kurallar aynı. Tekrar çalıştırılabilir.

create or replace function oyun.pay_yaz6(p numeric) returns text language sql immutable set search_path to '' as $$
  select '%' || replace(trim_scale(round(coalesce(p,0), 6))::text, '.', ',')
$$;

CREATE OR REPLACE FUNCTION public.borsa_sat(p_sirket bigint, p_pay numeric, p_birim numeric)
 RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; v_pay numeric; acik numeric; bos numeric; v_id bigint;
begin
  select * into s from oyun.sirketler where id = p_sirket;
  if s.id is null or not s.aktif or not s.halka_acik then raise exception 'Borsada yalnız halka açık şirketlerin payları satılır.'; end if;
  if p_birim is null or p_birim < 100 or p_birim <> round(p_birim) then raise exception '%%1 pay fiyatı en az 100 ₺ ve tam sayı olmalı.'; end if;
  if p_pay is null or p_pay <= 0 or p_pay > 100 then raise exception 'Pay %%0,1 ile %%100 arasında olmalı (en fazla iki ondalık).'; end if;
  perform pg_advisory_xact_lock(98763, hashtext(s.id::text));
  select pay into v_pay from oyun.sirket_ortaklari where sirket_id = s.id and user_id = p.id;
  select coalesce(sum(kalan), 0) into acik from oyun.borsa_emir where sirket_id = s.id and satici = p.id and durum = 'acik';
  bos := greatest(0, coalesce(v_pay, 0) - acik);
  if bos > 0 and p_pay > bos and p_pay - bos < 0.01 then p_pay := bos; end if;
  if p_pay <> bos and (p_pay < 0.1 or round(p_pay, 2) <> p_pay) then
    raise exception 'Pay %%0,1 ile %%100 arasında olmalı (en fazla iki ondalık). Payının tamamını satmak için %s yazabilirsin.', oyun.pay_yaz6(bos);
  end if;
  if bos < p_pay then
    raise exception 'Satabileceğin pay % (sahip olduğun %, satışta bekleyen %).', oyun.pay_yaz6(bos), oyun.pay_yaz6(v_pay), oyun.pay_yaz6(acik);
  end if;
  if (select count(*) from oyun.borsa_emir where satici = p.id and durum = 'acik') >= 10 then raise exception 'Aynı anda en fazla 10 satış emrin olabilir.'; end if;
  insert into oyun.borsa_emir(sirket_id, satici, pay, kalan, birim, zaman) values (s.id, p.id, p_pay, p_pay, p_birim, oyun.simdi()) returning id into v_id;
  return public.borsa_sirket(s.id);
end $function$;

CREATE OR REPLACE FUNCTION public.borsa_al(p_emir bigint, p_pay numeric)
 RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); e oyun.borsa_emir; s oyun.sirketler; v_pay numeric; tutar numeric; kom numeric; t timestamptz := oyun.simdi();
begin
  select * into e from oyun.borsa_emir where id = p_emir for update;
  if e.id is null or e.durum <> 'acik' then raise exception 'Bu satış emri artık geçerli değil.'; end if;
  if e.satici = p.id then raise exception 'Kendi emrini alamazsın; iptal edebilirsin.'; end if;
  if p_pay is not null and p_pay > e.kalan and p_pay - e.kalan < 0.01 then p_pay := e.kalan; end if;
  if p_pay is null or p_pay <= 0 or p_pay > e.kalan or (p_pay <> e.kalan and round(p_pay, 2) <> p_pay) then
    raise exception 'Alınacak pay %%0,01 ile % arasında olmalı.', oyun.pay_yaz6(e.kalan); end if;
  select * into s from oyun.sirketler where id = e.sirket_id;
  if not s.aktif or not s.halka_acik then raise exception 'Şirket işlem görmüyor.'; end if;
  perform pg_advisory_xact_lock(98763, hashtext(s.id::text));
  perform oyun.sirket_hesapla(s.id);
  select pay into v_pay from oyun.sirket_ortaklari where sirket_id = s.id and user_id = e.satici for update;
  if coalesce(v_pay, 0) < p_pay then
    update oyun.borsa_emir set durum = 'iptal' where id = e.id;
    perform oyun.bildir(e.satici, format('Borsa: %s şirketindeki %s paylık satış emrin, elindeki pay yetmediği için iptal edildi.', s.ad, oyun.pay_yaz6(e.kalan)), t);
    perform oyun.bildir(p.id, format('Borsa: %s için seçtiğin satış emri geçersizdi (satıcının payı yetmiyor). Emir tahtadan kaldırıldı; alım yapılmadı, paran çekilmedi.', s.ad), t);
    return public.borsa_sirket(s.id);
  end if;
  tutar := round(p_pay * e.birim);
  kom := round(tutar * (select komisyon from oyun.pazar_ayar where id = 1) / 100);
  perform oyun.para_islem(p.id, -(tutar + kom), 'sirket', format('Borsa: %s %s pay alımı (komisyon %s ₺)', s.ad, oyun.pay_yaz6(p_pay), oyun.tl(kom)), t);
  perform oyun.para_islem(e.satici, tutar, 'sirket', format('Borsa: %s %s pay satışı', s.ad, oyun.pay_yaz6(p_pay)), t);
  if kom > 0 then update oyun.ulke set hazine = hazine + kom / oyun.pazar_tl_milyar() where id = 1; end if;
  if v_pay - p_pay < 0.000001 then delete from oyun.sirket_ortaklari where sirket_id = s.id and user_id = e.satici;
  else update oyun.sirket_ortaklari set pay = pay - p_pay where sirket_id = s.id and user_id = e.satici; end if;
  insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (s.id, p.id, p_pay)
    on conflict (sirket_id, user_id) do update set pay = oyun.sirket_ortaklari.pay + excluded.pay;
  update oyun.borsa_emir set kalan = kalan - p_pay, durum = case when kalan - p_pay <= 0 then 'bitti' else 'acik' end where id = e.id;
  insert into oyun.borsa_islem(sirket_id, emir_id, satici, alici, pay, birim, tutar, komisyon, zaman)
    values (s.id, e.id, e.satici, p.id, p_pay, e.birim, tutar, kom, t);
  update oyun.sirketler set satilik = null where id = s.id;
  perform oyun.bildir(e.satici, format('Borsa: %s, %s şirketinden %s payını %s ₺ karşılığında aldı.', p.kad, s.ad, oyun.pay_yaz6(p_pay), oyun.tl(tutar)), t);
  if p_pay >= 5 then
    perform oyun.olay('ekonomi', format('Borsa: %s, %s şirketinin %s payını aldı (%%1 = %s ₺).', p.kad, s.ad, oyun.pay_yaz6(p_pay), oyun.tl(e.birim)), null, null, t);
  end if;
  return public.borsa_sirket(s.id);
end $function$;
