-- 02.01.2027 · BORSA: HİSSE FİYATI HER GÜN OYNAR (öneri: Celal Kara; karar: Ercan "Olur")
-- Neden: oyuncu şirketinin fiyatı yalnız 24 saatte en az 3 işlem / 4 kişi / %2 pay olunca değişiyordu; 30 şirketin çoğu ilk fiyatında donmuştu.
-- Kural: her gün 10.00'da (hafta sonu dahil) fiyat, şirketin son 7 günlük ortalama gerçek değerine doğru farkın onda biri kadar, EN ÇOK %2 yaklaşır.
--   * Ortalama kullanılır ki kasaya bir günlüğüne para koymak fiyatı oynatmasın. En az 3 günlük değer kaydı gerekir. Taban 100 ₺.
--   * İşlem hacmine bağlı %5'lik fiyat keşfi (tg_borsa_fiyat_kesfi) aynen sürer; onun 24 saatlik sayacına dokunulmaz.
--   * Yeni fiyatın ±%10 bandı dışında kalan satış emri zaten alınamaz: iptal edilir, satıcıya bildirilir (pay satıcıda kalır).
-- Günde bir kez çalışır (aynı gün ikinci çağrı boş döner). Durdurmak: select cron.unschedule('borsa-gunluk-degerleme');
create or replace function oyun.borsa_gunluk_degerleme() returns integer
language plpgsql security definer set search_path to '' as $f$
declare r record; x record; v_yeni numeric; v_oran numeric; v_n integer := 0; t timestamptz := now();
  v_gun date := (now() at time zone 'Europe/Istanbul')::date;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.borsa_gunluk_degerleme')) then return 0; end if;
  for r in
    select s.id, s.ad, oyun.borsa_son_fiyat(s.id) fiyat, h.hedef
      from oyun.sirketler s
      cross join lateral (select avg(d.deger) / 100 hedef, count(*) n from oyun.sirket_deger_gecmis d
                           where d.sirket_id = s.id and d.gun > v_gun - 7) h
     where s.halka_acik and s.aktif and h.n >= 3
       and not exists (select 1 from oyun.borsa_fiyat_gecmis g where g.sirket_id = s.id
                        and g.gerekce like 'Günlük değerleme%' and (g.zaman at time zone 'Europe/Istanbul')::date = v_gun)
     order by s.id
  loop
    continue when r.fiyat is null or r.fiyat <= 0;
    v_oran := greatest(-0.02, least(0.02, (r.hedef / r.fiyat - 1) * 0.1));
    v_yeni := greatest(100, case when v_oran < 0 then ceil(r.fiyat * (1 + v_oran)) else floor(r.fiyat * (1 + v_oran)) end);
    continue when v_yeni = r.fiyat;
    update oyun.borsa_fiyat_referans set fiyat = v_yeni, gerekce = 'Günlük değerleme' where sirket_id = r.id;
    insert into oyun.borsa_fiyat_gecmis(sirket_id, fiyat, zaman, gerekce)
      values (r.id, v_yeni, t, 'Günlük değerleme: şirketin 7 günlük ortalama değerine doğru, en çok yüzde 2');
    v_n := v_n + 1;
    for x in update oyun.borsa_emir e set durum = 'iptal'
              where e.sirket_id = r.id and e.durum = 'acik'
                and (e.birim < greatest(1, round(v_yeni * 0.90)) or e.birim > round(v_yeni * 1.10))
              returning e.satici, e.kalan, e.birim
    loop
      perform oyun.bildir(x.satici, format('Borsa: %s şirketinin yeni fiyatı %s ₺ oldu (%%1 pay). %s ₺ fiyatlı satış emrin izin verilen aralığın (en çok %%10 alt ya da üst) dışında kaldığı için kaldırıldı. Payın sende duruyor; istersen yeni fiyatla tekrar satışa çıkarabilirsin.',
        r.ad, oyun.tl(v_yeni), oyun.tl(x.birim)), t);
    end loop;
  end loop;
  return v_n;
end $f$;
revoke all on function oyun.borsa_gunluk_degerleme() from public, anon, authenticated;
do $g$ begin
  if exists (select 1 from pg_namespace where nspname = 'cron') then
    perform cron.schedule('borsa-gunluk-degerleme', '0 7 * * *', 'select oyun.borsa_gunluk_degerleme()');
  end if;
end $g$;
