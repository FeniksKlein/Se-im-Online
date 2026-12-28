// 28.12.2026 · Büyük Duvar (r/place düzeni) sunucu sınaması (yerel "kht"): görünürlük, bekleme, kurallar, fark, büyüme, eşzamanlı boyama, görevli, ay dönümü
const {Pool}=require('pg'),assert=require('assert/strict');const h=new Pool({host:'/tmp',user:'postgres',database:'kht',max:20});
(async()=>{const q1=async(s,a)=>(await h.query(s,a)).rows[0];const U=Object.fromEntries((await h.query('select kad,id from oyun.profiller')).rows.map(r=>[r.kad,r.id]));
 const c=async(k,f,a={})=>{const x=await h.connect();try{await x.query('begin');await x.query("select set_config('t.u',$1,true)",[U[k]]);const n=Object.keys(a),r=await x.query(`select public.${f}(${n.map((q,i)=>q+'=>$'+(i+1)).join(',')}) v`,n.map(q=>a[q]));await x.query('commit');return r.rows[0].v}catch(e){await x.query('rollback');throw e}finally{x.release()}},hata=(p,re)=>assert.rejects(p,e=>{assert.match(e.message,re);return true});
 const coz=j=>Buffer.from(j.resim.replace(/\s/g,''),'base64'),sifirla=()=>h.query('update oyun.dvr_hak set hak=1');
 // kapalıyken yalnız deneme listesi görür; açıkken eski telefon görmez
 await h.query("update oyun.kht_ayar set acik=true,salon=true,oyunlar='{tavla}'");await h.query('insert into oyun.kht_deneme(user_id,sahip) values($1,true) on conflict do nothing',[U.FeniksKlein]);
 assert.deepEqual((await c('ayse','kht_salon')).oyunlar,['tavla']);assert.deepEqual((await c('FeniksKlein','kht_salon')).oyunlar,['tavla','duvar']);
 for(const[f,a]of[['dvr_ac_ekran',{}],['dvr_fark',{p_duvar:1,p_son:0}],['dvr_boya',{p_duvar:1,p_x:1,p_y:1,p_renk:1}],['dvr_kim',{p_duvar:1,p_x:1,p_y:1}],['dvr_sira',{p_duvar:1}],['dvr_muze',{}],['dvr_sil',{p_x:1,p_y:1,p_en:1,p_boy:1}]])await hata(c('ayse',f,a),/şu an kapalı/);
 await c('FeniksKlein','dvr_ac_ekran');await h.query("update oyun.kht_ayar set oyunlar='{tavla,duvar}'");await h.query('insert into oyun.istemci_eski values($1)',[U.veli]);
 assert.deepEqual((await c('ayse','kht_salon')).oyunlar,['tavla','duvar']);assert.deepEqual((await c('veli','kht_salon')).oyunlar,['tavla'],'eski telefona bildirilmez');await h.query('delete from oyun.istemci_eski');
 // boş beyaz tuval, 5 dakikada 1 kare, birikmez
 let d=await c('ayse','dvr_ac_ekran');const W=d.id;assert.equal(d.en,150);assert.equal(coz(d).length,22500);assert.ok(coz(d).every(v=>v===0));assert.deepEqual([d.hakkim.hak,d.hakkim.en,d.hakkim.dk],[1,1,5]);
 let r=await c('ayse','dvr_boya',{p_duvar:W,p_x:149,p_y:149,p_renk:5});assert.equal(r.hakkim.hak,0);assert.ok(r.hakkim.dolum>298&&r.hakkim.dolum<=300);await hata(c('ayse','dvr_boya',{p_duvar:W,p_x:3,p_y:5,p_renk:5}),/5 dakika beklemen/);
 await h.query("update oyun.dvr_hak set zaman=zaman-interval '3 hours' where user_id=$1",[U.ayse]);assert.equal((await c('ayse','dvr_ac_ekran')).hakkim.hak,1,'birikmez');
 await hata(c('ayse','dvr_boya',{p_duvar:W,p_x:149,p_y:149,p_renk:5}),/zaten bu renkte/);await hata(c('ayse','dvr_boya',{p_duvar:W,p_x:0,p_y:0,p_renk:1}),/zaten bu renkte/);for(const[x,y,q]of[[150,0,1],[-1,0,1],[0,150,1],[0,0,0],[0,0,17],[0,0,null]])await hata(c('ayse','dvr_boya',{p_duvar:W,p_x:x,p_y:y,p_renk:q}),/boyanamaz/);
 r=await c('ayse','dvr_boya',{p_duvar:W,p_x:3,p_y:4,p_renk:5});assert.equal(r.benim,2);assert.ok(r.hakkim.dolum>298,'süre boyadığı anda başlar');
 let f=await c('veli','dvr_fark',{p_duvar:W,p_son:d.son});assert.equal(f.en,150);const say=(k,x,y)=>{for(let i=0;i<k.length;i+=3)if(k[i]===x&&k[i+1]===y)return k[i+2]};assert.equal(say(f.k,3,4),5);assert.equal(f.akis[0].kad,'ayse');assert.equal((await c('veli','dvr_fark',{p_duvar:W,p_son:f.son})).k,undefined);
 assert.equal((await c('veli','dvr_kim',{p_duvar:W,p_x:3,p_y:4})).kad,'ayse');assert.equal((await c('veli','dvr_kim',{p_duvar:W,p_x:9,p_y:9})).bos,true);
 // eşzamanlı: aynı oyuncunun 16 paralel isteğinden yalnız 1'i geçer; aynı satıra başkası da yazabilir
 const s=await Promise.allSettled([...Array(16)].map((_,i)=>c('veli','dvr_boya',{p_duvar:W,p_x:i,p_y:50,p_renk:2})).concat([c('can','dvr_boya',{p_duvar:W,p_x:100,p_y:50,p_renk:3})]));assert.equal(s.slice(0,16).filter(x=>x.status==='fulfilled').length,1);assert.equal(s[16].status,'fulfilled');
 let g=coz(await c('ayse','dvr_ac_ekran'));assert.equal([...g.subarray(50*150,50*150+16)].filter(v=>v===2).length,1);assert.equal(g[50*150+100],3);
 // büyüme: %70 dolunca 200, kareler yerinde kalır
 await h.query('select oyun.dvr_buyu()');assert.equal((await c('ayse','dvr_ac_ekran')).en,150,'boşken büyümez');
 await h.query("update oyun.dvr_satir set kare=decode(repeat('09',150),'hex') where duvar_id=$1 and y between 40 and 143 and y<>50",[W]);assert.equal((await q1('select oyun.dvr_buyu() b')).b,false,'%69');await h.query("update oyun.dvr_satir set kare=decode(repeat('09',150),'hex') where duvar_id=$1 and y between 20 and 30",[W]);
 const es=Promise.all([h.query('select oyun.dvr_buyu()'),sifirla().then(()=>c('can','dvr_boya',{p_duvar:W,p_x:7,p_y:7,p_renk:12}))]);await es;d=await c('ayse','dvr_ac_ekran');g=coz(d);assert.equal(d.en,200);assert.equal(g.length,40000);assert.equal(g[4*200+3],5);assert.equal(g[149*200+149],5);assert.equal(g[7*200+7],12,'büyürken boyanan kaybolmaz');assert.equal(g[20*200+149],9);assert.equal(g[20*200+150],0);assert.equal((await c('veli','dvr_fark',{p_duvar:W,p_son:d.son})).en,200);
 await sifirla();await c('ayse','dvr_boya',{p_duvar:W,p_x:199,p_y:199,p_renk:14});
 // sıra, müze, görevli
 let q=await c('ayse','dvr_sira',{p_duvar:W});assert.equal(q.liste[0].kad,'ayse');assert.equal(q.liste[0].n,3);assert.equal((await c('ayse','dvr_muze')).kareler.length,1);
 for(const[f,a]of[['dvr_geri_al',{p_kad:'veli'}],['dvr_sil',{p_x:0,p_y:0,p_en:2,p_boy:2}],['dvr_uzaklastir',{p_kad:'veli',p_saat:5}]])await hata(c('ayse',f,a),/yetkin yok/);
 assert.equal(await c('can','dvr_sil',{p_x:198,p_y:198,p_en:16,p_boy:16}),1,'yeni bölge de silinir');assert.equal(await c('can','dvr_geri_al',{p_kad:'ayse',p_saat:24}),2);g=coz(await c('ayse','dvr_ac_ekran'));assert.equal(g[4*200+3],0);
 await sifirla();await c('can','dvr_uzaklastir',{p_kad:'ayse',p_saat:24});await hata(c('ayse','dvr_boya',{p_duvar:W,p_x:1,p_y:1,p_renk:2}),/uzaklaştırıldın/);await c('can','dvr_uzaklastir',{p_kad:'ayse',p_saat:0});await sifirla();await c('ayse','dvr_boya',{p_duvar:W,p_x:1,p_y:1,p_renk:2});
 await sifirla();await h.query("update oyun.profiller set susturma_bitis=now()+interval '1 hour' where kad='ayse'");await hata(c('ayse','dvr_boya',{p_duvar:W,p_x:2,p_y:1,p_renk:2}),/Şu an boyayamazsın/);await h.query("update oyun.profiller set susturma_bitis=null");
 // ay dönümü: yeni tuval yeniden 150
 await h.query("update oyun.dvr_duvar set bitis=now()-interval '1 second'");await h.query('select oyun.dvr_tick()');const y=await c('ayse','dvr_ac_ekran');assert.notEqual(y.id,W);assert.equal(y.en,150);assert.equal((await c('ayse','dvr_fark',{p_duvar:W,p_son:1})).bitti,true);const m=await c('ayse','dvr_muze');assert.equal(m.id,W);assert.equal(Buffer.from(m.kareler.at(-1).r,'base64').length,40000);
 // en büyük tuvalde süreler
 await h.query("update oyun.dvr_ayar set en_ilk=300");await h.query("update oyun.dvr_duvar set bitis=now()-interval '1 second' where durum='acik'");await h.query('select oyun.dvr_tick()');for(const[a,k]of[['ekran',()=>c('ayse','dvr_ac_ekran')],['büyüme bakışı',()=>h.query("update oyun.dvr_ayar set en_son=350").then(()=>h.query('select oyun.dvr_buyu()'))]]){const t=performance.now();await k();console.log('300x300',a,Math.round(performance.now()-t)+' ms')}
 await h.query("update oyun.dvr_ayar set en_ilk=150,en_son=300");console.log('Büyük Duvar sunucu: TAMAM');await h.end()})().catch(e=>{console.error('HATA',e);process.exit(1)});
