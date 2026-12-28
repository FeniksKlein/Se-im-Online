// 29.12.2026 · Oda dolmadan başlatma sorusu ve "kuran yanlışlıkla düşmez" (yerel "kht": kiraathane_taklit + … + alti_oyun + 20261229_salon_oda_kuran). node test/oda_baslat_arayuz.js [klasör]
const {kur}=require('./salon_duzen'),assert=require('assert/strict');
(async()=>{const T=await kur(process.argv[2],"update oyun.kht_ayar set acik=true,salon=true,oyunlar='{tavla,duvar,manset,tercuman,muhur,satranc,dama,amiral,adam,ansik,halk,kafa,kostebek,isim,blof}'","truncate oyun.po_oda cascade","delete from oyun.kht_tercih","delete from oyun.istemci_eski","update oyun.kht_masa set durum='iptal' where durum in ('bekliyor','oyunda')","update oyun.profiller set son_gorulme=oyun.simdi(),susturma_bitis=null","insert into oyun.profiller(kad,ad_soyad,il_id) select 'ek'||g,'Deneme '||g,35 from generate_series(1,6) g on conflict (kad) do nothing");const{ac,foto,bek,havuz,U}=T;
 const A=await ac('FeniksKlein',{width:390,height:844}),Y=await ac('ayse',{width:320,height:568}),V=await ac('veli',{width:390,height:700});
 for(const p of[A,Y,V])await p.evaluate(()=>{for(const o of['isim','kostebek','ansik'])localStorage.setItem('yo-ogr-'+o,'1');window.kk=()=>{for(const i of['ogrenEv','yeniOyunEv','partiEv','salonEv']){const e=document.getElementById(i);if(e)return e.shadowRoot}return document}});
 const q=(p,s)=>p.evaluate(s=>{const e=kk().querySelector(s);if(!e)throw Error('yok: '+s+' | '+kk().getElementById('yer').innerText.slice(0,300));if(e.disabled)throw Error('kapalı: '+s);e.click()},s),perde=p=>p.evaluate(()=>kk().getElementById('perde').innerText),biti=(p,f,a)=>p.waitForFunction(f,a,{timeout:9000}),sql=async(s,a)=>(await havuz.query(s,a)).rows[0],oda=()=>sql('select id,durum,sahip,(select count(*)::int from oyun.po_uye u where u.oda_id=o.id) n from oyun.po_oda o order by id desc limit 1');
 const otur=async(p,o)=>{await p.evaluate(o=>{SALON.kapat();SALON.ac(o)},o);await p.waitForFunction(()=>kk().querySelector("[data-i=phemen]"),null,{timeout:20000});await q(p,"[data-i=phemen]");await bek(p)};
 // iki kişi: sorulur; üçüncü gelince sayı tazelenir
 await otur(A,'isim');await otur(Y,'isim');await biti(A,()=>/2 \/ 8/.test(kk().getElementById('yer').innerText));
 await q(A,'[data-i=pbasla]');await bek(A,300);assert.match(await perde(A),/8 kişiden 2'si geldi/);assert.equal((await oda()).durum,'bekliyor');
 await otur(V,'isim');await biti(A,()=>/8 kişiden 3'ü geldi/.test(kk().getElementById('perde').innerText));await foto(A,'soru_390');
 await q(A,'[data-i=perdeK]');await bek(A,200);assert.equal(await perde(A),'');assert.equal((await oda()).durum,'bekliyor');
 // kuran başka oyunlara dokunur: yerinde kalır
 const id=(await oda()).id;for(const f of["po_hemen('kostebek')","stc_hemen(5)","ikm_hemen('dama',5)","kht_hemen(3)"]){const c=await havuz.connect();let m='geçti';try{await c.query('begin');await c.query("select set_config('t.u',$1,true)",[U.FeniksKlein.id]);await c.query('select public.'+f)}catch(e){m=e.message}finally{await c.query('rollback');c.release()}assert.match(m,/Kurduğun odada seni bekleyen oyuncular var/,f)}
 assert.equal((await sql('select count(*)::int n from oyun.po_uye where oda_id=$1 and user_id=$2',[id,U.FeniksKlein.id])).n,1);
 // kuran gerçekten çıkar: sahiplik ilk gelene (Ayşe) geçer; küçük ekranda soru
 await q(A,'[data-i=pkalk]');await bek(A);assert.equal((await oda()).sahip,U.ayse.id);await biti(Y,()=>{const b=kk().querySelector('[data-i=pbasla]');return b&&!b.disabled});
 await q(Y,'[data-i=pbasla]');await bek(Y,300);assert.match(await perde(Y),/8 kişiden 2'si geldi/);await foto(Y,'soru_320');
 const tas=await Y.evaluate(()=>[...kk().querySelectorAll('.kagit button')].filter(b=>{const r=b.getBoundingClientRect();return r.left<0||r.right>innerWidth||r.bottom>innerHeight||r.height<44}).length);assert.equal(tas,0,'küçük ekranda taşma');
 await q(Y,'[data-i=pbasla2]');for(const p of[Y,V])await biti(p,()=>YOY.acikMi()&&YOY._().J&&YOY._().J.durum==='oyunda');
 // oda dolunca açık soru kapanır, dolu oda sormadan başlar, sekizi de oyundadır
 await havuz.query('delete from oyun.po_oda');for(const p of[A,Y,V])await p.evaluate(()=>{YOY.kapat();SALON.kapat()});await otur(A,'isim');await otur(Y,'isim');await biti(A,()=>/2 \/ 8/.test(kk().getElementById('yer').innerText));await q(A,'[data-i=pbasla]');
 for(let g=1;g<=6;g++)await havuz.query('select oyun.po_otur(o,p.id) from oyun.po_oda o,oyun.profiller p where p.kad=$1',['ek'+g]);await A.evaluate(()=>__sin());await biti(A,()=>/8 \/ 8/.test(kk().getElementById('yer').innerText)&&!kk().getElementById('perde').innerText);
 await q(A,'[data-i=pbasla]');for(const p of[A,Y])await biti(p,()=>YOY.acikMi()&&YOY._().J&&YOY._().J.uyeler.length===8&&YOY._().J.durum==='oyunda');
 // yalnız bilgisayarlarla: sorulmaz
 await havuz.query('delete from oyun.po_oda');await A.evaluate(()=>{YOY.kapat();SALON.kapat()});await otur(A,'tercuman');for(let i=0;i<2;i++){await q(A,'[data-i=pbot][data-v="1"]');await bek(A,400)}await q(A,'[data-i=pbasla]');await biti(A,()=>PRT.acikMi()&&PRT._().J&&PRT._().J.durum==='oyunda');
 await havuz.query('delete from oyun.po_oda');await T.bitir()})().catch(e=>{console.error(e);process.exit(1)});
