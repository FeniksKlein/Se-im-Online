// 28.12.2026 · Tek Mühür uçtan uca (gerçek SQL + derlenmiş oyun): kart → sayı → basılı tut → bekleme → kazanan → yeni tur
// kiraathane_taklit + kiraathane + oyun_salonu + buyuk_duvar + parti_oyunlari + tek_muhur SQL'leri kurulu yerel "kht" · node test/tek_muhur_arayuz.js [klasör]
const D=require('./salon_duzen.js'),assert=require('assert/strict');
(async()=>{const T=await D.kur(process.argv[2],"update oyun.kht_ayar set salon=true,acik=true,oyunlar='{tavla,duvar,manset,tercuman,muhur}';delete from oyun.tmh_tur;delete from oyun.oturumlar;delete from oyun.para_t;insert into oyun.tmh_tur(gun,baslama,bitis,ilan) values(current_date,now(),now()+interval '9 hours',now()+interval '9 hours 15 minutes')"),{ac,foto,bek,havuz}=T;
 const a=await ac('ayse',{width:390,height:844}),v=await ac('veli',{width:320,height:568},true),c=await ac('can',{width:430,height:932});
 const basili=async(p,ms)=>{const b=await p.locator('#mb').boundingBox();await p.mouse.move(b.x+b.width/2,b.y+b.height/2);await p.mouse.down();await bek(p,ms);await p.mouse.up()},yaz=async(p,s)=>{for(const n of s)await p.locator(`[data-n="${n}"]`).click()},say=p=>p.evaluate(()=>TMH._().K.$('say').textContent),ek=p=>p.evaluate(()=>TMH._().ek);
 for(const p of[a,v,c]){await p.evaluate(()=>KHT.ozet());await p.evaluate(()=>SALON.ac());await bek(p,1200)}
 assert.equal(await a.locator('.oy.acik').count(),5);assert.equal(await a.locator('.oy').first().getAttribute('data-o'),'muhur');await foto(a,'m0_salon');await foto(v,'m0_salon320');
 for(const p of[a,v,c]){await p.locator('[data-o=muhur]').click();await bek(p,1200);assert.equal(await ek(p),'sec')}
 // tuşlar: 0 ile başlamaz, 999'u geçmez, silme
 assert.equal(await a.locator('#mb').isDisabled(),true);await yaz(a,'0');assert.equal(await say(a),'?');await yaz(a,'1478');assert.equal(await say(a),'147');await yaz(a,'s');assert.equal(await say(a),'14');await yaz(a,'t');assert.equal(await say(a),'?');await yaz(a,'7');await foto(a,'m1_sec');
 // kısa dokunuş basmaz, basılı tutunca mühürler
 await basili(a,200);await bek(a,400);assert.equal(await ek(a),'sec');assert.match(await a.locator('#muhurEv #tst').innerText(),/basılı tut/);assert.equal(T.cagri.tmh_bas,undefined);
 await basili(a,1100);await bek(a,1200);assert.equal(await ek(a),'bekle');assert.equal(await say(a),'7');assert.match(await a.locator('#alt').innerText(),/22\.00’de[\s\S]*09:1\d:\d\d[\s\S]*Bugün 1 mühür/);await foto(a,'m2_bekle');
 await yaz(v,'312');await foto(v,'m3_320');await basili(v,1200);await bek(v,1800);assert.equal(await ek(v),'bekle');await foto(v,'m4_320bekle');
 // aynı cihaz: hata yazar, mühür izi silinir, seçim ekranı durur
 await havuz.query('insert into oyun.oturumlar values($1,$3),($2,$3)',[T.U.ayse.id,T.U.can.id,'x']);await yaz(c,'9');await basili(c,1100);await bek(c,1000);assert.equal(await ek(c),'sec');assert.match(await c.locator('#muhurEv #tst').innerText(),/Bu cihazdan/);assert.equal(await c.evaluate(()=>TMH._().K.$('iz').className),'');await havuz.query('delete from oyun.oturumlar');
 // tur biter: açık ekran kendiliğinden kazananı gösterir
 await a.locator('#muhurEv [data-i=kural]').click();await bek(a,300);await foto(a,'m5_kural');await a.locator('#muhurEv .kagit [data-i=perdeK]').click();
 const uyan=async()=>{for(const p of[a,v,c])await p.evaluate(()=>document.dispatchEvent(new Event('visibilitychange')))},bekleE=(p,e)=>p.waitForFunction(e=>TMH._().ek===e,e,{timeout:15000}),YENI="insert into oyun.tmh_tur(gun,baslama,bitis,ilan) values(current_date,now(),now()+interval '9 hours',now()+interval '9 hours 15 minutes')";
 // 21.45: tahmin kapanır; basan da basmayan da bekleme ekranına düşer
 const kapat=async()=>{await havuz.query("update oyun.tmh_tur set bitis=clock_timestamp()+interval '1 second',ilan=clock_timestamp()+interval '15 minutes' where durum='acik'");await uyan()};
 await yaz(c,'t');await kapat();await bekleE(c,'bekle');await bek(a,9500);assert.match(await a.locator('#alt').innerText(),/Tahminler kapandı, kazanan 22\.00’de[\s\S]*00:14:\d\d/);assert.match(await c.evaluate(()=>TMH._().K.$('ust1').textContent),/mühür basmadın/);await foto(a,'m5b_kapali');await foto(c,'m5c_basmayan');
 // 22.00: kendiliğinden ilan, ödül kazananın ekranında
 const ilan=async()=>{await havuz.query("update oyun.tmh_tur set ilan=clock_timestamp()+interval '1 second' where durum='acik'");await uyan();await bek(a,1500);await havuz.query('select oyun.tmh_tick()')};
 await ilan();for(const p of[a,v,c])await bekleE(p,'sonuc');await bek(v,3500);
 for(const p of[a,v,c]){assert.equal(await p.evaluate(()=>TMH._().K.$('adi').textContent),'Ayşe Deneme');assert.equal(await say(p),'7');assert.equal(await p.evaluate(()=>TMH._().K.$('odl').textContent),'50.000 ₺ kazandı');assert.match(await p.locator('#alt').innerText(),/Yeni tur 00\.00’da/)}
 assert.match(await a.locator('#alt').innerText(),/Kazandın! 50\.000 ₺/);assert.doesNotMatch(await v.locator('#alt').innerText(),/Kazandın/);assert.equal((await havuz.query('select count(*)::int n from oyun.para_t')).rows[0].n,1);await foto(a,'m6_kazanan');await foto(v,'m6_320');
 // 00.00: yeni tur kendiliğinden açılır, tahminler sıfırdan
 const yeni=async()=>{await havuz.query('update oyun.tmh_tur set gun=gun-1000');await havuz.query(YENI);await uyan()};await yeni();await bekleE(a,'sec');assert.equal(await say(a),'?');assert.equal(await a.evaluate(()=>TMH._().K.$('odl').textContent),'');
 // bir kez görülen sonuç yeniden çıkmaz; bekleme ekranından bakılır
 await a.evaluate(()=>TMH.geri());assert.equal(await a.evaluate(()=>SALON.acikMi()&&!TMH.acikMi()),true);await bek(a,900);await a.locator('[data-o=muhur]').click();await bek(a,900);assert.equal(await ek(a),'sec');await yaz(a,'5');await basili(a,1100);await bek(a,1200);await a.locator('[data-i=son]').click();await bek(a,300);assert.equal(await say(a),'7');await a.locator('[data-i=devam]').click();assert.equal(await say(a),'5');
 // kazanansız gün
 await havuz.query("insert into oyun.tmh_muhur(tur_id,user_id,sayi) select id,$1,5 from oyun.tmh_tur where durum='acik'",[T.U.can.id]);await kapat();await bek(a,1200);await ilan();await bekleE(a,'sonuc');await bek(a,300);assert.equal(await a.evaluate(()=>TMH._().K.$('adi').textContent),'Kazanan yok');await foto(a,'m7_yok');
 // bağlantı kopunca ekran durur
 await a.evaluate(()=>{window.__e=API.rpc;API.rpc=()=>Promise.reject(Object.assign(new Error('Failed to fetch'),{gecici:true}));document.dispatchEvent(new Event('visibilitychange'))});await bek(a,500);assert.equal(await a.locator('#muhurEv #kop').isVisible(),true);await a.evaluate(()=>{API.rpc=window.__e;window.dispatchEvent(new Event('online'))});await bek(a,900);assert.equal(await a.locator('#muhurEv #kop').isVisible(),false);
 for(const p of[a,v,c])assert.ok(await p.evaluate(()=>{const y=TMH._().K.$('yer'),b=TMH._().K.$('alt').getBoundingClientRect();return y.scrollWidth<=y.clientWidth+1&&b.bottom<=innerHeight+1}),'taşma');
 await a.evaluate(()=>{TMH.geri();SALON.geri()});assert.equal(await a.evaluate(()=>!SALON.acikMi()&&!TMH.acikMi()&&document.documentElement.style.overflow===''),true);await T.bitir()})().catch(e=>{console.error('HATA',e);process.exit(1)});
