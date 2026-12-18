-- 2026.12.18-1 · Tarafsızlık soruşturması açılamıyordu: delil alanı (isteğe bağlı) boş bırakılınca
-- oyun.metin_temizle "Mesaj boş olamaz." hatası veriyor, Mahkeme başkanı dahil hiçbir üyeye soruşturma açılamıyordu.
-- Düzeltme: delil yalnız doluysa süzgeçten geçer. Oyuncu verisi değişmez; yalnız fonksiyon.
create or replace function public.ym_sorusturma_ac(p_sira integer, p_gerekce text, p_deliller text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); u uuid; unvan text; yeni bigint; g text; dl text; son_kapanis timestamptz; cb uuid;
begin
 unvan := oyun.ym_sorusturma_acan_unvan(p.id);
 if unvan is null then raise exception 'Tarafsızlık soruşturmasını yalnız Cumhurbaşkanı, Cumhurbaşkanı Yardımcısı ya da Adalet Bakanı açabilir.'; end if;
 select user_id into u from oyun.mahkeme_uye where sira = p_sira;
 if u is null then raise exception 'Bu koltukta üye yok.'; end if;
 if u = p.id then raise exception 'Kendin hakkında soruşturma açamazsın.'; end if;
 if exists (select 1 from oyun.ym_sorusturma where uye = u and durum = 'acik') then raise exception 'Bu üye hakkında zaten açık bir soruşturma var.'; end if;
 select max(karar_at) into son_kapanis from oyun.ym_sorusturma where uye = u and durum <> 'acik';
 if son_kapanis is not null and son_kapanis > t - interval '72 hours' then
  raise exception 'Bu üye hakkındaki son soruşturma % tarihinde sonuçlandı; yenisi 72 saat sonra açılabilir.', to_char(son_kapanis at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI');
 end if;
 if exists (select 1 from oyun.ym_sorusturma where acan = p.id and bas > t - interval '24 hours') then raise exception 'Günde bir soruşturma açabilirsin.'; end if;
 g := oyun.metin_temizle(p_gerekce, 3000);
 if char_length(coalesce(trim(g),'')) < 30 then raise exception 'Gerekçe en az 30 karakter olmalı: hangi davranışın tarafsızlığı bozduğunu yaz.'; end if;
 -- 18.12.2026: delil isteğe bağlı; boş bırakılınca metin_temizle "Mesaj boş olamaz." diye soruşturmayı engelliyordu.
 if nullif(btrim(coalesce(p_deliller,'')),'') is not null then dl := oyun.metin_temizle(p_deliller, 2000); end if;
 insert into oyun.ym_sorusturma(sira, uye, acan, acan_unvan, gerekce, deliller, bas, savunma_son)
 values (p_sira, u, p.id, unvan, g, dl, t, t + interval '24 hours') returning id into yeni;
 perform oyun.bildir(u, format('%s %s, Yüksek Mahkeme üyeliğinle ilgili tarafsızlık soruşturması açtı (#%s). Savunmanı 24 saat içinde Adliye > Yüksek Mahkeme bölümünden verebilirsin. Kararı Cumhurbaşkanı verecek.', unvan, p.kad, yeni), t);
 select user_id into cb from oyun.makamlar where tur = 'cb' and bit is null limit 1;
 if cb is not null and cb <> p.id then
  perform oyun.bildir(cb, format('%s %s, Yüksek Mahkeme üyesi %s hakkında tarafsızlık soruşturması açtı (#%s). Savunmadan sonra karar senin: Adliye > Yüksek Mahkeme.', unvan, p.kad, oyun.kad(u), yeni), t);
 end if;
 perform oyun.olay('adliye', format('%s %s, Yüksek Mahkeme üyesi %s hakkında tarafsızlık soruşturması açtı. Üyenin savunma süresi 24 saat; kararı Cumhurbaşkanı verecek.', unvan, p.kad, oyun.kad(u)), null, null, t);
 return jsonb_build_object('tamam', true, 'id', yeni);
end $f$;
