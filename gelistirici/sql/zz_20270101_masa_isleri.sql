-- 01.01.2027 · MASANDAKİ İŞLER: belediye başkanı, bakan ve milletvekili için bekleyen işler tek listede (valide ekran kendi listesini kurar: valilik.js masamHtml).
-- Ercan: "Aynı liste … belediye başkanı, bakan ve milletvekili makamlarına da hazırlayabilirim" → "Hazırla".
-- • Yalnız okuma (STABLE): yeni tablo yok; hiçbir oy, para, kıdem ya da yetki değişmez. Her satır yalnız kişinin kendi makamının işidir.
-- • Yetki kuralları asıl işlemlerdekiyle aynıdır: kanun_oy, komisyon_oy, meclis_arastirma_oy, mv_fezleke_oy (oyun.mvf_oy_hakki), tbmm_soru_cevapla, belediye_kriz_karar, belediye_yardim_karar.
-- • Makamı olmayana boş döner (ilk sorguda biter). Aç/kapa: Canlı Oyun Yönetimi › "Masandaki işler" (`masa_isleri`).
set local lock_timeout = '4s';
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('masa_isleri', 'Masandaki işler (belediye başkanı, bakan, milletvekili)', true,
  'Makam sahibinin bekleyen işlerini tek listede gösterir. Kapatılınca liste görünmez; işlere ve kayıtlara dokunmaz.') on conflict (kod) do nothing;

create or replace function public.masa_isleri() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); u uuid := p.id; t timestamptz := oyun.simdi(); mk jsonb; il smallint; bk text; mv boolean; 
  a oyun.gorusme_ayar; r jsonb := '[]'::jsonb; x jsonb; y jsonb;
begin
  if not oyun.uzaktan_modul_acik('masa_isleri') then return jsonb_build_object('acik', false); end if;
  select coalesce(jsonb_agg(jsonb_build_object('tur', m.tur, 'ad', case m.tur when 'bel' then i.ad || ' Belediyesi' when 'bakan' then b.ad else 'Milletvekilliği' end) order by array_position(array['bel','bakan','mv'], m.tur)), '[]'::jsonb),
         max(m.il_id) filter (where m.tur = 'bel'), max(m.bakanlik) filter (where m.tur = 'bakan'), bool_or(m.tur = 'mv')
    into mk, il, bk, mv
    from oyun.makamlar m left join oyun.iller i on i.id = m.il_id left join oyun.bakanliklar b on b.kod = m.bakanlik
   where m.user_id = u and m.bit is null and m.tur in ('bel', 'bakan', 'mv');
  if mk = '[]'::jsonb then return jsonb_build_object('acik', true, 'makamlar', mk, 'isler', r, 'yapilan', r); end if;

  /* ---- bütün makamlar: görüşme, kriz masası çağrısı, il kurulu, davet ---- */
  a := oyun.gr_ayar();
  if a.acik then
    select coalesce(jsonb_agg(q.j), '[]'::jsonb) into x from (
      select jsonb_build_object('t', 'gorusme', 'id', g.id, 'b', case when g.gizli then 'Görüşme' else g.konu end, 'son', g.bas, 'canli', g.bas - make_interval(mins => a.erken_giris_dk) <= t,
               'k', case when g.tur = 'ziyaret' then 'Ziyaret · ' || oyun.gr_ziyaret_ad(g.ziyaret_tur) else 'Görüşme · ' || coalesce((oyun.gr_kisi(case when g.acan = u then g.muhatap else g.acan end)) ->> 'ad', '') end) j
        from oyun.gorusme_katilimci k join oyun.gorusme g on g.id = k.gorusme_id
       where k.user_id = u and g.tur not in ('kriz', 'parti') and g.durum = 'kabul' and g.bit > t and g.bas < t + interval '48 hours' and (k.taraf <> 'konuk' or k.hatirlat or k.girdi is not null)
       order by g.bas limit 6) q;
    r := r || x;
    select coalesce(jsonb_agg(q.j), '[]'::jsonb) into x from (
      select jsonb_build_object('t', 'talep', 'id', g.id, 'b', case when g.gizli then 'Görüşme' else g.konu end, 'son', g.son_tarih,
               'k', case when g.durum = 'karsi' then 'Yeni saat önerildi · ' || coalesce(oyun.gr_kisi(g.muhatap) ->> 'ad', '') else 'Görüşme talebi · ' || coalesce(oyun.gr_kisi(g.acan) ->> 'ad', '') end) j
        from oyun.gorusme g where ((g.muhatap = u and g.durum = 'bekliyor') or (g.acan = u and g.durum = 'karsi')) and g.son_tarih > t order by g.son_tarih limit 10) q;
    r := r || x;
    select coalesce(jsonb_agg(q.j), '[]'::jsonb) into x from (
      select jsonb_build_object('t', 'ziyaret', 'id', g.id, 'n', count(*), 'b', count(*) || ' halk talebi yanıt bekliyor', 'k', 'Ziyaretin: ' || case when g.gizli then '' else g.konu end, 'son', g.bit + make_interval(hours => a.talep_yanit_saat)) j
        from oyun.gorusme g join oyun.gorusme_talep w on w.gorusme_id = g.id and w.durum = 'acik' and not w.gizli
       where g.acan = u and g.tur = 'ziyaret' and g.durum = 'bitti' and g.bit > t - make_interval(hours => a.talep_yanit_saat) group by g.id) q;
    r := r || x;
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('t', 'kriz', 'id', g.id, 'b', g.konu, 'k', 'Cumhurbaşkanlığı Kriz Masası · gelip gelmeyeceğini bildir', 'son', g.bas, 'canli', g.bas <= t)), '[]'::jsonb) into x
    from oyun.gorusme g join oyun.kriz_cagri c on c.gorusme_id = g.id and c.user_id = u where g.tur = 'kriz' and g.durum = 'kabul' and g.bit > t and c.yanit is null;
  r := r || x;
  select coalesce(jsonb_agg(jsonb_build_object('t', 'kurul', 'id', k.id, 'b', k.konu, 'k', 'İl Koordinasyon Kurulu daveti', 'son', k.bit)), '[]'::jsonb) into x
    from oyun.vali_kurul_uye v join oyun.vali_kurul k on k.id = v.kurul_id where v.user_id = u and v.katildi is null and k.durum = 'acik' and k.bit > t;
  r := r || x;
  select case when count(*) > 0 then jsonb_build_array(jsonb_build_object('t', 'davet', 'n', count(*), 'b', count(*) || ' davet yanıt bekliyor', 'k', 'Kabul et ya da reddet', 'son', min(d.son_tarih))) else '[]'::jsonb end into x
    from oyun.resmi_kabul_davetleri d where d.hedef = u and d.durum = 'bekliyor' and d.son_tarih > t;
  r := r || x;
  /* CİMER: 72 saat içinde yanıtlanmalı */
  select coalesce(jsonb_agg(jsonb_build_object('t', 'cimer', 'n', q.n, 'b', q.n || ' CİMER başvurusu yanıt bekliyor', 'k', q.ad, 'son', q.ilk + interval '72 hours')), '[]'::jsonb) into x from (
    select 'Belediyeye gelen başvurular' ad, count(*) n, min(c.zaman) ilk from oyun.cimer_basvuru c where il is not null and c.hedef = 'belediye' and c.il_id = il and c.durum <> 'sonuclandi'
    union all select 'Bakanlığa gelen başvurular', count(*), min(c.zaman) from oyun.cimer_basvuru c where bk is not null and c.hedef = 'bakanlik' and c.bakanlik = bk and c.durum <> 'sonuclandi') q where q.n > 0;
  r := r || x;

  /* ---- belediye başkanı ---- */
  if il is not null then
    select coalesce(jsonb_agg(jsonb_build_object('t', 'belkriz', 'id', z.id, 'b', coalesce((select c.baslik from oyun.belediye_kriz_katalog c where c.kod = z.kod), 'Belediye krizi'), 'k', 'Belediye krizi · karar ver', 'son', z.son)), '[]'::jsonb) into x
      from oyun.belediye_kriz z where z.il_id = il and z.durum = 'acik' and z.son > t;
    r := r || x;
  end if;
  /* ---- bakan ---- */
  if bk is not null then
    select case when count(*) > 0 then jsonb_build_array(jsonb_build_object('t', 'soru', 'n', count(*), 'gecen', count(*) filter (where coalesce(s.son, s.zaman + interval '15 days') <= t),
             'b', count(*) || ' soru önergesi cevap bekliyor', 'k', 'Milletvekillerinin yazılı soruları', 'son', min(coalesce(s.son, s.zaman + interval '15 days')) filter (where coalesce(s.son, s.zaman + interval '15 days') > t))) else '[]'::jsonb end into x
      from oyun.bakan_soru s where s.bakanlik = bk and s.yanit is null;
    r := r || x;
    select case when count(*) > 0 then jsonb_build_array(jsonb_build_object('t', 'yardim', 'n', count(*), 'b', count(*) || ' belediye ödenek istiyor', 'k', 'Kabul et, kıs ya da reddet', 'son', min(v.son))) else '[]'::jsonb end into x
      from oyun.belediye_yardim v where v.bakanlik = bk and v.durum = 'bekliyor' and v.son > t;
    r := r || x;
    if bk = 'icisleri' then
      select case when count(*) > 0 then jsonb_build_array(jsonb_build_object('t', 'valiodenek', 'n', count(*), 'b', count(*) || ' valilik talebi karar bekliyor', 'k', 'Ek ödenek ve takviye kuvvet', 'son', min(v.son))) else '[]'::jsonb end into x
        from oyun.valilik_talep v where v.durum = 'bekliyor' and v.son > t;
      r := r || x;
    end if;
  end if;
  /* ---- milletvekili: henüz kullanmadığı oylar ---- */
  if mv then
    if not oyun.mar_tbmm_baskani(u) then
      select coalesce(jsonb_agg(q.j), '[]'::jsonb) into x from (
        select jsonb_build_object('t', 'kanun', 'id', k.id, 'b', k.baslik, 'k', case when k.durum = 'israr' then 'Geri gönderilen kanun · yeniden oyla' else 'Genel Kurul oylaması · oyunu kullan' end, 'son', case when k.durum = 'israr' then k.israr_bit else k.oy_bit end) j
          from oyun.kanunlar k where ((k.durum = 'oylamada' and t >= k.oy_bas and t < k.oy_bit) or (k.durum = 'israr' and t < k.israr_bit))
           and not exists (select 1 from oyun.kanun_oylari o where o.kanun_id = k.id and o.vekil = u
                 and o.asama = case when k.durum = 'israr' then 'israr' when k.tur = 'anayasa' and k.anayasa_tur = 1 and oyun.gercekci_siyaset() then 'ikinci' else 'ilk' end)
         order by case when k.durum = 'israr' then k.israr_bit else k.oy_bit end limit 30) q;
      r := r || x;
      select coalesce(jsonb_agg(jsonb_build_object('t', 'arastirma', 'id', m.id, 'b', m.konu, 'k', 'Meclis araştırması · oyunu kullan', 'son', m.oy_bit)), '[]'::jsonb) into x
        from oyun.meclis_arastirma m where m.durum = 'oylamada' and t >= m.oy_bas and t < m.oy_bit and not exists (select 1 from oyun.meclis_arastirma_oy o where o.arastirma_id = m.id and o.asama = 'ongorusme' and o.vekil = u);
      r := r || x;
    end if;
    select coalesce(jsonb_agg(jsonb_build_object('t', 'arastirma', 'id', m.id, 'b', m.konu, 'k', 'Araştırma komisyonu raporu · oyunu kullan', 'son', m.rapor_oy_bit)), '[]'::jsonb) into x
      from oyun.meclis_arastirma m join oyun.meclis_arastirma_uye w on w.arastirma_id = m.id and w.vekil = u
     where m.durum = 'rapor_oylama' and t < m.rapor_oy_bit and not exists (select 1 from oyun.meclis_arastirma_oy o where o.arastirma_id = m.id and o.asama = 'rapor' and o.vekil = u);
    r := r || x;
    select coalesce(jsonb_agg(q.j), '[]'::jsonb) into x from (
      select jsonb_build_object('t', 'komisyon', 'id', k.id, 'b', k.baslik, 'k', 'Komisyon oylaması · ' || (select d.kisa from oyun.kom_tanim d where d.kod = kk.kom_kod), 'son', k.oy_bas) j
        from oyun.kom_uye w join oyun.kom_kanun kk on kk.kom_kod = w.kom_kod and kk.karar is null join oyun.kanunlar k on k.id = kk.kanun_id and k.durum = 'gorusmede' and k.oy_bas > t
       where w.user_id = u and oyun.kom_gecerli_uye(w.kom_kod, u) and not exists (select 1 from oyun.kom_oy o where o.kanun_id = k.id and o.uye = u) order by k.oy_bas limit 20) q;
    r := r || x;
    select coalesce(jsonb_agg(jsonb_build_object('t', 'fezleke', 'id', f.id, 'b', f.baslik, 'k', 'Dokunulmazlık dosyası · oyunu kullan', 'son', f.asama_bit)), '[]'::jsonb) into x
      from oyun.mv_fezleke f where f.asama in ('hazirlik', 'karma', 'genel_kurul') and f.asama_bit > t and oyun.mvf_oy_hakki(f, u)
       and not exists (select 1 from oyun.mv_fezleke_oy o where o.fezleke_id = f.id and o.evre = f.asama and o.uye = u and o.oy is not null);
    r := r || x;
  end if;

  /* ---- son 7 günde yapılan ve kaçırılan işler ---- */
  select coalesce(jsonb_agg(jsonb_build_object('iyi', z.iyi, 'b', z.b, 'k', z.k, 'z', z.z) order by z.z desc), '[]'::jsonb) into y from (select * from (
      (select g.sonuc = 'gerceklesti' iyi, case when g.gizli then 'Görüşme' else g.konu end b, case when g.tur = 'ziyaret' then 'Ziyaret' else 'Görüşme' end k, g.bit z
         from oyun.gorusme_katilimci c join oyun.gorusme g on g.id = c.gorusme_id where c.user_id = u and c.taraf <> 'konuk' and g.tur not in ('kriz', 'parti') and g.durum = 'bitti' and g.bit > t - interval '7 days' order by g.bit desc limit 10)
      union all (select true, c.konu, 'CİMER yanıtı', c.cevap_at from oyun.cimer_basvuru c where c.cevaplayan = u and c.cevap_at > t - interval '7 days' order by c.cevap_at desc limit 10)
      union all (select z.durum = 'cozuldu', coalesce((select c.baslik from oyun.belediye_kriz_katalog c where c.kod = z.kod), 'Belediye krizi'), 'Belediye krizi', coalesce(z.karar_zamani, z.son) from oyun.belediye_kriz z
         where il is not null and z.il_id = il and z.baskan = u and z.durum <> 'acik' and z.son > t - interval '7 days' order by z.id desc limit 10)
      union all (select true, s.konu, 'Soru önergesi cevabı', s.yanit_at from oyun.bakan_soru s where bk is not null and s.bakanlik = bk and s.yanitlayan = u and s.yanit_at > t - interval '7 days' order by s.yanit_at desc limit 10)
      union all (select true, k.baslik, 'Oyun: ' || case o.oy when 'kabul' then 'Kabul' when 'ret' then 'Ret' else 'Çekimser' end, o.zaman
         from oyun.kanun_oylari o join oyun.kanunlar k on k.id = o.kanun_id where mv and o.vekil = u and o.asama <> 'imza' and o.zaman > t - interval '7 days' order by o.zaman desc limit 10)) h
    where h.z is not null and h.z <= t order by h.z desc limit 10) z;
  return jsonb_build_object('acik', true, 'simdi', t, 'makamlar', mk, 'isler', r, 'yapilan', y);
end $f$;

revoke all on function public.masa_isleri() from public, anon;
grant execute on function public.masa_isleri() to authenticated, service_role;
