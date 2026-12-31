-- Cumhurbaşkanlığı makam odaları arayüz sınaması tohumu (yalnız yerel yapı kopyası; önce parti_binasi_tohum.sql): psql -h /tmp -U postgres -d tam -f test/kulliye_tohum.sql
set session_replication_role = replica;
delete from oyun.makamlar where tur in ('cb', 'cb_yardimcisi', 'cb_basdanisman', 'mv', 'bakan'); delete from oyun.basd_teklif; delete from oyun.basd_defter; delete from oyun.basd_ayar; delete from oyun.basd_tanitim; delete from oyun.gorusme_katilimci; delete from oyun.gorusme; delete from oyun.parti_gby;
insert into oyun.makamlar(tur, user_id, il_id, parti_id, bakanlik, kaynak, bas) select v.t, p.id, v.il, 900, v.b, v.k, now() - interval '12 days' from (values ('cb', 'deneme10', null::smallint, null, 'secim'), ('cb_yardimcisi', 'deneme11', null, '1', 'atama'), ('cb_yardimcisi', 'deneme12', null, '2', 'atama'), ('mv', 'deneme13', 6::smallint, null, 'secim')) v(t, k2, il, b, k) join oyun.profiller p on p.kad = v.k2;
insert into oyun.makamlar(tur, user_id, parti_id, bakanlik, kaynak, bas) select 'bakan', p.id, 900, (select kod from oyun.bakanliklar where aktif order by sira limit 1), 'atama', now() - interval '9 days' from oyun.profiller p where kad = 'deneme20';
insert into oyun.parti_gby(parti_id, sira, user_id, atama) select 900, 1, id, now() from oyun.profiller where kad = 'deneme13';
insert into oyun.unvan_onbellek(user_id, unvan) select id, coalesce(oyun.unvan_hesap(id), 'Vatandaş') from oyun.profiller on conflict (user_id) do update set unvan = excluded.unvan;
insert into oyun.bakanlik_kasa(kod, kasa) select kod, 40 from oyun.bakanliklar where aktif on conflict do nothing;
update oyun.uzaktan_modul_ayar set acik = true where kod = 'kulliye';
set session_replication_role = origin;
