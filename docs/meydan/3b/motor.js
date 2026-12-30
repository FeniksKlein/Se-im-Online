/* =====================================================================
   MEYDAN 3B — gerçek zamanlı başkent (three.js + kendi gölgelendiricileri)
   Şehir: oyundaki Meydan'ın kaynak sahnesi (gelistirici/meydan/sahne.py). Işık: ışın izlemeyle önceden pişirildi (veri.js).
   Oyundaki bağlantısı: gelistirici/www/meydan_3b.js. Kaynak ve üretim: gelistirici/meydan/3b/OKU.md
   Kademe: 0 tam · 1 daha az nokta · 2 ışın izleme kapalı · 3 yansıma ve sis kapalı, kenar yumuşatma yok. Telefon yetişemezse
   kademe kendiliğinden düşer (o.kademe), 3 de yetmezse o.olmadi('yavas') ile bugünkü resme dönülür.
   Kural: Anıtkabir ve Atatürk anıtının üstüne hiçbir şey çizilmez, hiçbir partiye bağlanmaz.
   ===================================================================== */
window.SO_M3 = { kur: function (tuval, o) {
  'use strict';
  var T = window.THREE, V = window.SO_M3_VERI;
  function coz(s, C) { var b = atob(s), n = b.length, u = new Uint8Array(n); for (var i = 0; i < n; i++) u[i] = b.charCodeAt(i); return new C(u.buffer); }
  var gl = tuval.getContext('webgl2', { antialias: false, alpha: false, powerPreference: 'high-performance', stencil: false, depth: false, failIfMajorPerformanceCaveat: !o.zorla });
  if (!gl || gl.getParameter(gl.MAX_TEXTURE_SIZE) < 4096) { o.olmadi && o.olmadi('webgl2'); return null; }
  var R = new T.WebGLRenderer({ canvas: tuval, context: gl }); R.autoClear = false; R.outputColorSpace = T.LinearSRGBColorSpace; R.toneMapping = T.NoToneMapping;
  var YARIM = !!(gl.getExtension('EXT_color_buffer_float') || gl.getExtension('EXT_color_buffer_half_float'));
  var MI = V.M, v2 = function (x, y) { return new T.Vector2(x, y); }, v3 = function (x, y, z) { return new T.Vector3(x, y, z); }, v4 = function (a, b, c, d) { return new T.Vector4(a, b, c, d); };
  function renk(h, k) { var c = new T.Color(h); return v3(c.r * (k || 1), c.g * (k || 1), c.b * (k || 1)); }

  /* ------------------------------------------------ açılıp kapanan teknikler */
  var A = { model: 1, doku: 1, normal: 1, pbr: 1, isima: 1, yansima: 1, parcacik: 1, sis: 1, isin: 1 };

  /* ------------------------------------------------ işlemsel dokular: yükseklik → normal haritası (cihazda üretilir) */
  function dokular() {
    var N = 256, K = 4, d = new Uint8Array(N * N * 4 * K), s = 7;
    function rs() { s = (s * 16807) % 2147483647; return s / 2147483647; }
    function gur(f) { var g = new Float32Array(f * f); for (var i = 0; i < f * f; i++) g[i] = rs(); return function (x, y) { var X = x * f / N, Y = y * f / N, a = X | 0, b = Y | 0, u = X - a, v = Y - b; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); var c = (a + 1) % f, e = (b + 1) % f; a %= f; b %= f; return (g[b * f + a] * (1 - u) + g[b * f + c] * u) * (1 - v) + (g[e * f + a] * (1 - u) + g[e * f + c] * u) * v; }; }
    function fbm(b, n, p) { var k = [], i; for (i = 0; i < n; i++) k.push(gur(b << i)); return function (x, y) { var t = 0, a = 1, m = 0; for (i = 0; i < n; i++) { t += a * k[i](x, y); m += a; a *= p; } return t / m; }; }
    var f0 = fbm(4, 6, .62), p0 = gur(64), f1 = fbm(8, 5, .8), f2 = fbm(16, 4, .85), g2 = gur(128), f3 = fbm(4, 5, .55), H = new Float32Array(N * N);
    [function (x, y) { var q = p0(x, (y * 2.5) % N); return f0(x, y) * .8 - (q > .8 ? (q - .8) * 2.4 : 0); }, function (x, y) { return f1(x, y); }, function (x, y) { return f2(x, y) * .6 + g2(x, y) * .7; }, function (x, y) { return f3(x, y); }].forEach(function (h, k) {
      var x, y, i, gk = [3.2, 3.6, 5, 5][k]; for (y = 0; y < N; y++) for (x = 0; x < N; x++) H[y * N + x] = h(x, y);
      for (y = 0; y < N; y++) for (x = 0; x < N; x++) { i = (k * N * N + y * N + x) * 4; var dx = (H[y * N + (x + 1) % N] - H[y * N + (x + N - 1) % N]) * gk, dy = (H[((y + 1) % N) * N + x] - H[((y + N - 1) % N) * N + x]) * gk; d[i] = Math.max(0, Math.min(255, 127.5 - dx * 127)); d[i + 1] = Math.max(0, Math.min(255, 127.5 - dy * 127)); d[i + 2] = Math.max(0, Math.min(255, H[y * N + x] * 255)); d[i + 3] = 255; }
    });
    var t = new T.DataArrayTexture(d, N, N, K); t.wrapS = t.wrapT = T.RepeatWrapping; t.magFilter = T.LinearFilter; t.minFilter = T.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = Math.min(4, R.capabilities.getMaxAnisotropy()); t.needsUpdate = true; return t;
  }
  function yaprakDoku() {
    var c = document.createElement('canvas'), n = 128, x, i, q, r; c.width = c.height = n; x = c.getContext('2d'); x.clearRect(0, 0, n, n); var s = 5; function u() { s = (s * 16807) % 2147483647; return s / 2147483647; }
    for (i = 0; i < 74; i++) { q = u() * 6.283; r = Math.sqrt(u()) * 48; x.save(); x.translate(64 + Math.cos(q) * r, 64 + Math.sin(q) * r); x.rotate(u() * 6.283); var g = 95 + u() * 160 | 0; x.fillStyle = 'rgb(' + g + ',' + g + ',' + g + ')'; x.beginPath(); x.ellipse(0, 0, 4 + u() * 3, 8 + u() * 5, 0, 0, 7); x.fill(); x.restore(); }
    var t = new T.CanvasTexture(c); t.generateMipmaps = true; t.minFilter = T.LinearMipmapLinearFilter; t.premultiplyAlpha = false; return t;
  }
  function tuvalDoku(w, h, f) { var c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d'), w, h); var t = new T.CanvasTexture(c); t.minFilter = T.LinearMipmapLinearFilter; t.anisotropy = Math.min(4, R.capabilities.getMaxAnisotropy()); return t; }
  var YZ = '"Inter","Helvetica Neue",Arial,sans-serif';
  // Türk bayrağı, 2893 sayılı kanunun ölçüleriyle (G=1, boy 1,5)
  var bayrakT = tuvalDoku(384, 256, function (x, w, G) { x.fillStyle = '#e30a17'; x.fillRect(0, 0, w, G); x.fillStyle = '#fff'; x.beginPath(); x.arc(G * .5, G * .5, G * .25, 0, 7); x.fill(); x.fillStyle = '#e30a17'; x.beginPath(); x.arc(G * .5625, G * .5, G * .2, 0, 7); x.fill(); x.fillStyle = '#fff'; x.beginPath(); for (var i = 0; i < 10; i++) { var a = Math.PI + i * Math.PI / 5, r = G * (i % 2 ? .0477 : .125); x.lineTo(G * .8208 + Math.cos(a) * r, G * .5 + Math.sin(a) * r); } x.fill(); });
  var ledler = {};
  // dev ekrana olay yazısı (eylem, miting, seçim, yılbaşı) ve miting perdesi
  function yaziDoku(ust, bas, renk, w, h) {
    return tuvalDoku(w, h, function (x) {
      x.fillStyle = renk; x.fillRect(0, 0, w, h); var rk = parseInt(renk.slice(1), 16), ac = (rk >> 16) * .3 + (rk >> 8 & 255) * .59 + (rk & 255) * .11 > 150; x.fillStyle = 'rgba(0,0,0,.16)'; x.fillRect(0, h * .86, w, h * .14);
      var yz = ac ? '#0b1026' : '#fff', p = h * .3; if (ust) { x.font = '800 ' + h * .13 + 'px ' + YZ; var u = x.measureText(ust).width; x.fillStyle = yz; x.fillRect(w * .05, h * .1, u + w * .04, h * .18); x.fillStyle = renk; x.fillText(ust, w * .07, h * .24); }
      x.fillStyle = yz; do { x.font = '800 ' + p + 'px ' + YZ; p -= 2; } while (x.measureText(bas).width > w * .9 && p > 12); x.fillText(bas, ust ? w * .05 : (w - x.measureText(bas).width) / 2, ust ? h * .66 : h * .5 + p * .36);
    });
  }
  function ledCiz(k, ust, bas, alt, tur) {
    return tuvalDoku(k === 'led' ? 1024 : 768, k === 'led' ? 390 : 403, function (x, w, h) {
      var g = x.createLinearGradient(0, 0, w, h); if (tur) { g.addColorStop(0, '#5b0d18'); g.addColorStop(1, '#a5162a'); } else { g.addColorStop(0, '#0b2c63'); g.addColorStop(1, '#1f6fb8'); } x.fillStyle = g; x.fillRect(0, 0, w, h);
      var i, j; if (!tur) { for (j = 0; j < 7; j++) { var r = h * (.3 + j * .075), n = 14 + j * 5; for (i = 0; i <= n; i++) { var a = Math.PI + i / n * Math.PI, f = i / n; x.fillStyle = f < .4 ? '#ff8d95' : f < .62 ? '#ffe6a8' : '#e9f4ff'; x.beginPath(); x.arc(w * .75 + Math.cos(a) * r, h * .82 + Math.sin(a) * r, h * .021, 0, 7); x.fill(); } } } else { for (i = 0; i < 7; i++) { x.fillStyle = 'rgba(255,190,180,.75)'; var hh = h * [.16, .24, .2, .34, .42, .38, .5][i]; x.fillRect(w * (.6 + i * .05), h * .64 - hh, w * .036, hh); } }
      x.fillStyle = tur ? '#fff' : '#d81f2e'; x.fillRect(w * .05, h * .1, x.measureText(ust).width * 3.3 + w * .03, h * .12); x.fillStyle = tur ? '#a5162a' : '#fff'; x.font = '700 ' + h * .085 + 'px ' + YZ; x.fillText(ust, w * .065, h * .19);
      x.fillStyle = '#fff'; x.font = '800 ' + h * .17 + 'px ' + YZ; bas.split('\n').forEach(function (s, i) { x.fillText(s, w * .05, h * (.41 + i * .18)); });
      x.fillStyle = '#f3f6fa'; x.fillRect(0, h * .84, w, h * .16); x.fillStyle = '#101728'; x.font = '600 ' + h * .085 + 'px ' + YZ; x.fillText(alt, w * .05, h * .95);
    });
  }
  ledler.led = ledCiz('led', 'TBMM', 'GENEL\nKURUL', 'Meclis, seçim ve ülke gündemi', 0);
  ledler.ledg = ledCiz('ledg', 'HABER', 'SON\nDAKİKA', 'Bugün ülkede ne oluyor?', 1);
  // Mağaza tabelası (30.12.2026: Hesabım binası Mağaza oldu)
  ledler.mgz = tuvalDoku(1024, 201, function (x, w, h) {
    x.fillStyle = '#0d0a26'; x.fillRect(0, 0, w, h); x.strokeStyle = '#ffc64a'; x.lineWidth = 12; x.strokeRect(5, 5, w - 10, h - 10); x.fillStyle = '#ffd05e'; x.font = '800 132px ' + YZ; var g = x.measureText('MAĞAZA').width, b = (w - g - 124) / 2; x.fillText('MAĞAZA', b + 124, h * .5 + 50);
    x.fillRect(b, 76, 88, 86); x.strokeStyle = '#ffd05e'; x.lineWidth = 11; x.beginPath(); x.arc(b + 44, 78, 25, Math.PI, 0); x.stroke();
  });

  /* ------------------------------------------------ ortak değerler */
  var kutI = coz(V.kut, Float32Array), NK = kutI.length / 8, kis = coz(V.kisik, Uint8Array);
  // Mağaza: eski evin havuzu kalkar; tabela direği, çizgili tente, halı ve hediye kutuları eklenir (sahne.py ev() ile aynı ölçüler)
  for (var hi = 0; hi < kutI.length; hi += 8) if (kutI[hi + 7] === V.M.havuz && Math.abs(kutI[hi] - 1.97) < .02 && Math.abs(kutI[hi + 1] - 10.58) < .02) kutI[hi + 3] = kutI[hi + 4] = kutI[hi + 5] = 0;
  var MGZ = (function () {
    var x = 1.62, y = 11.2, l = [], b = function (m, a, c, z, sx, sy, sz) { l.push(a, c, z, sx, sy, sz, 0, V.M[m]); }, i;
    b('kmetal', x + .18, y - .05, .825, 1.24, .03, .262); b('bronz', x + .18, y - .05, 1.087, 1.26, .045, .012);
    for (i = 0; i < 14; i++) { b(i % 2 ? 'bezb' : 'kirmizi', x - .66 + i * .1, y - .25, .43, .1, .12, .012); b(i % 2 ? 'bezb' : 'kirmizi', x - .66 + i * .1, y - .31, .375, .1, .008, .06); }
    b('bordo', x + .15, y - .56, .07, .24, .7, .006);
    [[-.32, -.52, .13, 'kirmizi'], [-.2, -.62, .09, 'bezb'], [.56, -.5, .14, 'bezb'], [.7, -.6, .1, 'kirmizi'], [.5, -.66, .08, 'kirmizi']].forEach(function (q) { var s = q[2]; b(q[3], x + q[0], y + q[1], .067, s, s, s * .8); b('pirinc', x + q[0], y + q[1], .066, s * .2, s * 1.03, s * .83); b('pirinc', x + q[0], y + q[1], .066, s * 1.03, s * .2, s * .83); });
    return new Float32Array(l);
  })();
  function veriDoku(d, w, h, f, t) { var x = new T.DataTexture(d, w, h, f, t); x.minFilter = x.magFilter = T.NearestFilter; x.needsUpdate = true; return x; }
  var bw = 2048, bh = Math.ceil(kis.length / 2 / bw), bd = new Uint8Array(bw * bh * 2); bd.set(kis);
  var tMat = veriDoku(coz(V.mat, Float32Array), 4, V.nmat, T.RGBAFormat, T.FloatType), tKis = veriDoku(bd, bw, bh, T.RGFormat, T.UnsignedByteType); R.initTexture && 0;
  var bosI = new T.DataTexture(new Uint8Array([0, 255, 0, 255]), 1, 1, T.RGBAFormat); bosI.needsUpdate = true;
  var U = { uVP: { value: new T.Matrix4() }, uKam: { value: v3(0, 0, 10) }, tMat: { value: tMat }, tKis: { value: tKis }, tN: { value: dokular() }, tIA: { value: bosI }, tIB: { value: bosI }, tG: { value: null }, uGV: { value: new T.Matrix4() }, uT: { value: 0 }, uKar: { value: 0 }, uGece: { value: 1 }, uGunes: { value: v3(0, 0, 1) }, uGR: { value: v3(1, 1, 1) }, uGok: { value: [v3(0, 0, 0), v3(0, 0, 0), v3(0, 0, 0), v3(0, 0, 0)] }, uGokK: { value: 1 }, uAmb: { value: v3(1, 1, 1) }, uSicak: { value: v3(1, 1, 1) }, uIsima: { value: 1 }, uNm: { value: 1 }, uDk: { value: 1 }, uPbr: { value: 1 }, uIslak: { value: .6 }, uYan: { value: 1 }, uSis: { value: 1 }, uSisR: { value: v3(1, 1, 1) }, uSisY: { value: .02 }, uYildiz: { value: 0 }, uAgacYok: { value: 0 } };

  var ORTAK = [
    'precision highp float;precision highp int;precision highp sampler2D;precision highp sampler2DArray;',
    'uniform vec3 uKam,uGunes,uGR,uAmb,uSicak,uSisR;uniform vec3 uGok[4];uniform float uT,uKar,uGece,uGokK,uIsima,uNm,uDk,uPbr,uIslak,uYan,uSis,uSisY,uYildiz,uAgacYok;uniform mat4 uVP,uGV;uniform sampler2D tIA,tIB,tG;uniform sampler2DArray tN;',
    'float h1(float n){return fract(sin(n*12.9898)*43758.5453);}float h2(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}',
    // zemin ışık haritası: r ılık ışık, g gökyüzü
    'vec2 isikH(vec2 p,float z,float l){vec2 a=(p-vec2(-10.,8.))/vec2(20.,38.),b=(p-vec2(-13.,54.))/vec2(26.,20.);vec2 r=vec2(0.,1.);if(p.y<50.){vec2 k=smoothstep(vec2(0.),vec2(.03),a)*smoothstep(vec2(0.),vec2(.03),1.-a);r=mix(r,textureLod(tIA,a,l).rg,k.x*k.y);}else if(z>1.5){vec2 k=smoothstep(vec2(0.),vec2(.03),b)*smoothstep(vec2(0.),vec2(.03),1.-b);r=mix(r,textureLod(tIB,b,l).rg,k.x*k.y);}return r;}',
    'vec3 gokR(float z){z=max(z,0.);vec3 c=mix(uGok[0],uGok[1],smoothstep(0.,.07,z));c=mix(c,uGok[2],smoothstep(.05,.22,z));return mix(c,uGok[3],smoothstep(.18,.75,z))*uGokK;}'
  ].join('\n');

  /* ------------------------------------------------ PBR yüzey */
  var YUZEY = ORTAK + [
    'in vec3 vP;in vec3 vN;in vec2 vL;in vec2 vU;in vec2 vB;flat in vec4 vA;flat in vec4 vC;flat in vec4 vD;flat in vec4 vE;flat in vec2 vH;out vec4 cik;',
    'float golge(vec3 p){vec4 q=uGV*vec4(p,1.);vec3 s=q.xyz*.5+.5;if(any(lessThan(s,vec3(0.)))||any(greaterThan(s,vec3(1.))))return 1.;float r=0.;vec2 e=vec2(1./2048.);for(int i=0;i<4;i++){vec2 d=vec2(float(i&1),float(i>>1))-.5;r+=step(s.z-.0012,texture(tG,s.xy+d*e*1.6).r);}return r*.25;}',
    'float D(float n,float a){float d=n*n*(a*a-1.)+1.;return a*a/(3.14159*d*d);}',
    'void main(){vec3 N=normalize(vN),Vv=uKam-vP;float uz=length(Vv);Vv/=uz;int tip=int(vE.w+.5);bool ust=abs(N.z)>.6;',
    ' vec3 X=ust?vec3(1.,0.,0.):normalize(vec3(-N.y,N.x,0.)+1e-5),Y=ust?vec3(0.,1.,0.):vec3(0.,0.,1.);vec2 uv=vec2(dot(vP,X),dot(vP,Y));if(!ust&&abs(N.x)>.7)uv.x+=.137;',
    ' vec3 al=vA.rgb;float pu=clamp(vA.a,.045,1.),me=vC.a,em=0.;vec3 er=al;vec4 dk=vec4(.5,.5,.5,1.);float ince=1.-smoothstep(16.,46.,uz);',
    ' if(uDk>.5&&tip!=1&&tip!=3){float kt=vD.x;dk=texture(tN,vec3(uv*vD.y*.13,kt));float bb=texture(tN,vec3(uv*vD.y*.021+.3,3.)).b;float k=smoothstep(.3,.7,dk.b*.55+bb*.45);al=mix(vA.rgb,vC.rgb,k);al*=.8+.4*bb;pu=clamp(pu+(.5-dk.b)*.25,.045,1.);}else if(tip!=1&&tip!=3)al=mix(vA.rgb,vC.rgb,.5);',
    // normal haritası + derz pahı
    ' vec2 nt=(dk.xy*2.-1.)*(uNm*(.35+vD.z*2.2))*(1.-smoothstep(20.,70.,uz));',
    ' if(vE.x>0.&&uDk>.5&&ince>0.){vec2 g=uv/vE.xy;float s=floor(g.y);g.x+=mod(s,2.)*.5;vec2 f=fract(g),kn=(min(f,1.-f))*vE.xy,w=max(fwidth(uv),vec2(1e-5));float d=min(kn.x,kn.y),mw=max(vE.z*.9,.0025);float j=1.-smoothstep(mw*.5,mw+max(w.x,w.y)*1.2,d);al*=1.-(ust?.16:.24)*j*ince;al*=1.+(h2(vec2(floor(g.x),s))-.5)*.1*ince;vec2 y=(kn.x<kn.y?vec2(sign(f.x-.5),0.):vec2(0.,sign(f.y-.5)));nt+=y*j*(ust?.12:.4)*uNm*ince;}',
    ' vec2 li=vec2(vL.x*vL.x*4.,vL.y);if(ust&&N.z>.9&&(vP.z<.066||(vP.y>54.&&abs(vP.z-2.12)<.03))){vec2 q=isikH(vP.xy,vP.z,0.);li=vec2(q.x*q.x*4.,q.y);}',
    ' float mask=0.;',
    ' if(tip==2){',   // uzak binalar: işlemsel cephe
    '  float kh=vH.y;if(!ust&&vP.z<vU.y-kh*.25){vec2 c=vec2(uv.x/(kh*1.24),vP.z/kh),i=floor(c),f=fract(c);vec2 w=fwidth(c);float px=smoothstep(.2-w.x,.2+w.x,f.x)*smoothstep(.2-w.x,.2+w.x,1.-f.x)*smoothstep(.24-w.y,.24+w.y,f.y)*smoothstep(.2-w.y,.2+w.y,1.-f.y);float r=h2(i+vH.x*7.+floor(N.x*3.)),y=step(1.-.24*uGece,r);al=mix(al,vec3(.02,.028,.036),px);pu=mix(pu,.15,px);em=px*y*(.35+.9*h2(i+3.1));er=mix(vec3(1.,.55,.22),vec3(1.,.8,.55),h2(i+9.));nt*=1.-px;}else if(ust)al=vec3(.11,.115,.12)*(.8+.4*dk.b);}',
    ' if(tip==1){',   // cam ve pencere: doğrama, perde, iç ışık
    '  vec2 f=vU,b=vB,k=min(f,1.-f)*b,w=max(fwidth(f*b),vec2(1e-5));float r=vH.x;float cr=1.-smoothstep(.0055,.0055+w.x*1.5,k.x)*smoothstep(.0055,.0055+w.y*1.5,k.y);float orta=b.x>.1?1.-smoothstep(.0028,.0028+w.x*1.5,abs(f.x-.5)*b.x):0.;cr=max(cr,orta)*(1.-smoothstep(14.,34.,uz));',
    '  float yan=vD.w;float acik=1.;float cal=h1(r*91.7+floor(uT*.035+r*17.));if(r>.72)acik=mix(1.,step(.4,cal),step(.72,r));',
    '  float per=smoothstep(.32,.0,abs(f.x-step(.5,f.x)))*step(.45,h1(r*37.));vec3 ic=mix(vA.rgb,vec3(1.,.83,.62),.25);float yk=.62+.62*smoothstep(.0,.95,f.y);yk*=1.-.45*per;yk*=.82+.36*h1(r*5.+floor(f.x*3.));float esya=smoothstep(.3,.24,f.y)*step(.5,h1(r*11.+floor(f.x*4.)));yk*=1.-.55*esya;',
    '  em=yan*acik*yk*(1.-cr*.85)*(vP.y>60.&&vP.y<76.?2.3:1.);er=ic;al=mix(vec3(.012,.018,.025),vec3(.06),cr);pu=.06+cr*.4;me=0.;nt=vec2(sin(r*50.),cos(r*70.))*.012;}',
    ' if(tip==3){em=vD.w;er=vA.rgb;}',
    ' if(tip==4){em=(.18+.2*smoothstep(1.,.2,vP.z))*uGece;er=vec3(1.,.86,.66);}',
    ' if(tip==8){al*=.85+.4*dk.b;}',
    ' float kr=0.;if(uKar>.5&&tip!=1&&tip!=3&&tip!=9&&tip!=4){float y=smoothstep(.35,.62,N.z),gu=texture(tN,vec3(vP.xy*.11,3.)).b*.65+dk.b*.35;float e=tip==7?.6:(vP.z<.066&&vP.y<33.?.47:.22);kr=y*smoothstep(e-.05,e+.09,gu);if(tip==7)kr*=.55;if(tip==10)kr*=.3;al=mix(al,vec3(.74,.79,.88),kr);pu=mix(pu,.62,kr);me*=1.-kr;nt*=1.-.55*kr;}',
    ' if(tip==7&&ust&&vP.z<.03){float su=smoothstep(.36,.62,texture(tN,vec3(vP.xy*.045+.17,3.)).b);float is=uIslak*mix(.35,1.,su)*(1.-kr);pu=mix(pu,.1,is);al*=1.-.45*is;mask=is*.95;nt*=1.-.75*is;}',
    ' else if(ust&&vP.z<.066&&vP.y<40.&&tip==0){mask=uIslak*.42*(1.-kr);al*=1.-.2*uIslak*(1.-kr);pu=mix(pu,.3,uIslak*.7*(1.-kr));}else if(ust&&vP.y>54.&&abs(vP.z-2.12)<.03)mask=uIslak*.4*(1.-kr);',
    ' if(tip==5){al=vD.w>0.?vec3(.02,.2,.25):vec3(.008,.02,.028);mask=1.;pu=.05;if(vA.g>.1){em=.55*uGece;er=vec3(.1,.62,.85);al=vec3(.03,.3,.4);}}',
    ' vec3 n=normalize(N+X*nt.x+Y*nt.y);',
    ' if(tip==4)li.x*=.3;float lt=li.x*1.25/(1.+li.x*.3),gk=li.y;vec3 gokU=mix(uAmb*.55,uAmb,n.z*.5+.5);vec3 e=gokU*gk+uSicak*lt*(.86+.28*dot(n,N));',
    ' float nl=max(dot(n,uGunes),0.);float gl=nl>0.?golge(vP+N*.025):0.;vec3 gu=uGR*nl*gl;',
    ' vec3 c;if(uPbr>.5){vec3 f0=mix(vec3(.04),al,me),df=al*(1.-me);float nv=max(dot(n,Vv),.02);vec3 H=normalize(uGunes+Vv);float a=pu*pu;float vh=max(dot(Vv,H),0.);vec3 F=f0+(1.-f0)*pow(1.-vh,5.);float k=a*.5+.03;float G=1./((nl*(1.-k)+k)*(nv*(1.-k)+k)*4.);',
    '  c=df*(e+gu*.3183*(1.-F))+gu*min(D(max(dot(n,H),0.),max(a,.004))*G,24.)*F;',
    '  vec3 r=reflect(-Vv,n);vec3 Fr=f0+(max(vec3(1.-pu),f0)-f0)*pow(1.-nv,5.);vec3 sp=gokR(r.z*.9+.05*pu)*smoothstep(-.12,.25,r.z)*mix(gk,1.,.15);sp+=uSicak*(.16*smoothstep(.35,-.2,abs(r.z)-.05)*uGece*(1.-pu*.6)+lt*.55);c+=sp*Fr*(mask>0.?1.-uYan*mask:1.)*(tip==1?1.3:1.);',
    ' }else c=al*(e+gu*.3183);',
    ' c+=er*em*uIsima;cik=vec4(c,mask);}'
  ].join('\n');
  var MATV = 'uniform sampler2D tMat;flat out vec4 vA;flat out vec4 vC;flat out vec4 vD;flat out vec4 vE;flat out vec2 vH;void mlz(int m){vA=texelFetch(tMat,ivec2(0,m),0);vC=texelFetch(tMat,ivec2(1,m),0);vD=texelFetch(tMat,ivec2(2,m),0);vE=texelFetch(tMat,ivec2(3,m),0);}\n';
  function mlz(v, f, ek) { var m = new T.RawShaderMaterial({ glslVersion: T.GLSL3, uniforms: Object.assign({}, U, ek && ek.uniforms), vertexShader: v, fragmentShader: f }); if (ek) for (var k in ek) if (k !== 'uniforms') m[k] = ek[k]; m.toneMapped = false; return m; }
  var DERIN = 'precision highp float;precision highp sampler2D;out vec4 cik;void main(){cik=vec4(1.);}';

  // 1) kutular — tek çizimde çoğaltma (instancing)
  var kutuG = new T.InstancedBufferGeometry(), F = [[[-.5, -.5, 0], [.5, -.5, 0], [-.5, -.5, 1], [.5, -.5, 1]], [[-.5, .5, 0], [-.5, -.5, 0], [-.5, .5, 1], [-.5, -.5, 1]], [[.5, -.5, 0], [.5, .5, 0], [.5, -.5, 1], [.5, .5, 1]], [[-.5, -.5, 1], [.5, -.5, 1], [-.5, .5, 1], [.5, .5, 1]], [[.5, .5, 0], [-.5, .5, 0], [.5, .5, 1], [-.5, .5, 1]]], FN = [[0, -1, 0], [-1, 0, 0], [1, 0, 0], [0, 0, 1], [0, 1, 0]], ps = [], ns = [], fs = [], ix = [];
  F.forEach(function (f, i) { f.forEach(function (p, j) { ps.push(p[0], p[1], p[2]); ns.push.apply(ns, FN[i]); fs.push(i, j); }); var b = i * 4; ix.push(b, b + 1, b + 3, b, b + 3, b + 2); });
  function kutuGeo(veri, dinamik) { var g = new T.InstancedBufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(ps, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(ns, 3)); g.setAttribute('aF', new T.Float32BufferAttribute(fs, 2)); g.setIndex(ix); var b = new T.InstancedInterleavedBuffer(veri, 8); if (dinamik) b.setUsage(T.DynamicDrawUsage); g.setAttribute('iP', new T.InterleavedBufferAttribute(b, 4, 0)); g.setAttribute('iQ', new T.InterleavedBufferAttribute(b, 4, 4)); g.instanceCount = veri.length / 8; g._b = b; return g; }
  var KV = ORTAK + MATV + ['in vec3 position,normal;in vec2 aF;in vec4 iP,iQ;uniform sampler2D tKis;out vec3 vP,vN;out vec2 vL,vU,vB;uniform mat4 uMat;',
    'void main(){vec3 s=vec3(iP.w,iQ.xy);float rz=iQ.z;int m=int(iQ.w+.5);float kr=0.;if(m>=100){m-=100;kr=1.;}mlz(m);bool bn=int(vE.w+.5)==2;vH=vec2(h1(iP.x*3.7+iP.z*17.3+iP.y*5.1),rz);if(bn)rz=0.;float c=cos(rz),n=sin(rz);vec3 l=position*s;l.xy=vec2(l.x*c-l.y*n,l.x*n+l.y*c);vP=l+iP.xyz;vN=vec3(normal.x*c-normal.y*n,normal.x*n+normal.y*c,normal.z);',
    'int f=int(aF.x+.5),j=int(aF.y+.5);vU=vec2(float(j&1),float(j>>1));vB=f==3?s.xy:(f==0||f==4?s.xz:s.yz);',
    '#ifdef DINAMIK\nvec2 q=isikH(iP.xy,iP.z,1.);vL=vec2(q.x*(f==3?1.:.8),q.y*(f==3?1.:.6));\n#else\nint k=gl_InstanceID*20+f*4+j;vL=texelFetch(tKis,ivec2(k%2048,k/2048),0).rg;\n#endif\n',
    'if(bn)vU=vec2(vU.x,iP.z+s.z);gl_Position=uMat*vec4(vP,1.);if(kr>uKar+.5||(kr>.5&&uAgacYok>.5&&abs(vP.x)<.86&&vP.y>12.9&&vP.y<16.))gl_Position=vec4(2.,2.,2.,0.);}'].join('\n');
  var uAna = { uMat: U.uVP }, uGol = { uMat: U.uGV };
  var S = new T.Scene(), SG = new T.Scene(), SP = new T.Scene(); S.matrixWorldAutoUpdate = SG.matrixWorldAutoUpdate = SP.matrixWorldAutoUpdate = false;
  function ekle(sah, g, m, sira) { var o = new T.Mesh(g, m); o.frustumCulled = false; o.renderOrder = sira || 0; sah.add(o); return o; }
  ekle(S, kutuGeo(MGZ), mlz(KV, YUZEY, { uniforms: uAna, defines: { DINAMIK: 1 } }));
  var kg = kutuGeo(kutI); ekle(S, kg, mlz(KV, YUZEY, { uniforms: uAna })); ekle(SG, kg, mlz(KV, DERIN, { uniforms: uGol, side: T.DoubleSide }));

  // 2) serbest örgüler (sütun, kubbe, heykel, tepe)
  var og = new T.BufferGeometry(); og.setAttribute('position', new T.BufferAttribute(coz(V.mp, Uint16Array), 4)); og.setAttribute('normal', new T.BufferAttribute(coz(V.mn, Int8Array), 4, true)); og.setAttribute('aL', new T.BufferAttribute(coz(V.mb, Uint8Array), 2, true)); og.setIndex(new T.BufferAttribute(coz(V.mi, Uint16Array), 1));
  var OV = ORTAK + MATV + ['in vec4 position;in vec4 normal;in vec2 aL;uniform vec3 uLo,uHi;uniform mat4 uMat;out vec3 vP,vN;out vec2 vL,vU,vB;',
    'void main(){int m=int(position.w+.5);float kr=0.;if(m>=100){m-=100;kr=1.;}mlz(m);vP=uLo+(uHi-uLo)*position.xyz/65535.;vN=normal.xyz;vL=aL;vU=vec2(.5);vB=vec2(1.);vH=vec2(.3);gl_Position=uMat*vec4(vP,1.);if(kr>uKar+.5||(kr>.5&&uAgacYok>.5&&abs(vP.x)<.86&&vP.y>12.9&&vP.y<16.))gl_Position=vec4(2.,2.,2.,0.);}'].join('\n');
  var sin = { uLo: { value: v3().fromArray(V.lo) }, uHi: { value: v3().fromArray(V.hi) } };
  ekle(S, og, mlz(OV, YUZEY, { uniforms: Object.assign({}, uAna, sin), side: T.DoubleSide })); ekle(SG, og, mlz(OV, DERIN, { uniforms: Object.assign({}, uGol, sin), side: T.DoubleSide }));

  // 3) ağaçlar — üç kalıp, binlerce kopya
  (function () {
    var ag = coz(V.ag, Float32Array), ks = [[], [], []], i, s = 11; for (i = 0; i < ag.length; i += 8) ks[ag[i]].push(i); function u() { s = (s * 16807) % 2147483647; return s / 2147483647; }
    var AV = ORTAK + ['in vec3 position,normal;in vec2 uv;in vec4 iP;in vec4 iS;uniform mat4 uMat;out vec3 vP,vN;out vec2 vU,vL;out float vR;',
      'void main(){float c=cos(iS.z),n=sin(iS.z);vec3 l=position*vec3(iP.w,iP.w,iS.x);l.xy=vec2(l.x*c-l.y*n,l.x*n+l.y*c);vP=l+iP.xyz;float k=max(position.z-.2,0.);vP.xy+=vec2(sin(uT*1.1+iP.x*2.+position.z*5.),cos(uT*.9+iP.y))*.012*k*iP.w;vN=vec3(normal.x*c-normal.y*n,normal.x*n+normal.y*c,normal.z);vU=uv;vR=h1(iP.x*7.+iP.y*3.);',
      'vec2 q=isikH(vP.xy,iP.z,2.6);vL=vec2(q.x*q.x*4.*(1.15-.5*position.z),mix(.35,1.,smoothstep(.15,.6,position.z)));gl_Position=uMat*vec4(vP,1.);}'].join('\n');
    var AF = ORTAK + ['uniform sampler2D tY;in vec3 vP,vN;in vec2 vU,vL;in float vR;out vec4 cik;float golge(vec3 p){vec4 q=uGV*vec4(p,1.);vec3 s=q.xyz*.5+.5;return step(s.z-.003,texture(tG,s.xy).r);}',
      'void main(){vec3 n=normalize(vN),al;float t=1.;if(vU.x>1.5){al=vec3(.05,.035,.025);}else{vec4 y=texture(tY,vU);float lo=max(0.,textureQueryLod(tY,vU).x);',
      '#ifdef YOKLOD\nlo=0.;\n#endif\n',
      'if(y.a*(1.+lo*.3)<.5)discard;t=y.r;al=mix(vec3(.022,.05,.017),vec3(.075,.115,.032),t)*mix(.75,1.3,vR);if(vR>.8)al*=vec3(1.35,1.02,.7);}',
      'if(uKar>.5){float k=smoothstep(.1,.75,n.z+t*.5-.2);al=mix(al,vec3(.6,.68,.8),k*.5);}',
      'float nl=dot(n,uGunes),w=clamp(nl*.6+.4,0.,1.);vec3 e=mix(uAmb*.4,uAmb,n.z*.5+.5)*vL.y+uSicak*vL.x+uGR*.3183*w*mix(.35,1.,golge(vP+n*.05));vec3 V=normalize(uKam-vP);vec3 ge=uGR*al*pow(max(dot(-V,uGunes),0.),4.)*.25;cik=vec4(al*e*1.25+ge,0.);}'].join('\n').replace(/textureQueryLod\(tY,vU\)\.x/, '.5*log2(max(dot(dFdx(vU*128.),dFdx(vU*128.)),dot(dFdy(vU*128.),dFdy(vU*128.))))');
    var AD = ORTAK + 'uniform sampler2D tY;in vec2 vU;out vec4 cik;void main(){if(vU.x<1.5&&texture(tY,vU).a<.4)discard;cik=vec4(1.);}';
    function kalip(tip) {
      var p = [], n = [], t = [], ix = [], i, j;
      function kart(x, y, z, b, nx, ny, nz) { var a = u() * 6.283, e = Math.acos(2 * u() - 1), dx = v3(Math.sin(e) * Math.cos(a), Math.sin(e) * Math.sin(a), Math.cos(e) * .6 + .3).normalize(), q = v3(-dx.y, dx.x, 0).normalize(), w = v3().crossVectors(dx, q), k = p.length / 3; [[-1, -1], [1, -1], [1, 1], [-1, 1]].forEach(function (c) { p.push(x + (q.x * c[0] + w.x * c[1]) * b, y + (q.y * c[0] + w.y * c[1]) * b, z + (q.z * c[0] + w.z * c[1]) * b); n.push(nx, ny, nz); t.push(c[0] * .5 + .5, c[1] * .5 + .5); }); ix.push(k, k + 1, k + 2, k, k + 2, k + 3); }
      if (tip < 2) { var ad = tip ? 12 : 84, m = []; for (i = 0; i < 8; i++) m.push([(u() - .5) * .27, (u() - .5) * .27, .3 + u() * .24]);
        for (i = 0; i < ad; i++) { var c = m[i % 8], a = u() * 6.283, e = Math.acos(2 * u() - 1), r = tip ? .07 : .115, X = c[0] + r * Math.sin(e) * Math.cos(a), Y = c[1] + r * Math.sin(e) * Math.sin(a), Z = c[2] + r * Math.cos(e) * .85, d = v3(X, Y, (Z - .4) * 1.1).normalize(); kart(X, Y, Z, tip ? .13 : .05 + u() * .028, d.x, d.y, d.z); } }
      else for (i = 0; i < 34; i++) { var z = i / 34, rr = .085 * Math.pow(1 - z, .6) * Math.min(1, z * 8 + .3), b2 = u() * 6.283; kart(rr * Math.cos(b2), rr * Math.sin(b2), .08 + z * .82, .055 * (1.1 - z * .55), Math.cos(b2) * .9, Math.sin(b2) * .9, .3); }
      if (tip !== 1) { var k0 = p.length / 3; for (j = 0; j < 5; j++) { var q2 = j / 5 * 6.283; [[.018, 0], [.011, .32]].forEach(function (w) { p.push(Math.cos(q2) * w[0], Math.sin(q2) * w[0], w[1]); n.push(Math.cos(q2), Math.sin(q2), 0); t.push(2, 2); }); } for (j = 0; j < 5; j++) { var x0 = k0 + j * 2, x1 = k0 + (j + 1) % 5 * 2; ix.push(x0, x1, x1 + 1, x0, x1 + 1, x0 + 1); } }
      return [p, n, t, ix];
    }
    var ty = { tY: { value: yaprakDoku() } };
    ks.forEach(function (l, tip) { var k = kalip(tip), g = new T.InstancedBufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(k[0], 3)); g.setAttribute('normal', new T.Float32BufferAttribute(k[1], 3)); g.setAttribute('uv', new T.Float32BufferAttribute(k[2], 2)); g.setIndex(k[3]);
      var a = new Float32Array(l.length * 4), b = new Float32Array(l.length * 4); l.sort(function (x, y) { return ag[x + 2] - ag[y + 2]; }); l.forEach(function (i, j) { a.set([ag[i + 1], ag[i + 2], ag[i + 3], ag[i + 4]], j * 4); b.set([ag[i + 5], 0, ag[i + 6], ag[i + 7]], j * 4); });
      g.setAttribute('iP', new T.InstancedBufferAttribute(a, 4)); g.setAttribute('iS', new T.InstancedBufferAttribute(b, 4)); g.instanceCount = l.length; ekle(S, g, mlz(AV, AF, { uniforms: Object.assign({}, uAna, ty), side: T.DoubleSide })); ekle(SG, g, mlz(AV, AD, { uniforms: Object.assign({}, uGol, ty), side: T.DoubleSide })); });
  })();

  // 4) araçlar ve yürüyen insanlar
  var DIN = [], arabalar = [], kisiler = [], dinV, dinG;
  (function () {
    var s = 29, i; function u() { s = (s * 16807) % 2147483647; return s / 2147483647; }
    var RN = ['a0', 'a1', 'a1', 'a2', 'a3', 'a3', 'a4', 'a5'];
    function araba(yol) { arabalar.push({ yol: yol, s: u(), v: .55 + u() * .35, r: MI[RN[u() * 8 | 0]], i: DIN.length }); for (var k = 0; k < 11; k++) DIN.push(0); }
    for (i = 0; i < 15; i++) { araba({ t: 0, x: .22, y: 1 }); araba({ t: 0, x: .54, y: 1 }); araba({ t: 0, x: .22, y: -1 }); araba({ t: 0, x: .54, y: -1 }); }
    [[12.75, .62], [16.35, .72], [23.2, .8], [32.2, 1.0]].forEach(function (y) { for (var i = 0; i < 9; i++) { araba({ t: 1, y: y[0] - y[1] / 4, d: 1 }); araba({ t: 1, y: y[0] + y[1] / 4, d: -1 }); } });
    for (i = 0; i < 170; i++) { var yan = u() < .5 ? -1 : 1; kisiler.push({ x: yan * (.82 + u() * .24), y: 9.6 + u() * 22, d: u() < .5 ? -1 : 1, v: .05 + u() * .05, m: MI[['insan', 'insan', 'insan2', 'bordo', 'a4', 'a5'][u() * 6 | 0]], f: u() * 6.28, i: DIN.length }); DIN.push(0, 0, 0, 0); }
    for (i = 0; i < 46; i++) { var h = i % 3; kisiler.push({ halka: h ? 1.0 + u() * .08 : 1.655, a: u() * 6.283, d: u() < .5 ? -1 : 1, v: .05 + u() * .05, z: .06, m: MI[['insan', 'insan2', 'bordo', 'a4'][u() * 4 | 0]], f: u() * 6.28, i: DIN.length }); DIN.push(0, 0, 0, 0); }
    for (i = 0; i < 60; i++) { kisiler.push({ yatay: 1, x: (u() - .5) * 7, y: 33.9 + u() * 1.1, d: u() < .5 ? -1 : 1, v: .05 + u() * .05, z: .05, m: MI[['insan', 'insan2', 'bordo', 'a4'][u() * 4 | 0]], f: u() * 6.28, i: DIN.length }); DIN.push(0, 0, 0, 0); }
    dinV = new Float32Array(DIN.length * 8); dinG = kutuGeo(dinV, 1); ekle(S, dinG, mlz(KV, YUZEY, { uniforms: uAna, defines: { DINAMIK: 1 } }));
  })();
  function koy(i, x, y, z, a, b, c, rz, m) { i *= 8; dinV[i] = x; dinV[i + 1] = y; dinV[i + 2] = z; dinV[i + 3] = a; dinV[i + 4] = b; dinV[i + 5] = c; dinV[i + 6] = rz; dinV[i + 7] = m; }
  var OL = { eylem: 0, miting: null, kuyruk: 0 };
  function kapaliYol(x, y) { return (OL.eylem && Math.abs(x) < 1.25 && y > 23.6 && y < 33) || (OL.miting && Math.abs(x) < 1.3 && y > 8.4 && y < 17.2) || (OL.kuyruk && U.uKar.value < .5 && Math.abs(x) < 1.1 && y > 12.9 && y < 17.6); }
  // canlı olaylar: Meclis önünde kalabalık, alt bulvarda miting kürsüsü, sandık çevresinde kuyruk (yerler gelistirici/meydan/olay.py ile aynı)
  var olM = null, olP = null;
  function olay(o) {
    var az = KD >= 2 ? .5 : 1, s = 5, k = [], pn = [], by = bayV.slice(), i, n, x, y; OL = { eylem: o.eylem ? 1 : 0, miting: o.miting || null, kuyruk: o.kuyruk ? 1 : 0 }; U.uAgacYok.value = OL.miting ? 1 : 0;
    function u() { s = (s * 16807) % 2147483647; return s / 2147483647; } function zu(a, b) { return a + (b - a) * u(); }
    function kt(m, x, y, z, a, b, c, r) { k.push(x, y, z, a, b, c, r || 0, MI[m]); }
    var GY = ['insan', 'insan', 'insan2', 'a4', 'a5', 'bordo', 'a0', 'kmetal']; function ki(x, y, z, b) { b = b || 1; var r = zu(-.5, .5); kt(GY[u() * 8 | 0], x, y, z + .008, .034 * b, .024 * b, .046 * b, r); kt('insan', x, y, z - .005, .026 * b, .02 * b, .014, r); kt('ten', x, y, z + .056 * b, .019 * b, .019 * b, .021 * b, r); }
    function bay(x, y, h, b) { by.push(x, y, h, b); kt('metal', x, y, 0, .008, .008, h); }
    if (OL.eylem) {
      for (n = 0; n < 1700 * az;) { x = zu(-.74, .74); y = 24.1 + Math.pow(u(), .85) * 7.7; if (Math.abs(x) < .13 && y < 31.4) continue; ki(x, y, .02); n++; if (u() < .13) pn.push(x, y, .11, u()); else if (u() < .03) pn.push(x, y, .15, 1 + u() * .9); }
      for (i = 0; i < 15; i++) { y = 24.6 + i * .48; x = zu(-.5, .5); var w = zu(.3, .55), kr = i % 4 === 2; kt('kmetal', x - w / 2, y, .02, .008, .008, .25); kt('kmetal', x + w / 2, y, .02, .008, .008, .25); kt(kr ? 'kirmizi' : 'bezb', x, y - .006, .16, w, .004, .09); for (n = 0; n < (w / .05 | 0) - 1; n++) kt(kr ? 'bezb' : 'kmetal', x - w / 2 + .045 + n * .05, y - .0095, .185, .03, .002, .04); }
      for (i = 0; i < 26; i++) bay(zu(-.7, .7), 24.3 + i * .28, zu(.24, .34), .3);
      for (i = 0; i < 24; i++) { x = -.72 + i * .0626; kt('kmetal', x, 32.05, .02, .045, .03, .09); kt('camg', x, 32.02, .03, .05, .004, .075); }
      [-1, 1].forEach(function (q) { kt('a3', q * .5, 32.5, .02, .42, .16, .13); kt('cam', q * .5, 32.417, .09, .34, .004, .04); pn.push(q * .5 - .06, 32.45, .18, 2.1, q * .5 + .06, 32.45, .18, 2.6); });
    }
    if (OL.miting) {
      kt('kmetal', 0, 16.35, .02, 1.5, .75, .13); kt('bordo', 0, 15.97, .02, 1.5, .01, .13); kt('kmetal', 0, 16.66, .15, 1.44, .05, .92);
      [-1, 1].forEach(function (q) { for (i = 0; i < 9; i++) kt('metal', q * .8, 16.55, .02 + i * .13, .05, .05, .012); [-.022, .022].forEach(function (a) { [-.022, .022].forEach(function (b) { kt('metal', q * .8 + a, 16.55 + b, .02, .006, .006, 1.2); }); }); for (i = 0; i < 5; i++) kt('insan', q * .8, 16.45, .72 + i * .07, .12, .09, .062); bay(q * .62, 16.1, .62, .55); });
      kt('metal', 0, 16.55, 1.2, 1.65, .05, .03); for (i = 0; i < 9; i++) kt('lamba', -.7 + i * .175, 16.5, 1.17, .034, .034, .03); kt('beyaz', 0, 16.1, .15, .07, .05, .085); ki(0, 16.16, .17, 1.5); [-.45, -.35, .35, .45].forEach(function (q) { ki(q, 16.3, .17, 1.4); });
      for (n = 0; n < 2000 * az;) { x = zu(-1, 1); y = 15.8 - Math.pow(u(), 1.15) * 6.6; if (Math.abs(x) < .09 && ((y > 10.2 && y < 12.4) || (y > 13.2 && y < 15.9))) continue; if (y > 12.3 && y < 13.2 && u() < .2) continue; ki(x, y, .02); n++; if (u() < .16) pn.push(x, y, .11, u()); }
      for (i = 0; i < 70; i++) bay(zu(-.85, .85), 9.5 + u() * 6, zu(.2, .3), .27);
      var r = /^#[0-9a-f]{6}$/i.test(OL.miting.renk || '') ? OL.miting.renk : '#9c1420'; if (ledler.perde) ledler.perde.dispose(); ledler.perde = yaziDoku('', String(OL.miting.kisa || 'Miting').slice(0, 14), r, 768, 452); ledM.perde.material.uniforms.tB.value = ledler.perde;
    }
    ledM.perde.visible = !!OL.miting;
    if (OL.kuyruk) {
      for (n = 0; n < 2; n++) { for (i = 0; i < 150; i++) { y = -Math.PI / 2 - .2 - i * .036; ki(1.0 * Math.cos(y) + zu(-.03, .03), 19.2 + 1.0 * Math.sin(y) + zu(-.03, .03), .06, 1.15); } for (i = 0; i < 230; i++) { y = -Math.PI / 2 + .3 + i * .0262; ki(1.63 * Math.cos(y) + zu(-.03, .03), 19.2 + 1.63 * Math.sin(y) + zu(-.03, .03), .06, 1.15); } }
      if (U.uKar.value < .5) for (i = 0; i < 170; i++) { ki(.3 + .24 * Math.sin(i * .075) + zu(-.03, .03), 16.3 - i * .017, .02, 1.15); ki(.3 + .24 * Math.sin(i * .075) + zu(-.05, .05), 16.3 - i * .017, .02, 1.15); }
      for (i = 0; i < 12; i++) ki(zu(-.4, .4), 18.45 + zu(-.12, .05), .09); for (i = 0; i < 20; i++) { y = -Math.PI / 2 + .25 + i * .3; kt('pirinc', 1.52 * Math.cos(y), 19.2 + 1.52 * Math.sin(y), .055, .012, .012, .1); }
    }
    if (olM) { S.remove(olM); olM.geometry.dispose(); olM = null; } if (olP) { S.remove(olP); olP.geometry.dispose(); olP = null; }
    if (k.length) olM = ekle(S, kutuGeo(new Float32Array(k)), olMat);
    if (pn.length) olP = parca('olay', pn, 0, 'void main(){float k=position.w;gl_Position=uVP*vec4(position.xyz,1.);float f=fract(k)*60.;if(k<1.){float a=step(.45,sin(uT*(1.+fract(f)*2.5)+f));vR=vec4(.8,.9,1.,a*3.*uGece);gl_PointSize=clamp(uPx*.032/gl_Position.w,1.4,5.);}else if(k<2.){vR=vec4(1.,.45,.12,(4.+1.5*sin(uT*17.+f))*max(uGece,.4));gl_PointSize=clamp(uPx*.07/gl_Position.w,2.,10.);}else{float a=step(0.,sin(uT*7.+step(2.5,k)*3.14));vR=vec4(.12,.32,1.,(.6+7.*a)*max(uGece,.35));gl_PointSize=clamp(uPx*.3/gl_Position.w,3.,26.);}}');
    bayG.setAttribute('iP', new T.InstancedBufferAttribute(new Float32Array(by), 4)); bayG.instanceCount = by.length / 4; uygula();
  }
  function ledYaz(ust, bas, mavi) { var a = ust + '|' + bas; if (a === ledYaz.son) return; ledYaz.son = a; if (ledler.olay) { ledler.olay.dispose(); ledler.olay = null; } if (bas) ledler.olay = yaziDoku(ust, bas, mavi ? '#14306e' : '#9c1420', 1024, 390); ledM.led.material.uniforms.tB.value = ledler.olay || ledler.led; }
  var arV = new Float32Array(arabalar.length * 4), RK = 2.08, HK = 2.55;   // döner kavşak
  function hareketler(t) {
    var kar = U.uKar.value > .5;
    arabalar.forEach(function (a, n) {
      var x, y, h, k = 1, y0 = 8.2, y1 = 31.5, Y = a.yol;
      if (Y.t) { var L = 28, q = (a.s * L + t * a.v) % L; x = (q - 14) * Y.d; y = Y.y; h = Y.d > 0 ? 0 : Math.PI; if (Math.abs(x) < 1.25 && Math.abs(y - 16.35) < .5 && kar) k = 0; k *= Math.min(1, (14 - Math.abs(x)) * 2); }
      else {   // bulvar: düz, kavşakta halka boyunca, sonra düz
        var gi = 19.2 - HK, ci = 19.2 + HK, th0 = Math.acos(Math.min(1, Y.x / RK * .55)), L1 = gi - y0, L2 = 2 * th0 * RK * .98 + .7, L3 = y1 - ci, LT = L1 + L2 + L3, p = (a.s * LT + t * a.v) % LT, yy, xx, hh;
        if (p < L1) { xx = Y.x; yy = y0 + p; hh = Math.PI / 2; } else if (p < L1 + L2) { var f = (p - L1) / L2, th = -th0 + f * 2 * th0, g = Math.min(1, Math.min(f, 1 - f) * 7); g = g * g * (3 - 2 * g); var cx = RK * Math.cos(th), cy = 19.2 + RK * Math.sin(th) * 1.0, sy = gi + f * 2 * HK; xx = Y.x + (cx - Y.x) * g; yy = sy + (cy - sy) * g; hh = Math.PI / 2 + th * g - (1 - g) * (f < .5 ? 1 : -1) * .9 * (g > .02 ? 1 : 0) * Math.sin(g * Math.PI); } else { xx = Y.x; yy = ci + p - L1 - L2; hh = Math.PI / 2; }
        k = Math.min(1, Math.min(p, LT - p) * 2); x = xx * Y.y; y = Y.y > 0 ? yy : 38.4 - yy; if (Y.y < 0) { y = 38.4 - yy; if (y < y0) k = 0; } h = Y.y > 0 ? hh : hh + Math.PI; if (kar && y < 17.4) k = 0;
      }
      if (k && kapaliYol(x, y)) k = 0;
      var c = Math.cos(h), e = Math.sin(h), i = a.i, m = a.r, j; function b(dx, dy, z, l, w, hh, mm) { koy(i++, x + dx * c - dy * e, y + dx * e + dy * c, z * k + .006, l * k, w * k, hh * k, h, mm); }
      b(0, 0, .016, .25, .104, .032, m); b(-.008, 0, .048, .15, .092, .014, MI.camg); b(-.012, 0, .062, .125, .086, .016, MI.camg); b(-.014, 0, .078, .112, .082, .005, m);
      for (j = -1; j < 2; j += 2) { b(.128, j * .036, .031, .006, .024, .011, MI.far); b(-.128, j * .037, .032, .006, .026, .01, MI.stop); }
      b(.078, 0, 0, .046, .108, .03, MI.kmetal); b(-.078, 0, 0, .046, .108, .03, MI.kmetal); b(0, 0, .012, .2, .098, .006, MI.kmetal);
      arV[n * 4] = x + c * .13; arV[n * 4 + 1] = y + e * .13; arV[n * 4 + 2] = h; arV[n * 4 + 3] = k;
    });
    kisiler.forEach(function (p) {
      var x, y, h, z = p.z || .012, k = 1; if (p.halka) { var a = p.a + t * p.v * p.d / p.halka; x = p.halka * Math.cos(a); y = 19.2 + p.halka * Math.sin(a); h = a + Math.PI / 2; } else if (p.yatay) { x = ((p.x + 3.5 + t * p.v * p.d) % 7 + 7) % 7 - 3.5; y = p.y; h = 0; if (Math.hypot(x, y - 33.95) < 1.25) k = 0; } else { x = p.x; y = 9.6 + ((p.y - 9.6 + t * p.v * p.d) % 22 + 22) % 22; h = Math.PI / 2; if (Math.abs(y - 19.2) < 2.75) k = 0; }
      var c = Math.cos(h), e = Math.sin(h), w = Math.sin(t * 9 * p.v * 14 + p.f) * .011, i = p.i;
      koy(i, x - w * c - e * .006, y - w * e + c * .006, z, .011 * k, .011 * k, .038 * k, h, MI.insan); koy(i + 1, x + w * c + e * .006, y + w * e - c * .006, z, .011 * k, .011 * k, .038 * k, h, MI.insan); koy(i + 2, x, y, z + .036 * k, .019 * k, .033 * k, .04 * k, h, p.m); koy(i + 3, x, y, z + .078 * k, .017 * k, .016 * k, .019 * k, h, MI.ten);
    });
    dinG._b.needsUpdate = true; if (farG) farG.attributes.iP.needsUpdate = true;
  }
  // far ışığı yere düşer
  var farG = new T.InstancedBufferGeometry(); farG.setAttribute('position', new T.Float32BufferAttribute([0, -.5, 0, 1, -.5, 0, 1, .5, 0, 0, .5, 0], 3)); farG.setIndex([0, 1, 2, 0, 2, 3]); farG.setAttribute('iP', new T.InstancedBufferAttribute(arV, 4).setUsage(T.DynamicDrawUsage)); farG.instanceCount = arabalar.length;
  var TOPLA = { transparent: true, depthWrite: false, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneFactor, blendSrcAlpha: T.ZeroFactor, blendDstAlpha: T.OneFactor };
  ekle(S, farG, mlz(ORTAK + 'in vec3 position;in vec4 iP;out vec2 vU;out float vK;void main(){vU=position.xy;vK=iP.w;float c=cos(iP.z),n=sin(iP.z);vec2 l=position.xy*vec2(.95,.5);vec2 p=iP.xy+vec2(l.x*c-l.y*n,l.x*n+l.y*c);gl_Position=uVP*vec4(p,.014,1.);}', ORTAK + 'in vec2 vU;in float vK;out vec4 cik;void main(){float y=vU.y/(.16+vU.x*.75);float a=exp(-y*y*5.)*exp(-vU.x*2.6)*smoothstep(0.,.08,vU.x)*smoothstep(1.,.5,vU.x);cik=vec4(vec3(1.,.86,.62)*a*vK*.5*uGece*uIsima,0.);}', TOPLA), 5);

  // 5) bayraklar (kumaş dalgası), ekranlar, cam sandık
  var bayG = new T.InstancedBufferGeometry(), bayV = [], ledM = {};
  (function () {
    var g = bayG, p = [], ix = [], n = 20, m = 6, i, j; for (j = 0; j <= m; j++) for (i = 0; i <= n; i++) p.push(i / n, j / m, 0); for (j = 0; j < m; j++) for (i = 0; i < n; i++) { var a = j * (n + 1) + i; ix.push(a, a + 1, a + n + 2, a, a + n + 2, a + n + 1); }
    g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); g.setIndex(ix); var b = bayV; V.bay.forEach(function (q) { b.push(q[0], q[1], q[3] > 4 ? 6.25 + q[2] : q[2], q[3]); }); g.setAttribute('iP', new T.InstancedBufferAttribute(new Float32Array(b), 4)); g.instanceCount = b.length / 4;
    ekle(S, g, mlz(ORTAK + 'in vec3 position;in vec4 iP;out vec2 vU;out vec3 vP,vN;void main(){vU=position.xy;float k=iP.w,f=iP.x*1.7,w=.54*k,h=.36*k,u=position.x,t=uT*(k>4.?1.5:2.6);float d=.075*k*u*sin(u*7.5-t*1.6+f)+.03*k*u*sin(u*13.-t*2.7+position.y*2.);float dd=.075*k*(sin(u*7.5-t*1.6+f)+u*7.5*cos(u*7.5-t*1.6+f));vP=vec3(iP.x+.02+w*u*(.97),iP.y+d-.03*k*u,iP.z-.03-h*(1.-position.y)-.05*k*u*u+.01*k*sin(u*6.-t)*u);vN=normalize(vec3(dd,-w,.12*w));gl_Position=uVP*vec4(vP,1.);}',
      ORTAK + 'uniform sampler2D tB;in vec2 vU;in vec3 vP,vN;out vec4 cik;void main(){vec3 n=normalize(vN);if(dot(n,uKam-vP)<0.)n=-n;vec3 b=pow(texture(tB,vU).rgb,vec3(2.2));vec3 al=b.g>.4?vec3(.82):vec3(.68,.012,.022);vec2 k=isikH(vP.xy,vP.y>50.?2.1:0.,3.);float g=.5+.5*n.x;vec3 e=uAmb*(.55+.5*g)+uSicak*(k.x*k.x*4.*.8+.2*uGece)+uGR*.3183*(.25+.75*max(dot(n,uGunes),0.)+.35*max(dot(-n,uGunes),0.));cik=vec4(al*e*(.72+.55*g),0.);}', { uniforms: { tB: { value: bayrakT } }, side: T.DoubleSide }));
    var EV = ORTAK + 'in vec3 position;in vec2 uv;out vec2 vU;void main(){vU=uv;gl_Position=uVP*vec4(position,1.);}', EF = ORTAK + 'uniform sampler2D tB;uniform float uK;in vec2 vU;out vec4 cik;void main(){vec3 b=pow(texture(tB,vU).rgb,vec3(2.2));vec2 q=fract(vU*vec2(220.,84.))-.5;float px=1.;float w=fwidth(vU.x*220.);if(w<.5)px=mix(1.,smoothstep(.5,.32,max(abs(q.x),abs(q.y)))*1.25,1.-w*2.);float ta=.93+.07*sin(vU.y*9.-uT*2.2);cik=vec4(b*px*ta*mix(.9,1.55,uGece)*mix(.45,1.,uIsima)*uK,0.);}';
    [['led', 3.2, 25.765, .59, 2.42, .92], ['ledg', -1.4, 10.862, .57, .8, .42], ['mgz', 1.8, 11.13, .832, 1.22, .24]].forEach(function (q) { var g = new T.PlaneGeometry(q[4], q[5]); g.rotateX(Math.PI / 2); g.translate(q[1], q[2], q[3] + q[5] / 2); ledM[q[0]] = ekle(S, g, mlz(EV, EF, { uniforms: { tB: { value: ledler[q[0]] }, uK: { value: 1 } } })); });
    var pg = new T.PlaneGeometry(1.36, .8); pg.rotateX(Math.PI / 2); pg.translate(0, 16.62, .6); ledM.perde = ekle(S, pg, mlz(EV, EF, { uniforms: { tB: { value: ledler.led }, uK: { value: .5 } } })); ledM.perde.visible = false;
  })();
  var camG = new T.BoxGeometry(1.12, 1.12, 1.05); camG.translate(0, 19.2, .7);
  ekle(S, camG, mlz(ORTAK + 'in vec3 position,normal;out vec3 vP,vN;void main(){vP=position;vN=normal;gl_Position=uVP*vec4(position,1.);}', ORTAK + 'in vec3 vP,vN;out vec4 cik;void main(){vec3 n=normalize(vN),V=normalize(uKam-vP),r=reflect(-V,n);float f=.05+.95*pow(1.-max(dot(n,V),0.),5.);vec3 c=gokR(r.z)*smoothstep(-.1,.2,r.z)+uSicak*.12*uGece*smoothstep(.3,-.1,abs(r.z));float s=pow(max(dot(r,uGunes),0.),180.)*2.;float cz=smoothstep(.02,.0,abs(fract((vP.x+vP.z*.35)*.9+.12)-.5)-.04)*.05*(n.y<-.5?1.:0.);cik=vec4(c*f*1.4+uGR*s+cz*uAmb+vec3(.004,.008,.009),f*.4);}', { transparent: true, depthWrite: false, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneMinusSrcAlphaFactor, blendSrcAlpha: T.ZeroFactor, blendDstAlpha: T.OneFactor }), 8);

  /* ------------------------------------------------ parçacıklar */
  var pcU = { uPx: { value: 400 }, uTur: { value: 0 } }, PC = {};
  function parca(ad, veri, n, vs, fs, ek) { var g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(veri, 4)); var p = new T.Points(g, mlz(ORTAK + 'in vec4 position;uniform float uPx;out vec4 vR;' + vs, ORTAK + 'in vec4 vR;out vec4 cik;' + (fs || 'void main(){vec2 q=gl_PointCoord-.5;float a=smoothstep(.5,.0,length(q));cik=vec4(vR.rgb*a*a*vR.a,0.);}'), Object.assign({ uniforms: Object.assign({}, pcU, ek || {}) }, TOPLA))); p.frustumCulled = false; p.renderOrder = 10; S.add(p); PC[ad] = p; return p; }
  (function () {
    var s = 3, i, d = []; function u() { s = (s * 16807) % 2147483647; return s / 2147483647; }
    for (i = 0; i < 2600; i++) d.push(u(), u(), u(), u());   // kar
    parca('kar', d, 0, 'void main(){float u=position.x,y=8.+pow(position.y,1.7)*46.;float w=.6+y*.34;vec3 p=vec3((u*2.-1.)*w,y,mod(position.z*9.-uT*(.32+.3*position.w),9.));p.x+=sin(uT*.6+position.w*40.)*.12;p.y+=cos(uT*.4+position.w*20.)*.1;gl_Position=uVP*vec4(p,1.);float uz=gl_Position.w;gl_PointSize=clamp(uPx*(.018+.022*position.w)/uz,1.2,9.);vec2 l=isikH(p.xy,0.,3.);vR=vec4(uAmb*.75+uSicak*l.x*l.x*4.*smoothstep(3.,0.,p.z)*1.3,.85);}');
    d = []; for (i = 0; i < 1100; i++) d.push(i % 26, u(), u(), u());   // havuz fıskiyeleri
    parca('su', d, 0, 'void main(){float a=position.x/26.*6.2832,f=fract(position.y+uT*(.62+.1*position.z)),t=f*.66;float r=1.31-t*.32+(position.w-.5)*.03;vec3 p=vec3(r*cos(a+(position.z-.5)*.05),19.2+r*sin(a+(position.z-.5)*.05),.1+1.5*t-2.35*t*t);gl_Position=uVP*vec4(p,1.);gl_PointSize=clamp(uPx*.03/gl_Position.w,1.3,7.);vR=vec4(uAmb*.6+uSicak*.32*uGece+uGR*.1,.75*(1.-f*.4));}');
    d = []; for (i = 0; i < 420; i++) d.push(u(), u(), u(), u());   // havada süzülen ışıltı
    parca('toz', d, 0, 'void main(){float y=9.+position.y*36.;vec3 p=vec3((position.x*2.-1.)*(1.+y*.2),y,.12+position.z*2.1);p+=.25*vec3(sin(uT*.23+position.w*30.),cos(uT*.19+position.w*50.),.4*sin(uT*.31+position.w*70.));gl_Position=uVP*vec4(p,1.);gl_PointSize=clamp(uPx*.022/gl_Position.w,1.2,6.);vec2 l=isikH(p.xy,0.,2.5);float g=.5+.5*sin(uT*(.8+position.w)+position.z*30.);vR=vec4((uSicak*l.x*l.x*4.+uGR*.08)*g,1.1);}');
    d = []; for (i = 0; i < 46; i++) d.push(u(), u(), u(), u());   // kuş sürüsü
    parca('kus', d, 0, 'void main(){float t=uT*.055+position.x*.09;vec3 m=vec3(sin(t*6.283)*9.,36.+cos(t*6.283)*7.,4.1+.5*sin(uT*.2));vec3 p=m+vec3((position.y-.5)*3.2,(position.z-.5)*2.6,(position.w-.5)*.9);gl_Position=uVP*vec4(p,1.);gl_PointSize=clamp(uPx*.13/gl_Position.w,3.,11.);vR=vec4(position.w,position.z,0.,1.);}', 'void main(){vec2 q=gl_PointCoord*2.-1.;float k=sin(uT*9.+vR.x*50.)*.55;float y=abs(q.x)*k-.1-q.x*q.x*k*.4;float a=smoothstep(.17*(1.1-abs(q.x)),.0,abs(q.y-y))*step(abs(q.x),.95);if(a<.3)discard;cik=vec4(mix(vec3(.03),uAmb*.32,.7),0.);}').material.blending = T.NoBlending;
    PC.kus.material.colorWrite = true; PC.kus.material.transparent = false;
    var su = coz(V.sus, Float32Array); d = []; for (i = 0; i < su.length; i += 5) d.push(su[i + 1], su[i + 2], su[i + 3], su[i] * 10 + (i / 5) % 7);   // yılbaşı ışıkları
    parca('sus', d, 0, 'void main(){float c=floor(position.w/10.),f=mod(position.w,10.);gl_Position=uVP*vec4(position.xyz,1.);bool agac=abs(position.x)<.75&&position.y<15.7&&position.y>14.1;float g=.62+.38*sin(uT*(1.3+f*.21)+f*2.1+position.z*4.);gl_PointSize=clamp(uPx*(agac?.055:.036)/gl_Position.w,2.,16.);if(agac&&uAgacYok>.5)gl_Position=vec4(2.,2.,2.,0.);vec3 r=c<.5?vec3(1.,.13,.08):c<1.5?vec3(1.,.55,.13):c<2.5?vec3(1.,.8,.5):vec3(1.,.27,.1);vR=vec4(r*g*uIsima,agac?4.2:2.2);}');
    var N = 170, B = 8; d = []; for (i = 0; i < N * B; i++) d.push(i / N | 0, u(), u(), u());   // havai fişek
    parca('fisek', d, 0, 'uniform vec4 uF[8];uniform vec3 uFR[8];void main(){int b=int(position.x+.5);vec4 f=uF[b];float t=uT-f.w;gl_Position=vec4(2.,2.,2.,1.);vR=vec4(0.);if(t>0.&&t<2.6){vec3 p;float a;if(t<.75){float k=1.-t/.75-position.y*.05;p=vec3(f.x,f.y,f.z-9.*k*k*step(0.,k)-position.y*.5);a=position.y*.25;}else{float s=t-.75;float th=position.y*6.2832,ph=acos(2.*position.z-1.);vec3 d=vec3(sin(ph)*cos(th),sin(ph)*sin(th),cos(ph));float R=5.2*(1.-exp(-s*2.3))*(.82+.18*position.w);float iz=floor(position.w*3.)*.045;R*=1.-iz;p=f.xyz+d*R-vec3(0.,0.,1.15*s*s);a=pow(max(1.-s/1.85,0.),1.5)*(1.-iz*5.)*(.7+.3*sin(uT*30.+position.w*90.));}gl_Position=uVP*vec4(p,1.);gl_PointSize=clamp(uPx*.42/gl_Position.w,1.6,9.);vR=vec4(mix(uFR[b],vec3(1.,.9,.7),step(.8,position.w)),a*7.);}}', null, { uF: { value: [0, 1, 2, 3, 4, 5, 6, 7].map(function () { return v4(0, 0, 0, -99); }) }, uFR: { value: [0, 1, 2, 3, 4, 5, 6, 7].map(function () { return v3(1, .5, .2); }) } });
  })();
  var fsk = 0, FR = ['#ff5a3c', '#ffb84a', '#fff0d0', '#6aa8ff', '#ff6fb0', '#6fe0b0'];
  function fisek(ux, uy) { var u = PC.fisek.material.uniforms, i = fsk++ % 8, y = 92 + Math.random() * 25; var n = isinYon(ux, uy), k = (y - U.uKam.value.y) / n.y; u.uF.value[i].set(U.uKam.value.x + n.x * k, y, U.uKam.value.z + n.z * k, U.uT.value); u.uFR.value[i].copy(renk(FR[Math.random() * 6 | 0])); }

  /* ------------------------------------------------ çizim hedefleri ve son işlem */
  var tamG = new T.BufferGeometry(); tamG.setAttribute('position', new T.Float32BufferAttribute([-1, -1, 0, 3, -1, 0, -1, 3, 0], 3)); var tamS = new T.Scene(), tamM = new T.Mesh(tamG); tamM.frustumCulled = false; tamS.add(tamM); var bosK = new T.Camera();
  var TV = 'precision highp float;in vec3 position;out vec2 vU;void main(){vU=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}';
  function tam(m, h) { tamM.material = m; R.setRenderTarget(h || null); R.render(tamS, bosK); }
  function hedef(w, h, f) { return new T.WebGLRenderTarget(w, h, Object.assign({ type: YARIM ? T.HalfFloatType : T.UnsignedByteType, minFilter: T.LinearFilter, magFilter: T.LinearFilter, depthBuffer: false, generateMipmaps: false }, f || {})); }
  var golH = new T.WebGLRenderTarget(2048, 2048, { minFilter: T.NearestFilter, magFilter: T.NearestFilter, depthBuffer: true }); golH.depthTexture = new T.DepthTexture(2048, 2048, T.UnsignedIntType); golH.depthTexture.minFilter = golH.depthTexture.magFilter = T.NearestFilter; U.tG.value = golH.depthTexture;
  // ışın izleme için yapı kutuları
  var YAPI = [[-2.85, 37.2, 0, 2.85, 40.6, 3.2], [-7.1, 37.9, 0, -2.6, 40, 1.8], [2.6, 37.9, 0, 7.1, 40, 1.8], [-8, 36.7, 0, -6.6, 39.9, 1.6], [6.6, 36.7, 0, 8, 39.9, 1.6], [-.5, 33.7, 0, .5, 34.2, 2.3], [-5.6, 25.9, 0, -1.5, 28.1, 1.1], [-5.05, 26.2, 1.1, -2.05, 27.8, 1.8], [1.5, 25.75, 0, 4.9, 27.95, 1.7], [4.85, 26.1, 0, 5.75, 27.5, .65], [-3.82, 18.6, 0, -1.85, 20.1, 2], [-2.31, 18.45, 0, -1.69, 19.65, 2.25], [1.8, 18.3, 0, 3.76, 20.2, 1.2], [-.56, 18.64, .1, .56, 19.76, 1.3], [-3.23, 14.63, 0, -2.45, 15.41, 1.85], [-2.3, 14.75, 0, -1.58, 15.45, 1.5], [-3.1, 13.6, 0, -1.24, 14.55, .9], [1.1, 14.65, 0, 3.4, 15.6, 1.3], [-2.42, 10.92, 0, -.92, 11.98, 1.15], [1.0, 11.1, 0, 2.52, 12.1, .85]];
  V.blk.filter(function (b) { return Math.abs(b[0]) < 5 && b[1] < 17; }).slice(0, 6).forEach(function (b) { YAPI.push([b[0] - b[2] / 2, b[1] - b[3] / 2, 0, b[0] + b[2] / 2, b[1] + b[3] / 2, b[4]]); }); var NY = YAPI.length;
  var olMat = mlz(KV, YUZEY, { uniforms: uAna, defines: { DINAMIK: 1 } });
  var SON = { tR: { value: null }, tD: { value: null }, uTers: { value: new T.Matrix4() }, uB: { value: v2(1, 1) }, uK0: { value: YAPI.map(function (b) { return v3(b[0], b[1], b[2]); }) }, uK1: { value: YAPI.map(function (b) { return v3(b[3], b[4], b[5]); }) }, uIsin: { value: 1 }, uAdim: { value: 10 }, uGH: { value: 0 } };
  var birlesim = mlz(TV, ORTAK + ['in vec2 vU;out vec4 cik;uniform sampler2D tR,tD;uniform mat4 uTers;uniform vec2 uB;uniform vec3 uK0[' + NY + '],uK1[' + NY + '];uniform float uIsin,uAdim,uGH;',
    'vec3 yer(vec2 u,float d){vec4 p=uTers*vec4(vec3(u,d)*2.-1.,1.);return p.xyz/p.w;}',
    'float bulut(vec2 p){return texture(tN,vec3(p,3.)).b*.6+texture(tN,vec3(p*2.7+.3,3.)).b*.28+texture(tN,vec3(p*6.1,1.)).b*.12;}',
    'vec3 gok(vec3 d){vec3 c=gokR(d.z);if(d.z>.0){vec2 q=d.xy/(d.z+.16);float b=smoothstep(.5,.78,bulut(q*.034+vec2(uT*.0004,0.)))*smoothstep(.0,.12,d.z);float g=pow(max(dot(d,uGunes),0.),5.);c=mix(c,mix(c*1.12+uGok[0]*uGokK*.3,uGok[0]*uGokK*1.25+uGR*.12*g,.55),b*.75);}',
    ' c+=uGR*(.05*pow(max(dot(d,uGunes),0.),40.)+.012*pow(max(dot(d,uGunes),0.),6.));',
    ' if(uYildiz>0.){vec2 s=vec2(atan(d.x,d.y)*90.,d.z*95.),i=floor(s);float r=h2(i+7.);vec2 o=vec2(h2(i+1.3),h2(i+4.7))*.7+.15;c+=uYildiz*step(.9,r)*smoothstep(.09,0.,length(fract(s)-o))*(.5+.5*sin(uT*1.5+r*400.))*smoothstep(.03,.2,d.z);}',
    ' float x=d.x/max(d.y,.05);for(int j=1;j>=0;j--){float yy=j==1?560.:470.,hh=j==1?21.:9.,X=x*yy,J=float(j),h=hh*(.55+.28*sin(X*.013+J*2.1)+.14*sin(X*.041+J)+.05*sin(X*.13));float e=(h-uKam.z)/yy,t=d.z/max(d.y,.05),w=fwidth(t)+1e-5;vec3 dag=mix(uSisR,gokR(.02)*.55+uAmb*.03,j==1?.42:.6);c=mix(c,dag,smoothstep(e+w,e-w,t));}return c;}',
    // kutuya ışın
    'float isinKutu(vec3 o,vec3 d,out vec3 nn){vec3 id=1./(d+vec3(1e-6));float en=1e9;nn=vec3(0.);for(int i=0;i<' + NY + ';i++){vec3 a=(uK0[i]-o)*id,b=(uK1[i]-o)*id,mi=min(a,b),ma=max(a,b);float t0=max(mi.x,max(mi.y,mi.z)),t1=min(ma.x,min(ma.y,ma.z));if(t0>.001&&t0<t1&&t0<en){en=t0;nn=mi.x==t0?vec3(1.,0.,0.):(mi.y==t0?vec3(0.,1.,0.):vec3(0.,0.,1.));}}return en;}',
    'vec3 oku(vec3 p,float l,out float g){vec4 q=uVP*vec4(p,1.);vec2 u=q.xy/q.w*.5+.5;vec2 k=smoothstep(vec2(0.),vec2(.05),u)*smoothstep(vec2(0.),vec2(.05),1.-u);g=q.w>0.?k.x*k.y:0.;vec2 e=vec2(1.,2.2)*l/uB;return min((texture(tR,u).rgb*.36+texture(tR,u+e*vec2(.6,1.)).rgb*.16+texture(tR,u-e*vec2(.6,1.)).rgb*.16+texture(tR,u+e*vec2(-1.,.5)).rgb*.16+texture(tR,u+e*vec2(1.,-.5)).rgb*.16),vec3(9.));}',
    'void main(){float d=texture(tD,vU).r;vec4 s=texture(tR,vU);vec3 c=s.rgb,u1=yer(vU,1.),p=yer(vU,d),D=normalize(u1-uKam);bool bos=d>=.99999;float uz=bos?600.:length(p-uKam);if(bos)c=gok(D)+s.rgb;float gn=fract(52.9829189*fract(dot(gl_FragCoord.xy,vec2(.06711056,.00583715))));',
    ' if(!bos&&s.a>.04&&uYan>.5&&p.z<2.3){bool su=s.a>.97;vec2 q=p.xy;vec3 n1=texture(tN,vec3(q*(su?.9:.55)+(su?vec2(uT*.025,uT*.018):vec2(0.)),su?3.:1.)).xyz*2.-1.;vec3 n2=texture(tN,vec3(q*(su?2.3:.21)-(su?uT*.03:0.),3.)).xyz*2.-1.;vec3 n=normalize(vec3((n1.xy+n2.xy)*(su?.05:.026)*uNm*mix(1.,.25,smoothstep(12.,30.,uz)),1.));vec3 r=reflect(D,n);r.z=abs(r.z);float f=.03+.97*pow(1.-max(dot(-D,n),0.),5.);f=mix(f,1.,su?.2:.27);',
    '  vec3 y=gok(r)*.8;float bul=(1.-s.a)*3.+1.;vec3 nn;float g;',
    '  if(uIsin>.5){float t=isinKutu(p+vec3(0.,0.,.004),r,nn);if(t<1e8){vec3 h=p+r*t;vec3 k=oku(h,bul*(1.+t*.5),g);y=mix(uAmb*.05+uSicak*.03,k,g);}',
    // kısa menzil: ağaç, araç, lamba için derinlikte ilerle
    '  float a=.04,a0=0.;for(int i=0;i<18;i++){vec3 h=p+r*a;vec4 q4=uVP*vec4(h,1.);vec2 u=q4.xy/q4.w*.5+.5;if(any(lessThan(u,vec2(0.)))||any(greaterThan(u,vec2(1.)))||a>t)break;vec3 w=yer(u,texture(tD,u).r);float dz=length(h-uKam)-length(w-uKam);if(dz>0.&&dz<.1+a*.3&&w.z>.02){float b0=a0,b1=a;for(int j=0;j<4;j++){float m=.5*(b0+b1);vec3 hh=p+r*m;vec4 q5=uVP*vec4(hh,1.);vec3 ww=yer(q5.xy/q5.w*.5+.5,texture(tD,q5.xy/q5.w*.5+.5).r);if(length(hh-uKam)>length(ww-uKam))b1=m;else b0=m;}float gg;y=mix(y,oku(p+r*b1,bul*(.8+b1),gg),.92);break;}a0=a;a*=1.22;}}',
    '  float mm=su?1.:s.a;c=c*(1.-f*mm*.6)+y*f*mm*(su?1.:1.55);',
    '  if(su)c+=uSicak*.02*uGece;}',
    // hacimsel sis
    ' float hz=1.-exp(-max(uz-14.,0.)*uSisY*.13);if(!bos)c=mix(c,uSisR,clamp(hz,0.,.9)*mix(.55,1.,uSis));',
    ' if(uSis>.5){float zu=3.4,t0=D.z<0.?max(0.,(zu-uKam.z)/D.z):0.,t1=min(uz,D.z<-.001?(0.-uKam.z)/D.z:90.);if(uKam.z<zu)t0=0.;if(D.z>=0.&&uKam.z>=zu)t1=t0;t1=min(t1,t0+60.);if(t1>t0){float n=uAdim,dt=(t1-t0)/n,gec=1.;vec3 to=vec3(0.);for(float i=0.;i<n;i++){vec3 h=uKam+D*(t0+(i+gn)*dt);float z=max(h.z-(h.y>52.?1.9:0.),0.);float gu=texture(tN,vec3(h.xy*.018+vec2(uT*.0022,uT*.001)+z*.02,3.)).b;float y=uSisY*exp(-z*1.25)*smoothstep(.28,.72,gu)*2.3;vec2 l=isikH(h.xy,h.y>52.?2.:0.,3.4+z);vec3 is=uSisR*.62*l.y+uSicak*l.x*l.x*4.*1.5*exp(-z*.75)*uGece;float a=1.-exp(-y*dt);to+=gec*a*is;gec*=1.-a;}c=c*gec+to;}}',
    ' cik=vec4(c,1.);}'].join('\n'), { uniforms: SON, depthTest: false, depthWrite: false });
  var pU = { tR: { value: null }, uE: { value: v2(1, 1) }, uEs: { value: 0 } };
  var asagi = mlz(TV, 'precision highp float;precision highp sampler2D;in vec2 vU;out vec4 cik;uniform sampler2D tR;uniform vec2 uE;uniform float uEs;void main(){vec3 a=texture(tR,vU).rgb*.5;a+=.125*(texture(tR,vU+uE*vec2(1.,1.)).rgb+texture(tR,vU+uE*vec2(-1.,1.)).rgb+texture(tR,vU+uE*vec2(1.,-1.)).rgb+texture(tR,vU-uE).rgb);a=min(a,vec3(12.));if(uEs>0.){float l=max(a.r,max(a.g,a.b));a*=max(l-uEs,0.)/max(l,1e-4);}cik=vec4(a,1.);}', { uniforms: pU, depthTest: false, depthWrite: false });
  var yukari = mlz(TV, 'precision highp float;precision highp sampler2D;in vec2 vU;out vec4 cik;uniform sampler2D tR;uniform vec2 uE;void main(){vec3 a=texture(tR,vU).rgb*.25;vec4 e=vec4(uE,-uE);a+=.125*(texture(tR,vU+vec2(e.x,0.)).rgb+texture(tR,vU+vec2(e.z,0.)).rgb+texture(tR,vU+vec2(0.,e.y)).rgb+texture(tR,vU+vec2(0.,e.w)).rgb)+.0625*(texture(tR,vU+e.xy).rgb+texture(tR,vU+e.zy).rgb+texture(tR,vU+e.xw).rgb+texture(tR,vU+e.zw).rgb);cik=vec4(a,1.);}', { uniforms: pU, depthTest: false, depthWrite: false, transparent: true, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneFactor });
  var sonU = { tR: { value: null }, tP: { value: null }, uPar: { value: .6 }, uPoz: { value: 1 }, uB: SON.uB, uTon: { value: v3(1, 1, 1) } };
  var bitir = mlz(TV, 'precision highp float;precision highp sampler2D;in vec2 vU;out vec4 cik;uniform sampler2D tR,tP;uniform float uPar,uPoz,uT;uniform vec2 uB;uniform vec3 uTon;vec3 ton(vec3 x){x*=.62;return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}void main(){vec3 c=texture(tR,vU).rgb;c+=texture(tP,vU).rgb*uPar;c*=uPoz*uTon;c=ton(c);float l=dot(c,vec3(.2126,.7152,.0722));c=mix(vec3(l),c,1.1);c=pow(max(c,0.),vec3(1./2.2));float n=fract(52.9829189*fract(dot(gl_FragCoord.xy+fract(uT)*61.,vec2(.06711056,.00583715))));c+=(n-.5)*.012;cik=vec4(c,1.);}', { uniforms: sonU, depthTest: false, depthWrite: false });

  /* ------------------------------------------------ zamanlar */
  var ZM = {
    aksam: { gok: ['#f2ab86', '#c497a6', '#6680b8', '#1f3b78'], gk: .72, amb: ['#7f97d0', .27], gun: [[.774, .484, .24], '#ff9468', .8], sic: ['#ffbd84', 1.42], gece: 1, sisR: ['#8088ad', .46], sisY: .06, islak: .72, poz: 1.48, par: .5, yildiz: 0, ton: [1.02, 1, 1.0] },
    gun: { gok: ['#d5dde2', '#a9c6e2', '#6f9fd8', '#2f68b8'], gk: 1.05, amb: ['#a9c4ea', .62], gun: [[-.6, -.5, .58], '#ffdfb4', 5.2], sic: ['#ffb268', .06], gece: 0, sisR: ['#b4cbe4', .8], sisY: .014, islak: 0, poz: 1.0, par: .16, yildiz: 0, ton: [1.01, 1, .98] },
    kar: { gok: ['#7d86b0', '#4a5a92', '#263a74', '#0c1838'], gk: .5, amb: ['#6f86c8', .235], gun: [[-.45, .3, .62], '#9db8ff', .62], sic: ['#ffb066', 1.75], gece: 1, sisR: ['#4d5f98', .32], sisY: .045, islak: .8, poz: 1.42, par: .58, yildiz: .8, ton: [1, 1, 1.02] }
  };
  var zam = '', golYeni = true;
  function zaman(k) {
    var z = ZM[k]; if (!z) return; zam = k; z.gok.forEach(function (h, i) { U.uGok.value[i].copy(renk(h)); }); U.uGokK.value = z.gk; U.uAmb.value.copy(renk(z.amb[0], z.amb[1] * 3.14159 / 2.2)); U.uGunes.value.set.apply(U.uGunes.value, z.gun[0]).normalize(); U.uGR.value.copy(renk(z.gun[1], z.gun[2])); U.uSicak.value.copy(renk(z.sic[0], z.sic[1])); U.uGece.value = z.gece; U.uSisR.value.copy(renk(z.sisR[0], z.sisR[1])); U.uSisY.value = z.sisY; U.uKar.value = k === 'kar' ? 1 : 0; U.uYildiz.value = z.yildiz; sonU.uPoz.value = z.poz; sonU.uTon.value.set.apply(sonU.uTon.value, z.ton);
    var L = U.uGunes.value, m = v3(0, 27, 0), g = new T.Matrix4().lookAt(L, v3(0, 0, 0), v3(0, 0, 1)), p = new T.Matrix4().makeOrthographic(-17, 17, 24, -21, 1, 130); g.setPosition(m.clone().addScaledVector(L, 65)); U.uGV.value.copy(p).multiply(g.invert()); golYeni = true; uygula();
  }
  function uygula() {
    var z = ZM[zam]; if (!z) return; U.uIsima.value = A.isima ? (z.gece ? 1 : .0) : 0; if (!z.gece && A.isima) U.uIsima.value = .06; U.uSicak.value.copy(renk(z.sic[0], A.isima ? z.sic[1] : .08)); U.uNm.value = A.normal; U.uDk.value = A.doku; U.uPbr.value = A.pbr; U.uYan.value = A.yansima; SON.uIsin.value = A.isin; U.uSis.value = A.sis; U.uIslak.value = A.yansima ? z.islak : 0; sonU.uPar.value = A.isima ? z.par : 0;
    var k = zam === 'kar'; PC.kar.visible = !!A.parcacik && k; PC.fisek.visible = !!A.parcacik && k; PC.sus.visible = k; PC.su.visible = !!A.parcacik && !k; PC.toz.visible = !!A.parcacik && zam === 'aksam'; PC.kus.visible = !!A.parcacik && !k; tuval.dispatchEvent(new Event('m3degis'));
  }

  /* ------------------------------------------------ kamera: ana görünüm bugünkü Meydan'ın kamerasıyla aynı */
  var TA = .2339, ANA = { p: v3(0, 0, 10), h: v3(0, 10 / Math.tan(25 * Math.PI / 180), 0), tx: TA, ust: 0 };
  var YAK = { meclis: [[3.1, 27.6, 2.3], [-.1, 37.6, 1.35], .47], devlet: [[-1.9, 20.9, 2.0], [-3.5, 26.8, .9], .47], medya: [[1.5, 21.3, 2.0], [3.55, 26.6, .95], .46], parti: [[-1.0, 15.7, 1.8], [-2.72, 19.2, 1.05], .42], secim: [[1.2, 15.95, 1.35], [0, 19.2, .7], .36], toplum: [[1.25, 15.95, 1.6], [2.8, 19.2, .6], .4], ekonomi: [[-.6, 12.15, 1.55], [-2.25, 14.7, .8], .42], sohbet: [[.75, 12.2, 1.35], [2.25, 14.75, .5], .45], gundem: [[-.85, 8.7, 1.2], [-1.65, 11.3, .6], .4], magaza: [[1.1, 8.5, 1.35], [1.72, 11.2, .55], .36], anitkabir: [[7.5, 42, 7.2], [0, 70, 4.6], .34] };
  var kam = { p: ANA.p.clone(), h: ANA.h.clone(), tx: TA, m: 0 }, uc = null, yaw = 0, yawH = 0, hed = null, PM = new T.Matrix4(), VM = new T.Matrix4(), oran = 2060 / 1014;
  function kurveri(k) { var y = YAK[k]; if (!y) return { p: ANA.p, h: ANA.h, tx: TA, m: 0 }; return { p: v3().fromArray(y[0]), h: v3().fromArray(y[1]), tx: y[2], m: 1 }; }
  function ucus(k, ani, sure) { hed = k || null; if (ani) { var q = kurveri(k); kam.p.copy(q.p); kam.h.copy(q.h); kam.tx = q.tx; kam.m = q.m; uc = null; return; } uc = { s: sure || 1.35, a: { p: kam.p.clone(), h: kam.h.clone(), tx: kam.tx, m: kam.m }, b: kurveri(k), t: 0 }; }
  function kamera(dt, t) {
    if (uc) { uc.t = Math.min(1, uc.t + dt / uc.s); var e = uc.t < .5 ? 4 * Math.pow(uc.t, 3) : 1 - Math.pow(2 - 2 * uc.t, 3) / 2; kam.p.lerpVectors(uc.a.p, uc.b.p, e); kam.h.lerpVectors(uc.a.h, uc.b.h, e); kam.tx = uc.a.tx + (uc.b.tx - uc.a.tx) * e; kam.m = uc.a.m + (uc.b.m - uc.a.m) * e; if (uc.t >= 1) uc = null; }
    yaw += (yawH - yaw) * Math.min(1, dt * 6); var s = o.sakin ? 0 : Math.sin(t * .13) * (kam.m > .5 ? .06 : .012), a = yaw + s, p = kam.p, h = kam.h;
    // yörünge: hedefin çevresinde; ana görünümde bulvarın ortası
    var hx = h.x, hy = kam.m * h.y + (1 - kam.m) * 24, dx = p.x - hx, dy = p.y - hy, c = Math.cos(a), n = Math.sin(a), P = U.uKam.value.set(hx + dx * c - dy * n, hy + dx * n + dy * c, p.z), hy2 = h.y - hy, hhx = h.x - hx, HH = v3(hx + hhx * c - hy2 * n, hy + hhx * n + hy2 * c, h.z);
    VM.lookAt(P, HH, v3(0, 0, 1)); VM.setPosition(P); var T2 = 2 * kam.tx * oran, ust = (T2 - .38386) * (1 - kam.m) + T2 * .41 * kam.m, nr = .3 + (1 - kam.m) * 3;
    PM.makePerspective(-kam.tx * nr, kam.tx * nr, ust * nr, (ust - T2) * nr, nr, 700); U.uVP.value.copy(PM).multiply(VM.clone().invert()); SON.uTers.value.copy(U.uVP.value).invert(); pcU.uPx.value = H.w / (2 * kam.tx);
  }
  function isinYon(ux, uy) { var a = v3(ux * 2 - 1, 1 - uy * 2, 1).applyMatrix4(SON.uTers.value); return a.sub(U.uKam.value).normalize(); }
  function ekranda(x, y, z) { var q = v4(x, y, z, 1).applyMatrix4(U.uVP.value); return [q.x / q.w * .5 + .5, .5 - q.y / q.w * .5, q.w]; }

  /* ------------------------------------------------ boyut, kademe, döngü */
  var KAD = [{ n: 1.75, o: 4, sis: 10, isin: 1, yan: 1, sr: 1 }, { n: 1.25, o: 4, sis: 7, isin: 1, yan: 1, sr: 1 }, { n: 1, o: 2, sis: 5, isin: 0, yan: 1, sr: 1 }, { n: .8, o: 0, sis: 0, isin: 0, yan: 0, sr: 0 }];
  var H = { w: 0, h: 0 }, anaH, sonH, pr = [], KD = Math.max(0, Math.min(3, o.baslangic | 0));
  function boyut() {
    var q = KAD[KD], kl = Math.min(q.n, window.devicePixelRatio || 1), cw = tuval.clientWidth, ch = tuval.clientHeight; if (!cw || !ch) return; kl = Math.min(kl, Math.sqrt(1.7e6 / (cw * ch)));
    var w = Math.max(2, Math.round(cw * kl)), h = Math.max(2, Math.round(ch * kl)); if (w === H.w && h === H.h && H.o === q.o) return; H.w = w; H.h = h; H.o = q.o; oran = h / w; R.setPixelRatio(1); R.setSize(w, h, false);
    if (anaH) { anaH.dispose(); sonH.dispose(); pr.forEach(function (x) { x.dispose(); }); }
    anaH = hedef(w, h, { depthBuffer: true, samples: q.o }); anaH.depthTexture = new T.DepthTexture(w, h, T.UnsignedIntType); sonH = hedef(w, h); pr = []; var a = w, b = h; for (var i = 0; i < 6; i++) { a = Math.max(2, a >> 1); b = Math.max(2, b >> 1); pr.push(hedef(a, b)); } SON.uB.value.set(w, h);
  }
  function kademe(k) { KD = k; var q = KAD[k]; A.isin = q.isin; A.yansima = q.yan; A.sis = q.sis ? 1 : 0; A.parcacik = 1; SON.uAdim.value = Math.max(1, q.sis); uygula(); sure = 0; olcum = { n: 0, t: 0, bek: 2 }; if (o.kademe) o.kademe(k); }
  var son = 0, raf = 0, gec = 0, ilk = true, durdu = true, olcum = { n: 0, t: 0, bek: 2 }, sure = 0, sayac = { fps: 0 }, cizim = { c: 0, u: 0 }, kapandi = false;
  R.info.autoReset = false;
  function kare(t, dt) {
    gec += dt; U.uT.value = gec; kamera(dt, gec); hareketler(gec); R.info.reset();
    if (golYeni) { golYeni = false; R.setRenderTarget(golH); R.setClearColor(0, 1); R.clear(); R.render(SG, bosK); }
    R.setRenderTarget(anaH); R.setClearColor(0, 0); R.clear(); R.render(S, bosK); cizim.c = R.info.render.calls; cizim.u = R.info.render.triangles;
    SON.tR.value = anaH.texture; SON.tD.value = anaH.depthTexture; tam(birlesim, sonH);
    if (A.isima) { var i, k = sonH; for (i = 0; i < pr.length; i++) { pU.tR.value = k.texture; pU.uE.value.set(1 / k.width, 1 / k.height); pU.uEs.value = i ? 0 : ZM[zam].gece ? .72 : 1.6; tam(asagi, pr[i]); k = pr[i]; } for (i = pr.length - 1; i > 0; i--) { pU.tR.value = pr[i].texture; pU.uE.value.set(1 / pr[i].width, 1 / pr[i].height); tam(yukari, pr[i - 1]); } }
    sonU.tR.value = sonH.texture; sonU.tP.value = pr[0].texture; tam(bitir, null); if (o.cizildi) o.cizildi();
  }
  function dongu(t) {
    raf = 0; if (durdu || kapandi || document.hidden) return; raf = requestAnimationFrame(dongu); var d = t - son, hz = uc || t - dokun < 1500 ? 60 : 30; if (d < 1000 / hz - 5) return; son = t; boyut(); if (!H.w) return;
    try { kare(t, Math.min(.05, d / 1000)); } catch (e) { console.error(e); return bitti('hata'); }
    if (zam === 'kar' && A.parcacik && Math.random() < .012) fisek(.08 + Math.random() * .84, .06 + Math.random() * .06);
    if (d < 1000) { olcum.n++; olcum.t += d; } if (olcum.t > 1500) { sayac.fps = Math.round(olcum.n * 1000 / olcum.t); olcum.n = olcum.t = 0; if (olcum.bek > 0) olcum.bek--; else uyum(sayac.fps); }
    if (ilk) { ilk = false; if (o.hazir) o.hazir(); }
  }
  // Telefon yetişemezse kademe kendiliğinden düşer; en alt kademe de ağır gelirse 3B kapanır, bugünkü resim kalır.
  function uyum(f, z) { if (o.sabit && !z) return; if (f >= 23) { sure = 0; return; } if (++sure < 2 && f >= 12) return; if (KD < 3) kademe(Math.min(3, KD + (f < 12 ? 2 : 1))); else if (f < 19) bitti('yavas'); }
  var dokun = 0;
  function basla() { if (kapandi || !durdu && raf) return; durdu = false; olcum = { n: 0, t: 0, bek: 1 }; if (!raf) { son = performance.now() - 34; raf = requestAnimationFrame(dongu); } }
  function bitti(n) { if (kapandi) return; kapandi = true; durdu = true; if (raf) cancelAnimationFrame(raf); raf = 0; try { R.dispose(); if (n !== 'kayip') { var x = gl.getExtension('WEBGL_lose_context'); if (x) x.loseContext(); } } catch (_) {} if (o.olmadi) o.olmadi(n); }
  document.addEventListener('visibilitychange', function () { if (!document.hidden && !durdu && !kapandi) { olcum = { n: 0, t: 0, bek: 1 }; if (!raf) { son = performance.now() - 34; raf = requestAnimationFrame(dongu); } } });
  tuval.addEventListener('webglcontextlost', function (e) { e.preventDefault(); bitti('kayip'); });

  // ışık haritaları (ışın izlemeyle pişirildi) çözülünce başlar
  function isikYukle(d) { return Promise.all([d[0], d[1]].map(function (s) { return new Promise(function (ok, no) { var i = new Image(); i.onload = function () { ok(i); }; i.onerror = no; i.src = s; }); })).then(function (g) { var w = d[2], h = d[3], b = new Uint8Array(w * h * 4), k; g.forEach(function (im, n) { var c = document.createElement('canvas'); c.width = w; c.height = h; var x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(im, 0, 0, w, h); var p = x.getImageData(0, 0, w, h).data; for (var y = 0; y < h; y++) for (var q = 0; q < w; q++) b[((h - 1 - y) * w + q) * 4 + n] = p[(y * w + q) * 4]; }); k = new T.DataTexture(b, w, h, T.RGBAFormat); k.magFilter = T.LinearFilter; k.minFilter = T.LinearMipmapLinearFilter; k.generateMipmaps = true; k.needsUpdate = true; return k; }); }
  // gölgelendiriciler ekranı dondurmadan derlenir, sonra ilk kare çizilir
  function derle() {
    boyut(); if (!H.w || !R.compileAsync) return Promise.resolve(); var g = new T.Scene(); [birlesim, asagi, yukari, bitir].forEach(function (m) { var x = new T.Mesh(tamG, m); g.add(x); });
    R.setRenderTarget(anaH); return Promise.race([Promise.all([R.compileAsync(S, bosK), R.compileAsync(g, bosK), R.compileAsync(SG, bosK)]), new Promise(function (ok) { setTimeout(ok, 6000); })]).catch(function () {});
  }
  Promise.all([isikYukle(V.isA), isikYukle(V.isB)]).then(function (t) { U.tIA.value = t[0]; U.tIB.value = t[1]; zaman(o.zaman || 'aksam'); kademe(KD); if (o.olay) olay(o.olay); return derle(); }).then(function () { if (!kapandi) { if (o.derlendi) o.derlendi(); basla(); } }).catch(function (e) { console.error(e); bitti('hata'); });

  return { zaman: function (k) { if (k !== zam) { zaman(k); olay({ eylem: OL.eylem, miting: OL.miting, kuyruk: OL.kuyruk }); } }, ucus: ucus, olay: olay, led: ledYaz, ayar: function (k, v) { A[k] = v ? 1 : 0; uygula(); }, ayarlar: A, cevir: function (a) { yawH = Math.max(-.14, Math.min(.14, a)); }, yon: function () { return yawH; }, acisi: function () { return yaw; }, sifirla: function () { yaw = yawH = 0; ucus(null, 1); }, dokun: function () { dokun = performance.now(); }, fisek: fisek, ekranda: ekranda, isin: isinYon, kam: U.uKam.value,
    dur: function () { durdu = true; if (raf) cancelAnimationFrame(raf); raf = 0; }, basla: basla, calisiyor: function () { return !!raf; }, bitti: bitti, kademe: kademe, kademesi: function () { return KD; }, sayac: sayac, cizim: cizim, zamani: function () { return zam; }, _kare: function (t) { boyut(); if (t != null) gec = t; kare(0, .016); }, _uyum: uyum };
} };
