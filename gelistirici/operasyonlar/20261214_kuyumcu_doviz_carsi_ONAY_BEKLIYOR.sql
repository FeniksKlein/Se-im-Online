-- 14.12.2026 · ONAY BEKLİYOR (Ercan) — canlıya UYGULANMADI.
-- Otomatik güvenlik denetimi, yüzlerce oyuncunun borsa varlık değerini değiştirdiği için bu adımı sahibin onayına bıraktı.
-- Onaylanırsa: Supabase SQL Editor'de bu dosyanın tamamını çalıştır, sonra dosyayı gelistirici/sql/ altına taşıyıp sql_birlestir.js listesine ekle.
-- Ekran tarafı (piyasa.js, meslek_carsi.js) bu alanlar gelmezse eski görünümle çalışır.

-------------------------------------------------------------------------------
-- 4) KUYUMCU VE DÖVİZ BÜROSU TİCARETİ
--    Sorun (Destek #2275): Yatırım borsasında gram altın 4.715 ₺ + %0,3 komisyonla satılırken kuyumcular
--    çarşı kurundan (gerçek ons + kur motoru, 5.825 ₺) satıyordu; oyuncu kuyumcusu %24 pahalı kalıyordu.
--    Son 7 günde borsada 170 altın alımı, kuyumcularda 21. Ayrıca kuyumcuya hiç NPC müşteri gelmiyordu.
--    Çözüm:
--     a) Tek fiyat: borsadaki gram altın / dolar / avro artık çarşı kuruyla aynı (fiyat düzeltmesi;
--        adetler değişmez — eldeki altının TL değeri piyasa fiyatına çıkar).
--     b) Borsada altın ve döviz alım-satımı banka makasıyla: altın %1,5, döviz %1 (hisseler %0,3 kalır).
--        Makası düşük kuyumcu bankadan ucuz olur.
--     c) NPC müşteri: 08.00–22.00 arası her saat halk kuyumcudan altın/döviz alır ve bozdurur.
--        Hacim ilin nüfusu/alım gücüne, dükkânın makasına (ucuz olan çok satar) ve ildeki rakip sayısına bağlı.
--     d) Borsa ekranında "kuyumcuda en uygun fiyat", çarşıda alış/satış fiyatı ve NPC satış özeti.
-------------------------------------------------------------------------------
alter table oyun.meslek_islemler drop constraint if exists meslek_islemler_yon_check;
alter table oyun.meslek_islemler add constraint meslek_islemler_yon_check check (yon in ('al','sat','tedarik','npc_al','npc_sat'));

create table if not exists oyun.meslek_npc_durum(id int primary key default 1 check (id = 1), son_saat timestamptz);
insert into oyun.meslek_npc_durum(id, son_saat) values (1, null) on conflict do nothing;
alter table oyun.meslek_npc_durum enable row level security;
revoke all on table oyun.meslek_npc_durum from public, anon, authenticated;

-- Borsa komisyonu: altın %1,5, döviz %1, hisse %0,3.
create or replace function oyun.piyasa_komisyon_orani(p_sinif text)
returns numeric language sql immutable set search_path = '' as $$
  select case p_sinif when 'altin' then 0.015 when 'doviz' then 0.010 else 0.003 end
$$;

-- Çarşıda müşterinin ödeyeceği en uygun fiyat (makas + komisyon dahil, 1 birim).
create or replace function oyun.carsi_en_uygun(p_kod text)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('fiyat', round(k.fiyat * (1 + d.makas / 100) * (1 + d.komisyon_orani / 100), 2),
           'dukkan', d.ad, 'dukkan_id', d.id, 'il', (select ad from oyun.iller where id = d.il_id),
           'sayi', (select count(*) from oyun.meslek_dukkan d2 join oyun.meslek_stok s2 on s2.dukkan_id = d2.id and s2.kod = p_kod and s2.miktar >= 1 where d2.aktif))
    from oyun.meslek_dukkan d join oyun.meslek_stok s on s.dukkan_id = d.id and s.kod = p_kod and s.miktar >= 1
    join oyun.meslek_kur k on k.kod = p_kod
   where d.aktif
   order by d.makas + d.komisyon_orani, d.id limit 1
$$;

create or replace function oyun.piyasa_guncelle()
returns void language plpgsql security definer set search_path = '' as $$
declare
 r record; t timestamptz:=date_trunc('hour',now()); ts timestamptz;
 enfl numeric; buy numeric; iss numeric; haz numeric; borc numeric;
 risk numeric; deg numeric; sapma numeric; yeni numeric; i int; g0 numeric; g1 numeric; s0 numeric; s1 numeric; hs numeric; mk numeric;
begin
 perform pg_advisory_xact_lock(77890021);
 select coalesce(enflasyon,20),coalesce(buyume,2),coalesce(issizlik,10),coalesce(hazine,0)
 into enfl,buy,iss,haz from oyun.ulke where id=1;
 select coalesce(sum(anapara),0) into borc from oyun.borclar where kalan_gun>0;
 select coalesce((ayar->>'hisse_stres')::numeric,0.8) into hs from oyun.kur_motor where id=1;
 risk:=greatest(-1,least(1, (enfl-20)/100 + (iss-10)/60 - buy/40
             +least(1,borc/1000)*0.2 - greatest(-0.3,least(0.3,haz/10000))*0.3));
 for r in select * from oyun.piyasa_varlik where aktif order by kod for update loop
   ts:=r.saat; i:=0;
   -- CARSI_TEK_FIYAT_20261214: altın ve döviz borsada da çarşı kuruyla (gerçek ons + kur motoru) aynı fiyattan işler.
   mk:=null;
   if r.sinif in ('doviz','altin') then
     select k.fiyat into mk from oyun.meslek_kur k where k.kod=r.kod and k.guncelleme>now()-interval '3 hours';
   end if;
   if mk is not null and ts>=t and abs(r.fiyat/mk-1)>0.0005 then
     -- Saat içinde çarşı kuru değiştiyse son fiyatı güncelle (yeni saat satırı açmadan).
     update oyun.piyasa_fiyat set fiyat=round(mk,6) where kod=r.kod and saat=r.saat;
     update oyun.piyasa_varlik set fiyat=round(mk,6) where kod=r.kod;
     continue;
   end if;
   if ts<t-interval '168 hours' then ts:=t-interval '168 hours'; end if;
   while ts<t and i<168 loop
     ts:=ts+interval '1 hour'; i:=i+1;
     sapma:=(random()*2-1)*r.oynaklik;
     g1:=null; g0:=null;
     if mk is not null then
       yeni:=round(mk,6);
     else
       if r.sinif in ('doviz','altin') then
         g1:=oyun.kur_motor_deger(r.kod,ts); g0:=oyun.kur_motor_deger(r.kod,ts-interval '1 hour');
       end if;
       if g1 is not null and g0>0 then
         deg:=greatest(-0.08,least(0.08,g1/g0-1));
       else
         deg:=case r.sinif
           when 'doviz' then risk*0.00018 + sapma
           when 'altin' then risk*0.00007 + sapma
           else -risk*0.00025 + greatest(-0.0001,least(0.0001,buy/80000)) + sapma end;
         if r.sinif not in ('doviz','altin') then
           s1:=oyun.kur_motor_deger('STRES',ts); s0:=oyun.kur_motor_deger('STRES',ts-interval '1 hour');
           deg:=deg - coalesce((s1-s0)*hs,0);
         end if;
         deg:=greatest(-r.oynaklik*1.2-0.02,least(r.oynaklik*1.2+0.02,deg));
       end if;
       yeni:=greatest(0.000001,round(r.fiyat*(1+deg),6));
     end if;
     insert into oyun.piyasa_fiyat(kod,saat,fiyat,makro)
     values(r.kod,ts,yeni,jsonb_build_object('enflasyon',enfl,'buyume',buy,'issizlik',iss,'hazine',haz,'borc',borc,'risk',risk,
        'kur_stres',oyun.kur_motor_deger('STRES',ts)))
     on conflict do nothing;
     update oyun.piyasa_varlik set onceki=r.fiyat,fiyat=yeni,saat=ts where kod=r.kod;
     r.fiyat:=yeni;
   end loop;
 end loop;
end $$;

create or replace function public.piyasa_emir(p_kod text, p_yon text, p_tutar numeric)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid:=auth.uid(); v oyun.piyasa_varlik%rowtype;
 adet numeric(28,8); pos oyun.piyasa_pozisyon%rowtype;
 brut numeric; kom numeric; toplam numeric; oran numeric;
begin
 if u is null or not exists(select 1 from oyun.profiller where id=u) then raise exception 'Profil gerekli'; end if;
 if p_yon not in ('al','sat') or p_yon is null then raise exception 'Geçersiz işlem türü'; end if;
 if p_tutar is null or p_tutar<100 or p_tutar>100000000 then raise exception 'Tutar 100 - 100.000.000 TL arasında olmalı.'; end if;
 if p_tutar<>trunc(p_tutar,0) then raise exception 'Tutar tam TL olmalı.'; end if;
 perform oyun.piyasa_guncelle();
 select * into v from oyun.piyasa_varlik where kod=p_kod and aktif for update;
 if not found then raise exception 'Varlık bulunamadı'; end if;
 oran:=oyun.piyasa_komisyon_orani(v.sinif); -- BORSA_MAKAS_20261214
 insert into oyun.piyasa_pozisyon(user_id,kod) values(u,p_kod) on conflict do nothing;
 select * into pos from oyun.piyasa_pozisyon where user_id=u and kod=p_kod for update;
 if p_yon='al' then
   brut:=p_tutar;
   adet:=trunc(brut/v.fiyat,8);
   if adet<=0 then raise exception 'Bu tutarla alınabilecek miktar yok'; end if;
   kom:=greatest(1,round(brut*oran));
   toplam:=brut+kom;
   perform oyun.para_islem(u,-toplam,'piyasa','Yatırım alımı: '||p_kod,now());
   update oyun.piyasa_pozisyon set miktar=miktar+adet,maliyet=maliyet+brut
     where user_id=u and kod=p_kod;
 else
   adet:=trunc(p_tutar/v.fiyat,8);
   if adet<=0 or pos.miktar<adet then raise exception 'Portföyünde bu satış için yeterli varlık yok.'; end if;
   brut:=round(adet*v.fiyat);
   if brut<100 then raise exception 'Satış en az 100 TL olmalı.'; end if;
   kom:=greatest(1,round(brut*oran));
   toplam:=brut-kom;
   update oyun.piyasa_pozisyon set miktar=miktar-adet,
     maliyet=case when miktar-adet<0.00000001 then 0 else round(maliyet*(miktar-adet)/miktar,2) end
     where user_id=u and kod=p_kod;
   perform oyun.para_islem(u,toplam,'piyasa','Yatırım satışı: '||p_kod,now());
 end if;
 update oyun.ulke set hazine=hazine+kom/oyun.pazar_tl_milyar() where id=1;
 insert into oyun.piyasa_islem(user_id,kod,yon,miktar,fiyat,brut,komisyon)
 values(u,p_kod,p_yon,adet,v.fiyat,brut,kom);
 return jsonb_build_object('yon',p_yon,'kod',p_kod,'miktar',adet,'fiyat',v.fiyat,
  'brut',brut,'komisyon',kom,'komisyon_orani',oran*100,'net',case when p_yon='al' then -toplam else toplam end);
end $$;

create or replace function public.piyasa_durum()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid:=auth.uid();
begin
 if u is null or not exists(select 1 from oyun.profiller where id=u) then raise exception 'Profil gerekli'; end if;
 perform oyun.piyasa_guncelle();
 return jsonb_build_object('saat',date_trunc('hour',now()),
   'cuzdan',(select para from oyun.cuzdan where user_id=u),
   'varliklar',(select coalesce(jsonb_agg(jsonb_build_object(
     'kod',v.kod,'ad',v.ad,'sinif',v.sinif,'fiyat',v.fiyat,'onceki',v.onceki,
     'degisim',round((v.fiyat/v.onceki-1)*100,2),
     'komisyon_orani',oyun.piyasa_komisyon_orani(v.sinif)*100,
     'banka_alis',round(v.fiyat*(1+oyun.piyasa_komisyon_orani(v.sinif)),2),
     'carsi',case when v.sinif in ('altin','doviz') then oyun.carsi_en_uygun(v.kod) end,
     'miktar',coalesce(p.miktar,0),'maliyet',coalesce(p.maliyet,0),
     'deger',round(coalesce(p.miktar,0)*v.fiyat,2),
     'gecmis',coalesce((select jsonb_agg(z.fiyat order by z.saat)
        from (select saat,fiyat from oyun.piyasa_fiyat where kod=v.kod order by saat desc limit 24) z),'[]'::jsonb))
      order by v.kod),'[]'::jsonb)
    from oyun.piyasa_varlik v left join oyun.piyasa_pozisyon p
      on p.kod=v.kod and p.user_id=u where v.aktif),
   'islemler',(select coalesce(jsonb_agg(to_jsonb(x)),'[]'::jsonb) from
      (select id,kod,yon,miktar,fiyat,brut,komisyon,zaman
       from oyun.piyasa_islem where user_id=u order by id desc limit 12) x),
   'makro',(select jsonb_build_object('enflasyon',enflasyon,'buyume',buyume,
     'issizlik',issizlik,'hazine',hazine,'borc',(select coalesce(sum(anapara),0)
      from oyun.borclar where kalan_gun>0)) from oyun.ulke where id=1),
   'kur_etkenleri',(select jsonb_build_object('yillik_egilim_yuzde',round(trend*100,1),
      'anlik_baski_yuzde',round((exp(stres)-1)*100,2),'etkenler',etkenler) from oyun.kur_motor where id=1));
end $$;

create or replace function public.meslek_panel()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare u uuid:=auth.uid(); c numeric;
begin
 if u is null or not exists(select 1 from oyun.profiller where id=u and not yasakli) then raise exception 'Oturum gerekli';end if;
 select para into c from oyun.cuzdan where user_id=u;
 return jsonb_build_object(
  'cuzdan',coalesce(c,0),
  'banka_komisyon',jsonb_build_object('altin',1.5,'doviz',1.0),
  'kurlar',coalesce((select jsonb_agg(jsonb_build_object('kod',kod,'fiyat',fiyat,'kaynak',kaynak,'veri_tarihi',veri_tarihi,'guncelleme',guncelleme) order by kod) from oyun.meslek_kur),'[]'::jsonb),
  'dukkanlar',coalesce((select jsonb_agg(jsonb_build_object('id',d.id,'ad',d.ad,'tur',d.tur,'il_id',d.il_id,
     'il',(select ad from oyun.iller where id=d.il_id),'makas',d.makas,'komisyon',d.komisyon_orani,'benim',d.sahibi=u,
     'kasa',case when d.sahibi=u then d.kasa else null end,
     'stok',(select coalesce(jsonb_object_agg(st.kod,st.miktar),'{}'::jsonb) from oyun.meslek_stok st where st.dukkan_id=d.id),
     -- Müşteri gözüyle 1 birimin fiyatı (makas + komisyon dahil)
     'fiyatlar',(select coalesce(jsonb_object_agg(k.kod,jsonb_build_object(
         'al',round(k.fiyat*(1+d.makas/100)*(1+d.komisyon_orani/100),2),
         'sat',round(k.fiyat*(1-d.makas/100)*(1-d.komisyon_orani/100),2))),'{}'::jsonb)
        from oyun.meslek_kur k where (d.tur='kuyumcu' and k.kod='ALTIN') or (d.tur='doviz' and k.kod<>'ALTIN')),
     'npc_7g',case when d.sahibi=u then (select jsonb_build_object(
         'satis',coalesce(sum(i.tutar) filter (where i.yon='npc_al'),0),
         'alis',coalesce(sum(i.tutar) filter (where i.yon='npc_sat'),0),
         'islem',count(*))
        from oyun.meslek_islemler i where i.dukkan_id=d.id and i.yon in ('npc_al','npc_sat') and i.tarih>now()-interval '7 days') end
   ) order by (d.sahibi=u) desc, d.makas+d.komisyon_orani, d.id) from oyun.meslek_dukkan d where d.aktif),'[]'::jsonb),
  'portfoy',coalesce((select jsonb_object_agg(kod,miktar) from oyun.meslek_portfoy where user_id=u),'{}'::jsonb),
  'islemler',coalesce((select jsonb_agg(jsonb_build_object('id',q.id,'dukkan_id',q.dukkan_id,'kod',q.kod,'yon',q.yon,'tutar',q.tutar,'miktar',q.miktar,'tarih',q.tarih)) from (select * from oyun.meslek_islemler where user_id=u or dukkan_id in(select id from oyun.meslek_dukkan where sahibi=u) order by tarih desc limit 30) q),'[]'::jsonb));
end $$;

-- NPC (halk) müşterisi: her saat. 08.00–22.00 arası çalışır.
create or replace function oyun.meslek_npc_tick()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare t timestamptz := date_trunc('hour', now()); v_saat int := extract(hour from now() at time zone 'Europe/Istanbul')::int;
  d record; k record; v_mk numeric; v_te numeric; v_ag numeric; v_etki numeric; v_rakip int; v_saatlik numeric; v_pay numeric; v_toplam_deger numeric;
  v_birim numeric; v_miktar numeric; v_brut numeric; v_kom numeric; v_tutar numeric; v_kasa numeric; v_sec text; n int := 0; v_ciro numeric := 0;
begin
  if v_saat < 8 or v_saat >= 22 then return jsonb_build_object('kapali_saat', true); end if;
  if not pg_try_advisory_xact_lock(424264) then return jsonb_build_object('kilitli', true); end if;
  update oyun.meslek_npc_durum set son_saat = t where id = 1 and (son_saat is null or son_saat < t);
  if not found then return jsonb_build_object('bu_saat_yapildi', true); end if;
  for d in
    select md.*, (select count(*) from oyun.meslek_dukkan r where r.aktif and r.tur = md.tur and r.il_id is not distinct from md.il_id) as rakip_sayi
      from oyun.meslek_dukkan md join oyun.profiller p on p.id = md.sahibi
     where md.aktif and not coalesce(p.yasakli, false) and p.son_gorulme >= now() - interval '7 days'
     order by md.id limit 500
  loop
    begin
      perform 1 from oyun.meslek_dukkan where id = d.id for update;
      v_te := least(3, greatest(0.35, coalesce(oyun.il_talep_endeksi(coalesce(d.il_id, 6)::smallint), 1)));
      v_ag := coalesce(oyun.il_alim_gucu(coalesce(d.il_id, 6)::smallint), 1);
      v_etki := least(2, greatest(0.15, power(2.0 / greatest(d.makas + d.komisyon_orani, 0.1), 1.5)));
      v_rakip := greatest(1, d.rakip_sayi);
      -- Ortalama ilde, makas+komisyon %2 olan tek dükkân için günde ~300.000 ₺ işlem hacmi (14 saat).
      v_saatlik := 300000 * power(v_te, 0.6) * v_ag * v_etki / sqrt(v_rakip) / 14 * (0.7 + random() * 0.6);
      -- (a) Halk dükkândan alır (%60): stoktaki varlıklar değer payına göre.
      select coalesce(sum(s.miktar * mk2.fiyat), 0) into v_toplam_deger
        from oyun.meslek_stok s join oyun.meslek_kur mk2 on mk2.kod = s.kod and mk2.guncelleme > now() - interval '2 hours'
       where s.dukkan_id = d.id and s.miktar > 0;
      if v_toplam_deger > 0 then
        for k in select s.kod, s.miktar, mk2.fiyat from oyun.meslek_stok s join oyun.meslek_kur mk2 on mk2.kod = s.kod and mk2.guncelleme > now() - interval '2 hours'
                  where s.dukkan_id = d.id and s.miktar > 0 order by s.kod for update of s loop
          v_pay := v_saatlik * 0.6 * (k.miktar * k.fiyat / v_toplam_deger);
          v_birim := round(k.fiyat * (1 + d.makas / 100), 8);
          v_miktar := case when k.kod = 'ALTIN' then floor(v_pay / (v_birim * (1 + d.komisyon_orani / 100)) * 100) / 100
                         else floor(v_pay / (v_birim * (1 + d.komisyon_orani / 100))) end;
          v_miktar := least(v_miktar, k.miktar);
          if v_miktar <= 0 then continue; end if;
          v_brut := ceil(v_birim * v_miktar); v_kom := ceil(v_brut * d.komisyon_orani / 100); v_tutar := v_brut + v_kom;
          if v_tutar < 100 then continue; end if;
          update oyun.meslek_stok s set miktar = s.miktar - v_miktar where s.dukkan_id = d.id and s.kod = k.kod;
          update oyun.meslek_dukkan set kasa = kasa + v_tutar where id = d.id;
          insert into oyun.meslek_islemler(dukkan_id, user_id, kod, yon, miktar, birim_fiyat, tutar, komisyon)
          values (d.id, d.sahibi, k.kod, 'npc_al', v_miktar, v_birim, v_tutar, v_kom);
          n := n + 1; v_ciro := v_ciro + v_tutar;
        end loop;
      end if;
      -- (b) Halk dükkâna bozdurur (%40): kuyumcuda altın; döviz bürosunda çoğunlukla dolar/avro.
      v_sec := case when d.tur = 'kuyumcu' then 'ALTIN'
                  else (array['USD','USD','USD','USD','USD','EUR','EUR','EUR','GBP','CHF'])[1 + floor(random() * 10)::int] end;
      select fiyat into v_mk from oyun.meslek_kur where kod = v_sec and guncelleme > now() - interval '2 hours';
      select md2.kasa into v_kasa from oyun.meslek_dukkan md2 where md2.id = d.id;
      if v_mk is not null and v_kasa > 0 then
        v_pay := least(v_saatlik * 0.4, v_kasa * 0.5);
        v_birim := round(v_mk * (1 - d.makas / 100), 8);
        v_miktar := case when v_sec = 'ALTIN' then floor(v_pay / v_birim * 100) / 100 else floor(v_pay / v_birim) end;
        if v_miktar > 0 then
          v_brut := floor(v_birim * v_miktar); v_kom := ceil(v_brut * d.komisyon_orani / 100); v_tutar := greatest(0, v_brut - v_kom);
          if v_tutar >= 100 and v_kasa >= v_tutar then
            insert into oyun.meslek_stok(dukkan_id, kod, miktar) values (d.id, v_sec, v_miktar)
            on conflict (dukkan_id, kod) do update set miktar = oyun.meslek_stok.miktar + excluded.miktar;
            update oyun.meslek_dukkan set kasa = kasa - v_tutar where id = d.id;
            insert into oyun.meslek_islemler(dukkan_id, user_id, kod, yon, miktar, birim_fiyat, tutar, komisyon)
            values (d.id, d.sahibi, v_sec, 'npc_sat', v_miktar, v_birim, v_tutar, v_kom);
            n := n + 1;
          end if;
        end if;
      end if;
    exception when others then
      perform oyun.tick_hata_yaz('meslek_npc', sqlerrm, d.id::text);
    end;
  end loop;
  return jsonb_build_object('islem', n, 'ciro', v_ciro, 'saat', t);
end $$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('meslek_npc', 'select oyun.meslek_npc_tick()', 60, 7, 76, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, ofset_dk = excluded.ofset_dk, aktif = true;

revoke all on function oyun.meslek_npc_tick() from public, anon, authenticated;
revoke all on function oyun.carsi_en_uygun(text) from public, anon, authenticated;
revoke all on function oyun.piyasa_komisyon_orani(text) from public, anon, authenticated;
