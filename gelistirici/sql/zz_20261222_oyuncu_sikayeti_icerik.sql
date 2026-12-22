-- 22.12.2026 (Ercan'ın ekran görüntüsü: "içerik gözükmüyor, ne olduğunu anlamıyorum"): oyuncu kartından yapılan şikâyetler.
-- Hata 1: oyuncu şikâyeti (tur='oyuncu') bir mesaja bağlı değil; açıklama da istenmiyordu → Şikâyet masasında kart BOŞ görünüyordu.
-- Hata 2: UNIQUE (sikayetci, tur, kayit_id) + kayit_id=0 → bir oyuncu ömrü boyunca YALNIZ BİR oyuncu şikâyeti gönderebiliyordu;
--         sonrakiler "alındı" denip sessizce kayboluyordu.
-- Şimdi: şikâyet açıklama taşır; masada açıklama + şikâyet edilenin şikâyetten önceki son mesajları görünür.
-- Şikâyet edenin adı ve aralarındaki özel mesajlar yalnız KURUCUYA görünür (yonetici olup moderatorler kaydı olmayan).
alter table oyun.sikayetler add column if not exists aciklama text;
alter table oyun.sikayetler drop constraint if exists sikayetler_sikayetci_tur_kayit_id_key;
create unique index if not exists sikayetler_icerik_tek on oyun.sikayetler (sikayetci, tur, kayit_id) where tur <> 'oyuncu';
create index if not exists sikayetler_oyuncu_acik on oyun.sikayetler (sikayetci, hedef_user) where tur = 'oyuncu';

create or replace function oyun.sikayet_oyuncu_dosya(p_bakan oyun.profiller, p_hedef uuid, p_durum text)
 returns text language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $f$
declare
  kurucu boolean := coalesce(p_bakan.yonetici, false) and not exists (select 1 from oyun.moderatorler b where b.user_id = p_bakan.id);
  sonuc text; parca text; son timestamptz;
begin
  select max(s.zaman), string_agg(
      case when kurucu then 'Şikâyet eden: ' || coalesce(oyun.kad(s.sikayetci), '—') || E'\n' else '' end
      || 'Açıklama: ' || coalesce(nullif(btrim(s.aciklama), ''), 'yazılmamış'), E'\n' order by s.zaman desc)
    into son, sonuc
    from (select * from oyun.sikayetler z where z.tur = 'oyuncu' and z.hedef_user = p_hedef and z.durum = p_durum order by z.zaman desc limit 5) s;
  if sonuc is null then return null; end if;

  if kurucu then
    select string_agg('• ' || to_char(q.zaman at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || ' → ' || coalesce(oyun.kad(q.alici), '—') || ': ' || left(q.metin, 200), E'\n' order by q.zaman)
      into parca
      from (select o.zaman, o.alici, o.metin from oyun.ozel o
             where o.gonderen = p_hedef and o.herkesten_sildi is null and o.zaman <= son and o.zaman > son - interval '7 days'
               and o.alici in (select z.sikayetci from oyun.sikayetler z where z.tur = 'oyuncu' and z.hedef_user = p_hedef and z.durum = p_durum)
             order by o.id desc limit 10) q;
    if parca is not null then sonuc := sonuc || E'\n\nŞikâyet edene yazdığı son özel mesajlar:\n' || parca; end if;
  end if;

  select string_agg('• ' || to_char(q.zaman at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || ' ' || oyun.kanal_etiket(q.kanal) || ': ' || left(q.metin, 200), E'\n' order by q.zaman)
    into parca
    from (select m.zaman, m.kanal, m.metin from oyun.mesajlar m
           where m.user_id = p_hedef and m.zaman <= son and m.zaman > son - interval '24 hours'
             and not coalesce(m.gorevli, false) and not coalesce(m.otomatik, false) and m.sahip_sildi is null
             and (kurucu or split_part(m.kanal, ':', 1) in ('genel', 'il', 'meclis'))
           order by m.zaman desc limit 8) q;
  sonuc := sonuc || E'\n\nŞikâyetten önceki 24 saatte sohbet mesajları:\n' || coalesce(parca, 'yok');

  select string_agg('• ' || to_char(q.zaman at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || ': ' || left(q.metin, 200), E'\n' order by q.zaman)
    into parca
    from (select a.zaman, a.metin from oyun.akis a where a.user_id = p_hedef and a.zaman <= son and a.zaman > son - interval '24 hours'
           order by a.zaman desc limit 4) q;
  if parca is not null then sonuc := sonuc || E'\n\nKürsü paylaşımları:\n' || parca; end if;
  return sonuc;
end $f$;
revoke all on function oyun.sikayet_oyuncu_dosya(oyun.profiller, uuid, text) from public, anon, authenticated;

do $yama$
declare d text; y text;
begin
  -- 1) Şikâyet masası listesi
  d := pg_get_functiondef('public.admin_sikayetler(text)'::regprocedure);
  if position('sikayet_oyuncu_dosya' in d) = 0 then
    y := replace(d, $x$|| '] ' || case s.tur when 'mesaj' then$x$, $x$|| '] ' || case s.tur when 'oyuncu' then oyun.sikayet_oyuncu_dosya(p, s.hedef_user, p_durum) when 'mesaj' then$x$);
    if y = d then raise exception 'admin_sikayetler çapası yok'; end if;
    execute y;
  end if;
  -- 2) Karar günlüğü, engel talebi kanıtı ve susturma bildirimi
  d := pg_get_functiondef('public.admin_sikayet_karar(text,bigint,text,text)'::regprocedure);
  if position('OYUNCU_SIKAYET_ACIKLAMA' in d) = 0 then
    y := replace(d, $x$|| '] ' || (case p_tur when 'mesaj'$x$,
      $x$|| '] ' || (case p_tur when 'oyuncu' /*OYUNCU_SIKAYET_ACIKLAMA*/ then coalesce((select left(string_agg(s.neden || coalesce(': ' || nullif(btrim(s.aciklama), ''), ''), ' | '), 600) from oyun.sikayetler s where s.tur = 'oyuncu' and s.hedef_user = h.id and s.durum = 'yeni'), 'açıklama yok') when 'mesaj'$x$);
    if y = d then raise exception 'karar çapası 1 yok'; end if; d := y;
    y := replace(d, $x$|| coalesce((case p_tur when 'mesaj'$x$,
      $x$|| coalesce((case p_tur when 'oyuncu' then (select left(string_agg(s.neden || coalesce(': ' || nullif(btrim(s.aciklama), ''), ''), ' | '), 500) from oyun.sikayetler s where s.tur = 'oyuncu' and s.hedef_user = h.id and s.durum = 'yeni') when 'mesaj'$x$);
    if y = d then raise exception 'karar çapası 2 yok'; end if; d := y;
    y := replace(d, $x$format('Topluluk kurallarını ihlal eden bir içeriğin kaldırıldı ve %s tarihine kadar sohbette susturuldun.',$x$,
      $x$format(case when p_tur = 'oyuncu' then 'Hakkındaki şikâyet incelendi; topluluk kurallarına aykırı davranış nedeniyle %s tarihine kadar sohbette susturuldun.' else 'Topluluk kurallarını ihlal eden bir içeriğin kaldırıldı ve %s tarihine kadar sohbette susturuldun.' end,$x$);
    if y = d then raise exception 'karar çapası 3 yok'; end if;
    execute y;
  end if;
  -- 3) Şikâyet gönderme: isteğe bağlı 5. parametre (eski uygulama 4 parametreyle çalışmayı sürdürür)
  if to_regprocedure('public.sikayet_et(text,bigint,text,text)') is not null then
    d := pg_get_functiondef('public.sikayet_et(text,bigint,text,text)'::regprocedure);
    y := replace(d, 'p_kad text, p_neden text)', 'p_kad text, p_neden text, p_aciklama text default null)');
    if y = d then raise exception 'sikayet_et çapası 1 yok'; end if; d := y;
    y := replace(d, $x$  insert into oyun.sikayetler(sikayetci, hedef_user, tur, kayit_id, neden, zaman)
  values (p.id, hedef, p_tur, coalesce(p_id, 0), p_neden, t) on conflict do nothing;$x$,
$x$  if p_tur = 'oyuncu' then /*OYUNCU_SIKAYET_TEKRAR*/
    if exists (select 1 from oyun.sikayetler s where s.sikayetci = p.id and s.tur = 'oyuncu' and s.hedef_user = hedef and s.durum = 'yeni') then
      raise exception 'Bu oyuncu hakkındaki şikâyetin zaten inceleniyor. Sonuçlanınca yeniden şikâyet edebilirsin.';
    end if;
    if (select count(*) from oyun.sikayetler s where s.sikayetci = p.id and s.tur = 'oyuncu' and s.zaman > t - interval '24 hours') >= 10 then
      raise exception 'Bir günde en çok 10 oyuncu şikâyet edebilirsin.';
    end if;
  end if;
  insert into oyun.sikayetler(sikayetci, hedef_user, tur, kayit_id, neden, zaman, aciklama)
  values (p.id, hedef, p_tur, coalesce(p_id, 0), p_neden, t, nullif(left(btrim(p_aciklama), 1000), '')) on conflict do nothing;$x$);
    if y = d then raise exception 'sikayet_et çapası 2 yok'; end if;
    drop function public.sikayet_et(text, bigint, text, text);
    execute y;
    revoke all on function public.sikayet_et(text, bigint, text, text, text) from public, anon;
    grant execute on function public.sikayet_et(text, bigint, text, text, text) to authenticated, service_role;
  end if;
end $yama$;
