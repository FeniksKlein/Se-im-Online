# Makam odaları (31.12.2026)
Bakanlar, vali, belediye başkanı, il başkanı, milletvekili, TBMM Başkanı, Yüksek Mahkeme, Merkez Bankası, Baro, büyükelçi, ticaret odası, sendika, dernek: 26 oda.
- Kabuk, kamera ve ağır eşya `../kulliye/odalar.py`'den gelir; her oda `TEMALAR()` içinde bir satırdır (renk, ahşap, sol/sağ niş, masa üstü, yer, ön köşe). Yeni oda = yeni satır + `ADLAR` + `makam_odalari.js` `YAZI`.
- `HAM=<klasör> SP=18 OL=.9 python3 odalar.py [ad ..]` (2 çekirdekte oda başına ~2,5 dk; deneme `SP=8 OL=.35` 15 sn), sonra `python3 paket.py <klasör> ../../docs/kulliye`.
- `ilb_p.webp`: parti renginin geleceği yüzeyler; rengi telefon verir (`kulliye.js` `boyaYap`). Görsel değişirse `kulliye.js` `SUR` artırılır.
- `dunya.json`: Natural Earth 1:110m (kamu malı). Resmî arma, kurum logosu ya da gerçek kişi çizilmez (Atatürk portresi oyundaki `karakter/ata.jpg`).
- Bakan odasının adı `oyun.mko_liste` içinde bakanlık koduna bağlıdır; yeni kurulan bakanlık `bk_genel` odasını alır.
