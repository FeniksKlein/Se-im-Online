-- Otomotiv sınaması için ek taklitler (araba_kur.sh kurulumunun üstüne). Alttaki fonksiyonlar 01.01.2027'de canlıdan alınmış kopyadır: yamalar canlıdakiyle aynı metne uygulanır.
do $$ begin execute format('alter database %I set check_function_bodies = off', current_database()); end $$; set check_function_bodies = off;
create table if not exists oyun.pazar_sektor(kod text primary key, ad text, aciklama text, bakanlik text, min_sermaye numeric, taban numeric, esneklik numeric, kapasite numeric, personel numeric, sabit numeric, dis numeric, sira int);
insert into oyun.pazar_sektor values('oto_galeri','Otomobil Galerisi','x','ticaret',2500000,130000,1.3,.22,.2,.055,.17,35) on conflict do nothing;
alter table oyun.makam_t add column if not exists tur text; create or replace function oyun.makam_t_esle() returns trigger language plpgsql as $$ begin delete from oyun.makamlar where bakanlik = 'sinama'; insert into oyun.makamlar(user_id, tur, bakanlik) select m.u, coalesce(m.tur, case when m.cb then 'cb' else 'bakan' end), 'sinama' from oyun.makam_t m; return null; end $$;
drop trigger if exists esle on oyun.makam_t; create trigger esle after insert or update or delete or truncate on oyun.makam_t for each statement execute function oyun.makam_t_esle();
alter table oyun.partiler add column if not exists kisa text; alter table oyun.partiler add column if not exists gb uuid; alter table oyun.partiler add column if not exists kasa numeric default 0; create table if not exists oyun.parti_hareket(id bigserial primary key, parti_id bigint, zaman timestamptz, tutar numeric, aciklama text, tur text); create table if not exists oyun.mali_t(u uuid, parti bigint);
create or replace function oyun.parti_gorevli(u uuid, p_alanlar text[]) returns bigint language sql stable as $$ select coalesce((select id from oyun.partiler where gb = u and not kapali limit 1), (select parti from oyun.mali_t m where m.u = $1 limit 1)) $$;
create or replace function oyun.parti_birlesme_uygula(p_birlesme bigint, p_anket bigint, t timestamptz) returns void language plpgsql as $$ declare k oyun.partiler; h oyun.partiler; para numeric := 0; begin select * into k from oyun.partiler where id = p_birlesme; select * into h from oyun.partiler where id = p_anket;
  update oyun.partiler set kasa=kasa+para where id=h.id;
end $$;
create table if not exists oyun.sektor_yetki(sektor text, ad text, bakanlik text);
create table if not exists oyun.zamanlayici_adim(adim text, komut text, periyot_dk int, ofset_dk int, sira int, aktif boolean);
do $$ begin if not exists(select 1 from pg_constraint where conname='sirketler_sektor_check') then alter table oyun.sirketler add constraint sirketler_sektor_check check (sektor is not null and (sektor = any (array['tarim'::text,'sanayi'::text,'teknoloji'::text,'ticaret'::text,'market'::text,'akaryakit'::text,'yapi_market'::text,'elektronik_magaza'::text,'tekstil_magaza'::text,'mobilya_magaza'::text,'oto_galeri'::text]))); end if; end $$;
create table if not exists oyun.ilanlar(id bigserial primary key, kategori text not null constraint ilanlar_kategori_check check(kategori in('konut')), varlik text not null constraint ilanlar_varlik_check check(varlik in('tapu')), varlik_id bigint not null, pay numeric, satici uuid not null references oyun.profiller(id), baslik text not null check(char_length(baslik) between 5 and 70), aciklama text, fiyat numeric not null check(fiyat>=1000 and fiyat=round(fiyat)), ilk_fiyat numeric not null, onceki_fiyat numeric, pazarlik boolean not null default true, mali_goster boolean not null default false, il_id smallint, sektor text, durum text not null default 'yayinda', kaynak text not null default 'oyuncu', olusturma timestamptz not null default now(), siralama timestamptz not null default now(), bitis timestamptz not null, kapanis timestamptz, alici uuid, satis_bedeli numeric, vitrin_bitis timestamptz, ust_bitis timestamptz, acil_bitis timestamptz, renkli_bitis timestamptz, goruntulenme int not null default 0);
create unique index if not exists ilanlar_tek_yayinda on oyun.ilanlar(varlik, varlik_id, satici) where durum='yayinda';
create table if not exists oyun.ilan_teklifler(id bigserial primary key, ilan_id bigint references oyun.ilanlar(id), alici uuid, tutar numeric, karsi numeric, emanet numeric default 0, not_metni text, durum text, olusturma timestamptz, bitis timestamptz, sonuc timestamptz);
create table if not exists oyun.ilan_favori(user_id uuid, ilan_id bigint, zaman timestamptz default now()); create table if not exists oyun.ilan_bakan(ilan_id bigint, user_id uuid, zaman timestamptz, primary key(ilan_id,user_id)); create table if not exists oyun.ilan_odeme(ilan_id bigint, user_id uuid, kod text, tutar numeric, zaman timestamptz);
create table if not exists oyun.ilan_ayar(kod text primary key, ad text, tutar numeric, gun int, aciklama text, sira int); insert into oyun.ilan_ayar values('vitrin','Vitrin',3000,3,'',10) on conflict do nothing;
create table if not exists oyun.yatirim_pazar_tapu(id bigint); create table if not exists oyun.eko_bolumler(id bigint); create table if not exists oyun.eko_yapilar(id bigint); create table if not exists oyun.pazar_ayar(id int);
create table if not exists oyun.masak_t(a uuid, b uuid, t numeric); create or replace function oyun.masak_cift_kontrol(a uuid, b uuid, t numeric) returns void language sql as 'insert into oyun.masak_t values(a,b,t)';
create or replace function oyun.iliskili(a uuid, b uuid) returns boolean language sql stable as $$ select coalesce(oyun.ck_ayni_cihaz(a,b),false) $$; create or replace function oyun.iliskili_hata() returns void language plpgsql as $$ begin raise exception 'Bu iki hesap ilişkili.'; end $$;
create or replace function oyun.arama_katla(t text) returns text language sql immutable as 'select lower(t)';
create or replace function oyun.genel_kurul_kapat(p_id bigint, p_zorla boolean default false) returns text language plpgsql as $$ declare s oyun.sirketler; v numeric; begin v := (
          oyun.tasfiye_stok_degeri(s.id)
        ); return v; end $$;
CREATE OR REPLACE FUNCTION oyun.ilan_bakim()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r record; v_t timestamptz := oyun.simdi(); v_n int := 0;
begin
  for r in select tk.id, i.baslik from oyun.ilan_teklifler tk join oyun.ilanlar i on i.id = tk.ilan_id
            where tk.durum in ('bekliyor','karsi') and tk.bitis <= v_t loop
    begin
      perform oyun.ilan_teklif_kapat(r.id, 'suresi_doldu',
        format('“%s” ilanına verdiğin teklifin süresi doldu; emanetin iade edildi.', r.baslik));
      v_n := v_n + 1;
    exception when others then raise warning 'ilan_bakim teklif %: %', r.id, sqlerrm;
    end;
  end loop;
  for r in select i.id, i.bitis from oyun.ilanlar i where i.durum = 'yayinda' loop
    begin
      if r.bitis <= v_t then perform oyun.ilan_kapat(r.id, 'suresi_doldu'); v_n := v_n + 1;
      elsif not oyun.ilan_gecerli(r.id) then perform oyun.ilan_kapat(r.id, 'gecersiz'); v_n := v_n + 1;
      end if;
    exception when others then raise warning 'ilan_bakim ilan %: %', r.id, sqlerrm;
    end;
  end loop;
  return v_n;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_bant(p_varlik text, p_id bigint, p_pay numeric, OUT alt numeric, OUT ust numeric, OUT rayic numeric)
 RETURNS record
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare v_il smallint; v_tip text; v_b record; v_carpan numeric;
begin
  if p_varlik = 'tapu' then
    select tp.il_id, tp.tip into v_il, v_tip from oyun.yatirim_pazar_tapu tp where tp.id = p_id;
  elsif p_varlik = 'bolum' then
    select y.il_id, bo.tur into v_il, v_tip from oyun.eko_bolumler bo join oyun.eko_yapilar y on y.id = bo.yapi_id where bo.id = p_id;
  end if;
  if p_varlik in ('tapu','bolum') then
    rayic := oyun.yatirim_pazar_fiyat(v_il, v_tip);
    alt := round(rayic * 0.4); ust := round(rayic * 4);
  elsif p_varlik = 'tv' then
    select round(250000 + k.kasa + 1000 * (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id)
             + 3 * coalesce((select sum(h.tutar) from oyun.tv_hareket h where h.kanal_id = k.id and h.tur = 'reklam' and h.tutar > 0
                              and h.zaman > oyun.simdi() - interval '30 days'), 0)),
           greatest(10000, ceil(k.kasa))
      into rayic, alt from oyun.tv_kanal k where k.id = p_id;
    ust := round(rayic * 4);
  elsif p_varlik = 'dergi' then
    select round(oyun.gazete_kur_ucreti() + d.kasa), 10000 into rayic, alt from oyun.karikatur_dergi d where d.id = p_id;
    ust := round(rayic * 4);
  elsif p_varlik = 'gazete' then
    select round(oyun.gazete_kur_ucreti() + g.kasa + 3 * g.abonelik_ucret *
             (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > oyun.simdi())),
           greatest(10000, ceil(g.kasa))
      into rayic, alt from oyun.oyuncu_gazeteleri g where g.id = p_id;
    ust := round(rayic * 4);
  elsif oyun.bant_acik() then
    select * into v_b from oyun.pay_bandi(p_id);
    v_carpan := case when p_varlik = 'sirket' then 100 else coalesce(p_pay, 0) end;
    alt := round(coalesce(v_b.alt, 0) * v_carpan); ust := round(coalesce(v_b.ust, 0) * v_carpan);
  else
    alt := 1000; ust := 1000000000;
  end if;
  alt := greatest(1000, coalesce(alt, 1000));
  ust := least(1000000000, greatest(alt, coalesce(ust, 1000000000)));
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_devret(p_ilan bigint, p_alici uuid, p_bedel numeric, p_emanet numeric, p_teklif bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  i oyun.ilanlar; v_t timestamptz := oyun.simdi(); v_harc_a numeric; v_harc_s numeric; v_tur text;
  tp oyun.yatirim_pazar_tapu; bo oyun.eko_bolumler; s oyun.sirketler; v_pay numeric; v_odenecek numeric;
  v_il smallint; v_tip text; r record; v_alici_kad text; v_satici_kad text;
begin
  select * into i from oyun.ilanlar where id = p_ilan for update;
  if i.id is null or i.durum <> 'yayinda' or i.bitis <= v_t then raise exception 'Bu ilan artık yayında değil.'; end if;
  if i.satici = p_alici then raise exception 'Kendi ilanını satın alamazsın.'; end if;
  if p_bedel is null or p_bedel < 1000 or p_bedel <> round(p_bedel) then raise exception 'Geçersiz satış bedeli.'; end if;
  if not exists (select 1 from oyun.profiller p where p.id = i.satici and not p.yasakli) then
    raise exception 'Satıcının hesabı şu an işlem yapamıyor.'; end if;
  if oyun.iliskili(i.satici, p_alici) then perform oyun.iliskili_hata(); end if;
  v_harc_a := oyun.ilan_harc(i.varlik, p_bedel); v_harc_s := case when i.varlik in ('gazete','tv','dergi') then round(p_bedel * 0.02) else v_harc_a end;
  v_tur := case when i.varlik in ('tapu','bolum') then 'emlak' else 'sirket' end;
  select kad into v_alici_kad from oyun.profiller where id = p_alici;
  select kad into v_satici_kad from oyun.profiller where id = i.satici;

  if i.varlik = 'tapu' then
    perform oyun.yatirim_pazar_kira_tahsil(i.satici);
    select * into tp from oyun.yatirim_pazar_tapu where id = i.varlik_id for update;
    if tp.id is null or tp.sahip <> i.satici then raise exception 'Satıcı artık bu tapunun sahibi değil; ilan geçersiz.'; end if;
    v_il := tp.il_id; v_tip := tp.tip;
  elsif i.varlik = 'bolum' then
    select * into bo from oyun.eko_bolumler where id = i.varlik_id for update;
    if bo.id is null or bo.sahibi is distinct from i.satici then raise exception 'Satıcı artık bu taşınmazın sahibi değil; ilan geçersiz.'; end if;
    if exists (select 1 from oyun.eko_subeler sb where sb.bolum_id = bo.id and sb.aktif) then
      raise exception 'Kiracısı olan dükkân devredilemez; satıcı önce kira sözleşmesini bitirmeli.'; end if;
    select y.il_id into v_il from oyun.eko_yapilar y where y.id = bo.yapi_id; v_tip := bo.tur;
  elsif i.varlik in ('tv','dergi') then
    perform pg_advisory_xact_lock(99871, hashtext(i.varlik || ':' || i.varlik_id::text));
    if i.varlik = 'tv' then perform 1 from oyun.tv_kanal k where k.id = i.varlik_id for update;
    else perform 1 from oyun.karikatur_dergi d where d.id = i.varlik_id for update; end if;
    if oyun.medya_devir_engel(i.varlik, i.varlik_id, i.satici, p_alici) is not null then
      raise exception '%', oyun.medya_devir_engel(i.varlik, i.varlik_id, i.satici, p_alici); end if;
    if (select mk.kasa from oyun.medya_kurum(i.varlik, i.varlik_id) mk) > p_bedel then
      raise exception 'Kasadaki para bu bedeli geçti; satış yapılamadı. Satıcının ilan fiyatını yükseltmesi gerekiyor.'; end if;
  elsif i.varlik = 'gazete' then
    perform pg_advisory_xact_lock(99871, hashtext('gazete:' || i.varlik_id::text));
    perform 1 from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id for update;
    if oyun.medya_devir_engel('gazete', i.varlik_id, i.satici, p_alici) is not null then
      raise exception '%', oyun.medya_devir_engel('gazete', i.varlik_id, i.satici, p_alici); end if;
    if (select g.kasa from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id) > p_bedel then
      raise exception 'Gazetenin kasasındaki para bu bedeli geçti; satış yapılamadı. Satıcının ilan fiyatını yükseltmesi gerekiyor.'; end if;
  else
    if not oyun.uzaktan_modul_acik('sirket_pazari') then raise exception 'Şirket pazarı geçici olarak kapalı.'; end if;
    perform pg_advisory_xact_lock(98763, hashtext(i.varlik_id::text));
    perform oyun.sirket_hesapla(i.varlik_id);
    select * into s from oyun.sirketler where id = i.varlik_id for update;
    if s.id is null or not s.aktif then raise exception 'Şirket artık faal değil; ilan geçersiz.'; end if;
    if s.sektor = 'banka' then raise exception 'Bankalar ilanla devredilemez.'; end if;
    select o.pay into v_pay from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = i.satici for update;
    if i.varlik = 'sirket' and v_pay is distinct from 100::numeric then
      raise exception 'Satıcı artık şirketin tamamına sahip değil; ilan geçersiz.'; end if;
    if i.varlik = 'hisse' and oyun.ilan_kullanilabilir_pay(s.id, i.satici, i.id) < i.pay then
      raise exception 'Satıcının satılabilir hissesi artık yetersiz; ilan geçersiz.'; end if;
  end if;

  v_odenecek := p_bedel + v_harc_a - coalesce(p_emanet, 0);
  if v_odenecek > 0 then
    perform oyun.para_islem(p_alici, -v_odenecek, v_tur,
      format('İlan #%s: %s alımı%s', oyun.ilan_no(i.id), i.baslik, case when v_harc_a > 0 then ' (alıcı %2 tapu harcı dahil)' else '' end),
      v_t, v_harc_a);
  elsif v_odenecek < 0 then
    perform oyun.para_islem(p_alici, -v_odenecek, 'iade', format('İlan #%s: emanet farkı iade edildi', oyun.ilan_no(i.id)), v_t);
  end if;
  perform oyun.para_islem(i.satici, p_bedel - v_harc_s, v_tur,
    format('İlan #%s: %s satışı%s', oyun.ilan_no(i.id), i.baslik, case when v_harc_s > 0 then case when i.varlik in ('gazete','tv','dergi') then ' (%2 devir harcı düşüldü)' else ' (satıcı %2 tapu harcı düşüldü)' end else '' end),
    v_t, v_harc_s);

  if i.varlik = 'tapu' then
    update oyun.yatirim_pazar_tapu set sahip = p_alici, alis_bedeli = p_bedel, satin_alma = v_t, sonraki_kira = v_t + interval '7 days'
     where id = tp.id;
    update oyun.yatirim_pazar_ilan set durum = 'iptal', kapanma = v_t where kaynak = 'yatirim' and ref_id = tp.id and durum = 'acik';
    insert into oyun.yatirim_pazar_islem(kaynak, ref_id, il_id, tip, satici, alici, bedel, alici_harc, satici_harc)
      values ('ilan', tp.id, v_il, v_tip, i.satici, p_alici, p_bedel, v_harc_a, v_harc_s);
  elsif i.varlik = 'bolum' then
    update oyun.eko_bolumler set sahibi = p_alici, satildi = v_t where id = bo.id;
    update oyun.yatirim_pazar_ilan set durum = 'iptal', kapanma = v_t where kaynak = 'proje' and ref_id = bo.id and durum = 'acik';
    insert into oyun.yatirim_pazar_islem(kaynak, ref_id, il_id, tip, satici, alici, bedel, alici_harc, satici_harc)
      values ('ilan', bo.id, v_il, v_tip, i.satici, p_alici, p_bedel, v_harc_a, v_harc_s);
  elsif i.varlik in ('tv','dergi') then
    if i.varlik = 'tv' then
      update oyun.tv_kanal set sahip = p_alici where id = i.varlik_id;
      update oyun.tv_sunucu set durum = 'ayrildi', bitis = v_t where kanal_id = i.varlik_id and user_id = p_alici and durum in ('teklif','aktif');
      update oyun.tv_program set sunucu = p_alici where kanal_id = i.varlik_id and durum = 'planli' and sunucu = i.satici;
      insert into oyun.tv_hareket(kanal_id, zaman, tutar, tur, aciklama)
        values (i.varlik_id, v_t, 0, 'devir', format('Kanal %s tarafından %s adlı oyuncuya satıldı', v_satici_kad, v_alici_kad));
    else
      update oyun.karikatur_dergi set sahip = p_alici where id = i.varlik_id;
    end if;
    insert into oyun.ticaret_devir_kayit(tur, varlik_id, satici, alici, bedel, pay, zaman, aciklama)
      select 'medya_' || i.varlik, i.varlik_id, i.satici, p_alici, p_bedel, 100, v_t,
             format('İlan Meydanı #%s: %s (%s) satıldı', oyun.ilan_no(i.id), mk.ad, oyun.medya_tur_ad(i.varlik)) from oyun.medya_kurum(i.varlik, i.varlik_id) mk;
    perform oyun.olay('basin', format('Medyada el değiştirme: “%s” adlı %s yeni sahibi %s oldu.', mk.ad,
              case i.varlik when 'tv' then 'TV kanalının' else 'karikatür dergisinin' end, oyun.kad(p_alici)), null, null, v_t)
       from oyun.medya_kurum(i.varlik, i.varlik_id) mk;
  elsif i.varlik = 'gazete' then
    update oyun.oyuncu_gazeteleri set sahip = p_alici where id = i.varlik_id;
    insert into oyun.gazete_hareket(gazete_id, zaman, tutar, tur, aciklama)
      values (i.varlik_id, v_t, 0, 'devir', format('Gazete %s tarafından %s adlı oyuncuya satıldı', v_satici_kad, v_alici_kad));
    insert into oyun.ticaret_devir_kayit(tur, varlik_id, satici, alici, bedel, pay, zaman, aciklama)
      select 'medya_gazete', g.id, i.satici, p_alici, p_bedel, 100, v_t,
             format('İlan Meydanı #%s: %s gazetesi satıldı', oyun.ilan_no(i.id), g.ad) from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
    perform oyun.olay('basin', format('Basında el değiştirme: “%s” gazetesinin yeni sahibi %s oldu.', g.ad, oyun.kad(p_alici)), null, null, v_t)
       from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
  elsif i.varlik = 'hisse' then
    if v_pay = i.pay then
      delete from oyun.sirket_ortaklari where sirket_id = s.id and user_id = i.satici;
    else
      update oyun.sirket_ortaklari set pay = pay - i.pay where sirket_id = s.id and user_id = i.satici;
    end if;
    insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (s.id, p_alici, i.pay)
      on conflict (sirket_id, user_id) do update set pay = oyun.sirket_ortaklari.pay + excluded.pay;
    perform set_config('oyun.ilan_senkron', '1', true);
    update oyun.sirketler set satilik = null where id = s.id and satilik is not null;
    perform set_config('oyun.ilan_senkron', '', true);
    update oyun.sirket_teklif set durum = 'iptal' where sirket_id = s.id and satici = i.satici and durum = 'bekliyor'
      and pay > coalesce((select o.pay from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = i.satici), 0);
    insert into oyun.ticaret_devir_kayit(tur, varlik_id, satici, alici, bedel, pay, zaman, aciklama)
      values ('sirket_hisse', s.id, i.satici, p_alici, p_bedel, i.pay, v_t,
              format('İlan Meydanı #%s: %s şirketinden %s pay devri', oyun.ilan_no(i.id), s.ad, oyun.ilan_pay_yaz(i.pay)));
  else
    delete from oyun.sirket_ortaklari where sirket_id = s.id;
    insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (s.id, p_alici, 100);
    perform set_config('oyun.ilan_senkron', '1', true);
    update oyun.sirketler set satilik = null where id = s.id and satilik is not null;
    perform set_config('oyun.ilan_senkron', '', true);
    update oyun.sirket_teklif set durum = 'iptal' where sirket_id = s.id and durum = 'bekliyor';
    insert into oyun.ticaret_devir_kayit(tur, varlik_id, satici, alici, bedel, pay, zaman, aciklama)
      values ('sirket_tam', s.id, i.satici, p_alici, p_bedel, 100, v_t,
              format('İlan Meydanı #%s: %s şirketinin tamamı devredildi', oyun.ilan_no(i.id), s.ad));
  end if;

  if v_harc_a + v_harc_s > 0 then
    update oyun.ulke set hazine = hazine + (v_harc_a + v_harc_s) / oyun.pazar_tl_milyar() where id = 1;
    perform oyun.masak_cift_kontrol(i.satici, p_alici, p_bedel);
  end if;

  update oyun.ilanlar set durum = 'satildi', alici = p_alici, satis_bedeli = p_bedel, kapanis = v_t where id = i.id;
  if p_teklif is not null then
    update oyun.ilan_teklifler set durum = 'kabul', emanet = 0, sonuc = v_t where id = p_teklif;
  end if;
  for r in select tk.id from oyun.ilan_teklifler tk where tk.ilan_id = i.id and tk.durum in ('bekliyor','karsi')
             and tk.id is distinct from p_teklif loop
    perform oyun.ilan_teklif_kapat(r.id, 'kapandi', format('“%s” ilanı başka bir alıcıya satıldı; teklif emanetin iade edildi.', i.baslik));
  end loop;
  perform oyun.ilan_varlik_temizle(i.varlik, i.varlik_id);

  perform oyun.bildir(i.satici, format('Satış tamamlandı: “%s” %s ₺ bedelle %s adlı oyuncuya geçti.', i.baslik, oyun.tl(p_bedel), v_alici_kad), v_t);
  perform oyun.bildir(p_alici, format('Hayırlı olsun! “%s” artık senin (%s ₺, satıcı %s).', i.baslik, oyun.tl(p_bedel), v_satici_kad), v_t);
  return jsonb_build_object('tamam', true, 'ilan', i.id, 'bedel', p_bedel, 'odenen', p_bedel + v_harc_a,
                            'saticiya', p_bedel - v_harc_s, 'harc', v_harc_a);
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_gazete_alici(p_alici uuid)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare z timestamptz;
begin
  if exists (select 1 from oyun.oyuncu_gazeteleri g where g.sahip = p_alici and g.aktif) then
    raise exception 'Zaten bir gazeten var. Bir oyuncunun en çok bir gazetesi olabilir; yenisini almak için önce kendininkini sat.'; end if;
  perform oyun.statu_kontrol(p_alici, 'gazete_statu', 'Gazete satın almak');
  select max(k.zaman) into z from oyun.mod_kurum_kapatma k where k.sahip = p_alici and k.kurum_tur = 'gazete';
  if z is not null and z > oyun.simdi() - interval '7 days' then
    raise exception 'Önceki gazeten oyun yönetimi kararıyla kapatıldı; % tarihine kadar gazete alamazsın.',
      to_char((z + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_gecerli(p_ilan bigint)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare i oyun.ilanlar;
begin
  select * into i from oyun.ilanlar where id = p_ilan;
  if i.id is null then return false; end if;
  if exists (select 1 from oyun.profiller p where p.id = i.satici and p.yasakli
             and (p.engel_bitis is null or p.engel_bitis > oyun.simdi())) then return false; end if;
  if i.varlik = 'tapu' then
    return exists (select 1 from oyun.yatirim_pazar_tapu tp where tp.id = i.varlik_id and tp.sahip = i.satici);
  elsif i.varlik = 'bolum' then
    return exists (select 1 from oyun.eko_bolumler b where b.id = i.varlik_id and b.sahibi = i.satici)
       and not exists (select 1 from oyun.eko_subeler sb where sb.bolum_id = i.varlik_id and sb.aktif);
  elsif i.varlik in ('tv','dergi') then
    return exists (select 1 from oyun.medya_kurum(i.varlik, i.varlik_id) mk where mk.sahip = i.satici and mk.aktif);
  elsif i.varlik = 'gazete' then
    return exists (select 1 from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id and g.sahip = i.satici and g.aktif);
  elsif i.varlik = 'sirket' then
    return exists (select 1 from oyun.sirketler s where s.id = i.varlik_id and s.aktif and s.sektor <> 'banka')
       and exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = i.varlik_id and o.user_id = i.satici and o.pay = 100);
  else
    return exists (select 1 from oyun.sirketler s where s.id = i.varlik_id and s.aktif and s.sektor <> 'banka')
       and oyun.ilan_kullanilabilir_pay(i.varlik_id, i.satici, i.id) >= i.pay;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_harc(p_varlik text, p_bedel numeric)
 RETURNS numeric
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case when p_varlik in ('tapu','bolum') then round(coalesce(p_bedel, 0) * 0.02) else 0 end
$function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_kapat(p_ilan bigint, p_durum text, p_bildir boolean DEFAULT true)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare i oyun.ilanlar; r record; v_t timestamptz := oyun.simdi(); v_mesaj text;
begin
  select * into i from oyun.ilanlar where id = p_ilan for update;
  if i.id is null or i.durum <> 'yayinda' then return; end if;
  update oyun.ilanlar set durum = p_durum, kapanis = v_t where id = i.id;
  v_mesaj := format('“%s” ilanı yayından kalktı; teklif emanetin iade edildi.', i.baslik);
  for r in select tk.id from oyun.ilan_teklifler tk where tk.ilan_id = i.id and tk.durum in ('bekliyor','karsi') loop
    perform oyun.ilan_teklif_kapat(r.id, 'kapandi', v_mesaj);
  end loop;
  if i.varlik = 'sirket' then
    perform set_config('oyun.ilan_senkron', '1', true);
    update oyun.sirketler set satilik = null where id = i.varlik_id and satilik is not null;
    perform set_config('oyun.ilan_senkron', '', true);
  end if;
  if p_bildir and p_durum = 'suresi_doldu' then
    perform oyun.bildir(i.satici, format('“%s” ilanının 30 günlük yayın süresi doldu. İstersen İlan Meydanı’ndan yeniden ilan verebilirsin.', i.baslik), v_t);
  elsif p_bildir and p_durum = 'gecersiz' then
    perform oyun.bildir(i.satici, format('“%s” ilanı yayından kalktı: ilandaki varlık artık satılabilir durumda değil.', i.baslik), v_t);
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_kullanilabilir_pay(p_sirket bigint, p_user uuid, p_haric bigint DEFAULT NULL::bigint)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare v_pay numeric; v_borsa numeric := 0; v_eski numeric; v_ilan numeric;
begin
  select o.pay into v_pay from oyun.sirket_ortaklari o where o.sirket_id = p_sirket and o.user_id = p_user;
  if v_pay is null then return 0; end if;
  if to_regclass('oyun.borsa_emir') is not null then
    execute 'select coalesce(sum(kalan),0) from oyun.borsa_emir where sirket_id=$1 and satici=$2 and durum=''acik'''
      into v_borsa using p_sirket, p_user;
  end if;
  select coalesce(sum(h.pay), 0) into v_eski from oyun.sirket_hisse_ilanlari h
   where h.sirket_id = p_sirket and h.satici = p_user and h.durum = 'acik';
  select coalesce(sum(i.pay), 0) into v_ilan from oyun.ilanlar i
   where i.varlik = 'hisse' and i.varlik_id = p_sirket and i.satici = p_user and i.durum = 'yayinda'
     and i.id is distinct from p_haric;
  return greatest(0, v_pay - coalesce(v_borsa, 0) - v_eski - v_ilan);
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_medya_alici(p_tur text, p_alici uuid)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare z timestamptz;
begin
  if p_tur = 'tv' then
    if exists (select 1 from oyun.tv_kanal k where k.sahip = p_alici and k.aktif) then
      raise exception 'Zaten bir TV kanalın var. Bir oyuncunun en çok bir kanalı olabilir; yenisini almak için önce kendininkini sat.'; end if;
  elsif p_tur = 'dergi' then
    if exists (select 1 from oyun.karikatur_dergi d where d.sahip = p_alici and d.aktif) then
      raise exception 'Zaten bir dergin var. Bir oyuncunun en çok bir dergisi olabilir; yenisini almak için önce kendininkini sat.'; end if;
    select max(k.zaman) into z from oyun.mod_kurum_kapatma k where k.sahip = p_alici and k.kurum_tur = 'dergi';
    if z is not null and z > oyun.simdi() - interval '7 days' then
      raise exception 'Önceki dergin oyun yönetimi kararıyla kapatıldı; % tarihine kadar dergi alamazsın.',
        to_char((z + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_no(p_id bigint)
 RETURNS bigint
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$ select 1000000 + p_id $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_ozet(p_id bigint, p_u uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare i oyun.ilanlar; v_t timestamptz := oyun.simdi(); v_oz text; v_gorsel text; v_il text; v_kad text;
begin
  select * into i from oyun.ilanlar where id = p_id;
  if i.id is null then return null; end if;
  select x.ad into v_il from oyun.iller x where x.id = i.il_id;
  select pr.kad into v_kad from oyun.profiller pr where pr.id = i.satici;
  if i.varlik = 'tapu' then
    select tp.tip, concat_ws(' · ', tp.alan_m2 || ' m²',
             case when tp.haftalik_kira > 0 then 'haftalık kira ' || oyun.tl(tp.haftalik_kira) || ' ₺' end)
      into v_gorsel, v_oz from oyun.yatirim_pazar_tapu tp where tp.id = i.varlik_id;
  elsif i.varlik = 'bolum' then
    select bo.tur, concat_ws(' · ', bo.alan_m2 || ' m²', y.ad, case when bo.tur = 'daire' then 'haftalık kira ' || oyun.tl(oyun.daire_haftalik_kira(y.il_id)) || ' ₺' end) /* daire_kira_20261224 */
      into v_gorsel, v_oz from oyun.eko_bolumler bo join oyun.eko_yapilar y on y.id = bo.yapi_id where bo.id = i.varlik_id;
  elsif i.varlik = 'tv' then
    v_gorsel := 'tv';
    select concat_ws(' · ', k.ad, (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id) || ' takipçi')
      into v_oz from oyun.tv_kanal k where k.id = i.varlik_id;
  elsif i.varlik = 'dergi' then
    v_gorsel := 'dergi';
    select concat_ws(' · ', d.ad, (select count(*) from oyun.karikatur_sayi ks where ks.dergi_id = d.id) || ' sayı')
      into v_oz from oyun.karikatur_dergi d where d.id = i.varlik_id;
  elsif i.varlik = 'gazete' then
    v_gorsel := 'gazete';
    select concat_ws(' · ', g.ad, (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > v_t) || ' abone')
      into v_oz from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
  elsif i.varlik = 'sirket' then
    v_gorsel := 'sirket'; v_oz := concat_ws(' · ', oyun.ilan_sektor_ad(i.sektor), 'şirketin tamamı');
  else
    v_gorsel := 'hisse'; v_oz := concat_ws(' · ', oyun.ilan_sektor_ad(i.sektor), oyun.ilan_pay_yaz(i.pay) || ' hisse');
  end if;
  return jsonb_build_object(
    'id', i.id, 'no', oyun.ilan_no(i.id), 'kategori', i.kategori, 'varlik', i.varlik, 'baslik', i.baslik,
    'fiyat', i.fiyat, 'dustu', coalesce(i.onceki_fiyat > i.fiyat, false), 'il', v_il, 'il_id', i.il_id,
    'tarih', i.olusturma, 'siralama', i.siralama, 'sektor', i.sektor, 'pay', i.pay, 'satici', v_kad,
    'benim', i.satici = p_u, 'acil', coalesce(i.acil_bitis > v_t, false), 'vitrin', coalesce(i.vitrin_bitis > v_t, false),
    'ust', coalesce(i.ust_bitis > v_t, false), 'renkli', coalesce(i.renkli_bitis > v_t, false),
    'gorsel', coalesce(v_gorsel, i.varlik), 'ozellik', v_oz, 'pazarlik', i.pazarlik, 'durum', i.durum,
    'bitis', i.bitis, 'goruntulenme', i.goruntulenme, 'kaynak', i.kaynak, 'satis_bedeli', i.satis_bedeli);
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_pay_yaz(p_pay numeric)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select '%' || replace(trim_scale(round(p_pay, 2))::text, '.', ',')
$function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_sektor_ad(p_k text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case p_k
    when 'ajans' then 'Reklam ajansı' when 'akaryakit' then 'Akaryakıt' when 'banka' then 'Banka'
    when 'danismanlik' then 'Danışmanlık' when 'e_ticaret' then 'E-ticaret' when 'elektronik_magaza' then 'Elektronik mağazası'
    when 'enerji' then 'Enerji' when 'insaat' then 'İnşaat' when 'lojistik' then 'Lojistik' when 'market' then 'Market'
    when 'medya' then 'Medya' when 'oto_galeri' then 'Oto galeri' when 'oto_servis' then 'Oto servis'
    when 'ozel_hastane' then 'Özel hastane' when 'ozel_okul' then 'Özel okul' when 'sanayi' then 'Sanayi'
    when 'tarim' then 'Tarım' when 'teknoloji' then 'Teknoloji' when 'ticaret' then 'Ticaret' when 'turizm' then 'Turizm'
    when 'ulasim' then 'Ulaşım'
    else initcap(replace(coalesce(p_k, ''), '_', ' ')) end
$function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_sirket_il(p_sirket bigint)
 RETURNS smallint
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select coalesce(
    (select m.il_id from oyun.sirket_merkezleri m where m.sirket_id = p_sirket limit 1),
    (select p.il_id from oyun.profiller p where p.id = oyun.sirket_sahibi(p_sirket)))
$function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_tarih(p_t timestamp with time zone)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select to_char(p_t at time zone 'Europe/Istanbul', 'DD.MM.YYYY')
$function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_teklif_kapat(p_teklif bigint, p_durum text, p_mesaj text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare tk oyun.ilan_teklifler; v_t timestamptz := oyun.simdi();
begin
  select * into tk from oyun.ilan_teklifler where id = p_teklif for update;
  if tk.id is null or tk.durum not in ('bekliyor','karsi') then return; end if;
  if tk.emanet > 0 then
    perform oyun.para_islem(tk.alici, tk.emanet, 'iade',
      format('İlan #%s: teklif emaneti iade edildi', oyun.ilan_no(tk.ilan_id)), v_t);
  end if;
  update oyun.ilan_teklifler set durum = p_durum, emanet = 0, sonuc = v_t where id = tk.id;
  if p_mesaj is not null then perform oyun.bildir(tk.alici, p_mesaj, v_t); end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_tip_ad(p_tip text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case p_tip when 'daire' then 'Daire' when 'dukkan' then 'Dükkân' when 'arsa' then 'Arsa'
                    when 'sirket' then 'Şirket' when 'hisse' then 'Şirket hissesi' when 'gazete' then 'Gazete' when 'tv' then 'TV kanalı' when 'dergi' then 'Karikatür dergisi' else p_tip end
$function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_tv_kasa_kilit(p_kanal bigint)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
begin
  if exists (select 1 from oyun.ilanlar i join oyun.tv_kanal k on k.id = i.varlik_id and k.sahip = i.satici
              where i.varlik = 'tv' and i.varlik_id = p_kanal and i.durum = 'yayinda' and i.bitis > oyun.simdi()) then
    raise exception 'Kanalın İlan Meydanı’nda satılıkken kasasından para çıkaramazsın. Önce ilanı kaldır.'; end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.ilan_varlik_temizle(p_varlik text, p_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r record;
begin
  for r in select i.id from oyun.ilanlar i where i.durum = 'yayinda'
            and ((p_varlik in ('sirket','hisse') and i.varlik in ('sirket','hisse') and i.varlik_id = p_id)
              or (p_varlik in ('tapu','bolum','gazete','tv','dergi') and i.varlik = p_varlik and i.varlik_id = p_id)) loop
    if not oyun.ilan_gecerli(r.id) then perform oyun.ilan_kapat(r.id, 'gecersiz'); end if;
  end loop;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.npc_kar_dagitim_tick()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_yerel timestamp := now() AT TIME ZONE 'Europe/Istanbul';
  v_kesim timestamptz := ((now() AT TIME ZONE 'Europe/Istanbul')::date::timestamp + interval '20 hours') AT TIME ZONE 'Europe/Istanbul';
  s record; d oyun.npc_kar_dagitim_durum; o record;
  v_satis numeric; v_bakim numeric; v_bakiye numeric;
  v_pay_limit numeric; v_odenen numeric; v_odeme numeric; v_n integer:=0; v_sube numeric; v_sube_vergi numeric; v_sb record; v_kv numeric := coalesce(nullif(oyun.eko_vergi_oran('kurumlar'),0),20); /*NPC_SUBE_GELIR*/
BEGIN
  -- NPC stores use the local 20:00 profit cutoff. Keep the company panel
  -- schedule in sync even when there is no distributable profit today.
  IF NOT pg_try_advisory_xact_lock(882772) THEN RETURN 0; END IF;
  UPDATE oyun.sirketler c
     SET sonraki_kazanc = CASE WHEN now() >= v_kesim
                              THEN v_kesim + interval '1 day' ELSE v_kesim END
   WHERE c.aktif
     AND EXISTS (SELECT 1 FROM oyun.npc_urun_katalog n WHERE n.sektor=c.sektor)
     AND c.sonraki_kazanc IS DISTINCT FROM
         (CASE WHEN now() >= v_kesim THEN v_kesim + interval '1 day' ELSE v_kesim END);
  IF extract(hour FROM v_yerel)<20 THEN RETURN 0; END IF;
  FOR s IN
    SELECT c.id,c.ad,c.kasa,c.kurulus
    FROM oyun.sirketler c
    WHERE c.aktif
       AND EXISTS (SELECT 1 FROM oyun.npc_urun_katalog n WHERE n.sektor=c.sektor)
    ORDER BY c.id
  LOOP
    INSERT INTO oyun.npc_kar_dagitim_durum(sirket_id,son_kesim)
    VALUES(s.id,s.kurulus) ON CONFLICT(sirket_id) DO NOTHING;
    SELECT * INTO d FROM oyun.npc_kar_dagitim_durum WHERE sirket_id=s.id FOR UPDATE;
    IF d.son_kesim>=v_kesim THEN CONTINUE; END IF;
    PERFORM 1 FROM oyun.sirketler WHERE id=s.id FOR UPDATE;
    SELECT coalesce(sum(tutar-maliyet-vergi-isletme_gideri),0)
    INTO v_satis FROM oyun.npc_satis_kayit
    WHERE sirket_id=s.id AND zaman>d.son_kesim AND zaman<=v_kesim;
    SELECT coalesce(sum(tutar),0)
    INTO v_bakim FROM oyun.sirket_hareket
    WHERE sirket_id=s.id AND zaman>d.son_kesim AND zaman<=v_kesim
      AND aciklama='NPC mağaza 15 dakikalık personel, enerji ve bakım';
    v_sube:=0;
    FOR v_sb IN SELECT b.il_id,b.acilis FROM oyun.sirket_il_subeleri b WHERE b.sirket_id=s.id AND b.acilis<v_kesim LOOP
      v_sube:=v_sube+round(oyun.npc_sube_gunluk_net(s.id,v_sb.il_id::smallint,v_kesim)*
        least(3,greatest(0,extract(epoch FROM (v_kesim-greatest(d.son_kesim,v_sb.acilis)))/86400.0)));
    END LOOP;
    IF v_sube>0 THEN
      v_sube_vergi:=round(v_sube*v_kv/(100-v_kv));
      UPDATE oyun.sirketler SET kasa=kasa+v_sube WHERE id=s.id;
      UPDATE oyun.ulke SET hazine=hazine+v_sube_vergi/oyun.pazar_tl_milyar() WHERE id=1;
      INSERT INTO oyun.sirket_hareket(sirket_id,zaman,tutar,aciklama,faaliyet_gelir,faaliyet_gider,dagitilan_kar)
      VALUES(s.id,now(),v_sube,format('Şubelerin günlük net kârı (%s · kurumlar vergisi %s ₺ ödendi)',to_char(v_kesim AT TIME ZONE 'Europe/Istanbul','DD.MM.YYYY'),oyun.tl(v_sube_vergi)),v_sube+v_sube_vergi,v_sube_vergi,0);
    END IF;
    v_bakiye:=d.biriken_net+v_satis+v_bakim+v_sube;
    v_pay_limit:=least(greatest(0,v_bakiye),
      greatest(0,(SELECT kasa FROM oyun.sirketler WHERE id=s.id)));
    v_odenen:=0;
    FOR o IN SELECT user_id,pay FROM oyun.sirket_ortaklari
      WHERE sirket_id=s.id AND NOT kar_kasada ORDER BY user_id
    LOOP
      v_odeme:=least(round(v_pay_limit*o.pay/100),greatest(0,v_pay_limit-v_odenen));
      IF v_odeme<=0 THEN CONTINUE; END IF;
      UPDATE oyun.sirketler SET kasa=kasa-v_odeme
      WHERE id=s.id AND kasa>=v_odeme;
      IF NOT FOUND THEN RAISE EXCEPTION 'NPC kâr ödeme bakiyesi yetersiz, şirket %',s.id; END IF;
      PERFORM oyun.para_islem(o.user_id,v_odeme,'sirket',
        format('%s NPC faaliyet dönem kâr payı (%s)',s.ad,to_char(v_kesim AT TIME ZONE 'Europe/Istanbul','DD.MM.YYYY')),
        now());
      INSERT INTO oyun.sirket_hareket(sirket_id,zaman,tutar,aciklama,faaliyet_gelir,faaliyet_gider,dagitilan_kar)
      VALUES(s.id,now(),-v_odeme,'NPC dönem kâr payı ortak ödemesi',0,0,v_odeme);
      v_odenen:=v_odenen+v_odeme;
    END LOOP;
    UPDATE oyun.npc_kar_dagitim_durum SET son_kesim=v_kesim,
      biriken_net=v_bakiye-v_odenen,
      toplam_odenen=toplam_odenen+v_odenen,
      son_odeme=CASE WHEN v_odenen>0 THEN now() ELSE son_odeme END
      WHERE sirket_id=s.id;
    v_n:=v_n+1;
  END LOOP;
  RETURN v_n;
END
$function$
;
CREATE OR REPLACE FUNCTION oyun.pazar_hesapla(p_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare s oyun.sirketler; ps oyun.pazar_sirket; t timestamptz := oyun.simdi(); n int; i int; h jsonb; zt timestamptz; gun date;
  gurultu numeric; gelir numeric; gider numeric; ruhsat numeric; ceza numeric; v_vergi numeric; net numeric; oran numeric;
  x record; distributed numeric; distributable numeric; v_odeme numeric; tlm numeric; ilad text; kasa_son numeric;
  en jsonb; yonetim numeric; a oyun.pazar_ayar; sabit numeric; reklam numeric; enerji numeric; lojistik numeric;
  b2b_in numeric; brut numeric; kv numeric; tes jsonb; indirim numeric; net_op numeric; tesvik_tl numeric;
  reklam_bonus numeric; kalite_bonus numeric;
begin
  select * into s from oyun.sirketler where id = p_id for update;
  select * into ps from oyun.pazar_sirket where sirket_id = p_id for update;
  if s.id is null or ps.sirket_id is null or not s.aktif or s.sonraki_kazanc > t then return; end if;
  if exists(select 1 from oyun.npc_urun_katalog n where n.sektor=s.sektor) then return; end if;
  select * into a from oyun.pazar_ayar where id = 1;
  n := least(30, floor(extract(epoch from (t - s.sonraki_kazanc)) / 86400)::int + 1);
  tlm := oyun.pazar_tl_milyar();
  select ad into ilad from oyun.iller where id = ps.il_id;
  kv := coalesce(nullif(oyun.eko_vergi_oran('kurumlar'), 0), a.kurumlar);
  for i in 1..n loop
    zt := s.sonraki_kazanc + (i - 1) * interval '1 day';
    gun := (zt at time zone 'Europe/Istanbul')::date;
    if ps.otopilot and (ps.hafta % 7 = 0) then
      en := oyun.pazar_en_iyi(p_id, zt);
      if en is not null and ((en->>'fiyat')::int <> ps.fiyat or (en->>'kalite')::int <> ps.kalite) then
        update oyun.pazar_sirket set fiyat = (en->>'fiyat')::int, kalite = (en->>'kalite')::int where sirket_id = p_id;
        select * into ps from oyun.pazar_sirket where sirket_id = p_id;
      end if;
    end if;
    h := oyun.pazar_tahmin(p_id, null, null, null, zt);
    gurultu := 0.88 + random()::numeric * 0.24;
    gelir := round((h->>'gelir')::numeric / 7 * gurultu);
    yonetim := case when ps.otopilot then round(gelir * a.yonetici_ucret / 100) else 0 end;
    sabit := (h->>'sabit')::numeric / 7;
    reklam := round(gelir * (array[0, 0.015, 0.03, 0.05])[coalesce(ps.reklam, 0) + 1]);
    gider := round(((h->>'gider')::numeric - (h->>'reklam')::numeric) / 7) + reklam + yonetim;
    oran := coalesce((h->>'ruhsat_oran')::numeric, 0);
    ruhsat := round(gelir * oran / 100);
    ceza := case when (h->>'ceza')::numeric > 0 then round(gelir * 0.12) else 0 end;
    net_op := gelir - gider - ruhsat - ceza;

    enerji := round(sabit * 0.30); lojistik := round(sabit * 0.20);
    if s.sektor <> 'enerji' then perform oyun.b2b_ode(p_id, 'enerji', enerji, ps.il_id, 'Elektrik faturası', gun); end if;
    if s.sektor <> 'ulasim' then perform oyun.b2b_ode(p_id, 'ulasim', lojistik, ps.il_id, 'Lojistik ve servis', gun); end if;
    if reklam > 0 and s.sektor <> 'medya' then perform oyun.b2b_ode(p_id, 'medya', reklam, ps.il_id, 'Reklam', gun); end if;

    with u as (update oyun.eko_b2b set islendi = true where satici = p_id and not islendi returning tutar)
    select coalesce(sum(tutar), 0) into b2b_in from u;

    brut := net_op + b2b_in;
    tes := oyun.bolge_tesvik(ps.il_id);
    indirim := (tes->>'vergi_indirim')::numeric;
    v_vergi := round(greatest(0, brut) * kv / 100 * (1 - indirim / 100));
    tesvik_tl := round(greatest(0, brut) * kv / 100) - v_vergi;
    net := brut - v_vergi;

    if v_vergi > 0 then update oyun.ulke set hazine = hazine + v_vergi / tlm where id = 1; end if;
    if ruhsat > 0 then
      update oyun.il_durum set kasa = coalesce(kasa, 0) + ruhsat / tlm where il_id = ps.il_id;
      insert into oyun.il_ruhsat(il_id, toplam) values (ps.il_id, ruhsat)
        on conflict (il_id) do update set toplam = oyun.il_ruhsat.toplam + excluded.toplam;
    end if;
    update oyun.il_durum set
      gelisim = oyun.sinir(gelisim + (0.03 + case ps.kaynak when 'yenilenebilir' then 0.05 else 0 end) / 7, 0, 100),
      memnuniyet = oyun.sinir(memnuniyet + (case when s.sektor = 'enerji' and ps.kaynak = 'komur' then -0.4 when ps.kalite >= 2 then 0.05 else 0 end) / 7, 0, 100)
    where il_id = ps.il_id;

    update oyun.sirketler set kasa = kasa + net_op - v_vergi where id = p_id;
    distributed := 0;
    if net > 0 then
      distributable := least(net, greatest(0, (select kasa from oyun.sirketler where id = p_id)));
      for x in select * from oyun.sirket_ortaklari where sirket_id = p_id loop
        if not x.kar_kasada then
          v_odeme := least(round(distributable * x.pay / 100, 2), greatest(0, distributable - distributed));
          if v_odeme > 0 then
            perform oyun.para_islem(x.user_id, v_odeme, 'sirket', format('%s günlük net kâr payı (%s)', s.ad, to_char(gun, 'DD.MM')), t);
            distributed := distributed + v_odeme;
          end if;
        end if;
      end loop;
      update oyun.sirketler set kasa = kasa - distributed where id = p_id;
    end if;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar)
    values (p_id, t, net, format('Günlük faaliyet %s (%s): pazar payı %%%s, %s rakip%s%s', to_char(gun, 'DD.MM'),
            ilad, h->>'pay', h->>'rakip', case when ps.otopilot then ', otopilot' else '' end,
            case when b2b_in > 0 then format(', şirketlerden %s ₺ satış', oyun.tl(b2b_in)) else '' end) || coalesce(h->>'verim_not', ''),
            gelir + b2b_in, gider + ruhsat + ceza + v_vergi, distributed);
    insert into oyun.pazar_rapor(sirket_id, zaman, il_id, pazar, pay, rakip, gelir, gider, ruhsat, vergi, ceza, net, fiyat, kalite, kaynak)
    values (p_id, zt + interval '1 day', ps.il_id, round((h->>'pazar')::numeric / 7), (h->>'pay')::numeric, (h->>'rakip')::int,
            gelir + b2b_in, gider, ruhsat, v_vergi, ceza, net, ps.fiyat, ps.kalite, ps.kaynak);
    insert into oyun.eko_gunluk(sirket_id, gun, gelir, gider, reklam, b2b_gider, b2b_gelir, ruhsat, ceza, vergi, tesvik, net, dagitilan,
                                pazar, pay, rakip, fiyat, kalite, il_id, zaman)
    values (p_id, gun, gelir, gider, reklam, enerji + lojistik + reklam, b2b_in, ruhsat, ceza, v_vergi, tesvik_tl, net, distributed,
            round((h->>'pazar')::numeric / 7), (h->>'pay')::numeric, (h->>'rakip')::int, ps.fiyat, ps.kalite, ps.il_id, t)
    on conflict on constraint eko_gunluk_pkey do update set
      gelir = oyun.eko_gunluk.gelir + excluded.gelir, gider = oyun.eko_gunluk.gider + excluded.gider,
      reklam = oyun.eko_gunluk.reklam + excluded.reklam, b2b_gider = oyun.eko_gunluk.b2b_gider + excluded.b2b_gider,
      b2b_gelir = oyun.eko_gunluk.b2b_gelir + excluded.b2b_gelir, ruhsat = oyun.eko_gunluk.ruhsat + excluded.ruhsat,
      ceza = oyun.eko_gunluk.ceza + excluded.ceza, vergi = oyun.eko_gunluk.vergi + excluded.vergi,
      tesvik = oyun.eko_gunluk.tesvik + excluded.tesvik, net = oyun.eko_gunluk.net + excluded.net,
      dagitilan = oyun.eko_gunluk.dagitilan + excluded.dagitilan, zaman = excluded.zaman;

    reklam_bonus := (array[0, 3, 6, 10])[coalesce(ps.reklam, 0) + 1];
    kalite_bonus := 3 + 2.5 * ps.kalite + case ps.kaynak when 'yenilenebilir' then 3 else 0 end;
    update oyun.pazar_sirket set marka = least(100, marka * 0.985 + (kalite_bonus + reklam_bonus) / 7.0),
      hafta = hafta + 1 where sirket_id = p_id;
    select * into ps from oyun.pazar_sirket where sirket_id = p_id;

    select kasa into kasa_son from oyun.sirketler where id = p_id;
    /*KONK_ONCE*/
    if kasa_son < 0 and s.sektor <> 'banka' then
      perform oyun.konkordato_baslat(p_id, null, t);
    elsif kasa_son < 0 then
      update oyun.sirketler set aktif = false, kasa = 0, satilik = null, son_islem = t,
        sonraki_kazanc = s.sonraki_kazanc + i * interval '1 day' where id = p_id;
      update oyun.borsa_emir set durum = 'iptal' where sirket_id = p_id and durum = 'acik';
      perform oyun.olay('ekonomi', format('%s (%s, %s) iflas etti; kasası tükendi.', s.ad,
        (select ad from oyun.pazar_sektor where kod = s.sektor), ilad), ps.il_id, null, t);
      for x in select user_id from oyun.sirket_ortaklari where sirket_id = p_id loop
        perform oyun.bildir(x.user_id, format('%s iflas etti: şirket kasası tükendi ve faaliyet durdu.', s.ad), t);
      end loop;
      return;
    end if;
  end loop;
  update oyun.sirketler set sonraki_kazanc = sonraki_kazanc + n * interval '1 day', son_islem = t where id = p_id;
  if kasa_son >= 0 and kasa_son < s.sermaye * 0.25 and coalesce(net, 0) < 0 and (ps.son_uyari is null or ps.son_uyari < t - interval '2 days') then
    update oyun.pazar_sirket set son_uyari = t where sirket_id = p_id;
    for x in select user_id from oyun.sirket_ortaklari where sirket_id = p_id loop
      perform oyun.bildir(x.user_id, format('%s zarar ediyor: kasada %s ₺ kaldı. Fiyat/kaliteyi gözden geçir, otopilotu aç ya da ili değiştir; yoksa iflas edebilir.',
        s.ad, oyun.tl(kasa_son)), t);
    end loop;
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.pazar_tick()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare r record; n int := 0; adim text; hata text; ayr text;
begin
  foreach adim in array array['ana_faaliyet_ac', 'ihale_tick', 'rekabet_tick', 'ajans_tick'] loop
    begin
      execute format('select oyun.%I()', adim);
    exception when others then
      get stacked diagnostics hata = message_text, ayr = pg_exception_context;
      perform oyun.tick_hata_yaz('pazar_tick › ' || adim, hata, ayr);
    end;
  end loop;
  if extract(hour from (oyun.simdi() at time zone 'Europe/Istanbul')) >= 18 then
    for r in select s.id from oyun.sirketler s
      where s.aktif and s.sonraki_kazanc <= oyun.simdi()
        and not exists(select 1 from oyun.npc_urun_katalog np where np.sektor=s.sektor)
        and (exists (select 1 from oyun.pazar_sirket ps where ps.sirket_id=s.id) or s.sektor='ajans')
      order by s.sonraki_kazanc limit 200 loop
      begin
        perform oyun.sirket_hesapla(r.id); n := n + 1;
      exception when others then
        get stacked diagnostics hata = message_text, ayr = pg_exception_context;
        perform oyun.tick_hata_yaz('pazar_tick › sirket_hesapla #' || r.id, hata, ayr);
      end;
    end loop;
  end if;
  begin
    perform oyun.piyasa_endeks_tick();
  exception when others then
    get stacked diagnostics hata = message_text, ayr = pg_exception_context;
    perform oyun.tick_hata_yaz('pazar_tick › piyasa_endeks_tick', hata, ayr);
  end;
  return n;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.sirket_defter(p_sirket bigint)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE s oyun.sirketler; d numeric;
BEGIN
 SELECT * INTO s FROM oyun.sirketler WHERE id=p_sirket;
 IF s.id IS NULL THEN RETURN 0; END IF;
 d := s.kasa
   + coalesce((SELECT sum(adet * maliyet_birim) FROM oyun.eko_urun_stok WHERE sirket_id=s.id),0)
   + coalesce((SELECT sum(adet * alis_ortalama) FROM oyun.npc_stok WHERE sirket_id=s.id),0)
   + coalesce((SELECT sum(fiyat) FROM oyun.eko_arsalar WHERE sahibi_sirket=s.id),0)
   + coalesce((SELECT sum(maliyet) FROM oyun.eko_yapilar WHERE sirket_id=s.id),0)
   + oyun.ortak_cari_alacak(s.id)
   - oyun.yatirim_kredisi_borc(s.id);
 IF s.sektor='banka' THEN
  d:=d
    + coalesce((SELECT sum(kalan) FROM oyun.oyb_kredi WHERE banka_id=s.id AND durum IN ('aktif','takip')),0)
    + coalesce((SELECT sum(borc) FROM oyun.kredi_kartlari WHERE banka_id=s.id AND borc>0),0)
    + coalesce((SELECT sum(tutar) FROM oyun.banka_dibs WHERE banka_id=s.id AND durum='acik'),0)
    - coalesce((SELECT sum(round(m.anapara*(1+m.faiz/100),2)) FROM oyun.banka_mevduat m WHERE m.banka_id=s.id AND NOT m.kapandi),0)
    - oyun.banka_vadesiz_toplam(s.id);
 END IF;
 RETURN greatest(0,d);
END $function$
;
CREATE OR REPLACE FUNCTION oyun.sm_tasfiye_hesap(p_sirket bigint)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with a as (
    select s.kasa,
      floor(0.9 * (oyun.tasfiye_stok_degeri(s.id)
                 + coalesce((select sum(n.adet * n.alis_ortalama) from oyun.npc_stok n where n.sirket_id = s.id and n.adet > 0), 0))) stok,
      coalesce((select sum(floor(0.9 * ar.fiyat)) from oyun.eko_arsalar ar
                 where ar.sahibi_sirket = s.id and ar.durum = 'satildi'
                   and not exists (select 1 from oyun.eko_yapilar y where y.arsa_id = ar.id)), 0) arsa,
      coalesce((select sum(floor(0.9 * least(b.satis_fiyati, y.maliyet / greatest(1, y.daire_sayisi + y.dukkan_sayisi))))
                  from oyun.eko_bolumler b join oyun.eko_yapilar y on y.id = b.yapi_id
                 where y.sirket_id = s.id and b.sahibi is null and b.satildi is null), 0)
      + coalesce((select sum(floor(0.9 * pr.maliyet * pr.kalan / greatest(1, pr.toplam))) from oyun.eko_projeler pr
                   where pr.sirket_id = s.id and pr.kalan > 0), 0) tasinmaz,
      coalesce(oyun.sube_tasfiye_degeri(s.id), 0) sube,
      coalesce(oyun.yatirim_kredisi_borc(s.id), 0) kredi
    from oyun.sirketler s where s.id = p_sirket)
  select jsonb_build_object('kasa', a.kasa, 'stok', a.stok, 'arsa', a.arsa, 'tasinmaz', a.tasinmaz, 'sube', a.sube, 'kredi', a.kredi,
           'ham', a.kasa + a.stok + a.arsa + a.tasinmaz + a.sube - a.kredi,
           'havuz', greatest(0, a.kasa + a.stok + a.arsa + a.tasinmaz + a.sube - a.kredi))
  from a
$function$
;
CREATE OR REPLACE FUNCTION oyun.sokak_sektor_kanal(s text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
 select case
  when s in ('banka','medya','sigorta','yayinevi','gazete') then null
  when s in ('market','ticaret','elektronik_magaza','tekstil_magaza','oto_galeri','oto_servis','akaryakit','kuyumcu','restoran','kafe') then 'ticaret'
  when s in ('turizm','otel') then 'turizm'
  when s in ('sanayi','tarim','enerji','geri_donusum','insaat','fabrika','madencilik') then 'uretim'
  when s in ('lojistik','ulasim','e_ticaret') then 'lojistik'
  else 'hizmet' end
$function$
;
CREATE OR REPLACE FUNCTION public.ilan_detay(p_ilan bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi(); i oyun.ilanlar;
  v_bilgi jsonb := '[]'::jsonb; v_mali jsonb; v_satici jsonb; v_teklifler jsonb; v_teklifim jsonb; v_benzer jsonb;
  v_benim boolean; v_alt numeric; v_ust numeric; v_rayic numeric; tp oyun.yatirim_pazar_tapu; bo oyun.eko_bolumler; y oyun.eko_yapilar; s oyun.sirketler;
  v_il text; v_mali_izin boolean; v_ekledi int; v_damga numeric;
begin
  select * into i from oyun.ilanlar where id = p_ilan;
  if i.id is null then raise exception 'İlan bulunamadı.'; end if;
  v_benim := i.satici = p.id;
  if i.durum = 'yayinda' and (i.bitis <= v_t or not oyun.ilan_gecerli(i.id)) then
    perform oyun.ilan_kapat(i.id, case when i.bitis <= v_t then 'suresi_doldu' else 'gecersiz' end);
    select * into i from oyun.ilanlar where id = p_ilan;
  end if;
  if not v_benim then
    insert into oyun.ilan_bakan(ilan_id, user_id, zaman) values (i.id, p.id, v_t) on conflict do nothing;
    get diagnostics v_ekledi = row_count;
    if v_ekledi > 0 then update oyun.ilanlar set goruntulenme = goruntulenme + 1 where id = i.id; i.goruntulenme := i.goruntulenme + 1; end if;
  end if;
  select x.ad into v_il from oyun.iller x where x.id = i.il_id;

  if i.varlik = 'tapu' then
    select * into tp from oyun.yatirim_pazar_tapu where id = i.varlik_id;
    v_bilgi := jsonb_build_array(
      jsonb_build_array('Emlak tipi', oyun.ilan_tip_ad(tp.tip)),
      jsonb_build_array('İl', v_il),
      jsonb_build_array('Alan', tp.alan_m2 || ' m²'),
      jsonb_build_array('Haftalık kira geliri', case when tp.haftalik_kira > 0 then oyun.tl(tp.haftalik_kira) || ' ₺' else 'Yok' end),
      jsonb_build_array('Tapu durumu', 'Tapulu, belediyeden alınmış'),
      jsonb_build_array('İl rayici', oyun.tl(oyun.yatirim_pazar_fiyat(tp.il_id, tp.tip)) || ' ₺'));
  elsif i.varlik = 'bolum' then
    select * into bo from oyun.eko_bolumler where id = i.varlik_id;
    select * into y from oyun.eko_yapilar where id = bo.yapi_id;
    v_bilgi := jsonb_build_array(
      jsonb_build_array('Emlak tipi', oyun.ilan_tip_ad(bo.tur)),
      jsonb_build_array('İl', v_il),
      jsonb_build_array('Proje', y.ad),
      jsonb_build_array('Bağımsız bölüm', bo.sira || ' numara'),
      jsonb_build_array('Alan', bo.alan_m2 || ' m²'),
      jsonb_build_array('Yapım', 'Tamamlandı ' || oyun.ilan_tarih(y.bitis)),
      jsonb_build_array('Müteahhit', coalesce((select s2.ad from oyun.sirketler s2 where s2.id = y.sirket_id), '—')),
      jsonb_build_array('Kira bedeli', case when bo.kira_bedeli is not null then oyun.tl(bo.kira_bedeli) || ' ₺ / hafta' else 'Belirlenmemiş' end),
      jsonb_build_array('İl rayici', oyun.tl(oyun.yatirim_pazar_fiyat(y.il_id, bo.tur)) || ' ₺'));
  elsif i.varlik = 'tv' then
    select jsonb_build_array(
        jsonb_build_array('Kanal', k.ad),
        jsonb_build_array('Kuruluş', oyun.ilan_tarih(k.kurulus)),
        jsonb_build_array('Seviye', oyun.tv_seviye(k.id)->>'ad'),
        jsonb_build_array('Takipçi', (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id) || ' kişi'),
        jsonb_build_array('Son 7 gün izlenme', oyun.tl((select coalesce(sum(tp1.izleyici), 0) from oyun.tv_program tp1 where tp1.kanal_id = k.id and tp1.durum = 'bitti'
           and coalesce(tp1.gercek_bit, tp1.bit) > v_t - interval '7 days'))),
        jsonb_build_array('Yayımlanan program', (select count(*) from oyun.tv_program tp2 where tp2.kanal_id = k.id and tp2.durum = 'bitti')::text),
        jsonb_build_array('Son 30 gün reklam geliri', oyun.tl((select coalesce(sum(h.tutar), 0) from oyun.tv_hareket h where h.kanal_id = k.id and h.tur = 'reklam'
           and h.zaman > v_t - interval '30 days')) || ' ₺'),
        jsonb_build_array('Sunucular', (select count(*) || ' kişi' || case when count(*) > 0 then ', günlük ' || oyun.tl(sum(ts.gunluk_ucret)) || ' ₺' else '' end
           from oyun.tv_sunucu ts where ts.kanal_id = k.id and ts.durum = 'aktif')),
        jsonb_build_array('Kasa', case when i.mali_goster or v_benim or p.yonetici then oyun.tl(k.kasa) || ' ₺' else 'Satıcı paylaşmadı' end))
      into v_bilgi from oyun.tv_kanal k where k.id = i.varlik_id;
  elsif i.varlik = 'dergi' then
    select jsonb_build_array(
        jsonb_build_array('Dergi', d.ad),
        jsonb_build_array('Kuruluş', oyun.ilan_tarih(d.kurulus)),
        jsonb_build_array('Yayımlanan sayı', (select count(*) from oyun.karikatur_sayi ks where ks.dergi_id = d.id)::text),
        jsonb_build_array('Satılan nüsha', oyun.tl((select coalesce(sum(ks.satis), 0) from oyun.karikatur_sayi ks where ks.dergi_id = d.id))),
        jsonb_build_array('Toplam satış', oyun.tl(d.kasa) || ' ₺'),
        jsonb_build_array('Son sayı', coalesce((select oyun.ilan_tarih(max(ks.yayin)) from oyun.karikatur_sayi ks where ks.dergi_id = d.id), 'Henüz yok')))
      into v_bilgi from oyun.karikatur_dergi d where d.id = i.varlik_id;
  elsif i.varlik = 'gazete' then
    select jsonb_build_array(
        jsonb_build_array('Gazete', g.ad),
        jsonb_build_array('Kuruluş', oyun.ilan_tarih(g.kurulus)),
        jsonb_build_array('Abone', (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > v_t) || ' kişi'),
        jsonb_build_array('Aylık abonelik', case when g.abonelik_ucret > 0 then oyun.tl(g.abonelik_ucret) || ' ₺' else 'Ücretsiz' end),
        jsonb_build_array('Geçen hafta', coalesce((select case when tj.tiraj > 0 then oyun.tl(tj.tiraj) || ' tiraj' || coalesce(', ' || tj.sira || '. sıra', '') end
           from oyun.gazete_tiraj tj where tj.gazete_id = g.id order by tj.hafta desc limit 1), 'Tiraj yok')),
        jsonb_build_array('Haftalık birincilik', (select count(*) from oyun.gazete_tiraj tj where tj.gazete_id = g.id and tj.sira = 1 and tj.tiraj > 0) || ' kez'),
        jsonb_build_array('Yayımlanan yazı', (select count(*) from oyun.gazete_yayinlari gy where gy.gazete_id = g.id)::text),
        jsonb_build_array('Köşe yazarı', (select count(*) from oyun.gazete_yazarlar yz where yz.gazete_id = g.id and yz.aktif) || ' kişi'),
        jsonb_build_array('Kasa', case when i.mali_goster or v_benim or p.yonetici then oyun.tl(g.kasa) || ' ₺' else 'Satıcı paylaşmadı' end))
      into v_bilgi from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
  else
    select * into s from oyun.sirketler where id = i.varlik_id;
    v_bilgi := jsonb_build_array(
      jsonb_build_array('Şirket', s.ad),
      jsonb_build_array('Sektör', oyun.ilan_sektor_ad(s.sektor)),
      jsonb_build_array('Hukuki tür', case s.tur_hukuki when 'as' then 'Anonim şirket (A.Ş.)' when 'ltd' then 'Limited şirket' else coalesce(s.tur_hukuki, '—') end),
      jsonb_build_array('Kuruluş', oyun.ilan_tarih(s.kurulus)),
      jsonb_build_array('Merkez', coalesce(v_il, '—')),
      jsonb_build_array('Şube', ((select count(*) from oyun.sirket_il_subeleri sb where sb.sirket_id = s.id)
                               + (select count(*) from oyun.eko_subeler sb where sb.sirket_id = s.id and sb.aktif)) || ' şube'),
      jsonb_build_array('Ortak sayısı', (select count(*) from oyun.sirket_ortaklari o where o.sirket_id = s.id) || ' ortak'),
      jsonb_build_array('Satılan', case when i.varlik = 'sirket' then 'Şirketin tamamı (%100)' else oyun.ilan_pay_yaz(i.pay) || ' hisse' end),
      jsonb_build_array('Borsada', case when s.halka_acik then 'İşlem görüyor' else 'Hayır' end));
    v_mali_izin := i.mali_goster or v_benim or p.yonetici;
    if v_mali_izin then
      v_mali := jsonb_build_object('kasa', s.kasa, 'sermaye', s.sermaye, 'defter', round(oyun.sirket_defter(s.id)),
                                   'acik', i.mali_goster);
    end if;
  end if;
  v_bilgi := v_bilgi || jsonb_build_array(
    jsonb_build_array('İlan no', oyun.ilan_no(i.id)::text),
    jsonb_build_array('İlan tarihi', oyun.ilan_tarih(i.olusturma)),
    jsonb_build_array('Pazarlık', case when i.pazarlik then 'Teklif kabul ediliyor' else 'Yok, sabit fiyat' end));

  v_satici := (select jsonb_build_object('kad', pr.kad, 'uye', oyun.ilan_tarih(pr.olusturma),
                 'il', (select x.ad from oyun.iller x where x.id = pr.il_id), 'son_gorulme', pr.son_gorulme,
                 'satis', (select count(*) from oyun.ilanlar z where z.satici = pr.id and z.durum = 'satildi'),
                 'aktif', (select count(*) from oyun.ilanlar z where z.satici = pr.id and z.durum = 'yayinda' and z.bitis > v_t))
                 from oyun.profiller pr where pr.id = i.satici);

  if v_benim then
    select coalesce(jsonb_agg(jsonb_build_object('id', tk.id, 'alici', (select kad from oyun.profiller where id = tk.alici),
             'tutar', tk.tutar, 'karsi', tk.karsi, 'durum', tk.durum, 'bitis', tk.bitis, 'not', tk.not_metni, 'zaman', tk.olusturma)
             order by (tk.durum in ('bekliyor','karsi')) desc, tk.tutar desc, tk.id desc), '[]'::jsonb)
      into v_teklifler from oyun.ilan_teklifler tk where tk.ilan_id = i.id;
    select b.alt, b.ust, b.rayic into v_alt, v_ust, v_rayic from oyun.ilan_bant(i.varlik, i.varlik_id, i.pay) b;
  else
    select jsonb_build_object('id', tk.id, 'tutar', tk.tutar, 'karsi', tk.karsi, 'durum', tk.durum, 'bitis', tk.bitis,
                              'emanet', tk.emanet, 'not', tk.not_metni)
      into v_teklifim from oyun.ilan_teklifler tk where tk.ilan_id = i.id and tk.alici = p.id
     order by (tk.durum in ('bekliyor','karsi')) desc, tk.id desc limit 1;
  end if;

  select coalesce(jsonb_agg(oyun.ilan_ozet(z.id, p.id)), '[]'::jsonb) into v_benzer from (
    select z.id from oyun.ilanlar z where z.durum = 'yayinda' and z.bitis > v_t and z.kategori = i.kategori and z.id <> i.id
     order by (z.il_id is not distinct from i.il_id) desc, abs(z.fiyat - i.fiyat), z.id desc limit 4) z;

  v_damga := case when i.varlik in ('sirket','hisse') then greatest(0, coalesce(oyun.eko_vergi_oran('damga'), 1)) end;
  return oyun.ilan_ozet(i.id, p.id) || jsonb_build_object(
    'aciklama', i.aciklama, 'bilgi', v_bilgi, 'mali', v_mali, 'mali_goster', i.mali_goster, 'satici_bilgi', v_satici,
    'ilk_fiyat', i.ilk_fiyat, 'onceki_fiyat', i.onceki_fiyat,
    'favori', exists (select 1 from oyun.ilan_favori fv where fv.user_id = p.id and fv.ilan_id = i.id),
    'favori_sayisi', (select count(*) from oyun.ilan_favori fv where fv.ilan_id = i.id),
    'teklifler', v_teklifler, 'teklifim', v_teklifim, 'benzer', v_benzer,
    'alici_harc', oyun.ilan_harc(i.varlik, i.fiyat), 'satici_harc_oran', case when i.varlik in ('tapu','bolum','gazete','tv','dergi') then 2 else v_damga end,
    'bant', case when v_benim then jsonb_build_object('alt', v_alt, 'ust', v_ust, 'rayic', v_rayic) end,
    'paketler', case when v_benim then jsonb_build_object('vitrin', i.vitrin_bitis, 'ust_sira', i.ust_bitis, 'acil', i.acil_bitis, 'renkli', i.renkli_bitis) end,
    'cuzdan', (select c.para from oyun.cuzdan c where c.user_id = p.id),
    'yonetici', p.yonetici);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_duzenle(p_ilan bigint, p_veri jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); i oyun.ilanlar; v_bant record; v_fiyat numeric; v_baslik text; v_aciklama text;
begin
  select * into i from oyun.ilanlar where id = p_ilan for update;
  if i.id is null or i.satici <> p.id then raise exception 'Bu ilan sana ait değil.'; end if;
  if i.durum <> 'yayinda' then raise exception 'Yalnız yayındaki ilanlar düzenlenebilir.'; end if;
  if p_veri ? 'baslik' then
    v_baslik := btrim(regexp_replace(coalesce(p_veri->>'baslik', ''), '\s+', ' ', 'g'));
    if char_length(v_baslik) < 5 or char_length(v_baslik) > 70 then raise exception 'İlan başlığı 5 ile 70 karakter arasında olmalı.'; end if;
    if oyun.kufurlu(v_baslik) then raise exception 'İlan metninde uygunsuz bir ifade var.'; end if;
    update oyun.ilanlar set baslik = v_baslik where id = i.id;
  end if;
  if p_veri ? 'aciklama' then
    v_aciklama := nullif(btrim(regexp_replace(coalesce(p_veri->>'aciklama', ''), '[\r\n]{3,}', E'\n\n', 'g')), '');
    if v_aciklama is not null and (char_length(v_aciklama) > 3000 or oyun.kufurlu(v_aciklama)) then
      raise exception 'Açıklama en fazla 3.000 karakter olmalı ve uygunsuz ifade içermemeli.'; end if;
    update oyun.ilanlar set aciklama = v_aciklama where id = i.id;
  end if;
  if p_veri ? 'pazarlik' then update oyun.ilanlar set pazarlik = (p_veri->>'pazarlik')::boolean where id = i.id; end if;
  if p_veri ? 'mali_goster' and i.varlik in ('sirket','hisse','gazete','tv') then
    update oyun.ilanlar set mali_goster = (p_veri->>'mali_goster')::boolean where id = i.id; end if;
  if p_veri ? 'fiyat' then
    v_fiyat := (p_veri->>'fiyat')::numeric;
    if v_fiyat is null or v_fiyat <> round(v_fiyat) or v_fiyat < 1000 or v_fiyat > 1000000000 then raise exception 'Geçerli bir fiyat yaz.'; end if;
    if v_fiyat <> i.fiyat then
      select * into v_bant from oyun.ilan_bant(i.varlik, i.varlik_id, i.pay);
      if v_fiyat < v_bant.alt or v_fiyat > v_bant.ust then
        raise exception 'Bu ilan için fiyat % ₺ ile % ₺ arasında olmalı.', oyun.tl(v_bant.alt), oyun.tl(v_bant.ust); end if;
      update oyun.ilanlar set onceki_fiyat = i.fiyat, fiyat = v_fiyat where id = i.id;
      if i.varlik = 'sirket' then
        perform set_config('oyun.ilan_senkron', '1', true);
        update oyun.sirketler set satilik = v_fiyat where id = i.varlik_id;
        perform set_config('oyun.ilan_senkron', '', true);
      end if;
    end if;
  end if;
  return jsonb_build_object('tamam', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_favori(p_ilan bigint, p_ekle boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim();
begin
  if not exists (select 1 from oyun.ilanlar where id = p_ilan) then raise exception 'İlan bulunamadı.'; end if;
  if p_ekle then
    if (select count(*) from oyun.ilan_favori where user_id = p.id) >= 100 then raise exception 'En fazla 100 ilanı favorilerine ekleyebilirsin.'; end if;
    insert into oyun.ilan_favori(user_id, ilan_id, zaman) values (p.id, p_ilan, oyun.simdi()) on conflict do nothing;
  else
    delete from oyun.ilan_favori where user_id = p.id and ilan_id = p_ilan;
  end if;
  return jsonb_build_object('tamam', true, 'favori', p_ekle);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_hemen_al(p_ilan bigint, p_fiyat numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); i oyun.ilanlar;
begin
  select * into i from oyun.ilanlar where id = p_ilan for update;
  if i.id is null or i.durum <> 'yayinda' then raise exception 'Bu ilan artık yayında değil.'; end if;
  if i.fiyat <> p_fiyat then raise exception 'İlan fiyatı değişti; güncel fiyat % ₺. Sayfayı yenileyip tekrar dene.', oyun.tl(i.fiyat); end if;
  if i.varlik in ('tv','dergi') and i.satici <> p.id then perform oyun.ilan_medya_alici(i.varlik, p.id); end if;
  if i.varlik = 'gazete' and i.satici <> p.id then perform oyun.ilan_gazete_alici(p.id); end if;
  return oyun.ilan_devret(i.id, p.id, i.fiyat, 0, null);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_hesabim()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi();
begin
  return jsonb_build_object(
    'ilanlar', coalesce((select jsonb_agg(oyun.ilan_ozet(i.id, p.id) || jsonb_build_object(
        'teklif', (select count(*) from oyun.ilan_teklifler tk where tk.ilan_id = i.id and tk.durum in ('bekliyor','karsi')),
        'en_yuksek', (select max(tk.tutar) from oyun.ilan_teklifler tk where tk.ilan_id = i.id and tk.durum in ('bekliyor','karsi')),
        'favori_sayisi', (select count(*) from oyun.ilan_favori fv where fv.ilan_id = i.id),
        'kapanis', i.kapanis,
        'paketler', jsonb_build_object('vitrin', i.vitrin_bitis, 'ust_sira', i.ust_bitis, 'acil', i.acil_bitis, 'renkli', i.renkli_bitis))
        order by (i.durum = 'yayinda') desc, i.olusturma desc)
      from (select * from oyun.ilanlar z where z.satici = p.id order by (z.durum = 'yayinda') desc, z.olusturma desc limit 50) i), '[]'::jsonb),
    'gelen', coalesce((select jsonb_agg(jsonb_build_object(
        'id', tk.id, 'ilan', i.id, 'no', oyun.ilan_no(i.id), 'baslik', i.baslik, 'fiyat', i.fiyat, 'gorsel', i.varlik, 'kategori', i.kategori,
        'kisi', (select kad from oyun.profiller where id = tk.alici), 'tutar', tk.tutar, 'karsi', tk.karsi, 'durum', tk.durum,
        'bitis', tk.bitis, 'not', tk.not_metni, 'zaman', tk.olusturma)
        order by (tk.durum in ('bekliyor','karsi')) desc, tk.olusturma desc)
      from (select z.* from oyun.ilan_teklifler z join oyun.ilanlar zi on zi.id = z.ilan_id where zi.satici = p.id
             order by (z.durum in ('bekliyor','karsi')) desc, z.olusturma desc limit 50) tk
      join oyun.ilanlar i on i.id = tk.ilan_id), '[]'::jsonb),
    'giden', coalesce((select jsonb_agg(jsonb_build_object(
        'id', tk.id, 'ilan', i.id, 'no', oyun.ilan_no(i.id), 'baslik', i.baslik, 'fiyat', i.fiyat, 'gorsel', i.varlik, 'kategori', i.kategori,
        'kisi', (select kad from oyun.profiller where id = i.satici), 'tutar', tk.tutar, 'karsi', tk.karsi, 'durum', tk.durum,
        'emanet', tk.emanet, 'bitis', tk.bitis, 'not', tk.not_metni, 'zaman', tk.olusturma, 'ilan_durum', i.durum,
        'harc', oyun.ilan_harc(i.varlik, coalesce(tk.karsi, tk.tutar)))
        order by (tk.durum in ('bekliyor','karsi')) desc, tk.olusturma desc)
      from (select * from oyun.ilan_teklifler z where z.alici = p.id
             order by (z.durum in ('bekliyor','karsi')) desc, z.olusturma desc limit 50) tk
      join oyun.ilanlar i on i.id = tk.ilan_id), '[]'::jsonb),
    'favoriler', coalesce((select jsonb_agg(oyun.ilan_ozet(fv.ilan_id, p.id) order by fv.zaman desc)
      from (select * from oyun.ilan_favori z where z.user_id = p.id order by z.zaman desc limit 100) fv), '[]'::jsonb),
    'cuzdan', (select c.para from oyun.cuzdan c where c.user_id = p.id),
    'tarife', (select jsonb_agg(jsonb_build_object('kod', a.kod, 'ad', a.ad, 'tutar', a.tutar, 'gun', a.gun, 'aciklama', a.aciklama) order by a.sira)
                 from oyun.ilan_ayar a));
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_kaldir(p_ilan bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); i oyun.ilanlar;
begin
  select * into i from oyun.ilanlar where id = p_ilan;
  if i.id is null then raise exception 'İlan bulunamadı.'; end if;
  if i.satici <> p.id and not p.yonetici then raise exception 'Bu ilan sana ait değil.'; end if;
  if i.durum <> 'yayinda' then raise exception 'İlan zaten yayında değil.'; end if;
  perform oyun.ilan_kapat(i.id, 'kaldirildi', false);
  if i.satici <> p.id then
    perform oyun.bildir(i.satici, format('“%s” ilanın oyun yönetimi tarafından yayından kaldırıldı.', i.baslik), oyun.simdi());
  end if;
  return jsonb_build_object('tamam', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_karsi_yanit(p_teklif bigint, p_kabul boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi(); tk oyun.ilan_teklifler; i oyun.ilanlar;
begin
  select * into tk from oyun.ilan_teklifler where id = p_teklif for update;
  if tk.id is null or tk.alici <> p.id then raise exception 'Teklif bulunamadı.'; end if;
  if tk.durum <> 'karsi' then raise exception 'Bu teklifte yanıt bekleyen bir karşı teklif yok.'; end if;
  select * into i from oyun.ilanlar where id = tk.ilan_id for update;
  if p_kabul then
    if tk.bitis <= v_t then raise exception 'Karşı teklifin süresi dolmuş.'; end if;
    return oyun.ilan_devret(i.id, p.id, tk.karsi, tk.emanet, tk.id);
  end if;
  perform oyun.ilan_teklif_kapat(tk.id, 'geri_cekildi', null);
  perform oyun.bildir(i.satici, format('%s, “%s” ilanı için verdiğin %s ₺ karşı teklifi kabul etmedi.', p.kad, i.baslik, oyun.tl(tk.karsi)), v_t);
  return jsonb_build_object('tamam', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_meydani(p_filtre jsonb DEFAULT '{}'::jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$/*npc_konut*/
declare
  p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi();
  v_k text := coalesce(nullif(p_filtre->>'kategori', ''), 'tumu');
  v_il smallint := nullif(p_filtre->>'il', '')::smallint;
  v_min numeric := nullif(p_filtre->>'min', '')::numeric;
  v_max numeric := nullif(p_filtre->>'max', '')::numeric;
  v_sek text := nullif(p_filtre->>'sektor', '');
  v_ara text := left(nullif(btrim(coalesce(p_filtre->>'ara', '')), ''), 60);
  v_sir text := coalesce(nullif(p_filtre->>'sirala', ''), 'akilli');
  v_acil boolean := coalesce((p_filtre->>'acil')::boolean, false);
  v_sat uuid; v_sayfa int := greatest(1, least(50, coalesce(nullif(p_filtre->>'sayfa', '')::int, 1)));
  v_boy int := 20; v_kats text[]; v_toplam int; v_liste jsonb; v_vitrin jsonb; v_kat jsonb; v_mut jsonb;
  v_desen text; v_sektorler jsonb;
begin
  if nullif(p_filtre->>'satici', '') is not null then
    select pr.id into v_sat from oyun.profiller pr where lower(pr.kad) = lower(p_filtre->>'satici');
    if v_sat is null then v_sat := '00000000-0000-0000-0000-000000000000'; end if;
  end if;
  v_kats := case v_k when 'tumu' then array['konut','isyeri','arsa','sirket','hisse','gazete','tv','dergi']
                     when 'emlak' then array['konut','isyeri','arsa']
                     when 'sirketler' then array['sirket','hisse']
                     when 'muteahhit' then array[]::text[]
                     else array[v_k] end;
  if v_ara is not null then
    v_desen := '%' || replace(replace(replace(oyun.arama_katla(v_ara), '\', '\\'), '%', '\%'), '_', '\_') || '%';
  end if;

  with f as (
    select i.id, i.fiyat, i.olusturma, i.siralama, i.ust_bitis from oyun.ilanlar i
     where i.durum = 'yayinda' and i.bitis > v_t and i.kategori = any(v_kats)
       and (v_il is null or i.il_id = v_il)
       and (v_min is null or i.fiyat >= v_min) and (v_max is null or i.fiyat <= v_max)
       and (v_sek is null or i.sektor = v_sek)
       and (not v_acil or i.acil_bitis > v_t)
       and (v_sat is null or i.satici = v_sat)
       and (v_desen is null or oyun.arama_katla(i.baslik) like v_desen or oyun.arama_katla(coalesce(i.aciklama, '')) like v_desen
            or exists (select 1 from oyun.iller x where x.id = i.il_id and oyun.arama_katla(x.ad) like v_desen)
            or exists (select 1 from oyun.sirketler s where i.varlik in ('sirket','hisse') and s.id = i.varlik_id and oyun.arama_katla(s.ad) like v_desen)
            or exists (select 1 from oyun.tv_kanal tk where i.varlik = 'tv' and tk.id = i.varlik_id and oyun.arama_katla(tk.ad) like v_desen)
            or exists (select 1 from oyun.karikatur_dergi kd where i.varlik = 'dergi' and kd.id = i.varlik_id and oyun.arama_katla(kd.ad) like v_desen)
            or exists (select 1 from oyun.oyuncu_gazeteleri gz where i.varlik = 'gazete' and gz.id = i.varlik_id and oyun.arama_katla(gz.ad) like v_desen))
  ), sirali as (
    select f.id, count(*) over () as n,
           row_number() over (order by
             case when v_sir = 'akilli' and f.ust_bitis > v_t then 0 else 1 end,
             case when v_sir = 'ucuz' then f.fiyat end asc nulls last,
             case when v_sir = 'pahali' then f.fiyat end desc nulls last,
             case when v_sir = 'yeni' then f.olusturma end desc nulls last,
             f.siralama desc, f.id desc) as rn
      from f
  )
  select coalesce(max(n), 0)::int,
         coalesce(jsonb_agg(oyun.ilan_ozet(id, p.id) order by rn) filter (where rn > (v_sayfa - 1) * v_boy and rn <= v_sayfa * v_boy), '[]'::jsonb)
    into v_toplam, v_liste from sirali;

  select coalesce(jsonb_agg(oyun.ilan_ozet(x.id, p.id)), '[]'::jsonb) into v_vitrin
    from (select i.id from oyun.ilanlar i
           where i.durum = 'yayinda' and i.bitis > v_t and i.vitrin_bitis > v_t and i.kategori = any(v_kats)
           order by random() limit 8) x;

  select jsonb_build_object(
      'konut',  count(*) filter (where i.kategori = 'konut'),
      'isyeri', count(*) filter (where i.kategori = 'isyeri'),
      'arsa',   count(*) filter (where i.kategori = 'arsa'),
      'sirket', count(*) filter (where i.kategori = 'sirket'),
      'hisse',  count(*) filter (where i.kategori = 'hisse'),
      'gazete', count(*) filter (where i.kategori = 'gazete'),
      'tv',     count(*) filter (where i.kategori = 'tv'),
      'dergi',  count(*) filter (where i.kategori = 'dergi'),
      'acil',   count(*) filter (where i.acil_bitis > v_t),
      'toplam', count(*),
      'muteahhit', (select count(*) from oyun.eko_bolumler bo join oyun.eko_yapilar y on y.id = bo.yapi_id
                     join oyun.sirketler s on s.id = y.sirket_id
                    where (bo.sahibi is null and bo.satildi is null) and bo.satis_fiyati is not null and y.bitis <= v_t and s.aktif))
    into v_kat from oyun.ilanlar i where i.durum = 'yayinda' and i.bitis > v_t;

  if v_k in ('tumu','emlak','konut','isyeri','muteahhit') and v_sat is null and not v_acil and v_sek is null then
    select coalesce(jsonb_agg(g order by g->>'il', (g->>'fiyat')::numeric), '[]'::jsonb) into v_mut from (
      select jsonb_build_object(
               'bolum', min(bo.id) filter (where bo.satis_fiyati = mn.fiyat), 'yapi', y.id, 'proje', y.ad, 'tur', bo.tur,
               'kategori', case bo.tur when 'daire' then 'konut' else 'isyeri' end,
               'il', x.ad, 'il_id', y.il_id, 'fiyat', mn.fiyat, 'adet', count(*), 'alan_m2', min(bo.alan_m2),
               'firma', s.ad, 'harc', oyun.ilan_harc('bolum', mn.fiyat)) g
        from oyun.eko_bolumler bo
        join oyun.eko_yapilar y on y.id = bo.yapi_id
        join oyun.sirketler s on s.id = y.sirket_id and s.aktif
        join oyun.iller x on x.id = y.il_id
        cross join lateral (select min(b2.satis_fiyati) fiyat from oyun.eko_bolumler b2
                             where b2.yapi_id = y.id and b2.tur = bo.tur and (b2.sahibi is null and b2.satildi is null) and b2.satis_fiyati is not null) mn
       where (bo.sahibi is null and bo.satildi is null) and bo.satis_fiyati is not null and y.bitis <= v_t
         and (v_k not in ('konut','isyeri') or bo.tur = case v_k when 'konut' then 'daire' else 'dukkan' end)
         and (v_il is null or y.il_id = v_il)
         and (v_min is null or mn.fiyat >= v_min) and (v_max is null or mn.fiyat <= v_max)
         and (v_desen is null or oyun.arama_katla(y.ad) like v_desen or oyun.arama_katla(x.ad) like v_desen or oyun.arama_katla(s.ad) like v_desen)
       group by y.id, y.ad, bo.tur, x.ad, y.il_id, s.ad, mn.fiyat
       order by mn.fiyat, y.id limit case v_k when 'tumu' then 24 else 200 end) q;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('kod', z.sektor, 'ad', oyun.ilan_sektor_ad(z.sektor)) order by oyun.ilan_sektor_ad(z.sektor)), '[]'::jsonb)
    into v_sektorler from (select distinct s.sektor from oyun.sirketler s where s.aktif and s.sektor <> 'banka') z;

  return jsonb_build_object(
    'liste', v_liste, 'toplam', v_toplam, 'sayfa', v_sayfa, 'boy', v_boy,
    'vitrin', v_vitrin, 'kategoriler', v_kat, 'muteahhit', coalesce(v_mut, '[]'::jsonb), 'sektorler', v_sektorler,
    'benim', jsonb_build_object(
      'aktif_ilan', (select count(*) from oyun.ilanlar i where i.satici = p.id and i.durum = 'yayinda'),
      'gelen', (select count(*) from oyun.ilan_teklifler tk join oyun.ilanlar i on i.id = tk.ilan_id
                 where i.satici = p.id and tk.durum = 'bekliyor'),
      'giden', (select count(*) from oyun.ilan_teklifler tk where tk.alici = p.id and tk.durum in ('bekliyor','karsi')),
      'karsi', (select count(*) from oyun.ilan_teklifler tk where tk.alici = p.id and tk.durum = 'karsi'),
      'favori', coalesce((select jsonb_agg(fv.ilan_id) from oyun.ilan_favori fv where fv.user_id = p.id), '[]'::jsonb),
      'cuzdan', (select c.para from oyun.cuzdan c where c.user_id = p.id)),
    'tarife', (select jsonb_agg(jsonb_build_object('kod', a.kod, 'ad', a.ad, 'tutar', a.tutar, 'gun', a.gun, 'aciklama', a.aciklama) order by a.sira)
                 from oyun.ilan_ayar a));
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_one_cikar(p_ilan bigint, p_paket text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi(); i oyun.ilanlar; a oyun.ilan_ayar; v_bitis timestamptz;
begin
  select * into i from oyun.ilanlar where id = p_ilan for update;
  if i.id is null or i.satici <> p.id then raise exception 'Bu ilan sana ait değil.'; end if;
  if i.durum <> 'yayinda' or i.bitis <= v_t then raise exception 'Yalnız yayındaki ilanlar öne çıkarılabilir.'; end if;
  select * into a from oyun.ilan_ayar where kod = p_paket and kod in ('vitrin','ust_sira','acil','renkli','yukari');
  if a.kod is null then raise exception 'Geçersiz öne çıkarma paketi.'; end if;
  if a.tutar > 0 then
    perform oyun.para_islem(p.id, -a.tutar, 'reklam', format('İlan Meydanı: “%s” için %s', i.baslik, a.ad), v_t);
    update oyun.ulke set hazine = hazine + a.tutar / oyun.pazar_tl_milyar() where id = 1;
  end if;
  insert into oyun.ilan_odeme(ilan_id, user_id, kod, tutar, zaman) values (i.id, p.id, a.kod, a.tutar, v_t);
  if a.kod = 'yukari' then
    update oyun.ilanlar set siralama = v_t where id = i.id; v_bitis := v_t;
  elsif a.kod = 'vitrin' then
    update oyun.ilanlar set vitrin_bitis = greatest(coalesce(vitrin_bitis, v_t), v_t) + make_interval(days => a.gun) where id = i.id returning vitrin_bitis into v_bitis;
  elsif a.kod = 'ust_sira' then
    update oyun.ilanlar set ust_bitis = greatest(coalesce(ust_bitis, v_t), v_t) + make_interval(days => a.gun) where id = i.id returning ust_bitis into v_bitis;
  elsif a.kod = 'acil' then
    update oyun.ilanlar set acil_bitis = greatest(coalesce(acil_bitis, v_t), v_t) + make_interval(days => a.gun) where id = i.id returning acil_bitis into v_bitis;
  else
    update oyun.ilanlar set renkli_bitis = greatest(coalesce(renkli_bitis, v_t), v_t) + make_interval(days => a.gun) where id = i.id returning renkli_bitis into v_bitis;
  end if;
  return jsonb_build_object('tamam', true, 'paket', a.kod, 'bitis', v_bitis, 'ucret', a.tutar);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_teklif_geri_cek(p_teklif bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); tk oyun.ilan_teklifler; i oyun.ilanlar;
begin
  select * into tk from oyun.ilan_teklifler where id = p_teklif for update;
  if tk.id is null or tk.alici <> p.id then raise exception 'Teklif bulunamadı.'; end if;
  if tk.durum not in ('bekliyor','karsi') then raise exception 'Bu teklif artık açık değil.'; end if;
  select * into i from oyun.ilanlar where id = tk.ilan_id;
  perform oyun.ilan_teklif_kapat(tk.id, 'geri_cekildi', null);
  perform oyun.bildir(i.satici, format('%s, “%s” ilanına verdiği teklifi geri çekti.', p.kad, i.baslik), oyun.simdi());
  return jsonb_build_object('tamam', true);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_teklif_ver(p_ilan bigint, p_tutar numeric, p_not text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi(); i oyun.ilanlar; tk oyun.ilan_teklifler;
  v_bant record; v_harc numeric; v_emanet numeric; v_not text; v_tur text; v_id bigint;
begin
  select * into i from oyun.ilanlar where id = p_ilan for update;
  if i.id is null or i.durum <> 'yayinda' or i.bitis <= v_t then raise exception 'Bu ilan artık yayında değil.'; end if;
  if i.satici = p.id then raise exception 'Kendi ilanına teklif veremezsin.'; end if;
  if not i.pazarlik then raise exception 'Satıcı bu ilanda teklif kabul etmiyor; ilan fiyatından satın alabilirsin.'; end if;
  if p_tutar is null or p_tutar <> round(p_tutar) or p_tutar < 1000 then raise exception 'Teklif en az 1.000 ₺ ve kuruşsuz olmalı.'; end if;
  if p_tutar >= i.fiyat then raise exception 'Teklifin ilan fiyatına eşit ya da yüksek; doğrudan “Hemen al” ile satın alabilirsin.'; end if;
  if p_tutar < ceil(i.fiyat * 0.5) then raise exception 'Teklif, ilan fiyatının en az yarısı olmalı (% ₺).', oyun.tl(ceil(i.fiyat * 0.5)); end if;
  select * into v_bant from oyun.ilan_bant(i.varlik, i.varlik_id, i.pay);
  if p_tutar < v_bant.alt then raise exception 'Bu teklif, bu varlık için izin verilen fiyat aralığının altında kalıyor.'; end if;
  if i.varlik in ('tv','dergi') then perform oyun.ilan_medya_alici(i.varlik, p.id); end if;
  if i.varlik = 'gazete' then perform oyun.ilan_gazete_alici(p.id); end if;
  if oyun.iliskili(i.satici, p.id) then perform oyun.iliskili_hata(); end if;
  v_not := nullif(btrim(coalesce(p_not, '')), '');
  if v_not is not null and (char_length(v_not) > 1000 or oyun.kufurlu(v_not)) then
    raise exception 'Not en fazla 1000 karakter olmalı ve uygunsuz ifade içermemeli.'; end if;
  select * into tk from oyun.ilan_teklifler where ilan_id = i.id and alici = p.id and durum in ('bekliyor','karsi') for update;
  if tk.id is null and (select count(*) from oyun.ilan_teklifler z where z.alici = p.id and z.durum in ('bekliyor','karsi')) >= 10 then
    raise exception 'Aynı anda en fazla 10 açık teklifin olabilir.'; end if;
  v_harc := oyun.ilan_harc(i.varlik, p_tutar); v_emanet := p_tutar + v_harc;
  v_tur := case when i.varlik in ('tapu','bolum') then 'emlak' else 'sirket' end;
  if tk.id is null then
    perform oyun.para_islem(p.id, -v_emanet, v_tur,
      format('İlan #%s: %s ₺ teklif Güvenli Ödeme’de bloke edildi%s', oyun.ilan_no(i.id), oyun.tl(p_tutar),
             case when v_harc > 0 then ' (tapu harcı dahil)' else '' end), v_t);
    insert into oyun.ilan_teklifler(ilan_id, alici, tutar, emanet, not_metni, durum, olusturma, bitis)
      values (i.id, p.id, p_tutar, v_emanet, v_not, 'bekliyor', v_t, v_t + interval '48 hours') returning id into v_id;
  else
    if v_emanet > tk.emanet then
      perform oyun.para_islem(p.id, -(v_emanet - tk.emanet), v_tur,
        format('İlan #%s: teklif %s ₺ olarak güncellendi, fark bloke edildi', oyun.ilan_no(i.id), oyun.tl(p_tutar)), v_t);
    elsif v_emanet < tk.emanet then
      perform oyun.para_islem(p.id, tk.emanet - v_emanet, 'iade',
        format('İlan #%s: teklif %s ₺ olarak güncellendi, fark iade edildi', oyun.ilan_no(i.id), oyun.tl(p_tutar)), v_t);
    end if;
    update oyun.ilan_teklifler set tutar = p_tutar, karsi = null, emanet = v_emanet, not_metni = v_not, durum = 'bekliyor',
                                   olusturma = v_t, bitis = v_t + interval '48 hours' where id = tk.id;
    v_id := tk.id;
  end if;
  perform oyun.bildir(i.satici, format('“%s” ilanına %s ₺ teklif geldi (%s). 48 saat içinde İlan Meydanı’ndan yanıtla.',
                                       i.baslik, oyun.tl(p_tutar), p.kad), v_t);
  return jsonb_build_object('tamam', true, 'teklif', v_id, 'emanet', v_emanet);
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_teklif_yanit(p_teklif bigint, p_karar text, p_karsi numeric DEFAULT NULL::numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi(); tk oyun.ilan_teklifler; i oyun.ilanlar; v_bant record;
begin
  select * into tk from oyun.ilan_teklifler where id = p_teklif for update;
  if tk.id is null then raise exception 'Teklif bulunamadı.'; end if;
  select * into i from oyun.ilanlar where id = tk.ilan_id for update;
  if i.satici <> p.id then raise exception 'Bu teklif senin ilanına ait değil.'; end if;
  if i.durum <> 'yayinda' then raise exception 'İlan artık yayında değil.'; end if;
  if p_karar = 'kabul' then
    if tk.durum <> 'bekliyor' then raise exception 'Bu teklif artık yanıt beklemiyor.'; end if;
    if tk.bitis <= v_t then raise exception 'Teklifin süresi dolmuş.'; end if;
    return oyun.ilan_devret(i.id, tk.alici, tk.tutar, tk.emanet, tk.id);
  elsif p_karar = 'red' then
    if tk.durum not in ('bekliyor','karsi') then raise exception 'Bu teklif artık açık değil.'; end if;
    perform oyun.ilan_teklif_kapat(tk.id, 'red',
      format('“%s” ilanına verdiğin %s ₺ teklif kabul edilmedi; emanetin iade edildi.', i.baslik, oyun.tl(tk.tutar)));
    return jsonb_build_object('tamam', true);
  elsif p_karar = 'karsi' then
    if tk.durum <> 'bekliyor' then raise exception 'Bu teklife zaten yanıt verdin.'; end if;
    if p_karsi is null or p_karsi <> round(p_karsi) or p_karsi <= tk.tutar or p_karsi > i.fiyat then
      raise exception 'Karşı teklif, alıcının teklifinden yüksek ve ilan fiyatından düşük ya da eşit olmalı.'; end if;
    select * into v_bant from oyun.ilan_bant(i.varlik, i.varlik_id, i.pay);
    if p_karsi > v_bant.ust then raise exception 'Karşı teklif izin verilen fiyat aralığının üstünde.'; end if;
    update oyun.ilan_teklifler set karsi = p_karsi, durum = 'karsi', bitis = v_t + interval '48 hours' where id = tk.id;
    perform oyun.bildir(tk.alici, format('Satıcı “%s” ilanı için karşı teklif verdi: %s ₺. 48 saat içinde İlan Meydanı’ndan yanıtla.',
                                         i.baslik, oyun.tl(p_karsi)), v_t);
    return jsonb_build_object('tamam', true);
  end if;
  raise exception 'Geçersiz karar.';
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_varliklarim()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi();
begin
  return jsonb_build_object(
    'tapular', coalesce((select jsonb_agg(jsonb_build_object(
        'varlik', 'tapu', 'id', tp.id, 'tip', tp.tip, 'kategori', case tp.tip when 'daire' then 'konut' when 'dukkan' then 'isyeri' else 'arsa' end,
        'il', x.ad, 'il_id', tp.il_id, 'alan_m2', tp.alan_m2, 'kira', tp.haftalik_kira, 'alis', tp.alis_bedeli,
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust,
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'tapu' and i.varlik_id = tp.id and i.durum = 'yayinda'),
        'baska_pazar', exists (select 1 from oyun.yatirim_pazar_ilan yi where yi.kaynak = 'yatirim' and yi.ref_id = tp.id and yi.durum = 'acik'))
        order by tp.id)
      from oyun.yatirim_pazar_tapu tp join oyun.iller x on x.id = tp.il_id
      cross join lateral oyun.ilan_bant('tapu', tp.id, null) b
      where tp.sahip = p.id), '[]'::jsonb),
    'bolumler', coalesce((select jsonb_agg(jsonb_build_object(
        'varlik', 'bolum', 'id', bo.id, 'tip', bo.tur, 'kategori', case bo.tur when 'daire' then 'konut' else 'isyeri' end,
        'il', x.ad, 'il_id', y.il_id, 'alan_m2', bo.alan_m2, 'kira', case when bo.tur = 'daire' then oyun.daire_haftalik_kira(y.il_id) else bo.kira_bedeli end, /* daire_kira_20261224 */ 'proje', y.ad, 'sira', bo.sira,
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust,
        'kirada', exists (select 1 from oyun.eko_subeler sb where sb.bolum_id = bo.id and sb.aktif),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'bolum' and i.varlik_id = bo.id and i.durum = 'yayinda'),
        'baska_pazar', exists (select 1 from oyun.yatirim_pazar_ilan yi where yi.kaynak = 'proje' and yi.ref_id = bo.id and yi.durum = 'acik'))
        order by bo.id)
      from oyun.eko_bolumler bo join oyun.eko_yapilar y on y.id = bo.yapi_id join oyun.iller x on x.id = y.il_id
      cross join lateral oyun.ilan_bant('bolum', bo.id, null) b
      where bo.sahibi = p.id), '[]'::jsonb),
    'sirketler', coalesce((select jsonb_agg(jsonb_build_object(
        'id', s.id, 'ad', s.ad, 'sektor', s.sektor, 'sektor_ad', oyun.ilan_sektor_ad(s.sektor), 'pay', o.pay,
        'tam', o.pay = 100, 'banka', s.sektor = 'banka', 'il', (select x.ad from oyun.iller x where x.id = oyun.ilan_sirket_il(s.id)),
        'kullanilabilir', oyun.ilan_kullanilabilir_pay(s.id, p.id, null),
        'sirket_alt', bs.alt, 'sirket_ust', bs.ust, 'bant_acik', oyun.bant_acik(), 'birim_alt', pb.alt, 'birim_ust', pb.ust,
        'ilanda_sirket', exists (select 1 from oyun.ilanlar i where i.varlik = 'sirket' and i.varlik_id = s.id and i.durum = 'yayinda'),
        'ilanda_hisse', exists (select 1 from oyun.ilanlar i where i.varlik = 'hisse' and i.varlik_id = s.id and i.satici = p.id and i.durum = 'yayinda'))
        order by s.ad)
      from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id and s.aktif
      cross join lateral oyun.ilan_bant('sirket', s.id, 100) bs
      cross join lateral oyun.pay_bandi(s.id) pb
      where o.user_id = p.id), '[]'::jsonb),
    'tvler', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'ad', k.ad, 'kasa', round(k.kasa),
        'takipci', (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id),
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust, 'engel', oyun.medya_devir_engel('tv', k.id, p.id, null),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'tv' and i.varlik_id = k.id and i.durum = 'yayinda')))
      from oyun.tv_kanal k cross join lateral oyun.ilan_bant('tv', k.id, null) b
      where k.sahip = p.id and k.aktif), '[]'::jsonb),
    'dergiler', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ad', d.ad,
        'sayi', (select count(*) from oyun.karikatur_sayi ks where ks.dergi_id = d.id),
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust, 'engel', oyun.medya_devir_engel('dergi', d.id, p.id, null),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'dergi' and i.varlik_id = d.id and i.durum = 'yayinda')))
      from oyun.karikatur_dergi d cross join lateral oyun.ilan_bant('dergi', d.id, null) b
      where d.sahip = p.id and d.aktif), '[]'::jsonb),
    'gazeteler', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'ad', g.ad, 'kasa', round(g.kasa),
        'abone', (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > v_t),
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust, 'engel', oyun.medya_devir_engel('gazete', g.id, p.id, null),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'gazete' and i.varlik_id = g.id and i.durum = 'yayinda')))
      from oyun.oyuncu_gazeteleri g cross join lateral oyun.ilan_bant('gazete', g.id, null) b
      where g.sahip = p.id and g.aktif), '[]'::jsonb),
    'aktif', (select count(*) from oyun.ilanlar i where i.satici = p.id and i.durum = 'yayinda'),
    'limit', 10,
    'cuzdan', (select c.para from oyun.cuzdan c where c.user_id = p.id),
    'sirket_pazari', oyun.uzaktan_modul_acik('sirket_pazari'),
    'tarife', (select jsonb_agg(jsonb_build_object('kod', a.kod, 'ad', a.ad, 'tutar', a.tutar, 'gun', a.gun, 'aciklama', a.aciklama) order by a.sira)
                 from oyun.ilan_ayar a));
end $function$
;
CREATE OR REPLACE FUNCTION public.ilan_ver(p_veri jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  p oyun.profiller := oyun.profilim(); v_t timestamptz := oyun.simdi();
  v_varlik text := p_veri->>'varlik'; v_id bigint := nullif(p_veri->>'id', '')::bigint;
  v_pay numeric := nullif(p_veri->>'pay', '')::numeric;
  v_baslik text := btrim(regexp_replace(coalesce(p_veri->>'baslik', ''), '\s+', ' ', 'g'));
  v_aciklama text := nullif(btrim(regexp_replace(coalesce(p_veri->>'aciklama', ''), '[\r\n]{3,}', E'\n\n', 'g')), '');
  v_fiyat numeric := nullif(p_veri->>'fiyat', '')::numeric;
  v_pazarlik boolean := coalesce((p_veri->>'pazarlik')::boolean, true);
  v_mali boolean := coalesce((p_veri->>'mali_goster')::boolean, false);
  v_paketler text[]; v_kategori text; v_il smallint; v_sektor text; v_bant record;
  tp oyun.yatirim_pazar_tapu; bo oyun.eko_bolumler; s oyun.sirketler; v_sahip_pay numeric;
  v_ucret numeric := 0; v_kod text; v_ilan bigint; a oyun.ilan_ayar;
begin
  select coalesce(array_agg(distinct e), array[]::text[]) into v_paketler
    from jsonb_array_elements_text(case when jsonb_typeof(p_veri->'paketler') = 'array' then p_veri->'paketler' else '[]'::jsonb end) e
   where e in ('vitrin','ust_sira','acil','renkli');
  if v_varlik is null or v_varlik not in ('tapu','bolum','sirket','hisse','gazete','tv','dergi') or v_id is null then raise exception 'İlana çıkarılacak varlığı seç.'; end if;
  if char_length(v_baslik) < 5 or char_length(v_baslik) > 70 then raise exception 'İlan başlığı 5 ile 70 karakter arasında olmalı.'; end if;
  if v_aciklama is not null and char_length(v_aciklama) > 3000 then raise exception 'Açıklama en fazla 3.000 karakter olabilir.'; end if;
  if oyun.kufurlu(v_baslik) or (v_aciklama is not null and oyun.kufurlu(v_aciklama)) then
    raise exception 'İlan metninde uygunsuz bir ifade var. Hakaret ve küfür yasaktır.'; end if;
  if v_fiyat is null or v_fiyat <> round(v_fiyat) or v_fiyat < 1000 or v_fiyat > 1000000000 then
    raise exception 'Fiyat 1.000 ₺ ile 1 milyar ₺ arasında, kuruşsuz olmalı.'; end if;
  if (select count(*) from oyun.ilanlar i where i.satici = p.id and i.durum = 'yayinda') >= 10 then
    raise exception 'Aynı anda en fazla 10 ilanın yayında olabilir. Önce bir ilanını kaldır.'; end if;
  perform pg_advisory_xact_lock(99511, hashtext(v_varlik || ':' || v_id::text));

  if v_varlik = 'tapu' then
    select * into tp from oyun.yatirim_pazar_tapu where id = v_id for update;
    if tp.id is null or tp.sahip <> p.id then raise exception 'Bu tapu sana ait değil.'; end if;
    if exists (select 1 from oyun.yatirim_pazar_ilan yi where yi.kaynak = 'yatirim' and yi.ref_id = tp.id and yi.durum = 'acik') then
      raise exception 'Bu tapu Yatırım Pazarı’nda zaten satılık. Önce oradaki ilanı kaldır.'; end if;
    v_kategori := case tp.tip when 'daire' then 'konut' when 'dukkan' then 'isyeri' else 'arsa' end; v_il := tp.il_id; v_pay := null;
  elsif v_varlik = 'bolum' then
    select * into bo from oyun.eko_bolumler where id = v_id for update;
    if bo.id is null or bo.sahibi is distinct from p.id then raise exception 'Bu konut ya da dükkân sana ait değil.'; end if;
    if exists (select 1 from oyun.eko_subeler sb where sb.bolum_id = bo.id and sb.aktif) then
      raise exception 'Kiracısı olan dükkân satılığa çıkarılamaz.'; end if;
    if exists (select 1 from oyun.yatirim_pazar_ilan yi where yi.kaynak = 'proje' and yi.ref_id = bo.id and yi.durum = 'acik') then
      raise exception 'Bu taşınmaz Yatırım Pazarı’nda zaten satılık. Önce oradaki ilanı kaldır.'; end if;
    v_kategori := case bo.tur when 'daire' then 'konut' else 'isyeri' end;
    select y.il_id into v_il from oyun.eko_yapilar y where y.id = bo.yapi_id; v_pay := null;
  elsif v_varlik in ('tv','dergi') then
    perform pg_advisory_xact_lock(99871, hashtext(v_varlik || ':' || v_id::text));
    if not exists (select 1 from oyun.medya_kurum(v_varlik, v_id) mk where mk.sahip = p.id and mk.aktif) then
      raise exception '%', case v_varlik when 'tv' then 'Bu kanal sana ait değil ya da kapalı.' else 'Bu dergi sana ait değil ya da kapalı.' end; end if;
    if exists (select 1 from oyun.medya_devir d where d.tur = v_varlik and d.kurum_id = v_id and d.durum = 'bekliyor' and d.bitis > v_t) then
      raise exception 'Bunun için bekleyen bir devir teklifin var. Önce onu geri çek.'; end if;
    if oyun.medya_devir_engel(v_varlik, v_id, p.id, null) is not null then
      raise exception '%', oyun.medya_devir_engel(v_varlik, v_id, p.id, null); end if;
    v_kategori := v_varlik; v_pay := null;
  elsif v_varlik = 'gazete' then
    perform pg_advisory_xact_lock(99871, hashtext('gazete:' || v_id::text));
    perform 1 from oyun.oyuncu_gazeteleri g where g.id = v_id and g.sahip = p.id and g.aktif for update;
    if not found then raise exception 'Bu gazete sana ait değil ya da kapalı.'; end if;
    if exists (select 1 from oyun.medya_devir d where d.tur = 'gazete' and d.kurum_id = v_id and d.durum = 'bekliyor' and d.bitis > v_t) then
      raise exception 'Bu gazete için bekleyen bir devir teklifin var. Önce onu geri çek.'; end if;
    if oyun.medya_devir_engel('gazete', v_id, p.id, null) is not null then
      raise exception '%', oyun.medya_devir_engel('gazete', v_id, p.id, null); end if;
    v_kategori := 'gazete'; v_pay := null;
  else
    if not oyun.uzaktan_modul_acik('sirket_pazari') then raise exception 'Şirket pazarı geçici olarak kapalı.'; end if;
    perform pg_advisory_xact_lock(98763, hashtext(v_id::text));
    select * into s from oyun.sirketler where id = v_id for update;
    if s.id is null or not s.aktif then raise exception 'Yalnız faal şirketler ilana çıkarılabilir.'; end if;
    if s.sektor = 'banka' then raise exception 'Bankalar İlan Meydanı’nda satılamaz; banka devri ayrı izin gerektirir.'; end if;
    select o.pay into v_sahip_pay from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = p.id;
    if v_sahip_pay is null then raise exception 'Bu şirkette payın yok.'; end if;
    v_kategori := v_varlik; v_il := oyun.ilan_sirket_il(s.id); v_sektor := s.sektor;
    if v_varlik = 'sirket' then
      if v_sahip_pay <> 100 then raise exception 'Şirketin tamamını yalnız %%100 sahibi satabilir. Payını satmak için “Şirket hissesi” seç.'; end if;
      if exists (select 1 from oyun.ilanlar i where i.varlik = 'hisse' and i.varlik_id = s.id and i.durum = 'yayinda') then
        raise exception 'Bu şirketin hisse ilanı yayında. Önce onu kaldır.'; end if;
      if exists (select 1 from oyun.sirket_hisse_ilanlari h where h.sirket_id = s.id and h.durum = 'acik') then
        raise exception 'Bu şirketin eski hisse pazarında açık ilanı var. Önce onu kaldır.'; end if;
      v_pay := 100;
    else
      if v_pay is null or v_pay <= 0 or v_pay > 100 or v_pay <> round(v_pay, 2) then
        raise exception 'Satılacak pay 0,01 ile 100 arasında, en fazla 2 ondalıklı olmalı.'; end if;
      if v_sahip_pay = 100 and v_pay = 100 then raise exception 'Şirketin tamamını satmak için “Satılık şirket” kategorisini seç.'; end if;
      if exists (select 1 from oyun.ilanlar i where i.varlik = 'sirket' and i.varlik_id = s.id and i.durum = 'yayinda') then
        raise exception 'Bu şirketin tamamı için verdiğin ilan yayında. Önce onu kaldır.'; end if;
      if oyun.ilan_kullanilabilir_pay(s.id, p.id, null) < v_pay then
        raise exception 'Satabileceğin pay %. Borsadaki emirler ve diğer ilanlar düşüldü.', oyun.ilan_pay_yaz(oyun.ilan_kullanilabilir_pay(s.id, p.id, null)); end if;
    end if;
  end if;

  if exists (select 1 from oyun.ilanlar i where i.varlik = v_varlik and i.varlik_id = v_id and i.satici = p.id and i.durum = 'yayinda') then
    raise exception 'Bu varlık için zaten yayında bir ilanın var.'; end if;
  select * into v_bant from oyun.ilan_bant(v_varlik, v_id, v_pay);
  if v_fiyat < v_bant.alt or v_fiyat > v_bant.ust then
    raise exception 'Bu ilan için fiyat % ₺ ile % ₺ arasında olmalı.', oyun.tl(v_bant.alt), oyun.tl(v_bant.ust); end if;

  v_kod := case when v_varlik in ('tapu','bolum') then 'ilan_emlak' when v_varlik = 'hisse' then 'ilan_hisse' when v_varlik = 'gazete' then 'ilan_gazete' when v_varlik = 'tv' then 'ilan_tv' when v_varlik = 'dergi' then 'ilan_dergi' else 'ilan_sirket' end;
  select coalesce(sum(a2.tutar), 0) into v_ucret from oyun.ilan_ayar a2 where a2.kod = v_kod or a2.kod = any(v_paketler);
  if v_ucret > 0 then
    perform oyun.para_islem(p.id, -v_ucret, 'reklam',
      format('İlan Meydanı: “%s” ilan ücreti%s', v_baslik, case when cardinality(v_paketler) > 0 then ' ve öne çıkarma' else '' end), v_t);
    update oyun.ulke set hazine = hazine + v_ucret / oyun.pazar_tl_milyar() where id = 1;
  end if;

  insert into oyun.ilanlar(kategori, varlik, varlik_id, pay, satici, baslik, aciklama, fiyat, ilk_fiyat, pazarlik, mali_goster,
                           il_id, sektor, olusturma, siralama, bitis)
    values (v_kategori, v_varlik, v_id, v_pay, p.id, v_baslik, v_aciklama, v_fiyat, v_fiyat, v_pazarlik,
            v_mali and v_varlik in ('sirket','hisse','gazete','tv'), v_il, v_sektor, v_t, v_t,
            v_t + make_interval(days => (select a3.gun from oyun.ilan_ayar a3 where a3.kod = v_kod)))
    returning id into v_ilan;
  for a in select * from oyun.ilan_ayar a4 where a4.kod = v_kod or a4.kod = any(v_paketler) loop
    insert into oyun.ilan_odeme(ilan_id, user_id, kod, tutar, zaman) values (v_ilan, p.id, a.kod, a.tutar, v_t);
    if a.kod = 'vitrin' then update oyun.ilanlar set vitrin_bitis = v_t + make_interval(days => a.gun) where id = v_ilan;
    elsif a.kod = 'ust_sira' then update oyun.ilanlar set ust_bitis = v_t + make_interval(days => a.gun) where id = v_ilan;
    elsif a.kod = 'acil' then update oyun.ilanlar set acil_bitis = v_t + make_interval(days => a.gun) where id = v_ilan;
    elsif a.kod = 'renkli' then update oyun.ilanlar set renkli_bitis = v_t + make_interval(days => a.gun) where id = v_ilan;
    end if;
  end loop;

  perform set_config('oyun.ilan_senkron', '1', true);
  if v_varlik = 'sirket' then
    update oyun.sirketler set satilik = v_fiyat where id = v_id;
  elsif v_varlik = 'hisse' then
    update oyun.sirketler set satilik = null where id = v_id and satilik is not null;
  end if;
  perform set_config('oyun.ilan_senkron', '', true);

  return jsonb_build_object('tamam', true, 'id', v_ilan, 'no', oyun.ilan_no(v_ilan), 'ucret', v_ucret);
end $function$
;
CREATE OR REPLACE FUNCTION public.pazar_detay(p_sirket bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; ps oyun.pazar_sirket; k oyun.pazar_sektor; yon boolean; f int; q int; senaryo jsonb := '[]'::jsonb; kay text;
begin
  select * into s from oyun.sirketler where id = p_sirket;
  select * into ps from oyun.pazar_sirket where sirket_id = p_sirket;
  if s.id is null or ps.sirket_id is null then raise exception 'Rekabetçi şirket bulunamadı.'; end if;
  if s.aktif and exists (select 1 from oyun.sirket_ortaklari where sirket_id = s.id and user_id = p.id) then
    perform oyun.sirket_hesapla(s.id);
    select * into s from oyun.sirketler where id = p_sirket;
    select * into ps from oyun.pazar_sirket where sirket_id = p_sirket;
  end if;
  select * into k from oyun.pazar_sektor where kod = s.sektor;
  yon := oyun.sirket_yonetici_mi(s.id, p.id);
  if yon and s.aktif then
    for f in 1..3 loop for q in 0..3 loop
      senaryo := senaryo || jsonb_build_array(jsonb_build_object('fiyat', f, 'kalite', q,
        'net', (oyun.pazar_tahmin(s.id, f::smallint, q::smallint, null)->>'net')::numeric,
        'pay', (oyun.pazar_tahmin(s.id, f::smallint, q::smallint, null)->>'pay')::numeric));
    end loop; end loop;
    if s.sektor = 'enerji' then
      foreach kay in array array['komur','dogalgaz','yenilenebilir'] loop
        senaryo := senaryo || jsonb_build_array(jsonb_build_object('kaynak', kay,
          'net', (oyun.pazar_tahmin(s.id, null, null, kay)->>'net')::numeric));
      end loop;
    end if;
  end if;
  return jsonb_build_object('id', s.id, 'ad', s.ad, 'sektor', s.sektor, 'sektor_ad', k.ad, 'aciklama', k.aciklama, 'aktif', s.aktif,
    'il_id', ps.il_id, 'il', (select ad from oyun.iller where id = ps.il_id), 'kasa', round(oyun.kasa_goster('sirket', s.id, s.kasa)), 'sermaye', s.sermaye,
    'fiyat', ps.fiyat, 'kalite', ps.kalite, 'kaynak', ps.kaynak, 'marka', round(ps.marka), 'hafta', ps.hafta, 'npc_magaza', exists (select 1 from oyun.npc_urun_katalog nk where nk.sektor = s.sektor), /*NPC_MAGAZA_BAYRAK_20261221: true ise marka/reklam/tahmin bu sirketin satisini etkilemez, ekranda gizlenmeli*/
    'sonraki', s.sonraki_kazanc, 'yonetici', yon, 'son_tasima', ps.son_tasima, 'sahip', oyun.kad(s.kurucu),
    'ortaklar', (select jsonb_agg(jsonb_build_object('kad', oyun.kad(o.user_id), 'pay', o.pay) order by o.pay desc) from oyun.sirket_ortaklari o where o.sirket_id = s.id),
    'tahmin', case when s.aktif then oyun.pazar_tahmin(s.id) end, 'senaryo', senaryo,
    'tasima_bedel', round(s.sermaye * 0.10),
    'rakipler', coalesce((select jsonb_agg(jsonb_build_object('id', s2.id, 'ad', s2.ad, 'sahip', oyun.kad(s2.kurucu), 'fiyat', p2.fiyat,
        'kalite', p2.kalite, 'marka', round(p2.marka / 10) * 10, 'sermaye', s2.sermaye, 'kaynak', p2.kaynak) order by s2.sermaye desc)
      from oyun.pazar_sirket p2 join oyun.sirketler s2 on s2.id = p2.sirket_id
      where p2.il_id = ps.il_id and s2.sektor = s.sektor and s2.aktif and s2.id <> s.id), '[]'::jsonb),
    'raporlar', coalesce((select jsonb_agg(r order by r.zaman desc) from (
      select zaman - interval '1 day' as zaman, /*RAPOR_GUNU_20261228*/ pazar, pay, rakip, gelir, gider, ruhsat, vergi, ceza, net, fiyat, kalite, kaynak from oyun.pazar_rapor
      where sirket_id = s.id order by zaman desc limit 8) r), '[]'::jsonb));
end $function$
;
CREATE OR REPLACE FUNCTION public.sirket_sube_ac_ilde(p_sirket bigint, p_il integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare uid uuid:=auth.uid();aid bigint;d jsonb;s oyun.sirketler;
 opening_cost numeric;required_cash numeric;city text;nowt timestamptz:=oyun.simdi();
begin
 if uid is null then raise exception 'Oturum açmalısın.';end if;
 if p_sirket is null or p_il is null then raise exception 'Şirket ve il seçmelisin.';end if;
 perform pg_advisory_xact_lock(98763,pg_catalog.hashtext(p_sirket::text));
 -- Bekleyen faaliyet giderlerinin ve gelirlerin güncellenmesi: gerçek bakiye.
 perform oyun.sirket_hesapla(p_sirket);
 select * into s from oyun.sirketler where id=p_sirket and aktif for update;
 if s.id is null or not oyun.sirket_yonetici_mi(p_sirket,uid) then
  raise exception 'Faaliyetteki şirketin yöneticisi olmalısın.';end if;
 select ad into city from oyun.iller where id=p_il;
 if city is null then raise exception 'Geçerli il seç.';end if;
 if exists(select 1 from oyun.sirket_il_subeleri where sirket_id=p_sirket and il_id=p_il) then
  raise exception 'Bu ilde zaten bir şuben bulunuyor.';end if;
 d:=public.sirket_sube_teklif(p_sirket,p_il);
 opening_cost:=(d->>'acilis_maliyeti')::numeric;
 required_cash:=(d->>'gerekli_kasa')::numeric;
 if s.kasa<required_cash then
  raise exception 'Şube yatırım bedeli % TL; işletme için korunacak kasa % TL; toplam gerekli % TL. Şirket kasası % TL. Önce kendi cüzdanından şirkete para aktarabilirsin.',
   oyun.tl(opening_cost),oyun.tl((d->>'isletme_rezervi')::numeric),
   oyun.tl(required_cash),oyun.tl(s.kasa);
 end if;
 update oyun.sirketler set kasa=kasa-opening_cost,son_islem=nowt where id=p_sirket;
 insert into oyun.sirket_il_subeleri(sirket_id,il_id)
 values(p_sirket,p_il::smallint) returning id into aid;
 insert into oyun.sirket_hareket
  (sirket_id,zaman,tutar,aciklama,faaliyet_gelir,faaliyet_gider,dagitilan_kar)
 values(p_sirket,nowt,-opening_cost,
   pg_catalog.format('%s şubesi açılış yatırımı: dekorasyon %s, depozito %s, ilk stok %s, personel hazırlık %s, ruhsat %s. Faaliyet zararı değildir.',
    city, d->>'dekorasyon_donanim',d->>'depozito',d->>'ilk_stok',
    d->>'personel_hazirlik',d->>'izin_ruhsat'),
   0,0,0);
 return d||jsonb_build_object('id',aid,'il_id',p_il,'il',city,
    'bedel',opening_cost,'acilis_maliyeti',opening_cost,
    'kalan_kasa',s.kasa-opening_cost,'tamam',true);
end $function$
;
