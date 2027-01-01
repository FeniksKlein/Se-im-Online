-- 01.01.2027 · Destek #4471 (cemozdogan) — Ercan: "Sohbetlere bu özellik gelsin · Toplu stok atama da gelsin"
-- 1) Otomatik üretim: her turda sıranın ilk 250 kaydına bakılıyordu; stoğu dolu ya da emri süren kayıtlar sırayı
--    sürekli doldurduğu için sonraki fabrikalara (33 firma) sıra gelmiyordu. Artık yalnız gerçekten üretecek kayıtlar
--    sıraya girer; en uzun süredir bekleyen önce işlenir.
-- 2) Ürünün günlük bütçesi bütün fabrikanın harcamasıyla karşılaştırılıyordu; ucuz ürünler hiç üretilemiyordu.
--    Artık ürün kendi harcamasıyla ölçülür. Fabrikanın toplamı için ayrı sınır var: ayarlanmadıysa ürünlere
--    yazılmış en yüksek bütçe toplam sınır sayılır (kimsenin günlük toplamı eskisinden fazla olmaz).
-- 3) eko_otomasyon_toplu: seçilen bütün ürünlerde otomatik üretimi / kendi fabrikasından tedariki tek seferde açar ya da durdurur.
-- 4) sohbet_ac / ozel_ac: sohbeti açar ve kaldığı yeri bildirir. sohbet_oku ve ozel_oku DEĞİŞMEDİ (eski sürümler onları çağırır).
-- Canlı migration: toplu_uretim_sohbet_kaldigin_20270101. Tekrar çalıştırılabilir. eko_otomasyon_tick yeniden yazılırsa
-- OTO_SIRA_20270101 ve OTO_BUTCE_20270101 işaretleri korunmalı.

create table if not exists oyun.eko_otomatik_uretim_ayar (
  sirket_id bigint primary key references oyun.sirketler(id),
  gunluk_tavan numeric not null check (gunluk_tavan between 100 and 100000000),
  guncelleme timestamptz not null default now()
);
alter table oyun.eko_otomatik_uretim_ayar enable row level security;
revoke all on oyun.eko_otomatik_uretim_ayar from public, anon, authenticated;
create index if not exists eko_uretim_emir_sirket_baslangic_idx on oyun.eko_uretim_emir (sirket_id, baslangic);

do $$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.eko_otomasyon_tick()'::regprocedure);
  if position('OTO_SIRA_20270101' in d) = 0 then
    y := replace(d, $x$  where o.aktif and (o.son_deneme is null or o.son_deneme<t-interval '1 hour')
  order by o.sirket_id,o.urun limit 250$x$, $x$  /*OTO_SIRA_20270101: yalnız üretecek olanlar sıraya girer, en çok bekleyen önce*/
  join oyun.eko_urun_katalog k0 on k0.kod=o.urun and k0.aktif and k0.grup=i.urun
  where o.aktif and (o.son_deneme is null or o.son_deneme<t-interval '1 hour')
   and not exists(select 1 from oyun.eko_uretim_emir q where q.sirket_id=o.sirket_id and q.urun=o.urun and q.tamamlandi is null)
   and coalesce((select st.adet from oyun.eko_urun_stok st where st.sirket_id=o.sirket_id and st.urun=o.urun),0)<=o.esik
  order by o.son_deneme nulls first,o.son_islem nulls first,o.sirket_id,o.urun limit 400$x$);
    if y = d then raise exception 'eko_otomasyon_tick: üretim sırası bulunamadı'; end if;
    d := y;
    y := replace(d, $x$  where o.aktif and (o.son_deneme is null or o.son_deneme<t-interval '1 hour')
  order by o.magaza_id,o.urun,o.fabrika_id limit 250$x$, $x$  where o.aktif and (o.son_deneme is null or o.son_deneme<t-interval '1 hour')
   and coalesce((select st.adet from oyun.eko_urun_stok st where st.sirket_id=o.magaza_id and st.urun=o.urun),0)<=o.esik
   and exists(select 1 from oyun.eko_urun_stok sf where sf.sirket_id=o.fabrika_id and sf.urun=o.urun and sf.adet>0)
  order by o.son_deneme nulls first,o.son_islem nulls first,o.magaza_id,o.urun,o.fabrika_id limit 400$x$);
    if y = d then raise exception 'eko_otomasyon_tick: tedarik sırası bulunamadı'; end if;
    d := y;
    y := replace(d, $x$    update oyun.eko_otomatik_kendi_tedarik set son_hata='Fabrika satis fiyati belirlenen ust limiti asti.'$x$,
      $x$    update oyun.eko_otomatik_kendi_tedarik set son_deneme=t,son_hata='Fabrika satis fiyati belirlenen ust limiti asti.'$x$);
    if y = d then raise exception 'eko_otomasyon_tick: fiyat uyarısı bulunamadı'; end if;
    d := y;
    y := replace(d, $x$   if v_tutar+v_gunluk>a.gunluk_butce then
     update oyun.eko_otomatik_uretim set son_hata='Gunluk uretim butcesi doldu.' where sirket_id=a.sirket_id and urun=a.urun;
     continue;
   end if;$x$, $x$   /*OTO_BUTCE_20270101: v_gunluk fabrikanın toplamı; ürün bütçesi yalnız o ürünün harcamasıyla ölçülür*/
   if v_tutar+v_gunluk>coalesce((select ay.gunluk_tavan from oyun.eko_otomatik_uretim_ayar ay where ay.sirket_id=a.sirket_id),
      (select max(b.gunluk_butce) from oyun.eko_otomatik_uretim b where b.sirket_id=a.sirket_id and b.aktif)) then
     update oyun.eko_otomatik_uretim set son_hata='Fabrikanın günlük toplam üretim sınırı doldu.' where sirket_id=a.sirket_id and urun=a.urun;
     continue;
   end if;
   if v_tutar+coalesce((select sum(q.toplam_maliyet) from oyun.eko_uretim_emir q where q.sirket_id=a.sirket_id and q.urun=a.urun
      and q.baslangic>=(t at time zone 'Europe/Istanbul')::date at time zone 'Europe/Istanbul'),0)>a.gunluk_butce then
     update oyun.eko_otomatik_uretim set son_hata='Bu ürünün günlük bütçesi doldu.' where sirket_id=a.sirket_id and urun=a.urun;
     continue;
   end if;$x$);
    if y = d then raise exception 'eko_otomasyon_tick: bütçe denetimi bulunamadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.eko_otomasyon_panel()'::regprocedure);
  if position('OTO_TAVAN_20270101' in d) = 0 then
    y := replace(d, $x$ 'kendi',coalesce(($x$, $x$ /*OTO_TAVAN_20270101*/ 'tavan',coalesce((select jsonb_object_agg(ay.sirket_id::text,ay.gunluk_tavan)
 from oyun.eko_otomatik_uretim_ayar ay where oyun.sirket_yonetici_mi(ay.sirket_id,u)),'{}'::jsonb),
 'kendi',coalesce(($x$);
    if y = d then raise exception 'eko_otomasyon_panel: kendi satırı bulunamadı'; end if;
    execute y;
  end if;
end $$;

-- p_tur 'uretim': {sirket, urunler[], esik, adet, tavan, aktif} · 'kendi': {sirket (mağaza), fabrika, urunler[], esik, adet, aktif}
create or replace function public.eko_otomasyon_toplu(p_tur text, p_veri jsonb)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  u uuid := auth.uid(); sid bigint; fid bigint; v_esik int; v_adet int; v_tavan numeric; v_aktif boolean; v_grup text; v_kod text[]; n int;
begin
  if u is null or not exists (select 1 from oyun.profiller where id = u and not yasakli) then raise exception 'Giriş yapmalısın.'; end if;
  if p_veri is null or jsonb_typeof(p_veri) <> 'object' or jsonb_typeof(p_veri->'urunler') is distinct from 'array'
    or jsonb_array_length(p_veri->'urunler') not between 1 and 300 then raise exception 'En az bir ürün seçmelisin.'; end if;
  sid := (p_veri->>'sirket')::bigint; fid := nullif(p_veri->>'fabrika', '')::bigint;
  v_esik := coalesce((p_veri->>'esik')::int, 0); v_adet := coalesce((p_veri->>'adet')::int, 0);
  v_tavan := coalesce((p_veri->>'tavan')::numeric, 0); v_aktif := coalesce((p_veri->>'aktif')::boolean, true);
  if sid is null or not exists (select 1 from oyun.sirketler where id = sid and aktif) or not oyun.sirket_yonetici_mi(sid, u) then
    raise exception 'Bu şirketi yönetme yetkin yok.'; end if;
  if p_tur is null or p_tur not in ('uretim', 'kendi') then raise exception 'Bilinmeyen işlem.'; end if;
  if v_aktif and (v_esik not between 0 and 5000 or v_adet not between 1 and 500) then
    raise exception 'Stok eşiği 0-5.000, adet 1-500 arasında olmalı.'; end if;

  if p_tur = 'uretim' then
    select i.urun into v_grup from oyun.eko_isletmeler i where i.sirket_id = sid and i.tur = 'fabrika';
    if v_grup is null then raise exception 'Bu şirket bir fabrika değil.'; end if;
  else
    if fid is null or fid = sid or not oyun.sirket_yonetici_mi(fid, u)
      or not exists (select 1 from oyun.sirketler where id = fid and aktif)
      or not exists (select 1 from oyun.eko_isletmeler where sirket_id = sid and tur = 'magaza') then
      raise exception 'Her iki şirketi de yönetmeli ve uygun bir fabrika seçmelisin.'; end if;
    select i.urun into v_grup from oyun.eko_isletmeler i where i.sirket_id = fid and i.tur = 'fabrika';
    if v_grup is null then raise exception 'Seçtiğin şirket bir fabrika değil.'; end if;
  end if;
  select array_agg(k.kod order by k.kod) into v_kod from oyun.eko_urun_katalog k
   where k.aktif and k.grup = v_grup and k.kod in (select jsonb_array_elements_text(p_veri->'urunler'));
  if v_kod is null then raise exception 'Bu fabrikanın üretebildiği bir ürün seçmelisin.'; end if;

  if p_tur = 'uretim' then
    if not v_aktif then
      update oyun.eko_otomatik_uretim set aktif = false, guncelleme = now() where sirket_id = sid and urun = any(v_kod) and aktif;
      get diagnostics n = row_count;
      return jsonb_build_object('aktif', false, 'adet', n);
    end if;
    if not v_tavan between 100 and 100000000 then raise exception 'Günlük toplam harcama sınırı 100 ile 100.000.000 ₺ arasında olmalı.'; end if;
    insert into oyun.eko_otomatik_uretim_ayar (sirket_id, gunluk_tavan) values (sid, v_tavan)
      on conflict (sirket_id) do update set gunluk_tavan = excluded.gunluk_tavan, guncelleme = now();
    insert into oyun.eko_otomatik_uretim (sirket_id, urun, esik, miktar, gunluk_butce, aktif, son_deneme, son_hata)
      select sid, x, v_esik, v_adet, v_tavan, true, null, null from unnest(v_kod) x
      on conflict (sirket_id, urun) do update set esik = excluded.esik, miktar = excluded.miktar,
        gunluk_butce = excluded.gunluk_butce, aktif = true, son_hata = null, guncelleme = now();
    get diagnostics n = row_count;
    return jsonb_build_object('aktif', true, 'adet', n);
  end if;

  if not v_aktif then
    update oyun.eko_otomatik_kendi_tedarik set aktif = false, guncelleme = now()
     where magaza_id = sid and fabrika_id = fid and urun = any(v_kod) and aktif;
    get diagnostics n = row_count;
    return jsonb_build_object('aktif', false, 'adet', n);
  end if;
  insert into oyun.eko_otomatik_kendi_tedarik (magaza_id, fabrika_id, urun, esik, miktar, azami_birim_fiyat, aktif, son_deneme, son_hata)
    select sid, fid, k.kod, v_esik, v_adet,
           greatest(k.maliyet, least(k.onerilen_satis * 3, greatest(coalesce(st.satis_fiyati, 0), round(k.onerilen_satis * 0.9)))), true, null, null
      from oyun.eko_urun_katalog k left join oyun.eko_urun_stok st on st.sirket_id = fid and st.urun = k.kod
     where k.kod = any(v_kod)
    on conflict (magaza_id, fabrika_id, urun) do update set esik = excluded.esik, miktar = excluded.miktar,
      azami_birim_fiyat = excluded.azami_birim_fiyat, aktif = true, son_hata = null, guncelleme = now();
  get diagnostics n = row_count;
  return jsonb_build_object('aktif', true, 'adet', n);
end $$;
revoke all on function public.eko_otomasyon_toplu(text, jsonb) from public, anon;
grant execute on function public.eko_otomasyon_toplu(text, jsonb) to authenticated, service_role;

-- Sohbet kanalını açar; okunmamışların başına kadar (en çok 200 mesaj) tek istekte getirir.
-- p_kal: oyuncunun yarıda bıraktığı son mesaj (telefonda tutulur); okundu işaretinden eskiyse oradan başlar.
create or replace function public.sohbet_ac(p_kanal text, p_kal bigint default null)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim(); k text; v_son bigint; v_ilk bigint; v_say int := 0; v_eng uuid[];
        r jsonb; l jsonb; e jsonb; i int := 0; t timestamptz := oyun.simdi();
begin
  k := oyun.kanal_coz(p, p_kanal);
  if k is not null then
    select o.son_id into v_son from oyun.kanal_okuma o where o.user_id = p.id and o.kanal = k;
    if v_son is not null then
      v_son := greatest(least(v_son, p_kal), oyun.sozcu_yonetim_alt(p.id, k));
      v_eng := array(select g.engellenen from oyun.engellemeler g where g.engelleyen = p.id);
      select min(q.id), count(*) into v_ilk, v_say from (
        select m.id from oyun.mesajlar m
         where m.kanal = k and m.id > v_son and not m.gizli and m.zaman <= t and m.user_id is distinct from p.id
           and (m.gorevli or coalesce(m.user_id <> all (v_eng), true))
         order by m.id limit 201) q;
    end if;
  end if;
  r := public.sohbet_oku(p_kanal, null, null);
  l := coalesce(r->'mesajlar', '[]'::jsonb);
  while v_ilk is not null and i < 4 and jsonb_array_length(l) > 0 and (l->0->>'id')::bigint > v_ilk loop
    e := public.sohbet_oku(p_kanal, (l->0->>'id')::bigint, null)->'mesajlar';
    exit when e is null or jsonb_array_length(e) = 0;
    l := e || l; i := i + 1;
  end loop;
  return r || jsonb_build_object('mesajlar', l, 'kaldigin', jsonb_build_object('ilk', v_ilk, 'say', v_say));
end $$;
revoke all on function public.sohbet_ac(text, bigint) from public, anon;
grant execute on function public.sohbet_ac(text, bigint) to authenticated, service_role;

create or replace function public.ozel_ac(p_kad text)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; v_ilk bigint; v_say int;
begin
  h := oyun.profil_bul(p_kad);
  select min(o.id), count(*) into v_ilk, v_say from oyun.ozel o
   where o.alici = p.id and o.gonderen = h.id and not o.okundu and not o.gizli and not o.alici_sildi;
  return public.ozel_oku(p_kad, null) || jsonb_build_object('kaldigin', jsonb_build_object('ilk', v_ilk, 'say', v_say));
end $$;
revoke all on function public.ozel_ac(text) from public, anon;
grant execute on function public.ozel_ac(text) to authenticated, service_role;

-- Sohbet açmak "oyuncu işlem yaptı" sayılmaz (hazır yanıtları geçersiz kılmasın)
insert into oyun.kalkan2_okuma (ad, kaynak) values ('sohbet_ac', 'elle'), ('ozel_ac', 'elle') on conflict (ad) do nothing;
notify pgrst, 'reload schema';
