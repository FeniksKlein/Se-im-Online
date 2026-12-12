// 12.12.2026: Mağazasız ekran güncellemesi — canlı paket.
// mobil/www'yi (magaza_paketi.js ile, mağazadaki uygulamayla birebir aynı içerik) hazırlar, zip'ler ve
// docs/canli/ altına koyar: paket.zip + surum.json. GitHub Pages bunları yayınlar; telefon uygulaması
// (canli_guncelleme.js) surum.json'a bakıp yeni paketi indirir.
// min_native: paketin çalışması için gereken en düşük mağaza sürümü (mobil/canli.json). Yeni bir telefon
// özelliği (eklenti, izin) gerektiren değişiklikte burası yükseltilir; eski telefonlar o paketi indirmez.
// Kullanım: node gelistirici/build/canli_paket.js   (mobil/ içinde npm install yapılmış olmalı)
const fs = require('fs'), path = require('path'), cp = require('child_process'), crypto = require('crypto');
const kok = path.join(__dirname, '../..');
cp.execFileSync(process.execPath, [path.join(kok, 'gelistirici/build/magaza_paketi.js')], { stdio: 'inherit' });
const www = path.join(kok, 'mobil/www'), hedef = path.join(kok, 'docs/canli');
const surum = fs.readFileSync(path.join(kok, 'gelistirici/SURUM'), 'utf8').trim();
const ayar = JSON.parse(fs.readFileSync(path.join(kok, 'mobil/canli.json'), 'utf8'));
const html = fs.readFileSync(path.join(www, 'index.html'), 'utf8');
if (!html.includes(`window.UYGULAMA_SURUM = ${JSON.stringify(surum)};`)) throw new Error('Paketteki sürüm SURUM dosyasıyla aynı değil');
if (!html.includes('[canlı paket]')) throw new Error('canli_guncelleme.js pakette yok; yeni paket bir sonrakini alamaz');
fs.mkdirSync(hedef, { recursive: true });
const zip = path.join(hedef, 'paket.zip');
fs.rmSync(zip, { force: true });
cp.execFileSync('zip', ['-qr9X', zip, '.'], { cwd: www, stdio: 'inherit' });
const sha = crypto.createHash('sha256').update(fs.readFileSync(zip)).digest('hex');
const bilgi = {
  surum,
  url: `${ayar.adres}/paket.zip?v=${encodeURIComponent(surum)}`,
  sha256: sha,
  min_native: ayar.min_native,
  boyut: fs.statSync(zip).size,
  tarih: new Date().toISOString()
};
fs.writeFileSync(path.join(hedef, 'surum.json'), JSON.stringify(bilgi, null, 2) + '\n');
console.log(`canlı paket hazır: ${surum} · ${(bilgi.boyut / 1048576).toFixed(2)} MB · en düşük uygulama ${ayar.min_native}`);
