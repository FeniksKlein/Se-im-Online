-- 29.12.2026 · Dört bilgisayarın oynadığı binlerce el (yerel "kht"). psql -v adet=300 -f test/okey_bot.sql · Her hamleden sonra 106 taş denetlenir.
create or replace function pg_temp.dene(p_oyun text, p_ayar jsonb, p_adet int) returns table(oyun int, el int, biten int, okeyle int, ciftle int, elden int, deste_bitti int, acan int, cift_acan int, hamle int, en_uzun_el int, ms_hamle numeric, ms_en numeric) language plpgsql as $f$
declare o oyun.po_oda; i int; k int; n int; h int; t0 timestamptz; d numeric; e text; x int; c int; nel int;
begin
  oyun:=0;el:=0;biten:=0;okeyle:=0;ciftle:=0;elden:=0;deste_bitti:=0;acan:=0;cift_acan:=0;hamle:=0;en_uzun_el:=0;ms_hamle:=0;ms_en:=0;
  for i in 1..p_adet loop
    insert into oyun.po_oda(oyun, davetli, izlenir, durum, olusturma, gorulme, veri) values (p_oyun, true, false, 'oyunda', now(), now(), jsonb_build_object('ayar', p_ayar)) returning * into o;
    insert into oyun.po_uye(oda_id, koltuk, bot, son) select o.id, g, 'B'||g, now() from generate_series(0,3) g;
    update oyun.po_uye set puan = 0 where oda_id = o.id; o := oyun.ok_basla(o, 4); h := 0; oyun := oyun + 1;
    for n in 1..6000 loop
      select count(*), count(distinct z) into c, x from (select (o.veri->>'g')::int z union all select v::int from jsonb_array_elements_text(o.veri->'d') v union all select v::int from jsonb_each(o.veri->'e') q, jsonb_array_elements_text(q.value) v union all select v::int from jsonb_each(o.veri->'a') q, jsonb_array_elements_text(q.value) v union all select v::int from jsonb_array_elements(o.veri->'m') q, jsonb_array_elements_text(q->'x') v union all select (o.veri->>'bt_')::int where o.veri ? 'bt_') w;
      if c <> 106 or x <> 106 then raise exception 'taş kayboldu % % oda % asama %: %', c, x, o.id, o.asama, o.veri; end if;
      if o.asama = 'sonuc' then el := el + 1; en_uzun_el := greatest(en_uzun_el, h); h := 0;
        if o.veri->'son'->>'k' is null then deste_bitti := deste_bitti + 1; else biten := biten + 1; okeyle := okeyle + (o.veri->'son'->>'okey')::boolean::int; ciftle := ciftle + (o.veri->'son'->>'cift')::boolean::int; elden := elden + (o.veri->'son'->>'elden')::boolean::int; end if;
        acan := acan + (select count(*) from jsonb_each(o.veri->'ac') q where q.value->>'t'='s'); cift_acan := cift_acan + (select count(*) from jsonb_each(o.veri->'ac') q where q.value->>'t'='c');
        if exists (select 1 from jsonb_each_text(o.veri->'cz')) then raise exception 'bilgisayara ceza yazılmış'; end if;
      end if;
      t0 := clock_timestamp(); o := oyun.ok_gec(o); d := extract(epoch from clock_timestamp() - t0) * 1000; if o.asama = 'sira' then hamle := hamle + 1; h := h + 1; ms_hamle := ms_hamle + d; ms_en := greatest(ms_en, d); end if;
      exit when o.durum <> 'oyunda';
    end loop;
    if o.durum <> 'bitti' then raise exception 'oyun bitmedi % %', o.id, o.asama; end if;
    delete from oyun.po_oda where id = o.id;
  end loop;
  ms_hamle := round(ms_hamle / hamle, 2); ms_en := round(ms_en, 1); return next;
end $f$;
\x on
select * from pg_temp.dene('okey', '{"puan":10}', :adet);
select * from pg_temp.dene('okey101', '{"el":5,"kat":false}', :adet);
select * from pg_temp.dene('okey101', '{"el":5,"kat":true}', :adet);
