// Mağaza uygulamasının web içeriği: docs/ (canlı web oyunu) → mobil/www
// Canlı web ile telefon uygulaması birebir aynı dosyaları kullanır; yalnızca Supabase istemcisi
// internetten (CDN) değil uygulamanın içinden yüklenir ve uygulama sürümü SURUM dosyasından yazılır.
// Kullanım: node gelistirici/build/magaza_paketi.js   (mobil/ içinde "npm install" yapılmış olmalı)
const fs = require('fs'), path = require('path');
const kok = path.join(__dirname, '../..');
// Always compile current source: a concurrent web workflow may not have published docs yet.
require('child_process').execFileSync(process.execPath, [path.join(kok,'gelistirici/build/derle.js')], {stdio:'inherit'});
const kaynak = path.join(kok, 'docs'), hedef = path.join(kok, 'mobil/www');
fs.rmSync(hedef, { recursive: true, force: true });
fs.mkdirSync(hedef, { recursive: true });
const dosyalar = fs.readdirSync(kaynak).filter(f => /\.js$/.test(f));
for (const f of dosyalar) fs.copyFileSync(path.join(kaynak, f), path.join(hedef, f));
// 26.12.2026: açılış ekranı görselleri (acilis_ekrani.js) — telefonda internetsiz de açılsın
const acilis = path.join(kaynak, 'acilis');
for (const ad of ['meclis', 'kursu', 'muhur', 'sandik']) for (const t of ['dik', 'genis'])
  if (!fs.existsSync(path.join(acilis, `${ad}-${t}.webp`))) throw new Error('Açılış görseli eksik: ' + ad + '-' + t);
fs.cpSync(acilis, path.join(hedef, 'acilis'), { recursive: true });
// 29.12.2026: Meydan'ın iki ana görünümü pakette durur (ilk ekran beklemesin); bina fotoğrafları Pages'ten gelir
fs.mkdirSync(path.join(hedef, 'meydan'), { recursive: true });
for (const ad of ['gun_ana.webp', 'aksam_ana.webp']) fs.copyFileSync(path.join(kaynak, 'meydan', ad), path.join(hedef, 'meydan', ad));
let html = fs.readFileSync(path.join(kok, 'gelistirici/dist/index.html'), 'utf8');
const surum = fs.readFileSync(path.join(kok, 'gelistirici/SURUM'), 'utf8').trim();
const cdn = /<script src="https:\/\/cdn\.jsdelivr\.net\/npm\/@supabase\/supabase-js@2\/dist\/umd\/supabase\.min\.js"><\/script>/;
if (!cdn.test(html)) throw new Error('Supabase CDN etiketi bulunamadı');
html = html.replace(cdn, '<script src="supabase.min.js"></script>');
html = html.replace(/window\.UYGULAMA_SURUM = "[^"]*";/, `window.UYGULAMA_SURUM = ${JSON.stringify(surum)};`);
// 08.11.2026: Halk Hareketleri modülü canlı web'e derleme sonrası eklenir; mağaza paketinde de olsun.
if (!html.includes('halk-org-davet.js') && fs.existsSync(path.join(hedef, 'halk-org-davet.js'))) {
  const i = html.toLowerCase().lastIndexOf('</body>');
  if (i < 0) throw new Error('index.html içinde </body> bulunamadı');
  html = html.slice(0, i) + '<script defer src="halk-org-davet.js?v=20261108-1"></script>\n' + html.slice(i);
}
fs.writeFileSync(path.join(hedef, 'index.html'), html);
// Supabase istemcisi (npm paketinden)
const aday = ['dist/umd/supabase.js', 'dist/umd/supabase.min.js'].map(x => path.join(kok, 'mobil/node_modules/@supabase/supabase-js', x)).find(x => fs.existsSync(x));
if (!aday) throw new Error('@supabase/supabase-js bulunamadı: önce mobil/ içinde npm install çalıştır');
fs.copyFileSync(aday, path.join(hedef, 'supabase.min.js'));
// Sayfanın yüklediği her yerel dosya pakette mi? (statik ve sonradan yüklenen modüller)
const tum = html + dosyalar.map(f => fs.readFileSync(path.join(hedef, f), 'utf8')).join('\n');
const istenen = new Set([...tum.matchAll(/(?:src="|src=')([\w.-]+\.js)(?:\?[^"']*)?["']/g)].map(m => m[1]));
for (const m of tum.matchAll(/\.src\s*=\s*["']([\w.-]+\.js)(?:\?[^"']*)?["']/g)) istenen.add(m[1]);
const eksik = [...istenen].filter(f => !fs.existsSync(path.join(hedef, f)));
if (eksik.length) throw new Error('Pakette eksik dosya: ' + eksik.join(', '));
console.log(`mobil/www hazır: ${dosyalar.length + 2} dosya, sürüm ${surum}, yerel modüller: ${[...istenen].length}`);
