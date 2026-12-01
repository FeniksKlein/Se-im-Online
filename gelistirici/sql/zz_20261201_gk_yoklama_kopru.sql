-- =====================================================================
--  01.12.2026 21:10 · GENEL KURUL YOKLAMASI ESKİ DÜĞMEYİ SAYMIYORDU (acil)
--  Belirti: 21:00 açılış yoklaması 0/184 → "toplantı yeter sayısı yok", birleşime ara.
--  Sebep: Uygulamada Genel Kurul salonu / "Buradayım" (gk_buradayim) ekranı yok; vekiller
--  Meclis'teki "Yoklamaya katıl" düğmesine basıyor (meclis_yoklama), o kayıt gk_yoklama_kayit'a gitmiyordu.
--  Düzeltme (işaret gk_kopru):
--   • gk_yoklama_sonuc: bu birleşim açıldıktan sonra meclis_yoklama'ya kaydolan vekil, salonda (pusula) sayılır.
--   • meclis_yoklama(): açık birleşimde salona ve açık yoklamaya da yazar.
--  Canlı: gk_yoklama_eski_dugme_koprusu_20261201. O akşam birleşim 61'in ilk yoklaması hata yüzünden düştüğü için
--  yoklama_hata 0'a çekildi (bir tekrar hakkı; tek seferlik veri düzeltmesi, burada tekrarlanmaz).
-- =====================================================================
do $m$
declare d text; eski text := E'  on conflict do nothing;\n  insert into oyun.meclis_yoklama(gun, user_id, zaman)\n  select b.gun';
  yeni text := E'  on conflict do nothing;\n  -- gk_kopru: eski uygulamadaki "Yoklamaya katıl" (meclis_yoklama) bu birleşimde basan vekil salonda sayılır\n  insert into oyun.gk_yoklama_kayit(yoklama_id, user_id, zaman, pusula)\n  select y.id, my.user_id, t, true from oyun.meclis_yoklama my\n  where my.gun = b.gun and my.zaman >= coalesce(b.acilis, y.bas) and oyun.gk_vekil(my.user_id) and not oyun.gk_cikarilmis(my.user_id, b)\n  on conflict do nothing;\n  insert into oyun.meclis_yoklama(gun, user_id, zaman)\n  select b.gun';
begin
  d := pg_get_functiondef('oyun.gk_yoklama_sonuc(bigint,timestamptz)'::regprocedure);
  if position('gk_kopru' in d) = 0 then
    if position(eski in d) = 0 then raise exception 'gk_yoklama_sonuc tanımı değişmiş'; end if;
    execute replace(d, eski, yeni);
  end if;
end $m$;

create or replace function public.meclis_yoklama() returns jsonb
language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d jsonb := oyun.meclis_oturum_durum(oyun.simdi()); ek numeric := 0;
  b oyun.gk_birlesim; y oyun.gk_yoklama;
begin
  if not oyun.aktif_vekil(p.id) then
    raise exception 'Yoklamaya yalnız milletvekilleri katılır.'; end if;
  if not (d ->> 'acik')::boolean then
    raise exception 'Genel Kurul her akşam 21:00–22:00 arasında toplanır.'; end if;
  insert into oyun.meclis_yoklama(gun, user_id, zaman) values ((d ->> 'gun')::date, p.id, t) on conflict do nothing;
  if found then ek := oyun.kidem_ekle(p.id, 'meclis_yoklama'); end if;
  /* gk_kopru */
  begin
    b := oyun.gk_su_an();
    if b.id is not null and not oyun.gk_cikarilmis(p.id, b) and oyun.gk_vekil(p.id) then
      insert into oyun.gk_salonda(birlesim_id, user_id, son, vekil) values (b.id, p.id, t, true)
      on conflict (birlesim_id, user_id) do update set son = excluded.son, vekil = true;
      select * into y from oyun.gk_yoklama where birlesim_id = b.id and sonuc = 'acik' order by id desc limit 1;
      if y.id is not null then
        insert into oyun.gk_yoklama_kayit(yoklama_id, user_id, zaman) values (y.id, p.id, t) on conflict do nothing;
      end if;
      perform oyun.gk_kirlet();
    end if;
  exception when others then null;
  end;
  return jsonb_build_object('tamam', true, 'kidem', ek);
end $function$;
