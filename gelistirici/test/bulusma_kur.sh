#!/bin/bash
# Buluşma fotoğrafı sınaması için yerel "kht": bash test/bulusma_kur.sh   (önce Postgres /tmp soketinde çalışmalı)
cd "$(dirname "$0")/.."; bash test/kht_kur.sh || exit 1; T=$(mktemp -d); P="psql -h /tmp -U postgres -d kht -q -v ON_ERROR_STOP=1"; export PGOPTIONS='-c client_min_messages=warning -c check_function_bodies=off'
$P -c "drop table oyun.krk_oda_esya, oyun.krk_oda_urun, oyun.krk cascade" || exit 1
# karakter dosyasının tabloları ve fotoğraf işlevleri GERÇEK; dış bağımlılığı olan mağaza kısmı yalnız tanımlanır
{ sed -n '1,/^create table if not exists oyun.krk_album/p' sql/zz_20261227_karakter_magaza.sql; sed -n '/^create unique index if not exists krk_foto_tek_bekleyen/p;/^create or replace function oyun.krk_acik/,/^create or replace function oyun.krk_ozet/{/krk_ozet/!p}' sql/zz_20261227_karakter_magaza.sql; awk '/^create or replace function oyun.krk_foto_json/{f=1} /^create or replace function public.krk_biyografi/{f=0} f' sql/zz_20261227_karakter_magaza.sql; } > $T/krk.sql
grep -vE "^create table oyun.krk_giyim|^create function oyun.krk_acik" test/hatira_taklit.sql > $T/ht.sql
for f in $T/krk.sql $T/ht.sql sql/zz_20261230_hatira_foto.sql; do $P -f $f >/dev/null || { echo "HATA: $f"; exit 1; }; done
$P -c "alter table oyun.makamlar add column bakanlik text, add column il_id smallint, add column parti_id bigint, add column secim_id bigint, add column kaynak text default 'secim', add column bas timestamptz, add column bitis_neden text"
for f in test/devir_teslim_taklit.sql sql/zz_20261230_devir_teslim.sql test/bulusma_taklit.sql sql/zz_20261230_bulusma_foto.sql sql/zz_20261230_bulusma_foto.sql; do $P -f $f >/dev/null || { echo "HATA: $f"; exit 1; }; done; rm -r $T; echo "bulusma kuruldu"
