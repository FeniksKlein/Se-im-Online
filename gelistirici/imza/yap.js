// Google paketi imzalama sayfası: bu klasörde 'npm i node-forge jszip' sonra 'node yap.js' (çıktı: SecimOnline-imzala.html, depoya konmaz)
const fs=require('fs');const g=s=>s.replace(/<\/script/gi,'<\\/script');let h=fs.readFileSync('sablon.html','utf8');
h=h.replace('/*FORGE*/',()=>g(fs.readFileSync('node_modules/node-forge/dist/forge.min.js','utf8'))).replace('/*JSZIP*/',()=>g(fs.readFileSync('node_modules/jszip/dist/jszip.min.js','utf8')));fs.writeFileSync('SecimOnline-imzala.html',h)
