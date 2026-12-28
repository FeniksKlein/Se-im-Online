const {Client}=require('pg'),fs=require('fs');const kaynak=fs.readFileSync(require('path').join(__dirname,'../www/kiraathane.js'),'utf8');const M=eval(kaynak.slice(kaynak.indexOf('const Motor='),kaynak.indexOf('const az='))+';Motor');
const N=+process.argv[2]||300;
const bag=async()=>{const c=new Client({host:'/tmp',user:'postgres',database:'kht'});await c.connect();return c};
const S=k=>({p:k.slice(0,24),bar:[k[24],k[25]],off:[k[26],k[27]]});
const anah=L=>[...new Set(L.map(h=>h.f+'/'+h.d))].sort().join();
(async()=>{const c=await bag();const q=async(s,a)=>(await c.query(s,a)).rows;const U={};for(const r of await q('select kad,id from oyun.profiller'))U[r.kad]=r.id;
const ben=async(k,s,a)=>{await c.query('begin');try{await c.query("select set_config('t.u',$1,true)",[U[k]]);const r=await c.query(s,a);await c.query('commit');return Object.values(r.rows[0]||{})[0]}catch(e){await c.query('rollback');throw e}};
const hata=async(p,re)=>{try{await p}catch(e){if(re.test(e.message))return;throw Error('beklenmeyen hata: '+e.message)}throw Error('hata bekleniyordu: '+re)};
// kapalılık
if((await ben('ayse','select public.kht_salon()')).gorunur!==false)throw 1;await hata(ben('ayse','select public.kht_ac(1)'),/henüz açılmadı/);await hata(ben('ayse',"select public.kht_deneme('can')"),/yalnız oyunun sahibi/);
await hata(ben('FeniksKlein',"select public.kht_ac(3,true,'ayse')"),/henüz açık değil/);
for(const k of['ayse','veli','can'])await ben('FeniksKlein','select public.kht_deneme($1)',[k]);
// masa kuralları
let m=await ben('ayse','select public.kht_ac(3)');await hata(ben('ayse','select public.kht_ac(1)'),/Zaten bir masadasın/);await ben('ayse','select public.kht_kalk($1)',[m.id]);await hata(ben('veli','select public.kht_katil($1)',[m.id]),/boş değil/);
m=await ben('ayse',"select public.kht_ac(3,true,'veli')");await hata(ben('can','select public.kht_katil($1)',[m.id]),/davetlilere/);await hata(ben('can','select public.kht_masa($1)',[m.id]),/davetlilere|izleyiciye kapalı/);if((await ben('veli','select public.kht_salon()')).davet.length!==1)throw Error('davet');if((await ben('can','select public.kht_salon()')).masalar.length)throw Error('gizli masa listede');await ben('ayse','select public.kht_kalk($1)',[m.id]);
// tam maçlar
let tur=0,gele=0,mars=0,ex=0,sayilan=0,t0=Date.now(),red=0;
for(let g=0;g<N;g++){const hd=[1,3,5][g%3];await c.query("update oyun.kht_masa set bitis=bitis-interval '2 days' where sayilir and random()<.7");
 m=await ben('ayse','select public.kht_hemen($1)',[hd]);m=await ben('veli','select public.kht_hemen($1)',[hd]);if(m.durum!=='oyunda')throw Error('eşleşmedi');
 let yerel=null,sonN=0;
 while(m.durum==='oyunda'){const o=m.sira,ad=o?'veli':'ayse',s=S(m.konum),z=M.zarlar(...m.zar);
  // izleyen telefon gibi günlükten yürü, sunucuyla aynı mı
  for(const e of m.gunluk)if(e.n>sonN){sonN=e.n;if(e.t==='el')yerel=M.yeni();if(e.t==='h'){for(const[f,t,d]of e.h){yerel=M.oyna(yerel,e.o,{f,t,d})}if(!e.h.length)gele++}if(e.t==='bit'&&e.mars)mars++}
  if(JSON.stringify(yerel)!==JSON.stringify(s))throw Error('günlük farkı '+JSON.stringify([m.gunluk,yerel,s]));
  if(!M.yasal(s,o,z).length)throw Error('sunucu oynanamaz zar verdi');
  // yasal ilk hamleler karşılaştır (SQL: en uzun dizi boyu)
  const en=(await q('select oyun.tvl_en($1,$2,$3) e',[m.konum,o,z]))[0].e;if(en.length/2!==M.derin(s,o,z))throw Error('uzunluk farkı '+JSON.stringify([m.konum,o,z,en,M.derin(s,o,z)]));
  // hileli denemeler
  if(tur%7===0){await hata(ben(ad,'select public.kht_oyna($1,$2,$3)',[m.id,m.n,JSON.stringify([[24,z[0]%6+1]])]),/yok|uymuyor|Oynayabileceğin|büyüğünü|./);red++;
   const r=await ben(o?'ayse':'veli','select public.kht_oyna($1,$2,$3)',[m.id,m.n,JSON.stringify([[6,1]])]);if(!r.gec)throw Error('sırası olmayan oynadı');await hata(ben('can','select public.kht_oyna($1,$2,$3)',[m.id,m.n,'[[6,1]]']),/oynayamazsın/)}
  let y=[],k=s,r=z.slice(),L;while(k.off[o]<15&&(L=M.yasal(k,o,r)).length){const h=Math.random()<.4?L[L.length-1]:L[Math.floor(Math.random()*L.length)];y.push(h);k=M.oyna(k,o,h);r.splice(r.indexOf(h.d),1)}
  // eksik zar denemesi
  if(y.length>1&&k.off[o]<15&&tur%5===0){await hata(ben(ad,'select public.kht_oyna($1,$2,$3)',[m.id,m.n,JSON.stringify(y.slice(0,-1).map(h=>[h.f,h.d]))]),/önce onu oyna/);ex++}
  m=await ben(ad,'select public.kht_oyna($1,$2,$3)',[m.id,m.n,JSON.stringify(y.map(h=>[h.f,h.d]))]);tur++;
  if(m.gec)throw Error('geç');}
 for(const e of m.gunluk)if(e.n>sonN&&e.t==='bit'&&e.mars)mars++;
 if(Math.max(...m.skor)<hd)throw Error('erken bitti');sayilan+=m.sayilir}
console.log(N,'maç',tur,'tur',gele,'gele',mars,'mars |',red,'hileli,',ex,'eksik hamle reddedildi | sayılan maç',sayilan,'| tur başı',((Date.now()-t0)/tur).toFixed(2),'ms');
// süre: üç kez üst üste
m=await ben('ayse','select public.kht_ac(5)');m=await ben('veli','select public.kht_katil($1)',[m.id]);let i=0;while(m.durum==='oyunda'&&i<20){await c.query("update oyun.kht_masa set son_at=clock_timestamp()-interval '10 seconds' where id=$1",[m.id]);if(i%2)await c.query('select oyun.kht_tick()');m=await ben('can','select public.kht_masa($1)',[m.id]);i++}
console.log('süre:',i,'tur sonra',m.durum,m.neden,'sayılır',m.sayilir,'izleyen',m.izleyen);
m=await ben('ayse','select public.kht_ac(1)');m=await ben('veli','select public.kht_katil($1)',[m.id]);await ben('can','select public.kht_soz($1,2)',[m.id]);await hata(ben('can','select public.kht_soz($1,2)',[m.id]),/Biraz bekle/);m=await ben('ayse','select public.kht_kalk($1)',[m.id]);console.log('pes:',m.durum,m.neden,m.kazanan,'sayılır',m.sayilir,'söz',m.soz.length);
console.log(JSON.stringify((await ben('ayse','select public.kht_siralama($1)',['tum'])).liste),JSON.stringify((await ben('ayse','select public.kht_siralama($1)',['il'])).liste.map(x=>x.il+': '+x.ad)));
// aynı anda iki kişi aynı masaya
const c2=await bag();m=await ben('ayse','select public.kht_ac(1)');await c.query('begin');await c.query("select set_config('t.u',$1,true)",[U.veli]);await c2.query('begin');await c2.query("select set_config('t.u',$1,true)",[U.can]);await c.query('select public.kht_katil($1)',[m.id]);const p2=c2.query('select public.kht_katil($1)',[m.id]).then(()=>'OTURDU',e=>e.message);await new Promise(r=>setTimeout(r,200));await c.query('commit');console.log('aynı anda ikinci kişi:',await p2);
await c.end();await c2.end()})().catch(e=>{console.error('HATA',e);process.exit(1)});
