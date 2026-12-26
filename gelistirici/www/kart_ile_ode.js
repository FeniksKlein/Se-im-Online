/* Kredi kartıyla ödeme penceresi · 27.12.2026
   Kartla ödenebilen işlemlerde API.rpc araya girer: uygun kart varsa "Nasıl ödeyeceksin?" sorulur. Kartı olmayan hiçbir fark görmez.
   Sunucu: kart_ode_secenek (tutarı iz bırakmadan ölçer), kart_ile_ode. Kapatma: oyun.uygulama_ayar 'kart_ile_ode' = false. */
(function(){
"use strict";
if(window.__kartIleOde)return;window.__kartIleOde=true;
const ISLEM={vali_basvur:"Akademi kayıt harcı",baro_kaydol:"Baro giriş keseneği",reklam_al:"Ek propaganda hakkı",gazete_abone_ol:"Gazete aboneliği",adliye_dava_ac:"Dava harcı",adliye_kurum_dava_ac:"Dava harcı"};
const n=v=>Number(v)||0,h=s=>String(s??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const tl=v=>Math.round(n(v)).toLocaleString("tr-TR")+" ₺",tl2=v=>n(v).toLocaleString("tr-TR",{maximumFractionDigits:2})+" ₺";
const CSS='#kioKatman{position:fixed;inset:0;z-index:100000;background:rgba(3,6,18,.72);display:flex;align-items:flex-end;justify-content:center}'+
'#kioKatman .kio{width:100%;max-width:520px;max-height:92vh;overflow:auto;box-sizing:border-box;background:#131a38;color:#f2f4ff;border-radius:22px 22px 0 0;padding:20px 18px calc(18px + env(safe-area-inset-bottom));font-size:15px;line-height:1.45}'+
'#kioKatman h3{margin:0;font-size:20px;color:#fff}#kioKatman .kio-tutar{font-size:28px;font-weight:800;margin:2px 0 14px}'+
'#kioKatman .kio-s{display:flex;align-items:center;gap:12px;width:100%;box-sizing:border-box;min-height:58px;padding:10px 14px;margin:0 0 8px;border-radius:14px;border:1.5px solid rgba(255,255,255,.14);background:rgba(255,255,255,.04);color:inherit;font:inherit;text-align:left}'+
'#kioKatman .kio-s[aria-checked=true],#kioKatman .kio-s[aria-pressed=true]{border-color:#8b7bff;background:rgba(124,107,255,.2)}#kioKatman .kio-s:disabled{opacity:.5}'+
'#kioKatman .kio-s i{flex:none;width:20px;height:20px;border-radius:50%;border:2px solid #97a1cf;box-sizing:border-box}#kioKatman .kio-s[aria-checked=true] i,#kioKatman .kio-s[aria-pressed=true] i{border:6px solid #a99dff}'+
'#kioKatman .kio-s span{flex:1;min-width:0;overflow-wrap:anywhere}#kioKatman .kio-s small{display:block;font-size:14px;color:#b9c1e4}'+
'#kioKatman .kio-b{font-weight:700;margin:14px 0 8px}#kioKatman .kio-ozet{margin:12px 0;padding:12px 14px;border-radius:14px;background:rgba(255,255,255,.06);font-size:15px}'+
'#kioKatman .kio-iki{display:flex;gap:8px}#kioKatman .kio-iki .kio-s{flex:1;min-width:0;padding:10px}'+
'#kioKatman .kio-d{width:100%;min-height:50px;border:0;border-radius:14px;font:inherit;font-weight:800;font-size:16px;margin-top:8px;background:#6d5cf6;color:#fff}#kioKatman .kio-d.ik{background:rgba(255,255,255,.1)}';
function sor(ad,s){
  return new Promise(coz=>{
    const tutar=n(s.tutar),cuzdan=n(s.cuzdan),kartlar=s.kartlar;
    let secim=cuzdan>=tutar?"cuzdan":null,taksit=1,puan=false;
    const yeter=(k,p)=>n(k.kullanilabilir)>=tutar-(p?Math.min(tutar,n(k.puan)):0);
    if(!secim){const k=kartlar.find(x=>yeter(x,false))||kartlar.find(x=>yeter(x,true));secim=k.id;if(!yeter(k,false))puan=true;}
    const kt=document.createElement("div");kt.id="kioKatman";kt.setAttribute("role","dialog");kt.setAttribute("aria-modal","true");kt.setAttribute("aria-label","Ödeme yöntemi");
    const kapat=v=>{document.removeEventListener("keydown",tus,true);kt.remove();coz(v);};
    const tus=e=>{if(e.key==="Escape"){e.stopPropagation();kapat(null);}};
    const ciz=()=>{
      const k=kartlar.find(x=>x.id===secim),p=k&&puan?Math.min(tutar,n(k.puan)):0,net=tutar-p;
      if(taksit===3&&(!k||net<n(s.taksit_alt)))taksit=1;
      let t='<style>'+CSS+'</style><div class="kio"><h3>'+h(ad)+'</h3><div class="kio-tutar">'+tl(tutar)+'</div><div class="kio-b">Nasıl ödeyeceksin?</div><div role="radiogroup">'+
        '<button type="button" class="kio-s" role="radio" aria-checked="'+(secim==="cuzdan")+'" data-s="cuzdan"'+(cuzdan<tutar?" disabled":"")+'><i></i><span><b>Cüzdan</b><small>'+(cuzdan<tutar?"Yetmiyor · ":"")+tl(cuzdan)+' var</small></span></button>'+
        kartlar.map(x=>{const ok=yeter(x,true);return '<button type="button" class="kio-s" role="radio" aria-checked="'+(secim===x.id)+'" data-s="'+n(x.id)+'"'+(ok?"":" disabled")+'><i></i><span><b>'+h(x.banka)+' kartı •••• '+h(x.son_dort)+'</b><small>'+(ok?"":"Limit yetmiyor · ")+'Kullanılabilir '+tl(x.kullanilabilir)+(n(x.puan)>0?' · '+tl(x.puan)+' puan':'')+'</small></span></button>';}).join("")+'</div>';
      if(k){
        if(net>=n(s.taksit_alt))t+='<div class="kio-b">Taksit</div><div class="kio-iki" role="radiogroup">'+[[1,"Tek çekim",tl(net)],[3,"3 taksit","Haftada "+tl(Math.ceil(net/3))]].map(x=>'<button type="button" class="kio-s" role="radio" aria-checked="'+(taksit===x[0])+'" data-t="'+x[0]+'"><span><b>'+x[1]+'</b><small>'+x[2]+'</small></span></button>').join("")+'</div>';
        if(n(k.puan)>0)t+='<button type="button" class="kio-s" style="margin-top:8px" aria-pressed="'+puan+'" data-p="1"'+(yeter(k,false)?"":" disabled")+'><i></i><span><b>Puanımı kullan</b><small>'+tl(Math.min(tutar,n(k.puan)))+' düşer</small></span></button>';
        t+='<div class="kio-ozet">'+(p?'Puanla '+tl(p)+', karttan '+tl(net)+' ödenir. ':'Karttan '+tl(net)+' çekilir. ')+(taksit===3?'Taksit faizsizdir; her hafta '+tl(Math.ceil(net/3))+' ekstrene yansır. ':'Tutar ilk ekstrende görünür. ')+(net>0?tl2(net*.01)+' puan kazanırsın. Ekstreyi zamanında ödemezsen faiz işler.':'')+'</div>';
      }
      t+='<button type="button" class="kio-d" data-ok="1">Öde</button><button type="button" class="kio-d ik" data-x="1">Vazgeç</button></div>';
      kt.innerHTML=t;
    };
    kt.addEventListener("click",e=>{
      if(e.target===kt)return kapat(null);
      const b=e.target.closest("button");if(!b||b.disabled)return;
      if(b.dataset.s){secim=b.dataset.s==="cuzdan"?"cuzdan":Number(b.dataset.s);const k=kartlar.find(x=>x.id===secim);puan=!!k&&!yeter(k,false);}
      else if(b.dataset.t)taksit=Number(b.dataset.t);
      else if(b.dataset.p)puan=!puan;
      else if(b.dataset.x)return kapat(null);
      else if(b.dataset.ok)return kapat(secim==="cuzdan"?{cuzdan:true}:{kart:secim,taksit,puan});
      ciz();
    });
    document.addEventListener("keydown",tus,true);
    ciz();document.body.appendChild(kt);const o=kt.querySelector("[data-ok]");if(o)o.focus({preventScroll:true});
  });
}
let acik=false;
function sar(){
  try{
    if(typeof API==="undefined"||!API||typeof API.rpc!=="function"||API.rpc.__kio)return;
    const asil=API.rpc;
    const y=function(fn,args){
      const ben=this,ham=()=>asil.call(ben,fn,args);
      if(!Object.prototype.hasOwnProperty.call(ISLEM,fn)||acik)return asil.apply(this,arguments);
      acik=true;
      return (async()=>{
        try{
          let s=null;
          // Seçenek alınamazsa (eski sunucu, işlemin kendi şartı) işlem eskisi gibi çalışır ve kendi mesajını verir.
          try{s=await asil.call(ben,"kart_ode_secenek",{p_islem:fn,p_args:args||{}});}catch(_){}
          const t=s?n(s.tutar):0;
          if(!(t>0)||!(s.kartlar||[]).some(k=>n(k.kullanilabilir)+Math.min(t,n(k.puan))>=t))return await ham();
          const c=await sor(ISLEM[fn],s);
          if(!c)throw new Error("Ödeme yapılmadı.");
          if(c.cuzdan)return await ham();
          const r=await asil.call(ben,"kart_ile_ode",{p_islem:fn,p_args:args||{},p_kart:c.kart,p_taksit:c.taksit,p_puan:c.puan});
          setTimeout(()=>{try{if(typeof toast==="function")toast("Kartla ödendi"+(n(r.puan_kazanilan)>0?" · "+tl2(r.puan_kazanilan)+" puan kazandın":""));}catch(_){}},1500);
          return r.sonuc;
        }finally{acik=false;}
      })();
    };
    y.__kio=true;API.rpc=y;
  }catch(_){}
}
window.kartIleOdeSar=sar;
sar();let say=0;const z=setInterval(()=>{let v=false;try{v=typeof API!=="undefined"&&API&&typeof API.rpc==="function";}catch(_){}if(v){sar();clearInterval(z);}else if(++say>600)clearInterval(z);},200);
})();
