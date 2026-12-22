-- 22.12.2026 (#3278 Hyper): belediye hizmet ihalesini kazanan nereden teslim edeceğini bulamıyordu.
-- Bildirim yolu ve süreyi söyler; kazanılan iş listenin en üstünde durur. Canlıda: hizmet_ihalesi_bildirim_20261222.
do $d$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.belediye_is_tick()'::regprocedure);
  if position('Şirket Masası › Diğer' in d) = 0 then
    y := replace(d, $a$format('Sirketiniz %s Belediyesi hizmet ihalesini kazandi. 72 saat icinde teslim etmeniz gerekiyor.',i.ad)$a$,
      $a$format('Şirketin %s Belediyesi hizmet ihalesini kazandı: “%s”. İşi teslim etmek için Ekonomi › Şirket Masası › Diğer › Belediye hizmet ihaleleri ekranını aç; bu iş listenin en üstünde durur. “İşi tamamla ve ödemeyi al” düğmesi 6 saat sonra açılır, son teslim 72 saat sonradır.',i.ad,r.baslik)$a$);
    if y = d then raise exception 'çapa 1 yok'; end if; d := y;
    y := replace(d, $a$'Sirketiniz belediye isini suresinde teslim edemedi. Ihale iptal edildi.'$a$, $a$format('Şirketin “%s” belediye işini süresinde teslim edemedi; ihale iptal edildi, ödeme belediyeye döndü.',r.baslik)$a$);
    if y = d then raise exception 'çapa 2 yok'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.belediye_is_pazar()'::regprocedure);
  if position('ORDER BY h.id DESC)' in d) > 0 then
    execute replace(d, 'ORDER BY h.id DESC)', 'ORDER BY (h.durum=''is_verildi'' AND EXISTS(SELECT 1 FROM oyun.sirket_ortaklari o WHERE o.sirket_id=h.kazanan_sirket AND o.user_id=u AND o.pay>=25)) DESC, h.id DESC)');
  end if;
end $d$;
