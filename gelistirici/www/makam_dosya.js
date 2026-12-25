/* 25.12.2026 · Masandaki Dosya: her makam sahibine günde en çok bir olay, üç yol, bir sonuç (Ercan: "tüm makamlara yeni görevler… en basit makama dahi"; büyükelçiler: Destek #2942, #3072).
   Yer: .mdYer sınıflı her kutu (Görev Masası, Dünya Masası › Büyükelçiliğim). Sunucu: makam_dosyam, makam_dosya_cevap. Özellik kapalıysa hiçbir şey görünmez. */
(function(){
"use strict";
if(window.MAKAM_DOSYA_20261225)return;window.MAKAM_DOSYA_20261225=true;
const h=s=>typeof e==="function"?e(String(s==null?"":s)):String(s==null?"":s).replace(/[&<>"']/g,x=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[x]));
const n=x=>Number(x)||0,AD={hazine:"Hazine",memnuniyet:"Ülke memnuniyeti",buyume:"Büyüme",enflasyon:"Enflasyon",issizlik:"İşsizlik",il_memnuniyet:"İl memnuniyeti",il_gelisim:"İl gelişimi",iliski:"İlişki",guven:"Güven",gerilim:"Gerilim",ticaret:"Ticaret"};
let V=null,SON=null,mesgul=false;
function stil(){
  if(document.getElementById("edStil"))return;const s=document.createElement("style");s.id="edStil";
  s.textContent=".ed{margin:10px 0;padding:14px;border-radius:18px;background:linear-gradient(165deg,rgba(212,170,80,.16),rgba(255,255,255,.03));border:1px solid rgba(212,170,80,.38)}"+
  ".ed h3{margin:0 0 4px;font-size:17px;line-height:1.3}.ed .ed-ust{display:flex;justify-content:space-between;gap:8px;font-size:12px;opacity:.8;margin-bottom:8px}.ed p{margin:0 0 10px;line-height:1.5}"+
  ".ed .ed-sec{display:flex;justify-content:space-between;align-items:center;gap:10px;width:100%;min-height:52px;margin:8px 0 0;padding:10px 12px;border-radius:14px;border:1px solid rgba(255,255,255,.14);background:rgba(255,255,255,.06);color:inherit;font:inherit;font-size:15px;text-align:left;line-height:1.35}.ed .ed-sec:disabled{opacity:.5}"+
  ".ed .ed-risk{flex:none;font-size:11px;font-weight:800;padding:4px 8px;border-radius:999px}.ed .r-güvenli{background:rgba(52,201,138,.2);color:#6fe3b0}.ed .r-dengeli{background:rgba(224,164,58,.2);color:#f0c36d}.ed .r-riskli{background:rgba(229,87,79,.2);color:#ff9a93}"+
  ".ed .ed-son{padding:12px;border-radius:14px;margin-bottom:8px}.ed .ed-son.iyi{background:rgba(52,201,138,.14)}.ed .ed-son.kotu{background:rgba(229,87,79,.13)}.ed .ed-etki{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px}.ed .ed-etki span{font-size:12px;font-weight:700;padding:4px 9px;border-radius:999px;background:rgba(255,255,255,.09)}"+
  ".ed summary{min-height:44px;display:flex;align-items:center;cursor:pointer;font-size:14px}.ed .ed-gec{padding:8px 0;border-top:1px solid rgba(255,255,255,.1);font-size:13.5px;line-height:1.45}";
  document.head.appendChild(s);
}
const etki=x=>{const l=Object.keys(AD).filter(k=>n(x&&x[k]));return l.length?'<div class="ed-etki">'+l.map(k=>"<span>"+AD[k]+" "+(n(x[k])>0?"+":"−")+Math.abs(n(x[k])).toLocaleString("tr-TR",{maximumFractionDigits:2})+(k==="hazine"?" milyar ₺":"")+"</span>").join("")+"</div>":"";};
const kalan=b=>{const d=Math.max(0,new Date(b)-Date.now())/6e4;return d>=60?Math.floor(d/60)+" saat kaldı":Math.max(1,Math.floor(d))+" dakika kaldı";};
function ciz(){
  const yerler=document.querySelectorAll(".mdYer");if(!yerler.length)return;
  const yaz=x=>yerler.forEach(y=>{y.innerHTML=x;});
  if(!V||!V.acik){yaz("");return;}
  stil();const d=V.dosya,k=V.karne||{};
  let ic='<div class="ed-ust"><b>📁 Masandaki dosya'+(d&&d.unvan?" · "+h(d.unvan):"")+"</b>"+'<span>'+(d?h(kalan(d.bitis)):h(k.unvan||""))+"</span></div>";
  if(SON)ic+='<div class="ed-son '+(SON.iyi?"iyi":"kotu")+'"><b>'+(SON.iyi?"İyi sonuçlandı":"Beklediğin gibi olmadı")+"</b><p style=\"margin:6px 0 0\">"+h(SON.sonuc)+"</p>"+etki(SON.etki)+"</div>";
  if(d)ic+="<h3>"+h(d.baslik)+"</h3><p>"+h(d.metin)+"</p>"+(d.secenekler||[]).map((s,i)=>'<button type="button" class="ed-sec" onclick="makamDosyaSec('+n(d.id)+","+(i+1)+')"><span>'+h(s.m)+'</span><i class="ed-risk r-'+h(s.risk)+'" style="font-style:normal">'+h(s.risk)+"</i></button>").join("")+
    '<p style="margin:10px 0 0;font-size:12.5px;opacity:.75">'+(d.makam==="elci"?"Cevapsız kalan dosya güveni 0,5 puan düşürür. Ülkeyle güven yükseldikçe her yolun iyi sonuç verme ihtimali artar.":"“Güvenli” yol çoğunlukla iyi biter, “riskli” yolun kazancı daha büyüktür. Cevap vermezsen ceza yok; dosya süresi dolunca kapanır.")+"</p>";
  else if(!SON)ic+="<p>Masan şu an temiz. Yeni bir olay çıkınca bildirim alacaksın (günde en çok bir).</p>";
  if(n(k.cevap)||(V.gecmis||[]).length)ic+='<details><summary>Karnem: '+n(k.iyi)+" başarılı, "+(n(k.cevap)-n(k.iyi))+" başarısız"+(n(k.cevapsiz)?", "+n(k.cevapsiz)+" cevapsız":"")+"</summary>"+
    (k.sonraki?'<p style="font-size:13px">'+h(k.sonraki.ad)+" unvanına "+n(k.sonraki.kalan)+" başarılı dosya kaldı.</p>":"")+
    (V.gecmis||[]).map(g=>'<div class="ed-gec"><b>'+h(g.baslik)+"</b><br>"+(g.secim?h(g.secim)+"<br>"+(g.iyi?"✅ ":"⚠️ ")+h(g.sonuc):"⏱️ Süresi doldu, cevap verilmedi.")+"</div>").join("")+"</details>";
  yaz('<section class="ed">'+ic+"</section>");
}
window.makamDosyaYukle=async function(){
  if(!document.querySelector(".mdYer"))return;
  if(V)ciz();
  try{V=await API.rpc("makam_dosyam",{});ciz();}catch(err){/* eski sunucu: kart görünmez */}
};
window.makamDosyaSec=async function(id,secim){
  if(mesgul)return;mesgul=true;
  document.querySelectorAll(".mdYer .ed-sec").forEach(b=>b.disabled=true);
  try{SON=await API.rpc("makam_dosya_cevap",{p_id:Number(id),p_secim:Number(secim)});V=await API.rpc("makam_dosyam",{});ciz();try{window.SO_GOREV_ANKET&&window.SO_GOREV_ANKET.ozetAl(true);}catch(_){}}
  catch(err){if(typeof toast==="function")toast(typeof hataCevir==="function"?hataCevir(err&&err.message||String(err)):String(err&&err.message||err),true);try{V=await API.rpc("makam_dosyam",{});}catch(_){}ciz();}
  finally{mesgul=false;}
};
})();
