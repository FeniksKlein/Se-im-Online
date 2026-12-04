-- =====================================================================
--  04.12.2026 · 2026.12.04-5  MESAJ SİLME + GELEN KUTUSUNU BOŞALTMA
--  İstek (Ercan): "Oyunda mesaj silme, özel mesajlar bölümünde de gelen kutusunu boşaltma özelliği gelsin."
--
--  Sohbet kanalları (Türkiye, il, parti, gruplar, duyuru):
--    · Oyuncu KENDİ mesajını silebilir (sohbet_mesaj_sil). Mesaj herkesin ekranından kalkar (gizli = true),
--      satır silinmez: sahip_sildi zamanı yazılır, moderatör Sohbet nöbetinde "sahibi sildi" etiketiyle görür
--      (küfredip silen oyuncu delil bırakmadan kaçamaz). Kanıt 30 günlük saklama süresince durur.
--    · Genel Kurul (meclis) konuşmaları tutanaktır, silinmez. Yönetim adına yazılan mesajlar mod_sohbet_sil ile.
--
--  Özel mesajlar (iki kişilik):
--    · "Benden sil" (ozel_mesaj_sil, p_herkesten=false): her mesaj, yalnız silenin ekranından kalkar
--      (gonderen_sildi / alici_sildi). Karşı taraf görmeye devam eder.
--    · "Herkesten sil" (p_herkesten=true): yalnız kendi mesajın, gönderildikten sonra 1 saat içinde ve
--      şikâyet edilmemişse. Satır kalır (gizli + herkesten_sildi), şikâyet/inceleme ekranları görür.
--    · "Sohbeti sil" (ozel_sohbet_sil): o kişiyle bütün konuşma yalnız SENİN kutundan kalkar.
--    · "Gelen kutusunu boşalt" (ozel_kutu_bosalt): bütün konuşmalar yalnız senin kutundan kalkar;
--      okunmamışlar okundu sayılır. Karşı tarafların kutusu değişmez. Yeni mesaj gelince konuşma yeniden açılır.
--
--  Yük (binlerce oyuncu): yeni sütunlar sabit varsayılanlı (tablo yeniden yazılmaz); okuma sorguları aynı dizinleri
--  kullanır; boşaltma yalnız çağıranın satırlarına dokunur, 30 günlük saklama satır sayısını sınırlar.
--  Kutu önbelleği (kalkan) canli_sinyal 'kutu:<id>' sayacıyla yenilenir.
-- =====================================================================

alter table oyun.ozel add column if not exists gonderen_sildi boolean not null default false;
alter table oyun.ozel add column if not exists alici_sildi boolean not null default false;
alter table oyun.ozel add column if not exists herkesten_sildi timestamptz;
alter table oyun.mesajlar add column if not exists sahip_sildi timestamptz;

-- ---------------------------------------------------------------------
-- Gelen kutusu listesi: silenin tarafından kalkmış mesajlar sayılmaz
-- ---------------------------------------------------------------------
create or replace function oyun.ozel_liste_asil()
 returns jsonb
 language sql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
/* gorunen_ad */ /* mesaj_silme */
  with ben as (select oyun.ben() id),
  m as (
    select o.id, o.alici, o.okundu,
           case when o.gonderen = (select id from ben) then o.alici else o.gonderen end diger
    from oyun.ozel o
    where not o.gizli
      and ((o.gonderen = (select id from ben) and not o.gonderen_sildi)
        or (o.alici = (select id from ben) and not o.alici_sildi))
  ),
  g as (
    select m.diger, max(m.id) son_id,
           count(*) filter (where m.alici = (select id from ben) and not m.okundu) okunmamis
    from m group by m.diger
  )
  select coalesce(jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', nullif(btrim(pr.ad_soyad), ''), 'parti', oyun.parti_json(pr.parti_id), 'unvan', oyun.unvan(pr.id),
           'son', s.metin, 'zaman', s.zaman, 'benden', s.gonderen = (select id from ben),
           'okunmamis', g.okunmamis,
           'okundu', s.okundu, 'son_id', s.id, 'aktif', oyun.aktif_yazi(pr.son_gorulme)) order by s.id desc), '[]'::jsonb)
  from g join oyun.ozel s on s.id = g.son_id join oyun.profiller pr on pr.id = g.diger
  where not oyun.engelli((select id from ben), g.diger)
$function$;

-- ---------------------------------------------------------------------
-- Konuşma: yalnız çağıranın görebildiği mesajlar + açık ekrandan düşecekler (gizlenen)
-- ---------------------------------------------------------------------
create or replace function public.ozel_oku(p_kad text, p_sonra bigint default null::bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
/* gorunen_ad */ /* mesaj_silme */
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; liste jsonb; gz jsonb;
begin
  h := oyun.profil_bul(p_kad);
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'metin', x.metin, 'zaman', x.zaman, 'benim', x.gonderen = p.id,
           'herkesten', x.gonderen = p.id and x.zaman > oyun.simdi() - interval '1 hour'
                        and not exists (select 1 from oyun.sikayetler s where s.tur = 'ozel' and s.kayit_id = x.id),
           'yanit', case when x.yanit_id is not null then oyun.ozel_alinti(p, x.yanit_id) end) order by x.id), '[]'::jsonb) into liste
  from (select * from oyun.ozel o
        where ((o.gonderen = p.id and o.alici = h.id and not o.gonderen_sildi)
            or (o.gonderen = h.id and o.alici = p.id and not o.alici_sildi)) and not o.gizli
          and (p_sonra is null or o.id > p_sonra)
        order by o.id desc limit 60) x;
  -- Açık ekrandaki silinmiş mesajlar (karşı taraf "herkesten sildi" ya da başka cihazdan sildim)
  select coalesce(jsonb_agg(g.id), '[]'::jsonb) into gz
  from (select o.id from oyun.ozel o
        where ((o.gonderen = p.id and o.alici = h.id) or (o.gonderen = h.id and o.alici = p.id))
          and (o.gizli or (o.gonderen = p.id and o.gonderen_sildi) or (o.alici = p.id and o.alici_sildi))
        order by o.id desc limit 30) g;
  update oyun.ozel set okundu = true where alici = p.id and gonderen = h.id and not okundu;
  return jsonb_build_object('kad', h.kad, 'ad', nullif(btrim(h.ad_soyad), ''), 'parti', oyun.parti_json(h.parti_id), 'unvan', oyun.unvan(h.id), 'mesajlar', liste,
                            'engelledim', oyun.engelli(p.id, h.id),
                            'aktif', oyun.aktif_yazi(h.son_gorulme),
                            'gizlenen', gz, 'silinebilir', true,
                            'okundu_son', (select max(o.id) from oyun.ozel o where o.gonderen = p.id and o.alici = h.id and o.okundu));
end $function$;

-- Alıntı: kendi tarafından sildiğin mesaj alıntıda da görünmez
create or replace function oyun.ozel_alinti(p oyun.profiller, p_yanit bigint)
 returns jsonb
 language plpgsql
 stable
 set search_path to ''
as $function$
/* gorunen_ad */ /* mesaj_silme */
declare y oyun.ozel;
begin
  if p_yanit is null then return null; end if;
  select * into y from oyun.ozel where id = p_yanit and p.id in (gonderen, alici);
  if y.id is null then return null; end if;
  if y.gizli then return jsonb_build_object('id', y.id, 'kad', '', 'metin', 'Bu mesaj silindi.'); end if;
  if (y.gonderen = p.id and y.gonderen_sildi) or (y.alici = p.id and y.alici_sildi) then
    return jsonb_build_object('id', y.id, 'kad', '', 'metin', 'Bu mesajı sildin.');
  end if;
  return jsonb_build_object('id', y.id, 'kad', case when y.gonderen = p.id then 'Sen' else oyun.kad(y.gonderen) end, 'ad', case when y.gonderen = p.id then null else (select nullif(btrim(z.ad_soyad), '') from oyun.profiller z where z.id = y.gonderen) end, 'metin', left(y.metin, 160));
end $function$;

-- Okunmamış sayacı: kutudan kaldırılan mesaj sayılmaz
create or replace function oyun.okunmamis(p oyun.profiller)
 returns jsonb
 language plpgsql
 stable
 set search_path to 'oyun', 'public', 'extensions', 'pg_temp'
as $function$
/* mesaj_silme */
declare
  t timestamptz := oyun.simdi();
  b1 int; b2 int; oz int;
begin
  select count(*) into b1 from (
    select 1 from oyun.yayinlar y
    where not y.gizli and y.gonderen <> p.id
      and y.zaman > p.bildirim_okundu and y.zaman <= t
      and (y.hedef_il is null or y.hedef_il = p.il_id)
      and (y.hedef_parti is null or y.hedef_parti = p.parti_id)
      and ((y.tur = 'sistem' and y.unvan like 'Oyun Yönetimi%')
           or not exists (select 1 from oyun.engellemeler e where e.engelleyen = p.id and e.engellenen = y.gonderen))
    limit 100) a;
  select count(*) into b2 from (
    select 1 from oyun.bildirimler b
    where b.user_id = p.id and b.zaman > p.bildirim_okundu and b.zaman <= t
    limit 100) a;
  select count(*) into oz from (
    select 1 from oyun.ozel o
    where o.alici = p.id and not o.okundu and not o.gizli and not o.alici_sildi
      and not exists (select 1 from oyun.engellemeler e where e.engelleyen = p.id and e.engellenen = o.gonderen)
    limit 100) a;
  return jsonb_build_object('bildirim', b1 + b2, 'ozel', oz, 'sohbet', oz + oyun.sohbet_okunmamis(p));
end $function$;

-- Yanıtlarken: sildiğin mesaj alıntılanamaz
create or replace function public.ozel_yanitla(p_kad text, p_metin text, p_yanit bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
/* mesaj_silme */
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; r jsonb; yeni bigint;
begin
  h := oyun.profil_bul(p_kad);
  if p_yanit is not null and not exists (select 1 from oyun.ozel y where y.id = p_yanit and not y.gizli
       and ((y.gonderen = p.id and y.alici = h.id and not y.gonderen_sildi) or (y.gonderen = h.id and y.alici = p.id and not y.alici_sildi))) then
    raise exception 'Alıntılamak istediğin mesaj bu konuşmada bulunamadı.';
  end if;
  r := public.ozel_yaz(p_kad, p_metin);
  if p_yanit is not null then
    yeni := currval(pg_get_serial_sequence('oyun.ozel', 'id'));
    update oyun.ozel set yanit_id = p_yanit where id = yeni and gonderen = p.id;
  end if;
  return r;
end $function$;

-- Tepki: kutundan sildiğin mesaja tepki verilemez
create or replace function oyun.tepki_erisim(p oyun.profiller, p_kanal text, p_mesaj bigint)
 returns text
 language plpgsql
 stable security definer
 set search_path to ''
as $function$
/* mesaj_silme */
declare k text;
begin
  if p_kanal is null or p_kanal = 'ozel' then
    if exists(select 1 from oyun.ozel o where o.id = p_mesaj and not o.gizli
              and ((o.gonderen = p.id and not o.gonderen_sildi) or (o.alici = p.id and not o.alici_sildi))) then return 'ozel'; end if;
    raise exception 'Mesaj bulunamadı.';
  end if;
  k := oyun.kanal_coz(p, p_kanal);
  if k is null or not exists(select 1 from oyun.mesajlar m where m.id = p_mesaj and m.kanal = k and not m.gizli) then raise exception 'Mesaj bulunamadı.'; end if;
  return 'kanal';
end $function$;

-- ---------------------------------------------------------------------
-- RPC: özel mesaj sil (benden / herkesten)
-- ---------------------------------------------------------------------
create or replace function public.ozel_mesaj_sil(p_mesaj bigint, p_herkesten boolean default false)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); o oyun.ozel; t timestamptz := oyun.simdi();
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  select * into o from oyun.ozel where id = p_mesaj and p.id in (gonderen, alici) for update;
  if o.id is null then raise exception 'Mesaj bulunamadı.'; end if;
  if coalesce(p_herkesten, false) then
    if o.gonderen <> p.id then raise exception 'Yalnız kendi gönderdiğin mesajı herkesten silebilirsin. Bu mesajı kendi kutundan silebilirsin.'; end if;
    if o.gizli then return jsonb_build_object('tamam', true, 'herkesten', true); end if;
    if o.zaman <= t - interval '1 hour' then
      raise exception 'Mesaj gönderileli 1 saatten fazla oldu; artık yalnız kendi kutundan silebilirsin.';
    end if;
    if exists (select 1 from oyun.sikayetler s where s.tur = 'ozel' and s.kayit_id = o.id) then
      raise exception 'Bu mesaj şikâyet edildiği için herkesten silinemez; kendi kutundan silebilirsin.';
    end if;
    update oyun.ozel set gizli = true, herkesten_sildi = t, gonderen_sildi = true where id = o.id;
  elsif o.gonderen = p.id then
    update oyun.ozel set gonderen_sildi = true where id = o.id and not gonderen_sildi;
  else
    update oyun.ozel set alici_sildi = true, okundu = true where id = o.id and not alici_sildi;
  end if;
  perform oyun.canli_sinyal('kutu:' || p.id::text);
  if coalesce(p_herkesten, false) then perform oyun.canli_sinyal('kutu:' || o.alici::text); end if;
  return jsonb_build_object('tamam', true, 'herkesten', coalesce(p_herkesten, false));
end $function$;

-- ---------------------------------------------------------------------
-- RPC: bir kişiyle konuşmayı kendi kutundan sil
-- ---------------------------------------------------------------------
create or replace function public.ozel_sohbet_sil(p_kad text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; n1 int; n2 int;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  h := oyun.profil_bul(p_kad);
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  update oyun.ozel set gonderen_sildi = true where gonderen = p.id and alici = h.id and not gonderen_sildi;
  get diagnostics n1 = row_count;
  update oyun.ozel set alici_sildi = true, okundu = true where alici = p.id and gonderen = h.id and not alici_sildi;
  get diagnostics n2 = row_count;
  perform oyun.canli_sinyal('kutu:' || p.id::text);
  return jsonb_build_object('tamam', true, 'silinen', n1 + n2);
end $function$;

-- ---------------------------------------------------------------------
-- RPC: gelen kutusunu boşalt (bütün konuşmalar, yalnız çağıranın kutusundan)
-- ---------------------------------------------------------------------
create or replace function public.ozel_kutu_bosalt()
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); n1 int; n2 int; k int;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  perform pg_advisory_xact_lock(hashtext('ozel_kutu_bosalt'), hashtext(p.id::text));
  select count(distinct case when o.gonderen = p.id then o.alici else o.gonderen end) into k
    from oyun.ozel o
   where (o.gonderen = p.id and not o.gonderen_sildi) or (o.alici = p.id and not o.alici_sildi);
  update oyun.ozel set gonderen_sildi = true where gonderen = p.id and not gonderen_sildi;
  get diagnostics n1 = row_count;
  update oyun.ozel set alici_sildi = true, okundu = true where alici = p.id and not alici_sildi;
  get diagnostics n2 = row_count;
  perform oyun.canli_sinyal('kutu:' || p.id::text);
  return jsonb_build_object('tamam', true, 'silinen', n1 + n2, 'konusma', coalesce(k, 0));
end $function$;

-- ---------------------------------------------------------------------
-- RPC: sohbet kanalında kendi mesajını sil
-- ---------------------------------------------------------------------
create or replace function public.sohbet_mesaj_sil(p_mesaj bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); m oyun.mesajlar;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  select * into m from oyun.mesajlar where id = p_mesaj for update;
  if m.id is null or m.user_id <> p.id then raise exception 'Yalnız kendi mesajını silebilirsin.'; end if;
  if m.gorevli then raise exception 'Yönetim adına yazılan mesajlar "Yönetim mesajımı sil" ile silinir.'; end if;
  if m.kanal = 'meclis' then raise exception 'Genel Kurul konuşmaları tutanağa geçer; silinemez.'; end if;
  if m.gizli then return jsonb_build_object('tamam', true, 'kanal', m.kanal); end if;
  update oyun.mesajlar set gizli = true, sahip_sildi = oyun.simdi() where id = m.id;
  return jsonb_build_object('tamam', true, 'kanal', m.kanal);
end $function$;

revoke all on function public.ozel_mesaj_sil(bigint, boolean) from public, anon;
revoke all on function public.ozel_sohbet_sil(text) from public, anon;
revoke all on function public.ozel_kutu_bosalt() from public, anon;
revoke all on function public.sohbet_mesaj_sil(bigint) from public, anon;
grant execute on function public.ozel_mesaj_sil(bigint, boolean) to authenticated;
grant execute on function public.ozel_sohbet_sil(text) to authenticated;
grant execute on function public.ozel_kutu_bosalt() to authenticated;
grant execute on function public.sohbet_mesaj_sil(bigint) to authenticated;

-- ---------------------------------------------------------------------
-- Sohbet nöbeti: moderatör, sahibinin sildiği mesajı "sahibi sildi" etiketiyle görür (delil kalır)
-- (gövdenin geri kalanı canlıdaki gibi kalsın diye yerinde yama)
-- ---------------------------------------------------------------------
do $yama$
declare d text;
begin
  if to_regprocedure('public.mod_sohbet_nobeti(text,boolean,bigint,integer)') is null then return; end if;
  d := pg_get_functiondef('public.mod_sohbet_nobeti(text,boolean,bigint,integer)'::regprocedure);
  if position('sahip_sildi' in d) > 0 then return; end if;
  if position('''gizli'', x.gizli,' in d) = 0 then raise notice 'mod_sohbet_nobeti: yama noktası bulunamadı, atlandı'; return; end if;
  d := replace(d, '''gizli'', x.gizli,', '''gizli'', x.gizli, ''sahip_sildi'', x.sahip_sildi,');
  execute d;
end $yama$;

-- Sohbet ekranı "Mesajımı sil" düğmesini yalnız sunucu destekliyorsa göstersin: sohbet_oku yanıtına mesaj_silme=true
do $yama$
declare d text;
begin
  if to_regprocedure('public.sohbet_oku(text,bigint,bigint)') is null then return; end if;
  d := pg_get_functiondef('public.sohbet_oku(text,bigint,bigint)'::regprocedure);
  if position('''mesaj_silme''' in d) > 0 then return; end if;
  if position('''gizlenen'', v_gizlenen);' in d) = 0 then raise notice 'sohbet_oku: yama noktası bulunamadı, atlandı'; return; end if;
  d := replace(d, '''gizlenen'', v_gizlenen);', '''gizlenen'', v_gizlenen, ''mesaj_silme'', true);');
  execute d;
end $yama$;
