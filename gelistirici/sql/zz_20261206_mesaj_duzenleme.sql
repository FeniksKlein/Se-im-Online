-- =====================================================================
--  06.12.2026 · 2026.12.06-1  MESAJ DÜZENLEME
--  İstek (Ercan): "Oyunculara mesaj silme mesaj düzenleme gelsin."
--  (Silme 04.12.2026'da geldi: zz_20261204_mesaj_silme.sql. Bu dosya düzenlemeyi ekler.)
--
--  Kurallar (binlerce oyuncu düşünülerek):
--    · Oyuncu yalnız KENDİ mesajını düzenler: sohbet kanalları (Türkiye, il, parti, gruplar, duyuru…) ve özel mesaj.
--    · Süre: gönderildikten sonra 15 dakika. Bir mesaj en çok 5 kez düzenlenir.
--      (Siyasi tartışmanın geçmişi sonradan yazılamasın; yazım hatası düzeltilebilsin.)
--    · Düzenlenemez: Genel Kurul (meclis) konuşması (tutanak), yönetim adına yazılan mesaj, silinmiş/gizlenmiş mesaj,
--      sabitlenmiş mesaj, şikâyet edilmiş mesaj.
--    · Yazma kuralları aynen geçerli: susturma, gözaltı, küfür/bölücü/bağlantı süzgeci, moderatör ifşa koruması,
--      kanalda yazma yetkisi (gruptan çıkan/partiden ayrılan eski mesajını düzenleyemez), engelleme.
--    · Dakikada en çok 6 düzenleme (sel koruması).
--    · Mesajın altında "düzenlendi" yazar. Eski hâli SİLİNMEZ: oyun.mesaj_duzenleme tablosunda kalır; moderatör
--      "Düzenleme geçmişi" ile görür (küfredip düzelten delil bırakmadan kaçamaz). Kayıt, mesajın kendisiyle aynı
--      saklama süresine tabidir (mesaj silinince geçmişi de gece temizliğinde gider).
--    · Ekranlar canlı yenilenir: metin değişince canli_sinyal tetiklenir; sohbet_oku/ozel_oku son 2 saatte düzenlenen
--      mesajları 'duzenlenen' listesinde döner, ekran yerinde günceller.
--  Yük: yeni sütunlar varsayılansız (null; tablo yeniden yazılmaz); kısmi dizinler yalnız düzenlenmiş satırları tutar.
-- =====================================================================

alter table oyun.mesajlar add column if not exists duzenlendi timestamptz;
alter table oyun.mesajlar add column if not exists duzenleme_sayi smallint not null default 0;
alter table oyun.ozel add column if not exists duzenlendi timestamptz;
alter table oyun.ozel add column if not exists duzenleme_sayi smallint not null default 0;

create index if not exists mesajlar_kanal_duzenlendi_idx on oyun.mesajlar (kanal, duzenlendi) where duzenlendi is not null;
create index if not exists ozel_duzenlendi_idx on oyun.ozel (duzenlendi) where duzenlendi is not null;

create table if not exists oyun.mesaj_duzenleme (
  id bigint generated always as identity primary key,
  tur text not null check (tur in ('kanal', 'ozel')),
  mesaj_id bigint not null,
  user_id uuid not null,
  eski_metin text not null,
  yeni_metin text not null,
  zaman timestamptz not null default now()
);
create index if not exists mesaj_duzenleme_mesaj_idx on oyun.mesaj_duzenleme (tur, mesaj_id, id);
create index if not exists mesaj_duzenleme_kisi_idx on oyun.mesaj_duzenleme (user_id, zaman);
alter table oyun.mesaj_duzenleme enable row level security;
revoke all on oyun.mesaj_duzenleme from anon, authenticated;

-- Ayarlar tek yerde
create or replace function oyun.mesaj_duzenleme_ayar()
 returns jsonb language sql immutable set search_path to ''
as $function$ select jsonb_build_object('dk', 15, 'en_cok', 5, 'dakikada', 6) $function$;

-- Susturma kontrolü (yazabilir_mi'deki "3 saniye" ve "dakikada 12 mesaj" sayaçları düzenlemeye uygulanmaz;
-- yeni mesaj göndermedikleri için düzenlemenin kendi sel sınırı var: dakikada 6).
create or replace function oyun.duzenleyebilir_mi(p oyun.profiller, t timestamptz)
 returns void language plpgsql set search_path to 'oyun', 'public', 'extensions', 'pg_temp'
as $function$
begin
  if p.susturma_bitis is not null and p.susturma_bitis > t then
    raise exception 'Hesabın % tarihine kadar mesaj gönderemez (kural ihlali).', to_char(p.susturma_bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
  end if;
  if p.adliye_susturma_bitis is not null and p.adliye_susturma_bitis > t then
    raise exception 'Mahkeme kararıyla % tarihine kadar sohbetten susturuldunuz.', to_char(p.adliye_susturma_bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
  end if;
end $function$;

-- Düzenlemede de yazma süzgeçleri: gözaltı ve moderatör ifşa koruması yalnız INSERT'te çalışıyordu.
drop trigger if exists gozalti_yazi_engel_duzen on oyun.mesajlar;
create trigger gozalti_yazi_engel_duzen before update of metin on oyun.mesajlar
  for each row when (old.metin is distinct from new.metin) execute function oyun.gozalti_yazi_engel_trg('user_id');
drop trigger if exists gozalti_yazi_engel_duzen on oyun.ozel;
create trigger gozalti_yazi_engel_duzen before update of metin on oyun.ozel
  for each row when (old.metin is distinct from new.metin) execute function oyun.gozalti_yazi_engel_trg('gonderen');
drop trigger if exists mod_ifsa_duzen on oyun.mesajlar;
create trigger mod_ifsa_duzen before update of metin on oyun.mesajlar
  for each row when (old.metin is distinct from new.metin) execute function oyun.tg_mod_ifsa();
drop trigger if exists mod_ifsa_duzen on oyun.ozel;
create trigger mod_ifsa_duzen before update of metin on oyun.ozel
  for each row when (old.metin is distinct from new.metin) execute function oyun.tg_mod_ifsa();
-- Canlı yenileme
drop trigger if exists canli_sinyal_mesaj_duzen on oyun.mesajlar;
create trigger canli_sinyal_mesaj_duzen after update of metin on oyun.mesajlar
  for each row when (old.metin is distinct from new.metin) execute function oyun.canli_sinyal_tetik('sohbet');
drop trigger if exists canli_sinyal_ozel_duzen on oyun.ozel;
create trigger canli_sinyal_ozel_duzen after update of metin on oyun.ozel
  for each row when (old.metin is distinct from new.metin) execute function oyun.canli_sinyal_tetik('ozel');

-- ---------------------------------------------------------------------
-- Kanal mesajını düzenle
-- ---------------------------------------------------------------------
create or replace function public.sohbet_mesaj_duzenle(p_kanal text, p_mesaj bigint, p_metin text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); m oyun.mesajlar; k text; yeni text;
  a jsonb := oyun.mesaj_duzenleme_ayar();
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  k := oyun.kanal_coz(p, p_kanal);
  if k is null then raise exception '%', oyun.kanal_hata(p_kanal); end if;
  select * into m from oyun.mesajlar where id = p_mesaj for update;
  if m.id is null or m.user_id is distinct from p.id or m.kanal <> k then raise exception 'Yalnız kendi mesajını düzenleyebilirsin.'; end if;
  if m.gorevli then raise exception 'Yönetim adına yazılan mesajlar düzenlenemez.'; end if;
  if m.kanal = 'meclis' then raise exception 'Genel Kurul konuşmaları tutanağa geçer; düzenlenemez.'; end if;
  if m.gizli then raise exception 'Bu mesaj silinmiş; düzenlenemez.'; end if;
  if not oyun.kanal_yazabilir(p, p_kanal) then raise exception '%', oyun.kanal_yaz_hata(p_kanal); end if;
  if m.zaman <= t - make_interval(mins => (a->>'dk')::int) then
    raise exception 'Mesajlar gönderildikten sonra % dakika içinde düzenlenebilir.', a->>'dk';
  end if;
  if m.duzenleme_sayi >= (a->>'en_cok')::int then raise exception 'Bir mesaj en çok % kez düzenlenebilir.', a->>'en_cok'; end if;
  if exists (select 1 from oyun.sikayetler s where s.tur = 'mesaj' and s.kayit_id = m.id) then
    raise exception 'Bu mesaj şikâyet edildiği için düzenlenemez.';
  end if;
  if exists (select 1 from oyun.sohbet_sabit sb where sb.mesaj_id = m.id) then
    raise exception 'Sabitlenmiş mesaj düzenlenemez; önce sabitleme kaldırılmalı.';
  end if;
  perform oyun.duzenleyebilir_mi(p, t);
  if (select count(*) from oyun.mesaj_duzenleme d where d.user_id = p.id and d.zaman > t - interval '1 minute') >= (a->>'dakikada')::int then
    raise exception 'Çok sık düzenleme yapıyorsun, biraz bekle.';
  end if;
  yeni := oyun.metin_temizle(p_metin, 1500);
  if yeni = m.metin then return jsonb_build_object('tamam', true, 'degismedi', true, 'id', m.id, 'metin', m.metin, 'duzenlendi', m.duzenlendi); end if;
  insert into oyun.mesaj_duzenleme(tur, mesaj_id, user_id, eski_metin, yeni_metin, zaman) values ('kanal', m.id, p.id, m.metin, yeni, t);
  update oyun.mesajlar set metin = yeni, duzenlendi = t, duzenleme_sayi = duzenleme_sayi + 1 where id = m.id
    returning * into m;
  return jsonb_build_object('tamam', true, 'id', m.id, 'metin', m.metin, 'duzenlendi', m.duzenlendi, 'gizli', m.gizli);
end $function$;

-- ---------------------------------------------------------------------
-- Özel mesajı düzenle (yalnız gönderen; karşı tarafta da değişir)
-- ---------------------------------------------------------------------
create or replace function public.ozel_mesaj_duzenle(p_mesaj bigint, p_metin text)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); o oyun.ozel; yeni text;
  a jsonb := oyun.mesaj_duzenleme_ayar();
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  select * into o from oyun.ozel where id = p_mesaj and gonderen = p.id for update;
  if o.id is null then raise exception 'Yalnız kendi gönderdiğin mesajı düzenleyebilirsin.'; end if;
  if o.gizli or o.gonderen_sildi then raise exception 'Bu mesaj silinmiş; düzenlenemez.'; end if;
  if oyun.engelli(o.alici, p.id) or oyun.engelli(p.id, o.alici) then raise exception 'Bu oyuncuyla mesajlaşamazsın (engelleme var).'; end if;
  if o.zaman <= t - make_interval(mins => (a->>'dk')::int) then
    raise exception 'Mesajlar gönderildikten sonra % dakika içinde düzenlenebilir.', a->>'dk';
  end if;
  if o.duzenleme_sayi >= (a->>'en_cok')::int then raise exception 'Bir mesaj en çok % kez düzenlenebilir.', a->>'en_cok'; end if;
  if exists (select 1 from oyun.sikayetler s where s.tur = 'ozel' and s.kayit_id = o.id) then
    raise exception 'Bu mesaj şikâyet edildiği için düzenlenemez.';
  end if;
  perform oyun.duzenleyebilir_mi(p, t);
  if (select count(*) from oyun.mesaj_duzenleme d where d.user_id = p.id and d.zaman > t - interval '1 minute') >= (a->>'dakikada')::int then
    raise exception 'Çok sık düzenleme yapıyorsun, biraz bekle.';
  end if;
  yeni := oyun.metin_temizle(p_metin, 3000);
  if yeni = o.metin then return jsonb_build_object('tamam', true, 'degismedi', true, 'id', o.id, 'metin', o.metin, 'duzenlendi', o.duzenlendi); end if;
  insert into oyun.mesaj_duzenleme(tur, mesaj_id, user_id, eski_metin, yeni_metin, zaman) values ('ozel', o.id, p.id, o.metin, yeni, t);
  update oyun.ozel set metin = yeni, duzenlendi = t, duzenleme_sayi = duzenleme_sayi + 1 where id = o.id
    returning * into o;
  return jsonb_build_object('tamam', true, 'id', o.id, 'metin', o.metin, 'duzenlendi', o.duzenlendi, 'gizli', o.gizli);
end $function$;

-- ---------------------------------------------------------------------
-- Moderatör: düzenleme geçmişi (asıl metin dahil). Kanal: şikâyet yetkisi;
-- özel mesaj: yalnız şikâyet edilmişse ya da "tüm sohbetleri görme" yetkisi varsa.
-- ---------------------------------------------------------------------
create or replace function public.mesaj_duzenleme_gecmisi(p_tur text, p_mesaj bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); sahip uuid;
begin
  if p_tur = 'kanal' then
    select user_id into sahip from oyun.mesajlar where id = p_mesaj;
  elsif p_tur = 'ozel' then
    select gonderen into sahip from oyun.ozel where id = p_mesaj;
    if not oyun.yetkili(p.id, 'sohbet_tum') and not exists (select 1 from oyun.sikayetler s where s.tur = 'ozel' and s.kayit_id = p_mesaj) then
      raise exception 'Özel mesajın düzenleme geçmişi yalnız şikâyet edilmişse görülebilir.';
    end if;
  else
    raise exception 'Geçersiz tür.';
  end if;
  perform oyun.mod_log(p, 'duzenleme_gecmis', p_tur || ':' || p_mesaj, coalesce(oyun.kad(sahip), ''));
  return jsonb_build_object('kad', oyun.kad(sahip), 'kayitlar', coalesce((select jsonb_agg(jsonb_build_object('eski', d.eski_metin, 'yeni', d.yeni_metin, 'zaman', d.zaman) order by d.id)
    from oyun.mesaj_duzenleme d where d.tur = p_tur and d.mesaj_id = p_mesaj), '[]'::jsonb));
end $function$;

-- ---------------------------------------------------------------------
-- sohbet_oku: mesajda 'duzenlendi'; son 2 saatte düzenlenenler 'duzenlenen'; bayrak 'mesaj_duzenleme'
-- ---------------------------------------------------------------------
create or replace function public.sohbet_oku(p_kanal text, p_once bigint default null::bigint, p_sonra bigint default null::bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
/* gorunen_ad */ /* mesaj_silme */ /* mesaj_duzenleme */
declare p oyun.profiller := oyun.profilim(); k text; liste jsonb; son bigint; v_t timestamptz := oyun.simdi(); v_eng uuid[]; v_gizlenen jsonb; v_duzen jsonb;
begin
  k := oyun.kanal_coz(p, p_kanal);
  if k is null then raise exception '%', oyun.kanal_hata(p_kanal); end if;
  v_eng := array(select g.engellenen from oyun.engellemeler g where g.engelleyen = p.id);
  if p_sonra is null then
    select coalesce(jsonb_agg(jsonb_build_object('id', x.id,
              'kad', case when x.gorevli then oyun.mod_imza(pr) else coalesce(pr.kad, '(silinmiş)') end,
              'ad', case when x.gorevli then null else nullif(btrim(pr.ad_soyad), '') end, 'metin', x.metin, 'zaman', x.zaman,
              'parti', case when x.gorevli then null else oyun.parti_json(pr.parti_id) end,
              'unvan', case when x.gorevli then 'Oyun Yönetimi' else oyun.unvan(x.user_id) end,
              'benim', x.user_id = p.id, 'gorevli', x.gorevli,
              'silebilir', x.gorevli and (x.user_id = p.id or coalesce(p.yonetici, false)),
              'yeni', coalesce(not x.gorevli and pr.olusturma > v_t - interval '7 days', false),
              'duzenlendi', x.duzenlendi,
              'yanit', case when x.yanit_id is not null then oyun.mesaj_alinti(p, x.yanit_id) end) order by x.id), '[]'::jsonb)
      into liste
    from (
      select * from oyun.mesajlar m
      where m.kanal = k and not m.gizli and m.zaman <= v_t and (m.gorevli or coalesce(m.user_id <> all (v_eng), true))
        and (p_once is null or m.id < p_once)
      order by m.id desc
      limit 40
    ) x left join oyun.profiller pr on pr.id = x.user_id;
  else
    select coalesce(jsonb_agg(jsonb_build_object('id', x.id,
              'kad', case when x.gorevli then oyun.mod_imza(pr) else coalesce(pr.kad, '(silinmiş)') end,
              'ad', case when x.gorevli then null else nullif(btrim(pr.ad_soyad), '') end, 'metin', x.metin, 'zaman', x.zaman,
              'parti', case when x.gorevli then null else oyun.parti_json(pr.parti_id) end,
              'unvan', case when x.gorevli then 'Oyun Yönetimi' else oyun.unvan(x.user_id) end,
              'benim', x.user_id = p.id, 'gorevli', x.gorevli,
              'silebilir', x.gorevli and (x.user_id = p.id or coalesce(p.yonetici, false)),
              'yeni', coalesce(not x.gorevli and pr.olusturma > v_t - interval '7 days', false),
              'duzenlendi', x.duzenlendi,
              'yanit', case when x.yanit_id is not null then oyun.mesaj_alinti(p, x.yanit_id) end) order by x.id), '[]'::jsonb)
      into liste
    from (
      select * from oyun.mesajlar m
      where m.kanal = k and not m.gizli and m.zaman <= v_t and (m.gorevli or coalesce(m.user_id <> all (v_eng), true))
        and m.id > p_sonra and (p_once is null or m.id < p_once)
      order by m.id
      limit 100
    ) x left join oyun.profiller pr on pr.id = x.user_id;
  end if;
  if p_once is null then
    select max(id) into son from oyun.mesajlar where kanal = k and not gizli and zaman <= v_t;
    if son is not null then
      insert into oyun.kanal_okuma(user_id, kanal, son_id) values (p.id, k, son)
      on conflict (user_id, kanal) do update set son_id = greatest(oyun.kanal_okuma.son_id, excluded.son_id)
        where oyun.kanal_okuma.son_id is distinct from greatest(oyun.kanal_okuma.son_id, excluded.son_id);
    end if;
  end if;
  select coalesce(jsonb_agg(g.id), '[]'::jsonb) into v_gizlenen
    from (select m.id from oyun.mesajlar m where m.kanal = k and m.gizli order by m.id desc limit 30) g;
  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'metin', d.metin, 'duzenlendi', d.duzenlendi)), '[]'::jsonb) into v_duzen
    from (select m.id, m.metin, m.duzenlendi from oyun.mesajlar m
           where m.kanal = k and m.duzenlendi > v_t - interval '2 hours' and not m.gizli
           order by m.duzenlendi desc limit 30) d;
  return jsonb_build_object('kanal', p_kanal, 'mesajlar', liste, 'yazabilir', oyun.kanal_yazabilir(p, p_kanal),
    'baslik', oyun.kanal_baslik(p, p_kanal), 'sinyal', 'sohbet:' || k,
    'gorevli_yazabilir', k = 'yardim' and oyun.yardim_gorevli_mi(p), 'resmi_yazabilir', oyun.sohbet_resmi_yazabilir(p, k), 'kanal_kod', k,
    'sabitler', case when p_once is null and oyun.sohbet_sabit_kanal(k) then oyun.sohbet_sabit_liste(k) end,
    'sabitleyebilir', p_once is null and oyun.sohbet_sabit_kanal(k) and oyun.sohbet_sabit_yetki(p, k),
    'gizlenen', v_gizlenen, 'mesaj_silme', true,
    'duzenlenen', v_duzen,
    'mesaj_duzenleme', case when k = 'meclis' then null else oyun.mesaj_duzenleme_ayar() || jsonb_build_object('gecmis', oyun.yetkili(p.id, 'sikayet')) end);
end $function$;

-- ---------------------------------------------------------------------
-- ozel_oku: mesajda 'duzenlendi'; son 2 saatte düzenlenenler; bayrak
-- ---------------------------------------------------------------------
create or replace function public.ozel_oku(p_kad text, p_sonra bigint default null::bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
/* gorunen_ad */ /* mesaj_silme */ /* mesaj_duzenleme */
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; liste jsonb; gz jsonb; dz jsonb;
begin
  h := oyun.profil_bul(p_kad);
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'metin', x.metin, 'zaman', x.zaman, 'benim', x.gonderen = p.id,
           'herkesten', x.gonderen = p.id and x.zaman > oyun.simdi() - interval '1 hour'
                        and not exists (select 1 from oyun.sikayetler s where s.tur = 'ozel' and s.kayit_id = x.id),
           'duzenlendi', x.duzenlendi,
           'yanit', case when x.yanit_id is not null then oyun.ozel_alinti(p, x.yanit_id) end) order by x.id), '[]'::jsonb) into liste
  from (select * from oyun.ozel o
        where ((o.gonderen = p.id and o.alici = h.id and not o.gonderen_sildi)
            or (o.gonderen = h.id and o.alici = p.id and not o.alici_sildi)) and not o.gizli
          and (p_sonra is null or o.id > p_sonra)
        order by o.id desc limit 60) x;
  select coalesce(jsonb_agg(g.id), '[]'::jsonb) into gz
  from (select o.id from oyun.ozel o
        where ((o.gonderen = p.id and o.alici = h.id) or (o.gonderen = h.id and o.alici = p.id))
          and (o.gizli or (o.gonderen = p.id and o.gonderen_sildi) or (o.alici = p.id and o.alici_sildi))
        order by o.id desc limit 30) g;
  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'metin', d.metin, 'duzenlendi', d.duzenlendi)), '[]'::jsonb) into dz
  from (select o.id, o.metin, o.duzenlendi from oyun.ozel o
        where ((o.gonderen = p.id and o.alici = h.id) or (o.gonderen = h.id and o.alici = p.id))
          and o.duzenlendi > oyun.simdi() - interval '2 hours' and not o.gizli
        order by o.duzenlendi desc limit 30) d;
  update oyun.ozel set okundu = true where alici = p.id and gonderen = h.id and not okundu;
  return jsonb_build_object('kad', h.kad, 'ad', nullif(btrim(h.ad_soyad), ''), 'parti', oyun.parti_json(h.parti_id), 'unvan', oyun.unvan(h.id), 'mesajlar', liste,
                            'engelledim', oyun.engelli(p.id, h.id),
                            'aktif', oyun.aktif_yazi(h.son_gorulme),
                            'gizlenen', gz, 'silinebilir', true,
                            'duzenlenen', dz, 'mesaj_duzenleme', oyun.mesaj_duzenleme_ayar() || jsonb_build_object('gecmis', oyun.yetkili(p.id, 'sikayet')),
                            'okundu_son', (select max(o.id) from oyun.ozel o where o.gonderen = p.id and o.alici = h.id and o.okundu));
end $function$;

-- ---------------------------------------------------------------------
-- Gece saklama temizliği: mesajı silinmiş düzenleme kayıtları da gider (yerinde yama)
-- ---------------------------------------------------------------------
do $$
declare d text := pg_get_functiondef('oyun.mesaj_saklama_temizle(integer,integer)'::regprocedure);
begin
  if position('/* MESAJ_DUZENLEME */' in d) = 0 then
    d := replace(d, E'  return format(''saklama %s gün',
      E'  /* MESAJ_DUZENLEME */ delete from oyun.mesaj_duzenleme dz where dz.zaman < sinir\n' ||
      E'    and not exists (select 1 from oyun.mesajlar mm where dz.tur = ''kanal'' and mm.id = dz.mesaj_id)\n' ||
      E'    and not exists (select 1 from oyun.ozel oo where dz.tur = ''ozel'' and oo.id = dz.mesaj_id);\n' ||
      E'  return format(''saklama %s gün');
    if position('/* MESAJ_DUZENLEME */' in d) = 0 then raise exception 'mesaj_saklama_temizle yaması uygulanamadı'; end if;
    execute d;
  end if;
end $$;

revoke all on function public.sohbet_mesaj_duzenle(text, bigint, text) from public, anon;
revoke all on function public.ozel_mesaj_duzenle(bigint, text) from public, anon;
revoke all on function public.mesaj_duzenleme_gecmisi(text, bigint) from public, anon;
grant execute on function public.sohbet_mesaj_duzenle(text, bigint, text) to authenticated;
grant execute on function public.ozel_mesaj_duzenle(bigint, text) to authenticated;
grant execute on function public.mesaj_duzenleme_gecmisi(text, bigint) to authenticated;
