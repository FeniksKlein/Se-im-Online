-- 17.12.2026 · SOKAK: GÖZALTI 3 SAAT (avukatla 2), ÇEVİK KUVVET MÜDAHALESİ, 24 SAAT TEK EYLEM KURALI
-- CANLIDA: migration'lar sokak_gozalti_3saat_avukat_2saat, sokak_cevik_kuvvet_mudahalesi, sokak_cevik_tr_sayi_bicimi,
--   sokak_cevik_guc_etkisi, sokak_24saat_tek_eylem, sokak_24saat_tek_eylem_mesaj, sokak_24saat_ayni_eyleme_donus.
-- Bu dosya canlıdaki son tanımların dökümüdür (yeniden çalıştırılabilir; yıkıcı ifade yok).
-- Not: public.sokak_sert_islem (toplu sanal gözaltı 6 → 3 saat) yerinde metin değişimiyle güncellendi; tam tanım canlıda.

alter table oyun.sokak_eylem_ayar add column if not exists cevik_oran numeric not null default 1;
alter table oyun.sokak_eylem_ayar add column if not exists cevik_taban_kisi numeric not null default 1000;
create table if not exists oyun.sokak_cevik(
 id bigserial primary key, eylem_id bigint not null, yapan uuid not null, bedel numeric not null,
 eylem_kasasi numeric not null, kat numeric not null, yuzde integer not null, meydan integer not null,
 atilan integer not null, seviye_once numeric, seviye_sonra numeric, gerekce text, zaman timestamptz not null);
create index if not exists sokak_cevik_eylem_idx on oyun.sokak_cevik(eylem_id, zaman desc);
alter table oyun.sokak_cevik enable row level security;
create table if not exists oyun.sokak_katilim_kayit(
 id bigserial primary key, user_id uuid not null, eylem_id bigint not null, zaman timestamptz not null);
create index if not exists sokak_katilim_kayit_idx on oyun.sokak_katilim_kayit(user_id, zaman desc);
alter table oyun.sokak_katilim_kayit enable row level security;

CREATE OR REPLACE FUNCTION oyun.sokak_bireysel_katalog()
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 select jsonb_build_array(
  jsonb_build_object('tur','gozalti','ad','Gözaltı Dalgası','ikon','🚓','kat',2,'saat',3,
   'aciklama','İhtar saatinde meydanda kalanların %20''si (en az 1, en çok 25 kişi; önce eylemi başlatan) 3 saat gözaltına alınır (avukat savunmayı üstlenirse 2 saat). Bir meydanda 6 saatte bir uygulanabilir. Milletvekilleri (dokunulmazlık), zaten gözaltında olanlar ve son 12 saatte gözaltından çıkanlar alınmaz. Gözaltındakiler meydan gücüne sayılmaz; baro avukat gönderebilir, erken tahliye yalnız CB ya da İçişleri Bakanı.'),
  jsonb_build_object('tur','idari_ceza','ad','İdari Para Cezası','ikon','🧾','kat',1,'saat',0,
   'aciklama','2911 sayılı Toplantı ve Gösteri Yürüyüşleri Kanunu''na aykırılıktan, ihtar saatinde meydanda kalan her katılımcının cüzdanından %3 (en az 2.500 ₺, en çok 150.000 ₺) kesilir ve Hazine''ye gelir yazılır.'),
  jsonb_build_object('tur','seyahat','ad','İl Dışına Çıkış Yasağı','ikon','🛂','kat',1,'saat',48,
   'aciklama','İhtar saatinde meydanda kalan katılımcılar 48 saat il değiştiremez.'),
  jsonb_build_object('tur','teminat','ad','Mal Varlığına İhtiyati Tedbir','ikon','🏦','kat',2,'saat',72,
   'aciklama','Katılımcıların cüzdanındaki paranın %15''i (en çok 500.000 ₺) 72 saat bloke edilir; süre sonunda kendiliğinden iade edilir. Halk kazanırsa hemen iade.'),
  jsonb_build_object('tur','erisim','ad','Erişim Engeli','ikon','📵','kat',1.5,'saat',12,
   'aciklama','Katılımcılar 12 saat Kürsü''de paylaşım yapamaz. Meydan sohbeti açık kalır.'),
  jsonb_build_object('tur','disiplin','ad','Disiplin Soruşturması','ikon','📁','kat',1,'saat',0,
   'aciklama','Katılımcılar arasındaki kamu görevlileri (bakan, belediye başkanı, CB yardımcısı, vali, emniyet müdürü; milletvekili ve Cumhurbaşkanı hariç) 5 kıdem kaybeder; Cumhurbaşkanına rapor gider.')
 )
$function$
;

CREATE OR REPLACE FUNCTION public.sokak_butce_mudahale(p_eylem bigint, p_tutar numeric, p_gerekce text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); x oyun.sokak_eylem; a oyun.sokak_eylem_ayar; t timestamptz:=oyun.simdi();
 kasa numeric; oran numeric; birim numeric; kat numeric; yuzde integer; bedel numeric; n integer; hedef integer; v_atilan integer:=0;
 once numeric; sonra numeric; rec record; g integer; il_ad text; son timestamptz; kid bigint;
begin
 if u is null then raise exception 'Oturum gerekli';end if;
 if p_tutar is null or p_tutar::text in ('NaN','Infinity','-Infinity') or p_tutar<=0 or p_tutar<>round(p_tutar,2) then raise exception 'Geçerli TL tutarı girin';end if;
 if length(btrim(coalesce(p_gerekce,''))) not between 25 and 1500 then raise exception '25-1500 karakter somut gerekçe girin';end if;
 perform pg_advisory_xact_lock(781231,1);
 select * into a from oyun.sokak_eylem_ayar where id=1;
 if not a.aktif then raise exception 'Halk hareketleri kapalı';end if;
 select * into x from oyun.sokak_eylem where id=p_eylem for update;
 if x.id is null or x.durum<>'aktif' or x.bitis<=t then raise exception 'Aktif eylem gerekli';end if;
 if not (oyun.sokak_yonetebilir(u) or oyun.sokak_gozalti_yetkili(u,x.il_id)) then
  raise exception 'Çevik kuvvet müdahalesini Cumhurbaşkanı, İçişleri Bakanı, ilin valisi ya da vali yardımcısı başlatır';end if;
 if oyun.sokak_katilimci_mi(x.id,u,'muhalefet') then raise exception 'Bu eyleme katılımcısın; müdahale edemezsin';end if;
 if exists(select 1 from oyun.sokak_soz where eylem_id=x.id and durum='takip') then raise exception 'Uzlaşma sırasında müdahale yapılamaz';end if;
 if oyun.sokak_gozlemci_aktif(x.id) then raise exception 'Bağımsız gözlemci protokolü sürerken müdahale yapılamaz';end if;
 select max(zaman) into son from oyun.sokak_cevik where eylem_id=x.id;
 if son is not null and son>t-interval '2 hours' then
  raise exception 'Aynı eyleme 2 saatte bir çevik kuvvet müdahalesi yapılır; sonraki müdahale % saatinde',to_char((son+interval '2 hours') at time zone 'Europe/Istanbul','HH24:MI');end if;
 perform oyun.sokak_gorevli_ekle(x.id,u,true);
 g:=oyun.sokak_gorevli_sayi(x.id);
 if g<1 then raise exception 'Sahada gerçek görevli yok';end if;
 select count(*) into n from oyun.sokak_meydandakiler(x.id) m
  where not exists(select 1 from oyun.sokak_gozalti gz where gz.hedef=m and gz.eylem_id=x.id and gz.durum='aktif' and gz.bitis>t);
 if n<1 then raise exception 'Meydanda çıkarılacak eylemci yok';end if;
 kasa:=oyun.sokak_cevik_kasa(x.id);
 oran:=greatest(0.01,a.cevik_oran);
 birim:=kasa*oran;
 kat:=p_tutar/birim;
 if kat<3 then raise exception 'Çevik kuvvet müdahalesi için en az % TL gerekir (eylem kasası % TL''nin 3 katı). %%30''u çıkarmak için 3 kat, %%40 için 4 kat, %%50 için 5 kat',
  replace(to_char(ceil(birim*3),'FM999G999G999G999'),',','.'),replace(to_char(kasa,'FM999G999G999G999'),',','.'); end if;
 yuzde:=case when kat>=5 then 50 when kat>=4 then 40 else 30 end;
 bedel:=least(p_tutar, ceil(birim*5));
 perform oyun.bm_kasa_harca('icisleri',bedel/oyun.pazar_tl_milyar(),'gider','Çevik kuvvet müdahalesi: eylem #'||x.id||', '||bedel||' TL');
 once:=x.seviye;
 hedef:=ceil(n*yuzde/100.0)::int;
 insert into oyun.sokak_cevik(eylem_id,yapan,bedel,eylem_kasasi,kat,yuzde,meydan,atilan,gerekce,zaman)
  values(x.id,u,bedel,kasa,round(kat,2),yuzde,n,0,btrim(p_gerekce),t) returning id into kid;
 for rec in select m as uid from oyun.sokak_meydandakiler(x.id) m
   where not exists(select 1 from oyun.sokak_duzenleyenler(x.id) dz where dz.user_id=m)
     and not exists(select 1 from oyun.sokak_gozalti gz where gz.hedef=m and gz.eylem_id=x.id and gz.durum='aktif' and gz.bitis>t)
   order by random() limit hedef
 loop
  delete from oyun.sokak_eylem_destek where eylem_id=x.id and destekci_tur='oyuncu' and temsilci=rec.uid and destek_turu='katilim' and taraf='muhalefet';
  update oyun.sokak_taktik set bitis=t where eylem_id=x.id and user_id=rec.uid and bitis>t;
  delete from oyun.sokak_soz_oy where eylem_id=x.id and user_id=rec.uid and oy is null;
  insert into oyun.sokak_disari(eylem_id,user_id,tur,bitis) values(x.id,rec.uid,'cevik',t+interval '3 hours');
  perform oyun.bildir(rec.uid,'🛡️ Çevik Kuvvet Müdahalesi: eylem #'||x.id||' meydanından çıkarıldın. Bu eyleme '||to_char((t+interval '3 hours') at time zone 'Europe/Istanbul','HH24:MI')||' saatinden sonra yeniden katılabilirsin. Gözaltı değildir; diğer hakların sürer.');
  v_atilan:=v_atilan+1;
 end loop;
 insert into oyun.sokak_meydan_etki(eylem_id,tur,puan,bitis) values(x.id,'cevik',-(yuzde/2.0),t+interval '3 hours');
 update oyun.ulke set memnuniyet=greatest(0,memnuniyet-0.3) where id=1;
 update oyun.il_durum set memnuniyet=greatest(0,memnuniyet-1) where il_id=x.il_id;
 perform oyun.sokak_yenile(x.id);
 select seviye into sonra from oyun.sokak_eylem where id=x.id;
 update oyun.sokak_cevik set atilan=v_atilan, seviye_once=once, seviye_sonra=sonra where id=kid;
 il_ad:=(select ad from oyun.iller where id=x.il_id);
 perform oyun.sokak_duyur(x.id,format('🛡️ Çevik Kuvvet Müdahalesi · %s: hükümet %s TL harcadı (eylem kasasının %s katı). Meydandaki %s eylemciden %s kişi (%%%s) meydandan çıkarıldı; 3 saat bu eyleme dönemezler. Eylemi düzenleyenler çıkarılmaz. Eylem gücü %s → %s. Gerekçe: %s',
  il_ad, replace(to_char(bedel,'FM999G999G999G999'),',','.'), replace(to_char(round(kat,1),'FM990D0'),'.',','), n, v_atilan, yuzde, replace(coalesce(round(once,1),0)::text,'.',','), replace(coalesce(round(sonra,1),0)::text,'.',','), left(btrim(p_gerekce),300)));
 return jsonb_build_object('tamam',true,'bedel',bedel,'etki',round(greatest(0,coalesce(once,0)-coalesce(sonra,0)),1),'tepki',0,
  'atilan',v_atilan,'meydan',n,'yuzde',yuzde,'kat',round(kat,2),'eylem_kasasi',kasa,'gorevli',g);
end $function$
;

CREATE OR REPLACE FUNCTION oyun.sokak_cevik_kasa(e bigint)
 RETURNS numeric
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
 select greatest(
  coalesce((select muhalefet_fonu from oyun.sokak_eylem where id=e),0)+oyun.sokak_kaynak_toplam(e),
  (select count(*) from oyun.sokak_meydandakiler(e))*(select cevik_taban_kisi from oyun.sokak_eylem_ayar where id=1))
$function$
;

CREATE OR REPLACE FUNCTION oyun.sokak_disari_katilim_engel()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare b timestamptz; k oyun.sokak_katilim_kayit;
begin
 if new.destekci_tur='oyuncu' and new.taraf='muhalefet' and coalesce(new.destek_turu,'katilim')='katilim' then
  select max(d.bitis) into b from oyun.sokak_disari d where d.eylem_id=new.eylem_id and d.user_id=new.temsilci and d.bitis>oyun.simdi();
  if b is not null then
   raise exception 'Meydandan çıkarıldın; bu eyleme % saatinden sonra yeniden katılabilirsin', to_char(b at time zone 'Europe/Istanbul','HH24:MI');
  end if;
  -- 17.12.2026: bir eyleme katılan 24 saat yalnız o eyleme katılabilir (eylemi başlatan hariç)
  if new.temsilci is distinct from (select e.baslatan from oyun.sokak_eylem e where e.id=new.eylem_id)
     and not exists(select 1 from oyun.sokak_katilim_kayit s where s.user_id=new.temsilci and s.eylem_id=new.eylem_id and s.zaman>oyun.simdi()-interval '24 hours') then
   select * into k from oyun.sokak_katilim_kayit c
    where c.user_id=new.temsilci and c.eylem_id<>new.eylem_id and c.zaman>oyun.simdi()-interval '24 hours'
    order by c.zaman asc limit 1;
   if k.id is not null then
    raise exception 'Son 24 saatte % ilindeki #% numaralı eyleme katıldın. % saatine kadar yalnız o eyleme katılabilirsin',
     (select i.ad from oyun.sokak_eylem e join oyun.iller i on i.id=e.il_id where e.id=k.eylem_id), k.eylem_id, to_char((k.zaman+interval '24 hours') at time zone 'Europe/Istanbul','DD.MM HH24:MI');
   end if;
  end if;
 end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.sokak_finans_panel()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); a oyun.sokak_eylem_ayar;
begin
 if u is null then raise exception 'Oturum gerekli';end if;
 select * into a from oyun.sokak_eylem_ayar where id=1;
 return jsonb_build_object(
  'aktif',a.aktif,'mudahale_yetki',oyun.sokak_yonetebilir(u),'polis_hepsi',(oyun.sokak_polis_yetki_json(u)->'polis_hepsi'),'polis_iller',(oyun.sokak_polis_yetki_json(u)->'polis_iller'),'baslatma_bedeli',a.baslatma_bedeli,
  'icisleri_kasa_tl',case when oyun.sokak_yonetebilir(u) then
   (select kasa*oyun.pazar_tl_milyar() from oyun.bakanlik_kasa where kod='icisleri') else null end,
  'eylemler',coalesce((select jsonb_agg(jsonb_build_object(
   'id',e.id,'il',(select ad from oyun.iller where id=e.il_id),
   'kurulus',case when e.org_tur='dernek' then (select ad from oyun.dernekler where id=e.org_id) else (select ad from oyun.partiler where id=e.parti_id) end,
   'durum',e.durum,'bitis',e.bitis,'seviye',e.seviye,
   'muhalefet_fonu',e.muhalefet_fonu,'iktidar_fonu',e.iktidar_fonu,
   'fon_guc_puani',round(least(60,57*ln(1+e.muhalefet_fonu/greatest(1,a.baslatma_bedeli))/ln(21::numeric)),1),
   'mudahale_puani',oyun.sokak_karar_etki(e.id),
   'max_butce',greatest(a.baslatma_bedeli,ceil(oyun.sokak_cevik_kasa(e.id)*greatest(0.01,a.cevik_oran)*5)),'cevik_min',ceil(oyun.sokak_cevik_kasa(e.id)*greatest(0.01,a.cevik_oran)*3),'cevik_kasa',oyun.sokak_cevik_kasa(e.id),'cevik_gider',(select coalesce(sum(c.bedel),0) from oyun.sokak_cevik c where c.eylem_id=e.id),
   'harcanan',(select coalesce(sum(m.bedel),0) from oyun.sokak_butce_mudahale m where m.eylem_id=e.id),
   'polis_gider',(select coalesce(sum(p.bedel),0) from oyun.sokak_polis p where p.eylem_id=e.id),
   'karar_gider',(select coalesce(sum(k.bedel),0) from oyun.sokak_karar k where k.eylem_id=e.id),
   'mudahaleler',coalesce((select jsonb_agg(jsonb_build_object('zaman',m.zaman,'bedel',m.bedel,'etki',m.etki,'tepki',m.tepki,
    'durum',case when m.bitis>oyun.simdi() then 'aktif' when m.bitis+interval '12 hours'>oyun.simdi() then 'tepki' else 'bitti' end,
    'gerekce',m.gerekce) order by m.zaman desc) from oyun.sokak_butce_mudahale m where m.eylem_id=e.id),'[]'::jsonb) || coalesce((select jsonb_agg(jsonb_build_object('zaman',c.zaman,'bedel',c.bedel,'etki',greatest(0,coalesce(c.seviye_once,0)-coalesce(c.seviye_sonra,0)),'tepki',0,'durum','çevik kuvvet','gerekce','🛡️ Çevik Kuvvet: '||c.atilan||'/'||c.meydan||' kişi meydandan çıkarıldı · '||coalesce(c.gerekce,'')) order by c.zaman desc) from oyun.sokak_cevik c where c.eylem_id=e.id),'[]'::jsonb)
  ) order by e.baslangic desc) from (select * from oyun.sokak_eylem order by baslangic desc limit 40)e),'[]'::jsonb)
 );
end $function$
;

CREATE OR REPLACE FUNCTION oyun.sokak_gozalti_dalgasi(p_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare b oyun.sokak_bireysel; x oyun.sokak_eylem; t timestamptz:=oyun.simdi(); toplam integer; hedef integer; pid bigint; u uuid; n integer:=0; il_ad text; adlar text:='';
begin
 select * into b from oyun.sokak_bireysel where id=p_id for update;
 if b.id is null or b.durum<>'ihtar' then return; end if;
 select * into x from oyun.sokak_eylem where id=b.eylem_id;
 il_ad:=(select ad from oyun.iller where id=x.il_id);
 select count(*) into toplam from oyun.sokak_meydandakiler(x.id);
 hedef:=least(25,greatest(1,ceil(toplam*0.20)::int),oyun.sokak_gozalti_kalan());
 if not exists(select 1 from oyun.sokak_gozaltilabilir(x.id)) then
  update oyun.sokak_bireysel set durum='bos' where id=b.id;
  perform oyun.sokak_duyur(x.id,'🚓 Gözaltı dalgasının saati geldi ama meydanda gözaltına alınabilecek kimse kalmadı.');
  return;
 end if;
 insert into oyun.sokak_polis(eylem_id,yapan,seviye,gerekce,bedel,hedef_sayi,zaman,tepki,gorevli_sayi)
 values(x.id,b.yapan,'yuksek',b.gerekce,0,hedef,t,0,0) returning id into pid;
 for u in select g from oyun.sokak_gozaltilabilir(x.id) g order by (g=x.baslatan) desc, random() limit hedef loop
  insert into oyun.sokak_gozalti(polis_id,eylem_id,hedef,baslangic,bitis) values(pid,x.id,u,t,b.bitis);
  insert into oyun.sokak_bireysel_hedef(yaptirim_id,user_id,tur,tutar,bitis) values(b.id,u,'gozalti',0,b.bitis) on conflict do nothing;
  insert into oyun.bildirimler(user_id,zaman,metin) values(u,t,format('🚓 %s meydanındaki gözaltı dalgasında 3 saatliğine gözaltına alındın (bitiş %s; avukatın savunmayı üstlenirse 2 saate iner). Avukat çağırabilir ya da barodan müdafi isteyebilirsin; sohbetlere yalnız avukatınla yazabilirsin.',
   il_ad,to_char(least(b.bitis,t+interval '3 hours') at time zone 'Europe/Istanbul','DD.MM HH24:MI')));
  adlar:=adlar||case when n>0 then ', ' else '' end||'@'||coalesce(oyun.kad(u),'?');
  n:=n+1;
 end loop;
 update oyun.sokak_polis set alinan_sayi=n where id=pid;
 perform oyun.sokak_gozalti_bedel(x.il_id, n);
 update oyun.sokak_bireysel set durum='uygulandi',etkilenen=n where id=b.id;
 update oyun.ulke set memnuniyet=greatest(0,memnuniyet-0.2) where id=1;
 perform oyun.sokak_duyur(x.id,format('🚓 Gözaltı dalgası: %s meydanında kalan %s kişiden %s''i 3 saatliğine gözaltına alındı (%s). Gözaltındakiler meydan gücüne sayılmaz. Sert müdahale kamuoyunda tepki çekti (hükümet memnuniyeti −0,2).',
  il_ad,toplam,n,adlar));
 perform oyun.sokak_yenile(x.id);
end $function$
;

CREATE OR REPLACE FUNCTION oyun.sokak_gozalti_sure_tavan()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 -- 17.12.2026: sokak gözaltısı en çok 3 saat; avukat savunmayı üstlenince en çok 2 saat
 if new.baslangic is not null and new.bitis is not null then
  new.bitis := least(new.bitis, new.baslangic + interval '3 hours');
  if new.avukat_durum = 'kabul' then
   new.bitis := least(new.bitis, greatest(new.baslangic + interval '2 hours', oyun.simdi()));
  end if;
 end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION oyun.sokak_katilim_kaydet()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 if new.destekci_tur='oyuncu' and new.taraf='muhalefet' and coalesce(new.destek_turu,'katilim')='katilim'
    and not exists(select 1 from oyun.sokak_katilim_kayit k where k.user_id=new.temsilci and k.eylem_id=new.eylem_id and k.zaman>oyun.simdi()-interval '24 hours') then
  insert into oyun.sokak_katilim_kayit(user_id,eylem_id,zaman) values(new.temsilci,new.eylem_id,oyun.simdi());
 end if;
 return null;
end $function$
;

CREATE OR REPLACE FUNCTION public.sokak_polis_gonder(p_eylem bigint, p_seviye text, p_gerekce text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare u uuid:=auth.uid(); x oyun.sokak_eylem; a oyun.sokak_eylem_ayar; t timestamptz:=oyun.simdi();
 tut numeric; kisi integer; hedef_sayisi integer; alinma integer:=0; rec record; pid bigint; ger numeric; g integer;
begin
 if u is null then raise exception 'Oturum gerekli';end if;
 if p_seviye not in ('dusuk','orta','yuksek') then raise exception 'Geçersiz polis seviyesi';end if;
 if length(btrim(coalesce(p_gerekce,''))) not between 25 and 1500 then raise exception 'Gerekçe 25-1500 karakter olmalı';end if;
 perform pg_advisory_xact_lock(781231,1);
 select * into a from oyun.sokak_eylem_ayar where id=1;
 if not a.aktif then raise exception 'Halk hareketleri kapalı';end if;
 select * into x from oyun.sokak_eylem where id=p_eylem for update;
 if x.id is null or x.durum<>'aktif' or x.bitis<=t then raise exception 'Aktif protesto gerekli';end if;
 if not oyun.sokak_gozalti_yetkili(u,x.il_id) then raise exception 'Polis sevki ve gözaltı yetkisi İçişleri Bakanı, ilin valisi ve vali yardımcısındadır';end if;
 if oyun.sokak_katilimci_mi(x.id,u,'muhalefet') then raise exception 'Bu eyleme katılımcısın; polis emri veremezsin';end if;
 if exists(select 1 from oyun.sokak_butce_mudahale where eylem_id=x.id and zaman>t-interval '3 hours') or exists(select 1 from oyun.sokak_karar where eylem_id=x.id and zaman>t-interval '3 hours')
 or exists(select 1 from oyun.sokak_polis where eylem_id=x.id and zaman>t-interval '3 hours')
 then raise exception 'Aynı protestoya 3 saat içinde ikinci müdahale yapılamaz';end if;
 if (select count(*) from oyun.sokak_karar where zaman>t-interval '24 hours')+
    (select count(*) from oyun.sokak_polis where zaman>t-interval '24 hours')+(select count(*) from oyun.sokak_butce_mudahale where zaman>t-interval '24 hours')>=6
 then raise exception 'Hükümetin 24 saatlik 6 müdahale hakkı doldu';end if;
 if exists(select 1 from oyun.sokak_soz where eylem_id=x.id and durum='takip') then raise exception 'Uzlaşma takibi süresince polis müdahalesi yasak';end if;
 if oyun.sokak_gozlemci_aktif(x.id) then raise exception 'Bağımsız gözlemci protokolü sürerken polis sevki yapılamaz';end if;
 perform oyun.sokak_gorevli_ekle(x.id,u,true);
 g:=oyun.sokak_gorevli_sayi(x.id);
 if g<1 then raise exception 'Sahada gerçek görevli yok';end if;
 tut:=a.baslatma_bedeli*case p_seviye when 'dusuk' then 1 when 'orta' then 3 else 8 end;
 select count(*) into kisi from oyun.sokak_eylem_destek d join oyun.profiller p on p.id=d.temsilci
 where d.eylem_id=x.id and d.taraf='muhalefet' and d.destekci_tur='oyuncu' and d.destek_turu='katilim'
 and not p.yasakli and not oyun.sokak_yaptirimli(p.id,x.id);
 hedef_sayisi:=case when p_seviye='dusuk' or kisi<3 then 0
 when p_seviye='orta' then least(10,greatest(1,floor(kisi*.10)::integer))
 else least(25,greatest(1,floor(kisi*.20)::integer)) end;
 hedef_sayisi:=least(hedef_sayisi, oyun.sokak_gozalti_kalan());
 perform oyun.bm_kasa_harca('icisleri',tut/oyun.pazar_tl_milyar(),'gider','Polis sevki: eylem #'||x.id||', '||p_seviye||', '||tut||' TL');
 ger:=case p_seviye when 'dusuk' then 2 when 'orta' then 6 else 11 end;
 if exists(select 1 from oyun.sokak_taktik where eylem_id=x.id and tur='duran' and bitis>t) then ger:=ger*2; end if;
 insert into oyun.sokak_polis(eylem_id,yapan,seviye,gerekce,bedel,hedef_sayi,zaman,tepki,gorevli_sayi)
 values(x.id,u,p_seviye,btrim(p_gerekce),tut,hedef_sayisi,t,ger,g) returning id into pid;
 if hedef_sayisi>0 then
  for rec in select p.id from oyun.sokak_eylem_destek d
    join oyun.profiller p on p.id=d.temsilci
    where d.eylem_id=x.id and d.taraf='muhalefet' and d.destekci_tur='oyuncu'
      and d.destek_turu='katilim' and not p.yasakli
      and not oyun.sokak_yaptirimli(p.id,x.id)
      and not exists(select 1 from oyun.sokak_gozalti g2 where g2.hedef=p.id and g2.baslangic>t-interval '24 hours') and oyun.gozalti_hedef_uygun(p.id) and not exists(select 1 from oyun.sokak_basin_koruma bk where bk.user_id=p.id and bk.eylem_id=x.id and bk.bitis>t)
    order by random() + case when oyun.icisleri_korumali_v2(p.id) then 0.65 else 0 end limit hedef_sayisi
  loop
   insert into oyun.sokak_gozalti(polis_id,eylem_id,hedef,baslangic,bitis)
   values(pid,x.id,rec.id,t,t+interval '3 hours');
   perform oyun.bildir(rec.id,'Eylem #'||x.id||': oyun içi 3 saatlik gözaltına alındınız (avukatınız savunmayı üstlenirse süre 2 saate iner). Halk Hareketleri panelinde avukat çağırabilir ve mahkemeye itiraz edebilirsiniz. Oy, banka, şirket ve mesajlaşma haklarınız devam ediyor.');
   alinma:=alinma+1;
  end loop;
 end if;
 update oyun.sokak_polis set alinan_sayi=alinma where id=pid;
 perform oyun.sokak_gozalti_bedel(x.il_id, alinma);
 update oyun.ulke set memnuniyet=greatest(0,memnuniyet-case p_seviye when 'dusuk' then .2 when 'orta' then .7 else 1.5 end) where id=1;
 update oyun.il_durum set memnuniyet=greatest(0,memnuniyet-case p_seviye when 'dusuk' then .5 when 'orta' then 1.5 else 3 end) where il_id=x.il_id;
 perform oyun.sokak_yenile(x.id);
 perform oyun.sokak_duyur(x.id,'İçişleri polis sevki: '||p_seviye||' düzey, sahada '||g||' gerçek görevli, '||alinma||' kişi 3 saatlik oyun içi gözaltına alındı. Bütçe: '||tut||' TL. Gerekçe: '||left(p_gerekce,350));
 return jsonb_build_object('tamam',true,'polis_id',pid,'gozalti_sayisi',alinma,'katilimci',kisi,'gorevli',g,'bedel',tut);
end $function$
;

drop trigger if exists sokak_gozalti_sure_tavan on oyun.sokak_gozalti;
create trigger sokak_gozalti_sure_tavan before insert or update of bitis, avukat_durum, baslangic on oyun.sokak_gozalti
 for each row execute function oyun.sokak_gozalti_sure_tavan();
drop trigger if exists sokak_disari_katilim_engel on oyun.sokak_eylem_destek;
create trigger sokak_disari_katilim_engel before insert on oyun.sokak_eylem_destek
 for each row execute function oyun.sokak_disari_katilim_engel();
drop trigger if exists sokak_katilim_kaydet on oyun.sokak_eylem_destek;
create trigger sokak_katilim_kaydet after insert on oyun.sokak_eylem_destek
 for each row execute function oyun.sokak_katilim_kaydet();
