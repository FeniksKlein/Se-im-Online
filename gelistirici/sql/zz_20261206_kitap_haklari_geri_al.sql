-- =====================================================================
--  06.12.2026 · 2026.12.06-2  YAYIMLANMIŞ KİTABIN HAKLARINI GERİ ALMA (baskı tükenince)
--  Oyuncu önerisi (Ercan iletti): "Yayınevi değiştirme yazar için olmalı; art niyetli yayınevi yazarın
--  kitabını 10 tane basıp bırakabilir." Karar (Ercan): "Baskı tükenince".
--  Kural:
--    · Yayımlanmış kitabın stoku TÜKENDİ ve yayınevi 72 saat içinde yeni baskı yapmadıysa yazar
--      "Haklarını geri al" ile kitabını alır. Yayınevi kapandıysa ya da oyun yönetimi kararıyla durdurulduysa hemen alır.
--    · Stok bitince yayınevine ve yazara bildirim gider (yayınevine: 72 saatte yeni baskı yapmazsan yazar alabilir).
--      Yeni baskı yapılınca sayaç sıfırlanır.
--    · Geri alınan kitap vitrinden kalkar (durum reddedildi, ret_kod 'haklar_geri'); yazar mevcut "Başka yayınevine gönder"
--      akışıyla kitabı yeni yayınevine sunar. Satış geçmişi, satın alanların kitaplığı ve okuma hakkı kalır.
--    · Yayımlanmamış kitapta yayınevi değiştirme 25.11.2026'dan beri var (zz_20261125_kitap_yayinevi_degistir.sql).
--  Açılışta stoku zaten bitmiş kitaplar için 72 saat bu güncellemeden itibaren başlar (yayınevlerine haber verilir).
-- =====================================================================

alter table oyun.uc_kitap add column if not exists stok_bitti timestamptz;

create or replace function oyun.uc_kitap_stok_bitti_tg()
 returns trigger language plpgsql security definer set search_path to ''
as $function$
declare t timestamptz := oyun.simdi();
begin
  if new.stok > 0 then
    new.stok_bitti := null;
  elsif new.durum = 'yayinda' and (tg_op = 'INSERT' or old.stok > 0) then
    new.stok_bitti := t;
    begin
      perform oyun.kitap_yayinevi_bildir(new.yayinevi, '📦 «' || new.baslik || '» kitabının stoku tükendi. ' ||
        to_char((t + interval '72 hours') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') ||
        ' saatine kadar yeni baskı yapmazsan yazar kitabının haklarını geri alıp başka yayınevine götürebilir.');
      perform oyun.bildir(new.yazar, '📦 «' || new.baslik || '» kitabının stoku tükendi. Yayınevi ' ||
        to_char((t + interval '72 hours') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') ||
        ' saatine kadar yeni baskı yapmazsa Kitap ve yayınevi ekranından haklarını geri alıp başka yayınevine götürebilirsin.', t);
    exception when others then null;  -- bildirim satışı asla engellemez
    end;
  end if;
  return new;
end $function$;

drop trigger if exists uc_kitap_stok_bitti on oyun.uc_kitap;
create trigger uc_kitap_stok_bitti before insert or update of stok on oyun.uc_kitap
  for each row execute function oyun.uc_kitap_stok_bitti_tg();

-- Hakları geri alma durumu (tek yer): {uygun, zaman, neden}
create or replace function oyun.kitap_geri_alma_durum(k oyun.uc_kitap)
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare t timestamptz := oyun.simdi(); s oyun.sirketler; dur bigint; z timestamptz;
begin
  if k.id is null or k.durum <> 'yayinda' then return null; end if;
  select * into s from oyun.sirketler where id = k.yayinevi;
  if s.id is null or not s.aktif then
    return jsonb_build_object('uygun', true, 'neden', 'Yayınevi kapandı; kitabının haklarını hemen geri alabilirsin.');
  end if;
  if to_regprocedure('oyun.kurum_durdurma_aktif(text,bigint)') is not null then
    execute 'select (oyun.kurum_durdurma_aktif($1, $2)).id' into dur using 'sirket', s.id;
    if dur is not null then
      return jsonb_build_object('uygun', true, 'neden', 'Yayınevinin faaliyetleri oyun yönetimi kararıyla durduruldu; haklarını hemen geri alabilirsin.');
    end if;
  end if;
  if k.stok > 0 or k.stok_bitti is null then
    return jsonb_build_object('uygun', false, 'neden', 'Kitabın hakları yalnız baskı tükendikten sonra, yayınevi 72 saat içinde yeni baskı yapmazsa geri alınabilir.');
  end if;
  z := k.stok_bitti + interval '72 hours';
  if t >= z then
    return jsonb_build_object('uygun', true, 'zaman', z, 'neden', 'Baskı tükendi ve yayınevi 72 saattir yeni baskı yapmadı.');
  end if;
  return jsonb_build_object('uygun', false, 'zaman', z, 'neden',
    'Baskı tükendi. Yayınevi ' || to_char(z at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || ' saatine kadar yeni baskı yapmazsa haklarını geri alabilirsin.');
end $function$;

-- uc_kitap_islem: 'haklari_geri_al' (yerinde yama)
do $$
declare d text := pg_get_functiondef('public.uc_kitap_islem(text,bigint,jsonb)'::regprocedure);
begin
  if position('/* HAKLARI_GERI_AL */' in d) > 0 then return; end if;
  if position('r record; n int;' in d) = 0 or position('  -- Yazar: aynı kitabı başka bir yayınevine de gönder' in d) = 0 then
    raise exception 'uc_kitap_islem yama yeri bulunamadı';
  end if;
  d := replace(d, 'r record; n int;', 'r record; n int; gd jsonb;');
  d := replace(d, '  -- Yazar: aynı kitabı başka bir yayınevine de gönder', $b$  /* HAKLARI_GERI_AL */
  -- Yazar: baskı tükenip yayınevi 72 saatte yeni baskı yapmadıysa (ya da yayınevi kapandıysa) haklarını geri alır
  if p_islem = 'haklari_geri_al' then
    if k.yazar <> u then raise exception 'Kitabın haklarını yalnızca yazarı geri alabilir'; end if;
    if k.durum <> 'yayinda' then raise exception 'Yalnız yayımlanmış kitabın hakları geri alınır'; end if;
    gd := oyun.kitap_geri_alma_durum(k);
    if gd is null or not coalesce((gd->>'uygun')::boolean, false) then raise exception '%', coalesce(gd->>'neden', 'Kitabın hakları şu an geri alınamaz'); end if;
    update oyun.uc_kitap set durum = 'reddedildi', karar = t, ret_kod = 'haklar_geri', ret_gerekce = null, stok = 0 where id = k.id;
    select ad into title from oyun.sirketler where id = k.yayinevi;
    perform oyun.kitap_yayinevi_bildir(k.yayinevi, '📚 «' || k.baslik || '» kitabının yazarı, baskı tükendiği hâlde yeni baskı yapılmadığı için haklarını ' ||
      coalesce(title || ' yayınevinden', 'yayınevinden') || ' geri aldı. Kitap vitrinden kalktı.');
    perform oyun.bildir(u, '📚 «' || k.baslik || '» kitabının hakları artık sende. Kitap ve yayınevi ekranından başka bir yayınevine gönderebilirsin.', t);
    return jsonb_build_object('durum', 'reddedildi', 'ret_kod', 'haklar_geri');
  end if;

  -- Yazar: aynı kitabı başka bir yayınevine de gönder$b$);
  execute d;
end $$;

-- uc_kitap_panel: yazarın yayımlanmış kitabında 'geri_alma' {uygun, zaman, neden} (yerinde yama)
do $$
declare d text := pg_get_functiondef('public.uc_kitap_panel()'::regprocedure);
begin
  if position('/* HAKLARI_GERI_AL */' in d) > 0 then return; end if;
  if position($a$'eser',coalesce(k.eser,k.id),$a$ in d) = 0 then raise exception 'uc_kitap_panel yama yeri bulunamadı'; end if;
  d := replace(d, $a$'eser',coalesce(k.eser,k.id),$a$,
    $a$'eser',coalesce(k.eser,k.id), /* HAKLARI_GERI_AL */ 'geri_alma',case when k.yazar=u and k.durum='yayinda' then oyun.kitap_geri_alma_durum(k) end,$a$);
  execute d;
end $$;

-- Stoku zaten bitmiş yayımlanmış kitaplar: 72 saat bugünden başlar; her yayınevine TEK özet bildirim
do $$
declare r record; t timestamptz := oyun.simdi();
begin
  update oyun.uc_kitap set stok_bitti = t where durum = 'yayinda' and stok <= 0 and stok_bitti is null;
  for r in select yayinevi, count(*) n from oyun.uc_kitap where durum = 'yayinda' and stok <= 0 and stok_bitti = t group by yayinevi loop
    begin
      perform oyun.kitap_yayinevi_bildir(r.yayinevi, '📦 Yayınevinde stoku tükenmiş ' || r.n || ' kitap var. Yeni kural: ' ||
        to_char((t + interval '72 hours') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') ||
        ' saatine kadar yeni baskı yapılmayan kitapların yazarları haklarını geri alıp başka yayınevine götürebilir. Liste: Kitaplar › Yayınevim › Stoğu biten.');
    exception when others then null;
    end;
  end loop;
end $$;
