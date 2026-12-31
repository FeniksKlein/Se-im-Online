-- 31.12.2026 · MAKAM ODALARI: bakanlar, valiler, belediye başkanları, il başkanları, Meclis, yüksek kurumlar, oda/sendika/dernek başkanları, büyükelçiler
-- Ercan: "bakanlara makam odası" · "Ayrıca belediye başkanı vali il başkanları vs bunlara da makamlar oluştur görevlerine yakışır şekilde" · "Hemen hazırla yayına al"
-- • Yalnız okuma: yeni tablo yok, hiçbir makam, para, kıdem ya da yetki değişmez. Oda makama aittir; makam sahibi değişince oda yeni sahibiyle görünür, boşsa "Makam boş".
-- • Tek kaynak oyun.mko_liste: p_u verilirse o oyuncunun bütün makamları, verilmezse grubun (bakan, il, devlet, kurum) odaları.
-- • sifat, randevu sisteminin (oyun.gr_sifatlar) koduyla aynıdır; boşsa o makamdan randevu istenmez.
-- Aç/kapa: Canlı Oyun Yönetimi › "Makam odaları (bakan, vali, belediye, il başkanı…)" (`makam_odalari`). Görseller docs/kulliye/. Bağımlı: gorusme (22.12), krk (27.12). Listenin SONUNDA.
set local lock_timeout = '4s';
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('makam_odalari', 'Makam odaları (bakan, vali, belediye, il başkanı…)', false,
  'Bakan, vali, belediye başkanı, il başkanı, Meclis ve kurum başkanlarının makam odaları. Kapatılınca ekranlar görünmez; makamlara ve kayıtlara dokunmaz.') on conflict (kod) do nothing;

create or replace function oyun.mko_liste(p_grup text, p_il smallint, p_ara text, p_u uuid)
returns table(s integer, oda text, makam text, kimlik text, unvan text, kurum text, sifat text, il_id smallint, parti_id bigint, u uuid, bas timestamptz) language sql stable set search_path = '' as $f$
  /* bakanlar: açık bakanlıkların hepsi, boş olanlar dahil */
  select 100 + b.sira, case when b.kod in ('adalet','disisleri','icisleri','maliye','savunma','egitim','saglik','sanayi','ticaret','ulastirma','calisma') then 'bk_' || b.kod
      when b.kod = 'ek_ad7aae55ee324d' then 'bk_kultur' when b.kod = 'ek_cf7e880bcda046' then 'bk_cevre' else 'bk_genel' end,
    'bakan', b.kod, replace(b.ad, 'Bakanlığı', 'Bakanı'), b.ad, 'bakan:' || b.kod, null::smallint, null::bigint, m.user_id, m.bas
    from oyun.bakanliklar b left join lateral (select x.user_id, x.bas from oyun.makamlar x where x.tur = 'bakan' and x.bakanlik = b.kod and x.bit is null order by x.bas desc limit 1) m on true
   where b.aktif and case when p_u is null then p_grup = 'bakan' else m.user_id = p_u end
  union all /* vali */
  select 200, 'vali', 'vali', i.id::text, i.ad || ' Valisi', i.ad || ' Valiliği', 'vali:' || i.id, i.id, null, a.hedef, a.bas
    from oyun.iller i left join lateral (select x.hedef, coalesce(x.bas, x.cevap_at, x.olusturma) bas from oyun.icisleri_atama x where x.tur = 'vali' and x.il_id = i.id and x.durum = 'aktif' and (x.bitis is null or x.bitis > oyun.simdi()) order by x.id desc limit 1) a on true
   where case when p_u is null then p_grup = 'il' and i.id = p_il else a.hedef = p_u end
  union all /* belediye başkanı */
  select 210, 'bel', 'bel', i.id::text, i.ad || ' Belediye Başkanı', i.ad || ' Belediyesi', 'bel:' || i.id, i.id, m.parti_id, m.user_id, m.bas
    from oyun.iller i left join lateral (select x.user_id, x.bas, x.parti_id from oyun.makamlar x where x.tur = 'bel' and x.il_id = i.id and x.bit is null order by x.bas desc limit 1) m on true
   where case when p_u is null then p_grup = 'il' and i.id = p_il else m.user_id = p_u end
  union all /* ticaret odası; 0 = Türkiye Odalar Birliği */
  select 220, 'oda', 'oda', o.il_id::text, oyun.oda_ad(o.il_id) || ' Başkanı', oyun.oda_ad(o.il_id), case when o.il_id > 0 then 'oda:' || o.il_id end, nullif(o.il_id, 0)::smallint, null, o.baskan, o.baskan_bas
    from oyun.oda o where o.baskan is not null and case when p_u is null then (p_grup = 'il' and o.il_id = p_il) or (p_grup = 'kurum' and o.il_id = 0 and p_ara is null) else o.baskan = p_u end
  union all /* il başkanları */
  select 230, 'ilb', 'il_bsk', b.parti_id::text, pa.kisa || ' ' || i.ad || ' İl Başkanı', pa.ad, null, i.id, pa.id, b.user_id, b.bas
    from oyun.il_baskanlik b join oyun.partiler pa on pa.id = b.parti_id and not pa.kapali join oyun.profiller p on p.id = b.user_id and p.parti_id = b.parti_id join oyun.iller i on i.id = b.il_id
   where b.aktif and case when p_u is null then p_grup = 'il' and b.il_id = p_il else b.user_id = p_u end
  union all /* milletvekilleri */
  select 240, 'mv', 'mv', i.id::text, i.ad || ' Milletvekili', 'Türkiye Büyük Millet Meclisi', 'mv:' || i.id, i.id, m.parti_id, m.user_id, m.bas
    from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.tur = 'mv' and m.bit is null and case when p_u is null then p_grup = 'il' and m.il_id = p_il else m.user_id = p_u end
  union all /* TBMM Başkanı */
  select 300, 'tbmm', 'tbmm', null, 'TBMM Başkanı', 'Türkiye Büyük Millet Meclisi', 'tbmm', null, null, m.user_id, m.bas
    from (select 1) z left join lateral (select x.user_id, x.bas from oyun.makamlar x where x.tur = 'tbmm' and x.bit is null order by x.bas desc limit 1) m on true where case when p_u is null then p_grup = 'devlet' else m.user_id = p_u end
  union all /* Yüksek Mahkeme */
  select 310 + y.sira, 'ym', 'ym', y.sira::text, case when y.sira = 1 then 'Yüksek Mahkeme Başkanı' else 'Yüksek Mahkeme Üyesi' end, 'Yüksek Mahkeme', case when y.sira = 1 then 'ym' end, null, null, y.user_id, y.bas
    from oyun.mahkeme_uye y where case when p_u is null then p_grup = 'devlet' else y.user_id = p_u end
  union all /* Merkez Bankası */
  select 320, 'tcmb', 'tcmb', null, 'Merkez Bankası Başkanı', 'Merkez Bankası', null, null, null, b.baskan, b.atama
    from oyun.merkez_bankasi b where b.id = 1 and case when p_u is null then p_grup = 'devlet' else b.baskan = p_u end
  union all /* Baro */
  select 330, 'baro', 'baro', b.id::text, b.ad || ' Başkanı', b.ad, 'baro:' || b.id, null, null, q.u, null
    from oyun.baro b cross join lateral (select oyun.baro_baskan() u) q where b.id = 1 and case when p_u is null then p_grup = 'devlet' else q.u = p_u end
  union all /* büyükelçiler */
  select 340 + du.sira, 'elci', 'elci', m.bakanlik, du.ad || ' Büyükelçisi', du.ad || ' Büyükelçiliği', null, null, null, m.user_id, m.bas
    from oyun.makamlar m join oyun.dunya_ulke du on du.kod = m.bakanlik where m.tur = 'elci' and m.bit is null and case when p_u is null then p_grup = 'devlet' else m.user_id = p_u end
  union all /* işçi sendikaları */
  select 400, 'sendika', 'isen', x.id::text, x.ad || ' Genel Başkanı', x.ad, 'isen:' || x.id, null, null, x.baskan, x.baskan_bas
    from oyun.isen x where x.baskan is not null and not x.kapali and case when p_u is null then p_grup = 'kurum' and (p_ara is null or strpos(lower(translate(x.ad, 'İI', 'iı')), lower(translate(p_ara, 'İI', 'iı'))) > 0) else x.baskan = p_u end
  union all /* sendikalar */
  select 410, 'sendika', 'sendika', x.id::text, x.ad || ' Başkanı', x.ad, 'sendika:' || x.id, null, null, x.baskan, null
    from oyun.sendika x where x.baskan is not null and not coalesce(x.kapali, false) and case when p_u is null then p_grup = 'kurum' and (p_ara is null or strpos(lower(translate(x.ad, 'İI', 'iı')), lower(translate(p_ara, 'İI', 'iı'))) > 0) else x.baskan = p_u end
  union all /* dernekler: üyesi çok olan önce, 60 satır */
  (select 500, 'dernek', 'dernek', d.id::text, d.ad || ' Başkanı', d.ad, 'dernek:' || d.id, d.merkez_il::smallint, null::bigint, d.baskan, null::timestamptz
    from oyun.dernekler d where d.baskan is not null and not coalesce(d.kapali, false) and case when p_u is null then p_grup = 'kurum' and (p_ara is null or strpos(lower(translate(d.ad, 'İI', 'iı')), lower(translate(p_ara, 'İI', 'iı'))) > 0) else d.baskan = p_u end
    order by (select count(*) from oyun.dernek_uyeler du where du.dernek_id = d.id) desc, d.id limit 60)
$f$;

create or replace function oyun.mko_json(p_grup text, p_il smallint, p_ara text, p_u uuid, p_ben uuid) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('oda', x.oda, 'makam', x.makam, 'kimlik', x.kimlik, 'unvan', x.unvan, 'kurum', x.kurum, 'sifat', x.sifat, 'il', x.il_id, 'bas', x.bas,
      'parti', case when pa.id is not null then jsonb_build_object('id', pa.id, 'kisa', pa.kisa, 'renk', pa.renk) end,
      'kisi', case when p.id is not null then jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'renk', kp.renk, 'parti', kp.kisa) end,
      'kod', g.kod, 'ben', coalesce(x.u = p_ben, false)) order by x.s, pa.kisa nulls last, x.unvan, p.ad_soyad), '[]'::jsonb)
    from oyun.mko_liste(p_grup, p_il, p_ara, p_u) x left join oyun.profiller p on p.id = x.u left join oyun.partiler pa on pa.id = x.parti_id left join oyun.partiler kp on kp.id = p.parti_id left join oyun.krk_giyim g on g.user_id = x.u
$f$;

/* Odalar ekranı: p_grup 'bakan' | 'il' (p_il; boşsa oyuncunun ili) | 'devlet' | 'kurum' (p_ara: kurum adı) */
create or replace function public.makam_odalari(p_grup text default 'bakan', p_il integer default null, p_ara text default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); v_il smallint; v_ara text := nullif(btrim(left(coalesce(p_ara, ''), 40)), '');
begin
  if not oyun.uzaktan_modul_acik('makam_odalari') then return jsonb_build_object('acik', false); end if;
  if p_grup is null or p_grup not in ('bakan', 'il', 'devlet', 'kurum') then raise exception 'Makam grubu geçersiz.'; end if;
  if p_grup = 'il' then
    if p_il is not null and p_il not between 1 and 81 then raise exception 'İl geçersiz.'; end if;
    v_il := coalesce(p_il, p.il_id, 6)::smallint;
  end if;
  return jsonb_build_object('acik', true, 'grup', p_grup, 'il', v_il, 'odalar', oyun.mko_json(p_grup, v_il, v_ara, null, p.id), 'benim', oyun.mko_json(null, null, null, p.id, p.id));
end $f$;
/* Bir oyuncunun resmî makam odaları (oyuncu kartı) */
create or replace function public.makam_odam(p_kad text default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller;
begin
  if not oyun.uzaktan_modul_acik('makam_odalari') then return jsonb_build_object('acik', false); end if;
  if p_kad is null then h := p; else h := oyun.profil_bul(p_kad); end if;
  if coalesce(h.yasakli, false) and h.id <> p.id then return jsonb_build_object('acik', true, 'odalar', '[]'::jsonb); end if;
  return jsonb_build_object('acik', true, 'odalar', oyun.mko_json(null, null, null, h.id, p.id));
end $f$;

do $g$ declare f regprocedure; begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('makam_odalari', 'makam_odam') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname in ('mko_liste', 'mko_json') loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
