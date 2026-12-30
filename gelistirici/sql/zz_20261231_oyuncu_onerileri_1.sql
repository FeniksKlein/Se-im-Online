-- 31.12.2026 · OYUNCU ÖNERİLERİ 1 (Yönetime Yaz'dan derlenen liste; Ercan ön izlemeyi görüp "Yayına al" dedi)
-- 1 yılbaşı hediyesi (kokina) · 2 geç gelen vekil · 3 toptancı kâr tablosu · 4 kişiye özel not · 5 makama göre arama · 6 takdir belgesi kartta · 9 yazara günlük sınır
-- (7 hisse düğmeleri yalnız ekranda.) Öneri paketlerinden (oyun_yonetim.yama) SONRA çalışır. Hiçbir oyuncu verisi değişmez.
set local lock_timeout = '4s';

/* ================= 1 · HEDİYE: süresi içinde oyuna giren herkese bir oda eşyası. Para, kıdem, oy yok; satılmaz. ================= */
create table if not exists oyun.hediye(kod text primary key, baslik text not null, metin text not null, urun text not null references oyun.krk_oda_urun(kod), bas timestamptz not null, bit timestamptz not null, check (bit > bas));
create table if not exists oyun.hediye_alan(kod text not null references oyun.hediye(kod) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, primary key (kod, user_id));
create index if not exists hediye_alan_kisi on oyun.hediye_alan(user_id);
insert into oyun.krk_oda_urun(kod, ad, yer, fiyat, aciklama, ucretsiz, yeni, sira, aktif) values ('ust_kokina', 'Yılbaşı kokinası', 'masa_sol', 0, '2027''ye girerken oyun yönetiminin herkese hediyesi. Satılmaz.', false, false, 91, false) on conflict (kod) do nothing;
insert into oyun.hediye(kod, baslik, metin, urun, bas, bit) values ('yilbasi2027', 'Yeni yılın kutlu olsun', 'Bu yıl oyunu birlikte büyüttük. Masana küçük bir uğur bıraktık.', 'ust_kokina', '2026-12-31 18:00+03', '2027-01-03 00:00+03') on conflict (kod) do nothing;

create or replace function public.hediye_durum() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.hediye; t timestamptz := oyun.simdi();
begin
  select x.* into h from oyun.hediye x where t >= x.bas and t < x.bit and not exists (select 1 from oyun.hediye_alan a where a.kod = x.kod and a.user_id = p.id) order by x.bas limit 1;
  if h.kod is null or p.id is null then return jsonb_build_object('var', false, 'sonraki', (select min(x.bas) from oyun.hediye x where x.bas > t)); end if;
  return jsonb_build_object('var', true, 'kod', h.kod, 'baslik', h.baslik, 'metin', h.metin, 'urun', h.urun, 'karakter', exists (select 1 from oyun.krk k where k.user_id = p.id));
end $f$;
create or replace function public.hediye_al(p_kod text, p_koy boolean default true) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.hediye; t timestamptz := oyun.simdi(); v boolean; y text;
begin
  select * into h from oyun.hediye where kod = p_kod; if h.kod is null or t < h.bas or t >= h.bit then raise exception 'Bu hediyenin süresi geçti.'; end if;
  insert into oyun.hediye_alan(kod, user_id, zaman) values (h.kod, p.id, t) on conflict do nothing; if not found then raise exception 'Bu hediyeyi zaten aldın.'; end if;
  v := exists (select 1 from oyun.krk k where k.user_id = p.id);
  if v then
    insert into oyun.krk_oda_esya(user_id, urun, fiyat, alinma) values (p.id, h.urun, 0, t) on conflict do nothing;
    select o.yer into y from oyun.krk_oda_urun o where o.kod = h.urun;
    if coalesce(p_koy, false) then update oyun.krk_oda set yerlesim = yerlesim || jsonb_build_object(y, h.urun), guncelleme = t where user_id = p.id; end if;
  end if;
  return jsonb_build_object('tamam', true, 'karakter', v, 'kondu', v and coalesce(p_koy, false), 'krk', case when v then oyun.krk_ozet(p.id) end);
end $f$;
-- Karakterini sonradan oluşturanın bekleyen hediyesi odasına gelir.
create or replace function oyun.hediye_krk() returns trigger language plpgsql set search_path = '' as $f$
begin
  insert into oyun.krk_oda_esya(user_id, urun, fiyat, alinma) select new.user_id, h.urun, 0, clock_timestamp() from oyun.hediye_alan a join oyun.hediye h on h.kod = a.kod where a.user_id = new.user_id on conflict do nothing;
  return null;
end $f$;
create or replace trigger hediye_krk after insert on oyun.krk for each row execute function oyun.hediye_krk();

/* ================= 2 · GEÇ GELEN VEKİL: toplantı sürerken salona giren o gün var yazılır (ödenek hesabı da buna bakar) ================= */
create or replace function oyun.gk_salon_yoklama() returns trigger language plpgsql set search_path = '' as $f$
declare b oyun.gk_birlesim;
begin
  if not new.vekil then return null; end if;
  select * into b from oyun.gk_birlesim where id = new.birlesim_id;
  if exists (select 1 from oyun.meclis_yoklama y where y.gun = b.gun and y.user_id = new.user_id) then return null; end if;
  if b.acilis is null or b.kapanis is not null or b.durum in ('yoklama', 'kapandi', 'toplanamadi') or not oyun.gk_vekil(new.user_id) or oyun.gk_cikarilmis(new.user_id, b) then return null; end if;
  insert into oyun.meclis_yoklama(gun, user_id, zaman) values (b.gun, new.user_id, new.son) on conflict do nothing;
  if found then perform oyun.kidem_ekle(new.user_id, 'meclis_yoklama'); end if;
  return null;
exception when others then return null; end $f$;
create or replace trigger gk_salon_yoklama after insert or update of son on oyun.gk_salonda for each row execute function oyun.gk_salon_yoklama();
create or replace function public.gk_bugun() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b oyun.gk_birlesim; z timestamptz;
begin
  if not oyun.gk_vekil(p.id) then return jsonb_build_object('vekil', false); end if;
  select * into b from oyun.gk_birlesim where gun = (t at time zone 'Europe/Istanbul')::date and acilis is not null order by acilis desc limit 1;
  if b.id is null then return jsonb_build_object('vekil', true, 'acik', false); end if;
  select y.zaman into z from oyun.meclis_yoklama y where y.gun = b.gun and y.user_id = p.id;
  return jsonb_build_object('vekil', true, 'acik', b.kapanis is null and b.durum not in ('kapandi', 'toplanamadi'), 'var', z, 'gec', z > coalesce((select min(y.bit) from oyun.gk_yoklama y where y.birlesim_id = b.id), b.acilis + interval '10 minutes'), 'bit', b.plan_bit);
end $f$;

create table if not exists oyun.on2_is(kod text not null, gun date not null, zaman timestamptz not null default now(), primary key (kod, gun));
create or replace function oyun.on2_yoklama_hatirlat(t timestamptz) returns int language plpgsql set search_path = '' as $f$
declare b oyun.gk_birlesim; n int;
begin
  select * into b from oyun.gk_birlesim where gun = (t at time zone 'Europe/Istanbul')::date and acilis is not null and kapanis is null and durum not in ('kapandi', 'toplanamadi') order by acilis desc limit 1;
  if b.id is null or t < b.plan_bit - interval '20 minutes' or t > b.plan_bit - interval '8 minutes' or b.acilis > t - interval '15 minutes' then return 0; end if;
  insert into oyun.on2_is(kod, gun) values ('yoklama', b.gun) on conflict do nothing; if not found then return 0; end if;
  insert into oyun.bildirimler(user_id, zaman, metin)
    select distinct m.user_id, t, format('Zil çaldı: Genel Kurul %s''de bitiyor ve bu akşam henüz yok görünüyorsun. Salona girersen var yazılırsın.', to_char(b.plan_bit at time zone 'Europe/Istanbul', 'HH24.MI'))
      from oyun.makamlar m join oyun.profiller p on p.id = m.user_id and not coalesce(p.yasakli, false) and p.son_gorulme > t - interval '7 days'
     where m.tur = 'mv' and m.bit is null and not oyun.mv_izinli(m.user_id, b.gun) and not exists (select 1 from oyun.meclis_yoklama y where y.gun = b.gun and y.user_id = m.user_id);
  get diagnostics n = row_count; return n;
end $f$;
create or replace function oyun.on2_tick() returns jsonb language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); a int := 0;
begin
  if not pg_try_advisory_xact_lock(74231) then return '{"mesgul":true}'::jsonb; end if;
  begin a := oyun.on2_yoklama_hatirlat(t); exception when others then perform oyun.tick_hata_yaz('on2_tick', sqlerrm, 'yoklama'); end;
  return jsonb_build_object('yoklama', a);
end $f$;
select cron.schedule('oyuncu-onerileri', '* * * * *', 'select oyun.on2_tick()') where not exists (select 1 from cron.job where jobname = 'oyuncu-onerileri');

/* ================= 3 · TOPTANCI HALİ KÂR TABLOSU ================= maliyet = (tutar - vergi - net kâr) / adet; kayıtlar zaten tutuluyordu */
create or replace function public.toptanci_kar(p_sirket bigint, p_gun int default 7) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b timestamptz; w numeric; kal numeric; g numeric;
begin
  if not exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_sirket and o.user_id = p.id) and not coalesce(p.yonetici, false) then raise exception 'Bu şirketin ortağı değilsin.'; end if;
  b := case when coalesce(p_gun, 7) <= 1 then (t at time zone 'Europe/Istanbul')::date::timestamp at time zone 'Europe/Istanbul' else t - interval '7 days' end;
  kal := oyun.nk_kalan(p_sirket, 'toptanci', t);
  select coalesce(sum(k.brut), 0) into g from oyun.npc_kanal_kayit k where k.sirket_id = p_sirket and k.kanal = 'toptanci' and k.zaman >= ((t at time zone 'Europe/Istanbul')::date::timestamp at time zone 'Europe/Istanbul');
  return jsonb_build_object('hak', case when kal is not null then jsonb_build_object('kalan', kal, 'kullanilan', round(g)) end,
    'liste', coalesce((select jsonb_agg(jsonb_build_object('ad', coalesce(u.ad, q.urun), 'adet', q.adet, 'maliyet', round((q.tutar - q.vergi - q.net) / nullif(q.adet, 0), 2), 'satis', round(q.tutar / nullif(q.adet, 0), 2), 'net', round(q.net), 'ciro', round(q.tutar)) order by q.tutar desc)
      from (select substring(i.aciklama from '^\d+ x (\S+) Topt') urun, sum(substring(i.aciklama from '^(\d+) x ')::bigint) adet, sum(i.tutar) tutar, sum(k.vergi) vergi, sum(k.net_kar) net
              from oyun.eko_islem_kayit i join oyun.eko_kar_kayit k on k.sirket_id = i.sirket_id and k.tur = 'toptan' and k.kaynak_id = i.id
             where i.sirket_id = p_sirket and i.zaman >= b and i.tur = 'toptanci_hali' group by 1) q left join oyun.eko_urun_katalog u on u.kod = q.urun where q.urun is not null), '[]'::jsonb));
end $f$;

/* ================= 4 · KİŞİYE ÖZEL NOT (yalnız yazan görür) ================= */
create table if not exists oyun.kisi_notu(sahip uuid not null references oyun.profiller(id) on delete cascade, hedef uuid not null references oyun.profiller(id) on delete cascade, metin text not null check (char_length(metin) between 1 and 40), zaman timestamptz not null, primary key (sahip, hedef), check (sahip <> hedef));
create index if not exists kisi_notu_hedef on oyun.kisi_notu(hedef);
create or replace function public.kisi_notlarim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); begin return coalesce((select jsonb_object_agg(h.kad, n.metin) from oyun.kisi_notu n join oyun.profiller h on h.id = n.hedef where n.sahip = p.id), '{}'::jsonb); end $f$;
create or replace function public.kisi_notu_yaz(p_kad text, p_metin text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller := oyun.profil_bul(p_kad); m text := btrim(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'));
begin
  if h.id = p.id then raise exception 'Kendine not ekleyemezsin.'; end if;
  if m = '' then delete from oyun.kisi_notu where sahip = p.id and hedef = h.id; return public.kisi_notlarim(); end if;
  if char_length(m) > 40 then raise exception 'Not en çok 40 karakter olabilir.'; end if;
  perform pg_advisory_xact_lock(hashtext('kisi_notu'), hashtext(p.id::text));
  if not exists (select 1 from oyun.kisi_notu where sahip = p.id and hedef = h.id) and (select count(*) from oyun.kisi_notu where sahip = p.id) >= 300 then raise exception 'En çok 300 kişiye not ekleyebilirsin.'; end if;
  insert into oyun.kisi_notu(sahip, hedef, metin, zaman) values (p.id, h.id, m, oyun.simdi()) on conflict (sahip, hedef) do update set metin = excluded.metin, zaman = excluded.zaman;
  return public.kisi_notlarim();
end $f$;

/* ================= 5 · MAKAMA GÖRE OYUNCU ARAMA ================= */
create or replace function oyun.makam_kisileri(p_makam text) returns table(user_id uuid, il_id smallint) language plpgsql stable set search_path = '' as $f$
begin
  case p_makam
    when 'mv', 'bel', 'bakan', 'elci' then return query select distinct on (m.user_id) m.user_id, case when p_makam in ('mv', 'bel') then m.il_id end from oyun.makamlar m where m.tur = p_makam and m.bit is null and m.user_id is not null;
    when 'vali' then return query select distinct on (a.hedef) a.hedef, a.il_id::smallint from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi());
    when 'gb' then return query select distinct pa.gb, null::smallint from oyun.partiler pa where pa.gb is not null and not pa.kapali;
    when 'il_bsk' then return query select distinct on (b.user_id) b.user_id, b.il_id::smallint from oyun.il_baskanlik b join oyun.partiler pa on pa.id = b.parti_id and not pa.kapali where b.aktif and b.bitis is null;
    when 'yargic' then return query select distinct y.user_id, null::smallint from oyun.mahkeme_uye y where y.user_id is not null;
    when 'avukat' then return query select r.user_id, null::smallint from oyun.avukat_ruhsat r where oyun.avukat_engel(r.user_id) is null;
    else raise exception 'Makam seçimi geçersiz.';
  end case;
end $f$;
create or replace function public.oyuncu_arama_makam(p_makam text, p_aranan text default '', p_il int default null, p_parti bigint default null, p_limit int default 30, p_offset int default 0) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); q text := oyun.arama_katla(btrim(left(btrim(regexp_replace(coalesce(p_aranan, ''), '^@+|\s+', ' ', 'g')), 40))); r jsonb;
begin
  if p.id is null or p.yasakli then raise exception 'Oyuncu oturumu gerekli.'; end if;
  with l as (select pr.id, pr.kad, nullif(btrim(pr.ad_soyad), '') ad, coalesce(m.il_id, pr.il_id) il, pr.parti_id from oyun.makam_kisileri(p_makam) m join oyun.profiller pr on pr.id = m.user_id and not pr.yasakli
      where (q = '' or position(q in oyun.arama_katla(pr.kad)) > 0 or position(q in oyun.arama_katla(pr.ad_soyad)) > 0) and (p_il is null or coalesce(m.il_id, pr.il_id) = p_il) and (p_parti is null or (p_parti = 0 and pr.parti_id is null) or pr.parti_id = p_parti)),
    s as (select l.*, i.ad il_ad from l join oyun.iller i on i.id = l.il order by lower(coalesce(l.ad, l.kad)), l.kad limit least(greatest(coalesce(p_limit, 30), 1), 50) offset least(greatest(coalesce(p_offset, 0), 0), 10000))
  select jsonb_build_object('toplam', (select count(*) from l), 'oyuncular', coalesce((select jsonb_agg(jsonb_build_object('kad', s.kad, 'ad', s.ad, 'il_id', s.il, 'il_ad', s.il_ad, 'parti', oyun.parti_json(s.parti_id), 'unvan', oyun.unvan(s.id)) order by lower(coalesce(s.ad, s.kad)), s.kad) from s), '[]'::jsonb)) into r;
  return r;
end $f$;

/* ================= 6 · TAKDİR BELGESİ OYUNCU KARTINDA ================= (vali_takdir_ver / vali_yetki_masa 09.12'den beri sunucudaydı, ekranı yoktu) */
create index if not exists vali_takdir_kisi on oyun.vali_takdir(hedef_user, id desc) where hedef_user is not null and not kaldirildi;
create or replace function oyun.takdir_kart(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select case when n > 0 then jsonb_build_object('n', n, 'son', (select jsonb_agg(jsonb_build_object('id', x.id, 'il_id', x.il_id, 'il', i.ad, 'gerekce', x.gerekce, 'zaman', x.zaman, 'vali', oyun.gorunen_ad(x.vali)) order by x.id desc)
      from (select * from oyun.vali_takdir where hedef_user = u and not kaldirildi order by id desc limit 5) x join oyun.iller i on i.id = x.il_id)) end from (select count(*) n from oyun.vali_takdir where hedef_user = u and not kaldirildi) q $f$;
select oyun_yonetim.yama('public.oyuncu_kart(text)', $a$'borclu', oyun.takipte(h.id),$a$, $b$'takdir', oyun.takdir_kart(h.id), 'borclu', oyun.takipte(h.id),$b$);

/* ================= 9 · YAZARA GÜNLÜK YAZI SINIRI ================= boş = sınırsız (bugünkü yazarlar böyle başlar) */
alter table oyun.gazete_yazarlar add column if not exists gunluk_sinir smallint check (gunluk_sinir between 1 and 10);
create or replace function oyun.gazete_yazar_bugun(g bigint, u uuid) returns int language sql stable set search_path = '' as $f$ select count(*)::int from oyun.gazete_yayinlari y where y.gazete_id = g and y.yazar = u and y.zaman >= oyun.bugun_bas(oyun.simdi()) $f$;
create or replace function public.gazete_yazar_sinir(p_gazete bigint, p_kad text, p_sinir int) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller := oyun.profil_bul(p_kad); g oyun.oyuncu_gazeteleri; e int;
begin
  select * into g from oyun.oyuncu_gazeteleri where id = p_gazete and aktif; if g.id is null or g.sahip is distinct from p.id then raise exception 'Sınırı yalnız gazetenin sahibi koyar.'; end if;
  if p_sinir is not null and p_sinir not between 1 and 10 then raise exception 'Günlük sınır 1 ile 10 arasında olmalı.'; end if;
  select gunluk_sinir into e from oyun.gazete_yazarlar where gazete_id = g.id and user_id = h.id and aktif for update; if not found then raise exception 'Bu oyuncu gazetenin yazarı değil.'; end if;
  if e is distinct from p_sinir then
    update oyun.gazete_yazarlar set gunluk_sinir = p_sinir where gazete_id = g.id and user_id = h.id;
    perform oyun.bildir(h.id, case when p_sinir is null then format('%s gazetesinde yazı sınırın kalktı.', g.ad) else format('%s gazetesinin sahibi sana günde en çok %s yazı sınırı koydu.', g.ad, p_sinir) end, oyun.simdi());
  end if;
  return public.gazete_detay(g.id);
end $f$;
select oyun_yonetim.yama('public.gazete_yayinla(bigint,text,text,text,bigint)', $a$  if p_tur not in ('haber','kose','propaganda') then$a$, $b$  if g.sahip is distinct from p.id and oyun.gazete_yazar_bugun(g.id, p.id) >= (select y.gunluk_sinir from oyun.gazete_yazarlar y where y.gazete_id = g.id and y.user_id = p.id and y.aktif) then /*YAZAR_SINIR*/
    raise exception 'Gazetenin sahibi sana günde en çok % yazı sınırı koydu. Bugünkü hakkın doldu, yazını yarın yayımlayabilirsin.', (select y.gunluk_sinir from oyun.gazete_yazarlar y where y.gazete_id = g.id and y.user_id = p.id);
  end if;

  if p_tur not in ('haber','kose','propaganda') then$b$);
select oyun_yonetim.yama('public.gazete_detay(bigint)', $a$          'ucret', round(y.ucret_yazi),$a$, $b$          'sinir', y.gunluk_sinir, 'bugun', case when g.sahip = p.id or y.user_id = p.id then oyun.gazete_yazar_bugun(g.id, y.user_id) end,
          'ucret', round(y.ucret_yazi),$b$);

do $g$ declare r text; f regprocedure; begin
  foreach r in array array['hediye','hediye_alan','on2_is','kisi_notu'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('hediye_durum','hediye_al','gk_bugun','toptanci_kar','kisi_notlarim','kisi_notu_yaz','oyuncu_arama_makam','gazete_yazar_sinir') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname in ('hediye_krk','gk_salon_yoklama','on2_yoklama_hatirlat','on2_tick','makam_kisileri','takdir_kart','gazete_yazar_bugun') loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
