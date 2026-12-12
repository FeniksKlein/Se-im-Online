-- 12.12.2026 — PASİF OYUNCULAR PARTİDEN ÇIKAR (sunucu; mağaza güncellemesi gerekmez)
-- Ercan: "1 hafta boyunca hesabına girmeyen oyuncular pasif olsun, hesaplamalara (imza toplama vs.) dahil edilmesin,
--         otomatik olarak partilerden çıkarılıp bağımsız kalsınlar."
-- Kararları: makam sahipleri (milletvekili, belediye başkanı, Meclis başkanvekili, genel başkan dahil) de çıkarılır;
--            ilk çıkarma 13 Aralık erken genel seçiminin resmî sonucundan sonra (23.00) başlar.
--  1) oyun.pasif_parti_cikis_tick(): ayarlar.pasif_gun (7) gündür girmeyen, partili ve yasaklı olmayan oyuncular
--     oyun._ayril ile partiden çıkar (normal "partiden ayrıl" ile aynı yol: GB/GBY/il görevi/bekleyen adaylık düşer).
--     Saatte bir, tek seferde en çok pasif_parti_cikis_parti (300) kişi; sunucu yükü yüksekse beklenir.
--     Toplu çıkışta kişi başı ajans haberi ve "partimizden ayrıldı" bildirimleri gönderilmez (oyun.pasif_toplu bayrağı);
--     çıkarılan oyuncuya tek bildirim, her partinin genel başkanına partisi için tek özet bildirim, Gündem'e tek olay.
--     Geri dönen oyuncu bağımsız kalır; isterse partiye kendisi yeniden katılır.
--  2) Dernek imza kampanyası eşiği (üyelerin 1/3'ü) pasif üyeleri saymaz.
--     (Parti imzası pkd_aktif_uye zaten son 3 günü, CB bağımsız imza hedefi son 72 saati sayıyor; parti tabanlı tüm
--      hesaplar pasifler partiden çıktığı için kendiliğinden pasifsiz olur.)

alter table oyun.ayarlar add column if not exists pasif_parti_cikis_bas timestamptz not null default timestamptz '2026-12-13 23:00:00+03';
alter table oyun.ayarlar add column if not exists pasif_parti_cikis_parti integer not null default 300;

create table if not exists bakim.fonksiyon_yedek_20261212 (ad text, tanim text, zaman timestamptz default now());

-- ───────────── Toplu çıkışta duyuru yağmurunu kes ─────────────
do $$
declare e jsonb; d text; r record;
  degisim jsonb := jsonb_build_array(
    jsonb_build_array('ajans_parti_degisim_trigger',
      ' if new.yasakli then return new;end if;',
      ' if new.yasakli then return new;end if;
 if current_setting(''oyun.pasif_toplu'', true) = ''1'' then return new; end if; /*PASIF_TOPLU*/'),
    jsonb_build_array('parti_gecis_tg',
      'if coalesce(eski.kapali, false) or ayni >= 3 then onemli := false; end if;',
      'if coalesce(eski.kapali, false) or ayni >= 3 or current_setting(''oyun.pasif_toplu'', true) = ''1'' /*PASIF_TOPLU*/ then onemli := false; end if;'),
    jsonb_build_array('sos_dernek_imza',
      'select count(*) into toplam from oyun.dernek_uyeler where dernek_id=d.id;',
      'select count(*) into toplam from oyun.dernek_uyeler du join oyun.profiller pr on pr.id=du.user_id where du.dernek_id=d.id and not oyun.pasif_mi(pr.son_gorulme); /*PASIF_IMZA*/'),
    jsonb_build_array('sos_dernek_durum',
      'select count(*) into n from oyun.dernek_uyeler where dernek_id=d.id;',
      'select count(*) into n from oyun.dernek_uyeler du join oyun.profiller pr on pr.id=du.user_id where du.dernek_id=d.id and not oyun.pasif_mi(pr.son_gorulme); /*PASIF_IMZA*/')
  );
begin
  for e in select * from jsonb_array_elements(degisim) loop
    for r in select p.oid from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname in ('oyun', 'public') and p.proname = e->>0 loop
      d := pg_get_functiondef(r.oid);
      if strpos(d, e->>1) > 0 and strpos(d, e->>2) = 0 then
        insert into bakim.fonksiyon_yedek_20261212(ad, tanim) values (e->>0, d);
        execute replace(d, e->>1, e->>2);
      end if;
    end loop;
  end loop;
end $$;

-- ───────────── Saatlik çıkarma ─────────────
create or replace function oyun.pasif_parti_cikis_tick()
returns integer language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare
  a oyun.ayarlar; t timestamptz := oyun.simdi(); r record; n int := 0; pa record; toplam int;
begin
  select * into a from oyun.ayarlar where id = 1;
  if t < a.pasif_parti_cikis_bas then return 0; end if;
  if not pg_try_advisory_xact_lock(hashtext('pasif_parti_cikis')) then return 0; end if;

  create temp table if not exists _pasif_cikan(user_id uuid, parti_id bigint, makam text) on commit drop;
  truncate _pasif_cikan;
  perform set_config('oyun.pasif_toplu', '1', true);

  for r in
    select pr.id, pr.parti_id, pr.kad
    from oyun.profiller pr
    where pr.parti_id is not null and not coalesce(pr.yasakli, false) and oyun.pasif_mi(pr.son_gorulme, t)
    order by pr.son_gorulme nulls first
    limit greatest(1, a.pasif_parti_cikis_parti)
  loop
    insert into _pasif_cikan values (r.id, r.parti_id,
      (select string_agg(oyun.makam_ad(m.tur, m.il_id, m.bakanlik), ', ') from oyun.makamlar m where m.user_id = r.id and m.bit is null));
    perform oyun._ayril(r.id, t);
    perform oyun.bildir(r.id, format('%s gündür oyuna girmediğin için %s partisinden çıkarıldın; artık bağımsızsın. İstersen Partiler''den yeniden katılabilirsin.',
      a.pasif_gun, coalesce((select p.kisa from oyun.partiler p where p.id = r.parti_id), 'partin')), t);
    n := n + 1;
  end loop;

  perform set_config('oyun.pasif_toplu', '0', true);
  if n = 0 then return 0; end if;

  -- Her partinin genel başkanına tek özet
  for pa in
    select c.parti_id, p.gb, p.kisa, count(*) k, count(c.makam) km
    from _pasif_cikan c join oyun.partiler p on p.id = c.parti_id group by c.parti_id, p.gb, p.kisa
  loop
    if pa.gb is not null then
      perform oyun.bildir(pa.gb, format('%s gündür oyuna girmeyen %s üye %s partisinden çıkarıldı%s. Pasif üyeler imza ve oylama hesaplarına girmez.',
        a.pasif_gun, pa.k, pa.kisa, case when pa.km > 0 then format(' (%s makam sahibi dahil; bağımsız olarak görevlerini sürdürür)', pa.km) else '' end), t);
    end if;
  end loop;

  select count(*) into toplam from _pasif_cikan;
  perform oyun.olay('parti', format('%s gündür oyuna girmeyen %s oyuncu partilerinden çıkarıldı ve bağımsız oldu.', a.pasif_gun, toplam), null, null, t);
  return n;
end $$;

revoke all on function oyun.pasif_parti_cikis_tick() from public, anon, authenticated;

do $$ begin
  perform cron.unschedule('pasif-parti-cikis') where exists (select 1 from cron.job where jobname = 'pasif-parti-cikis');
  perform cron.schedule('pasif-parti-cikis', '29 * * * *', 'select oyun.pasif_parti_cikis_tick() where oyun.yuk_seviye() < 2');
end $$;
