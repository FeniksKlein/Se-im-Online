-- 28.11.2026 — PARTİ DUYURULARI kanalı
-- Sohbette salt okunur 'duyuru' kanalı (kod 'duyuru:<parti_id>'): yalnız parti üyeleri görür;
-- genel başkan, genel başkan yardımcıları ve parti sözcüsü yazar; her duyuruda üyelere bildirim gider.
-- Mevcut kanal hattını (kanal_coz / sohbet_oku / sohbet_yaz / sohbet_ozet) işaretli yamalarla genişletir; tekrar çalıştırılabilir.
-- Eski uygulama kanal listesini sabit kodlarla çizdiği için kanal, sohbet_ozet'te 'ozgrup' işaretiyle de döner (eski uygulamada "Özel Gruplar" altında görünür).

create or replace function oyun.parti_duyuru_yetkili(u uuid, p_parti bigint)
returns boolean language sql stable set search_path to '' as $$
  select p_parti is not null and (
       exists (select 1 from oyun.partiler pa where pa.id = p_parti and not pa.kapali and pa.gb = u)
    or exists (select 1 from oyun.parti_gby g where g.parti_id = p_parti and g.user_id = u)
    or exists (select 1 from oyun.parti_sozcu s where s.parti_id = p_parti and s.user_id = u))
$$;

create or replace function oyun.kanal_yazabilir(p oyun.profiller, kod text)
returns boolean language sql stable set search_path to 'oyun','public','extensions','pg_temp' as $function$
  select case kod
    when 'meclis' then oyun.meclis_yazabilir(p.id)
    when 'belediye' then exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.bit is null and m.tur in ('bel','mv') and m.il_id = p.il_id)
    when 'yardim' then oyun.yardim_acik()
    when 'duyuru' then oyun.parti_duyuru_yetkili(p.id, p.parti_id)
    else true end
$function$;

create or replace function oyun.kanal_yaz_hata(kod text)
returns text language sql immutable set search_path to 'oyun','public','extensions','pg_temp' as $function$
  select case kod
    when 'belediye' then 'Belediye meclisinde yalnızca o ilin belediye başkanı ve milletvekilleri söz alabilir; herkes izleyebilir.'
    when 'yardim' then 'Yardım Masası kapatıldı. Soru, şikâyet ve destek talepleri için Ben › Yönetime Yaz bölümünü kullanabilirsin.'
    when 'duyuru' then 'Parti duyurularını yalnızca genel başkan, genel başkan yardımcıları ve parti sözcüsü yazabilir. Sen okuyabilirsin.'
    else 'Genel Kurul''da yalnızca milletvekilleri, bakanlar ve cumhurbaşkanı söz alabilir.' end
$function$;

create or replace function oyun.mod_kanal_grup(k text)
returns boolean language sql immutable set search_path to '' as $function$
  select split_part(k, ':', 1) in ('parti','duyuru','yonetim','ittifak','kabine','belediye','og')
$function$;

do $$
declare d text; L text := '''genel'',''il'',''belediye'',''parti'',''yonetim'',''ittifak'',''meclis'',''grup'',''divan'',''kabine''';
        L2 text := '''genel'',''il'',''belediye'',''parti'',''duyuru'',''yonetim'',''ittifak'',''meclis'',''grup'',''divan'',''kabine''';
        a text; f text;
begin
  -- kanal_coz
  d := pg_get_functiondef('oyun.kanal_coz(oyun.profiller,text)'::regprocedure);
  if position('''duyuru''' in d) = 0 then
    a := '    when ''meclis'' then ''meclis''';
    if position(a in d) = 0 then raise exception 'kanal_coz yama noktası yok'; end if;
    execute replace(d, a, '    when ''duyuru'' then case when p.parti_id is null or exists (select 1 from oyun.partiler pk where pk.id = p.parti_id and pk.kapali) then null else ''duyuru:'' || p.parti_id end' || E'\n' || a);
  end if;
  -- kanal_baslik
  d := pg_get_functiondef('oyun.kanal_baslik(oyun.profiller,text)'::regprocedure);
  if position('''duyuru''' in d) = 0 then
    a := '    when ''meclis'' then ''TBMM Genel Kurulu''';
    if position(a in d) = 0 then raise exception 'kanal_baslik yama noktası yok'; end if;
    execute replace(d, a, '    when ''duyuru'' then (select kisa from oyun.partiler where id = p.parti_id) || '' Parti Duyuruları''' || E'\n' || a);
  end if;
  -- mod_kanal_ad
  d := pg_get_functiondef('oyun.mod_kanal_ad(text)'::regprocedure);
  if position('''duyuru''' in d) = 0 then
    a := '    when ''yonetim'' then';
    if position(a in d) = 0 then raise exception 'mod_kanal_ad yama noktası yok'; end if;
    execute replace(d, a, '    when ''duyuru'' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, '':'', 2)), ''Parti'') || '' parti duyuruları''' || E'\n' || a);
  end if;
  -- sohbet_resmi_kanal (yönetim adına yazma)
  d := pg_get_functiondef('oyun.sohbet_resmi_kanal(text)'::regprocedure);
  if position('duyuru' in d) = 0 then
    if position('^(il|belediye|parti|yonetim|ittifak|og):' in d) = 0 or position('    when ''yonetim'' then exists' in d) = 0 then raise exception 'sohbet_resmi_kanal yama noktası yok'; end if;
    d := replace(d, '^(il|belediye|parti|yonetim|ittifak|og):', '^(il|belediye|parti|duyuru|yonetim|ittifak|og):');
    execute replace(d, '    when ''yonetim'' then exists', '    when ''duyuru'' then exists (select 1 from oyun.partiler pa where pa.id = no and not pa.kapali)' || E'\n' || '    when ''yonetim'' then exists');
  end if;
  -- kanal listesi kullanan işlevler
  foreach f in array array['oyun.sohbet_okunmamis(oyun.profiller)', 'oyun.canli_sinyal_gorur(text)', 'public.sohbet_ozet()'] loop
    d := pg_get_functiondef(f::regprocedure);
    if position(L2 in d) > 0 then continue; end if;
    if position(L in d) = 0 then raise exception '% kanal listesi bulunamadı', f; end if;
    d := replace(d, L, L2);
    if f = 'public.sohbet_ozet()' then
      if position('when ''parti'' then ''Bir partiye katılınca açılır.''' in d) = 0
         or position('    liste := liste || jsonb_build_object(''kanal'', kod, ''baslik'', coalesce(oyun.kanal_baslik(p, kod), case kod when ''parti'' then ''Parti sohbeti''' in d) = 0
         or position('      ''sinyal'', case when k is null then null else ''sohbet:'' || k end);' in d) = 0 then
        raise exception 'sohbet_ozet yama noktası yok';
      end if;
      d := replace(d, 'when ''parti'' then ''Bir partiye katılınca açılır.''', 'when ''parti'' then ''Bir partiye katılınca açılır.'' when ''duyuru'' then ''Bir partiye katılınca açılır.''');
      d := replace(d, '    liste := liste || jsonb_build_object(''kanal'', kod, ''baslik'', coalesce(oyun.kanal_baslik(p, kod), case kod when ''parti'' then ''Parti sohbeti''',
                      '    liste := liste || (jsonb_build_object(''kanal'', kod, ''baslik'', coalesce(oyun.kanal_baslik(p, kod), case kod when ''parti'' then ''Parti sohbeti'' when ''duyuru'' then ''Parti Duyuruları''');
      d := replace(d, '      ''sinyal'', case when k is null then null else ''sohbet:'' || k end);',
                      '      ''sinyal'', case when k is null then null else ''sohbet:'' || k end)
      || case when kod = ''duyuru'' and k is not null then jsonb_build_object(''ozgrup'', true, ''duyuru'', true, ''kurucu'', false, ''olusturma'', t,
           ''uye_sayisi'', (select count(*) from oyun.profiller pu where pu.parti_id = p.parti_id and not pu.yasakli)) else ''{}''::jsonb end);');
    end if;
    execute d;
  end loop;
end $$;

-- Günlük sınır + üyelere bildirim
create or replace function oyun.parti_duyuru_once_trg() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if new.kanal like 'duyuru:%' and not coalesce(new.gorevli, false) then
    if (select count(*) from oyun.mesajlar m where m.kanal = new.kanal and not coalesce(m.gorevli, false) and m.zaman > new.zaman - interval '24 hours') >= 15 then
      raise exception 'Bir partide 24 saatte en çok 15 duyuru yayımlanabilir. Gündelik konuşmalar için parti sohbetini kullan.';
    end if;
    if exists (select 1 from oyun.mesajlar m where m.kanal = new.kanal and m.user_id = new.user_id and m.zaman > new.zaman - interval '60 seconds') then
      raise exception 'Az önce duyuru yayımladın; yenisi için bir dakika bekle.';
    end if;
  end if;
  return new;
end $$;
drop trigger if exists parti_duyuru_once on oyun.mesajlar;
create trigger parti_duyuru_once before insert on oyun.mesajlar for each row when (new.kanal like 'duyuru:%') execute function oyun.parti_duyuru_once_trg();

create or replace function oyun.parti_duyuru_sonra_trg() returns trigger language plpgsql security definer set search_path to '' as $$
declare pid bigint; kisa text; yazan text;
begin
  if coalesce(new.gorevli, false) or coalesce(new.gizli, false) then return new; end if;
  begin pid := split_part(new.kanal, ':', 2)::bigint; exception when others then return new; end;
  select pa.kisa into kisa from oyun.partiler pa where pa.id = pid;
  yazan := oyun.kad(new.user_id);
  insert into oyun.bildirimler(user_id, zaman, metin)
    select pr.id, new.zaman, format('%s parti duyurusu (%s): %s', coalesce(kisa, 'Parti'), yazan, left(new.metin, 160) || case when char_length(new.metin) > 160 then '…' else '' end)
      from oyun.profiller pr where pr.parti_id = pid and not pr.yasakli and pr.id <> new.user_id;
  return new;
exception when others then
  raise warning 'parti_duyuru bildirim: %', sqlerrm; return new;
end $$;
drop trigger if exists parti_duyuru_sonra on oyun.mesajlar;
create trigger parti_duyuru_sonra after insert on oyun.mesajlar for each row when (new.kanal like 'duyuru:%') execute function oyun.parti_duyuru_sonra_trg();
