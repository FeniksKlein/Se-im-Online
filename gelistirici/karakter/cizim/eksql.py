import json,yenikatalog as K
q=lambda s:"'"+s.replace("'","''")+"'"; b=lambda v:'true' if v else 'false'
u=',\n'.join("  (%s,%s,%s,%s,%s,%s,%d,%s,%s::jsonb,%s,%s,%s,%s,%s,true,%d)"%(q(x['id']),q(x['ad']),q(x['m']),q(x['kat']),q(x['c']),q(x['yuva']),x['f'],q(x['ac']),q(json.dumps(x['r'],ensure_ascii=False)),b(x.get('kap')),b(x.get('kisa')),b(x.get('uzun')),b(x.get('yalniz')),b(x.get('etek')),i-len(K.U)) for i,x in enumerate(K.U))
o=',\n'.join("  (%s,%s,%s,%d,%s,false,true,%d)"%(q(a),q(ad),q(y),f,q(ac),i-len(K.ODA)) for i,(a,ad,y,f,ac) in enumerate(K.ODA))
kod=','.join(q(x['id']) for x in K.U); okod=','.join(q(x[0]) for x in K.ODA)
open('/home/claude/se-im-online/gelistirici/sql/zz_20261227_vitrin_iki.sql','w').write(f"""-- 27.12.2026 · İKİNCİ VİTRİN (Ercan: "kıyafet modellerini ve makama koyulabilecek şeyleri arttıralım … çok ucuz olmasınlar")
-- KALICI KURALLAR
--  1) Atatürk portresi ve Türk bayrakları ücretsizdir; ekranda fiyat yerinde "Paha biçilemez" yazar (fiyat = 0). Bunlara fiyat konmaz (krk_paha_bicilemez).
--     "ucretsiz" işareti BİLEREK false: o işaret yeni karaktere kendiliğinden verilen başlangıç eşyası içindir, oda düzenini de o kurar.
--  2) Arap kıyafeti, bikini ve meslek kıyafeti satılmaz; yalnız günlük giyim ve takım elbise.
--  3) Yeni duvar yeri: orta (koltuğun arkası). Oda düzeninde en çok 13 yer olur.
alter table oyun.krk_oda_urun drop constraint if exists krk_oda_urun_yer_check;
alter table oyun.krk_oda_urun add constraint krk_oda_urun_yer_check check (yer in ('duvar','perde','sol','orta','koltuk','masa','bayrak','yer','masa_sol','masa_orta','masa_sag','masa_on','isimlik'));
insert into oyun.krk_urun(kod,ad,marka,kat,cins,yuva,fiyat,aciklama,renkler,kap,kisa,uzun,yalniz,etek,yeni,sira) values
{u}
on conflict (kod) do update set ad=excluded.ad, marka=excluded.marka, kat=excluded.kat, cins=excluded.cins, yuva=excluded.yuva, aciklama=excluded.aciklama, renkler=excluded.renkler,
  kap=excluded.kap, kisa=excluded.kisa, uzun=excluded.uzun, yalniz=excluded.yalniz, etek=excluded.etek, sira=excluded.sira;   -- fiyat ve satışta olma bilgisi yöneticinin değiştirdiği gibi kalır
insert into oyun.krk_oda_urun(kod,ad,yer,fiyat,aciklama,ucretsiz,yeni,sira) values
{o}
on conflict (kod) do update set ad=excluded.ad, yer=excluded.yer, aciklama=excluded.aciklama, sira=excluded.sira;
-- Atatürk portresi ve Türk bayrağı parayla satılamaz
do $g$ begin
  if not exists (select 1 from pg_constraint where conname = 'krk_paha_bicilemez') then
    alter table oyun.krk_oda_urun add constraint krk_paha_bicilemez check (kod not in ('orta_ata','sol_bayrak','bayrak_turk') or fiyat = 0);
  end if;
end $g$;
-- "Yeni" etiketi yalnız bu vitrinde kalsın
update oyun.krk_urun set yeni = false where yeni and kod not in ({kod});
update oyun.krk_oda_urun set yeni = false where yeni and kod not in ({okod});
update oyun.krk_oda_urun set ad = case kod when 'bayrak_tek' then 'Tek flama' else 'Çift flama' end where kod in ('bayrak_tek','bayrak_cift');
create or replace function public.krk_oda(p_yerlesim jsonb) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); k oyun.krk := oyun.krk_zorunlu(p.id); y text; v text;
begin
  if p_yerlesim is null or jsonb_typeof(p_yerlesim) <> 'object' or (select count(*) from jsonb_object_keys(p_yerlesim)) > 13 then raise exception 'Oda düzeni okunamadı.'; end if;
  for y, v in select key, value from jsonb_each_text(p_yerlesim) loop
    if not exists (select 1 from oyun.krk_oda_urun o join oyun.krk_oda_esya e on e.urun = o.kod and e.user_id = p.id where o.kod = v and o.yer = y) then raise exception 'Bu eşya sende yok ya da buraya konmaz.'; end if;
  end loop;
  if not (p_yerlesim ?& array['duvar','perde','koltuk','masa']) then raise exception 'Duvar, perde, koltuk ve masa boş kalamaz.'; end if;
  update oyun.krk_oda set yerlesim = p_yerlesim, guncelleme = oyun.simdi() where user_id = p.id;
  return p_yerlesim;
end $f$;
revoke all on function public.krk_oda(jsonb) from public, anon;
grant execute on function public.krk_oda(jsonb) to authenticated, service_role;
""")
print(len(K.U),sum(len(x['r']) for x in K.U),len(K.ODA))
