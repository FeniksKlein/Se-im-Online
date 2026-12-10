// 10.12.2026 · Medya vitrini: Sinema ve Müzik kartları sektör kapalıyken, açıkken ve durum alınamazken (yönetici olmayan oyuncu; sahte RPC).
// NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/medya_vitrin_kapali_arayuz.js [derleme-klasörü] [ekran-klasörü]   (önce node build/derle.js)
const { chromium } = require('playwright'); const fs=require('fs'), path=require('path'), assert=require('assert/strict');
const KOK=process.argv[2]||path.join(__dirname,'../dist'), CIK=process.argv[3]||'/tmp/medya_vitrin_kapali'; fs.mkdirSync(CIK,{recursive:true});
(async()=>{ const b=await chromium.launch(); let kirik=0;
for (const durum of ['kapali','acik','hata']) {
 const p=await b.newPage({viewport:{width:390,height:844},isMobile:true,hasTouch:true,deviceScaleFactor:2});
 const hata=[]; p.on('pageerror',e=>hata.push(e.message.slice(0,200)));
 await p.route('**/*',r=>{const u=new URL(r.request().url()); if(u.hostname!=='oyun.test') return r.abort(); const f=path.join(KOK,u.pathname==='/'?'/index.html':decodeURIComponent(u.pathname)); if(!fs.existsSync(f)) return r.fulfill({status:404,body:''}); r.fulfill({status:200,body:fs.readFileSync(f),contentType:f.endsWith('.html')?'text/html':'application/javascript'});});
 await p.goto('http://oyun.test/index.html');
 await p.waitForFunction(()=>window.SO_ALT_MENU&&typeof iskelet==='function'&&typeof EKRAN==='object'&&EKRAN.k_medya,null,{timeout:30000});
 await p.evaluate((durum)=>{ const s=g=>new Date(Date.now()+g*864e5).toISOString();
  API={rpc:async(ad)=>{ if(ad==='sinema_durum'||ad==='muzik_durum'){ await new Promise(r=>setTimeout(r,1200)); if(durum==='hata') throw new Error('ağ'); return durum==='acik'?{aktif:true,bedel:{},sermaye:{},kidem_sart:{},listeler:{}}:{aktif:false}; } if(ad==='medya_vitrin') return {kursu_24s:814,tv_kanal:24,tv_canli:1,gazete:12,kitap:985}; if(ad==='durum') return {profil:D.durum.profil,takvim:[],simdi:s(0),ulke:{},okunmamis:{}}; if(/liste|lar$|ler$/.test(ad)) return []; return {}; }};
  // yönetici OLMAYAN sıradan oyuncu
  D.durum={profil:{id:'x',il_id:6,kad:'oyuncu',makamlar:[],cuzdan:{para:108000,dolu:true},olusturma:s(-10),yetkiler:{liste:[]}},takvim:[],simdi:s(0)}; D.okunmamis={}; D.yigin=[];
  setInterval(()=>{ if(window.SO_KESINTISIZ) SO_KESINTISIZ.eylem=Date.now(); },50);
  sekmeAc('k_medya'); },durum);
 await p.waitForTimeout(300);
 const oku=()=>p.$$eval('.am-vk',x=>x.map(e=>e.querySelector('b').textContent+'='+e.querySelector('.am-vk-t').textContent+(e.classList.contains('am-vk-yakinda')?' [YAKINDA]':e.classList.contains('am-vk-yeni')?' [YENİ]':'')));
 const ilk=await oku(); await p.waitForTimeout(2600); const son=await oku();
 console.log('\n['+durum+'] ilk açılış: '+ilk.length+' kart | durum gelince: '+son.slice(4).join(' · '));
 try { assert.equal(ilk.length,6); assert.equal(son.length,6); if(durum==='kapali') assert.ok(son.slice(4).every(x=>/Çok yakında açılıyor \[YAKINDA\]/.test(x))); else assert.ok(son.slice(4).every(x=>!/YAKINDA/.test(x))); } catch(e){ kirik++; console.log('  KIRIK',e.message.slice(0,200)); }
 await p.evaluate(()=>{[...document.querySelectorAll('body *')].filter(e=>getComputedStyle(e).position==='fixed'&&/Yeni ekonomi düzeni/.test(e.textContent)&&!e.querySelector('#app')).forEach(e=>e.remove()); const v=document.querySelectorAll('.am-vk')[2]; if(v) v.scrollIntoView();}); await p.waitForTimeout(200);
 await p.screenshot({path:CIK+'/'+durum+'_vitrin.png'});
 // Medya içi arama
 for (const q of ['Müzik','MÜZİK ','sinema']) { await p.fill('#amAra',q); await p.waitForTimeout(150); const g=await p.$$eval('.am-vk:not(.gizli) b',x=>x.map(e=>e.textContent)); console.log('  medya arama "'+q+'": '+g.join(', ')); if(!g.length){kirik++;console.log('  KIRIK arama');} }
 await p.fill('#amAra','');
 // Menü çekmecesi + genel arama
 await p.evaluate(()=>soPaMenu()); await p.waitForTimeout(500);
 const karo=await p.$$eval('#paMenu .pa-karo',x=>x.map(e=>e.textContent.replace(/\s+/g,' ').trim()).filter(t=>/Sinema|Müzik/.test(t)));
 console.log('  menü karoları: '+karo.join(' | ')); if(karo.length<2){kirik++;console.log('  KIRIK karo');}
 await p.screenshot({path:CIK+'/'+durum+'_menu.png'});
 for (const q of ['MÜZİK ','sinema']) { await p.fill('#paAraKutu',q); await p.waitForTimeout(400); const t=await p.$eval('#paMenu',e=>e.innerText.replace(/\s+/g,' ')); const var_=/Sonuç yok/.test(t)?'SONUÇ YOK':(/Müzik|Sinema ve Dizi/.test(t)?'bulundu':'?'); console.log('  menü arama "'+q+'": '+var_); if(var_!=='bulundu'){kirik++;console.log('  KIRIK menü arama');} }
 await p.evaluate(()=>soPaMenuKapat&&soPaMenuKapat()); await p.waitForTimeout(300);
 // Karta dokun
 await p.evaluate(()=>{sekmeAc('k_medya');}); await p.waitForTimeout(300);
 if(durum!=='acik') await p.evaluate(()=>[...document.querySelectorAll('.am-vk')].find(e=>/Sinema/.test(e.textContent)).click()); await p.waitForTimeout(1800);
 const ek=await p.$eval('#icerik',e=>e.innerText.replace(/\s+/g,' ').slice(0,170)); console.log('  Sinema kartına dokununca: '+ek);
 await p.screenshot({path:CIK+'/'+durum+'_sinema.png'});
 if(hata.length){kirik++;console.log('  SAYFA HATASI',hata);} await p.close(); }
 await b.close(); console.log(kirik?'\nKIRIK: '+kirik:'\nmedya_vitrin_kapali_arayuz TAMAM'); process.exit(kirik?1:0); })();
