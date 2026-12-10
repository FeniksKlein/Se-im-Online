-- 10.12.2026 kurucu kararı (kalıcı):
-- Belediye seçiminde birincilikte oy eşitliği olursa o ilde başkan ilan edilmez;
-- ertesi gün 08:00-22:00 arası yalnız eşit kalan adaylarla tekrar seçim yapılır
-- (sonuç 22:30, göreve başlama ertesi gün 00:00). Tekrar seçimde yine eşitlik
-- çıkarsa ya da hiç oy kullanılmazsa başkan kurayla belirlenir.
-- Kurultay sonuçlandırması değişmedi.
-- Bu dosya canlı veritabanına uygulanmıştır (Supabase migration: bel_esitlik_tekrar_secim,
-- bel_esitlik_tekrar_oysuz_kura).

CREATE OR REPLACE FUNCTION oyun.bel_esitlik_tekrar_ac(p_kaynak bigint, p_il smallint, p_aday_ids bigint[], p_gun date)
 RETURNS bigint
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'oyun', 'public', 'pg_temp'
AS $function$
declare v_id bigint; a record; v_yeni bigint; v_donem text := 'tekrar-bel-'||p_il||'-'||to_char(p_gun,'YYYYMMDD');
begin
  select id into v_id from oyun.secimler where tur='bel' and donem=v_donem;
  if v_id is not null then return v_id; end if;
  perform set_config('oyun.takvim_kurali','1',true);
  insert into oyun.secimler(tur,donem,basvuru_bas,basvuru_bit,oy_bas,oy_bit,sonuc_at,goreve_bas,durum,hatirlatma,ara,hedef_il_id,ara_neden)
  values('bel',v_donem,null,null,
    (p_gun + time '08:00') at time zone 'Europe/Istanbul',
    (p_gun + time '22:00') at time zone 'Europe/Istanbul',
    (p_gun + time '22:30') at time zone 'Europe/Istanbul',
    ((p_gun + 1) + time '00:00') at time zone 'Europe/Istanbul',
    'bekliyor','{}'::jsonb,true,p_il,'bel_esitlik')
  returning id into v_id;
  for a in select * from oyun.adaylar where id = any(p_aday_ids) order by basvuru_at, id loop
    begin
      insert into oyun.adaylar(secim_id,user_id,parti_id,il_id,basvuru_at,sira,oy,vaat)
      values(v_id,a.user_id,a.parti_id,a.il_id,a.basvuru_at,null,0,a.vaat)
      returning id into v_yeni;
      insert into oyun.bel_aday_destek(secim_id,il_id,parti_id,hedef_parti_id,aday_id)
      select v_id,d.il_id,d.parti_id,d.hedef_parti_id,v_yeni from oyun.bel_aday_destek d
       where d.secim_id=a.secim_id and d.aday_id=a.id
      on conflict do nothing;
    exception when others then
      perform oyun.tick_hata_yaz('bel_esitlik_tekrar_ac aday #'||a.id, sqlerrm, null);
    end;
  end loop;
  return v_id;
end $function$;

CREATE OR REPLACE FUNCTION oyun._sonuc_cok_alanli(s oyun.secimler)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'oyun', 'public', 'extensions', 'pg_temp'
AS $function$
declare r record; liste jsonb := '[]'::jsonb; v_esit jsonb := '[]'::jsonb; v_kura jsonb := '[]'::jsonb;
        v_gun date; v_tekrar bigint; v_ilad text;
begin
  perform oyun.aday_oylarini_say(s.id);
  if s.tur = 'bel' then
    v_gun := ((s.sonuc_at at time zone 'Europe/Istanbul')::date + 1);
    for r in
      with g as (select a.*, max(a.oy) over (partition by a.il_id) mx from oyun.adaylar a
                  where a.secim_id = s.id and (coalesce(a.oy,0) > 0 or coalesce(s.ara_neden,'') = 'bel_esitlik')), -- tekrar seçimde hiç oy çıkmazsa da kura
           t as (select il_id, mx, array_agg(id order by basvuru_at, id) ids, count(*) n from g where oy = mx group by il_id, mx)
      select * from t order by il_id
    loop
      if r.n > 1 and coalesce(s.ara_neden,'') <> 'bel_esitlik' then
        -- Eşitlik: ertesi gün yalnız eşit adaylarla tekrar seçim
        v_tekrar := oyun.bel_esitlik_tekrar_ac(s.id, r.il_id::smallint, r.ids, v_gun);
        select ad into v_ilad from oyun.iller where id = r.il_id;
        v_esit := v_esit || jsonb_build_object('il_id', r.il_id, 'il_ad', v_ilad, 'oy', r.mx, 'aday_ids', to_jsonb(r.ids), 'tekrar_secim_id', v_tekrar);
      else
        declare k oyun.adaylar;
        begin
          if r.n > 1 then
            -- Tekrar seçimde yine eşitlik: kura
            select * into k from oyun.adaylar where id = any(r.ids) order by random() limit 1;
            v_kura := v_kura || jsonb_build_object('il_id', r.il_id, 'aday_ids', to_jsonb(r.ids), 'kazanan', k.id);
          else
            select * into k from oyun.adaylar where id = r.ids[1];
          end if;
          insert into oyun.kazananlar(secim_id, user_id, il_id, parti_id) values (s.id, k.user_id, k.il_id, k.parti_id)
          on conflict do nothing;
          liste := liste || oyun.aday_json(k.id);
        end;
      end if;
    end loop;
    if coalesce(s.ara_neden,'') = 'bel_esitlik' then
      perform oyun.olay('secim', format('%s belediye başkanlığı tekrar seçimi sonuçlandı%s.',
        (select ad from oyun.iller where id = s.hedef_il_id),
        case when jsonb_array_length(v_kura) > 0 then ' (oylar yine eşit çıktığı için kurayla belirlendi)' else '' end), null, null, s.sonuc_at);
    else
      perform oyun.olay('secim', format('Belediye seçimleri sonuçlandı: %s ilde başkan seçildi.%s', jsonb_array_length(liste),
        case when jsonb_array_length(v_esit) > 0 then format(' %s ilde oylar eşit çıktığı için yarın 08.00-22.00 arası tekrar seçim yapılacak.', jsonb_array_length(v_esit)) else '' end),
        null, null, s.sonuc_at);
    end if;
  else
    for r in
      select distinct on (parti_id) *
      from oyun.adaylar where secim_id = s.id and coalesce(oy,0) > 0
      order by parti_id, oy desc, basvuru_at, id
    loop
      insert into oyun.kazananlar(secim_id, user_id, il_id, parti_id) values (s.id, r.user_id, r.il_id, r.parti_id)
      on conflict do nothing;
      liste := liste || oyun.aday_json(r.id);
    end loop;
    perform oyun.olay('secim', format('Kurultaylar sonuçlandı: %s partide genel başkan seçildi.', jsonb_array_length(liste)), null, null, s.sonuc_at);
  end if;
  return jsonb_build_object('katilim', (select count(*) from oyun.oylar where secim_id = s.id),
                            'kazananlar', liste,
                            'esitlik_iller', v_esit,
                            'kura', v_kura,
                            'adaylar', coalesce((select jsonb_agg(oyun.aday_json(a.id) order by a.il_id, a.parti_id, a.oy desc) from oyun.adaylar a where a.secim_id = s.id), '[]'::jsonb));
end $function$;
