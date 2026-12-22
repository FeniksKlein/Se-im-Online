-- 22.12.2026 · OTOMATİK SOHBET MESAJI MODERATÖR KODUYLA GÖRÜNMEZ (Ercan: "Bu mesajı mesela G4 yazmadı… buna bir düzenleme yap")
--  Sorun: otomatik mesajlar (hoş geldin, Rehber, seçim nabzı, günün özeti) "ilk yönetici" adına yazılıyordu; 18.12'de baş
--  moderatörlere yönetici yetkisi verilince sıralama eşitliğinden bazen G-03 / G-04 / G-12 seçiliyordu.
--  Çözüm: oyun.mesajlar.otomatik işareti. İşaretli mesajın imzası her yerde "Otomatik Mesaj"; kimsenin "kendi mesajı" sayılmaz,
--  moderatörün yazma hız sınırına girmez. Yazan hesap da artık her zaman kurucu (moderatör tablosunda olmayan yönetici).
--  Moderatörün kendi yazdığı / hazır metinle gönderdiği uyarılar G-kodunu korur. Dosya tekrar çalıştırılabilir.

alter table oyun.mesajlar add column if not exists otomatik boolean not null default false;

do $yama$
declare
  y record; d text; n int;
begin
  for y in select * from (values
    ('oyun.canlilik_mesaj(text,text)', 'zaman, gorevli)', 'zaman, gorevli, otomatik)', 1),
    ('oyun.canlilik_mesaj(text,text)', 'oyun.simdi(), true);', 'oyun.simdi(), true, true);', 1),
    ('oyun.canlilik_mesaj(text,text)', 'order by olusturma limit 1', 'order by exists (select 1 from oyun.moderatorler mo where mo.user_id = profiller.id), olusturma, id limit 1', 1),
    ('oyun.yo_soru_tg()', 'zaman, gorevli, yanit_id)', 'zaman, gorevli, otomatik, yanit_id)', 1),
    ('oyun.yo_soru_tg()', 'oyun.simdi(), true, new.id)', 'oyun.simdi(), true, true, new.id)', 1),
    ('oyun.yo_soru_tg()', 'order by x.olusturma limit 1', 'order by exists (select 1 from oyun.moderatorler mo where mo.user_id = x.id), x.olusturma, x.id limit 1', 1),
    ('oyun.genel_anket_tick()', 'order by p.olusturma limit 1', 'order by exists (select 1 from oyun.moderatorler mo where mo.user_id = p.id), p.olusturma, p.id limit 1', 1),
    ('public.sokak_org_baslat(integer,text,text,text,bigint,bigint)', 'metin,gorevli,zaman) values(''genel'',yonetim,bmetin,true,t)', 'metin,gorevli,otomatik,zaman) values(''genel'',yonetim,bmetin,true,true,t)', 1),
    ('public.mod_sohbet_yaz(text,text)', 'x.user_id = p.id and x.gorevli and', 'x.user_id = p.id and x.gorevli and not x.otomatik and', 2),
    ('public.sohbet_oku(text,bigint,bigint)', 'case when x.gorevli then oyun.mod_imza(pr)', 'case when x.otomatik then ''Otomatik Mesaj'' when x.gorevli then oyun.mod_imza(pr)', 2),
    ('public.sohbet_oku(text,bigint,bigint)', '''benim'', x.user_id = p.id,', '''benim'', x.user_id = p.id and not x.otomatik, ''otomatik'', x.otomatik,', 2),
    ('public.mod_sohbet_nobeti(text,boolean,bigint,integer)', 'case when x.gorevli then oyun.mod_imza(pr)', 'case when x.otomatik then ''Otomatik Mesaj'' when x.gorevli then oyun.mod_imza(pr)', 1),
    ('oyun.sohbet_ozet_asil()', 'case when m.gorevli then oyun.mod_imza(pr)', 'case when m.otomatik then ''Otomatik Mesaj'' when m.gorevli then oyun.mod_imza(pr)', 2),
    ('oyun.sohbet_sabit_liste(text)', 'case when m.gorevli then oyun.mod_imza(pr)', 'case when m.otomatik then ''Otomatik Mesaj'' when m.gorevli then oyun.mod_imza(pr)', 1),
    ('oyun.mesaj_alinti(oyun.profiller,bigint)', '''kad'', oyun.mod_imza(pr)', '''kad'', case when y.otomatik then ''Otomatik Mesaj'' else oyun.mod_imza(pr) end', 1)
  ) v(f, eski, yeni, adet) loop
    d := pg_get_functiondef(y.f::regprocedure);
    if position(y.yeni in d) > 0 then continue; end if;
    n := (length(d) - length(replace(d, y.eski, ''))) / length(y.eski);
    if n <> y.adet then raise exception '%: yama noktası % kez bulundu (beklenen %): %', y.f, n, y.adet, y.eski; end if;
    if to_regclass('bakim.fonksiyon_yedek') is not null
       and not exists (select 1 from bakim.fonksiyon_yedek b where b.ad = y.f and b.aciklama = '2026-12-22 otomatik mesaj imza') then
      insert into bakim.fonksiyon_yedek(zaman, aciklama, ad, tanim) values (now(), '2026-12-22 otomatik mesaj imza', y.f, d);
    end if;
    execute replace(d, y.eski, y.yeni);
  end loop;
end $yama$;

-- Eski otomatik mesajlar: yalnız imza işareti konur (metin, zaman, yazan değişmez). Moderasyon kaydı olan (elle yazılmış) mesajlara dokunulmaz.
update oyun.mesajlar m set otomatik = true
 where m.gorevli and not m.otomatik
   and (m.metin ~ '^👋 .*(oyuna yeni katıldı ve ilk mesajını yazdı|aramıza yeni katıldı\. Mesajını)' or m.metin like '🧭 Rehber · %' or m.metin like '🎉 Aramıza yeni katılan vatandaşlar:%'
        or m.metin ~ '^🗳️ Saat [0-9]{2}:00 · ' or m.metin like '📊 Günün özeti · %' or m.metin like '% ilinde halk eylemi başladı:%')
   and not exists (select 1 from oyun.mod_kayit l where l.islem = 'sohbet_resmi' and l.user_id = m.user_id and l.hedef = m.kanal and l.zaman = m.zaman);
