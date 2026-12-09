-- =====================================================================
--  09.12.2026 · 2026.12.09-19  PARTİ DEĞİŞTİRENE ESKİ PARTİSİNİN BİLDİRİMİ GİTMESİN (herkes için)
--  İstek (Ercan): "Herkes için geçerli olsun, kendi partisi dışında bildirim gitmesin."
--
--  Tarama: parti adına bildirim alan görevlerin hepsi (GBY, GBY yetkileri, il başkanlığı/yönetimi, kollar, teşkilat görevi,
--  disiplin kurulu, grup başkanlığı, gölge kabine, genel başkanlık) parti değişince zaten düşüyor. İki istisna vardı:
--    · parti_sozcu — ayrılan oyuncu eski partisinin sözcüsü olarak kalıyordu (canlıda 1 kayıt);
--    · musahit — açık seçimde eski partisinin müşahidi olarak kalıyordu (canlıda 1 kayıt).
--  Görevdeki milletvekillerinin parti bildirimleri 2026.12.09-18 ile güncel partiye bağlandı.
--  Bu yama: parti değişince (ayrılma, geçiş, ihraç, kapanma) bu iki görev de düşer; mevcut eski kayıtlar bir kez temizlenir.
--  Kural (yeni kod için): partiye özel bildirim alıcısı her zaman profiller.parti_id ile seçilir.
-- =====================================================================

create or replace function oyun.parti_degisim_gorev_tg() returns trigger
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi();
begin
  if new.parti_id is not distinct from old.parti_id then return null; end if;
  delete from oyun.parti_sozcu where user_id = new.id and parti_id is distinct from new.parti_id;
  update oyun.musahit x set iptal_at = t
   where x.user_id = new.id and x.iptal_at is null and x.parti_id is distinct from new.parti_id
     and exists (select 1 from oyun.secimler s where s.id = x.secim_id and s.durum not in ('tamam', 'iptal', 'sonuclandi'));
  return null;
end $$;

drop trigger if exists parti_degisim_gorev on oyun.profiller;
create trigger parti_degisim_gorev after update of parti_id on oyun.profiller
  for each row when (old.parti_id is distinct from new.parti_id) execute function oyun.parti_degisim_gorev_tg();

-- Bir kerelik temizlik: partisinden ayrılmış oyuncuların kalan sözcülük ve açık seçim müşahitliği
delete from oyun.parti_sozcu x using oyun.profiller p where p.id = x.user_id and x.parti_id is distinct from p.parti_id;
update oyun.musahit x set iptal_at = oyun.simdi() from oyun.profiller p
 where p.id = x.user_id and x.iptal_at is null and x.parti_id is distinct from p.parti_id
   and exists (select 1 from oyun.secimler s where s.id = x.secim_id and s.durum not in ('tamam', 'iptal', 'sonuclandi'));
