-- 20.12.2026 · Destek #2940: Siyasi ve Hukuki İşlerden Sorumlu GBY (parti_gby_yetki 'hukuk') parti adına dava açabilir (Ercan 17.12 kuralı).
-- adliye_durum_asil partiler += hukuk_gby (ekran seçeneği için). Başka değişiklik yok.
CREATE OR REPLACE FUNCTION oyun.adliye_durum_asil()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller:=oyun.profilim();
begin
 return jsonb_build_object(
 'ben',p.kad,'parti_id',p.parti_id,
 'cb_miyim',exists(select 1 from oyun.makamlar where user_id=p.id and tur='cb' and bit is null),
 'hakim',(select oyun.kad(hakim) from oyun.adliye_makam where id=1),
 'hakim_miyim',exists(select 1 from oyun.adliye_makam where id=1 and hakim=p.id),
 'partiler',coalesce((select jsonb_agg(jsonb_build_object('id',pa.id,'ad',pa.ad,'kisa',pa.kisa,'gb',oyun.kad(pa.gb),'sozcu',oyun.kad(s.user_id),
 'gb_miyim',pa.gb=p.id,'sozcu_muyum',s.user_id=p.id,'hukuk_gby',oyun.gby_yetkili(p.id,pa.id,'hukuk')) order by pa.ad)
 from oyun.partiler pa left join oyun.parti_sozcu s on s.parti_id=pa.id where not pa.kapali),'[]'::jsonb),
 'davalar',coalesce((select jsonb_agg(jsonb_build_object(
 'id',d.id,'davaci',oyun.kad(d.davaci),'davaci_parti',dp.ad,'davali',coalesce(oyun.kad(d.davali),d.davali_kurum_ad),'davali_parti',hp.ad,'davali_kurum_tur',d.davali_kurum_tur,'davali_kurum_id',d.davali_kurum_id,'davali_kurum_ad',d.davali_kurum_ad,
 'tur',d.tur,'iddia',d.iddia,'delil',d.delil,'acilis',d.acilis,'savunma_son',d.savunma_son,
 'savunma_geldi',d.savunma_geldi,'durum',d.durum,'hakim',oyun.kad(d.hakim),
 'karar',d.karar,'tazminat_talep',d.tazminat_talep,'tazminat_tutar',d.tazminat_tutar,'tazminat_odenen',d.tazminat_odenen,'gerekce',d.gerekce,'karar_at',d.karar_at,'ceza_bitis',d.ceza_bitis,
 'af_at',d.af_at,'af_veren',oyun.kad(d.af_veren),'af_gerekce',d.af_gerekce,'bozma_iade',d.bozma_iade,'ilk_karar',d.ilk_karar,'kesin',d.kesin,
 'davalimiyim',(coalesce(d.davali=p.id,false) or oyun.adliye_kurum_yetkili(d.davali_kurum_tur,d.davali_kurum_id,p.id)),'davacimiyim',d.davaci=p.id,'temsil_iznim',exists(select 1 from oyun.adliye_temsil a where a.dava_id=d.id and a.yetki_veren=p.id and a.aktif),
 'sozcu_savunabilir',(
  (d.davali_parti is not null and exists(select 1 from oyun.parti_sozcu s join oyun.profiller pr on pr.id=p.id and pr.parti_id=s.parti_id where s.parti_id=d.davali_parti and s.user_id=p.id))
  or (d.davali is not null and exists(select 1 from oyun.adliye_temsil t join oyun.parti_sozcu s on s.user_id=p.id join oyun.profiller pr on pr.id=d.davali and pr.parti_id=s.parti_id where t.dava_id=d.id and t.aktif and t.yetki_veren=d.davali))
 )
 ) order by d.id desc)
 from (select * from oyun.adliye_davalar x where x.id in (select id from oyun.adliye_davalar order by id desc limit 100) or x.durum = 'acik' or not coalesce(x.kesin, false)) d /*ACIK_HEP_LISTEDE*/
 left join oyun.partiler dp on dp.id=d.davaci_parti
 left join oyun.partiler hp on hp.id=d.davali_parti),'[]'::jsonb),
 'aflar',coalesce((select jsonb_agg(jsonb_build_object('id',a.id,'cb',oyun.kad(a.cb),'tur',a.tur,'dava_id',a.dava_id,'gerekce',a.gerekce,'affedilen',a.affedilen,'zaman',a.zaman) order by a.id desc)
 from (select * from oyun.adliye_aflar order by id desc limit 20) a),'[]'::jsonb),
 'atamalar',coalesce((select jsonb_agg(jsonb_build_object('yapan',oyun.kad(a.yapan),'eski',oyun.kad(a.eski),'yeni',oyun.kad(a.yeni),'gerekce',a.gerekce,'zaman',a.zaman) order by a.id desc)
 from (select * from oyun.adliye_atama_kayit order by id desc limit 15) a),'[]'::jsonb)
 );
end $function$;

CREATE OR REPLACE FUNCTION public.adliye_dava_ac(p_hedef_tur text, p_hedef text, p_tur text, p_iddia text, p_delil text DEFAULT ''::text, p_davaci_parti bigint DEFAULT NULL::bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller:=oyun.profilim(); u oyun.profiller; hedef_parti bigint; t timestamptz:=oyun.simdi(); yeni bigint; h numeric:=(select harc from oyun.mahkeme_ayar);
 sure int:=coalesce((select avukat_savunma_saat from oyun.ayarlar where id=1),24); v_eng text;
begin
 if p_tur not in('hakaret','iftira','rusvet','yolsuzluk','usulsuzluk','dolandiricilik','diger') then raise exception 'Dava türü geçersiz.'; end if;
 if char_length(trim(coalesce(p_iddia,''))) not between 20 and 5000 then raise exception 'Dava açıklaması 20–5000 karakter olmalı.'; end if;
 if char_length(coalesce(p_delil,''))>5000 then raise exception 'Delil açıklaması 5000 karakteri aşamaz.'; end if;
 if p_hedef_tur='oyuncu' then
  select * into u from oyun.profiller where lower(kad)=lower(trim(p_hedef)) and not yasakli;
  if u.id is null then raise exception 'Davalı oyuncu bulunamadı.'; end if;
  if u.id=p.id then raise exception 'Kendinize dava açamazsınız.'; end if;
  v_eng:=oyun.dokunulmazlik_engel(u.id,case when coalesce(current_setting('oyun.tazminat_davasi',true),'')='1' then 'tazminat' else p_tur end);
  if v_eng is not null then raise exception '%',v_eng; end if;
 elsif p_hedef_tur='parti' then
  begin hedef_parti:=p_hedef::bigint; exception when invalid_text_representation then raise exception 'Geçersiz parti.'; end;
  if not exists(select 1 from oyun.partiler where id=hedef_parti and not kapali) then raise exception 'Parti bulunamadı.'; end if;
 else raise exception 'Davalı türü geçersiz.'; end if;
 if p_davaci_parti is not null and not exists(select 1 from oyun.partiler pa where pa.id=p_davaci_parti and not pa.kapali and (pa.gb=p.id or oyun.gby_yetkili(p.id,pa.id,'hukuk'))) /*GBY_HUKUK_DAVA*/
  then raise exception 'Parti adına davayı yalnız genel başkan ya da Siyasi ve Hukuki İşlerden Sorumlu genel başkan yardımcısı açabilir.'; end if;
 if hedef_parti is not null and hedef_parti=p_davaci_parti then raise exception 'Bir parti kendisine dava açamaz.'; end if;
 if (select count(*) from oyun.adliye_davalar where davaci=p.id and durum='acik')>=3 then raise exception 'Aynı anda en fazla üç açık davan olabilir.'; end if;
 if exists(select 1 from oyun.adliye_davalar where davaci=p.id and acilis>t-interval '10 minutes') then raise exception 'Yeni dava açmadan önce 10 dakika bekleyin.'; end if;
 if h>0 then perform oyun.para_islem(p.id,-h,'adliye','Dava harcı',t); end if;
 insert into oyun.adliye_davalar(davaci,davaci_parti,davali,davali_parti,tur,iddia,delil,acilis,savunma_son,karar_son,harc,harc_durum,kesin)
 values(p.id,p_davaci_parti,u.id,hedef_parti,p_tur,trim(p_iddia),coalesce(p_delil,''),t,t+make_interval(hours=>sure),
        t+make_interval(hours=>sure)+make_interval(hours=>(select karar_saat from oyun.mahkeme_ayar)),h,case when h>0 then 'yatirildi' end,false) returning id into yeni;
 if u.id is not null then
  perform oyun.bildir(u.id,format('#%s numaralı davada hakkınızda iddia var. %s saat içinde kendiniz savunma yazabilir veya isteğe bağlı olarak avukat tutabilirsiniz.',yeni,sure),t);
 end if;
 if hedef_parti is not null then
  perform oyun.bildir(pa.gb,format('#%s numaralı davada partiniz davalıdır. Savunma için %s saat içinde genel başkan beyan verebilir veya isteğe bağlı avukat tutabilir (Adliye > dosya).',yeni,sure),t)
   from oyun.partiler pa where pa.id=hedef_parti and pa.gb is not null /* hukuk_buro */
     and not oyun.dava_taraf_zorunlu((select xd from oyun.adliye_davalar xd where xd.id=yeni),'davali');
 end if;
 perform oyun.bildir(m.user_id,'Yüksek Mahkeme: #'||yeni||' numaralı yeni dava dosyası açıldı.',t)
  from oyun.mahkeme_uye m where m.user_id is not null and m.user_id<>p.id and m.user_id is distinct from u.id;
 return jsonb_build_object('tamam',true,'id',yeni,'harc',h);
end $function$;

CREATE OR REPLACE FUNCTION public.adliye_kurum_dava_ac(p_hedef_tur text, p_hedef text, p_tur text, p_iddia text, p_delil text DEFAULT ''::text, p_davaci_parti bigint DEFAULT NULL::bigint, p_tazminat_talep numeric DEFAULT NULL::numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller:=oyun.profilim(); kurum_ad text; t timestamptz:=oyun.simdi(); yeni bigint;
 h numeric:=coalesce((select harc from oyun.mahkeme_ayar),0); sure int:=coalesce((select avukat_savunma_saat from oyun.ayarlar where id=1),24);
begin
 if p_hedef_tur not in ('sirket','dernek','belediye','makam','bakanlik','gazete') then raise exception 'Kurum türü geçersiz.'; end if;
 kurum_ad:=oyun.adliye_kurum_adi(p_hedef_tur,p_hedef);
 if kurum_ad is null then raise exception 'Kurum bulunamadı veya faal değil.'; end if;
 if oyun.adliye_kurum_yetkili(p_hedef_tur,p_hedef,p.id) then raise exception 'Temsil ettiğiniz kuruma dava açamazsınız.'; end if;
 if p_tur not in ('hakaret','iftira','rusvet','yolsuzluk','usulsuzluk','dolandiricilik','diger','tazminat') then raise exception 'Dava türü geçersiz.'; end if;
 if char_length(trim(coalesce(p_iddia,''))) not between 20 and 5000 then raise exception 'İddia 20–5000 karakter olmalıdır.'; end if;
 if char_length(coalesce(p_delil,''))>5000 then raise exception 'Delil en fazla 5000 karakter olabilir.'; end if;
 if p_tur='tazminat' and (p_hedef_tur='makam' or p_tazminat_talep is null or
  p_tazminat_talep<1000 or p_tazminat_talep>1000000 or p_tazminat_talep<>trunc(p_tazminat_talep))
  then raise exception 'Tazminat için 1.000–1.000.000 TL arasında tam sayı tutar gerekir; makamın kasası yoktur.'; end if;
 if p_davaci_parti is not null and not exists(select 1 from oyun.partiler pa where pa.id=p_davaci_parti and not pa.kapali and (pa.gb=p.id or oyun.gby_yetkili(p.id,pa.id,'hukuk'))) /*GBY_HUKUK_DAVA*/
  then raise exception 'Parti adına davayı yalnız genel başkan ya da Siyasi ve Hukuki İşlerden Sorumlu genel başkan yardımcısı açabilir.'; end if;
 if (select count(*) from oyun.adliye_davalar where davaci=p.id and durum='acik')>=3 then raise exception 'Aynı anda en fazla üç açık davan olabilir.'; end if;
 if exists(select 1 from oyun.adliye_davalar where davaci=p.id and acilis>t-interval '10 minutes') then raise exception 'Yeni dava açmadan önce 10 dakika bekleyin.'; end if;
 if h>0 then perform oyun.para_islem(p.id,-h,'adliye','Dava harcı',t); end if;
 insert into oyun.adliye_davalar(davaci,davaci_parti,davali_kurum_tur,davali_kurum_id,davali_kurum_ad,tur,iddia,delil,acilis,savunma_son,karar_son,harc,harc_durum,kesin,tazminat_talep)
 values(p.id,p_davaci_parti,p_hedef_tur,p_hedef,kurum_ad,p_tur,trim(p_iddia),coalesce(p_delil,''),t,t+make_interval(hours=>sure),
  t+make_interval(hours=>sure)+make_interval(hours=>(select karar_saat from oyun.mahkeme_ayar)),
  h,case when h>0 then 'yatirildi' end,false,case when p_tur='tazminat' then p_tazminat_talep end) returning id into yeni;
 perform oyun.bildir(q.id,format('Adliye #%s: %s aleyhine dava açıldı. Kurum yetkilisi %s saat içinde doğrudan savunma yazabilir veya isteğe bağlı avukat tutabilir.',yeni,kurum_ad,sure),t)
  from oyun.profiller q where oyun.adliye_kurum_yetkili(p_hedef_tur,p_hedef,q.id) and q.id<>p.id /* hukuk_buro */
    and not oyun.dava_taraf_zorunlu((select xd from oyun.adliye_davalar xd where xd.id=yeni),'davali');
 perform oyun.bildir(q.user_id,format('Yüksek Mahkeme: yeni kurum davası #%s',yeni),t)
  from oyun.mahkeme_uye q where q.user_id is not null and q.user_id<>p.id and not oyun.adliye_kurum_yetkili(p_hedef_tur,p_hedef,q.user_id);
 return jsonb_build_object('tamam',true,'id',yeni,'harc',h);
end $function$;
