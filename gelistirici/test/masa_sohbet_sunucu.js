// 30.12.2026 · Masada yazışma, sunucu sınaması (yerel "kht", test/kht_kur.sh). Kim yazar, kim görür, kim göremez. node test/masa_sohbet_sunucu.js
const {Pool}=require('pg'),assert=require('assert/strict');const h=new Pool({host:'/tmp',user:'postgres',database:'kht',max:10});
(async()=>{await h.query("update oyun.kht_ayar set acik=true,salon=true,seyirci=true,masa_yazi=true,oyunlar='{tavla,okey,okey101}'");await h.query('delete from oyun.istemci_eski');await h.query('truncate oyun.po_oda,oyun.osk cascade');await h.query("insert into oyun.profiller(kad,ad_soyad,il_id) select 'ms'||g,'Sohbetçi '||g,34 from generate_series(1,6) g on conflict do nothing");await h.query('update oyun.profiller set susturma_bitis=null');
 const U=Object.fromEntries((await h.query('select kad,id from oyun.profiller')).rows.map(r=>[r.kad,r.id]));
 const c=async(k,f,a={})=>{const x=await h.connect();try{await x.query('begin');await x.query("select set_config('t.u',$1,true)",[U[k]]);const n=Object.keys(a),r=await x.query(`select public.${f}(${n.map((q,i)=>q+'=>$'+(i+1)).join(',')}) v`,n.map(q=>a[q]&&typeof a[q]==='object'?JSON.stringify(a[q]):a[q]));await x.query('commit');return r.rows[0].v}catch(e){await x.query('rollback');throw e}finally{x.release()}},hata=(p,re)=>assert.rejects(p,e=>{assert.match(e.message,re);return true}),esk=()=>h.query("update oyun.po_seyirci set zaman=zaman-interval '2 minutes'");
 const y=(k,m)=>c(k,'po_masa_yaz',{p_oda:id,p_metin:m}),oku=k=>c(k,'po_oda',{p_oda:id});
 for(const oyun of['okey101','okey']){const o=await c('ms1','ok_oda_ac',{p_oyun:oyun,p_ayar:{}});var id=o.id;await hata(y('ms1','erken'),/bitti/);await c('ms2','po_katil',{p_oda:id});let j=await c('ms1','po_basla',{p_oda:id});assert.deepEqual(j.yazi,[]);
  await y('ms1','  kolay   gelsin ');j=await oku('ms2');assert.equal(j.yazi.length,1);assert.equal(j.yazi[0].m,'kolay gelsin');assert.equal(j.yazi[0].kad,'ms1');assert.equal(j.yazi[0].k,(await oku('ms1')).ben);
  // seyirci: masadakileri görmez, masaya yazamaz; masadakiler de onu görmez
  j=await oku('ms3');assert.equal(j.ben,null);assert.ok(!('yazi'in j)||j.yazi==null);assert.ok(!JSON.stringify(j).includes('kolay gelsin'),'seyirciye sızdı');await hata(y('ms3','ben de'),/yalnız oynayanlar/);await c('ms3','po_seyirci_yaz',{p_oda:id,p_metin:'elinde okey var'});assert.ok(!JSON.stringify(await oku('ms1')).includes('elinde okey'),'oyuncuya sızdı');assert.equal((await oku('ms3')).seyirci.length,1);
  await hata(y('ms1','hemen bir daha'),/hızlı/);await esk();await hata(y('ms1','   '),/./);await hata(y('ms1','orospu çocuğu'),/yasak/);assert.equal((await oku('ms1')).yazi.length,1);
  await y('ms1','<b>x</b>'+'a'.repeat(300)).catch(e=>assert.match(e.message,/./));await esk();
  for(let i=0;i<10;i++){await y('ms2','yazı '+i);await h.query("update oyun.po_seyirci set zaman=zaman-interval '4 seconds' where user_id=$1",[U.ms2])}await hata(y('ms2','on birinci'),/hızlı/);await esk();
  // şikâyet: moderatöre yalnız masadakilerin yazısı bağlam olarak gider; gizlenen yazı masadan kalkar
  j=await oku('ms2');const m=j.yazi[0].id;await c('ms2','salon_sikayet_et',{p_oda:id,p_tur:null,p_adim:null,p_koltuk:null,p_neden:'kufur',p_seyirci:m});const q=(await h.query('select * from oyun.osk where oda_id=$1',[id])).rows[0];assert.match(q.yer,/masadaki yazışma/);assert.ok(!JSON.stringify(q.baglam).includes('elinde okey'));await hata(c('ms1','salon_sikayet_et',{p_oda:id,p_tur:null,p_adim:null,p_koltuk:null,p_neden:'kufur',p_seyirci:m}),/Kendini/);
  await h.query('select oyun.osk_gizle(k,true) from oyun.osk k where id=$1',[q.id]);assert.ok(!(await oku('ms2')).yazi.some(x=>x.id===m));
  // susturulan yazamaz, engellenenin yazısı engelleyene gelmez
  await h.query("update oyun.profiller set susturma_bitis=oyun.simdi()+interval '1 hour' where kad='ms1'");await hata(y('ms1','susturuldum'),/gönderemez/);await h.query('update oyun.profiller set susturma_bitis=null');
  await h.query('insert into oyun.engellemeler(engelleyen,engellenen) values($1,$2)',[U.ms1,U.ms2]);assert.ok(!(await oku('ms1')).yazi.some(x=>x.kad==='ms2'));assert.ok((await oku('ms2')).yazi.some(x=>x.kad==='ms2'));await h.query('delete from oyun.engellemeler');
  // kapatınca düğme kalkar, yazılmaz
  await h.query('update oyun.kht_ayar set masa_yazi=false');assert.equal((await oku('ms1')).yazi,null);await hata(y('ms1','kapalı'),/kapalı/);await h.query('update oyun.kht_ayar set masa_yazi=true');
  // kalkan yazamaz
  await c('ms2','po_kalk',{p_oda:id});await hata(y('ms2','kalktım'),/yalnız oynayanlar|bitti/);await c('ms1','po_kalk',{p_oda:id}).catch(()=>{})}
 // bilgisayara karşı masa
 {const j=await c('ms4','ok_tek',{p_oyun:'okey101',p_ayar:{}});id=j.id;assert.ok(j.yazi==null);await hata(y('ms4','merhaba'),/yazışma yok/)}
 console.log('TAMAM');await h.end()})().catch(e=>{console.error(e);process.exit(1)});
