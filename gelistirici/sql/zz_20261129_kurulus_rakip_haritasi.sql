-- 2026-11-29 · ŞİRKET KUR — il il rakip sayısı (Destek #412: "Hangi sektörde hangi ilde kaç şirket var diye
-- bakacağım; şirket kurdan bakıyorum ama il seçtikten sonra hiç bilgi vermiyor").
--
-- public.sirket_kurulus_rakip(p_tur): "Sıfırdan bağımsız şirket kur" ekranındaki şirket türü anahtarıyla
-- (tarim, sanayi, teknoloji, ticaret, fastfood, kahve, insaat, sigorta, medya, ajans, banka, pazar:<kod>)
-- 81 ilin her biri için o türde faaliyet gösteren AKTİF oyuncu şirketi sayısını verir.
-- Bir şirket merkez ilinde ve şube açtığı her ilde sayılır (aynı ilde bir kez).
-- Merkez il, sirket_yerleri() ile aynı sırayla bulunur: sirket_merkezleri → eko_isletmeler → pazar_sirket → kurucunun ili.
--
-- Yayın ölçeği: salt okunur (STABLE), hiçbir şey yazmaz; tek gruplu sorgu, 81 satır döner.
-- Şirket adı/sahibi vermez, yalnız sayı (gizlilik). Hiçbir mevcut RPC değişmedi; eski uygulamalar etkilenmez.

create or replace function public.sirket_kurulus_rakip(p_tur text)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  t text := lower(trim(coalesce(p_tur, '')));
  pz text := case when t like 'pazar:%' then substr(t, 7) end;
  sonuc jsonb;
begin
  if auth.uid() is null then raise exception 'Oturum açmalısın.'; end if;
  if t = '' or length(t) > 40 then raise exception 'Geçersiz şirket türü.'; end if;

  with sec as (
    select s.id,
           coalesce(m.il_id, ei.il_id, ps.il_id, pr.il_id)::int as merkez
    from oyun.sirketler s
    left join oyun.sirket_merkezleri m on m.sirket_id = s.id
    left join oyun.eko_isletmeler ei on ei.sirket_id = s.id
    left join oyun.pazar_sirket ps on ps.sirket_id = s.id
    left join oyun.profiller pr on pr.id = s.kurucu
    where s.aktif
      and case
        when pz is not null then s.sektor = pz
        when t in ('fastfood', 'kahve') then ei.tur = 'magaza' and ei.magaza_kategori = t
        when t = 'ticaret' then s.sektor = 'ticaret'
             and (ei.tur is null or (ei.tur = 'magaza' and coalesce(ei.magaza_kategori, 'market') = 'market'))
        when t = 'sigorta' then ei.tur = 'sigorta'
        else s.sektor = t
      end
  ), yer as (
    select id, merkez as il_id from sec where merkez is not null
    union
    select b.sirket_id, b.il_id::int from oyun.sirket_il_subeleri b join sec on sec.id = b.sirket_id
  ), say as (
    select il_id, count(distinct id) as n from yer group by il_id
  )
  select jsonb_build_object(
    'tur', t,
    'toplam', (select count(*) from sec),
    'iller', coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'il', i.ad, 'sayi', coalesce(say.n, 0)) order by i.id), '[]'::jsonb))
  into sonuc
  from oyun.iller i left join say on say.il_id = i.id;
  return sonuc;
end $$;

revoke all on function public.sirket_kurulus_rakip(text) from public, anon;
grant execute on function public.sirket_kurulus_rakip(text) to authenticated;
