// 28.12.2026 · Kıraathane uçtan uca: iki oyuncu + bir izleyici, gerçek SQL (yerel Postgres "kht" veritabanı) + derlenmiş oyun.
// Kurulum: test/kiraathane_taklit.sql + sql/zz_20261228_kiraathane.sql · node gelistirici/test/kiraathane_arayuz.js [ekran-klasörü]
const {chromium}=require('playwright'),{Pool}=require('pg'),fs=require('fs'),path=require('path'),assert=require('assert/strict');
const klasor=process.argv[2]||'/tmp/kht_ekran';fs.mkdirSync(klasor,{recursive:true});
const html=fs.readFileSync(path.join(__dirname,'../dist/index.html'),'utf8').replace(/<script src="https:[^"]+"><\/script>/g,'');
const havuz=new Pool({host:'/tmp',user:'postgres',database:'kht',max:8});
(async()=>{const U={};for(const r of(await havuz.query('select kad,id,ad_soyad from oyun.profiller')).rows)U[r.kad]=r;const cagri={};
 const rpc=async(kad,f,a)=>{cagri[f]=(cagri[f]||0)+1;if(f==='kimlikler')return{};if(f==='oyuncu_arama')return{oyuncular:Object.values(U).filter(u=>u.ad_soyad.toLowerCase().includes(a.p_aranan.toLowerCase())).map(u=>({kad:u.kad,ad_soyad:u.ad_soyad,il_ad:'İzmir'}))};if(!/^kht_/.test(f))return null;
  const c=await havuz.connect();try{await c.query('begin');await c.query("select set_config('t.u',$1,true)",[U[kad].id]);const k=Object.keys(a||{}),r=await c.query(`select public.${f}(${k.map((x,i)=>x+'=>$'+(i+1)).join(',')}) v`,k.map(x=>typeof a[x]==='object'&&a[x]!==null?JSON.stringify(a[x]):a[x]));await c.query('commit');if(!/salon|siralama/.test(f)&&f!=='kht_masa')yay();return r.rows[0].v}catch(e){await c.query('rollback');throw e}finally{c.release()}};
 const say=[];const yay=()=>say.forEach(p=>p.evaluate(()=>window.__sin&&window.__sin()).catch(()=>{}));
 const b=await chromium.launch({headless:true,...(process.env.CHROME_PATH?{executablePath:process.env.CHROME_PATH}:{})}),hatalar=[];
 const ac=async(kad,vp,az)=>{const c=await b.newContext({viewport:vp,deviceScaleFactor:2,isMobile:vp.width<700,hasTouch:true,reducedMotion:az?'reduce':'no-preference'}),p=await c.newPage();p.on('pageerror',e=>hatalar.push(kad+': '+e.message));p.on('console',m=>{if(m.type()==='error'&&!/net::|Failed to load/.test(m.text()))hatalar.push(kad+' konsol: '+m.text())});
  await p.route('**/*',r=>r.request().url()==='https://oyun.test/'?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());await p.exposeFunction('__rpc',async(f,a)=>{try{return{v:await rpc(kad,f,a)}}catch(e){return{h:e.message}}});await p.goto('https://oyun.test/');await p.waitForFunction(()=>window.KHT&&typeof sekmeAc==='function');
  await p.evaluate(()=>{delete window.SALON}); // eski Kıraathane salonu (yeni salon kapatılırsa geri gelen ekran) sınanır; yenisi: oyun_salonu_arayuz.js
  await p.evaluate(kad=>{const din=new Set();window.__sin=()=>din.forEach(f=>f());API={rpc:async(f,a)=>{const r=await window.__rpc(f,a||{});if(r.h)throw new Error(r.h);return r.v},realtimeClient:{channel(){const l=[];return{on(t,o,f){if(o.event==='UPDATE')l.push(f);return this},subscribe(g){l.forEach(f=>din.add(f));this.l=l;setTimeout(()=>g('SUBSCRIBED'),20);return this}}},removeChannel(c){(c.l||[]).forEach(f=>din.delete(f))}}};D.durum={profil:{kad,il_id:35,il_ad:'İzmir',makamlar:[],cuzdan:{para:1}}}},kad);say.push(p);return p};
 const D1={width:390,height:760},foto=(p,a)=>p.screenshot({path:path.join(klasor,a+'.png')});
 // 1) Kapalı: denemede olmayan oyuncuya görünmez
 const v=await ac('veli',D1,true);assert.equal(await v.evaluate(async()=>{await KHT.ozet();return KHT.varMi()}),false,'kapalıyken görünmemeli');
 const e=await ac('FeniksKlein',D1,true);await e.evaluate(()=>KHT.ozet());assert.equal(await e.evaluate(()=>KHT.varMi()),true);
 await e.evaluate(()=>{D.sekme='k_toplum';D.yigin=[];sekmeAc('k_toplum')});await e.waitForTimeout(3500);assert.match(await e.evaluate(()=>document.querySelector('#icerik').innerText),/Kıraathane/);await e.getByText('Kıraathane',{exact:true}).first().scrollIntoViewIfNeeded();await foto(e,'0_toplum');
 await e.getByText('Kıraathane',{exact:true}).first().click();await e.waitForTimeout(700);await foto(e,'1_salon_bos');
 for(const k of['veli','ayse','can']){await e.locator('#dnmK').fill(k);await e.locator('#dnmE').click();await e.waitForTimeout(250)}assert.match(await e.locator('#dnmL').innerText(),/Veli Deneme/);await e.locator('#dnm').scrollIntoViewIfNeeded();await foto(e,'2_deneme');
 // 2) Davetle masa
 await e.getByText('Tek el').first().click();await e.locator('#davet').click();await e.locator('#dvAra').fill('Veli');await e.waitForSelector('.kisiS');await foto(e,'3_davet');await e.locator('.kisiS').first().click();await e.waitForTimeout(600);await foto(e,'4_bekliyor');assert.match(await e.locator('#ana').innerText(),/davet et/);
 await v.evaluate(()=>KHT.ac());await v.waitForSelector('.cagri');await foto(v,'5_cagri');await v.getByText('Otur',{exact:true}).first().click();await v.waitForTimeout(900);await foto(e,'6_oyun');
 // İzleyici davetli masayı göremez
 const c=await ac('can',D1,true);await c.evaluate(()=>KHT.ac());await c.waitForTimeout(500);assert.match(await c.locator('#masalar').innerText(),/açık masa yok/);
 const oyna=`async(sure)=>{const bek=ms=>new Promise(r=>setTimeout(r,ms)),t0=performance.now();let son=performance.now(),iz='';while(performance.now()-t0<sure){await bek(30);const t=KHT._(),M=t.M;if(!t.kok||!M)return{hata:'ekran yok'};const pr=t.kok.getElementById('perde');if(M.faz==='bitti'&&!pr.hidden)return{bitti:pr.querySelector('h2').textContent,p:pr.querySelector('p').textContent,skor:M.skor};
   const im=JSON.stringify([M.n,M.faz,M.S]);if(im!==iz){iz=im;son=performance.now()}else if(performance.now()-son>25000)return{hata:'takıldı',faz:M.faz,n:M.n,jn:M.j&&M.j.n,mes:t.mesgul,isl:M.isl};
   for(const k of[0,1]){let n=t.G.bar[k]+t.G.off[k];for(const x of t.G.p)if(k?x<0:x>0)n+=Math.abs(x);if(n!==15&&!M.anim&&!t.mesgul)return{hata:'taş '+n}}
   if(t.mesgul||M.izle)continue;const a=t.kok.getElementById('ana');if(M.faz==='zar'){a.click();continue}if(M.faz==='onay'){t.kok.getElementById(Math.random()<.08?'geri':'ana').click();continue}
   if(M.faz==='oyna'){const h=M.yas[Math.floor(Math.random()*M.yas.length)],c=t.kok.getElementById('tahta'),g=t.g,s=M.S,kon=q=>q===25?g.bary(0,s.bar[0]-1,s.bar[0]):!q?[g.tx+g.tw/2,g.H-g.ft/2]:(n=>g.yer(q-1,n-1,n))(Math.max(1,Math.abs(s.p[q-1]))),at=(ty,[x,y])=>{const r=c.getBoundingClientRect();c.dispatchEvent(new PointerEvent(ty,{clientX:r.left+x,clientY:r.top+y,bubbles:true,pointerType:'mouse',pointerId:1}))};const A=kon(h.f),B=kon(h.t);
     if(Math.random()<.5){at('pointerdown',A);at('pointermove',B);at('pointerup',B)}else{at('pointerdown',A);at('pointerup',A);await bek(5);at('pointerdown',B);at('pointerup',B)}}}return{hata:'süre'}}`;
 const kos=(p,s)=>p.evaluate(`(${oyna})(${s})`);
 let[r1,r2]=await Promise.all([kos(e,240000),kos(v,240000)]);console.log('davetli maç:',r1,r2);assert.ok(r1.bitti&&r2.bitti,'maç bitmeli');assert.deepEqual(r1.skor,[r2.skor[1],r2.skor[0]]);await foto(e,'7_bitti');
 // 3) Rövanş: birinin daveti ötekinin düğmesiyle eşleşir
 await e.getByText('Rövanş iste').click();await e.waitForTimeout(600);await v.getByText('Rövanş iste').click();await v.waitForTimeout(900);assert.equal(await v.evaluate(()=>KHT._().M.id),await e.evaluate(()=>KHT._().M.id));
 await e.locator('#cik').click();await e.getByText('Pes et').click();await e.waitForTimeout(900);assert.match(await v.locator('#kagit h2').innerText(),/kazandın/);await v.getByText('Salona dön').click();await e.getByText('Salona dön').click();
 // 4) Açık masa + hemen oyna + canlı izleme (izleyici animasyonlu)
 const a=await ac('ayse',{width:360,height:640},true);await a.evaluate(()=>KHT.ac());await a.waitForTimeout(400);await a.getByText('Tek el').first().click();await v.getByText('Tek el').first().click();await a.locator('#hemen').click();await a.waitForTimeout(500);await c.evaluate(()=>window.__sin());await c.waitForTimeout(2600);await foto(c,'8_salon');await v.locator('#hemen').click();await v.waitForTimeout(600);
 await c.evaluate(()=>window.__sin());await c.waitForTimeout(2600);await c.getByText('İzle',{exact:true}).first().click();await c.waitForTimeout(500);await c.waitForFunction(()=>KHT._().M&&KHT._().M.izle);
 const p1=kos(a,300000),p2=kos(v,300000),p3=kos(c,300000);await c.waitForTimeout(6000);await foto(c,'9_izle');await v.evaluate(()=>{const k=KHT._();return API.rpc('kht_soz',{p_masa:k.M.id,p_kod:5})});await c.waitForTimeout(500);await foto(c,'10_soz');
 [r1,r2,r3]=await Promise.all([p1,p2,p3]);console.log('açık maç:',r1,r2,'izleyen:',r3);assert.ok(r1.bitti&&r2.bitti&&r3.bitti);assert.deepEqual(r1.skor,[r2.skor[1],r2.skor[0]]);
 // 5) Süre: biri bırakır, öteki kazanır; sayfa yenileyen kaldığı yere döner
 await a.getByText('Salona dön').click();await v.getByText('Salona dön').click();await c.getByText('Salona dön').click();await a.locator('#hemen').click();await a.waitForTimeout(400);await v.locator('#hemen').click();await v.waitForTimeout(3500);
 await a.evaluate(()=>{KHT.kapat();KHT.ac()});await a.waitForSelector('.cagri');assert.match(await a.locator('.cagri').innerText(),/sürüyor/);await a.locator('[data-gir]').first().click();await a.waitForTimeout(700);assert.equal(await a.evaluate(()=>KHT._().M.id),await v.evaluate(()=>KHT._().M.id));
 for(let i=0;i<9;i++){await havuz.query("update oyun.kht_masa set son_at=clock_timestamp()-interval '1 second' where durum='oyunda'");await v.evaluate(()=>window.__sin());await a.evaluate(()=>window.__sin());await a.waitForTimeout(1700)}
 await a.waitForTimeout(1500);console.log('süre:',await a.locator('#kagit h2').innerText(),'/',await v.locator('#kagit h2').innerText(),await v.locator('#kagit p').first().innerText());
 // 6) Tablo
 await havuz.query("update oyun.kht_puan set g=g+9,k=k+4,puan=puan+21");await c.locator('[data-sek=usta]').click();await c.waitForTimeout(500);await foto(c,'11_ustalar');await c.getByText('İl ustaları').click();await c.waitForTimeout(400);await foto(c,'12_il');assert.match(await c.locator('#srL').innerText(),/Tavla Ustası/);
 for(const p of[a,c]){const t=await p.evaluate(()=>{const g=KHT._().kok.getElementById('salon');return g.scrollWidth-g.clientWidth});assert.ok(t<=1,'yatay taşma '+t)}
 await c.evaluate(()=>KHT.kapat());assert.equal(await c.evaluate(()=>!!document.getElementById('khtEv')),false);
 console.log('çağrı',cagri);assert.deepEqual(hatalar,[]);console.log('TAMAM');await b.close();await havuz.end()})().catch(e=>{console.error('HATA',e);process.exit(1)});
