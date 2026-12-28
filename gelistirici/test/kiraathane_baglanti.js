// 28.12.2026 · Tavlada bağlantı kopması: hamlede kopma, asılı kalan istek, uygulamanın yeniden açılması, güncellemenin bekletilmesi, sürenin dolması.
// Kurulum: kiraathane_taklit.sql + zz_20261228_kiraathane.sql + zz_20261228_oyun_salonu.sql (yerel "kht") · node test/kiraathane_baglanti.js [klasör]
const {chromium}=require('playwright'),{Pool}=require('pg'),fs=require('fs'),path=require('path'),assert=require('assert/strict');
const klasor=process.argv[2]||'/tmp/kht_baglanti';fs.mkdirSync(klasor,{recursive:true});
const html=fs.readFileSync(path.join(__dirname,'../dist/index.html'),'utf8').replace(/<script src="https:[^"]+"><\/script>/g,'');
const havuz=new Pool({host:'/tmp',user:'postgres',database:'kht',max:8});
(async()=>{const U={},hatalar=[],ag={};for(const r of(await havuz.query('select kad,id from oyun.profiller')).rows)U[r.kad]=r.id;
 await havuz.query("update oyun.kht_masa set durum='iptal' where durum in ('bekliyor','oyunda')");await havuz.query('update oyun.kht_ayar set salon=true,acik=true');
 const rpc=async(kad,f,a)=>{if(!/^kht_/.test(f))return f==='kimlikler'?{}:null;const c=await havuz.connect();try{await c.query('begin');await c.query("select set_config('t.u',$1,true)",[U[kad]]);const k=Object.keys(a||{}),r=await c.query(`select public.${f}(${k.map((x,i)=>x+'=>$'+(i+1)).join(',')}) v`,k.map(x=>typeof a[x]==='object'&&a[x]!==null?JSON.stringify(a[x]):a[x]));await c.query('commit');return r.rows[0].v}catch(e){await c.query('rollback');throw e}finally{c.release()}};
 const b=await chromium.launch({headless:true,...(process.env.CHROME_PATH?{executablePath:process.env.CHROME_PATH}:{})});
 const kur=async(p,kad)=>{await p.goto('https://oyun.test/');await p.waitForFunction(()=>window.KHT&&typeof sekmeAc==='function');
  await p.evaluate(kad=>{API={rpc:async(f,a)=>{const r=await window.__rpc(f,a||{});if(r.asili)return new Promise(()=>{});if(r.h){const e=new Error(r.h);e.gecici=!!r.g;throw e}return r.v}};D.durum={profil:{kad,il_id:35,il_ad:'İzmir',makamlar:[],cuzdan:{para:0}},yetkiler:{}}},kad)};
 const ac=async kad=>{ag[kad]='var';const c=await b.newContext({viewport:{width:390,height:760},isMobile:true,hasTouch:true,reducedMotion:'reduce'}),p=await c.newPage();p.on('pageerror',e=>hatalar.push(kad+': '+e.message));
  await p.addInitScript(()=>{window.__g=[];const k=n=>a=>{window.__g.push([n,a]);return Promise.resolve(n==='list'?{bundles:[]}:{})};window.Capacitor={isNativePlatform:()=>true,getPlatform:()=>'ios',Plugins:{CapacitorUpdater:{notifyAppReady:k('hazir'),list:k('list'),download:k('indir'),next:k('next'),setMultiDelay:k('ertele'),cancelDelay:k('kaldir')}}}});
  await p.route('**/*',r=>r.request().url()==='https://oyun.test/'?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());
  await p.exposeFunction('__rpc',async(f,a)=>{if(ag[kad]==='yok')return{h:'İnternet bağlantısı kurulamadı.',g:1};if(ag[kad]==='asili')return{asili:1};if(ag[kad]==='yetki')return{h:'Giriş yapmalısın.'};try{return{v:await rpc(kad,f,a)}}catch(e){return{h:e.message}}});
  await kur(p,kad);return p};
 const M=p=>p.evaluate(()=>{const k=KHT._(),M=k.M;return{acik:!!k.kok,faz:M&&M.faz,n:M&&M.n,serit:!!k.kok&&!k.kok.getElementById('kopS').hidden,id:M&&M.id}});
 const sun=async()=>(await havuz.query("select id,n,sira,ih_a,ih_b,durum,neden,a from oyun.kht_masa order by id desc limit 1")).rows[0];
 const bek=async(f,ms,ad)=>{const t=Date.now();for(;;){const v=await f();if(v)return v;if(Date.now()-t>ms)throw new Error('beklenen olmadı: '+ad);await new Promise(r=>setTimeout(r,120))}};
 // Hamleyi onay anına kadar getir
 const hazirla=p=>p.evaluate(async()=>{const bek=ms=>new Promise(r=>setTimeout(r,ms));for(let i=0;i<400;i++){await bek(40);const t=KHT._(),M=t.M;if(t.mesgul||!M)continue;if(M.faz==='zar'){t.kok.getElementById('ana').click();continue}if(M.faz==='onay')return true;if(M.faz==='oyna'){const h=M.yas[0],c=t.kok.getElementById('tahta'),g=t.g,s=M.S,kon=q=>q===25?g.bary(0,s.bar[0]-1,s.bar[0]):!q?[g.tx+g.tw/2,g.H-g.ft/2]:(n=>g.yer(q-1,n-1,n))(Math.max(1,Math.abs(s.p[q-1]))),at=(ty,[x,y])=>{const r=c.getBoundingClientRect();c.dispatchEvent(new PointerEvent(ty,{clientX:r.left+x,clientY:r.top+y,bubbles:true,pointerType:'mouse',pointerId:1}))};const A=kon(h.f),B=kon(h.t);at('pointerdown',A);at('pointermove',B);at('pointerup',B)}}return false});
 const e=await ac('ayse'),v=await ac('veli');const j=await rpc('ayse','kht_oda_ac',{p_hedef:1});await rpc('veli','kht_katil',{p_masa:j.id});await e.evaluate(id=>KHT.ac(id),j.id);await v.evaluate(id=>KHT.ac(id),j.id);
 const P={ayse:e,veli:v},siradaki=async()=>{const s=await sun();return(s.a===U.ayse)===(s.sira===0)?'ayse':'veli'};
 const onayaGel=async()=>{for(let i=0;i<20;i++){const k=await siradaki();if(await hazirla(P[k]))return k}throw new Error('sıra bulunamadı')};
 await bek(async()=>(await M(e)).acik&&(await M(v)).acik,5000,'masa');
 // 1) Hamle gönderilirken internet 12 sn gider: masa kapanmaz, hamle kaybolmaz
 let k=await onayaGel(),n0=(await sun()).n;ag[k]='yok';await P[k].evaluate(()=>KHT._().kok.getElementById('ana').click());await P[k].waitForTimeout(1500);let m=await M(P[k]);assert.ok(m.acik&&m.serit,'şerit görünmeli');await P[k].screenshot({path:path.join(klasor,'kopuk.png')});
 await P[k].waitForTimeout(10500);assert.ok((await M(P[k])).acik,'masa kapanmamalı');ag[k]='var';await bek(async()=>(await sun()).n>n0,6000,'hamle ulaştı');await bek(async()=>!(await M(P[k])).serit,4000,'şerit kalktı');console.log('1 tamam: 12 sn kopma, hamle ulaştı');
 // 2) İstek asılı kalır (Wi-Fi → mobil geçişi)
 k=await onayaGel();n0=(await sun()).n;ag[k]='asili';await P[k].evaluate(()=>KHT._().kok.getElementById('ana').click());await P[k].waitForTimeout(2000);ag[k]='var';await bek(async()=>(await sun()).n>n0,12000,'asılı istek yenilendi');console.log('2 tamam: asılı istek');
 // 3) Oturum/yetki hatası masadan atmaz
 k=await siradaki();ag[k]='yetki';await P[k].evaluate(()=>window.dispatchEvent(new Event('online')));await P[k].waitForTimeout(1200);m=await M(P[k]);assert.ok(m.acik&&m.serit);ag[k]='var';await bek(async()=>!(await M(P[k])).serit,9000,'yetki sonrası düzelme');console.log('3 tamam: yetki hatası');
 // 4) Maç boyunca güncelleme ertelenir
 let g=await e.evaluate(()=>window.__g.filter(x=>x[0]==='ertele'));assert.equal(g.length,1,'bir kez ertelenmeli');assert.ok(new Date(g[0][1].delayConditions[0].value)-Date.now()>9e5);console.log('4 tamam: güncelleme ertelendi');
 // 5) Uygulama yeniden açılır, açılışta internet de yok: kendiliğinden masaya döner
 await kur(e,'ayse');ag.ayse='yok';await e.waitForTimeout(1500);ag.ayse='var';await bek(async()=>(await M(e)).id==j.id,9000,'masaya dönüş');await e.screenshot({path:path.join(klasor,'donus.png')});console.log('5 tamam: masaya döndü');
 // 6) Süre üst üste üç kez dolunca maç biter; bağlantı gelince sonuç görünür, iz silinir, erteleme kalkar
 ag.ayse='yok';for(let i=0;i<14&&(await sun()).durum==='oyunda';i++){const s=await siradaki();if(s==='ayse'){await havuz.query("update oyun.kht_masa set son_at=clock_timestamp()-interval '5 seconds' where durum='oyunda'");await rpc('veli','kht_masa',{p_masa:j.id})}else{await v.evaluate(()=>window.dispatchEvent(new Event('online')));if(await hazirla(v))await v.evaluate(()=>KHT._().kok.getElementById('ana').click());await v.waitForTimeout(500)}}
 const son=await sun();assert.equal(son.neden,'sure');assert.ok((await M(e)).acik);ag.ayse='var';await bek(async()=>(await M(e)).faz==='bitti',9000,'sonuç');await v.evaluate(()=>window.dispatchEvent(new Event('online')));await bek(async()=>(await M(v)).faz==='bitti',9000,'rakip sonuç');
 assert.equal(await e.evaluate(()=>JSON.parse(localStorage.getItem('kht-mac'))),null);assert.ok(await e.evaluate(()=>window.__g.some(x=>x[0]==='kaldir')));console.log('6 tamam: süre bitince kapandı');
 // 7) Biten maçtan sonra açılışta masaya götürmez
 await kur(e,'ayse');await e.waitForTimeout(2000);assert.equal((await M(e)).acik,false);
 assert.deepEqual(hatalar,[]);console.log('TAMAM');await b.close();await havuz.end()})().catch(e=>{console.error('HATA',e);process.exit(1)});
