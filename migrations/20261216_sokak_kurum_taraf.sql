-- =====================================================================
--  16.12.2026 · SOKAK EYLEMLERİ: PARTİ VE DERNEKLERİN SONRADAN TARAF AÇIKLAMASI
--  Genel başkan ya da dernek başkanı, eylem başladıktan sonra kuruluşunu eyleme katabilir
--  ('muhalefet') ya da hükümetin yanında olduğunu açıklayabilir ('iktidar'). Kuruluş eylem
--  ekranında ilgili tarafta listelenir. Kurallar: bir kuruluş aynı eylemde iki tarafta olamaz,
--  açıklama geri alınmaz, düzenleyen kuruluş ayrıca açıklama yapmaz, aynı anda taraf olunabilecek
--  eylem sayısı mevcut kuruluş sınırına tabidir. Bu kayıt eylemin gücünü DEĞİŞTİRMEZ: güç yalnız
--  gerçek oyunculardan gelir (bütün sayımlar destekci_tur='oyuncu' süzer).
--  Yalnız ekler; oyuncu verisi silinmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================
create or replace function public.sokak_kurum_taraf(p_eylem bigint, p_kaynak text, p_kaynak_id bigint, p_taraf text, p_metin text default null)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare u uuid:=auth.uid(); p oyun.profiller; x oyun.sokak_eylem; a oyun.sokak_eylem_ayar; t timestamptz:=oyun.simdi();
        m text:=btrim(coalesce(p_metin,'')); ad text; kid text:=p_kaynak_id::text; tur_ad text;
begin
 if u is null then raise exception 'Oturum gerekli'; end if;
 perform pg_advisory_xact_lock(781231,1); p:=oyun.profilim();
 if p.yasakli or p.olusturma>t-interval '3 days' then raise exception 'Kısıtsız ve en az 3 günlük hesap gerekli'; end if;
 select * into a from oyun.sokak_eylem_ayar where id=1;
 if not coalesce(a.aktif,false) then raise exception 'Halk hareketleri kapalı'; end if;
 if p_kaynak is null or p_kaynak not in ('parti','dernek') or p_kaynak_id is null then raise exception 'Parti ya da dernek seç.'; end if;
 if p_taraf is null or p_taraf not in ('muhalefet','iktidar') then raise exception 'Taraf seç: eyleme katıl ya da hükümetin yanında dur.'; end if;
 if p_kaynak='parti' then select pt.ad into ad from oyun.partiler pt where pt.id=p_kaynak_id and pt.gb=u and not pt.kapali;
 else select dr.ad into ad from oyun.dernekler dr where dr.id=p_kaynak_id and dr.baskan=u and not dr.kapali; end if;
 if ad is null then raise exception 'Bu açıklamayı yalnız partinin genel başkanı ya da derneğin başkanı yapabilir.'; end if;
 select * into x from oyun.sokak_eylem where id=p_eylem for update;
 if x.id is null or x.durum<>'aktif' or x.bitis<=t then raise exception 'Eylem aktif değil'; end if;
 if exists(select 1 from oyun.sokak_soz where eylem_id=x.id and durum='takip') then raise exception 'Eylem uzlaşma için askıda'; end if;
 if (p_kaynak='parti' and coalesce(x.org_tur,'parti')<>'dernek' and x.parti_id=p_kaynak_id) or (p_kaynak='dernek' and x.org_tur='dernek' and x.org_id=p_kaynak_id) then
  raise exception 'Bu kuruluş eylemi düzenleyen taraf; ayrıca açıklama gerekmez.'; end if;
 if exists(select 1 from oyun.sokak_eylem_destek d where d.eylem_id=x.id and d.destekci_tur=p_kaynak and d.destekci_id=kid and d.taraf<>p_taraf) then
  raise exception 'Kuruluşun bu eylemde karşı tarafta; aynı eylemde iki tarafta olunamaz.'; end if;
 if exists(select 1 from oyun.sokak_eylem_destek d where d.eylem_id=x.id and d.destekci_tur=p_kaynak and d.destekci_id=kid and d.taraf=p_taraf and d.destek_turu='katilim') then
  raise exception 'Kuruluşun bu eylemde tarafını zaten açıkladı.'; end if;
 if not exists(select 1 from oyun.sokak_eylem_destek d where d.eylem_id=x.id and d.destekci_tur=p_kaynak and d.destekci_id=kid)
    and (select count(distinct d.eylem_id) from oyun.sokak_eylem_destek d join oyun.sokak_eylem e on e.id=d.eylem_id
          where d.destekci_tur=p_kaynak and d.destekci_id=kid and e.durum='aktif' and e.bitis>t)>=a.orgut_es_zamanli_destek_siniri then
  raise exception 'Kuruluşun aynı anda taraf olabileceği eylem sınırı dolu.'; end if;
 if char_length(m)>300 then raise exception 'Açıklama en çok 300 karakter olabilir.'; end if;
 if m<>'' and oyun.kufurlu(m) then raise exception 'Açıklamada uygunsuz bir ifade var.'; end if;
 insert into oyun.sokak_eylem_destek(eylem_id,destekci_tur,destekci_id,taraf,temsilci,destek_turu,tutar)
 values(x.id,p_kaynak,kid,p_taraf,u,'katilim',0) on conflict do nothing;
 tur_ad:=case p_kaynak when 'parti' then 'parti' else 'dernek' end;
 perform oyun.sokak_duyur(x.id,format('Eylem #%s: %s (%s) %s.%s',x.id,ad,tur_ad,
   case p_taraf when 'muhalefet' then 'eyleme katıldığını açıkladı' else 'hükümetin yanında olduğunu açıkladı' end,
   case when m<>'' then ' Açıklama: '||m else '' end));
 perform oyun.sokak_yenile(x.id);
 return jsonb_build_object('tamam',true,'ad',ad,'taraf',p_taraf);
end $$;

create or replace function public.sokak_kurum_panel(p_eylem bigint)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare u uuid:=auth.uid(); x oyun.sokak_eylem; t timestamptz:=oyun.simdi(); aktif boolean; liste jsonb; benim jsonb;
begin
 if u is null then raise exception 'Oturum gerekli'; end if;
 select * into x from oyun.sokak_eylem where id=p_eylem;
 if x.id is null then raise exception 'Eylem bulunamadı'; end if;
 aktif:=x.durum='aktif' and x.bitis>t;
 select coalesce(jsonb_agg(jsonb_build_object('tur',q.tur,'ad',q.ad,'taraf',q.taraf,'duzenleyen',q.duz,'fon',q.fon,'zaman',q.zaman) order by q.duz desc, q.zaman),'[]'::jsonb) into liste
 from (
   select k.tur, k.kid, k.taraf, bool_or(k.duz) duz, sum(k.fon) fon, min(k.zaman) zaman,
          case k.tur when 'parti' then (select pt.ad from oyun.partiler pt where pt.id::text=k.kid) else (select dr.ad from oyun.dernekler dr where dr.id::text=k.kid) end ad
   from (
     select d.destekci_tur tur, d.destekci_id kid, d.taraf, false duz, case when d.destek_turu='fon' then d.tutar else 0 end fon, d.zaman
       from oyun.sokak_eylem_destek d where d.eylem_id=x.id and d.destekci_tur in ('parti','dernek')
     union all
     select case when x.org_tur='dernek' then 'dernek' else 'parti' end, case when x.org_tur='dernek' then x.org_id::text else x.parti_id::text end, 'muhalefet', true, 0, x.baslangic
      where (x.org_tur='dernek' and x.org_id is not null) or (coalesce(x.org_tur,'parti')<>'dernek' and x.parti_id is not null)
   ) k group by k.tur, k.kid, k.taraf) q where q.ad is not null;
 select coalesce(jsonb_agg(jsonb_build_object('tur',b.tur,'id',b.id,'ad',b.ad,
    'taraf',(select d.taraf from oyun.sokak_eylem_destek d where d.eylem_id=x.id and d.destekci_tur=b.tur and d.destekci_id=b.id::text limit 1),
    'acikladi',exists(select 1 from oyun.sokak_eylem_destek d where d.eylem_id=x.id and d.destekci_tur=b.tur and d.destekci_id=b.id::text and d.destek_turu='katilim'),
    'duzenleyen',(b.tur='parti' and coalesce(x.org_tur,'parti')<>'dernek' and x.parti_id=b.id) or (b.tur='dernek' and x.org_tur='dernek' and x.org_id=b.id))),'[]'::jsonb) into benim
 from (select 'parti' tur, pt.id, pt.ad from oyun.partiler pt where pt.gb=u and not pt.kapali
       union all select 'dernek', dr.id, dr.ad from oyun.dernekler dr where dr.baskan=u and not dr.kapali) b;
 return jsonb_build_object('eylem_id',x.id,'aktif',aktif,'kuruluslar',liste,'benim',benim);
end $$;
revoke all on function public.sokak_kurum_taraf(bigint,text,bigint,text,text), public.sokak_kurum_panel(bigint) from public, anon;
grant execute on function public.sokak_kurum_taraf(bigint,text,bigint,text,text), public.sokak_kurum_panel(bigint) to authenticated;
