drop schema if exists oyun cascade; drop table if exists public.canli_sinyal; do $$ declare r regprocedure; begin for r in select oid::regprocedure from pg_proc where proname like 'kht\_%' or proname like 'dvr\_%' or proname like 'po\_%' or proname like 'tmh\_%' or proname like 'stc\_%' or proname like 'ikm\_%' or proname like 'yo\_%' or proname like 'hlk\_%' or proname like 'mod\_salon\_%' or proname in ('salon_sikayet_et','yk_sustur') loop execute 'drop function '||r||' cascade'; end loop; end $$;
create schema oyun; do $$ begin create role anon; exception when others then null; end $$; do $$ begin create role authenticated; exception when others then null; end $$; do $$ begin create role service_role; exception when others then null; end $$;
create table oyun.iller(id smallint primary key, ad text); insert into oyun.iller select g,'İl '||g from generate_series(1,81) g;
create table oyun.profiller(id uuid primary key default gen_random_uuid(), kad text unique, ad_soyad text, il_id smallint, yonetici boolean default false, yasakli boolean default false, susturma_bitis timestamptz, parti_id bigint, son_gorulme timestamptz default now(), son_mesaj timestamptz);
create table oyun.yuk_durum(id int, pencere boolean); insert into oyun.yuk_durum values(1,false);
create table oyun.engellemeler(engelleyen uuid, engellenen uuid); create table oyun.bildirim_t(u uuid, m text);
create table oyun.cihaz_t(u uuid primary key, c text);
create table oyun.zamanlayici_adim(adim text primary key, komut text, periyot_dk int, ofset_dk int, sira int, aktif boolean);
create table public.canli_sinyal(anahtar text primary key, rev bigint default 1, zaman timestamptz default now(), check (anahtar ~ '^(yayin|kutu):[A-Za-z0-9_.:-]{1,72}$'));
create function oyun.simdi() returns timestamptz language sql stable as 'select now()';
create function oyun.profilim() returns oyun.profiller language sql stable as $$ select p from oyun.profiller p where id = current_setting('t.u')::uuid $$;
create function oyun.profil_bul(k text) returns oyun.profiller language plpgsql stable as $$ declare h oyun.profiller; begin select * into h from oyun.profiller where lower(kad)=lower(k); if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if; return h; end $$;
create function oyun.engelli(a uuid,b uuid) returns boolean language sql stable as $$ select exists(select 1 from oyun.engellemeler where engelleyen=a and engellenen=b) $$;
create function oyun.bildir(u uuid, m text, t timestamptz default null) returns void language sql as 'insert into oyun.bildirim_t values(u,m)';
create function oyun.son_cihaz(u uuid) returns text language sql stable as 'select c from oyun.cihaz_t t where t.u=$1';
create function oyun.yuk_seviye() returns int language sql stable as 'select 0';
create function oyun.mod_kisit_aktif(a uuid, b text) returns boolean language sql stable as 'select false';
create function oyun.gozalti_aktif(a uuid) returns jsonb language sql stable as 'select null::jsonb';
create function oyun.canli_sinyal(k text) returns void language sql as $$ insert into public.canli_sinyal(anahtar) values(k) on conflict (anahtar) do update set rev=public.canli_sinyal.rev+1, zaman=now() $$;
create function oyun.yazabilir_mi(p oyun.profiller, t timestamptz) returns void language plpgsql as $$ begin if p.susturma_bitis > t then raise exception 'mesaj gönderemez'; end if; end $$;
create function oyun.metin_temizle(m text, n int) returns text language plpgsql as $$ begin m := btrim(coalesce(m,'')); if m='' then raise exception 'Mesaj boş olamaz.'; end if; if length(m)>n then raise exception 'Mesaj en fazla % karakter olabilir.', n; end if; if m ~* 'gerizekali' then raise exception 'Mesajında uygunsuz bir ifade var.'; end if; return m; end $$;
insert into oyun.profiller(kad,ad_soyad,il_id,yonetici) values('FeniksKlein','Ercan Öztürk',48,true),('ayse','Ayşe Deneme',35,false),('veli','Veli Deneme',6,false),('can','Can Deneme',35,false);

create table oyun.mod_kayit(id bigserial, kad text, islem text, hedef text, ayrinti text);
create function oyun.mod_etkin_yetkiler(u uuid) returns text[] language sql stable as $$ select case when (select kad from oyun.profiller where id=u)='can' then array['sikayet'] else '{}'::text[] end $$;
create function oyun.mod_log(p oyun.profiller, i text, h text, a text) returns void language sql as 'insert into oyun.mod_kayit(kad,islem,hedef,ayrinti) values(p.kad,i,h,a)';
create table oyun.istemci_eski(user_id uuid primary key);
create function oyun.istemci_en_az(u uuid, s text) returns boolean language sql stable as 'select not exists (select 1 from oyun.istemci_eski where user_id = u)';

-- Tek Mühür: cihaz ölçüsü
create table oyun.hesap_onay(user_id uuid primary key); create table oyun.oturumlar(user_id uuid, cihaz text);
create function oyun.ye_cihazlar(u uuid, t timestamptz) returns setof text language sql stable as 'select cihaz from oyun.oturumlar where user_id = u';
create table oyun.para_t(u uuid, tutar numeric, tur text, aciklama text); create table oyun.olaylar(id bigserial, tur text, metin text);
create function oyun.para_islem(u uuid, p_tutar numeric, p_tur text, p_aciklama text, t timestamptz, p_vergi numeric default 0) returns void language sql as 'insert into oyun.para_t values(u,p_tutar,p_tur,p_aciklama)';
create function oyun.olay(p_tur text, p_metin text, p_il smallint default null, p_parti bigint default null, p_zaman timestamptz default null) returns void language sql as 'insert into oyun.olaylar(tur,metin) values(p_tur,p_metin)';
create function oyun.tl(x numeric) returns text language sql immutable as $$ select replace(to_char(round(x), 'FM999,999,999,990'), ',', '.') $$;

-- Altı yeni oyun: moderatör ekranı ('can' İçerik Masası'nda, 'mina' moderatör ama başka masada)
create table oyun.moderatorler(user_id uuid primary key, ana_gorev text, rutbe text default 'moderator');
insert into oyun.profiller(kad,ad_soyad,il_id) values('mina','Mina Deneme',35);
insert into oyun.moderatorler select id, 'icerik' from oyun.profiller where kad='can'; insert into oyun.moderatorler select id, 'oyuncu' from oyun.profiller where kad='mina';
create function oyun.bas_mod(u uuid) returns boolean language sql stable as $$ select exists(select 1 from oyun.moderatorler where user_id=u and rutbe='bas') $$;
create function oyun.mod_yedek_birim(u uuid) returns text language sql stable as 'select null::text'; create function oyun.mod_yedek_acik(k text) returns boolean language sql stable as 'select false';
create function oyun.mod_kod(u uuid) returns text language sql stable as $$ select 'G-07'::text $$; create function oyun.korunan_hedef_ceza(p oyun.profiller, h uuid) returns void language sql as 'select';
create function public.yk_sustur(p_kad text, p_saat numeric, p_neden text default null) returns jsonb language plpgsql security definer as $$ begin update oyun.profiller set susturma_bitis = case when p_saat > 0 then now() + p_saat * interval '1 hour' end where kad = p_kad; return '{}'; end $$;

-- Yılbaşı Tombalası: oda eşyası, rozet listesi, oturum
create schema if not exists auth; create or replace function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('t.u', true), '')::uuid $$;
create table oyun.krk(user_id uuid primary key references oyun.profiller(id) on delete cascade);
create table oyun.krk_oda_urun(kod text primary key check (kod ~ '^[a-z_]{1,24}$'), ad text, yer text, fiyat numeric, aciklama text, ucretsiz boolean, yeni boolean, sira int, aktif boolean default true);
create table oyun.krk_oda_esya(user_id uuid references oyun.krk(user_id) on delete cascade, urun text references oyun.krk_oda_urun(kod), fiyat numeric, alinma timestamptz not null, primary key(user_id, urun));
create function oyun.hayir_rozet_liste(u uuid) returns setof jsonb language sql stable as $$ select null::jsonb where false $$;
create function oyun.rozetler(u uuid) returns jsonb language sql stable as $function$
  select coalesce(jsonb_agg(r order by r ->> 'sira'), '[]'::jsonb) from (select jsonb_build_object('sira','01','ad','Deneme') r
    union all select hr from oyun.hayir_rozet_liste(u) hr
  ) x
$function$;
