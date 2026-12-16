-- 16.12.2026 · MODERASYON MERKEZİ YENİLEME (Ercan isteği)
--  1) Sohbet denetimi: kanal dizini (iller, partiler, ittifaklar, gruplar, kurumlar) → mod_sohbet_dizin();
--     tek kanal açıldığında eski mesajlar da okunur (son 20.000 mesaj sınırı yalnız toplu akışta).
--  2) İş kuyrukları: Kürsü şikâyetleri ('kursu') ve Medya denetimi ('medya': pano şikâyetleri + imza bekleyen yayın durdurma) → mod_merkez.
--  3) Medya denetimi: pano reklamının tasarımı gönderilir (ekranda afişin kendisi çizilir), pano şikâyetleri → mod_pano_sikayetleri().
--  4) Parti Meclis grubu ('grup:') ve Başkanlık Divanı ('divan') kanalları "kapalı kanal" sayılır (yalnız "tüm sohbetleri görme" yetkisiyle).
-- Var olan fonksiyonlar yerinde yamalanır (tanımın geri kalanına dokunulmaz); dosya tekrar çalıştırılabilir.

create or replace function oyun.mod_kanal_grup(k text)
returns boolean language sql immutable set search_path to '' as $$
  select split_part(k, ':', 1) in ('parti','duyuru','yonetim','ittifak','kabine','belediye','og','grup','divan')
$$;

create or replace function oyun.mod_kanal_ad(k text)
returns text language sql stable set search_path to '' as $$
  select case split_part(k, ':', 1)
    when 'genel' then 'Genel' when 'yardim' then 'Yardım Masası' when 'meclis' then 'Meclis' when 'kabine' then 'Kabine' when 'divan' then 'TBMM Başkanlık Divanı'
    when 'il' then coalesce((select i.ad from oyun.iller i where i.id::text = split_part(k, ':', 2)), 'İl') || ' sohbeti'
    when 'belediye' then coalesce((select i.ad from oyun.iller i where i.id::text = split_part(k, ':', 2)), 'İl') || ' belediyesi'
    when 'parti' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' parti sohbeti'
    when 'duyuru' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' parti duyuruları'
    when 'yonetim' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' yönetimi'
    when 'grup' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' Meclis grubu'
    when 'ittifak' then coalesce((select a.ad from oyun.ittifaklar a where a.id::text = split_part(k, ':', 2)), 'İttifak')
    when 'og' then 'Grup: ' || coalesce((select g.ad from oyun.sohbet_grup g where g.id::text = split_part(k, ':', 2)), '#' || split_part(k, ':', 2))
    else k end
$$;

-- Kanal dizini: her kanal için son 24 saatteki mesaj (n), işaretli mesaj (i) ve son mesaj zamanı (s; son 48 saat içindeyse)
create or replace function public.mod_sohbet_dizin()
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); tum boolean := oyun.yetkili(p.id, 'sohbet_tum');
        alt bigint; s jsonb; bos jsonb := jsonb_build_object('n', 0, 'i', 0);
begin
  select coalesce(max(id), 0) - 45000 into alt from oyun.mesajlar;
  select coalesce(jsonb_object_agg(z.kanal, jsonb_build_object('n', z.n, 'i', z.i, 's', z.s)), '{}'::jsonb) into s from (
    select kanal, count(*) filter (where zaman > t - interval '24 hours') n,
           count(*) filter (where zaman > t - interval '24 hours' and not gizli and cardinality(coalesce(mod_isaret, '{}'::text[])) > 0) i, max(zaman) s
      from oyun.mesajlar where id > alt and zaman > t - interval '48 hours' group by kanal) z
   where oyun.mod_kanal_acik(z.kanal) or (tum and oyun.mod_kanal_grup(z.kanal));
  return jsonb_build_object('zaman', t, 'tum_yetki', tum, 'resmi_yetki', oyun.sohbet_resmi_yetkili(p),
    'genel', (select jsonb_agg(jsonb_build_object('kanal', x.k, 'ad', x.ad) || coalesce(s->x.k, bos) order by x.sira)
                from (values ('genel', 'Genel sohbet', 1), ('meclis', 'Meclis', 2), ('yardim', 'Yardım Masası', 3)) x(k, ad, sira)
               where x.k <> 'yardim' or s ? 'yardim'),
    'iller', (select jsonb_agg(jsonb_build_object('kanal', 'il:' || i.id, 'ad', i.ad, 'id', i.id) || coalesce(s->('il:' || i.id), bos) order by i.ad) from oyun.iller i),
    'partiler', case when tum then (select coalesce(jsonb_agg(jsonb_build_object('id', pa.id, 'ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk,
                    'uye', (select count(*) from oyun.profiller pr where pr.parti_id = pa.id and not coalesce(pr.yasakli, false)),
                    'kanallar', jsonb_build_array(
                      jsonb_build_object('kanal', 'parti:' || pa.id, 'ad', 'Parti sohbeti') || coalesce(s->('parti:' || pa.id), bos),
                      jsonb_build_object('kanal', 'yonetim:' || pa.id, 'ad', 'Parti yönetimi') || coalesce(s->('yonetim:' || pa.id), bos),
                      jsonb_build_object('kanal', 'grup:' || pa.id, 'ad', 'Meclis grubu') || coalesce(s->('grup:' || pa.id), bos),
                      jsonb_build_object('kanal', 'duyuru:' || pa.id, 'ad', 'Parti duyuruları') || coalesce(s->('duyuru:' || pa.id), bos)))
                    order by coalesce((s->('parti:' || pa.id)->>'n')::int, 0) desc, pa.ad), '[]'::jsonb)
                  from oyun.partiler pa where not coalesce(pa.kapali, false)) end,
    'ittifaklar', case when tum then (select coalesce(jsonb_agg(jsonb_build_object('kanal', 'ittifak:' || a.id, 'ad', a.ad) || coalesce(s->('ittifak:' || a.id), bos) order by a.ad), '[]'::jsonb)
                  from oyun.ittifaklar a) end,
    'gruplar', case when tum then (select coalesce(jsonb_agg(g.j order by g.son desc nulls last, g.ad), '[]'::jsonb) from (
                    select jsonb_build_object('kanal', 'og:' || sg.id, 'ad', sg.ad, 'kurucu', oyun.kad(sg.kurucu), 'acik', coalesce(sg.herkese_acik, false),
                             'uye', (select count(*) from oyun.sohbet_grup_uye u where u.grup_id = sg.id and u.aktif)) || coalesce(s->('og:' || sg.id), bos) j,
                           (s->('og:' || sg.id)->>'s')::timestamptz son, sg.ad
                      from oyun.sohbet_grup sg where not coalesce(sg.kapali, false)
                     order by (s->('og:' || sg.id)->>'s')::timestamptz desc nulls last, sg.id desc limit 200) g) end,
    'kurumlar', case when tum then (select coalesce(jsonb_agg(x.j order by x.sira, x.ad), '[]'::jsonb) from (
                    select jsonb_build_object('kanal', 'kabine', 'ad', 'Kabine') || coalesce(s->'kabine', bos) j, 1 sira, 'Kabine'::text ad
                    union all select jsonb_build_object('kanal', 'divan', 'ad', 'TBMM Başkanlık Divanı') || coalesce(s->'divan', bos), 2, 'Divan'
                    union all select jsonb_build_object('kanal', 'belediye:' || i.id, 'ad', i.ad || ' Belediyesi') || (s->('belediye:' || i.id)), 3, i.ad
                                from oyun.iller i where s ? ('belediye:' || i.id)) x) end);
end $$;
revoke all on function public.mod_sohbet_dizin() from public, anon;
grant execute on function public.mod_sohbet_dizin() to authenticated;

-- Pano şikâyetleri (Medya denetimi › Şikâyetler)
create or replace function public.mod_pano_sikayetleri()
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet');
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', y.id, 'baslik', coalesce(y.afis_ad, 'Afiş'), 'tasarim', y.tasarim, 'sahip_ad', y.sahip_ad,
             'yazar', oyun.kad(y.odeyen), 'kapsam', y.kapsam, 'il', (select i.ad from oyun.iller i where i.id = y.il_id), 'bit', y.bit, 'tutar', y.tutar,
             'kurum_tur', case when y.sahip_tur = 'oyuncu' then null else y.sahip_tur end, 'kurum_id', case when y.sahip_tur = 'oyuncu' then null else y.sahip_id end,
             'sayi', sk.sayi, 'ilk', sk.ilk, 'nedenler', sk.nedenler) order by sk.sayi desc, sk.ilk)
    from (select yayin_id, count(*) sayi, min(zaman) ilk, jsonb_agg(neden order by zaman desc) nedenler
            from oyun.pano_sikayet where durum = 'acik' group by yayin_id) sk
    join oyun.pano_yayin y on y.id = sk.yayin_id and y.durum = 'aktif'), '[]'::jsonb);
end $$;
revoke all on function public.mod_pano_sikayetleri() from public, anon;
grant execute on function public.mod_pano_sikayetleri() to authenticated;

do $$
declare d text; eski text; yeni text;
begin
  -- 1) Tek kanal açıldığında eski mesajlar da okunur
  d := pg_get_functiondef('public.mod_sohbet_nobeti(text, boolean, bigint, integer)'::regprocedure);
  if position('tek_kanal_20261216' in d) = 0 then
    eski := 'where m.id > alt'; yeni := 'where (m.id > alt or (k is not null and k not in (''il'', ''grup'', ''*''))) /* tek_kanal_20261216 */';
    if position(eski in d) = 0 then raise exception 'mod_sohbet_nobeti: yama noktası bulunamadı'; end if;
    execute replace(d, eski, yeni);
  end if;

  -- 2) İş kuyrukları: Kürsü şikâyetleri + Medya denetimi
  d := pg_get_functiondef('public.mod_merkez()'::regprocedure);
  if position('''kursu'', case' in d) = 0 then
    eski := '''coklu'', case when ''coklu_hesap'' = any(y)';
    yeni := '''kursu'', case when ''sikayet'' = any(y) then (select jsonb_build_object(''sayi'', count(*), ''en_eski'', min(z.ilk))
                 from (select min(s.zaman) ilk from oyun.akis_sikayet s where s.durum = ''yeni'' group by s.akis_id) z) end,
      ''medya'', case when ''sikayet'' = any(y) then (select jsonb_build_object(''sayi'', q.pano + q.durdurma, ''pano'', q.pano, ''durdurma'', q.durdurma, ''en_eski'', q.ilk,
                    ''canli'', (select count(*) from oyun.tv_program tp where tp.durum = ''canli''))
                 from (select (select count(distinct ps.yayin_id) from oyun.pano_sikayet ps join oyun.pano_yayin py on py.id = ps.yayin_id and py.durum = ''aktif'' where ps.durum = ''acik'') pano,
                              (select count(*) from oyun.mod_kurum_durdurma dd where dd.kalkis is null and dd.onay = ''bekliyor'' and dd.veren is distinct from p.id and dd.talep_zaman > t - interval ''72 hours'') durdurma,
                              (select min(ps.zaman) from oyun.pano_sikayet ps join oyun.pano_yayin py on py.id = ps.yayin_id and py.durum = ''aktif'' where ps.durum = ''acik'') ilk) q) end,
      ' || eski;
    if position(eski in d) = 0 then raise exception 'mod_merkez: yama noktası bulunamadı'; end if;
    execute replace(d, eski, yeni);
  end if;

  -- 3) Medya akışı: pano reklamının tasarımı ve açık şikâyet sayısı
  d := pg_get_functiondef('public.mod_medya_akis(text, text)'::regprocedure);
  if position('''tasarim'', y.tasarim' in d) = 0 then
    eski := '''yazar'', oyun.kad(y.odeyen),';
    yeni := '''tasarim'', y.tasarim, ''sahip_ad'', y.sahip_ad, ''bit'', y.bit, ''il'', (select i.ad from oyun.iller i where i.id = y.il_id),
        ''sikayet'', (select count(*) from oyun.pano_sikayet ps where ps.yayin_id = y.id and ps.durum = ''acik''), ' || eski;
    if position(eski in d) = 0 then raise exception 'mod_medya_akis: yama noktası bulunamadı'; end if;
    execute replace(d, eski, yeni);
  end if;

  -- 4) Pano şikâyeti bildirimi yeni yeri göstersin
  d := pg_get_functiondef('public.pano_sikayet(bigint, text)'::regprocedure);
  eski := 'Reklam Panoları ekranındaki şikâyet listesinden inceleyebilirsin.';
  if position(eski in d) > 0 then
    execute replace(d, eski, 'Moderasyon Merkezi › Medya denetimi › Şikâyetler sekmesinden inceleyebilirsin.');
  end if;
end $$;
