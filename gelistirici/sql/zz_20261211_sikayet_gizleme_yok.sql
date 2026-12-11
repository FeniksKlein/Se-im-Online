-- 11.12.2026: Şikâyet sayısıyla (sohbet mesajı / özel mesaj / yayın) otomatik gizleme tamamen kaldırıldı.
-- Oyuncu şikâyeti yalnız kayıt açar; içeriği gizleme kararını moderatör ya da yönetim verir
-- (moderatörün kendi şikâyetindeki "acil gizle" yetkisi korunur). Tekrar çalıştırılabilir.
do $$ declare d text; eski text; begin
  d := pg_get_functiondef('public.sikayet_et(text,bigint,text,text)'::regprocedure);
  if position('OTO_KORUMA_KALDIRILDI 11.12.2026' in d) = 0 then
    eski := substring(d from '(  -- kayıt bazında otomatik gizleme.*?    end if;\n  end if;\n)');
    if eski is not null then
      d := replace(d, eski, '  /* OTO_KORUMA_KALDIRILDI 11.12.2026: şikâyet sayısıyla (mesaj/özel/yayın) otomatik gizleme yok; kararı moderatör verir */' || chr(10));
      execute d;
    end if;
  end if;
end $$;
