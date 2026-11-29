-- 29.11.2026 — "duplicate key value violates unique constraint istihdam_mesai_gun" hatası (Ek İşler › Mesaiye git)
-- Hata: kural "kişi başına günde tek mesai" (istihdam_mesai_gun: user_id+gun). Ama istihdam_mesai ve panel "bugün yapıldı"
--   bilgisini yalnız o anki iş sözleşmesinin son_mesai alanından okuyordu. Oyuncu bugün A şirketinde mesai yapıp B şirketine
--   geçince (ya da aynı şirkete yeniden girince) yeni sözleşmede son_mesai boş → düğme açık görünüyor, basınca ham veritabanı hatası.
-- Kural (kalıcı, değişmedi): bir kişi günde yalnız bir mesai yapar (iş değiştirerek ikinci maaş alınamaz).
-- Düzeltme: kontrol kişi bazında (istihdam_mesai tablosundan) yapılır; panel düğmesi de buna göre kapanır; anlaşılır mesaj.
-- Oyuncu verisi değişmez.
do $mig$
declare d text;
begin
  d := pg_get_functiondef('public.istihdam_mesai()'::regprocedure);
  if position('istihdam_mesai mm where mm.user_id = p.id' in d) = 0 then
    d := replace(d,
      $a$if i.son_mesai = g then raise exception 'Bugünkü mesaini yaptın. Yeni mesai Türkiye saatiyle 00.00''da açılır.'; end if;$a$,
      $b$if i.son_mesai = g then raise exception 'Bugünkü mesaini yaptın. Yeni mesai Türkiye saatiyle 00.00''da açılır.'; end if;
  if exists (select 1 from oyun.istihdam_mesai mm where mm.user_id = p.id and mm.gun = g) then
    raise exception 'Bugün başka bir iş yerinde mesaini yaptın; günde yalnız bir mesai yapılır. Bu işteki ilk mesain yarın Türkiye saatiyle 00.00''dan sonra açılır.';
  end if;$b$);
    if position('istihdam_mesai mm where mm.user_id = p.id' in d) = 0 then raise exception 'istihdam_mesai yaması uygulanamadı'; end if;
    execute d;
  end if;

  d := pg_get_functiondef('public.istihdam_panel()'::regprocedure);
  if position('bugun_yapildi'', (i.son_mesai = g or exists' in d) = 0 then
    d := replace(d, $a$'bugun_yapildi', i.son_mesai = g,$a$,
      $b$'bugun_yapildi', (i.son_mesai = g or exists (select 1 from oyun.istihdam_mesai mm where mm.user_id = i.user_id and mm.gun = g)),$b$);
    if position('bugun_yapildi'', (i.son_mesai = g or exists' in d) = 0 then raise exception 'istihdam_panel yaması uygulanamadı'; end if;
    execute d;
  end if;
end $mig$;
