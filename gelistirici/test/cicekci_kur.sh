#!/bin/bash
# Çiçekçi sınaması için yerel "kht": bash test/cicekci_kur.sh   (önce Postgres /tmp soketinde çalışmalı)
cd "$(dirname "$0")/.."; bash test/kht_kur.sh || exit 1
psql -h /tmp -U postgres -d kht -qc "create table if not exists oyun.saat_t(z timestamptz)"
for f in test/devir_teslim_taklit.sql sql/zz_20261230_devir_teslim.sql test/cicekci_taklit.sql sql/zz_20261230_cicekci.sql sql/zz_20261230_cicekci.sql; do PGOPTIONS='-c client_min_messages=warning' psql -h /tmp -U postgres -d kht -q -v ON_ERROR_STOP=1 -f $f >/dev/null || { echo "HATA: $f"; exit 1; }; done; echo "cicekci kuruldu"
