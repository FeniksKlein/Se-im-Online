-- Araba ve plaka sınaması için ek taklitler (carsi_kur.sh kurulumunun üstüne). Tablolar canlıdaki tanımların sadeleşmiş kopyasıdır.
create schema if not exists oyun_yonetim;
create table if not exists oyun_yonetim.fonksiyon_yedek(ad text, tanim text, at timestamptz);
create or replace function oyun_yonetim.yama(p_fn text, p_eski text, p_yeni text) returns void language plpgsql set search_path to '' as $f$
declare d text := pg_get_functiondef(p_fn::regprocedure); n int;
begin if position(p_yeni in d) > 0 then return; end if; n := (length(d) - length(replace(d, p_eski, ''))) / length(p_eski); if n <> 1 then raise exception '% içinde aranan yer % kez bulundu: %', p_fn, n, left(p_eski, 70); end if; execute replace(d, p_eski, p_yeni); end $f$;
create table if not exists oyun.paketler(urun_id text primary key, ad text, hak text, aciklama text, miktar numeric default 0, sira int, tur text, gun int default 0, fiyat text, etiket text, aktif boolean default true);
insert into oyun.paketler(urun_id,ad,hak,aciklama) values('secimonline.vanity_plate','Özel Plaka','plaka',''),('secimonline.vanity_plate_elite','Özel Plaka · Seçkin','plaka_seckin','') on conflict do nothing;
create table if not exists oyun.oyuncu_hak(user_id uuid, hak text, kaynak text, aktif boolean not null default true, zaman timestamptz, primary key(user_id,hak));
create table if not exists oyun.magaza_jeton(user_id uuid, kod text, adet int not null default 0, primary key(user_id,kod));
create table if not exists oyun.m2_plaka(user_id uuid primary key references oyun.profiller(id) on delete cascade, il smallint not null, harf text not null, rakam text not null, metin text not null, secildi boolean not null default false, zaman timestamptz not null);
create unique index if not exists m2_plaka_tekil on oyun.m2_plaka(il, harf, (rakam::integer));
create table if not exists oyun.makam_t(u uuid primary key, cb boolean not null default false);
create or replace function oyun.hak_var(u uuid, p_hak text) returns boolean language sql stable set search_path='' as $$ select exists(select 1 from oyun.oyuncu_hak where user_id=u and hak=p_hak and aktif) $$;
create or replace function oyun.m2_makamda(u uuid) returns boolean language sql stable set search_path='' as $$ select exists(select 1 from oyun.makam_t m where m.u=$1) $$;
create or replace function oyun.cb_kim() returns uuid language sql stable set search_path='' as $$ select m.u from oyun.makam_t m where m.cb limit 1 $$;
create or replace function oyun.m2_ascii(s text) returns text language sql immutable set search_path='' as $$ select upper(translate(coalesce(s,''),'çğıöşüÇĞİÖŞÜâîûÂÎÛ','cgiosuCGIOSUaiuAIU')) $$;
create or replace function oyun.m2_plaka_yasak(h text) returns boolean language sql immutable set search_path='' as $$ select h=any(array['A','AA','CC','CD','CV','CR','CA','PKK','MIT','AK','SS']) $$;
create or replace function oyun.kufurlu(t text) returns boolean language sql immutable as $$ select false $$;
create or replace function oyun.bolucu(t text) returns boolean language sql immutable as $$ select false $$;
create or replace function oyun.m2_jeton_harca(u uuid, k text) returns boolean language plpgsql set search_path='' as $$ begin update oyun.magaza_jeton set adet=adet-1 where user_id=u and kod=k and adet>0; return found; end $$;
create or replace function oyun.m2_plaka_ver(u uuid, t timestamptz) returns void language sql as $$ select $$;
create or replace function oyun.m2_uygula(u uuid, pk oyun.paketler, isaret integer, t timestamptz) returns numeric language plpgsql set search_path to 'oyun','public','pg_temp' as $$
begin
  if isaret > 0 then
    if pk.urun_id = 'yok' then return 0;
    elsif pk.hak in ('plaka', 'plaka_seckin') then
      perform oyun.m2_plaka_ver(u, t);
    end if;
    return 0;
  end if;
  if pk.urun_id = 'secimonline.politics_card_365d' then
    update oyun.magaza_hesap set yillik_bitis = yillik_bitis - interval '365 days' where user_id = u and yillik_bitis is not null;
  elsif pk.hak in ('plaka', 'plaka_seckin') then
    if not oyun.hak_var(u, 'plaka') and not oyun.hak_var(u, 'plaka_seckin') then
      delete from oyun.m2_plaka where user_id = u;
    end if;
  end if;
  return 0;
end $$;
create or replace function oyun.magaza_rozetler_asil() returns jsonb language sql stable security definer set search_path to 'oyun','public','pg_temp' as $$
  select coalesce(jsonb_object_agg(pr.kad, r.rozet),'{}') from (select user_id, string_agg(rozet, ',' order by rozet) rozet from (
          select pl.user_id, 'p:' || pl.metin rozet from oyun.m2_plaka pl where oyun.hak_var(pl.user_id,'plaka') or oyun.hak_var(pl.user_id,'plaka_seckin')
          union all
          select pl.user_id, 'pm' from oyun.m2_plaka pl where oyun.m2_makamda(pl.user_id)
          union all
          select c.u, 'cbp' from (select oyun.cb_kim() u) c where c.u is not null
        ) x group by user_id) r join oyun.profiller pr on pr.id=r.user_id
$$;
create or replace function oyun.m2_magaza_ek(u uuid) returns jsonb language plpgsql stable set search_path to 'oyun','public','pg_temp' as $$ declare pl oyun.m2_plaka;
begin select * into pl from oyun.m2_plaka where user_id=u; return jsonb_build_object('metin', pl.metin, 'secildi', pl.secildi, 'makam', oyun.m2_makamda(u), 'seckin_hak', oyun.hak_var(u, 'plaka_seckin'), 'x', 1); end $$;
create or replace function public.odeme_isle(p_olay jsonb) returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $$ declare f text := p_olay->>'f'; h text := p_olay->>'h'; t timestamptz := now();
begin
            insert into oyun.oyuncu_hak(user_id, hak, kaynak, aktif, zaman) select h::uuid, x.hak, 'transfer', true, t from oyun.oyuncu_hak x where x.user_id = f::uuid and x.aktif and x.kaynak <> 'yonetici' on conflict (user_id, hak) do update set aktif = true, kaynak = 'transfer', zaman = t;
            update oyun.oyuncu_hak set aktif = false, zaman = t where user_id = f::uuid and aktif and kaynak <> 'yonetici';
  return '{}'; end $$;
create table if not exists oyun.muzayede_kategori(kod text primary key, ad text not null);insert into oyun.muzayede_kategori values('otomobil','Klasik otomobiller') on conflict do nothing;
create table if not exists oyun.muzayede_katalog(kod text primary key, ad text not null, kategori text not null references oyun.muzayede_kategori(kod), seri text not null, nadirlik text not null, taban numeric not null, adet int not null check(adet between 1 and 10), motif text not null, renk text not null, donem text, aciklama text not null);
create table if not exists oyun.muzayede_eserler(id bigserial primary key, katalog text not null references oyun.muzayede_katalog(kod), no int not null, kondisyon numeric not null default 1, sahip uuid references oyun.profiller(id) on delete set null, durum text not null default 'havuz', alis_bedeli numeric, alis_zaman timestamptz, olusturma timestamptz not null default now());
create table if not exists oyun.kalkan2_okuma(ad text primary key, kaynak text);
create or replace function public.plaka_kaydet_sinama(u uuid, p_il int, p_harf text, p_rakam text) returns void language sql as $$ insert into oyun.m2_plaka(user_id,il,harf,rakam,metin,secildi,zaman) values(u,p_il,p_harf,p_rakam,lpad(p_il::text,2,'0')||' '||p_harf||' '||p_rakam,true,now()) on conflict(user_id) do update set il=excluded.il,harf=excluded.harf,rakam=excluded.rakam,metin=excluded.metin,secildi=true $$;
