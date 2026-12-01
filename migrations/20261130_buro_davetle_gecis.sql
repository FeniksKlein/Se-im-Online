create or replace function oyun.hukuk_buro_eski_birak(p_avukat uuid, p_yeni bigint)
returns void language plpgsql security definer set search_path to '' as $$
declare r record; t timestamptz := oyun.simdi(); yeni_ad text;
begin
  select ad into yeni_ad from oyun.hukuk_burolari where id = p_yeni;
  for r in select u.buro_id, b.ad, b.kurucu from oyun.hukuk_buro_uyeleri u join oyun.hukuk_burolari b on b.id = u.buro_id
           where u.avukat_id = p_avukat and u.durum = 'aktif' and u.buro_id <> p_yeni loop
    update oyun.hukuk_buro_uyeleri set durum = 'ayrildi', tarih = now() where buro_id = r.buro_id and avukat_id = p_avukat;
    update oyun.hukuk_gorevlendirme g set durum = 'iptal', karar_at = t from oyun.hukuk_danismanlik s
     where s.id = g.sozlesme_id and s.buro_id = r.buro_id and g.avukat_id = p_avukat and g.durum in ('avukat_bekliyor','muvekkil_bekliyor');
    if r.kurucu is not null and r.kurucu <> p_avukat then
      perform oyun.bildir(r.kurucu, format('Av. %s bürondan ayrılıp %s bürosuna geçti. Süren davaları ve önceki sözleşmeleri etkilenmez.',
        (select coalesce(nullif(ad_soyad,''), kad) from oyun.profiller where id = p_avukat), coalesce(yeni_ad,'başka bir hukuk')), t);
    end if;
  end loop;
end $$;
revoke all on function oyun.hukuk_buro_eski_birak(uuid, bigint) from public, anon, authenticated;

create or replace function public.avukat_buro_davet(p_buro bigint, p_kad text)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim(); u uuid; baska boolean;
begin
 if not exists(select 1 from oyun.hukuk_burolari where id=p_buro and kurucu=p.id and aktif) then raise exception 'Büro sahibi değilsiniz.'; end if;
 select id into u from oyun.profiller where lower(kad)=lower(trim(p_kad)) and not yasakli;
 if u is null or not oyun.avukat_mi(u) or u=p.id then raise exception 'Davet edilecek ruhsatlı avukat bulunamadı.'; end if;
 if exists(select 1 from oyun.hukuk_buro_uyeleri where buro_id=p_buro and avukat_id=u and durum='aktif') then raise exception 'Bu avukat zaten büronda çalışıyor.'; end if;
 if exists(select 1 from oyun.hukuk_burolari where kurucu=u and aktif) then raise exception 'Bu avukat kendi bürosunun sahibi; önce kendi bürosunu kapatması gerekir.'; end if;
 baska := exists(select 1 from oyun.hukuk_buro_uyeleri where avukat_id=u and durum='aktif');
 insert into oyun.hukuk_buro_uyeleri(buro_id,avukat_id,durum) values(p_buro,u,'davet') on conflict(buro_id,avukat_id) do update set durum='davet',tarih=now();
 perform oyun.bildir(u, case when baska
   then 'Bir hukuk bürosundan çalışma daveti aldın. Kabul edersen mevcut bürondan otomatik ayrılıp yeni büroya geçersin (ruhsatın ve süren davaların etkilenmez). Adliye › Avukatlık ekranından cevaplayabilirsin.'
   else 'Bir hukuk bürosundan çalışma daveti aldın. Adliye › Avukatlık ekranından cevaplayabilirsin.' end, oyun.simdi());
 return jsonb_build_object('tamam',true,'gecis',baska);
end $function$;

create or replace function public.avukat_buro_davet_cevap(p_buro bigint, p_kabul boolean)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim();
begin
 if not exists(select 1 from oyun.hukuk_buro_uyeleri where buro_id=p_buro and avukat_id=p.id and durum='davet') then raise exception 'Bekleyen davet yok.'; end if;
 if p_kabul then
   if not oyun.avukat_mi(p.id) then raise exception 'Daveti kabul etmek için ruhsatın aktif olmalı.'; end if;
   if not exists(select 1 from oyun.hukuk_burolari where id=p_buro and aktif) then raise exception 'Bu büro artık faal değil.'; end if;
   if exists(select 1 from oyun.hukuk_burolari where kurucu=p.id and aktif) then raise exception 'Kendi büronun sahibisin; başka büroya geçmek için önce büronu kapatmalısın.'; end if;
   perform oyun.hukuk_buro_eski_birak(p.id, p_buro);
 end if;
 update oyun.hukuk_buro_uyeleri set durum=case when p_kabul then 'aktif' else 'ayrildi' end,tarih=now() where buro_id=p_buro and avukat_id=p.id;
 return jsonb_build_object('tamam',true);
end $function$;

create or replace function public.avukat_buro_ayril()
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim();
begin
 if exists(select 1 from oyun.hukuk_burolari where kurucu=p.id and aktif) then raise exception 'Kurucu aktif bürodan ayrılamaz; önce büroyu kapatmalı.'; end if;
 perform oyun.hukuk_buro_eski_birak(p.id, 0);
 return jsonb_build_object('tamam',true);
end $function$;

create or replace function public.avukat_buro_ac(p_ad text, p_il smallint)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller:=oyun.profilim(); bid bigint;
begin
 if not oyun.avukat_mi(p.id) then raise exception 'Hukuk bürosunu yalnız ruhsatlı avukat açabilir.'; end if;
 if char_length(trim(coalesce(p_ad,''))) not between 4 and 90 then raise exception 'Büro adı 4-90 karakter olmalı.'; end if;
 if not exists(select 1 from oyun.iller where id=p_il) then raise exception 'İl bulunamadı.'; end if;
 if exists(select 1 from oyun.hukuk_burolari where kurucu=p.id and aktif) then raise exception 'Zaten aktif bir hukuk büron var.'; end if;
 perform oyun.para_islem(p.id,-(select ha.buro_kurulus_ucret from oyun.hukuk_ayar ha where ha.id=1),'adliye','Hukuk burosu kurulus gideri',oyun.simdi()); /* hukuk_buro */
 insert into oyun.hukuk_burolari(ad,sehir,kurucu) values(trim(p_ad),p_il,p.id) returning id into bid;
 perform oyun.hukuk_buro_eski_birak(p.id, bid);
 insert into oyun.hukuk_buro_uyeleri(buro_id,avukat_id,durum) values(bid,p.id,'aktif');
 return jsonb_build_object('id',bid,'tamam',true);
end $function$;
