-- 22.12.2026 (Yönetime Yaz #3199): kimlik kartındaki GÖREV satırı Yüksek Mahkeme üyesine "Vatandaş" yazıyordu.
-- durum.profil.unvan = oyun.unvan(p.id) (önbellekten okunur). Canlıda: kimlik_unvan_20261222.
do $d$
declare d text := pg_get_functiondef('oyun.durum_asil()'::regprocedure); y text;
begin
  if position('KIMLIK_UNVAN' in d) > 0 then return; end if;
  y := replace(d, '''hesap_engeli'', oyun.uyari(p,t),', '''unvan'', oyun.unvan(p.id), /*KIMLIK_UNVAN*/ ''hesap_engeli'', oyun.uyari(p,t),');
  if y = d then raise exception 'çapa bulunamadı'; end if;
  execute y;
end $d$;
