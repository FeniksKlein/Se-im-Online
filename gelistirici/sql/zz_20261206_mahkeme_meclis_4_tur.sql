-- =====================================================================
--  06.12.2026 · 2026.12.06-3  YÜKSEK MAHKEME MECLİS ÜYESİ SEÇİMİ: 4. TUR KESİN SONUÇ (canlıda 06.12 ~04.55)
--  Ercan: "Düzelt" (TBMM Başkanlığı'ndaki 4. tur hatasının aynısı; kural 01.12: "aynı usulle seçilsin").
--  Önce: 4. turda katılım ≥ üye tamsayısının 1/3'ü ve eşitlik yoksa seçiliyordu; yoksa tur tekrarlanıp 6. turda sonuçsuz kalıyordu.
--  Şimdi: 4. tur son turdur; katılım ve oy sayısına bakılmaksızın şartları taşıyan adaylardan en çok oyu alan seçilir.
--  Eşitlikte 3. turda daha çok oy alan, o da eşitse önce aday gösterilen. 4. tur bildirimi/olayına "Son turdur" notu.
--  1-3. turlar değişmedi (2/3, 2/3, salt çoğunluk; şartı taşımayan kazanan elenip tur ilerler).
--  Canlıda geri alınan deneme: 600 sandalyede 12 oyla 4. tur → 7 oy alan seçildi.
-- =====================================================================
CREATE OR REPLACE FUNCTION oyun.mahkeme_meclis_secim_tick()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare t timestamptz := oyun.simdi(); s oyun.mahkeme_meclis_secim; dolu int; gerek int; ust record; katilim int; dongu int := 0; n int := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.mahkeme_meclis_secim')) then return 0; end if;
  perform oyun.mahkeme_meclis_planla(t);
  select * into s from oyun.mahkeme_meclis_secim where sira = 3 and durum <> 'bitti';
  if s.id is null then return 0; end if;
  if s.durum = 'aday' and t >= s.aday_bit then
    delete from oyun.mahkeme_meclis_aday a where a.secim_id = s.id
      and (oyun.yargic_uygunluk(a.aday) is not null or not exists (select 1 from oyun.mahkeme_aday_riza r where r.aday = a.aday and r.aktif));
    if not exists (select 1 from oyun.mahkeme_meclis_aday where secim_id = s.id) then
      if s.uzatma < 2 then
        update oyun.mahkeme_meclis_secim set aday_bit = aday_bit + interval '24 hours',
          tur_bas_ilk = oyun.meclis_oylama_bas(aday_bit + interval '24 hours'), uzatma = uzatma + 1 where id = s.id;
        perform oyun.olay('adliye', 'Yüksek Mahkeme 3. üye seçimi için aday gösterilmedi; adaylık 24 saat uzatıldı.', null, null, t);
      else
        update oyun.mahkeme_meclis_secim set durum = 'bitti', sonuc = 'Aday gösterilmediği için seçim yapılamadı; koltuk boş.' where id = s.id;
      end if;
      return 1;
    end if;
    update oyun.mahkeme_meclis_secim set durum = 'oylama', tur_no = 1, tur_bas = tur_bas_ilk, tur_bit = tur_bas_ilk + interval '45 minutes'
      where id = s.id returning * into s;
    perform oyun.bildir(m.user_id, format('Yüksek Mahkeme 3. üye seçimi %s akşamı 20.00''de Meclis''te; dört tur aynı akşam (20.00, 21.00, 22.00, 23.00). 4. tur son turdur, en çok oyu alan seçilir. Oy pusulan Adliye › Yüksek Mahkeme ekranında.',
      to_char(s.tur_bas at time zone 'Europe/Istanbul', 'DD.MM.YYYY')), t)
      from oyun.makamlar m where m.tur = 'mv' and m.bit is null;
    n := n + 1;
  end if;
  while s.durum = 'oylama' and t >= s.tur_bit and dongu < 6 loop
    dongu := dongu + 1;
    dolu := oyun.tbmm_tamsayi();
    gerek := case when s.tur_no <= 2 then ceil(dolu * 2 / 3.0)::int when s.tur_no = 3 then floor(dolu / 2.0)::int + 1 else 0 end;
    select count(*) into katilim from oyun.mahkeme_meclis_tur_oy o where o.secim_id = s.id and o.tur_no = s.tur_no;
    update oyun.mahkeme_meclis_secim set turlar = turlar || jsonb_build_array(jsonb_build_object('tur', s.tur_no, 'gerek', gerek, 'katilim', katilim,
        'sonuc', (select jsonb_agg(jsonb_build_object('kad', oyun.kad(x.aday), 'oy', x.oy)) from oyun.mahkeme_meclis_sayim(s.id, s.tur_no) x)))
      where id = s.id;
    if s.tur_no >= 4 then
      select a.aday, coalesce(v4.oy, 0) as oy into ust
        from oyun.mahkeme_meclis_aday a
        left join oyun.mahkeme_meclis_sayim(s.id, s.tur_no) v4 on v4.aday = a.aday
        left join oyun.mahkeme_meclis_sayim(s.id, 3) v3 on v3.aday = a.aday
       where a.secim_id = s.id and not a.elendi and oyun.yargic_uygunluk(a.aday) is null
       order by coalesce(v4.oy, 0) desc, coalesce(v3.oy, 0) desc, a.zaman asc
       limit 1;
      if ust.aday is not null and exists (select 1 from oyun.mahkeme_uye where sira = 3 and user_id is null) then
        perform oyun.mahkeme_oturt(3::smallint, ust.aday, null, s.tur_bit);
        update oyun.mahkeme_meclis_secim set durum = 'bitti', secilen = ust.aday,
          sonuc = format('%s %s. turda %s oyla Yüksek Mahkeme 3. üyesi seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy) where id = s.id;
        perform oyun.olay('adliye', format('%s, Meclis''te %s. turda %s oyla Yüksek Mahkeme üyeliğine seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy), null, null, s.tur_bit);
        perform oyun.gazete_ekle('atama', format('Yüksek Mahkeme üyeliğine %s seçildi', oyun.kad(ust.aday)),
          format('TBMM Genel Kurulu''nun gizli oylamasında %s. turda %s oy.', s.tur_no, ust.oy), null, s.tur_bit);
      else
        update oyun.mahkeme_meclis_secim set durum = 'bitti', sonuc = 'Son turda şartları taşıyan aday kalmadı; seçim sonuçsuz kaldı.' where id = s.id;
      end if;
    else
      select x.aday, x.oy into ust from oyun.mahkeme_meclis_sayim(s.id, s.tur_no) x limit 1;
      if ust.aday is null then
        update oyun.mahkeme_meclis_secim set durum = 'bitti', sonuc = 'Adaylar şartları kaybettiği için seçim sonuçsuz kaldı.' where id = s.id;
      elsif ust.oy >= gerek and oyun.yargic_uygunluk(ust.aday) is null and exists (select 1 from oyun.mahkeme_uye where sira = 3 and user_id is null) then
        perform oyun.mahkeme_oturt(3::smallint, ust.aday, null, s.tur_bit);
        update oyun.mahkeme_meclis_secim set durum = 'bitti', secilen = ust.aday,
          sonuc = format('%s %s. turda %s oyla Yüksek Mahkeme 3. üyesi seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy) where id = s.id;
        perform oyun.olay('adliye', format('%s, Meclis''te %s. turda %s oyla Yüksek Mahkeme üyeliğine seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy), null, null, s.tur_bit);
        perform oyun.gazete_ekle('atama', format('Yüksek Mahkeme üyeliğine %s seçildi', oyun.kad(ust.aday)),
          format('TBMM Genel Kurulu''nun gizli oylamasında %s. turda %s oy.', s.tur_no, ust.oy), null, s.tur_bit);
      else
        if ust.oy >= gerek then
          update oyun.mahkeme_meclis_aday set elendi = true where secim_id = s.id and aday = ust.aday;
        end if;
        if s.tur_no = 3 then
          update oyun.mahkeme_meclis_aday set elendi = true where secim_id = s.id
            and aday not in (select x.aday from oyun.mahkeme_meclis_sayim(s.id, 3) x limit 2);
        end if;
        update oyun.mahkeme_meclis_secim set tur_no = tur_no + 1, tur_bas = tur_bit + interval '15 minutes', tur_bit = tur_bit + interval '60 minutes' where id = s.id;
        perform oyun.olay('adliye', format('Yüksek Mahkeme üye seçiminin %s. turunda sonuç çıkmadı; %s. tur %s''te başlıyor.%s',
          s.tur_no, s.tur_no + 1, to_char((s.tur_bit + interval '15 minutes') at time zone 'Europe/Istanbul', 'HH24:MI'),
          case when s.tur_no + 1 = 4 then ' Son turdur: en çok oyu alan seçilir.' else '' end), null, null, s.tur_bit);
      end if;
    end if;
    n := n + 1;
    select * into s from oyun.mahkeme_meclis_secim where id = s.id;
  end loop;
  return n;
end $function$;
