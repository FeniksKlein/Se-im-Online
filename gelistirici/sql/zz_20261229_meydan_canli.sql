-- 29.12.2026 · YAŞAYAN MEYDAN: ana ekrandaki şehir oyunda o an ne oluyorsa onu gösterir (Ercan: "Başlat")
-- Ekran: www/meydan_canli.js. Yalnız okur; oyuncu verisine dokunmaz. Eylemin gerekçesi, talebi ve mitingin başlığı BİLEREK verilmez
-- (ana ekrana süzülmemiş oyuncu yazısı düşmesin); yalnız il, sayı ve partinin kısa adı/rengi gider.
-- Kapatma: update oyun.uzaktan_modul_ayar set acik=false where kod='meydan_canli';  (Canlı Oyun Yönetimi › "Yaşayan Meydan")
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama)
values ('meydan_canli', 'Yaşayan Meydan (canlı şehir)', true, 'Ana ekranda eylem, miting, sandık kuyruğu, yılbaşı gecesi ve hareketler. Kapatılınca şehir sade görünür.')
on conflict (kod) do nothing;
create index if not exists mitingler_bit on oyun.mitingler(bit);
create or replace function public.meydan_canli() returns jsonb language plpgsql stable security definer set search_path to '' as $f$
/* yuk_kalkani: iki dizinli okuma, telefon başına en çok 90 saniyede bir */
declare t timestamptz := oyun.simdi();
begin
  if auth.uid() is null then raise exception 'Oturum gerekli'; end if;
  return jsonb_build_object(
    'eylem', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'il', x.il, 'n', x.n) order by x.n desc, x.id) from (
        select e.id, i.ad il, (select count(*) from oyun.sokak_eylem_destek d where d.eylem_id = e.id and d.destekci_tur = 'oyuncu' and d.destek_turu = 'katilim' and d.taraf = 'muhalefet') n
        from oyun.sokak_eylem e join oyun.iller i on i.id = e.il_id where e.durum = 'aktif' and e.bitis > t order by e.id desc limit 10) x), '[]'::jsonb),
    'miting', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'il', x.il, 'n', x.n, 'kisa', x.kisa, 'renk', x.renk, 'bit', x.bit) order by x.n desc, x.id) from (
        select m.id, i.ad il, p.kisa, p.renk, m.bit, (select count(*) from oyun.miting_katilim k where k.miting_id = m.id) n
        from oyun.mitingler m join oyun.iller i on i.id = m.il_id left join oyun.partiler p on p.id = m.parti_id where m.bit > t and m.bas <= t order by m.bas desc limit 10) x), '[]'::jsonb));
end $f$;
revoke all on function public.meydan_canli() from public, anon;
grant execute on function public.meydan_canli() to authenticated, service_role;
