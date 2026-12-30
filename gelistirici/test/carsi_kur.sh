#!/bin/bash
# Çarşı sınaması için yerel "kht": bash test/carsi_kur.sh   (önce Postgres /tmp soketinde çalışmalı)
cd "$(dirname "$0")/.."; bash test/cicekci_kur.sh || exit 1
for f in test/carsi_taklit.sql sql/zz_20261230_carsi.sql sql/zz_20261230_carsi.sql; do PGOPTIONS='-c client_min_messages=warning' psql -h /tmp -U postgres -d kht -q -v ON_ERROR_STOP=1 -f $f >/dev/null || { echo "HATA: $f"; exit 1; }; done; echo "carsi kuruldu"
