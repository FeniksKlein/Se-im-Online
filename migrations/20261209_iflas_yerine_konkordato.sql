-- =====================================================================
--  09.12.2026  KASASI EKSİYE DÜŞEN ŞİRKET HEMEN BATMAZ, 14 GÜNLÜK KONKORDATOYA GİRER (destek #1548, #1661)
--  Önce: pazar_hesapla / ajans_hesapla günlük (haftalık) hesapta kasa < 0 olunca şirketi o anda kapatıyordu;
--  elinde milyonluk satılık konut olan şirket birkaç bin ₺ açıkla batıyordu, var olan konkordato süresi atlanıyordu.
--  Şimdi: oyun.konkordato_baslat çağrılır (ortaklara bildirim, gazete). 14 gün sonunda kasa >= 0 ise kurtulur, değilse
--  oyun.konkordato_tick iflas ettirir (kural aynı). Bankalar kapsam dışı, eski davranış sürer. Para üretilmez. (KONK_ONCE)
-- =====================================================================
do $yama$
declare d text; y text; f text;
begin
  foreach f in array array['oyun.pazar_hesapla(bigint)', 'oyun.ajans_hesapla(bigint)'] loop
    d := pg_get_functiondef(f::regprocedure);
    if position('/*KONK_ONCE*/' in d) = 0 then
      y := replace(d, $a$    if kasa_son < 0 then
      update oyun.sirketler set aktif = false$a$, $b$    /*KONK_ONCE*/
    if kasa_son < 0 and s.sektor <> 'banka' then
      perform oyun.konkordato_baslat(p_id, null, t);
    elsif kasa_son < 0 then
      update oyun.sirketler set aktif = false$b$);
      if y = d then raise exception 'iflas yaması tutmadı: %', f; end if;
      d := y;
      y := replace(d, $a$  if kasa_son < s.sermaye * 0.25 and$a$, $b$  if kasa_son >= 0 and kasa_son < s.sermaye * 0.25 and$b$);
      if y = d then raise exception 'uyarı yaması tutmadı: %', f; end if;
      execute y;
    end if;
  end loop;

  d := pg_get_functiondef('oyun.konkordato_baslat(bigint,uuid,timestamptz)'::regprocedure);
  if position('satış yaparak' in d) = 0 then
    y := replace(d, '14 gün içinde sermaye artırımıyla açık kapatılmazsa şirket iflas eder ve paylar değersizleşir.',
                    '14 gün içinde satış yaparak ya da ortaklar şirket kasasına para koyarak açığı kapatmazsa şirket iflas eder ve paylar değersizleşir.');
    if y = d then raise exception 'konkordato bildirimi yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.konkordato_ekrani()'::regprocedure);
  if position('hemen iflas etmez' in d) = 0 then
    y := replace(d, 'Kasası eksiye düşen şirketin yöneticisi konkordato ilan edebilir; açık sermayenin yarısını geçerse süreç kendiliğinden başlar. 14 gün içinde ortaklar sermaye artırımıyla kasayı artıya çekerse şirket kurtulur;',
                    'Kasası eksiye düşen şirket hemen iflas etmez: günlük hesap zararla kapanıp kasa eksiye inince 14 günlük konkordato kendiliğinden başlar; yönetici daha önce de ilan edebilir. Süre sonunda kasa satışlarla ya da ortakların koyduğu parayla artıya geçmişse şirket kurtulur;');
    if y = d then raise exception 'konkordato ekranı yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;
