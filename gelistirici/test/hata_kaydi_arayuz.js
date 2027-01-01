// 31.12.2026 · Hata kaydı (www/hata_kaydi.js): neyi yazar, neyi yazmaz. node build/derle.js · node test/hata_kaydi_arayuz.js
const fs=require('fs'),path=require('path'),assert=require('assert/strict'),{chromium}=require('playwright');
const html=fs.readFileSync(path.join(__dirname,'../dist/index.html'),'utf8').replace(/<script src="https:[^"]+"><\/script>/g,'');
function sahte(){window.KAYIT=[];window.GIRIS=false;window.CEVAP={};
  const rpc=async(fn,a)=>{if(fn==='istemci_hata_kaydet'){KAYIT.push(a);return{data:{tamam:true},status:200}}if(CEVAP[fn])return CEVAP[fn];
    if(fn==='durum'&&GIRIS)return{data:{profil:{id:'x',kad:'ben',il_id:34,yetkiler:{liste:[]},cuzdan:{para:1e6},makamlar:[],olusturma:new Date().toISOString()},okunmamis:{},takvim:[],simdi:new Date().toISOString()},status:200};
    return{error:{message:'Kapalı.',code:'P0001'},status:400}};
  window.supabase={createClient:()=>({rpc,auth:{onAuthStateChange(){return{data:{subscription:{unsubscribe(){}}}}},getSession:async()=>({data:{session:null}}),getUser:async()=>({data:{user:null}})},channel(){const c={on:()=>c,subscribe:()=>c,unsubscribe(){}};return c},removeChannel(){}})}}
(async()=>{const b=await chromium.launch({headless:true,...(process.env.CHROME_PATH?{executablePath:process.env.CHROME_PATH}:{})}),p=await(await b.newContext({viewport:{width:390,height:844}})).newPage();
 await p.addInitScript(sahte);await p.route('**/*',r=>r.request().url()==='https://oyun.test/'?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.fulfill({status:204,body:''}));
 await p.goto('https://oyun.test/',{waitUntil:'load'});await p.waitForTimeout(3000);
 const al=()=>p.evaluate(()=>KAYIT.splice(0)),bek=n=>p.waitForTimeout(n);
 const acilis=await p.evaluate(()=>HATAK._().kuyruk.map(x=>x.p_ekran+' | '+x.p_mesaj+'\n   '+x.p_yigin.slice(0,300)));if(acilis.length)console.log('AÇILIŞTA:\n'+acilis.join('\n'));
 // giriş yokken gitmez, girişten sonra gider
 await p.evaluate(()=>{HATAK._().kuyruk.length=0;setTimeout(()=>{null.x},0)});await bek(2500);assert.equal((await al()).length,0,'girişten önce gönderilmez');
 await p.evaluate(async()=>{GIRIS=true;YUK.temizle();D.durum=await API.rpc('durum');D.sekme='gundem'});await bek(6500);let k=await al();assert.equal(k.length,1);assert.match(k[0].p_ekran,/^cokme: /);assert.match(k[0].p_mesaj,/Cannot read/);assert.match(k[0].p_tarayici,/^20\d\d\.\d+\.\d+-\d+ web 390x844 /);assert.ok(k[0].p_yigin.length>10);
 // aynı hata ikinci kez gitmez; oyunun uyarıları ve internet kopması gitmez
 await p.evaluate(async()=>{D.sekme='ayrilik';setTimeout(()=>{null.x},0);await new Promise(r=>setTimeout(r,50));Promise.reject(new Error('Paran yetmiyor.'));Promise.reject(new TypeError('Failed to fetch'));hataCevir('Bu işi yapamazsın.');CEVAP.kural={error:{message:'Paran yetmiyor.',code:'P0001'},status:400};await API.rpc('kural').catch(()=>{});CEVAP.kopuk={error:{message:'TypeError: Load failed',code:''},status:0};await API.rpc('kopuk').catch(()=>{});await islem(()=>API.rpc('kural')).catch(()=>{});dispatchEvent(new ErrorEvent('error',{message:'Script error.'}))});
 await bek(2500);k=await al();assert.deepEqual(k.map(x=>x.p_mesaj),["Cannot read properties of null (reading 'x')"],'yalnız yeni ekrandaki çökme');
 // yakalanan çökme ve bozuk sunucu işlevi; kişisel iz temizlenir; oyuncuya giden yazı değişmez
 const m=await p.evaluate(async()=>{let a;try{undefined.foo()}catch(x){a=hataCevir(x.message)}CEVAP.bozuk={error:{message:'column "z" does not exist for a@b.com',code:'42703'},status:400};let s='';try{await API.rpc('bozuk')}catch(x){s=x.message}return[a,s]});assert.match(m[0],/yüklenemedi/);assert.match(m[1],/does not exist/);
 await bek(4500);k=await al();assert.deepEqual(k.map(x=>x.p_ekran.split(':')[0]).sort(),['sunucu','yakalanan']);const s=k.find(x=>/^sunucu/.test(x.p_ekran));assert.equal(s.p_mesaj,'bozuk [42703] column "z" does not exist for …');
 // açılış başına en çok 6
 await p.evaluate(()=>{for(let i=0;i<20;i++)hataCevir('x'+i+' is not defined')});await bek(8000);k=await al();const n=await p.evaluate(()=>HATAK._().sayac);assert.equal(n,6);assert.ok(k.length<=3);
 // donma
 const q=await b.newContext().then(c=>c.newPage());await q.addInitScript(sahte);await q.route('**/*',r=>r.request().url()==='https://oyun.test/'?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.fulfill({status:204,body:''}));await q.goto('https://oyun.test/');await q.waitForTimeout(31000);
 await q.evaluate(()=>{HATAK._().kuyruk.length=0;setTimeout(()=>{const s=performance.now();while(performance.now()-s<4500);},0)});await q.waitForTimeout(6000);assert.ok((await q.evaluate(()=>HATAK._().kuyruk.map(x=>x.p_mesaj))).includes('Ekran 4-8 saniye dondu'));
 console.log('hata_kaydi_arayuz TAMAM');process.exit()})().catch(x=>{console.error(x);process.exit(1)});
