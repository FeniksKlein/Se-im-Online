// 28.12.2026 · Sohbet › "Destek" sekmesi: oyuncuda çıkar, "Mod" sekmesi olan görevlide çıkmaz (sahte RPC, 390 ve 320 px).
// Önce node build/derle.js · NODE_PATH=… CHROME_PATH=… node test/destek_sekmesi_arayuz.js [ekran-klasörü]
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),{chromium}=require('playwright');
const klasor=process.argv[2]||'/tmp/destek_ekran';fs.mkdirSync(klasor,{recursive:true});
const html=fs.readFileSync(path.join(__dirname,'../dist/index.html'),'utf8').replace(/<script src="https:[^"]+"><\/script>/g,'');
(async()=>{const b=await chromium.launch(process.env.CHROME_PATH?{executablePath:process.env.CHROME_PATH}:{});
 for(const[ad,gorevli,nobet]of[['oyuncu',false,false],['mod',true,true],['nobetsiz',true,false]])for(const w of[390,320]){const hata=[];
  const p=await b.newPage({viewport:{width:w,height:w===320?568:844},deviceScaleFactor:2,isMobile:true,hasTouch:true});p.on('pageerror',e=>hata.push(e.stack||e.message));
  await p.route('**/*',r=>r.request().url()==='https://oyun.test/'?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());await p.goto('https://oyun.test/');await p.waitForFunction(()=>window.destekSekme&&window.sohbetTasarim);
  await p.evaluate(([gorevli,nobet])=>{const z=d=>new Date(Date.now()-d*6e4).toISOString();window.cag=[];
   window.T=[{id:41,konu:'hata',konu_ad:'Oyunda hata',durum:'kapali',okundu:false,zaman:z(90),son_hareket:z(10),metin:'Bankadan para çekemiyorum',gorevli_ad:'Oyun Yöneticisi G-07',mesajlar:[{id:1,gorevli:false,yazan:'x',metin:'Bankadan para çekemiyorum',zaman:z(90)},{id:2,gorevli:true,yazan:'Oyun Yöneticisi G-07',metin:'Düzelttik, yeniden dener misin?',zaman:z(10)}]},
    {id:42,konu:'oneri',konu_ad:'Öneri',durum:'yeni',okundu:true,zaman:z(3),son_hareket:z(3),metin:'Satranç gelsin',gorevli_ad:null,mesajlar:[{id:3,gorevli:false,yazan:'x',metin:'Satranç gelsin',zaman:z(3)}]}];
   const K=[['soru','Soru / Yardım'],['sikayet','Oyuncu şikâyeti'],['hile','Para ve hile ihbarı'],['sahte','Sahte / çoklu hesap'],['itiraz','Yaptırıma itiraz'],['hesap','Hesap sorunu'],['hata','Oyunda hata'],['oneri','Öneri'],['diger','Diğer']].map(([kod,ad])=>({kod,ad,aciklama:'Açıklama: '+ad+' için ne yazılacağı.'}));
   API={rpc:async(f,a)=>{cag.push(f);if(f==='yonetime_yaz_bilgi')return JSON.parse(JSON.stringify({konular:K,talepler:T}));if(f==='yonetime_yaz_okundu'){T.forEach(t=>t.okundu=true);return{}}
    if(f==='yonetime_yaz'){T.unshift({id:50,konu:a.p_konu,konu_ad:'Oyunda hata',durum:'yeni',okundu:true,zaman:z(0),son_hareket:z(0),metin:a.p_metin,gorevli_ad:null,mesajlar:[{id:9,gorevli:false,yazan:'x',metin:a.p_metin,zaman:z(0)}]});return{id:50}}
    if(f==='sohbet_ozet')return{gorevli,yardim:null,cevrimici:84,kanallar:[{kanal:'genel',baslik:'Türkiye Meydanı',yazabilir:true,okunmamis:0,son:null,cevrimici:84},{kanal:'il',baslik:'Muğla Kahvesi',yazabilir:true,okunmamis:2,son:null}]};if(f==='mod_sohbet_sekme')return{nobet};if(f==='ozel_liste')return[];if(f==='kht_salon')return{gorunur:true,acik:true,salon:true,oyunlar:['tavla'],masalar:[],davet:[],sayi:{kisi:4}};return null}};
   D.durum={profil:{id:'x',kad:'deniz',il_id:48,makamlar:[],cuzdan:{para:1},yetkiler:{liste:[],moderator:gorevli}},takvim:[],simdi:new Date().toISOString(),okunmamis:{}};durumYenile=async()=>{};D.yigin=[];sekmeAc('sohbet')},[gorevli,nobet]);
  await p.waitForTimeout(900);const sek=()=>p.locator('#shSeg button').allInnerTexts(),foto=n=>p.screenshot({path:path.join(klasor,`${ad}_${w}_${n}.png`)});
  await p.locator('[data-sh=seg][data-v=kanal]').click();await p.waitForTimeout(900);await foto('kanal');const s=(await sek()).join('|');
  if(nobet){assert.match(s,/Mod/);assert.ok(!/Destek/.test(s));assert.equal(await p.locator('#shGovde [data-sh=destek]').count(),1)}
  else{assert.match(s,/Destek\s*1/);assert.ok(!/Mod/.test(s));assert.equal(await p.locator('#shGovde [data-sh=destek]').count(),0,'satır kanallardan kalkmalı');
   await p.locator('[data-v=destek]').click();await p.waitForTimeout(500);await foto('destek');assert.equal(await p.locator('.sh-destek-k button').count(),9);assert.equal(await p.locator('.sh-destek-t .yyd-satir').count(),2);assert.equal(await p.evaluate(()=>getComputedStyle(document.querySelector('.sh-fab')).display),'none');
   assert.ok(await p.evaluate(()=>{const i=document.getElementById('icerik');return i.scrollWidth-i.clientWidth})<=1,'yatay taşma');
   await p.locator('#shAra').fill('satranç');await p.waitForTimeout(200);assert.equal(await p.locator('.yyd-satir').count(),1);await p.locator('[data-sh=araSil]').click();await p.waitForTimeout(200);
   await p.locator('.yyd-satir[data-ac="41"]').click();await p.waitForTimeout(600);assert.match(await p.locator('#yyAkis').innerText(),/Düzelttik/);await p.evaluate(()=>geriGit());await p.waitForTimeout(900);assert.ok(!/Destek\s*1/.test((await sek()).join('|')),'okununca rozet kalkmalı');assert.equal(await p.locator('.sh-destek').count(),1,'sekme korunmalı');
   await p.locator('[data-v=hata]').click();await p.waitForTimeout(600);assert.equal(await p.locator('.yy-konu:visible').count(),1);await foto('form');await p.locator('#yyMetin').fill('Seçim ekranı bir türlü açılmıyor, donuyor.');await p.locator('#yyGonder').click();await p.waitForTimeout(900);assert.match(await p.locator('#yyAkis').innerText(),/bir türlü açılmıyor/);
   await p.evaluate(()=>{D.yigin=[];sekmeAc('sohbet')});await p.waitForTimeout(900);assert.equal(await p.locator('.sh-destek-t .yyd-satir').count(),3);
   await p.locator('[data-v=ozel]').click();await p.waitForTimeout(300);assert.notEqual(await p.evaluate(()=>getComputedStyle(document.querySelector('.sh-fab')).display),'none')}
  assert.deepEqual(hata,[]);console.log(ad,w,'TAMAM');await p.close()}
 await b.close()})().catch(e=>{console.error('HATA',e);process.exit(1)});
