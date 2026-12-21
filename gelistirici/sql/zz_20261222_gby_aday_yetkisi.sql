-- =====================================================================
--  22.12.2026 · ADAY BELİRLEME YETKİSİ GENEL BAŞKAN YARDIMCISINA DA AÇILIR  (KURAL DEĞİŞİKLİĞİ)
--  Ercan'ın 17.12.2026 kuralı: "Seçim İşlerinden Sorumlu MV adaylarını belirlesin; Yerel Yönetimlerden
--  Sorumlu belediye başkan adayı atasın; bu işlerin hepsini genel başkan da yapabilsin; genel başkan bu
--  yetkileri diğer yardımcılara da verebilsin ve geri alabilsin."
--  Bugüne dek sunucu normal aday atamasında "yalnız Genel Başkan" diyordu (yardımcılar yalnız liste
--  tamamlama / ek süre döneminde atayabiliyordu). Bu dosya:
--    • yetki kataloğuna "Yerel yönetimler" yetkisini ekler (gby_yetki_ver / gby_yetki_al ile verilir-alınır),
--    • "Yerel Yönetimlerden Sorumlu" sıfatı verilince bu yetkinin kendiliğinden gelmesini sağlar (gby_alan),
--    • parti_aday_ata / parti_aday_il / parti_aday_panel / parti_aday_uye_ara içindeki "yalnız Genel Başkan"
--      denetimini "Genel Başkan ya da o tür için yetkili yardımcı" yapar.
--  Başka hiçbir kural değişmez: parti atama yöntemindeyse atama yapılır, ön seçimli partide yapılmaz; kontenjan,
--  ikamet, pasiflik, tek ilden adaylık denetimleri aynen sürer. Oyuncu verisi değişmez. Tekrar çalıştırmak güvenlidir.
--  Yamalar tam metin eşleşmesiyle uygulanır; eşleşme yoksa işlem bütünüyle iptal olur (hiçbir şey değişmez).
-- =====================================================================
insert into oyun.parti_yetki_katalog(kod, ad, aciklama, sira, limitli)
values ('yerel', 'Yerel yönetimler', 'Belediye başkan adaylarını belirleme (parti atama yöntemindeyse) ve yerel seçim çalışmaları.', 8, false)
on conflict (kod) do update set ad = excluded.ad, aciklama = excluded.aciklama, sira = excluded.sira, limitli = excluded.limitli;

create or replace function oyun.gby_alan(p_gorev text)
returns text language sql immutable set search_path to '' as $$
  select case btrim(coalesce(p_gorev, ''))
    when 'Teşkilattan Sorumlu' then 'teskilat'
    when 'Seçim İşlerinden Sorumlu' then 'secim'
    when 'Tanıtım ve Medyadan Sorumlu' then 'tanitim'
    when 'Mali İşlerden Sorumlu' then 'mali'
    when 'Siyasi ve Hukuki İşlerden Sorumlu' then 'hukuk'
    when 'Yerel Yönetimlerden Sorumlu' then 'yerel'
  end
$$;

-- Aday atamaya yetkili mi? Genel Başkan / Başkan Vekili her türde; yardımcı: mv → "secim", bel → "yerel".
create or replace function oyun.aday_atama_yetkili(u uuid, pa oyun.partiler, p_tur text)
returns boolean language sql stable set search_path to '' as $$
  select coalesce(u is not null and pa.id is not null and not coalesce(pa.kapali, false) and (
    pa.gb is not distinct from u or (pa.gb_vekil is not null and pa.gb_vekil = u)
    or (p_tur = 'mv' and oyun.gby_yetkili(u, pa.id, 'secim'))
    or (p_tur = 'bel' and oyun.gby_yetkili(u, pa.id, 'yerel'))), false)
$$;
revoke all on function oyun.aday_atama_yetkili(uuid, oyun.partiler, text) from public, anon, authenticated;

do $yama$
declare d text := pg_get_functiondef('public.parti_aday_ata(text, integer, text[])'::regprocedure); y text;
begin
  if position('GBM_ADAY_YETKI' in d) > 0 then return; end if;
  y := replace(d, $a$if pa.gb is distinct from p.id then raise exception 'Adayları yalnız Genel Başkan atayabilir.'; end if;$a$,
    $a$/*GBM_ADAY_YETKI*/ if not oyun.aday_atama_yetkili(p.id, pa, p_tur) then raise exception 'Adayları Genel Başkan belirler. Milletvekili listeleri için "Seçim işleri", belediye başkan adayları için "Yerel yönetimler" yetkisi verilmiş Genel Başkan Yardımcısı da atama yapabilir.'; end if;$a$);
  if y = d then raise exception 'public.parti_aday_ata yaması tutmadı'; end if;
  execute y;
end $yama$;

do $yama$
declare d text := pg_get_functiondef('public.parti_aday_il(text, integer)'::regprocedure); y text;
begin
  if position('GBM_ADAY_YETKI' in d) > 0 then return; end if;
  y := replace(d, $a$if pa.id is null or pa.gb is distinct from p.id then raise exception 'Bu ekran yalnız Genel Başkana açık.'; end if;$a$,
    $a$/*GBM_ADAY_YETKI*/ if pa.id is null or not oyun.aday_atama_yetkili(p.id, pa, p_tur) then raise exception 'Bu ekran Genel Başkana ve aday belirleme yetkisi verilmiş Genel Başkan Yardımcısına açık.'; end if;$a$);
  if y = d then raise exception 'public.parti_aday_il yaması tutmadı'; end if;
  execute y;
end $yama$;

do $yama$
declare d text := pg_get_functiondef('public.parti_aday_panel()'::regprocedure); y text;
begin
  if position('GBM_ADAY_YETKI' in d) > 0 then return; end if;
  y := replace(d, $a$gb := pa.gb = p.id;$a$,
    $a$/*GBM_ADAY_YETKI*/ gb := pa.gb = p.id or oyun.aday_atama_yetkili(p.id, pa, 'mv') or oyun.aday_atama_yetkili(p.id, pa, 'bel');$a$);
  if y = d then raise exception 'public.parti_aday_panel yaması tutmadı'; end if;
  execute y;
end $yama$;

do $yama$
declare d text := pg_get_functiondef('public.parti_aday_uye_ara(text)'::regprocedure); y text;
begin
  if position('GBM_ADAY_YETKI' in d) > 0 then return; end if;
  y := replace(d, $a$if pa.id is null or not (pa.gb = p.id or (tm and oyun.liste_tamamlama_yetkili(p.id, pa))) then$a$,
    $a$/*GBM_ADAY_YETKI*/ if pa.id is null or not (pa.gb = p.id or oyun.aday_atama_yetkili(p.id, pa, 'mv') or (tm and oyun.liste_tamamlama_yetkili(p.id, pa))) then$a$);
  if y = d then raise exception 'public.parti_aday_uye_ara yaması tutmadı'; end if;
  execute y;
end $yama$;
