// Kredi kartıyla ödeme penceresi testi (sahte RPC; 390 ve 320 px). Önce derle.js. NODE_PATH=/opt/npm-tools/node_modules node ... [klasör]
const fs=require('fs'),path=require('path'),assert=require('assert/strict');const{chromium}=require('playwright');
const klasor=process.argv[2]||'/tmp/kart_ode';fs.mkdirSync(klasor,{recursive:true});
const html0=fs.readFileSync(path.join(__dirname,'../dist/index.html'),'utf8');
function sahte(){window.__c=[];window.__s={tutar:25000,cuzdan:4200,taksit_alt:5000,kartlar:[{id:7,banka:'Çok Uzun Adlı Anadolu Katılım Bankası',son_dort:'0007',kullanilabilir:38419,puan:640},{id:8,banka:'Devlet Bankası',son_dort:'0246',kullanilabilir:9000,puan:0}]};
  window.API_TEST={oturum:async()=>null,oturumDinle(){},async rpc(f,a){window.__c.push([f,a]);if(f==='kart_ode_secenek')return structuredClone(window.__s);if(f==='kart_ile_ode')return{sonuc:{tamam:'kart'},puan_kazanilan:250};if(f==='vali_basvur')return{tamam:'cuzdan'};throw new Error('test: '+f);}};}
const html=html0.replace(/<script src="https:[^"]+"><\/script>/g,'').replace('<body>',()=>'<body><script>('+sahte+')()</script>').replace('API = window.API_TEST || gercekApi();','API = window.API_TEST;');
(async()=>{const b=await chromium.launch({executablePath:process.env.CHROME_YOLU||undefined});const kotu=[];
 for(const gen of[390,320]){const p=await b.newPage({viewport:{width:gen,height:844}});p.on('pageerror',e=>{if(/kio|kart/i.test(String(e.stack)))kotu.push(e.message);});
  await p.route('**/*',r=>r.request().url().startsWith('data:')?r.continue():r.abort());await p.setContent(html,{waitUntil:'load'});await p.waitForTimeout(2500);
  await p.evaluate(()=>{kartIleOdeSar();__c.length=0;window.__r=null;API.rpc('vali_basvur').then(x=>__r=x,e=>__r={hata:e.message});});await p.waitForSelector('#kioKatman .kio');
  const o=await p.evaluate(()=>{const k=document.querySelector('#kioKatman'),w=innerWidth;return{t:k.innerText,tasma:[...k.querySelectorAll('*')].some(x=>x.getBoundingClientRect().right>w+1),kucuk:[...k.querySelectorAll('button')].some(x=>x.getBoundingClientRect().height<48)};});
  assert.match(o.t,/25\.000 ₺/);assert.match(o.t,/Limit yetmiyor/);assert.equal(o.tasma,false);assert.equal(o.kucuk,false);
  await p.click('[data-t="3"]');await p.click('[data-p]');assert.match(await p.locator('.kio-ozet').innerText(),/Puanla 640 ₺, karttan 24\.360 ₺[\s\S]*8\.120 ₺/);await p.screenshot({path:`${klasor}/${gen}.png`});
  await p.click('[data-ok]');await p.waitForFunction(()=>__r);assert.deepEqual(await p.evaluate(()=>[__r,__c.at(-1)]),[{tamam:'kart'},['kart_ile_ode',{p_islem:'vali_basvur',p_args:{},p_kart:7,p_taksit:3,p_puan:true}]]);
  // Vazgeç: hiçbir ödeme çağrısı gitmez. Kart yoksa: pencere açılmadan eskisi gibi.
  await p.evaluate(()=>{__c.length=0;__r=null;API.rpc('vali_basvur').then(x=>__r=x,e=>__r={hata:e.message});});await p.click('[data-x]');await p.waitForFunction(()=>__r);assert.equal(await p.evaluate(()=>__r.hata+__c.length),'Ödeme yapılmadı.1');
  await p.evaluate(()=>{__s.kartlar=[];__r=null;API.rpc('vali_basvur').then(x=>__r=x);});await p.waitForFunction(()=>__r);assert.equal(await p.evaluate(()=>__r.tamam),'cuzdan');await p.close();}
 assert.deepEqual(kotu,[]);await b.close();console.log('TAMAM kart_ile_ode_arayuz');})().catch(e=>{console.error(e);process.exit(1);});
