-- 09.12.2026 TEK SEFERLİK (kurulum dosyasına girmez): bekleyen MASAK dosyaları yeni puanla sıralanır; düşük riskliler izleme kaydına alınır,
-- aynı kişinin dosyaları en risklisinde birleşir. Elle açılan, el koyma önerisi bulunan ve şu an üstlenilmiş dosyalara dokunulmaz. Kayıt silinmez.
do $t$
declare t timestamptz := oyun.simdi(); esik int := (select masak_puan_esik from oyun.guvenlik_ayar where id = 1); r record; j jsonb; n1 int := 0; n2 int := 0; v_ana bigint;
begin
  for r in select * from oyun.masak where durum = 'yeni' and tur <> 'elle' order by id for update loop
    j := oyun.masak_onem(r.tur, r.user_id, r.karsi_id, r.tutar, r.zaman, r.id);
    update oyun.masak set puan = (j->>'puan')::int, puan_neden = j->'nedenler' where id = r.id;
  end loop;
  for r in select * from oyun.masak where durum = 'yeni' and tur <> 'elle' and puan < esik and oneri_veren is null
            and not (inceleyen is not null and inceleme_zaman > t - interval '30 minutes') order by id loop
    update oyun.masak set durum = 'izleme', karar_not = 'Düşük risk: izleme kaydına alındı (09.12.2026 düzeni).' where id = r.id;
    insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman, ayrinti) values (r.id, 'izleme', null, t, jsonb_build_object('not', 'Düşük risk puanı: ' || r.puan));
    n1 := n1 + 1;
  end loop;
  for r in select m.* from oyun.masak m where m.durum = 'yeni' and m.tur <> 'elle' and m.user_id is not null and m.oneri_veren is null
            and not (m.inceleyen is not null and m.inceleme_zaman > t - interval '30 minutes') order by m.puan, m.id desc loop
    select id into v_ana from oyun.masak where user_id = r.user_id and durum = 'yeni' and id <> r.id order by coalesce(puan, 100) desc, id limit 1;
    if v_ana is null then continue; end if;
    update oyun.masak set aciklama = left(aciklama || E'\n• ' || oyun.masak_tur_ad(r.tur) || ' (' || to_char(r.zaman at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || '): ' || r.aciklama, 4000) where id = v_ana;
    update oyun.masak set durum = 'izleme', ana_id = v_ana, karar_not = format('Açık dosya #%s içine eklendi.', v_ana) where id = r.id;
    insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman, ayrinti) values (r.id, 'izleme', null, t, jsonb_build_object('not', format('Dosya #%s ile birleştirildi', v_ana)));
    n2 := n2 + 1;
  end loop;
  raise notice 'izlemeye % , birleşen %', n1, n2;
end $t$;
