-- 23.12.2026 · YÖNETİME YAZ HATALARI (#3371, #3325). Yerinde yamalar; metin eşleşmezse işlem iptal olur.
-- 1) Siyasi geçmişte bakan / belediye başkanı / vali yardımcılığı  2) Bu görevlerde de makam plakası görünümü
-- 3) Haftalık satış tavanı dolduğunda "yarın devam eder" yerine doğru açıklama ve ayrı bildirim
alter table oyun.sirket_denge_durum add column if not exists hafta_bildirim timestamptz;
create index if not exists makam_yardimci_user_idx on oyun.makam_yardimci(user_id);

do $y$
declare d text; e text; n text;
begin
  -- oyuncu kartı
  d := pg_get_functiondef('public.oyuncu_kart(text)'::regprocedure);
  if position('SIYASI_GECMIS_YARDIMCI' in d) = 0 then
    e := 'from oyun.parti_gorev_gecmis pg where pg.user_id = h.id';
    if (length(d) - length(replace(d, e, ''))) / length(e) <> 1 then raise exception 'oyuncu_kart eşleşmedi'; end if;
    execute replace(d, e, e || E'\n                            union all /*SIYASI_GECMIS_YARDIMCI*/\n                            select oyun.makam_yrd_ad(yy.tur, yy.bakanlik, yy.il_id), yy.bas, yy.bitis from oyun.makam_yardimci yy where yy.user_id = h.id');
  end if;
  -- özgeçmiş
  d := pg_get_functiondef((select oid from pg_proc where proname = 'milletvekili_ozgecmis' and pronamespace = 'public'::regnamespace));
  if position('SIYASI_GECMIS_YARDIMCI' in d) = 0 then
    e := 'from oyun.parti_gorev_gecmis pg where pg.user_id = pr.id';
    if (length(d) - length(replace(d, e, ''))) / length(e) <> 1 then raise exception 'milletvekili_ozgecmis eşleşmedi'; end if;
    execute replace(d, e, e || E'\n              union all /*SIYASI_GECMIS_YARDIMCI*/\n              select oyun.makam_yrd_ad(yy.tur, yy.bakanlik, yy.il_id), yy.bas, yy.bitis from oyun.makam_yardimci yy where yy.user_id = pr.id');
  end if;
  -- makam plakası
  d := pg_get_functiondef((select oid from pg_proc where proname = 'm2_makamda' and pronamespace = 'oyun'::regnamespace));
  if position('makam_yrd_unvan' in d) = 0 then
    e := 'where pa.gb = u and not pa.kapali)';
    if (length(d) - length(replace(d, e, ''))) / length(e) <> 1 then raise exception 'm2_makamda eşleşmedi'; end if;
    execute replace(d, e, e || E'\n      or oyun.makam_yrd_unvan(u) is not null');
  end if;
end $y$;

create or replace function oyun.sd_hafta_tavan_bildir(p_sirket bigint, p_an timestamptz) returns void
language plpgsql security definer set search_path to '' as $f$
declare x record; v_ad text;
begin
  insert into oyun.sirket_denge_durum(sirket_id) values (p_sirket) on conflict (sirket_id) do nothing;
  update oyun.sirket_denge_durum set hafta_bildirim = p_an
   where sirket_id = p_sirket and (hafta_bildirim is null or hafta_bildirim < p_an - interval '3 days');
  if not found then return; end if;
  select ad into v_ad from oyun.sirketler where id = p_sirket;
  for x in select user_id from oyun.sirket_ortaklari where sirket_id = p_sirket and pay > 0 loop
    perform oyun.bildir(x.user_id, format(
      '%s son 7 günlük satış tavanını doldurdu; halka satış şimdilik durdu. Hata yok, stoğun yerinde duruyor. 7 günü dolan eski satışlar hesaptan düştükçe satış kendiliğinden yeniden başlar. Sermayeyi artırırsan tavan yükselir ve satış daha erken açılır.',
      v_ad), p_an);
  end loop;
end $f$;
revoke all on function oyun.sd_hafta_tavan_bildir(bigint, timestamptz) from public, anon, authenticated;

do $y$
declare d text; e text;
begin
  d := pg_get_functiondef((select oid from pg_proc where proname = 'eko_ticaret_tick' and pronamespace = 'oyun'::regnamespace));
  if position('sd_hafta_tavan_bildir' in d) = 0 then
    e := 'perform oyun.sd_tavan_bildir(mag.sirket_id,t);';
    if (length(d) - length(replace(d, e, ''))) / length(e) <> 1 then raise exception 'eko_ticaret_tick eşleşmedi'; end if;
    execute replace(d, e, 'if sd_hafta>=sd_w then perform oyun.sd_hafta_tavan_bildir(mag.sirket_id,t); else perform oyun.sd_tavan_bildir(mag.sirket_id,t); end if;');
  end if;
end $y$;
