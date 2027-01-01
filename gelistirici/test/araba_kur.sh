#!/bin/bash
# Araba ve plaka sınaması için yerel "kht": bash test/araba_kur.sh   (önce Postgres /tmp soketinde çalışmalı)
cd "$(dirname "$0")/.."; bash test/carsi_kur.sh || exit 1
P='psql -h /tmp -U postgres -d kht -q -v ON_ERROR_STOP=1'; export PGOPTIONS='-c client_min_messages=warning'
$P -f test/araba_taklit.sql >/dev/null || exit 1
# göçten önce plakası olan dört oyuncu: özel, seçkin, ikisi birden, hakkı kalmamış
$P -c "insert into oyun.profiller(kad,ad_soyad,il_id) select 'eski'||g,'Eski Oyuncu',35 from generate_series(1,4) g on conflict do nothing;insert into oyun.cuzdan(user_id,para) select id,0 from oyun.profiller on conflict do nothing;
insert into oyun.oyuncu_hak(user_id,hak,kaynak) select id,'plaka','satin_alma' from oyun.profiller where kad in('eski1','eski3') union all select id,'plaka_seckin','satin_alma' from oyun.profiller where kad in('eski2','eski3');
insert into oyun.m2_plaka select id,35,'EO',(1000+right(kad,1)::int)::text,'35 EO '||(1000+right(kad,1)::int),true,now() from oyun.profiller where kad like 'eski%'" >/dev/null || exit 1
for i in 1 2; do $P -1 -f sql/zz_20270101_araba_plaka.sql >/dev/null || { echo "HATA araba_plaka $i"; exit 1; }; $P -1 -f sql/zz_20270101_plaka_ek_urun.sql >/dev/null || { echo "HATA plaka_ek $i"; exit 1; }; $P -1 -f sql/zz_20270101_araba_kapali.sql >/dev/null || { echo "HATA kapali $i"; exit 1; }; $P -1 -f sql/zz_20270101_oto_bayi.sql >/dev/null || { echo "HATA bayi $i"; exit 1; }; $P -1 -f sql/zz_20270101_araba_kira_kapali.sql >/dev/null || { echo "HATA kira $i"; exit 1; }; done
$P -f test/otomotiv_taklit.sql >/dev/null || exit 1; for i in 1 2; do $P -1 -f sql/zz_20270101_otomotiv.sql >/dev/null || { echo "HATA otomotiv $i"; exit 1; }; done; for i in 1 2; do $P -1 -f sql/zz_20270101_parti_araba.sql >/dev/null || { echo "HATA parti $i"; exit 1; }; done; echo "araba kuruldu"
