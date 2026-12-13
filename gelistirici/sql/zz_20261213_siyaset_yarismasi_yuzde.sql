-- 13.12.2026 · Siyaset Yarışması: her sorunun sonucunda şıkların yüzde kaç işaretlendiği.
-- Yeni ekranlar 'dagilim' (oyuncunun gördüğü şık sırasıyla sayılar) alanını çubukla çizer.
-- Mağazadaki eski ekranlar yalnız 'aciklama' satırını gösterdiği için yüzdeler oraya da yazıyla eklenir.
create index if not exists sy_cevap_soru on oyun.sy_cevap(yarisma_id, no, secim);

create or replace function public.yarisma_sonuc(p_no integer)
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); q oyun.sy_yarisma_soru; s oyun.sy_soru; y oyun.sy_yarisma; k oyun.sy_katilim; sira int[]; c int; kalan bigint; onceki bigint; dag int[]; top int; yuzde text;
begin
  select x.* into q from oyun.sy_yarisma_soru x where x.no = p_no and x.yarisma_id = (select max(id) from oyun.sy_yarisma where durum in ('planli','bitti') and bas <= t);
  if q.no is null or t < q.son then raise exception 'Bu sorunun süresi henüz dolmadı.'; end if;
  select * into y from oyun.sy_yarisma where id = q.yarisma_id;
  select * into s from oyun.sy_soru where id = q.soru_id;
  select * into k from oyun.sy_katilim where yarisma_id = y.id and user_id = p.id;
  sira := oyun.sy_sira(p.id, s.id);
  select secim into c from oyun.sy_cevap where yarisma_id = y.id and user_id = p.id and no = p_no;
  select count(*) filter (where dogru_son >= p_no), count(*) filter (where dogru_son >= p_no - 1) into kalan, onceki from oyun.sy_katilim where yarisma_id = y.id;
  select array_agg(coalesce(d.n, 0) order by z.o), coalesce(sum(d.n), 0)::int into dag, top
    from unnest(sira) with ordinality as z(i, o)
    left join (select v.secim, count(*)::int n from oyun.sy_cevap v where v.yarisma_id = y.id and v.no = p_no group by v.secim) d on d.secim = z.i;
  if top > 0 then
    select 'Oyuncuların cevapları: ' || string_agg(chr(64 + g) || ' %' || round(100.0 * dag[g] / top), ' · ' order by g) into yuzde from generate_series(1, 4) g;
  end if;
  return jsonb_build_object('no', p_no, 'soru', s.soru, 'siklar', (select jsonb_agg(s.secenekler->>i order by o) from unnest(sira) with ordinality as z(i,o)),
    'dogru', array_position(sira, s.dogru::int) - 1, 'secimim', case when c is not null then array_position(sira, c) - 1 end,
    'aciklama', nullif(concat_ws(' — ', yuzde, nullif(btrim(coalesce(s.aciklama, '')), '')), ''), 'aciklama_asil', s.aciklama, 'dagilim', to_jsonb(dag), 'cevaplayan', top,
    'katildim', k.user_id is not null, 'devam', k.user_id is not null and k.dogru_son >= p_no, 'bu_soruda', k.user_id is not null and k.dogru_son = p_no - 1,
    'kalan', kalan, 'elenen', onceki - kalan, 'pay', case when p_no = 15 then oyun.sy_pay(y.havuz, y.kisi_ust, kalan) end);
end $function$;
