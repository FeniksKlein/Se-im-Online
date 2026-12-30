-- 31.12.2026 · ÖNERİ PAKETİ 2, EKONOMİ (Ercan: "Kuaför hariç yayına al")
-- 4 büyük parada kabul/geri gönder · 5 sermaye azaltma · 6 kasaya para koyanın payı · 26 dernekten partiye yardım · 31 miting otobüsünü ulaşım şirketleri
-- 52 TV reyting geliri · 62 girmeyen ortağın oyu · 63 ajansın kendi araştırması · 64 daireyi oyuncuya kiralama
-- Dakikalık iş: oyun.oneri_tick() (cron "oneri-paketi").
set local lock_timeout = '4s';

/* ================= 4 · BÜYÜK PARADA KABUL ET / GERİ GÖNDER =================
   50.000 ₺ ve üstü oyuncudan oyuncuya para (havale, FAST, EFT, oyuncu bankası havalesi, hediye) alana sorulur. Para gönderenden hemen çıkar, burada bekler;
   24 saatte cevap gelmezse geldiği hesaba döner. Kabulde ilgili aktarım kaydı (banka_transfer, banka_fast, serbest_bagis_kayit, ib_hareket) yazılır, MASAK tetikleri o an çalışır. */
create table if not exists oyun.bekleyen_para(id bigint generated always as identity primary key, gonderen uuid not null references oyun.profiller(id) on delete cascade, alici uuid not null references oyun.profiller(id) on delete cascade,
  tutar numeric(18,2) not null check (tutar > 0), kanal text not null check (kanal in ('havale','hediye','fast','ib')), kaynak_banka bigint, hedef_banka bigint, aciklama text, zaman timestamptz not null, son timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','doldu')), yanit_at timestamptz);
create index if not exists bekleyen_para_alici on oyun.bekleyen_para(alici, durum); create index if not exists bekleyen_para_gonderen on oyun.bekleyen_para(gonderen, zaman desc);
create index if not exists bekleyen_para_son on oyun.bekleyen_para(son) where durum = 'bekliyor';
alter table oyun.bekleyen_para enable row level security; revoke all on oyun.bekleyen_para from public, anon, authenticated;
create or replace function oyun.bp_esik() returns numeric language sql immutable set search_path = '' as $f$ select 50000::numeric $f$;

create or replace function oyun.bp_ac(g uuid, a uuid, m numeric, p_kanal text, kb bigint, hb bigint, ack text, t timestamptz) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare v bigint;
begin
  if (select count(*) from oyun.bekleyen_para where gonderen = g and durum = 'bekliyor') >= 20 then raise exception 'Cevap bekleyen çok fazla aktarımın var. Önce onlar sonuçlansın.'; end if;
  insert into oyun.bekleyen_para(gonderen, alici, tutar, kanal, kaynak_banka, hedef_banka, aciklama, zaman, son) values (g, a, m, p_kanal, kb, hb, ack, t, t + interval '24 hours') returning id into v;
  perform oyun.bildir(a, format('%s sana %s ₺ göndermek istiyor. Kabul edersen hesabına geçer, 24 saatte cevap vermezsen geri döner: Banka › Gelen para.%s', oyun.kad(g), oyun.tl(m), coalesce(' Not: “' || ack || '”', '')), t);
  perform oyun.canli_sinyal('kutu:' || a::text);
  return jsonb_build_object('tamam', true, 'bekliyor', true, 'bekleyen_id', v, 'tutar', m, 'miktar', m, 'alici', oyun.kad(a), 'yol', p_kanal);
end $f$;
-- Parayı bir hesaba yatırır. Banka kapanmışsa ya da hesap yoksa Devlet Bankası vadesizine geçer.
create or replace function oyun.bp_yatir(u uuid, p_kanal text, b bigint, kasa_da boolean, m numeric, ack text, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
begin
  if p_kanal = 'hediye' then perform oyun.para_islem(u, m, 'bagis', ack, t); return; end if;
  if b is not null and exists (select 1 from oyun.sirketler where id = b and sektor = 'banka' and aktif) and oyun.oyb_hesap_acik(b, u) then
    if kasa_da then update oyun.sirketler set kasa = kasa + m where id = b; end if;
    insert into oyun.ib_vadesiz(banka_id, user_id, bakiye, guncelleme) values (b, u, m, t) on conflict (banka_id, user_id) do update set bakiye = oyun.ib_vadesiz.bakiye + excluded.bakiye, guncelleme = excluded.guncelleme;
    insert into oyun.ib_hareket(banka_id, user_id, tutar, aciklama, zaman) values (b, u, m, ack, t); return;
  end if;
  if b is not null and not kasa_da then update oyun.sirketler set kasa = greatest(0, kasa - m) where id = b; end if;
  perform oyun.vadesiz_isle(u, t); update oyun.banka_musteri set vadesiz = vadesiz + m where user_id = u; perform oyun.banka_kayit(u, 'vadesiz', m, ack, t);
end $f$;
create or replace function oyun.bp_iade(p_id bigint, p_durum text, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare b oyun.bekleyen_para;
begin
  update oyun.bekleyen_para set durum = p_durum, yanit_at = t where id = p_id and durum = 'bekliyor' returning * into b; if b.id is null then return; end if;
  perform oyun.bp_yatir(b.gonderen, b.kanal, b.kaynak_banka, b.kaynak_banka is distinct from b.hedef_banka, b.tutar, format('Geri dönen para: %s %s', oyun.kad(b.alici), case p_durum when 'ret' then 'kabul etmedi' else 'cevap vermedi' end), t);
  perform oyun.bildir(b.gonderen, format('%s, gönderdiğin %s ₺ parayı %s. Para hesabına geri döndü.', oyun.kad(b.alici), oyun.tl(b.tutar), case p_durum when 'ret' then 'geri gönderdi' else '24 saat içinde kabul etmedi' end), t);
end $f$;

create or replace function public.gelen_paralarim() returns jsonb language sql stable security definer set search_path = '' as $f$
  select jsonb_build_object('gelen', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'kim', oyun.kad(b.gonderen), 'ad', oyun.gorunen_ad(b.gonderen), 'tutar', b.tutar, 'not', b.aciklama, 'zaman', b.zaman, 'son', b.son) order by b.zaman desc)
      from oyun.bekleyen_para b where b.alici = auth.uid() and b.durum = 'bekliyor' and b.son > oyun.simdi()), '[]'::jsonb),
    'giden', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kim', oyun.kad(q.alici), 'tutar', q.tutar, 'zaman', q.zaman, 'son', q.son, 'durum', q.durum) order by q.zaman desc)
      from (select * from oyun.bekleyen_para b where b.gonderen = auth.uid() and b.zaman > oyun.simdi() - interval '7 days' order by b.zaman desc limit 20) q), '[]'::jsonb), 'esik', oyun.bp_esik()) $f$;
create or replace function public.gelen_para_yanit(p_id bigint, p_kabul boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.bekleyen_para; t timestamptz := oyun.simdi(); gk text;
begin
  select * into b from oyun.bekleyen_para where id = p_id and alici = p.id for update;
  if b.id is null or b.durum <> 'bekliyor' or b.son <= t then raise exception 'Bu paranın bekleme süresi dolmuş, gönderene döndü.'; end if;
  if not coalesce(p_kabul, false) then perform oyun.bp_iade(b.id, 'ret', t); return public.gelen_paralarim(); end if;
  gk := oyun.kad(b.gonderen);
  if b.kanal in ('havale', 'fast') and b.hedef_banka is null and oyun.mevduat_toplam(p.id) + b.tutar > oyun.banka_tavani() then raise exception 'Bu para banka mevduatını üst sınırın üzerine çıkarıyor. Önce hesabından biraz para çek.'; end if;
  update oyun.bekleyen_para set durum = 'kabul', yanit_at = t where id = b.id;
  perform oyun.bp_yatir(p.id, b.kanal, b.hedef_banka, b.kaynak_banka is distinct from b.hedef_banka, b.tutar, left(case b.kanal when 'hediye' then gk || ' tarafından hediye' when 'havale' then gk || ' adlı oyuncudan banka transferi'
    when 'fast' then 'FAST gelen: ' || gk else case when b.kaynak_banka = b.hedef_banka then 'Gelen havale: ' else 'EFT alindi: ' end || gk end || coalesce(': ' || nullif(b.aciklama, ''), ''), 170), t);
  -- Kayıt, gönderildiği güne yazılır: günlük aktarma sınırından ikinci kez düşmez.
  if b.kanal = 'havale' then insert into oyun.banka_transfer(gonderen, alici, tutar, aciklama, zaman) values (b.gonderen, b.alici, b.tutar, b.aciklama, b.zaman);
  elsif b.kanal = 'fast' then insert into oyun.banka_fast(gonderen, alici, kaynak_banka, hedef_banka, tutar, aciklama, zaman) values (b.gonderen, b.alici, b.kaynak_banka, b.hedef_banka, b.tutar, b.aciklama, b.zaman);
  elsif b.kanal = 'hediye' then insert into oyun.serbest_bagis_kayit(gonderen, alici_tur, alici_id, alici_adi, tutar, aciklama, zaman) values (b.gonderen, 'oyuncu', b.alici::text, p.kad, b.tutar, b.aciklama, b.zaman); end if;
  perform oyun.bildir(b.gonderen, format('%s, gönderdiğin %s ₺ parayı kabul etti.', p.kad, oyun.tl(b.tutar)), t);
  return public.gelen_paralarim();
end $f$;

select oyun_yonetim.yama('oyun.gunluk_aktarim(uuid,timestamptz)', $a$ return coalesce((select sum(tutar) from oyun.banka_transfer where gonderen = u and zaman >= oyun.bugun_bas(t)), 0)$a$,
$b$ return coalesce((select sum(bp.tutar) from oyun.bekleyen_para bp where bp.gonderen = u and bp.durum = 'bekliyor' and bp.kanal <> 'ib' and bp.zaman >= oyun.bugun_bas(t)), 0) /*BEKLEYEN_PARA*/
 + coalesce((select sum(tutar) from oyun.banka_transfer where gonderen = u and zaman >= oyun.bugun_bas(t)), 0)$b$);
select oyun_yonetim.yama('oyun.yakin_hesap_siniri(uuid,uuid,numeric)', $a$onceki := coalesce((select sum(tutar) from oyun.banka_transfer where gonderen = g and alici = a), 0)$a$,
$b$onceki := coalesce((select sum(bp.tutar) from oyun.bekleyen_para bp where bp.gonderen = g and bp.alici = a and bp.durum = 'bekliyor'), 0) + coalesce((select sum(tutar) from oyun.banka_transfer where gonderen = g and alici = a), 0)$b$);
select oyun_yonetim.yama('public.para_gonder(text,numeric,text)', $a$ update oyun.banka_musteri set vadesiz=vadesiz+m where user_id=h.id;$a$,
$b$ if m >= oyun.bp_esik() then /*BEKLEYEN_PARA*/
   perform oyun.banka_kayit(p.id,'vadesiz',-m,format('%s adlı oyuncuya banka transferi, kabul etmesi bekleniyor%s',h.kad,coalesce(': '||ack,'')),t);
   return oyun.bp_ac(p.id, h.id, m, 'havale', null, null, ack, t) || jsonb_build_object('bakiye',(select vadesiz from oyun.banka_musteri where user_id=p.id),'bugun',bugun+m,'tavan',tavan);
 end if;
 update oyun.banka_musteri set vadesiz=vadesiz+m where user_id=h.id;$b$);
select oyun_yonetim.yama('public.serbest_bagis(text,text,numeric,text)', $a$ perform oyun.para_islem(u,-m,'bagis',left(hedef||' için bağış'||case when note<>'' then ': '||note else '' end,170),t);$a$,
$b$ perform oyun.para_islem(u,-m,'bagis',left(hedef||' için bağış'||case when note<>'' then ': '||note else '' end,170),t);
 if p_tur='oyuncu' and m >= oyun.bp_esik() then return oyun.bp_ac(u, v_uuid, m, 'hediye', null, null, nullif(note,''), t); end if; /*BEKLEYEN_PARA*/$b$);
select oyun_yonetim.yama('public.banka_fast(text,text,text,numeric,text)', $a$ update oyun.sirketler set kasa = kasa + m where id = hb;$a$,
$b$ if m >= oyun.bp_esik() then /*BEKLEYEN_PARA*/
   perform oyun.banka_kayit(u, 'vadesiz', -m, format('FAST giden, kabul etmesi bekleniyor: %s · %s%s', h.kad, had, coalesce(': ' || ack, '')), t);
   return oyun.bp_ac(u, h.id, m, 'fast', kb, hb, ack, t) || jsonb_build_object('gunluk_kalan', greatest(0, tavan - bugun - m));
 end if;
 update oyun.sirketler set kasa = kasa + m where id = hb;$b$);
select oyun_yonetim.yama('public.banka_fast(text,text,text,numeric,text)', $a$ update oyun.banka_musteri set vadesiz = vadesiz + m where user_id = h.id;$a$,
$b$ if m >= oyun.bp_esik() then
   insert into oyun.ib_hareket(banka_id, user_id, tutar, aciklama, zaman) values (kb, u, -m, format('FAST giden, kabul etmesi bekleniyor: %s%s', h.kad, coalesce(': ' || ack, '')), t);
   return oyun.bp_ac(u, h.id, m, 'fast', kb, hb, ack, t) || jsonb_build_object('gunluk_kalan', greatest(0, tavan - bugun - m));
 end if;
 update oyun.banka_musteri set vadesiz = vadesiz + m where user_id = h.id;$b$);
select oyun_yonetim.yama('public.ib_havale(bigint,text,numeric)', $a$ update oyun.ib_vadesiz set bakiye=bakiye+t,guncelleme=tm where banka_id=p_banka and user_id=al;$a$,
$b$ if t >= oyun.bp_esik() then /*BEKLEYEN_PARA*/
   insert into oyun.ib_hareket(banka_id,user_id,tutar,aciklama,zaman) values(p_banka,u,-t,'Havale: '||p_alici,tm); return oyun.bp_ac(u, al, t, 'ib', p_banka, p_banka, null, tm);
 end if;
 update oyun.ib_vadesiz set bakiye=bakiye+t,guncelleme=tm where banka_id=p_banka and user_id=al;$b$);
select oyun_yonetim.yama('public.ib_eft(bigint,bigint,text,numeric)', $a$ update oyun.sirketler set kasa=kasa+t where id=p_hedef_banka;$a$,
$b$ if al<>u and t >= oyun.bp_esik() then /*BEKLEYEN_PARA*/
   update oyun.ib_vadesiz set bakiye=bakiye-t,guncelleme=tm where banka_id=p_banka and user_id=u;
   insert into oyun.ib_hareket(banka_id,user_id,tutar,aciklama,zaman) values(p_banka,u,-t,'EFT gonderildi: '||p_alici||' · '||hb,tm); return oyun.bp_ac(u, al, t, 'ib', p_banka, p_hedef_banka, null, tm);
 end if;
 update oyun.sirketler set kasa=kasa+t where id=p_hedef_banka;$b$);
-- Bekleyen para gönderenin servetinde sayılır (sıralama ve denge bozulmasın).
select oyun_yonetim.yama('oyun.net_servet_kisi(uuid)', $a$ coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0)$a$, $b$ coalesce((select sum(bp.tutar) from oyun.bekleyen_para bp where bp.gonderen = p.id and bp.durum = 'bekliyor'), 0) + coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0)$b$);
select oyun_yonetim.yama('oyun.net_servet_tablo()', $a$ coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0)$a$, $b$ coalesce((select sum(bp.tutar) from oyun.bekleyen_para bp where bp.gonderen = p.id and bp.durum = 'bekliyor'), 0) + coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0)$b$);
select oyun_yonetim.yama('oyun.bekleyen_islerim_asil()', $a$ cb := exists(select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'cb' and m.bit is null);$a$,
$b$ /*GELEN_PARA_IS*/ l := l || coalesce((select jsonb_agg(jsonb_build_object('tur', 'gelen_para', 'oncelik', 1, 'baslik', oyun.gorunen_ad(b.gonderen) || ' sana ' || oyun.tl(b.tutar) || ' ₺ gönderdi',
    'alt', 'Kabul et ya da geri gönder', 'bit', b.son, 'id', b.id, 'git', 'gelen_para')) from oyun.bekleyen_para b where b.alici = p.id and b.durum = 'bekliyor' and b.son > t), '[]'::jsonb);
 cb := exists(select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'cb' and m.bit is null);$b$) where position('GELEN_PARA_IS' in pg_get_functiondef('oyun.bekleyen_islerim_asil()'::regprocedure)) = 0;

/* ================= 62 · GİRMEYEN ORTAĞIN OYU SAYILMAZ, 5 · SERMAYE AZALTMA =================
   Sayılan pay = son 14 günde girmiş ya da bu önergede oy vermiş ortakların payı. Tasfiyenin kendi kuralı (tasfiye_gerekli) aynen durur.
   Kapatma ve sermaye azaltmada pasif ortak varsa oylama 72 saat sürer, sonuç ancak bütün payların yeterli çoğunluğu varsa erken çıkar. */
create or replace function oyun.kurul_sayilan_pay(p_kurul bigint) returns numeric language sql stable set search_path = '' as $f$
  select greatest(1, coalesce(sum(o.pay) filter (where not coalesce(p.yasakli, false) and p.son_gorulme > oyun.simdi() - interval '14 days' or exists (select 1 from oyun.genel_kurul_oy v where v.kurul_id = k.id and v.user_id = o.user_id)), 0))
  from oyun.genel_kurul k join oyun.sirket_ortaklari o on o.sirket_id = k.sirket_id join oyun.profiller p on p.id = o.user_id where k.id = p_kurul $f$;
create or replace function oyun.sirket_pasif_ortak(p_sirket bigint) returns integer language sql stable set search_path = '' as $f$
  select count(*)::int from oyun.sirket_ortaklari o join oyun.profiller p on p.id = o.user_id where o.sirket_id = p_sirket and o.pay > 0 and not (p.son_gorulme > oyun.simdi() - interval '14 days') $f$;

create table if not exists oyun.sermaye_iade(id bigint generated always as identity primary key, sirket_id bigint not null references oyun.sirketler(id) on delete cascade, kurul_id bigint unique references oyun.genel_kurul(id) on delete set null, tutar numeric(18,2) not null check (tutar > 0),
  karar_at timestamptz not null, odeme_at timestamptz not null, durum text not null default 'bekliyor' check (durum in ('bekliyor','odendi','iptal')), sonuc text, sonuc_at timestamptz);
create index if not exists sermaye_iade_sirket on oyun.sermaye_iade(sirket_id, karar_at desc); create index if not exists sermaye_iade_bek on oyun.sermaye_iade(odeme_at) where durum = 'bekliyor';
alter table oyun.sermaye_iade enable row level security; revoke all on oyun.sermaye_iade from public, anon, authenticated;
alter table oyun.genel_kurul drop constraint if exists genel_kurul_tur_check;
alter table oyun.genel_kurul add constraint genel_kurul_tur_check check (tur in ('temettu','yonetici','ad','tasfiye','sermaye_azalt')) not valid;

create or replace function oyun.sermaye_azalt_bilgi(p_sirket bigint, t timestamptz) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare s oyun.sirketler; k oyun.pazar_sektor; engel text; enaz numeric; mx numeric; son timestamptz;
begin
  select * into s from oyun.sirketler where id = p_sirket; select * into k from oyun.pazar_sektor where kod = s.sektor; enaz := coalesce(k.min_sermaye, 200000);
  select max(karar_at) into son from oyun.sermaye_iade where sirket_id = s.id and durum <> 'iptal';
  engel := case when s.id is null or not s.aktif then 'Şirket bulunamadı.' when s.sektor = 'banka' then 'Bankalar sermayesini kendi ekranından azaltır.'
    when s.halka_acik then 'Halka açık şirket sermayesini azaltamaz.'
    when coalesce(oyun.yatirim_kredisi_borc(s.id), 0) > 0 then 'Şirketin kredi borcu var. Önce borç kapanmalı.'
    when exists (select 1 from oyun.sirket_konkordato c where c.sirket_id = s.id and c.durum = 'surec') then 'Şirket konkordato sürecinde.'
    when exists (select 1 from oyun.adliye_davalar d where d.durum = 'acik' and d.davali_kurum_tur = 'sirket' and d.davali_kurum_id = s.id::text) then 'Şirketin süren bir davası var.'
    when exists (select 1 from oyun.icra_haciz_yeni h where h.tur = 'sirket' and h.varlik_id = s.id and h.durum not in ('kalkti','satildi','iptal')) then 'Şirket payında haciz var.'
    when son > t - interval '30 days' then format('Sermaye 30 günde bir azaltılabilir. Sonraki tarih: %s.', to_char((son + interval '30 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI')) end;
  mx := floor(least(s.sermaye - enaz, s.kasa) / 1000) * 1000;
  if engel is null and mx < 10000 then engel := case when s.sermaye - enaz < 10000 then format('Bu tür şirketin sermayesi %s ₺ altına inemez.', oyun.tl(enaz)) else 'Kasada ortaklara dönecek kadar para yok.' end; end if;
  return jsonb_build_object('sermaye', s.sermaye, 'kasa', s.kasa, 'en_az', enaz, 'en_cok', greatest(0, mx), 'engel', engel, 'pasif_ortak', oyun.sirket_pasif_ortak(s.id));
end $f$;
create or replace function oyun.sermaye_iade_ode(p_id bigint, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare i oyun.sermaye_iade; s oyun.sirketler; x record; v numeric; top numeric := 0; enaz numeric; neden text;
begin
  select * into i from oyun.sermaye_iade where id = p_id for update; if i.durum <> 'bekliyor' then return; end if;
  select * into s from oyun.sirketler where id = i.sirket_id for update; enaz := coalesce((select min_sermaye from oyun.pazar_sektor where kod = s.sektor), 200000);
  neden := case when s.id is null or not s.aktif then 'şirket kapandı' when coalesce(oyun.yatirim_kredisi_borc(s.id), 0) > 0 then 'şirketin kredi borcu oluştu' when s.sermaye - i.tutar < enaz then 'sermaye alt sınırın altına iniyor'
    when s.kasa < i.tutar then 'kasada yeterli para yok' when exists (select 1 from oyun.sirket_konkordato c where c.sirket_id = s.id and c.durum = 'surec') then 'şirket konkordato sürecine girdi'
    when exists (select 1 from oyun.adliye_davalar d where d.durum = 'acik' and d.davali_kurum_tur = 'sirket' and d.davali_kurum_id = s.id::text) then 'şirkete dava açıldı' end;
  if neden is null then
    for x in select user_id, pay from oyun.sirket_ortaklari where sirket_id = s.id and pay > 0 order by pay desc, user_id loop
      v := floor(i.tutar * x.pay / 100); if v <= 0 then continue; end if; top := top + v;
      perform oyun.para_islem(x.user_id, v, 'sirket', format('%s sermaye iadesi (vergisiz)', s.ad), t);
      perform oyun.bildir(x.user_id, format('%s sermayesini azalttı. Payına düşen %s ₺ cüzdanına geçti.', s.ad, oyun.tl(v)), t);
    end loop;
    update oyun.sirketler set kasa = kasa - top, sermaye = sermaye - top, son_islem = t where id = s.id;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (s.id, t, -top, format('Sermaye azaltımı: ortaklara %s ₺ geri verildi, yeni sermaye %s ₺', oyun.tl(top), oyun.tl(s.sermaye - top)));
  else for x in select user_id from oyun.sirket_ortaklari where sirket_id = i.sirket_id loop perform oyun.bildir(x.user_id, format('%s sermaye iadesi yapılamadı: %s.', s.ad, neden), t); end loop; end if;
  update oyun.sermaye_iade set durum = case when neden is null then 'odendi' else 'iptal' end, sonuc = coalesce(neden, oyun.tl(top) || ' ₺ ödendi'), sonuc_at = t where id = i.id;
end $f$;

select oyun_yonetim.yama('public.genel_kurul_ac(bigint,text,jsonb)', $a$ else raise exception 'Geçersiz önerge türü.'; end if;$a$,
$b$ elsif p_tur = 'sermaye_azalt' then /*SERMAYE_AZALT*/
 v_borc := round(coalesce((p_veri->>'tutar')::numeric, 0));
 if oyun.sermaye_azalt_bilgi(s.id, t)->>'engel' is not null then raise exception '%', oyun.sermaye_azalt_bilgi(s.id, t)->>'engel'; end if;
 v_dagit := (oyun.sermaye_azalt_bilgi(s.id, t)->>'en_cok')::numeric;
 if v_borc < 10000 or v_borc > v_dagit then raise exception 'Sermaye en az 10.000 ₺, en çok % ₺ azaltılabilir.', oyun.tl(v_dagit); end if;
 p_veri := jsonb_build_object('tutar', v_borc);
 baslik := format('Sermaye %s ₺ azaltılsın, para ortaklara dönsün', oyun.tl(v_borc));
 else raise exception 'Geçersiz önerge türü.'; end if;$b$);
select oyun_yonetim.yama('public.genel_kurul_ac(bigint,text,jsonb)', $a$t, t + interval '24 hours') returning id into v_id;$a$,
$b$t, t + case when p_tur in ('tasfiye','sermaye_azalt') and oyun.sirket_pasif_ortak(s.id) > 0 then interval '72 hours' else interval '24 hours' end) returning id into v_id; /*PASIF_72*/$b$);
select oyun_yonetim.yama('public.genel_kurul_ac(bigint,text,jsonb)', $a$(%s). 24 saat içinde oy ver.', s.ad, baslik, p.kad), t);$a$,
$b$(%s). %s saat içinde oy ver.', s.ad, baslik, p.kad, case when p_tur in ('tasfiye','sermaye_azalt') and oyun.sirket_pasif_ortak(s.id) > 0 then 72 else 24 end), t);$b$);
select oyun_yonetim.yama('oyun.genel_kurul_kapat(bigint,boolean)', $a$ if k.evet > esik or (k.tur = 'tasfiye' and k.evet >= esik) then karar := 'kabul';$a$,
$b$ /*GIRMEYEN_ORTAK_14*/ if k.tur not in ('tasfiye') then v_tek := oyun.kurul_sayilan_pay(k.id); end if;
 if k.tur not in ('tasfiye','sermaye_azalt') and v_tek < 100 and k.evet * 2 > v_tek then karar := 'kabul';
 elsif k.tur not in ('tasfiye','sermaye_azalt') and v_tek < 100 and k.hayir * 2 >= v_tek then karar := 'ret';
 elsif k.evet > esik or (k.tur = 'tasfiye' and k.evet >= esik) then karar := 'kabul';$b$);
select oyun_yonetim.yama('oyun.genel_kurul_kapat(bigint,boolean)', $a$ karar := case when k.katilim >= 25 and k.evet > k.hayir then 'kabul' else 'ret' end;$a$, $b$ karar := case when k.tur = 'sermaye_azalt' then case when k.evet * 2 > v_tek then 'kabul' else 'ret' end when k.katilim * 100 / v_tek >= 25 and k.evet > k.hayir then 'kabul' else 'ret' end;$b$);
select oyun_yonetim.yama('oyun.genel_kurul_kapat(bigint,boolean)', $a$ elsif k.tur = 'tasfiye' then$a$, $b$ elsif k.tur = 'sermaye_azalt' then /*SERMAYE_AZALT*/
 if oyun.sermaye_azalt_bilgi(s.id, t)->>'engel' is not null then karar := 'ret'; k.sonuc := oyun.sermaye_azalt_bilgi(s.id, t)->>'engel';
 else insert into oyun.sermaye_iade(sirket_id, kurul_id, tutar, karar_at, odeme_at) values (s.id, k.id, (k.veri->>'tutar')::numeric, t, t + interval '48 hours') on conflict do nothing;
 k.sonuc := format('%s ₺, 48 saat sonra (%s) ortaklara payları oranında ödenecek.', oyun.tl((k.veri->>'tutar')::numeric), to_char((t + interval '48 hours') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')); end if;
 elsif k.tur = 'tasfiye' then$b$);

/* ================= 6 · KASAYA PARA KOYANIN PAYI ARTAR =================
   Para cüzdandan çıkar, 48 saat bekler. Öteki (son 14 günde girmiş) ortakların payının yarısından fazlası kabul ederse kasaya girer ve pay, şirketin o anki değerine göre büyür. */
create table if not exists oyun.pay_artis(id bigint generated always as identity primary key, sirket_id bigint not null references oyun.sirketler(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, tutar numeric(18,2) not null check (tutar > 0),
  zaman timestamptz not null, bit timestamptz not null, durum text not null default 'acik' check (durum in ('acik','kabul','ret','geri')), eski_pay numeric, yeni_pay numeric, sonuc text, sonuc_at timestamptz);
create unique index if not exists pay_artis_tek on oyun.pay_artis(sirket_id) where durum = 'acik'; create index if not exists pay_artis_kisi on oyun.pay_artis(user_id);
create table if not exists oyun.pay_artis_oy(artis_id bigint not null references oyun.pay_artis(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, oy boolean not null, zaman timestamptz not null, primary key (artis_id, user_id));
create index if not exists pay_artis_oy_kisi on oyun.pay_artis_oy(user_id);
alter table oyun.pay_artis enable row level security; alter table oyun.pay_artis_oy enable row level security; revoke all on oyun.pay_artis, oyun.pay_artis_oy from public, anon, authenticated;
create or replace function oyun.pay_artis_hesap(p_sirket bigint, u uuid, m numeric) returns numeric language sql stable set search_path = '' as $f$
  select round((o.pay / 100 * d.v + m) / (d.v + m) * 100, 4) from oyun.sirket_ortaklari o, lateral (select greatest(10000, oyun.sirket_deger(p_sirket)) v) d where o.sirket_id = p_sirket and o.user_id = u $f$;
create or replace function oyun.pay_artis_kapat(p_id bigint, p_zorla boolean, t timestamptz) returns text language plpgsql security definer set search_path = '' as $f$
declare a oyun.pay_artis; s oyun.sirketler; aktif numeric; ev numeric; ha numeric; eski numeric; yeni numeric; karar text; neden text; x record;
begin
  select * into a from oyun.pay_artis where id = p_id for update; if a.durum <> 'acik' then return a.durum; end if;
  select * into s from oyun.sirketler where id = a.sirket_id for update; select pay into eski from oyun.sirket_ortaklari where sirket_id = s.id and user_id = a.user_id for update;
  select coalesce(sum(o.pay) filter (where p.son_gorulme > t - interval '14 days' or v.oy is not null), 0), coalesce(sum(o.pay) filter (where v.oy), 0), coalesce(sum(o.pay) filter (where not v.oy), 0) into aktif, ev, ha
    from oyun.sirket_ortaklari o join oyun.profiller p on p.id = o.user_id left join oyun.pay_artis_oy v on v.artis_id = a.id and v.user_id = o.user_id where o.sirket_id = s.id and o.user_id <> a.user_id;
  if not s.aktif or eski is null then karar := 'geri'; neden := 'şirket ya da ortaklık sona erdi';
  elsif ev * 2 > aktif then karar := 'kabul'; elsif ha * 2 >= aktif and ha > 0 then karar := 'ret'; neden := 'ortaklar kabul etmedi';
  elsif p_zorla or a.bit <= t then if aktif = 0 then karar := 'kabul'; else karar := 'ret'; neden := '48 saatte yeterli kabul çıkmadı'; end if; else return 'acik'; end if;
  if karar = 'kabul' and s.sermaye + a.tutar > 100000000 then karar := 'geri'; neden := 'şirket sermayesi üst sınırı aşıyor'; end if;
  if karar = 'kabul' then
    begin
      yeni := oyun.pay_artis_hesap(s.id, a.user_id, a.tutar);
      update oyun.sirket_ortaklari set pay = round(pay * (100 - yeni) / (100 - eski), 4) where sirket_id = s.id and user_id <> a.user_id;
      update oyun.sirket_ortaklari set pay = 100 - (select sum(o.pay) from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id <> a.user_id) where sirket_id = s.id and user_id = a.user_id returning pay into yeni;
      if oyun.sirket_sahibi(s.id) = a.user_id and not exists (select 1 from oyun.profiller where id = a.user_id and yonetici) and (select count(*) from oyun.sirketler q where q.aktif and coalesce(oyun.sirket_sahibi(q.id), q.kurucu) = a.user_id) > oyun.tf('slot_' || oyun.statum(a.user_id))::int then
        raise exception 'şirket hakkın dolu, bu payla şirketin sahibi olurdun'; end if;
      update oyun.sirketler set kasa = kasa + a.tutar, sermaye = sermaye + a.tutar, son_islem = t where id = s.id;
      insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (s.id, t, a.tutar, format('Ortak %s kasaya %s ₺ koydu; payı %%%s oldu (önce %%%s).', oyun.kad(a.user_id), oyun.tl(a.tutar), round(yeni, 2), round(eski, 2)));
    exception when others then karar := 'geri'; neden := sqlerrm; end;
  end if;
  if karar <> 'kabul' then perform oyun.para_islem(a.user_id, a.tutar, 'sirket', format('%s: kasaya konan para geri döndü (%s)', s.ad, neden), t); end if;
  update oyun.pay_artis set durum = karar, eski_pay = eski, yeni_pay = case when karar = 'kabul' then yeni end, sonuc = neden, sonuc_at = t where id = a.id;
  for x in select user_id from oyun.sirket_ortaklari where sirket_id = s.id loop
    perform oyun.bildir(x.user_id, case when karar = 'kabul' then format('%s: %s kasaya %s ₺ koydu, payı %%%s oldu. Öteki ortakların payı aynı oranda küçüldü, şirketin değeri büyüdü.', s.ad, oyun.kad(a.user_id), oyun.tl(a.tutar), replace(round(yeni, 2)::text, '.', ','))
      else format('%s: %s adlı ortağın pay artışı olmadı (%s). Parası cüzdanına döndü.', s.ad, oyun.kad(a.user_id), neden) end, t); end loop;
  return karar;
end $f$;
create or replace function public.pay_artis_bilgi(p_sirket bigint, p_tutar numeric default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; benim numeric; a oyun.pay_artis; t timestamptz := oyun.simdi();
begin
  select * into s from oyun.sirketler where id = p_sirket; select pay into benim from oyun.sirket_ortaklari where sirket_id = p_sirket and user_id = p.id; if benim is null then raise exception 'Bu şirketin ortağı değilsin.'; end if;
  select * into a from oyun.pay_artis where sirket_id = p_sirket and durum = 'acik' and bit > t;
  return jsonb_build_object('pay', benim, 'deger', oyun.sirket_deger(s.id), 'olur', benim < 100 and s.sektor <> 'banka' and not s.halka_acik, 'neden', case when benim >= 100 then 'Şirketin tamamı zaten senin.' when s.sektor = 'banka' or s.halka_acik then 'Banka ve halka açık şirketlerde pay borsadan alınır.' end,
    'yeni_pay', case when p_tutar > 0 then oyun.pay_artis_hesap(s.id, p.id, p_tutar) end, 'azalt', oyun.sermaye_azalt_bilgi(s.id, t),
    'iade', (select jsonb_build_object('tutar', i.tutar, 'odeme', i.odeme_at) from oyun.sermaye_iade i where i.sirket_id = s.id and i.durum = 'bekliyor' limit 1),
    'acik', case when a.id is not null then jsonb_build_object('id', a.id, 'kim', oyun.kad(a.user_id), 'benim', a.user_id = p.id, 'tutar', a.tutar, 'bit', a.bit, 'yeni_pay', oyun.pay_artis_hesap(s.id, a.user_id, a.tutar), 'oyum', (select oy from oyun.pay_artis_oy v where v.artis_id = a.id and v.user_id = p.id)) end);
end $f$;
create or replace function public.pay_artis_ac(p_sirket bigint, p_tutar numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; benim numeric; t timestamptz := oyun.simdi(); v bigint; x record; yeni numeric;
begin
  perform pg_advisory_xact_lock(98763, hashtext(p_sirket::text)); select * into s from oyun.sirketler where id = p_sirket and aktif for update; if s.id is null then raise exception 'Şirket bulunamadı.'; end if;
  select pay into benim from oyun.sirket_ortaklari where sirket_id = s.id and user_id = p.id; if coalesce(benim, 0) <= 0 then raise exception 'Bu şirketin ortağı değilsin.'; end if;
  if benim >= 100 or s.sektor = 'banka' or s.halka_acik then raise exception 'Bu şirkette pay bu yolla büyütülemez.'; end if;
  if p_tutar is null or p_tutar <> round(p_tutar) or p_tutar < 10000 or p_tutar > 10000000 or s.sermaye + p_tutar > 100000000 then raise exception 'Tutar 10.000 ile 10.000.000 ₺ arasında tam sayı olmalı.'; end if;
  if exists (select 1 from oyun.pay_artis where sirket_id = s.id and durum = 'acik') then raise exception 'Bu şirkette oylanan bir pay artışı zaten var.'; end if;
  if (select count(*) from oyun.pay_artis where sirket_id = s.id and user_id = p.id and zaman > t - interval '7 days') >= 3 then raise exception 'Aynı şirkete haftada en çok 3 kez teklif açabilirsin.'; end if;
  if oyun.kredi_ozkaynak_engel(p.id, p_tutar, 'pay artışı') is not null then raise exception '%', oyun.kredi_ozkaynak_engel(p.id, p_tutar, 'pay artışı'); end if;
  yeni := oyun.pay_artis_hesap(s.id, p.id, p_tutar);
  if not p.yonetici and oyun.sirket_sahibi(s.id) <> p.id and yeni >= (select max(o.pay) from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id <> p.id) * (100 - yeni) / (100 - benim)
     and (select count(*) from oyun.sirketler q where q.aktif and coalesce(oyun.sirket_sahibi(q.id), q.kurucu) = p.id) >= oyun.tf('slot_' || oyun.statum(p.id))::int then
    raise exception 'Bu payla şirketin en büyük ortağı olursun, ama şirket hakkın dolu. Daha küçük bir tutar dene.'; end if;
  perform oyun.para_islem(p.id, -p_tutar, 'sirket', format('%s: kasaya konacak para, ortakların kararını bekliyor', s.ad), t);
  insert into oyun.pay_artis(sirket_id, user_id, tutar, zaman, bit) values (s.id, p.id, p_tutar, t, t + interval '48 hours') returning id into v;
  for x in select user_id from oyun.sirket_ortaklari where sirket_id = s.id and user_id <> p.id loop
    perform oyun.bildir(x.user_id, format('%s, %s kasasına %s ₺ koyup payını %%%s yapmak istiyor. 48 saat içinde oy ver: Şirketlerim › Para.', p.kad, s.ad, oyun.tl(p_tutar), replace(round(yeni, 2)::text, '.', ',')), t); end loop;
  return public.pay_artis_bilgi(s.id);
end $f$;
create or replace function public.pay_artis_oyla(p_id bigint, p_oy boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); a oyun.pay_artis; t timestamptz := oyun.simdi();
begin
  select * into a from oyun.pay_artis where id = p_id; if a.id is null or a.durum <> 'acik' or a.bit <= t then raise exception 'Bu oylama bitmiş.'; end if;
  if a.user_id = p.id or not exists (select 1 from oyun.sirket_ortaklari where sirket_id = a.sirket_id and user_id = p.id and pay > 0) then raise exception 'Bu teklife öteki ortaklar oy verir.'; end if;
  insert into oyun.pay_artis_oy(artis_id, user_id, oy, zaman) values (a.id, p.id, p_oy, t) on conflict (artis_id, user_id) do update set oy = excluded.oy, zaman = excluded.zaman;
  return jsonb_build_object('durum', oyun.pay_artis_kapat(a.id, false, t));
end $f$;

/* ================= 26 · DERNEKTEN PARTİYE YARDIM ================= */
create table if not exists oyun.dernek_parti_yardim(id bigint generated always as identity primary key, dernek_id bigint not null references oyun.dernekler(id) on delete cascade, parti_id bigint not null references oyun.partiler(id) on delete cascade, tutar numeric(18,2) not null check (tutar > 0),
  oneren uuid references oyun.profiller(id) on delete set null, zaman timestamptz not null, bit timestamptz not null, durum text not null default 'acik' check (durum in ('acik','kabul','ret')), sonuc text, sonuc_at timestamptz);
create unique index if not exists dernek_parti_yardim_tek on oyun.dernek_parti_yardim(dernek_id) where durum = 'acik'; create index if not exists dernek_parti_yardim_p on oyun.dernek_parti_yardim(parti_id); create index if not exists dernek_parti_yardim_d on oyun.dernek_parti_yardim(dernek_id, zaman desc);
create table if not exists oyun.dernek_parti_yardim_oy(yardim_id bigint not null references oyun.dernek_parti_yardim(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, oy boolean not null, zaman timestamptz not null, primary key (yardim_id, user_id));
create index if not exists dernek_parti_yardim_oy_k on oyun.dernek_parti_yardim_oy(user_id);
alter table oyun.dernek_parti_yardim enable row level security; alter table oyun.dernek_parti_yardim_oy enable row level security; revoke all on oyun.dernek_parti_yardim, oyun.dernek_parti_yardim_oy from public, anon, authenticated;
create or replace function oyun.dernek_yardim_engel(p_dernek bigint, t timestamptz) returns text language sql stable set search_path = '' as $f$
  select case when d.id is null or d.kapali then 'Dernek bulunamadı.' when d.kurulus > t - interval '14 days' then 'Dernek en az 14 günlük olmalı.' when (select count(*) from oyun.dernek_uyeler where dernek_id = d.id) < 10 then 'Dernekte en az 10 üye olmalı.'
    when (select count(*) from oyun.dernek_uyeler where dernek_id = d.id and rol in ('baskan','yonetim')) < 3 then 'Yönetim kurulunda başkanla birlikte en az 3 kişi olmalı.'
    when exists (select 1 from oyun.secimler s where s.durum = 'bekliyor' and s.tur in ('mv','cb','cb2','bel','mv_ara') and coalesce(s.sonuc ->> 'iptal', '') = '' and s.oy_bas < t + interval '48 hours' and s.oy_bit > t) then 'Seçime 48 saatten az kala partiye yardım yapılamaz.' end
  from (select 1) q left join oyun.dernekler d on d.id = p_dernek $f$;
create or replace function oyun.dernek_yardim_kalan(p_dernek bigint, t timestamptz) returns numeric language sql stable set search_path = '' as $f$
  select greatest(0, floor(least(50000, (d.kasa + coalesce(y.v, 0)) * 0.10) - coalesce(y.v, 0))) from oyun.dernekler d, lateral (select sum(tutar) v from oyun.dernek_parti_yardim x where x.dernek_id = d.id and x.durum = 'kabul' and x.sonuc_at > t - interval '7 days') y where d.id = p_dernek $f$;
create or replace function oyun.dernek_yardim_kapat(p_id bigint, t timestamptz) returns text language plpgsql security definer set search_path = '' as $f$
declare y oyun.dernek_parti_yardim; d oyun.dernekler; pa oyun.partiler; n int; ev int; ha int; karar text; neden text;
begin
  select * into y from oyun.dernek_parti_yardim where id = p_id for update; if y.durum <> 'acik' then return y.durum; end if;
  select * into d from oyun.dernekler where id = y.dernek_id for update; select * into pa from oyun.partiler where id = y.parti_id for update;
  select count(*), count(*) filter (where v.oy), count(*) filter (where not v.oy) into n, ev, ha from oyun.dernek_uyeler u left join oyun.dernek_parti_yardim_oy v on v.yardim_id = y.id and v.user_id = u.user_id where u.dernek_id = d.id and u.rol in ('baskan','yonetim');
  if ev * 2 > n and ev >= 2 then karar := 'kabul'; elsif ha * 2 >= n then karar := 'ret'; neden := 'Kurul kabul etmedi'; elsif y.bit <= t then karar := 'ret'; neden := 'Süre içinde yeterli oy çıkmadı'; else return 'acik'; end if;
  if karar = 'kabul' then neden := oyun.dernek_yardim_engel(d.id, t); if neden is null and (pa.id is null or pa.kapali) then neden := 'Parti kapanmış'; end if; if neden is null and (y.tutar > oyun.dernek_yardim_kalan(d.id, t) or d.kasa < y.tutar) then neden := 'Haftalık sınır ya da kasa yetmiyor'; end if;
    if neden is not null then karar := 'ret'; end if; end if;
  if karar = 'kabul' then
    update oyun.dernekler set kasa = kasa - y.tutar where id = d.id; insert into oyun.dernek_hareket(dernek_id, zaman, tutar, tur, aciklama, user_id) values (d.id, t, -y.tutar, 'parti_yardim', format('%s partisine yardım (yönetim kurulu kararı)', pa.kisa), y.oneren);
    update oyun.partiler set kasa = kasa + y.tutar where id = pa.id; insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (pa.id, t, y.tutar, format('%s derneğinin yardımı', d.ad), 'bagis');
    perform oyun.olay('parti', format('%s derneği, %s partisine %s ₺ yardım yaptı.', d.ad, pa.kisa, oyun.tl(y.tutar)), null, pa.id, t);
    perform oyun.masak_ekle('parti_harcama', y.oneren, pa.gb, pa.id, y.tutar, format('%s derneği, yönetim kurulu kararıyla %s partisine %s ₺ yardım yaptı.', d.ad, pa.kisa, oyun.tl(y.tutar)));
    if pa.gb is not null then perform oyun.bildir(pa.gb, format('%s derneği partine %s ₺ yardım yaptı. Para parti kasasında.', d.ad, oyun.tl(y.tutar)), t); end if;
  end if;
  update oyun.dernek_parti_yardim set durum = karar, sonuc = neden, sonuc_at = t where id = y.id;
  if y.oneren is not null then perform oyun.bildir(y.oneren, format('%s derneğinin %s partisine %s ₺ yardım önerisi %s.', d.ad, pa.kisa, oyun.tl(y.tutar), case when karar = 'kabul' then 'kabul edildi' else 'reddedildi: ' || lower(neden) end), t); end if;
  return karar;
end $f$;
create or replace function public.dernek_yardim_durum(p_dernek bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k boolean := exists (select 1 from oyun.dernek_uyeler where dernek_id = p_dernek and user_id = p.id and rol in ('baskan','yonetim'));
begin
  return jsonb_build_object('kurul', k, 'engel', oyun.dernek_yardim_engel(p_dernek, t), 'kalan', oyun.dernek_yardim_kalan(p_dernek, t), 'partiler', case when k then (select jsonb_agg(jsonb_build_object('id', id, 'ad', ad, 'kisa', kisa) order by kisa) from oyun.partiler where not kapali) end,
    'liste', coalesce((select jsonb_agg(jsonb_build_object('id', y.id, 'parti', (select kisa from oyun.partiler where id = y.parti_id), 'tutar', y.tutar, 'oneren', oyun.gorunen_ad(y.oneren), 'zaman', y.zaman, 'bit', y.bit, 'durum', y.durum, 'sonuc', y.sonuc,
      'evet', (select count(*) from oyun.dernek_parti_yardim_oy where yardim_id = y.id and oy), 'kurul', (select count(*) from oyun.dernek_uyeler where dernek_id = p_dernek and rol in ('baskan','yonetim')), 'oyum', (select oy from oyun.dernek_parti_yardim_oy where yardim_id = y.id and user_id = p.id)) order by y.id desc)
      from (select * from oyun.dernek_parti_yardim where dernek_id = p_dernek order by id desc limit 10) y), '[]'::jsonb));
end $f$;
create or replace function public.dernek_yardim_oner(p_dernek bigint, p_parti bigint, p_tutar numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; pa oyun.partiler; v bigint; x record; e text;
begin
  select * into d from oyun.dernekler where id = p_dernek for update; select * into pa from oyun.partiler where id = p_parti and not kapali;
  if not exists (select 1 from oyun.dernek_uyeler where dernek_id = d.id and user_id = p.id and rol in ('baskan','yonetim')) then raise exception 'Yardımı yönetim kurulu üyeleri önerir.'; end if;
  e := oyun.dernek_yardim_engel(d.id, t); if e is not null then raise exception '%', e; end if; if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  if exists (select 1 from oyun.dernek_parti_yardim where dernek_id = d.id and durum = 'acik') then raise exception 'Oylanan bir yardım önerisi zaten var.'; end if;
  if p_tutar is null or p_tutar <> round(p_tutar) or p_tutar < 1000 or p_tutar > oyun.dernek_yardim_kalan(d.id, t) then raise exception 'Yardım en az 1.000 ₺, bu hafta en çok % ₺ olabilir.', oyun.tl(oyun.dernek_yardim_kalan(d.id, t)); end if;
  insert into oyun.dernek_parti_yardim(dernek_id, parti_id, tutar, oneren, zaman, bit) values (d.id, pa.id, p_tutar, p.id, t, t + interval '48 hours') returning id into v;
  insert into oyun.dernek_parti_yardim_oy(yardim_id, user_id, oy, zaman) values (v, p.id, true, t);
  for x in select user_id from oyun.dernek_uyeler where dernek_id = d.id and rol in ('baskan','yonetim') and user_id <> p.id loop
    perform oyun.bildir(x.user_id, format('%s yönetim kurulu oyluyor: %s partisine %s ₺ yardım. 48 saat içinde oy ver (Dernekler › %s).', d.ad, pa.kisa, oyun.tl(p_tutar), d.ad), t); end loop;
  return public.dernek_yardim_durum(d.id);
end $f$;
create or replace function public.dernek_yardim_oy(p_id bigint, p_oy boolean) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); y oyun.dernek_parti_yardim; t timestamptz := oyun.simdi();
begin
  select * into y from oyun.dernek_parti_yardim where id = p_id; if y.id is null or y.durum <> 'acik' or y.bit <= t then raise exception 'Bu oylama bitmiş.'; end if;
  if not exists (select 1 from oyun.dernek_uyeler where dernek_id = y.dernek_id and user_id = p.id and rol in ('baskan','yonetim')) then raise exception 'Yalnız yönetim kurulu oy verir.'; end if;
  insert into oyun.dernek_parti_yardim_oy(yardim_id, user_id, oy, zaman) values (y.id, p.id, p_oy, t) on conflict (yardim_id, user_id) do update set oy = excluded.oy, zaman = excluded.zaman;
  perform oyun.dernek_yardim_kapat(y.id, t); return public.dernek_yardim_durum(y.dernek_id);
end $f$;

/* ================= 31 · MİTİNG OTOBÜSÜNÜ ULAŞIM ŞİRKETLERİ KALDIRIR =================
   Otobüs bugünkü gibi hemen kalkar ve ücreti ödenir. O ücret için 30 dakika teklif toplanır; en ucuz teklif kazanır, aradaki fark ödeyene hemen döner,
   kazananın parası miting başlayınca şirkete geçer. Teklif yoksa her şey eskisi gibidir. Miting iptal olursa eski iade kuralı çalışır (fark düşülerek). */
create table if not exists oyun.otobus_ihale(id bigint generated always as identity primary key, miting_id bigint not null references oyun.mitingler(id) on delete cascade, kaynak_il smallint not null, adet integer not null, tavan numeric(18,2) not null, zaman timestamptz not null, bit timestamptz not null,
  durum text not null default 'acik' check (durum in ('acik','verildi','bos','odendi')), sirket_id bigint references oyun.sirketler(id) on delete set null, fiyat numeric(18,2), odeme_at timestamptz);
create index if not exists otobus_ihale_miting on oyun.otobus_ihale(miting_id); create index if not exists otobus_ihale_sirket on oyun.otobus_ihale(sirket_id, odeme_at); create index if not exists otobus_ihale_acik on oyun.otobus_ihale(durum, bit) where durum in ('acik','verildi');
create table if not exists oyun.otobus_teklif(ihale_id bigint not null references oyun.otobus_ihale(id) on delete cascade, sirket_id bigint not null references oyun.sirketler(id) on delete cascade, user_id uuid references oyun.profiller(id) on delete set null, fiyat numeric(18,2) not null check (fiyat > 0), zaman timestamptz not null, primary key (ihale_id, sirket_id));
create index if not exists otobus_teklif_s on oyun.otobus_teklif(sirket_id); create index if not exists otobus_teklif_u on oyun.otobus_teklif(user_id);
alter table oyun.otobus_ihale enable row level security; alter table oyun.otobus_teklif enable row level security; revoke all on oyun.otobus_ihale, oyun.otobus_teklif from public, anon, authenticated;
-- Partinin yöneticisi (genel başkan, yardımcı, miting sahibi) olan ortak varsa o şirket teklif veremez.
create or replace function oyun.otobus_iliskili(p_sirket bigint, p_miting bigint) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.mitingler m join oyun.sirket_ortaklari o on o.sirket_id = p_sirket and o.pay > 0 where m.id = p_miting and (o.user_id = m.user_id or exists (select 1 from oyun.partiler pa where pa.id = m.parti_id and pa.gb = o.user_id) or exists (select 1 from oyun.parti_gby g where g.parti_id = m.parti_id and g.user_id = o.user_id))) $f$;
create or replace function oyun.otobus_sinir_kalan(p_sirket bigint, t timestamptz) returns numeric language sql stable set search_path = '' as $f$
  select greatest(0, round(s.sermaye * oyun.kg_tavan_yuzde(s.id, oyun.sd_tavan_yuzde(s.sermaye, oyun.sd_ayar()), 0) / 100) - coalesce((select sum(i.fiyat) from oyun.otobus_ihale i where i.sirket_id = s.id and i.durum in ('verildi','odendi') and i.zaman > t - interval '7 days'), 0)) from oyun.sirketler s where s.id = p_sirket $f$;
create or replace function oyun.otobus_ihale_kapat(p_id bigint, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare i oyun.otobus_ihale; m oyun.mitingler; f record; o oyun.miting_otobus; fark numeric; n text;
begin
  select * into i from oyun.otobus_ihale where id = p_id for update; if i.durum <> 'acik' then return; end if; select * into m from oyun.mitingler where id = i.miting_id;
  select q.* into f from oyun.otobus_teklif q join oyun.sirketler s on s.id = q.sirket_id and s.aktif where q.ihale_id = i.id and not oyun.otobus_iliskili(q.sirket_id, i.miting_id) and q.fiyat <= oyun.otobus_sinir_kalan(q.sirket_id, t) order by q.fiyat, q.zaman limit 1;
  if f.sirket_id is null then update oyun.otobus_ihale set durum = 'bos' where id = i.id; return; end if;
  update oyun.otobus_ihale set durum = 'verildi', sirket_id = f.sirket_id, fiyat = f.fiyat where id = i.id; fark := i.tavan - f.fiyat;
  select * into o from oyun.miting_otobus where miting_id = i.miting_id and kaynak_il = i.kaynak_il for update; select ad into n from oyun.sirketler where id = f.sirket_id;
  if fark > 0 and o.id is not null then
    update oyun.miting_otobus set ucret = ucret - fark where id = o.id;
    if o.odeyen_kisi is not null then perform oyun.para_islem(o.odeyen_kisi, fark, 'miting', format('Otobüs ihalesi: %s daha ucuza taşıyor, fark iadesi', n), t);
    else update oyun.partiler set kasa = kasa + fark where id = o.parti_id; insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (o.parti_id, t, fark, format('Otobüs ihalesi: %s daha ucuza taşıyor, fark iadesi', n), 'miting'); end if;
  end if;
  if f.user_id is not null then perform oyun.bildir(f.user_id, format('%s miting otobüsü ihalesini kazandı: %s otobüs, %s ₺. Para miting başlayınca şirket kasasına geçer.', n, i.adet, oyun.tl(f.fiyat)), t); end if;
end $f$;
select oyun_yonetim.yama('public.miting_otobus_kaldir(bigint,integer,integer)', $a$ insert into oyun.bildirimler(user_id, zaman, metin)$a$, $b$ if m.bas > t + interval '35 minutes' then /*OTOBUS_IHALE*/
   insert into oyun.otobus_ihale(miting_id, kaynak_il, adet, tavan, zaman, bit) values (m.id, p_kaynak_il, p_adet, tut, t, t + interval '30 minutes');
   perform oyun.bildir(q.u, format('Miting otobüsü ihalesi: %s → %s, %s otobüs, en çok %s ₺. 30 dakika içinde şirketinden teklif ver.', kay_ad, hedef_ad, p_adet, oyun.tl(tut)), t)
     from (select distinct coalesce(s.yonetici, oyun.sirket_sahibi(s.id)) u from oyun.sirketler s where s.aktif and s.sektor = 'ulasim' and not oyun.otobus_iliskili(s.id, m.id) limit 200) q where q.u is not null;
 end if;
 insert into oyun.bildirimler(user_id, zaman, metin)$b$);
create or replace function public.otobus_ihaleler(p_sirket bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  if not oyun.sirket_yonetici_mi(p_sirket, p.id) or not exists (select 1 from oyun.sirketler where id = p_sirket and aktif and sektor = 'ulasim') then raise exception 'İhaleleri ulaşım şirketinin yöneticisi görür.'; end if;
  return jsonb_build_object('kalan', oyun.otobus_sinir_kalan(p_sirket, t),
    'acik', coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'nereden', (select ad from oyun.iller where id = i.kaynak_il), 'nereye', (select ad from oyun.iller where id = m.il_id), 'parti', (select kisa from oyun.partiler where id = m.parti_id), 'adet', i.adet, 'tavan', i.tavan, 'bit', i.bit,
        'teklif', (select count(*) from oyun.otobus_teklif q where q.ihale_id = i.id), 'benim', (select fiyat from oyun.otobus_teklif q where q.ihale_id = i.id and q.sirket_id = p_sirket), 'iliskili', oyun.otobus_iliskili(p_sirket, m.id)) order by i.bit)
      from oyun.otobus_ihale i join oyun.mitingler m on m.id = i.miting_id where i.durum = 'acik' and i.bit > t), '[]'::jsonb),
    'kazanilan', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'nereden', (select ad from oyun.iller where id = q.kaynak_il), 'nereye', (select ad from oyun.iller where id = q.il_id), 'fiyat', q.fiyat, 'odendi', q.durum = 'odendi', 'bas', q.bas) order by q.id desc)
      from (select i.*, m.il_id, m.bas from oyun.otobus_ihale i join oyun.mitingler m on m.id = i.miting_id where i.sirket_id = p_sirket order by i.id desc limit 10) q), '[]'::jsonb));
end $f$;
create or replace function public.otobus_teklif_ver(p_ihale bigint, p_sirket bigint, p_fiyat numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); i oyun.otobus_ihale; t timestamptz := oyun.simdi();
begin
  select * into i from oyun.otobus_ihale where id = p_ihale for share; if i.id is null or i.durum <> 'acik' or i.bit <= t then raise exception 'Bu ihale kapandı.'; end if;
  if not oyun.sirket_yonetici_mi(p_sirket, p.id) or not exists (select 1 from oyun.sirketler where id = p_sirket and aktif and sektor = 'ulasim') then raise exception 'Teklifi ulaşım şirketinin yöneticisi verir.'; end if;
  if oyun.otobus_iliskili(p_sirket, i.miting_id) then raise exception 'Ortaklarından biri bu partinin yönetiminde olduğu için teklif veremezsin.'; end if;
  if p_fiyat is null or p_fiyat <> round(p_fiyat) or p_fiyat < 100 or p_fiyat > i.tavan then raise exception 'Teklif 100 ile % ₺ arasında olmalı.', oyun.tl(i.tavan); end if;
  if p_fiyat > oyun.otobus_sinir_kalan(p_sirket, t) then raise exception 'Şirketin haftalık kazanç sınırına ulaştı. Kalan: % ₺.', oyun.tl(oyun.otobus_sinir_kalan(p_sirket, t)); end if;
  insert into oyun.otobus_teklif(ihale_id, sirket_id, user_id, fiyat, zaman) values (i.id, p_sirket, p.id, p_fiyat, t) on conflict (ihale_id, sirket_id) do update set fiyat = excluded.fiyat, user_id = excluded.user_id, zaman = excluded.zaman;
  return public.otobus_ihaleler(p_sirket);
end $f$;

/* ================= 52 · TELEVİZYONA REYTİNGE GÖRE GELİR ================= */
create table if not exists oyun.tv_reyting_odeme(hafta date not null, kanal_id bigint not null references oyun.tv_kanal(id) on delete cascade, gecerli integer not null, sira integer, izlenme_tutar numeric not null, pay_tutar numeric not null, tutar numeric not null, zaman timestamptz not null, primary key (hafta, kanal_id));
create index if not exists tv_reyting_odeme_k on oyun.tv_reyting_odeme(kanal_id, hafta desc); alter table oyun.tv_reyting_odeme enable row level security; revoke all on oyun.tv_reyting_odeme from public, anon, authenticated;
create index if not exists tv_program_bitis_ix on oyun.tv_program((coalesce(gercek_bit, bit))) where durum = 'bitti';
create or replace function oyun.tv_reyting_gelir(p_bas timestamptz, p_bit timestamptz) returns table(kanal_id bigint, gecerli integer, sira integer, izlenme_tutar numeric, pay_tutar numeric, tutar numeric) language sql stable security definer set search_path = '' as $f$
  /* Geçerli izlenme: en az 3 dakika. Kanal sahibi, sunucu, konuk ve onlarla aynı cihazdakiler sayılmaz; aynı programda aynı cihazdan yalnız biri sayılır. */
  with pr as (select x.id, x.kanal_id, x.sunucu, k.sahip from oyun.tv_program x join oyun.tv_kanal k on k.id = x.kanal_id where x.durum = 'bitti' and coalesce(x.gercek_bit, x.bit) >= p_bas and coalesce(x.gercek_bit, x.bit) < p_bit),
  iz as (select pr.*, z.user_id from oyun.tv_izleyici z join pr on pr.id = z.program_id where z.son - z.ilk >= interval '3 minutes' and z.user_id is distinct from pr.sahip and z.user_id is distinct from pr.sunucu and not exists (select 1 from oyun.tv_konuk q where q.program_id = pr.id and q.user_id = z.user_id)),
  bag as materialized (select u.user_id, b.b from (select distinct user_id from iz) u cross join lateral oyun.bagli_hesaplar(u.user_id) b(b)),
  g as (select iz.kanal_id, count(*)::int n from iz where not exists (select 1 from bag where bag.user_id = iz.user_id and (bag.b in (iz.sahip, iz.sunucu) or exists (select 1 from oyun.tv_konuk q where q.program_id = iz.id and q.user_id = bag.b) or (bag.b < iz.user_id and exists (select 1 from iz i2 where i2.id = iz.id and i2.user_id = bag.b)))) group by iz.kanal_id),
  s as (select g.*, case when g.n >= 20 then row_number() over (order by (g.n >= 20) desc, g.n desc, g.kanal_id)::int end sr from g)
  select s.kanal_id, s.n, case when s.sr <= 5 then s.sr end, s.n * 150.0, q.p, least(150000, s.n * 150.0 + q.p) from s, lateral (select coalesce((array[60000, 40000, 25000, 15000, 10000])[s.sr], 0)::numeric p) q $f$;
create or replace function oyun.tv_reyting_ode(t timestamptz) returns integer language plpgsql security definer set search_path = '' as $f$
declare h date := date_trunc('week', t at time zone 'Europe/Istanbul')::date; r record; n int := 0;
begin
  if (t at time zone 'Europe/Istanbul') < h + time '12:00' or h < date '2027-01-04' or exists (select 1 from oyun.ekonomi3_kayit where kod = 'tv_reyting_' || h) then return 0; end if;
  insert into oyun.ekonomi3_kayit(kod, deger) values ('tv_reyting_' || h, 1) on conflict (kod) do nothing; if not found then return 0; end if;
  for r in select x.*, k.ad, k.sahip from oyun.tv_reyting_gelir((h - 7)::timestamp at time zone 'Europe/Istanbul', h::timestamp at time zone 'Europe/Istanbul') x join oyun.tv_kanal k on k.id = x.kanal_id and k.aktif where x.tutar > 0 loop
    insert into oyun.tv_reyting_odeme values (h, r.kanal_id, r.gecerli, r.sira, r.izlenme_tutar, r.pay_tutar, r.tutar, t) on conflict do nothing; if not found then continue; end if;
    update oyun.tv_kanal set kasa = kasa + r.tutar where id = r.kanal_id; insert into oyun.tv_hareket(kanal_id, zaman, tutar, tur, aciklama) values (r.kanal_id, t, r.tutar, 'reyting', format('Reyting geliri: %s geçerli izlenme%s', r.gecerli, case when r.sira is not null then format(', haftanın %s. kanalı', r.sira) else '' end));
    if r.sahip is not null then perform oyun.bildir(r.sahip, format('%s geçen hafta %s geçerli izlenme aldı%s. %s ₺ reyting geliri kanal kasana yattı.', r.ad, r.gecerli, case when r.sira is not null then format(' ve %s. oldu', r.sira) else '' end, oyun.tl(r.tutar)), t); end if;
    n := n + 1; end loop;
  return n;
end $f$;
create or replace function public.tv_reyting_kazanc() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); h timestamptz := date_trunc('week', t at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul'; j jsonb;
begin
  j := oyun.onbellek_oku('tv_reyting_kazanc');
  if j is null then
    select coalesce(jsonb_agg(jsonb_build_object('kanal_id', x.kanal_id, 'ad', k.ad, 'gecerli', x.gecerli, 'sira', x.sira, 'tutar', x.tutar) order by x.gecerli desc), '[]'::jsonb) into j from oyun.tv_reyting_gelir(h, t + interval '1 second') x join oyun.tv_kanal k on k.id = x.kanal_id;
    j := jsonb_build_object('bu_hafta', j, 'odeme', h + interval '7 days 12 hours', 'son', coalesce((select jsonb_agg(jsonb_build_object('ad', k.ad, 'gecerli', o.gecerli, 'sira', o.sira, 'tutar', o.tutar) order by o.tutar desc) from oyun.tv_reyting_odeme o join oyun.tv_kanal k on k.id = o.kanal_id where o.hafta = (select max(hafta) from oyun.tv_reyting_odeme)), '[]'::jsonb));
    perform oyun.onbellek_yaz('tv_reyting_kazanc', j, interval '10 minutes');
  end if;
  return j;
end $f$;

/* ================= 63 · AJANSIN KENDİ ARAŞTIRMASI =================
   Bedel kasadan çıkar, katılım ödülleri bu bedelin havuzundan ödenir. Marka puanı ve iş sayısı kazandırmaz. */
alter table oyun.ajans_is add column if not exists kendi boolean not null default false;
create or replace function public.ajans_kendi_anket(p_sirket bigint, p_il integer default null) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.sirketler; a oyun.ajans; u numeric; v bigint; od numeric;
begin
  perform oyun.ajans_tick(); select * into s from oyun.sirketler where id = p_sirket and aktif for update; select * into a from oyun.ajans where sirket_id = p_sirket;
  if s.id is null or a.sirket_id is null then raise exception 'Ajans bulunamadı.'; end if; if not oyun.sirket_yonetici_mi(s.id, p.id) then raise exception 'Kendi araştırmasını ajansın yöneticisi başlatır.'; end if;
  if p_il is not null and not exists (select 1 from oyun.iller where id = p_il) then raise exception 'Geçersiz il.'; end if;
  if (select count(*) from oyun.ajans_is where sirket_id = s.id and kendi and bas > t - interval '7 days') >= 2 then raise exception 'Ajansın haftada en çok 2 kendi araştırmasını yapabilir.'; end if;
  perform oyun.ajans_yer_kontrol(s.id, 'anket', p_il::smallint); u := oyun.ajans_ucret(s.id, 'anket', p_il::smallint);
  if s.kasa < u then raise exception 'Araştırma için şirket kasasında % ₺ olmalı.', oyun.tl(u); end if;
  od := round((300 + 250 * a.kalite) * coalesce((select endeks from oyun.ulke where id = 1), 1));
  -- Havuz kasada bırakılır (ajans_anket_cevap ödülü kasadan öder); geri kalan bedel saha gideri olarak çıkar.
  update oyun.sirketler set kasa = kasa - (u - round(u * 0.4)) where id = s.id;
  insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (s.id, t, -(u - round(u * 0.4)), 'Kendi kamuoyu araştırmasının saha gideri', 0, u - round(u * 0.4), 0);
  insert into oyun.ajans_is(sirket_id, tur, il_id, kaynak, parti_id, veren, metin, ucret, kalite, odul, havuz, bas, bit, kendi) values (s.id, 'anket', p_il, 'kisi', null, p.id, null, u, a.kalite, od, round(u * 0.4), t, t + interval '24 hours', true) returning id into v;
  insert into oyun.bildirimler(user_id, zaman, metin) select id, t, format('%s kamuoyu araştırması yapıyor: tek soruyu cevapla, %s ₺ katılım ödülü kazan (Gündem).', s.ad, oyun.tl(od)) from oyun.profiller where (p_il is null or il_id = p_il) and id <> p.id and not coalesce(yasakli, false) and son_gorulme > t - interval '14 days';
  return oyun.ajans_is_json((select j from oyun.ajans_is j where id = v), p.id);
end $f$;
create or replace function public.ajans_kendi_bilgi(p_sirket bigint) returns jsonb language sql stable security definer set search_path = '' as $f$
  select jsonb_build_object('kalan', greatest(0, 2 - (select count(*) from oyun.ajans_is where sirket_id = p_sirket and kendi and bas > oyun.simdi() - interval '7 days')), 'il', oyun.ajans_ucret(p_sirket, 'anket', (select il_id from oyun.profiller where id = auth.uid())), 'il_id', (select il_id from oyun.profiller where id = auth.uid()),
    'il_ad', (select i.ad from oyun.profiller p join oyun.iller i on i.id = p.il_id where p.id = auth.uid()), 'turkiye', oyun.ajans_ucret(p_sirket, 'anket', null), 'liste', coalesce((select jsonb_agg(oyun.ajans_is_json(j, auth.uid()) order by j.id desc) from (select * from oyun.ajans_is where sirket_id = p_sirket and kendi order by id desc limit 6) j), '[]'::jsonb))
  where oyun.sirket_yonetici_mi(p_sirket, auth.uid()) $f$;
select oyun_yonetim.yama('oyun.ajans_tick()', $a$marka = least(100, marka + 1 + kalite) where sirket_id = k.sirket_id;$a$, $b$marka = least(100, marka + 1 + kalite) where sirket_id = k.sirket_id and not k.kendi; /*KENDI_ARASTIRMA*/$b$);
select oyun_yonetim.yama('public.ajans_anket_yayimla(bigint)', $a$ update oyun.ajans set marka = least(100, marka + 2) where sirket_id = k.sirket_id;$a$, $b$ update oyun.ajans set marka = least(100, marka + 2) where sirket_id = k.sirket_id and not k.kendi; /*KENDI_ARASTIRMA*/$b$);
select oyun_yonetim.yama('public.ajans_anket_yayimla(bigint)', $a$format('%s anketi (%s, %s kişi, hata payı ±%s): %s. Kararsız %%%s.',$a$, $b$format('%s' || case when k.kendi then ' kendi araştırmasını yayımladı' else ' anketi' end || ' (%s, %s kişi, hata payı ±%s): %s. Kararsız %%%s.',$b$);
select oyun_yonetim.yama('oyun.ajans_is_json(oyun.ajans_is,uuid)', $a$jsonb_build_object('id', j.id, 'tur', j.tur,$a$, $b$jsonb_build_object('id', j.id, 'kendi', j.kendi, 'tur', j.tur,$b$);

/* ================= 64 · DAİREYİ OYUNCUYA KİRALAMA =================
   Kira ilin haftalık kirasının %70-130'u; peşin haftalık, %8 vergi. Kiracılı daire kendiliğinden (NPC) kira getirmez, sözleşme bitince 7 gün sonra yeniden başlar. */
create table if not exists oyun.daire_ilan(bolum_id bigint primary key references oyun.eko_bolumler(id) on delete cascade, sahip uuid not null references oyun.profiller(id) on delete cascade, il_id smallint not null references oyun.iller(id), kira numeric(18,2) not null check (kira > 0), zaman timestamptz not null);
create index if not exists daire_ilan_il on oyun.daire_ilan(il_id, zaman desc); create index if not exists daire_ilan_sahip on oyun.daire_ilan(sahip);
create table if not exists oyun.daire_sozlesme(id bigint generated always as identity primary key, bolum_id bigint not null references oyun.eko_bolumler(id) on delete cascade, il_id smallint not null references oyun.iller(id), sahip uuid not null references oyun.profiller(id) on delete cascade, kiraci uuid not null references oyun.profiller(id) on delete cascade,
  kira numeric(18,2) not null, bas timestamptz not null, sonraki timestamptz not null, kacirilan integer not null default 0, odenen numeric not null default 0, bitis timestamptz, neden text);
create unique index if not exists daire_sozlesme_bolum on oyun.daire_sozlesme(bolum_id) where bitis is null; create unique index if not exists daire_sozlesme_kiraci on oyun.daire_sozlesme(kiraci) where bitis is null;
create index if not exists daire_sozlesme_sahip on oyun.daire_sozlesme(sahip); create index if not exists daire_sozlesme_sonraki on oyun.daire_sozlesme(sonraki) where bitis is null; create index if not exists daire_sozlesme_kiraci_t on oyun.daire_sozlesme(kiraci);
alter table oyun.daire_ilan enable row level security; alter table oyun.daire_sozlesme enable row level security; revoke all on oyun.daire_ilan, oyun.daire_sozlesme from public, anon, authenticated;
create or replace function oyun.daire_kira_al(d oyun.daire_sozlesme, t timestamptz) returns boolean language plpgsql security definer set search_path = '' as $f$
declare v numeric := round(d.kira * 0.08);
begin
  if coalesce((select para from oyun.cuzdan where user_id = d.kiraci), 0) < d.kira then return false; end if;
  perform oyun.para_islem(d.kiraci, -d.kira, 'kira', format('Ev kirası (%s, haftalık)', (select ad from oyun.iller where id = d.il_id)), t);
  perform oyun.para_islem(d.sahip, d.kira - v, 'kira', format('Daire #%s kirası: %s, vergi %s ₺', d.bolum_id, oyun.kad(d.kiraci), oyun.tl(v)), t, v);
  update oyun.ulke set hazine = hazine + v / oyun.pazar_tl_milyar() where id = 1; update oyun.eko_bolumler set kira_toplam = kira_toplam + d.kira - v where id = d.bolum_id; return true;
end $f$;
create or replace function oyun.daire_sozlesme_bitir(p_id bigint, p_neden text, t timestamptz) returns void language plpgsql security definer set search_path = '' as $f$
declare d oyun.daire_sozlesme; n text;
begin
  update oyun.daire_sozlesme set bitis = t, neden = p_neden where id = p_id and bitis is null returning * into d; if d.id is null then return; end if;
  update oyun.eko_bolumler set kira_sonraki = t + interval '7 days' where id = d.bolum_id and sahibi is not null;
  n := case p_neden when 'kiraci' then 'kiracı çıktı' when 'sahip' then 'ev sahibi sözleşmeyi bitirdi' when 'odenmedi' then 'kira iki kez ödenmedi' when 'satildi' then 'daire satıldı' else p_neden end;
  perform oyun.bildir(d.kiraci, format('%s ilindeki kira sözleşmen bitti: %s.', (select ad from oyun.iller where id = d.il_id), n), t); perform oyun.bildir(d.sahip, format('Daire #%s kira sözleşmesi bitti: %s. Daire kendiliğinden kira getirmeye devam eder.', d.bolum_id, n), t);
end $f$;
create or replace function oyun.tg_daire_sozlesme_sahip() returns trigger language plpgsql security definer set search_path = '' as $f$
begin
  if new.sahibi is distinct from old.sahibi then delete from oyun.daire_ilan where bolum_id = new.id; perform oyun.daire_sozlesme_bitir(x.id, 'satildi', oyun.simdi()) from oyun.daire_sozlesme x where x.bolum_id = new.id and x.bitis is null; end if; return null; end $f$;
drop trigger if exists daire_sozlesme_sahip on oyun.eko_bolumler; create trigger daire_sozlesme_sahip after update of sahibi on oyun.eko_bolumler for each row execute function oyun.tg_daire_sozlesme_sahip();
create or replace function public.daire_kira_panel(p_il integer default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); il smallint := coalesce(p_il, p.il_id); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object('il', il, 'il_ad', (select ad from oyun.iller where id = il), 'olagan', oyun.daire_haftalik_kira(il),
    'evim', (select jsonb_build_object('id', d.id, 'il', (select ad from oyun.iller where id = d.il_id), 'kira', d.kira, 'sonraki', d.sonraki, 'sahip', oyun.kad(d.sahip), 'kacirilan', d.kacirilan) from oyun.daire_sozlesme d where d.kiraci = p.id and d.bitis is null),
    'ilanlar', coalesce((select jsonb_agg(jsonb_build_object('id', q.bolum_id, 'm2', b.alan_m2, 'yapi', y.ad, 'kira', q.kira, 'sahip', oyun.kad(q.sahip), 'benim', q.sahip = p.id) order by q.kira) from (select * from oyun.daire_ilan where il_id = il order by kira limit 50) q join oyun.eko_bolumler b on b.id = q.bolum_id join oyun.eko_yapilar y on y.id = b.yapi_id), '[]'::jsonb),
    'iller', coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'ad', i.ad, 'n', c.n) order by i.ad) from (select il_id, count(*) n from oyun.daire_ilan group by il_id) c join oyun.iller i on i.id = c.il_id), '[]'::jsonb),
    'dairelerim', coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'il', (select ad from oyun.iller where id = q.il_id), 'yapi', q.ad, 'm2', q.alan_m2, 'olagan', oyun.daire_haftalik_kira(q.il_id), 'ilan', (select kira from oyun.daire_ilan where bolum_id = q.id),
        'sozlesme', (select jsonb_build_object('id', d.id, 'kiraci', oyun.kad(d.kiraci), 'kira', d.kira, 'sonraki', d.sonraki, 'odenen', d.odenen) from oyun.daire_sozlesme d where d.bolum_id = q.id and d.bitis is null)) order by q.id desc)
      from (select b.id, b.alan_m2, y.il_id, y.ad from oyun.eko_bolumler b join oyun.eko_yapilar y on y.id = b.yapi_id where b.sahibi = p.id and b.tur = 'daire' order by b.id desc limit 60) q), '[]'::jsonb));
end $f$;
create or replace function public.daire_ilan_ver(p_daire bigint, p_kira numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b record; o numeric;
begin
  select q.id, q.sahibi, y.il_id into b from oyun.eko_bolumler q join oyun.eko_yapilar y on y.id = q.yapi_id where q.id = p_daire and q.tur = 'daire' for update of q;
  if b.id is null or b.sahibi is distinct from p.id then raise exception 'Bu daire senin değil.'; end if;
  if p_kira is null then delete from oyun.daire_ilan where bolum_id = b.id; return public.daire_kira_panel(b.il_id); end if;
  if exists (select 1 from oyun.daire_sozlesme where bolum_id = b.id and bitis is null) then raise exception 'Bu dairede kiracı var.'; end if;
  o := oyun.daire_haftalik_kira(b.il_id); if coalesce(o, 0) <= 0 then raise exception 'Bu ilin kirası şu an hesaplanamıyor.'; end if; if p_kira <> round(p_kira) or p_kira < ceil(o * 0.7) or p_kira > floor(o * 1.3) then raise exception 'Haftalık kira % ile % ₺ arasında olmalı.', oyun.tl(ceil(o * 0.7)), oyun.tl(floor(o * 1.3)); end if;
  insert into oyun.daire_ilan(bolum_id, sahip, il_id, kira, zaman) values (b.id, p.id, b.il_id, p_kira, t) on conflict (bolum_id) do update set kira = excluded.kira, sahip = excluded.sahip, zaman = excluded.zaman;
  return public.daire_kira_panel(b.il_id);
end $f$;
create or replace function public.daire_kirala(p_daire bigint, p_kira numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); i oyun.daire_ilan; d oyun.daire_sozlesme;
begin
  perform pg_advisory_xact_lock(74122, hashtext(p.id::text)); select * into i from oyun.daire_ilan where bolum_id = p_daire for update; if i.bolum_id is null then raise exception 'Bu ilan kalkmış.'; end if;
  if i.kira <> p_kira then raise exception 'Kira değişmiş: % ₺. İlana yeniden bak.', oyun.tl(i.kira); end if; if i.sahip = p.id then raise exception 'Kendi daireni kiralayamazsın.'; end if;
  if exists (select 1 from oyun.daire_sozlesme where kiraci = p.id and bitis is null) then raise exception 'Zaten bir evin var. Önce ondan çıkmalısın.'; end if;
  if exists (select 1 from oyun.bagli_hesaplar(p.id) x where x = i.sahip) then raise exception 'Aynı cihazdaki hesaplar birbirine ev kiralayamaz.'; end if;
  insert into oyun.daire_sozlesme(bolum_id, il_id, sahip, kiraci, kira, bas, sonraki, odenen) values (i.bolum_id, i.il_id, i.sahip, p.id, i.kira, t, t + interval '7 days', i.kira) returning * into d;
  if not oyun.daire_kira_al(d, t) then raise exception 'İlk haftanın kirası için cüzdanında % ₺ olmalı.', oyun.tl(i.kira); end if;
  delete from oyun.daire_ilan where bolum_id = i.bolum_id; perform oyun.bildir(i.sahip, format('%s, Daire #%s için kiracın oldu. İlk hafta kirası %s ₺ yattı.', p.kad, i.bolum_id, oyun.tl(i.kira)), t);
  return public.daire_kira_panel(i.il_id);
end $f$;
create or replace function public.daire_sozlesme_birak(p_id bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); d oyun.daire_sozlesme;
begin
  select * into d from oyun.daire_sozlesme where id = p_id and bitis is null and p.id in (kiraci, sahip) for update; if d.id is null then raise exception 'Sözleşme bulunamadı.'; end if;
  perform oyun.daire_sozlesme_bitir(d.id, case when d.kiraci = p.id then 'kiraci' else 'sahip' end, oyun.simdi()); return public.daire_kira_panel(d.il_id);
end $f$;
select oyun_yonetim.yama('oyun.daire_kira_tick()', $a$ brut := oyun.daire_haftalik_kira(r.il_id);$a$, $b$ if exists (select 1 from oyun.daire_sozlesme ds where ds.bolum_id = r.id and ds.bitis is null) then update oyun.eko_bolumler set kira_sonraki = t + interval '7 days' where id = r.id; continue; end if; /*OYUNCU_KIRACI*/
 brut := oyun.daire_haftalik_kira(r.il_id);$b$);
select oyun_yonetim.yama('oyun.gelir_hesap(uuid,timestamptz)', $a$gecim_ind := least(60, oyun.bonus(p.il_id, 'gecim', t));$a$, $b$gecim_ind := least(60, oyun.bonus(p.il_id, 'gecim', t) + case when exists (select 1 from oyun.daire_sozlesme ds where ds.kiraci = p.id and ds.bitis is null) then 20 else 0 end); /*EV_KIRASI_20*/$b$);
select oyun_yonetim.yama('public.oyuncu_kart(text)', $a$ 'borclu', oyun.takipte(h.id),$a$, $b$ 'evi', (select i2.ad from oyun.daire_sozlesme ds join oyun.iller i2 on i2.id = ds.il_id where ds.kiraci = h.id and ds.bitis is null), 'borclu', oyun.takipte(h.id),$b$);

/* ================= DAKİKALIK İŞ ================= */
create or replace function oyun.oneri_tick() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); r record; n int := 0; d oyun.daire_sozlesme;
begin
  if not pg_try_advisory_xact_lock(74130) then return '{"mesgul":true}'::jsonb; end if;
  for r in select 'para' k, id from (select id from oyun.bekleyen_para where durum = 'bekliyor' and son <= t order by id limit 200) a union all select 'pay', id from oyun.pay_artis where durum = 'acik' and bit <= t
    union all select 'iade', id from oyun.sermaye_iade where durum = 'bekliyor' and odeme_at <= t union all select 'dernek', id from oyun.dernek_parti_yardim where durum = 'acik' and bit <= t
    union all select 'ihale', id from (select id from oyun.otobus_ihale where durum = 'acik' and bit <= t order by id limit 200) b union all select 'odeme', i.id from oyun.otobus_ihale i join oyun.mitingler m on m.id = i.miting_id where i.durum = 'verildi' and m.bas <= t
    union all select 'kira', id from (select id from oyun.daire_sozlesme where bitis is null and sonraki <= t order by sonraki limit 200) c loop
    begin
      case r.k when 'para' then perform oyun.bp_iade(r.id, 'doldu', t); when 'pay' then perform oyun.pay_artis_kapat(r.id, true, t); when 'iade' then perform oyun.sermaye_iade_ode(r.id, t); when 'dernek' then perform oyun.dernek_yardim_kapat(r.id, t); when 'ihale' then perform oyun.otobus_ihale_kapat(r.id, t);
        when 'odeme' then
          update oyun.sirketler s set kasa = s.kasa + i.fiyat from oyun.otobus_ihale i where i.id = r.id and s.id = i.sirket_id;
          insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) select i.sirket_id, t, i.fiyat, format('Miting otobüsü seferi: %s otobüs', i.adet), i.fiyat, 0, 0 from oyun.otobus_ihale i where i.id = r.id and i.sirket_id is not null;
          update oyun.otobus_ihale set durum = 'odendi', odeme_at = t where id = r.id;
        when 'kira' then
          select * into d from oyun.daire_sozlesme where id = r.id for update;
          if oyun.daire_kira_al(d, t) then update oyun.daire_sozlesme set sonraki = greatest(d.sonraki, t - interval '1 day') + interval '7 days', kacirilan = 0, odenen = odenen + d.kira where id = d.id;
          elsif d.kacirilan >= 1 then perform oyun.daire_sozlesme_bitir(d.id, 'odenmedi', t);
          else update oyun.daire_sozlesme set kacirilan = 1, sonraki = t + interval '24 hours' where id = d.id; perform oyun.bildir(d.kiraci, format('Ev kiran (%s ₺) ödenemedi, cüzdanında yeterli para yok. 24 saat içinde para koymazsan sözleşmen biter.', oyun.tl(d.kira)), t); end if;
      end case; n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('oneri_tick', sqlerrm, r.k || ' ' || r.id); end;
  end loop;
  return jsonb_build_object('is', n, 'tv', oyun.tv_reyting_ode(t));
end $f$;

do $y$ declare r record; begin
  for r in select p.oid::regprocedure f, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace where (n.nspname = 'public' and p.proname in ('gelen_paralarim','gelen_para_yanit','pay_artis_bilgi','pay_artis_ac','pay_artis_oyla','dernek_yardim_durum','dernek_yardim_oner','dernek_yardim_oy',
     'otobus_ihaleler','otobus_teklif_ver','tv_reyting_kazanc','ajans_kendi_anket','ajans_kendi_bilgi','daire_kira_panel','daire_ilan_ver','daire_kirala','daire_sozlesme_birak'))
     or (n.nspname = 'oyun' and p.proname in ('bp_esik','bp_ac','bp_yatir','bp_iade','kurul_sayilan_pay','sirket_pasif_ortak','sermaye_azalt_bilgi','sermaye_iade_ode','pay_artis_hesap','pay_artis_kapat','dernek_yardim_engel','dernek_yardim_kalan','dernek_yardim_kapat','otobus_iliskili','otobus_sinir_kalan','otobus_ihale_kapat',
     'tv_reyting_gelir','tv_reyting_ode','daire_kira_al','daire_sozlesme_bitir','tg_daire_sozlesme_sahip','oneri_tick')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f); if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.f); end if;
  end loop;
  if exists (select 1 from pg_extension where extname = 'pg_cron') then execute $c$select cron.schedule('oneri-paketi', '* * * * *', 'select oyun.oneri_tick()')$c$; end if;
end $y$;
