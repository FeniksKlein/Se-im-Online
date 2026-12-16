-- =====================================================================
--  16.12.2026 · SOKAK EYLEMLERİ: SAHA GÖREVLİSİ KURALI + MÜZAKERE (GÖRÜŞME) MASASI
--
--  1) Sahaya yalnız o ilin valisi, bakanlar ve Cumhurbaşkanı çıkar. Başka ilin valisi, emniyet müdürü
--     ve vali yardımcısı eylem alanına görevli olarak çıkamaz. (Gözaltı, yasak, bütçe gibi
--     makam yetkileri değişmez; yalnız "sahaya çıkma" daralır.)
--  2) Müzakere: Cumhurbaşkanı, İçişleri Bakanı ya da o ilin valisi "Müzakere et" der; hükümetin
--     içinden bir temsilci (Cumhurbaşkanı, yardımcısı, bir bakan ya da o ilin valisi) ve eylemi
--     düzenleyenlerden bir muhatap seçer. İkisi özel olarak yazışır, ortak mutabakat metni
--     taslağı hazırlar. Düzenleyen "Uzlaş" ya da "Reddet" der. İki taraf da aynı metni onaylarsa
--     eylem mutabakatla biter ve ortak metin kamuoyuna açıklanır. Uzlaşma olsa da olmasa da
--     hükümet temsilcisi ve eylem temsilcisi ayrı ayrı açıklama yapabilir.
--  Kurallar (yayın ölçeği): eylem başına aynı anda 1 müzakere, toplam en çok 3; biten müzakereden
--  sonra 6 saat bekleme; müzakere 24 saat açık kalır; mesaj ve açıklama sayıları sınırlıdır.
--  Yalnız ekler; oyuncu verisi silinmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

-- ---------- 1) SAHA GÖREVLİSİ ----------
create or replace function oyun.sokak_saha_unvan(u uuid, il integer)
returns text language plpgsql stable set search_path to '' as $$
begin
 return coalesce(
  (select case when m.tur='cb' then 'Cumhurbaşkanı' when m.bakanlik='icisleri' then 'İçişleri Bakanı'
            else coalesce(replace((select b.ad from oyun.bakanliklar b where b.kod=m.bakanlik),'Bakanlığı','Bakanı'),'Bakan') end
     from oyun.makamlar m where m.user_id=u and m.bit is null and m.tur in ('cb','bakan')
    order by (m.tur='cb') desc, (m.bakanlik='icisleri') desc limit 1),
  (select (select ad from oyun.iller where id=a.il_id)||' Valisi' from oyun.icisleri_atama a
    where a.hedef=u and a.tur='vali' and a.il_id=il and a.durum='aktif' and (a.bitis is null or a.bitis>oyun.simdi()) limit 1));
end $$;

create or replace function public.sokak_goreve_cik(p_eylem bigint)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid:=auth.uid(); x oyun.sokak_eylem; t timestamptz:=oyun.simdi(); un text; g integer;
begin
 if u is null then raise exception 'Oturum gerekli';end if;
 perform pg_advisory_xact_lock(781231,1);
 if (select yasakli from oyun.profiller where id=u) then raise exception 'Hesabın kısıtlı';end if;
 select * into x from oyun.sokak_eylem where id=p_eylem for update;
 if x.id is null or x.durum<>'aktif' or x.bitis<=t then raise exception 'Aktif eylem gerekli';end if;
 un:=oyun.sokak_saha_unvan(u,x.il_id);
 if un is null then raise exception 'Bu eylem alanına yalnız % Valisi, bakanlar ve Cumhurbaşkanı görevli olarak çıkabilir.',(select ad from oyun.iller where id=x.il_id);end if;
 if oyun.sokak_katilimci_mi(x.id,u,'muhalefet') or oyun.sokak_katilimci_mi(x.id,u,'iktidar') then
  raise exception 'Bu eylemde katılımcısın; görevli olmak için önce eylemden ayrılmalısın';end if;
 if exists(select 1 from oyun.sokak_gorevli where eylem_id=x.id and user_id=u and ayrilma is null) then raise exception 'Zaten sahadasın';end if;
 if oyun.sokak_yeniden_giris(x.id,u) is not null then raise exception 'Yeni ayrıldın; yeniden çıkmak için 1 saat bekle';end if;
 insert into oyun.sokak_gorevli(eylem_id,user_id,unvan,katilma) values(x.id,u,un,t);
 perform oyun.sokak_yenile(x.id); perform oyun.sokak_kriz_kontrol();
 g:=oyun.sokak_gorevli_sayi(x.id);
 perform oyun.sokak_duyur(x.id,un||' '||oyun.kad(u)||' eylem #'||x.id||' alanında görev başında. Sahadaki görevli: '||g);
 return jsonb_build_object('tamam',true,'unvan',un,'gorevli',g);
end $function$;

create or replace function oyun.sokak_gorevli_ekle(e bigint, u uuid, p_oto boolean)
 returns void language plpgsql set search_path to '' as $function$
declare un text:=oyun.sokak_saha_unvan(u,(select il_id from oyun.sokak_eylem where id=e));
begin
 if un is null or oyun.sokak_katilimci_mi(e,u,'muhalefet') or oyun.sokak_katilimci_mi(e,u,'iktidar') then return; end if;
 insert into oyun.sokak_gorevli(eylem_id,user_id,unvan,katilma,otomatik) values(e,u,un,oyun.simdi(),p_oto) on conflict do nothing;
end $function$;

create or replace function oyun.sokak_gorevli_sayi(e bigint)
 returns integer language sql stable set search_path to '' as $function$
 select count(*)::integer from oyun.sokak_gorevli g join oyun.profiller p on p.id=g.user_id join oyun.sokak_eylem x on x.id=g.eylem_id
 where g.eylem_id=e and g.ayrilma is null and not p.yasakli and oyun.sokak_saha_unvan(g.user_id,x.il_id) is not null
$function$;

-- Saha paneli: eylem bazında "bu alana çıkabilir miyim" bilgisi (düğme yalnız yetkiliye görünsün)
do $y$
begin
  perform oyun._yama('public.sokak_saha_panel()',
    $x$    'gorevdeyim',exists(select 1 from oyun.sokak_gorevli g where g.eylem_id=e.id and g.user_id=u and g.ayrilma is null),$x$,
    $x$    'gorev_unvan_il',oyun.sokak_saha_unvan(u,e.il_id), /*SAHA_IL*/
    'gorevdeyim',exists(select 1 from oyun.sokak_gorevli g where g.eylem_id=e.id and g.user_id=u and g.ayrilma is null),$x$,
    'SAHA_IL', true);
end $y$;

-- ---------- 2) MÜZAKERE (GÖRÜŞME) ----------
create table if not exists oyun.sokak_gorusme(
  id            bigserial primary key,
  eylem_id      bigint not null references oyun.sokak_eylem(id),
  atayan        uuid not null references oyun.profiller(id),
  hukumet       uuid not null references oyun.profiller(id),
  hukumet_unvan text not null,
  org           uuid not null references oyun.profiller(id),
  durum         text not null default 'acik' check (durum in ('acik','uzlasti','reddedildi','cekildi','sure_doldu','kapandi')),
  zaman         timestamptz not null default now(),
  bitis         timestamptz not null,
  taslak        text,
  taslak_yazan  uuid,
  taslak_zaman  timestamptz,
  hukumet_onay  boolean not null default false,
  org_onay      boolean not null default false,
  sonuc_zaman   timestamptz,
  sonuc_not     text
);
create unique index if not exists sokak_gorusme_tek_acik on oyun.sokak_gorusme(eylem_id) where durum='acik';
create index if not exists sokak_gorusme_eylem on oyun.sokak_gorusme(eylem_id, id desc);
create table if not exists oyun.sokak_gorusme_mesaj(
  id         bigserial primary key,
  gorusme_id bigint not null references oyun.sokak_gorusme(id) on delete cascade,
  yazan      uuid not null references oyun.profiller(id),
  metin      text not null,
  zaman      timestamptz not null default now()
);
create index if not exists sokak_gorusme_mesaj_g on oyun.sokak_gorusme_mesaj(gorusme_id, id);
alter table oyun.sokak_gorusme enable row level security;
alter table oyun.sokak_gorusme_mesaj enable row level security;
revoke all on oyun.sokak_gorusme, oyun.sokak_gorusme_mesaj from public, anon, authenticated;
revoke all on sequence oyun.sokak_gorusme_id_seq, oyun.sokak_gorusme_mesaj_id_seq from public, anon, authenticated;

-- Açıklamalar mevcut tabloda tutulur: ortak mutabakat metni için 'ortak' tarafı ve görüşme bağı eklenir
alter table oyun.sokak_aciklama add column if not exists gorusme_id bigint;
do $$
declare r record;
begin
  if not exists (select 1 from pg_constraint where conrelid='oyun.sokak_aciklama'::regclass and conname='sokak_aciklama_taraf_v2') then
    for r in select conname from pg_constraint where conrelid='oyun.sokak_aciklama'::regclass and contype='c' and pg_get_constraintdef(oid) like '%taraf%' loop
      execute format('alter table oyun.sokak_aciklama drop constraint %I', r.conname);
    end loop;
    alter table oyun.sokak_aciklama add constraint sokak_aciklama_taraf_v2 check (taraf in ('hukumet','muhalefet','basin','hukuk','ortak'));
  end if;
end $$;
create index if not exists sokak_aciklama_gorusme on oyun.sokak_aciklama(gorusme_id) where gorusme_id is not null;

-- Müzakereyi kim başlatır: Cumhurbaşkanı, İçişleri Bakanı ya da o ilin valisi
create or replace function oyun.sokak_gorusme_baslatabilir(u uuid, il integer)
returns boolean language plpgsql stable set search_path to '' as $$
begin
 return oyun.sokak_yonetebilir(u) or exists(select 1 from oyun.icisleri_atama a where a.hedef=u and a.tur='vali' and a.il_id=il
        and a.durum='aktif' and (a.bitis is null or a.bitis>oyun.simdi()));
end $$;

-- Eylemi düzenleyenler: başlatan, düzenleyen parti/dernek başkanı, çağrıyı açan
create or replace function oyun.sokak_duzenleyenler(e bigint)
returns table(user_id uuid, rol text) language plpgsql stable set search_path to '' as $$
declare x oyun.sokak_eylem;
begin
 select * into x from oyun.sokak_eylem where id=e;
 if x.id is null then return; end if;
 return query
  select q.uid, min(q.rol) from (
    select x.baslatan uid, '1 Eylemi başlatan' rol
    union all select d.baskan, '2 Düzenleyen dernek başkanı' from oyun.dernekler d where x.org_tur='dernek' and d.id=x.org_id
    union all select p.gb, '2 Düzenleyen parti genel başkanı' from oyun.partiler p where coalesce(x.org_tur,'parti')<>'dernek' and p.id=x.parti_id
    union all select c.acan, '3 Eylem çağrısını açan' from oyun.sokak_cagri c where c.eylem_id=x.id
  ) q join oyun.profiller pr on pr.id=q.uid where q.uid is not null and not pr.yasakli group by q.uid;
end $$;

-- Süresi dolan ya da eylemi biten açık müzakereyi kapatır (çağrıldıkça; zamanlayıcı gerektirmez)
create or replace function oyun.sokak_gorusme_sure(e bigint)
returns void language plpgsql set search_path to '' as $$
declare t timestamptz:=oyun.simdi(); g oyun.sokak_gorusme; x oyun.sokak_eylem;
begin
 select * into g from oyun.sokak_gorusme where eylem_id=e and durum='acik';
 if g.id is null then return; end if;
 select * into x from oyun.sokak_eylem where id=e;
 if x.durum<>'aktif' or x.bitis<=t then
  update oyun.sokak_gorusme set durum='kapandi', sonuc_zaman=t, sonuc_not='Eylem sona erdi.' where id=g.id and durum='acik';
 elsif g.bitis<=t then
  update oyun.sokak_gorusme set durum='sure_doldu', sonuc_zaman=t, sonuc_not='24 saat içinde sonuç alınamadı.' where id=g.id and durum='acik';
  if found then perform oyun.sokak_duyur(e,'Eylem #'||e||' için yürütülen müzakere süresinde sonuçlanmadı; eylem devam ediyor.'); end if;
 end if;
end $$;

-- Müzakere et
create or replace function public.sokak_gorusme_baslat(p_eylem bigint, p_temsilci uuid, p_muhatap uuid, p_metin text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare u uuid:=auth.uid(); p oyun.profiller; x oyun.sokak_eylem; t timestamptz:=oyun.simdi(); un text; m text:=btrim(coalesce(p_metin,'')); gid bigint; son timestamptz;
begin
 if u is null then raise exception 'Oturum gerekli'; end if;
 p:=oyun.profilim(); perform pg_advisory_xact_lock(781231,1);
 if p.yasakli then raise exception 'Hesabın kısıtlı'; end if;
 select * into x from oyun.sokak_eylem where id=p_eylem for update;
 if x.id is null or x.durum<>'aktif' or x.bitis<=t then raise exception 'Eylem aktif değil'; end if;
 if not oyun.sokak_gorusme_baslatabilir(u,x.il_id) then raise exception 'Müzakereyi Cumhurbaşkanı, İçişleri Bakanı ya da % Valisi başlatabilir.',(select ad from oyun.iller where id=x.il_id); end if;
 perform oyun.sokak_gorusme_sure(x.id);
 if exists(select 1 from oyun.sokak_soz where eylem_id=x.id and durum='takip') then raise exception 'Uzlaşma sözü takip süresindeyken yeni müzakere başlatılamaz.'; end if;
 if exists(select 1 from oyun.sokak_gorusme where eylem_id=x.id and durum='acik') then raise exception 'Bu eylem için süren bir müzakere var.'; end if;
 if (select count(*) from oyun.sokak_gorusme where eylem_id=x.id)>=3 then raise exception 'Bir eylem için en çok 3 kez müzakere masası kurulabilir.'; end if;
 select max(sonuc_zaman) into son from oyun.sokak_gorusme where eylem_id=x.id;
 if son is not null and son>t-interval '6 hours' then raise exception 'Son müzakere yeni bitti; yenisi için 6 saat beklenir.'; end if;
 if p_temsilci is null or p_muhatap is null or p_temsilci=p_muhatap then raise exception 'Hükümet temsilcisini ve görüşülecek düzenleyiciyi seç.'; end if;
 un:=oyun.sokak_bedel_unvan(p_temsilci,x.il_id);
 if un is null then raise exception 'Hükümet temsilcisi Cumhurbaşkanı, yardımcısı, bir bakan ya da bu ilin valisi olmalı.'; end if;
 if (select yasakli from oyun.profiller where id=p_temsilci) then raise exception 'Seçilen temsilcinin hesabı kısıtlı.'; end if;
 if oyun.sokak_katilimci_mi(x.id,p_temsilci,'muhalefet') or exists(select 1 from oyun.sokak_duzenleyenler(x.id) d where d.user_id=p_temsilci) then raise exception 'Eylemin tarafı olan biri hükümeti temsil edemez.'; end if;
 if not exists(select 1 from oyun.sokak_duzenleyenler(x.id) d where d.user_id=p_muhatap) then raise exception 'Görüşülecek kişi eylemi düzenleyenlerden biri olmalı.'; end if;
 if char_length(m) not between 20 and 1000 then raise exception 'Görüşme çağrısı 20–1000 karakter olmalı.'; end if;
 if oyun.kufurlu(m) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
 insert into oyun.sokak_gorusme(eylem_id,atayan,hukumet,hukumet_unvan,org,zaman,bitis) values(x.id,u,p_temsilci,un,p_muhatap,t,t+interval '24 hours') returning id into gid;
 insert into oyun.sokak_gorusme_mesaj(gorusme_id,yazan,metin,zaman) values(gid,u,m,t);
 perform oyun.bildir(p_muhatap,format('Halk Hareketleri: hükümet eylem #%s için seninle müzakere etmek istiyor. Hükümet temsilcisi: %s %s. Halk Hareketleri › eylem › Masa bölümünden görüşebilir, uzlaşabilir ya da reddedebilirsin.',x.id,un,oyun.kad(p_temsilci)),t);
 if p_temsilci<>u then perform oyun.bildir(p_temsilci,format('Halk Hareketleri: eylem #%s için hükümet adına müzakereci olarak görevlendirildin. Muhatabın: %s. Halk Hareketleri › eylem › Masa bölümünden görüşmeyi yürüt.',x.id,oyun.kad(p_muhatap)),t); end if;
 perform oyun.sokak_duyur(x.id,format('Hükümet eylem #%s için müzakere masası kurdu. Hükümet adına %s %s, eylemi düzenleyenler adına %s görüşecek.',x.id,un,oyun.kad(p_temsilci),oyun.kad(p_muhatap)));
 return jsonb_build_object('tamam',true,'gorusme_id',gid);
end $$;

-- Görüşme işlemleri: mesaj · taslak (ortak mutabakat metni) · uzlas · reddet · aciklama
create or replace function public.sokak_gorusme_islem(p_gorusme bigint, p_islem text, p_metin text default null)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare u uuid:=auth.uid(); p oyun.profiller; g oyun.sokak_gorusme; x oyun.sokak_eylem; t timestamptz:=oyun.simdi();
        m text:=btrim(coalesce(p_metin,'')); taraf text; diger uuid; un text; yetkili boolean; son_yazan uuid; eid bigint;
begin
 if u is null then raise exception 'Oturum gerekli'; end if;
 p:=oyun.profilim(); perform pg_advisory_xact_lock(781231,1);
 if p.yasakli then raise exception 'Hesabın kısıtlı'; end if;
 select eylem_id into eid from oyun.sokak_gorusme where id=p_gorusme;
 if eid is null then raise exception 'Müzakere bulunamadı.'; end if;
 perform oyun.sokak_gorusme_sure(eid);
 select * into g from oyun.sokak_gorusme where id=p_gorusme for update;
 select * into x from oyun.sokak_eylem where id=g.eylem_id for update;
 taraf:=case when u=g.hukumet then 'hukumet' when u=g.org then 'muhalefet' end;
 yetkili:=oyun.sokak_gorusme_baslatabilir(u,x.il_id);
 if p_islem='reddet' and taraf is null and yetkili then taraf:='hukumet'; end if;
 if taraf is null then raise exception 'Bu müzakerenin tarafı değilsin.'; end if;
 diger:=case when u=g.org then g.hukumet else g.org end;
 un:=case when taraf='hukumet' then coalesce(oyun.sokak_bedel_unvan(u,x.il_id),'Hükümet temsilcisi') else 'Eylem temsilcisi' end;

 if p_islem='aciklama' then
  if u not in (g.hukumet,g.org) then raise exception 'Açıklamayı yalnız müzakerenin iki temsilcisi yapabilir.'; end if;
  if g.durum<>'acik' and coalesce(g.sonuc_zaman,g.zaman)<t-interval '24 hours' then raise exception 'Açıklama süresi doldu (müzakere bittikten sonra 24 saat).'; end if;
  if char_length(m) not between 30 and 2000 then raise exception 'Açıklama 30–2000 karakter olmalı.'; end if;
  if oyun.kufurlu(m) then raise exception 'Açıklamada uygunsuz bir ifade var.'; end if;
  if (select count(*) from oyun.sokak_aciklama sa where sa.gorusme_id=g.id and sa.yapan=u and sa.taraf<>'ortak')>=3 then raise exception 'Bir müzakere için en çok 3 açıklama yapabilirsin.'; end if;
  if exists(select 1 from oyun.sokak_aciklama sa where sa.gorusme_id=g.id and sa.yapan=u and sa.taraf<>'ortak' and sa.zaman>t-interval '30 minutes') then raise exception 'İki açıklama arasında 30 dakika beklenir.'; end if;
  insert into oyun.sokak_aciklama(eylem_id,yapan,taraf,metin,zaman,gorusme_id) values(x.id,u,taraf,m,t,g.id);
  perform oyun.sokak_duyur(x.id,format('Eylem #%s müzakeresi · %s %s açıklama yaptı: %s',x.id,un,oyun.kad(u),left(m,450)));
  return jsonb_build_object('tamam',true);
 end if;

 if g.durum<>'acik' then raise exception 'Bu müzakere kapandı.'; end if;
 if u=g.hukumet and oyun.sokak_bedel_unvan(u,x.il_id) is null and p_islem<>'reddet' then raise exception 'Görevin sona erdiği için hükümeti temsil edemezsin; makam yeni bir temsilci görevlendirmeli.'; end if;

 if p_islem='mesaj' then
  if u not in (g.hukumet,g.org) then raise exception 'Yalnız iki temsilci yazabilir.'; end if;
  if char_length(m) not between 2 and 1000 then raise exception 'Mesaj 2–1000 karakter olmalı.'; end if;
  if oyun.kufurlu(m) then raise exception 'Mesajında uygunsuz bir ifade var.'; end if;
  if (select count(*) from oyun.sokak_gorusme_mesaj where gorusme_id=g.id and yazan=u)>=80 then raise exception 'Bu müzakerede mesaj hakkın doldu; ortak metni hazırlayıp sonuca bağlayın.'; end if;
  if (select count(*) from oyun.sokak_gorusme_mesaj where gorusme_id=g.id and yazan=u and zaman>t-interval '1 minute')>=6 then raise exception 'Çok hızlı yazıyorsun; biraz bekle.'; end if;
  select yazan into son_yazan from oyun.sokak_gorusme_mesaj where gorusme_id=g.id order by id desc limit 1;
  insert into oyun.sokak_gorusme_mesaj(gorusme_id,yazan,metin,zaman) values(g.id,u,m,t);
  if son_yazan is distinct from u then perform oyun.bildir(diger,format('Halk Hareketleri: eylem #%s müzakeresinde %s sana yazdı. Halk Hareketleri › eylem › Masa.',x.id,oyun.kad(u)),t); end if;
  return jsonb_build_object('tamam',true);

 elsif p_islem='taslak' then
  if u not in (g.hukumet,g.org) then raise exception 'Ortak metni yalnız iki temsilci yazabilir.'; end if;
  if char_length(m) not between 30 and 2000 then raise exception 'Ortak mutabakat metni 30–2000 karakter olmalı.'; end if;
  if oyun.kufurlu(m) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
  update oyun.sokak_gorusme set taslak=m, taslak_yazan=u, taslak_zaman=t, hukumet_onay=(u=g.hukumet), org_onay=(u=g.org) where id=g.id;
  perform oyun.bildir(diger,format('Halk Hareketleri: eylem #%s müzakeresinde %s ortak mutabakat metni önerdi. Metni okuyup uzlaşabilir, değiştirebilir ya da reddedebilirsin. Halk Hareketleri › eylem › Masa.',x.id,oyun.kad(u)),t);
  return jsonb_build_object('tamam',true);

 elsif p_islem='uzlas' then
  if u not in (g.hukumet,g.org) then raise exception 'Uzlaşmayı yalnız iki temsilci onaylayabilir.'; end if;
  if g.taslak is null then raise exception 'Önce ortak mutabakat metni yazılmalı.'; end if;
  if u=g.hukumet then g.hukumet_onay:=true; else g.org_onay:=true; end if;
  update oyun.sokak_gorusme set hukumet_onay=g.hukumet_onay, org_onay=g.org_onay where id=g.id;
  if not (g.hukumet_onay and g.org_onay) then
   perform oyun.bildir(diger,format('Halk Hareketleri: eylem #%s müzakeresinde %s ortak metni onayladı; senin onayın bekleniyor. Halk Hareketleri › eylem › Masa.',x.id,oyun.kad(u)),t);
   return jsonb_build_object('tamam',true,'uzlasti',false);
  end if;
  update oyun.sokak_gorusme set durum='uzlasti', sonuc_zaman=t, sonuc_not='Ortak mutabakat metni iki tarafça onaylandı.' where id=g.id;
  insert into oyun.sokak_aciklama(eylem_id,yapan,taraf,metin,zaman,gorusme_id) values(x.id,g.hukumet,'ortak',g.taslak,t,g.id);
  update oyun.il_durum set memnuniyet=least(100,memnuniyet+2) where il_id=x.il_id;
  update oyun.sokak_eylem set kapanma_nedeni='mutabakat' where id=x.id;
  perform oyun.sokak_eylemi_kapat(x.id,format('Eylem #%s mutabakatla sona erdi. Hükümet adına %s %s ile eylemi düzenleyenler adına %s ortak metinde uzlaştı. ORTAK MUTABAKAT METNİ: %s',
     x.id,g.hukumet_unvan,oyun.kad(g.hukumet),oyun.kad(g.org),left(g.taslak,600)));
  return jsonb_build_object('tamam',true,'uzlasti',true);

 elsif p_islem='reddet' then
  if char_length(m)>500 then raise exception 'Gerekçe en çok 500 karakter olabilir.'; end if;
  if m<>'' and oyun.kufurlu(m) then raise exception 'Gerekçede uygunsuz bir ifade var.'; end if;
  update oyun.sokak_gorusme set durum=case when taraf='muhalefet' then 'reddedildi' else 'cekildi' end, sonuc_zaman=t, sonuc_not=nullif(m,'') where id=g.id;
  perform oyun.sokak_duyur(x.id,case when taraf='muhalefet'
     then format('Eylem #%s: düzenleyenler adına %s hükümetle müzakereyi reddetti; eylem devam ediyor.',x.id,oyun.kad(u))
     else format('Eylem #%s: hükümet müzakere masasından çekildi; eylem devam ediyor.',x.id) end||case when m<>'' then ' Gerekçe: '||m else '' end);
  return jsonb_build_object('tamam',true);
 end if;
 raise exception 'Bilinmeyen işlem.';
end $$;

-- Masa ekranı için müzakere paneli
create or replace function public.sokak_gorusme_panel(p_eylem bigint)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare u uuid:=auth.uid(); x oyun.sokak_eylem; t timestamptz:=oyun.simdi(); g oyun.sokak_gorusme; aktif boolean; yetki boolean; taraf text;
        gj jsonb; adaylar jsonb:='[]'; duz jsonb:='[]'; engel text; n int; son timestamptz; son_yazan uuid;
begin
 if u is null then raise exception 'Oturum gerekli'; end if;
 select * into x from oyun.sokak_eylem where id=p_eylem;
 if x.id is null then raise exception 'Eylem bulunamadı'; end if;
 perform oyun.sokak_gorusme_sure(x.id);
 aktif:=x.durum='aktif' and x.bitis>t;
 yetki:=aktif and oyun.sokak_gorusme_baslatabilir(u,x.il_id);
 select * into g from oyun.sokak_gorusme where eylem_id=x.id order by id desc limit 1;
 select count(*), max(sonuc_zaman) into n, son from oyun.sokak_gorusme where eylem_id=x.id;
 if yetki then
  engel:=case when g.id is not null and g.durum='acik' then 'Süren bir müzakere var.'
              when exists(select 1 from oyun.sokak_soz where eylem_id=x.id and durum='takip') then 'Uzlaşma sözü takip süresinde.'
              when n>=3 then 'Bu eylem için 3 müzakere hakkı doldu.'
              when son is not null and son>t-interval '6 hours' then 'Yeni müzakere için bekleme süresi var.' end;
  if engel is null then
   select coalesce(jsonb_agg(jsonb_build_object('id',q.uid,'ad',oyun.kad(q.uid),'unvan',oyun.sokak_bedel_unvan(q.uid,x.il_id),'ben',q.uid=u) order by q.sira, oyun.kad(q.uid)),'[]'::jsonb) into adaylar
     from (select m.user_id uid, min(case m.tur when 'cb' then 1 when 'cb_yardimcisi' then 2 else 3 end) sira from oyun.makamlar m
            where m.bit is null and m.tur in ('cb','cb_yardimcisi','bakan') group by m.user_id
           union all
           select a.hedef, 4 from oyun.icisleri_atama a where a.tur='vali' and a.il_id=x.il_id and a.durum='aktif' and (a.bitis is null or a.bitis>t)
             and not exists(select 1 from oyun.makamlar m where m.user_id=a.hedef and m.bit is null and m.tur in ('cb','cb_yardimcisi','bakan'))) q
     join oyun.profiller pr on pr.id=q.uid where not pr.yasakli and not oyun.sokak_katilimci_mi(x.id,q.uid,'muhalefet');
   select coalesce(jsonb_agg(jsonb_build_object('id',d.user_id,'ad',oyun.kad(d.user_id),'rol',substr(d.rol,3)) order by d.rol),'[]'::jsonb) into duz from oyun.sokak_duzenleyenler(x.id) d;
  end if;
 end if;
 if g.id is not null then
  taraf:=case when u=g.hukumet then 'hukumet' when u=g.org then 'muhalefet' end;
  select yazan into son_yazan from oyun.sokak_gorusme_mesaj where gorusme_id=g.id order by id desc limit 1;
  gj:=jsonb_build_object('id',g.id,'durum',g.durum,'zaman',g.zaman,'bitis',g.bitis,'sonuc_zaman',g.sonuc_zaman,'sonuc_not',g.sonuc_not,
   'hukumet',oyun.kad(g.hukumet),'hukumet_unvan',g.hukumet_unvan,'org',oyun.kad(g.org),'atayan',oyun.kad(g.atayan),
   'tarafim',taraf,'geri_cekebilirim',g.durum='acik' and taraf is null and yetki,
   'hukumet_onay',g.hukumet_onay,'org_onay',g.org_onay,
   'taslak',case when taraf is not null or u=g.atayan or g.durum='uzlasti' then g.taslak end,
   'taslak_var',g.taslak is not null,
   'taslak_yazan',case when g.taslak_yazan=g.hukumet then 'hukumet' when g.taslak_yazan=g.org then 'muhalefet' end,'taslak_zaman',g.taslak_zaman,
   'onayim',case taraf when 'hukumet' then g.hukumet_onay when 'muhalefet' then g.org_onay end,
   'sira_bende',g.durum='acik' and taraf is not null and (
        (g.taslak is not null and not case taraf when 'hukumet' then g.hukumet_onay else g.org_onay end)
        or (son_yazan is not null and son_yazan<>u)),
   'aciklama_hakki',taraf is not null and (g.durum='acik' or coalesce(g.sonuc_zaman,g.zaman)>t-interval '24 hours')
        and (select count(*) from oyun.sokak_aciklama a where a.gorusme_id=g.id and a.yapan=u and a.taraf<>'ortak')<3,
   'mesajlar',case when taraf is not null or u=g.atayan then coalesce((select jsonb_agg(jsonb_build_object('kim',oyun.kad(mm.yazan),
        'taraf',case when mm.yazan=g.org then 'muhalefet' else 'hukumet' end,'ben',mm.yazan=u,'metin',mm.metin,'zaman',mm.zaman) order by mm.id)
        from (select * from oyun.sokak_gorusme_mesaj where gorusme_id=g.id order by id desc limit 120) mm),'[]'::jsonb) end,
   'aciklamalar',coalesce((select jsonb_agg(jsonb_build_object('taraf',a.taraf,'kim',oyun.kad(a.yapan),
        'unvan',case a.taraf when 'hukumet' then g.hukumet_unvan when 'muhalefet' then 'Eylem temsilcisi' else 'Ortak mutabakat metni' end,
        'metin',a.metin,'zaman',a.zaman) order by a.id) from oyun.sokak_aciklama a where a.gorusme_id=g.id),'[]'::jsonb));
 end if;
 return jsonb_build_object('eylem_id',x.id,'aktif',aktif,'simdi',t,'baslatabilirim',yetki and engel is null,'engel',engel,
   'adaylar',adaylar,'duzenleyenler',duz,'gorusme',gj,'sayi',n,
   'bekleyen',case when gj is not null and (gj->>'sira_bende')::boolean then 1 else 0 end);
end $$;

revoke all on function public.sokak_gorusme_baslat(bigint,uuid,uuid,text), public.sokak_gorusme_islem(bigint,text,text), public.sokak_gorusme_panel(bigint) from public, anon;
grant execute on function public.sokak_gorusme_baslat(bigint,uuid,uuid,text), public.sokak_gorusme_islem(bigint,text,text), public.sokak_gorusme_panel(bigint) to authenticated;
revoke all on function oyun.sokak_saha_unvan(uuid,integer), oyun.sokak_gorusme_baslatabilir(uuid,integer), oyun.sokak_duzenleyenler(bigint), oyun.sokak_gorusme_sure(bigint) from public, anon, authenticated;
