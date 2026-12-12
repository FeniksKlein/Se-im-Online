-- 12.12.2026 (Ercan): Seçim sekmesinde "Geçmiş seçimler" listesi — sonuçlanan bütün seçimler, dokununca ayrıntılı sonuç.
-- public.secim_arsivi(): son 80 sonuçlanmış seçim (cb, cb2, mv, mv_ara, bel, kurultay), her biri vitrinle aynı biçimde
-- (oyun.ssv_yaris: adaylar/partiler, oy, yüzde, kazanan). Herkese aynı yanıt; 10 dakika ortak önbellek (1000+ oyuncuda tek hesap).
create or replace function oyun.secim_arsivi_hesapla()
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); s record; x jsonb; liste jsonb := '[]'::jsonb;
begin
  for s in select id from oyun.secimler
           where durum <> 'bekliyor' and sonuc_at is not null and sonuc_at <= t
             and tur in ('cb', 'cb2', 'mv', 'mv_ara', 'bel', 'kurultay')
             and not (jsonb_typeof(sonuc) = 'object' and sonuc ? 'iptal') and coalesce(durum, '') <> 'iptal'
           order by sonuc_at desc, id desc limit 80 loop
    begin x := oyun.ssv_yaris(s.id, t); exception when others then x := null; end;
    if x is not null and x->>'durum' = 'kesin' then liste := liste || jsonb_build_array(x); end if;
  end loop;
  return jsonb_build_object('simdi', t, 'secimler', liste);
end $$;

create or replace function public.secim_arsivi()
returns jsonb language plpgsql security definer set search_path to '' as $$
declare v jsonb; b timestamptz;
begin
  if auth.uid() is null then raise exception 'Oturum gerekli.'; end if;
  select o.veri, o.bitis into v, b from oyun.genel_onbellek o where o.anahtar = 'secim_arsivi';
  if v is not null and b > clock_timestamp() then return v; end if;
  if pg_try_advisory_xact_lock(hashtext('secim_arsivi')) or v is null then
    v := oyun.secim_arsivi_hesapla();
    perform oyun.onbellek_yaz('secim_arsivi', v, interval '10 minutes');
  end if;
  return v;
end $$;
revoke all on function oyun.secim_arsivi_hesapla() from public, anon, authenticated;
revoke all on function public.secim_arsivi() from public, anon;
grant execute on function public.secim_arsivi() to authenticated;
insert into oyun.kalkan2_okuma (ad, kaynak) values ('secim_arsivi', 'elle') on conflict (ad) do nothing;
notify pgrst, 'reload schema';
