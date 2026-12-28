// 28.12.2026 · Oyun Salonu sunucu kuralları (yerel "kht" veritabanı: kiraathane_taklit.sql + zz_20261228_kiraathane.sql + zz_20261228_oyun_salonu.sql)
const {Client}=require('pg'),assert=require('assert/strict');
(async()=>{const c=new Client({host:'/tmp',user:'postgres',database:'kht'});await c.connect();const U={};for(const r of(await c.query('select kad,id from oyun.profiller')).rows)U[r.kad]=r.id;
const ben=async(k,s,a)=>{await c.query('begin');try{await c.query("select set_config('t.u',$1,true)",[U[k]]);const r=await c.query(s,a);await c.query('commit');return Object.values(r.rows[0]||{})[0]}catch(e){await c.query('rollback');throw e}};
const hata=async(p,re)=>{try{await p}catch(e){assert.match(e.message,re);return}throw Error('hata bekleniyordu: '+re)};
await c.query("update oyun.kht_masa set durum='iptal' where durum in ('bekliyor','oyunda')");await c.query('delete from oyun.kht_davet');await c.query('delete from oyun.kht_tercih');await c.query('update oyun.kht_ayar set acik=true, salon=false');await c.query('delete from oyun.kht_deneme where not sahip');await c.query('update oyun.profiller set son_gorulme=now()');
// Anahtar: kapalıyken eski ekran, sahip yeni salonu görür
assert.equal((await ben('ayse','select public.kht_salon()')).salon,false);assert.equal((await ben('FeniksKlein','select public.kht_salon()')).salon,true);await c.query('update oyun.kht_ayar set salon=true');
// Davetli ama izlenir oda
let m=await ben('ayse',"select public.kht_oda_ac(3,true,true,'  Akşam   tavlası ')");assert.equal(m.ad,'Akşam tavlası');assert.equal(m.izlenir,true);
assert.equal((await ben('can','select public.kht_salon()')).masalar.length,0,'bekleyen davetli oda listelenmez');await hata(ben('can','select public.kht_katil($1)',[m.id]),/davetlilere/);
await hata(ben('ayse','select public.kht_oda_ac(1)'),/Zaten bir masadasın/);
await ben('ayse','select public.kht_davet_et($1,$2)',[m.id,'veli']);await hata(ben('ayse','select public.kht_davet_et($1,$2)',[m.id,'veli']),/zaten davet/);
assert.equal((await ben('ayse','select public.kht_masa($1)',[m.id])).cagrilan[0].kad,'veli');
assert.equal((await ben('veli','select public.kht_davetim()')).masa,m.id);assert.equal(await ben('can','select public.kht_davetim()'),null);
assert.equal((await c.query("select count(*)::int n from public.canli_sinyal where anahtar=$1",['kutu:'+U.veli])).rows[0].n,1);
await ben('veli','select public.kht_katil($1)',[m.id]);
const L=(await ben('can','select public.kht_salon()'));assert.equal(L.masalar.length,1);assert.equal(L.masalar[0].ad,'Akşam tavlası');assert.equal(L.sayi.kisi,2);
// Seyirci: yazar, oyuncular maç bitene kadar görmez
await hata(ben('ayse','select public.kht_seyirci_yaz($1,$2)',[m.id,'selam']),/Oynarken/);await ben('can','select public.kht_masa($1)',[m.id]);await ben('can','select public.kht_seyirci_yaz($1,$2)',[m.id,'6-5 oyna']);
await hata(ben('can','select public.kht_seyirci_yaz($1,$2)',[m.id,'hemen']),/hızlı/);await hata(ben('FeniksKlein','select public.kht_seyirci_yaz($1,$2)',[m.id,'sen gerizekali']),/uygunsuz/);await hata(ben('FeniksKlein','select public.kht_seyirci_yaz($1,$2)',[m.id,'x'.repeat(141)]),/en fazla/);
for(const k of['ayse','veli']){const j=await ben(k,'select public.kht_masa($1)',[m.id]);assert.equal(j.seyirci,null,'oyuncu seyirciyi görmemeli');assert.doesNotMatch(JSON.stringify(j),/6-5 oyna/)}
assert.equal((await ben('can','select public.kht_masa($1)',[m.id])).seyirci[0].m,'6-5 oyna');
// Tepki: izleyen basar, 3 sn sınırı, oyuncu basamaz
assert.deepEqual(await ben('can','select public.kht_tepki($1,0)',[m.id]),[1,0,0,0]);assert.deepEqual(await ben('can','select public.kht_tepki($1,0)',[m.id]),[1,0,0,0]);await hata(ben('veli','select public.kht_tepki($1,1)',[m.id]),/yalnız izleyenler/);
// Maç bitince oyuncu da okur
await ben('veli','select public.kht_kalk($1)',[m.id]);assert.equal((await ben('ayse','select public.kht_masa($1)',[m.id])).seyirci.length,1);
// İzleyiciye kapalı oda
m=await ben('ayse','select public.kht_oda_ac(1,true,false)');await ben('ayse','select public.kht_davet_et($1,$2)',[m.id,'veli']);await ben('veli','select public.kht_katil($1)',[m.id]);assert.equal((await ben('can','select public.kht_salon()')).masalar.length,0);
for(const f of['kht_masa($1)','kht_tepki($1,0)',"kht_seyirci_yaz($1,'a')",'kht_soz($1,0)'])await hata(ben('can','select public.'+f,[m.id]),/kapalı|yalnız izleyenler/);await hata(ben('FeniksKlein',"select public.kht_ac(1,true,'veli')"),/başka bir masada/);await ben('veli','select public.kht_kalk($1)',[m.id]);
// Eski ekranın davetli masası izlenmez kalır
m=await ben('ayse','select public.kht_ac(1,true)');assert.equal(m.izlenir,false);await ben('ayse','select public.kht_kalk($1)',[m.id]);
// Bugün davet alma
await ben('can','select public.kht_davet_kapat(true)');m=await ben('ayse','select public.kht_oda_ac(1)');await hata(ben('ayse','select public.kht_davet_et($1,$2)',[m.id,'can']),/davet almıyor/);assert.equal((await ben('ayse',"select public.kht_cevrimici('hepsi')")).find(x=>x.kad==='can').kapali,true);await ben('can','select public.kht_davet_kapat(false)');await ben('ayse','select public.kht_davet_et($1,$2)',[m.id,'can']);
// Listeler
assert.deepEqual((await ben('ayse',"select public.kht_cevrimici('rakip')")).map(x=>x.kad),['veli']);assert.deepEqual(await ben('ayse',"select public.kht_cevrimici('parti')"),[]);await c.query('update oyun.profiller set parti_id=7 where kad in ($1,$2)',['ayse','can']);assert.deepEqual((await ben('ayse',"select public.kht_cevrimici('parti')")).map(x=>x.kad),['can']);
await c.query("insert into oyun.engellemeler values($1,$2)",[U.can,U.ayse]);assert.ok(!(await ben('ayse','select public.kht_cevrimici()')).some(x=>x.kad==='can'));await c.query('delete from oyun.engellemeler');await ben('ayse','select public.kht_kalk($1)',[m.id]);
const y=(await c.query("select p.proname from pg_proc p where p.pronamespace='public'::regnamespace and p.proname like 'kht\\_%' and has_function_privilege('anon',p.oid,'execute')")).rows;assert.equal(y.length,0,'anon çağıramamalı');
console.log('Oyun Salonu sunucu: TAMAM');await c.end()})().catch(e=>{console.error(e);process.exit(1)});
