-- parti_binasi_tohum.sql'den SONRA (yalnız yerel yapı kopyası): 8 odanın arayüz sınaması için
set session_replication_role = replica;
update oyun.gmo_katalog set acik = true; insert into oyun.gmo_oda(parti_id, oda, seviye, acilis) select 900, kod, case when kod in ('muze', 'gby') then 3 else 1 end, now() from oyun.gmo_katalog where kod in ('myk', 'gby', 'basin', 'hukuk', 'arge', 'akademi', 'genclik', 'muze'); insert into oyun.gmo_ek values (900, 2);
insert into oyun.parti_gby(parti_id, sira, user_id, gorev) select 900, substr(kad, 7)::int - 2, id, (array['Teşkilattan Sorumlu', 'Parti Program ve Politikalarından Sorumlu'])[substr(kad, 7)::int - 2] from oyun.profiller where kad in ('deneme3', 'deneme4');
insert into oyun.makamlar(tur, user_id, il_id, parti_id, kaynak, bas) select 'mv', id, 6, 900, 'secim', now() - interval '9 days' from oyun.profiller where kad = 'deneme1';
insert into oyun.parti_gorev_gecmis(user_id, parti_id, tur, bas, bit) select id, 900, 'gb', now() - interval '40 days', case kad when 'deneme5' then now() - interval '20 days' end from oyun.profiller where kad in ('deneme1', 'deneme5'); update oyun.partiler set kurulus = now() - interval '45 days' where id = 900;
insert into oyun.gm_bagis(parti_id, user_id, tutar, zaman) select 900, id, 25000 * (1 + substr(kad, 7)::int), now() from oyun.profiller where kad in ('deneme2', 'deneme3', 'deneme6');
insert into oyun.oyuncu_gazeteleri(sahip, ad, aktif) select id, 'Yeni Gün', true from oyun.profiller where kad = 'deneme9';
insert into oyun.parti_teskilat(parti_id, il_id, kurulus) values (900, 6, now()), (900, 35, now()) on conflict do nothing;
create or replace function oyun.avukat_mi(u uuid) returns boolean language sql stable as $$ select exists (select 1 from oyun.profiller where id = u and kad in ('deneme2', 'deneme6')) $$; insert into oyun.avukat_ruhsat(user_id) select id from oyun.profiller where kad in ('deneme2', 'deneme6') on conflict do nothing;
alter table oyun.kom_kanun drop constraint if exists kom_kanun_kom_kod_fkey;
set session_replication_role = origin;
