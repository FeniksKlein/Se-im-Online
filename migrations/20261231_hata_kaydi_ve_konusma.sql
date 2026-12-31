-- 31.12.2026 · Hata kaydı bütün ekranlardan (yineleme ve saatlik sınır); devralma konuşması 280 harf ve düzeltilebilir. Kaynak: sql/179_istemci_hata.sql, sql/zz_20261230_devir_teslim.sql
create index if not exists istemci_hata_oyuncu_idx on oyun.istemci_hata (oyuncu, zaman desc);
alter table oyun.istemci_hata enable row level security;

create or replace function public.istemci_hata_kaydet(p_ekran text, p_mesaj text, p_yigin text default null, p_tarayici text default null)
returns jsonb
language plpgsql
security definer
set search_path to 'oyun', 'public', 'pg_temp'
as $function$
declare v_uid uuid := auth.uid(); v_say int;
begin
  if v_uid is null then return jsonb_build_object('tamam', false); end if;
  -- Kötüye kullanım sınırı: oyuncu başına saatte en çok 30 kayıt
  select count(*) into v_say from oyun.istemci_hata where oyuncu = v_uid and zaman > now() - interval '1 hour';
  if v_say >= 30 then return jsonb_build_object('tamam', false, 'sinir', true); end if;
  -- 31.12.2026: kayıt bütün ekranlardan gelir (www/hata_kaydi.js). Aynı oyuncunun aynı hatası günde bir kez; hepsi birden saatte en çok 3000.
  if exists (select 1 from oyun.istemci_hata where oyuncu = v_uid and zaman > now() - interval '24 hours' and mesaj = left(coalesce(p_mesaj, ''), 500) and ekran = left(coalesce(p_ekran, ''), 80)) then return jsonb_build_object('tamam', true, 'ayni', true); end if;
  if (select count(*) from (select 1 from oyun.istemci_hata where zaman > now() - interval '1 hour' limit 3000) x) >= 3000 then return jsonb_build_object('tamam', false, 'sinir', true); end if;
  insert into oyun.istemci_hata (oyuncu, ekran, mesaj, yigin, tarayici)
  values (v_uid, left(coalesce(p_ekran, ''), 80), left(coalesce(p_mesaj, ''), 500), left(p_yigin, 3000), left(p_tarayici, 300));
  -- Tablo şişmesin: 14 günden eski kayıtları temizle
  delete from oyun.istemci_hata where zaman < now() - interval '14 days';
  return jsonb_build_object('tamam', true);
end $function$;

revoke all on function public.istemci_hata_kaydet(text, text, text, text) from public, anon;
grant execute on function public.istemci_hata_kaydet(text, text, text, text) to authenticated;

create or replace function public.devir_ozet() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); m boolean := oyun.dt_mod(p); t timestamptz := oyun.simdi(); a oyun.dt_ayar;
begin
  select * into a from oyun.dt_ayar where id;
  return jsonb_build_object('simdi', t, 'saat', to_char(a.saat, 'HH24.MI'),
    'notlarim', coalesce((select jsonb_agg(jsonb_build_object('id', n.id, 'ad', oyun.dt_ad(n.koltuk), 'koltuk', n.koltuk, 'son', coalesce(o.tarih, n.bit + interval '7 days'), 'tarih', o.tarih) order by n.bit desc)
      from oyun.dt_not n left join oyun.dt_toren o on o.id = n.toren_id where n.user_id = p.id and n.yazildi is null and case when o.id is not null then o.durum = 'bekliyor' and o.tarih > t else n.bit > t - interval '7 days' end), '[]'),
    'sozlerim', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'ad', oyun.dt_ad(o.koltuk), 'tarih', o.tarih) order by o.tarih) from oyun.dt_toren o where o.yeni = p.id and o.durum = 'bekliyor' and o.tarih > t and o.soz is null), '[]'),
    -- 31.12.2026: kaydedilmiş konuşma tören saatine kadar düzeltilebilir
    'konusmam', coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'ad', oyun.dt_ad(o.koltuk), 'tarih', o.tarih, 'soz', o.soz) order by o.tarih) from oyun.dt_toren o where o.yeni = p.id and o.durum = 'bekliyor' and o.tarih > t and o.soz is not null and not o.soz_kalkti), '[]'),
    'torenler', coalesce((select jsonb_agg(oyun.dt_toren_json(o, p.id, m, false) order by o.durum = 'acik' desc, (o.il_id is null) desc, o.tarih desc, o.id desc) from (select * from oyun.dt_toren q where q.durum <> 'iptal' and q.tarih > t - interval '26 hours' and (q.il_id is null or q.il_id = p.il_id or q.yeni = p.id or exists (select 1 from oyun.dt_not z where z.toren_id = q.id and z.user_id = p.id)) order by q.durum = 'acik' desc, (q.il_id is null) desc, q.tarih desc limit 12) o), '[]'));
end $f$;
create or replace function public.devir_soz_yaz(p_id bigint, p_metin text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.dt_oyuncu(); o oyun.dt_toren; x text;
begin
  select * into o from oyun.dt_toren where id = p_id and yeni = p.id and durum <> 'iptal' for update; if o.id is null then raise exception 'Bu törende konuşma yazamazsın.'; end if;
  if o.durum <> 'bekliyor' or o.tarih <= oyun.simdi() then raise exception 'Tören başladı, konuşma artık yazılamaz.'; end if;
  x := oyun.dt_yazi(p, p_metin, 280, 5); update oyun.dt_toren set soz = x where id = o.id; return public.devir_ozet();
end $f$;
