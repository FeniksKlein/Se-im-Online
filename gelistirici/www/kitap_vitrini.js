/* Seçim Online — Kitaplar ve Yayınevleri 2.0 (2026-11-05).
   Vitrin (kapaklı raf + katalog), haftalık çok satanlar, yayınevi/yazar yarışı ve imza günleri.
   Veri: uc_kitap_panel (kitaplar) + kitap_rekabet (haftalık sıralama, imza günleri; sunucu 164).
   Ödeme: uc_kitap_islem 'satinal' ve kitap_imza_islem. Hesap istemcide değiştirilmez. */
(function(){
"use strict";
if(window.SO_KITAP_VITRINI_V2)return;
window.SO_KITAP_VITRINI_V2=true;

var kut=null,kutHata="",kutYuk=false,kutSuz="hepsi",kutAra="",kutMetin={},kutAcilan=false;
var veri=null,rek=null,sekme="vitrin",arama="",islemde=false,istek=0,sekmeSecildi=false;
try{var _s=sessionStorage.getItem("kt_sekme");if(_s){sekme=_s;sekmeSecildi=true;}}catch(_){}
var e=function(v){return String(v==null?"":v).replace(/[&<>"']/g,function(c){
 return {"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c];
});};
var sayi=function(v){return Math.max(0,Number(v)||0).toLocaleString("tr-TR",{maximumFractionDigits:0});};
var para=function(v){return sayi(v)+" ₺";};
var id=function(v){var n=Number(v);return Number.isSafeInteger(n)&&n>0?n:0;};
var AY=["Ocak","Şubat","Mart","Nisan","Mayıs","Haziran","Temmuz","Ağustos","Eylül","Ekim","Kasım","Aralık"];
var simdiMs=function(){return typeof simdi==="function"?simdi():Date.now();};
function trTarih(ts){
 var d=new Date(ts);if(isNaN(d))return {g:"",a:"",s:""};
 var p={};new Intl.DateTimeFormat("tr-TR",{timeZone:"Europe/Istanbul",day:"numeric",month:"numeric",hour:"2-digit",minute:"2-digit",weekday:"long",hourCycle:"h23"})
  .formatToParts(d).forEach(function(x){p[x.type]=x.value;});
 return {g:p.day,a:AY[(+p.month||1)-1],s:p.hour+":"+p.minute,hg:p.weekday};
}
function kalanYaz(ms){
 if(ms<=0)return "şimdi";
 var dk=Math.floor(ms/60000),g=Math.floor(dk/1440),sa=Math.floor(dk%1440/60),d=dk%60;
 if(g>0)return g+" gün "+sa+" sa";
 if(sa>0)return sa+" sa "+d+" dk";
 return Math.max(1,d)+" dk";
}
// Türkçe bulunma eki (İstanbul'da, İzmir'de, Sinop'ta)
function ekDe(ad){
 var s=String(ad||"");if(!s)return s;
 var k=s.toLocaleLowerCase("tr-TR"),v="a",son=k.slice(-1);
 for(var i=k.length-1;i>=0;i--){var c=k[i];if("aıouâû".indexOf(c)>=0){v="a";break;}if("eiöüî".indexOf(c)>=0){v="e";break;}}
 return s+"'"+("fstkçşhp".indexOf(son)>=0?"t":"d")+v;
}
var SVG={
 kalem:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z"/></svg>',
 konum:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/></svg>',
 ara:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="7"/><path d="m20 20-4-4"/></svg>',
 yukari:'<svg viewBox="0 0 12 12" aria-hidden="true"><path d="M6 2.5 10 8H2z" fill="currentColor"/></svg>',
 asagi:'<svg viewBox="0 0 12 12" aria-hidden="true"><path d="M6 9.5 2 4h8z" fill="currentColor"/></svg>'
};

/* ---------- Stil ---------- */
function stil(){
 if(document.getElementById("so-kitap-stil-v2"))return;
 var css=document.createElement("style");css.id="so-kitap-stil-v2";
 css.textContent=[
 /* kapak */
 ".kt-kapak{position:relative;flex:none;display:flex;flex-direction:column;overflow:hidden;isolation:isolate;border-radius:2px 6px 6px 2px;background:linear-gradient(160deg,var(--k1),var(--k2));color:var(--ky);font-family:Georgia,'Times New Roman',serif;box-shadow:inset 0 1px 0 rgba(255,255,255,.12),0 14px 24px -14px rgba(0,0,0,.85),3px 3px 0 -1px rgba(0,0,0,.28)}",
 ".kt-kapak .kt-sirt{position:absolute;left:0;top:0;bottom:0;width:8%;background:linear-gradient(90deg,rgba(0,0,0,.38),rgba(255,255,255,.14) 55%,rgba(0,0,0,.18));z-index:2}",
 ".kt-kapak b{display:-webkit-box;-webkit-box-orient:vertical;-webkit-line-clamp:5;overflow:hidden;font-weight:700;line-height:1.08;overflow-wrap:break-word;letter-spacing:-.01em}",
 ".kt-kapak b::after{content:'';display:block;width:30%;height:2px;margin-top:.55em;background:var(--km)}",
 ".kt-kapak em{margin-top:auto;font-style:normal;letter-spacing:.07em;opacity:.9;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}",
 ".kt-kapak small{opacity:.62;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-family:-apple-system,system-ui,sans-serif;letter-spacing:.02em}",
 ".kt-v1::before{content:'';position:absolute;inset:6% 7% 6% 13%;border:1px solid var(--km);opacity:.55;pointer-events:none}",
 ".kt-v2 b{margin-top:22%;margin-left:-6%;margin-right:-12%;padding:.45em 12% .5em 6%;background:var(--km);color:var(--k2)}",
 ".kt-v2 b::after{display:none}",
 ".kt-s{width:50px;height:72px;padding:9px 5px 6px 9px}.kt-s b{font-size:7px;-webkit-line-clamp:4}.kt-s em,.kt-s small{display:none}",
 ".kt-m{width:106px;height:152px;padding:15px 9px 10px 15px}.kt-m b{font-size:14px}.kt-m em{font-size:8.5px}.kt-m small{font-size:7.5px;margin-top:2px}",
 ".kt-l{width:124px;height:178px;padding:17px 10px 11px 17px}.kt-l b{font-size:17px}.kt-l em{font-size:10px}.kt-l small{font-size:8.5px;margin-top:3px}",
 ".kt-m.kt-uzun b{font-size:11.5px}.kt-l.kt-uzun b{font-size:14px}.kt-s.kt-uzun b{font-size:6px}",
 /* sekmeler */
 "#icerik .segment.kt-segment{position:sticky!important;top:-14px;z-index:6;margin:-14px -16px 16px!important;padding:12px 16px 10px!important;background:var(--bg)!important}","#icerik .segment.kt-segment>button{padding:9px 13px!important}",
 /* raf */
 ".kt-raf-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin:2px 0 12px}",
 ".kt-raf-bas h2,.kt-bolum h2{font-family:var(--disp);font-size:22px;font-weight:700;line-height:1.1;margin:0}",
 ".kt-raf-bas span,.kt-bolum-bas span{font-size:12px;color:var(--mut);white-space:nowrap}",
 ".kt-raf{display:flex;gap:14px;overflow-x:auto;scroll-snap-type:x mandatory;scroll-padding:0 16px;padding:12px 16px 2px;margin:-8px -16px 0;scrollbar-width:none}",
 ".kt-raf::-webkit-scrollbar{display:none}",
 ".kt-raf-oge{flex:none;width:112px;scroll-snap-align:start;text-align:left;display:flex;flex-direction:column;gap:9px;padding:0;background:none;border:0;color:inherit;cursor:pointer}",
 ".kt-raf-kap{position:relative;padding:0 3px 10px;align-self:flex-start}",
 ".kt-raf-kap::after{content:'';position:absolute;left:-10px;right:-12px;bottom:0;height:10px;border-radius:2px;background:linear-gradient(180deg,#2a3768,#1a2349);box-shadow:0 8px 14px -6px rgba(0,0,0,.7)}",
 ".kt-no{position:absolute;z-index:3;top:-7px;left:-5px;min-width:28px;height:28px;padding:0 6px;border-radius:14px;display:grid;place-items:center;font:700 16px/1 var(--disp);background:var(--paper);color:var(--paperInk);box-shadow:0 4px 10px -4px rgba(0,0,0,.6)}",
 ".kt-no.bir{background:#F2B33D;color:#2a1d00}",
 ".kt-raf-oge strong{display:-webkit-box;-webkit-box-orient:vertical;-webkit-line-clamp:2;overflow:hidden;font-size:13px;line-height:1.25;font-weight:700}",
 ".kt-raf-oge span{font-size:12px;color:var(--mut);margin-top:-5px}",
 ".kt-sayilar{display:flex;gap:0;margin:18px 0 22px;border-top:1px solid var(--line2);border-bottom:1px solid var(--line2)}",
 ".kt-sayilar div{flex:1;padding:11px 4px;text-align:center}.kt-sayilar div+div{border-left:1px solid var(--line)}",
 ".kt-sayilar b{display:block;font:700 21px/1.1 var(--disp);font-variant-numeric:tabular-nums}.kt-sayilar small{font-size:11.5px;color:var(--mut)}",
 /* katalog */
 ".kt-bolum{margin:22px 0 10px}.kt-bolum-bas{display:flex;align-items:baseline;justify-content:space-between;gap:10px;margin-bottom:10px}",
 ".kt-ara{position:relative;margin:0 0 10px}.kt-ara svg{position:absolute;left:12px;top:50%;width:17px;height:17px;transform:translateY(-50%);color:var(--mut);pointer-events:none}",
 ".kt-ara input{display:block;width:100%;box-sizing:border-box;padding:12px 12px 12px 38px;border-radius:12px;background:var(--panel);border:1px solid var(--line2);color:var(--txt);font-size:15px}",
 ".kt-liste{display:flex;flex-direction:column;background:var(--panel);border:1px solid var(--line);border-radius:16px;overflow:hidden}",
 ".kt-satir{display:flex;align-items:center;gap:13px;padding:12px 13px;cursor:pointer;min-width:0}",
 ".kt-satir+.kt-satir{border-top:1px solid var(--line)}",
 ".kt-satir:active{background:rgba(255,255,255,.03)}",
 ".kt-satir-bilgi{flex:1;min-width:0}",
 ".kt-satir-bilgi h3{font-family:Georgia,'Times New Roman',serif;font-size:16px;font-weight:700;line-height:1.25;margin:0 0 3px;overflow-wrap:anywhere}",
 ".kt-satir-bilgi p{margin:0;font-size:12.5px;color:var(--mut);line-height:1.4;overflow-wrap:anywhere}",
 ".kt-satir-bilgi .kt-mini{display:flex;flex-wrap:wrap;gap:4px 12px;margin-top:6px;font-size:12px;color:var(--txt2)}",
 ".kt-satir-bilgi .kt-mini b{font-variant-numeric:tabular-nums;color:var(--txt)}",
 ".kt-satir-eylem{flex:none;display:flex;flex-direction:column;align-items:flex-end;gap:6px}",
 ".kt-al{border:0;border-radius:10px;padding:9px 11px;font-weight:800;font-size:13px;background:var(--ink);color:#fff;white-space:nowrap;cursor:pointer}",
 ".kt-al:disabled{opacity:.5}",
 ".kt-etiket{font-size:11.5px;font-weight:700;color:var(--mut);white-space:nowrap}",
 ".kt-etiket.iyi{color:var(--good)}.kt-etiket.mor{color:var(--ink2)}",
 ".kt-bos{padding:22px 16px;text-align:center;color:var(--mut);font-size:14px;line-height:1.5}",
 /* paneller ve sıralamalar */
 ".kt-panel{background:var(--panel);border:1px solid var(--line);border-radius:18px;padding:16px 15px;margin:0 0 14px}",
 ".kt-panel h3{font-family:var(--disp);font-size:20px;font-weight:700;margin:0 0 3px}",
 ".kt-panel>p,.kt-not{margin:0;color:var(--mut);font-size:12.5px;line-height:1.45}",
 ".kt-sira{list-style:none;margin:12px 0 0;padding:0}",
 ".kt-sira li{display:flex;align-items:center;gap:12px;padding:10px 0;min-width:0;cursor:pointer}",
 ".kt-sira li+li{border-top:1px solid var(--line)}",
 ".kt-sira .kt-rank{width:30px;flex:none;text-align:center;font:700 26px/1 var(--disp);color:var(--txt2);font-variant-numeric:tabular-nums}",
 ".kt-sira li:first-child .kt-rank{color:#F2B33D}",
 ".kt-sira .kt-ad{flex:1;min-width:0}.kt-sira .kt-ad b{display:block;font-size:14.5px;line-height:1.25;overflow-wrap:anywhere}",
 ".kt-sira .kt-ad small{display:block;font-size:12px;color:var(--mut);margin-top:2px;overflow-wrap:anywhere}",
 ".kt-sira .kt-deger{flex:none;text-align:right}.kt-sira .kt-deger b{display:block;font:700 19px/1.1 var(--disp);font-variant-numeric:tabular-nums}",
 ".kt-sira .kt-deger small{font-size:11px;color:var(--mut)}",
 ".kt-hareket{display:inline-flex;align-items:center;gap:2px;font-size:11px;font-weight:800;margin-top:2px}",
 ".kt-hareket svg{width:9px;height:9px}.kt-hareket.ust{color:var(--good)}.kt-hareket.alt{color:var(--al2)}.kt-hareket.yeni{color:var(--ink2)}.kt-hareket.ayni{color:var(--faint)}",
 ".kt-cubuk{height:6px;border-radius:6px;background:rgba(255,255,255,.07);margin-top:7px;overflow:hidden}.kt-cubuk i{display:block;height:100%;border-radius:6px;background:linear-gradient(90deg,var(--ink),var(--ink2))}",
 ".kt-sira li:first-child .kt-cubuk i{background:linear-gradient(90deg,#c98b14,#F2B33D)}",
 ".kt-sen{display:inline-block;margin-left:6px;padding:1px 6px;border-radius:5px;font-size:10.5px;font-weight:800;background:var(--inkbg);color:var(--ink2);vertical-align:2px}",
 ".kt-sayac-bas{display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;margin-top:6px;font-size:12px;color:var(--mut)}",
 ".kt-sayac-bas b{color:var(--txt);font-variant-numeric:tabular-nums}",
 /* imza bileti */
 ".kt-bilet{display:flex;min-width:0;margin:0 0 12px;border-radius:18px;background:var(--panel);border:1px solid var(--line2);overflow:hidden;position:relative}",
 ".kt-bilet-tarih{flex:none;width:76px;padding:14px 6px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;background:var(--paper);color:var(--paperInk);position:relative}",
 ".kt-bilet-tarih::after{content:'';position:absolute;right:-1px;top:8px;bottom:8px;border-right:2px dashed rgba(14,21,48,.35)}",
 ".kt-bilet-tarih b{font:700 34px/1 var(--disp)}.kt-bilet-tarih span{font-size:12px;font-weight:700}.kt-bilet-tarih time{margin-top:6px;font:700 15px/1 var(--disp);font-variant-numeric:tabular-nums;padding:4px 7px;border-radius:7px;background:rgba(14,21,48,.08)}",
 ".kt-bilet-govde{flex:1;min-width:0;padding:13px 14px 14px}",
 ".kt-bilet h4{font-family:Georgia,'Times New Roman',serif;font-size:17px;font-weight:700;line-height:1.25;margin:5px 0 3px;overflow-wrap:anywhere}",
 ".kt-bilet p{margin:0;font-size:12.5px;color:var(--mut);line-height:1.45;overflow-wrap:anywhere}",
 ".kt-bilet p svg{width:13px;height:13px;vertical-align:-2px;margin-right:2px}",
 ".kt-durum{display:inline-flex;align-items:center;gap:6px;font-size:12px;font-weight:800;color:var(--ink2)}",
 ".kt-bilet.canli{border-color:rgba(240,69,75,.55);box-shadow:0 0 0 1px rgba(240,69,75,.18),0 18px 36px -24px rgba(240,69,75,.6)}",
 ".kt-bilet.canli .kt-durum{color:var(--al2)}",
 ".kt-bilet.canli .kt-durum i{width:8px;height:8px;border-radius:50%;background:var(--al);box-shadow:0 0 0 0 rgba(240,69,75,.6);animation:ktNabiz 1.6s infinite}",
 ".kt-bilet.bitti{opacity:.92}.kt-bilet.bitti .kt-bilet-tarih{background:var(--panel2);color:var(--txt2)}.kt-bilet.bitti .kt-bilet-tarih::after{border-color:var(--line2)}.kt-bilet.bitti .kt-bilet-tarih time{background:rgba(255,255,255,.06)}",
 ".kt-bilet.bitti .kt-durum{color:var(--mut)}",
 "@keyframes ktNabiz{0%{box-shadow:0 0 0 0 rgba(240,69,75,.55)}70%{box-shadow:0 0 0 8px rgba(240,69,75,0)}100%{box-shadow:0 0 0 0 rgba(240,69,75,0)}}",
 "@media (prefers-reduced-motion:reduce){.kt-bilet.canli .kt-durum i{animation:none}}",
 ".kt-ilerleme{height:7px;border-radius:7px;background:rgba(255,255,255,.08);overflow:hidden;margin:11px 0 5px}.kt-ilerleme i{display:block;height:100%;border-radius:7px;background:linear-gradient(90deg,var(--al),#ff9a7a)}",
 ".kt-bilet:not(.canli) .kt-ilerleme i{background:linear-gradient(90deg,var(--ink),var(--ink2))}",
 ".kt-bilet small{font-size:12px;color:var(--txt2)}",
 ".kt-bilet-eylem{display:flex;flex-wrap:wrap;gap:7px;margin-top:11px}",
 ".kt-bilet-eylem button{flex:1 1 auto;min-width:0;border:0;border-radius:10px;padding:10px 12px;font-weight:800;font-size:13.5px;cursor:pointer;background:var(--panel2);color:var(--txt)}",
 ".kt-bilet-eylem button.birincil{background:var(--ink);color:#fff}.kt-bilet.canli .kt-bilet-eylem button.birincil{background:var(--al);color:#fff}",
 ".kt-bilet-eylem button:disabled{opacity:.55}",
 ".kt-bilet-eylem .tamam{flex:1 1 auto;display:inline-flex;align-items:center;justify-content:center;padding:10px 12px;border-radius:10px;font-size:13px;font-weight:800;color:var(--good);background:rgba(52,201,138,.1)}",
 ".kt-imza-giris{position:relative;overflow:hidden;border-radius:20px;padding:18px 16px;margin:0 0 18px;background:radial-gradient(120% 140% at 100% 0%,rgba(240,69,75,.22),transparent 55%),linear-gradient(160deg,#1d2650,#151c3b);border:1px solid var(--line2)}",
 ".kt-imza-giris h3{font-family:var(--disp);font-size:23px;font-weight:700;margin:0 0 6px}",
 ".kt-imza-giris p{margin:0 0 12px;color:var(--txt2);font-size:13.5px;line-height:1.5}",
 ".kt-imza-giris ul{margin:0 0 4px;padding:0;list-style:none;display:grid;gap:6px;font-size:12.5px;color:var(--mut)}",
 ".kt-imza-giris li{padding-left:14px;position:relative}.kt-imza-giris li::before{content:'';position:absolute;left:2px;top:7px;width:5px;height:5px;border-radius:50%;background:var(--al2)}",
 ".kt-buyuk{display:flex;align-items:center;justify-content:center;gap:8px;width:100%;margin-top:12px;border:0;border-radius:13px;padding:14px;font-weight:800;font-size:15px;background:var(--paper);color:var(--paperInk);cursor:pointer}",
 ".kt-buyuk svg{width:18px;height:18px}",
 ".kt-afis{display:flex;gap:12px;align-items:center;margin:0 0 18px;padding:12px 14px;border-radius:16px;cursor:pointer;background:linear-gradient(100deg,rgba(240,69,75,.2),rgba(240,69,75,.04));border:1px solid rgba(240,69,75,.4)}",
 ".kt-afis .kt-afis-yazi{flex:1;min-width:0}.kt-afis b{display:block;font-size:14px;line-height:1.3;overflow-wrap:anywhere}.kt-afis small{display:block;font-size:12px;color:var(--txt2);margin-top:2px}",
 ".kt-afis .kt-durum{margin-bottom:2px}.kt-afis.canli .kt-durum{color:var(--al2)}",
 ".kt-afis.canli .kt-durum i{width:8px;height:8px;border-radius:50%;background:var(--al);animation:ktNabiz 1.6s infinite}",
 ".kt-afis .ok{flex:none;font-size:22px;color:var(--txt2)}",
 /* detay */
 ".kt-detay-ust{display:flex;gap:15px;align-items:flex-start;margin:4px 0 12px}",
 ".kt-detay-ust .bilgi{flex:1;min-width:0}",
 ".kt-detay-ust .tur{font-size:12px;font-weight:700;color:var(--ink2)}",
 ".kt-detay-ust h3{font-family:Georgia,'Times New Roman',serif!important;font-size:22px!important;line-height:1.2!important;margin:4px 0 8px!important;overflow-wrap:anywhere}",
 ".kt-detay-ust p{margin:0 0 2px;font-size:13px;color:var(--txt2);overflow-wrap:anywhere}",
 ".kt-rozetler{display:flex;flex-wrap:wrap;gap:6px;margin-top:10px}",
 ".kt-rozet{display:inline-flex;align-items:center;gap:5px;padding:4px 8px;border-radius:7px;font-size:11.5px;font-weight:800;background:var(--panel2);color:var(--txt2)}",
 ".kt-rozet.altin{background:rgba(242,179,61,.16);color:#F2C164}.kt-rozet.kirmizi{background:var(--albg);color:var(--al2)}.kt-rozet.yesil{background:rgba(52,201,138,.13);color:var(--good)}",
 ".kt-ozet{font-family:Georgia,'Times New Roman',serif;font-size:15px;line-height:1.6;color:var(--txt);white-space:pre-line;overflow-wrap:anywhere;margin:0 0 14px}",
 ".kt-istat{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));margin:0 0 6px;border:1px solid var(--line2);border-radius:13px;overflow:hidden}",
 ".kt-istat div{padding:9px 4px;text-align:center}.kt-istat div+div{border-left:1px solid var(--line)}",
 ".kt-istat b{display:block;font:700 17px/1.15 var(--disp);font-variant-numeric:tabular-nums}.kt-istat small{font-size:11px;color:var(--mut)}",
 ".kt-oku{max-height:56vh;overflow:auto;white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.75;font-size:16px;font-family:Georgia,'Times New Roman',serif;color:var(--paperInk);background:var(--paper);padding:18px 16px;border-radius:12px;margin-top:10px;user-select:text;-webkit-user-select:text}",
 /* dosyalarım (26.11.2026) */
 ".kt-dosya{background:var(--panel);border:1px solid var(--line);border-radius:18px;padding:15px 14px;margin:0 0 14px}",
 ".kt-dosya-ust{display:flex;gap:13px;align-items:flex-start;min-width:0}",
 ".kt-dosya-ust .bilgi{flex:1;min-width:0}",
 ".kt-dosya-ust h3{font-family:Georgia,'Times New Roman',serif;font-size:17px;font-weight:700;line-height:1.25;margin:0 0 4px;overflow-wrap:anywhere}",
 ".kt-dosya-ust p{margin:0;font-size:12.5px;color:var(--mut);line-height:1.4}",
 ".kt-yv{margin-top:12px;padding:12px 12px 4px;border-radius:13px;background:var(--panel2);border:1px solid var(--line2)}",
 ".kt-yv-bas{display:flex;justify-content:space-between;align-items:baseline;gap:8px;margin-bottom:8px;min-width:0}",
 ".kt-yv-bas b{font-size:14.5px;overflow-wrap:anywhere}.kt-yv-bas small{flex:none;font-size:11.5px;font-weight:800;color:var(--mut)}",
 ".kt-adimlar{list-style:none;margin:0;padding:0}",
 ".kt-adimlar li{position:relative;padding:0 0 12px 24px;font-size:13.5px;line-height:1.4;color:var(--txt2)}",
 ".kt-adimlar li::before{content:'';position:absolute;left:4px;top:4px;width:10px;height:10px;border-radius:50%;background:var(--panel);border:2px solid var(--line2);box-sizing:border-box}",
 ".kt-adimlar li::after{content:'';position:absolute;left:8px;top:16px;bottom:0;width:2px;background:var(--line2)}",
 ".kt-adimlar li:last-child::after{display:none}",
 ".kt-adimlar li.ok::before{background:var(--good);border-color:var(--good)}",
 ".kt-adimlar li.simdi::before{background:var(--ink2);border-color:var(--ink2);box-shadow:0 0 0 4px rgba(123,97,255,.18)}",
 ".kt-adimlar li.kirmizi::before{background:var(--al2);border-color:var(--al2)}",
 ".kt-adimlar li b{color:var(--txt);font-weight:700}.kt-adimlar li small{display:block;font-size:12px;color:var(--mut);overflow-wrap:anywhere}",
 ".kt-gerekce{display:block;margin-top:4px;padding:8px 10px;border-radius:9px;background:var(--albg);color:var(--txt);font-size:13px;overflow-wrap:anywhere}",
 ".kt-dugmeler{display:flex;flex-wrap:wrap;gap:8px;margin-top:12px}",
 ".kt-dugmeler button{flex:1 1 140px;min-width:0;min-height:44px;border:0;border-radius:11px;padding:10px 12px;font-weight:800;font-size:14px;cursor:pointer;background:var(--panel2);color:var(--txt);white-space:normal}",
 ".kt-dugmeler button.birincil{background:var(--ink);color:#fff}.kt-dugmeler button.tehlike{background:var(--albg);color:var(--al2)}",
 ".kt-yv .kt-dugmeler{margin:2px 0 10px}",
 ".kt-dosya-afis{display:flex;gap:12px;align-items:center;margin:0 0 18px;padding:12px 14px;border-radius:16px;cursor:pointer;background:linear-gradient(100deg,rgba(123,97,255,.2),rgba(123,97,255,.04));border:1px solid rgba(123,97,255,.35)}",
 ".kt-dosya-afis div{flex:1;min-width:0}.kt-dosya-afis b{display:block;font-size:14px;line-height:1.3}.kt-dosya-afis small{display:block;font-size:12px;color:var(--txt2);margin-top:2px}",
 ".kt-dosya-afis .ok{flex:none;font-size:22px;color:var(--txt2)}",
 /* form */
 ".kt-form .alan{margin-bottom:12px}.kt-form label{display:block;font-size:12.5px;font-weight:700;color:var(--txt2);margin-bottom:5px}",
 ".kt-form select{display:block;width:100%;padding:12px;border-radius:11px;background:var(--panel2);border:1px solid var(--line2);color:var(--txt);font-size:15px}",
 ".kt-form .iki{display:grid;grid-template-columns:1.4fr 1fr;gap:8px}",
 ".kt-secim{display:grid;grid-template-columns:1fr 1fr;gap:8px}.kt-secim label{display:flex;align-items:center;gap:8px;margin:0;padding:11px 10px;border-radius:11px;background:var(--panel2);border:1px solid var(--line2);font-size:13.5px;color:var(--txt)}",
 ".kt-tahmin{margin:4px 0 12px;padding:12px 13px;border-radius:13px;background:var(--panel2);border:1px solid var(--line2);font-size:13px;line-height:1.5;color:var(--txt2)}",
 ".kt-tahmin b{color:var(--txt)}.kt-tahmin .hata{color:var(--al2)}",
 "@media(max-width:350px){.kt-istat{grid-template-columns:repeat(2,minmax(0,1fr))}.kt-istat div:nth-child(3){border-left:0}.kt-istat div:nth-child(n+3){border-top:1px solid var(--line)}.kt-bilet-tarih{width:64px}.kt-bilet-tarih b{font-size:28px}.kt-satir-eylem .kt-al{padding:8px 9px;font-size:12px}}",
 "@media(min-width:700px){.kt-liste.kt-iki{display:grid;grid-template-columns:1fr 1fr}.kt-liste.kt-iki .kt-satir+.kt-satir{border-top:0}.kt-liste.kt-iki .kt-satir{border-bottom:1px solid var(--line)}}"
 ].join("");
 document.head.appendChild(css);
}

/* ---------- Kapak üretimi ---------- */
var PALET=[
 ["#123F4D","#0B2A35","#E8C16A","#F3F0E8"],["#5E1A2A","#3E0F1B","#F0D5A2","#FBEFE4"],
 ["#1E3B2A","#12271B","#D9C792","#EEF1E6"],["#1B2A5C","#101A3E","#F4F6FB","#F4F6FB"],
 ["#46224F","#2C1433","#F2BFD3","#F8EEF4"],["#2A2C33","#17181C","#F2B33D","#F1F1EE"],
 ["#6E2F14","#4A1D0A","#F4DEC2","#FBF3EA"],["#DCE1EC","#C5CCDD","#7B61FF","#1B2140"],
 ["#0E5A4A","#073A30","#9FE3C9","#EAF7F2"],["#24305E","#7B61FF","#FFFFFF","#FFFFFF"]
];
function ozet(s){var h=2166136261;for(var i=0;i<s.length;i++){h^=s.charCodeAt(i);h=Math.imul(h,16777619);}return h>>>0;}
function kapak(k,boy){
 var h=ozet(String(k.id)+"|"+String(k.baslik||"")),p=PALET[h%PALET.length],v=(h>>>5)%3,t=String(k.baslik||"Kitap");
 // Uzun Türkçe kelimeler ortadan bölünmesin: en uzun kelimeye göre yazı küçülür
 var enUzun=t.split(/\s+/).reduce(function(m,w){return Math.max(m,w.length);},0);
 var taban={s:7,m:14,l:17}[boy]||14,olc=enUzun>15?.68:enUzun>12?.78:enUzun>10?.88:1;
 if(t.length>26)olc=Math.min(olc,.82);
 if(v===2)olc*=.94;
 return '<div class="kt-kapak kt-'+boy+' kt-v'+v+'" style="--k1:'+p[0]+';--k2:'+p[1]+';--km:'+p[2]+';--ky:'+p[3]+'" aria-hidden="true">'+
  '<i class="kt-sirt"></i><b style="font-size:'+(taban*olc).toFixed(1)+'px">'+e(t)+'</b><em>'+e(k.yazar||"")+'</em><small>'+e(k.yayinevi_ad||"")+'</small></div>';
}

/* ---------- Veri yardımcıları ---------- */
/* 01.01.2027: 1.800 kitapta ekran telefonu 4-15 sn donduruyordu. Liste ve haritalar veri değişmedikçe bir kez kurulur; katalog parça parça çizilir. */
var KON={v:null,l:[],m:{}},HON={r:null,m:{}};
function kitapKur(){
 if(KON.v===veri)return KON;
 var l=(Array.isArray(veri&&veri.kitaplar)?veri.kitaplar:[]).filter(function(k){return k&&k.durum==="yayinda"&&id(k.id);}),m={};
 l.forEach(function(k){if(!m[id(k.id)])m[id(k.id)]=k;});
 KON={v:veri,l:l,m:m,yeni:null,ara:null};return KON;
}
function kitaplar(){return kitapKur().l.slice();}
function kitapBul(x){return kitapKur().m[id(x)];}
function haftaMap(){if(HON.r!==rek){var m={};((rek&&rek.haftalik)||[]).forEach(function(x){m[id(x.kitap_id)]=x;});HON={r:rek,m:m};}return HON.m;}
var KAT_ADIM=40,katSon=KAT_ADIM,katZ=0;
function aramaYazi(k){return [k.baslik,k.yazar,k.tur,k.yayinevi_ad].join(" ").toLocaleLowerCase("tr-TR");}
function katListe(){
 var o=kitapKur(),a=arama.trim().toLocaleLowerCase("tr-TR");
 if(!o.yeni)o.yeni=o.l.slice().sort(function(x,y){return id(y.id)-id(x.id);});
 if(!a)return o.yeni;
 if(!o.ara)o.ara=o.yeni.map(aramaYazi);
 return o.yeni.filter(function(k,i){return o.ara[i].indexOf(a)>=0;});
}
function katDevam(l){return l.length>katSon?'<button type="button" class="btn ikinci" id="soKitapDevam" style="margin-top:10px" onclick="soKitapDevam()">Daha fazla göster ('+e(sayi(l.length-katSon))+' kitap daha)</button>':'';}
function gecenMap(){var m={};((rek&&rek.gecen)||[]).forEach(function(x){m[id(x.kitap_id)]=x;});return m;}
function imzaliMi(kid){return ((rek&&rek.imzali)||[]).some(function(x){return id(x)===id(kid);});}
function imzalar(){return Array.isArray(rek&&rek.imza)?rek.imza:[];}
function duzenlenebilir(){return Array.isArray(rek&&rek.duzenlenebilir)?rek.duzenlenebilir:[];}
function hareket(simdiki,eski){
 if(!simdiki)return "";
 if(!eski)return '<span class="kt-hareket yeni">yeni</span>';
 if(eski>simdiki)return '<span class="kt-hareket ust" title="'+(eski-simdiki)+' sıra yükseldi">▲'+(eski-simdiki)+'</span>';
 if(eski<simdiki)return '<span class="kt-hareket alt" title="'+(simdiki-eski)+' sıra düştü">▼'+(simdiki-eski)+'</span>';
 return '<span class="kt-hareket ayni">aynı</span>';
}
function eylemHtml(k){
 var satin=k.aldim===true,benim=k.yazar_benim===true,stok=Number(k.stok)||0;
 if(benim)return '<span class="kt-etiket mor">Yazarı sensin</span>';
 if(satin)return '<span class="kt-etiket iyi">'+(imzaliMi(k.id)?"İmzalı nüshan var":"Kütüphanende")+'</span>';
 if(stok<=0)return '<span class="kt-etiket">Stok tükendi</span>';
 return '<button type="button" class="kt-al" onclick="event.stopPropagation();soKitapSatinal('+id(k.id)+')">'+e(para(k.fiyat))+'</button>';
}

/* ---------- Bölümler ---------- */
function afisHtml(){
 var t=simdiMs(),l=imzalar().filter(function(x){return x.durum==="canli";});
 var ev=l[0]||imzalar().filter(function(x){return x.durum==="planli"&&new Date(x.baslangic)-t<48*3600e3;})[0];
 if(!ev)return "";
 var canli=ev.durum==="canli",z=trTarih(ev.baslangic);
 return '<div class="kt-afis'+(canli?' canli':'')+'" role="button" tabindex="0" onclick="soKitapSekme(\'imza\')" onkeydown="if(event.key===\'Enter\')soKitapSekme(\'imza\')">'+
  '<div class="kt-afis-yazi"><span class="kt-durum">'+(canli?'<i></i>İmza masası açık':'Yaklaşan imza günü')+'</span>'+
  '<b>'+e(ev.yazar)+' · '+e(ev.baslik)+'</b><small>'+e(ekDe(ev.il_ad))+(canli?', kapanışa <span data-kt-sayac="'+e(ev.bitis)+'">'+e(kalanYaz(new Date(ev.bitis)-t))+'</span>':', '+e(z.g+" "+z.a+" "+z.s))+(l.length>1?' · '+(l.length-1)+' masa daha':'')+'</small></div>'+
  '<span class="ok" aria-hidden="true">›</span></div>';
}
function rafHtml(){
 var hm=haftaMap(),list=kitaplar(),haftalik=((rek&&rek.haftalik)||[]).map(function(x){return kitapBul(x.kitap_id);}).filter(Boolean);
 var baslik="Bu haftanın çok satanları",alt=(rek&&rek.hafta?rek.hafta.no+". hafta":"");
 var raf=haftalik.slice(0,8);
 if(!raf.length){
  raf=list.slice().sort(function(a,b){return (Number(b.satilan)||0)-(Number(a.satilan)||0)||id(b.id)-id(a.id);}).slice(0,8);
  baslik="Çok satanlar";alt="Tüm zamanlar";
 }
 if(!raf.length)return '<div class="kt-panel"><div class="kt-bos">Henüz basılmış kitap yok. İlk kitabı sen yazıp bir yayınevine sunabilirsin.</div>'+yazBtn()+'</div>';
 return '<div class="kt-raf-bas"><h2>'+e(baslik)+'</h2><span>'+e(alt)+'</span></div>'+
  '<div class="kt-raf" role="list">'+raf.map(function(k,i){
   var adet=hm[id(k.id)]?hm[id(k.id)].adet:null;
   return '<button type="button" role="listitem" class="kt-raf-oge" onclick="soKitapDetay('+id(k.id)+')" aria-label="'+e((i+1)+". "+k.baslik)+'">'+
    '<span class="kt-raf-kap"><span class="kt-no'+(i===0?' bir':'')+'">'+(i+1)+'</span>'+kapak(k,"m")+'</span>'+
    '<strong>'+e(k.baslik)+'</strong><span>'+(adet!=null?e(sayi(adet))+" adet bu hafta":e(sayi(k.satilan))+" adet")+'</span></button>';
  }).join("")+'</div>';
}
function sayilarHtml(){
 var list=kitaplar(),pub=((rek&&rek.yayinevleri)||[]).filter(function(y){return Number(y.kitap)>0;}).length||(Array.isArray(veri&&veri.yayinevleri)?veri.yayinevleri.length:0);
 var toplam=list.reduce(function(n,k){return n+(Number(k.satilan)||0);},0);
 var hafta=((rek&&rek.haftalik)||[]).reduce(function(n,x){return n+(Number(x.adet)||0);},0);
 return '<div class="kt-sayilar"><div><b>'+sayi(list.length)+'</b><small>Kitap</small></div><div><b>'+sayi(pub)+'</b><small>Yayınevi</small></div>'+
  '<div><b>'+sayi(rek?hafta:toplam)+'</b><small>'+(rek?"Bu hafta satış":"Toplam satış")+'</small></div></div>';
}
function satirHtml(k){
 var hm=haftaMap()[id(k.id)];
 return '<div class="kt-satir" role="button" tabindex="0" onclick="soKitapDetay('+id(k.id)+')" onkeydown="if(event.key===\'Enter\')soKitapDetay('+id(k.id)+')">'+
  kapak(k,"s")+'<div class="kt-satir-bilgi"><h3>'+e(k.baslik)+'</h3><p>'+e(k.yazar||"Bilinmiyor")+' · '+e(k.yayinevi_ad||"—")+'</p>'+
  '<div class="kt-mini"><span><b>'+e(sayi(k.satilan))+'</b> satış</span>'+(hm?'<span><b>'+e(sayi(hm.adet))+'</b> bu hafta</span>':'')+'<span>'+e(k.tur||"Kitap")+'</span></div></div>'+
  '<div class="kt-satir-eylem">'+eylemHtml(k)+'</div></div>';
}
function yazBtn(){
 return (typeof window.ucYeniAc==="function"?'<button type="button" class="btn ikinci" onclick="ucYeniAc(\'kitap\')">Kitap yaz ya da yayınevini yönet</button>':'')+(window.ONP&&ONP.itirazlar?'<button type="button" class="btn ikinci" onclick="ONP.itirazlar()">Hak itirazları</button>':'');
}
function vitrinHtml(){
 var hepsi=kitapKur().l,kat=katListe();
 return dosyaAfisHtml()+afisHtml()+rafHtml()+sayilarHtml()+
  '<div class="kt-bolum"><div class="kt-bolum-bas"><h2>Katalog</h2><span>'+e(sayi(hepsi.length))+' kitap</span></div>'+
  '<div class="kt-ara">'+SVG.ara+'<input type="search" id="soKitapAra" aria-label="Kitap, yazar veya yayınevi ara" placeholder="Kitap, yazar ya da yayınevi ara" value="'+e(arama)+'" oninput="soKitapFiltre(this.value)"></div>'+
  '<div class="kt-liste kt-iki" id="soKitapKatalog">'+(hepsi.length?kat.slice(0,katSon).map(satirHtml).join(""):'<div class="kt-bos">Katalogda henüz kitap yok.</div>')+'</div><div id="soKitapDevamYer">'+katDevam(kat)+'</div>'+
  '<p class="kt-not" id="soKitapAraBos"'+(kat.length||!hepsi.length?' hidden':'')+' style="margin-top:10px">Aramana uyan kitap yok.</p></div>'+
  '<div style="margin-top:16px">'+yazBtn()+'</div>';
}
function geriSayimHtml(){
 if(!rek||!rek.hafta)return "";
 return '<div class="kt-sayac-bas"><span>Hafta Pazartesi 00:00\'da kapanır, liste Türkiye Gündem\'de açıklanır.</span><span>Kalan <b data-kt-sayac="'+e(rek.hafta.bit)+'">'+e(kalanYaz(new Date(rek.hafta.bit)-simdiMs()))+'</b></span></div>';
}
function listeHtml(){
 if(!rek)return '<div class="kt-panel"><div class="kt-bos">Haftalık liste şu anda yüklenemedi. Biraz sonra tekrar dene.</div></div>';
 var gm=gecenMap(),h=(rek.haftalik||[]).filter(function(x){return kitapBul(x.kitap_id);});
 var en=h.length?Number(h[0].adet)||1:1;
 var sira=h.length?'<ol class="kt-sira">'+h.slice(0,10).map(function(x){
   var k=kitapBul(x.kitap_id),g=gm[id(x.kitap_id)];
   return '<li onclick="soKitapDetay('+id(k.id)+')"><span class="kt-rank">'+x.sira+'</span>'+kapak(k,"s")+
    '<div class="kt-ad"><b>'+e(k.baslik)+(k.yazar_benim?'<span class="kt-sen">Sen</span>':'')+'</b><small>'+e(k.yazar)+' · '+e(k.yayinevi_ad)+'</small>'+
    '<div class="kt-cubuk"><i style="width:'+Math.max(4,Math.round((Number(x.adet)||0)/en*100))+'%"></i></div></div>'+
    '<div class="kt-deger"><b>'+e(sayi(x.adet))+'</b><small>adet</small><div>'+hareket(x.sira,g&&g.sira)+'</div></div></li>';
  }).join("")+'</ol>':'<div class="kt-bos">Bu hafta henüz satış yok. İlk satış listeyi açar.</div>';
 var gecen=(rek.gecen||[]).filter(function(x){return kitapBul(x.kitap_id);}).slice(0,5);
 var tum=kitaplar().slice().sort(function(a,b){return (Number(b.satilan)||0)-(Number(a.satilan)||0);}).slice(0,5);
 var kisa=function(arr,f,adetAl){return '<ol class="kt-sira">'+arr.map(function(x,i){var k=f(x);return '<li onclick="soKitapDetay('+id(k.id)+')"><span class="kt-rank">'+(i+1)+'</span><div class="kt-ad"><b>'+e(k.baslik)+'</b><small>'+e(k.yazar)+'</small></div><div class="kt-deger"><b>'+e(sayi(adetAl(x,k)))+'</b><small>adet</small></div></li>';}).join("")+'</ol>';};
 return '<section class="kt-panel"><h3>'+e(rek.hafta.no)+'. hafta çok satanlar</h3><p>Satış adedine göre. Oklar geçen haftaya göre sırayı gösterir.</p>'+geriSayimHtml()+sira+'</section>'+
  (gecen.length?'<section class="kt-panel"><h3>Geçen hafta</h3>'+kisa(gecen,function(x){return kitapBul(x.kitap_id);},function(x){return x.adet;})+'</section>':'')+
  (tum.length?'<section class="kt-panel"><h3>Tüm zamanların en çok satanları</h3>'+kisa(tum,function(k){return k;},function(x,k){return k.satilan;})+'</section>':'');
}
function yayineviHtml(){
 if(!rek)return '<div class="kt-panel"><div class="kt-bos">Yayınevi sıralaması şu anda yüklenemedi.</div></div>';
 var y=(rek.yayinevleri||[]).filter(function(x){return Number(x.kitap)>0||Number(x.toplam_adet)>0;});
 var en=Math.max(1,Number(y[0]&&y[0].hafta_adet)||0);
 var yl=y.length?'<ol class="kt-sira">'+y.map(function(x,i){
   var ga=Number(x.gecen_adet)||0,ha=Number(x.hafta_adet)||0;
   var sh=sahipBul(x);
   return '<li style="cursor:default"><span class="kt-rank">'+(i+1)+'</span><div class="kt-ad"><b>'+e(x.ad)+(x.benim?'<span class="kt-sen">Senin</span>':'')+'</b>'+
    '<small>'+(sh?'Sahibi '+e(sh)+' · ':'')+e(sayi(x.kitap))+' kitap · toplam '+e(sayi(x.toplam_adet))+' satış'+(Number(x.imza)>0?' · '+e(sayi(x.imza))+' imza günü':'')+'</small>'+
    '<div class="kt-cubuk"><i style="width:'+Math.max(ha?4:0,Math.round(ha/en*100))+'%"></i></div></div>'+
    '<div class="kt-deger"><b>'+e(sayi(ha))+'</b><small>bu hafta</small><div class="kt-not">'+e(para(x.hafta_ciro))+'</div></div></li>';
  }).join("")+'</ol>':'<div class="kt-bos">Henüz kitap basan yayınevi yok.</div>';
 var yz=(rek.yazarlar||[]);
 var yzl=yz.length?'<ol class="kt-sira">'+yz.slice(0,10).map(function(x,i){
   return '<li style="cursor:default"><span class="kt-rank">'+(i+1)+'</span><div class="kt-ad"><b>'+e(x.kad)+(x.benim?'<span class="kt-sen">Sen</span>':'')+'</b><small>'+e(sayi(x.kitap))+' kitap · bu hafta '+e(sayi(x.hafta_adet))+' satış</small></div>'+
    '<div class="kt-deger"><b>'+e(sayi(x.toplam_adet))+'</b><small>toplam</small></div></li>';
  }).join("")+'</ol>':'<div class="kt-bos">Henüz yayımlanmış yazar yok.</div>';
 return '<section class="kt-panel"><h3>Yayınevleri yarışı</h3><p>Bu haftaki satış adedine göre sıralanır; tutar bu haftanın cirosudur.</p>'+geriSayimHtml()+yl+'</section>'+
  '<section class="kt-panel"><h3>Yazarlar</h3><p>Toplam satışa göre ilk 10 yazar.</p>'+yzl+'</section>'+tumYayinevleriHtml()+yazBtn();
}
/* 25.11.2026: yayınevi sahipleri — uc_kitap_panel yayinevleri {sahip, bekleyen, yayinlanan} */
function panelYayinevleri(){return Array.isArray(veri&&veri.yayinevleri)?veri.yayinevleri:[];}
function sahipBul(x){var p=panelYayinevleri().filter(function(y){return (x.id!=null&&id(y.id)===id(x.id))||y.ad===x.ad;})[0];return p&&p.sahip?p.sahip:"";}
function tumYayinevleriHtml(){
 var l=panelYayinevleri().slice().sort(function(a,b){return String(a.ad).localeCompare(String(b.ad),"tr");});
 if(!l.length)return "";
 return '<section class="kt-panel"><h3>Bütün yayınevleri</h3><p>Kitabını göndermeden önce yayınevinin sahibine ve bekleyen dosya sayısına bak.</p><ol class="kt-sira">'+l.map(function(y){
   return '<li style="cursor:default"><div class="kt-ad"><b>'+e(y.ad)+'</b><small>'+(y.sahip?'Sahibi '+e(y.sahip):'Sahibi belirsiz')+'</small></div>'+
    '<div class="kt-deger"><b>'+e(sayi(y.bekleyen))+'</b><small>bekleyen dosya</small><div class="kt-not">'+e(sayi(y.yayinlanan))+' yayımlanan</div></div></li>';
  }).join("")+'</ol></section>';
}
function biletHtml(ev){
 var t=simdiMs(),z=trTarih(ev.baslangic),canli=ev.durum==="canli",bitti=ev.durum==="bitti";
 var hedef=Math.max(1,Number(ev.hedef)||Number(ev.satis)||1),yuzde=Math.min(100,Math.round((Number(ev.satis)||0)/hedef*100));
 var durum=canli?'<i></i>Masa açık · kapanışa <span data-kt-sayac="'+e(ev.bitis)+'">'+e(kalanYaz(new Date(ev.bitis)-t))+'</span>':
  bitti?'Tamamlandı':'<span data-kt-sayac="'+e(ev.baslangic)+'">'+e(kalanYaz(new Date(ev.baslangic)-t))+'</span> sonra';
 var b=[];
 if(canli&&!ev.yazar_benim&&!ev.aldim&&Number(ev.stok)>0)b.push('<button type="button" class="birincil" onclick="soImzaAl('+id(ev.id)+')">İmzalı nüsha al · '+e(para(ev.fiyat))+'</button>');
 if(ev.imzali_aldim)b.push('<span class="tamam">İmzalı nüshan alındı</span>');
 else if(canli&&ev.aldim&&!ev.yazar_benim)b.push('<span class="tamam">Kitap zaten kütüphanende</span>');
 if(!bitti&&!ev.benim&&!ev.yazar_benim){
  if(ev.katildim){if(!ev.imzali_aldim)b.push('<span class="tamam">Katılıyorsun</span>');}
  else b.push('<button type="button" class="'+(canli?'':'birincil')+'" onclick="soImzaKatil('+id(ev.id)+')">'+(canli?"Masaya uğra":"Katılacağım")+'</button>');
 }
 if(ev.benim&&ev.durum==="planli")b.push('<button type="button" onclick="soImzaIptal('+id(ev.id)+')">İptal et</button>');
 var alt=bitti?e(sayi(ev.satis))+' nüsha imzalandı · '+e(sayi(ev.katilim))+' okur katıldı':
  e(sayi(ev.satis))+' / '+e(sayi(hedef))+' nüsha · '+e(sayi(ev.katilim))+' okur'+(Number(ev.yerel)>0?' ('+e(sayi(ev.yerel))+' yerel)':'')+(Number(ev.stok)<=0&&canli?' · masada kitap kalmadı':'');
 return '<article class="kt-bilet '+(canli?'canli':bitti?'bitti':'planli')+'">'+
  '<div class="kt-bilet-tarih"><b>'+e(z.g)+'</b><span>'+e(z.a)+'</span><time>'+e(z.s)+'</time></div>'+
  '<div class="kt-bilet-govde"><span class="kt-durum">'+durum+'</span>'+
  '<h4>'+e(ev.baslik)+'</h4><p>'+e(ev.yazar)+' · '+SVG.konum+e(ev.il_ad)+'</p><p>'+e(ev.yayinevi_ad)+(ev.benim?' · Düzenleyen sensin':'')+'</p>'+
  (ev.durum==="planli"?'<p style="margin-top:6px">Masada tahmini '+e(sayi(hedef))+' nüsha; her katılan okur bu sayıyı artırır.</p>':'<div class="kt-ilerleme"><i style="width:'+yuzde+'%"></i></div><small>'+alt+'</small>')+
  (b.length?'<div class="kt-bilet-eylem">'+b.join("")+'</div>':'')+'</div></article>';
}
function imzaHtml(){
 if(!rek)return '<div class="kt-panel"><div class="kt-bos">İmza günleri şu anda yüklenemedi.</div></div>';
 var d=duzenlenebilir(),l=imzalar(),k=rek.kurallar||{};
 var c=l.filter(function(x){return x.durum==="canli";}),p=l.filter(function(x){return x.durum==="planli";}),b=l.filter(function(x){return x.durum==="bitti";});
 var giris='<section class="kt-imza-giris"><h3>İmza günü</h3><p>Yazar ya da yayınevi bir ilin kültür merkezinde '+e(k.sure_saat||3)+' saatlik imza masası kurar. Masa açıkken kitap satılır; büyük şehirde ve katılan okur arttıkça daha çok satılır.</p>'+
  '<ul><li>Salon kirası ilin büyüklüğüne göre değişir ve o ilin belediyesine ödenir.</li><li>Aynı ildeki okurun katılımı iki kat sayılır.</li><li>Stokta en az '+e(k.min_stok||10)+' nüsha olmalı; aynı kitaba '+e(k.bekleme_saat||48)+' saatte bir imza günü.</li></ul>'+
  (d.length?'<button type="button" class="kt-buyuk" onclick="soImzaDuzenleAc()">'+SVG.kalem+'İmza günü düzenle</button>':
   '<p style="margin:12px 0 0;font-size:12.5px;color:var(--mut)">İmza günü düzenlemek için yayımlanmış bir kitabın yazarı ya da yayınevinin yöneticisi olmalısın.</p>')+'</section>';
 var bolum=function(bas,arr,bos){return '<div class="kt-bolum"><div class="kt-bolum-bas"><h2>'+bas+'</h2><span>'+(arr.length?sayi(arr.length):"")+'</span></div>'+(arr.length?arr.map(biletHtml).join(""):'<div class="kt-panel"><div class="kt-bos">'+bos+'</div></div>')+'</div>';};
 return giris+(c.length?bolum("Şimdi imza masasında",c,""):"")+bolum("Yaklaşan imza günleri",p,"Planlanmış imza günü yok. İlk masayı sen kurabilirsin.")+(b.length?bolum("Son imza günleri",b.slice(0,8),""):"");
}
/* ---------- Dosyalarım (26.11.2026) ----------
   Yazar gönderdiği kitabı ve her yayınevindeki aşamasını görür: gönderildi → yayınevi gördü → karar (72 saat).
   Metni okur, başka yayınevine de gönderir (aynı anda en çok 3), bekleyen dosyayı geri çeker.
   Yayınevi yöneticisine gelen dosyalar listelenir. Sunucu: uc_kitap_panel + uc_kitap_islem (kopya_gonder, geri_cek). */
var RET={ret:"Yayınevi reddetti",sure:"Süre doldu, dosya sana iade edildi",geri_cekti:"Dosyayı geri çektin",baska_yayinevi:"Başka yayınevinde yayımlandığı için geri çekildi",haklar_geri:"Baskı tükendiği için haklarını geri aldın"};
function yeniSunucu(){return !!(veri&&veri.inceleme_saat);}
function tumKitaplar(){return Array.isArray(veri&&veri.kitaplar)?veri.kitaplar:[];}
function tumBul(x){var n=id(x);return tumKitaplar().find(function(k){return id(k.id)===n;});}
function benimYayinevleri(){return (Array.isArray(veri&&veri.benim_yayinevleri)?veri.benim_yayinevleri:[]).map(id);}
function eserGruplari(){
 var m={},sira=[];
 tumKitaplar().filter(function(k){return k&&k.yazar_benim===true;}).forEach(function(k){
  var g=id(k.eser)||id(k.id);
  if(!m[g]){m[g]=[];sira.push(g);}
  m[g].push(k);
 });
 return sira.map(function(g){
  var l=m[g].slice().sort(function(a,b){return new Date(b.gonderim||0)-new Date(a.gonderim||0)||id(b.id)-id(a.id);});
  return {eser:g,dosyalar:l,ana:l.find(function(k){return k.durum==="yayinda";})||l[0]};
 }).sort(function(a,b){return new Date(b.ana.gonderim||0)-new Date(a.ana.gonderim||0);});
}
function gelenDosyalar(){
 var b=benimYayinevleri();
 return tumKitaplar().filter(function(k){return k&&k.durum==="teklif"&&b.indexOf(id(k.yayinevi))>=0;});
}
function kisaTarih(ts){var z=trTarih(ts);return z.g?z.g+" "+z.a+" "+z.s:"—";}
function sonKarar(k){
 if(k.son_karar)return new Date(k.son_karar).getTime();
 var g=new Date(k.gonderim||0).getTime();return g?g+(Number(veri&&veri.inceleme_saat)||72)*3600e3:0;
}
function adimlarHtml(k){
 var a=[];
 a.push('<li class="ok"><b>Gönderildi</b><small>'+e(kisaTarih(k.gonderim))+'</small></li>');
 if(k.durum==="teklif"){
  if(yeniSunucu())a.push(k.incelendi?'<li class="ok"><b>Yayınevi dosyanı gördü</b><small>'+e(kisaTarih(k.incelendi))+'</small></li>':'<li class="simdi"><b>Yayınevinin dosyayı açması bekleniyor</b><small>Yayınevi yöneticisine bildirim gitti.</small></li>');
  var son=sonKarar(k);
  a.push('<li class="'+(k.incelendi?"simdi":"")+'"><b>Karar bekleniyor</b><small>'+(son?(yeniSunucu()?'En geç '+e(kisaTarih(son))+' · kalan <span data-kt-sayac="'+e(new Date(son).toISOString())+'">'+e(kalanYaz(son-simdiMs()))+'</span>. Karar çıkmazsa dosya sana iade edilir.':'Gönderimden bu yana '+e(kalanYaz(simdiMs()-new Date(k.gonderim).getTime()))+' geçti.'):'')+'</small></li>');
  a.push('<li><b>Baskı ve yayım</b><small>Yayınevi onaylarsa baskı giderini öder, kitabın vitrine çıkar.</small></li>');
 }else if(k.durum==="yayinda"){
  if(k.incelendi)a.push('<li class="ok"><b>Yayınevi dosyanı gördü</b><small>'+e(kisaTarih(k.incelendi))+'</small></li>');
  a.push('<li class="ok"><b>Onaylandı, basıldı ve yayımlandı</b><small>'+e(kisaTarih(k.yayin||k.karar))+' · '+e(sayi(k.satilan))+' satış · stok '+e(sayi(k.stok))+'</small></li>');
 }else{
  if(k.incelendi&&k.ret_kod!=="geri_cekti")a.push('<li class="ok"><b>Yayınevi dosyanı gördü</b><small>'+e(kisaTarih(k.incelendi))+'</small></li>');
  a.push('<li class="kirmizi"><b>'+e(RET[k.ret_kod]||"Yayınevi reddetti")+'</b><small>'+(k.karar?e(kisaTarih(k.karar)):'')+'</small>'+(k.ret_gerekce?'<span class="kt-gerekce">Gerekçe: '+e(k.ret_gerekce)+'</span>':'')+'</li>');
 }
 return '<ol class="kt-adimlar">'+a.join("")+'</ol>';
}
function durumEtiket(k){
 return k.durum==="yayinda"?"YAYINDA":k.durum==="teklif"?"İNCELEMEDE":k.ret_kod==="geri_cekti"?"GERİ ÇEKİLDİ":k.ret_kod==="sure"?"İADE EDİLDİ":k.ret_kod==="baska_yayinevi"?"GERİ ÇEKİLDİ":k.ret_kod==="haklar_geri"?"HAKLAR SENDE":"REDDEDİLDİ";
}
function eserHtml(g){
 var k=g.ana,yayinda=g.dosyalar.some(function(x){return x.durum==="yayinda";});
 var bekleyen=g.dosyalar.filter(function(x){return x.durum==="teklif";});
 var ozetYazi=yayinda?"Yayında · "+e(k.yayinevi_ad):bekleyen.length?bekleyen.length+" yayınevinde inceleniyor":"Şu an hiçbir yayınevinde değil — yeniden gönderebilirsin";
 var gecmis=g.dosyalar.filter(function(x){return !yayinda||x.durum==="yayinda";});
 if(yayinda)gecmis=g.dosyalar.filter(function(x){return x.durum==="yayinda";});
 var bloklar=gecmis.map(function(x){
  var d=[];
  if(x.durum==="teklif"&&yeniSunucu())d.push('<button type="button" class="tehlike" onclick="soDosyaGeriCek('+id(x.id)+')">Bu yayınevinden geri çek</button>');
  // 22.12.2026 #3202/#3226: haklarını geri alma bu ekranda hiç yoktu (yalnız eski "Kitap ve yayınevi" ekranındaydı)
  var ga=x.durum==="yayinda"&&x.geri_alma,gaNot=ga&&(ga.uygun||ga.zaman)?'<p class="kt-not" style="margin-top:8px">'+e(ga.neden)+'</p>':'';
  if(ga&&ga.uygun)d.push('<button type="button" class="birincil" onclick="soKitapHakGeri('+id(x.id)+')">Haklarını geri al</button>');
  return '<div class="kt-yv"><div class="kt-yv-bas"><b>'+e(x.yayinevi_ad||"Yayınevi")+(x.yayinevi_sahip?' <span class="kt-not">· sahibi '+e(x.yayinevi_sahip)+'</span>':'')+'</b><small>'+durumEtiket(x)+'</small></div>'+adimlarHtml(x)+gaNot+(d.length?'<div class="kt-dugmeler">'+d.join("")+'</div>':'')+'</div>';
 }).join("");
 var b=[];
 b.push('<button type="button" onclick="soDosyaOku('+id(k.id)+')">Kitabımı oku</button>');
 if(yayinda)b.push('<button type="button" class="birincil" onclick="soKitapDetay('+id(k.id)+')">Vitrinde gör</button>');
 else if(yeniSunucu()&&bekleyen.length<3)b.push('<button type="button" class="birincil" onclick="soDosyaGonder('+id(k.id)+')">'+(bekleyen.length?"Başka yayınevine de gönder":"Bir yayınevine gönder")+'</button>');
 else if(!yeniSunucu()&&typeof window.ucYeniAc==="function")b.push('<button type="button" class="birincil" onclick="ucYeniAc(\'kitap\')">Yayınevi işlemleri</button>');
 return '<article class="kt-dosya"><div class="kt-dosya-ust">'+kapak(k,"s")+'<div class="bilgi"><h3>'+e(k.baslik)+'</h3><p>'+e(k.tur||"Kitap")+' · senin fiyatın '+e(para(k.fiyat))+'</p><p style="margin-top:4px;color:var(--txt2);font-weight:700">'+ozetYazi+'</p></div></div>'+
  bloklar+'<div class="kt-dugmeler">'+b.join("")+'</div>'+
  (!yayinda&&bekleyen.length>0&&bekleyen.length<3&&yeniSunucu()?'<p class="kt-not" style="margin-top:8px">Aynı kitabı aynı anda en çok 3 yayınevine sunabilirsin. İlk yayımlayan yayınevi kazanır, diğer dosyalar kendiliğinden geri çekilir.</p>':'')+
  '</article>';
}
function dosyalarHtml(){
 var gr=eserGruplari(),gelen=gelenDosyalar(),out="";
 out+='<section class="kt-panel"><h3>Dosyalarım</h3><p>Yayınevine gönderdiğin kitapları ve her yayınevindeki aşamasını buradan takip edersin. '+(yeniSunucu()?'Yayınevinin karar için '+e(veri.inceleme_saat)+' saati var; karar çıkmazsa dosya sana iade edilir ve hemen başka yayınevine gönderebilirsin.':'')+'</p>'+
  (typeof window.ucYeniAc==="function"?'<div class="kt-dugmeler"><button type="button" class="birincil" onclick="ucYeniAc(\'kitap\')">Yeni kitap yaz ve gönder</button></div>':'')+'</section>';
 if(gelen.length){
  out+='<section class="kt-panel"><h3>Yayınevine gelen dosyalar</h3><p>Yönettiğin yayınevinde karar bekleyen '+e(sayi(gelen.length))+' dosya var. Süresinde karar vermezsen dosya yazarına iade edilir.</p><ol class="kt-sira">'+
   gelen.map(function(k){var son=sonKarar(k);
    return '<li style="cursor:default"><div class="kt-ad"><b>'+e(k.baslik)+'</b><small>'+e(k.yazar||"")+' · '+e(k.yayinevi_ad||"")+'</small></div>'+
     '<div class="kt-deger"><b style="font-size:14px">'+(son?'<span data-kt-sayac="'+e(new Date(son).toISOString())+'">'+e(kalanYaz(son-simdiMs()))+'</span>':'—')+'</b><small>karar için kalan</small></div></li>';
   }).join("")+'</ol>'+(typeof window.ucYeniAc==="function"?'<div class="kt-dugmeler"><button type="button" class="birincil" onclick="ucYeniAc(\'kitap\')">Metni incele ve karar ver</button></div>':'')+'</section>';
 }
 if(!gr.length)out+='<div class="kt-panel"><div class="kt-bos">Henüz bir yayınevine kitap göndermedin. Gönderdiğin kitaplar ve aşamaları burada görünür.</div></div>';
 else out+=gr.map(eserHtml).join("");
 return out;
}
function dosyaAfisHtml(){
 var gr=eserGruplari(),bek=0,iade=0;
 gr.forEach(function(g){
  if(g.dosyalar.some(function(x){return x.durum==="yayinda";}))return;
  var b=g.dosyalar.filter(function(x){return x.durum==="teklif";}).length;
  if(b)bek++;else iade++;
 });
 var gelen=gelenDosyalar().length;
 if(!bek&&!iade&&!gelen)return "";
 var p=[];
 if(bek)p.push(bek+" kitabın incelemede");
 if(iade)p.push(iade+" kitabın yeniden gönderilmeyi bekliyor");
 if(gelen)p.push("yayınevine gelen "+gelen+" dosya karar bekliyor");
 return '<div class="kt-dosya-afis" role="button" tabindex="0" onclick="soKitapSekme(\'dosya\')" onkeydown="if(event.key===\'Enter\')soKitapSekme(\'dosya\')"><div><b>Dosyalarım</b><small>'+e(p.join(" · "))+'</small></div><span class="ok" aria-hidden="true">›</span></div>';
}
/* 03.12.2026 · YAYINEVİM SEKMESİ (Destek #759, Vicyo): yayınevi yöneticisi kendi kitaplarını ve stok durumunu tek yerde görür,
   stoğu biten/azalan kitaba buradan yeni baskı yapar. Veri: uc_kitap_panel (kitaplar, benim_yayinevleri). Baskı: uc_kitap_islem 'yenibaski'
   (yetki, 10–200 adet, gider = adet × fiyat × %40 sunucuda doğrulanır). Sunucu değişikliği yok. */
var yvSuzgec="hepsi",yvAra="",yvYayinevi=0,YV_AZ=10;
try{var _y=sessionStorage.getItem("kt_yv_suzgec");if(_y)yvSuzgec=_y;}catch(_){}
function yvStil(){
 if(document.getElementById("so-kitap-yv-stil"))return;
 var css=document.createElement("style");css.id="so-kitap-yv-stil";
 css.textContent=[
  ".kt-yvs-ozet{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;margin:0 0 12px}",
  ".kt-yvs-ozet button{min-width:0;min-height:64px;padding:10px 6px;border-radius:14px;border:1px solid var(--line);background:var(--panel);color:var(--txt);cursor:pointer;text-align:center}",
  ".kt-yvs-ozet button.aktif{border-color:var(--ink2);box-shadow:0 0 0 1px var(--ink2) inset;background:var(--inkbg)}",
  ".kt-yvs-ozet b{display:block;font:700 22px/1.1 var(--disp);font-variant-numeric:tabular-nums}.kt-yvs-ozet small{display:block;font-size:12px;color:var(--mut);margin-top:3px;line-height:1.25}",
  ".kt-yvs-ozet .bitti b{color:var(--al2)}.kt-yvs-ozet .az b{color:#F2B33D}",
  ".kt-yvs-sec{display:flex;gap:8px;overflow-x:auto;scrollbar-width:none;margin:0 0 10px}.kt-yvs-sec::-webkit-scrollbar{display:none}",
  ".kt-yvs-sec button{flex:none;min-height:40px;padding:8px 13px;border-radius:20px;border:1px solid var(--line2);background:var(--panel);color:var(--txt2);font-weight:700;font-size:13.5px;cursor:pointer;white-space:nowrap}",
  ".kt-yvs-sec button.aktif{background:var(--ink);border-color:var(--ink);color:#fff}",
  ".kt-yvs-stok{display:inline-block;padding:2px 8px;border-radius:7px;font-size:12px;font-weight:800;background:rgba(255,255,255,.06);color:var(--txt2);white-space:nowrap}",
  ".kt-yvs-stok.bitti{background:var(--albg);color:var(--al2)}.kt-yvs-stok.az{background:rgba(242,179,61,.14);color:#F2B33D}",
  ".kt-yvs-baski{border:0;border-radius:10px;min-height:40px;padding:8px 11px;font-weight:800;font-size:13px;background:var(--ink);color:#fff;white-space:nowrap;cursor:pointer}",
  ".kt-yvs-baski.ikinci{background:var(--panel2);color:var(--txt)}",
  ".kt-yvs-hesap{margin:10px 0;padding:11px 12px;border-radius:12px;background:var(--panel2);font-size:14px;line-height:1.55}",
  ".kt-yvs-hesap b{font-variant-numeric:tabular-nums}",
  "#ktYvAdet{display:block;width:100%;min-width:0;box-sizing:border-box;min-height:48px;padding:10px 12px;border-radius:12px;background:var(--panel);border:1px solid var(--line2);color:var(--txt);font-size:16px;color-scheme:dark}",
  ".kt-yvs-toplu{display:flex;gap:12px;align-items:center;margin:0 0 12px;padding:12px 14px;border-radius:16px;background:linear-gradient(100deg,rgba(231,76,60,.16),rgba(231,76,60,.03));border:1px solid rgba(231,76,60,.32)}",
  ".kt-yvs-toplu div{flex:1;min-width:0}.kt-yvs-toplu b{display:block;font-size:14.5px;line-height:1.3}.kt-yvs-toplu small{display:block;font-size:12.5px;color:var(--txt2);margin-top:3px;line-height:1.35}",
  ".kt-yvs-toplu .kt-yvs-baski{flex:none;min-height:44px;padding:10px 14px;font-size:14px}",
  ".kt-yvs-kasa{display:flex;flex-wrap:wrap;gap:6px 14px;margin:0 0 12px;padding:10px 12px;border-radius:12px;background:var(--panel2);font-size:13.5px;line-height:1.4;color:var(--txt2)}",
  ".kt-yvs-kasa b{color:var(--txt);font-variant-numeric:tabular-nums}",
  ".kt-yvs-secim{display:grid;gap:8px;margin:8px 0 0}.kt-yvs-secim button{display:block;width:100%;min-height:48px;padding:10px 12px;border-radius:12px;border:1px solid var(--line2);background:var(--panel);color:var(--txt);font-weight:700;font-size:14.5px;text-align:left;cursor:pointer;white-space:normal}",
  ".kt-yvs-secim button.aktif{border-color:var(--ink2);box-shadow:0 0 0 1px var(--ink2) inset;background:var(--inkbg)}",
  ".kt-yvs-hizli button.aktif{background:var(--ink);border-color:var(--ink);color:#fff}",
  ".kt-yvs-ilerleme{height:8px;border-radius:5px;background:var(--panel);overflow:hidden;margin:10px 0 0}.kt-yvs-ilerleme i{display:block;height:100%;width:0;background:var(--ink);transition:width .2s}",
  ".kt-yvs-hizli{display:flex;flex-wrap:wrap;gap:8px;margin:8px 0 0}.kt-yvs-hizli button{flex:1 1 60px;min-height:44px;border-radius:10px;border:1px solid var(--line2);background:var(--panel);color:var(--txt);font-weight:800;font-size:14px;cursor:pointer}"
 ].join("\n");
 document.head.appendChild(css);
}
function yvYayinevleri(){
 var b=benimYayinevleri(),p=panelYayinevleri(),ad={};
 p.forEach(function(y){ad[id(y.id)]=y.ad;});
 tumKitaplar().forEach(function(k){if(k&&!ad[id(k.yayinevi)]&&k.yayinevi_ad)ad[id(k.yayinevi)]=k.yayinevi_ad;});
 return b.filter(function(x){return x>0;}).map(function(x){return {id:x,ad:ad[x]||("Yayınevi #"+x)};});
}
function yvKitaplar(){
 var b=benimYayinevleri();
 return tumKitaplar().filter(function(k){return k&&k.durum==="yayinda"&&b.indexOf(id(k.yayinevi))>=0&&(!yvYayinevi||id(k.yayinevi)===yvYayinevi);});
}
function yvDurum(k){var s=Number(k.stok)||0;return s<=0?"bitti":s<=YV_AZ?"az":"var";}
function yvSatir(k){
 var hm=haftaMap()[id(k.id)],d=yvDurum(k),s=Number(k.stok)||0;
 return '<div class="kt-satir" role="button" tabindex="0" data-kt-yv="'+e([k.baslik,k.yazar,k.tur].join(" ").toLocaleLowerCase("tr-TR"))+'" onclick="soKitapDetay('+id(k.id)+')" onkeydown="if(event.key===\'Enter\')soKitapDetay('+id(k.id)+')">'+
  kapak(k,"s")+'<div class="kt-satir-bilgi"><h3>'+e(k.baslik)+'</h3><p>'+e(k.yazar||"Bilinmiyor")+(benimYayinevleri().length>1?' · '+e(k.yayinevi_ad||""):'')+'</p>'+
  '<div class="kt-mini"><span class="kt-yvs-stok '+d+'">'+(d==="bitti"?"Stok bitti":"Stok "+e(sayi(s)))+'</span><span><b>'+e(sayi(k.satilan))+'</b> satış</span>'+
  (hm?'<span><b>'+e(sayi(hm.adet))+'</b> bu hafta</span>':'')+'<span>'+e(para(k.fiyat))+'</span></div></div>'+
  '<div class="kt-satir-eylem"><button type="button" class="kt-yvs-baski'+(d==="var"?" ikinci":"")+'" onclick="event.stopPropagation();soYvBaski('+id(k.id)+')">Yeni baskı</button></div></div>';
}
function yayinevimHtml(){
 yvStil();
 var yl=yvYayinevleri();
 if(!yl.length)return '<div class="kt-panel"><div class="kt-bos">Yönettiğin bir yayınevi yok. Bu sekme yalnız yayınevi sahiplerine (en az %50 pay) görünür.</div></div>';
 if(yvYayinevi&&!yl.some(function(y){return y.id===yvYayinevi;}))yvYayinevi=0;
 var hepsi=yvKitaplar(),say={hepsi:hepsi.length,bitti:0,az:0};
 hepsi.forEach(function(k){var d=yvDurum(k);if(d!=="var")say[d]++;});
 var liste=hepsi.filter(function(k){var d=yvDurum(k);return yvSuzgec==="hepsi"||d===yvSuzgec;})
  .sort(function(a,b){return (Number(a.stok)||0)-(Number(b.stok)||0)||String(a.baslik).localeCompare(String(b.baslik),"tr");});
 var gelen=gelenDosyalar().filter(function(k){return !yvYayinevi||id(k.yayinevi)===yvYayinevi;}).length;
 var kutu=function(k,ad,cls){return '<button type="button" class="'+cls+(yvSuzgec===k?" aktif":"")+'" aria-pressed="'+(yvSuzgec===k)+'" onclick="soYvSuzgec(\''+k+'\')"><b>'+e(sayi(say[k]))+'</b><small>'+ad+'</small></button>';};
 return '<section class="kt-panel"><h3>Yayınevim</h3><p>Yayımladığın kitaplar stoğu en az olandan başlayarak sıralanır. Stoğu biten kitap satılamaz; yeni baskıyı buradan yap.</p></section>'+
  (yl.length>1?'<div class="kt-yvs-sec" role="tablist">'+[{id:0,ad:"Tüm yayınevlerim"}].concat(yl).map(function(y){
    return '<button type="button" class="'+(yvYayinevi===y.id?"aktif":"")+'" aria-pressed="'+(yvYayinevi===y.id)+'" onclick="soYvYayinevi('+y.id+')">'+e(y.ad)+'</button>';}).join("")+'</div>':'')+
  '<div class="kt-yvs-ozet">'+kutu("bitti","Stoğu biten","bitti")+kutu("az","Az kalan (≤"+YV_AZ+")","az")+kutu("hepsi","Yayındaki tüm kitaplar","")+'</div>'+
  yvKasaHtml()+
  (say.bitti+say.az>0?'<div class="kt-yvs-toplu"><div><b>'+(say.bitti?e(sayi(say.bitti))+' kitabın stoğu bitti':e(sayi(say.az))+' kitabın stoğu azaldı')+'</b><small>Tek tek uğraşma: hepsine tek dokunuşla yeni baskı yap.</small></div>'+
   '<button type="button" class="kt-yvs-baski" onclick="soYvToplu()">Toplu baskı</button></div>':'')+
  (gelen?'<div class="kt-dosya-afis" role="button" tabindex="0" onclick="soKitapSekme(\'dosya\')" onkeydown="if(event.key===\'Enter\')soKitapSekme(\'dosya\')"><div><b>Karar bekleyen '+e(sayi(gelen))+' dosya</b><small>Yazarlardan gelen kitapları incele, yayımla ya da reddet.</small></div><span class="ok" aria-hidden="true">›</span></div>':'')+
  '<div class="kt-ara">'+SVG.ara+'<input type="search" id="soYvAra" aria-label="Yayınevimin kitaplarında ara" placeholder="Kitap ya da yazar ara" value="'+e(yvAra)+'" oninput="soYvFiltre(this.value)"></div>'+
  '<div class="kt-liste" id="soYvListe">'+(liste.length?liste.map(yvSatir).join(""):'<div class="kt-bos">'+(yvSuzgec==="bitti"?"Stoğu biten kitabın yok.":yvSuzgec==="az"?"Stoğu azalan kitabın yok.":"Yayınevinde henüz yayımlanmış kitap yok.")+'</div>')+'</div>'+
  '<p class="kt-not" id="soYvAraBos" hidden style="margin-top:10px">Aramana uyan kitap yok.</p>';
}
window.soYvSuzgec=function(k){
 yvSuzgec=["hepsi","bitti","az"].indexOf(k)>=0?k:"hepsi";
 try{sessionStorage.setItem("kt_yv_suzgec",yvSuzgec);}catch(_){}
 ciz();
};
window.soKitapYvFiltreUygula=function(){window.soYvFiltre(yvAra);};
window.soYvYayinevi=function(x){yvYayinevi=id(x);ciz();};
window.soYvFiltre=function(q){
 yvAra=String(q||"");
 var a=yvAra.trim().toLocaleLowerCase("tr-TR"),n=0,t=0;
 document.querySelectorAll("#soYvListe [data-kt-yv]").forEach(function(el){
  t++;var g=!a||el.getAttribute("data-kt-yv").indexOf(a)>=0;el.hidden=!g;el.style.display=g?"":"none";if(g)n++;
 });
 var b=document.getElementById("soYvAraBos");if(b)b.hidden=n>0||!a||!t;
};
window.soYvBaski=function(kid){
 var k=tumBul(kid);
 if(!k||k.durum!=="yayinda"||benimYayinevleri().indexOf(id(k.yayinevi))<0){if(typeof toast==="function")toast("Bu kitaba yalnız yayınevinin yöneticisi baskı yapabilir.",true);return;}
 var fiyat=Number(k.fiyat)||0,s=Number(k.stok)||0;
 var m=modal('<h3 style="font-family:Georgia,serif">Yeni baskı</h3><p class="alt">'+e(k.baslik)+' · '+e(k.yazar||"—")+'</p>'+
  '<div class="kt-yvs-hesap">Şu anki stok: <b>'+e(sayi(s))+'</b> · Toplam satış: <b>'+e(sayi(k.satilan))+'</b><br>Satış fiyatı (yazar belirler): <b>'+e(para(fiyat))+'</b></div>'+
  '<div class="alan"><label for="ktYvAdet">Basılacak adet (10–200)</label><input id="ktYvAdet" type="number" inputmode="numeric" min="10" max="200" step="1" value="50"></div>'+
  '<div class="kt-yvs-hizli">'+[10,50,100,200].map(function(n){return '<button type="button" data-adet="'+n+'">'+n+'</button>';}).join("")+'</div>'+
  '<div class="kt-yvs-hesap" id="ktYvGider"></div>'+
  '<p class="alt">Baskı gideri satış fiyatının %40\'ıdır ve yayınevinin kasasından ödenir. Yazar her satıştan telif alır.</p>'+
  '<div class="kt-dugmeler"><button type="button" class="birincil" id="ktYvGonder">Baskıyı yap</button><button type="button" onclick="modalKapat()">Vazgeç</button></div>');
 var inp=m.querySelector("#ktYvAdet"),gid=m.querySelector("#ktYvGider"),btn=m.querySelector("#ktYvGonder");
 var adet=function(){return Number(inp.value);};
 var guncelle=function(){
  var q=adet(),ok=Number.isInteger(q)&&q>=10&&q<=200;
  gid.innerHTML=ok?'Baskı gideri: <b>'+e(para(Math.round(q*fiyat*.4)))+'</b><br>Baskıdan sonra stok: <b>'+e(sayi(s+q))+'</b>':'10 ile 200 arasında tam sayı yaz.';
  btn.disabled=!ok;
 };
 m.querySelectorAll("[data-adet]").forEach(function(b){b.onclick=function(){inp.value=b.getAttribute("data-adet");guncelle();};});
 inp.oninput=guncelle;guncelle();
 btn.onclick=async function(){
  var q=adet();
  if(btn.disabled||islemde||!Number.isInteger(q)||q<10||q>200)return;
  btn.disabled=true;islemde=true;
  try{
   var r=await API.rpc("uc_kitap_islem",{p_islem:"yenibaski",p_id:id(kid),p_veri:{adet:q}});
   if(typeof modalKapat==="function")modalKapat();
   if(typeof toast==="function")toast("«"+k.baslik+"» için "+sayi(r&&r.baski||q)+" adet basıldı · gider "+para(r&&r.gider||Math.round(q*fiyat*.4)));
   if(typeof durumYenile==="function")Promise.resolve(durumYenile()).catch(function(){});
   islemde=false;
   await window.soKitapVitriniAc();
  }catch(err){
   if(typeof toast==="function")toast(typeof hataCevir==="function"?hataCevir(err.message||String(err)):String(err.message||err),true);
   btn.disabled=false;
  }finally{islemde=false;}
 };
};
/* 03.12.2026 · TOPLU BASKI (Destek #1026, #629): stoğu biten / azalan kitapların hepsine tek seferde yeni baskı.
   Her kitap için ayrı uc_kitap_islem 'yenibaski' çağrılır (yetki, 10–200 adet, gider ve kasa sunucuda doğrulanır).
   Kasa yetmezse önce en çok satan kitaplar basılır; kasası biten yayınevinin kalan kitapları atlanır. */
function yvKasa(yid){var y=panelYayinevleri().filter(function(x){return id(x.id)===yid;})[0];return y&&y.kasa!=null&&isFinite(Number(y.kasa))?Number(y.kasa):null;}
function yvKasaHtml(){
 var yl=yvYayinevleri().filter(function(y){return !yvYayinevi||y.id===yvYayinevi;});
 var p=yl.map(function(y){var k=yvKasa(y.id);return k==null?"":'<span>'+(yl.length>1?e(y.ad)+' kasası':'Yayınevi kasası')+': <b>'+e(para(k))+'</b></span>';}).filter(Boolean);
 return p.length?'<div class="kt-yvs-kasa">'+p.join("")+'<span>Baskı gideri: satış fiyatının %40\'ı</span></div>':'';
}
window.soYvToplu=function(){
 var tum=yvKitaplar();
 var biten=tum.filter(function(k){return yvDurum(k)==="bitti";}),az=tum.filter(function(k){return yvDurum(k)!=="var";});
 if(!az.length){if(typeof toast==="function")toast("Stoğu biten ya da azalan kitabın yok.");return;}
 var kapsam=biten.length?"bitti":"az",adet=50;
 var m=modal('<h3 style="font-family:Georgia,serif">Toplu baskı</h3><p class="alt">Seçtiğin kitapların hepsine aynı adette yeni baskı yapılır. Gider her yayınevinin kendi kasasından ödenir.</p>'+
  '<div class="kt-yvs-secim" id="ktTopKapsam">'+
   (biten.length?'<button type="button" data-k="bitti">Yalnız stoğu bitenler · '+e(sayi(biten.length))+' kitap</button>':'')+
   '<button type="button" data-k="az">Stoğu biten + az kalan (≤'+YV_AZ+') · '+e(sayi(az.length))+' kitap</button></div>'+
  '<div class="alan" style="margin-top:12px"><label for="ktTopAdet">Her kitaptan basılacak adet (10–200)</label><input id="ktTopAdet" type="number" inputmode="numeric" min="10" max="200" step="1" value="50"></div>'+
  '<div class="kt-yvs-hizli" id="ktTopHizli">'+[10,50,100,200].map(function(n){return '<button type="button" data-adet="'+n+'">'+n+'</button>';}).join("")+'</div>'+
  '<div class="kt-yvs-hesap" id="ktTopHesap"></div>'+
  '<div class="kt-yvs-ilerleme" id="ktTopBar" hidden><i></i></div>'+
  '<div class="kt-dugmeler"><button type="button" class="birincil" id="ktTopGonder">Baskıyı başlat</button><button type="button" id="ktTopVazgec" onclick="modalKapat()">Vazgeç</button></div>');
 var inp=m.querySelector("#ktTopAdet"),hes=m.querySelector("#ktTopHesap"),btn=m.querySelector("#ktTopGonder"),bar=m.querySelector("#ktTopBar");
 var secili=function(){
  return (kapsam==="bitti"?biten:az).filter(function(k){var f=Number(k.fiyat)||0;return f>=100&&f<=2000;})
   .slice().sort(function(a,b){return (Number(b.satilan)||0)-(Number(a.satilan)||0)||(Number(a.stok)||0)-(Number(b.stok)||0);});
 };
 var guncelle=function(){
  m.querySelectorAll("#ktTopKapsam button").forEach(function(b){b.classList.toggle("aktif",b.getAttribute("data-k")===kapsam);});
  var q=Number(inp.value),ok=Number.isInteger(q)&&q>=10&&q<=200;
  m.querySelectorAll("#ktTopHizli button").forEach(function(b){b.classList.toggle("aktif",Number(b.getAttribute("data-adet"))===q);});
  if(!ok){hes.innerHTML="10 ile 200 arasında tam sayı yaz.";btn.disabled=true;return;}
  var l=secili(),grp={},toplam=0;
  l.forEach(function(k){var y=id(k.yayinevi),g=Math.round(q*(Number(k.fiyat)||0)*.4);grp[y]=grp[y]||{ad:k.yayinevi_ad||"Yayınevi",n:0,gider:0};grp[y].n++;grp[y].gider+=g;toplam+=g;});
  var satir=Object.keys(grp).map(function(y){var g=grp[y],ks=yvKasa(id(y)),yet=ks==null||ks>=g.gider;
   return (Object.keys(grp).length>1?e(g.ad)+': ':'')+e(sayi(g.n))+' kitap · gider <b>'+e(para(g.gider))+'</b>'+(ks!=null?' · kasa <b>'+e(para(ks))+'</b>':'')+
    (yet?'':'<br><span style="color:#F2B33D">Kasa hepsine yetmiyor: önce en çok satan kitaplar basılır, kasa bitince durur.</span>');}).join("<br>");
  var atla=(kapsam==="bitti"?biten:az).length-l.length;
  hes.innerHTML=(l.length?satir+(Object.keys(grp).length>1?'<br>Toplam gider: <b>'+e(para(toplam))+'</b>':''):"Basılabilecek kitap yok.")+
   (atla>0?'<br><small style="color:var(--mut)">'+e(sayi(atla))+' kitabın fiyatı yazar tarafından belirlenmediği için atlanır.</small>':'');
  btn.disabled=!l.length;btn.textContent=l.length?"Bas: "+sayi(l.length)+" kitap × "+q+" adet":"Baskıyı başlat";
 };
 m.querySelectorAll("#ktTopKapsam button").forEach(function(b){b.onclick=function(){kapsam=b.getAttribute("data-k");guncelle();};});
 m.querySelectorAll("#ktTopHizli button").forEach(function(b){b.onclick=function(){inp.value=b.getAttribute("data-adet");guncelle();};});
 inp.oninput=guncelle;guncelle();
 btn.onclick=async function(){
  var q=Number(inp.value);
  if(btn.disabled||islemde||!Number.isInteger(q)||q<10||q>200)return;
  var l=secili();if(!l.length)return;
  islemde=true;btn.disabled=true;bar.hidden=false;
  m.querySelectorAll("#ktTopKapsam button,#ktTopHizli button,#ktTopAdet").forEach(function(x){x.disabled=true;});
  var vz=m.querySelector("#ktTopVazgec");if(vz)vz.textContent="Durdur";
  var dur=false;if(vz)vz.onclick=function(){dur=true;vz.disabled=true;vz.textContent="Durduruluyor…";};
  var kasa={},bitik={},basilan=0,adetT=0,gider=0,hata=0,kasaYok=0,sonHata="";
  for(var i=0;i<l.length&&!dur;i++){
   var k=l[i],y=id(k.yayinevi),g=Math.round(q*(Number(k.fiyat)||0)*.4);
   if(!(y in kasa))kasa[y]=yvKasa(y);
   if(bitik[y]||(kasa[y]!=null&&kasa[y]<g)){kasaYok++;continue;}
   btn.textContent="Basılıyor "+(i+1)+" / "+l.length;bar.firstChild.style.width=Math.round(i/l.length*100)+"%";
   try{
    var r=await API.rpc("uc_kitap_islem",{p_islem:"yenibaski",p_id:id(k.id),p_veri:{adet:q}});
    var gg=Number(r&&r.gider)||g;basilan++;adetT+=Number(r&&r.baski)||q;gider+=gg;if(kasa[y]!=null)kasa[y]-=gg;
   }catch(err){
    var ms=String(err&&err.message||err);
    if(/kasa yetersiz/i.test(ms)){bitik[y]=true;kasaYok++;}else{hata++;sonHata=ms;}
   }
  }
  bar.firstChild.style.width="100%";
  islemde=false;
  if(typeof modalKapat==="function")modalKapat();
  var msg=basilan?e(sayi(basilan))+" kitaba toplam "+sayi(adetT)+" adet basıldı · gider "+para(gider):"Hiç baskı yapılamadı";
  if(kasaYok)msg+=" · kasa yetmediği için "+sayi(kasaYok)+" kitap bekliyor";
  if(hata)msg+=" · "+sayi(hata)+" kitapta hata"+(sonHata&&typeof hataCevir==="function"?": "+hataCevir(sonHata):"");
  if(dur)msg+=" · durduruldu";
  if(typeof toast==="function")toast(msg,!basilan);
  if(typeof durumYenile==="function")Promise.resolve(durumYenile()).catch(function(){});
  await window.soKitapVitriniAc();
 };
};
function gorunum(){
 var tabs=[["vitrin","Vitrin"],["kutuphane","Kütüphanem"],["dosya","Dosyalarım"]];
 var yvVar=benimYayinevleri().length>0;
 if(yvVar)tabs.push(["yayinevim","Yayınevim"]);
 tabs.push(["liste","Liste"],["yayinevi","Yayınevleri"],["imza","İmza günü"]);
 if(sekme==="yayinevim"&&!yvVar)sekme="vitrin";
 var canliSay=imzalar().filter(function(x){return x.durum==="canli";}).length;
 var bitenSay=yvVar?yvKitaplar().filter(function(k){return (Number(k.stok)||0)<=0;}).length:0;
 var govde=sekme==="kutuphane"?kutuphaneHtml():sekme==="liste"?listeHtml():sekme==="yayinevi"?yayineviHtml():sekme==="imza"?imzaHtml():sekme==="dosya"?dosyalarHtml():sekme==="yayinevim"?yayinevimHtml():vitrinHtml();
 return '<div class="segment kt-segment" role="tablist">'+tabs.map(function(t){
   return '<button type="button" role="tab" aria-selected="'+(sekme===t[0])+'" class="'+(sekme===t[0]?"aktif":"")+'" onclick="soKitapSekme(\''+t[0]+'\')">'+t[1]+(t[0]==="imza"&&canliSay?' <span style="display:inline-block;width:7px;height:7px;border-radius:50%;background:var(--al);vertical-align:2px;margin-left:3px" aria-label="açık masa var"></span>':'')+(t[0]==="yayinevim"&&bitenSay?' <span style="display:inline-block;min-width:18px;padding:0 5px;border-radius:9px;background:var(--al);color:#fff;font-size:11px;line-height:18px;text-align:center;vertical-align:1px;margin-left:3px" aria-label="'+bitenSay+' kitabın stoğu bitti">'+bitenSay+'</span>':'')+'</button>';
  }).join("")+'</div><div id="ktGovde">'+govde+'</div>';
}
function ciz(){
 iskelet("Kitaplar ve yayınevleri",gorunum(),{geri:true});
 if(yvAra&&sekme==="yayinevim")window.soKitapYvFiltreUygula();
 if(sekme==="kutuphane"){if(kutAra)window.soKutFiltre(kutAra);if(!kut)kutYukle();}
 sayacBaslat();
}
function sayacBaslat(){
 if(typeof canliDurdur==="function")canliDurdur();
 if(typeof D==="undefined"||!document.querySelector("[data-kt-sayac]"))return;
 D.canli=setInterval(function(){
  var el=document.querySelectorAll("[data-kt-sayac]");
  if(!el.length){clearInterval(D.canli);D.canli=null;return;}
  el.forEach(function(x){x.textContent=kalanYaz(new Date(x.getAttribute("data-kt-sayac"))-simdiMs());});
 },15000);
}

/* ---------- Dış işlevler ---------- */
window.soKitapSekme=function(k){
 sekme=["vitrin","kutuphane","dosya","yayinevim","liste","yayinevi","imza"].indexOf(k)>=0?k:"vitrin";sekmeSecildi=true;
 try{sessionStorage.setItem("kt_sekme",sekme);}catch(_){}
 katSon=KAT_ADIM;
 var g=document.getElementById("ktGovde");
 if(!g||!veri){ciz();return;}
 ciz();
 var ic=document.getElementById("icerik");if(ic)ic.scrollTop=0;
};
window.soKitapFiltre=function(q){
 arama=String(q||"");katSon=KAT_ADIM;clearTimeout(katZ);
 katZ=setTimeout(function(){
  var y=document.getElementById("soKitapKatalog"),d=document.getElementById("soKitapDevamYer"),b=document.getElementById("soKitapAraBos");if(!y||!kitapKur().l.length)return;
  var l=katListe();y.innerHTML=l.slice(0,katSon).map(satirHtml).join("");if(d)d.innerHTML=katDevam(l);if(b)b.hidden=l.length>0;
 },120);
};
window.soKitapDevam=function(){
 var y=document.getElementById("soKitapKatalog"),d=document.getElementById("soKitapDevamYer");if(!y)return;
 var l=katListe(),b=katSon;katSon+=KAT_ADIM;
 y.insertAdjacentHTML("beforeend",l.slice(b,katSon).map(satirHtml).join(""));if(d)d.innerHTML=katDevam(l);
};
window.soKitapVitriniAc=async function(){
 var n=++istek;
 stil();
 if(!veri&&typeof yukleniyor==="function")yukleniyor("Kitaplar ve yayınevleri");
 try{
  var s=await Promise.allSettled([API.rpc("uc_kitap_panel"),API.rpc("kitap_rekabet")]);
  if(n!==istek)return;
  if(s[0].status!=="fulfilled"||!s[0].value||!Array.isArray(s[0].value.kitaplar))throw (s[0].reason||new Error("Kitap listesi alınamadı."));
  veri=s[0].value;kut=null;kutHata="";
  rek=s[1].status==="fulfilled"&&s[1].value&&typeof s[1].value==="object"?s[1].value:null;
  // 03.12.2026: yayınevi yöneticisi ekranı ilk kez açınca doğrudan kendi yayınevinde başlar (Destek #1026)
  if(!sekmeSecildi&&benimYayinevleri().length>0)sekme="yayinevim";
  ciz();
 }catch(err){
  if(n!==istek)return;
  var mesaj=typeof hataCevir==="function"?hataCevir(err&&err.message||String(err)):String(err&&err.message||err);
  iskelet("Kitaplar ve yayınevleri",'<div class="kt-panel"><h3>Kitaplar yüklenemedi</h3><p>'+e(mesaj)+'</p><button class="btn ikinci" onclick="soKitapVitriniAc()">Tekrar dene</button></div>',{geri:true});
 }
};
window.soKitapYayinevimAc=function(suz){
 sekme="yayinevim";sekmeSecildi=true;if(suz)yvSuzgec=suz;
 try{sessionStorage.setItem("kt_sekme",sekme);sessionStorage.setItem("kt_yv_suzgec",yvSuzgec);}catch(_){}
 return window.soKitapVitriniAc();
};
window.soKitapDetay=function(kid){
 var k=kitapBul(kid);if(!k)return;
 var hm=haftaMap()[id(k.id)],sira=hm?hm.sira:null,stok=Number(k.stok)||0;
 var imza=imzalar().find(function(x){return id(x.kitap_id)===id(k.id)&&x.durum!=="bitti";});
 var duz=duzenlenebilir().find(function(x){return id(x.kitap_id)===id(k.id);});
 var roz=[];
 if(sira&&sira<=3)roz.push('<span class="kt-rozet altin">Bu hafta '+sira+'. sırada</span>');
 if(imzaliMi(k.id))roz.push('<span class="kt-rozet yesil">İmzalı nüshan var</span>');
 else if(k.aldim)roz.push('<span class="kt-rozet yesil">Kütüphanende</span>');
 if(imza)roz.push('<span class="kt-rozet kirmizi">'+(imza.durum==="canli"?"İmza masası açık":"İmza günü: "+e(trTarih(imza.baslangic).g+" "+trTarih(imza.baslangic).a))+'</span>');
 var b=[];
 var okunur=typeof k.icerik==="string"&&k.icerik.length>0;
 if(okunur)b.push('<button class="btn" onclick="soKitapOku('+id(k.id)+')">Kitabı oku</button>');
 if(!k.aldim&&!k.yazar_benim&&stok>0)b.push('<button class="btn" onclick="soKitapSatinal('+id(k.id)+')">Satın al · '+e(para(k.fiyat))+'</button>');
 if(imza)b.push('<button class="btn altin" onclick="modalKapat();soKitapSekme(\'imza\')">İmza gününü gör</button>');
 else if(duz&&!duz.engel)b.push('<button class="btn altin" onclick="soImzaDuzenleAc('+id(k.id)+')">İmza günü düzenle</button>');
 if(window.ONP&&(k.yazar_benim||benimYayinevleri().indexOf(id(k.yayinevi))>=0))b.push('<button class="btn ikinci" onclick="ONP.kitap('+id(k.id)+')">Kitabımı kimler almış?</button>');
 if(window.ONP&&ONP.itiraz)b.push(k.yazar_benim?'<button class="btn ikinci" onclick="modalKapat();ONP.itirazlar()">Hak itirazları</button>':'<button class="btn ikinci" onclick="ONP.itiraz('+id(k.id)+',this.getAttribute(\'data-ad\'))" data-ad="'+e(k.baslik)+'">Hak itirazı</button>');
 b.push('<button class="btn ikinci" onclick="modalKapat()">Kapat</button>');
 modal('<div class="kt-detay-ust">'+kapak(k,"l")+'<div class="bilgi"><span class="tur">'+e(k.tur||"Kitap")+'</span><h3>'+e(k.baslik)+'</h3>'+
  '<p>'+e(k.yazar||"Bilinmiyor")+'</p><p style="color:var(--mut)">'+e(k.yayinevi_ad||"—")+'</p>'+(roz.length?'<div class="kt-rozetler">'+roz.join("")+'</div>':'')+'</div></div>'+
  (k.ozet?'<p class="kt-ozet">'+e(String(k.ozet).slice(0,600))+'</p>':'')+
  '<div class="kt-istat"><div><b>'+e(para(k.fiyat))+'</b><small>Fiyat</small></div><div><b>'+e(sayi(k.satilan))+'</b><small>Toplam satış</small></div>'+
  '<div><b>'+e(sayi(hm?hm.adet:0))+'</b><small>Bu hafta</small></div><div><b>'+e(sayi(stok))+'</b><small>Stok</small></div></div>'+
  (duz&&duz.engel&&!imza?'<p class="kt-not" style="margin-top:8px">İmza günü: '+e(duz.engel)+'</p>':'')+b.join(""));
};
window.soKitapOku=function(kid){
 var k=kitapBul(kid);
 if(k&&typeof k.icerik==="string"&&k.icerik)return okuyucuAc(k,k.icerik);
 if(k&&k.aldim)return window.soKutOku(kid);
 if(typeof toast==="function")toast("Kitabı okumak için önce satın alman gerekiyor.",true);
};

/* ---------- KÜTÜPHANEM (23.12.2026): satın alınan kitaplar + kaldığı yerden okuma ----------
   Liste: kutuphanem() (vitrinden kalkan kitaplar dahil), metin: kutuphane_oku(id).
   Sunucuda bu işlevler yoksa vitrin verisindeki satın alınmış kitaplarla çalışır.
   Kaldığı yer, yazı boyu ve sayfa rengi yalnız bu cihazda tutulur (oyuncu başına). */
function kutAnahtar(){var p=typeof D!=="undefined"&&D&&D.durum&&D.durum.profil;return "kt_okuma_"+(p&&p.id||"x");}
function okumaVeri(){try{var o=JSON.parse(localStorage.getItem(kutAnahtar())||"{}");return o&&typeof o==="object"&&!Array.isArray(o)?o:{};}catch(_){return {};}}
function okumaKaydet(kid,oran){
 try{
  var o=okumaVeri(),x=o[kid]||{};
  o[kid]={o:Math.round(Math.max(0,Math.min(1,oran))*1000)/1000,z:Date.now(),b:!!x.b||oran>=.97};
  var l=Object.keys(o);
  if(l.length>400)l.sort(function(a,b){return (o[a].z||0)-(o[b].z||0);}).slice(0,l.length-400).forEach(function(a){delete o[a];});
  localStorage.setItem(kutAnahtar(),JSON.stringify(o));
 }catch(_){}
}
function okumaAyar(yeni){
 var a={boy:17,gece:false};
 try{Object.assign(a,JSON.parse(localStorage.getItem("kt_okuma_ayar")||"{}"));}catch(_){}
 if(yeni){Object.assign(a,yeni);try{localStorage.setItem("kt_okuma_ayar",JSON.stringify(a));}catch(_){}}
 a.boy=Math.max(14,Math.min(26,Number(a.boy)||17));return a;
}
function kutStil(){
 if(document.getElementById("so-kitap-kut-stil"))return;
 var css=document.createElement("style");css.id="so-kitap-kut-stil";
 css.textContent=[
  ".kt-devam{display:flex;gap:14px;align-items:center;width:100%;box-sizing:border-box;margin:0 0 16px;padding:13px 14px;border-radius:16px;text-align:left;color:var(--txt);background:var(--panel);border:1px solid var(--line2);cursor:pointer}",
  ".kt-devam>span{flex:1;min-width:0}.kt-devam>span small{display:block;font-size:13px;color:var(--mut);line-height:1.4;overflow-wrap:anywhere}.kt-devam>span b{display:block;margin:2px 0;font-family:Georgia,'Times New Roman',serif;font-size:17px;line-height:1.25;overflow-wrap:anywhere}",
  ".kt-kut-suz{display:flex;gap:8px;margin:0 0 18px}.kt-kut-suz button{flex:1 1 0;min-width:0;min-height:44px;padding:8px 6px;border-radius:12px;border:1px solid var(--line2);background:var(--panel);color:var(--txt2);font-weight:700;font-size:14px;cursor:pointer}",
  ".kt-kut-suz button.aktif{background:var(--ink);border-color:var(--ink);color:#fff}",
  ".kt-kut-raf{display:grid;grid-template-columns:repeat(auto-fill,minmax(106px,1fr));gap:22px 10px}",
  ".kt-kut-oge{display:flex;flex-direction:column;align-items:center;gap:8px;min-width:0;padding:0;border:0;background:none;color:inherit;cursor:pointer;text-align:center}",
  ".kt-kut-oge[hidden]{display:none}",
  ".kt-kut-kap{position:relative;display:flex;justify-content:center;width:100%;padding-bottom:10px}",
  ".kt-kut-kap::after{content:'';position:absolute;left:-5px;right:-5px;bottom:0;height:10px;border-radius:2px;background:linear-gradient(180deg,#2a3768,#1a2349);box-shadow:0 8px 14px -6px rgba(0,0,0,.7)}",
  ".kt-kut-oge strong{display:-webkit-box;-webkit-box-orient:vertical;-webkit-line-clamp:2;overflow:hidden;width:100%;font-size:13.5px;line-height:1.3;overflow-wrap:anywhere}",
  ".kt-kut-oge>small{font-size:12.5px;color:var(--mut);line-height:1.3}.kt-kut-oge>small.iyi{color:var(--good)}.kt-kut-oge>small.mor{color:var(--ink2)}",
  ".kt-kut-oge.kapali .kt-kapak{filter:grayscale(1);opacity:.5}",
  ".kt-okuyucu-ust{display:flex;align-items:flex-start;gap:10px}.kt-okuyucu-ust>div{flex:1;min-width:0}.kt-okuyucu-ust h3{font-family:Georgia,'Times New Roman',serif;overflow-wrap:anywhere}",
  ".kt-okuyucu-arac{display:flex;gap:8px;margin-top:10px}.kt-okuyucu-arac button{flex:1 1 0;min-width:0;min-height:44px;padding:6px;border-radius:11px;border:1px solid var(--line2);background:var(--panel2);color:var(--txt);font-weight:700;font-size:14px;white-space:nowrap;cursor:pointer}.kt-okuyucu-arac button:disabled{opacity:.4}",
  ".kt-oku.kt-okuyucu{height:calc(88vh - 270px);min-height:240px;max-height:none;box-sizing:border-box;-webkit-overflow-scrolling:touch;overscroll-behavior:contain}",
  ".kt-oku.kt-okuyucu.gece{background:#10131f;color:#d5d8e3}",
  ".kt-okuyucu-alt{display:flex;align-items:center;gap:10px;margin:10px 0 0;font-size:13px;color:var(--mut)}.kt-okuyucu-alt i{flex:1;height:6px;border-radius:6px;overflow:hidden;background:rgba(255,255,255,.09)}.kt-okuyucu-alt i u{display:block;height:100%;width:0;background:var(--ink2)}.kt-okuyucu-alt b{color:var(--txt);font-variant-numeric:tabular-nums}"
 ].join("\n");
 document.head.appendChild(css);
}
async function kutYukle(){
 if(kutYuk)return;kutYuk=true;kutHata="";
 try{
  var r=await API.rpc("kutuphanem");
  if(!r||!Array.isArray(r.kitaplar))throw new Error("Kütüphane alınamadı.");
  kut=r.kitaplar;
 }catch(err){
  var m=String(err&&err.message||err);
  // Sunucu işlevi yoksa vitrindeki satın alınmış kitaplar gösterilir
  if(/kutuphanem|schema cache|PGRST202|Kütüphane alınamadı/i.test(m))kut=kitaplar().filter(function(k){return k.aldim;}).map(function(k){
   return {id:k.id,baslik:k.baslik,yazar:k.yazar,tur:k.tur,yayinevi_ad:k.yayinevi_ad,imzali:imzaliMi(k.id),vitrinde:true,harf:String(k.icerik||"").length};});
  else kutHata=typeof hataCevir==="function"?hataCevir(m):m;
 }
 kutYuk=false;
 var g=document.getElementById("ktGovde");
 if(g&&sekme==="kutuphane"){g.innerHTML=kutuphaneHtml();if(kutAra)window.soKutFiltre(kutAra);}
}
function kutDurum(k,o){
 var x=o[id(k.id)];
 return x&&x.b?"bitti":x&&x.o>0?"suruyor":"yeni";
}
function kutuphaneHtml(){
 kutStil();
 if(kutHata)return '<div class="kt-panel"><h3>Kütüphanen açılamadı</h3><p>'+e(kutHata)+'</p><button type="button" class="btn ikinci" onclick="soKutYenile()">Tekrar dene</button></div>';
 if(!kut)return '<div class="kt-panel"><div class="kt-bos" role="status">Kütüphanen açılıyor…</div></div>';
 if(!kut.length)return '<div class="kt-panel"><h3>Kütüphanen henüz boş</h3><p>Vitrinden satın aldığın her kitap burada durur. İstediğin zaman açıp kaldığın yerden okursun.</p><button type="button" class="btn" onclick="soKitapSekme(\'vitrin\')">Vitrine git</button></div>';
 var o=okumaVeri(),liste=kut.filter(function(k){var d=kutDurum(k,o);return kutSuz==="hepsi"||(kutSuz==="bitti"?d==="bitti":d!=="bitti");});
 var son=kut.filter(function(k){return !k.kaldirildi&&kutDurum(k,o)==="suruyor";}).sort(function(a,b){return o[id(b.id)].z-o[id(a.id)].z;})[0];
 return '<div class="kt-raf-bas"><h2>Kütüphanem</h2><span>'+e(sayi(kut.length))+' kitap</span></div>'+
  (son?'<button type="button" class="kt-devam" onclick="soKutOku('+id(son.id)+')">'+kapak(son,"s")+'<span><small>Kaldığın yerden devam et</small><b>'+e(son.baslik)+'</b><small>'+e(son.yazar||"")+' · %'+Math.round(o[id(son.id)].o*100)+' okundu</small></span></button>':'')+
  '<div class="kt-ara">'+SVG.ara+'<input type="search" id="soKutAra" aria-label="Kütüphanemde ara" placeholder="Kitap ya da yazar ara" style="font-size:16px" value="'+e(kutAra)+'" oninput="soKutFiltre(this.value)"></div>'+
  '<div class="kt-kut-suz">'+[["hepsi","Hepsi"],["okunacak","Okunacak"],["bitti","Bitirdiğim"]].map(function(x){return '<button type="button" class="'+(kutSuz===x[0]?"aktif":"")+'" aria-pressed="'+(kutSuz===x[0])+'" onclick="soKutSuzgec(\''+x[0]+'\')">'+x[1]+'</button>';}).join("")+'</div>'+
  (liste.length?'<div class="kt-kut-raf" id="soKutRaf">'+liste.map(function(k){
   var d=kutDurum(k,o),alt=k.kaldirildi?'<small>Yayından kaldırıldı</small>':d==="bitti"?'<small class="iyi">Bitirdin</small>':d==="suruyor"?'<small class="mor">%'+Math.round(o[id(k.id)].o*100)+' okundu</small>':'<small>'+(k.imzali?"İmzalı nüsha":e(Math.max(1,Math.round((Number(k.harf)||0)/1100))+" dk okuma"))+'</small>';
   return '<button type="button" class="kt-kut-oge'+(k.kaldirildi?" kapali":"")+'" data-kt-kut="'+e([k.baslik,k.yazar,k.tur].join(" ").toLocaleLowerCase("tr-TR"))+'" onclick="soKutOku('+id(k.id)+')" aria-label="'+e(k.baslik+", oku")+'"><span class="kt-kut-kap">'+kapak(k,"m")+'</span><strong>'+e(k.baslik)+'</strong>'+alt+'</button>';
  }).join("")+'</div><p class="kt-not" id="soKutBos" hidden>Aramana uyan kitap yok.</p>':'<div class="kt-panel"><div class="kt-bos">'+(kutSuz==="bitti"?"Henüz sonuna kadar okuduğun kitap yok.":"Okunacak kitabın kalmadı.")+'</div></div>');
}
window.soKutYenile=function(){kut=null;kutHata="";ciz();};
window.soKutSuzgec=function(x){kutSuz=x;ciz();};
window.soKutFiltre=function(q){
 kutAra=String(q||"");
 var a=kutAra.trim().toLocaleLowerCase("tr-TR"),n=0;
 document.querySelectorAll("#soKutRaf [data-kt-kut]").forEach(function(el){var g=!a||el.getAttribute("data-kt-kut").indexOf(a)>=0;el.hidden=!g;if(g)n++;});
 var b=document.getElementById("soKutBos");if(b)b.hidden=n>0;
};
window.soKutOku=async function(kid){
 kid=id(kid);
 var k=(kut||[]).find(function(x){return id(x.id)===kid;})||kitapBul(kid);
 if(!k)return;
 if(k.kaldirildi){if(typeof toast==="function")toast("Bu kitap oyun yönetimi tarafından yayından kaldırıldığı için okunamıyor.",true);return;}
 var v=kitapBul(kid),metin=v&&typeof v.icerik==="string"&&v.icerik||kutMetin[kid];
 if(metin)return okuyucuAc(k,metin);
 if(kutAcilan)return;kutAcilan=true;
 try{
  var r=await API.rpc("kutuphane_oku",{p_id:kid});
  if(!r||!r.icerik)throw new Error("Kitap metni alınamadı.");
  kutMetin[kid]=r.icerik;okuyucuAc(k,r.icerik);
 }catch(err){
  if(typeof toast==="function")toast(typeof hataCevir==="function"?hataCevir(err.message||String(err)):String(err.message||err),true);
 }finally{kutAcilan=false;}
};
function okuyucuAc(k,metin){
 stil();kutStil();
 // Kaldığı yer yalnız satın alınan kitapta tutulur (kendi yazdığı kitapta gerek yok)
 var kid=id(k.id),izle=k.aldim===true||(kut||[]).some(function(x){return id(x.id)===kid;}),ilk=izle?okumaVeri()[kid]:null,a=okumaAyar();
 var m=modal('<div class="kt-okuyucu-ust"><div><h3>'+e(k.baslik)+'</h3><p class="alt">'+e(k.yazar||"—")+' · '+e(k.yayinevi_ad||"—")+'</p></div></div>'+
  '<div class="kt-okuyucu-arac"><button type="button" data-ok="kucuk" aria-label="Yazıyı küçült">A−</button><button type="button" data-ok="buyuk" aria-label="Yazıyı büyüt">A+</button><button type="button" data-ok="gece"></button><button type="button" data-ok="bas" aria-label="Başa dön">Başa</button></div>'+
  '<div class="kt-oku kt-okuyucu" tabindex="0">'+e(metin)+'</div>'+
  '<div class="kt-okuyucu-alt"><i><u></u></i><b>%0</b></div><button type="button" class="btn ikinci" data-ok="kapat">Kapat</button>');
 var el=m.querySelector(".kt-okuyucu"),bar=m.querySelector(".kt-okuyucu-alt u"),yz=m.querySelector(".kt-okuyucu-alt b"),zam=null;
 var oran=function(){var t=el.scrollHeight-el.clientHeight;return t<=4?1:Math.min(1,el.scrollTop/t);};
 var goster=function(){var p=Math.round(oran()*100);bar.style.width=p+"%";yz.textContent="%"+p;};
 var git=function(o){el.scrollTop=o*(el.scrollHeight-el.clientHeight);goster();};
 var gorun=function(){
  el.style.fontSize=a.boy+"px";el.classList.toggle("gece",!!a.gece);
  m.querySelector('[data-ok="gece"]').textContent=a.gece?"Gündüz":"Gece";
  m.querySelector('[data-ok="kucuk"]').disabled=a.boy<=14;m.querySelector('[data-ok="buyuk"]').disabled=a.boy>=26;
 };
 var kaydet=function(){clearTimeout(zam);zam=null;if(izle&&el.isConnected&&el.clientHeight)okumaKaydet(kid,oran());};
 gorun();git(ilk&&ilk.o<.97?ilk.o:0);kaydet();
 // Pencere nasıl kapanırsa kapansın (dışına dokunma, geri tuşu) yer kaybolmaz; raf da güncellenir
 el.addEventListener("scroll",function(){goster();if(!zam)zam=setTimeout(kaydet,250);},{passive:true});
 m.addEventListener("click",function(ev){if(ev.target===m)kaydet();},true);
 m.querySelectorAll("[data-ok]").forEach(function(b){b.onclick=function(){
  var x=b.getAttribute("data-ok"),o=oran();
  if(x==="kapat"){kaydet();modalKapat();return;}
  if(x==="bas"){git(0);return;}
  a=okumaAyar(x==="gece"?{gece:!a.gece}:{boy:a.boy+(x==="buyuk"?2:-2)});gorun();git(o);
 };});
 var goz=new MutationObserver(function(){
  if(m.isConnected)return;
  goz.disconnect();clearTimeout(zam);
  var g=document.getElementById("ktGovde");
  if(g&&sekme==="kutuphane"&&kut){g.innerHTML=kutuphaneHtml();if(kutAra)window.soKutFiltre(kutAra);}
 });
 goz.observe(document.body,{childList:true});
}
window.soKitapSatinal=async function(kid){
 var k=kitapBul(kid);
 if(!k||islemde)return;
 if(k.aldim||k.yazar_benim||Number(k.stok)<=0){if(typeof toast==="function")toast("Bu kitap şu anda satın alınamıyor.",true);return;}
 var acik=imzalar().find(function(x){return id(x.kitap_id)===id(k.id)&&x.durum==="canli";});
 if(acik){modalKapat();return window.soImzaAl(acik.id);}
 var onay=typeof onayla!=="function"||await onayla("Kitap satın al",e(k.baslik)+" için cüzdanından "+e(para(k.fiyat))+" düşülecek.","Satın al");
 if(!onay)return;
 islemde=true;
 try{
  await API.rpc("uc_kitap_islem",{p_islem:"satinal",p_id:id(kid),p_veri:{}});
  if(typeof toast==="function")toast("Kitap kütüphanene eklendi. Kütüphanem'den istediğin zaman okuyabilirsin.");
  if(typeof durumYenile==="function")Promise.resolve(durumYenile()).catch(function(){});
  await window.soKitapVitriniAc();
 }catch(err){
  if(typeof toast==="function")toast(typeof hataCevir==="function"?hataCevir(err.message||String(err)):String(err.message||err),true);
 }finally{islemde=false;}
};

/* ---------- İmza günü işlemleri ---------- */
async function imzaIslem(islem,eid,veriObj,basari){
 if(islemde)return null;islemde=true;
 try{
  var r=await API.rpc("kitap_imza_islem",{p_islem:islem,p_id:id(eid),p_veri:veriObj||{}});
  if(typeof modalKapat==="function")modalKapat();
  if(basari&&typeof toast==="function")toast(basari);
  if(typeof durumYenile==="function")Promise.resolve(durumYenile()).catch(function(){});
  await window.soKitapVitriniAc();
  return r;
 }catch(err){
  if(typeof toast==="function")toast(typeof hataCevir==="function"?hataCevir(err.message||String(err)):String(err.message||err),true);
  return null;
 }finally{islemde=false;}
}
window.soImzaKatil=function(eid){return imzaIslem("katil",eid,{},"Katılımın kaydedildi. Masaya uğrayan her okur satışı artırır.");};
window.soImzaAl=async function(eid){
 var ev=imzalar().find(function(x){return id(x.id)===id(eid);});if(!ev)return;
 var ok=typeof onayla!=="function"||await onayla("İmzalı nüsha al",e(ev.yazar)+" «"+e(ev.baslik)+"» kitabını senin için imzalayacak. Cüzdanından "+e(para(ev.fiyat))+" düşülecek.","Satın al");
 if(ok)return imzaIslem("imzali_al",eid,{},"İmzalı nüshan kütüphanene eklendi.");
};
window.soImzaIptal=async function(eid){
 var ev=imzalar().find(function(x){return id(x.id)===id(eid);});if(!ev)return;
 var iade=Math.round((Number(ev.maliyet)||0)/2);
 var ok=typeof onayla!=="function"||await onayla("İmza gününü iptal et","Salon kirasının yarısı ("+e(para(iade))+") iade edilir, kalan yarısı belediyede kalır. Katılan okurlara bildirim gider.","İptal et",true);
 if(ok)return imzaIslem("iptal",eid,{},"İmza günü iptal edildi.");
};
function saatSecenek(){var h=[];for(var s=0;s<24;s++)for(var d=0;d<60;d+=30){var x=String(s).padStart(2,"0")+":"+String(d).padStart(2,"0");h.push(x);}return h;}
function istTarih(ms){
 var p={};new Intl.DateTimeFormat("en-CA",{timeZone:"Europe/Istanbul",year:"numeric",month:"2-digit",day:"2-digit",hour:"2-digit",minute:"2-digit",hourCycle:"h23"}).formatToParts(new Date(ms)).forEach(function(x){p[x.type]=x.value;});
 return {gun:p.year+"-"+p.month+"-"+p.day,saat:p.hour+":"+p.minute};
}
function gunSecenek(){
 var o=[],t=simdiMs();
 for(var i=0;i<8;i++){
  var ms=t+i*86400e3,g=istTarih(ms).gun,z=trTarih(ms);
  if(o.some(function(x){return x[0]===g;}))continue;
  o.push([g,i===0?"Bugün":i===1?"Yarın":z.g+" "+z.a+" "+z.hg]);
 }
 return o;
}
window.soImzaDuzenleAc=function(onSecili){
 var d=duzenlenebilir();
 if(!d.length){if(typeof toast==="function")toast("İmza günü düzenleyebileceğin yayımlanmış bir kitabın yok.",true);return;}
 var uc=(rek.ucretler||[]).slice().sort(function(a,b){return String(a.ad).localeCompare(String(b.ad),"tr");});
 var benimIl=id(rek.il)||34;
 var secili=d.find(function(x){return id(x.kitap_id)===id(onSecili)&&!x.engel;})||d.find(function(x){return !x.engel;})||d[0];
 // Varsayılan: en az 1 saat sonrası, bir sonraki yarım saat (Türkiye UTC+3, yarım saat sınırları aynı)
 var bas=istTarih(Math.ceil((simdiMs()+60*60000)/1800000)*1800000),gun=bas.gun,saat=bas.saat;
 modal('<h3>İmza günü düzenle</h3><p class="alt">Masa seçtiğin saatte açılır ve '+e((rek.kurallar||{}).sure_saat||3)+' saat sürer.</p>'+
  '<form class="kt-form" id="ktImzaForm">'+
  '<div class="alan"><label for="ktImzaKitap">Kitap</label><select id="ktImzaKitap">'+d.map(function(x){
    return '<option value="'+id(x.kitap_id)+'"'+(x.engel?' disabled':'')+(x===secili?' selected':'')+'>'+e(x.baslik)+(x.engel?' — uygun değil':' · stok '+sayi(x.stok))+'</option>';
   }).join("")+'</select></div>'+
  '<div class="alan"><label for="ktImzaIl">İl</label><select id="ktImzaIl">'+uc.map(function(x){
    return '<option value="'+id(x.il)+'"'+(id(x.il)===benimIl?' selected':'')+'>'+e(x.ad)+' · '+e(para(x.ucret))+'</option>';
   }).join("")+'</select></div>'+
  '<div class="alan"><label for="ktImzaGun">Başlangıç</label><div class="iki"><select id="ktImzaGun" aria-label="Gün">'+gunSecenek().map(function(x){return '<option value="'+x[0]+'"'+(x[0]===gun?' selected':'')+'>'+e(x[1])+'</option>';}).join("")+'</select>'+
  '<select id="ktImzaSaat" aria-label="Saat">'+saatSecenek().map(function(x){return '<option'+(x===saat?' selected':'')+'>'+x+'</option>';}).join("")+'</select></div></div>'+
  '<div class="alan" id="ktImzaOdemeAlan"></div>'+
  '<div class="kt-tahmin" id="ktImzaTahmin" aria-live="polite"></div>'+
  '<button class="btn" type="submit" id="ktImzaGonder">İmza gününü planla</button></form>'+
  '<button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
 var $k=document.getElementById("ktImzaKitap"),$i=document.getElementById("ktImzaIl"),$g=document.getElementById("ktImzaGun"),$s=document.getElementById("ktImzaSaat");
 function secim(){
  var x=d.find(function(y){return id(y.kitap_id)===id($k.value);})||{},k=kitapBul(x.kitap_id)||{},u=uc.find(function(y){return id(y.il)===id($i.value);})||{};
  var oa=document.getElementById("ktImzaOdemeAlan");
  if(x.yazar&&x.yayinevi){
   var onceki=(document.querySelector('input[name="ktOdeme"]:checked')||{}).value||"yayinevi";
   oa.innerHTML='<label>Ödeme</label><div class="kt-secim"><label><input type="radio" name="ktOdeme" value="yayinevi"'+(onceki==="yayinevi"?" checked":"")+'> Yayınevi kasası</label><label><input type="radio" name="ktOdeme" value="cuzdan"'+(onceki==="cuzdan"?" checked":"")+'> Cüzdanım</label></div>';
  }else oa.innerHTML='<p class="kt-not">Ödeme: '+(x.yayinevi?e(x.yayinevi_ad)+' kasasından':'cüzdanından')+'</p>';
  var iso=$g.value+"T"+$s.value+":00+03:00",ms=new Date(iso).getTime(),now=simdiMs(),hata="";
  if(!(ms>=now+15*60000))hata="Başlangıç en erken 15 dakika sonrası olabilir.";
  else if(ms>now+7*86400e3)hata="İmza günü en geç 7 gün sonrasına planlanabilir.";
  var tal=Math.max(.1,Number(u.talep)||1),fiyat=Math.max(100,Number(k.fiyat)||400);
  var tah=Math.min((rek.kurallar||{}).tavan||150,Math.round(30*Math.sqrt(tal)*Math.pow(400/fiyat,.55)));
  var stok=Number(x.stok)||0;
  document.getElementById("ktImzaTahmin").innerHTML=(x.engel?'<span class="hata">'+e(x.engel)+'</span>':
   'Salon kirası <b>'+e(para(u.ucret))+'</b>, '+e(u.ad||"")+' belediyesine ödenir.<br>Katılımsız tahmini satış <b>'+e(sayi(Math.min(tah,stok)))+' nüsha</b>'+(tah>stok?' (stok '+e(sayi(stok))+' ile sınırlı)':'')+'. Katılan her okur bu sayıyı artırır.'+
   (hata?'<br><span class="hata">'+e(hata)+'</span>':''));
  document.getElementById("ktImzaGonder").disabled=!!(x.engel||hata);
  document.getElementById("ktImzaGonder").textContent="İmza gününü planla · "+para(u.ucret);
  return {x:x,iso:iso,hata:hata||x.engel};
 }
 [$k,$i,$g,$s].forEach(function(el){el.addEventListener("change",secim);});
 document.getElementById("ktImzaOdemeAlan").addEventListener("change",secim);
 secim();
 document.getElementById("ktImzaForm").onsubmit=function(ev){
  ev.preventDefault();
  var s=secim();if(s.hata){if(typeof toast==="function")toast(s.hata,true);return;}
  var od=(document.querySelector('input[name="ktOdeme"]:checked')||{}).value||(s.x.yayinevi?"yayinevi":"cuzdan");
  document.getElementById("ktImzaGonder").disabled=true;
  var onceki=sekme;sekme="imza";
  imzaIslem("duzenle",s.x.kitap_id,{il:id($i.value),baslangic:s.iso,odeme:od},"İmza günü planlandı. İldeki oyunculara duyuruldu.").then(function(r){
   if(r){try{sessionStorage.setItem("kt_sekme",sekme);}catch(_){}}
   else{sekme=onceki;var b=document.getElementById("ktImzaGonder");if(b)b.disabled=false;}
  });
 };
};

/* ---------- Dosyalarım işlemleri (26.11.2026) ---------- */
window.soDosyaOku=function(kid){
 var k=tumBul(kid);
 if(!k||typeof k.icerik!=="string"||!k.icerik){if(typeof toast==="function")toast("Kitabın metni şu anda açılamadı. Ekranı yenileyip tekrar dene.",true);return;}
 modal('<h3 style="font-family:Georgia,serif">'+e(k.baslik)+'</h3><p class="alt">'+e(k.tur||"Kitap")+' · '+e(sayi(k.icerik.length))+' karakter</p>'+
  (k.ozet?'<p class="kt-ozet" style="font-size:14px;margin-bottom:10px">'+e(String(k.ozet))+'</p>':'')+
  '<div class="kt-oku">'+e(k.icerik)+'</div><button class="btn ikinci" onclick="modalKapat()">Kapat</button>');
};
async function dosyaIslem(islem,kid,veriObj,basari){
 if(islemde)return false;islemde=true;
 try{
  await API.rpc("uc_kitap_islem",{p_islem:islem,p_id:id(kid),p_veri:veriObj||{}});
  if(typeof modalKapat==="function")modalKapat();
  if(basari&&typeof toast==="function")toast(basari);
  sekme="dosya";try{sessionStorage.setItem("kt_sekme",sekme);}catch(_){}
  await window.soKitapVitriniAc();
  return true;
 }catch(err){
  if(typeof toast==="function")toast(typeof hataCevir==="function"?hataCevir(err.message||String(err)):String(err.message||err),true);
  return false;
 }finally{islemde=false;}
}
window.soDosyaGonder=function(kid){
 var k=tumBul(kid);if(!k)return;
 var g=id(k.eser)||id(k.id);
 var bekleyenYv=tumKitaplar().filter(function(x){return x.yazar_benim&&(id(x.eser)||id(x.id))===g&&x.durum==="teklif";}).map(function(x){return id(x.yayinevi);});
 var l=panelYayinevleri().filter(function(y){return bekleyenYv.indexOf(id(y.id))<0;}).sort(function(a,b){return String(a.ad).localeCompare(String(b.ad),"tr");});
 if(!l.length){if(typeof toast==="function")toast("Kitabını gönderebileceğin başka yayınevi yok.",true);return;}
 var sec=l.map(function(y){return '<option value="'+id(y.id)+'">'+e(y.ad+(y.sahip?" · sahibi "+y.sahip:"")+(Number(y.bekleyen)>0?" · "+y.bekleyen+" bekleyen dosya":"")+" · "+sayi(y.yayinlanan)+" yayımlanan")+'</option>';}).join("");
 var m=modal('<h3>'+(bekleyenYv.length?"Başka yayınevine de gönder":"Yayınevine gönder")+'</h3><p class="alt">«'+e(k.baslik)+'» · Metin, tanıtım ve '+e(para(k.fiyat))+' fiyatın aynen gider.</p>'+
  '<div class="kt-form" style="margin-top:12px"><div class="alan"><label for="ktDosyaYv">Yayınevi</label><select id="ktDosyaYv">'+sec+'</select></div></div>'+
  '<p class="kt-not" style="margin-bottom:12px">Yayınevinin karar için '+e((veri&&veri.inceleme_saat)||72)+' saati var. Kitabın aynı anda en çok 3 yayınevinde incelenebilir; biri yayımlarsa diğer dosyalar kendiliğinden geri çekilir.</p>'+
  '<button class="btn" id="ktDosyaGonder">Gönder</button><button class="btn ikinci" onclick="modalKapat()">Vazgeç</button>');
 var b=m.querySelector("#ktDosyaGonder");
 b.onclick=async function(){
  if(b.disabled)return;b.disabled=true;
  var ok=await dosyaIslem("kopya_gonder",k.id,{yayinevi:id(m.querySelector("#ktDosyaYv").value)},"Kitabın yayınevine gönderildi. Aşamaları Dosyalarım'dan takip edebilirsin.");
  if(!ok&&document.body.contains(b))b.disabled=false;
 };
};
window.soKitapHakGeri=async function(kid){
 var k=tumBul(kid);if(!k)return;
 var ok=typeof onayla!=="function"||await onayla("Haklarını geri al","«"+e(k.baslik)+"» "+e(k.yayinevi_ad||"")+" yayınevinden alınacak ve vitrinden kalkacak. Satış geçmişin ve satın alanların kitaplığı korunur. Sonra kitabını başka bir yayınevine gönderebilirsin.","Haklarımı geri al",true);
 if(ok)return dosyaIslem("haklari_geri_al",kid,{},"Kitabın hakları artık sende. Şimdi başka bir yayınevine gönderebilirsin.");
};
window.soDosyaGeriCek=async function(kid){
 var k=tumBul(kid);if(!k)return;
 var ok=typeof onayla!=="function"||await onayla("Dosyayı geri çek","«"+e(k.baslik)+"» "+e(k.yayinevi_ad||"")+" yayınevinden geri çekilecek. Kitabın sende kalır; istediğin zaman başka bir yayınevine gönderebilirsin.","Geri çek",true);
 if(ok)return dosyaIslem("geri_cek",kid,{},"Dosya geri çekildi.");
};
})();
