/* =====================================================================
   28.12.2026 · SATRANÇ (window.STC): Oyun Salonu'nun 6. oyunu (Ercan: "Şık bir satranç oyunu ekleyebilir misin")
   - Sunucu: sql/zz_20261228_satranc.sql (stc_*). Kural motoru ve bilgisayar rakip: satranc_motor.js. Lobi, oda, davet: oyun_salonu.js.
   - Hamleyi ve saati sunucu denetler; buradaki motor yalnız gidilebilecek kareleri gösterir ve bilgisayara karşı oynatır.
   - Bağlantı kopunca masa kapanmaz: süre bitene kadar yeniden bağlanır, gönderilemeyen hamle yeniden gönderilir (p_h ile iki kez işlenmez).
   - Görseller: docs/salon/satranc-*.webp (kaynak gelistirici/salon/satranc.py). satranc-tas: 6x2 düz (200x200), altında 6x2 eğik (200x380); sıra P N B R Q K, önce beyaz.
     Tahta resmi 9.04 kare enindedir, 8.62'si görünür; eğik görünümde bakış 50 derecedir (sin 0,766). Resim yüklenemezse taşlar yazı simgesiyle çizilir.
   ===================================================================== */
(function(){
'use strict';
if(window.STC||!window.OYK||!window.SatrancMotor)return;
const{esc,rpc,ag,oku,yaz,hataM,I,ik,yuv,tek,izin,ilkAd,benKad,azH}=OYK,Mt=window.SatrancMotor;
const ADRES=(window.SALON_ADRES||'https://feniksklein.github.io/Se-im-Online/salon/'),R=window.STC_RESIM||{tas:ADRES+'satranc-tas.webp',duz:ADRES+'satranc-tahtaduz.webp',egik:ADRES+'satranc-tahtaegik.webp'};
const SOZ=['Kolay gelsin','Güzel hamle','Bunu beklemiyordum','Şahına dikkat','Düşündürdün','Çaylar benden','Eline sağlık','Eyvallah','Acele etme','İyi oyundu'],TEP=['Alkış','Vay be','Güldüm','Çay ver'];
const BOT=['Çırak Mert','Kalfa Yusuf','Usta Kemal'],EK={3:2,5:3,10:5},TASAD={p:'piyon',n:'at',b:'fil',r:'kale',q:'vezir',k:'şah'},SIM={p:'♟',n:'♞',b:'♝',r:'♜',q:'♛',k:'♚'},PUAN={p:1,n:3,b:3,r:5,q:9},SN=.766,YON=8.62;
const IK={ters:ik('M7 4v15M7 4L3.500 8M7 4l3.500 4M17 20V5M17 20l-3.500-4M17 20l3.500-4'),kup:ik('M12 3l8 4.500v9L12 21l-8-4.500v-9zM4 7.500l8 4.500 8-4.500M12 12v9'),kare:ik('M4 4h16v16H4zM12 4v16M4 12h16'),ses:ik('M4 9v6h4l5 4V5L8 9zM16.500 8.500a5 5 0 010 7M19 6a8.500 8.500 0 010 12'),sus:ik('M4 9v6h4l5 4V5L8 9zM17 9.500l5 5M22 9.500l-5 5'),soz:ik('M4 5h16v11H11l-5 4v-4H4z'),el:ik('M3 12l4-4 5 3 5-3 4 4-6 6-3-2-3 2z'),bayrak:I.bayrak,geri:ik('M9 7L4 12l5 5M4 12h10a6 6 0 010 7'),ampul:ik('M9 18h6M10 21h4M12 3a6 6 0 00-3.500 10.900c.700.600 1 1.300 1 2.100h5c0-.800.300-1.500 1-2.100A6 6 0 0012 3z'),yeni:ik('M5 12a7 7 0 1012-5l2 2M19 4v5h-5'),sol:ik('M15 5l-7 7 7 7'),sag:ik('M9 5l7 7-7 7'),yolla:ik('M4 12h15M13 6l6 6-6 6')};
const CSS=`
#g{--zem:#06120e;--pan:#10241d;--sol:#b9cbc2;--r:#5FE3AC;--ry:#052016;--kag:#0f2019;--al:#E6C476;background:radial-gradient(120% 60% at 50% 42%,#12382c 0,#0a1f18 48%,#06120e 100%)}
#yer{max-width:680px}
.bar{padding-bottom:4px;gap:8px}.bar>div{text-align:center}.bar h1{font-size:21px}.bar small{min-height:19px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}#kop{top:calc(12px + var(--safeT,0px))}
.ks{border-radius:18px;margin:0 6px;transition:background .25s}.ks.sira{background:rgba(95,227,172,.13)}.ks:not(.sira) .st{opacity:.62}
#sr{flex:none;position:relative;z-index:1;margin:4px 12px 6px;height:46px;border-radius:14px;display:flex;align-items:center;justify-content:center;gap:10px;padding:0 14px;background:#0c1d17;border:1px solid rgba(255,255,255,.1);color:#dbe7e1;white-space:nowrap;overflow:hidden}
#sr b{font:700 20px/1.1 var(--disp)}#sr span{font-size:14px;font-weight:600;overflow:hidden;text-overflow:ellipsis}#sr span:empty{display:none}
#sr.sen{background:var(--r);border-color:transparent;color:var(--ry);animation:srGel .38s cubic-bezier(.2,1.5,.4,1)}#sr.sen b{font-size:23px}#sr.sen.sah{background:#EF4349;color:#fff}#sr.sah:not(.sen) b{color:#ff9a8f}#sr.gecm{background:#2b2a17;border-color:rgba(230,196,118,.5);color:var(--al)}
#sr.hop{animation:srHop .34s}@keyframes srGel{from{transform:scale(.86)}}@keyframes srHop{25%{transform:translateX(-7px)}50%{transform:translateX(7px)}75%{transform:translateX(-4px)}}
#zem::after{content:"";position:absolute;inset:0;border-radius:inherit;pointer-events:none;box-shadow:inset 0 0 0 4px var(--r);opacity:0;transition:opacity .2s}.sende #zem::after{opacity:1}@media(prefers-reduced-motion:reduce){#sr{animation:none!important}}
#bekS{margin:2px 16px 4px;padding:7px 12px;border-radius:12px;background:rgba(61,220,151,.14);color:#A9F3CF;font-size:14px;font-weight:600;text-align:center}
.ks{display:grid;grid-template-columns:46px minmax(0,1fr) auto;gap:11px;align-items:center;padding:6px 14px;position:relative;flex:none}
.ks .yuv{width:46px;height:46px;box-shadow:0 0 0 2px #06120e,0 0 0 4px transparent;transition:box-shadow .25s}.ks.sira .yuv{box-shadow:0 0 0 2px #06120e,0 0 0 4px var(--r)}
.ks b{display:flex;align-items:baseline;gap:8px;font-size:17px;line-height:1.25}.ks b span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.ks b em{font-style:normal;font-weight:600;font-size:14px;color:var(--al);flex:none}
.yen:empty{display:none}.yen{display:flex;align-items:center;height:22px;font-size:13px;color:var(--sol);font-weight:700}.yen i{width:20px;height:20px;margin-right:-9px;flex:none}.yen i.ara{margin-left:5px}.yen span{margin-left:13px}
.st{min-width:92px;height:46px;padding:0 13px;border-radius:14px;background:#0c1d17;border:1px solid rgba(255,255,255,.09);display:grid;place-items:center;font:700 25px/1 var(--disp);font-variant-numeric:tabular-nums;color:#cfded6;transition:background .2s,color .2s}
.ks.sira .st{background:#F4ECD8;color:#132019;border-color:transparent}.ks.sira .st.az{background:#EF4349;color:#fff}.st.az{color:#ff9a8f}
.bln{position:absolute;z-index:9;left:66px;background:#fff;color:#14182a;font-weight:700;padding:8px 14px;border-radius:14px;opacity:0;transform:translateY(5px);transition:.22s;pointer-events:none}.bln.ac{opacity:1;transform:none}#k1 .bln{top:50px;border-top-left-radius:3px}#k0 .bln{bottom:52px;border-bottom-left-radius:3px}
#kap{flex:1 1 0;min-height:0;display:grid;place-items:center;position:relative}
#th{position:relative;touch-action:none;--c:44px}
#zem{position:absolute;overflow:hidden;border-radius:12px;box-shadow:0 24px 44px -16px #000,0 0 0 1px rgba(230,196,118,.22)}#zem img{position:absolute;max-width:none;user-select:none;-webkit-user-drag:none;pointer-events:none}#zem.yok{background:conic-gradient(#1f6a52 25%,#dcc9a2 0 50%,#1f6a52 0 75%,#dcc9a2 0)}
.eg #zem{border-radius:8px;box-shadow:0 30px 44px -14px #000}
#kr button{position:absolute;width:var(--c);height:var(--cy);border-radius:0;outline-offset:-3px}#kr button:active{transform:none}
#kr i{position:absolute;inset:0;pointer-events:none}#kr .son i{background:rgba(255,214,92,.42)}#kr .sec i{background:rgba(255,214,92,.72)}#kr .ipu i{box-shadow:inset 0 0 0 4px #8fd3ff;background:rgba(90,180,255,.35)}
#kr .sah i{background:radial-gradient(closest-side,rgba(255,40,30,.95),rgba(220,20,20,.6) 55%,rgba(220,20,20,0))}
#kr .git i::after{content:"";position:absolute;left:34%;top:34%;width:32%;height:32%;border-radius:50%;background:rgba(8,28,20,.42);box-shadow:0 0 0 1.500px rgba(255,255,255,.5)}#kr .al i::after{left:5%;top:5%;width:90%;height:90%;background:none;box-shadow:inset 0 0 0 4px rgba(8,28,20,.5),0 0 0 1px rgba(255,255,255,.35)}
#kr .uz i{background:rgba(255,255,255,.4)}#kr u{position:absolute;text-decoration:none;font-size:clamp(9px,calc(var(--c)*.225),15px);font-weight:700;line-height:1;pointer-events:none;color:#f0d9a4;text-align:center}#kr u.h{left:0;right:0;top:calc(100% + var(--c)*.05)}#kr u.n{right:calc(100% + var(--c)*.05);width:calc(var(--c)*.24);top:50%;transform:translateY(-50%)}
#ts{position:absolute;inset:0;pointer-events:none}
.t{position:absolute;left:0;top:0;width:var(--c);height:var(--c);background:var(--im) 0 0/calc(var(--c)*6) calc(var(--c)*5.8) no-repeat;transition:transform .24s cubic-bezier(.3,.7,.3,1),opacity .18s;will-change:transform}
.eg .t{height:calc(var(--c)*1.9)}.t.ani{transition:none}.t.tut{z-index:60!important;transition:none;filter:drop-shadow(0 12px 9px rgba(0,0,0,.45))}.t.gid{opacity:0}
.yz .t,.yz .yen i{background:none!important;display:grid;place-items:center;font-size:calc(var(--c)*.82);line-height:1;color:#fffaf0;-webkit-text-stroke:1.500px #20140a}.yz .t.s{color:#17120f;-webkit-text-stroke:1px #e8d8b0}.yz .yen i{font-size:17px}
.yen i{background:var(--im) 0 0/120px 116px no-repeat}.yen i.s{filter:drop-shadow(0 0 .8px #fff) drop-shadow(0 0 .8px #fff)}#tst{font-size:14px;padding:11px 16px}
#ter{position:absolute;z-index:70;display:grid;gap:4px;padding:5px;border-radius:16px;background:#0c1d17;box-shadow:0 16px 40px rgba(0,0,0,.7),0 0 0 1.500px var(--al)}#ter button{width:calc(var(--c)*1.25);height:calc(var(--c)*1.25);border-radius:12px;background:#dcc9a2;display:grid;place-items:center}#ter .t{position:relative;--c:var(--k)}
#hm{display:grid;grid-template-columns:44px minmax(0,1fr) 44px;align-items:center;flex:none;padding:0 8px;height:46px}#hm>button{height:44px;display:grid;place-items:center;color:var(--sol)}#hm>button:disabled{opacity:.3}
#hl{display:flex;gap:2px;overflow-x:auto;scrollbar-width:none;align-items:center;height:46px;font-size:15px;color:#9db3a8}#hl::-webkit-scrollbar{display:none}#hl button{height:44px;padding:0 7px;border-radius:9px;font-weight:650;color:#e4eee9;white-space:nowrap;flex:none}#hl [aria-current=true]{background:rgba(95,227,172,.2);color:#fff}#hl span{flex:none;padding-left:6px}#hl p{color:#9db3a8;margin:auto}
#tek{margin:0 14px 8px;padding:10px 12px;border-radius:16px;background:#233a22;border:1px solid rgba(230,196,118,.5);display:grid;grid-template-columns:minmax(0,1fr) auto auto;gap:8px;align-items:center;flex:none}#tek b{font-size:15px;line-height:1.25}#tek button{height:44px;padding:0 15px;border-radius:12px;font-weight:800;background:rgba(255,255,255,.1)}#tek button.ev{background:var(--al);color:#231703}
#alt{display:grid;grid-auto-flow:column;grid-auto-columns:minmax(0,1fr);gap:8px;padding:4px 14px calc(12px + var(--safeB,0px));flex:none}#alt button{height:52px;border-radius:16px;background:var(--pan);border:1px solid rgba(255,255,255,.07);display:flex;align-items:center;justify-content:center;gap:8px;font-weight:700;font-size:15px}#alt button:disabled{opacity:.42}#alt .i{width:21px;height:21px;color:var(--r)}#alt .genis{background:var(--r);color:var(--ry);border:0}#alt .genis .i{color:inherit}
#sy{flex:none;padding:0 14px calc(10px + var(--safeB,0px));display:grid;gap:7px}#syT{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px}#syT button{height:44px;border-radius:13px;background:var(--pan);font-size:14px;font-weight:700;white-space:nowrap}#syT span{color:var(--al)}
#syL{height:clamp(52px,11vh,96px);overflow-y:auto;font-size:15px;line-height:1.35;scrollbar-width:none;display:flex;flex-direction:column;overscroll-behavior:contain}#syL button{display:block;width:100%;text-align:start;padding:3px 0;overflow-wrap:anywhere;flex:none}#syL button:first-child{margin-top:auto}#syL b,.syO b{color:var(--al)}#syL p{margin:auto;color:var(--sol)}#syF{display:grid;grid-template-columns:minmax(0,1fr) 50px;gap:7px}#syF button{border-radius:14px;background:var(--pan);display:grid;place-items:center}#sy>small{text-align:center;color:var(--sol);font-size:13px}
.syO{max-height:130px;overflow-y:auto;padding:12px 14px;border-radius:16px;background:rgba(255,255,255,.06);line-height:1.45;overflow-wrap:anywhere}
.kagit h2{font-size:34px}.skr{display:grid;grid-template-columns:minmax(0,1fr) auto minmax(0,1fr);align-items:center;gap:8px;text-align:center}.skr .yuv{width:72px;height:72px;margin:0 auto 6px;font-size:28px}.skr .d{font-size:46px;white-space:nowrap}.skr b{display:block;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.skr small{font-size:15px;color:var(--sol)}.skr small em{font-style:normal;font-weight:800;color:var(--r);margin-left:5px}.skr small em.e{color:#ff9a8f}
.szl{display:grid;grid-template-columns:1fr 1fr;gap:8px}.szl .iki{font-size:15px;font-weight:600}
#okur{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
@media(max-height:700px) and (orientation:portrait){.ks{padding-block:3px}.ks .yuv{width:40px;height:40px}.ks{grid-template-columns:40px minmax(0,1fr) auto}.st{height:40px;font-size:22px;min-width:84px}#sr{height:36px;margin-block:2px 3px}#sr.sen b{font-size:20px}#sr b{font-size:18px}#alt button{height:46px}#hm,#hl{height:42px}.bar{padding-top:calc(6px + var(--safeT,0px))}#sy>small{display:none}#syL{height:44px}}
@media(max-width:350px){#alt button{font-size:14px;gap:5px}.st{min-width:78px}}
@media(orientation:landscape) and (max-height:560px){#yer{max-width:none;display:grid;grid-template:"b t" auto "r t" auto "d t" auto "h t" 1fr "s t" auto "a t" auto/minmax(250px,1fr) minmax(0,1.25fr)}.bar{grid-area:b}#k1{grid-area:r}#kap{grid-area:t}#sr{grid-area:d;height:36px;margin-block:2px}#hm{grid-area:h;align-self:center}#k0{grid-area:s}#alt,#sy{grid-area:a}#syL,#sy>small{display:none}#syT{display:none}#tek{position:absolute;z-index:8;left:8px;right:8px;top:70px}}
`;
let K=null,M=null,kn=null,saat=0,ro=null,W=0,C=44,els=[],secili=-1,gid=new Map(),sur=null,ter=null,isci=null,isNo=0,balZ=[],gor=oku('stc-gor','duz')==='egik'?'egik':'duz',resOk=true;
const $=i=>K&&K.$(i);
const az=()=>azH();
/* ---------- Ses: tahtaya konan taş ---------- */
let AC,sesli=oku('kht-ses',true)!==false;
const sesAc=()=>{if(!sesli)return;try{AC=AC||new(window.AudioContext||window.webkitAudioContext);if(AC.state==='suspended')AC.resume()}catch{}};
function tik(f,g,t=0,sr=.07){if(!sesli||!AC||AC.state!=='running')return;const n=Math.floor(AC.sampleRate*sr),b=AC.createBuffer(1,n,AC.sampleRate),d=b.getChannelData(0);for(let i=0;i<n;i++)d[i]=(Math.random()*2-1)*Math.pow(1-i/n,6);const s=AC.createBufferSource(),q=AC.createBiquadFilter(),v=AC.createGain(),z=AC.currentTime+t;s.buffer=b;q.type='bandpass';q.frequency.value=f;q.Q.value=1.6;v.gain.value=g*2.6;s.connect(q).connect(v).connect(AC.destination);s.start(z);const o=AC.createOscillator(),w=AC.createGain();o.frequency.value=f*.21;w.gain.setValueAtTime(g*.5,z);w.gain.exponentialRampToValueAtTime(.001,z+sr*1.4);o.connect(w).connect(AC.destination);o.start(z);o.stop(z+sr*1.5)}
const ezgi=l=>{if(!sesli||!AC||AC.state!=='running')return;l.forEach((f,i)=>{const o=AC.createOscillator(),g=AC.createGain(),t=AC.currentTime+i*.13;o.type='triangle';o.frequency.value=f;g.gain.setValueAtTime(0,t);g.gain.linearRampToValueAtTime(.15,t+.02);g.gain.exponentialRampToValueAtTime(.001,t+.5);o.connect(g).connect(AC.destination);o.start(t);o.stop(t+.55)})};
const hamSes=(al,sah)=>{if(al){tik(1250,.6);tik(820,.55,.05,.09)}else tik(1000,.5);if(sah)ezgi([740,988])};

/* ---------- Konum ---------- */
const net=()=>!!M&&M.mod==='net',son=()=>M.gec.length-1,canli=()=>M.bak==null,kon=()=>M.gec[canli()?son():M.bak],ters=()=>(M.ben===1)!==M.cev;
const coz=h=>({a:h&63,b:h>>6&63,z:['','','n','b','r','q'][h>>12]||''}),kod=m=>m.a|m.b<<6|(m.z?{n:2,b:3,r:4,q:5}[m.z]:0)<<12;
const ekle=m=>{const o=M.gec[son()];M.yaz.push(Mt.yazim(o,m));M.yol.push(kod(m));M.gec.push(Mt.oyna(o,m))};
const sil=n=>{M.gec.length=n+1;M.yaz.length=n;M.yol.length=n};
const benSira=()=>M&&!M.izle&&!M.bit&&canli()&&kon().s===M.ben&&!M.gon&&(net()?M.j&&M.j.durum==='oyunda':true);

/* ---------- Tahta ---------- */
const SIRA='pnbrqk';
function boy(){const k=$('kap');if(!k||!M)return;const w=Math.min(k.clientWidth-(k.clientWidth<700?0:24),680),h=k.clientHeight-6;if(w<60||h<60)return;const eg=gor==='egik',or=eg?(YON*SN+.95)/YON:1;W=Math.floor(Math.min(w,h/or));C=W/YON;
  const t=$('th'),z=$('zem'),im=z.firstElementChild;t.className=eg?'eg':'';t.style.width=W+'px';t.style.height=Math.round(W*or)+'px';t.style.setProperty('--c',C+'px');t.style.setProperty('--cy',(eg?C*SN:C)+'px');
  const bw=9.04*C;im.style.width=bw+'px';im.style.left=(W-bw)/2+'px';
  if(eg){const ust=.55*C;z.style.cssText=`left:0;top:${ust}px;width:${W}px;height:${(YON/2*SN+3.616)*C}px`;im.style.top=(YON/2*SN-3.616)*C+'px'}else{z.style.cssText=`left:0;top:0;width:${W}px;height:${W}px`;im.style.top=(W-bw)/2+'px'}
  kareler();diz(true);terCiz()}
/* kare → tahtadaki sol üst köşe (piksel) */
const ks=q=>{const t=ters(),x=t?7-(q&7):q&7,y=t?7-(q>>3):q>>3;return gor==='egik'?[x,y,W/2+(x-4)*C,.55*C+(YON/2+y-4)*SN*C]:[x,y,W/2+(x-4)*C,W/2+(y-4)*C]};
const tasYer=q=>{const[,y,l,t]=ks(q);return gor==='egik'?[l,t+(SN/2-1.9+.62)*C,y+1]:[l,t,y+1]};
const kareBul=(X,Y)=>{const x=Math.floor((X-W/2)/C+4),y=gor==='egik'?Math.floor((Y/C-.55)/SN-YON/2+4):Math.floor((Y-W/2)/C+4);if(x<0||x>7||y<0||y>7)return-1;return ters()?(7-y)*8+7-x:y*8+x};
function zem(c,ed){const i=SIRA.indexOf(c.toLowerCase()),s=c===c.toLowerCase()?1:0;return ed||gor!=='egik'?`calc(var(--c)*-${i}) calc(var(--c)*-${s})`:`calc(var(--c)*-${i}) calc(var(--c)*-${2+s*1.9})`}
function tasKur(c,ed){const e=document.createElement('div');e.className='t'+(c===c.toLowerCase()?' s':'');e.style.backgroundPosition=zem(c,ed);if(!resOk)e.textContent=SIM[c.toLowerCase()]+'\ufe0e';return e}
const koy=(o,ani)=>{const[l,t,z]=tasYer(o.q);o.e.classList.toggle('ani',!!ani);o.e.style.zIndex=z;o.e.style.transform=`translate(${l}px,${t}px)`};
/* Taşları konuma yerleştirir: aynı taş kayarak gider, alınan söner */
function diz(ani){const T=$('ts');if(!T||!M||!W)return;const k=kon().k,bos=[];for(let q=0;q<64;q++)if(k[q]!=='.')bos.push(q);let eski=els;const yeni=[];
  const al=(f)=>{for(let i=bos.length-1;i>=0;i--){const q=bos[i],j=eski.findIndex(o=>f(o,q));if(j>=0){const o=eski[j];eski.splice(j,1);bos.splice(i,1);o.q=q;yeni.push(o)}}};eski=eski.slice();
  al((o,q)=>o.c===k[q]&&o.q===q);const s=M.yol[(canli()?son():M.bak)-1];if(s!=null){const m=coz(s);al((o,q)=>o.c===k[q]&&o.q===m.a&&q===m.b)}
  /* uzaktaki aynı taş (rok kalesi, geri alma): en yakını */ for(let i=bos.length-1;i>=0;i--){const q=bos[i];let en=-1,u=99;eski.forEach((o,j)=>{if(o.c!==k[q])return;const d=Math.abs((o.q>>3)-(q>>3))+Math.abs((o.q&7)-(q&7));if(d<u){u=d;en=j}});if(en>=0){const o=eski[en];eski.splice(en,1);bos.splice(i,1);o.q=q;yeni.push(o)}}
  for(const o of eski){if(ani||az())o.e.remove();else{o.e.style.zIndex=0;o.e.classList.add('gid');setTimeout(()=>o.e.remove(),200)}}
  for(const q of bos){const o={c:k[q],q,e:tasKur(k[q])};o.yeni=1;T.append(o.e);yeni.push(o)}
  els=yeni;for(const o of els){o.e.style.backgroundPosition=zem(o.c);koy(o,ani||o.yeni||az());o.yeni=0}}
function kareler(){const B=$('kr');if(!B||!M||!W)return;if(!B.children.length)B.innerHTML=Array.from({length:64},(_,q)=>`<button type="button" tabindex="-1" data-q="${q}"><i></i></button>`).join('');
  const o=kon(),n=canli()?son():M.bak,m=n?coz(M.yol[n-1]):null,sh=Mt.sah(o)?Mt.sahKare(o,o.s):-1,b=B.children;
  for(let q=0;q<64;q++){const e=b[q],[x,y,l,t]=ks(q),c=o.k[q],g=gid.has(q);e.style.left=l+'px';e.style.top=t+'px';
    e.className=[((q&7)+(q>>3))%2?'ky':'',m&&(m.a===q||m.b===q)?'son':'',secili===q?'sec':'',g?'git':'',g&&(c!=='.'||gid.get(q).ep)?'al':'',sh===q?'sah':'',M.ipu&&canli()&&(M.ipu.a===q||M.ipu.b===q)?'ipu':''].join(' ').trim();
    const y2=(y===7?`<u class="h">${'abcdefgh'[q&7]}</u>`:'')+(x===0?`<u class="n">${8-(q>>3)}</u>`:'');if(e._y!==y2){e._y=y2;e.innerHTML='<i></i>'+y2}
    e.setAttribute('aria-label',Mt.kare(q)+(c==='.'?'':(c===c.toLowerCase()?', siyah ':', beyaz ')+TASAD[c.toLowerCase()])+(g?', gidilebilir':''))}}
function sec(q){secili=q;gid=new Map();if(q>=0){const o=kon();for(const m of Mt.yasal(o))if(m.a===q){gid.set(m.b,{ep:o.k[q].toLowerCase()==='p'&&m.b===o.g,z:!!m.z})}}kareler()}
const benTas=q=>{const c=kon().k[q];return c!=='.'&&(c===c.toLowerCase()?1:0)===M.ben};
function dokunma(){const t=$('th'),nk=x=>{const r=t.getBoundingClientRect();return[x.clientX-r.left,x.clientY-r.top]};
  t.onpointerdown=x=>{sesAc();if(ter||!M||x.button>0)return;if(!canli()){bakG(null);return}if(!benSira()){siraHop();return}const[X,Y]=nk(x),q=kareBul(X,Y);if(q<0)return;x.preventDefault();
    if(secili>=0&&gid.has(q)){const a=secili;sur={bit:()=>oyna(a,q)};return}
    if(!benTas(q)){sec(-1);return}const ay=secili===q;if(!ay)sec(q);const o=els.find(o=>o.q===q);sur={o,q,X,Y,ay,par:x.pointerType==='touch'?C*.75:0};try{t.setPointerCapture(x.pointerId)}catch{}};
  t.onpointermove=x=>{if(!sur||!sur.o)return;const[X,Y]=nk(x);if(!sur.oy&&Math.hypot(X-sur.X,Y-sur.Y)<6)return;sur.oy=true;const e=sur.o.e,eg=gor==='egik';e.classList.add('tut');e.style.transform=`translate(${X-C/2}px,${Y-sur.par-(eg?1.28:.5)*C}px) scale(1.18)`;const u=kareBul(X,Y-sur.par*.55);if(u!==sur.u){sur.u=u;for(const b of $('kr').children)b.classList.toggle('uz',+b.dataset.q===u&&gid.has(u))}};
  const birak=x=>{const s=sur;sur=null;if(!s)return;if(s.bit)return x.type==='pointerup'?s.bit():0;s.o.e.classList.remove('tut');if(s.oy&&s.u>=0&&gid.has(s.u)&&x.type==='pointerup')return oyna(s.q,s.u);koy(s.o);if(!s.oy&&s.ay)sec(-1);else kareler()};
  t.onpointerup=birak;t.onpointercancel=birak;
  $('kr').addEventListener('click',x=>{if(x.detail!==0)return;const b=x.target.closest('button');if(!b||!benSira())return;const q=+b.dataset.q;if(secili>=0&&gid.has(q))oyna(secili,q);else sec(benTas(q)?q:-1)});
  $('kr').addEventListener('keydown',x=>{const y={ArrowLeft:-1,ArrowRight:1,ArrowUp:-8,ArrowDown:8}[x.key];if(!y)return;const b=x.target.closest('button');if(!b)return;x.preventDefault();const q=+b.dataset.q+(ters()?-y:y);if(q>=0&&q<64&&$('kr').children[q])$('kr').children[q].focus()})}
/* Terfi seçimi */
function terCiz(){const e=$('ter');if(e)e.remove();if(!ter)return;const d=document.createElement('div');d.id='ter';d.setAttribute('role','group');d.setAttribute('aria-label','Piyon neye terfi etsin?');d.innerHTML=['q','n','r','b'].map(z=>`<button type="button" data-z="${z}" aria-label="${TASAD[z]}"></button>`).join('');$('th').append(d);[...d.children].forEach(b=>{const t=tasKur(M.ben?b.dataset.z:b.dataset.z.toUpperCase(),true);t.style.setProperty('--k',C*1.12+'px');t.style.setProperty('--c',C*1.12+'px');t.style.width=t.style.height=C*1.12+'px';b.append(t)});
  const[, ,l,t]=ks(ter.b),g=C*1.25+10;d.style.left=Math.max(4,Math.min(W-g-4,l+C/2-g/2))+'px';d.style.top=Math.max(4,t)+'px'}
function oyna(a,b){const o=kon();if(!Mt.yasal(o).some(m=>m.a===a&&m.b===b))return;if(gid.get(b)&&gid.get(b).z){ter={a,b,z0:performance.now()};return terCiz()}hamle({a,b,z:''})}
function hamle(m){ter=null;terCiz();M.ipu=null;const al=kon().k[m.b]!=='.'||kon().k[m.a].toLowerCase()==='p'&&(m.a&7)!==(m.b&7);const h=son(),kl=M.sat?kalan(M.ben):0;ekle(m);saatVur(M.ben,kl);sec(-1);diz();const sh=Mt.sah(kon());hamSes(al,sh);sesli_('Sen: '+M.yaz[h]);
  if(net())return gonder(h,m);yaz_();if(botBit())return;panel();botOyna()}
const sesli_=t=>{const e=$('okur');if(e)e.textContent=t};
function bakG(n){if(!M)return;M.bak=n==null||n>=son()?null:Math.max(0,n);sec(-1);diz();panel()}

/* ---------- Panel ---------- */
const sureY=ms=>{ms=Math.max(0,ms);if(ms<20000)return(Math.floor(ms/100)/10).toFixed(1).replace('.',',');const s=Math.ceil(ms/1000);return Math.floor(s/60)+':'+String(s%60).padStart(2,'0')};
/* Bilgisayara karşı saat (M.sat) telefonda tutulur; kural gerçek maçla aynı: ilk iki hamlede işlemez, her hamlede eklenti gelir. Oyun alta alınınca durur. */
const saatli=()=>net()||!!M&&!!M.sat;
function saatVur(c,k){if(!M.sat)return;if(M.yol.length>2)M.sat.sure[c]=Math.max(1,k)+EK[M.tempo]*1000;M.sat.tur=performance.now()}
function kalan(c){if(M.sat)return M.sat.sure[c]-(!M.bit&&M.yol.length>1&&M.gec[son()].s===c?performance.now()-M.sat.tur:0);const j=M.j;if(!j||!j.sure)return 0;let v=j.sure[c];if(j.durum==='oyunda'&&j.s===c&&j.hamle.length>1&&!(M.gon&&c===M.ben))v-=j.gecen+performance.now()-M.jz;return v}
const ilkK=()=>M.j&&M.j.ilk!=null?Math.max(0,M.j.ilk-(performance.now()-M.jz)):0;
const uz=o=>{const r=ters()?0:1;return o?r:1-r}; /* satır 0 altta: alttaki oyuncunun rengi */
const adi=c=>!M.izle&&c===M.ben?'Sen':M.ad[c];
function yenen(c){/* c renginin aldığı taşlar */const k=kon().k,B={p:8,n:2,b:2,r:2,q:1},h={};let f=0;for(const t in B){const by=k.split(t.toUpperCase()).length-1,sy=k.split(t).length-1;h[t]=Math.max(0,B[t]-(c?by:sy));f+=(by-sy)*PUAN[t]}if(c)f=-f;let y='',i=0;for(const t of'pnbrq')for(let n=0;n<h[t];n++){const kd=c?t.toUpperCase():t;y+=`<i class="${c?'':'s'}${n===0&&i?' ara':''}" style="background-position:-${SIRA.indexOf(t)*20}px -${c?0:20}px">${resOk?'':SIM[t]}</i>`;i++}return y+(f>0?`<span${i?'':' style="margin:0"'}>+${f}</span>`:'')}
function kisiCiz(){for(const o of[0,1]){const c=uz(o),e=$('k'+o),k=M.kisi[c];const h=`${yuv(k)}<div><b><span>${esc(adi(c))}</span>${k.derece?`<em>${k.derece}</em>`:''}</b><div class="yen"></div></div>${saatli()?'<div class="st"></div>':'<span></span>'}<span class="bln"></span>`;if(e._h!==h){e._h=h;e.innerHTML=h}}K.yuz()}
/* Sıra bandı: sıra kimde, tek bakışta (28.12.2026, oyuncular "sıra bende mi karşıda mı anlaşılmıyor" dedi). Geçmişe bakılırken de asıl sırayı söyler. */
function siraCiz(sh){const e=$('sr'),c=M.gec[son()].s,bn=!M.izle&&c===M.ben,by=!M.bit&&bn;const s=M.bit?'':[by&&canli()?'sen':'',sh&&canli()?'sah':'',canli()?'':'gecm'].join(' ').trim();if(e._s!==s){e._s=s;e.className=s}
  $('kap').classList.toggle('sende',by&&canli());const kim=M.izle?'Sıra: '+M.kisa[c]:bn?'Sıra sende':net()?'Sıra rakibinde':'Sıra bilgisayarda',y=M.bit?'Maç bitti':(sh&&canli()?'Şah! ':'')+kim;if($('dr').textContent!==y)$('dr').textContent=y;
  siraAlt(!canli()&&!M.bit?'Geçmişe bakıyorsun':!M.bit&&!M.izle&&M.yol.length<2?(M.ben?'Siyah taşlar senin':'Beyaz taşlar senin'):'')}
const siraAlt=t=>{const e=$('drA');if(e.textContent!==t)e.textContent=t};
const siraHop=()=>{const e=$('sr');if(!e||M.izle||M.bit||M.gec[son()].s===M.ben)return;e.classList.remove('hop');void e.offsetWidth;e.classList.add('hop');setTimeout(()=>e.classList.remove('hop'),360)};
function panel(){if(!K||!M)return;const o=kon(),j=M.j,sh=Mt.sah(o);
  for(const s of[0,1]){const c=uz(s),e=$('k'+s);e.classList.toggle('sira',!M.bit&&M.gec[son()].s===c);const y=e.querySelector('.yen');if(y){const h=yenen(c);if(y._h!==h){y._h=h;y.innerHTML=h}}}
  siraCiz(sh);
  /* hamle listesi */
  const L=$('hl'),n=canli()?son():M.bak,im=M.yaz.join()+n;if(L._h!==im){L._h=im;L.innerHTML=M.yaz.length?M.yaz.map((y,i)=>(i%2?'':`<span>${i/2+1}.</span>`)+`<button type="button" data-n="${i+1}"${i+1===n?' aria-current="true"':''}>${y}</button>`).join(''):`<p>${M.izle?'İlk hamle bekleniyor':'Beyaz başlar'}</p>`;const s=L.querySelector('[aria-current]');if(s)L.scrollTo({left:s.offsetLeft-L.offsetLeft-L.clientWidth/2+s.clientWidth/2,behavior:az()?'auto':'smooth'})}
  $('hg').disabled=n<1;$('hi').disabled=canli();
  const t=net()&&j&&j.durum==='oyunda'&&!M.izle&&j.teklif!=null&&j.teklif!==M.ben;$('tek').hidden=!t;if(t&&!$('tek').innerHTML)$('tek').innerHTML='<b>Rakibin berabere bitirelim diyor</b><button type="button" data-i="tRed">Hayır</button><button type="button" class="ev" data-i="tKabul">Kabul et</button>';
  /* alt düğmeler */
  const D=!canli()&&!M.bit?[['canli','Oyuna dön',IK.yolla,1]]:M.bit?[['sonuc','Sonuç',I.kupa],...(M.izle?[]:[net()?['rov','Rövanş',IK.yeni,1]:['yeni','Yeniden',IK.yeni,1]]),['cik','Çık',I.geri]]:M.izle?[]:net()?[['soz','Söz',IK.soz],['ber',j&&j.teklif===M.ben?'Soruldu':'Berabere',IK.el,0,j&&(j.teklif!=null||j.hamle.length<2)],['terk','Terk et',IK.bayrak]]:[['geriAl','Geri al',IK.geri,0,son()<(M.ben?2:1)],['ipucu','İpucu',IK.ampul,0,!benSira()||M.ipB],['yeni','Baştan',IK.yeni]];
  const h=D.map(([i,a,s,g,k])=>`<button type="button" data-i="${i}"${g?' class="genis"':''}${k?' disabled':''}>${s}${a}</button>`).join('');const A=$('alt');A.hidden=!D.length;if(A._h!==h){A._h=h;A.innerHTML=h}
  $('sy').hidden=!(M.izle&&!M.bit&&j&&Array.isArray(j.seyirci));saatCiz()}
function saatCiz(){if(!K||!M||!saatli()||net()&&!M.j)return;const sur=M.sat?!M.bit:M.j.durum==='oyunda',ilk=net()&&sur&&M.j.hamle.length<2;for(const s of[0,1]){const c=uz(s),e=$('k'+s).querySelector('.st');if(!e)continue;const v=kalan(c);e.textContent=sureY(v);e.classList.toggle('az',v<20000&&sur)}
  if(ilk&&canli()&&!M.gon){const n=Math.ceil(ilkK()/1000),c=M.j.s;siraAlt((!M.izle&&c===M.ben?(M.ben?'Siyahsın':'Beyazsın')+', ilk hamlen için ':'ilk hamle için ')+n+' sn')}
  if(!M.izle&&sur&&!ilk&&(M.sat?M.gec[son()].s:M.j.s)===M.ben){const n=Math.ceil(kalan(M.ben)/1000);if(n<=10&&n>0&&n!==M.uy){M.uy=n;tik(700,.35)}}}
function balon(c,m){const o=uz(0)===c?0:1,b=$('k'+o).querySelector('.bln');if(!b)return;b.textContent=m;b.classList.add('ac');clearTimeout(balZ[o]);balZ[o]=setTimeout(()=>b.classList.remove('ac'),2800)}

/* ---------- Bilgisayara karşı ---------- */
function isciAl(){if(isci!==null)return isci;try{const u=URL.createObjectURL(new Blob(['const M='+Mt.kaynak+';onmessage=e=>{const d=e.data;postMessage({no:d.no,h:M.sec(d.o,d.sv,d.ms,d.g)})}'],{type:'text/javascript'}));isci=new Worker(u);isci.onerror=()=>{isci=false}}catch{isci=false}return isci}
const dusun=(o,sv,ms,g)=>new Promise(r=>{const w=isciAl(),no=++isNo;if(!w)return setTimeout(()=>r(Mt.sec(o,sv,Math.min(ms,500),g)),30);const f=e=>{if(e.data.no===no){w.removeEventListener('message',f);clearTimeout(z);r(e.data.h)}},z=setTimeout(()=>{w.removeEventListener('message',f);isci=false;r(Mt.sec(o,sv,400,g))},ms+4000);w.addEventListener('message',f);w.postMessage({no,o,sv,ms,g})});
const gecmis=()=>M.gec.map(Mt.an);
async function botOyna(){const m=M,n=son(),t=performance.now(),h=await dusun(m.gec[n],m.sv,1100,gecmis());const b=(az()?80:480+Math.random()*420)-(performance.now()-t);if(b>0)await new Promise(r=>setTimeout(r,b));if(M!==m||!K||m.bit||son()!==n||!h)return;const o=m.gec[n],al=o.k[h.b]!=='.'||o.k[h.a].toLowerCase()==='p'&&(h.a&7)!==(h.b&7);if(!canli()){m.bak=null}const kl=m.sat?kalan(1-m.ben):0;ekle(h);saatVur(1-m.ben,kl);diz();kareler();hamSes(al,Mt.sah(kon()));sesli_('Bilgisayar: '+m.yaz[n]);yaz_();if(!botBit())panel()}
function botDur(){const o=M.gec[son()],d=Mt.durum(o);if(d)return d;const a=Mt.an(o);if(M.gec.filter(x=>Mt.an(x)===a).length>2)return'tekrar';let y=0;for(let i=son();i>0;i--){const p=M.gec[i-1],m=coz(M.yol[i-1]);if(p.k[m.b]!=='.'||p.k[m.a].toLowerCase()==='p')break;y++}return y>99?'elli':''}
function botBit(){const d=botDur();if(!d)return false;bitir(d==='mat'?1-M.gec[son()].s:2,d);yaz('stc-bot',null);return true}
const yaz_=()=>{if(M.mod==='bot')yaz('stc-bot',M.bit?null:{sv:M.sv,ben:M.ben,yol:M.yol,tempo:M.tempo,sure:M.sat?[kalan(0),kalan(1)]:null})};
function antrenman(sv,tempo,bekle,ben,sa){const k=oku('stc-bot',null),dv=ben==null&&k&&k.sv===sv&&!!k.sure===!!sa&&Array.isArray(k.yol)&&k.yol.length>1;if(dv&&EK[k.tempo])tempo=k.tempo;M={mod:'bot',sv,tempo,sat:sa?{sure:dv?k.sure.slice():[tempo*6e4,tempo*6e4],tur:performance.now(),son:performance.now()}:null,bekle:!!bekle,ben:dv?k.ben:ben||0,izle:false,cev:false,bak:null,gec:[Mt.ilk()],yol:[],yaz:[],kisi:[],ad:[],kisa:[],bit:null};
  if(dv)try{for(const h of k.yol)ekle(coz(h))}catch{sil(0)}const s=M.ben;M.kisi[s]={kad:benKad(),ad:benKad()};M.kisi[1-s]={bot:true,ad:BOT[sv]};M.ad[s]='Sen';M.ad[1-s]=BOT[sv];M.kisa=M.ad.slice();
  ac_(sa?`${tempo} dk + ${EK[tempo]} sn`:'Süresiz');if(dv&&son()>0)K.bildir('Yarım kalan oyununa döndün.');if(kon().s!==M.ben)botOyna()}

/* ---------- Gerçek rakip ---------- */
const izYaz=id=>yaz('stc-mac',id?{id,kad:benKad(),z:Date.now()}:null),ertele=v=>{try{window.SO_GUNCEL_ERTELE&&window.SO_GUNCEL_ERTELE(v)}catch{}};
let sonAl=0,alB=false,alNo=0,kopZ=0;
function netKur(j){const iz=j.ben==null;M={mod:'net',id:j.id,tempo:j.tempo,ben:iz?0:j.ben,izle:iz,cev:false,bak:null,gec:[Mt.ilk()],yol:[],yaz:[],kisi:j.kisiler,ad:j.kisiler.map(k=>k.ad),kisa:j.kisiler.map(k=>ilkAd(k.ad)),bit:null,j:null,sozZ:null};ac_(`${j.tempo} dk + ${EK[j.tempo]} sn`)}
function netAl(j,n){if(!K||n<alNo)return;alNo=n;K.kopuk(false);kopZ=0;if(j.durum==='bekliyor'){STC.kapat();return SALON.oda(j)}if(!j.kisiler){STC.kapat(true);return SALON.bildir('Masa kapandı.')}
  if(!M||M.id!==j.id)netKur(j);if(M.j&&j.n<M.j.n)return;const ilk=!M.j;M.j=j;M.jz=performance.now();if(j.durum==='oyunda'&&!M.izle)izYaz(j.id);
  /* gönderilen hamlem işlendiyse ya da reddedildiyse sunucunun oyununa yerleş */
  if(M.gon&&(j.hamle.length>M.gon.h||j.durum!=='oyunda'))M.gon=null;
  let i=0;while(i<M.yol.length&&i<j.hamle.length&&M.yol[i]===j.hamle[i])i++;const bek=M.gon&&i===j.hamle.length&&M.yol.length===i+1;
  if(!bek){const e=M.yol.length,gz=i<e;if(gz)sil(i);const y=j.hamle.slice(i);if(y.length||gz){for(const h of y)ekle(coz(h));if(y.length){const m=coz(j.hamle[j.hamle.length-1]),o=M.gec[son()-1];if(!ilk&&(y.length<3))hamSes(o.k[m.b]!=='.',Mt.sah(M.gec[son()]));if(!ilk)sesli_(M.kisa[1-M.gec[son()].s]+': '+M.yaz[son()-1])}ter=null;terCiz();if(canli()){sec(-1);diz(ilk)}}}
  sozAl(j);seyAl(j);if(j.izleyen!==M.izS){M.izS=j.izleyen;$('izS').textContent=j.izleyen?j.izleyen+' izliyor':''}
  if(j.durum!=='oyunda'&&!M.bit){ertele(false);if(!M.izle)izYaz();if(j.durum==='iptal'){M.bit={};panel();return K.pencere(`<h2>Maç başlamadı</h2><p>İlk hamle 45 saniye içinde yapılmadı ya da masadan kalkıldı. Bu maç kimseye yazılmadı.</p><button type="button" class="ana" data-i="cik">Salona dön</button>`)}M.kisi=j.kisiler;bitir(j.kazanan,j.neden)}
  panel()}
async function al(){if(alB&&performance.now()-sonAl<9000){alT=true;return}alT=false;const n=++sayac;alB=true;sonAl=performance.now();try{const j=await rpc('stc_masa',{p_masa:M&&M.id||acId});netAl(j,n)}catch(x){if(!K)return;if(ag(x)){if(++kopZ>1||!M)K.kopuk(true)}else if(!M||!M.j||/izleyiciye kapalı|bulunamadı/i.test(hataM(x))){STC.kapat(true);SALON.bildir(hataM(x))}else K.bildir(hataM(x))}finally{alB=false;if(alT&&K)al()}}
let sayac=0,acId=0,alT=false;
async function gonder(h,m){const g=M.gon={h},q=M;panel();for(let i=0;;i++){const n=++sayac;try{const j=await rpc('stc_oyna',{p_masa:q.id,p_h:h,p_a:m.a,p_b:m.b,p_z:m.z||null});if(M!==q||!K)return;q.gon=null;return netAl(j,n)}
    catch(x){if(M!==q||!K||q.gon!==g)return;if(ag(x)&&!q.bit){K.kopuk(true);await new Promise(r=>setTimeout(r,Math.min(700*(i+1),3000)));if(M!==q||q.gon!==g)return;continue}q.gon=null;sil(h);sec(-1);diz();panel();K.bildir(hataM(x));return al()}}}
function sozAl(j){const l=j.soz||[],en=l.reduce((a,x)=>Math.max(a,+x.z),0);if(M.sozZ!=null)for(const x of l)if(+x.z>M.sozZ)balon(x.o,SOZ[x.k]||'');M.sozZ=Math.max(M.sozZ||0,en)}
const syH=l=>l.map(x=>`<b>${esc(x.ad)}</b> ${esc(x.m)}`);
function seyAl(j){const e=$('sy');if(!M.izle||!Array.isArray(j.seyirci)||!e)return;if(!e.innerHTML)e.innerHTML=`<div id="syT"></div><div id="syL" tabindex="0" aria-label="Seyirci sohbeti"></div><form id="syF"><input id="syG" maxlength="140" placeholder="Seyircilerle konuş" aria-label="Seyirci sohbetine yaz" autocomplete="off" enterkeyhint="send"><button type="submit" aria-label="Gönder">${IK.yolla}</button></form><small>Oynayanlar bu yazıları maç bitince görür</small>`,$('syF').onsubmit=syYaz;
  const im=JSON.stringify([j.tepki,j.seyirci]);if(e._i===im)return;e._i=im;const L=$('syL'),dip=L.scrollHeight-L.scrollTop-L.clientHeight<40;$('syT').innerHTML=TEP.map((a,i)=>`<button type="button" data-tp="${i}">${a} <span>${j.tepki[i]||''}</span></button>`).join('');L.innerHTML=j.seyirci.length?syH(j.seyirci).map((h,i)=>`<button type="button" data-sy="${i}">${h}</button>`).join(''):'<p>İlk sözü sen söyle.</p>';if(dip)L.scrollTop=1e6}
function syYaz(x){x.preventDefault();const g=$('syG'),t=g.value.trim();if(!t)return;rpc('stc_seyirci_yaz',{p_masa:M.id,p_metin:t}).then(()=>{if(K){g.value='';al()}},e=>K&&K.bildir(hataM(e)))}

/* ---------- Sonuç ---------- */
function bitir(kz,nd){M.bit={kz,nd};M.gon=null;ter=null;terCiz();sec(-1);panel();const b=M.izle?-1:M.ben;ezgi(kz===2?[523,494,523]:M.izle||kz===b?[523,659,784,1047]:[392,330,262]);setTimeout(()=>{if(K&&M&&M.bit&&!K.pencereVar())sonuc()},az()?100:1100)}
function sonuc(){const{kz,nd}=M.bit;if(kz==null)return;const j=M.j,b=M.ben,iz=M.izle,kb=kz<2?M.kisa[kz]:'',sen=!iz&&kz===b;
  const bas=kz===2?'Berabere':iz?`${esc(kb)} kazandı`:sen?(nd==='mat'?'Şah mat!':'Kazandın'):(nd==='mat'?'Mat oldun':'Kaybettin');
  const N={mat:iz?'Şah mat.':sen?'Rakibinin şahının kaçacak yeri kalmadı.':'Şahının kaçacak yeri kalmadı.',sure:iz?'Rakibinin süresi bitti.':sen?'Rakibinin süresi bitti.':'Süren bitti.',terk:iz?'Rakibi oyunu bıraktı.':sen?'Rakibin oyunu bıraktı.':'Oyunu bıraktın.',pat:'Pat: sırası gelenin oynayacak hamlesi yok ama şah da çekilmemiş.',yetersiz:'İki tarafta da mat edecek taş kalmadı.',tekrar:'Aynı konum üç kez geldi.',elli:'50 hamledir ne piyon oynandı ne taş alındı.',anlasma:'İki oyuncu beraberlikte anlaştı.',sure_berabere:'Süre bitti ama karşı tarafta yalnız şah kaldığı için berabere.'}[nd]||'';
  const nt=!net()?'Bilgisayara karşı oyunlar dereceye yazılmaz.':iz?'':j.sayilir?'':'Bu maç dereceye yazılmadı; çok kısa sürdü ya da bugün bu rakiple üç maç hakkınız doldu.';
  const kisi=c=>{const f=net()&&j.fark?j.fark[c]:null,k=M.kisi[c];return`<div>${yuv(k)}<b>${esc(adi(c))}</b><small>${k.derece?k.derece:c?'Siyah':'Beyaz'}${f!=null?`<em class="${f<0?'e':''}">${f<0?'−'+-f:'+'+f}</em>`:''}</small></div>`},sk=c=>kz===2?'½':kz===c?'1':'0',s=iz?0:b;
  K.pencere(`<h2>${bas}</h2><p>${N} ${nt}</p><div class="skr">${kisi(s)}<span class="d">${sk(s)} – ${sk(1-s)}</span>${kisi(1-s)}</div>${net()&&!iz&&j.seyirci&&j.seyirci.length?`<div class="syO"><b>İzleyenler ne dedi?</b><br>${syH(j.seyirci.slice(-12)).join('<br>')}</div>`:''}${iz?'':`<button type="button" class="ana" data-i="${net()?'rov':'yeniden'}">${net()?'Rövanş iste':'Yeniden oyna'}</button>`}<div class="duo"><button type="button" class="iki" data-i="incele">Oyunu incele</button><button type="button" class="iki" data-i="cik">${M.bekle?'Odana dön':'Salona dön'}</button></div>`)}
async function rovans(){const j=M.j,r=M.kisi[1-M.ben].kad,s=await rpc('kht_salon'),d=((s.satranc||{}).davet||[]).find(x=>x.kim&&x.kim.kad===r);
  if(d){const y=await rpc('stc_katil',{p_masa:d.stc});STC.ac(y.id,'Rövanş başladı.');return}const y=await rpc('stc_oda_ac',{p_tempo:j.tempo,p_davetli:true,p_izlenir:j.izlenir!==false,p_ad:'Rövanş',p_onceki:j.id});let h='';try{await rpc('stc_davet_et',{p_masa:y.id,p_kad:r})}catch(x){h=hataM(x)}const o=await rpc('stc_masa',{p_masa:y.id});STC.kapat();SALON.oda(o);SALON.bildir(h||'Rakibine rövanş daveti gitti.')}

/* ---------- Kurallar ---------- */
const KURAL=[['Amaç','Rakibin şahını kaçamayacağı şekilde tehdit et: şah mat.'],['Oynama','Taşına dokun, gidebileceği kareler işaretlenir. Kareye dokun ya da taşı sürükle.'],['Özel hamleler','Rok için şahı iki kare yana oynat. Piyon son sıraya varınca hangi taşa döneceğini seçersin. Geçerken alma da vardır.'],['Süre','Her oyuncunun kendi saati vardır, yalnız sırası gelince işler. Her hamlede birkaç saniye eklenir. Süresi biten kaybeder. İlk hamle 45 saniye içinde yapılmazsa maç başlamamış sayılır.'],['Beraberlik','Pat, aynı konumun üç kez gelmesi, 50 hamle boyunca taş alınmaması ve piyon oynanmaması, mat edecek taş kalmaması ya da anlaşma.'],['Bağlantı koparsa','Masan kapanmaz. Saatin işler; süren bitmeden dönersen kaldığın yerden oynarsın.'],['Derece','1200’den başlar. Güçlü rakibi yenersen çok, zayıf rakibi yenersen az artar. Aynı rakiple günde en çok 3 maç yazılır. Para ve kıdem dağıtılmaz.']];
const kuralH=()=>`<h2>Nasıl oynanır?</h2><dl>${KURAL.map(([a,b])=>`<dt>${a}</dt><dd>${b}</dd>`).join('')}</dl><button type="button" class="ana" data-i="perdeK">Anladım</button>`;

/* ---------- Açılış ---------- */
function ac_(alt){$('yer').innerHTML=`<div class="bar"><button type="button" class="ib" data-i="cik" aria-label="Geri">${I.geri}</button><button type="button" class="ib" data-i="gor" aria-label="Tahtanın görünüşünü değiştir"></button><div><h1>Satranç</h1><small>${esc(alt)}</small></div><button type="button" class="ib" data-i="ses"></button><button type="button" class="ib" data-i="kural" aria-label="Nasıl oynanır?">${I.soru}</button></div>
  ${M.bekle?'<p id="bekS">Odan açık, rakip bekleniyor</p>':''}<div class="ks" id="k1"></div><div id="kap"><div id="th"><div id="zem"><img alt=""></div><div id="kr" role="group" aria-label="Satranç tahtası"></div><div id="ts"></div></div></div><div id="sr"><b id="dr" role="status"></b><span id="drA"></span></div><div class="ks" id="k0"></div>
  <div id="hm"><button type="button" id="hg" data-i="hg" aria-label="Önceki hamle">${IK.sol}</button><div id="hl"></div><button type="button" id="hi" data-i="hi" aria-label="Sonraki hamle">${IK.sag}</button></div><div id="tek" hidden></div><div id="alt"></div><div id="sy" hidden></div><div id="okur" role="status"></div><small id="izS" hidden></small>`;
  $('g').style.setProperty('--im',`url("${R.tas}")`);els=[];secili=-1;gid=new Map();ter=null;W=0;ust();gorCiz();dokunma();kisiCiz();if(ro)ro.disconnect();ro=new ResizeObserver(boy);ro.observe($('kap'));boy();panel()}
const ust=()=>{const s=K.kok.querySelector('[data-i=ses]');s.innerHTML=sesli?IK.ses:IK.sus;s.setAttribute('aria-label',sesli?'Sesi kapat':'Sesi aç')};
function gorCiz(){const b=K.kok.querySelector('[data-i=gor]'),im=$('zem').firstElementChild;b.innerHTML=gor==='egik'?IK.kare:IK.kup;im.onerror=()=>{im.style.visibility='hidden';$('zem').classList.add('yok');$('zem').style.backgroundSize=`${2*C}px ${2*(gor==='egik'?C*SN:C)}px`};im.onload=()=>{im.style.visibility='';$('zem')&&$('zem').classList.remove('yok')};im.src=R[gor]}
let onG=null;function onYukle(){if(onG)return;onG=new Image();onG.onerror=()=>{resOk=false;onG=null;if(K&&M){$('g').classList.add('yz');els.forEach(o=>o.e.remove());els=[];diz(true);panel()}};onG.onload=()=>{resOk=true;if(K)$('g').classList.remove('yz')};onG.src=R.tas;if(!resOk&&K)$('g').classList.add('yz')}
const IS={cik:()=>STC.geri(true),kal:()=>K.pencereKapa(),gor:()=>{gor=gor==='egik'?'duz':'egik';yaz('stc-gor',gor);gorCiz();boy();K.bildir(gor==='egik'?'3B tahta':'Düz tahta')},ses:()=>{sesli=!sesli;yaz('kht-ses',sesli);sesAc();ust()},kural:()=>K.pencere(kuralH()),
  hg:()=>bakG((canli()?son():M.bak)-1),hi:()=>bakG(M.bak+1),canli:()=>bakG(null),sonuc:()=>sonuc(),incele:()=>{K.pencereKapa();if(son()>0)K.bildir('Okla ya da hamleye dokunarak gez.')},
  soz:()=>K.pencere(`<h2>Söz söyle</h2><div class="szl">${SOZ.map((s,i)=>`<button type="button" class="iki" data-s="${i}">${s}</button>`).join('')}</div><button type="button" class="ana" data-i="perdeK">Vazgeç</button>`),
  ber:()=>K.pencere('<h2>Berabere bitsin mi?</h2><p>Rakibine sorulur. Kabul ederse maç berabere biter, oynarsa teklif düşer.</p><button type="button" class="ana" data-i="berG">Rakibine sor</button><button type="button" class="iki" data-i="perdeK">Vazgeç</button>'),
  berG:b=>tek(K,b,()=>{const n=++sayac;return rpc('stc_berabere',{p_masa:M.id,p_ne:'teklif'}).then(j=>{K.pencereKapa();netAl(j,n);K.bildir('Beraberlik teklifin gitti.')})}),tKabul:b=>tek(K,b,()=>{const n=++sayac;return rpc('stc_berabere',{p_masa:M.id,p_ne:'kabul'}).then(j=>netAl(j,n))}),tRed:b=>tek(K,b,()=>{const n=++sayac;return rpc('stc_berabere',{p_masa:M.id,p_ne:'red'}).then(j=>netAl(j,n))}),
  terk:()=>K.pencere(`<h2>Oyunu bırakıyor musun?</h2><p>${M.j&&M.j.hamle.length<2?'Maç daha başlamadı, kimseye yazılmaz.':'Bırakırsan maçı kaybedersin.'}</p><button type="button" class="ana" data-i="kal">Oyunda kal</button><button type="button" class="iki" data-i="terkG">Bırak</button>`),terkG:b=>tek(K,b,()=>{const n=++sayac;return rpc('stc_kalk',{p_masa:M.id}).then(j=>{K.pencereKapa();netAl(j,n)})}),salonaB:()=>STC.kapat(true),
  rov:b=>tek(K,b,rovans),yeniden:()=>{const m=M;K.pencereKapa();yaz('stc-bot',null);antrenman(m.sv,m.tempo,m.bekle,1-m.ben,!!m.sat)},yeni:()=>{if(M.bit||son()<2)return IS.yeniden();K.pencere('<h2>Yeni oyun başlasın mı?</h2><p>Bu oyun silinir, renkler değişir.</p><button type="button" class="ana" data-i="yeniden">Yeni oyun</button><button type="button" class="iki" data-i="perdeK">Buna devam et</button>')},
  geriAl:()=>{if(M.bit||M.mod!=='bot')return;isNo++;let n=son()-(M.gec[son()].s===M.ben?2:1);if(n<0)return;sil(n);if(M.sat)M.sat.tur=performance.now();M.bak=null;M.ipu=null;sec(-1);diz();tik(700,.4);yaz_();panel()},
  ipucu:async()=>{if(!benSira()||M.ipB)return;const m=M,n=son();m.ipB=true;panel();const h=await dusun(m.gec[n],2,900,gecmis());m.ipB=false;if(M!==m||!K)return;if(h&&son()===n){m.ipu=h;kareler()}panel()},
  sikayet:b=>tek(K,b,()=>OYK.sikayet(sik.kad,b.dataset.v,`Oyun Salonu, satranç seyirci sohbeti, masa ${M.id}: ${sik.m}`).then(()=>{K.pencereKapa();K.bildir('Şikâyetin alındı, teşekkürler.')})),engelle:b=>tek(K,b,()=>rpc('engelle',{p_kad:sik.kad}).then(()=>{K.pencereKapa();K.bildir('Artık yazdıklarını görmezsin.');return al()}))};
let sik=null;
function tikla(b){sesAc();const d=b.dataset;if(d.n){const n=+d.n;return bakG(n)}if(d.z){const t=ter;/* pencereyi açan dokunuşun kendi tıklaması seçim sayılmasın */if(t&&performance.now()-t.z0>350)hamle({a:t.a,b:t.b,z:d.z});return}
  if(d.s!=null){K.pencereKapa();const i=+d.s;return rpc('stc_soz',{p_masa:M.id,p_kod:i}).then(al,x=>K&&K.bildir(hataM(x)))}
  if(d.tp!=null)return rpc('stc_tepki',{p_masa:M.id,p_kod:+d.tp}).then(v=>{if(K&&M&&M.j&&v){M.j.tepki=v;seyAl(M.j)}},x=>K&&K.bildir(hataM(x)));
  if(d.sy!=null){const s=M.j.seyirci[+d.sy];if(!s||s.kad===benKad())return;sik=s;return K.pencere(OYK.sikayetH('Şikâyet et',`${esc(s.ad)}: ${esc(s.m)}`)+'<button type="button" class="iki" data-i="engelle">Bu oyuncuyu engelle</button>')}
  if(d.i&&IS[d.i])IS[d.i](b)}
let gT=0;const sinyal=()=>{clearTimeout(gT);gT=setTimeout(()=>{if(K&&!document.hidden)al()},M&&M.izle?200+Math.random()*500:40)};
const gorundu=()=>{if(!document.hidden&&K&&(net()||acId)){sonAl=0;al()}};
function vur(){if(!K)return;if(!M){if(acId&&performance.now()-sonAl>3000)al();return}if(M.sat&&!M.bit){const t=performance.now(),a=t-M.sat.son;M.sat.son=t;if(document.hidden||a>1500){M.sat.tur=Math.min(t,M.sat.tur+a);return}saatCiz();const c=M.gec[son()].s;
    if(M.yol.length>1&&kalan(c)<=0){M.sat.sure[c]=0;M.sat.tur=t;isNo++;M.bak=null;const yal=M.gec[son()].k.replace(c?/[.Kpnbrqk]/g:/[.kPNBRQK]/g,'')==='';bitir(yal?2:1-c,yal?'sure_berabere':'sure');yaz('stc-bot',null);return}if((M.sat.yz=(M.sat.yz||0)+1)%50===0)yaz_();return}
  if(!net()||!M.j||M.bit)return;saatCiz();if(document.hidden)return;if(!M.izle)ertele(true);
  const g=performance.now()-sonAl,j=M.j;if(M.gon)return;const bt=j.hamle.length<2?ilkK()<=0:kalan(j.s)<=-250;if(bt){if(g>1200)al();return}if(g>(kopZ?2500:kn&&kn.bagli()?15000:3000)&&(!M.izle||izin()))al()}
function kabukAc(){try{if(typeof modalKapat==='function')modalKapat()}catch{}K=OYK.kabuk({id:'stcEv',css:CSS,tikla,geri:()=>STC.geri()});onYukle();sesAc();if(!resOk)$('g').classList.add('yz');document.addEventListener('visibilitychange',gorundu);window.addEventListener('online',gorundu);saat=setInterval(vur,100);try{document.fonts.load('700 25px "Kurul Display"')}catch{}}
const STC=window.STC={acikMi:()=>!!K,botMu:()=>!!K&&!!M&&M.mod==='bot',kural:KURAL,EK,
  ac(id,soz){if(K)STC.kapat();acId=+id;alNo=0;sonAl=0;alB=false;kopZ=0;kabukAc();$('yer').innerHTML=`<div class="bar"><button type="button" class="ib" data-i="cik" aria-label="Salona dön">${I.geri}</button><div><h1>Satranç</h1><small>Masa açılıyor</small></div><span style="width:44px"></span></div>`;kn=OYK.kanal('stc:'+acId,sinyal);al();if(soz)K.bildir(soz)},
  antrenman(sv,tempo,bekle,sa){if(K)STC.kapat();acId=0;kabukAc();antrenman(sv,tempo,bekle,null,sa)},
  bekleBitti(){if(K&&M&&M.bekle){M.bekle=false;const e=$('bekS');if(e)e.remove();K.bildir('Odan kapandı. Oyununa devam edebilirsin.')}},
  kapat(salon){if(!K)return;clearInterval(saat);clearTimeout(gT);if(kn)kn.kapat();kn=null;if(ro)ro.disconnect();ro=null;document.removeEventListener('visibilitychange',gorundu);window.removeEventListener('online',gorundu);if(net()&&M.bit)izYaz();ertele(false);K.kapat();K=null;M=null;els=[];sur=null;ter=null;acId=0;isNo++;if(salon&&window.SALON)SALON.acikMi()?SALON.don():SALON.ac('satranc')},
  geri(){if(!K)return false;if(K.pencereVar()&&!(M&&M.bit)){K.pencereKapa();return true}if(ter){ter=null;terCiz();return true}if(!M||M.izle||M.bit||M.mod==='bot'){STC.kapat(true);return true}
    K.pencere(`<h2>Masadan kalkıyor musun?</h2><p>Salona bakıp dönebilirsin ama saatin işlemeye devam eder. Bırakırsan ${M.j&&M.j.hamle.length<2?'maç başlamamış sayılır':'maçı kaybedersin'}.</p><button type="button" class="ana" data-i="kal">Oyunda kal</button><div class="duo"><button type="button" class="iki" data-i="salonaB">Salona bak</button><button type="button" class="iki" data-i="terkG">Oyunu bırak</button></div>`);return true},
  _:()=>({K,M,Mt,C,W,els,kareBul,ks,gonder})};
/* Uygulama maç sürerken yeniden açıldıysa oyuncuyu masasına götür (yalnız izi olan telefonda, bir kez sorulur) */
(function masayaDon(){const k=oku('stc-mac',null);if(!k||!k.id||Date.now()-k.z>18e5)return;let n=0;const bak=async()=>{if(K)return;let h=false;try{h=!!API&&!!D.durum&&!!benKad()}catch{}if(!h)return++n<120?void setTimeout(bak,500):0;if(k.kad!==benKad())return izYaz();
  try{const d=await rpc('kht_davetim');if(K)return;if(d&&d.stc&&d.basladi)STC.ac(d.stc,'Masana döndün, oyun sürüyor.');else izYaz()}catch(x){if(ag(x)&&++n<120)setTimeout(bak,3000)}};setTimeout(bak,400)})();
})();
