-- 2026-12-16 (Destek #2449): Vali, atandığı ilin kahvesini taşınmadan görür ve yazar.
-- Yeni kanal kodu 'vilayet' → atandığı ilin kahvesi ('il:<id>'). Vali zaten o ilde yaşıyorsa görünmez (il kahvesi yeter).
create or replace function oyun.vali_il(u uuid)
 returns smallint language sql stable set search_path to ''
as $$
  select a.il_id from oyun.icisleri_atama a
   where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
   order by a.bas desc nulls last limit 1
$$;
revoke all on function oyun.vali_il(uuid) from public, anon, authenticated;

do $do$
declare d text; y text;
begin
  -- kanal_coz: 'vilayet'
  d := pg_get_functiondef('oyun.kanal_coz(oyun.profiller,text)'::regprocedure);
  if position('''vilayet''' in d) = 0 then
    y := replace(d, E'    when ''il'' then ''il:'' || p.il_id\n',
      E'    when ''il'' then ''il:'' || p.il_id\n    when ''vilayet'' then case when oyun.vali_il(p.id) is not null and oyun.vali_il(p.id) is distinct from p.il_id then ''il:'' || oyun.vali_il(p.id) end\n');
    if y = d then raise exception 'kanal_coz: il satırı bulunamadı'; end if;
    execute y;
  end if;
  -- kanal_baslik
  d := pg_get_functiondef('oyun.kanal_baslik(oyun.profiller,text)'::regprocedure);
  if position('''vilayet''' in d) = 0 then
    y := replace(d, E'    when ''il'' then (select ad from oyun.iller where id = p.il_id) || '' Kahvesi''\n',
      E'    when ''il'' then (select ad from oyun.iller where id = p.il_id) || '' Kahvesi''\n    when ''vilayet'' then (select ad from oyun.iller where id = oyun.vali_il(p.id)) || '' Kahvesi · Valilik''\n');
    if y = d then raise exception 'kanal_baslik: il satırı bulunamadı'; end if;
    execute y;
  end if;
  -- sohbet_ozet_asil: listeye ekle (yalnız valiye; kilitli satır gösterme), çevrimiçi sayısı
  d := pg_get_functiondef(coalesce(to_regprocedure('oyun.sohbet_ozet_asil()'), to_regprocedure('public.sohbet_ozet()')));
  if position('''vilayet''' in d) = 0 then
    y := replace(d, $a$array['genel','il','belediye',$a$, $a$array['genel','il','vilayet','belediye',$a$);
    y := replace(y, E'    k := oyun.kanal_coz(p, kod);\n    kilit :=', E'    k := oyun.kanal_coz(p, kod);\n    if kod = ''vilayet'' and k is null then continue; end if;\n    kilit :=');
    y := replace(y, E'        when ''belediye'' then (select count(*) from oyun.profiller where not yasakli and il_id = p.il_id',
      E'        when ''vilayet'' then (select count(*) from oyun.profiller where not yasakli and il_id = oyun.vali_il(p.id) and son_gorulme > t - interval ''15 minutes'')\n        when ''belediye'' then (select count(*) from oyun.profiller where not yasakli and il_id = p.il_id');
    if (length(y) - length(d)) < 200 then raise exception 'sohbet_ozet_asil: değişiklik tam uygulanamadı'; end if;
    execute y;
  end if;
end $do$;

do $do$
declare d text; y text;
begin
  -- canlı sinyal: valinin atandığı il kahvesinin yeni mesaj sinyalini dinleyebilmesi
  d := pg_get_functiondef('oyun.canli_sinyal_gorur(text)'::regprocedure);
  if position('''vilayet''' in d) = 0 then
    y := replace(d, 'return coalesce(oyun.kanal_coz(p, bas) = kod, false);',
      'return coalesce(oyun.kanal_coz(p, bas) = kod, false) or (bas = ''il'' and coalesce(oyun.kanal_coz(p, ''vilayet'') = kod, false));');
    if y = d then raise exception 'canli_sinyal_gorur: satır bulunamadı'; end if;
    execute y;
  end if;
  -- toplam okunmamış rozetine valinin il kahvesini de kat
  d := pg_get_functiondef('oyun.sohbet_okunmamis(oyun.profiller)'::regprocedure);
  if position('''vilayet''' in d) = 0 then
    y := replace(d, $a$array['genel','il','belediye',$a$, $a$array['genel','il','vilayet','belediye',$a$);
    if y = d then raise exception 'sohbet_okunmamis: liste bulunamadı'; end if;
    execute y;
  end if;
end $do$;
