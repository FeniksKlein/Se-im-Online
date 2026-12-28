// 28.12.2026 · Tek Mühür sunucu sınaması (yerel "kht"): görünürlük, gizlilik, kurallar, cihaz, en küçük tek sayı, tur dönümü, yük
const {Pool}=require('pg'),assert=require('assert/strict');const h=new Pool({host:'/tmp',user:'postgres',database:'kht',max:30});
(async()=>{const q=async(s,a)=>(await h.query(s,a)).rows;await h.query("delete from oyun.profiller where kad like 'o%';delete from oyun.tmh_tur;delete from oyun.oturumlar;delete from oyun.kht_deneme;update oyun.kht_ayar set acik=true,salon=true,oyunlar='{tavla,duvar,manset,tercuman}';select oyun.tmh_tick()");
 await h.query("insert into oyun.profiller(kad,ad_soyad,il_id) select 'o'||g,'Oyuncu '||g,1 from generate_series(1,1000) g");const U=Object.fromEntries((await q('select kad,id from oyun.profiller')).map(r=>[r.kad,r.id]));
 const c=async(k,f,a={})=>{const x=await h.connect();try{await x.query('begin');await x.query("select set_config('t.u',$1,true)",[U[k]]);const n=Object.keys(a),r=await x.query(`select public.${f}(${n.map((z,i)=>z+'=>$'+(i+1)).join(',')}) v`,n.map(z=>a[z]));await x.query('commit');return r.rows[0].v}catch(e){await x.query('rollback');throw e}finally{x.release()}},hata=(p,re)=>assert.rejects(p,e=>{assert.match(e.message,re);return true});
 const tur=async()=>(await q("select id from oyun.tmh_tur where durum='acik'"))[0].id,bas=(k,s,t)=>c(k,'tmh_bas',{p_tur:t,p_sayi:s}),bitir=async()=>{await h.query("update oyun.tmh_tur set bitis=clock_timestamp()-interval '1 second' where durum='acik'");await h.query('select oyun.tmh_tick()')};
 // kapalıyken yalnız deneme listesi; eski telefon görmez; öteki oyunlar yerinde
 assert.deepEqual((await c('ayse','kht_salon')).oyunlar,['tavla','duvar','manset','tercuman']);await hata(c('ayse','tmh_durum'),/kapalı/);await hata(bas('ayse',5,1),/kapalı/);
 await h.query("insert into oyun.kht_deneme(user_id,sahip) values($1,true)",[U.FeniksKlein]);assert.ok((await c('FeniksKlein','kht_salon')).oyunlar.includes('muhur'));await h.query('delete from oyun.kht_deneme');
 await h.query("update oyun.kht_ayar set oyunlar=oyunlar||'{muhur}'");assert.deepEqual((await c('ayse','kht_salon')).oyunlar,['tavla','duvar','manset','tercuman','muhur']);await h.query('insert into oyun.istemci_eski values($1)',[U.veli]);assert.deepEqual((await c('veli','kht_salon')).oyunlar,['tavla']);await h.query('delete from oyun.istemci_eski');
 // bitiş hep Türkiye 21.00
 for(const[t,b]of[['2026-12-28 12:00+03','2026-12-28 21:00+03'],['2026-12-28 21:00+03','2026-12-29 21:00+03'],['2026-12-28 20:59:59+03','2026-12-28 21:00+03'],['2026-12-31 23:30+03','2027-01-01 21:00+03'],['2027-01-01 01:30+03','2027-01-01 21:00+03']])assert.equal((await q('select oyun.tmh_bitis($1::timestamptz)=$2::timestamptz v',[t,b]))[0].v,true,t);
 // kurallar
 let T=await tur(),d=await c('ayse','tmh_durum');assert.equal(d.tur,T);assert.equal(d.benim,null);assert.equal(d.son,null);assert.ok(d.sn>0&&d.sn<=86400);
 for(const s of[0,-1,1000,null])await hata(bas('ayse',s,T),/arasında/);await hata(bas('ayse',5,T+1),/kapandı/);d=await bas('ayse',3,T);assert.equal(d.benim,3);assert.equal(d.kisi,1);await hata(bas('ayse',4,T),/zaten/);
 // başkasının sayısı hiçbir çağrıda görünmez
 d=await c('veli','tmh_durum');assert.deepEqual(Object.keys(d).sort(),['benim','enb','kisi','saat','sn','son','tur']);assert.equal(d.benim,null);assert.equal((await c('veli','kht_salon')).sayilar.muhur,1);
 for(const r of['anon','authenticated'])for(const t of['tmh_muhur','tmh_tur','tmh_ayar'])assert.equal((await q(`select has_table_privilege('${r}','oyun.${t}','select') v`))[0].v,false);assert.equal((await q("select has_function_privilege('anon','public.tmh_durum()','execute') v"))[0].v,false);
 // cihaz: aynı telefondan ikinci hesap basamaz; yönetimin onayladığı basar
 await h.query("insert into oyun.oturumlar values($1,'x'),($2,'x'),($3,'x')",[U.ayse,U.veli,U.can]);await hata(bas('veli',7,T),/Bu cihazdan/);await h.query('insert into oyun.hesap_onay values($1)',[U.can]);await bas('can',3,T);await h.query('delete from oyun.hesap_onay;');await h.query('delete from oyun.oturumlar');
 // 1:2 kişi, 2:engelli tek, 3:2 kişi, 5:tek → 5 kazanır
 await bas('o1',1,T);await bas('o2',1,T);await bas('o3',2,T);await bas('o4',5,T);await bas('o5',9,T);await h.query("update oyun.profiller set yasakli=true where kad='o3'");
 await h.query('select oyun.tmh_tick()');assert.equal(await tur(),T,'süre dolmadan kapanmaz');await h.query("update oyun.tmh_tur set bitis=clock_timestamp() where durum='acik'");await hata(bas('o6',4,T),/kapandı/);assert.equal((await c('o6','tmh_durum')).sn,0);await Promise.all([1,2,3,4].map(()=>h.query('select oyun.tmh_tick()')));
 d=await c('veli','tmh_durum');assert.deepEqual(d.son,{tur:T,ad:'Oyuncu 4',sayi:5});assert.notEqual(d.tur,T);assert.equal(d.kisi,0);assert.equal(d.benim,null);assert.equal((await q("select count(*)::int n from oyun.tmh_tur where durum='acik'"))[0].n,1);await h.query("update oyun.profiller set yasakli=false");
 // tek kalan yok; hiç kimse yok; kazanan hesabını silmiş
 T=await tur();await bas('o1',1,T);await bas('o2',1,T);await bitir();d=await c('veli','tmh_durum');assert.equal(d.son.sayi,null);assert.equal(d.son.ad,null);await bitir();assert.equal((await c('veli','tmh_durum')).son.sayi,null);
 T=await tur();await bas('o7',8,T);await bitir();await h.query("delete from oyun.profiller where kad='o7'");assert.deepEqual((await c('veli','tmh_durum')).son,{tur:T,ad:'Ayrılan oyuncu',sayi:8});
 // ödül ve bildirim yok
 assert.equal((await q('select count(*)::int n from oyun.bildirim_t'))[0].n,0);
 // 900 oyuncu aynı anda basar, aralarında tur biter; rastgele sayılarla sonuç elle hesapla aynı
 T=await tur();const s={},t0=performance.now();const l=[...Array(990)].map((_,i)=>'o'+(i+8));let gec=0;await Promise.all(l.map(async(k,i)=>{const n=1+Math.floor(Math.random()**2*300);if(i===700)await bitir();try{await bas(k,n,T);(s[n]=s[n]||[]).push(k)}catch(e){assert.match(e.message,/kapandı/);gec++}}));const ms=performance.now()-t0;
 const n=Object.keys(s).map(Number).sort((a,b)=>a-b).find(x=>s[x].length===1);d=await c('veli','tmh_durum');assert.equal(d.son.tur,T);assert.equal(d.son.sayi,n??null);if(n)assert.equal(d.son.ad,'Oyuncu '+s[n][0].slice(1));console.log('990 eşzamanlı',Math.round(ms)+' ms, geç kalan',gec,', kazanan sayı',n);
 const t1=performance.now();for(let i=0;i<200;i++)await c('veli','tmh_durum');console.log('durum ort.',((performance.now()-t1)/200).toFixed(2)+' ms');
 await h.query("delete from oyun.profiller where kad like 'o%';delete from oyun.tmh_tur;select oyun.tmh_tick()");console.log('Tek Mühür sunucu: TAMAM');await h.end()})().catch(e=>{console.error('HATA',e);process.exit(1)});
