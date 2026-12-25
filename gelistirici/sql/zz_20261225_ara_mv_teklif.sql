-- 25.12.2026 (Ercan): Milletvekili ara seçiminde adaylık TEKLİFİ.
-- Genel Başkan (vekili) ya da seçim/teşkilat yetkili Genel Başkan Yardımcısı, başvurmamış parti üyesine boş sandalyesi olan
-- bir ilden adaylık teklif eder. Üye kabul ederse aday olur, etmezse olmaz. Süre: başvuru açılışından listeler kesinleşene kadar.
-- Ön seçim sandığı açıldıktan sonra kabul eden ön seçime girmez (on_disi), sonucun altına eklenir; sırayı Genel Başkan değiştirebilir.
-- Gelen teklif, Bildirimler'deki davet kartında da çıkar (eski uygulama sürümleri de yanıtlayabilir): kimlik 950000000000 + id.
alter table oyun.ara_mv_basvuru add column if not exists on_disi boolean not null default false;

create table if not exists oyun.ara_mv_teklif (
  id bigint generated always as identity primary key,
  secim_id bigint not null references oyun.secimler(id) on delete cascade,
  parti_id bigint not null references oyun.partiler(id),
  il_id smallint not null references oyun.iller(id),
  hedef uuid not null references oyun.profiller(id) on delete cascade,
  teklif_eden uuid not null references oyun.profiller(id) on delete cascade,
  zaman timestamptz not null default now(),
  son_tarih timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','geri','gecersiz')),
  yanit_at timestamptz
);
create unique index if not exists ara_mv_teklif_bekleyen on oyun.ara_mv_teklif(secim_id, hedef) where durum = 'bekliyor';
create index if not exists ara_mv_teklif_parti on oyun.ara_mv_teklif(secim_id, parti_id, il_id);
create index if not exists ara_mv_teklif_hedef on oyun.ara_mv_teklif(hedef);
create index if not exists ara_mv_teklif_eden on oyun.ara_mv_teklif(teklif_eden);
alter table oyun.ara_mv_teklif enable row level security;
revoke all on oyun.ara_mv_teklif from public, anon, authenticated;

-- Teklif gönderilebilir mi (null = evet)
create or replace function oyun.ara_mv_teklif_engel(s oyun.secimler, a oyun.ara_mv_secim, t timestamptz) returns text
language sql stable set search_path to '' as $f$
  select case
    when s.id is null or a.secim_id is null or s.durum <> 'bekliyor' then 'Süren bir ara seçim yok.'
    when t < s.basvuru_bas then format('Adaylık teklifi, başvurular açılınca (%s) gönderilebilir.', oyun.tr_tarih_saat(s.basvuru_bas))
    when a.kesin_at is not null or t >= a.sira_bit then 'Süre doldu; aday listeleri kesinleşti.' end
$f$;

-- Bir üye bu ilden aday olabilir mi (null = evet)
create or replace function oyun.ara_mv_teklif_uye_engel(h oyun.profiller, p_sid bigint, p_il smallint, t timestamptz) returns text
language plpgsql stable set search_path to '' as $f$
begin
  if exists (select 1 from oyun.ara_mv_basvuru b where b.secim_id = p_sid and b.user_id = h.id and b.durum = 'aktif') then
    return 'Bu ara seçimde zaten başvurusu var.'; end if;
  if oyun.pasif_mi(h.son_gorulme, t) and not coalesce(h.yonetici, false) then
    return 'Uzun süredir oyuna girmedi; oyuna girmeyen oyuncu aday gösterilemez.'; end if;
  return oyun.ara_mv_uygunluk(h, p_il, t);
end $f$;

-- Başvuru doğunca bekleyen teklif düşer
create or replace function oyun.ara_mv_teklif_dusur() returns trigger
language plpgsql security definer set search_path to '' as $f$
begin
  update oyun.ara_mv_teklif set durum = 'gecersiz', yanit_at = oyun.simdi()
   where secim_id = new.secim_id and hedef = new.user_id and durum = 'bekliyor';
  return null;
end $f$;
drop trigger if exists ara_mv_teklif_dusur on oyun.ara_mv_basvuru;
create trigger ara_mv_teklif_dusur after insert or update of durum on oyun.ara_mv_basvuru
  for each row when (new.durum = 'aktif') execute function oyun.ara_mv_teklif_dusur();

-- Karşı tarafın hazır (önbellekteki) yanıtı eskimesin
create or replace function oyun.ara_mv_teklif_tazele(u uuid) returns void
language sql set search_path to '' as $f$
  delete from oyun.kalkan2_yanit where user_id = u and anahtar in ('ara_mv_durum', 'resmi_kabul_davetlerim')
$f$;

-- Bana gelen, hâlâ geçerli teklifler
create or replace function oyun.ara_mv_teklif_gelen(u uuid, t timestamptz) returns jsonb
language sql stable set search_path to '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', q.id, 'il_id', q.il_id, 'il_ad', i.ad, 'parti', oyun.parti_json(q.parti_id),
      'gonderen', coalesce(nullif(btrim(g.ad_soyad), ''), g.kad),
      'unvan', case when g.id = pa.gb then 'Genel Başkan' when g.id is not distinct from pa.gb_vekil then 'Genel Başkan Vekili' else 'Genel Başkan Yardımcısı' end,
      'zaman', q.zaman, 'son_tarih', q.son_tarih, 'gorev', oyun.ara_mv_gorev_uyari(u)) order by q.zaman desc), '[]'::jsonb)
  from oyun.ara_mv_teklif q join oyun.partiler pa on pa.id = q.parti_id join oyun.iller i on i.id = q.il_id
  join oyun.profiller g on g.id = q.teklif_eden join oyun.profiller h on h.id = q.hedef
  where q.hedef = u and q.durum = 'bekliyor' and q.son_tarih > t and h.parti_id = q.parti_id
    and oyun.liste_tamamlama_yetkili(q.teklif_eden, pa)
$f$;

-- Aynı tekliflerin Bildirimler'deki davet kartı biçimi
create or replace function oyun._ara_mv_tekliflerim(u uuid, t timestamptz) returns jsonb
language sql stable set search_path to '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('id', 950000000000 + (x->>'id')::bigint, 'kod', 'ara_mv_teklif', 'makam', 'parti',
      'unvan', format('%s milletvekili adaylığı teklifi (ara seçim) · %s %s', x->>'il_ad', x->'parti'->>'kisa', x->>'unvan'),
      'gonderen', x->>'gonderen',
      'metin', format('Kabul edersen %s ilinde partinin milletvekili adayı olursun; o ilde yaşaman gerekmez, ücret ödemezsin. Kabul etmezsen aday olmazsın.%s Son yanıt: %s',
        x->>'il_ad', case when x->>'gorev' is not null then format(' Dikkat: seçilirsen %s sona erer ve geri verilmez.', x->>'gorev') else '' end,
        oyun.tr_tarih_saat((x->>'son_tarih')::timestamptz)),
      'zaman', x->'zaman', 'son_tarih', x->'son_tarih')), '[]'::jsonb)
  from jsonb_array_elements(oyun.ara_mv_teklif_gelen(u, t)) x
$f$;

-- Genel Başkan masası: gönderilen teklifler
create or replace function oyun.ara_mv_teklif_masa(s oyun.secimler, a oyun.ara_mv_secim, p_parti bigint, t timestamptz) returns jsonb
language sql stable set search_path to '' as $f$
  select jsonb_build_object('acik', oyun.ara_mv_teklif_engel(s, a, t) is null, 'son', a.sira_bit,
    'liste', coalesce((select jsonb_agg(x.j order by x.bek desc, x.zaman desc) from (
      select q.zaman, (q.durum = 'bekliyor') bek, jsonb_build_object('id', q.id, 'il_id', q.il_id, 'il_ad', i.ad,
          'ad', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad), 'zaman', q.zaman,
          'durum', case when q.durum = 'bekliyor' and (h.parti_id is distinct from q.parti_id or q.son_tarih <= t) then 'gecersiz' else q.durum end) j
      from oyun.ara_mv_teklif q join oyun.iller i on i.id = q.il_id join oyun.profiller h on h.id = q.hedef
      where q.secim_id = s.id and q.parti_id = p_parti and q.durum <> 'geri'
      order by (q.durum = 'bekliyor') desc, q.zaman desc limit 100) x), '[]'::jsonb))
$f$;

-- Teklif gönderilebilecek üyeler (arama; en çok 40)
create or replace function public.ara_mv_teklif_adaylar(p_il integer, p_ara text default null) returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.secimler := oyun.ara_mv_aktif(); pa oyun.partiler;
  q text := lower(btrim(coalesce(p_ara, ''))); r jsonb;
begin
  select * into pa from oyun.partiler where id = p.parti_id;
  if pa.id is null or not oyun.liste_tamamlama_yetkili(p.id, pa) then
    raise exception 'Adaylık teklifini yalnız Genel Başkan (ya da seçim/teşkilat yetkili Genel Başkan Yardımcısı) gönderebilir.'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('kad', h.kad, 'ad', coalesce(nullif(btrim(h.ad_soyad), ''), h.kad),
           'il_ad', (select i.ad from oyun.iller i where i.id = h.il_id),
           'engel', oyun.ara_mv_teklif_uye_engel(h, s.id, p_il::smallint, t)) order by (h.il_id = p_il) desc nulls last, h.son_gorulme desc nulls last), '[]'::jsonb)
    into r
    from (select z.* from oyun.profiller z
           where z.parti_id = pa.id and not coalesce(z.yasakli, false) and not oyun.pasif_mi(z.son_gorulme, t)
             and not exists (select 1 from oyun.makamlar m where m.user_id = z.id and m.tur = 'mv' and m.bit is null)
             and not exists (select 1 from oyun.ara_mv_basvuru b where b.secim_id = s.id and b.user_id = z.id and b.durum = 'aktif')
             and not exists (select 1 from oyun.ara_mv_teklif k where k.secim_id = s.id and k.hedef = z.id and k.parti_id = pa.id and k.durum = 'bekliyor')
             and (q = '' or position(q in lower(coalesce(z.ad_soyad, ''))) > 0 or position(q in lower(z.kad)) > 0)
           order by (z.il_id = p_il) desc nulls last, z.son_gorulme desc nulls last limit 40) h;
  return r;
end $f$;

create or replace function public.ara_mv_teklif_et(p_il integer, p_kad text) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.secimler := oyun.ara_mv_aktif(); a oyun.ara_mv_secim;
  pa oyun.partiler; h oyun.profiller; il oyun.iller; e text; kota int; unvan text;
begin
  select * into pa from oyun.partiler where id = p.parti_id for update;
  if pa.id is null or not oyun.liste_tamamlama_yetkili(p.id, pa) then
    raise exception 'Adaylık teklifini yalnız Genel Başkan (ya da seçim/teşkilat yetkili Genel Başkan Yardımcısı) gönderebilir.'; end if;
  select * into a from oyun.ara_mv_secim where secim_id = s.id;
  e := oyun.ara_mv_teklif_engel(s, a, t);
  if e is not null then raise exception '%', e; end if;
  select * into il from oyun.iller where id = p_il;
  if il.id is null then raise exception 'İl seçmelisin.'; end if;
  kota := oyun.ara_mv_kota(il.id);
  if kota <= 0 then raise exception 'Bu ilde boş milletvekilliği yok.'; end if;
  select * into h from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_kad, '')));
  if h.id is null or coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if;
  if h.parti_id is distinct from pa.id then raise exception '% partinin üyesi değil.', oyun.gorunen_ad(h.id); end if;
  e := oyun.ara_mv_teklif_uye_engel(h, s.id, il.id, t);
  if e is not null then raise exception '%: %', oyun.gorunen_ad(h.id), e; end if;
  if exists (select 1 from oyun.ara_mv_teklif q where q.secim_id = s.id and q.hedef = h.id and q.parti_id = pa.id and q.durum = 'bekliyor') then
    raise exception '% için yanıt bekleyen bir teklifin var; önce onu geri al.', oyun.gorunen_ad(h.id); end if;
  if exists (select 1 from oyun.ara_mv_teklif q where q.secim_id = s.id and q.hedef = h.id and q.parti_id = pa.id and q.il_id = il.id and q.durum = 'ret') then
    raise exception '% bu il için teklifini reddetti; aynı ilden yeniden teklif gönderilemez.', oyun.gorunen_ad(h.id); end if;
  if (select count(*) from oyun.ara_mv_teklif q where q.secim_id = s.id and q.hedef = h.id and q.parti_id = pa.id) >= 3 then
    raise exception 'Bir üyeye aynı ara seçimde en çok 3 teklif gönderebilirsin.'; end if;
  if (select count(*) from oyun.ara_mv_teklif q join oyun.profiller x on x.id = q.hedef
       where q.secim_id = s.id and q.parti_id = pa.id and q.il_id = il.id and q.durum = 'bekliyor' and x.parti_id = pa.id) >= kota then
    raise exception '% ilinde yanıt bekleyen teklif sayısı boş sandalye sayısına (%) ulaştı. Yanıtları bekle ya da birini geri al.', il.ad, kota; end if;
  -- Üyenin eski partisinden kalan teklif
  update oyun.ara_mv_teklif set durum = 'gecersiz', yanit_at = t where secim_id = s.id and hedef = h.id and durum = 'bekliyor';
  insert into oyun.ara_mv_teklif(secim_id, parti_id, il_id, hedef, teklif_eden, zaman, son_tarih)
  values (s.id, pa.id, il.id, h.id, p.id, t, a.sira_bit);
  unvan := case when p.id = pa.gb then 'Genel Başkanı' when p.id is not distinct from pa.gb_vekil then 'Genel Başkan Vekili' else 'Genel Başkan Yardımcısı' end;
  perform oyun.bildir(h.id, format('%s %s (%s) sana %s milletvekili adaylığı teklif etti (ara seçim). Kabul edersen aday olursun; o ilde yaşaman gerekmez, ücret ödemezsin. Bildirimler ekranının en üstündeki karttan kabul et ya da reddet. Son yanıt: %s.',
    pa.kisa, unvan, oyun.gorunen_ad(p.id), il.ad, oyun.tr_tarih_saat(a.sira_bit)), t);
  if pa.gb is not null and pa.gb <> p.id then
    perform oyun.bildir(pa.gb, format('%s (%s), %s milletvekili adaylığı için %s adlı üyeye teklif gönderdi.', oyun.gorunen_ad(p.id), unvan, il.ad, oyun.gorunen_ad(h.id)), t);
    perform oyun.parti_yetki_log(pa.id, p.id, 'secim', 'ara_mv_teklif', null, format('%s → %s', il.ad, h.kad));
    perform oyun.ara_mv_teklif_tazele(pa.gb);
  end if;
  perform oyun.ara_mv_teklif_tazele(h.id);
  return public.ara_mv_durum();
end $f$;

create or replace function public.ara_mv_teklif_geri(p_id bigint) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); q oyun.ara_mv_teklif; pa oyun.partiler;
begin
  select * into q from oyun.ara_mv_teklif where id = p_id for update;
  select * into pa from oyun.partiler where id = q.parti_id;
  if q.id is null or p.parti_id is distinct from q.parti_id or not oyun.liste_tamamlama_yetkili(p.id, pa) then
    raise exception 'Bu teklifi geri alma yetkin yok.'; end if;
  if q.durum <> 'bekliyor' then raise exception 'Bu teklif zaten yanıtlanmış ya da geri alınmış.'; end if;
  update oyun.ara_mv_teklif set durum = 'geri', yanit_at = t where id = q.id;
  perform oyun.bildir(q.hedef, format('%s milletvekili adaylığı teklifi (ara seçim) geri alındı.', (select ad from oyun.iller where id = q.il_id)), t);
  perform oyun.ara_mv_teklif_tazele(q.hedef);
  return public.ara_mv_durum();
end $f$;

create or replace function oyun._ara_mv_teklif_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); q oyun.ara_mv_teklif; s oyun.secimler; a oyun.ara_mv_secim;
  pa oyun.partiler; il text; e text; g text; v_disi boolean; v_sira int; u uuid;
begin
  select * into q from oyun.ara_mv_teklif where id = p_id;
  if p.id is null or q.id is null or q.hedef is distinct from p.id then raise exception 'Bu teklifi yanıtlama yetkin yok.'; end if;
  -- Kilit sırası kesinleştirme ile aynı: seçim, ara seçim, kişi, teklif
  select * into s from oyun.secimler where id = q.secim_id for share;
  select * into a from oyun.ara_mv_secim where secim_id = q.secim_id for share;
  select * into p from oyun.profiller where id = p.id for update;
  select * into q from oyun.ara_mv_teklif where id = p_id for update;
  if q.durum <> 'bekliyor' then raise exception 'Bu teklif geri alınmış ya da zaten yanıtlanmış.'; end if;
  select * into pa from oyun.partiler where id = q.parti_id;
  select ad into il from oyun.iller where id = q.il_id;
  if p_kabul is not true then
    update oyun.ara_mv_teklif set durum = 'ret', yanit_at = t where id = q.id;
  else
    if oyun.ara_mv_teklif_engel(s, a, t) is not null or t >= q.son_tarih then raise exception 'Teklifin süresi doldu.'; end if;
    if p.parti_id is distinct from q.parti_id or not oyun.liste_tamamlama_yetkili(q.teklif_eden, pa) then
      raise exception 'Adaylık teklifi artık geçerli değil.'; end if;
    if exists (select 1 from oyun.ara_mv_basvuru b where b.secim_id = s.id and b.user_id = p.id and b.durum = 'aktif') then
      raise exception 'Bu ara seçimde zaten başvurun var.'; end if;
    e := oyun.ara_mv_uygunluk(p, q.il_id, t);
    if e is not null then raise exception '%', e; end if;
    v_disi := oyun.ara_mv_parti_yontem(s.id, q.parti_id) = 'onsecim' and t >= a.onsecim_bas;
    if exists (select 1 from oyun.ara_mv_sira_karar k where k.secim_id = s.id and k.parti_id = q.parti_id and k.il_id = q.il_id)
       or (v_disi and a.duyuru ? 'on_sonuc') then
      select coalesce(max(b.sira), 0) + 1 into v_sira from oyun.ara_mv_basvuru b
       where b.secim_id = s.id and b.parti_id = q.parti_id and b.il_id = q.il_id and b.durum = 'aktif';
    end if;
    update oyun.ara_mv_teklif set durum = 'kabul', yanit_at = t where id = q.id;
    insert into oyun.ara_mv_basvuru(secim_id, user_id, parti_id, il_id, basvuru_at, ucret, sira, on_disi)
    values (s.id, p.id, q.parti_id, q.il_id, t, 0, v_sira, v_disi)
    on conflict (secim_id, user_id) do update
      set parti_id = excluded.parti_id, il_id = excluded.il_id, basvuru_at = excluded.basvuru_at, durum = 'aktif', neden = null,
          sira = excluded.sira, on_disi = excluded.on_disi, on_oy = null, on_sira = null;
    g := oyun.ara_mv_gorev_uyari(p.id);
    perform oyun.bildir(p.id, format('Teklifi kabul ettin: %s ilinde %s milletvekili aday adayısın (ara seçim). %s Listeler %s''de kesinleşir; vazgeçersen Ara Seçim ekranından çekilebilirsin.%s',
      il, pa.kisa,
      case when oyun.ara_mv_parti_yontem(s.id, q.parti_id) = 'onsecim' and not v_disi then 'Sırayı parti üyeleri ön seçimde oylar.'
           when v_disi then 'Ön seçim sırasının altına eklendin; sırayı Genel Başkan değiştirebilir.' else 'Sırayı Genel Başkan belirler.' end,
      oyun.tr_tarih_saat(a.sira_bit),
      case when g is not null then format(' Dikkat: seçilirsen %s sona erer ve geri verilmez.', g) else '' end), t);
    perform oyun.olay('secim', format('%s, ara seçimde %s milletvekilliği için %s adaylık teklifini kabul etti.', p.kad, il, pa.kisa), q.il_id, q.parti_id, t);
  end if;
  for u in select distinct x from unnest(array[pa.gb, q.teklif_eden]) x where x is not null and x <> p.id loop
    perform oyun.bildir(u, format(case when p_kabul is true then '%s teklifi kabul etti: %s milletvekili adaylığı için listene eklendi (ara seçim).'
      else '%s, %s milletvekili adaylığı teklifini reddetti (ara seçim).' end, oyun.gorunen_ad(p.id), il), t);
    perform oyun.ara_mv_teklif_tazele(u);
  end loop;
  return jsonb_build_object('durum', case when p_kabul is true then 'kabul' else 'ret' end, 'id', p_id);
end $f$;

create or replace function public.ara_mv_teklif_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $f$
begin
  perform oyun._ara_mv_teklif_yanit(p_id, p_kabul);
  return public.ara_mv_durum();
end $f$;

revoke all on function oyun.ara_mv_teklif_engel(oyun.secimler, oyun.ara_mv_secim, timestamptz), oyun.ara_mv_teklif_uye_engel(oyun.profiller, bigint, smallint, timestamptz),
  oyun.ara_mv_teklif_dusur(), oyun.ara_mv_teklif_tazele(uuid), oyun.ara_mv_teklif_gelen(uuid, timestamptz), oyun._ara_mv_tekliflerim(uuid, timestamptz),
  oyun.ara_mv_teklif_masa(oyun.secimler, oyun.ara_mv_secim, bigint, timestamptz), oyun._ara_mv_teklif_yanit(bigint, boolean) from public, anon, authenticated;
revoke all on function public.ara_mv_teklif_adaylar(integer, text), public.ara_mv_teklif_et(integer, text), public.ara_mv_teklif_geri(bigint),
  public.ara_mv_teklif_yanit(bigint, boolean) from public, anon;
grant execute on function public.ara_mv_teklif_adaylar(integer, text), public.ara_mv_teklif_et(integer, text), public.ara_mv_teklif_geri(bigint),
  public.ara_mv_teklif_yanit(bigint, boolean) to authenticated, service_role;

-- Var olan işlevlere yerinde yama
do $yama$
declare r record; d text; y text;
begin
  for r in select * from (values
    ('public.ara_mv_on_oy(bigint[])', $a$b.il_id = p.il_id and b.durum = 'aktif'$a$, $a$b.il_id = p.il_id and not b.on_disi and b.durum = 'aktif'$a$),
    ('oyun.ara_mv_on_durum(oyun.profiller, oyun.secimler, oyun.ara_mv_secim, timestamptz)', $a$b.il_id = p.il_id and b.durum = 'aktif'$a$, $a$b.il_id = p.il_id and not b.on_disi and b.durum = 'aktif'$a$),
    ('oyun.ara_mv_on_engel(oyun.profiller, oyun.secimler, oyun.ara_mv_secim)', $a$b.il_id = p.il_id and b.durum = 'aktif'$a$, $a$b.il_id = p.il_id and not b.on_disi and b.durum = 'aktif'$a$),
    ('oyun.ara_mv_on_sonuclandir(bigint)', $a$b.durum = 'aktif' and b.parti_id is not null and oyun$a$, $a$b.durum = 'aktif' and not b.on_disi and b.parti_id is not null and oyun$a$),
    ('oyun.ara_mv_durum_asil()', $a$'yontem', oyun.ara_mv_parti_yontem(s.id, pa.id),$a$, $a$'yontem', oyun.ara_mv_parti_yontem(s.id, pa.id), 'teklif', oyun.ara_mv_teklif_masa(s, a, pa.id, t) /*on_disi*/,$a$),
    ('oyun.ara_mv_durum_asil()', $a$      'basvuru', case when b.id is not null then jsonb_build_object('id', b.id,$a$,
       $a$      'teklifler', oyun.ara_mv_teklif_gelen(p.id, t),
      'basvuru', case when b.id is not null then jsonb_build_object('id', b.id, 'on_disi', b.on_disi,$a$),
    ('oyun.resmi_kabul_davetlerim_asil()', $a$'gelen', oyun._bel_tekliflerim(p.id, t) ||$a$, $a$'gelen', oyun._ara_mv_tekliflerim(p.id, t) || oyun._bel_tekliflerim(p.id, t) ||$a$),
    ('public.resmi_kabul_yanit(bigint, boolean)', $a$  IF p_id > 900000000000 THEN$a$, $a$  IF p_id > 950000000000 THEN RETURN oyun._ara_mv_teklif_yanit(p_id - 950000000000, p_kabul); END IF;
  IF p_id > 900000000000 THEN$a$)
  ) v(f, eski, yeni) loop
    d := pg_get_functiondef(r.f::regprocedure);
    continue when position(r.yeni in d) > 0;
    y := replace(d, r.eski, r.yeni);
    if y = d then raise exception '% yamalanamadı', r.f; end if;
    execute y;
  end loop;
end $yama$;
