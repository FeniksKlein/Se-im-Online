-- 29.12.2026 · MECLİS SALONU: 600 koltuk, gerçek vekiller, canlı kanun oylaması (Ercan: "Başla")
-- Ekran: www/meclis_salonu.js. Yalnız okur (kısa süreli ortak önbellek dışında yazmaz); oy vermek yine public.kanun_oy ile olur.
-- Anayasa oylaması GİZLİDİR: yalnız toplam sayılar gider, hangi koltuğun ne dediği asla gitmez.
-- Kapatma: update oyun.uzaktan_modul_ayar set acik=false where kod='meclis_salonu';  (Canlı Oyun Yönetimi › "Meclis Salonu")
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama)
values ('meclis_salonu', 'Meclis Salonu (600 koltuk, canlı oylama)', true, 'Meclis sekmesindeki salon ekranı ve Genel Kurul''daki üç boyutlu salon. Kapatılınca Genel Kurul eski çizimiyle açılır.')
on conflict (kod) do nothing;

-- Herkese ortak liste: süren oylamalar + son 48 saatte sonuçlananlar (5 saniye saklanır)
create or replace function oyun.meclis_salonu_liste() returns jsonb language plpgsql security definer set search_path to '' as $f$
declare j jsonb; t timestamptz := oyun.simdi(); ger boolean;
begin
  j := oyun.onbellek_oku('meclis_salonu_liste');
  if j is not null then return j; end if;
  ger := oyun.gercekci_siyaset();
  with k as (
    select x.*, x.durum in ('oylamada', 'israr') suruyor,
           case when x.durum = 'israr' then 'israr' when ger and x.tur = 'anayasa' and x.anayasa_tur = 1 then 'ikinci'
                when x.durum <> 'oylamada' and exists (select 1 from oyun.kanun_oylari i where i.kanun_id = x.id and i.asama = 'israr') then 'israr' else 'ilk' end asama
      from (select * from oyun.kanunlar where durum in ('oylamada', 'israr')
            union all
            select * from (select * from oyun.kanunlar where durum in ('ret', 'cb_onayinda', 'yururlukte', 'dustu', 'aym_iptal')
                             and oy_bit between t - interval '48 hours' and t and tur <> 'anayasa' order by oy_bit desc limit 12) s) x),
  s as (
    select k.id, count(o.vekil) filter (where o.oy = 'kabul') kabul, count(o.vekil) filter (where o.oy = 'ret') ret, count(o.vekil) filter (where o.oy = 'cekimser') cekimser
      from k left join oyun.kanun_oylari o on o.kanun_id = k.id and o.asama = k.asama group by k.id)
  select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'no', k.no, 'baslik', k.baslik, 'gizli', k.tur = 'anayasa', 'durum', k.durum, 'suruyor', k.suruyor, 'asama', k.asama,
           'bit', case when k.durum = 'israr' then k.israr_bit else k.oy_bit end, 'kabul', s.kabul, 'ret', s.ret, 'cekimser', s.cekimser,
           -- kanun_detay ile aynı eşik: anayasada tam sayının beşte üçü (ısrarda üçte ikisi), ötekilerde kullanılan oyların yarısından fazlası
           'yeter', case when k.tur = 'anayasa' and k.durum = 'israr' then ceil(oyun.tbmm_tamsayi() * 2 / 3.0) when k.tur = 'anayasa' then ceil(oyun.tbmm_tamsayi() * 3 / 5.0)
                         else (s.kabul + s.ret + s.cekimser) / 2 + 1 end)
           order by k.suruyor desc, case when k.suruyor then k.oy_bit end, k.oy_bit desc), '[]'::jsonb) into j
    from k join s on s.id = k.id where k.suruyor or s.kabul + s.ret + s.cekimser > 0;
  perform oyun.onbellek_yaz('meclis_salonu_liste', j, interval '5 seconds');
  return j;
end $f$;
revoke all on function oyun.meclis_salonu_liste() from public, anon, authenticated;

create or replace function public.meclis_salonu(p_kanun bigint default null, p_imza text default null) returns jsonb language plpgsql security definer set search_path to '' as $f$
/* yuk_kalkani: ortak liste ve oy haritası 5 sn önbellekte; telefon başına 10 saniyede bir, değişmediyse harita gönderilmez */
declare uid uuid := auth.uid(); t timestamptz := oyun.simdi(); l jsonb; s jsonb; v_id bigint; h jsonb; imza text; v_mk bigint; bsk boolean;
begin
  if uid is null then raise exception 'Oturum gerekli'; end if;
  l := oyun.meclis_salonu_liste();
  select x into s from jsonb_array_elements(l) x where (x->>'id')::bigint = p_kanun;
  if s is null then select x into s from jsonb_array_elements(l) x limit 1; end if;
  v_id := (s->>'id')::bigint;
  imza := concat_ws('.', v_id, s->>'durum', s->>'kabul', s->>'ret', s->>'cekimser');
  -- Koltuk haritası: "makam no + k/r/c", oy verme sırasıyla. Gizli oylamada hiç hazırlanmaz.
  if v_id is not null and not (s->>'gizli')::boolean and imza is distinct from p_imza then
    h := oyun.onbellek_oku('meclis_salonu_oy_' || v_id);
    if h->>'imza' is distinct from imza then
      select jsonb_build_object('imza', imza, 'oy', coalesce(string_agg(m.id || left(o.oy, 1), ',' order by o.zaman, m.id), '')) into h
        from oyun.kanun_oylari o join oyun.makamlar m on m.user_id = o.vekil and m.tur = 'mv' and m.bit is null
       where o.kanun_id = v_id and o.asama = s->>'asama' and o.oy in ('kabul', 'ret', 'cekimser');
      perform oyun.onbellek_yaz('meclis_salonu_oy_' || v_id, h, interval '10 minutes');
      delete from oyun.genel_onbellek where anahtar like 'meclis\_salonu\_oy\_%' and bitis < clock_timestamp() - interval '1 hour';
    end if;
  end if;
  select m.id into v_mk from oyun.makamlar m where m.user_id = uid and m.tur = 'mv' and m.bit is null limit 1;
  bsk := exists (select 1 from oyun.makamlar m where m.user_id = uid and m.tur = 'tbmm' and m.bit is null);
  return jsonb_build_object('simdi', t, 'liste', l, 'secili', v_id, 'imza', imza, 'oy', h->'oy',
    'ben', jsonb_build_object('mk', v_mk, 'baskan', bsk, 'oylar', case when v_mk is null then '{}'::jsonb else coalesce((
        select jsonb_object_agg(o.kanun_id::text, left(o.oy, 1)) from jsonb_array_elements(l) x
          join oyun.kanun_oylari o on o.kanun_id = (x->>'id')::bigint and o.asama = x->>'asama' and o.vekil = uid), '{}'::jsonb) end));
end $f$;
revoke all on function public.meclis_salonu(bigint, text) from public, anon;
grant execute on function public.meclis_salonu(bigint, text) to authenticated, service_role;
