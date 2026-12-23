-- =====================================================================
--  23.12.2026 · KURUM SOSYAL MEDYA HESAPLARI KALDIRILDI — yalnız siyasi partilerde kalır
--  Ercan: "Kurum sosyal medya hesabı dinamiğini oyundaki siyasi partiler hariç hepsinden kaldır"
--  zz_20261221_kurum_sosyal.sql'den SONRA çalışır.
--  - Yayındaki kurum hesapları sayfalardan kalkar, bekleyen başvurular düşer (kayıtlar silinmez).
--  - Yeni başvuru alınmaz; moderatör kuyruğu, sayacı ve listesi yalnız partileri gösterir.
--  - İşlevlerin adı/parametresi durur: mağazadaki eski uygulama hata vermez, kart kendiliğinden görünmez olur.
--  - oyun.kurum_bilgi / oyun.kurumlarim / oyun.kurum_tur_ad KALIR: Randevu ve Dernek Merkezi kullanıyor.
--  Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create or replace function public.kurum_sosyal_hepsi()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('hesaplar', '[]'::jsonb, 'benim', '[]'::jsonb)
$$;

create or replace function public.kurum_sosyal_durum(p_tur text, p_ref text)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
begin
  raise exception 'Kurumlara sosyal medya hesabı ekleme kaldırıldı; bu özellik yalnız siyasi partilerde var.';
end $$;

create or replace function public.kurum_sosyal_gonder(p_tur text, p_ref text, p_platform text, p_hesap text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  raise exception 'Kurumlara sosyal medya hesabı ekleme kaldırıldı; bu özellik yalnız siyasi partilerde var.';
end $$;

create or replace function public.mod_sosyal_sayi()
returns integer language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then return 0; end if;
  return (select count(*) from oyun.parti_sosyal where durum = 'bekliyor');
end $$;

create or replace function public.mod_sosyal_liste(p_tur text default 'bekleyen')
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  if not oyun.logo_yonetim_mi(p.id) then raise exception 'Bu ekran yalnız oyun yönetimine açıktır.'; end if;
  return jsonb_build_object(
    'bekleyen_sayi', (select count(*) from oyun.parti_sosyal where durum = 'bekliyor'),
    'liste', coalesce((select jsonb_agg(u.z order by u.s) from (
        select oyun.sosyal_json(x) || jsonb_build_object('kaynak', 'parti', 'baslik', pa.ad || ' (' || pa.kisa || ')', 'tur_ad', 'Parti · genel başkan',
                 'renk', pa.renk, 'amblem', pa.amblem, 'gonderen', oyun.kad(x.gonderen),
                 'karar_veren', case when x.karar_veren is null then null else (select oyun.mod_imza(pr) from oyun.profiller pr where pr.id = x.karar_veren) end,
                 'mevcut', (select y.hesap from oyun.parti_sosyal y where y.parti_id = x.parti_id and y.platform = x.platform and y.durum = 'kabul' and y.id <> x.id limit 1)) z,
               case when p_tur = 'bekleyen' then extract(epoch from x.zaman) else -extract(epoch from coalesce(x.karar_at, x.zaman)) end s
          from oyun.parti_sosyal x join oyun.partiler pa on pa.id = x.parti_id
         where case when p_tur = 'bekleyen' then x.durum = 'bekliyor' when p_tur = 'aktif' then x.durum = 'kabul'
                    else x.durum in ('kabul', 'ret', 'kaldirildi', 'degisti') end
         order by s limit 150) u), '[]'::jsonb));
end $$;

create or replace function public.mod_sosyal_karar(p_kaynak text, p_id bigint, p_kabul boolean, p_neden text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if p_kaynak = 'parti' then return public.mod_parti_sosyal_karar(p_id, p_kabul, p_neden); end if;
  raise exception 'Kurum sosyal medya hesapları kaldırıldı; yalnız parti hesapları incelenir. Listeyi yenile.';
end $$;

create or replace function public.mod_sosyal_kaldir(p_kaynak text, p_id bigint, p_neden text)
returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if p_kaynak = 'parti' then return public.mod_parti_sosyal_kaldir(p_id, p_neden); end if;
  raise exception 'Kurum sosyal medya hesapları kaldırıldı; yalnız parti hesapları yönetilir. Listeyi yenile.';
end $$;

update oyun.kurum_sosyal
   set durum = case durum when 'kabul' then 'kaldirildi' else 'iptal' end, karar_at = now(),
       neden = 'Özellik kaldırıldı: sosyal medya hesabı yalnız siyasi partilerde'
 where durum in ('kabul', 'bekliyor');
