-- 01.12.2026 · Parti Disiplin Kurulu: hızlı süreç + yedek ikamesi + Genel Başkan ataması
-- İstek (Ercan): "Partilere disiplin kurulu gelsin; gerçek hayattaki gibi ataması, seçimi, partiden atması olsun ama hızlı işlesin."
-- zz_20261126_parti_disiplin_kurulu.sql'den SONRA çalışır (pdk_tick ve pdk_panel'i yamalar). Canlı migration: pdk_hizli_ve_atama_20261201.

-- 1) Süreler: MYK 6 sa, savunma 12 sa, kurul 24 sa (+12 yedek), itiraz 24+24 sa, kurul seçimi adaylık 24 + oy 24 sa
create or replace function oyun.pdk_s(k text) returns numeric language sql immutable set search_path to '' as $$
  select case k
    when 'myk_saat' then 6 when 'savunma_saat' then 12 when 'kurul_saat' then 24 when 'ek_saat' then 12
    when 'itiraz_saat' then 24 when 'itiraz_karar_saat' then 24 when 'itiraz_harc' then 25000
    when 'yasak_gun' then 30 when 'aday_saat' then 24 when 'oy_saat' then 24 when 'asil' then 7 when 'yedek' then 3
    when 'kura_asil' then 3 when 'kura_yedek' then 2 when 'kurul_alt' then 5 when 'kidem_gun' then 3
    when 'hafta_oran' then 0.05 when 'hafta_min' then 2 when 'yeniden_gun' then 3 when 'acik_dosya_sinir' then 25
  end
$$;

-- 2) Atama: boşalan asil yerine yedek geçer; yedek kalmazsa Genel Başkan (MYK adına) ilk seçime kadar üye atar
alter table oyun.pdk_uye add column if not exists atama boolean not null default false, add column if not exists atayan uuid;

create or replace function oyun.pdk_gecerli_asil(p_parti bigint) returns int language sql stable set search_path to '' as $$
  select count(*)::int from oyun.pdk_uye k join oyun.profiller p on p.id = k.user_id and p.parti_id = k.parti_id
   where k.parti_id = p_parti and k.bit is null and k.tur = 'asil' and not coalesce(p.yasakli, false) and not (k.user_id = any(oyun.pdk_myk(p_parti)))
$$;

create or replace function oyun.pdk_yedek_ikame(t timestamptz) returns int language plpgsql set search_path to 'oyun', 'public', 'pg_temp' as $$
declare r record; y record; n int := 0; pk text;
begin
  for r in select distinct k.parti_id from oyun.pdk_uye k where k.bit is null loop
    update oyun.pdk_uye k set bit = t
     where k.parti_id = r.parti_id and k.bit is null
       and (not exists (select 1 from oyun.profiller p where p.id = k.user_id and p.parti_id = k.parti_id and not coalesce(p.yasakli, false))
            or k.user_id = any(oyun.pdk_myk(r.parti_id)));
    while oyun.pdk_gecerli_asil(r.parti_id) < oyun.pdk_s('asil') loop
      select * into y from oyun.pdk_uye k where k.parti_id = r.parti_id and k.bit is null and k.tur = 'yedek' order by k.sira limit 1;
      exit when y.id is null;
      update oyun.pdk_uye set tur = 'asil' where id = y.id;
      pk := (select kisa from oyun.partiler where id = r.parti_id);
      perform oyun.bildir(y.user_id, '⚖️ ' || pk || ' Disiplin Kurulu''nda boşalan asil üyeliğe yedek üye olarak sen geçtin.', t);
      n := n + 1;
    end loop;
  end loop;
  return n;
end $$;

create or replace function public.pdk_ata(p_kad text) returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; h oyun.profiller; e text; sira int;
begin
  select * into pa from oyun.partiler where id = p.parti_id;
  if pa.id is null or pa.gb is distinct from p.id then raise exception 'Disiplin Kurulu''na atamayı yalnız Genel Başkan (MYK adına) yapar.'; end if;
  perform oyun.pdk_yedek_ikame(t);
  if exists (select 1 from oyun.pdk_uye where parti_id = pa.id and bit is null and tur = 'yedek') then
    raise exception 'Kurulda yedek üye var; boşalan yerlere önce yedekler geçer.'; end if;
  if oyun.pdk_gecerli_asil(pa.id) >= oyun.pdk_s('asil') then raise exception 'Disiplin Kurulu''nun % asil üyeliği dolu; atama yapılamaz.', oyun.pdk_s('asil'); end if;
  h := oyun.profil_bul(p_kad);
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  e := oyun.pdk_aday_uygun(h.id, pa.id, t);
  if e is not null then raise exception '%', replace(replace(e, 'Bu partinin üyesi değilsin.', 'Bu oyuncu partinin üyesi değil.'), 'olamazsın', 'olamaz'); end if;
  if exists (select 1 from oyun.pdk_uye where parti_id = pa.id and user_id = h.id and bit is null) then raise exception 'Bu üye zaten Disiplin Kurulu''nda.'; end if;
  if h.son_gorulme < t - interval '3 days' then raise exception 'Son 3 günde oyuna girmemiş bir üye atanamaz.'; end if;
  select coalesce(max(k.sira), 0) + 1 into sira from oyun.pdk_uye k where k.parti_id = pa.id and k.bit is null;
  insert into oyun.pdk_uye(parti_id, user_id, tur, sira, oy, secim_id, bas, atama, atayan) values (pa.id, h.id, 'asil', sira, 0, null, t, true, p.id);
  perform oyun.bildir(h.id, '⚖️ ' || pa.kisa || ' Genel Başkanı seni bir sonraki Disiplin Kurulu seçimine kadar kurul üyesi olarak atadı. Dosyalar Parti › Disiplin Kurulu ekranında; tarafsız ve gerekçeli karar ver.', t);
  perform oyun.olay('parti', oyun.kad(h.id) || ', Genel Başkan kararıyla ilk seçime kadar Disiplin Kurulu üyeliğine atandı.', null, pa.id, t);
  return public.pdk_panel(pa.id);
end $$;

create or replace function public.pdk_ata_kaldir(p_kad text) returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; h oyun.profiller; k oyun.pdk_uye;
begin
  select * into pa from oyun.partiler where id = p.parti_id;
  if pa.id is null or pa.gb is distinct from p.id then raise exception 'Atanmış kurul üyesini yalnız Genel Başkan görevden alır.'; end if;
  h := oyun.profil_bul(p_kad);
  select * into k from oyun.pdk_uye where parti_id = pa.id and user_id = h.id and bit is null;
  if k.id is null then raise exception 'Bu oyuncu Disiplin Kurulu''nda değil.'; end if;
  if not k.atama then raise exception 'Seçilmiş kurul üyeleri görevden alınamaz; görevleri seçimle biter.'; end if;
  if exists (select 1 from oyun.pdk_dosya d where d.parti_id = pa.id and d.durum in ('savunma','kurul') and (h.id = any(d.heyet) or h.id = any(d.yedek))) then
    raise exception 'Bu üye görüşülen bir dosyada görevli; dosya bitmeden görevden alınamaz.'; end if;
  update oyun.pdk_uye set bit = t where id = k.id;
  perform oyun.bildir(h.id, '⚖️ ' || pa.kisa || ' Disiplin Kurulu''ndaki atanmış üyeliğin Genel Başkan kararıyla sona erdi.', t);
  return public.pdk_panel(pa.id);
end $$;
grant execute on function public.pdk_ata(text), public.pdk_ata_kaldir(text) to authenticated;
revoke execute on function public.pdk_ata(text), public.pdk_ata_kaldir(text) from anon, public;

-- 3) pdk_tick yedek ikamesini çalıştırır; pdk_panel atama bilgilerini döndürür (yama, tekrar çalıştırmaya dayanıklı)
do $$ declare d text; begin
  d := pg_get_functiondef('oyun.pdk_tick()'::regprocedure);
  if position('pdk_yedek_ikame' in d) = 0 then
    execute replace(d, '  s := oyun.pdk_secim_tick(t);', '  begin perform oyun.pdk_yedek_ikame(t); exception when others then raise warning ''pdk ikame: %'', sqlerrm; end;' || chr(10) || '  s := oyun.pdk_secim_tick(t);');
  end if;
  d := pg_get_functiondef('public.pdk_panel(bigint)'::regprocedure);
  if position('ata_bos' in d) = 0 then
    d := replace(d, $a$'kurul', (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(k.user_id), 'ad', pr.ad_soyad, 'tur', k.tur, 'sira', k.sira, 'oy', k.oy)$a$,
                    $a$'kurul', (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(k.user_id), 'ad', pr.ad_soyad, 'tur', k.tur, 'sira', k.sira, 'oy', k.oy, 'atama', k.atama)$a$);
    d := replace(d, $b$'askida', oyun.pdk_askida(p.id, pid, t)),$b$,
                    $b$'askida', oyun.pdk_askida(p.id, pid, t),
       'ata', pa.gb = p.id, 'ata_bos', case when pa.gb = p.id and not exists (select 1 from oyun.pdk_uye y where y.parti_id = pid and y.bit is null and y.tur = 'yedek')
                                        then greatest(0, oyun.pdk_s('asil')::int - oyun.pdk_gecerli_asil(pid)) else 0 end),$b$);
    execute d;
  end if;
end $$;
