// 01.01.2027 · İstemci hata listesinden çıkan düzeltmeler: kitap listesi parça parça (donma), borsa sonuç yazısı, özel mesajdan çıkış,
// bağımsız vekiller, API hazır değilken öne dönüş. node build/derle.js · node test/hata_duzeltme_arayuz.js [ekran-klasörü]   (KOK_DIZIN ile eski sürüm ölçülür)
const{chromium}=require('playwright'),fs=require('fs'),path=require('path'),assert=require('assert/strict');
const html=fs.readFileSync(path.join(process.env.KOK_DIZIN||path.join(__dirname,'../dist'),'index.html'),'utf8'),olc=!!process.env.KOK_DIZIN,K=process.argv[2];if(K)fs.mkdirSync(K,{recursive:true});
(async()=>{const b=await chromium.launch({headless:true});for(const gen of[390,320]){
 const p=await b.newPage({viewport:{width:gen,height:gen===320?640:844},isMobile:true,hasTouch:true}),hata=[];p.on('pageerror',x=>hata.push(x.message+(process.env.YIGIN?x.stack:'')));
 await p.route('**/*',r=>r.request().url()==='http://oyun.test/'?r.fulfill({contentType:'text/html; charset=utf-8',body:html}):r.abort());await p.goto('http://oyun.test/');
 await p.waitForFunction(()=>typeof soKitapVitriniAc==='function'&&typeof ucEkonomiEkrani==='function'&&typeof msParti==='function');await p.waitForTimeout(1500);
 await p.evaluate(()=>{API=null;document.dispatchEvent(new Event('visibilitychange'))});await p.waitForTimeout(300);if(!olc)assert.deepEqual(hata,[],'API yokken öne dönüş');hata.length=0;
 await p.evaluate(()=>{const s=h=>new Date(Date.now()+h*36e5).toISOString();window.CAG=[];
  const kit=[...Array(1900)].map((_,i)=>({id:i+1,eser:i+1,baslik:'Kitap '+(i+1)+(i===4?' Gizli Bahçe':''),tur:'Roman',ozet:'Bir kasabanın siyasi hikâyesi.',icerik:null,yazar:'Yazar '+i%50,yayinevi:1+i%40,yayinevi_ad:'Yayınevi '+(1+i%40),durum:'yayinda',fiyat:300,stok:20,satilan:i,telif:15,olusturma:s(-i)}));
  const imza=[...Array(1400)].map((_,i)=>({id:i+1,kitap_id:1+i%1900,baslik:'K',yazar:'Y',yayinevi_ad:'P',il_ad:'İzmir',baslangic:s(-9),bitis:s(-6),durum:'bitti',satis:3,katilim:1,yerel:0}));
  API={rpc:async(f,a)=>{CAG.push([f,a]);if(f==='uc_kitap_panel')return{inceleme_saat:72,yayinevleri:[],benim_yayinevleri:[],kitaplar:kit};if(f==='kitap_rekabet')return{simdi:s(0),hafta:{no:1,bit:s(20)},haftalik:[{kitap_id:5,sira:1,adet:9,ciro:1}],gecen:[],imza,imzali:[],duzenlenebilir:[],yayinevleri:[],yazarlar:[],kurallar:{}};
   if(f==='piyasa_emir')return{komisyon:12};if(f==='durum')return D.durum;if(f==='ozel_oku'){await new Promise(r=>setTimeout(r,400));return{kad:'veli',ad:'Veli',mesajlar:[],okundu_son:null}}if(f==='rozetler')return{};throw new Error('Kapalı.')}};
  D.durum={profil:{id:'x',kad:'ben',il_id:35,yetkiler:{liste:[]},cuzdan:{para:1e6},makamlar:[]},okunmamis:{},takvim:[],simdi:s(0)}});
 const cdp=await p.context().newCDPSession(p);await cdp.send('Emulation.setCPUThrottlingRate',{rate:6});
 const sure=f=>p.evaluate(async f=>{let en=0;const o=new PerformanceObserver(l=>l.getEntries().forEach(e=>en=Math.max(en,e.duration)));o.observe({entryTypes:['longtask']});await eval(f);await new Promise(r=>requestAnimationFrame(()=>setTimeout(r,300)));await new Promise(r=>setTimeout(r,300));return Math.round(en)},f);
 const t1=await sure('soKitapVitriniAc()'),t2=await sure("soKitapSekme('imza')"),t3=await sure("ucEkonomiEkrani('kitap')");console.log(gen+' px · en uzun donma (ms, yavaş telefon): Kitaplar '+t1+' · İmza '+t2+' · Yeni Ekonomi '+t3);await cdp.send('Emulation.setCPUThrottlingRate',{rate:1});
 if(olc){await p.close();continue}
 // Yeni Ekonomi: 40'ar
 const say=s=>p.locator(s).count();assert.ok(await p.getByText('Daha fazla göster (1.860 kitap daha)').or(p.getByText('Daha fazla göster (1860 kitap daha)')).count()===1);await p.evaluate(()=>ucKitapDevam());assert.equal(await p.getByText('Daha fazla göster (1820 kitap daha)').count(),1);
 // Kitaplar: 40, devam, arama bütün katalogda
 await p.evaluate(()=>soKitapSekme('vitrin'));assert.equal(await say('#soKitapKatalog .kt-satir'),40);assert.match(await p.locator('#soKitapKatalog .kt-satir h3').first().innerText(),/Kitap 1900/);if(K)await p.locator('#soKitapDevam').scrollIntoViewIfNeeded().then(()=>p.screenshot({path:K+'/kitap'+gen+'.png'}));
 await p.locator('#soKitapDevam').click();assert.equal(await say('#soKitapKatalog .kt-satir'),80);assert.match(await p.locator('#soKitapKatalog .kt-satir h3').nth(40).innerText(),/Kitap 1860/);
 await p.locator('#soKitapAra').fill('gizli bah');await p.waitForTimeout(300);assert.equal(await say('#soKitapKatalog .kt-satir'),1);assert.equal(await say('#soKitapDevam'),0);assert.ok(await p.evaluate(()=>document.activeElement.id==='soKitapAra'));
 await p.locator('#soKitapAra').fill('yokböyle');await p.waitForTimeout(300);assert.equal(await p.locator('#soKitapAraBos').isVisible(),true);await p.locator('#soKitapAra').fill('');await p.waitForTimeout(300);assert.equal(await say('#soKitapKatalog .kt-satir'),40);assert.equal(await p.locator('#soKitapAraBos').isVisible(),false);
 await p.evaluate(()=>soKitapDetay(5));await p.waitForTimeout(200);assert.match(await p.locator('#modal').innerText(),/Gizli Bahçe/);await p.evaluate(()=>modalKapat());
 assert.ok(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1),'yana taşma');
 // özel mesaj açılırken çık; bağımsız vekiller
 await p.evaluate(async()=>{const s=ozelEkrani('veli');await new Promise(r=>setTimeout(r,100));soKitapSekme('vitrin');await s});await p.waitForTimeout(300);
 await p.evaluate(()=>{const g=toast;window.YAZI=[];toast=(m,h)=>{YAZI.push(m);return g(m,h)};D._piyasa={cuzdan:50000,varliklar:[{kod:'USD',ad:'Dolar',fiyat:40,deger:0}]};piyasaEmir('USD','al')});await p.locator('#pTutar').fill('5');await p.locator('#pOk').click();await p.locator('#pTutar').fill('1000');await p.locator('#pOk').click();await p.waitForTimeout(400);assert.deepEqual(await p.evaluate(()=>YAZI.slice(0,2).map(x=>x.slice(0,18))),['Tutar 100 ₺ ile ku','Alış gerçekleşti. ']);
 await p.evaluate(()=>{msParti('bagimsiz')});await p.waitForTimeout(300);assert.deepEqual(hata,[],'çökme: '+hata.join(' | '));
 await p.close()}
 // borsa: kaynakta tanımsız bildir kalmadı
 assert.ok(olc||!/(^|[^.\w])bildir\(/.test(fs.readFileSync(path.join(__dirname,'../www/piyasa.js'),'utf8')));console.log('hata_duzeltme_arayuz TAMAM');process.exit()})().catch(x=>{console.error(x);process.exit(1)});
