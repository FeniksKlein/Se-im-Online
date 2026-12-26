-- 26.12.2026 · Destek #3692 ve #3681 (Ercan: "ikisini de yap")
-- 1) Büyükelçiler Kurulu sohbet kanalı (Valiler Kurulu düzeni)  2) İnşaat ekranında haftalık NPC kâr sınırı ve satıştan kasaya girecek para
-- Yerinde yamalar oyun.yama_tek ile (zz_20261223_oneriler.sql). Para ve kâr kuralları değişmez; 2. bölüm yalnız bilgi gösterir.

-- ================================================================ 1) BÜYÜKELÇİLER KURULU
-- Üyeler kendiliğinden: görevdeki büyükelçiler, Dışişleri Bakanı, Cumhurbaşkanı ve yardımcıları.
create or replace function oyun.elciler_kurulu_uye(u uuid) returns boolean
language sql stable set search_path to '' as $f$
  select exists (select 1 from oyun.makamlar m where m.user_id = u and m.bit is null
                  and (m.tur in ('elci', 'cb', 'cb_yardimcisi') or (m.tur = 'bakan' and m.bakanlik = 'disisleri')))
$f$;
revoke all on function oyun.elciler_kurulu_uye(uuid) from public, anon, authenticated;

do $y$
begin
  perform oyun.yama_tek('oyun.kanal_coz(oyun.profiller,text)'::regprocedure, 'elciler', array[$a$    when 'kabine' then case when exists ($a$],
    array[$b$    when 'elciler' then case when oyun.elciler_kurulu_uye(p.id) then 'elciler' end
    when 'kabine' then case when exists ($b$], array[1]);
  perform oyun.yama_tek('oyun.sohbet_ozet_asil()'::regprocedure, 'elciler',
    array[$a$'kabine','valiler'] loop$a$, $a$if kod in ('vilayet','valiler') and k is null$a$, $a$when 'valiler' then 'Valiler Kurulu'$a$],
    array[$b$'kabine','valiler','elciler'] loop$b$, $b$if kod in ('vilayet','valiler','elciler') and k is null$b$, $b$when 'valiler' then 'Valiler Kurulu' when 'elciler' then 'Büyükelçiler Kurulu'$b$], array[1,1,1]);
  perform oyun.yama_tek('oyun.sohbet_okunmamis(oyun.profiller)'::regprocedure, 'elciler', array[$a$'kabine','valiler']$a$], array[$b$'kabine','valiler','elciler']$b$], array[1]);
  perform oyun.yama_tek('oyun.canli_sinyal_gorur(text)'::regprocedure, 'elciler', array[$a$'kabine','valiler')$a$], array[$b$'kabine','valiler','elciler')$b$], array[1]);
  perform oyun.yama_tek('oyun.kanal_hata(text)'::regprocedure, 'elciler', array[$a$    when 'yonetim' then 'Parti$a$],
    array[$b$    when 'elciler' then 'Büyükelçiler Kurulu sohbetine yalnızca büyükelçiler, Dışişleri Bakanı, Cumhurbaşkanı ve yardımcıları girebilir.'
    when 'yonetim' then 'Parti$b$], array[1]);
  perform oyun.yama_tek('oyun.kanal_baslik(oyun.profiller,text)'::regprocedure, 'elciler', array[$a$when 'valiler' then 'Valiler Kurulu'$a$],
    array[$b$when 'valiler' then 'Valiler Kurulu' when 'elciler' then 'Büyükelçiler Kurulu'$b$], array[1]);
  perform oyun.yama_tek('oyun.kanal_etiket(text)'::regprocedure, 'elciler', array[$a$      when 'valiler' then return 'Valiler Kurulu sohbeti';$a$],
    array[$b$      when 'valiler' then return 'Valiler Kurulu sohbeti';
      when 'elciler' then return 'Büyükelçiler Kurulu sohbeti';$b$], array[1]);
  perform oyun.yama_tek('oyun.mod_kanal_grup(text)'::regprocedure, 'elciler', array[$a$'kabine','valiler'$a$], array[$b$'kabine','valiler','elciler'$b$], array[1]);
  perform oyun.yama_tek('oyun.mod_kanal_ad(text)'::regprocedure, 'elciler', array[$a$when 'valiler' then 'Valiler Kurulu'$a$],
    array[$b$when 'valiler' then 'Valiler Kurulu' when 'elciler' then 'Büyükelçiler Kurulu'$b$], array[1]);
  perform oyun.yama_tek('oyun.sohbet_resmi_kanal(text)'::regprocedure, 'elciler', array[$a$'kabine', 'valiler')$a$], array[$b$'kabine', 'valiler', 'elciler')$b$], array[1]);
  perform oyun.yama_tek('oyun.mesaj_saklama_temizle(integer,integer)'::regprocedure, 'elciler', array[$a$'kabine', 'valiler')$a$], array[$b$'kabine', 'valiler', 'elciler')$b$], array[1]);
  perform oyun.yama_tek('public.mod_sohbet_dizin()'::regprocedure, 'elciler', array[$a$                    union all select jsonb_build_object('kanal', 'divan'$a$],
    array[$b$                    union all select jsonb_build_object('kanal', 'elciler', 'ad', 'Büyükelçiler Kurulu') || coalesce(s->'elciler', bos), 2, 'Büyükelçiler'
                    union all select jsonb_build_object('kanal', 'divan'$b$], array[1]);
end $y$;

-- ================================================================ 2) KONUT SATIŞINDA KASAYA GİRECEK PARA
-- eko_konut_npc_tick ile aynı hesap; yalnız okur. p_kalan: şirketin bu haftaki kalan kâr sınırı (null = sınır yok).
create or replace function oyun.konut_npc_net(p_bolum bigint, p_kalan numeric) returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare f numeric; m numeric; v_vergi numeric; kar numeric; kesinti numeric; kv numeric;
begin
  select b.satis_fiyati, round((y.maliyet + coalesce(a.fiyat, 0)) / greatest(1, y.daire_sayisi + y.dukkan_sayisi), 2) into f, m
    from oyun.eko_bolumler b join oyun.eko_yapilar y on y.id = b.yapi_id left join oyun.eko_arsalar a on a.id = y.arsa_id
   where b.id = p_bolum and b.sahibi is null and b.satildi is null and b.satis_fiyati > 0;
  if not found then return null; end if;
  v_vergi := oyun.eko_vergi_hesap('satis', f);
  kar := f - m - v_vergi;
  kesinti := case when p_kalan is null then 0 else greatest(0, greatest(0, kar) - greatest(0, p_kalan)) end;
  kv := oyun.eko_vergi_hesap('kar', greatest(0, kar - kesinti));
  return jsonb_build_object('maliyet', m, 'vergi', v_vergi + kv, 'kesinti', kesinti, 'net', f - v_vergi - kv - kesinti, 'zarar', kar <= 0);
end $f$;
revoke all on function oyun.konut_npc_net(bigint, numeric) from public, anon, authenticated;

create or replace function oyun.konut_npc_sinir(p_sirket bigint) returns jsonb
language sql stable security definer set search_path to '' as $f$
  select case when z.kalan is not null then jsonb_build_object('tavan', z.tavan, 'kalan', z.kalan,
    'acilis', (select jsonb_build_object('zaman', k.zaman + interval '7 days', 'tutar', k.brut) from oyun.npc_kanal_kayit k
                where k.sirket_id = p_sirket and k.kanal = 'insaat' and k.zaman > oyun.simdi() - interval '7 days' and k.brut >= 1000
                order by k.zaman limit 1)) end
  from (select oyun.nk_kalan(p_sirket, 'insaat') kalan,
               round(oyun.nk_hafta_tavan(p_sirket) * (oyun.nk_a()).insaat_kat) tavan) z
$f$;
revoke all on function oyun.konut_npc_sinir(bigint) from public, anon, authenticated;

do $y$
begin
  perform oyun.yama_tek('public.sirket_insaat_portfoyu(bigint)'::regprocedure, 'npc_sinir',
    array[$a$declare v_u uuid := auth.uid();$a$, $a$ return jsonb_build_object(
  'sirket_id',p_sirket,$a$, $a$        'npc_tavan',(oyun.konut_npc_tavan(b.id)$a$],
    array[$b$declare v_u uuid := auth.uid(); v_sinir jsonb;$b$, $b$ v_sinir := oyun.konut_npc_sinir(p_sirket);
 return jsonb_build_object(
  'sirket_id',p_sirket,'npc_sinir',v_sinir,$b$, $b$        'npc_net',oyun.konut_npc_net(b.id,(v_sinir->>'kalan')::numeric),
        'npc_tavan',(oyun.konut_npc_tavan(b.id)$b$], array[1,1,1]);
end $y$;
