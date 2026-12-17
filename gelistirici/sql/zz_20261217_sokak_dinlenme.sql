-- 2026.12.17-4 · SOKAK DİNLENME KURALLARI (Ercan: "Uygula canlıya al")
-- 1) İl dinlenmesi: ildeki eylem BİTTİKTEN sonra il_cooldown_saat (168 = 7 gün) yeni eylem çağrısı açılamaz.
-- 2) Kuruluş dinlenmesi: açan parti/derneğin eylemi BİTTİKTEN sonra kurulus_dinlenme_saat (120 = 5 gün) yeni çağrı yok;
--    kuruluşun aynı anda en çok 1 açık çağrısı ya da eylemi olur.
-- 3) Ülke nefes arası: biten eylemin yeri ulke_nefes_saat (12) boyunca dolu sayılır; sıradaki çağrı ondan sonra başlar.
-- Kural başlangıcından (dinlenme_baslangic) önce açılmış çağrılar eski kurallarla başlar.
-- Oyuncu verisi değişmez; yalnız ayar sütunu + fonksiyon.

insert into bakim.fonksiyon_yedek(zaman,aciklama,ad,tanim)
select now(),'2026-12-17 sokak dinlenme kuralları öncesi',p.oid::regprocedure::text,pg_get_functiondef(p.oid)
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where (n.nspname='public' and p.proname in ('sokak_cagri_ac','sokak_org_baslat','sokak_denge_panel'))
   or (n.nspname='oyun' and p.proname='sokak_sira_islet');

alter table oyun.sokak_eylem_ayar add column if not exists kurulus_dinlenme_saat integer not null default 120;
alter table oyun.sokak_eylem_ayar add column if not exists ulke_nefes_saat integer not null default 12;
alter table oyun.sokak_eylem_ayar add column if not exists dinlenme_baslangic timestamptz;
update oyun.sokak_eylem_ayar set il_cooldown_saat=168, dinlenme_baslangic=coalesce(dinlenme_baslangic,oyun.simdi()) where id=1;

-- Biten ama nefes süresi dolmamış eylemler yer tutar.
create or replace function oyun.sokak_dolu_yer()
 returns integer language sql stable security definer set search_path to ''
as $f$
 select (select count(*) from oyun.sokak_eylem e where e.durum='aktif' and e.bitis>oyun.simdi())::int
      + (select count(*) from oyun.sokak_eylem e
          where not (e.durum='aktif' and e.bitis>oyun.simdi())
            and coalesce(e.kapandi,e.bitis)<=oyun.simdi()
            and coalesce(e.kapandi,e.bitis)>oyun.simdi()-make_interval(hours=>(select ulke_nefes_saat from oyun.sokak_eylem_ayar where id=1)))::int
$f$;

-- Nefes yüzünden doluysa ilk yerin açılacağı an; yer boşsa ya da yerler süren eylemlerle doluysa null.
create or replace function oyun.sokak_nefes_bitis()
 returns timestamptz language plpgsql stable security definer set search_path to ''
as $f$
declare a oyun.sokak_eylem_ayar; t timestamptz:=oyun.simdi(); aktif int;
begin
 select * into a from oyun.sokak_eylem_ayar where id=1;
 select count(*) into aktif from oyun.sokak_eylem e where e.durum='aktif' and e.bitis>t;
 if aktif>=a.ulke_es_zamanli_ust_sinir or oyun.sokak_dolu_yer()<a.ulke_es_zamanli_ust_sinir then return null; end if;
 return (select min(coalesce(e.kapandi,e.bitis))+make_interval(hours=>a.ulke_nefes_saat) from oyun.sokak_eylem e
          where not (e.durum='aktif' and e.bitis>t) and coalesce(e.kapandi,e.bitis)<=t
            and coalesce(e.kapandi,e.bitis)>t-make_interval(hours=>a.ulke_nefes_saat));
end $f$;

-- Çağrı kural başlangıcından önce açıldıysa eski kurallar geçerli.
create or replace function oyun.sokak_eski_cagri(p_cagri bigint)
 returns boolean language sql stable security definer set search_path to ''
as $f$
 select coalesce((select c.acilis<a.dinlenme_baslangic from oyun.sokak_cagri c, oyun.sokak_eylem_ayar a where c.id=p_cagri and a.id=1),false)
$f$;

-- İl ve kuruluş dinlenmesi. Engel yoksa null, varsa oyuncuya gösterilecek açıklama.
create or replace function oyun.sokak_dinlenme_engel(p_il integer, p_kaynak text, p_kaynak_id bigint, p_cagri bigint default null)
 returns text language plpgsql stable security definer set search_path to ''
as $f$
declare a oyun.sokak_eylem_ayar; t timestamptz:=oyun.simdi(); son timestamptz;
begin
 select * into a from oyun.sokak_eylem_ayar where id=1;
 if exists(select 1 from oyun.sokak_eylem e where e.il_id=p_il and e.durum='aktif' and e.bitis>t) then
  return 'Bu ilde süren bir eylem var.';
 end if;
 select max(coalesce(e.kapandi,e.bitis)) into son from oyun.sokak_eylem e where e.il_id=p_il and not (e.durum='aktif' and e.bitis>t);
 if son is not null and son>t-make_interval(hours=>a.il_cooldown_saat) then
  return format('Bu ildeki son eylem %s tarihinde bitti. Eylem biten il %s gün dinlenir; bu ilde yeni eylem çağrısı %s tarihinden sonra açılabilir.',
   to_char(son at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI'), round(a.il_cooldown_saat/24.0),
   to_char((son+make_interval(hours=>a.il_cooldown_saat)) at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI'));
 end if;
 if exists(select 1 from oyun.sokak_eylem e where e.org_tur=p_kaynak and e.org_id=p_kaynak_id and e.durum='aktif' and e.bitis>t) then
  return 'Kuruluşunun süren bir eylemi var. Bir parti ya da dernek aynı anda tek eylem yürütebilir.';
 end if;
 if exists(select 1 from oyun.sokak_cagri c where c.kaynak=p_kaynak and c.kaynak_id=p_kaynak_id and c.durum in ('imza','hazir') and c.id is distinct from p_cagri) then
  return 'Kuruluşunun açık bir eylem çağrısı var. Bir parti ya da derneğin aynı anda tek çağrısı olabilir.';
 end if;
 select max(coalesce(e.kapandi,e.bitis)) into son from oyun.sokak_eylem e where e.org_tur=p_kaynak and e.org_id=p_kaynak_id and not (e.durum='aktif' and e.bitis>t);
 if son is not null and son>t-make_interval(hours=>a.kurulus_dinlenme_saat) then
  return format('Kuruluşunun son eylemi %s tarihinde bitti. Eylemi biten parti ya da dernek %s gün yeni eylem çağrısı açamaz; %s tarihinden sonra açabilirsin.',
   to_char(son at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI'), round(a.kurulus_dinlenme_saat/24.0),
   to_char((son+make_interval(hours=>a.kurulus_dinlenme_saat)) at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI'));
 end if;
 return null;
end $f$;

-- Çağrı açılırken: boşuna imza toplanmasın.
select oyun.sokak_yama_uygula('public.sokak_cagri_ac(integer,text,text,text,bigint)'::regprocedure,
 ' insert into oyun.sokak_cagri(il_id,acan,kaynak,kaynak_id,talep,gerekce,depozito,acilis,bitis)',
 ' if oyun.sokak_dinlenme_engel(p_il,p_kaynak,p_kaynak_id) is not null then raise exception ''%'', oyun.sokak_dinlenme_engel(p_il,p_kaynak,p_kaynak_id); end if; -- dinlenme_20261217
 insert into oyun.sokak_cagri(il_id,acan,kaynak,kaynak_id,talep,gerekce,depozito,acilis,bitis)');

-- Eylem başlarken: nefes arası + kuruluş dinlenmesi (yeni çağrılar için).
select oyun.sokak_yama_uygula((select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname='sokak_org_baslat'),
 ' if (select count(*) from oyun.sokak_eylem where durum=''aktif'' and bitis>t)>=a.ulke_es_zamanli_ust_sinir then raise exception ''Ülke eşzamanlı eylem sınırı dolu'';end if;',
 ' if (select count(*) from oyun.sokak_eylem where durum=''aktif'' and bitis>t)>=a.ulke_es_zamanli_ust_sinir then raise exception ''Ülke eşzamanlı eylem sınırı dolu'';end if;
 if not oyun.sokak_eski_cagri(nullif(current_setting(''oyun.cagri_id'',true),'''')::bigint) then -- dinlenme_20261217
  if oyun.sokak_dolu_yer()>=a.ulke_es_zamanli_ust_sinir then
   raise exception ''Ülke nefes arasında: bir eylem bitince boşalan yer % saat sonra açılır (%). Sıran gelince eylem kendiliğinden başlar.'', a.ulke_nefes_saat, coalesce(to_char(oyun.sokak_nefes_bitis() at time zone ''Europe/Istanbul'',''DD.MM HH24:MI''),''yakında'');
  end if;
  if oyun.sokak_dinlenme_engel(p_il,p_kaynak,oid,nullif(current_setting(''oyun.cagri_id'',true),'''')::bigint) is not null then
   raise exception ''%'', oyun.sokak_dinlenme_engel(p_il,p_kaynak,oid,nullif(current_setting(''oyun.cagri_id'',true),'''')::bigint);
  end if;
 end if;');

-- Sıra: yeni çağrılar nefes arasını bekler; bu bir hata değil, sıradır.
create or replace function oyun.sokak_sira_islet()
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare t timestamptz:=oyun.simdi(); a oyun.sokak_eylem_ayar; c oyun.sokak_cagri; bos int; n int:=0; sira int:=0; v jsonb; msg text; err text; basladi boolean; nb timestamptz;
begin
 select * into a from oyun.sokak_eylem_ayar where id=1;
 if not coalesce(a.aktif,false) then return 0; end if;
 for c in select cc.* from oyun.sokak_cagri cc where cc.durum='hazir'
   order by (select max(i.zaman) from oyun.sokak_cagri_imza i where i.cagri_id=cc.id), cc.id loop
  if oyun.sokak_eski_cagri(c.id) then
   bos:=a.ulke_es_zamanli_ust_sinir-(select count(*) from oyun.sokak_eylem e where e.durum='aktif' and e.bitis>t);
  else
   bos:=a.ulke_es_zamanli_ust_sinir-oyun.sokak_dolu_yer();
  end if;
  if bos>0 then
   update oyun.sokak_cagri set bitis=greatest(bitis,t+interval '15 minutes') where id=c.id returning * into c;
   basladi:=false;
   begin
    v:=oyun.sokak_cagri_baslat(c);
    basladi:=true;
   exception when others then
    err:=sqlerrm;
   end;
   if basladi then n:=n+1; else
    if c.hata is distinct from err then
     insert into oyun.bildirimler(user_id,zaman,metin) values(c.acan,t,
      format('%s eylem çağrın imzaları tamamladı ama şu an başlatılamıyor. Sebep: %s Engel kalkınca eylem kendiliğinden başlayacak; 72 saat içinde başlayamazsa depozito kuruluş kasasına iade edilir.',
       coalesce((select ad from oyun.iller where id=c.il_id),'İl'), err));
    end if;
    update oyun.sokak_cagri set hata=err where id=c.id;
   end if;
   continue;
  end if;
  sira:=sira+1;
  nb:=case when oyun.sokak_eski_cagri(c.id) then null else oyun.sokak_nefes_bitis() end;
  msg:=format('Sırada %s. Ülkede aynı anda en çok %s eylem olabiliyor; bir eylem bitince boşalan yer %s saat sonra açılır%s. Sıran gelince eylemin kendiliğinden başlar.',
   sira,a.ulke_es_zamanli_ust_sinir,a.ulke_nefes_saat,
   case when nb is not null then ' (ilk yer '||to_char(nb at time zone 'Europe/Istanbul','DD.MM HH24:MI')||' civarı)' else '' end);
  if c.hata is distinct from msg then
   update oyun.sokak_cagri set hata=msg where id=c.id;
   if coalesce(c.hata,'') not like 'Sırada %' then
    insert into oyun.bildirimler(user_id,zaman,metin) values(c.acan,t,
     format('İmzalar tamamlandı. %s eylem çağrın sıraya alındı (sırada %s.). Ülkede aynı anda en çok %s eylem olabiliyor ve biten eylemin yeri %s saat sonra açılıyor; sıran gelince eylem kendiliğinden başlayacak, bir şey yapmana gerek yok.',
      coalesce((select ad from oyun.iller where id=c.il_id),'İl'),sira,a.ulke_es_zamanli_ust_sinir,a.ulke_nefes_saat));
   end if;
  end if;
 end loop;
 return n;
end $function$;

-- Panel: yeni ayarlar ekranda okunabilsin.
select oyun.sokak_yama_uygula('public.sokak_denge_panel()'::regprocedure,
 '''saatlik_yuzde'',a.saatlik_yuzde),',
 '''saatlik_yuzde'',a.saatlik_yuzde,''il_dinlenme_saat'',(select il_cooldown_saat from oyun.sokak_eylem_ayar where id=1),''kurulus_dinlenme_saat'',(select kurulus_dinlenme_saat from oyun.sokak_eylem_ayar where id=1),''ulke_nefes_saat'',(select ulke_nefes_saat from oyun.sokak_eylem_ayar where id=1),''ulke_sinir'',(select ulke_es_zamanli_ust_sinir from oyun.sokak_eylem_ayar where id=1),''dolu_yer'',oyun.sokak_dolu_yer(),''nefes_bitis'',oyun.sokak_nefes_bitis()),');

revoke all on function oyun.sokak_dolu_yer(), oyun.sokak_nefes_bitis(), oyun.sokak_eski_cagri(bigint), oyun.sokak_dinlenme_engel(integer,text,bigint,bigint) from public, anon, authenticated;
