#!/bin/bash
# Oyun Salonu sınamaları için küçük yerel veritabanı ("kht"): taklit + salon dosyaları sırayla. bash test/kht_kur.sh
cd "$(dirname "$0")/.."; P="psql -h /tmp -U postgres"; $P -qc "drop database if exists kht" -c "create database kht" 2>/dev/null
for f in test/kiraathane_taklit.sql sql/zz_20261228_{kiraathane,oyun_salonu,buyuk_duvar,parti_oyunlari,tek_muhur,satranc,ikili_oyunlar,alti_oyun}.sql sql/zz_20261229_{salon_oda_kuran,okey,masa_yazisma,azinlikta_kal,yilbasi_tombala}.sql sql/zz_20261231_salon_sikayet_baglam.sql; do PGOPTIONS='-c client_min_messages=warning' $P -d kht -q -v ON_ERROR_STOP=1 -f $f >/dev/null || { echo "HATA: $f"; exit 1; }; done; echo "kht kuruldu"
