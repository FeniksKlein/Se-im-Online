-- =====================================================================
-- 22.12.2026 · MAKAM GÖREVLERİ + KURUM ANKETİ
-- İstek (Ercan): "Genel başkan yardımcısı, Cumhurbaşkanı yardımcısı, belediye başkan yardımcısı, vali yardımcısı,
--   ticaret odası başkanı, baro başkanı: bunlara yeni görevler ver. Baronun mahkemeye seçeceği üyeyi baro içinde anketle
--   seçebilecekleri bir sistem hazırla. Partilerin kendi içlerinde görüş alabilecekleri, genel başkanın veya onun
--   yetkilendirdiği GBY'nin açabileceği bir anket sistemi getir. Bunu derneklere de getir. İl başkanlarına yeni görevler,
--   menüler ve özellikler tanımla. Büyükelçilere yeni menüler, yeni görevler, yeni hizmet alanları yarat. Yayına al."
--
-- 1) MAKAM GÖREVLERİ: makam ajandası (resmi_program_tur) artık şu makamları da tanır:
--      gby (genel başkan yardımcısı) · il_bsk (parti il başkanı) · oda_bsk (ticaret odası başkanı)
--      baro_bsk (baro başkanı) · elci (büyükelçi).  CB yardımcısı, vali yardımcısı ve belediye başkan yardımcısına yeni programlar.
--    Kurallar katalogdaki "ek" sütunundan okunur (kimler katılır, kime rapor gider, bedel hangi kasadan, dünya etkisi).
--    resmi_program_yap yeniden YAZILMAZ; iki satırı yerinde yamalanır, gerisi tetikleyicilerle çalışır.
-- 2) KURUM ANKETİ (kurum_anket_*): parti (tüm üyeler · yönetim · il) ve baro. Dernekler dünden beri kendi oylamasını
--    kullanıyor (dernek_oylama_*); ortak "Anketler" ekranı onları da gösterir, ikinci bir dernek sistemi KURULMAZ.
-- 3) BARO › YÜKSEK MAHKEME ÜYE ADAYI ANKETİ: baro başkanı adayları seçer, avukatlar oy verir. Kazanan "Baro'nun adayı"
--    olur; koltuk boşsa hemen, doluysa boşaldığı an kendiliğinden atanır. Eşitlikte kararı baro başkanı verir.
-- Bu dosya tekrar çalıştırılabilir. Oyuncu verisi (hesap, para, makam, kıdem) değiştirmez.
-- =====================================================================

-- ---------------------------------------------------------------- 1. katalog: ek kurallar
alter table oyun.resmi_program_tur add column if not exists ek jsonb not null default '{}'::jsonb;
comment on column oyun.resmi_program_tur.ek is
  'kitle: parti|parti_il|baro (kimler katılır) · hedef_sart: parti|baro · il_sart: teskilat · bedel (₺) + kasa: oda|baro · dunya: {iliski,guven,ticaret} · rapor: cb|amir|gb|yurutme|adalet|il_idare · kurum_bekleme (saat)';

-- ---------------------------------------------------------------- 2. kimin hangi makamı var
do $yedek$
begin
  insert into bakim.fonksiyon_yedek(zaman, aciklama, ad, tanim)
  select now(), '2026-12-22 makam görev anket', n.nspname || '.' || p.proname, pg_get_functiondef(p.oid)
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where ((n.nspname = 'oyun' and p.proname in ('rp_makamlar', 'resmi_program_panel_asil')) or (n.nspname = 'public' and p.proname = 'resmi_program_yap'))
     and position('/*MG_' in pg_get_functiondef(p.oid)) = 0;
exception when undefined_table then null;
end $yedek$;

create or replace function oyun.rp_makamlar(u uuid)
 returns table(makam text, il_id smallint, bakanlik text, unvan text)
 language sql stable security definer set search_path to ''
as $function$
  /*MG_MAKAM*/
  select m.tur, m.il_id, m.bakanlik,
         case m.tur when 'cb' then 'Cumhurbaşkanı'
                    when 'cb_yardimcisi' then 'Cumhurbaşkanı Yardımcısı'
                    when 'bakan' then (select replace(b.ad,'Bakanlığı','Bakanı') from oyun.bakanliklar b where b.kod=m.bakanlik)
                    when 'tbmm' then 'TBMM Başkanı'
                    when 'mv' then (select i.ad||' Milletvekili' from oyun.iller i where i.id=m.il_id)
                    when 'bel' then (select i.ad||' Belediye Başkanı' from oyun.iller i where i.id=m.il_id) end
  from oyun.makamlar m
  where m.user_id = u and m.bit is null and m.tur in ('cb','cb_yardimcisi','bakan','tbmm','mv','bel')
  union all
  select 'vali', a.il_id, null, i.ad || ' Valisi'
  from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
  where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
  union all
  select y.tur || '_yrd', y.il_id, y.bakanlik, oyun.makam_yrd_ad(y.tur, y.bakanlik, y.il_id)
  from oyun.makam_yardimci y where y.user_id = u and y.bitis is null and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)
  union all
  select 'asgari_kom', null::smallint, null, 'Asgari ücret · ' || coalesce('oyun ' || oyun.tl(k.oy) || ' ₺', oyun.asgari_kesim_ad(k.kesim) || ' kesimi')
  from oyun.asgari_komisyon_uye k join oyun.asgari_komisyon c on c.id = k.komisyon_id and c.durum = 'acik' and c.bit > oyun.simdi() where k.user_id = u
  -- 22.12.2026: parti, oda, baro ve büyükelçilik makamları. Parti makamlarında "bakanlik" = parti kimliği,
  -- oda başkanında oda kimliği (0 = Birlik), büyükelçide ülke kodu.
  union all
  select 'gby', null::smallint, g.parti_id::text, pa.kisa || ' ' || coalesce(nullif(btrim(g.gorev), '') || ' ', '') || 'Genel Başkan Yardımcısı'
  from oyun.parti_gby g join oyun.partiler pa on pa.id = g.parti_id and not pa.kapali
  join oyun.profiller p on p.id = g.user_id and p.parti_id = g.parti_id
  where g.user_id = u
  union all
  select 'il_bsk', i.il_id, i.parti_id::text, pa.kisa || ' ' || il.ad || ' İl Başkanı'
  from oyun.il_baskanlik i join oyun.partiler pa on pa.id = i.parti_id and not pa.kapali
  join oyun.profiller p on p.id = i.user_id and p.parti_id = i.parti_id
  join oyun.iller il on il.id = i.il_id
  where i.user_id = u and i.aktif
  union all
  select 'oda_bsk', nullif(o.il_id, 0)::smallint, o.il_id::text, oyun.oda_ad(o.il_id) || ' Başkanı'
  from oyun.oda o where o.baskan = u
  union all
  select 'baro_bsk', null::smallint, null::text, b.ad || ' Başkanı'
  from oyun.baro b where b.id = 1 and oyun.baro_baskan() = u
  union all
  select 'elci', null::smallint, m.bakanlik, du.ad || ' Büyükelçisi'
  from oyun.makamlar m join oyun.dunya_ulke du on du.kod = m.bakanlik
  where m.user_id = u and m.bit is null and m.tur = 'elci'
$function$;

-- Bir programa kim katılabilir? (kitle yoksa herkes)
create or replace function oyun.rp_kitle_uygun(p_kod text, p_bakanlik text, u uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select case k.ek->>'kitle'
      when 'parti' then exists (select 1 from oyun.profiller p where p.id = u and p.parti_id::text = p_bakanlik)
      when 'parti_il' then exists (select 1 from oyun.profiller p where p.id = u and p.parti_id::text = p_bakanlik)
      when 'baro' then oyun.baro_uyesi(u)
      else true end
    from oyun.resmi_program_tur k where k.kod = p_kod), true)
$$;

create or replace function oyun.resmi_program_panel_asil()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $function$
/*MG_PANEL*/
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object(
    'makamlar', coalesce((select jsonb_agg(jsonb_build_object('makam', r.makam, 'unvan', r.unvan, 'il_id', r.il_id,
        'il', (select ad from oyun.iller where id = r.il_id), 'bakanlik', r.bakanlik,
        'kasa', case r.makam when 'cb' then (select round(hazine,1) from oyun.ulke where id=1)
                             when 'bakan' then (select round(kasa,1) from oyun.bakanlik_kasa where kod = r.bakanlik)
                             when 'bel' then (select round(kasa,3) from oyun.il_durum where il_id = r.il_id) end,
        'kasa_tl', case r.makam when 'oda_bsk' then (select round(o.kasa) from oyun.oda o where o.il_id = r.bakanlik::smallint)
                                when 'baro_bsk' then (select round(b.kasa) from oyun.baro b where b.id = 1) end,
        'programlar', (select coalesce(jsonb_agg(jsonb_build_object('kod', k.kod, 'ad', k.ad, 'kategori', k.kategori, 'aciklama', k.aciklama,
            'kaynak', k.kaynak, 'maliyet', oyun.rp_maliyet(k, r.il_id), 'il_mod', k.il_mod, 'hedef', k.hedef, 'katilim_saat', k.katilim_saat,
            'etki', k.etki, 'il_etki', k.il_etki, 'kidem_hedef', k.kidem_hedef, 'kidem_katilim', k.kidem_katilim, 'nisan', k.nisan, 'ek', k.ek,
            'secenekler', case when k.kod = 'au_oy' then (select jsonb_agg(z->'m') from oyun.asgari_komisyon c, jsonb_array_elements(c.secenekler) z where c.durum = 'acik') else k.secenekler end, 'metin_ipucu', k.metin_ipucu, 'bekleme_saat', k.bekleme_saat,
            'hazir', (select max(x.zaman) + make_interval(hours => k.bekleme_saat) from oyun.resmi_program x where x.user_id = p.id and x.kod = k.kod))
            order by k.sira), '[]'::jsonb) from oyun.resmi_program_tur k where k.makam = r.makam and oyun.rp_gorunur(k.kod, r.makam, r.bakanlik, r.il_id)))
        order by array_position(array['asgari_kom','cb','cb_yardimcisi','tbmm','bakan','vali','bel','elci','bakan_yrd','vali_yrd','bel_yrd','mv','gby','il_bsk','oda_bsk','baro_bsk'], r.makam))
      from oyun.rp_makamlar(p.id) r), '[]'::jsonb),
    'acik', coalesce((select jsonb_agg(oyun.rp_json(x, p.id) order by x.katilim_bit) from oyun.resmi_program x
      where x.katilim_bit > t and (x.il_id is null or x.il_id = p.il_id) and oyun.rp_kitle_uygun(x.kod, x.bakanlik, p.id)), '[]'::jsonb),
    'akis', coalesce((select jsonb_agg(oyun.rp_json(x, p.id) order by x.zaman desc) from
      (select * from oyun.resmi_program order by zaman desc limit 30) x), '[]'::jsonb),
    'nisanlarim', public.oyuncu_nisanlari(p.kad)
  );
end $function$;

-- ---------------------------------------------------------------- 3. tetikleyiciler: ek kurallar
create index if not exists resmi_program_kurum_ix on oyun.resmi_program(kod, bakanlik, zaman desc);

create or replace function oyun.rp_ek_once_tg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare k oyun.resmi_program_tur; e jsonb; v_parti bigint; v_bedel numeric; v_oda smallint; v_saat int;
begin
  select * into k from oyun.resmi_program_tur where kod = new.kod;
  e := coalesce(k.ek, '{}'::jsonb);
  if e = '{}'::jsonb then return new; end if;
  if e ? 'rapor' and coalesce(char_length(btrim(new.metin)), 0) < 10 then
    raise exception 'Bu görevde notunu yazmalısın (en az 10 karakter); yazdığın not ilgili makama iletilir.';
  end if;
  if new.makam in ('gby', 'il_bsk') and new.bakanlik ~ '^[0-9]+$' then v_parti := new.bakanlik::bigint; end if;
  if e->>'il_sart' = 'teskilat' and new.il_id is not null and v_parti is not null and not oyun.teskilat_var(v_parti, new.il_id) then
    raise exception 'Partinin bu ilde teşkilatı yok. Önce o ilde il teşkilatı açılmalı.';
  end if;
  if new.hedef is not null and e->>'hedef_sart' = 'parti'
     and not exists (select 1 from oyun.profiller h where h.id = new.hedef and h.parti_id = v_parti) then
    raise exception 'Bu belge yalnız kendi partinin üyesine verilebilir.';
  end if;
  if new.hedef is not null and e->>'hedef_sart' = 'baro' and not oyun.baro_uyesi(new.hedef) then
    raise exception 'Bu belge yalnız baroya kayıtlı bir avukata verilebilir.';
  end if;
  v_saat := nullif(e->>'kurum_bekleme', '')::int;
  if v_saat is not null and exists (select 1 from oyun.resmi_program x where x.kod = new.kod and x.bakanlik is not distinct from new.bakanlik
        and x.il_id is not distinct from new.il_id and x.zaman > new.zaman - make_interval(hours => v_saat)) then
    raise exception 'Bu program son % saat içinde % zaten düzenlendi; kalabalık olmasın diye araya süre konuyor.', v_saat,
      case when new.makam in ('gby', 'il_bsk') then 'partinde' || case when new.il_id is not null then ' (bu ilde)' else '' end else 'kurumunda' end;
  end if;
  v_bedel := coalesce(nullif(e->>'bedel', '')::numeric, 0);
  if v_bedel > 0 and e->>'kasa' = 'oda' and new.bakanlik ~ '^[0-9]+$' then
    v_oda := new.bakanlik::smallint;
    update oyun.oda set kasa = kasa - v_bedel, toplam_harcama = toplam_harcama + v_bedel where il_id = v_oda and kasa >= v_bedel;
    if not found then raise exception 'Oda kasasında yeterli para yok (% ₺ gerekli).', oyun.tl(v_bedel); end if;
    insert into oyun.oda_hareket(il_id, zaman, tutar, tur, aciklama, user_id) values (v_oda, new.zaman, -v_bedel, 'program', k.ad, new.user_id);
  elsif v_bedel > 0 and e->>'kasa' = 'baro' then
    if not exists (select 1 from oyun.baro where id = 1 and kasa >= v_bedel) then raise exception 'Baro kasasında yeterli para yok (% ₺ gerekli).', oyun.tl(v_bedel); end if;
    perform oyun.baro_kasa(-v_bedel, 'program', k.ad, new.user_id);
  end if;
  return new;
end $$;

create or replace function oyun.rp_ek_sonra_tg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare k oyun.resmi_program_tur; e jsonb; d jsonb; u oyun.dunya_ulke; bas text; v_parti bigint; x uuid; v_metin text; v_kitle text;
begin
  select * into k from oyun.resmi_program_tur where kod = new.kod;
  e := coalesce(k.ek, '{}'::jsonb);
  if e = '{}'::jsonb then return null; end if;
  bas := coalesce(new.unvan, '') || ' ' || coalesce(oyun.gorunen_ad(new.user_id), '');
  if new.makam in ('gby', 'il_bsk') and new.bakanlik ~ '^[0-9]+$' then v_parti := new.bakanlik::bigint; end if;

  -- Büyükelçi: görev yaptığı ülkeyle ilişkiye küçük katkı
  if new.makam = 'elci' and e ? 'dunya' then
    begin
      d := e->'dunya';
      update oyun.dunya_ulke set
          iliski = oyun.sinir(iliski + coalesce((d->>'iliski')::numeric, 0), -100, 100),
          guven = oyun.sinir(guven + coalesce((d->>'guven')::numeric, 0), 0, 100),
          ticaret = oyun.sinir(ticaret + coalesce((d->>'ticaret')::numeric, 0), 0, 100)
        where kod = new.bakanlik returning * into u;
      if u.kod is not null then
        insert into oyun.dunya_haber(ulke_kod, tur, baslik, metin, etki)
        values (u.kod, 'elci', u.ad || ': ' || k.ad, bas || ', ' || k.ad || ' düzenledi.' || coalesce(' ' || new.metin, ''), d);
        perform oyun.dunya_endeks_hesapla(); perform oyun.dunya_onbellek_yap();
      end if;
    exception when others then null;
    end;
  end if;

  -- Rapor: programın notu ilgili üst makama bildirim olarak gider
  if e ? 'rapor' then
    v_metin := format('%s · %s%s%s', bas, k.ad, coalesce(' — ' || (select ad from oyun.iller where id = new.il_id), ''), coalesce(': ' || new.metin, '.'));
    for x in
      select distinct z.id from (
        select oyun.yurutme_user() id where e->>'rapor' in ('cb', 'yurutme')
        union all select m.user_id from oyun.makamlar m where e->>'rapor' = 'yurutme' and m.tur = 'bakan' and m.bakanlik = 'disisleri' and m.bit is null
        union all select m.user_id from oyun.makamlar m where e->>'rapor' = 'adalet' and m.tur = 'bakan' and m.bakanlik = 'adalet' and m.bit is null
        union all select oyun.makam_yrd_amir(replace(new.makam, '_yrd', ''), new.bakanlik, new.il_id) where e->>'rapor' = 'amir' and new.makam in ('vali_yrd', 'bel_yrd', 'bakan_yrd')
        union all select pa.gb from oyun.partiler pa where e->>'rapor' = 'gb' and pa.id = v_parti
        union all select y.user_id from oyun.parti_gby_yetki y join oyun.parti_gby g on g.parti_id = y.parti_id and g.user_id = y.user_id
                   where e->>'rapor' = 'gb' and new.makam = 'il_bsk' and y.parti_id = v_parti and y.yetki = 'teskilat' and y.aktif
        union all select oyun.makam_yrd_amir('vali', null, new.il_id) where e->>'rapor' = 'il_idare' and new.il_id is not null
        union all select oyun.makam_yrd_amir('bel', null, new.il_id) where e->>'rapor' = 'il_idare' and new.il_id is not null
        union all select oyun.yurutme_user() where e->>'rapor' = 'il_idare' and new.il_id is null
      ) z where z.id is not null and z.id <> new.user_id
    loop
      perform oyun.bildir(x, left(v_metin, 1200), new.zaman);
    end loop;
  end if;

  -- Katılıma açık, belli bir kitleye özel programlar: yalnız o kitleye haber gider
  v_kitle := e->>'kitle';
  if new.katilim_bit is not null and v_kitle is not null then
    v_metin := format('%s: %s%s. %s saat içinde Devlet › Protokol ekranından katılabilirsin.', bas, k.ad,
                      coalesce(' — ' || (select ad from oyun.iller where id = new.il_id), ''), k.katilim_saat);
    if v_kitle in ('parti', 'parti_il') and v_parti is not null then
      insert into oyun.bildirimler(user_id, zaman, metin)
        select pr.id, new.zaman, v_metin from oyun.profiller pr
         where pr.parti_id = v_parti and pr.id <> new.user_id and not pr.yasakli and (new.il_id is null or pr.il_id = new.il_id);
    elsif v_kitle = 'baro' then
      insert into oyun.bildirimler(user_id, zaman, metin)
        select b.user_id, new.zaman, v_metin from oyun.baro_uyeleri b join oyun.profiller pr on pr.id = b.user_id and not pr.yasakli
         where b.durum = 'aktif' and b.user_id <> new.user_id;
    end if;
  end if;
  return null;
end $$;

create or replace function oyun.rp_katilim_kitle_tg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare x oyun.resmi_program; v_kitle text;
begin
  select * into x from oyun.resmi_program where id = new.program_id;
  if x.id is null or oyun.rp_kitle_uygun(x.kod, x.bakanlik, new.user_id) then return new; end if;
  select ek->>'kitle' into v_kitle from oyun.resmi_program_tur where kod = x.kod;
  raise exception '%', case v_kitle when 'baro' then 'Bu programa yalnız baroya kayıtlı avukatlar katılabilir.'
                                    else 'Bu programa yalnız düzenleyen partinin üyeleri katılabilir.' end;
end $$;

drop trigger if exists rp_ek_once on oyun.resmi_program;
create trigger rp_ek_once before insert on oyun.resmi_program for each row execute function oyun.rp_ek_once_tg();
drop trigger if exists rp_ek_sonra on oyun.resmi_program;
create trigger rp_ek_sonra after insert on oyun.resmi_program for each row execute function oyun.rp_ek_sonra_tg();
drop trigger if exists rp_katilim_kitle on oyun.resmi_program_katilim;
create trigger rp_katilim_kitle before insert on oyun.resmi_program_katilim for each row execute function oyun.rp_katilim_kitle_tg();

-- ---------------------------------------------------------------- 4. resmi_program_yap: iki satırlık yerinde yama
-- (a) kitleye özel programda bütün ile bildirim gitmez (yukarıdaki tetikleyici doğru kitleye gönderir);
-- (b) parti, oda ve baro programları Resmî Gazete'de yayımlanmaz (devlet makamı değiller).
do $yama$
declare d text; y text; a1 text := '  if il is not null and k.katilim_saat > 0 then';
        a2 text := '  if k.nisan is not null or k.katilim_saat > 0 or k.kategori = ''Diplomasi'' then';
begin
  select pg_get_functiondef(p.oid) into d from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname = 'resmi_program_yap';
  if d is null then raise exception 'resmi_program_yap bulunamadı.'; end if;
  if position('/*MG_KITLE*/' in d) > 0 then return; end if;
  if (length(d) - length(replace(d, a1, ''))) / length(a1) <> 1 then raise exception 'resmi_program_yap: 1. yama noktası bulunamadı (il bildirimi).'; end if;
  if (length(d) - length(replace(d, a2, ''))) / length(a2) <> 1 then raise exception 'resmi_program_yap: 2. yama noktası bulunamadı (gazete).'; end if;
  y := replace(d, a1, '  if il is not null and k.katilim_saat > 0 and not (k.ek ? ''kitle'') /*MG_KITLE*/ then');
  y := replace(y, a2, '  if (k.nisan is not null or k.katilim_saat > 0 or k.kategori = ''Diplomasi'') and k.makam not in (''gby'', ''il_bsk'', ''oda_bsk'', ''baro_bsk'') /*MG_GAZETE*/ then');
  execute y;
end $yama$;

-- ---------------------------------------------------------------- 5. görev kataloğu
insert into oyun.resmi_program_tur(kod, makam, kategori, ad, aciklama, sira, bekleme_saat, kaynak, maliyet, il_mod, hedef, katilim_saat, etki, il_etki, kidem_yapan, kidem_hedef, kidem_katilim, nisan, secenekler, metin_ipucu, ek)
select v.kod, v.makam, v.kategori, v.ad, v.aciklama, v.sira, v.bekleme_saat, 'yok', 0, v.il_mod, v.hedef, v.katilim_saat, v.etki::jsonb, v.il_etki::jsonb, v.kidem_yapan, v.kidem_hedef, v.kidem_katilim, v.nisan,
       case when v.ulke then (select secenekler from oyun.resmi_program_tur where kod = 'cb_devlet_konugu') end, v.metin_ipucu, v.ek::jsonb
from (values
  -- ===== Cumhurbaşkanı Yardımcısı
  ('cy_koordinasyon', 'cb_yardimcisi', 'Program', 'Bakanlıklar arası koordinasyon toplantısı', 'Bakanları ve yardımcılarını aynı masada toplarsın; geciken işler için takvim çıkar. Toplumsal memnuniyete küçük katkı. Toplantı notun Cumhurbaşkanına bildirim olarak gider.', 2, 72, 'yok', false, 0, '{"memnuniyet":0.05}', '{}', 0.2, 0, 0, null, false, 'Toplantının gündemi ve çıkan sonuç', '{"rapor":"cb"}'),
  ('cy_il', 'cb_yardimcisi', 'Ziyaret', 'İl ziyareti ve yatırım izleme', 'Seçtiğin ilde süren kamu yatırımlarını yerinde incelersin. İlin memnuniyeti ve gelişimi biraz artar; gördüklerin Cumhurbaşkanına raporlanır.', 3, 48, 'sec', false, 0, '{}', '{"memnuniyet":0.4,"gelisim":0.1}', 0.2, 0, 0, null, false, 'Yerinde görülen işler', '{"rapor":"cb"}'),
  ('cy_stk', 'cb_yardimcisi', 'Program', 'Sivil toplum ve meslek örgütleri buluşması', 'Dernek, oda, sendika ve baro temsilcilerini Külliye''de dinlersin. 4 saat boyunca herkes katılabilir; katılanlar kıdem kazanır.', 4, 96, 'yok', false, 4, '{"memnuniyet":0.05}', '{}', 0.2, 0, 0.25, null, false, 'Buluşmanın konusu', '{}'),
  ('cy_heyet', 'cb_yardimcisi', 'Diplomasi', 'Yabancı heyet kabulü', 'Cumhurbaşkanı adına yabancı bir heyeti kabul edersin. Ekonomiye küçük katkı.', 5, 96, 'yok', false, 0, '{"buyume":0.02}', '{}', 0.2, 0, 0, null, true, null, '{}'),
  ('cy_brifing', 'cb_yardimcisi', 'Program', 'Cumhurbaşkanına haftalık brifing', 'Haftanın işlerini ve önerilerini yazılı olarak Cumhurbaşkanına sunarsın. Yazdığın not Cumhurbaşkanına bildirim olarak gider ve resmî kayda geçer.', 6, 168, 'yok', false, 0, '{}', '{}', 0.3, 0, 0, null, false, 'Brifing notu', '{"rapor":"cb"}'),
  ('cy_takdir', 'cb_yardimcisi', 'Nişan', 'Cumhurbaşkanlığı Takdir Belgesi', 'Devlete ve topluma katkı sunan bir oyuncuya Cumhurbaşkanlığı adına takdir belgesi verirsin. Oyuncu kartında kalıcı görünür.', 7, 72, 'yok', true, 0, '{}', '{}', 0, 1, 0, 'Cumhurbaşkanlığı Takdir Belgesi', false, 'Belgenin gerekçesi', '{}'),
  -- ===== Vali Yardımcısı
  ('vy_muhtar', 'vali_yrd', 'Program', 'Muhtarları dinleme günü', 'İlin muhtarlarını valilikte dinlersin. İlde yaşayanlar 4 saat içinde katılabilir; ilin memnuniyeti biraz artar.', 3, 72, 'kendi', false, 4, '{}', '{"memnuniyet":0.2}', 0.15, 0, 0.25, null, false, 'Toplantının gündemi', '{}'),
  ('vy_denetim', 'vali_yrd', 'Ziyaret', 'Kamu kurumu denetimi', 'İldeki bir kamu kurumunu habersiz denetlersin. Tespitlerin valiye bildirim olarak gider.', 4, 72, 'kendi', false, 0, '{}', '{"memnuniyet":0.2}', 0.15, 0, 0, null, false, 'Denetlenen kurum ve tespitler', '{"rapor":"amir"}'),
  ('vy_okul', 'vali_yrd', 'Ziyaret', 'Okul ve yurt ziyareti', 'Bir okulu ya da öğrenci yurdunu ziyaret edip eksikleri not alırsın.', 5, 72, 'kendi', false, 0, '{}', '{"memnuniyet":0.2}', 0.15, 0, 0, null, false, 'Ziyaret edilen yer ve not', '{}'),
  ('vy_esnaf', 'vali_yrd', 'Ziyaret', 'Çarşı ve esnaf denetimi', 'Çarşıda fiyat ve etiket denetimine çıkarsın; esnafın sorunlarını dinlersin.', 6, 96, 'kendi', false, 0, '{}', '{"memnuniyet":0.1,"gelisim":0.1}', 0.15, 0, 0, null, false, 'Denetim notu', '{}'),
  ('vy_rapor', 'vali_yrd', 'Program', 'Valiye il durum raporu', 'İlin güncel durumunu, sorunları ve önerilerini yazılı olarak valiye sunarsın. Not valiye bildirim olarak gider.', 7, 48, 'kendi', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Raporun özeti', '{"rapor":"amir"}'),
  ('vy_tesekkur', 'vali_yrd', 'Nişan', 'Valilik Teşekkür Yazısı', 'İle katkı sunan bir oyuncuya valilik adına teşekkür yazısı verirsin. Oyuncu kartında görünür.', 8, 72, 'yok', true, 0, '{}', '{}', 0, 0.4, 0, 'Valilik Teşekkür Yazısı', false, 'Yazının gerekçesi', '{}'),
  -- ===== Belediye Başkan Yardımcısı
  ('ly_muhtar', 'bel_yrd', 'Program', 'Muhtarlarla saha toplantısı', 'Mahalle muhtarlarıyla ihtiyaçları yerinde konuşursun. İlde yaşayanlar 4 saat içinde katılabilir.', 3, 72, 'kendi', false, 4, '{}', '{"memnuniyet":0.2}', 0.15, 0, 0.25, null, false, 'Toplantının gündemi', '{}'),
  ('ly_esnaf', 'bel_yrd', 'Ziyaret', 'Esnaf ve pazar yeri denetimi', 'Pazar yerlerini ve çarşıyı denetler, esnafın belediyeden beklentilerini dinlersin.', 4, 72, 'kendi', false, 0, '{}', '{"memnuniyet":0.2}', 0.15, 0, 0, null, false, 'Denetim notu', '{}'),
  ('ly_santiye', 'bel_yrd', 'Ziyaret', 'Şantiye ve hizmet denetimi', 'Belediyenin süren işlerini (yol, park, altyapı) yerinde denetlersin. Tespitlerin başkana bildirim olarak gider.', 5, 96, 'kendi', false, 0, '{}', '{"memnuniyet":0.1,"gelisim":0.1}', 0.15, 0, 0, null, false, 'Denetlenen iş ve tespitler', '{"rapor":"amir"}'),
  ('ly_sosyal', 'bel_yrd', 'Hizmet', 'Sosyal yardım ve ev ziyaretleri', 'İhtiyaç sahibi aileleri ziyaret eder, belediyenin yardımlarını yerine ulaştırırsın.', 6, 72, 'kendi', false, 0, '{}', '{"memnuniyet":0.2}', 0.15, 0, 0, null, false, 'Ziyaret notu', '{}'),
  ('ly_rapor', 'bel_yrd', 'Program', 'Başkana çalışma raporu', 'Yaptığın işleri ve şehrin sorunlarını yazılı olarak belediye başkanına sunarsın. Not başkana bildirim olarak gider.', 7, 48, 'kendi', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Raporun özeti', '{"rapor":"amir"}'),
  ('ly_tesekkur', 'bel_yrd', 'Nişan', 'Belediye Teşekkür Belgesi', 'Şehre katkı sunan bir oyuncuya belediye adına teşekkür belgesi verirsin. Oyuncu kartında görünür.', 8, 72, 'yok', true, 0, '{}', '{}', 0, 0.4, 0, 'Belediye Teşekkür Belgesi', false, 'Belgenin gerekçesi', '{}'),
  -- ===== Genel Başkan Yardımcısı (parti)
  ('gy_il', 'gby', 'Program', 'İl teşkilatı istişare toplantısı', 'Seçtiğin ilde partinin üyeleriyle toplanırsın. O ilde yaşayan parti üyeleri 4 saat içinde katılabilir; katılanlar kıdem kazanır. Partinin o ilde teşkilatı olmalı.', 1, 48, 'sec', false, 4, '{}', '{}', 0.15, 0, 0.25, null, false, 'Toplantının gündemi', '{"kitle":"parti_il","il_sart":"teskilat","kurum_bekleme":12}'),
  ('gy_akademi', 'gby', 'Program', 'Siyaset akademisi semineri', 'Bütün parti üyelerine açık eğitim semineri düzenlersin. Üyeler 6 saat içinde katılabilir; katılanlar kıdem kazanır.', 2, 120, 'yok', false, 6, '{}', '{}', 0.2, 0, 0.25, null, false, 'Seminerin konusu', '{"kitle":"parti","kurum_bekleme":24}'),
  ('gy_saha', 'gby', 'Ziyaret', 'Saha çalışması ve il raporu', 'Seçtiğin ilde teşkilatı ve sahayı yerinde görürsün. Yazdığın not Genel Başkana bildirim olarak gider.', 3, 48, 'sec', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Sahada görülenler ve öneriler', '{"il_sart":"teskilat","rapor":"gb"}'),
  ('gy_brifing', 'gby', 'Program', 'Genel Başkana çalışma raporu', 'Görev alanındaki işleri ve önerilerini yazılı olarak Genel Başkana sunarsın. Not Genel Başkana bildirim olarak gider.', 4, 72, 'yok', false, 0, '{}', '{}', 0.2, 0, 0, null, false, 'Raporun özeti', '{"rapor":"gb"}'),
  ('gy_kabul', 'gby', 'Kabul', 'Genel merkezde kabul', 'Bir oyuncuyu partinin genel merkezinde kabul edersin. Kabul edilen kıdem kazanır.', 5, 12, 'yok', true, 0, '{}', '{}', 0.1, 0.3, 0, null, false, 'Görüşmenin konusu', '{}'),
  ('gy_berat', 'gby', 'Nişan', 'Parti Hizmet Beratı', 'Partiye emek veren bir üyeye hizmet beratı verirsin. Oyuncu kartında görünür. Yalnız kendi partinin üyesine verilebilir.', 6, 72, 'yok', true, 0, '{}', '{}', 0, 0.5, 0, 'Parti Hizmet Beratı', false, 'Beratın gerekçesi', '{"hedef_sart":"parti"}'),
  -- ===== Parti İl Başkanı
  ('ib_danisma', 'il_bsk', 'Program', 'İl danışma meclisi', 'İlindeki parti üyelerini toplar, gündemi birlikte konuşursun. İlinde yaşayan parti üyeleri 6 saat içinde katılabilir; katılanlar kıdem kazanır.', 1, 72, 'kendi', false, 6, '{}', '{}', 0.2, 0, 0.25, null, false, 'Toplantının gündemi', '{"kitle":"parti_il","kurum_bekleme":12}'),
  ('ib_rozet', 'il_bsk', 'Tören', 'Yeni üye rozet töreni', 'Partiye yeni katılan üyelere rozetlerini takarsın. İlinde yaşayan parti üyeleri 4 saat içinde katılabilir.', 2, 120, 'kendi', false, 4, '{}', '{}', 0.15, 0, 0.25, null, false, 'Törenin notu', '{"kitle":"parti_il","kurum_bekleme":12}'),
  ('ib_mahalle', 'il_bsk', 'Ziyaret', 'Mahalle ve ev ziyaretleri', 'Mahalle mahalle dolaşıp vatandaşı dinlersin; partinin sahadaki yüzü olursun.', 3, 24, 'kendi', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Ziyaret edilen mahalle ve not', '{}'),
  ('ib_esnaf', 'il_bsk', 'Ziyaret', 'Esnaf ve kanaat önderleri ziyareti', 'İlin esnafını, muhtarlarını ve sözü dinlenen isimlerini ziyaret edersin.', 4, 48, 'kendi', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Ziyaret notu', '{}'),
  ('ib_rapor', 'il_bsk', 'Program', 'Genel merkeze il raporu', 'İlin durumunu (üyeler, sorunlar, talepler) yazılı olarak genel merkeze sunarsın. Not Genel Başkana ve teşkilattan sorumlu yardımcıya bildirim olarak gider.', 5, 48, 'kendi', false, 0, '{}', '{}', 0.2, 0, 0, null, false, 'Raporun özeti', '{"rapor":"gb"}'),
  ('ib_kabul', 'il_bsk', 'Kabul', 'İl başkanlığında kabul', 'Bir oyuncuyu il başkanlığında kabul edersin. Kabul edilen kıdem kazanır.', 6, 12, 'yok', true, 0, '{}', '{}', 0.1, 0.3, 0, null, false, 'Görüşmenin konusu', '{}'),
  ('ib_berat', 'il_bsk', 'Nişan', 'Teşkilat Emek Beratı', 'İl teşkilatına emek veren bir üyeye berat verirsin. Oyuncu kartında görünür. Yalnız kendi partinin üyesine verilebilir.', 7, 72, 'yok', true, 0, '{}', '{}', 0, 0.4, 0, 'Teşkilat Emek Beratı', false, 'Beratın gerekçesi', '{"hedef_sart":"parti"}'),
  -- ===== Ticaret Odası Başkanı
  ('ob_sektor', 'oda_bsk', 'Program', 'Sektör buluşması', 'İlin iş insanlarını ve esnafını bir araya getirirsin. İlde yaşayan herkes 4 saat içinde katılabilir; ilin gelişimi biraz artar. Bedeli (10.000 ₺) oda kasasından karşılanır.', 1, 96, 'kendi', false, 4, '{}', '{"gelisim":0.1}', 0.2, 0, 0.25, null, false, 'Buluşmanın konusu', '{"bedel":10000,"kasa":"oda"}'),
  ('ob_ziyaret', 'oda_bsk', 'Ziyaret', 'Üye işyeri ziyareti', 'Odaya üye bir işyerini ziyaret edip sorunlarını yerinde dinlersin.', 2, 24, 'kendi', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Ziyaret edilen işyeri ve not', '{}'),
  ('ob_sanayi', 'oda_bsk', 'Ziyaret', 'Sanayi bölgesi incelemesi', 'Sanayi bölgesini gezip yatırım engellerini tespit edersin. İlin gelişimi biraz artar.', 3, 72, 'kendi', false, 0, '{}', '{"gelisim":0.1}', 0.15, 0, 0, null, false, 'İnceleme notu', '{}'),
  ('ob_istisare', 'oda_bsk', 'Program', 'Vali ve belediye başkanıyla ekonomi istişaresi', 'İş dünyasının taleplerini ilin yöneticilerine iletirsin. Yazdığın talepler valiye ve belediye başkanına bildirim olarak gider.', 4, 96, 'kendi', false, 0, '{}', '{"memnuniyet":0.1}', 0.2, 0, 0, null, false, 'İletilen talepler', '{"rapor":"il_idare"}'),
  ('ob_kabul', 'oda_bsk', 'Kabul', 'Oda başkanlığında kabul', 'Bir oyuncuyu oda başkanlığında kabul edersin. Kabul edilen kıdem kazanır.', 5, 12, 'yok', true, 0, '{}', '{}', 0.1, 0.3, 0, null, false, 'Görüşmenin konusu', '{}'),
  ('ob_odul', 'oda_bsk', 'Nişan', 'Ticaret Odası Başarı Ödülü', 'İlin ekonomisine katkı sunan bir iş insanına oda adına başarı ödülü verirsin. Oyuncu kartında görünür.', 6, 168, 'yok', true, 0, '{}', '{}', 0, 0.8, 0, 'Ticaret Odası Başarı Ödülü', false, 'Ödülün gerekçesi', '{}'),
  -- ===== Baro Başkanı
  ('br_seminer', 'baro_bsk', 'Program', 'Meslek içi eğitim semineri', 'Avukatlara yönelik eğitim semineri düzenlersin. Baroya kayıtlı avukatlar 6 saat içinde katılabilir; katılanlar kıdem kazanır. Bedeli (15.000 ₺) baro kasasından karşılanır.', 1, 120, 'yok', false, 6, '{}', '{}', 0.2, 0, 0.3, null, false, 'Seminerin konusu', '{"kitle":"baro","bedel":15000,"kasa":"baro"}'),
  ('br_cubbe', 'baro_bsk', 'Tören', 'Ruhsat ve cübbe töreni', 'Mesleğe yeni başlayan avukatlara cübbelerini giydirirsin. Baroya kayıtlı avukatlar 4 saat içinde katılabilir.', 2, 168, 'yok', false, 4, '{}', '{}', 0.2, 0, 0.25, null, false, 'Törenin notu', '{"kitle":"baro"}'),
  ('br_danisma', 'baro_bsk', 'Hizmet', 'Ücretsiz hukuk danışma günü', 'Baro, vatandaşa ücretsiz hukuk danışmanlığı verir. 4 saat boyunca herkes katılabilir; toplumsal memnuniyete küçük katkı. Bedeli (10.000 ₺) baro kasasından karşılanır.', 3, 120, 'yok', false, 4, '{"memnuniyet":0.03}', '{}', 0.2, 0, 0.25, null, false, 'Günün konusu', '{"bedel":10000,"kasa":"baro"}'),
  ('br_cezaevi', 'baro_bsk', 'Ziyaret', 'Cezaevi ve nezarethane incelemesi', 'Seçtiğin ilde cezaevi ve nezarethane koşullarını incelersin. Tespitlerin Adalet Bakanına bildirim olarak gider.', 4, 72, 'sec', false, 0, '{}', '{}', 0.2, 0, 0, null, false, 'İnceleme notu', '{"rapor":"adalet"}'),
  ('br_kabul', 'baro_bsk', 'Kabul', 'Baro başkanlığında kabul', 'Bir oyuncuyu baro başkanlığında kabul edersin. Kabul edilen kıdem kazanır.', 5, 12, 'yok', true, 0, '{}', '{}', 0.1, 0.3, 0, null, false, 'Görüşmenin konusu', '{}'),
  ('br_plaket', 'baro_bsk', 'Nişan', 'Baro Onur Plaketi', 'Hukuka ve mesleğe katkı sunan bir oyuncuya baro adına onur plaketi verirsin. Oyuncu kartında görünür.', 6, 168, 'yok', true, 0, '{}', '{}', 0, 0.8, 0, 'Baro Onur Plaketi', false, 'Plaketin gerekçesi', '{}'),
  -- ===== Büyükelçi (hizmet alanları: Konsolosluk · Ticaret · Kültür ve Tanıtım)
  ('el_konsolosluk', 'elci', 'Konsolosluk', 'Konsolosluk günü', 'Görev yaptığın ülkedeki Türk vatandaşlarının pasaport, nüfus ve noter işleri tek günde görülür. 4 saat boyunca herkes katılabilir; katılanlar kıdem kazanır. Ülkenin Türkiye''ye güveni biraz artar.', 1, 72, 'yok', false, 4, '{}', '{}', 0.2, 0, 0.25, null, false, 'Günün duyurusu', '{"dunya":{"guven":0.3}}'),
  ('el_vatandas', 'elci', 'Konsolosluk', 'Türk toplumu ve dernek ziyareti', 'Ülkedeki Türk derneklerini ve iş yerlerini ziyaret edip sorunlarını dinlersin. İlişkiye küçük katkı.', 2, 48, 'yok', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Ziyaret notu', '{"dunya":{"iliski":0.2}}'),
  ('el_yatirimci', 'elci', 'Ticaret', 'Yatırımcı buluşması', 'Ülkenin iş insanlarına Türkiye''deki yatırım fırsatlarını tanıtırsın. 4 saat boyunca herkes katılabilir; iki ülke arasındaki ticaret artar.', 3, 96, 'yok', false, 4, '{}', '{}', 0.2, 0, 0.25, null, false, 'Tanıtılan sektörler', '{"dunya":{"ticaret":1}}'),
  ('el_ihracat', 'elci', 'Ticaret', 'İhracatçılar için pazar raporu', 'Ülkenin pazarını inceleyip Türk ihracatçıları için rapor hazırlarsın. Rapor Cumhurbaşkanına ve Dışişleri Bakanına bildirim olarak gider; ticarete küçük katkı.', 4, 72, 'yok', false, 0, '{}', '{}', 0.2, 0, 0, null, false, 'Raporun özeti', '{"dunya":{"ticaret":0.5},"rapor":"yurutme"}'),
  ('el_ogrenci', 'elci', 'Kültür ve Tanıtım', 'Öğrenci ve akademisyen değişim programı', 'İki ülkenin üniversiteleri arasında değişim programı başlatırsın. Güven ve ilişki artar.', 5, 120, 'yok', false, 0, '{}', '{}', 0.2, 0, 0, null, false, 'Programın notu', '{"dunya":{"guven":0.5,"iliski":0.2}}'),
  ('el_basin', 'elci', 'Kültür ve Tanıtım', 'Basın ve kamu diplomasisi brifingi', 'Ülkenin basınına Türkiye''nin görüşlerini anlatırsın. İlişkiye küçük katkı.', 6, 72, 'yok', false, 0, '{}', '{}', 0.15, 0, 0, null, false, 'Brifingin konusu', '{"dunya":{"iliski":0.3}}'),
  ('el_kabul', 'elci', 'Kabul', 'Büyükelçilikte kabul', 'Bir oyuncuyu büyükelçilikte kabul edersin. Kabul edilen kıdem kazanır.', 7, 12, 'yok', true, 0, '{}', '{}', 0.1, 0.3, 0, null, false, 'Görüşmenin konusu', '{}'),
  ('el_berat', 'elci', 'Nişan', 'Büyükelçilik Dostluk Beratı', 'İki ülkenin dostluğuna katkı sunan bir oyuncuya büyükelçilik adına berat verirsin. Oyuncu kartında görünür.', 8, 168, 'yok', true, 0, '{}', '{}', 0, 0.5, 0, 'Büyükelçilik Dostluk Beratı', false, 'Beratın gerekçesi', '{}')
) as v(kod, makam, kategori, ad, aciklama, sira, bekleme_saat, il_mod, hedef, katilim_saat, etki, il_etki, kidem_yapan, kidem_hedef, kidem_katilim, nisan, ulke, metin_ipucu, ek)
on conflict (kod) do update set makam = excluded.makam, kategori = excluded.kategori, ad = excluded.ad, aciklama = excluded.aciklama, sira = excluded.sira,
  bekleme_saat = excluded.bekleme_saat, kaynak = excluded.kaynak, maliyet = excluded.maliyet, il_mod = excluded.il_mod, hedef = excluded.hedef,
  katilim_saat = excluded.katilim_saat, etki = excluded.etki, il_etki = excluded.il_etki, kidem_yapan = excluded.kidem_yapan, kidem_hedef = excluded.kidem_hedef,
  kidem_katilim = excluded.kidem_katilim, nisan = excluded.nisan, secenekler = excluded.secenekler, metin_ipucu = excluded.metin_ipucu, ek = excluded.ek;

-- ---------------------------------------------------------------- 6. KURUM ANKETİ: tablolar
create table if not exists oyun.kurum_anket(
  id bigint generated always as identity primary key,
  kurum text not null check (kurum in ('parti', 'baro')),
  kurum_id bigint not null,
  kapsam text not null check (kapsam in ('uye', 'yonetim', 'il')),
  il_id smallint references oyun.iller(id),
  tur text not null default 'gorus' check (tur in ('gorus', 'ym_uye')),
  soru text not null,
  aciklama text,
  secenekler text[] not null,
  adaylar uuid[],
  sonuc_gizli boolean not null default false,
  bit timestamptz not null,
  acan uuid not null references oyun.profiller(id),
  acan_unvan text,
  zaman timestamptz not null,
  kaldirildi boolean not null default false,
  kaldiran uuid,
  islendi boolean not null default false,
  sonuc jsonb
);
create index if not exists kurum_anket_kurum on oyun.kurum_anket(kurum, kurum_id, bit desc);
create index if not exists kurum_anket_bekleyen on oyun.kurum_anket(bit) where not islendi and not kaldirildi;
create table if not exists oyun.kurum_anket_oy(
  anket_id bigint not null references oyun.kurum_anket(id),
  user_id uuid not null,
  secenek smallint not null,
  zaman timestamptz not null,
  primary key (anket_id, user_id)
);
create index if not exists kurum_anket_oy_kisi on oyun.kurum_anket_oy(user_id);
-- Baro üyelerinin anketle belirlediği Yüksek Mahkeme üye adayı (koltuk boşalınca kendiliğinden atanır)
create table if not exists oyun.baro_ym_aday(
  id bigint generated always as identity primary key,
  aday uuid not null references oyun.profiller(id),
  anket_id bigint references oyun.kurum_anket(id),
  oy int not null default 0,
  zaman timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'atandi', 'gecersiz', 'yenilendi')),
  islem_at timestamptz,
  aciklama text
);
create index if not exists baro_ym_aday_bekleyen on oyun.baro_ym_aday(zaman desc) where durum = 'bekliyor';
alter table oyun.kurum_anket enable row level security;
alter table oyun.kurum_anket_oy enable row level security;
alter table oyun.baro_ym_aday enable row level security;

insert into oyun.parti_yetki_katalog(kod, ad, aciklama, limitli, sira)
values ('anket', 'Parti içi anket', 'Parti üyelerine ya da parti yönetimine anket açma; üyelerin görüşünü alma.', false, 9)
on conflict (kod) do update set ad = excluded.ad, aciklama = excluded.aciklama, limitli = excluded.limitli, sira = excluded.sira;

insert into oyun.kidem_kaynak(kod, ad, puan, gunluk_tavan, sira)
values ('kurum_anket', 'Parti ve baro anketine katılım', 0.25, 0.5, 210)
on conflict (kod) do update set ad = excluded.ad, puan = excluded.puan, gunluk_tavan = excluded.gunluk_tavan, sira = excluded.sira;

-- ---------------------------------------------------------------- 7. KURUM ANKETİ: yardımcılar
-- Oy kullanmaya engel varsa nedenini, yoksa null döner.
create or replace function oyun.ka_secmen_engel(a oyun.kurum_anket, u uuid) returns text
language sql stable security definer set search_path = '' as $$
  select case
    when a.kurum = 'parti' then case
      when p.parti_id is distinct from a.kurum_id then 'Bu anket parti üyelerine özeldir.'
      when p.parti_at is not null and p.parti_at > a.zaman then 'Anket açıldıktan sonra partiye katılanlar bu ankette oy kullanamaz.'
      when a.kapsam = 'il' and p.il_id is distinct from a.il_id then 'Bu anket yalnız o ilde yaşayan parti üyelerine açıktır.'
      when a.kapsam = 'il' and p.il_at is not null and p.il_at > a.zaman then 'Anket açıldıktan sonra ile taşınanlar bu ankette oy kullanamaz.'
      when a.kapsam = 'yonetim' and not (oyun.gbm_yonetici(p.id, a.kurum_id)
            or exists (select 1 from oyun.il_baskanlik i where i.parti_id = a.kurum_id and i.user_id = p.id and i.aktif))
        then 'Bu anket parti yönetimine (genel başkan yardımcıları ve il başkanları) özeldir.'
      else null end
    when a.kurum = 'baro' then case
      when not exists (select 1 from oyun.baro_uyeleri b where b.user_id = p.id and b.durum = 'aktif') then 'Bu anket baroya kayıtlı avukatlara özeldir.'
      when exists (select 1 from oyun.baro_uyeleri b where b.user_id = p.id and b.durum = 'aktif' and b.kayit_at > a.zaman) then 'Anket açıldıktan sonra baroya kaydolanlar bu ankette oy kullanamaz.'
      else null end
    else 'Geçersiz anket.' end
  from oyun.profiller p where p.id = u
$$;

-- Anketi kim görür: oy hakkı olan kesim, açan kişi ve kurumun yönetimi.
create or replace function oyun.ka_gorur(a oyun.kurum_anket, u uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select a.acan = u or case a.kurum
    when 'parti' then exists (select 1 from oyun.profiller p where p.id = u and p.parti_id = a.kurum_id
        and (a.kapsam = 'uye'
             or oyun.gbm_yonetici(u, a.kurum_id)
             or (a.kapsam = 'il' and p.il_id = a.il_id)
             or (a.kapsam = 'yonetim' and exists (select 1 from oyun.il_baskanlik i where i.parti_id = a.kurum_id and i.user_id = u and i.aktif))))
    when 'baro' then oyun.baro_uyesi(u)
    else false end
$$;

create or replace function oyun.ka_json(a oyun.kurum_anket, u uuid, t timestamptz) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'id', a.id, 'kurum', a.kurum, 'kurum_id', a.kurum_id, 'kapsam', a.kapsam, 'tur', a.tur,
    'kurum_ad', case a.kurum when 'parti' then (select pa.kisa from oyun.partiler pa where pa.id = a.kurum_id) else (select b.ad from oyun.baro b where b.id = 1) end,
    'parti', case when a.kurum = 'parti' then oyun.parti_json(a.kurum_id) end,
    'il_id', a.il_id, 'il', (select ad from oyun.iller where id = a.il_id),
    'soru', a.soru, 'aciklama', a.aciklama, 'secenekler', to_jsonb(a.secenekler),
    'zaman', a.zaman, 'bit', a.bit, 'bitti', a.bit <= t, 'gizli', a.sonuc_gizli,
    'acan', oyun.gorunen_ad(a.acan), 'acan_unvan', a.acan_unvan, 'benim', a.acan = u,
    'toplam', (select count(*) from oyun.kurum_anket_oy v where v.anket_id = a.id),
    'oyum', o.secenek,
    'engel', case when a.bit > t and o.secenek is null then oyun.ka_secmen_engel(a, u) end,
    'sayim', case when a.bit <= t or (not a.sonuc_gizli and (o.secenek is not null or a.acan = u)) then
        (select jsonb_agg((select count(*) from oyun.kurum_anket_oy v where v.anket_id = a.id and v.secenek = g.n) order by g.n)
           from generate_series(1, cardinality(a.secenekler)) g(n)) end,
    'sonuc', a.sonuc)
  from (select 1) x left join oyun.kurum_anket_oy o on o.anket_id = a.id and o.user_id = u
$$;

-- Baro › Yüksek Mahkeme adayı: koltuğun durumu, anketle belirlenen aday, (başkana) seçilebilir adaylar.
create or replace function oyun.baro_ym_durum(u uuid, p_baskan boolean, t timestamptz) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'koltuk_dolu', m.user_id is not null, 'uye', oyun.gorunen_ad(m.user_id), 'gorev_bit', m.gorev_bit,
    'sure_son', (select s.son from oyun.baro_mahkeme_sure s where s.sira = 2),
    'belirlenen', (select jsonb_build_object('ad', oyun.gorunen_ad(y.aday), 'kad', oyun.kad(y.aday), 'oy', y.oy, 'zaman', y.zaman)
                     from oyun.baro_ym_aday y where y.durum = 'bekliyor' and y.zaman > t - interval '60 days' order by y.zaman desc limit 1),
    'acik_anket', exists (select 1 from oyun.kurum_anket a where a.kurum = 'baro' and a.tur = 'ym_uye' and not a.kaldirildi and a.bit > t),
    'adaylar', case when p_baskan then (select coalesce(jsonb_agg(jsonb_build_object('kad', z.kad, 'ad', coalesce(nullif(btrim(z.ad_soyad), ''), z.kad),
                     'avukat', z.avukat, 'son', z.son_gorulme) order by z.avukat desc, z.son_gorulme desc nulls last), '[]'::jsonb)
        from (select pr.kad, pr.ad_soyad, pr.son_gorulme, oyun.baro_uyesi(pr.id) avukat
                from oyun.mahkeme_aday_riza r join oyun.profiller pr on pr.id = r.aday and not pr.yasakli
               where r.aktif and pr.id <> u and oyun.yargic_uygunluk(pr.id) is null
               order by pr.son_gorulme desc nulls last limit 60) z) end)
  from oyun.mahkeme_uye m where m.sira = 2
$$;

-- ---------------------------------------------------------------- 8. KURUM ANKETİ: oyuncu işlevleri
create or replace function public.kurum_anket_merkez() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler;
        v_gb boolean := false; v_yetkili boolean := false; v_ilb smallint; v_baro boolean; v_bb boolean;
begin
  if p.parti_id is not null then
    select * into pa from oyun.partiler where id = p.parti_id and not kapali;
    if pa.id is not null then
      v_gb := pa.gb is not distinct from p.id or (pa.gb_vekil is not null and pa.gb_vekil = p.id);
      v_yetkili := v_gb or oyun.gby_yetkili(p.id, pa.id, 'anket');
      select i.il_id into v_ilb from oyun.il_baskanlik i where i.parti_id = pa.id and i.user_id = p.id and i.aktif limit 1;
    end if;
  end if;
  v_baro := oyun.baro_uyesi(p.id);
  v_bb := v_baro and oyun.baro_baskan() is not distinct from p.id;
  return jsonb_build_object('simdi', t,
    'parti', case when pa.id is not null then jsonb_build_object('id', pa.id, 'ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk,
        'genel_baskan', pa.gb is not distinct from p.id, 'yetkili', v_yetkili,
        'il_baskani', case when v_ilb is not null then jsonb_build_object('il_id', v_ilb, 'il', (select ad from oyun.iller where id = v_ilb)) end,
        'yardimcilar', case when pa.gb is not distinct from p.id then (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(g.user_id), 'ad', oyun.gorunen_ad(g.user_id),
              'gorev', g.gorev, 'yetkili', oyun.gby_yetkili(g.user_id, pa.id, 'anket')) order by g.sira), '[]'::jsonb) from oyun.parti_gby g where g.parti_id = pa.id) end) end,
    'baro', case when v_baro then jsonb_build_object('ad', (select b.ad from oyun.baro b where b.id = 1), 'baskan', v_bb, 'ym', oyun.baro_ym_durum(p.id, v_bb, t)) end,
    'acik', coalesce((select jsonb_agg(oyun.ka_json(a, p.id, t) order by a.bit) from oyun.kurum_anket a
        where not a.kaldirildi and a.bit > t and ((a.kurum = 'parti' and a.kurum_id = p.parti_id) or (a.kurum = 'baro' and v_baro) or a.acan = p.id)
          and oyun.ka_gorur(a, p.id)), '[]'::jsonb),
    'biten', coalesce((select jsonb_agg(oyun.ka_json(z.r, p.id, t) order by (z.r).bit desc) from (
        select a as r from oyun.kurum_anket a
         where not a.kaldirildi and a.bit <= t and a.bit > t - interval '14 days'
           and ((a.kurum = 'parti' and a.kurum_id = p.parti_id) or (a.kurum = 'baro' and v_baro) or a.acan = p.id) and oyun.ka_gorur(a, p.id)
         order by a.bit desc limit 20) z), '[]'::jsonb),
    'dernek', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ad', d.ad, 'rol', m.rol, 'acabilir', oyun.dernek_alan_yetki(d.id, p.id, 'toplanti'),
        'oylamalar', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kapsam', x.kapsam, 'soru', x.soru, 'secenekler', to_jsonb(x.secenekler),
              'zaman', x.zaman, 'bit', x.bit, 'bitti', x.bit <= t, 'oyum', o.secenek,
              'toplam', (select count(*) from oyun.dernek_oylama_oy v where v.oylama_id = x.id),
              'engel', case when x.bit > t and o.secenek is null and x.kapsam = 'uye' and m.katilim > x.zaman then 'Oylama açıldıktan sonra üye olanlar oy kullanamaz.' end,
              'sayim', case when o.secenek is not null or x.bit <= t then
                  (select jsonb_agg((select count(*) from oyun.dernek_oylama_oy v where v.oylama_id = x.id and v.secenek = s.n) order by s.n)
                     from generate_series(1, cardinality(x.secenekler)) s(n)) end) order by x.bit desc)
            from oyun.dernek_oylama x left join oyun.dernek_oylama_oy o on o.oylama_id = x.id and o.user_id = p.id
           where x.dernek_id = d.id and not x.kaldirildi and x.bit > t - interval '7 days' and (x.kapsam = 'uye' or m.rol in ('baskan', 'yonetim'))), '[]'::jsonb)) order by d.ad)
      from oyun.dernek_uyeler m join oyun.dernekler d on d.id = m.dernek_id and not d.kapali where m.user_id = p.id), '[]'::jsonb),
    'ayar', jsonb_build_object('sureler', jsonb_build_array(12, 24, 48, 72), 'ym_sureler', jsonb_build_array(6, 12, 24, 48), 'secenek_en_az', 2, 'secenek_en_cok', 6, 'dernek_secenek_en_cok', 5));
end $$;

-- Gündem kartı ve menü rozeti için: oyunu bekleyen anket sayısı.
create or replace function public.kurum_anket_ozet() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); p oyun.profiller; v_baro boolean; n int := 0; m int := 0; s text;
begin
  if u is null then return jsonb_build_object('bekleyen', 0); end if;
  select * into p from oyun.profiller where id = u;
  if p.id is null or p.yasakli then return jsonb_build_object('bekleyen', 0); end if;
  v_baro := oyun.baro_uyesi(u);
  select count(*), min(a.soru) into n, s from oyun.kurum_anket a
   where not a.kaldirildi and a.bit > t and ((a.kurum = 'parti' and a.kurum_id = p.parti_id) or (a.kurum = 'baro' and v_baro))
     and not exists (select 1 from oyun.kurum_anket_oy o where o.anket_id = a.id and o.user_id = u)
     and oyun.ka_secmen_engel(a, u) is null;
  select count(*) into m from oyun.dernek_oylama x
    join oyun.dernek_uyeler mm on mm.dernek_id = x.dernek_id and mm.user_id = u
    join oyun.dernekler d on d.id = x.dernek_id and not d.kapali
   where not x.kaldirildi and x.bit > t and ((x.kapsam = 'uye' and mm.katilim <= x.zaman) or (x.kapsam = 'yk' and mm.rol in ('baskan', 'yonetim')))
     and not exists (select 1 from oyun.dernek_oylama_oy o where o.oylama_id = x.id and o.user_id = u);
  -- 'gorev': Görev Masası'nda gösterilecek bir makamı var mı (menü girişini göstermek için)
  return jsonb_build_object('bekleyen', n + m, 'kurum', n, 'dernek', m, 'ornek', s,
    'gorev', exists (select 1 from oyun.rp_makamlar(u) r where r.makam <> 'asgari_kom'));
end $$;

create or replace function public.kurum_anket_ac(p_kurum text, p_kapsam text, p_soru text, p_secenekler text[], p_saat int default 24,
                                                  p_aciklama text default null, p_gizli boolean default false, p_il int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); pa oyun.partiler; v_soru text; v_acik text; v_sec text[] := '{}'; s text;
        v_kid bigint; v_il smallint; v_unvan text; v_genel boolean := false; v_ilb smallint; v_id bigint; v_kapsam text := p_kapsam; v_ilad text; v_metin text;
begin
  perform oyun.yazabilir_mi(p, t);
  if coalesce(p_saat, 0) not in (12, 24, 48, 72) then raise exception 'Anket süresi 12, 24, 48 ya da 72 saat olabilir.'; end if;
  if p_kurum = 'parti' then
    select * into pa from oyun.partiler where id = p.parti_id and not kapali;
    if pa.id is null then raise exception 'Parti anketi açmak için bir partinin üyesi olmalısın.'; end if;
    if v_kapsam not in ('uye', 'yonetim', 'il') then raise exception 'Geçersiz anket kapsamı.'; end if;
    v_kid := pa.id;
    v_genel := pa.gb is not distinct from p.id or (pa.gb_vekil is not null and pa.gb_vekil = p.id) or oyun.gby_yetkili(p.id, pa.id, 'anket');
    select i.il_id into v_ilb from oyun.il_baskanlik i where i.parti_id = pa.id and i.user_id = p.id and i.aktif limit 1;
    if v_kapsam = 'il' then
      v_il := coalesce(p_il::smallint, v_ilb);
      select ad into v_ilad from oyun.iller where id = v_il;
      if v_ilad is null then raise exception 'Anketin yapılacağı ili seç.'; end if;
      if not v_genel and v_il is distinct from v_ilb then raise exception 'İl anketini yalnız il başkanı olduğun ilde açabilirsin.'; end if;
      if (select count(*) from oyun.kurum_anket a where a.kurum = 'parti' and a.kurum_id = v_kid and a.kapsam = 'il' and a.il_id = v_il and not a.kaldirildi and a.bit > t) >= 1 then
        raise exception '% için zaten açık bir il anketi var. Önce onun bitmesini bekle.', v_ilad; end if;
      if (select count(*) from oyun.kurum_anket a where a.kurum = 'parti' and a.kurum_id = v_kid and a.kapsam = 'il' and a.il_id = v_il and not a.kaldirildi and a.zaman > t - interval '7 days') >= 3 then
        raise exception 'Bir ilde haftada en çok 3 anket açılabilir.'; end if;
    else
      if not v_genel then
        raise exception 'Parti geneli anketi Genel Başkan ya da anket yetkisi verdiği genel başkan yardımcısı açabilir.%',
          case when v_ilb is not null then ' İl başkanı olarak kendi ilindeki üyelere anket açabilirsin.' else '' end;
      end if;
      if (select count(*) from oyun.kurum_anket a where a.kurum = 'parti' and a.kurum_id = v_kid and a.kapsam in ('uye', 'yonetim') and not a.kaldirildi and a.bit > t) >= 2 then
        raise exception 'Partide aynı anda en çok 2 açık genel anket olabilir.'; end if;
      if (select count(*) from oyun.kurum_anket a where a.kurum = 'parti' and a.kurum_id = v_kid and a.kapsam in ('uye', 'yonetim') and not a.kaldirildi and a.zaman > t - interval '24 hours') >= 3 then
        raise exception 'Partide bir günde en çok 3 genel anket açılabilir.'; end if;
    end if;
    v_unvan := case when pa.gb is not distinct from p.id then pa.kisa || ' Genel Başkanı'
                    when pa.gb_vekil is not null and pa.gb_vekil = p.id then pa.kisa || ' Genel Başkan Vekili'
                    when v_kapsam = 'il' and v_il is not distinct from v_ilb and not v_genel then pa.kisa || ' ' || v_ilad || ' İl Başkanı'
                    else coalesce(oyun.gby_unvan(p.id), pa.kisa || ' yönetimi') end;
  elsif p_kurum = 'baro' then
    if not oyun.baro_uyesi(p.id) or oyun.baro_baskan() is distinct from p.id then raise exception 'Baro anketini yalnız baro başkanı açabilir.'; end if;
    v_kid := 1; v_kapsam := 'uye';
    if (select count(*) from oyun.kurum_anket a where a.kurum = 'baro' and a.tur = 'gorus' and not a.kaldirildi and a.bit > t) >= 2 then
      raise exception 'Baroda aynı anda en çok 2 açık anket olabilir.'; end if;
    if (select count(*) from oyun.kurum_anket a where a.kurum = 'baro' and a.tur = 'gorus' and not a.kaldirildi and a.zaman > t - interval '24 hours') >= 2 then
      raise exception 'Baroda bir günde en çok 2 anket açılabilir.'; end if;
    v_unvan := (select b.ad from oyun.baro b where b.id = 1) || ' Başkanı';
  else
    raise exception 'Geçersiz kurum.';
  end if;
  v_soru := oyun.dm_metin(p_soru, 10, 200, 'Soru');
  if btrim(coalesce(p_aciklama, '')) <> '' then v_acik := oyun.dm_metin(p_aciklama, 1, 500, 'Açıklama'); end if;
  foreach s in array coalesce(p_secenekler, '{}'::text[]) loop
    if btrim(coalesce(s, '')) <> '' then v_sec := v_sec || oyun.dm_metin(s, 1, 80, 'Seçenek'); end if;
  end loop;
  if cardinality(v_sec) < 2 or cardinality(v_sec) > 6 then raise exception 'Ankette 2 ile 6 arasında seçenek olmalı.'; end if;
  if (select count(distinct lower(z)) from unnest(v_sec) z) <> cardinality(v_sec) then raise exception 'Seçenekler birbirinden farklı olmalı.'; end if;

  insert into oyun.kurum_anket(kurum, kurum_id, kapsam, il_id, tur, soru, aciklama, secenekler, sonuc_gizli, bit, acan, acan_unvan, zaman)
  values (p_kurum, v_kid, v_kapsam, v_il, 'gorus', v_soru, v_acik, v_sec, coalesce(p_gizli, false), t + make_interval(hours => p_saat), p.id, v_unvan, t)
  returning id into v_id;

  v_metin := format('%s %s anket açtı: “%s”. %s saat içinde Menü › Anketler''den oyunu kullan. (Ekranı göremiyorsan uygulamayı kapatıp yeniden aç.)',
                    v_unvan, coalesce(oyun.gorunen_ad(p.id), ''), v_soru, p_saat);
  if p_kurum = 'parti' and v_kapsam in ('uye', 'il') then
    insert into oyun.bildirimler(user_id, zaman, metin)
      select pr.id, t, v_metin from oyun.profiller pr
       where pr.parti_id = v_kid and pr.id <> p.id and not pr.yasakli and (v_kapsam = 'uye' or pr.il_id = v_il);
  elsif p_kurum = 'parti' then
    insert into oyun.bildirimler(user_id, zaman, metin)
      select distinct z.id, t, v_metin from (
        select pa.gb id union all select pa.gb_vekil
        union all select g.user_id from oyun.parti_gby g where g.parti_id = v_kid
        union all select i.user_id from oyun.il_baskanlik i where i.parti_id = v_kid and i.aktif) z
       join oyun.profiller pr on pr.id = z.id and not pr.yasakli and pr.parti_id = v_kid
      where z.id is not null and z.id <> p.id;
  else
    insert into oyun.bildirimler(user_id, zaman, metin)
      select b.user_id, t, v_metin from oyun.baro_uyeleri b join oyun.profiller pr on pr.id = b.user_id and not pr.yasakli
       where b.durum = 'aktif' and b.user_id <> p.id;
  end if;
  if p_kurum = 'parti' and pa.gb is distinct from p.id then
    begin perform oyun.parti_yetki_log(v_kid, p.id, 'anket', 'anket_ac', null, left(v_soru, 200)); exception when others then null; end;
  end if;
  return public.kurum_anket_merkez();
end $$;

create or replace function public.kurum_anket_oyla(p_id bigint, p_secenek int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kurum_anket; e text;
begin
  select * into a from oyun.kurum_anket where id = p_id and not kaldirildi;
  if a.id is null then raise exception 'Anket bulunamadı.'; end if;
  if a.bit <= t then raise exception 'Anket sona erdi.'; end if;
  e := oyun.ka_secmen_engel(a, p.id);
  if e is not null then raise exception '%', e; end if;
  if p_secenek is null or p_secenek < 1 or p_secenek > cardinality(a.secenekler) then raise exception 'Geçersiz seçenek.'; end if;
  insert into oyun.kurum_anket_oy(anket_id, user_id, secenek, zaman) values (a.id, p.id, p_secenek, t);
  if p.olusturma < t - interval '1 day' then perform oyun.kidem_ekle(p.id, 'kurum_anket'); end if;
  return public.kurum_anket_merkez();
exception when unique_violation then
  raise exception 'Bu ankette zaten oy kullandın. Oy değiştirilemez.';
end $$;

-- Anketi geri çek (hiç oy yoksa) ya da erken bitir (oy varsa; aday anketi erken bitirilemez).
create or replace function public.kurum_anket_kapat(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); a oyun.kurum_anket; n int;
begin
  select * into a from oyun.kurum_anket where id = p_id and not kaldirildi for update;
  if a.id is null then raise exception 'Anket bulunamadı.'; end if;
  if not (a.acan = p.id
          or (a.kurum = 'parti' and exists (select 1 from oyun.partiler pa where pa.id = a.kurum_id and pa.gb = p.id))
          or (a.kurum = 'baro' and oyun.baro_baskan() is not distinct from p.id)) then
    raise exception 'Anketi yalnız açan kişi ya da kurumun başkanı kapatabilir.';
  end if;
  if a.bit <= t then raise exception 'Anket zaten sona erdi.'; end if;
  select count(*) into n from oyun.kurum_anket_oy where anket_id = a.id;
  if n = 0 then
    update oyun.kurum_anket set kaldirildi = true, kaldiran = p.id where id = a.id;
  elsif a.tur = 'ym_uye' then
    raise exception 'Oy kullanılmaya başlanan aday anketi erken bitirilemez; süresinin dolması beklenir.';
  else
    update oyun.kurum_anket set bit = t where id = a.id;
  end if;
  return public.kurum_anket_merkez();
end $$;

-- Baro başkanı: Yüksek Mahkeme üye adayı anketi.
create or replace function public.baro_ym_anket_ac(p_adaylar text[], p_saat int default 24) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v_ids uuid[] := '{}'; v_ad text[] := '{}'; s text; h oyun.profiller; e text;
        v_bos boolean; v_son timestamptz; v_baro text; v_metin text; v_id bigint;
begin
  perform oyun.yazabilir_mi(p, t);
  if not oyun.baro_uyesi(p.id) or oyun.baro_baskan() is distinct from p.id then
    raise exception 'Yüksek Mahkeme üye adayı anketini yalnız baro başkanı açabilir.'; end if;
  if coalesce(p_saat, 0) not in (6, 12, 24, 48) then raise exception 'Aday anketi 6, 12, 24 ya da 48 saat sürebilir.'; end if;
  if exists (select 1 from oyun.kurum_anket a where a.kurum = 'baro' and a.tur = 'ym_uye' and not a.kaldirildi and a.bit > t) then
    raise exception 'Zaten açık bir aday anketi var.'; end if;
  if exists (select 1 from oyun.kurum_anket a where a.kurum = 'baro' and a.tur = 'ym_uye' and not a.kaldirildi and a.zaman > t - interval '48 hours') then
    raise exception 'Yeni aday anketi, öncekinin açılmasından 48 saat sonra açılabilir.'; end if;
  select m.user_id is null into v_bos from oyun.mahkeme_uye m where m.sira = 2 and m.kaynak = 'baro';
  if v_bos is null then raise exception 'Baroya ait mahkeme koltuğu bulunamadı.'; end if;
  if v_bos then
    select son into v_son from oyun.baro_mahkeme_sure where sira = 2;
    if v_son is not null and t + make_interval(hours => p_saat) > v_son - interval '15 minutes' then
      raise exception 'Koltuk şu an boş ve atama süresi % saatinde doluyor. Anket o saatten en az 15 dakika önce bitmeli: daha kısa bir süre seç ya da atamayı Adliye › Baro''dan doğrudan yap.',
        to_char(v_son at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
    end if;
  end if;
  foreach s in array coalesce(p_adaylar, '{}'::text[]) loop
    if btrim(coalesce(s, '')) = '' then continue; end if;
    select * into h from oyun.profiller where lower(kad) = lower(btrim(s)) and not yasakli;
    if h.id is null then raise exception 'Aday bulunamadı: %', left(s, 40); end if;
    if h.id = p.id then raise exception 'Kendini aday gösteremezsin.'; end if;
    if h.id = any(v_ids) then raise exception 'Aynı aday iki kez seçilemez.'; end if;
    if not exists (select 1 from oyun.mahkeme_aday_riza r where r.aday = h.id and r.aktif) then
      raise exception '% mahkeme üyeliği için adaylık onayı vermemiş.', oyun.gorunen_ad(h.id); end if;
    e := oyun.yargic_uygunluk(h.id);
    if e is not null then raise exception '%: %', oyun.gorunen_ad(h.id), e; end if;
    v_ids := v_ids || h.id; v_ad := v_ad || left(oyun.gorunen_ad(h.id), 80);
  end loop;
  if cardinality(v_ids) < 2 or cardinality(v_ids) > 6 then raise exception 'Aday anketinde 2 ile 6 arasında aday olmalı.'; end if;
  v_baro := (select b.ad from oyun.baro b where b.id = 1);
  insert into oyun.kurum_anket(kurum, kurum_id, kapsam, tur, soru, aciklama, secenekler, adaylar, sonuc_gizli, bit, acan, acan_unvan, zaman)
  values ('baro', 1, 'uye', 'ym_uye', 'Baro''nun Yüksek Mahkeme üyesi kim olsun?',
          'En çok oyu alan aday Baro''nun adayı olur. Koltuk boşsa hemen, doluysa boşaldığı an Yüksek Mahkeme 2. üyesi olarak atanır. Eşitlikte kararı baro başkanı verir. Sonuçlar anket bitince açıklanır.',
          v_ad, v_ids, true, t + make_interval(hours => p_saat), p.id, v_baro || ' Başkanı', t)
  returning id into v_id;
  v_metin := format('%s, Yüksek Mahkeme üye adayını belirlemek için anket açtı. Adaylar: %s. %s saat içinde Menü › Anketler''den oyunu kullan. (Ekranı göremiyorsan uygulamayı kapatıp yeniden aç.)',
                    v_baro || ' Başkanı ' || coalesce(oyun.gorunen_ad(p.id), ''), array_to_string(v_ad, ', '), p_saat);
  insert into oyun.bildirimler(user_id, zaman, metin)
    select z.id, t, v_metin from (
      select b.user_id id from oyun.baro_uyeleri b where b.durum = 'aktif'
      union select unnest(v_ids)) z
     join oyun.profiller pr on pr.id = z.id and not pr.yasakli where z.id <> p.id;
  perform oyun.olay('adliye', format('%s, Yüksek Mahkeme üye adayını avukatların oyuyla belirlemek için anket açtı (%s aday).', v_baro, cardinality(v_ids)), null, null, t);
  return public.kurum_anket_merkez();
end $$;

-- Moderatör: uygunsuz anketi kaldırır.
create or replace function public.mod_kurum_anket_kaldir(p_id bigint, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); a oyun.kurum_anket; v_neden text := btrim(coalesce(p_gerekce, ''));
begin
  if char_length(v_neden) < 5 then raise exception 'Gerekçe en az 5 karakter olmalı.'; end if;
  select * into a from oyun.kurum_anket where id = p_id for update;
  if a.id is null then raise exception 'Anket bulunamadı.'; end if;
  update oyun.kurum_anket set kaldirildi = true, kaldiran = p.id where id = a.id;
  perform oyun.bildir(a.acan, format('Açtığın anket (“%s”) oyun yönetimince kaldırıldı. Gerekçe: %s (%s)', left(a.soru, 120), left(v_neden, 250), oyun.mod_imza(p)), t);
  perform oyun.mod_log(p, 'kurum_anket_kaldir', a.id::text, left(v_neden, 250));
  return jsonb_build_object('tamam', true);
end $$;

-- ---------------------------------------------------------------- 9. zamanlayıcı: biten anketler ve Baro adayı
-- Anketle belirlenen aday, baro koltuğu boşsa atanır. Şartları artık taşımıyorsa baro başkanına haber verilir.
create or replace function oyun.baro_ym_aday_isle(t timestamptz) returns int
language plpgsql security definer set search_path = '' as $$
declare y oyun.baro_ym_aday; e text; bb uuid;
begin
  select * into y from oyun.baro_ym_aday where durum = 'bekliyor' order by zaman desc limit 1 for update skip locked;
  if y.id is null then return 0; end if;
  if y.zaman < t - interval '60 days' then
    update oyun.baro_ym_aday set durum = 'gecersiz', islem_at = t, aciklama = 'Süresi doldu (60 gün).' where id = y.id;
    return 0;
  end if;
  perform 1 from oyun.mahkeme_uye where sira = 2 and user_id is null and kaynak = 'baro' for update skip locked;
  if not found then return 0; end if;
  bb := oyun.baro_baskan();
  e := oyun.yargic_uygunluk(y.aday);
  if e is null and not exists (select 1 from oyun.mahkeme_aday_riza r where r.aday = y.aday and r.aktif) then e := 'Adaylık onayını geri çekmiş.'; end if;
  if e is not null then
    update oyun.baro_ym_aday set durum = 'gecersiz', islem_at = t, aciklama = left(e, 300) where id = y.id;
    if bb is not null then
      perform oyun.bildir(bb, format('Avukatların anketle belirlediği Yüksek Mahkeme adayı %s artık şartları taşımıyor (%s). Koltuk boş: atamayı Adliye › Baro''dan kendin yap ya da yeni bir aday anketi aç.', oyun.gorunen_ad(y.aday), e), t);
    end if;
    return 0;
  end if;
  perform oyun.mahkeme_oturt(2::smallint, y.aday, bb, t);
  update oyun.baro_ym_aday set durum = 'atandi', islem_at = t where id = y.id;
  delete from oyun.baro_mahkeme_sure where sira = 2;
  perform oyun.gazete_ekle('duyuru', 'Yüksek Mahkeme 2. üye ataması',
    format('%s, Baro üyesi avukatların oylamasıyla belirlenerek Yüksek Mahkeme 2. üyesi olarak atanmıştır.', oyun.kad(y.aday)), null, t);
  if bb is not null and bb <> y.aday then
    perform oyun.bildir(bb, format('Avukatların anketle belirlediği aday %s, boşalan koltuğa Yüksek Mahkeme 2. üyesi olarak atandı.', oyun.gorunen_ad(y.aday)), t);
  end if;
  return 1;
end $$;

create or replace function oyun.kurum_anket_tick() returns int
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); a oyun.kurum_anket; n int := 0; v_sayim int[]; v_top int; v_enc int; v_kaz int[]; v_metin text; bb uuid; i int;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.kurum_anket_tick')) then return 0; end if;
  for a in select * from oyun.kurum_anket where not islendi and not kaldirildi and bit <= t order by bit limit 25 for update skip locked loop
    begin
      select array_agg((select count(*) from oyun.kurum_anket_oy v where v.anket_id = a.id and v.secenek = g.n)::int order by g.n)
        into v_sayim from generate_series(1, cardinality(a.secenekler)) g(n);
      v_top := (select coalesce(sum(x), 0) from unnest(v_sayim) x);
      v_enc := (select coalesce(max(x), 0) from unnest(v_sayim) x);
      v_kaz := '{}';
      if v_top > 0 then
        for i in 1 .. cardinality(v_sayim) loop if v_sayim[i] = v_enc then v_kaz := v_kaz || i; end if; end loop;
      end if;
      update oyun.kurum_anket set islendi = true,
             sonuc = jsonb_build_object('sayim', to_jsonb(v_sayim), 'toplam', v_top, 'kazanan', to_jsonb(v_kaz), 'esit', cardinality(v_kaz) > 1) where id = a.id;
      v_metin := case when v_top = 0 then format('Anketin sonuçlandı: “%s”. Hiç oy kullanılmadı.', a.soru)
                      when cardinality(v_kaz) > 1 then format('Anketin sonuçlandı: “%s”. Toplam %s oy; en çok oyu alan seçenekler eşit: %s (%s''er oy).', a.soru, v_top,
                             (select string_agg('“' || a.secenekler[k] || '”', ', ') from unnest(v_kaz) k), v_enc)
                      else format('Anketin sonuçlandı: “%s”. Toplam %s oy; en çok oyu “%s” aldı (%s oy, %%%s).', a.soru, v_top, a.secenekler[v_kaz[1]], v_enc, round(100.0 * v_enc / v_top)) end;
      perform oyun.bildir(a.acan, v_metin || ' Ayrıntı: Menü › Anketler › Sonuçlananlar.', t);
      if a.tur = 'ym_uye' then
        bb := oyun.baro_baskan();
        if v_top = 0 or cardinality(v_kaz) <> 1 then
          if bb is not null then
            perform oyun.bildir(bb, case when v_top = 0 then 'Yüksek Mahkeme aday anketinde hiç oy kullanılmadı; aday belirlenemedi. Koltuk boşaldığında atamayı Adliye › Baro''dan sen yaparsın ya da yeni anket açarsın.'
              else format('Yüksek Mahkeme aday anketinde eşitlik çıktı: %s. Eşitlikte karar baro başkanınındır: koltuk boşsa atamayı Adliye › Baro''dan yap, doluysa yeni bir anket açabilirsin.',
                          (select string_agg(a.secenekler[k], ', ') from unnest(v_kaz) k)) end, t);
          end if;
        else
          update oyun.baro_ym_aday set durum = 'yenilendi', islem_at = t where durum = 'bekliyor';
          insert into oyun.baro_ym_aday(aday, anket_id, oy, zaman) values (a.adaylar[v_kaz[1]], a.id, v_enc, t);
          perform oyun.olay('adliye', format('Baro üyesi avukatlar Yüksek Mahkeme üye adayını belirledi: %s (%s oyun %s''i).', a.secenekler[v_kaz[1]], v_top, v_enc), null, null, t);
          perform oyun.bildir(a.adaylar[v_kaz[1]], format('Baro''nun Yüksek Mahkeme üye adayı oldun (%s oyun %s''i). Baro koltuğu boşsa hemen, doluysa boşaldığı an Yüksek Mahkeme 2. üyesi olarak atanacaksın. O ana kadar partisiz ve makamsız kalmalısın.', v_top, v_enc), t);
        end if;
      end if;
      n := n + 1;
    exception when others then
      update oyun.kurum_anket set islendi = true, sonuc = jsonb_build_object('hata', left(sqlerrm, 300)) where id = a.id;
    end;
  end loop;
  begin n := n + oyun.baro_ym_aday_isle(t); exception when others then null; end;
  return n;
end $$;

insert into oyun.zamanlayici_adim(adim, sira, aktif, komut, ofset_dk, periyot_dk)
select 'kurum_anket', 141, true, 'select oyun.kurum_anket_tick()', 2, 5
where not exists (select 1 from oyun.zamanlayici_adim where adim = 'kurum_anket');

-- ---------------------------------------------------------------- 10. izinler
do $izin$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname in ('rp_kitle_uygun', 'rp_ek_once_tg', 'rp_ek_sonra_tg', 'rp_katilim_kitle_tg', 'ka_secmen_engel', 'ka_gorur', 'ka_json',
                     'baro_ym_durum', 'baro_ym_aday_isle', 'kurum_anket_tick'))
               or (n.nspname = 'public' and p.proname in ('kurum_anket_merkez', 'kurum_anket_ozet', 'kurum_anket_ac', 'kurum_anket_oyla', 'kurum_anket_kapat',
                     'baro_ym_anket_ac', 'mod_kurum_anket_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated', r.imza); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then execute format('grant execute on function %s to service_role', r.imza); end if;
  end loop;
end $izin$;
