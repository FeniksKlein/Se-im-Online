-- Parti birleşmesi: tek bir ildeki belediye ara seçimi artık bütün partileri kilitlemez.
-- 1) Teklif/kabul/oylama yalnız ülke çapındaki seçim sürecinde kilitlidir.
create or replace function oyun.parti_birlesme_kilit(t timestamptz)
returns text language sql stable set search_path to '' as $f$
 select 'Ülke genelindeki seçim süreci (adaylık, ön seçim, oy verme) devam ederken parti birleşmesi yapılamaz.'
 where exists(select 1 from oyun.secimler s
  where s.durum='bekliyor' and s.tur in ('mv','mv_on','bel','bel_on','cb')
   and s.hedef_il_id is null
   and t>=coalesce(s.basvuru_bas,s.oy_bas) and t<s.sonuc_at)
$f$;

-- 2) Onaylanan birleşme, yalnız kapanacak partinin adayı o an sandıktaysa kısa süre bekler.
create or replace function oyun.parti_birlesme_uygulama_kilit(p_kaynak bigint, t timestamptz)
returns text language sql stable set search_path to '' as $f$
 select coalesce(oyun.parti_birlesme_kilit(t),
  (select 'Kapanacak partinin adayı şu anda sandıkta. Birleşme, o seçimin sonucu açıklanınca kendiliğinden tamamlanır.'
    where exists(select 1 from oyun.secimler s join oyun.adaylar a on a.secim_id=s.id
      where s.durum='bekliyor' and s.tur in ('bel','bel_on') and s.hedef_il_id is not null
        and t>=s.oy_bas and a.parti_id=p_kaynak)
    or exists(select 1 from oyun.secimler s join oyun.ara_mv_basvuru a on a.secim_id=s.id
      where s.durum='bekliyor' and s.tur='mv_ara' and t>=s.basvuru_bit
        and a.durum='aktif' and a.parti_id=p_kaynak)))
$f$;
revoke all on function oyun.parti_birlesme_uygulama_kilit(bigint,timestamptz) from public, anon, authenticated;

-- 3) Birleşen partinin sandığı henüz açılmamış ara seçim adaylıkları yeni partiye taşınır.
create or replace function oyun.parti_birlesme_aday_tasi(p_kaynak bigint, p_hedef bigint, t timestamptz)
returns void language plpgsql security definer set search_path to '' as $f$
declare r record; v_kisa text := (select kisa from oyun.partiler where id=p_hedef);
begin
  -- Yeni partinin aynı ilde kesin adayı (ya da desteklediği aday) varsa o geçerlidir
  for r in select a.id, a.user_id, a.il_id from oyun.adaylar a join oyun.secimler s on s.id=a.secim_id
     where a.parti_id=p_kaynak and s.durum='bekliyor' and s.tur='bel' and s.hedef_il_id is not null and t<s.oy_bas
       and (exists(select 1 from oyun.adaylar x where x.secim_id=a.secim_id and x.il_id=a.il_id and x.parti_id=p_hedef)
         or exists(select 1 from oyun.bel_aday_destek d where d.secim_id=a.secim_id and d.il_id=a.il_id and d.parti_id=p_hedef and d.hedef_parti_id<>p_kaynak))
  loop
    delete from oyun.bel_aday_destek where aday_id=r.id;
    delete from oyun.adaylar where id=r.id;
    perform oyun.bildir(r.user_id,format('Partiler birleşti. %s ilinde %s partisinin zaten belediye başkanı adayı (ya da desteklediği aday) olduğu için senin adaylığın düştü.',
      (select ad from oyun.iller where id=r.il_id),v_kisa),t);
  end loop;
  -- Destekler: kapanan partinin verdiği destek biter, ona verilen destek yeni partiye geçer
  delete from oyun.bel_aday_destek d using oyun.secimler s
   where s.id=d.secim_id and s.durum='bekliyor' and t<s.oy_bas
     and (d.parti_id=p_kaynak or (d.parti_id=p_hedef and d.hedef_parti_id=p_kaynak));
  update oyun.bel_aday_destek d set hedef_parti_id=p_hedef from oyun.secimler s
   where s.id=d.secim_id and s.durum='bekliyor' and t<s.oy_bas and d.hedef_parti_id=p_kaynak;
  update oyun.bel_aday_teklif q set durum='geri',yanit_at=t from oyun.secimler s
   where s.id=q.secim_id and s.durum='bekliyor' and q.parti_id=p_kaynak and q.durum='bekliyor';
  -- Belediye ara seçimi aday adayları ve adayları
  update oyun.adaylar a set parti_id=p_hedef,
     atama_sira=case when exists(select 1 from oyun.adaylar x where x.secim_id=a.secim_id and x.il_id=a.il_id and x.parti_id=p_hedef) then null else a.atama_sira end
    from oyun.secimler s
   where s.id=a.secim_id and s.durum='bekliyor' and s.tur in ('bel','bel_on') and s.hedef_il_id is not null and t<s.oy_bas
     and a.parti_id=p_kaynak;
  -- Milletvekili ara seçimi başvuruları
  update oyun.ara_mv_basvuru b set parti_id=p_hedef,sira=null from oyun.secimler s
   where s.id=b.secim_id and s.durum='bekliyor' and s.tur='mv_ara' and t<s.basvuru_bit
     and b.parti_id=p_kaynak and b.durum='aktif'
     and exists(select 1 from oyun.profiller pr where pr.id=b.user_id and pr.parti_id=p_hedef);
end $f$;
revoke all on function oyun.parti_birlesme_aday_tasi(bigint,bigint,timestamptz) from public, anon, authenticated;

-- 4) Mevcut fonksiyonlara işle (canlıdaki gövdenin geri kalanı aynen korunur)
do $do$
declare d text; y text;
begin
  -- uygula: üyeler geçtikten sonra adaylıkları taşı
  d := pg_get_functiondef('oyun.parti_birlesme_uygula(bigint,bigint,timestamptz)'::regprocedure);
  if d !~ 'parti_birlesme_aday_tasi' then
    y := replace(d, 'update oyun.profiller set parti_id=h.id where parti_id=k.id;',
      'update oyun.profiller set parti_id=h.id where parti_id=k.id;'||E'\n  perform oyun.parti_birlesme_aday_tasi(k.id,h.id,t);');
    if y = d then raise exception 'uygula yaması tutmadı'; end if;
    execute y;
  end if;
  -- sonuçlandır: kısa bekleme + iki başkana bilgi
  d := pg_get_functiondef('oyun.parti_karar_sonuclandir(bigint,timestamptz)'::regprocedure);
  if d !~ 'parti_birlesme_uygulama_kilit' then
    y := replace(d, 'if oyun.parti_birlesme_kilit(t) is not null then return; end if;',
      'if oyun.parti_birlesme_uygulama_kilit(b.kaynak_parti,t) is not null then'
      ||E'\n      if karar=''kabul'' then'
      ||E'\n        insert into oyun.bildirimler(user_id,zaman,metin) select x.gb,t,format(''Üyeler birleşmeyi onayladı (Evet %s, Hayır %s). %s'',v_evet,v_hayir,'
      ||E'\n          case when oyun.parti_birlesme_kilit(t) is not null then ''Ülke genelindeki seçim süreci bitince birleşme kendiliğinden tamamlanacak.'' else oyun.parti_birlesme_uygulama_kilit(b.kaynak_parti,t) end)'
      ||E'\n        from oyun.partiler x where x.id in(b.kaynak_parti,b.hedef_parti) and x.gb is not null;'
      ||E'\n      end if;\n      return;\n    end if;');
    if y = d then raise exception 'sonuclandir yaması tutmadı'; end if;
    execute y;
  end if;
  -- temizle: üye oylaması açık ya da onaylanmış teklif 7 gün kuralıyla düşmez
  d := pg_get_functiondef('oyun.parti_birlesme_temizle(timestamptz)'::regprocedure);
  if d !~ 'parti_karar_oylama' then
    y := replace(d, 'or b.teklif_at < t - interval ''7 days'')',
      'or (b.teklif_at < t - interval ''7 days'' and not exists(select 1 from oyun.parti_karar_oylama o where o.birlesme_id=b.id and (o.durum=''acik'' or (o.durum=''kabul'' and not o.uygulandi)))))');
    if y = d then raise exception 'temizle yaması tutmadı'; end if;
    execute y;
  end if;
end $do$;
