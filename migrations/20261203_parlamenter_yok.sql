-- 03.12.2026 — Oyunda parlamenter sistem YOKTUR (Ercan).
-- Hükümet sistemi Cumhurbaşkanlığı sistemidir, değiştirilemez.
-- 1) Parlamenter sistemle ilgili kanun/anayasa teklifi verilemez.
-- 2) Meclis'teki #154 "Parlementer sisteme geçiş" teklifi gündemden kaldırılır (durum = dustu), teklif sahibine bildirim gider.
-- Canlıya uygulandı 03.12.2026 (Ercan: "Uygula"), migration parlamenter_yok_20261203.

create or replace function oyun.kanun_parlamenter_engel()
returns trigger language plpgsql set search_path to '' as $f$
declare t text;
begin
  if new.teklif_eden is null then return new; end if;
  t := lower(coalesce(new.baslik,'')||' '||coalesce(new.metin,''));
  if t ~ 'parl[aeâ]m[aeâ]nt[ae]r\s*(sistem|rejim|düzen|yönetim|hükümet)'
     or t ~ 'güçlendirilmiş\s*parl' or t ~ 'başbakanlık\s*(sistem|makam)' then
    raise exception 'Oyunda hükümet sistemi Cumhurbaşkanlığı sistemidir ve değiştirilemez. Parlamenter sistemle ilgili kanun ya da anayasa teklifi verilemez.';
  end if;
  return new;
end $f$;

drop trigger if exists kanun_parlamenter_engel on oyun.kanunlar;
create trigger kanun_parlamenter_engel before insert on oyun.kanunlar
  for each row execute function oyun.kanun_parlamenter_engel();

update oyun.anayasa set aciklama = 'Cumhurbaşkanlığı hükümet sistemi sabittir; oyunda parlamenter sistem yoktur.'
 where kod = 'hukumet_sistemi';

update oyun.kanunlar set durum = 'dustu', sonuc_at = now(),
  sonuc_metin = 'Yönetim kararıyla gündemden kaldırıldı: oyunda parlamenter sistem yoktur, hükümet sistemi Cumhurbaşkanlığı sistemidir ve değiştirilemez.'
 where id = 154 and durum in ('gorusmede','oylamada');

select oyun.bildir(teklif_eden, '"Parlementer sisteme geçiş" başlıklı anayasa teklifin yönetim kararıyla gündemden kaldırıldı. Oyunda parlamenter sistem yoktur; hükümet sistemi Cumhurbaşkanlığı sistemidir ve değiştirilemez.', now())
  from oyun.kanunlar where id = 154 and durum = 'dustu';
