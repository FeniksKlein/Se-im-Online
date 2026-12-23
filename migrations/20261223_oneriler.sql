-- 23.12.2026 · DESTEKTEN GELEN 4 ÖNERİ (Ercan: "3 hariç hepsine tamam olur uygula")
-- 1) Valiler Kurulu sohbet kanalı  2) İl Başkanları Toplantısı  3) Satılmayan daire/dükkândan kira  4) Dava tekrar engeli yalnız aynı konuda
-- Yerinde yamalar oyun.yama_tek ile yapılır: metin tam olarak beklenen sayıda geçmiyorsa işlem iptal olur.

create or replace function oyun.yama_tek(p_fn regprocedure, p_isaret text, p_eski text[], p_yeni text[], p_adet int[]) returns void
language plpgsql set search_path to '' as $f$
declare d text := pg_catalog.pg_get_functiondef(p_fn); i int; n int;
begin
  if position(p_isaret in d) > 0 then return; end if;
  for i in 1..cardinality(p_eski) loop
    n := (length(d) - length(replace(d, p_eski[i], ''))) / length(p_eski[i]);
    if n <> p_adet[i] then raise exception '% yaması eşleşmedi (% / %): %', p_fn, n, p_adet[i], left(p_eski[i], 80); end if;
    d := replace(d, p_eski[i], p_yeni[i]);
  end loop;
  if position(p_isaret in d) = 0 then raise exception '% yamasında işaret yok', p_fn; end if;
  execute d;
end $f$;
revoke all on function oyun.yama_tek(regprocedure, text, text[], text[], int[]) from public, anon, authenticated;

-- ================================================================ 1) VALİLER KURULU KANALI
-- Üyeler kendiliğinden: görevdeki valiler, İçişleri Bakanı, Cumhurbaşkanı ve yardımcıları.
create or replace function oyun.valiler_kurulu_uye(u uuid) returns boolean
language sql stable set search_path to '' as $f$
  select oyun.vali_il(u) is not null
      or exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null
                  and (m.tur in ('cb', 'cb_yardimcisi') or (m.tur = 'bakan' and m.bakanlik = 'icisleri')))
$f$;
revoke all on function oyun.valiler_kurulu_uye(uuid) from public, anon, authenticated;

do $y$
declare f regprocedure;
begin
  select oid::regprocedure into f from pg_proc where proname = 'kanal_coz' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$    when 'kabine' then case when exists ($a$], array[$b$    when 'valiler' then case when oyun.valiler_kurulu_uye(p.id) then 'valiler' end
    when 'kabine' then case when exists ($b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'sohbet_ozet_asil' and pronamespace = 'oyun'::regnamespace;
  -- Üye olmayana kilitli satır gösterilmez (vilayet gibi).
  perform oyun.yama_tek(f, 'valiler', array[$a$'divan','kabine'] loop$a$, $a$if kod = 'vilayet' and k is null$a$, $a$when 'kabine' then 'Bakanlar Kurulu'$a$],
    array[$b$'divan','kabine','valiler'] loop$b$, $b$if kod in ('vilayet','valiler') and k is null$b$, $b$when 'kabine' then 'Bakanlar Kurulu' when 'valiler' then 'Valiler Kurulu'$b$], array[1,1,1]);
  select oid::regprocedure into f from pg_proc where proname = 'sohbet_okunmamis' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$'divan','kabine']$a$], array[$b$'divan','kabine','valiler']$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'canli_sinyal_gorur' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$'divan','kabine')$a$], array[$b$'divan','kabine','valiler')$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'kanal_hata' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$    when 'yonetim' then 'Parti$a$], array[$b$    when 'valiler' then 'Valiler Kurulu sohbetine yalnızca valiler, İçişleri Bakanı, Cumhurbaşkanı ve yardımcıları girebilir.'
    when 'yonetim' then 'Parti$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'kanal_baslik' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$when 'kabine' then 'Bakanlar Kurulu'$a$], array[$b$when 'kabine' then 'Bakanlar Kurulu' when 'valiler' then 'Valiler Kurulu'$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'kanal_etiket' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$      when 'meclis' then return 'TBMM Genel Kurulu';$a$], array[$b$      when 'meclis' then return 'TBMM Genel Kurulu';
      when 'valiler' then return 'Valiler Kurulu sohbeti';$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'mod_kanal_grup' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$'kabine'$a$], array[$b$'kabine','valiler'$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'mod_kanal_ad' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$when 'kabine' then 'Kabine'$a$], array[$b$when 'kabine' then 'Kabine' when 'valiler' then 'Valiler Kurulu'$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'sohbet_resmi_kanal' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$'meclis', 'kabine')$a$], array[$b$'meclis', 'kabine', 'valiler')$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'mesaj_saklama_temizle' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$'divan', 'kabine')$a$], array[$b$'divan', 'kabine', 'valiler')$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'mod_sohbet_dizin' and pronamespace = 'public'::regnamespace;
  perform oyun.yama_tek(f, 'valiler', array[$a$                    union all select jsonb_build_object('kanal', 'divan'$a$], array[$b$                    union all select jsonb_build_object('kanal', 'valiler', 'ad', 'Valiler Kurulu') || coalesce(s->'valiler', bos), 2, 'Valiler'
                    union all select jsonb_build_object('kanal', 'divan'$b$], array[1]);
end $y$;

-- ================================================================ 2) İL BAŞKANLARI TOPLANTISI
-- Oda = görüşme odası (oyun.gorusme, tur 'parti', kanal gr:<id>); Kriz Masası ile aynı altyapı.
alter table oyun.gorusme drop constraint if exists gorusme_tur_check;
alter table oyun.gorusme add constraint gorusme_tur_check check (tur in ('randevu', 'heyet', 'ziyaret', 'kriz', 'parti'));
create index if not exists gorusme_parti_ix on oyun.gorusme(parti_id, bas desc) where tur = 'parti';

create or replace function oyun.pt_json(g oyun.gorusme, u uuid, t timestamptz) returns jsonb
language sql stable security definer set search_path to '' as $f$
  select jsonb_build_object('id', g.id, 'konu', case when g.gizli then 'Bu içerik oyun yönetimince kaldırıldı.' else g.konu end,
    'gundem', case when not g.gizli then g.aciklama end, 'bas', g.bas, 'bit', g.bit,
    'durum', case when g.durum = 'iptal' then 'iptal' when g.durum = 'bitti' or t >= g.bit then 'bitti' when t >= g.bas then 'canli' else 'planli' end,
    'iptal_neden', g.iptal_neden, 'gb', oyun.gorunen_ad(g.acan), 'ben_topladim', g.acan = u,
    'davetli', (select count(*) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap'),
    'katilan', (select count(*) from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap' and x.girdi is not null),
    'girebilir', g.durum in ('kabul', 'bitti') and t >= g.bas - make_interval(mins => (select a.erken_giris_dk from oyun.gorusme_ayar a where a.id)),
    'kisiler', case when g.acan = u then (select coalesce(jsonb_agg(jsonb_build_object('ad', oyun.gorunen_ad(x.user_id), 'geldi', x.girdi is not null) order by x.girdi is null, oyun.gorunen_ad(x.user_id)), '[]'::jsonb)
                 from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap') end)
$f$;

create or replace function public.parti_toplanti_merkez() returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler;
begin
  select * into pa from oyun.partiler where id = p.parti_id and gb = p.id and not kapali;
  return jsonb_build_object('simdi', t, 'gb_mi', pa.id is not null,
    'il_baskani_mi', exists (select 1 from oyun.il_baskanlik i where i.user_id = p.id and i.parti_id = p.parti_id and i.aktif),
    'kalan', case when pa.id is not null then greatest(0, 2 - (select count(*) from oyun.gorusme g where g.tur = 'parti' and g.parti_id = pa.id
              and (g.olusturma at time zone 'Europe/Istanbul')::date = (t at time zone 'Europe/Istanbul')::date)) end,
    'kisiler', case when pa.id is not null then (select coalesce(jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.gorunen_ad(pr.id), 'il', il.ad,
                'gecici', i.statu = 'gecici', 'aktif', pr.son_gorulme > t - interval '24 hours') order by il.ad), '[]'::jsonb)
              from oyun.il_baskanlik i join oyun.profiller pr on pr.id = i.user_id and not pr.yasakli and pr.parti_id = i.parti_id join oyun.iller il on il.id = i.il_id
             where i.parti_id = pa.id and i.aktif and i.user_id <> p.id) end,
    'toplantilar', (select coalesce(jsonb_agg(oyun.pt_json(g, p.id, t) order by (g.durum = 'kabul' and g.bit > t) desc, g.bas desc), '[]'::jsonb)
              from (select g.* from oyun.gorusme g join oyun.gorusme_katilimci x on x.gorusme_id = g.id and x.user_id = p.id
                     where g.tur = 'parti' and g.bas > t - interval '14 days' order by g.bas desc limit 20) g));
end $f$;

create or replace function public.parti_toplanti_kur(p_konu text, p_gundem text, p_bas timestamptz, p_sure integer, p_kisiler text[] default null) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; v_konu text; v_gundem text; v_bas timestamptz; gid bigint; n int;
begin
  select * into pa from oyun.partiler where id = p.parti_id and gb = p.id and not kapali;
  if pa.id is null then raise exception 'İl Başkanları Toplantısı''nı yalnız partinin genel başkanı toplar.'; end if;
  perform oyun.yazabilir_mi(p, t);
  if oyun.gozalti_aktif(p.id) is not null then raise exception 'Gözaltındayken toplantı düzenleyemezsin.'; end if;
  v_konu := oyun.gr_metin(p_konu, 120, 'Konu', 10);
  v_gundem := oyun.gr_metin(p_gundem, 500, 'Gündem notu');
  if p_sure is null or p_sure not in (30, 45, 60, 90) then raise exception 'Süre 30, 45, 60 ya da 90 dakika olabilir.'; end if;
  v_bas := oyun.gr_saat(coalesce(p_bas, t + interval '15 minutes'));
  if v_bas < t + interval '9 minutes' then raise exception 'Toplantı en erken 10 dakika sonrasına kurulur; il başkanları bildirimi görüp gelebilsin.'; end if;
  if v_bas > t + interval '7 days' then raise exception 'Toplantı en geç 7 gün sonrasına kurulabilir.'; end if;
  perform pg_advisory_xact_lock(hashtext('parti_toplanti'), pa.id::int);
  if exists (select 1 from oyun.gorusme g where g.tur = 'parti' and g.parti_id = pa.id and g.durum = 'kabul' and g.bit > t) then
    raise exception 'Planlı ya da süren bir toplantın var. Yenisini o bitince ya da iptal edilince kurabilirsin.'; end if;
  if (select count(*) from oyun.gorusme g where g.tur = 'parti' and g.parti_id = pa.id
       and (g.olusturma at time zone 'Europe/Istanbul')::date = (t at time zone 'Europe/Istanbul')::date) >= 2 then
    raise exception 'Bir günde en çok 2 toplantı kurulabilir.'; end if;
  insert into oyun.gorusme(tur, durum, acan, acan_sifat, acan_unvan, acan_kurum, parti_id, konu, aciklama, bas, bit, yanit_at, olusturma, hatirlatildi)
  values ('parti', 'kabul', p.id, 'gb', pa.kisa || ' Genel Başkanı', pa.ad, pa.id, v_konu, v_gundem, v_bas, v_bas + make_interval(mins => p_sure), t, t, v_bas <= t + interval '15 minutes')
  returning id into gid;
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme) values (gid, p.id, 'acan', true, t);
  insert into oyun.gorusme_katilimci(gorusme_id, user_id, taraf, bas, eklenme)
  select distinct gid, pr.id, 'muhatap', false, t from oyun.il_baskanlik i join oyun.profiller pr on pr.id = i.user_id and not pr.yasakli and pr.parti_id = i.parti_id
   where i.parti_id = pa.id and i.aktif and i.user_id <> p.id and (p_kisiler is null or pr.kad = any(p_kisiler));
  get diagnostics n = row_count;
  if n < 1 then raise exception 'Toplantıya çağrılacak il başkanı yok. Önce il başkanı görevlendirmelisin.'; end if;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select x.user_id, t, format('İl Başkanları Toplantısı: %s Genel Başkanı %s seni toplantıya çağırdı. Konu: "%s". Başlangıç %s, %s dakika sürer. Saati gelince Parti › İl Başkanları Toplantısı ekranından "Katıl"a dokun.',
      pa.kisa, oyun.gorunen_ad(p.id), v_konu, oyun.gr_tr(v_bas), p_sure)
    from oyun.gorusme_katilimci x where x.gorusme_id = gid and x.taraf = 'muhatap';
  return jsonb_build_object('tamam', true, 'id', gid, 'bas', v_bas, 'davetli', n);
end $f$;

create or replace function public.parti_toplanti_bitir(p_id bigint) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.gorusme;
begin
  select * into g from oyun.gorusme where id = p_id and tur = 'parti' for update;
  if g.id is null or g.acan <> p.id then raise exception 'Toplantıyı yalnız toplayan genel başkan kapatır.'; end if;
  if g.durum <> 'kabul' or t >= g.bit then raise exception 'Bu toplantı zaten bitti ya da iptal edildi.'; end if;
  if t < g.bas then
    update oyun.gorusme set durum = 'iptal', iptal_eden = p.id, iptal_at = t where id = g.id;
    insert into oyun.bildirimler(user_id, zaman, metin)
    select x.user_id, t, format('İl Başkanları Toplantısı iptal edildi: %s tarihli "%s" toplantısı yapılmayacak.', oyun.gr_tr(g.bas), g.konu)
      from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.taraf = 'muhatap';
    return jsonb_build_object('tamam', true, 'iptal', true);
  end if;
  update oyun.gorusme set bit = t where id = g.id;
  perform oyun.gorusme_kapat(g.id, t);
  return jsonb_build_object('tamam', true, 'iptal', false);
end $f$;

create or replace function oyun.parti_toplanti_kapat(g oyun.gorusme, t timestamptz) returns void
language plpgsql security definer set search_path to '' as $f$
declare n int; gb_var boolean; r record;
begin
  select count(*) filter (where x.taraf = 'muhatap' and x.girdi is not null), coalesce(bool_or(x.girdi is not null) filter (where x.taraf = 'acan'), false)
    into n, gb_var from oyun.gorusme_katilimci x where x.gorusme_id = g.id;
  update oyun.gorusme set durum = 'bitti', katilimci_sayi = n,
    sonuc = case when gb_var and n > 0 then 'gerceklesti' when gb_var then 'muhatap_gelmedi' when n > 0 then 'acan_gelmedi' else 'kimse_gelmedi' end where id = g.id;
  if gb_var and n > 0 then
    for r in select x.user_id from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.mesaj > 0 loop
      begin perform oyun.kidem_ekle(r.user_id, 'gorusme'); exception when others then null; end;
    end loop;
  end if;
  perform oyun.bildir(g.acan, format('İl Başkanları Toplantısı bitti ("%s"): %s il başkanı katıldı. Konuşulanlar Parti › İl Başkanları Toplantısı ekranında okunabilir.', g.konu, n), t);
end $f$;

create or replace function oyun.parti_toplanti_tick(t timestamptz default null) returns int
language plpgsql security definer set search_path to '' as $f$
declare g oyun.gorusme; n int := 0;
begin
  t := coalesce(t, oyun.simdi());
  if not pg_try_advisory_xact_lock(hashtext('parti_toplanti_tick')) then return 0; end if;
  for g in select * from oyun.gorusme x where x.tur = 'parti' and x.durum = 'kabul' and x.bit > t
            and ((not x.hatirlatildi and x.bas <= t + interval '10 minutes') or (not x.acildi and x.bas <= t)) order by x.bas limit 50 loop
    begin
      if not exists (select 1 from oyun.partiler pa where pa.id = g.parti_id and pa.gb = g.acan and not pa.kapali) then
        update oyun.gorusme set durum = 'iptal', iptal_at = t, iptal_neden = 'Genel başkan değişti.' where id = g.id;
        insert into oyun.bildirimler(user_id, zaman, metin)
        select x.user_id, t, format('İl Başkanları Toplantısı iptal oldu: "%s" toplantısı, genel başkan değiştiği için yapılmayacak.', g.konu) from oyun.gorusme_katilimci x where x.gorusme_id = g.id;
      else
        update oyun.gorusme set hatirlatildi = true, acildi = (g.bas <= t) where id = g.id;
        insert into oyun.bildirimler(user_id, zaman, metin)
        select x.user_id, t, case when g.bas <= t then format('İl Başkanları Toplantısı başladı ("%s"). Parti › İl Başkanları Toplantısı ekranından "Katıl"a dokun.', g.konu)
                                  else format('İl Başkanları Toplantısı birazdan başlıyor: saat %s ("%s"). Parti › İl Başkanları Toplantısı ekranından katıl.', to_char(g.bas at time zone 'Europe/Istanbul', 'HH24.MI'), g.konu) end
          from oyun.gorusme_katilimci x where x.gorusme_id = g.id and x.girdi is null;
      end if;
      n := n + 1;
    exception when others then raise warning 'parti_toplanti_tick %: %', g.id, sqlerrm;
    end;
  end loop;
  return n;
end $f$;

do $y$
declare f regprocedure;
begin
  select oid::regprocedure into f from pg_proc where proname = 'gr_baslik' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, '/*PT_', array[$a$    when 'ziyaret' then oyun.gr_ziyaret_ad$a$], array[$b$    when 'parti' then 'İl Başkanları Toplantısı · ' || coalesce((select pa.kisa from oyun.partiler pa where pa.id = g.parti_id), '') /*PT_BASLIK*/
    when 'ziyaret' then oyun.gr_ziyaret_ad$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'gorusme_kapat' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, '/*PT_', array[$a$  if g.tur = 'ziyaret' then$a$], array[$b$  if g.tur = 'parti' then perform oyun.parti_toplanti_kapat(g, t); return; end if; /*PT_KAPAT*/
  if g.tur = 'ziyaret' then$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'gorusme_tick' and pronamespace = 'oyun'::regnamespace;
  perform oyun.yama_tek(f, '/*PT_', array[$a$x.tur <> 'kriz'$a$], array[$b$x.tur not in ('kriz', 'parti') /*PT_TICK*/$b$], array[2]);
  select oid::regprocedure into f from pg_proc where proname = 'gorusme_merkez' and pronamespace = 'public'::regnamespace;
  perform oyun.yama_tek(f, '/*PT_', array[$a$g.tur <> 'kriz'$a$], array[$b$g.tur not in ('kriz', 'parti') /*PT_MERKEZ*/$b$], array[2]);
  select oid::regprocedure into f from pg_proc where proname = 'gorusme_ozet' and pronamespace = 'public'::regnamespace;
  perform oyun.yama_tek(f, '/*PT_', array[$a$g.tur <> 'kriz'$a$, $a$g.tur not in ('ziyaret', 'kriz')$a$], array[$b$g.tur not in ('kriz', 'parti') /*PT_OZET*/$b$, $b$g.tur not in ('ziyaret', 'kriz', 'parti')$b$], array[1,1]);
  select oid::regprocedure into f from pg_proc where proname = 'gorusme_beyan' and pronamespace = 'public'::regnamespace;
  perform oyun.yama_tek(f, '/*PT_', array[$a$g.tur in ('ziyaret', 'kriz')$a$], array[$b$g.tur in ('ziyaret', 'kriz', 'parti') /*PT_BEYAN*/$b$], array[1]);
  select oid::regprocedure into f from pg_proc where proname = 'randevu_push_tick' and pronamespace = 'oyun'::regnamespace;
  if f is not null then
    perform oyun.yama_tek(f, '/*PT_', array[$a$case g.tur when 'kriz' then 'Kriz Masası toplantın'$a$, $a$then 'Kriz Masası ekranından katıl.'$a$],
      array[$b$case g.tur when 'parti' /*PT_PUSH*/ then 'İl Başkanları Toplantın' when 'kriz' then 'Kriz Masası toplantın'$b$, $b$then 'Kriz Masası ekranından katıl.' when g.tur = 'parti' then 'Parti › İl Başkanları Toplantısı ekranından katıl.'$b$], array[1,1]);
  end if;
end $y$;

-- ================================================================ 3) SATILMAYAN DAİRE / DÜKKÂNDAN KİRA
-- Biten projede 3 gün satılmayan bölüm kiraya verilmiş sayılır: ilin rayiç kirasının yarısı, günlük, vergisi düşülerek şirket kasasına.
-- Sınır (kazanç dengesi): şirket başına en çok 10 bölüm, bölüm başına en çok 30 gün. Satış fiyatı kirayı etkilemez; satış sürer.
create table if not exists oyun.eko_bolum_kira (
  id bigint generated always as identity primary key,
  sirket_id bigint not null references oyun.sirketler(id),
  gun date not null,
  adet int not null,
  brut numeric not null,
  net numeric not null,
  unique (sirket_id, gun)
);
alter table oyun.eko_bolum_kira enable row level security;
revoke all on oyun.eko_bolum_kira from public, anon, authenticated;
alter table oyun.eko_bolumler add column if not exists kira_gun int not null default 0;

create or replace function oyun.eko_bolum_kira_tick() returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare t timestamptz := oyun.simdi(); v_gun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; r record; o record; kid bigint; v numeric; n int := 0; top numeric := 0; ilk boolean;
begin
  if not pg_try_advisory_xact_lock(hashtext('eko_bolum_kira_tick')) then return jsonb_build_object('mesgul', true); end if;
  for r in
    select q.sirket_id, count(*)::int adet, round(sum(q.k)) brut, array_agg(q.id) idler from (
      select b.id, y.sirket_id, oyun.mulk_il_kira(y.il_id, b.tur) / 14.0 k,
             row_number() over (partition by y.sirket_id order by y.bitis, b.id) sira
        from oyun.eko_bolumler b join oyun.eko_yapilar y on y.id = b.yapi_id join oyun.sirketler s on s.id = y.sirket_id and s.aktif
       where b.sahibi is null and b.satildi is null and y.bitis <= t - interval '3 days' and b.kira_gun < 30) q
     where q.sira <= 10 and not exists (select 1 from oyun.eko_bolum_kira x where x.sirket_id = q.sirket_id and x.gun = v_gun)
     group by q.sirket_id order by q.sirket_id limit 500
  loop
    begin
      if r.brut <= 0 then continue; end if;
      ilk := not exists (select 1 from oyun.eko_bolum_kira x where x.sirket_id = r.sirket_id);
      insert into oyun.eko_bolum_kira(sirket_id, gun, adet, brut, net) values (r.sirket_id, v_gun, r.adet, r.brut, r.brut) on conflict do nothing returning id into kid;
      if not found then continue; end if;
      v := oyun.eko_vergi_tahsil(r.sirket_id, 'kar', r.brut, 'bolum_kira', kid);
      update oyun.eko_bolum_kira set net = r.brut - v where id = kid;
      update oyun.sirketler set kasa = kasa + r.brut - v where id = r.sirket_id;
      update oyun.eko_bolumler set kira_gun = kira_gun + 1 where id = any(r.idler);
      perform oyun.eko_kar_yaz(r.sirket_id, 'emlak', -kid, r.brut, v, r.brut - v, t);
      if ilk then
        for o in select distinct so.user_id from oyun.sirket_ortaklari so where so.sirket_id = r.sirket_id and so.pay > 0 loop
          perform oyun.bildir(o.user_id, format('%s: satılmayan %s daire/dükkân kiraya verildi. Satılana kadar (en çok 30 gün) her gün yaklaşık %s ₺ net kira şirket kasasına girer; satışları sürer.',
            (select s.ad from oyun.sirketler s where s.id = r.sirket_id), r.adet, oyun.tl(r.brut - v)), t);
        end loop;
      end if;
      n := n + 1; top := top + r.brut - v;
    exception when others then perform oyun.tick_hata_yaz('eko_bolum_kira', sqlerrm, 'sirket ' || r.sirket_id);
    end;
  end loop;
  return jsonb_build_object('sirket', n, 'net', top);
end $f$;
insert into oyun.sirket_kasa_kaynak(fn, loglar, arti) values ('oyun.eko_bolum_kira_tick', false, 'Satılmayan dairelerin kirası') on conflict (fn) do update set loglar = false, arti = excluded.arti;

-- ================================================================ 4) DAVA TEKRAR ENGELİ: YALNIZ AYNI KONU
-- Konu benzerliği: iki dava metninin ortak kelime oranı (kalıp hukuk kelimeleri sayılmaz). 0,5 ve üstü aynı konu.
create or replace function oyun.dava_konu_kelime(p text) returns text[]
language sql immutable set search_path to '' as $f$
  select coalesce(array_agg(distinct left(x, 5)), '{}') from regexp_split_to_table(lower(translate(left(coalesce(p, ''), 5000), 'İIÇĞÖŞÜ', 'iıçğöşü')), '[^a-zçğıöşü0-9]+') x
   where length(x) >= 4 and left(x, 5) not in ('olara','taraf','için','olan','veya','ancak','talep','ederi','saygı','sayın','dava','daval','davac','mahke','yükse','hakkı','şahıs','kişi','gerek','oyun','kanun','madde',
     'suç','ceza','imza','bunun','karşı','göre','daha','bana','beni','şekil','açık','açıkç','neden','parti','siyas','ayrıc','bütün','kendi','diğer','sonra','sürek','üzeri','edilm','edil','etmek','etmiş','edere',
     'yapıl','yapmı','bulun','olduğ','olmas','olmad','iddia','delil','konus')
$f$;
create or replace function oyun.dava_ayni_konu(a_tur text, a_metin text, b_tur text, b_metin text) returns boolean
language plpgsql immutable set search_path to '' as $f$
declare a text[] := oyun.dava_konu_kelime(a_metin); b text[] := oyun.dava_konu_kelime(b_metin); k int := least(cardinality(oyun.dava_konu_kelime(a_metin)), cardinality(oyun.dava_konu_kelime(b_metin)));
begin
  if k < 3 then return a_tur = b_tur; end if;   -- karşılaştırılamayacak kadar kısa metin: tür aynıysa aynı konu
  return (select count(*) from unnest(a) x where x = any(b))::numeric / k >= 0.5;
end $f$;

do $y$
declare f regprocedure := 'oyun.tg_dava_tekrar_engel()'::regprocedure;
begin
  perform oyun.yama_tek(f, '/*AYNI_KONU*/', array[
    $a$     and d.karar is distinct from 'dusme'$a$,
    $a$  return new;
end$a$], array[
    $b$     and (taz or oyun.dava_ayni_konu(d.tur, d.iddia, new.tur, new.iddia)) /*AYNI_KONU*/
     and d.karar is distinct from 'dusme'$b$,
    $b$  -- Farklı konuda yeni dava serbest; aynı kişiye dava yağdırmayı önlemek için 7 günde en çok 3
  if not taz and (select count(*) from oyun.adliye_davalar d
       where (case when new.davaci_parti is not null then d.davaci_parti = new.davaci_parti else d.davaci = new.davaci and d.davaci_parti is null end)
         and (case when new.davali is not null then d.davali = new.davali when new.davali_parti is not null then d.davali_parti = new.davali_parti
                   else d.davali_kurum_tur = new.davali_kurum_tur and d.davali_kurum_id = new.davali_kurum_id end)
         and d.tur <> 'tazminat' and d.acilis > t - interval '7 days') >= 3 then
    raise exception 'Aynı davalıya karşı 7 günde en çok 3 dava açabilirsin.';
  end if;
  return new;
end$b$], array[1,1]);
end $y$;

-- ================================================================ izinler, zamanlayıcı
do $k$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname in ('pt_json','parti_toplanti_kapat','parti_toplanti_tick','eko_bolum_kira_tick','dava_konu_kelime','dava_ayni_konu'))
               or (n.nspname = 'public' and p.proname in ('parti_toplanti_merkez','parti_toplanti_kur','parti_toplanti_bitir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated', r.imza); end if;
    execute format('grant execute on function %s to service_role', r.imza);
  end loop;
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma(ad, kaynak) values ('parti_toplanti_merkez', 'elle') on conflict (ad) do nothing;
  end if;
  insert into oyun.zamanlayici_adim(adim, sira, aktif, komut, ofset_dk, periyot_dk)
  select x.* from (values ('parti_toplanti', 140, true, 'select oyun.parti_toplanti_tick()', 0, 1), ('eko_bolum_kira', 151, true, 'select oyun.eko_bolum_kira_tick()', 17, 60)) x(adim, sira, aktif, komut, ofset_dk, periyot_dk)
   where not exists (select 1 from oyun.zamanlayici_adim z where z.adim = x.adim);
end $k$;
