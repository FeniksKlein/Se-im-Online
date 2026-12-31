-- Parti Binası arayüz sınaması tohumu (yalnız yerel yapı kopyası): psql -h /tmp -U postgres -d tam -f test/parti_binasi_tohum.sql
set session_replication_role = replica;
insert into auth.users(id, email, email_confirmed_at) select gen_random_uuid(), 'pbn' || g || '@gmail.com', now() from generate_series(1, 24) g;
insert into oyun.profiller(id, kad, il_id, ad_soyad, olusturma, son_gorulme, parti_id, parti_at)
  select id, 'deneme' || n, 1 + n * 3, (array['Hasan Ulusoy','Elif Karaca','Abdurrahman Büyükkaramanoğlu','Burak Şen','Zeynep Aydın','Murat Tekin'])[1 + n % 6] || ' ' || n, now() - interval '60 days', case when n > 18 then now() - interval '5 days' else now() - n * interval '3 minutes' end, case when n = 9 then 901 else 900 end, now() - interval '40 days'
  from (select id, replace(split_part(email, '@', 1), 'pbn', '')::int n from auth.users where email like 'pbn%') z;
insert into oyun.cuzdan(user_id, para, son_toplama) select id, 5000000, now() from oyun.profiller on conflict (user_id) do update set para = 5000000;
insert into oyun.partiler(id, ad, kisa, renk, gb, kurucu, kasa) overriding system value select 900, 'Milli Birlik Partisi', 'MBP', '#c62828', id, id, 6000000 from oyun.profiller where kad = 'deneme1';
insert into oyun.partiler(id, ad, kisa, renk, gb, kurucu, kasa) overriding system value select 901, 'Yeşil Gelecek Partisi', 'YGP', '#ffd54f', id, id, 100 from oyun.profiller where kad = 'deneme9';
insert into oyun.makamlar(user_id, tur, il_id, bas, parti_id) select id, 'il_bsk', il_id, now(), 900 from oyun.profiller where false;
insert into oyun.gm_fon(parti_id, bakiye) values (900, 900000) on conflict (parti_id) do update set bakiye = 900000;
insert into oyun.mitingler(user_id, il_id, parti_id, baslik, bas, bit, tur) select id, 6, 900, 'Büyük Ankara Buluşması', now() + interval '1 day', now() + interval '26 hours', 'parti' from oyun.profiller where kad = 'deneme1';
update oyun.krk_ayar set acik = true;
insert into oyun.krk_giyim(user_id, giy, kod, guncelleme) select id, '{}', (array['K1~e05~2~geri~0~kisa~e1.0~ea1.0~es1.0~~ekr.0~~~','K1~k03~1~uzundalga~2~~k1.0~ka1.0~ks4.0~~~~~','K1~e02~1~geri~8~~e1.0~ea1.1~es1.0~~ekr.0~~~','K1~e11~1~yan~4~~e25.0~ea1.0~es1.0~g1e.0~~~~','K1~k09~2~kut~2~~k20.0~ka1.0~ks5.0~~~kes.0~~'])[1 + n % 5], now() from (select id, substr(kad, 7)::int n from oyun.profiller where kad like 'deneme%') z where n <> 7;
update oyun.ayarlar set eposta_zorunlu = false, cihaz_zorunlu = false; update oyun.uzaktan_modul_ayar set acik = true where kod = 'parti_binasi';
set session_replication_role = origin;
