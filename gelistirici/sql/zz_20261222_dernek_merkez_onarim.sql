-- 22.12.2026 · DERNEK MERKEZİ ONARIMI
-- zz_20261222_gorusme_kanal.sql sohbet kapısı işlevlerini tam metinle yeniden yazınca Dernek Merkezi'nin
-- dernek:<id> (üye sohbeti) ve dyk:<id> (yönetim kurulu odası) kanalları kapıdan düştü. Burada geri eklenir.
-- gorusme_kanal'dan SONRA çalışmalı. Tekrar çalıştırılabilir. Oyuncu verisine dokunmaz.
do $yama$
declare v text;
begin
  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'kanal_coz';
  if v is null then raise exception 'kanal_coz bulunamadı'; end if;
  if position('/*DM_KANAL*/' in v) = 0 then
    if position('  if p_kanal = ''yardim'' then' in v) = 0 then raise exception 'kanal_coz: çapa yok'; end if;
    execute replace(v, '  if p_kanal = ''yardim'' then',
      '  /*DM_KANAL*/ if p_kanal ~ ''^(dernek|dyk):'' then return oyun.dm_kanal_coz(p.id, p_kanal); end if;' || E'\n' || '  if p_kanal = ''yardim'' then');
  end if;

  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'kanal_baslik';
  if position('/*DM_KANAL*/' in v) = 0 then
    if position('select case when kod ~ ''^og:[0-9]{1,18}$'' then' in v) = 0 then raise exception 'kanal_baslik: çapa yok'; end if;
    execute replace(v, 'select case when kod ~ ''^og:[0-9]{1,18}$'' then',
      'select case /*DM_KANAL*/ when kod ~ ''^(dernek|dyk):[0-9]{1,18}$'' then oyun.dm_kanal_baslik(kod) when kod ~ ''^og:[0-9]{1,18}$'' then');
  end if;

  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'kanal_hata';
  if position('/*DM_KANAL*/' in v) = 0 then
    if position('select case when kod like ''og:%'' then' in v) = 0 then raise exception 'kanal_hata: çapa yok'; end if;
    execute replace(v, 'select case when kod like ''og:%'' then',
      'select case /*DM_KANAL*/ when kod ~ ''^(dernek|dyk):'' then oyun.dm_kanal_hata(kod) when kod like ''og:%'' then');
  end if;

  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'kanal_etiket';
  if position('/*DM_KANAL*/' in v) = 0 then
    if position('      else return coalesce(nullif(k, ''''), ''bilinmeyen kanal'');' in v) = 0 then raise exception 'kanal_etiket: çapa yok'; end if;
    execute replace(v, '      else return coalesce(nullif(k, ''''), ''bilinmeyen kanal'');',
      '      /*DM_KANAL*/ when ''dernek'' then return coalesce(oyun.dm_kanal_baslik(k), ''Dernek'') || '' dernek sohbeti'';' || E'\n' ||
      '      when ''dyk'' then return coalesce(oyun.dm_kanal_baslik(k), ''Dernek yönetim kurulu'') || '' odası'';' || E'\n' ||
      '      else return coalesce(nullif(k, ''''), ''bilinmeyen kanal'');');
  end if;

  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'mod_kanal_ad';
  if position('/*DM_KANAL*/' in v) = 0 then
    if position('    else k end' in v) = 0 then raise exception 'mod_kanal_ad: çapa yok'; end if;
    execute replace(v, '    else k end',
      '    /*DM_KANAL*/ when ''dernek'' then ''Dernek: '' || coalesce(oyun.dm_kanal_baslik(k), k)' || E'\n' ||
      '    when ''dyk'' then ''Dernek YK: '' || coalesce(oyun.dm_kanal_baslik(k), k)' || E'\n' || '    else k end');
  end if;

  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'mod_kanal_grup';
  if position('''dyk''' in v) = 0 then
    if position('''divan'',''gr'')' in v) = 0 then raise exception 'mod_kanal_grup: çapa yok'; end if;
    execute replace(v, '''divan'',''gr'')', '''divan'',''gr'',''dernek'',''dyk'')');
  end if;

  -- Sohbet nöbeti › Kurumlar: içinde mesaj olan dernek sohbetleri ve yönetim kurulu odaları
  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'mod_sohbet_dizin';
  if position('/*DM_KANAL*/' in v) = 0 then
    if position('and s ? (''gr:'' || gg.id)) x) end);' in v) = 0 then raise exception 'mod_sohbet_dizin: çapa yok'; end if;
    execute replace(v, 'and s ? (''gr:'' || gg.id)) x) end);',
      'and s ? (''gr:'' || gg.id)' || E'\n' ||
      '                    /*DM_KANAL*/ union all select jsonb_build_object(''kanal'', z.k, ''ad'', oyun.mod_kanal_ad(z.k)) || (s->z.k), 5, dd.ad' || E'\n' ||
      '                                from oyun.dernekler dd cross join lateral (values (''dernek:'' || dd.id), (''dyk:'' || dd.id)) z(k) where s ? z.k) x) end);');
  end if;
end $yama$;

-- Tek randevu sistemi: oyunda "Randevu ve Ziyaret" (gorusme_*) kullanılır. Aynı gece kurulan ikinci sistemin (randevu_*)
-- oyuncu işlevleri ve dakikalık adımı kapatılır; hiç kaydı yoktu. randevu_muhataplar AÇIK kalır: Dernek Merkezi'nin
-- "kimin hakkında / kime" seçicisi (rapor, ödül, imza kampanyası) onu kullanır.
update oyun.zamanlayici_adim set aktif = false where adim = 'randevu' and aktif;
do $kapat$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where n.nspname = 'public' and p.proname in ('randevu_iste','randevu_yanit','randevu_oneri_yanit','randevu_iptal','randevu_heyet','randevu_oda','randevu_uzat',
                  'randevu_sonuc','randevu_merkez','randevu_ozet','randevu_detay','randevu_defteri','randevu_ayar_kaydet','randevu_kaldir') loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
  end loop;
end $kapat$;
