-- =====================================================================
--  02.12.2026 · MECLİS KANUN TEKLİFİ KOTASI VE MÜKERRER TEKLİF ENGELİ
--  (Ercan: "Meclise çok fazla kanun teklifi geliyor, aynı teklif defalarca gelmesin")
--  Canlıda 'kanun_teklif_kota_ve_mukerrer' adıyla uygulandı. Bütün teklif yolları
--  (kanun_teklif, ozel_yasa_teklif, ekonomi_yasa_teklif, eko_vergi_kanun_teklif,
--  ekonomi_kanun_teklif, ozel_kanun_teklif) oyun.kanunlar'a yazdığı için kural tek
--  BEFORE INSERT tetikleyicisindedir.
--   1) Aynı konuda (aynı etki: KDV, baraj, asgari ücret, dokunulmazlık… ya da
--      serbest tekliflerde normalize başlık) Meclis'te görüşülen teklif varken
--      ikinci teklif verilemez.
--   2) Reddedilen/düşen birebir aynı teklif 7 gün geçmeden yeniden verilemez.
--   3) Vekil son teklifinden 48 saat sonra yeni teklif verebilir.
--   4) Parti kotası: aynı anda gündemde en çok max(2, ceil(sandalye/20)) teklif;
--      bağımsızlar toplam 3.
--   5) Meclis gündem tavanı 40. Bütçe (CB sunar) 3-5'ten muaf.
--  Uygulama anında gündemdeki 108 mükerrer teklif her konudaki ilk teklifle
--  birleştirildi (geri_cekildi, sonuc_metin 'Mükerrer teklif — …'); bu kayıtlar
--  48 saat beklemesini başlatmaz. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

create or replace function oyun.kanun_baslik_norm(p text) returns text
language sql immutable set search_path to '' as $$
  with a as (
    select translate(lower(replace(replace(coalesce(p,''),'I','ı'),'İ','i')),
                     'çğıöşüâîûéáó','cgiosuaiueao') s
  ), b as (
    select regexp_replace(s, '\m(kanun|kanunu|kanunun|kanunda|teklif|teklifi|tbmm|baskanligina|hakkinda|iliskin|dair|yasa|yasasi|tasarisi|duzenleme|duzenlemesi|duzenlenmesi|ile|ve|ilgili|degisiklik|yapilmasi)\M','','g') s from a
  )
  select coalesce(nullif(regexp_replace(b.s,'[^a-z0-9]','','g'),''), regexp_replace(a.s,'[^a-z0-9]','','g'))
  from a,b
$$;

create or replace function oyun.kanun_konu(p_tur text, p_baslik text, v jsonb) returns text
language sql immutable set search_path to '' as $$
  select case
    when p_tur='butce' then 'butce'
    when p_tur='secim' then 'secim:baraj'
    when p_tur='iptal' then 'iptal:'||coalesce(v->>'kararname_id','')
    when p_tur='duzenleme' then 'duz:'||coalesce(v->>'kod','')
    when p_tur='anayasa' then 'anayasa:'||coalesce(v->>'madde','')||':'||coalesce(v->>'kod','')
    when v ? 'ozel_yasa' then 'ozel:'||(v->>'ozel_yasa')
    when v ? 'ekonomi_yasa' then 'eko:'||(v->>'ekonomi_yasa')
    when v->>'ozel_tur'='sirket_vergisi' then 'vergi:'||coalesce(v->>'kod','')
    when v->>'ozel_tur'='vergi' or v->>'eylem'='vergi' then 'vergi:gelir'
    when v->>'ozel_tur'='borc_affi' or v->>'eylem'='borc_affi' then 'borc_affi'
    else 'baslik:'||oyun.kanun_baslik_norm(p_baslik)
  end
$$;

create or replace function oyun.kanun_deger(v jsonb) returns text
language sql immutable set search_path to '' as $$
  select coalesce(v->>'deger', v->>'oran', v->>'baraj', v->>'islem', '')
$$;

create or replace function oyun.kanun_teklif_denetim() returns trigger
language plpgsql set search_path to '' as $$
declare
  konu text := oyun.kanun_konu(new.tur,new.baslik,new.veri);
  ex record; koltuk int; kota int; acik int;
  acik_durum text[] := array['gorusmede','oylamada','cb_onayinda','israr','halkoylamasinda'];
begin
  if new.teklif_eden is null then return new; end if;

  select k.id, coalesce(k.no,k.id) no, k.baslik into ex from oyun.kanunlar k
   where k.durum = any(acik_durum) and oyun.kanun_konu(k.tur,k.baslik,k.veri)=konu
   order by k.id limit 1;
  if ex.id is not null then
    raise exception 'Bu konuda Meclis''te zaten görüşülen bir teklif var: #% "%". Aynı konuda ikinci teklif verilemez; o teklifi destekleyebilir veya oylamada değişikliğini savunabilirsin.', ex.no, ex.baslik;
  end if;

  select coalesce(k.no,k.id) no, k.baslik, k.sonuc_at into ex from oyun.kanunlar k
   where k.durum in ('ret','dustu','kaduk','aym_iptal')
     and coalesce(k.sonuc_at,k.oy_bit) > new.teklif_at - interval '7 days'
     and oyun.kanun_konu(k.tur,k.baslik,k.veri)=konu
     and oyun.kanun_deger(k.veri)=oyun.kanun_deger(new.veri)
   order by k.id desc limit 1;
  if ex.no is not null then
    raise exception 'Aynı içerikteki teklif (#% "%") yakın zamanda reddedildi/düştü. Birebir aynı teklif 7 gün geçmeden yeniden verilemez.', ex.no, ex.baslik;
  end if;

  if new.tur='butce' then return new; end if;

  select coalesce(k.no,k.id) no, k.teklif_at into ex from oyun.kanunlar k
   where k.teklif_eden=new.teklif_eden and k.teklif_at > new.teklif_at - interval '48 hours'
     and coalesce(k.sonuc_metin,'') not like 'Mükerrer teklif%'
   order by k.teklif_at desc limit 1;
  if ex.no is not null then
    raise exception 'Son kanun teklifinden 48 saat geçmeden yeni teklif veremezsin. Yeni teklif: % sonrası.',
      to_char((ex.teklif_at + interval '48 hours') at time zone 'Europe/Istanbul','DD.MM HH24:MI');
  end if;

  if new.teklif_parti is not null then
    select count(*) into koltuk from oyun.makamlar m join oyun.profiller p on p.id=m.user_id
     where m.tur='mv' and m.bit is null and p.parti_id=new.teklif_parti;
    kota := greatest(2, ceil(koltuk/20.0)::int);
    select count(*) into acik from oyun.kanunlar k
     where k.teklif_parti=new.teklif_parti and k.durum = any(acik_durum) and k.tur<>'butce';
    if acik >= kota then
      raise exception 'Partinin Meclis gündemindeki teklif kotası dolu (% / %). Partinin bir teklifi sonuçlanınca yeni teklif verilebilir.', acik, kota;
    end if;
  else
    select count(*) into acik from oyun.kanunlar k
     where k.teklif_parti is null and k.durum = any(acik_durum) and k.tur<>'butce';
    if acik >= 3 then
      raise exception 'Bağımsız milletvekillerinin gündem kotası dolu (% / 3). Bir bağımsız teklif sonuçlanınca yeni teklif verilebilir.', acik;
    end if;
  end if;

  select count(*) into acik from oyun.kanunlar k where k.durum = any(acik_durum) and k.tur<>'butce';
  if acik >= 40 then
    raise exception 'Meclis gündemi dolu (% teklif görüşülüyor). Teklifler sonuçlandıkça yeni teklif verilebilir.', acik;
  end if;

  return new;
end $$;

drop trigger if exists kanun_teklif_denetim on oyun.kanunlar;
create trigger kanun_teklif_denetim before insert on oyun.kanunlar
  for each row execute function oyun.kanun_teklif_denetim();
