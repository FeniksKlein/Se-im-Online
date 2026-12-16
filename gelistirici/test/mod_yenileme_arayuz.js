// 16.12.2026 · Moderasyon Merkezi yenileme arayüz testi (sahte RPC; 390 px telefon + 1280 px masaüstü). Önce: node gelistirici/build/derle.js
// Çalıştır: NODE_PATH=/opt/npm-tools/node_modules node gelistirici/test/mod_yenileme_arayuz.js [ekran-klasörü]
const fs=require('fs'),path=require('path'),assert=require('assert');const {chromium}=require('playwright');
const KLASOR=process.argv[2]||'/tmp/mm_yeni';fs.mkdirSync(KLASOR,{recursive:true});
const html0=fs.readFileSync(path.join(__dirname,'../dist/index.html'),'utf8');
const simdi=new Date().toISOString(), dk=(n)=>new Date(Date.now()-n*60000).toISOString();
const TASARIM={v:1,efekt:{doku:"baski",vinyet:0.35,parlama:false},zemin:{r1:"#8d6e63",r2:"#382c28",aci:120,dop:0.44,tip:"gradyan",desen:"cizgi"},ogeler:[{h:340,t:"sekil",w:340,x:161,y:160,op:0.12,renk:"#FFFFFF",sekil:"daire"},{s:270,t:"portre",x:163,y:157,kk:8,kod:"2-13-0-0-1-0-1",kenar:"#0B1020",cerceve:"daire"},{m:"Kayzon",t:"metin",x:489,y:78,boy:197,kal:900,sig:600,font:"kurul",harf:28,hiza:"middle",renk:"#FFFFFF",buyuk:true,golge:true},{m:"GÜÇLÜ YARINLAR İÇİN",t:"metin",x:560,y:206,boy:40,kal:700,sig:600,font:"kurul",harf:3,hiza:"middle",renk:"#FFFFFF"},{h:76,t:"sekil",w:540,x:549,y:351,op:1,renk:"#FFFFFF",sekil:"serit"},{s:52,t:"amblem",x:345,y:345,id:"a_dogangunes",renk:"#8d6e63"},{m:"Kayzon",t:"metin",x:535,y:355,boy:30,kal:700,sig:430,font:"kurul",harf:22,hiza:"middle",renk:"#6a534a",golge:true},{s:118,t:"amblem",x:884,y:104,id:"a_ayyildiz",arka:"#FFFFFF",renk:"#8d6e63"}]};
const birimler=[["icerik","İçerik Masası","#e0a43a","sohbet"],["oyuncu","Oyuncu Masası","#5b8def","kimlik"],["finans","Finans Masası","#3fb67a","masak"]].map((b,i)=>({kod:b[0],ad:b[1],renk:b[2],ikon:b[3],aciklama:"",yetkiler:[],hedef:5,sira:i,uyeler:[{kad:"halilmutlu",rutbe:"bas",cevrimici:true,son_gorulme:simdi},{kad:"Eyetkin",rutbe:"moderator",cevrimici:false,son_gorulme:dk(240)}]}));
const ILLER=["Adana","Ankara","Antalya","Aydın","Bursa","Denizli","İstanbul","İzmir","Kars","Muğla","Şırnak","Trabzon"].map((ad,i)=>({kanal:"il:"+(i+1),ad,id:i+1,n:ad==="Muğla"?40:ad==="Antalya"?32:i%3===0?0:i*2,i:ad==="İstanbul"?2:0,s:i%3===0?null:dk(i*17)}));
const mesaj=(id,kanal,kanal_ad,kad,ad,metin,o)=>Object.assign({id,kanal,kanal_ad,kad,ad,metin,zaman:dk(id*3),gizli:false,isaret:[],sikayet:0,grup:false},o||{});
const R={
 durum:{simdi,profil:{kad:"ArvenTora",yonetici:true,il_id:34,yetkiler:{yonetici:true,moderator:false,liste:[]},cuzdan:{para:1e8}},okunmamis:{bildirim:0,ozel:0}},
 mod_merkez:{zaman:simdi,ben:{kad:"ArvenTora",yonetici:true,yetkiler:["kayit","sikayet","sustur","hesap_kapat","oyuncu_ara","ekonomi","coklu_hesap","duyuru","destek","para","makam","sohbet_tum"],rutbe:"moderator",birim:"icerik",birim_ad:"İçerik Masası"},birimler,
  kuyruk:{kayit:{sayi:3,en_eski:dk(45)},sikayet:{sayi:2,en_eski:dk(30)},kursu:{sayi:2,en_eski:dk(900)},medya:{sayi:1,pano:1,durdurma:0,canli:1,en_eski:dk(50)},sohbet:{sayi:660,isaretli:2},masak:{sayi:5,en_eski:dk(500)},destek:{sayi:22,en_eski:dk(300)},kutu:{sayi:22,en_eski:dk(300)},talep:{sayi:0},taleplerim:{sayi:1},coklu:{sayi:13}},
  istatistik:{bugun:4,hafta:32,sira:1,ekip:13,cevrimici:4,ekip_hafta:48},son_islemlerim:[{islem:"kayit_onay",hedef:"yeniOyuncu",zaman:dk(5)},{islem:"yk_sustur",hedef:"gürültücü",zaman:dk(50)}],kritik_uyari:0},
 mod_sohbet_nobeti:{tum_yetki:true,resmi_yetki:true,kanallar:[{kanal:"il:10",ad:"Muğla sohbeti",sayi:40}],mesajlar:Array.from({length:80},(_,i)=>mesaj(1000-i,"il:10","Muğla sohbeti","oyuncu"+(i%7),"Oyuncu "+(i%7),i===2?"HESAP VERİN HALKA HESAP VERİN":"Muğla'da bugün pazar kuruldu, belediye başkanı da geldi. "+i,i===2?{isaret:["buyuk_harf"]}:{}))},
 mod_sohbet_dizin:{zaman:simdi,tum_yetki:true,resmi_yetki:true,
  genel:[{kanal:"genel",ad:"Genel sohbet",n:8350,i:201,s:simdi},{kanal:"meclis",ad:"Meclis",n:49,i:1,s:dk(600)}],iller:ILLER,
  partiler:[{id:2,ad:"Milliyetçi Birlik Partisi",kisa:"MBP",renk:"#ef8f00",uye:247,kanallar:[{kanal:"parti:2",ad:"Parti sohbeti",n:1521,i:37,s:simdi},{kanal:"yonetim:2",ad:"Parti yönetimi",n:169,i:1,s:simdi},{kanal:"grup:2",ad:"Meclis grubu",n:111,i:0,s:simdi},{kanal:"duyuru:2",ad:"Parti duyuruları",n:7,i:3,s:dk(200)}]},
            {id:1,ad:"Cumhuriyet Yolu Partisi",kisa:"CYP",renk:"#e5574f",uye:640,kanallar:[{kanal:"parti:1",ad:"Parti sohbeti",n:900,i:4,s:simdi},{kanal:"yonetim:1",ad:"Parti yönetimi",n:60,i:0,s:simdi},{kanal:"grup:1",ad:"Meclis grubu",n:0,i:0},{kanal:"duyuru:1",ad:"Parti duyuruları",n:2,i:0,s:dk(900)}]}],
  ittifaklar:[{kanal:"ittifak:6",ad:"ATA İttifakı",n:105,i:6,s:simdi}],
  gruplar:[{kanal:"og:435",ad:"Jön Parti Bakanlar Kurulu",kurucu:"Eayy",acik:false,uye:8,n:13,i:0,s:simdi},{kanal:"og:12",ad:"Ege Tüccarları",kurucu:"tuccar35",acik:true,uye:41,n:0,i:0}],
  kurumlar:[{kanal:"kabine",ad:"Kabine",n:21,i:0,s:dk(100)},{kanal:"divan",ad:"TBMM Başkanlık Divanı",n:3,i:0,s:dk(700)},{kanal:"belediye:10",ad:"Muğla Belediyesi",n:5,i:0,s:dk(60)}]},
 mod_pano_sikayetleri:[{id:1187,baslik:"Kayzon",tasarim:TASARIM,sahip_ad:"Kayzon",yazar:"Kayzon",kapsam:"il",il:"Kars",bit:dk(-8000),tutar:12000,sayi:3,ilk:dk(50),nedenler:["Afişte rakip adaya hakaret var, kaldırılmasını istiyorum.","Yanıltıcı slogan kullanılmış."]}],
 mod_medya_akis:{liste:[{tur:"pano",id:1187,baslik:"Kayzon",metin:"x",etiket:"il",yazar:"Kayzon",kurum:"Kayzon",sahip_ad:"Kayzon",il:"Kars",bit:dk(-8000),sikayet:3,zaman:dk(15),kaldirildi:false,tasarim:TASARIM},
   {tur:"gazete_yazi",id:31,baslik:"Hükümet istifa etmeli",metin:"Uzun bir köşe yazısı metni burada yer alır ve satır kırar.",etiket:"kose",yazar:"yazarOyuncu",kurum_tur:"gazete",kurum_id:3,kurum:"Halkın Sesi",zaman:dk(25),kaldirildi:false}]},
 mod_tv_liste:{programlar:[{id:60,baslik:"Akşam Tartışması",durum:"canli",tur:"haber",bas:dk(30),izleyici:10,kanal_id:12,kanal:"Türk Tv",sunucu:"karahanlı",sahip:"İskender"}],kanallar:[{id:12,ad:"Türk Tv",sahip:"İskender",slogan:"Haberin merkezi",canli:1,planli:0}],kapali:[]},
 mod_kurum_durdurmalar:{turler:[],aktif:[],bekleyen:[],kurallar:[],kaldirilan:[]},
 admin_akis_sikayetleri:[{id:9,kad:"gürültücü",metin:"Bu paylaşım şikâyet edildi.",gizli:false,sayi:4,nedenler:["hakaret"],ilk:dk(900)}],mod_kursu_kaldirilanlar:[],
 masak_incele_liste:{kayitlar:[],acik_sayi:0,kapali_sayi:0},
 masak_liste:{yonetici:true,toplam:2,offset:0,limit:30,sayilar:{yeni:2,temiz:340,izleme:280,ihtar:14,el_koyuldu:15},tur_sayilar:{besleme_hesap:1,buyuk_havale:1},turler:{besleme_hesap:"Besleme hesap",buyuk_havale:"Büyük havale"},ayar:{masak_puan_esik:40},endeks:1,mali_sinir:{var:true},
  kayitlar:[{id:503,tur:"besleme_hesap",tur_ad:"Besleme hesap",kad:"anahesap",karsi:"yedek42",tutar:63000,aciklama:"yedek42, hiç para satın almadığı hâlde son 30 günde anahesap adlı oyuncuya 6 kez toplam 63.000 ₺ hediye etti.",zaman:dk(4000),durum:"yeni",para:210000,banka:50000,karsi_para:120,
     risk:{puan:72,seviye:"yuksek",nedenler:["iki taraf aynı internet bağlantısını kullanmış","veren hesap hiç para satın almamış; 30 günlük kazancının %158'i kadarını bu hesaba aktarmış","30 günde 63.000 ₺ tek yönlü gitmiş, geri dönüş yok"]},
     karar_oneri:{karar:"el_koy",baslik:"El koy: 38.000 ₺",tutar:38000,guven:"yüksek",gerekce:["İki hesap aynı cihazdan kullanılmış.","30 günde 63.000 ₺ tek yönlü aktarılmış, geri dönen 0 ₺.","Verenin gerçek parayla satın aldığı tutar 0 ₺. Kural: satın alınan + 25 bin ₺ serbest; aşan kısım 38.000 ₺."],adimlar:[]},bagli:["yedek42"],son_gelirler:[],gecmis:[]},
    {id:943,tur:"buyuk_havale",tur_ad:"Büyük havale",kad:"zengin",karsi:"dost",tutar:208000,aciklama:"dost, zengin adlı oyuncuya tek seferde 208.000 ₺ gönderdi.",zaman:dk(900),durum:"yeni",para:900000,banka:0,karsi_para:15000,
     risk:{puan:45,seviye:"orta",nedenler:["karşı tarafta son 30 günde el koyma kararı var"]},
     karar_oneri:{karar:"temiz",baslik:"Temiz",tutar:null,guven:"yüksek",gerekce:["Veren 300.000 ₺ değerinde parayı gerçek parayla satın almış; aktardığı 208.000 ₺ kendi parası. Kendi parasını hediye etmek serbest."],adimlar:[]},son_gelirler:[],gecmis:[]}]},
 pano_kaldir:{iade:0},pano_sikayet_kapat:{tamam:true},admin_masak_karar:{},yk_oyuncular:{toplam:0,liste:[]}
};
const KOPRU=`<script>window.__R=${JSON.stringify(R)};window.API_TEST={async rpc(fn,a){window.__son=(window.__son||[]);window.__son.push([fn,a]);if(fn==='mod_sohbet_nobeti'&&a&&a.p_once){const r=JSON.parse(JSON.stringify(__R[fn]));r.mesajlar=r.mesajlar.slice(0,5).map((m,i)=>Object.assign(m,{id:a.p_once-1-i,metin:'Eski mesaj '+i}));return r}if(fn in __R)return JSON.parse(JSON.stringify(__R[fn]));return null},async oturum(){return null},async kayit(){},async giris(){},async cikis(){}};<\/script>`;
const html=html0.replace(/<script src="https:[^"]+"><\/script>/g,'').replace('<body>','<body>'+KOPRU).replace('API = window.API_TEST || gercekApi();','API = window.API_TEST;');
(async()=>{const b=await chromium.launch();let kotu=0;
 for (const [etiket,w,h] of [['tel',390,844],['pc',1280,860]]) {
  const p=await b.newPage({viewport:{width:w,height:h},deviceScaleFactor:etiket==='tel'?2:1});
  const hatalar=[];p.on('pageerror',e=>hatalar.push(e.message));p.on('console',m=>{if(m.type()==='error'&&!/Failed to load resource|net::/.test(m.text()))hatalar.push('console:'+m.text())});
  await p.setContent(html,{waitUntil:'load'});await p.waitForTimeout(900);
  await p.evaluate(()=>{API=window.API_TEST;D.durum=__R.durum;});
  const ekran=async(ad,fn,arg)=>{await p.evaluate(()=>{if(window.SO_KESINTISIZ){SO_KESINTISIZ.eylem=Date.now();SO_KESINTISIZ.dokunus=0;}});await p.evaluate(fn,arg);await p.waitForTimeout(700);
    if(hatalar.length){kotu++;console.log('  HATA:',hatalar.splice(0));}
    const tas=await p.evaluate(()=>{const w=document.documentElement.clientWidth;return [...document.querySelectorAll('#icerik *,.modal *')].filter(x=>!x.closest('.mm-filtre,.mm-sekme,svg,.gv-cipler,.segment')&&x.getBoundingClientRect().right>w+1).slice(0,3).map(x=>x.className+'|'+x.tagName)});
    if(tas.length){kotu++;}
    await p.screenshot({path:`${KLASOR}/${etiket}_${ad}.png`,fullPage:false});console.log(etiket,ad,'taşma:',JSON.stringify(tas));};
  const yazi=()=>p.evaluate(()=>document.getElementById('icerik').innerText);
  await ekran('1_pano',()=>modMerkezi());
  let t=await yazi();
  for (const s of ['İş kuyrukları','Kürsü şikâyetleri','Medya denetimi','Bölümler','Denetim','Sohbet denetimi','MASAK','Kontrol Merkezi']) assert(t.includes(s)||t.toLocaleUpperCase('tr-TR').includes(s.toLocaleUpperCase('tr-TR')),'panoda yok: '+s);
  assert.equal(await p.evaluate(()=>document.querySelectorAll('.mm-kuy').length),9,'kuyruk sayısı (destek+kutu tek satır)');
  await p.evaluate(()=>document.getElementById('icerik').scrollTo(0,700));await p.waitForTimeout(150);await p.screenshot({path:`${KLASOR}/${etiket}_1b_pano.png`});
  // Kuyruklardan Kürsü ve Medya açılır
  await ekran('2_kursu',()=>document.querySelector('.mm-kuy[data-k="kursu"]').click());
  assert((await yazi()).includes('Bu paylaşım şikâyet edildi'),'Kürsü şikâyeti açılmadı');
  await p.evaluate(()=>modMerkezi(true));
  await ekran('3_medya_sikayet',()=>document.querySelector('.mm-kuy[data-k="medya"]').click());
  t=await yazi();assert(t.includes('3 şikâyet')&&t.includes('Afişte rakip adaya hakaret'),'pano şikâyeti yok');
  assert.equal(await p.evaluate(()=>document.querySelectorAll('.mm-pano>svg').length),1,'afiş çizilmedi');
  assert(t.includes('GÜÇLÜ YARINLAR İÇİN'),'afiş yazıları listelenmedi');
  await ekran('3b_kaldir',()=>document.querySelector('[data-psk][data-iade="1"]').click());
  await p.evaluate(()=>{document.getElementById('mdG').value='Rakip adaya hakaret içeren afiş.';document.getElementById('mdOk').click()});await p.waitForTimeout(400);
  let son=await p.evaluate(()=>__son.filter(x=>x[0]==='pano_kaldir').pop());assert(son&&son[1].p_yayin===1187&&son[1].p_iade===true,'pano_kaldir çağrılmadı');
  await ekran('4_medya_akis',()=>document.querySelector('.mm-sekme [data-s="akis"]').click());
  t=await yazi();assert(!t.includes('"doku"'),'pano hâlâ ham veri gösteriyor');assert.equal(await p.evaluate(()=>document.querySelectorAll('.mm-pano>svg').length),1);
  await ekran('5_medya_tv',()=>document.querySelector('.mm-sekme [data-s="tv"]').click());
  t=await yazi();assert(t.includes('Akşam Tartışması')&&t.includes('Yayın durdurma'),'TV sekmesi Medya içinde değil');
  await ekran('5b_tv_geri',()=>document.querySelector('.mm-sekme [data-s="sikayet"]').click());
  // Sohbet denetimi
  await p.evaluate(()=>modMerkezi(true));
  await ekran('6_iller',()=>document.querySelector('.mm-grup [data-ac="nobet"]').click());
  t=await yazi();assert(t.indexOf('Muğla')<t.indexOf('Antalya')&&t.indexOf('Antalya')<t.indexOf('Adana'),'iller hareketliliğe göre sıralı değil');
  await p.evaluate(()=>{const i=document.getElementById('mmIlAra');i.value='muğ';i.dispatchEvent(new Event('input'))});await p.waitForTimeout(150);
  assert.equal(await p.evaluate(()=>document.querySelectorAll('#mmIlL .mm-kanal').length),1,'il araması');
  await ekran('7_mugla',()=>document.querySelector('#mmIlL .mm-kanal').click());
  son=await p.evaluate(()=>__son.filter(x=>x[0]==='mod_sohbet_nobeti').pop());assert.equal(son[1].p_kanal,'il:10');
  assert.equal(await p.evaluate(()=>document.querySelectorAll('.mm-mesaj').length),80);
  await p.evaluate(()=>document.getElementById('mmNbE').click());await p.waitForTimeout(400);
  son=await p.evaluate(()=>__son.filter(x=>x[0]==='mod_sohbet_nobeti').pop());assert.equal(son[1].p_once,921,'daha eski mesajlar p_once');
  assert.equal(await p.evaluate(()=>document.querySelectorAll('.mm-mesaj').length),85);
  await ekran('7b_islem',()=>document.querySelector('.mm-mesaj').click());
  await p.evaluate(()=>modalKapat());
  await p.evaluate(()=>geriGit());await p.waitForTimeout(500);
  await ekran('8_partiler',()=>document.querySelector('#mmNbS [data-s="partiler"]').click());
  t=await yazi();assert(t.includes('MBP')&&t.includes('Meclis grubu')&&t.includes('CYP'),'parti dizini');
  await ekran('8b_parti_sohbet',()=>document.querySelector('[data-kanal="parti:2"]').click());
  son=await p.evaluate(()=>__son.filter(x=>x[0]==='mod_sohbet_nobeti').pop());assert.equal(son[1].p_kanal,'parti:2');
  assert((await yazi()).includes('Kapalı kanal'),'kapalı kanal uyarısı');
  await p.evaluate(()=>geriGit());await p.waitForTimeout(500);
  await ekran('9_gruplar',()=>document.querySelector('#mmNbS [data-s="gruplar"]').click());
  await ekran('10_kurumlar',()=>document.querySelector('#mmNbS [data-s="kurumlar"]').click());
  assert((await yazi()).includes('ATA İttifakı'));
  await ekran('11_akis',()=>document.querySelector('#mmNbS [data-s="akis"]').click());
  // MASAK karar önerisi
  await ekran('12_masak',()=>ekranAc(masakEkrani));
  t=await yazi();assert(t.includes('Karar önerisi')&&t.includes('El koy: 38.000 ₺')&&t.includes('güven: yüksek'),'karar önerisi yok');
  await p.evaluate(()=>{const k=document.querySelector('.gv-oneri');k.scrollIntoView({block:'center'})});await p.waitForTimeout(200);await p.screenshot({path:`${KLASOR}/${etiket}_12a_oneri.png`});
  await ekran('12b_oneri_uygula',()=>document.querySelector('[data-gvoneri="503"]').click());
  assert.equal(await p.evaluate(()=>document.getElementById('gvTutar').value),'38000','önerilen tutar dolmadı');
  assert((await p.evaluate(()=>document.getElementById('gvNot').value)).includes('aynı cihazdan'),'gerekçe dolmadı');
  await p.evaluate(()=>modalKapat());
  await p.evaluate(()=>document.querySelector('[data-gvoneri="943"]').click());await p.waitForTimeout(300);
  son=await p.evaluate(()=>__son.filter(x=>x[0]==='admin_masak_karar').pop());assert(son&&son[1].p_karar==='temiz'&&son[1].p_id===943,'temiz önerisi uygulanmadı');
  await p.close();
 }
 await b.close();
 if(kotu){console.log('SORUN:',kotu);process.exit(1);}
 console.log('mod_yenileme_arayuz: TAMAM');
})().catch(e=>{console.error(e);process.exit(1)});
