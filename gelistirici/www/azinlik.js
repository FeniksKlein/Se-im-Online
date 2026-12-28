/* =====================================================================
   29.12.2026 · AZINLIKTA KAL (window.AZK): iki seçenekten az kişinin seçtiği taraf kalır (Ercan: "Yayına al hep aynı saat olsun oyun ve her 5 dk kala bildirim gitsin")
   - Sunucu: sql/zz_20261229_azinlikta_kal.sql (azk_durum, azk_gir, azk_sec). Her gün 21.15; bekleme odası 21.00; bildirim 21.10. Saat, ödül ve süre sunucudan gelir.
   - Hangi sorunun açık olduğunu sunucunun verdiği saat belirler (S.fark ile düzeltilir). Sonuç, süre bitince 0,75-1,75 sn içine yayılarak bir kez sorulur; sayım bitmemişse yeniden.
   - Sahne 3B çizimdir (docs/salon/azk-*.webp; kaynak gelistirici/salon/azinlik.py). Figürler tuvalde yürür; en çok 220 figür çizilir, sayılar gerçektir.
   - Bildirime dokunan salonYon('azinlik') ile gelir. Uygulama açıkken 21.10'da üstten kart çıkar (hatirlat).
   ===================================================================== */
(function(){
'use strict';
if(window.AZK||!window.OYK)return;
const{esc,rpc,ag,hataM,I,azH}=OYK,ADRES=(window.SALON_ADRES||'https://feniksklein.github.io/Se-im-Online/salon/');
const YER={"w":1080,"h":1240,"ust":0.4,"a":{"delik":[[0.48329,0.54557],[0.48195,0.53443],[0.47766,0.52374],[0.47058,0.51363],[0.46089,0.50426],[0.44883,0.49574],[0.43464,0.48817],[0.41856,0.48163],[0.40086,0.47619],[0.3818,0.47191],[0.36167,0.46882],[0.34072,0.46696],[0.31924,0.46633],[0.29751,0.46696],[0.2758,0.46882],[0.25441,0.47191],[0.23362,0.47619],[0.2137,0.48163],[0.19497,0.48817],[0.1777,0.49574],[0.16217,0.50426],[0.14868,0.51363],[0.13749,0.52374],[0.12885,0.53443],[0.12299,0.54557],[0.12011,0.55696],[0.12037,0.56843],[0.12388,0.57975],[0.13067,0.59072],[0.14073,0.60111],[0.15396,0.61069],[0.17016,0.61923],[0.18908,0.62655],[0.21036,0.63244],[0.23359,0.63677],[0.25827,0.63941],[0.28388,0.6403],[0.30986,0.63941],[0.33562,0.63677],[0.3606,0.63244],[0.38428,0.62655],[0.40617,0.61923],[0.42585,0.61069],[0.44297,0.60111],[0.45725,0.59072],[0.4685,0.57975],[0.47661,0.56843],[0.48153,0.55696]],"c":[0.30089,0.51822],"l":[0.12619,0.51822],"r":[0.47558,0.51822],"on":[0.28206,0.60723],"ar":[0.31672,0.44337],"dip":[0.31661,0.70928]},"b":{"delik":[[0.87701,0.54557],[0.87115,0.53443],[0.86251,0.52374],[0.85132,0.51363],[0.83783,0.50426],[0.8223,0.49574],[0.80503,0.48817],[0.7863,0.48163],[0.76638,0.47619],[0.74559,0.47191],[0.7242,0.46882],[0.70249,0.46696],[0.68076,0.46633],[0.65928,0.46696],[0.63833,0.46882],[0.6182,0.47191],[0.59914,0.47619],[0.58144,0.48163],[0.56536,0.48817],[0.55117,0.49574],[0.53911,0.50426],[0.52942,0.51363],[0.52234,0.52374],[0.51805,0.53443],[0.51671,0.54557],[0.51847,0.55696],[0.52339,0.56843],[0.5315,0.57975],[0.54275,0.59072],[0.55703,0.60111],[0.57415,0.61069],[0.59383,0.61923],[0.61572,0.62655],[0.6394,0.63244],[0.66438,0.63677],[0.69014,0.63941],[0.71612,0.6403],[0.74173,0.63941],[0.76641,0.63677],[0.78964,0.63244],[0.81092,0.62655],[0.82984,0.61923],[0.84604,0.61069],[0.85927,0.60111],[0.86933,0.59072],[0.87612,0.57975],[0.87963,0.56843],[0.87989,0.55696]],"c":[0.69911,0.51822],"l":[0.52442,0.51822],"r":[0.87381,0.51822],"on":[0.71794,0.60723],"ar":[0.68328,0.44337],"dip":[0.68339,0.70928]},"on":{"sol":[0.12586,0.72478],"sag":[0.87414,0.72478],"yakin":[0.5,0.78389],"uzak":[0.5,0.67119]},"boy":[[0.5,0.51822],[0.5,0.38547]]};
const CSS=`#g{--r:#F9E6D6;--ry:#2A0A12;--a:#FF8A45;--b:#37BFF2;--kag:#241018;background:#0C0509}#yer{background:#0C0509}
.ust{position:absolute;z-index:5;left:0;right:0;top:0;display:flex;align-items:center;gap:10px;padding:calc(10px + var(--safeT,0px)) 12px 0}
.ust>div{flex:1;text-align:center;text-shadow:0 1px 8px #1c040a}.ust h1{font-size:24px}.ust p{font-size:14px;color:#FFE4DA}.ust .ib{background:rgba(28,8,14,.86)}
#sah{position:relative;flex:1 1 0;min-height:200px;overflow:hidden;background:#0C0509}
#oda{position:absolute;max-width:none}#oda.kis{-webkit-mask:linear-gradient(transparent,#000 16%,#000 84%,transparent);mask:linear-gradient(transparent,#000 16%,#000 84%,transparent)}#tv{position:absolute;inset:0;width:100%;height:100%}
#sah::before{content:"";position:absolute;z-index:1;inset:0 0 auto;height:calc(128px + var(--safeT,0px));background:linear-gradient(rgba(26,4,10,.96),rgba(26,4,10,.86) 48%,rgba(26,4,10,0));pointer-events:none}
#sah::after{content:"";position:absolute;inset:auto 0 0;height:40px;background:linear-gradient(rgba(12,5,9,0),#0C0509);pointer-events:none}
#lev{position:absolute;z-index:4;left:50%;top:calc(68px + var(--safeT,0px));transform:translateX(-50%);width:max-content;max-width:calc(100% - 40px);background:linear-gradient(#FFFAF5,#F1E3D8);color:#2A0A12;border-radius:18px;box-shadow:0 0 0 2px #C9974A,0 5px 0 #8A5F2B,0 14px 26px rgba(0,0,0,.45);padding:11px 20px 12px;text-align:center}
#ls{font-size:clamp(23px,7.2vw,33px);font-variant-numeric:tabular-nums}#lp{font-size:15px;color:#5B3640}
#sn{position:absolute;right:-15px;top:-13px;min-width:40px;height:40px;border-radius:20px;background:#C8182F;color:#fff;box-shadow:0 0 0 2px #FFFAF5;font:700 23px/40px var(--disp);font-variant-numeric:tabular-nums}
#sur{height:6px;border-radius:3px;background:#DCC5B8;margin-top:9px;overflow:hidden}#sur i{display:block;height:100%;background:#C8182F;transform-origin:0 50%}
#alt{flex:none;background:#0C0509;padding:6px 14px calc(14px + var(--safeB,0px));display:grid;gap:10px;align-content:start;min-height:calc(158px + var(--safeB,0px))}
#alt>p{text-align:center;font-size:17px;font-weight:600;line-height:1.3;min-height:23px}#alt>p.k{font-size:15px;font-weight:400;color:#E2CFD3}
#alt .ana:disabled{background:#33202A;color:#D9C3C9}#alt .iki{background:#1F1016;border-color:#6B4A53}
.sec{display:grid;grid-template-columns:1fr 1fr;gap:10px}
.sec button{height:88px;border-radius:20px;overflow:hidden;color:#260A02;box-shadow:inset 0 2px 0 rgba(255,255,255,.4),0 4px 0 rgba(0,0,0,.55);transition:opacity .2s,filter .2s}
.sec button:first-child{background:linear-gradient(#FFA066,#F5742B)}.sec button:last-child{background:linear-gradient(#6FD4FA,#1FA9E0);color:#02202E}
.sec b{display:block;font:700 clamp(21px,6.4vw,31px)/1.05 var(--disp);padding:0 6px;overflow-wrap:break-word}.sec small{display:block;font-size:15px;font-weight:700;margin-top:4px}
.sec .sc{box-shadow:0 0 0 3px #0C0509,0 0 0 6px #fff}.sec .git{filter:grayscale(.75) brightness(.55)}.sec .kal{box-shadow:0 0 0 3px #0C0509,0 0 0 6px var(--r)}.sec.iz button{opacity:.62}
.et{position:absolute;z-index:3;left:0;top:0;padding:4px 12px;border-radius:12px;font:700 25px/1.1 var(--disp);font-variant-numeric:tabular-nums;background:#fff;color:#1A0A10;pointer-events:none;white-space:nowrap;box-shadow:0 4px 12px rgba(0,0,0,.4)}
#sen{background:#E3203A;color:#fff;font:700 14px/1.2 -apple-system,Roboto,"Segoe UI",sans-serif;padding:3px 9px;border-radius:9px}
@media(max-height:600px){.sec button{height:70px}#alt{gap:7px;min-height:calc(130px + var(--safeB,0px))}}`;
let K=null,W=null,fark=0,ek='',no=0,istek=false,soZ=0,akis=0,c=null,ro=null,zam=0,kare=0,P=[],Q=.4,Qh=.4,dus=[0,0],konf=[],senYer=null,s=1,ox=0,oy=0,dpr=1,gor='',sc={t:0,v:null,g:null,z:0,y:false},resim={};
const $=i=>K&&K.$(i),an=()=>Date.now()+fark,ms=x=>new Date(x).getTime(),tl=n=>Math.round(+n||0).toLocaleString('tr-TR')+' ₺',nok=n=>String(n).padStart(2,'0');
const ekle=x=>({a:'mı',ı:'mı',e:'mi',i:'mi',o:'mu',u:'mu',ö:'mü',ü:'mü'})[(String(x).toLocaleLowerCase('tr').match(/[aıeiouöü](?=[^aıeiouöü]*$)/)||['i'])[0]];
const sor=(a,b)=>`${a} ${ekle(a)}, ${b.toLocaleLowerCase('tr')} ${ekle(b)}?`,geri=m=>{const k=Math.max(0,Math.ceil(m/1000));return k>=3600?`${nok(k/3600|0)}:${nok(k%3600/60|0)}:${nok(k%60)}`:`${nok(k/60|0)}:${nok(k%60)}`};
const bekle=t=>new Promise(r=>setTimeout(r,t)),oynat=(t,f)=>new Promise(r=>{if(azH()){f(1);return r()}const t0=performance.now();(function g(x){const u=Math.min(1,Math.max(0,(x-t0)/t));f(u);u<1?requestAnimationFrame(g):r()})(t0)});

/* ---------- Sahne ---------- */
const GW=YER.w,GH=YER.h,ENC=220,BR=(YER.boy[0][1]-YER.boy[1][1])*GH/(1.82*.857);
const PL=['a','b'].map(k=>{const y=YER[k],us=y.ar[1]*GH,al=y.on[1]*GH;return{cx:y.c[0]*GW,cy:(us+al)/2,rx:(y.r[0]-y.l[0])/2*GW,ry:(al-us)/2,eg:(y.on[0]-y.ar[0])*GW/(al-us),del:y.delik.map(p=>[p[0]*GW,p[1]*GH]),in:(y.dip[1]-y.c[1])*GH*1.35}});
const nokta=(i,n)=>{const r=Math.sqrt((i+.5)/n),a=i*2.39996+.6;return n===1?[0,0]:[Math.cos(a)*r,Math.sin(a)*r]};
const platN=(t,i,n)=>{const p=PL[t],[u,v]=nokta(i,n);return[p.cx+u*p.rx*.8+v*p.ry*.8*p.eg,p.cy+v*p.ry*.8+p.ry*.06]},onN=(i,n)=>{const[u,v]=nokta(i,n);return[GW*.5+u*GW*.37,GH*.79+v*GH*.095]},boyut=n=>Math.min(1.15,Math.max(.33,3.7/Math.sqrt(Math.max(1,n))));
function yerlestir(){const e=$('sah');if(!e)return;const w=e.clientWidth,h=e.clientHeight;if(!w||!h)return;dpr=Math.min(2.5,window.devicePixelRatio||1);s=Math.min(Math.max(w/GW,h/GH),w/(GW*.8));const bos=h-GH*s;ox=(w-GW*s)/2;oy=bos>0?bos*.62:Math.max(bos,-(GH*.2*s));$('oda').classList.toggle('kis',bos>4);
  const t=$('tv');t.width=w*dpr;t.height=h*dpr;Object.assign($('oda').style,{width:GW*s+'px',height:GH*s+'px',left:ox+'px',top:oy+'px'})}
const git=(p,[x,y],t,b=0)=>{if(azH())t=b=0;p.a=[p.x,p.y];p.h=[x,y];p.t=performance.now()+b;p.ms=t};
const yeniF=(i,ben)=>({ben:!!ben,r:i%6,x:0,y:0,yer:-1,f:Math.random()*6,o:0,oh:1});
/* Önde bekleyen kalabalığı n kişiye tamamlar ya da azaltır, sonra yerlerine yürütür */
function kalabalik(n,ben,t){n=Math.min(ENC,Math.max(ben?1:0,n));P=P.filter(p=>p.oh>0);const bi=P.findIndex(p=>p.ben);if(ben&&bi<0)P.splice(P.length>>1,0,yeniF(0,true));else if(!ben&&bi>=0)P[bi].oh=0,P.splice(bi,1);
  while(P.length>n){const i=P.findIndex(p=>!p.ben);P.splice(i<0?0:i,1)}while(P.length<n)P.push(yeniF(P.length+(Math.random()*6|0)));
  Qh=boyut(P.length*.62);P.forEach((p,i)=>{const h=onN(i,P.length);p.yer=-1;p.sev=0;if(!p.o){p.x=h[0];p.y=h[1]}git(p,h,t,t?Math.random()*250:0)});if(!t)Q=Qh}
function figur(p,t,dy){const k=p.ben?6:p.r,im=resim['k'+k];if(!im||!im.naturalWidth)return;let zip=0;
  if(p.h){const u=Math.max(0,Math.min(1,p.ms?(t-p.t)/p.ms:1)),e=u*u*(3-2*u);p.x=p.a[0]+(p.h[0]-p.a[0])*e;p.y=p.a[1]+(p.h[1]-p.a[1])*e;if(u>0&&u<1)zip=Math.abs(Math.sin(u*Math.PI*4))*20*Q+8*Q;if(u>=1)p.h=null}else if(p.sev&&!azH())zip=Math.abs(Math.sin(t/210+p.f))*34*Q;
  const q=Q*(p.ben?1.16:1)*p.o,g=BR/100*q,w=im.naturalWidth*g,h=im.naturalHeight*g,fy=(k===6?216:206.5)*g;if(dy<4){c.fillStyle='rgba(10,2,6,.34)';c.beginPath();c.ellipse(p.x+5*q,p.y+dy,.5*BR*q,.27*BR*q,0,0,7);c.fill()}
  c.drawImage(im,p.x-w/2,p.y+dy-zip-fy,w,h);if(p.ben&&p.o>.5)senYer=[p.x,p.y+dy-zip-h*.86]}
const koy=(e,x,y)=>{e.style.transform=`translate(${ox+x*s}px,${oy+y*s}px) translate(-50%,-100%)`};
function ciz(t){if(!K)return;kare=requestAnimationFrame(ciz);if(document.hidden)return;Q+=(Qh-Q)*(azH()?1:.09);c.setTransform(dpr*s,0,0,dpr*s,dpr*ox,dpr*oy);c.clearRect(-GW,-GH,GW*3,GH*3);senYer=null;
  for(const p of P)p.o+=(p.oh-p.o)*(azH()?1:.14);const l=P.filter(p=>p.o>.03).sort((a,b)=>a.ben-b.ben||a.y-b.y);
  PL.forEach((p,i)=>{const dy=dus[i]*p.in,im=resim['p'+i],d=p.del;c.save();c.beginPath();c.moveTo(-GW,-GH);c.lineTo(-GW,d[24][1]);for(let j=24;j<48;j++)c.lineTo(d[j][0],d[j][1]);c.lineTo(d[0][0],d[0][1]);c.lineTo(GW*2,d[0][1]);c.lineTo(GW*2,-GH);c.clip();if(im&&im.naturalWidth)c.drawImage(im,0,dy,GW,GH);for(const f of l)if(f.yer===i&&!f.h)figur(f,t,dy);c.restore()});
  for(const f of l)if(f.yer<0||f.h)figur(f,t,0);
  for(const k of konf){k.x+=k.u;k.y+=k.v;k.a+=k.w;if(k.y>GH)k.y=-40;c.save();c.translate(k.x,k.y);c.rotate(k.a);c.scale(1,Math.cos(k.a*2.3));c.fillStyle=k.r;c.fillRect(-9,-6,18,12);c.restore()}
  const e=$('sen');e.hidden=!senYer;if(senYer)koy(e,...senYer)}
const etiket=(i,n)=>{const e=$(i?'eb':'ea');if(!e)return;e.hidden=n==null;if(n!=null){e.textContent=n;koy(e,PL[i].cx,PL[i].cy-PL[i].ry-Q*1.75*BR)}};

/* ---------- Ekran parçaları ---------- */
const levha=(b,p,sure)=>{$('ls').textContent=b;$('lp').textContent=p||'';$('lp').hidden=!p;$('sur').hidden=!sure;$('sn').hidden=true},ust=m=>{const e=$('um');if(e.textContent!==m)e.textContent=m},alt=h=>{$('alt').innerHTML=h};
const tus=i=>$('alt').querySelectorAll('.sec button')[i],mesaj=m=>{const e=$('ms');if(e&&e.textContent!==m)e.textContent=m};
const benV=()=>W&&W.oyun&&W.oyun.ben,oyunda=()=>!!benV()&&W.oyun.ben.elendi==null&&['bekliyor','oyunda'].includes(W.oyun.durum);
function evre(){const o=W&&W.oyun;if(!o)return'yok';if(o.durum==='bitti'||o.durum==='iptal')return o.durum;const t=an();if(!o.soru)return t<ms(o.oda)?'kapali':t<ms(o.bas)?'oda':'bosta';if(t<ms(o.soru.acilis))return o.soru.tur===1?(t<ms(o.oda)?'kapali':'oda'):'ara';return t<ms(o.soru.kapanis)?'soru':'sayim'}
const sonK=()=>{const x=W.son;return x&&x.n?`Son kazanan: ${x.adlar.map(esc).join(', ')}${x.n>x.adlar.length?' ve '+(x.n-x.adlar.length)+' kişi':''}`:''};
function bekleCiz(e){const o=W.oyun,acik=e==='oda',b=o&&o.ben;etiket(0);etiket(1);dus=[0,0];konf=[];ust(o&&o.kisi?`${o.kisi} kişi bekliyor`:'Az kişinin seçtiği taraf kalır');levha(geri(ms(o?o.bas:W.sonraki)-an()),acik?'Oyun başlıyor':`Her akşam ${W.saat}’te`);
  kalabalik(o?o.kisi:0,!!b,P.length?600:0);
  alt(b?`<p>Yerin hazır. Süre bitince ilk soru gelir.</p><button type="button" class="ana" disabled>Bekliyorsun</button><p class="k">Bu ekrandan ayrılma. Her soruda ${W.sure} saniyen var.</p>`
    :acik?`<p>Sona kalan ${tl(W.odul)} kazanır</p><button type="button" class="ana" data-i="gir">Yerimi al</button><p class="k">${sonK()||'Katılmak ücretsiz'}</p>`
    :`<p>Sona kalan ${tl(W.odul)} kazanır</p><button type="button" class="ana" disabled>Bekleme odası ${W.odaSaat}’de açılır</button><p class="k">${sonK()||'Başlamadan 5 dakika önce telefonuna bildirim gelir'}</p>`)}
function soruCiz(){const o=W.oyun,q=o.soru,oy_=oyunda(),yeni=q.tur===1&&!o.ben;etiket(0);etiket(1);dus=[0,0];if(sc.t!==q.tur)sc={t:q.tur,v:q.secimim,g:q.secimim,z:0,y:false};
  const n=q.tur===1?o.kisi:o.kalan;ust(q.tur===1?`1. soru${n?`, ${n} kişi oyunda`:''}`:`${q.tur}. soru, ${n} kişi oyunda`);kalabalik(n,oy_,P.length?500:0);levha(sor(q.a,q.b),'',true);
  alt(`<p id="ms">${oy_?'Az kişinin seçeceği tarafa dokun':yeni?'Dokun, oyuna katıl':o.ben?'Elendin, izliyorsun':'İzliyorsun'}</p><div class="sec${oy_||yeni?'':' iz'}">${[q.a,q.b].map((x,i)=>`<button type="button" data-s="${i}" aria-pressed="false"${oy_||yeni?'':' disabled'}><b>${esc(x)}</b><small></small></button>`).join('')}</div>`);secGoster()}
function secGoster(){if(ek!=='soru'&&ek!=='sayim')return;[0,1].forEach(i=>{const b=tus(i);if(!b)return;b.classList.toggle('sc',sc.v===i);b.setAttribute('aria-pressed',sc.v===i);b.querySelector('small').textContent=sc.v===i?(sc.g===i?'Seçtin':'Gönderiliyor'):''})}

/* ---------- Seçim: son dokunuş gider, bağlantı koparsa süre bitene kadar yeniden dener ---------- */
function sec(i){const q=W&&W.oyun&&W.oyun.soru;if(ek!=='soru'||!q||!(oyunda()||q.tur===1&&!W.oyun.ben)||an()>=ms(q.kapanis))return;sc.v=i;secGoster();try{navigator.vibrate&&navigator.vibrate(12)}catch{}clearTimeout(sc.z);sc.z=setTimeout(secYolla,ms(q.kapanis)-an()<900||sc.g==null?0:300)}
async function secYolla(){const q=W&&W.oyun&&W.oyun.soru,x=sc;if(x.y||!q||x.t!==q.tur||x.v==null||x.g===x.v)return;x.y=true;const v=x.v;
  try{if(!W.oyun.ben){const j=await rpc('azk_gir',{p_oyun:W.oyun.id});if(!K||x!==sc)return;if(W.oyun.id===j.oyun.id)W.oyun.ben=j.oyun.ben;kalabalik(j.oyun.kisi,true,400)}
    await rpc('azk_sec',{p_oyun:W.oyun.id,p_tur:x.t,p_secim:v});x.g=v;x.y=false;if(!K||x!==sc)return;K.kopuk(false);secGoster();if(x.v!==v)secYolla()}
  catch(h){x.y=false;if(!K||x!==sc)return;if(ag(h)&&an()<ms(q.kapanis)+300){K.kopuk(true);x.z=setTimeout(secYolla,450);return}x.v=x.g;secGoster();K.bildir(hataM(h))}}

/* ---------- Sonuç: herkes tarafına koşar, kalabalık platform iner ---------- */
async function sonucOynat(o){const n=++akis,r=o.onceki,dur=()=>n!==akis||!K,top=r.na+r.nb+r.bos,k=Math.min(1,ENC/Math.max(1,top)),bs=r.secimim,benAz=bs!=null&&r.kim!=null&&bs!==r.kim,ben=!!o.ben&&(o.ben.elendi==null||o.ben.elendi===r.tur);ek='sonuc';
  if(!$('ms')||!tus(0))return;[0,1].forEach(i=>{tus(i).disabled=true;tus(i).classList.toggle('sc',bs===i);tus(i).querySelector('small').textContent=''});$('sn').hidden=true;$('sur').firstChild.style.transform='scaleX(0)';mesaj('Herkes tarafına koşuyor');
  const f=[r.na,r.nb].map(x=>x?Math.max(1,Math.round(x*k)):0),g=[[],[]],bo=P.filter(p=>!p.ben&&p.oh>0),bp=P.find(p=>p.ben);if(bp){if(bs!=null&&ben)g[bs].push(bp);else bp.oh=0}
  for(const i of[0,1])while(g[i].length<f[i]){let p=bo.pop();if(!p){p=yeniF(P.length);[p.x,p.y]=onN(Math.random()*40|0,60);P.push(p)}g[i].push(p)}bo.forEach(p=>p.oh=0);Qh=boyut(Math.max(g[0].length,g[1].length));
  g.forEach((l,i)=>l.forEach((p,j)=>{p.yer=i;git(p,platN(i,j,l.length),850,Math.random()*500)}));
  await oynat(1350,u=>{if(!dur()){etiket(0,Math.round(r.na*u));etiket(1,Math.round(r.nb*u))}});if(dur())return;const ys=r.na+r.nb?Math.round(r.na*100/(r.na+r.nb)):0;[0,1].forEach(i=>{etiket(i,i?r.nb:r.na);tus(i).querySelector('small').textContent=r.na+r.nb?`%${i?100-ys:ys} seçti`:''});await bekle(600);if(dur())return;
  const kimler=[r.a,r.b],bosM=o.ben&&bs==null&&o.ben.elendi===r.tur?'Süresinde seçmedin, elendin':'';
  if(r.kim==null){mesaj(bosM||(!(r.na+r.nb)?'Kimse seçmedi, yeni soru geliyor':r.na===r.nb?'Eşitlik! Seçenlerden kimse elenmedi':'Herkes aynı tarafta! Kimse elenmedi'));await bekle(1300);if(dur())return}
  else{const gd=1-r.kim;tus(gd).classList.add('git');tus(gd).classList.remove('sc');tus(r.kim).classList.add('kal');mesaj(bosM||`${kimler[r.kim]} azınlıkta, ${r.kalan} kişi kaldı${bs===r.kim&&ben?'. Sen de!':''}`);if(bs!=null&&ben)try{navigator.vibrate&&navigator.vibrate(benAz?60:[20,50,20])}catch{}
    etiket(gd);await oynat(800,u=>{if(!dur())dus[gd]=u*u});if(dur())return;g[gd].forEach(p=>{p.oh=0;p.o=0});await bekle(350);if(dur())return;oynat(450,u=>{if(n===akis&&K)dus[gd]=(1-u)**2})}
  await bekle(350);if(dur())return;etiket(0);etiket(1);if(o.durum==='bitti'){await bekle(300);if(!dur())bittiCiz();return}
  kalabalik(r.kalan,!!o.ben&&o.ben.elendi==null,700);if(o.ben&&o.ben.elendi===r.tur){levha('Elendin',`Geriye ${r.kalan} kişi kaldı`);mesaj(bosM||`${r.tur}. soruda elendin, izliyorsun`)}ust(`${r.kalan} kişi oyunda`);ek='ara'}
function bittiCiz(){const o=W.oyun,r=o.sonuc;akis++;ek='bitti';etiket(0);etiket(1);dus=[0,0];ust('Bu akşamın sonucu');const son=`<p class="k">Yeni oyun yarın ${W.saat}’te</p><button type="button" class="ana" data-i="cik">Salona dön</button>`;
  if(o.durum==='iptal'){P=[];konf=[];levha('Bu akşam oyun olmadı',`En az ${W.enAz} kişi gerekiyordu`);return alt(`<p>${o.kisi?`${o.kisi} kişi geldi`:'Kimse gelmedi'}</p>${son}`)}
  if(!r.n){P=[];konf=[];levha('Kazanan çıkmadı','Son soruda kimse seçim yapmadı');return alt(`<p>${r.kisi} kişi oynadı</p>${son}`)}
  const n=Math.min(5,r.n);P=[...Array(n)].map((_,i)=>({...yeniF(i+(r.adlar[0]||'').length,r.ben&&i===(n>>1)),sev:1}));Q=Qh=n<3?1.1:.8;P.forEach((p,i)=>{p.x=GW*(n===1?.5:.5+(i-(n-1)/2)*(n===2?.28:.17));p.y=GH*.83});
  konf=azH()?[]:Array.from({length:60},()=>({x:Math.random()*GW,y:-Math.random()*GH,u:Math.random()*1.6-.8,v:2+Math.random()*3,a:Math.random()*6,w:Math.random()*.12-.06,r:['#ffd166','#ff8a45','#37bff2','#fff','#e3203a'][Math.random()*5|0]}));
  const di=r.adlar.join(' ve ');levha(r.ben?'Kazandın!':r.n===1?r.adlar[0]:r.n===2?di:`${r.n} kişi sona kaldı`,r.ben?(r.n===1?'Sona bir tek sen kaldın':`${r.n} kişi sona kaldınız`):r.n===1?`${r.kisi} oyuncudan sona kalan`:r.n===2?`${r.kisi} oyuncudan sona kalanlar`:'');
  alt(`<p>${r.ben?`${tl(r.pay)} ödül cüzdanına geçti`:`${r.n===1?'Ödül':'Kişi başı ödül'} ${tl(r.pay)}`}</p>${r.benim?`<p class="k">Sen ${r.benim}. soruda elendin. Yeni oyun yarın ${W.saat}’te</p><button type="button" class="ana" data-i="cik">Salona dön</button>`:son}`)}

/* ---------- Sunucu ve saat ---------- */
async function al(){if(istek)return;istek=true;const n=++no,b=Date.now();try{const j=await Promise.race([rpc('azk_durum'),new Promise((_,h)=>setTimeout(()=>h(Object.assign(new Error('Bağlantı zayıf'),{gecici:true})),5000))]);if(!K||n!==no)return;K.kopuk(false);const son=Date.now(),yf=ms(j.simdi)-(b+son)/2;if(!W||son-b<900||Math.abs(yf-fark)>1500)fark=yf;const e=W;W=j;yenile(e)}
  catch(x){if(!K||n!==no)return;soZ=Date.now()+(ag(x)?1500:6000);if(ag(x))K.kopuk(true);else{K.bildir(hataM(x));if(!W)setTimeout(()=>AZK.kapat(true),1800)}}finally{istek=false}}
function plan(){const e=evre(),o=W.oyun,t=Date.now(),kal=x=>x-an();if(e==='kapali')return Math.min(t+60000+Math.random()*30000,t+Math.max(500,kal(ms(o.oda))+300+Math.random()*4000));if(e==='oda'){const b=kal(ms(o.bas));return o.soru?t+Math.max(1000,Math.min(15000,b-6000>2000?12000+Math.random()*6000:9e6)):b<58000?t+300+Math.random()*Math.max(500,Math.min(20000,b-15000)):t+Math.min(12000+Math.random()*8000,b-57000+Math.random()*15000)}
  if(e==='bosta')return t+800+Math.random()*800;if(e==='ara'||e==='soru')return t+Math.max(200,kal(ms(o.soru.kapanis))+750+Math.random()*1000);if(e==='sayim')return t+400+Math.random()*400;return t+(e==='yok'?15000+Math.random()*10000:Math.max(20000,Math.min(6e5,kal(ms(W.sonraki))-9e5)))}
function yenile(e){soZ=plan();const o=W.oyun,r=o&&o.onceki,ye=r?o.id+':'+r.tur:'';
  if(r&&gor!==ye){const taze=e&&an()-ms(r.kapanis)<5500&&(ek==='soru'||ek==='sayim');gor=ye;if(taze){sonucOynat(o);return}akis++;ek=''}
  if(ek==='sonuc')return;if(ek==='kapali'||ek==='oda'){if(e&&e.oyun&&o&&(e.oyun.kisi!==o.kisi||!e.oyun.ben!==!o.ben)&&(evre()===ek)){ust(`${o.kisi} kişi bekliyor`);if(!e.oyun.ben!==!o.ben)bekleCiz(ek);else kalabalik(o.kisi,!!o.ben,600)}}vur()}
function vur(){if(!K||!W)return;const e=evre(),o=W.oyun;if(Date.now()>=soZ&&!istek&&!document.hidden){soZ=Date.now()+15000;al()}if(ek==='sonuc')return;
  if(e==='bitti'||e==='iptal'){if(ek!=='bitti')bittiCiz();return}
  if(e==='yok'||e==='kapali'||e==='oda'){if(ek!==e){ek=e;bekleCiz(e)}const x=geri(ms(o?o.bas:W.sonraki)-an());if($('ls').textContent!==x)$('ls').textContent=x;return}
  if(e==='bosta'){if(ek!==e){ek=e;levha('İlk soru geliyor','')}return}
  if(e==='ara'){if(ek!=='ara'){ek='ara';levha('Yeni soru geliyor','');dus=[0,0];ust(`${o.kalan} kişi oyunda`);kalabalik(o.kalan,oyunda(),0);alt('<p>Hazır ol</p>')}return}
  const q=o.soru;if(e==='soru'){if(ek!=='soru'){ek='soru';akis++;soruCiz()}const m=Math.max(0,ms(q.kapanis)-an()),h=ms(q.kapanis)-ms(q.acilis);$('sur').firstChild.style.transform=`scaleX(${Math.min(1,m/h)})`;$('sn').hidden=false;$('sn').textContent=Math.ceil(m/1000);return}
  if(e==='sayim'&&ek!=='sayim'){if(ek!=='soru')soruCiz();ek='sayim';$('sn').hidden=true;$('sur').firstChild.style.transform='scaleX(0)';[0,1].forEach(i=>{if(tus(i))tus(i).disabled=true});mesaj('Süre bitti, seçimler sayılıyor')}}

const KURAL=()=>`<h2>Nasıl oynanır?</h2><dl><dt>İki seçenek çıkar, birine dokunursun</dt><dd>“Çay mı, kahve mi?” gibi. Doğru cevap yoktur. Süre bitene kadar fikrini değiştirebilirsin.</dd><dt>Az kişinin seçtiği taraf kalır</dt><dd>130 kişi çay, 70 kişi kahve dediyse çay diyenler elenir, 70 kişi devam eder.</dd><dt>Sona kalan kazanır</dt><dd>Sorular 1 ya da 2 kişi kalana kadar sürer. Ödül ${tl(W?W.odul:50000)}, iki kişi kalırsa bölüşülür.</dd><dt>Eşitlikte kimse elenmez</dt><dd>İki taraf eşitse ya da herkes aynı tarafı seçtiyse yeni soru gelir.</dd><dt>Her akşam ${W?W.saat:'21.15'}’te</dt><dd>Bekleme odası ${W?W.odaSaat:'21.00'}’de açılır. Her soruda ${W?W.sure:10} saniyen var, süresinde seçmeyen elenir. En az ${W?W.enAz:10} kişi gelirse oynanır. Bir cihazdan bir kişi oynar.</dd></dl><button type="button" class="ana" data-i="perdeK">Anladım</button>`;
const IS={cik:()=>AZK.geri(),kural:()=>K.pencere(KURAL()),kal:()=>K.pencereKapa(),ayril:()=>AZK.kapat(true),
  gir(b){OYK.tek(K,b,async()=>{const j=await rpc('azk_gir',{p_oyun:W.oyun.id});if(!K)return;const e=W;W=j;fark=ms(j.simdi)-Date.now();yenile(e)})}};
const gorundu=()=>{if(!document.hidden&&K){soZ=0;istek=false;no++;al()}};
const AZK=window.AZK={acikMi:()=>!!K,
  ac(){if(K)return;const b=document.getElementById('azkBant');if(b)b.remove();W=null;ek='';gor='';P=[];konf=[];dus=[0,0];istek=false;soZ=0;sc={t:0,v:null,g:null,z:0,y:false};K=OYK.kabuk({id:'azinlikEv',css:CSS,tikla(b){if(b.dataset.s!=null)return sec(+b.dataset.s);const f=IS[b.dataset.i];if(f)f(b)},geri:()=>AZK.geri()});
    $('yer').innerHTML=`<div id="sah"><img id="oda" src="${ADRES}azk-oda.webp" alt=""><canvas id="tv" aria-hidden="true"></canvas><div id="lev"><div class="d" id="ls">Azınlıkta Kal</div><p id="lp">Salon hazırlanıyor</p><div id="sur" hidden><i></i></div><span id="sn" hidden></span></div><span class="et" id="ea" hidden></span><span class="et" id="eb" hidden></span><span class="et" id="sen" hidden>Sen</span></div><div class="ust"><button type="button" class="ib" data-i="cik" aria-label="Salona dön">${I.geri}</button><div><h1>Azınlıkta Kal</h1><p id="um" role="status">Az kişinin seçtiği taraf kalır</p></div><button type="button" class="ib" data-i="kural" aria-label="Nasıl oynanır?">${I.soru}</button></div><div id="alt"><p>Yükleniyor</p></div>`;
    c=$('tv').getContext('2d');for(const[k,d]of[['p0','azk-plat-a'],['p1','azk-plat-b'],...[0,1,2,3,4,5,6].map(i=>['k'+i,'azk-k'+i])])if(!resim[k]||!resim[k].naturalWidth){resim[k]=new Image();resim[k].src=ADRES+d+'.webp'}
    yerlestir();if(window.ResizeObserver){ro=new ResizeObserver(yerlestir);ro.observe($('sah'))}document.addEventListener('visibilitychange',gorundu);window.addEventListener('online',gorundu);zam=setInterval(vur,100);kare=requestAnimationFrame(ciz);al()},
  kapat(salon){if(!K)return;akis++;no++;clearInterval(zam);cancelAnimationFrame(kare);clearTimeout(sc.z);if(ro)ro.disconnect();ro=null;document.removeEventListener('visibilitychange',gorundu);window.removeEventListener('online',gorundu);K.kapat();K=null;W=null;P=[];konf=[];if(salon&&window.SALON)SALON.acikMi()?SALON.don():SALON.ac()},
  geri(){if(!K)return false;if(K.pencereVar())K.pencereKapa();else if(oyunda()&&['oda','soru','sayim','sonuc','ara'].includes(ek))K.pencere(`<h2>Oyundan ayrılıyor musun?</h2><p>Yerin durur ama süresinde seçim yapmazsan elenirsin. Süre dolmadan dönersen kaldığın yerden devam edersin.</p><button type="button" class="ana" data-i="kal">Burada kal</button><button type="button" class="iki" data-i="ayril">Ayrıl</button>`);else AZK.kapat(true);return true},
  _:()=>({K,W,ek,P,sc,fark,evre:W&&evre()})};

/* ---------- Bildirime dokununca: salon hazır olunca oyunu açar ---------- */
const ozgur=()=>!(window.TMH&&TMH.acikMi()||window.HLK&&HLK.acikMi()||window.DVR&&DVR.acikMi&&DVR.acikMi()||window.KHT&&KHT.acikMi()||window.YOY&&YOY.acikMi()||window.OKE&&OKE.acikMi()||window.STC&&STC.acikMi()||window.IKM&&IKM.acikMi()||window.PRT&&PRT.acikMi());
window.salonYon=function(oyun){let n=0;(function dene(){if(window.SALON&&SALON.varMi()){if(oyun!=='azinlik')return SALON.acikMi()?0:SALON.ac();if(!ozgur()||AZK.acikMi())return;return SALON.acikMi()?AZK.ac():SALON.ac('azinlik')}if(++n<30)setTimeout(dene,500)})()};
/* ---------- Uygulama açıkken 5 dakika kala üstten kart (günde bir kez, yalnız sunucu oyunu gösteriyorsa) ---------- */
async function hatirlat(){if(document.hidden||AZK.acikMi()||!window.SALON||!SALON.varMi())return;const p=new Intl.DateTimeFormat('en-CA',{timeZone:'Europe/Istanbul',year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',hourCycle:'h23'}).formatToParts(new Date()).reduce((a,x)=>(a[x.type]=x.value,a),{}),g=p.year+p.month+p.day,d=+p.hour*60+ +p.minute;if(d<1270||d>1273||OYK.oku('azk-hat','')===g)return;OYK.yaz('azk-hat',g);await bekle(Math.random()*20000);
  let j;try{j=await rpc('azk_durum')}catch{return}const o=j&&j.oyun,k=o&&ms(o.bas)-ms(j.simdi);if(!o||o.durum!=='bekliyor'||o.ben||k<45000||k>330000||AZK.acikMi()||document.getElementById('azkBant'))return;const oyn=!ozgur(),e=document.createElement('div');e.id='azkBant';e.setAttribute('role','alert');e.style.cssText='position:fixed;z-index:60;left:12px;right:12px;top:calc(10px + env(safe-area-inset-top,0px));max-width:520px;margin:auto;padding:14px;border-radius:20px;background:linear-gradient(120deg,#8A1330,#22040E);border:1px solid #F9E6D6;box-shadow:0 18px 50px rgba(0,0,0,.65);color:#fff;font-size:15px;line-height:1.35';
  const dg='height:46px;border-radius:14px;font:inherit;font-weight:800;font-size:16px;cursor:pointer;';e.innerHTML=`<b style="display:block;font-size:17px">Azınlıkta Kal ${Math.max(1,Math.round(k/60000))} dakika sonra başlıyor</b><span>Sona kalan ${tl(j.odul)} kazanır.${oyn?' Masandaki oyun bitince Oyun Salonu’ndan girebilirsin.':''}</span><div style="display:grid;grid-template-columns:${oyn?'1fr':'1fr 1.4fr'};gap:8px;margin-top:12px"><button type="button" data-n style="${dg}border:1px solid rgba(255,255,255,.5);background:transparent;color:#fff">Kapat</button>${oyn?'':`<button type="button" data-e style="${dg}border:0;background:#F9E6D6;color:#2A0A12">Yerimi al</button>`}</div>`;
  document.body.appendChild(e);const z=setTimeout(()=>e.remove(),25000),kp=()=>{clearTimeout(z);e.remove()};e.querySelector('[data-n]').onclick=kp;const y=e.querySelector('[data-e]');if(y)y.onclick=()=>{kp();salonYon('azinlik')}}
AZK.hatirlat=hatirlat;setInterval(()=>{try{hatirlat()}catch{}},20000);
})();
