-- 30.12.2026 · Süreli mağaza kampanyası (Ercan: yılbaşı, %25, 3 Ocak'a kadar)
-- Ayar: oyun.uygulama_ayar 'magaza_kampanya' = {ad, oran, bas, bit, son}. Para paketleri (tur='para') ve Başlangıç Paketi (tur='paket')
-- satın alındığında tutarın %oran kadarı hediye eklenir. Ölçü mağazadaki satın alma anıdır; bildirim geç gelse de hak kaybolmaz.
-- Hediye satin_almalar.miktar içine yazılır, iade aynı tutarı düşer. Kapatma: update oyun.uygulama_ayar set deger='null' where anahtar='magaza_kampanya';
create or replace function oyun.kampanya_simdi(t timestamptz) returns jsonb
language sql stable set search_path to '' as $$
  select a.deger from oyun.uygulama_ayar a
   where a.anahtar = 'magaza_kampanya' and jsonb_typeof(a.deger) = 'object'
     and t >= (a.deger ->> 'bas')::timestamptz and t < (a.deger ->> 'bit')::timestamptz
$$;
create or replace function oyun.kampanya_ek(p_tur text, p_miktar numeric, t timestamptz) returns numeric
language sql stable set search_path to '' as $$
  select case when p_tur in ('para', 'paket') and p_miktar > 0
              then coalesce(round(p_miktar * least(greatest((oyun.kampanya_simdi(t) ->> 'oran')::numeric, 0), 100) / 100), 0) else 0 end
$$;
revoke all on function oyun.kampanya_simdi(timestamptz), oyun.kampanya_ek(text, numeric, timestamptz) from public, anon, authenticated;

do $yama$
declare d text; y text;
begin
  -- satın alma
  d := pg_get_functiondef('public.odeme_isle(jsonb)'::regprocedure);
  if position('/*KMP1*/' in d) = 0 then
    y := replace(d, 'f text; h text; tasinan int := 0;', 'f text; h text; tasinan int := 0; kmp numeric := 0; /*KMP1*/');
    y := replace(y, 'if pk.tur = ''paket'' then pk.miktar := pk.miktar + oyun.baslangic_ikram(u, t); end if;',
      'begin kmp := oyun.kampanya_ek(pk.tur, pk.miktar, least(t, coalesce(to_timestamp((e ->> ''purchased_at_ms'')::numeric / 1000), t))); exception when others then kmp := 0; end;' || chr(10) ||
      '    if pk.tur = ''paket'' then pk.miktar := pk.miktar + oyun.baslangic_ikram(u, t); end if;' || chr(10) || '    pk.miktar := pk.miktar + kmp;');
    y := replace(y, 'format(''Satın alma tamamlandı: cüzdanına %s ₺ eklendi. Teşekkürler!'', oyun.tl(pk.miktar))',
      'format(''Satın alma tamamlandı: cüzdanına %s ₺ eklendi%s. Teşekkürler!'', oyun.tl(pk.miktar), case when kmp > 0 then format('' (%s ₺ yılbaşı hediyesi dahil)'', oyun.tl(kmp)) else '''' end)');
    if position('kmp := oyun.kampanya_ek' in y) = 0 or position('/*KMP1*/' in y) = 0 or position('pk.miktar := pk.miktar + kmp' in y) = 0 or position('hediyesi dahil' in y) = 0 then raise exception 'odeme_isle yaması tutmadı'; end if;
    execute y;
  end if;
  -- mağaza ekranı (eski sürümler etiketten, yeni sürüm kampanya_ek'ten gösterir)
  d := pg_get_functiondef('public.magaza_durum()'::regprocedure);
  if position('/*KMP2*/' in d) = 0 then
    y := replace(d, '''aciklama'', k.aciklama, ''etiket'', k.etiket,',
      '''aciklama'', k.aciklama, ''kampanya_ek'', oyun.kampanya_ek(k.tur, k.miktar, t), ''etiket'', case when oyun.kampanya_ek(k.tur, k.miktar, t) > 0 then format(''Yılbaşı: +%s ₺ hediye'', oyun.tl(oyun.kampanya_ek(k.tur, k.miktar, t))) else k.etiket end, /*KMP2*/');
    y := replace(y, '''reklamsiz'', oyun.reklamsiz(p.id, t),', '''kampanya'', oyun.kampanya_simdi(t), ''reklamsiz'', oyun.reklamsiz(p.id, t),');
    if position('/*KMP2*/' in y) = 0 or position('kampanya_simdi(t)' in y) = 0 then raise exception 'magaza_durum yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;

insert into oyun.uygulama_ayar(anahtar, deger, aciklama)
values ('magaza_kampanya', jsonb_build_object('ad', 'Yılbaşı kampanyası', 'oran', 25, 'bas', now(), 'bit', '2027-01-04T00:00:00+03:00', 'son', '3 Ocak Pazar gece 23.59''da'),
        'Süreli mağaza kampanyası: para paketlerine yüzde hediye')
on conflict (anahtar) do nothing;
