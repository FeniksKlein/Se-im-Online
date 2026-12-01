-- Adli yardım uygunluğu: yalnız nakit (cüzdan + banka hesapları); şirket/mülk değerlemesi yapılmaz (dava dosyası her açıldığında çağrıldığı için hafif tutuldu)
create or replace function oyun.adli_yardim_varlik(u uuid) returns numeric
language sql stable set search_path to '' as $$
  select coalesce((select c.para from oyun.cuzdan c where c.user_id = u), 0)
    + case when coalesce((select a.adli_yardim_banka_dahil from oyun.hukuk_ayar a where a.id = 1), false) then
        coalesce((select b.vadesiz from oyun.banka_musteri b where b.user_id = u), 0)
      + coalesce((select sum(v.anapara) from oyun.vadeli v where v.user_id = u and v.durum = 'acik'), 0)
      + coalesce((select sum(i.bakiye) from oyun.ib_vadesiz i where i.user_id = u), 0)
      + coalesce((select sum(m.anapara) from oyun.banka_mevduat m where m.user_id = u and not m.kapandi), 0)
      else 0 end
$$;
