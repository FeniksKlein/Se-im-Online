-- 04.12.2026: Sohbet listesindeki "TBMM Genel Kurulu" satırı Genel Kurul Salonu'nu açıyor;
-- salon (gk_durum) Genel Kurul kanalının okundu kaydını güncellemediği için rozet hiç
-- sıfırlanmıyordu (salondaki konuşmalar gk_mesaj_ayna_trg ile 'meclis' kanalına kopyalanır).
-- Çözüm: salonu açan / izleyen kişi için 'meclis' kanalı okunmuş sayılır.
-- Yalnızca son_id ilerlediğinde yazar; hata olursa salonu asla bozmaz.
CREATE OR REPLACE FUNCTION public.gk_durum(p_surum bigint DEFAULT 0, p_son bigint DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'oyun', 'public', 'pg_temp'
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.gk_salon; b oyun.gk_birlesim; c oyun.gk_onbellek;
  g jsonb; v boolean; sal int := 0; izl int := 0; yeni jsonb; gor boolean; gsurum bigint; bid bigint; v_okunan bigint;
begin
  select * into s from oyun.gk_salon where id = 1;
  if s.sonraki is null or s.sonraki <= t then perform oyun.gk_ilerlet(t); select * into s from oyun.gk_salon where id = 1; end if;
  b := oyun.gk_su_an();
  v := oyun.gk_vekil(p.id);
  gor := v or oyun.gk_hukumet(p.id) or coalesce(p.yonetici, false);
  if b.id is not null then
    insert into oyun.gk_salonda(birlesim_id, user_id, son, vekil) values (b.id, p.id, t, v)
    on conflict (birlesim_id, user_id) do update set son = excluded.son, vekil = excluded.vekil
      where oyun.gk_salonda.son < excluded.son - interval '40 seconds';
    select count(*) filter (where x.vekil), count(*) filter (where not x.vekil) into sal, izl
      from oyun.gk_salonda x where x.birlesim_id = b.id and x.son > t - interval '90 seconds';
    if sal > b.salon_azami then update oyun.gk_birlesim set salon_azami = sal where id = b.id; end if;
    bid := b.id;
  else
    select x.id into bid from oyun.gk_birlesim x where x.acilis is not null order by x.acilis desc limit 1;
  end if;
  -- Genel Kurul kanalı okundu (sohbet listesindeki rozet)
  begin
    if p.id is not null then
      select max(m.id) into v_okunan from oyun.mesajlar m where m.kanal = 'meclis' and not m.gizli and m.zaman <= t;
      if v_okunan is not null then
        insert into oyun.kanal_okuma(user_id, kanal, son_id) values (p.id, 'meclis', v_okunan)
        on conflict (user_id, kanal) do update set son_id = excluded.son_id
          where oyun.kanal_okuma.son_id is null or oyun.kanal_okuma.son_id < excluded.son_id;
      end if;
    end if;
  exception when others then null;
  end;
  select * into c from oyun.gk_onbellek where anahtar = 'genel';
  if s.kirli and (c.zaman is null or c.zaman < t - interval '3 seconds') then
    perform oyun.gk_degisti(); select * into s from oyun.gk_salon where id = 1;
  end if;
  yeni := case when bid is null then '[]'::jsonb
               when coalesce(p_son, 0) > 0 then oyun.gk_tutanak_json(bid, p_son, null, 120, gor)
               else oyun.gk_tutanak_json(bid, null, null, 80, gor) end;
  if coalesce(p_surum, 0) = s.surum then
    return jsonb_build_object('surum', s.surum, 'ayni', true, 'simdi', t, 'ben', oyun.gk_ben_json(p, t), 'yeni', yeni, 'bid', bid,
      'salon', jsonb_build_object('vekil', sal, 'izleyici', izl));
  end if;
  if c.surum = s.surum then
    g := c.veri; gsurum := c.surum;
  elsif pg_try_advisory_xact_lock(hashtext('gk_insa')) then
    g := oyun.gk_genel_json(t); gsurum := s.surum;
    insert into oyun.gk_onbellek(anahtar, surum, veri, zaman) values ('genel', s.surum, g, t)
    on conflict (anahtar) do update set surum = excluded.surum, veri = excluded.veri, zaman = excluded.zaman where oyun.gk_onbellek.surum < excluded.surum;
  else
    g := coalesce(c.veri, oyun.gk_genel_json(t)); gsurum := coalesce(c.surum, 0);
  end if;
  return jsonb_build_object('surum', gsurum, 'ayni', false, 'simdi', t, 'genel', g, 'ben', oyun.gk_ben_json(p, t), 'yeni', yeni, 'bid', bid,
    'salon', jsonb_build_object('vekil', sal, 'izleyici', izl));
end $function$;
