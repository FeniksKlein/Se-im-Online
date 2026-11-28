-- 28.11.2026 — MASAK DÜZENİ
-- 1) MASAK yalnız Finans Masası + kurucu: "yedek masa" kuralı ekonomi / mali_dondur yetkisini artık hiçbir masaya açmaz.
-- 2) Karar güvenliği: hız freni (dakikada 6 karar), inceleme kilidi, karar geçmişi, kurucuya "kararı geri al" (iadeli).
-- 3) İstihbarat: oyuncu risk puanı, en riskli oyuncular, para izi (3 halka), para ağları (birbirine para döndüren gruplar).
-- zz_20261128_masak_kapsam.sql'den SONRA gelir. Oyuncu verisi değiştirilmez.

-- ---------------------------------------------------------------- 1) Yedek masa MASAK'ı açamaz
create or replace function oyun.mod_yedek_yetkiler(u uuid)
returns text[] language sql stable set search_path to '' as $function$
  select coalesce((select array(select x from unnest(b.yetkiler) x where x not in ('ekonomi', 'mali_dondur'))
                     from oyun.mod_birim_tanim() b
                    where b.kod = oyun.mod_yedek_birim(u) and oyun.mod_yedek_acik(b.kod)), '{}'::text[])
$function$;

-- ---------------------------------------------------------------- 2) Karar geçmişi, inceleme kilidi
alter table oyun.masak add column if not exists inceleyen uuid;
alter table oyun.masak add column if not exists inceleme_zaman timestamptz;
create table if not exists oyun.masak_gecmis (
  id bigint generated always as identity primary key,
  masak_id bigint not null, islem text not null, yapan uuid, zaman timestamptz not null default now(), ayrinti jsonb);
create index if not exists masak_gecmis_kayit on oyun.masak_gecmis (masak_id, zaman desc);
create index if not exists masak_gecmis_yapan on oyun.masak_gecmis (yapan, zaman desc);
alter table oyun.masak_gecmis enable row level security;
revoke all on oyun.masak_gecmis from anon, authenticated;

-- admin_masak_karar'a hız freni + inceleme kilidi + geçmiş kaydı (işaretli yama; tekrar çalıştırılabilir)
do $$
declare d text; a1 text := '  if p_karar <> ''temiz'' and char_length(coalesce(btrim(p_not), '''')) < 10 then';
        a2 text := '  perform oyun.mod_log(p, ''masak_'' || p_karar, oyun.kad(m.user_id)';
begin
  d := pg_get_functiondef('public.admin_masak_karar(bigint,text,numeric,text)'::regprocedure);
  if position('/*duzen1*/' in d) > 0 then return; end if;
  if position(a1 in d) = 0 or position(a2 in d) = 0 then raise exception 'admin_masak_karar yama noktası bulunamadı'; end if;
  d := replace(d, a1, '  /*duzen1*/ if not coalesce(p.yonetici, false) then
    if (select count(*) from oyun.masak_gecmis g where g.yapan = p.id and g.islem like ''karar_%'' and g.zaman > t - interval ''60 seconds'') >= 6 then
      raise exception ''Çok hızlı karar veriyorsun. Her dosyayı inceleyerek ilerle: dakikada en çok 6 karar.'';
    end if;
    if m.inceleyen is not null and m.inceleyen <> p.id and m.inceleme_zaman > t - interval ''30 minutes'' then
      raise exception ''Bu dosyayı şu an % inceliyor. 30 dakika içinde karar vermezse dosya yeniden herkese açılır.'', oyun.kad(m.inceleyen);
    end if;
  end if;
' || a1);
  d := replace(d, a2, '  /*duzen2*/ insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman, ayrinti)
    values (m.id, ''karar_'' || p_karar, p.id, t, jsonb_build_object(''tutar'', nullif(v_top, 0), ''banka'', nullif(v_bn, 0), ''not'', v_not));
' || a2);
  execute d;
end $$;

create or replace function public.masak_ustlen(p_id bigint, p_birak boolean default false)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); m oyun.masak; t timestamptz := oyun.simdi();
begin
  select * into m from oyun.masak where id = p_id for update;
  if m.id is null then raise exception 'Kayıt bulunamadı.'; end if;
  if m.durum <> 'yeni' then raise exception 'Bu dosya zaten sonuçlandı.'; end if;
  if not coalesce(p.yonetici, false) and (m.user_id = p.id or m.karsi_id = p.id) then raise exception 'Bu dosya seninle ilgili; başka bir görevli incelemeli.'; end if;
  if coalesce(p_birak, false) then
    if m.inceleyen is distinct from p.id and not coalesce(p.yonetici, false) then raise exception 'Bu dosya sende değil.'; end if;
    update oyun.masak set inceleyen = null, inceleme_zaman = null where id = m.id;
    insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman) values (m.id, 'birak', p.id, t);
  else
    if m.inceleyen is not null and m.inceleyen <> p.id and m.inceleme_zaman > t - interval '30 minutes' and not coalesce(p.yonetici, false) then
      raise exception 'Bu dosyayı şu an % inceliyor.', oyun.kad(m.inceleyen);
    end if;
    update oyun.masak set inceleyen = p.id, inceleme_zaman = t where id = m.id;
    insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman) values (m.id, 'ustlen', p.id, t);
  end if;
  return jsonb_build_object('tamam', true);
end $function$;

-- Kurucu: verilmiş kararı geri alır (el koyma iade edilir), dosya yeniden açılır ya da temiz kapanır
create or replace function public.masak_geri_al(p_id bigint, p_not text, p_sonuc text default 'yeni')
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yonetici_zorunlu(); m oyun.masak; t timestamptz := oyun.simdi(); g text := btrim(coalesce(p_not, ''));
        v_bn numeric; v_cz numeric;
begin
  select * into m from oyun.masak where id = p_id for update;
  if m.id is null then raise exception 'Kayıt bulunamadı.'; end if;
  if m.durum = 'yeni' then raise exception 'Bu dosyada henüz karar yok.'; end if;
  if p_sonuc not in ('yeni', 'temiz') then raise exception 'Sonuç yeni ya da temiz olmalı.'; end if;
  if char_length(g) < 10 then raise exception 'Geri alma nedenini en az 10 karakterle yaz.'; end if;
  if m.durum = 'el_koyuldu' and coalesce(m.el_koyulan, 0) > 0 and m.user_id is not null then
    v_bn := least(coalesce(m.banka_el_koyulan, 0), m.el_koyulan); v_cz := m.el_koyulan - v_bn;
    if v_cz > 0 then perform oyun.para_islem(m.user_id, v_cz, 'iade', 'MASAK el koyma kararı kaldırıldı: iade', t); end if;
    if v_bn > 0 then
      update oyun.banka_musteri set vadesiz = vadesiz + v_bn where user_id = m.user_id;
      if found then perform oyun.banka_kayit(m.user_id, 'vadesiz', v_bn, 'MASAK el koyma kararı kaldırıldı: iade', t);
      else perform oyun.para_islem(m.user_id, v_bn, 'iade', 'MASAK el koyma kararı kaldırıldı: iade', t); end if;
    end if;
    update oyun.ulke set hazine = greatest(0, hazine - m.el_koyulan / coalesce(oyun.pazar_tl_milyar(), 1000000)) where id = 1;
    perform oyun.bildir(m.user_id, format('MASAK: %s ₺ tutarındaki el koyma kararı oyun yönetimince kaldırıldı ve paranız iade edildi.', oyun.tl(m.el_koyulan)), t);
  end if;
  insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman, ayrinti)
    values (m.id, 'geri_al', p.id, t, jsonb_build_object('onceki_durum', m.durum, 'onceki_karar_veren', oyun.kad(m.karar_veren), 'onceki_not', m.karar_not,
            'iade', m.el_koyulan, 'not', g, 'sonuc', p_sonuc));
  update oyun.masak set durum = p_sonuc, karar_veren = case when p_sonuc = 'temiz' then p.id end, karar_zaman = case when p_sonuc = 'temiz' then t end,
    karar_not = case when p_sonuc = 'temiz' then left('Kurucu kararı geri aldı: ' || g, 300) end,
    el_koyulan = null, banka_el_koyulan = null, inceleyen = null, inceleme_zaman = null where id = m.id;
  perform oyun.mod_log(p, 'masak_geri_al', oyun.kad(m.user_id), format('#%s %s → %s · %s', m.id, m.durum, p_sonuc, left(g, 200)));
  return jsonb_build_object('tamam', true, 'iade', coalesce(m.el_koyulan, 0));
end $function$;

-- ---------------------------------------------------------------- 3) Risk puanı (0-100)
create or replace function oyun.masak_risk(u uuid)
returns jsonb language plpgsql stable security definer set search_path to '' as $function$
declare t timestamptz := oyun.simdi(); puan int := 0; n int; n2 int; nd text[] := '{}'; esik numeric; hacim numeric; ol timestamptz;
begin
  if u is null then return null; end if;
  select count(*) into n from oyun.masak where user_id = u and durum = 'yeni';
  if n > 0 then puan := puan + least(30, n * 12); nd := array_append(nd, format('%s açık dosya', n)); end if;
  select count(*) into n from oyun.masak where karsi_id = u and durum = 'yeni';
  if n > 0 then puan := puan + least(12, n * 6); nd := array_append(nd, format('%s dosyada karşı taraf', n)); end if;
  select count(*) filter (where durum = 'ihtar'), count(*) filter (where durum = 'el_koyuldu') into n, n2
    from oyun.masak where user_id = u and karar_zaman > t - interval '30 days';
  if n > 0 then puan := puan + least(20, n * 10); nd := array_append(nd, format('30 günde %s ihtar', n)); end if;
  if n2 > 0 then puan := puan + least(40, n2 * 25); nd := array_append(nd, format('30 günde %s el koyma', n2)); end if;
  select count(*), count(*) filter (where pr.yasakli) into n, n2 from oyun.bagli_hesaplar(u) b join oyun.profiller pr on pr.id = b;
  if n > 0 then puan := puan + 15; nd := array_append(nd, format('aynı cihazda %s hesap daha', n)); end if;
  if n2 > 0 then puan := puan + 10; nd := array_append(nd, 'bağlı hesabı kapatılmış'::text); end if;
  select olusturma into ol from oyun.profiller where id = u;
  if ol > t - interval '72 hours' then puan := puan + 10; nd := array_append(nd, 'hesap 3 günden yeni'::text); end if;
  if exists (select 1 from oyun.krediler k where k.user_id = u and k.durum = 'takip') or exists (select 1 from oyun.oyb_kredi k where k.borclu = u and k.durum = 'takip') then
    puan := puan + 10; nd := array_append(nd, 'kredi borcu takipte'::text);
  end if;
  esik := coalesce((select masak_havale_esik from oyun.guvenlik_ayar where id = 1), 250000) * coalesce((select endeks from oyun.ulke where id = 1), 1);
  select coalesce(sum(x.tutar), 0) into hacim from (
    select bt.tutar from oyun.banka_transfer bt where bt.gonderen = u and bt.zaman > t - interval '7 days'
    union all select bt.tutar from oyun.banka_transfer bt where bt.alici = u and bt.zaman > t - interval '7 days'
    union all select sb.tutar from oyun.serbest_bagis_kayit sb where sb.gonderen = u and sb.alici_tur = 'oyuncu' and sb.zaman > t - interval '7 days'
    union all select sb.tutar from oyun.serbest_bagis_kayit sb where sb.alici_tur = 'oyuncu' and sb.alici_id = u::text and sb.zaman > t - interval '7 days') x;
  if hacim >= esik * 3 then puan := puan + 10; nd := array_append(nd, format('7 günde %s ₺ aktarım hacmi', oyun.tl(hacim))); end if;
  if oyun.mod_kisit_aktif(u, 'mali') then puan := puan + 5; nd := array_append(nd, 'para çıkışı durdurulmuş'::text); end if;
  puan := least(100, puan);
  return jsonb_build_object('puan', puan, 'seviye', case when puan >= 60 then 'yuksek' when puan >= 30 then 'orta' else 'dusuk' end, 'nedenler', to_jsonb(nd));
end $function$;
revoke all on function oyun.masak_risk(uuid) from public, anon, authenticated;

create or replace function oyun.masak_json(m oyun.masak, p oyun.profiller, p_eski boolean default false)
returns jsonb language sql stable security definer set search_path to 'oyun','public','pg_temp' as $$
  select jsonb_build_object('id', m.id, 'tur', case when p_eski then oyun.masak_tur_eski(m.tur) else m.tur end, 'tur_ad', oyun.masak_tur_ad(m.tur),
    'kad', oyun.kad(m.user_id), 'karsi', oyun.kad(m.karsi_id),
    'parti', (select kisa from oyun.partiler where id = m.parti_id), 'tutar', m.tutar,
    'aciklama', case when m.oneri_veren is not null and m.durum = 'yeni'
                     then format('Önceki öneri — %s, %s ₺ el koyma önerdi: %s', oyun.kad(m.oneri_veren), oyun.tl(m.oneri_tutar), coalesce(m.oneri_not, '')) || E'\n' || coalesce(m.aciklama, '')
                     else m.aciklama end,
    'oneri', case when m.oneri_veren is not null then jsonb_build_object('veren', oyun.kad(m.oneri_veren), 'tutar', m.oneri_tutar,
                   'not', m.oneri_not, 'zaman', m.oneri_zaman, 'benim', m.oneri_veren = p.id) end,
    'zaman', m.zaman, 'durum', m.durum, 'karar_not', m.karar_not, 'karar_veren', oyun.kad(m.karar_veren), 'karar_zaman', m.karar_zaman, 'el_koyulan', m.el_koyulan,
    'para', (select para from oyun.cuzdan where user_id = m.user_id),
    'banka', (select vadesiz from oyun.banka_musteri where user_id = m.user_id),
    'karsi_para', (select para from oyun.cuzdan where user_id = m.karsi_id),
    'dondurulmus', m.user_id is not null and oyun.mod_kisit_aktif(m.user_id, 'mali'),
    'kapali', (select yasakli from oyun.profiller where id = m.user_id),
    'benimle_ilgili', (m.user_id = p.id or m.karsi_id = p.id),
    'risk', case when not p_eski and m.durum = 'yeni' then oyun.masak_risk(m.user_id) end,
    'inceleyen', case when m.inceleyen is not null and m.inceleme_zaman > oyun.simdi() - interval '30 minutes' then oyun.kad(m.inceleyen) end,
    'bende', (m.inceleyen = p.id and m.inceleme_zaman > oyun.simdi() - interval '30 minutes'),
    'gecmis', case when not p_eski then (select jsonb_agg(jsonb_build_object('islem', g.islem, 'yapan', oyun.kad(g.yapan), 'zaman', g.zaman, 'ayrinti', g.ayrinti) order by g.zaman desc)
                 from (select * from oyun.masak_gecmis where masak_id = m.id order by zaman desc limit 6) g) end,
    'bagli', (select jsonb_agg(oyun.kad(b)) from oyun.bagli_hesaplar(m.user_id) b),
    'son_gelirler', (select jsonb_agg(jsonb_build_object('tur', h.tur, 'tutar', h.tutar, 'aciklama', h.aciklama, 'zaman', h.zaman) order by h.zaman desc)
       from (select * from oyun.hesap_hareket where user_id = m.user_id and tutar > 0 order by zaman desc limit 8) h)) $$;

-- mali dosyaya risk puanı (işaretli yama)
do $$
declare d text; a text := '    ''kad'', h.kad, ''ad_soyad'', h.ad_soyad,';
begin
  d := pg_get_functiondef('public.masak_mali_dosya(text,integer)'::regprocedure);
  if position('/*duzen_risk*/' in d) > 0 then return; end if;
  if position(a in d) = 0 then raise exception 'masak_mali_dosya yama noktası bulunamadı'; end if;
  execute replace(d, a, '    /*duzen_risk*/ ''risk'', oyun.masak_risk(h.id),' || E'\n' || a);
end $$;

-- En riskli oyuncular
create or replace function public.masak_riskli()
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object('zaman', t, 'liste', coalesce((
    select jsonb_agg(jsonb_build_object('kad', oyun.kad(z.u), 'ad_soyad', (select ad_soyad from oyun.profiller where id = z.u), 'risk', z.r,
             'cuzdan', (select para from oyun.cuzdan where user_id = z.u), 'banka', (select vadesiz from oyun.banka_musteri where user_id = z.u),
             'kapali', (select yasakli from oyun.profiller where id = z.u)) order by (z.r->>'puan')::int desc)
      from (select y.u, oyun.masak_risk(y.u) r from (
              select x.u from (select user_id u, max(zaman) z from oyun.masak where zaman > t - interval '30 days' and user_id is not null group by 1
                               union all select karsi_id, max(zaman) from oyun.masak where zaman > t - interval '30 days' and karsi_id is not null group by 1) x
               where (p.yonetici or x.u <> p.id) group by x.u order by max(x.z) desc limit 300) y) z
     where (z.r->>'puan')::int >= 30), '[]'::jsonb));
end $function$;

-- ---------------------------------------------------------------- Para izi: paranın 3 halka boyunca nereye gittiği / nereden geldiği
create or replace function public.masak_para_izi(p_kad text, p_gun integer default 7, p_yon text default 'cikis')
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi();
        g int := greatest(1, least(30, coalesce(p_gun, 7))); t0 timestamptz; cikis boolean := coalesce(p_yon, 'cikis') <> 'giris';
        on_ uuid[]; gorulen uuid[]; yeni uuid[]; sev int; sonuc jsonb := '[]'::jsonb; r record; hedef uuid; alt numeric;
begin
  if not coalesce(p.yonetici, false) then
    if h.id = p.id then raise exception 'Kendi para izini buradan açamazsın.'; end if;
    perform oyun.mod_koruma(p, h.id);
  end if;
  t0 := t - make_interval(days => g);
  alt := 5000 * coalesce((select endeks from oyun.ulke where id = 1), 1);
  on_ := array[h.id]; gorulen := array[h.id];
  for sev in 1..3 loop
    yeni := '{}';
    for r in
      select x.g, x.a, sum(x.tutar) tutar, count(*) n, max(x.zaman) son from (
        select bt.gonderen g, bt.alici a, bt.tutar, bt.zaman from oyun.banka_transfer bt
         where bt.zaman > t0 and ((cikis and bt.gonderen = any(on_)) or (not cikis and bt.alici = any(on_)))
        union all
        select sb.gonderen, sb.alici_id::uuid, sb.tutar, sb.zaman from oyun.serbest_bagis_kayit sb
         where sb.zaman > t0 and sb.alici_tur = 'oyuncu' and sb.alici_id ~ '^[0-9a-f]{8}-[0-9a-f-]{27}$'
           and ((cikis and sb.gonderen = any(on_)) or (not cikis and sb.alici_id = any(on_::text[])))) x
      where x.g <> x.a
      group by x.g, x.a having sum(x.tutar) >= alt order by sum(x.tutar) desc limit 15
    loop
      hedef := case when cikis then r.a else r.g end;
      sonuc := sonuc || jsonb_build_object('seviye', sev, 'gonderen', oyun.kad(r.g), 'alici', oyun.kad(r.a), 'tutar', r.tutar, 'adet', r.n, 'son', r.son,
        'geri_donus', hedef = any(gorulen),
        'yeni_hesap', (select olusturma > t - interval '72 hours' from oyun.profiller where id = hedef),
        'kapali', (select yasakli from oyun.profiller where id = hedef),
        'bagli', exists (select 1 from oyun.bagli_hesaplar(h.id) b where b = hedef));
      if not hedef = any(gorulen) then yeni := yeni || hedef; gorulen := gorulen || hedef; end if;
    end loop;
    exit when cardinality(yeni) = 0;
    on_ := yeni;
  end loop;
  insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman, ayrinti) values (0, 'para_izi', p.id, t, jsonb_build_object('kad', h.kad, 'gun', g, 'yon', case when cikis then 'cikis' else 'giris' end));
  return jsonb_build_object('kad', h.kad, 'gun', g, 'yon', case when cikis then 'cikis' else 'giris' end, 'alt', alt, 'kenarlar', sonuc);
end $function$;

-- ---------------------------------------------------------------- Para ağları: aralarında para döndüren 3+ kişilik gruplar
create or replace function public.masak_aglar(p_gun integer default 7)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); t timestamptz := oyun.simdi(); g int := greatest(1, least(30, coalesce(p_gun, 7)));
        t0 timestamptz; alt numeric; c int; i int := 0; v jsonb;
begin
  t0 := t - make_interval(days => g);
  alt := 20000 * coalesce((select endeks from oyun.ulke where id = 1), 1);
  create temp table if not exists _mk(a text, b text, tutar numeric, n int, ab numeric, ba numeric) on commit drop;
  create temp table if not exists _mn(id text primary key, grup text) on commit drop;
  truncate _mk; truncate _mn;
  insert into _mk
    select least(x.g, x.a), greatest(x.g, x.a), sum(x.tutar), count(*),
           coalesce(sum(x.tutar) filter (where x.g < x.a), 0), coalesce(sum(x.tutar) filter (where x.g > x.a), 0)
      from (select bt.gonderen::text g, bt.alici::text a, bt.tutar from oyun.banka_transfer bt where bt.zaman > t0
            union all
            select sb.gonderen::text, sb.alici_id, sb.tutar from oyun.serbest_bagis_kayit sb
             where sb.zaman > t0 and sb.alici_tur = 'oyuncu' and sb.alici_id ~ '^[0-9a-f]{8}-[0-9a-f-]{27}$') x
     where x.g <> x.a and not exists (select 1 from oyun.profiller y where y.id::text in (x.g, x.a) and y.yonetici)
     group by 1, 2 having sum(x.tutar) >= alt;
  insert into _mn select z.id, z.id from (select a id from _mk union select b from _mk) z;
  loop
    update _mn n set grup = q.g
      from (select w.id, min(w.g) g from (select k.a id, n2.grup g from _mk k join _mn n2 on n2.id = k.b
                                          union all select k.b, n1.grup from _mk k join _mn n1 on n1.id = k.a) w group by w.id) q
     where q.id = n.id and q.g < n.grup;
    get diagnostics c = row_count; i := i + 1;
    exit when c = 0 or i >= 25;
  end loop;
  select coalesce(jsonb_agg(z.j order by (z.j->>'toplam')::numeric desc), '[]'::jsonb) into v from (
    select y.j from (
      select jsonb_build_object(
        'uye_sayisi', gr.n, 'toplam', (select coalesce(sum(k.tutar), 0) from _mk k join _mn m1 on m1.id = k.a where m1.grup = gr.grup),
        'aktarim', (select coalesce(sum(k.n), 0) from _mk k join _mn m1 on m1.id = k.a where m1.grup = gr.grup),
        'karsilikli', (select count(*) from _mk k join _mn m1 on m1.id = k.a where m1.grup = gr.grup and k.ab > 0 and k.ba > 0),
        'yeni_hesap', (select count(*) from _mn m3 join oyun.profiller pr on pr.id::text = m3.id where m3.grup = gr.grup and pr.olusturma > t - interval '72 hours'),
        'kapali', (select count(*) from _mn m3 join oyun.profiller pr on pr.id::text = m3.id where m3.grup = gr.grup and pr.yasakli),
        'ben_var', exists (select 1 from _mn m3 where m3.grup = gr.grup and m3.id = p.id::text),
        'uyeler', (select jsonb_agg(jsonb_build_object('kad', oyun.kad(u.id::uuid), 'hacim', u.hacim, 'yeni', u.yeni, 'kapali', u.kapali) order by u.hacim desc)
                     from (select m2.id, (select coalesce(sum(k.tutar), 0) from _mk k where m2.id in (k.a, k.b)) hacim,
                                  (select pr.olusturma > t - interval '72 hours' from oyun.profiller pr where pr.id::text = m2.id) yeni,
                                  (select pr.yasakli from oyun.profiller pr where pr.id::text = m2.id) kapali
                             from _mn m2 where m2.grup = gr.grup order by 2 desc limit 12) u),
        'baglar', (select jsonb_agg(jsonb_build_object('a', oyun.kad(e.a::uuid), 'b', oyun.kad(e.b::uuid), 'ab', e.ab, 'ba', e.ba, 'n', e.n) order by e.tutar desc)
                     from (select k.* from _mk k join _mn m1 on m1.id = k.a where m1.grup = gr.grup order by k.tutar desc limit 12) e)) j
        from (select grup, count(*) n from _mn group by grup having count(*) >= 3) gr) y
     where coalesce(p.yonetici, false) or not (y.j->>'ben_var')::boolean
     order by (y.j->>'toplam')::numeric desc limit 12) z;
  return jsonb_build_object('gun', g, 'alt', alt, 'aglar', v);
end $function$;

do $$
declare f text;
begin
  foreach f in array array['public.masak_ustlen(bigint,boolean)', 'public.masak_geri_al(bigint,text,text)', 'public.masak_riskli()',
                           'public.masak_para_izi(text,integer,text)', 'public.masak_aglar(integer)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
