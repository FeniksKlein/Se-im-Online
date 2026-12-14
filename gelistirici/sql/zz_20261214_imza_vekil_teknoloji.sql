-- 14.12.2026 · Ercan: olağanüstü kurultay imza kuralları, vekil parti geçişinde GB onayı,
-- teknoloji fabrikalarının mal satışı. (Kuyumcu/döviz bölümü: operasyonlar/20261214_kuyumcu_doviz_carsi_ONAY_BEKLIYOR.sql)
-- Oyuncu verisi silinmez; yalnız fonksiyonlar, yeni tablo/sütun ve izin listesi genişletmesi.

-------------------------------------------------------------------------------
-- 1) OLAĞANÜSTÜ KURULTAY İMZASI
--    Kampanya açmak: en az 7 gündür o partinin üyesi (değişmedi).
--    İmza vermek  : en az 3 gündür o partinin üyesi (eskiden hesap yaşı 3 gündü).
--    Eşik paydası : imza verebilecek, son 3 günde oyuna girmiş üyeler (%40).
-------------------------------------------------------------------------------
create or replace function oyun.pkd_aktif_uye(p_parti bigint, p_t timestamptz)
returns integer language sql stable set search_path = '' as $$
  /* IMZA_PAYDA_20261214: yalnız imza atabilecek üyeler — en az 3 gündür partide, son 3 günde aktif,
     açık kampanya varsa kampanyadan önce partiye girmiş */
  select count(*)::int from oyun.profiller p
   where p.parti_id = p_parti and not coalesce(p.yasakli, false)
     and p.son_gorulme >= p_t - interval '3 days'
     and coalesce(p.parti_at, p.olusturma) <= p_t - interval '3 days'
     and coalesce(p.parti_at, p.olusturma) <= coalesce((select c.bas from oyun.sos_parti_imza c
           where c.parti_id = p_parti and c.durum = 'acik' and c.bit > p_t order by c.id desc limit 1), p_t)
$$;

create or replace function public.sos_parti_imza_durum(p_parti bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); c oyun.sos_parti_imza; n int; k jsonb; pr oyun.profiller;
begin
 if u is null then raise exception 'Oturum gerekli.'; end if;
 update oyun.sos_parti_imza set durum = 'sure_doldu' where parti_id = p_parti and durum = 'acik' and bit <= t;
 select * into c from oyun.sos_parti_imza where parti_id = p_parti order by id desc limit 1;
 select * into pr from oyun.profiller where id = u;
 n := oyun.pkd_aktif_uye(p_parti, t);
 k := oyun.pkd_imza_kilit(p_parti, t, c.id is null or c.durum <> 'acik');
 return jsonb_build_object('parti_id', p_parti, 'uye_sayisi', n, 'aktif_uye', n, 'esik', oyun.pkd_kurultay_esik(p_parti, t),
  'uyeyim', pr.parti_id = p_parti,
  'uyelik_bas', case when pr.parti_id = p_parti then coalesce(pr.parti_at, pr.olusturma) end,
  'imza_hakkim', pr.parti_id = p_parti and coalesce(pr.parti_at, pr.olusturma) <= t - interval '3 days' and k is null,
  'acma_hakkim', pr.parti_id = p_parti and coalesce(pr.parti_at, pr.olusturma) <= t - interval '7 days' and k is null,
  'imza_gun', 3, 'acma_gun', 7,
  'kilit', k,
  'kural', 'Olağanüstü kurultay için partiye kayıtlı ve son 3 günde aktif olmuş üyelerin %40''ının imzası gerekir. İmza kampanyasını en az 7 gündür partide olan üye başlatır; imza vermek için en az 3 gündür partide olmak gerekir. Kampanya 72 saat açık kalır. Genel seçim ve ara seçim günlerinden 2 gün sonrasına kadar kampanya açılamaz. Seçim yoksa kurultaydan sonraki 10 gün, yeni partilerde ilk 14 gün ve olağan kurultaydan önceki 7 gün imza alınmaz; başarısız kampanyadan sonra 14 gün yeni kampanya açılamaz.',
  'kampanya', case when c.id is null then null else jsonb_build_object('id', c.id, 'bas', c.bas, 'bit', c.bit, 'durum', c.durum, 'secim_id', c.secim_id,
   'imza', oyun.pkd_gecerli_imza(c.id, p_parti),
   'imzaladim', exists(select 1 from oyun.sos_parti_imzaci where kampanya_id = c.id and user_id = u)) end);
end $$;

create or replace function public.sos_parti_imzala(p_parti bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); p oyun.partiler; c oyun.sos_parti_imza; n int; o jsonb; k jsonb; uyelik timestamptz;
begin
 if u is null then raise exception 'Oturum gerekli.'; end if;
 select * into p from oyun.partiler where id = p_parti and not kapali for update;
 if p.id is null or not exists(select 1 from oyun.profiller where id = u and parti_id = p.id) then raise exception 'Yalnızca bu partinin üyeleri imzalayabilir.'; end if;
 select coalesce(parti_at, olusturma) into uyelik from oyun.profiller where id = u;
 -- IMZA_UYELIK_3GUN_20261214
 if uyelik > t - interval '3 days' then
   raise exception 'Olağanüstü kurultay imzası vermek için en az 3 gündür bu partinin üyesi olmalısın. İmza hakkın % tarihinde başlar.',
     oyun.tr_tarih_saat(uyelik + interval '3 days');
 end if;
 if exists(select 1 from oyun.secimler where tur = 'kurultay' and ara and hedef_parti_id = p.id and durum <> 'tamam' and goreve_bas > t) then raise exception 'Parti için zaten olağanüstü kurultay var.'; end if;
 update oyun.sos_parti_imza set durum = 'sure_doldu' where parti_id = p.id and durum = 'acik' and bit <= t;
 select * into c from oyun.sos_parti_imza where parti_id = p.id and durum = 'acik' for update;
 k := oyun.pkd_imza_kilit(p.id, t, c.id is null);
 if k is not null then raise exception '% (% tarihine kadar)', k->>'neden', to_char((k->>'bit')::timestamptz at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
 if c.id is null then
   if uyelik > t - interval '7 days' then
     raise exception 'Olağanüstü kurultay imza kampanyasını en az 7 gündür partide olan bir üye başlatabilir. Senin hakkın % tarihinde başlar.',
       oyun.tr_tarih_saat(uyelik + interval '7 days');
   end if;
   insert into oyun.sos_parti_imza(parti_id, acan, bas, bit) values(p.id, u, t, t + interval '72 hours') returning * into c;
 end if;
 if uyelik > c.bas and c.acan <> u then raise exception 'İmza kampanyası açıldıktan sonra katılan üyeler bu kampanyada imza atamaz.'; end if;
 insert into oyun.sos_parti_imzaci(kampanya_id, user_id) values(c.id, u) on conflict do nothing;
 if not found then raise exception 'Bu kampanyayı zaten imzaladın.'; end if;
 n := oyun.pkd_gecerli_imza(c.id, p.id);
 if n >= oyun.pkd_kurultay_esik(p.id, t)
    and not exists(select 1 from oyun_yonetim.parti_kurultay_kilit kk where kk.parti_id = p.id) then
   o := oyun.ara_secim_olustur('gb', p.id, null::smallint, t);
   update oyun.secimler set ara_neden = 'uye_imza_kampanyasi' where id = (o->>'secim_id')::bigint and ara and ara_neden = 'genel_baskan_istifa';
   update oyun.sos_parti_imza set durum = 'basarili', secim_id = (o->>'secim_id')::bigint where id = c.id;
   perform oyun.olay('parti', format('%s üyelerinin imzasıyla (son 3 günde aktif üyelerin %%40''ı) olağanüstü kurultay kararı alındı.', p.ad), null, p.id, t);
   if p.gb is not null then perform oyun.bildir(p.gb, format('%s aktif üyelerinin %%40''ı imza verdi, olağanüstü kurultay toplanıyor.', p.ad), t); end if;
 end if;
 return public.sos_parti_imza_durum(p.id);
end $$;

-------------------------------------------------------------------------------
-- 2) MİLLETVEKİLİ PARTİ GEÇİŞİ: GENEL BAŞKAN ONAYI YENİDEN AÇIK
--    13.12'de onay ekranı telefonlara ulaşana kadar kapatılmıştı (mv_parti_onay_acik() = false).
--    Artık onay, hedef partinin Genel Başkanının uygulamasında onay ekranı varsa (2026.12.13-3 ve
--    sonrası: 1.0.26 mağaza sürümü, 1.0.25 + canlı paket ya da web) kendiliğinden devrededir.
--    Ekranı olmayan eski uygulamadaki GB'ye başvuru açılmaz; vekil doğrudan katılır (eski davranış).
-------------------------------------------------------------------------------
create or replace function oyun.mv_parti_onay_acik(p_gb uuid)
returns boolean language sql stable set search_path = '' as $$
  select coalesce((select oyun.surum_sayi(s.surum) >= oyun.surum_sayi('2026.12.13-3')
                     from oyun.istemci_surum s where s.user_id = p_gb), false)
$$;
-- Eski parametresiz anahtar (başka yerden çağrılırsa) artık "açık" der; asıl karar GB'ye göre verilir.
create or replace function oyun.mv_parti_onay_acik()
returns boolean language sql stable set search_path = '' as $$ select true $$;

create or replace function public.partiye_katil(p_parti bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; b oyun.mv_parti_basvuru; r timestamptz; mv boolean;
begin
  select * into pa from oyun.partiler where id = p_parti and not kapali;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  if p.parti_id = p_parti then raise exception 'Zaten bu partinin üyesisin.'; end if;
  mv := oyun.mv_gorevde(p.id) and pa.gb is not null and pa.gb <> p.id;
  if mv then
    if exists (select 1 from oyun.pdk_yasak y where y.user_id = p.id and y.parti_id = p_parti and y.bit > now()) then
      raise exception 'Bu partiden disiplin kararıyla ihraç edildin; şimdilik yeniden üye olamazsın.';
    end if;
  end if;
  -- MV_ONAY_GB_SURUM_20261214
  if mv and oyun.mv_parti_onay_acik(pa.gb) then
    select max(karar_at) into r from oyun.mv_parti_basvuru where user_id = p.id and parti_id = p_parti and durum = 'ret';
    if r is not null and r > t - interval '24 hours' then
      raise exception '% Genel Başkanı başvurunu reddetti. Aynı partiye % tarihinden sonra yeniden başvurabilirsin.', pa.kisa, oyun.tr_tarih_saat(r + interval '24 hours');
    end if;
    select * into b from oyun.mv_parti_basvuru where user_id = p.id and durum = 'bekliyor';
    if b.id is not null and b.parti_id = p_parti then
      return public.durum() || jsonb_build_object('parti_basvuru', jsonb_build_object('id', b.id, 'parti', pa.kisa, 'son', b.son, 'yeni', false));
    end if;
    if b.id is not null then
      update oyun.mv_parti_basvuru set durum = 'iptal', karar_at = t, neden = 'başka partiye başvurdu' where id = b.id;
    end if;
    insert into oyun.mv_parti_basvuru(user_id, parti_id, eski_parti, zaman, son)
    values (p.id, p_parti, p.parti_id, t, t + interval '48 hours') returning * into b;
    perform oyun.bildir(pa.gb, format('🏛️ Milletvekili %s partinize katılmak için başvurdu (%s). Karar senin: kabul edebilir ya da sebep göstermeden reddedebilirsin. %s tarihine kadar karar vermezsen başvuru kabul edilmiş sayılır. Başvurular: Parti › %s sayfası.',
      oyun.kad(p.id), coalesce((select 'şu an ' || kisa || ' üyesi' from oyun.partiler where id = p.parti_id), 'şu an bağımsız'), oyun.tr_tarih_saat(b.son), pa.kisa), t);
    perform oyun.bildir(p.id, format('Milletvekilisin: %s partisine geçişin partinin Genel Başkanının kabulüne bağlı. Başvurun iletildi. Kabul edilene kadar şu anki partinde kalırsın. %s tarihine kadar karar verilmezse başvurun kabul edilmiş sayılır. Genel Başkan reddederse geçiş olmaz.',
      pa.kisa, oyun.tr_tarih_saat(b.son)), t);
    return public.durum() || jsonb_build_object('parti_basvuru', jsonb_build_object('id', b.id, 'parti', pa.kisa, 'son', b.son, 'yeni', true));
  end if;
  perform oyun._ayril(p.id, t);
  update oyun.profiller set parti_id = p_parti, parti_at = t where id = p.id;
  update oyun.mv_parti_basvuru set durum = 'iptal', karar_at = t, neden = 'başka partiye katıldı' where user_id = p.id and durum = 'bekliyor';
  if mv then
    perform oyun.bildir(pa.gb, format('🏛️ Milletvekili %s partinize katıldı.', oyun.kad(p.id)), t);
  end if;
  return public.durum();
end $$;

revoke all on function oyun.mv_parti_onay_acik(uuid) from public, anon, authenticated;

-------------------------------------------------------------------------------
-- 3) TEKNOLOJİ FABRİKALARININ MAL SATIŞI
--    Sorun (Destek #2278, #2092, #2076): teknoloji fabrikası ürettiği malı kime satacağını bulamıyor;
--    Elektronik Mağazaları (stoklu işletme) yalnız sistem toptancısından "Elektronik ürün" alabiliyordu,
--    oyuncu fabrikalarından alamıyordu. Son 7 günde teknoloji fabrikalarının mağazaya satışı: 0.
--    Çözüm:
--     a) Elektronik Mağazası "Yerli üreticiden al": teknoloji fabrikasının ürününü alır; ürün, perakende
--        değerine göre "Elektronik ürün" stoğuna çevrilir (1 Elektronik ürün = 13.900 ₺ perakende değer).
--        Mağaza, sistem toptancısının alış fiyatının en fazla %10 üstüne kadar öder (tünelleme olmasın).
--     b) Fabrika "Nereye satarım?" rehberi: alıcı olabilecek mağazalar, Toptancı Hali kuralı.
--     c) Fabrika "Mağazalara duyur": 24 saatte bir, alıcı mağaza sahiplerine stok ve fiyat bildirimi.
-------------------------------------------------------------------------------
create table if not exists oyun.fabrika_duyuru(
  sirket_id bigint primary key references oyun.sirketler(id),
  son timestamptz not null,
  alici int not null default 0
);
alter table oyun.fabrika_duyuru enable row level security;
revoke all on table oyun.fabrika_duyuru from public, anon, authenticated;

-- Teknoloji ürününün kaç "Elektronik ürün" ettiği (perakende değer oranı).
create or replace function oyun.tek_esdeger(p_urun text)
returns numeric language sql stable set search_path = '' as $$
  select round(k.onerilen_satis / nullif((select satis_ref from oyun.npc_urun_katalog where kod = 'elektronik'), 0), 4)
    from oyun.eko_urun_katalog k where k.kod = p_urun and k.grup = 'teknoloji' and k.aktif
$$;

-- Şirketin karar sahibi (bildirim gidecek kişi): yönetici, yoksa en büyük ortak.
create or replace function oyun.sirket_karar_sahibi(p_sirket bigint)
returns uuid language sql stable set search_path = '' as $$
  select coalesce((select yonetici from oyun.sirketler where id = p_sirket),
                  (select user_id from oyun.sirket_ortaklari where sirket_id = p_sirket order by pay desc, user_id limit 1))
$$;

create or replace function oyun.fabrika_alicilar(p_fabrika bigint)
returns table(sirket_id bigint, ad text, il_id smallint, il text, tur text, sahip uuid, son_islem timestamptz)
language sql stable set search_path = '' as $$
  with f as (select e.il_id, e.urun as grup from oyun.eko_isletmeler e where e.sirket_id = p_fabrika and e.tur = 'fabrika')
  select x.sirket_id, x.ad, x.il_id, (select ad from oyun.iller where id = x.il_id), x.tur, oyun.sirket_karar_sahibi(x.sirket_id), x.son_islem
  from (
    -- Market kategorili mağazalar fabrikalardan toptan alabilir (gıda ve teknoloji ürünleri "market" kullanımlıdır).
    select s.id sirket_id, s.ad, e.il_id, 'market'::text tur, s.son_islem
      from oyun.sirketler s join oyun.eko_isletmeler e on e.sirket_id = s.id and e.tur = 'magaza' and coalesce(e.magaza_kategori, 'market') = 'market'
     where s.aktif and s.id <> p_fabrika and (select grup from f) in ('teknoloji', 'gida')
    union all
    -- Elektronik Mağazaları (stoklu işletme) yalnız teknoloji ürünü alır.
    select s.id, s.ad, ps.il_id, 'elektronik', s.son_islem
      from oyun.sirketler s join oyun.pazar_sirket ps on ps.sirket_id = s.id
     where s.aktif and s.sektor = 'elektronik_magaza' and s.id <> p_fabrika and (select grup from f) = 'teknoloji'
  ) x
  order by (x.il_id = (select il_id from f)) desc, x.son_islem desc nulls last
$$;

create or replace function public.fabrika_satis_rehberi(p_sirket bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); e oyun.eko_isletmeler; n oyun.npc_kanal_ayar := oyun.nk_a(); d oyun.fabrika_duyuru;
begin
  if u is null then raise exception 'Oturum gerekli.'; end if;
  select * into e from oyun.eko_isletmeler where sirket_id = p_sirket and tur = 'fabrika';
  if e.sirket_id is null then raise exception 'Bu şirket bir fabrika değil.'; end if;
  if not oyun.sirket_yonetici_mi(p_sirket, u) then raise exception 'Bu fabrikayı yönetmeye yetkin yok.'; end if;
  select * into d from oyun.fabrika_duyuru where sirket_id = p_sirket;
  return jsonb_build_object(
    'grup', e.urun, 'il', (select ad from oyun.iller where id = e.il_id),
    'stok', (select coalesce(jsonb_agg(jsonb_build_object('urun', x.urun, 'ad', k.ad, 'adet', x.adet, 'fiyat', x.satis_fiyati,
               'maliyet', x.maliyet_birim, 'esdeger', oyun.tek_esdeger(x.urun)) order by k.ad), '[]'::jsonb)
             from oyun.eko_urun_stok x join oyun.eko_urun_katalog k on k.kod = x.urun where x.sirket_id = p_sirket and x.adet > 0),
    'toptanci', jsonb_build_object('acik', coalesce(n.toptanci_acik, false), 'bekleme_saat', n.toptanci_bekleme_saat, 'marj', n.toptanci_marj),
    'elektronik_alis', case when e.urun = 'teknoloji' then oyun.npc_piyasa_fiyati('elektronik', e.il_id, 'alis') end,
    'alicilar', (select coalesce(jsonb_agg(jsonb_build_object('id', a.sirket_id, 'ad', a.ad, 'il', a.il, 'tur', a.tur,
               'sahip', oyun.kad(a.sahip), 'ayni_il', a.il_id = e.il_id)), '[]'::jsonb)
             from (select * from oyun.fabrika_alicilar(p_sirket) limit 40) a),
    'alici_sayisi', (select count(*) from oyun.fabrika_alicilar(p_sirket)),
    'son_duyuru', d.son,
    'duyuru_hakki', d.son is null or d.son <= now() - interval '24 hours',
    'sonraki_duyuru', case when d.son is not null and d.son > now() - interval '24 hours' then d.son + interval '24 hours' end);
end $$;

create or replace function public.fabrika_magazalara_duyur(p_sirket bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); s oyun.sirketler; e oyun.eko_isletmeler; d oyun.fabrika_duyuru;
  liste text; metin text; kisi int := 0; r record;
begin
  if u is null then raise exception 'Oturum gerekli.'; end if;
  select * into s from oyun.sirketler where id = p_sirket and aktif;
  select * into e from oyun.eko_isletmeler where sirket_id = p_sirket and tur = 'fabrika';
  if s.id is null or e.sirket_id is null then raise exception 'Faal bir fabrika seç.'; end if;
  if not oyun.sirket_yonetici_mi(p_sirket, u) then raise exception 'Bu fabrikayı yönetmeye yetkin yok.'; end if;
  perform pg_advisory_xact_lock(424263, hashtext(p_sirket::text));
  select * into d from oyun.fabrika_duyuru where sirket_id = p_sirket;
  if d.son is not null and d.son > t - interval '24 hours' then
    raise exception 'Mağazalara 24 saatte bir duyuru yapılabilir. Sonraki hakkın: %.', oyun.tr_tarih_saat(d.son + interval '24 hours');
  end if;
  select string_agg(format('%s %s adet · %s ₺', k.ad, x.adet, oyun.tl(x.satis_fiyati)), ', ' order by x.adet * x.satis_fiyati desc)
    into liste
    from (select * from oyun.eko_urun_stok where sirket_id = p_sirket and adet > 0 and satis_fiyati > 0 order by adet * satis_fiyati desc limit 5) x
    join oyun.eko_urun_katalog k on k.kod = x.urun;
  if liste is null then raise exception 'Duyuru için önce stokta ürün olmalı ve toptan satış fiyatı belirlenmiş olmalı.'; end if;
  for r in select distinct on (a.sahip) a.sahip, a.tur from oyun.fabrika_alicilar(p_sirket) a
            where a.sahip is not null and a.sahip <> u
              and exists (select 1 from oyun.profiller p where p.id = a.sahip and not coalesce(p.yasakli, false) and p.son_gorulme >= t - interval '7 days')
            order by a.sahip, (a.tur = 'elektronik') desc
            limit 200
  loop
    metin := format('📦 %s (%s) toptan satışta: %s.', s.ad, (select ad from oyun.iller where id = e.il_id), liste) ||
      case when r.tur = 'elektronik'
        then ' Elektronik Mağazan bu ürünleri alabilir: Şirketlerim › mağazan › Stok al, NPC müşteriye sat › Yerli üreticiden al.'
        else ' Mağazan bu ürünleri alabilir: Şirketlerim › mağazan › Mal satın al / Toptan tedarik.' end;
    perform oyun.bildir(r.sahip, metin, t);
    kisi := kisi + 1;
  end loop;
  insert into oyun.fabrika_duyuru(sirket_id, son, alici) values (p_sirket, t, kisi)
  on conflict (sirket_id) do update set son = excluded.son, alici = excluded.alici;
  return jsonb_build_object('alici', kisi, 'sonraki', t + interval '24 hours');
end $$;

create or replace function public.elektronik_yerli_saticilar(p_magaza bigint)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); s oyun.sirketler; ps oyun.pazar_sirket; sistem numeric;
begin
  if u is null then raise exception 'Oturum gerekli.'; end if;
  select * into s from oyun.sirketler where id = p_magaza;
  select * into ps from oyun.pazar_sirket where sirket_id = p_magaza;
  if s.id is null or s.sektor <> 'elektronik_magaza' or ps.sirket_id is null then raise exception 'Bir Elektronik Mağazası seç.'; end if;
  if not exists (select 1 from oyun.sirket_ortaklari where sirket_id = p_magaza and user_id = u) then raise exception 'Bu şirketin sahibi veya ortağı değilsin.'; end if;
  sistem := oyun.npc_piyasa_fiyati('elektronik', ps.il_id, 'alis');
  return jsonb_build_object('sistem_alis', sistem, 'tavan', round(sistem * 1.10, 2),
    'yonetici', oyun.sirket_yonetici_mi(p_magaza, u),
    'saticilar', (select coalesce(jsonb_agg(z order by z.birim, z.fiyat), '[]'::jsonb) from (
       select f.id fabrika, f.ad, (select ad from oyun.iller where id = e.il_id) il, oyun.kad(oyun.sirket_karar_sahibi(f.id)) sahip,
              x.urun, k.ad urun_ad, x.adet, x.satis_fiyati fiyat, oyun.tek_esdeger(x.urun) esdeger,
              round(x.satis_fiyati / oyun.tek_esdeger(x.urun), 2) birim,
              ceil(1 / oyun.tek_esdeger(x.urun))::int asgari,
              round(x.satis_fiyati / oyun.tek_esdeger(x.urun), 2) <= round(sistem * 1.10, 2) uygun
         from oyun.eko_urun_stok x
         join oyun.eko_urun_katalog k on k.kod = x.urun and k.grup = 'teknoloji' and k.aktif
         join oyun.sirketler f on f.id = x.sirket_id and f.aktif and f.id <> p_magaza
         join oyun.eko_isletmeler e on e.sirket_id = f.id and e.tur = 'fabrika'
        where x.adet > 0 and x.satis_fiyati > 0
        order by round(x.satis_fiyati / oyun.tek_esdeger(x.urun), 2) limit 60) z));
end $$;

create or replace function public.elektronik_yerli_tedarik(p_magaza bigint, p_fabrika bigint, p_urun text, p_adet integer)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); s oyun.sirketler; f oyun.sirketler; ps oyun.pazar_sirket; k oyun.eko_urun_katalog;
  x oyun.eko_urun_stok; v_es numeric; v_birim int; v_kullan int; v_tutar numeric; v_sistem numeric; v_brt numeric; v_kv numeric; v_hareket bigint; v_sahip uuid;
begin
  if u is null then raise exception 'Oturum gerekli.'; end if;
  if not oyun.uzaktan_modul_acik('npc_isletme') then raise exception 'Bu işletme özelliği geçici olarak kapalı.'; end if;
  if p_adet is null or p_adet < 1 or p_adet > 500 or p_magaza = p_fabrika then raise exception 'Adet 1-500 arasında olmalı.'; end if;
  perform pg_advisory_xact_lock(98763, hashtext(p_magaza::text));
  perform 1 from oyun.sirketler where id in (p_magaza, p_fabrika) order by id for update;
  select * into s from oyun.sirketler where id = p_magaza;
  select * into f from oyun.sirketler where id = p_fabrika;
  select * into ps from oyun.pazar_sirket where sirket_id = p_magaza;
  if s.id is null or not s.aktif or s.sektor <> 'elektronik_magaza' or ps.sirket_id is null then raise exception 'Faal bir Elektronik Mağazası seç.'; end if;
  if not oyun.sirket_yonetici_mi(s.id, u) then raise exception 'Şirket yöneticisi olmalısın.'; end if;
  if f.id is null or not f.aktif or not exists (select 1 from oyun.eko_isletmeler where sirket_id = f.id and tur = 'fabrika') then raise exception 'Üretici fabrika faal değil.'; end if;
  select * into k from oyun.eko_urun_katalog where kod = p_urun and grup = 'teknoloji' and aktif;
  if k.kod is null then raise exception 'Elektronik Mağazası yalnız teknoloji ürünü alabilir.'; end if;
  select * into x from oyun.eko_urun_stok where sirket_id = f.id and urun = p_urun for update;
  if x.sirket_id is null or x.adet < p_adet then raise exception 'Fabrikada yeterli hazır stok yok.'; end if;
  if x.satis_fiyati <= 0 then raise exception 'Fabrika bu ürüne toptan fiyat belirlememiş.'; end if;
  v_es := oyun.tek_esdeger(p_urun);
  v_birim := floor(p_adet * v_es)::int;
  if v_birim < 1 then raise exception 'Bu üründen en az % adet almalısın (1 Elektronik ürün stoğu karşılığı).', ceil(1 / v_es)::int; end if;
  v_kullan := least(p_adet, ceil(v_birim / v_es)::int);
  v_tutar := round(x.satis_fiyati * v_kullan);
  v_sistem := oyun.npc_piyasa_fiyati('elektronik', ps.il_id, 'alis');
  if v_tutar / v_birim > v_sistem * 1.10 then
    raise exception 'Bu fiyattan alım yapılamaz: Elektronik ürün başına % ₺ ediyor; sistem toptancısının fiyatının (% ₺) en fazla %%10 üstü ödenebilir. Fabrika fiyatını düşürmeli.',
      oyun.tl(round(v_tutar / v_birim)), oyun.tl(round(v_sistem));
  end if;
  update oyun.sirketler set kasa = kasa - v_tutar, son_islem = t where id = s.id and kasa >= v_tutar;
  if not found then raise exception 'Mağaza kasasında % ₺ yok.', oyun.tl(v_tutar); end if;
  v_brt := greatest(0, v_tutar - round(x.maliyet_birim * v_kullan));
  v_kv := oyun.eko_vergi_hesap('kar', v_brt);
  update oyun.eko_urun_stok set adet = adet - v_kullan, guncelleme = t where sirket_id = f.id and urun = p_urun;
  update oyun.sirketler set kasa = kasa + v_tutar - v_kv, son_islem = t where id = f.id;
  insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, oyuncu, tur, tutar, aciklama)
  values (f.id, s.id, u, 'yerli_tedarik', v_tutar, format('%s x %s Elektronik Mağazasına satış (%s)', v_kullan, k.ad, s.ad))
  returning id into v_hareket;
  if oyun.eko_vergi_tahsil(f.id, 'kar', v_brt, 'toptan_kar', v_hareket) <> v_kv then raise exception 'Üretici kurumlar vergisi uyuşmuyor.'; end if;
  perform oyun.eko_kar_yaz(f.id, 'toptan', v_hareket, v_tutar, v_kv, v_tutar - round(x.maliyet_birim * v_kullan) - v_kv, t);
  insert into oyun.npc_stok(sirket_id, urun, adet, alis_ortalama, satis_fiyati)
  values (s.id, 'elektronik', v_birim, round(v_tutar / v_birim, 2), oyun.npc_piyasa_fiyati('elektronik', ps.il_id, 'satis'))
  on conflict (sirket_id, urun) do update set
    alis_ortalama = round((oyun.npc_stok.adet * oyun.npc_stok.alis_ortalama + excluded.adet * excluded.alis_ortalama) / (oyun.npc_stok.adet + excluded.adet), 2),
    adet = oyun.npc_stok.adet + excluded.adet, son_guncelleme = now();
  insert into oyun.npc_satis_kayit(sirket_id, urun, adet, tutar, maliyet, tur) values (s.id, 'elektronik', v_birim, v_tutar, v_tutar, 'alim');
  v_sahip := oyun.sirket_karar_sahibi(f.id);
  if v_sahip is not null and v_sahip <> u then
    perform oyun.bildir(v_sahip, format('🛒 %s Elektronik Mağazası fabrikan %s''dan %s adet %s aldı: %s ₺ kasaya girdi.', s.ad, f.ad, v_kullan, k.ad, oyun.tl(v_tutar - v_kv)), t);
  end if;
  return jsonb_build_object('alinan', v_kullan, 'elektronik_stok', v_birim, 'tutar', v_tutar, 'birim', round(v_tutar / v_birim, 2), 'sistem', v_sistem);
end $$;

revoke all on function oyun.tek_esdeger(text) from public, anon, authenticated;
revoke all on function oyun.sirket_karar_sahibi(bigint) from public, anon, authenticated;
revoke all on function oyun.fabrika_alicilar(bigint) from public, anon, authenticated;
revoke all on function public.fabrika_satis_rehberi(bigint) from public, anon;
revoke all on function public.fabrika_magazalara_duyur(bigint) from public, anon;
revoke all on function public.elektronik_yerli_saticilar(bigint) from public, anon;
revoke all on function public.elektronik_yerli_tedarik(bigint, bigint, text, integer) from public, anon;
grant execute on function public.fabrika_satis_rehberi(bigint) to authenticated;
grant execute on function public.fabrika_magazalara_duyur(bigint) to authenticated;
grant execute on function public.elektronik_yerli_saticilar(bigint) to authenticated;
grant execute on function public.elektronik_yerli_tedarik(bigint, bigint, text, integer) to authenticated;

