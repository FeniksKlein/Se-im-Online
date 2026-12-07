-- 07.12.2026 (Ercan): kredi faiz affı Meclis'e 30 günde bir teklif edilebilir; reddedilen/düşen/geri çekilen teklif de sayılır.
-- kanun_teklif_kota'dan SONRA. Kaynak dosyada yorum satırları yoksa işaret, aynı konu denetiminin hemen önüne konur.
do $y$
declare d text := pg_get_functiondef('oyun.kanun_teklif_denetim()'::regprocedure); a text := 'if new.teklif_eden is null then return new; end if;';
begin
  if position('/*AF_AYDA_BIR*/' in d) > 0 then return; end if;
  perform oyun.fn_yama('oyun.kanun_teklif_denetim()'::regprocedure, '/*AF_AYDA_BIR*/', array[a, a || '
  /*AF_AYDA_BIR*/ -- 0) Kredi faiz affı Meclis''e 30 günde bir teklif edilebilir (sonucu ne olursa olsun)
  if konu = ''borc_affi'' then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext(''borc_affi_teklif''));
    select coalesce(k.no,k.id) no, k.baslik, k.teklif_at into ex from oyun.kanunlar k
     where oyun.kanun_konu(k.tur,k.baslik,k.veri)=''borc_affi'' and k.teklif_at > new.teklif_at - interval ''30 days''
       and coalesce(k.sonuc_metin,'''') not like ''Mükerrer teklif%''
     order by k.teklif_at desc limit 1;
    if ex.no is not null then
      raise exception ''Kredi faiz affı Meclis''''e 30 günde bir teklif edilebilir. Son teklif: #% "%" (%). Yeni teklif % tarihinden sonra verilebilir.'', ex.no, ex.baslik,
        to_char(ex.teklif_at at time zone ''Europe/Istanbul'',''DD.MM.YYYY''), to_char((ex.teklif_at + interval ''30 days'') at time zone ''Europe/Istanbul'',''DD.MM.YYYY HH24:MI'');
    end if;
  end if;']);
end $y$;
