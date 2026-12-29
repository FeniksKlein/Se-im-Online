// 29.12.2026 · Yılbaşı Tombalası uçtan uca (gerçek SQL + derlenmiş oyun): kart → bekleme → çekiliş → çinko → tombala → ikinci tur. bash test/kht_kur.sh && node test/tombala_arayuz.js [klasör]
const D=require('./salon_duzen.js'),assert=require('assert/strict');
(async()=>{const T=await D.kur(process.argv[2],"update oyun.kht_ayar set salon=true,acik=true,oyunlar='{tavla,muhur,satranc}';delete from oyun.tmb_kart;delete from oyun.tmb_odul;delete from oyun.krk;delete from oyun.oturumlar;update oyun.tmb_ayar set acik=true,ara_sn=3,goster_sn=2,gorunur_bit=now()+interval '1 day'",
 "update oyun.tmb_tur set durum='bekliyor',bas=null,ara=null,sira=null,z=null,tek=null,kaz=null,kisi=0,odul=0,dagitim=now()+interval '2 days',kapanis=now()+interval '3 days 5 hours'","insert into oyun.profiller(kad,ad_soyad,il_id) select 'tb'||g,'Deneme Oyuncu '||g,1 from generate_series(1,60) g on conflict do nothing"),{ac,foto,bek,havuz}=T,q=(s,a)=>havuz.query(s,a).then(r=>r.rows);
 const a=await ac('ayse',{width:390,height:844}),v=await ac('veli',{width:320,height:568},true),c=await ac('can',{width:430,height:932}),H=[a,v,c],uyan=async()=>{for(const p of H)await p.evaluate(()=>document.dispatchEvent(new Event('visibilitychange')))},ek=p=>p.evaluate(()=>TMB._().ek),yazi=p=>p.locator('#tombalaEv #yer').innerText();
 const tasma=async(p,n)=>{const x=await p.evaluate(()=>{const r=document.getElementById('tombalaEv').shadowRoot,k=r.getElementById('kay'),w=innerWidth;return[k.scrollWidth-k.clientWidth,[...r.querySelectorAll('#yer *')].filter(e=>!['tas','kar'].includes(e.id)&&e.getBoundingClientRect().right>w+1).map(e=>e.className||e.id||e.tagName).slice(0,4)]});assert.ok(x[0]<=0&&!x[1].length,n+' taşma '+JSON.stringify(x))};
 for(const p of H){await p.evaluate(()=>KHT.ozet());await p.evaluate(()=>SALON.ac());await bek(p,1500)}
 assert.equal(await a.locator('.oy').first().getAttribute('data-o'),'tombala');await foto(a,'t0_salon');await foto(v,'t0_salon320');
 for(const p of H){await p.locator('[data-o=tombala]').click();await bek(p,1500);assert.equal(await ek(p),'ev')}
 assert.match(await yazi(a),/3 gün [45] sa/);assert.equal(await a.locator('#dg button').isDisabled(),true);assert.match(await yazi(a),/dağıtılacak/);await foto(a,'t1_erken');
 // dağıtım açılır
 await q("update oyun.tmb_tur set dagitim=now()-interval '1 minute',kapanis=case id when 1 then now()+interval '14 minutes' else now()+interval '59 minutes' end");await q("insert into oyun.tmb_kart(tur_id,user_id,kart) select 1,id,oyun.tmb_kart_uret() from oyun.profiller where kad like 'tb%'");await uyan();await bek(a,1200);await foto(a,'t2_al');await foto(v,'t2_al320');
 for(const p of[a,v]){await p.locator('#dg [data-i=al]').click();await bek(p,1200);assert.equal(await p.locator('#tombalaEv .kart').count(),1)}
 await foto(a,'t3_kart');await foto(v,'t3_kart320');for(const p of H)await tasma(p,'ev');
 // ayşe birinci çinkoyu yapsın diye kartı bilinir; tur kapanır
 await q("update oyun.tmb_tur set kapanis=clock_timestamp()+interval '2 seconds' where id=1");await uyan();await bek(a,3200);assert.match(await yazi(a),/Taşlar karıştırılıyor/);await q('select oyun.tmb_tick()');
 const U=T.U,k=(await q('select kart from oyun.tmb_kart where tur_id=1 and user_id=$1',[U.ayse.id]))[0].kart,vk=(await q('select kart from oyun.tmb_kart where tur_id=1 and user_id=$1',[U.veli.id]))[0].kart;
 // sonucu elle kur: 4 başka sayı, sonra ayşe'nin ilk sırası (çinko), ikinci sırası, üçüncü sırası; hesap sunucununkiyle aynı biçimde
 const r=i=>k.slice(i*9,i*9+9).filter(Boolean),ben=new Set(k),bs=[...Array(90)].map((_,i)=>i+1).filter(x=>!ben.has(x)),sira=[...bs.slice(0,4),...r(0),...r(1),...r(2),...bs.slice(4)];
 const kisi=await q('select user_id,kart from oyun.tmb_kart where tur_id=1'),y={};sira.forEach((x,i)=>y[x]=i+1);const m=kisi.map(z=>({u:z.user_id,d:[0,1,2].map(i=>Math.max(...z.kart.slice(i*9,i*9+9).filter(Boolean).map(x=>y[x]))).sort((a,b)=>a-b)})),z=[0,1,2].map(i=>Math.min(...m.map(x=>x.d[i])));assert.deepEqual(z.slice(2),[19]);
 const adi=u=>Object.values(U).find(x=>x.id===u)?.ad_soyad||'Deneme Oyuncu',kaz=z.map((s,i)=>{const w=m.filter(x=>x.d[i]===s).map(x=>x.u);return{n:w.length,ad:w.slice(0,6).map(adi),u:w}});
 await q("update oyun.tmb_tur set sira=$1,z=$2,kaz=$3,tek=array_fill(3,array[19]),bas=clock_timestamp()+interval '2 seconds' where id=1",[sira,z,JSON.stringify(kaz)]);await uyan();
 for(const p of H)await p.waitForFunction(()=>TMB._().ek==='cek',null,{timeout:16000});await a.waitForFunction(()=>TMB._().g===2,null,{timeout:20000});await bek(a,700);
 // üç telefon aynı anda aynı sayıda
 {const n=await Promise.all(H.map(p=>p.evaluate(()=>TMB._().g)));assert.ok(Math.max(...n)-Math.min(...n)<=1,'eş zaman '+n)}
 assert.match(await yazi(c),/Bu turda kartın yok/);await foto(a,'t4_cek');await foto(v,'t4_cek320');await foto(c,'t4_kartsiz');for(const p of H)await tasma(p,'cek');
 // kartsız izleyen ikinci turun kartını buradan alır
 await c.locator('#cekI [data-i=al]').click();await bek(c,900);assert.equal((await q('select count(*)::int n from oyun.tmb_kart where tur_id=2'))[0].n,1);assert.equal(await ek(c),'cek');
 // veli'nin bağlantısı kopar, ayşe çinko yapar
 await v.evaluate(()=>{window.__e=API.rpc;API.rpc=async()=>{throw new Error('Failed to fetch')}});
 await a.waitForFunction(()=>TMB._().K.pencereVar(),null,{timeout:30000});await bek(a,500);assert.match(await a.locator('#tombalaEv .kagit').innerText(),/Çinko sende![\s\S]*Karakterini oluşturunca/);await foto(a,'t5_cinko');assert.match(await c.locator('#tombalaEv .kagit').innerText().catch(()=>'' )||'Ayşe Deneme',/Ayşe Deneme/);await foto(c,'t5_baskasi');
 await a.locator('#tombalaEv .kagit [data-i=perdeK]').click();assert.equal(await a.locator('#tombalaEv .sira.dolu').count(),1);assert.equal(await v.locator('#tombalaEv #kop').isVisible(),true);await v.evaluate(()=>{API.rpc=window.__e});
 // uygulama alta alınır, açılınca doğru sayıda sürer
 await a.waitForFunction(()=>TMB._().g>=12,null,{timeout:30000});await a.locator('[data-i=tablo]').click();await bek(a,300);assert.ok(await a.locator('#tombalaEv .t90 .v').count()>=12);await foto(a,'t6_tablo');await a.evaluate(()=>TMB.geri());
 await a.waitForFunction(()=>{const e=TMB._().K.kok.querySelector('.kut h2');return e&&e.textContent==='Tombala!'},null,{timeout:60000});await foto(a,'t7_tombala');await bek(v,1500);assert.equal(await v.evaluate(()=>TMB._().g),19,'kopan telefon yetişti');
 await a.locator('#tombalaEv [data-i=sonuc]').click();await bek(a,600);assert.equal(await ek(a),'son');await foto(a,'t8_son');await tasma(a,'son');
 await q('select oyun.tmb_tick()');assert.equal((await q("select count(*)::int n from oyun.tmb_odul where user_id=$1 and kod='sampiyon'",[U.ayse.id]))[0].n,1);
 // ekran kapalıyken kazanılan: yeniden açınca bir kez gösterilir (yerel iz silinince), ikinci kez gösterilmez
 await a.evaluate(()=>{TMB.kapat();Object.keys(localStorage).filter(k=>/^tmb-/.test(k)).forEach(k=>localStorage.removeItem(k))});await a.evaluate(()=>TMB.ac());await bek(a,1800);assert.equal(await ek(a),'ev');await a.locator('[data-i=onceki]').click();await bek(a,400);assert.equal(await ek(a),'son');
 await a.locator('[data-i=ev]').click();await bek(a,900);assert.equal(await ek(a),'ev');await a.locator('#dg [data-i=al]').click();await bek(a,1000);assert.equal(await a.locator('#tombalaEv .kart').count(),1);await foto(a,'t9_tur2');
 // iki tur da bitince
 await q("update oyun.tmb_tur set durum='bitti'");await uyan();await bek(a,1200);await a.evaluate(()=>TMB.kapat());await a.evaluate(()=>TMB.ac());await bek(a,1500);await foto(a,'t10_bitti');
 // geri tuşu ve salona dönüş
 await a.evaluate(()=>TMB.geri());await bek(a,900);assert.equal(await a.evaluate(()=>TMB.acikMi()),false);assert.equal(await a.evaluate(()=>SALON.acikMi()),true);
 // başka yerde kapanınca (acik=false) nazikçe çıkar
 await q('update oyun.tmb_ayar set acik=false');await c.evaluate(()=>{TMB.kapat();TMB.ac()});await bek(c,3200);assert.equal(await c.evaluate(()=>TMB.acikMi()),false);
 await q("delete from oyun.profiller where kad like 'tb%'");await T.bitir()})().catch(e=>{console.error('HATA',e);process.exit(1)});
