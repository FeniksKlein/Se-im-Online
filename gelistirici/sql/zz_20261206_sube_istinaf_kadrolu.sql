-- 06.12.2026 · 2026.12.06-4
-- 1) ŞUBE DENGESİ: her şube kendi tavanı, kuruluş verimi ve zarar korumasıyla tek başına hesaplanır;
--    şube açmak merkezin kazanç tavanını büyütmez. Şube hiçbir koşulda şirketi zarara sokmaz.
--    Öncesinde açılmış şubelerin kazancı oyun.sube_hak ile kalıcı korunur (veri canlıda bir kez dolduruldu).
-- 2) KADROLU BAKANLIK AVUKATI bakanlığı adına dava açabilir; açan avukat dosyada vekil olur.
-- 3) İSTİNAF: bireyler avukatsız başvurur (şirket/parti için avukat zorunluluğu sürer);
--    başvuruda peşin yalnız istinaf harcı (5.000 ₺), ret halinde kalan yargılama gideri sonradan tahsil edilir.
-- Canlıda 06.12.2026 ~05.10–05.45 uygulandı. Yamalar işaretlidir; tekrar çalıştırmak güvenlidir.

-- ---------------------------------------------------------------- 1) Şube dengesi
create table if not exists oyun.sube_hak(
  sirket_id bigint primary key references oyun.sirketler(id) on delete cascade,
  fark numeric not null default 0,
  sube_sayisi int not null default 0,
  olusturma timestamptz not null default now()
);
alter table oyun.sube_hak enable row level security;
comment on table oyun.sube_hak is 'Şube dengesi (2026-12-06) öncesi açılmış şubelerin kazanılmış hakkı: eski hesapla yeni hesap arasındaki haftalık net fark, kalıcı korunur.';

CREATE OR REPLACE FUNCTION oyun.sube_bolge_analiz(p_sirket bigint, p_il smallint, p_fiyat smallint DEFAULT NULL::smallint, p_kalite smallint DEFAULT NULL::smallint, p_an timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare
 s oyun.sirketler;ps oyun.pazar_sirket;k oyun.pazar_sektor;u oyun.ulke;
 zt timestamptz:=coalesce(p_an,oyun.simdi());
 vf smallint;vq smallint;price_factor numeric;macro numeric;policy_factor numeric;
 market_size numeric;mine numeric;other_comp numeric:=0;self_count int:=0;
 share_ratio numeric;demand numeric;capacity numeric;revenue numeric;
 wage numeric;fixed_cost numeric;stock numeric;cost numeric;
 sgk numeric;ts jsonb;competitors int:=0;tax_rate numeric;tax numeric;
 advertising numeric;license_rate numeric;lic_fees numeric;pre_tax numeric;net numeric;
 fitout numeric;deposit numeric;opening_stock numeric;training numeric;
 initial_permits numeric;cost_to_open numeric;operating_reserve numeric;
 years_weeks int;city_name text; sector_stock_ratio numeric;enterprise_cost_factor numeric;
 da oyun.sirket_denge_ayar; v_sira int; v_acilis timestamptz; olgun numeric:=1; olcek numeric:=1; carpan numeric:=1; tavan numeric;
 r_rev numeric; r_wage numeric; r_fix numeric; r_stock numeric; r_pre numeric; r_net numeric;
 zk_taban numeric; zk_diger numeric; zk_hedef numeric; zk_kf numeric; zk boolean:=false;
begin
 select * into s from oyun.sirketler where id=p_sirket;
 select * into ps from oyun.pazar_sirket where sirket_id=p_sirket;
 select * into k from oyun.pazar_sektor where kod=s.sektor;
 select * into u from oyun.ulke where id=1;
 select ad into city_name from oyun.iller where id=p_il;
 if s.id is null or ps.sirket_id is null or k.kod is null or city_name is null then
  raise exception 'Şirketin veya ilin geçerli pazar bilgisi bulunamadı.';
 end if;
 vf:=coalesce(p_fiyat,ps.fiyat);
 vq:=coalesce(p_kalite,ps.kalite);
 price_factor:=oyun.pazar_fiyat_katsayi(vf);
 macro:=case when s.sektor in ('enerji','sanayi','insaat') then
  oyun.sinir(1+(coalesce(u.buyume,3)-3)*0.06,0.7,1.4)
  else oyun.sinir(1+(coalesce(u.buyume,3)-3)*0.03+
       (coalesce(u.memnuniyet,50)-50)*0.004,0.8,1.25) end;
 policy_factor:=oyun.sektor_pol_carpan(s.sektor,zt)*oyun.kriz_sektor_carpani(s.sektor,zt);
 market_size:=k.taban*oyun.pazar_il_agirlik(p_il)*macro*policy_factor;
 mine:=(1+0.35*vq+ps.marka/100.0)/power(price_factor,k.esneklik);
 select coalesce(sum((1+0.35*p2.kalite+p2.marka/100.0)/
   power(oyun.pazar_fiyat_katsayi(p2.fiyat),k.esneklik)),0),count(*)
 into other_comp,competitors
 from oyun.pazar_sirket p2 join oyun.sirketler s2 on s2.id=p2.sirket_id
 where s2.aktif and s2.sektor=s.sektor and s2.id<>s.id
  and (p2.il_id=p_il or exists(
   select 1 from oyun.sirket_il_subeleri sb
    where sb.sirket_id=s2.id and sb.il_id=p_il and sb.acilis<=zt));
 select (case when ps.il_id=p_il then 1 else 0 end)+count(*) into self_count
 from oyun.sirket_il_subeleri sb
 where sb.sirket_id=p_sirket and sb.il_id=p_il and sb.acilis<=zt;
 share_ratio:=mine/(k.dis*(0.85+least(greatest(
   coalesce((select kasa from oyun.bakanlik_kasa where kod=k.bakanlik),20),0),60)/100.0)
   +other_comp+mine*greatest(1,self_count));
 demand:=market_size*share_ratio;
 capacity:=greatest(15000,least(s.sermaye*k.kapasite*0.8,180000));
 revenue:=round(least(demand,capacity)*price_factor);
 ts:=oyun.bolge_tesvik(p_il);
 sgk:=coalesce((ts->>'sgk_destek')::numeric,0);
 wage:=round(coalesce(u.asgari,30000)/4.3*
    (1.35+0.25*k.personel+0.13*vq)*(1-sgk/100));
 fixed_cost:=round(greatest(2500,coalesce(u.asgari,30000)*0.12)*
    oyun.il_kurulus_endeksi(p_il));
 sector_stock_ratio:=case
  when s.sektor='market' then 0.78
  when s.sektor in ('ticaret','e_ticaret','yapi_market','mobilya_magaza',
                  'elektronik_magaza','tekstil_magaza') then 0.63
  when s.sektor in ('akaryakit','oto_galeri') then 0.83
  when s.sektor in ('turizm','danismanlik','ozel_okul','ozel_hastane','oto_servis')
   then 0.28
  else 0.42 end;
 stock:=round(revenue*sector_stock_ratio);
 cost:=wage+fixed_cost+stock;
 advertising:=round(revenue*(array[0,0.015,0.03,0.05])[coalesce(ps.reklam,0)+1]);
 license_rate:=coalesce((select oran from oyun.il_ruhsat where il_id=p_il),0);
 lic_fees:=round(revenue*license_rate/100);
 pre_tax:=revenue-cost-advertising-lic_fees;
 tax_rate:=coalesce(nullif(oyun.eko_vergi_oran('kurumlar'),0),
                    (select kurumlar from oyun.pazar_ayar where id=1));
 tax:=round(greatest(0,pre_tax)*tax_rate/100*
    (1-coalesce((ts->>'vergi_indirim')::numeric,0)/100));
 net:=pre_tax-tax;

 enterprise_cost_factor:=case when s.sektor='market' then 0.90
   when s.sektor in ('ticaret','e_ticaret','tekstil_magaza','elektronik_magaza','mobilya_magaza','yapi_market') then 0.75
   when s.sektor in ('turizm','ozel_hastane','sanayi','enerji') then 1.80
   when s.sektor in ('akaryakit','oto_galeri') then 1.55
   else 1.10 end;
 fitout:=round(greatest(35000*oyun.il_kurulus_endeksi(p_il),revenue*enterprise_cost_factor));
 deposit:=round(fixed_cost*6);
 opening_stock:=round(stock*1.5);
 training:=round(wage*1.5);
 initial_permits:=round(greatest(6000,revenue*0.04));
 cost_to_open:=fitout+deposit+opening_stock+training+initial_permits;
 operating_reserve:=round(greatest(20000,(wage+fixed_cost+stock*0.28)*2));

 r_rev:=revenue; r_wage:=wage; r_fix:=fixed_cost; r_stock:=stock; r_pre:=pre_tax; r_net:=net;
 select x.rn,x.acilis into v_sira,v_acilis from (
   select sb.il_id,sb.acilis,row_number() over (order by sb.acilis,sb.id) rn
   from oyun.sirket_il_subeleri sb where sb.sirket_id=p_sirket and sb.acilis<=zt) x
 where x.il_id=p_il order by x.rn limit 1;
 if v_sira is null then
   select count(*)+1 into v_sira from oyun.sirket_il_subeleri sb where sb.sirket_id=p_sirket and sb.acilis<=zt;
 end if;
 da:=oyun.sd_ayar();
 if da.aktif then
   if v_acilis is not null then
     if v_acilis < da.baslangic then
       v_acilis:=v_acilis-(coalesce((select d.gecis_kapsam from oyun.sirket_denge_durum d where d.sirket_id=p_sirket),0)*da.olgun_gun)::double precision*interval '1 day';
     end if;
     olgun:=oyun.sd_olgunluk_h(v_acilis,zt,da.olgun_bas,da.olgun_gun);
   end if;
   tavan:=cost_to_open*greatest(coalesce(da.sube_taban,0),da.sube_oran*power(greatest(1,v_sira)::numeric,-da.sube_us))/100;
   if pre_tax>0 then olcek:=oyun.sd_sikistir(pre_tax,tavan,da.serbest)/pre_tax; end if;
   carpan:=olgun*olcek;
   revenue:=round(revenue*carpan); wage:=round(wage*carpan);
   fixed_cost:=round(fixed_cost*carpan); stock:=round(stock*carpan);
   cost:=wage+fixed_cost+stock;
   advertising:=round(revenue*(array[0,0.015,0.03,0.05])[coalesce(ps.reklam,0)+1]);
   lic_fees:=round(revenue*license_rate/100);
   pre_tax:=revenue-cost-advertising-lic_fees;
 end if;

 -- ŞUBE ZARAR KORUMASI: şube hiçbir koşulda şirketi zarara sokmaz.
 -- Kârı küçük ya da negatif çıkan şubede giderler, cironun %12'sini ve yatırımın
 -- haftalık %0,4'ünü aşmayan küçük bir artı kalacak şekilde kısılır (başa baş + az kâr).
 zk_taban:=least(round(revenue*0.12),round(cost_to_open*0.004));
 if pre_tax<zk_taban then
   zk_diger:=wage+fixed_cost+stock;
   zk_hedef:=greatest(0,revenue-advertising-lic_fees-zk_taban);
   if zk_diger>0 then
     zk_kf:=least(1,zk_hedef/zk_diger);
     wage:=round(wage*zk_kf); fixed_cost:=round(fixed_cost*zk_kf); stock:=round(stock*zk_kf);
     cost:=wage+fixed_cost+stock;
     pre_tax:=revenue-cost-advertising-lic_fees;
     zk:=true;
   end if;
 end if;
 tax:=round(greatest(0,pre_tax)*tax_rate/100*
    (1-coalesce((ts->>'vergi_indirim')::numeric,0)/100));
 net:=pre_tax-tax;

 years_weeks:=case when net>0 then ceil(cost_to_open/net)::int+case when da.aktif then 1 else 0 end else null end;
 return jsonb_build_object(
  'il_id',p_il,'il',city_name,'sektor',s.sektor,'sektor_ad',k.ad,
  'haftalik_ciro',revenue,'haftalik_personel',wage,'haftalik_sabit',fixed_cost,
  'haftalik_urun_maliyeti',stock,'haftalik_reklam',advertising,
  'haftalik_harc',lic_fees,'haftalik_vergi',tax,'haftalik_gider',cost+advertising+lic_fees+tax,
  'haftalik_net',net,'pay',round(share_ratio*100,1),'rakip',competitors,
  'dekorasyon_donanim',fitout,'depozito',deposit,'ilk_stok',opening_stock,
  'personel_hazirlik',training,'izin_ruhsat',initial_permits,
  'acilis_maliyeti',cost_to_open,'isletme_rezervi',operating_reserve,
  'gerekli_kasa',cost_to_open+operating_reserve,
  'geri_donus_hafta',years_weeks)
  || jsonb_build_object('sube_sira',v_sira,'verim',round(carpan*100),'olgunluk',round(olgun*100),
  'olgun_oran',olgun,'tavan',round(coalesce(tavan,0)),'zarar_korumasi',zk,
  'ilk_hafta_net',case when v_acilis is null and da.aktif then round(net*da.olgun_bas) else null end,
  'tam_verim_gun',case when da.aktif then da.olgun_gun else 0 end,
  'ham_ciro',r_rev,'ham_personel',r_wage,'ham_sabit',r_fix,'ham_stok',r_stock,'ham_brut',r_pre,'ham_net',r_net);
end $function$;

-- pazar_tahmin_ic: şubeler bağımsız (merkez tavanına karışmaz), şube zarar emniyeti, kazanılmış hak
do $mig$
declare d text; bas int; son int; son_m text := 'into detay from jsonb_array_elements(coalesce(v_sube->''subeler'', ''[]''::jsonb)) e;';
begin
  select pg_get_functiondef('oyun.pazar_tahmin_ic(bigint,smallint,smallint,text,timestamptz,numeric)'::regprocedure) into d;
  if strpos(d, 'ŞUBE DENGESİ (2026-12-06)') = 0 then
    bas := strpos(d, '    sg := coalesce((v_sube->>''ham_gelir'')');
    son := strpos(d, son_m);
    if bas = 0 or son = 0 then raise exception 'pazar_tahmin_ic: şube dengesi çapası bulunamadı'; end if;
    d := replace(d, substr(d, bas, son + length(son_m) - bas), $y$    -- ŞUBE DENGESİ (2026-12-06): her şube kendi tavanı, kuruluş verimi ve zarar korumasıyla
    -- tek başına hesaplanır (sube_bolge_analiz). Şube açmak merkezin kazanç tavanını büyütmez,
    -- küçültmez de: merkez kendi sermayesine göre, şubeler kendi başına kazanır.
    sg := coalesce((v_sube->>'gelir')::numeric, 0); sp := coalesce((v_sube->>'personel')::numeric, 0);
    ss := coalesce((v_sube->>'sabit')::numeric, 0); st := coalesce((v_sube->>'stok')::numeric, 0);
    acilis := coalesce((v_sube->>'acilis')::numeric, 0);
    -- Emniyet: merkezin ilindeki ruhsat/denetim cezası şubeyi zarara sokmasın.
    if sp + ss + st > 0 and sg * (1 - reklam_oran - ruh / 100 - ceza_oran) < sp + ss + st then
      kf := greatest(0, sg * (1 - reklam_oran - ruh / 100 - ceza_oran)) / (sp + ss + st);
      sp := sp * kf; ss := ss * kf; st := st * kf;
    end if;
    tavan_yuzde := oyun.sd_tavan_yuzde(s.sermaye, da);
    /*KG2*/ kg_y := oyun.kg_tavan_yuzde(s.id, tavan_yuzde, greatest(0, coalesce(p_ek_sermaye, 0))); kg_v := oyun.kg_verim();
    tavan := s.sermaye * kg_y / 100 * olgun;
    tavan_yuzde := kg_y;
    ham_brut := gelir * (1 - reklam_oran - ruh / 100 - ceza_oran) - sabit - personel - kalite_gid - kaynak_gid;
    if ham_brut > 0 then olcek := oyun.sd_sikistir(ham_brut * kg_v, tavan, da.serbest) / ham_brut; end if; /*KG3*/
    gelir := gelir * olcek; sabit := sabit * olcek; personel := personel * olcek;
    kalite_gid := kalite_gid * olcek; kaynak_gid := kaynak_gid * olcek;
    carpan := olgun * olcek;
    detay := coalesce(v_sube->'subeler', '[]'::jsonb);$y$);
  end if;
  if strpos(d, 'Şube kazanılmış hakkı') = 0 then
    if strpos(d, E'  gelir := gelir + sg;\n  if gecis > 0 then') = 0 then raise exception 'pazar_tahmin_ic: hak çapası bulunamadı'; end if;
    d := replace(d, E'  gelir := gelir + sg;\n  if gecis > 0 then', E'  -- Şube kazanılmış hakkı: 2026-12-06 öncesi şubelerin eski kazancı korunur.\n  if da.aktif then\n    gecis := gecis + coalesce((select h.fark from oyun.sube_hak h where h.sirket_id = s.id), 0);\n  end if;\n  gelir := gelir + sg;\n  if gecis > 0 then');
  end if;
  execute d;

  select pg_get_functiondef('oyun.sirket_denge_tick()'::regprocedure) into d;
  d := replace(d, 'sermaye artırmak ve şube açmak kazanç tavanını yükseltir.', 'sermaye artırmak kazanç tavanını yükseltir; her şube ise kendi kazancını ayrıca getirir ve şirketi zarara sokmaz.');
  d := replace(d, ' Şube açmak da kazanç tavanını yükseltir.', ' Yeni bir şube de kendi kazancını ayrıca ekler.');
  execute d;
end $mig$;

-- ---------------------------------------------------------------- 2) Kadrolu avukat bakanlık adına dava
create or replace function oyun.bh_dava_yetkili(u uuid) returns table(kod text, ad text, rol text)
language sql stable set search_path to '' as $f$
  select x.kod, x.ad, x.rol from oyun.bakanliklarim(u) x
  union all
  select b.kod, b.ad, 'kadrolu' from oyun.bakanliklar b
   where b.aktif and b.kod = oyun.bakanlik_avukat_kadrosu(u) and oyun.avukat_mi(u)
     and not exists (select 1 from oyun.bakanliklarim(u) y where y.kod = b.kod)
$f$;

create or replace function oyun.tg_bakanlik_dava_avukat() returns trigger language plpgsql set search_path to '' as $f$
declare tercih uuid := nullif(current_setting('oyun.bh_tercih', true), '')::uuid;
begin
  begin
    if new.davali_kurum_tur = 'bakanlik' then perform oyun.bakanlik_avukat_ata(new.id, 'davali', null); end if;
    if new.davaci_bakanlik is not null then
      if tercih is null or oyun.bakanlik_avukat_ata(new.id, 'davaci', tercih) is null then
        perform oyun.bakanlik_avukat_ata(new.id, 'davaci', null);
      end if;
    end if;
  exception when others then raise warning 'tg_bakanlik_dava_avukat #%: %', new.id, sqlerrm;
  end;
  return null;
end $f$;

do $mig$
declare d text;
begin
  select pg_get_functiondef('public.bakanlik_dava_ac(text,text,text,text,text)'::regprocedure) into d;
  if strpos(d, 'bh_dava_yetkili') = 0 then
    d := replace(d, 'select * into b from oyun.bakanliklarim(u) x where x.kod = p_bakanlik;',
                    'select * into b from oyun.bh_dava_yetkili(u) x where x.kod = p_bakanlik;');
    d := replace(d, '(yalnız bakan ya da vekili)', '(yalnız bakan, bakan vekili ya da bakanlığın kadrolu avukatı)');
    d := replace(d, 'declare u uuid := auth.uid();', 'declare u uuid := auth.uid(); v_davaci uuid;');
    d := replace(d, 'if h.id = u then raise exception ''Bakanlığınız adına kendinize dava açamazsınız.''; end if;',
      'if h.id = u then raise exception ''Bakanlığınız adına kendinize dava açamazsınız.''; end if;
  v_davaci := case when b.rol = ''kadrolu'' then coalesce(oyun.bakanlik_temsilci(b.kod), u) else u end;
  if h.id = v_davaci then raise exception ''Bakanlığı temsil eden kişiye bakanlık adına dava açılamaz.''; end if;');
    d := replace(d, 'case b.rol when ''vekalet'' then ''Bakan vekili'' else ''Bakan'' end',
                    'case b.rol when ''vekalet'' then ''Bakan vekili'' when ''kadrolu'' then ''Kadrolu avukat'' else ''Bakan'' end');
    d := replace(d, 'values (u, h.id, p_tur, metin,', 'values (v_davaci, h.id, p_tur, metin,');
    d := replace(d, '  insert into oyun.adliye_davalar(davaci, davali,',
      '  if b.rol = ''kadrolu'' then perform set_config(''oyun.bh_tercih'', u::text, true); end if;
  insert into oyun.adliye_davalar(davaci, davali,');
    d := replace(d, '  return jsonb_build_object(''tamam'', true, ''id'', yeni, ''harc'', v_harc);',
      '  perform set_config(''oyun.bh_tercih'', '''', true);
  if b.rol = ''kadrolu'' and v_davaci is distinct from u then
    perform oyun.bildir(v_davaci, format(''%s kadrolu avukatı Av. %s bakanlık adına %s hakkında dava açtı (#%s). Harç bakanlık kasasından ödendi.'', b.ad, oyun.kad(u), h.kad, yeni), t);
  end if;
  return jsonb_build_object(''tamam'', true, ''id'', yeni, ''harc'', v_harc);');
    if strpos(d, 'v_davaci, h.id') = 0 or strpos(d, 'bh_tercih') = 0 then raise exception 'bakanlik_dava_ac yaması tutmadı'; end if;
    execute d;
  end if;

  select pg_get_functiondef('public.bakanlik_dava_bilgi()'::regprocedure) into d;
  if strpos(d, 'bh_dava_yetkili') = 0 then
    execute replace(d, 'oyun.bakanliklarim(u)', 'oyun.bh_dava_yetkili(u)');
  end if;
end $mig$;

-- ---------------------------------------------------------------- 3) İstinaf erişimi
alter table oyun.mahkeme_ayar add column if not exists istinaf_pesin numeric not null default 5000;

create or replace function oyun.dava_istinaf_zorunlu(d oyun.adliye_davalar)
 returns boolean language sql stable set search_path to '' as $function$
  select coalesce((select a.istinaf_avukat_zorunlu and a.istinaf_zorunlu_bas is not null and d.acilis >= a.istinaf_zorunlu_bas
     and case when d.karar = 'beraat'
              then (d.davaci_parti is not null and a.zorunlu_parti)
              else ((d.davali_parti is not null and a.zorunlu_parti) or (d.davali_kurum_tur = 'sirket' and a.zorunlu_sirket)) end
   from oyun.hukuk_ayar a where a.id = 1), false)
$function$;

do $mig$
declare d text;
begin
  select pg_get_functiondef('public.adliye_istinaf(bigint,text)'::regprocedure) into d;
  if strpos(d, 'ISTINAF_PESIN') = 0 then
    d := replace(d, ' v_gider:=coalesce(oyun.istinaf_gider(d),0);',
      ' v_gider:=least(coalesce(oyun.istinaf_gider(d),0),coalesce((select ma.istinaf_pesin from oyun.mahkeme_ayar ma),5000)); /*ISTINAF_PESIN*/');
    d := replace(d, '% ₺ teminat bulunmalı (kasada % ₺ var). Teminat, karar bozulursa iade edilir.',
                    '% ₺ istinaf harcı bulunmalı (kasada % ₺ var). Harç, karar bozulursa iade edilir.');
    d := replace(d, '% ₺ teminat bulunmalı. Teminat, karar bozulursa iade edilir.',
                    '% ₺ istinaf harcı bulunmalı. Harç, karar bozulursa iade edilir.');
    d := replace(d, '% ₺ teminat bulunmalı (cüzdanda % ₺ var). Para bankadaysa önce cüzdana çekilmeli. Teminat, karar bozulursa iade edilir.',
                    '% ₺ istinaf harcı bulunmalı (cüzdanda % ₺ var). Para bankadaysa önce cüzdana çekilmeli. Harç, karar bozulursa iade edilir.');
    d := replace(d, 'format(''Adliye #%s istinaf başvurusu alındı. %s ₺ istinaf teminatı %s tahsil edildi. İstinaf Dairesi kararı bozarsa ya da çoğunlukla karar veremezse teminat iade edilir; başvuruyu reddederse yargılama gideri olarak kalır (CMK m.325, HMK m.326).'', d.id, oyun.tl(v_gider), coalesce(v_yer,''''))',
      'format(''Adliye #%s istinaf başvurusu alındı. %s ₺ istinaf harcı %s alındı. İstinaf Dairesi kararı bozarsa ya da çoğunlukla karar veremezse harç iade edilir. Başvuruyu reddederse toplam %s ₺ yargılama gideri ödenir; peşin harç düşülür, kalanı sonradan tahsil edilir (CMK m.325, HMK m.326).'', d.id, oyun.tl(v_gider), coalesce(v_yer,''''), oyun.tl(coalesce(oyun.istinaf_gider(d),0)))');
    if strpos(d, 'ISTINAF_PESIN') = 0 then raise exception 'adliye_istinaf yaması tutmadı'; end if;
    execute d;
  end if;

  select pg_get_functiondef('oyun.adliye_istinaf_sonuc(bigint,timestamptz)'::regprocedure) into d;
  if strpos(d, 'ISTINAF_KALAN') = 0 then
    d := replace(d, '  gider := case when coalesce(i.teminat, 0) > 0 then 0 else oyun.istinaf_gider(d) end;',
      '  gider := case when onay >= 2 and onay > boz then greatest(0, oyun.istinaf_gider(d) - coalesce(i.teminat, 0)) else 0 end; /*ISTINAF_KALAN*/');
    d := replace(d, 'alinan := oyun.adliye_tahsil(', 'alinan := alinan + oyun.adliye_tahsil(');
    d := replace(d, 'alinan := gider;', 'alinan := alinan + gider;');
    d := replace(d, '% ₺ istinaf teminatı yargılama gideri olarak kaldı.', '% ₺ istinaf yargılama gideri tahsil edildi.');
    d := replace(d, '%s ₺ istinaf teminatı iade edildi.', '%s ₺ istinaf harcı iade edildi.');
    if strpos(d, 'ISTINAF_KALAN') = 0 then raise exception 'adliye_istinaf_sonuc yaması tutmadı'; end if;
    execute d;
  end if;
end $mig$;
