// Oyuncu şikâyeti: açıklama zorunlu, sunucuya gider; masada içerik görünür. Önce: node gelistirici/build/derle.js
const fs=require('fs'),path=require('path'),assert=require('assert');const {chromium}=require('playwright');
const html0=fs.readFileSync(path.join(__dirname,'../dist/index.html'),'utf8'),simdi=new Date().toISOString();
const R={durum:{simdi,profil:{kad:'Kurucu',yonetici:true,il_id:34,yetkiler:{yonetici:true,liste:[]},cuzdan:{para:1}},okunmamis:{bildirim:0,ozel:0}},
 mod_merkez:{zaman:simdi,ben:{kad:'Kurucu',yonetici:true,yetkiler:['sikayet','sustur','hesap_kapat'],rutbe:'moderator'},birimler:[],kuyruk:{},istatistik:{},son_islemlerim:[]},
 mod_ustlenmeler:{},sikayet_et:{tamam:true},
 admin_sikayetler:[{tur:'oyuncu',kayit_id:0,hedef:'deneme',sayi:1,nedenler:['taciz'],ilk:simdi,hedef_sikayet_toplam:1,icerik:'[Oyuncu şikâyeti] Şikâyet eden: ali\nAçıklama: Özelden rahatsız ediyor'}]};
const K=`<script>window.__R=${JSON.stringify(R)};window.__son=[];window.API_TEST={async rpc(f,a){__son.push([f,a]);return f in __R?JSON.parse(JSON.stringify(__R[f])):null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};</script>`;
const html=html0.replace(/<script src="https:[^"]+"><\/script>/g,'').replace('<body>',()=>'<body>'+K).replace('API = window.API_TEST || gercekApi();','API = window.API_TEST;');
(async()=>{const b=await chromium.launch();for(const w of [390,320]){const p=await b.newPage({viewport:{width:w,height:844}});const h=[];p.on('pageerror',e=>h.push(e.message));
 await p.setContent(html,{waitUntil:'load'});await p.waitForTimeout(800);await p.evaluate(()=>{API=window.API_TEST;D.durum=__R.durum;});
 await p.evaluate(()=>sikayetModal('oyuncu',null,'deneme'));await p.waitForTimeout(300);
 const g=()=>p.evaluate(()=>__son.filter(x=>x[0]==='sikayet_et').map(x=>x[1]));
 await p.evaluate(()=>document.querySelector('[data-n="taciz"]').click());assert.equal((await g()).length,0);
 await p.fill('#skAciklama','Özelden sürekli rahatsız ediyor');if(process.argv[2])await p.screenshot({path:`${process.argv[2]}/form_${w}.png`});
 await p.evaluate(()=>document.querySelector('[data-n="taciz"]').click());await p.waitForTimeout(300);
 assert.deepEqual(await g(),[{p_tur:'oyuncu',p_id:null,p_kad:'deneme',p_neden:'taciz',p_aciklama:'Özelden sürekli rahatsız ediyor'}]);
 await p.evaluate(()=>sikayetModal('mesaj',5,'deneme'));await p.waitForTimeout(200);assert.equal(await p.locator('#skAciklama').count(),0);await p.evaluate(()=>modalKapat());
 await p.evaluate(()=>ekranAc(mmSikayet));await p.waitForTimeout(900);
 const t=await p.evaluate(()=>document.querySelector('.mm-kart[data-i]').innerText);assert(t.includes('Özelden rahatsız ediyor')&&t.includes('1 gün sustur')&&!t.includes('Gizle'),t);
 if(process.argv[2])await p.screenshot({path:`${process.argv[2]}/masa_${w}.png`});assert.deepEqual(h,[]);console.log(w,'TAMAM');await p.close();}
 await b.close();})().catch(e=>{console.error(e);process.exit(1)});
