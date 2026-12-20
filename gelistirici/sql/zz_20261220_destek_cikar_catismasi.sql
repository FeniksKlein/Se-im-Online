-- 20.12.2026 · Destek talebinde çıkar çatışması (Destek #2895, Ercan: "Düzelt")
-- Sorun: Oyuncunun talebi, oyuncuyla arasında açık bir uyuşmazlık olan moderatöre atanabiliyordu
--        (icra dosyasını açan bankanın sahibi, borçlunun talebini aldı).
-- Çözüm: oyun.destek_cikar(mod, oyuncu) -> çatışma varsa
--   * otomatik atama o moderatörü atlar (destek_aday_mod),
--   * moderatör talebi üstlenemez ve yanıtlayamaz (yönetici/kurucu hariç); talebi görmeye devam eder.
-- Çatışma sayılanlar:
--   1) ikisi arasında kesinleşmemiş Yüksek Mahkeme davası (davacı/davalı),
--   2) oyuncu hakkında kapanmamış kredi icra dosyası; moderatör başvuran ya da bankanın %50+ ortağı,
--   3) oyuncunun, moderatörün %50+ ortağı olduğu bankada süren kredisi.
-- Yalnız fonksiyon değişikliği; oyuncu verisine dokunmaz.

create or replace function oyun.destek_cikar(p_mod uuid, p_oyuncu uuid)
returns boolean
language sql
stable
security definer
set search_path to ''
as $function$
  select p_mod is not null and p_oyuncu is not null and p_mod <> p_oyuncu and (
    exists (select 1 from oyun.adliye_davalar d
             where (d.durum = 'acik' or not coalesce(d.kesin, false))
               and ((d.davaci = p_mod and d.davali = p_oyuncu) or (d.davaci = p_oyuncu and d.davali = p_mod)))
    or exists (select 1 from oyun.oyb_icra i
                where i.borclu = p_oyuncu and i.durum <> 'kapandi'
                  and (i.basvuran = p_mod
                       or exists (select 1 from oyun.sirket_ortaklari o
                                   where o.sirket_id = i.banka_id and o.user_id = p_mod and o.pay >= 50)))
    or exists (select 1 from oyun.oyb_kredi k
                join oyun.sirket_ortaklari o on o.sirket_id = k.banka_id and o.user_id = p_mod and o.pay >= 50
                where k.borclu = p_oyuncu and k.durum = 'aktif' and k.kalan > 0)
  );
$function$;

revoke all on function oyun.destek_cikar(uuid, uuid) from public, anon, authenticated;

-- Otomatik atama: çatışmalı moderatör aday olmaz.
create or replace function oyun.destek_aday_mod(p_id bigint, p_t timestamp with time zone, p_haric uuid)
 returns uuid
 language sql
 stable security definer
 set search_path to ''
as $function$
 select m.user_id
 from oyun.destek_talep d
 join oyun.moderatorler m on true
 join oyun.profiller pr on pr.id = m.user_id
 where d.id = p_id
   and m.sozlesme_at is not null
   and not coalesce(pr.yasakli, false) and not coalesce(pr.yonetici, false)
   and pr.son_gorulme > p_t - interval '10 minutes'
   and m.user_id <> d.user_id and m.user_id is distinct from d.hedef
   and m.user_id is distinct from p_haric
   and not oyun.destek_cikar(m.user_id, d.user_id) /*destek_cikar_20261220*/
 -- yük dengesi: kendi masasındaki görevli, başka masadakine göre 2 talep avantajlı
 order by (select count(*) from oyun.destek_talep z where z.atanan = m.user_id and z.durum = 'yeni')
          + case when m.ana_gorev = coalesce(d.masa, 'oyuncu') then 0 else 2 end asc,
          pr.son_gorulme desc, random()
 limit 1;
$function$;

create or replace function public.mod_kutu_ustlen(p_id bigint)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
declare p oyun.profiller := oyun.mod_uye_zorunlu(); d oyun.destek_talep; t timestamptz := oyun.simdi();
begin
  select * into d from oyun.destek_talep where id = p_id for update;
  if d.id is null or not oyun.mod_kutu_gorur(p, d) then raise exception 'Talep bulunamadı ya da senin masanda değil.'; end if;
  if d.durum = 'kapali' then raise exception 'Bu talep kapatılmış.'; end if;
  if d.atanan = p.id then raise exception 'Bu talep zaten sende.'; end if;
  /*destek_cikar_20261220*/
  if not coalesce(p.yonetici, false) and oyun.destek_cikar(p.id, d.user_id) then
    raise exception 'Bu oyuncuyla aranızda açık bir dava, icra dosyası ya da kredi ilişkisi var; talebi başka bir görevli üstlenmeli.';
  end if;
  update oyun.destek_talep set atanan = p.id, atama_zaman = t, atama_sayisi = atama_sayisi + 1 where id = d.id;
  if d.atanan is not null then
    perform oyun.bildir(d.atanan, format('Destek talebi #%s %s tarafından üstlenildi; artık sende değil.', d.id, oyun.mod_kod(p.id)), t);
  end if;
  perform oyun.mod_log(p, 'destek_ustlen', oyun.kad(d.user_id), format('#%s', d.id));
  return public.mod_kutu('acik');
end $function$;

create or replace function public.mod_destek_yanitla(p_id bigint, p_metin text, p_kapat boolean default false)
 returns jsonb
 language plpgsql
 security definer
 set search_path to 'oyun', 'public', 'pg_temp'
as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('destek'); d oyun.destek_talep; t timestamptz := oyun.simdi(); m text := nullif(btrim(coalesce(p_metin, '')), '');
begin
  select * into d from oyun.destek_talep where id = p_id for update;
  if d.id is null or not oyun.mod_kutu_gorur(p, d) then raise exception 'Destek talebi bulunamadı.'; end if;
  if d.durum = 'kapali' then raise exception 'Bu talep kapatılmış.'; end if;
  /*destek_cikar_20261220*/
  if not coalesce(p.yonetici, false) and oyun.destek_cikar(p.id, d.user_id) then
    raise exception 'Bu oyuncuyla aranızda açık bir dava, icra dosyası ya da kredi ilişkisi var; talebi başka bir görevli yanıtlamalı.';
  end if;
  if m is null and not coalesce(p_kapat, false) then raise exception 'Yanıt yaz (2-4000 karakter).'; end if;
  if m is not null and (char_length(m) < 2 or char_length(m) > 4000) then raise exception 'Yanıt 2-4000 karakter olmalı.'; end if;
  if m is not null then insert into oyun.destek_mesaj (talep_id, yazan, gorevli, metin, zaman) values (d.id, p.id, true, m, t); end if;
  update oyun.destek_talep set yanit = coalesce(m, yanit), yanit_zaman = case when m is not null then now() else yanit_zaman end,
         yanitlayan = p.id, durum = case when p_kapat then 'kapali' else 'yanitlandi' end, okundu = false, son_hareket = t,
         atanan = case when coalesce(p.yonetici, false) then coalesce(atanan, p.id) else p.id end, atama_zaman = t
   where id = d.id;
  perform oyun.bildir(d.user_id, case when m is not null then format('Destek yanıtı (talep #%s, %s): %s', d.id, oyun.mod_imza(p), m)
                                      else format('Destek talebin #%s kapatıldı (%s).', d.id, oyun.mod_imza(p)) end, t);
  perform oyun.mod_log(p, case when p_kapat then 'destek_kapat' else 'destek_yanit' end, oyun.kad(d.user_id), format('#%s %s', d.id, coalesce(left(m, 200), '')));
  return public.mod_destek('acik');
end $function$;
