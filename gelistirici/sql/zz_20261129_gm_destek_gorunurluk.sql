-- 29.11.2026 · GENEL MERKEZ KAMPANYASI + DESTEKÇİLER DUVARI HERKESE AÇIK (Ercan: "Partideki herkese gözüksün ki kaç para
--   toplandı, parti binası ne durumda, en çok katkı veren kim görsünler; gaza gelip ismi gözüksün diye para yatırsın. Aynı şekil
--   servera para yatırma da. Uygulama güncellemesi olmadan hemen yayına al.")
-- Telefondaki eski uygulamada da görünsün diye bilgiler sunucudan sohbete ve Gündem haberlerine yazılır:
--  1) public.genel_merkez: 'toplanan' (kasaya giren toplam) ve katkı listesinde kişi başı 'tutar' eklenir (eski istemci yok sayar).
--  2) Genel Merkez katkısı: parti sohbetindeki mesaj toplananı ve ilk 3 katkıcıyı yazar; Gündem'e haber düşer
--     (bütün oyuncular görür: "X, MBP Genel Merkez Kampanyası'na katkı verdi · toplam 300.000 ₺").
--  3) Destekçiler Duvarı (sunucuya destek) satın alınınca Gündem'e teşekkür haberi ve Türkiye sohbetine destekçinin adıyla mesaj düşer.
-- Mevcut işlevlerin gövdesi metin yamasıyla değişir (işaretli; tekrar çalıştırmak güvenlidir). Oyuncu verisi değişmez.

-- 1) genel_merkez: toplanan + kişi başı tutar
do $y$
declare d text;
begin
  d := pg_get_functiondef('public.genel_merkez(bigint)'::regprocedure);
  if position('''toplanan''' in d) = 0 then
    d := replace(d, $a$'tutar', a.gm_tutar,$a$,
      $a$'tutar', a.gm_tutar, 'toplanan', (select coalesce(sum(k.tutar), 0) from oyun.m2_gm_katki k where k.parti_id = pid),$a$);
    d := replace(d, $a$'adet', count(*)) x,$a$, $a$'adet', count(*), 'tutar', sum(k.tutar)) x,$a$);
    execute d;
  end if;
end $y$;

-- 2) Genel Merkez katkı mesajı + Gündem haberi
create or replace function oyun.m2_gm_ozet(p_parti bigint) returns text
language sql stable set search_path to '' as $$
  select format('Kasaya toplanan: %s ₺ · %s katkı%s', oyun.tl(coalesce(sum(k.tutar), 0)), count(*),
    coalesce(' · En çok katkı: ' || (select string_agg(format('%s (%s)', oyun.m2_ad(z.user_id), z.n), ', ' order by z.n desc, z.son)
       from (select k2.user_id, count(*) n, max(k2.id) son from oyun.m2_gm_katki k2 where k2.parti_id = p_parti group by 1 order by 2 desc, 3 limit 3) z), ''))
  from oyun.m2_gm_katki k where k.parti_id = p_parti
$$;
revoke all on function oyun.m2_gm_ozet(bigint) from public, anon, authenticated;

do $y$
declare d text; eski text := $a$format('[Genel Merkez] %s kampanyaya katkı verdi (%s katkı).', ad, n)$a$;
begin
  d := pg_get_functiondef('oyun.m2_gm_uygula(uuid,timestamptz)'::regprocedure);
  if position('m2_gm_ozet' in d) = 0 and position(eski in d) > 0 then
    d := replace(d, eski, $a$format('[Genel Merkez] %s kampanyaya katkı verdi. %s', ad, oyun.m2_gm_ozet(pa.id))$a$);
    d := replace(d, $a$  return true;
end$a$, $a$  insert into oyun.olaylar(zaman, tur, il_id, parti_id, metin)
    values (t, 'parti', null, pa.id, format('🏛️ %s, %s Genel Merkez Kampanyası''na katkı verdi · toplam %s ₺', ad, pa.kisa,
      oyun.tl((select coalesce(sum(k.tutar), 0) from oyun.m2_gm_katki k where k.parti_id = pa.id))));
  return true;
end$a$);
    execute d;
  end if;
end $y$;

-- 3) Destekçiler Duvarı: herkese açık teşekkür
create or replace function oyun.m2_destek_duyur() returns trigger
language plpgsql security definer set search_path to '' as $$
declare k text := case new.kademe when 3 then 'Altın' when 2 then 'Gümüş' else 'Bronz' end; ad text := oyun.m2_ad(new.user_id);
begin
  begin
    insert into oyun.olaylar(zaman, tur, il_id, parti_id, metin)
      values (new.zaman, 'ekonomi', null, null, format('💛 %s bu ay oyunu %s destekçi olarak destekledi. Oyunu ayakta tutanlara teşekkürler!', ad, k));
    perform oyun.m2_sohbet(new.user_id, 'genel', format('[Destekçiler Duvarı] Bu ay oyunu %s destekçi olarak destekledim. 💛', k), new.zaman);
  exception when others then null;
  end;
  return new;
end $$;
revoke all on function oyun.m2_destek_duyur() from public, anon, authenticated;
drop trigger if exists m2_destek_duyur on oyun.m2_destek;
create trigger m2_destek_duyur after insert on oyun.m2_destek for each row execute function oyun.m2_destek_duyur();
