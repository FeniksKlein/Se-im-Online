-- =====================================================================
--  08.12.2026  BETA GRUBU GERİ BİLDİRİMLERİ (5–8 Aralık WhatsApp)
--  Hatalar
--   1) İşveren sendikası ↔ vali döngüsü: oda_tick boş başkanlığı valiye veriyor, vali_bagimsiz_tick geri alıyordu (10 dakikada bir bildirim).
--   2) Komisyon kontenjanı vekilin SEÇİLDİĞİ partiye göre hesaplanıyordu (destek #1260); artık şu anki parti (vekil_parti_sayim ile aynı kural).
--   3) Cumhurbaşkanı yardımcısı makam kabulü yapamıyordu (destek #1263). Belediye başkanının kabul daveti de yanıtlanamıyordu (il eşleşmesi).
--   4) Görevdeki vali Gündem'de "Vatandaş" görünüyordu; vali maaşının kumbaradan ayrı yattığı yazmıyordu.
--   5) Davalı olunan oyuncunun şikâyetinde "Gizle" hata veriyordu; dosya artık kendiliğinden tarafsız moderatöre gider.
--   6) Toptan teklif gelince fabrikaya, yanıtlanınca mağazaya bildirim gitmiyordu (destek #1382, #1506).
--  Öneriler
--   7) Rekabet Panosu: kıdem liderleri, vergi rekortmenleri (kişi ve şirket).
--   8) Hukuk büroları bakanlıklara da danışmanlık verir (bedel bakanlık kasasından, tavan kadrolu avukat azami maaşı).
--   9) Valiler Kararnamesi: Cumhurbaşkanı / İçişleri Bakanı tek kararla bütün valilerin yerini değiştirir (30 günde bir).
--  10) Belediye ve valiliklere yeni resmî programlar.
--  Para, makam ve oy kayıtlarına dokunmaz.
-- =====================================================================

-- ---------------------------------------------------------------- 1) sendika ↔ vali döngüsü
do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.oda_tick()'::regprocedure);
  if position('SENDIKA_VALI' in d) = 0 then
    y := replace(d,
$a$    elsif r.baskan is null or not exists (select 1 from oyun.sendika_uye su where su.sendika_id = r.id and oyun.sirket_yonetici_mi(su.sirket_id, r.baskan)) then
      select oyun.sirket_sorumlu(su.sirket_id) into yeni from oyun.sendika_uye su where su.sendika_id = r.id order by su.katilim, su.sirket_id limit 1;
      update oyun.sendika set baskan = yeni where id = r.id;$a$,
$a$    elsif r.baskan is null or not exists (select 1 from oyun.sendika_uye su where su.sendika_id = r.id and oyun.sirket_yonetici_mi(su.sirket_id, r.baskan))
       or oyun.vali_aktif(r.baskan) or exists (select 1 from oyun.profiller pr where pr.id = r.baskan and pr.yasakli) then /*SENDIKA_VALI: vali ya da kapalı hesap başkan olamaz; uygun üye yoksa makam boş kalır */
      yeni := null;
      select z.k into yeni from (select oyun.sirket_sorumlu(su.sirket_id) k, su.katilim, su.sirket_id from oyun.sendika_uye su where su.sendika_id = r.id) z
        join oyun.profiller pr on pr.id = z.k and not coalesce(pr.yasakli, false)
       where not oyun.vali_aktif(z.k) order by z.katilim, z.sirket_id limit 1;
      if yeni is not distinct from r.baskan then continue; end if;
      update oyun.sendika set baskan = yeni where id = r.id;$a$);
    if y = d then raise exception 'oda_tick yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('oyun.isen_uye_cikar(uuid,text,timestamptz)'::regprocedure);
  if position('SENDIKA_VALI' in d) = 0 then
    y := replace(d, 'select user_id into yeni from oyun.isen_uye where sendika_id = s.id order by katilim, user_id limit 1;',
                    'select user_id into yeni from oyun.isen_uye where sendika_id = s.id order by oyun.vali_aktif(user_id), katilim, user_id limit 1; /*SENDIKA_VALI*/');
    if y = d then raise exception 'isen_uye_cikar yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;

-- ---------------------------------------------------------------- 2) komisyon kontenjanı: vekilin şu anki partisi
create or replace function oyun.kom_kontenjan()
 returns table(parti_id bigint, mv integer, kontenjan integer)
 language sql stable set search_path to ''
as $function$
  /* KOM_PARTI: seçildiği parti değil, şu anki parti (vekil_parti_sayim) */
  with g as (select coalesce(v.parti_id, 0) pid, v.n from oyun.vekil_parti_sayim() v),
       b as (select oyun.kom_boyut() boyut),
       q as (select g.pid, g.n, d, g.n::numeric / d bolum from g, b, generate_series(1, b.boyut) d),
       r as (select q.pid, row_number() over (order by q.bolum desc, q.n desc, q.pid) rn from q)
  select g.pid, g.n, (select count(*)::int from r, b where r.pid = g.pid and r.rn <= b.boyut) from g
$function$;

create or replace function oyun.kom_uyeler(p_kom text)
 returns table(user_id uuid, parti_id bigint, katilma timestamptz, gecerli boolean)
 language sql stable set search_path to ''
as $function$
  /* KOM_PARTI */
  with u as (select k.user_id, coalesce(p.parti_id, 0) pid, k.katilma,
                    row_number() over (partition by coalesce(p.parti_id, 0) order by k.katilma, k.user_id) rn
             from oyun.kom_uye k join oyun.makamlar m on m.id = k.makam_id and m.bit is null and m.tur = 'mv'
             join oyun.profiller p on p.id = k.user_id and not coalesce(p.yasakli, false)
             where k.kom_kod = p_kom)
  select u.user_id, nullif(u.pid, 0), u.katilma, u.rn <= coalesce(kq.kontenjan, 0)
  from u left join oyun.kom_kontenjan() kq on kq.parti_id = u.pid
$function$;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('public.komisyon_katil(text)'::regprocedure);
  if position('KOM_PARTI' in d) = 0 then
    y := replace(d, 'where parti_id = coalesce(m.parti_id, 0);', 'where parti_id = coalesce(p.parti_id, 0); /*KOM_PARTI*/');
    y := replace(y, 'where coalesce(parti_id, 0) = coalesce(m.parti_id, 0) and gecerli;', 'where coalesce(parti_id, 0) = coalesce(p.parti_id, 0) and gecerli;');
    y := replace(y, 'case when m.parti_id is null then ''Bağımsız vekillerin''', 'case when p.parti_id is null then ''Bağımsız vekillerin''');
    if position('m.parti_id' in y) > 0 or position('KOM_PARTI' in y) = 0 then raise exception 'komisyon_katil yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;

-- ---------------------------------------------------------------- 3) + 10) resmî programlar: CB yardımcısı, vali, yeni belediye programları
create or replace function oyun.rp_makamlar(u uuid)
 returns table(makam text, il_id smallint, bakanlik text, unvan text)
 language sql stable security definer set search_path to ''
as $function$
  select m.tur, m.il_id, m.bakanlik,
         case m.tur when 'cb' then 'Cumhurbaşkanı'
                    when 'cb_yardimcisi' then 'Cumhurbaşkanı Yardımcısı'
                    when 'bakan' then (select replace(b.ad,'Bakanlığı','Bakanı') from oyun.bakanliklar b where b.kod=m.bakanlik)
                    when 'tbmm' then 'TBMM Başkanı'
                    when 'mv' then (select i.ad||' Milletvekili' from oyun.iller i where i.id=m.il_id)
                    when 'bel' then (select i.ad||' Belediye Başkanı' from oyun.iller i where i.id=m.il_id) end
  from oyun.makamlar m
  where m.user_id = u and m.bit is null and m.tur in ('cb','cb_yardimcisi','bakan','tbmm','mv','bel')
  union all
  select 'vali', a.il_id, null, i.ad || ' Valisi'
  from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
  where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
$function$;

insert into oyun.resmi_program_tur(kod,makam,kategori,ad,aciklama,sira,bekleme_saat,kaynak,maliyet,il_mod,hedef,katilim_saat,etki,il_etki,kidem_yapan,kidem_hedef,kidem_katilim,nisan,secenekler,metin_ipucu) values
('cy_kabul','cb_yardimcisi','Kabul','Makamında kabul','Bir oyuncuyu Cumhurbaşkanı Yardımcılığı makamında kabul edersin. Kabul edilen kıdem kazanır; görüşme resmî kayda geçer.',1,6,'yok',0,'yok',true,0,'{}','{}',0.2,0.5,0,null,null,'Görüşmenin konusu'),
('vl_kabul','vali','Kabul','Valilikte makam kabulü','Bir oyuncuyu valilik makamında kabul edersin. Kabul edilen kıdem kazanır.',1,6,'yok',0,'yok',true,0,'{}','{}',0.15,0.5,0,null,null,'Görüşmenin konusu'),
('vl_muhtar','vali','Program','İl muhtarlar toplantısı','İlin muhtarlarıyla sorunları görüşürsün. İlde yaşayanlar 4 saat içinde katılabilir.',2,72,'yok',0,'kendi',false,4,'{}','{"memnuniyet":0.5}',0.15,0,0.25,null,null,'Toplantının gündemi'),
('vl_okul','vali','Ziyaret','Okul ve hastane ziyareti','İldeki bir okulu ya da hastaneyi ziyaret edip eksikleri yerinde tespit edersin.',3,48,'yok',0,'kendi',false,0,'{}','{"memnuniyet":0.4}',0.15,0,0,null,null,'Ziyaret edilen yer ve not'),
('bl_muhtar','bel','Program','Mahalle muhtarları toplantısı','Mahallelerin ihtiyaçları muhtarlarla görüşülür. İlde yaşayanlar 4 saat içinde katılabilir.',8,72,'belediye',0.2,'kendi',false,4,'{}','{"memnuniyet":0.5}',0.15,0,0.25,null,null,'Toplantının gündemi'),
('bl_ulasim','bel','Hizmet','Ücretsiz toplu taşıma günü','Otobüs ve raylı sistemler bir gün boyunca ücretsiz olur; bedelini belediye karşılar.',9,96,'belediye',1.2,'kendi',false,0,'{}','{"memnuniyet":1.2}',0.15,0,0,null,null,null),
('bl_park','bel','Tören','Park ve yeşil alan açılışı','Şehre yeni bir park kazandırırsın. Gelişim ve memnuniyet artar; ilde yaşayanlar açılışa katılabilir.',10,120,'belediye',2.5,'kendi',false,4,'{}','{"gelisim":0.5,"memnuniyet":1}',0.2,0,0.25,null,null,'Parkın adı'),
('bl_spor','bel','Program','Gençlik ve spor turnuvası','Mahalleler arası turnuva düzenlenir; ilde yaşayanlar 6 saat içinde katılabilir.',11,120,'belediye',1.2,'kendi',false,6,'{}','{"memnuniyet":1.2}',0.15,0,0.3,null,null,'Turnuvanın dalı')
on conflict (kod) do update set makam=excluded.makam,kategori=excluded.kategori,ad=excluded.ad,aciklama=excluded.aciklama,sira=excluded.sira,
  bekleme_saat=excluded.bekleme_saat,kaynak=excluded.kaynak,maliyet=excluded.maliyet,il_mod=excluded.il_mod,hedef=excluded.hedef,
  katilim_saat=excluded.katilim_saat,etki=excluded.etki,il_etki=excluded.il_etki,kidem_yapan=excluded.kidem_yapan,kidem_hedef=excluded.kidem_hedef,
  kidem_katilim=excluded.kidem_katilim,nisan=excluded.nisan,secenekler=excluded.secenekler,metin_ipucu=excluded.metin_ipucu;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('public.resmi_program_panel()'::regprocedure);
  if position('cb_yardimcisi' in d) = 0 then
    y := replace(d, $a$array['cb','tbmm','bakan','bel','mv']$a$, $a$array['cb','cb_yardimcisi','tbmm','bakan','vali','bel','mv']$a$);
    if y = d then raise exception 'resmi_program_panel yaması tutmadı'; end if;
    execute y;
  end if;
  -- Makam kabulünde davet il'siz kaydedilir; belediye başkanı ve valide il eşleşmesi aranınca davet hiç kabul edilemiyordu.
  d := pg_get_functiondef('public.resmi_kabul_yanit(bigint,boolean)'::regprocedure);
  if position('KABUL_IL' in d) = 0 then
    y := replace(d, 'AND x.il_id IS NOT DISTINCT FROM d.il_id LIMIT 1;', 'AND (d.il_id IS NULL OR x.il_id IS NOT DISTINCT FROM d.il_id) /*KABUL_IL*/ LIMIT 1;');
    if y = d then raise exception 'resmi_kabul_yanit yaması tutmadı'; end if;
    execute y;
  end if;

-- ---------------------------------------------------------------- 4) vali unvanı ve maaş açıklaması
  -- 'Vali' büyük harfle: mağazadaki uygulama tanımadığı makam türünü olduğu gibi yazar ("Vali · Trabzon").
  d := pg_get_functiondef('public.durum()'::regprocedure);
  if position('VALI_MAKAM' in d) = 0 then
    y := replace(d, $a$        where m.user_id = p.id and m.bit is null
      ), '[]'::jsonb),$a$, $a$        where m.user_id = p.id and m.bit is null
      ), '[]'::jsonb) || /*VALI_MAKAM*/ coalesce((
        select jsonb_build_array(jsonb_build_object('tur','Vali','il_id',a.il_id,'il_ad',i.ad,'bas',a.bas,'kaynak','atama','bakanlik',null,'bakanlik_ad',null,
                 'gunluk_maas', round(oyun.makam_maasi('mv', null) / 30)))
        from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
        where a.hedef = p.id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t) limit 1
      ), '[]'::jsonb),$a$);
    if y = d then raise exception 'durum yaması tutmadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('oyun.vali_gorevlendir(uuid,smallint,uuid,text)'::regprocedure);
  if position('VALI_MAAS_NOT' in d) = 0 then
    y := replace(d, $a$format('%s seni %s Valiliğine atadı. Valilik makamı: Devlet › Valilik.', makam, ilad)$a$,
      $a$format('%s seni %s Valiliğine atadı. Vali maaşın (günde %s ₺) her gece doğrudan cüzdanına yatar; maaş kumbarasındaki tutardan ayrıdır. Valilik makamı: Devlet › Valilik.', makam, ilad, oyun.tl(round(oyun.makam_maasi('mv', null) / 30))) /*VALI_MAAS_NOT*/$a$);
    if y = d then raise exception 'vali_gorevlendir yaması tutmadı'; end if;
    execute y;
  end if;

-- ---------------------------------------------------------------- 5) çıkar çatışması: hata yerine kendiliğinden devir
  d := pg_get_functiondef('public.admin_sikayet_karar(text,bigint,text,text)'::regprocedure);
  if position('CIKAR_DEVIR' in d) = 0 then
    y := replace(d, $a$  /* cikar_yon */ if p_islem <> 'yok_say' then perform oyun.korunan_hedef_ceza(p, h.id);$a$,
$a$  if p_islem <> 'yok_say' and oyun.mod_ceza_engeli(p.id, h.id) is not null then /*CIKAR_DEVIR*/
    perform oyun.mod_koruma(p, h.id);
    perform oyun.mod_devir_ac(p, 'sikayet', p_tur || ':' || coalesce(p_kayit, 0)::text || ':' || h.id::text, h.id, 'sikayet', oyun.mod_ceza_engeli(p.id, h.id));
    return public.admin_sikayetler('yeni');
  end if;
  /* cikar_yon */ if p_islem <> 'yok_say' then perform oyun.korunan_hedef_ceza(p, h.id);$a$);
    if y = d then raise exception 'admin_sikayet_karar yaması tutmadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.admin_akis_karar(bigint,text)'::regprocedure);
  if position('CIKAR_DEVIR' in d) = 0 then
    y := replace(d, $a$  /* cikar_yon */ if p_islem <> 'yok_say' then perform oyun.korunan_hedef_ceza(p, h.id);$a$,
$a$  if p_islem <> 'yok_say' and oyun.mod_ceza_engeli(p.id, h.id) is not null then /*CIKAR_DEVIR*/
    perform oyun.mod_koruma(p, h.id);
    perform oyun.mod_devir_ac(p, 'akis', p_id::text, h.id, 'sikayet', oyun.mod_ceza_engeli(p.id, h.id));
    return public.admin_akis_sikayetleri();
  end if;
  /* cikar_yon */ if p_islem <> 'yok_say' then perform oyun.korunan_hedef_ceza(p, h.id);$a$);
    if y = d then raise exception 'admin_akis_karar yaması tutmadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('oyun.mod_devir_ac(oyun.profiller,text,text,uuid,text,text,bigint)'::regprocedure);
  if position('lehine kararın' in d) > 0 then
    execute replace(replace(d, 'bekliyor; lehine kararın uygulanmadı', 'bekliyor; kararın uygulanmadı'), 'için lehine kararın uygulanmadı', 'için kararın uygulanmadı');
  end if;

-- ---------------------------------------------------------------- 6) toptan teklif bildirimleri
  d := pg_get_functiondef('public.kamu_toptan_islem(text,bigint,bigint,bigint,text,integer)'::regprocedure);
  if position('TOPTAN_BILDIR' in d) = 0 then
    y := replace(d, $a$  RETURN jsonb_build_object('id',i,'durum','teklif','birim_fiyat',st.satis_fiyati);$a$,
$a$  PERFORM oyun.toptan_bildir(i,'teklif',u); /*TOPTAN_BILDIR*/
  RETURN jsonb_build_object('id',i,'durum','teklif','birim_fiyat',st.satis_fiyati);$a$);
    if y = d then raise exception 'kamu_toptan_islem yaması 1 tutmadı'; end if;
    d := y;
    y := replace(d, $a$  UPDATE oyun.kamu_toptan_teklif SET durum='ret',bitis=now() WHERE id=d.id;$a$,
$a$  UPDATE oyun.kamu_toptan_teklif SET durum='ret',bitis=now() WHERE id=d.id;
  PERFORM oyun.toptan_bildir(d.id,'ret',u);$a$);
    if y = d then raise exception 'kamu_toptan_islem yaması 2 tutmadı'; end if;
    d := y;
    y := replace(d, $a$  UPDATE oyun.kamu_toptan_teklif SET durum='tamam',bitis=now() WHERE id=d.id;$a$,
$a$  UPDATE oyun.kamu_toptan_teklif SET durum='tamam',bitis=now() WHERE id=d.id;
  PERFORM oyun.toptan_bildir(d.id,'tamam',u);$a$);
    if y = d then raise exception 'kamu_toptan_islem yaması 3 tutmadı'; end if;
    execute y;
  end if;

-- ---------------------------------------------------------------- 7) Rekabet Panosu: kıdem ve vergi
  d := pg_get_functiondef('oyun.rekabet_yenile()'::regprocedure);
  if position('vergi_sirket' in d) = 0 then
    y := replace(d, $a$'[]'::jsonb)) into v;$a$, $a$'[]'::jsonb),
 'kidem',coalesce((select jsonb_agg((to_jsonb(x)-'id') order by deger desc,ad,id) from (select o.id,o.ad,round(c.kidem,1) deger from oyuncu o join oyun.cuzdan c on c.user_id=o.id where c.kidem>0 order by c.kidem desc,o.ad,o.id limit 10)x),'[]'::jsonb),
 'vergi',coalesce((select jsonb_agg((to_jsonb(x)-'id') order by deger desc,ad,id) from (select o.id,o.ad,round(z.v) deger from (select h.user_id,sum(h.vergi) v from oyun.hesap_hareket h where h.vergi>0 and h.zaman>=now()-interval '30 days' group by h.user_id) z join oyuncu o on o.id=z.user_id order by z.v desc,o.ad,o.id limit 10)x),'[]'::jsonb),
 'vergi_sirket',coalesce((select jsonb_agg((to_jsonb(x)-'id') order by deger desc,ad,id) from (select s.id,s.ad,round(z.v) deger from (select e.sirket_id,sum(e.tutar) v from oyun.eko_vergi_hareket e where e.tutar>0 and e.zaman>=now()-interval '30 days' group by e.sirket_id) z join sirket s on s.id=z.sirket_id order by z.v desc,s.ad,s.id limit 10)x),'[]'::jsonb)) into v;$a$);
    if y = d then raise exception 'rekabet_yenile yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;

create or replace function oyun.toptan_bildir(p_teklif bigint, p_olay text, p_yapan uuid)
 returns void language plpgsql set search_path to ''
as $function$
declare x oyun.kamu_toptan_teklif; a text; s text; kime uuid; urun text;
begin
  select * into x from oyun.kamu_toptan_teklif where id = p_teklif;
  if x.id is null then return; end if;
  select ad into a from oyun.sirketler where id = x.alici;
  select ad into s from oyun.sirketler where id = x.satici;
  urun := coalesce((select k.ad from oyun.eko_urun_katalog k where k.kod = x.urun), x.urun);
  kime := case when p_olay = 'teklif' then oyun.sirket_sorumlu(x.satici) else x.teklif_eden end;
  if kime is null or kime = p_yapan then return; end if;
  perform oyun.bildir(kime, case p_olay
    when 'teklif' then format('%s, %s fabrikandan %s adet %s almak istiyor: toplam %s ₺. 24 saat içinde Şirketler Arası Ticaret ekranından kabul et ya da reddet.', a, s, x.adet, urun, oyun.tl(round(x.birim_fiyat * x.adet)))
    when 'tamam' then format('%s toptan siparişini kabul etti: %s adet %s, %s mağazasının stoğuna geçti (%s ₺).', s, x.adet, urun, a, oyun.tl(round(x.birim_fiyat * x.adet)))
    else format('%s toptan siparişini reddetti: %s adet %s.', s, x.adet, urun) end, oyun.simdi());
end $function$;
revoke all on function oyun.toptan_bildir(bigint, text, uuid) from public, anon, authenticated;

create index if not exists hesap_hareket_vergi_zaman_idx on oyun.hesap_hareket (zaman) include (user_id, vergi) where vergi > 0;

-- ---------------------------------------------------------------- 8) hukuk bürosu → bakanlık danışmanlığı
alter table oyun.bakanliklar add column if not exists no bigint generated by default as identity;
create unique index if not exists bakanliklar_no_uq on oyun.bakanliklar (no);
alter table oyun.hukuk_danismanlik drop constraint if exists hukuk_danismanlik_kurum_tur_check;
alter table oyun.hukuk_danismanlik add constraint hukuk_danismanlik_kurum_tur_check check (kurum_tur in ('sirket','parti','bakanlik'));
alter table oyun.hukuk_danismanlik_talep drop constraint if exists hukuk_danismanlik_talep_kurum_tur_check;
alter table oyun.hukuk_danismanlik_talep add constraint hukuk_danismanlik_talep_kurum_tur_check check (kurum_tur in ('sirket','parti','bakanlik'));

-- Kamu parası: bakanlık sözleşmesinin aylık tavanı kadrolu avukatın azami maaşı kadardır (tarife: bakanlik_danismanlik_aylik_max).
create or replace function oyun.bakanlik_danismanlik_tavan(p_gun integer)
 returns numeric language sql stable set search_path to ''
as $function$ select round(oyun.gozalti_ayar('bakanlik_danismanlik_aylik_max', oyun.gozalti_ayar('bakanlik_avukat_maas_max', 250000)) * p_gun / 30) $function$;
revoke all on function oyun.bakanlik_danismanlik_tavan(integer) from public, anon, authenticated;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.hukuk_kurum_yetkili(text,bigint,uuid)'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, '    else false end', '    when ''bakanlik'' then exists (select 1 from oyun.bakanliklar b where b.no = p_id and b.aktif and oyun.bm_yetki(u, b.kod) is not null)
    else false end');
    if y = d then raise exception 'hukuk_kurum_yetkili yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('oyun.hukuk_kurum_ode(text,bigint,numeric,text,timestamptz)'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, '  else raise exception ''Kurum türü geçersiz.'';', '  elsif p_tur = ''bakanlik'' then
    perform oyun.bakanlik_hukuk_ode((select b.kod from oyun.bakanliklar b where b.no = p_id), tutar, p_aciklama);
  else raise exception ''Kurum türü geçersiz.'';');
    if y = d then raise exception 'hukuk_kurum_ode yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.hukuk_danismanlik_teklif(text,bigint,integer,numeric,text)'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, '  else raise exception ''Danışmanlık yalnız şirketlere ve siyasi partilere verilebilir.''; end if;',
'  elsif p_kurum_tur = ''bakanlik'' then
    select bk.ad, oyun.bakanlik_temsilci(bk.kod) into ad, u from oyun.bakanliklar bk where bk.no = p_kurum_id and bk.aktif;
    if p_ucret > oyun.bakanlik_danismanlik_tavan(p_gun) then
      raise exception ''Bakanlıkla % günlük sözleşmenin bedeli en çok % ₺ olabilir.'', p_gun, oyun.tl(oyun.bakanlik_danismanlik_tavan(p_gun)); end if;
  else raise exception ''Danışmanlık yalnız şirketlere, siyasi partilere ve bakanlıklara verilebilir.''; end if;');
    if y = d then raise exception 'hukuk_danismanlik_teklif yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.hukuk_danismanlik_kurumum()'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, '            and oyun.sirket_yonetici_mi(s.kurum_id, p.id)))), ''[]''::jsonb);',
'            and oyun.sirket_yonetici_mi(s.kurum_id, p.id))
        or (s.kurum_tur = ''bakanlik'' and s.kurum_id in (select bk.no from oyun.bakanliklarim(p.id) x join oyun.bakanliklar bk on bk.kod = x.kod)))), ''[]''::jsonb);');
    if y = d then raise exception 'hukuk_danismanlik_kurumum yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.hukuk_danismanlik_kurumlarim()'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, '    ) x), ''[]''::jsonb);', '      union
      select ''bakanlik''::text, bk.no, bk.ad from oyun.bakanliklarim(p.id) z join oyun.bakanliklar bk on bk.kod = z.kod
    ) x), ''[]''::jsonb);');
    if y = d then raise exception 'hukuk_danismanlik_kurumlarim yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.hukuk_danismanlik_talep(bigint,text,bigint,integer,text)'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, 'if p_kurum_tur not in (''parti'', ''sirket'') then raise exception ''Danışmanlık yalnız şirketler ve siyasi partiler için istenebilir.''; end if;',
                    'if p_kurum_tur not in (''parti'', ''sirket'', ''bakanlik'') then raise exception ''Danışmanlık yalnız şirketler, siyasi partiler ve bakanlıklar için istenebilir.''; end if;');
    if y = d then raise exception 'hukuk_danismanlik_talep yaması 1 tutmadı'; end if;
    d := y;
    y := replace(d, '  else select s.ad into ad from oyun.sirketler s where s.id = p_kurum_id; end if;',
'  elsif p_kurum_tur = ''bakanlik'' then select bk.ad into ad from oyun.bakanliklar bk where bk.no = p_kurum_id;
  else select s.ad into ad from oyun.sirketler s where s.id = p_kurum_id; end if;');
    if y = d then raise exception 'hukuk_danismanlik_talep yaması 2 tutmadı'; end if;
    d := y;
    y := replace(d, 'case when p_kurum_tur = ''parti'' then ''siyasi parti'' else ''şirket'' end', 'case p_kurum_tur when ''parti'' then ''siyasi parti'' when ''bakanlik'' then ''bakanlık'' else ''şirket'' end');
    if y = d then raise exception 'hukuk_danismanlik_talep yaması 3 tutmadı'; end if;
    y := replace(y, 'şirkette yönetici olmalısın.', 'şirkette yönetici, bakanlıkta bakan olmalısın.');
    execute y;
  end if;

  d := pg_get_functiondef('public.hukuk_danismanlik_karar(bigint,boolean)'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, '  perform oyun.hukuk_kurum_ode(s.kurum_tur,',
'  if s.kurum_tur = ''bakanlik'' and s.ucret > oyun.bakanlik_danismanlik_tavan(s.gun) then raise exception ''Sözleşme bedeli bakanlıklar için güncel tavanı aşıyor; büro yeni teklif göndermeli.''; end if;
  perform oyun.hukuk_kurum_ode(s.kurum_tur,');
    if y = d then raise exception 'hukuk_danismanlik_karar yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.hukuk_gorev_teklif(bigint,bigint,text)'::regprocedure);
  if position('bakanlik' in d) = 0 then
    y := replace(d, 'd.davali_kurum_id = s.kurum_id::text then ''davali'' end;',
'd.davali_kurum_id = s.kurum_id::text then ''davali''
             when s.kurum_tur = ''bakanlik'' and oyun.dava_bakanlik(d, ''davali'') = (select bk.kod from oyun.bakanliklar bk where bk.no = s.kurum_id) then ''davali''
             when s.kurum_tur = ''bakanlik'' and oyun.dava_bakanlik(d, ''davaci'') = (select bk.kod from oyun.bakanliklar bk where bk.no = s.kurum_id) then ''davaci'' end;');
    if y = d then raise exception 'hukuk_gorev_teklif yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.hukuk_gorev_yanit(bigint,boolean)'::regprocedure);
  if position('dava_bakanlik' in d) = 0 then
    y := replace(d, 'm := oyun.hukuk_zorunlu_temsilci(d, g.taraf);', 'm := coalesce(oyun.bakanlik_temsilci(oyun.dava_bakanlik(d, g.taraf)), oyun.hukuk_zorunlu_temsilci(d, g.taraf));');
    if y = d then raise exception 'hukuk_gorev_yanit yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;

-- Büro sahibinin teklif ekranı için bakanlık listesi (yalnız ad ve numara)
create or replace function public.hukuk_bakanlik_listesi()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', b.no, 'ad', b.ad) order by b.sira, b.ad) from oyun.bakanliklar b where b.aktif), '[]'::jsonb);
end $function$;

-- ---------------------------------------------------------------- 9) Valiler Kararnamesi
create table if not exists oyun.vali_kararname (
  id bigserial primary key,
  imzalayan uuid not null references oyun.profiller(id),
  makam text not null,
  gerekce text not null,
  vali_sayi integer not null,
  liste jsonb not null,
  zaman timestamptz not null
);
alter table oyun.vali_kararname enable row level security;
revoke all on oyun.vali_kararname from public, anon, authenticated;

-- Başarı puanı (0–100): görev karnesi %60, faaliyet (tamamlanan görev, etkinlik, kurul, duyuru) %25, oyunda aktiflik %15. Son 30 gün, bütün valilikleri birlikte.
create or replace function oyun.vali_basari(u uuid)
 returns numeric language sql stable set search_path to ''
as $function$
  select round(
      0.60 * coalesce(100.0 * g.tamam / nullif(g.tamam + g.kacan, 0), 50)
    + 0.25 * least(100, 4 * g.tamam + 8 * (select count(*) from oyun.vali_etkinlik e where e.vali = u and e.olusturma > t.z - interval '30 days')
                              + 8 * (select count(*) from oyun.vali_kurul k where k.vali = u and k.bas > t.z - interval '30 days')
                              + 4 * (select count(*) from oyun.vali_duyuru y where y.vali = u and not coalesce(y.kaldirildi, false) and y.zaman > t.z - interval '30 days'))
    + 0.15 * (select case when p.son_gorulme > t.z - interval '1 day' then 100 when p.son_gorulme > t.z - interval '3 days' then 60
                          when p.son_gorulme > t.z - interval '7 days' then 25 else 0 end from oyun.profiller p where p.id = u))
  from (select oyun.simdi() z) t,
       lateral (select count(*) filter (where v.durum = 'tamam') tamam, count(*) filter (where v.durum = 'kacirildi') kacan
                  from oyun.vali_gorev v where v.vali = u and v.olusturma > t.z - interval '30 days') g
$function$;
revoke all on function oyun.vali_basari(uuid) from public, anon, authenticated;

create or replace function public.vali_kararname_durum()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.vali_kararname; y text := oyun.vali_atama_yetkili(p.id);
begin
  select * into s from oyun.vali_kararname order by id desc limit 1;
  return jsonb_build_object('yetkili', y is not null, 'bekleme_gun', 30, 'en_az', 5,
    'sonraki', case when s.zaman + interval '30 days' > t then s.zaman + interval '30 days' end,
    'son', case when s.id is not null then jsonb_build_object('imzalayan', oyun.kad(s.imzalayan), 'makam', s.makam, 'gerekce', s.gerekce, 'vali_sayi', s.vali_sayi, 'zaman', s.zaman, 'liste', s.liste) end,
    'valiler', case when y is not null then (select coalesce(jsonb_agg(jsonb_build_object('vali', oyun.kad(q.hedef), 'il', q.il, 'puan', q.puan) order by q.puan desc, q.il), '[]'::jsonb)
      from (select a.hedef, i.ad il, oyun.vali_basari(a.hedef) puan from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
             where a.tur = 'vali' and a.durum = 'aktif' and a.bitis is null) q) end);
end $function$;

create or replace function public.vali_kararname(p_gerekce text)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); y text := oyun.vali_atama_yetkili(p.id); g text;
  son timestamptz; kisi uuid[]; eski smallint[]; yeni smallint[]; ids bigint[]; n int; i int; z smallint; makam text; liste jsonb := '[]'::jsonb; kid bigint; metin text;
begin
  if y is null then raise exception 'Valiler Kararnamesini yalnız Cumhurbaşkanı veya İçişleri Bakanı çıkarabilir.'; end if;
  g := btrim(regexp_replace(coalesce(p_gerekce, ''), '\s+', ' ', 'g'));
  if char_length(g) < 20 or char_length(g) > 500 then raise exception 'Gerekçe 20 ile 500 karakter arasında olmalı.'; end if;
  perform pg_advisory_xact_lock(77118, 1);
  select max(k.zaman) into son from oyun.vali_kararname k;
  if son + interval '30 days' > t then
    raise exception 'Valiler Kararnamesi 30 günde bir çıkarılabilir. Yeni kararname: % sonrası.', to_char((son + interval '30 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
  makam := case y when 'cb' then 'Cumhurbaşkanı' else 'İçişleri Bakanı' end;

  -- Süreli atamalar, işgal altındaki valilikler ve başka göreve geçmekte olanlar kapsam dışı
  select array_agg(q.id order by q.sira), array_agg(q.hedef order by q.sira), array_agg(q.il_id order by q.sira)
    into ids, kisi, eski
    from (select a.id, a.hedef, a.il_id, row_number() over (order by oyun.vali_basari(a.hedef) + random() * 15 desc, a.id) sira
            from oyun.icisleri_atama a
            join oyun.vali_havuz h on h.user_id = a.hedef and h.durum = 'aday'
            join oyun.profiller pr on pr.id = a.hedef and not coalesce(pr.yasakli, false)
           where a.tur = 'vali' and a.durum = 'aktif' and a.bitis is null
             and oyun.vali_devlet_gorevi(a.hedef) is null
             and not exists (select 1 from oyun.sokak_isgal s where s.il_id = a.il_id and s.bina = 'valilik' and s.durum = 'aktif' and s.bitis > t)) q;
  n := coalesce(cardinality(kisi), 0);
  if n < 5 then raise exception 'Kararname için görevde en az 5 vali olmalı (şu an %).', n; end if;

  -- İller büyüklüğe göre (milletvekili sayısı), küçük bir kura payıyla: başarılı vali büyük ile gider
  select array_agg(x.il order by x.m + random() * 4 desc, x.il) into yeni
    from (select i2.id il, i2.mv m from unnest(eski) e(id) join oyun.iller i2 on i2.id = e.id) x;
  -- Kimse kendi ilinde kalmaz
  for i in 1..n loop
    if yeni[i] = eski[i] then
      if i < n then z := yeni[i]; yeni[i] := yeni[i + 1]; yeni[i + 1] := z;
      else z := yeni[i]; yeni[i] := yeni[i - 1]; yeni[i - 1] := z; end if;
    end if;
  end loop;

  update oyun.icisleri_atama a set durum = 'alindi', bitis = t, kapatma_gerekce = format('Valiler Kararnamesi (%s kararı): başka ile atandı.', makam) where a.id = any (ids);
  update oyun.kamu_kurum_atama set durum = 'gorevden_alindi', yanit_at = now() where gorev = 'vali' and durum = 'aktif' and il_id = any (eski);
  update oyun.icisleri_atama set durum = 'suresi_doldu' where tur = 'vali' and durum = 'teklif' and (il_id = any (eski) or hedef = any (kisi));
  for i in 1..n loop
    insert into oyun.icisleri_atama(il_id, tur, hedef, bakan, gerekce, durum, olusturma, cevap_at, bas, bitis)
      values (yeni[i], 'vali', kisi[i], p.id, format('Valiler Kararnamesi (%s kararı) ile il değişikliği.', makam), 'aktif', t, t, t, null);
    perform oyun.vali_kayit(kisi[i], 'nakil', yeni[i], p.id, format('Valiler Kararnamesi: %s → %s', (select ad from oyun.iller where id = eski[i]), (select ad from oyun.iller where id = yeni[i])));
    perform oyun.bildir(kisi[i], format('Valiler Kararnamesi: %s Valiliğinden %s Valiliğine atandın (%s kararı). Maaşın ve vali kıdemin sürüyor; yeni görevlerin Devlet › Valilik ekranında.',
      (select ad from oyun.iller where id = eski[i]), (select ad from oyun.iller where id = yeni[i]), makam), t);
    liste := liste || jsonb_build_array(jsonb_build_object('vali', oyun.kad(kisi[i]), 'eski', (select ad from oyun.iller where id = eski[i]), 'yeni', (select ad from oyun.iller where id = yeni[i])));
  end loop;
  update oyun.vali_havuz set atama_sayisi = atama_sayisi + 1 where user_id = any (kisi);
  insert into oyun.vali_kararname(imzalayan, makam, gerekce, vali_sayi, liste, zaman) values (p.id, makam, g, n, liste, t) returning id into kid;
  select string_agg(format('%s: %s', q ->> 'yeni', q ->> 'vali'), ', ' order by q ->> 'yeni') into metin from jsonb_array_elements(liste) q;
  perform oyun.olay('makam', format('Valiler Kararnamesi yayımlandı: %s %s kararıyla %s ilin valisi değişti.', makam, oyun.kad(p.id), n), null, null, t);
  perform oyun.gazete_ekle('duyuru', 'Valiler Kararnamesi #' || kid, format('%s vali yer değiştirdi. Gerekçe: %s Yeni görev yerleri: %s.', n, g, metin), kid, t);
  return public.vali_kararname_durum();
end $function$;

revoke all on function public.vali_kararname_durum(), public.vali_kararname(text), public.hukuk_bakanlik_listesi() from public, anon;
grant execute on function public.vali_kararname_durum(), public.vali_kararname(text), public.hukuk_bakanlik_listesi() to authenticated;
