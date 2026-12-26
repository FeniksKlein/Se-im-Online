-- 26.12.2026 · Ara ödemede alınan fazla faizin iadesi (Ercan onayı: "Et"). BİR KEZLİK veri işlemi.
-- Her kredinin ödemeleri yeni kuralla (>= 1.000 TL ara ödeme = oransal erken kapama) baştan hesaplanır; fark iade edilir.
-- Kapanmış kredi: cüzdana. Açık kredi: borçtan düşer. Defter oyun.kredi_faiz_iade; kredi başına tek kayıt, tekrar çalışırsa ödemez.
create table if not exists oyun.kredi_faiz_iade(
  kredi_id bigint primary key, user_id uuid not null, tur text not null, tutar numeric not null,
  eski jsonb not null, zaman timestamptz not null default now());
alter table oyun.kredi_faiz_iade enable row level security;
revoke all on oyun.kredi_faiz_iade from public, anon, authenticated;

do $iade$
declare k record; z oyun.krediler; h record; a numeric; tp numeric; tk numeric; kl numeric; e numeric; m numeric; q numeric;
  od numeric; sim numeric; kp boolean; iade numeric; son timestamptz; t timestamptz := oyun.simdi();
  tam numeric; gec numeric; ara numeric; nb numeric; nk numeric; hedef numeric; ky numeric; ty numeric; tpy numeric; fy numeric; n numeric; cuzdana numeric;
begin
  if exists (select 1 from oyun.kredi_faiz_iade) then return; end if;
  for k in select x.id, x.user_id from oyun.krediler x join oyun.profiller p on p.id = x.user_id
    where p.kad not like 'Silinmis%' and exists (select 1 from oyun.banka_hareket b where b.user_id = x.user_id and b.hesap = 'kredi'
      and b.aciklama like 'Ara ödeme%' and -b.tutar >= 1000 and b.zaman > x.acilis and b.zaman <= coalesce(x.kapanis, now()))
    order by x.id
  loop
    select * into z from oyun.krediler where id = k.id for update;
    a := z.anapara; tp := z.toplam; tk := z.taksit; od := 0; sim := 0; kp := false; son := null;
    -- 26.12'deki düzeltmeden sonra ara ödeme yapılmış kredide satır küçülmüştür: çekiliş yazısından ilk hâli okunur.
    for h in select b.aciklama, b.tutar from oyun.banka_hareket b where b.user_id = z.user_id and b.hesap = 'kredi' and b.zaman = z.acilis and b.tutar > 0 limit 1 loop
      tp := h.tutar; tk := ceil(h.tutar / z.gun);
      a := replace(substring(h.aciklama from '^([0-9.]+) TL kredi'), '.', '')::numeric;
    end loop;
    kl := tp;
    for h in select * from oyun.banka_hareket b where b.user_id = z.user_id and b.hesap = 'kredi' and b.tutar <> 0
      and b.zaman > z.acilis and b.zaman <= coalesce(z.kapanis, now()) order by b.zaman, b.id
    loop
      if h.tutar > 0 then if not kp then kl := kl + h.tutar; end if; continue; end if;
      m := -h.tutar; od := od + m; son := h.zaman;
      if kp then continue; end if;
      e := kl - (tp - a) / z.gun * floor(kl / tk);
      if h.aciklama like 'Ara ödeme%' then
        if m >= e then sim := sim + e; kp := true; kl := 0;
        elsif m >= 1000 then q := m / e; sim := sim + m; kl := kl * (1 - q); a := a * (1 - q); tp := tp * (1 - q); tk := tk * (1 - q);
        else sim := sim + m; kl := kl - m; end if;
      elsif h.aciklama = 'Erken kapama' then sim := sim + e; kp := true; kl := 0;
      else
        m := least(m, kl);
        if h.aciklama = 'Taksit tahsil edildi' then m := least(m, tk * greatest(1, ceil(m / z.taksit))); end if;
        sim := sim + m; kl := kl - m; if kl < 1 then kp := true; end if;
      end if;
    end loop;
    -- Ödemeyle değil kanunla (af) silinen kredi kapsam dışı.
    if z.durum = 'kapandi' and (son is null or abs(extract(epoch from son - z.kapanis)) > 5) then continue; end if;
    e := case when kp then 0 else kl - (tp - a) / z.gun * floor(kl / greatest(tk, 0.01)) end;
    tam := case when z.durum = 'kapandi' then 0 else oyun.erken_kapama(z) end;
    iade := round(od - sim - e + tam);
    if z.durum = 'kapandi' then iade := least(iade, round(od - z.anapara)); end if;
    if iade < 100 then continue; end if;

    insert into oyun.kredi_faiz_iade(kredi_id, user_id, tur, tutar, eski, zaman)
      values (z.id, z.user_id, case when z.durum = 'kapandi' then 'cuzdan' else 'borc' end, iade, to_jsonb(z), t);
    if z.durum = 'kapandi' then
      perform oyun.para_islem(z.user_id, iade, 'iade', format('Kredi #%s fazla faiz iadesi', z.id), t);
    elsif iade >= tam then
      cuzdana := round(iade - tam);
      perform oyun.kredi_kapat(z, t);
      if cuzdana > 0 then perform oyun.para_islem(z.user_id, cuzdana, 'iade', format('Kredi #%s fazla faiz iadesi', z.id), t); end if;
    else
      gec := least(iade, z.gecikmis); ara := iade - gec; nb := z.kalan - z.gecikmis; nk := tam - z.gecikmis;
      if ara > 0 and nk > ara and nb >= nk and z.gecikmis = gec then
        q := ara / nk; hedef := nk - ara;
        ky := greatest(ceil(hedef), round(nb * (1 - q))); ty := greatest(1, ceil(z.taksit * (1 - q)));
        tpy := greatest(ky, round(z.toplam * (1 - q))); n := floor(ky / ty);
        if n < 1 then ky := ceil(hedef); fy := 0; else fy := round((ky - hedef) * z.gun / n, 2); end if;
        if tpy - fy <= 0 then raise exception 'Kredi % hesabı tutarsız', z.id; end if;
        update oyun.krediler set kalan = ky, gecikmis = 0, gecikme_gun = 0, taksit = ty, toplam = tpy, anapara = tpy - fy where id = z.id;
      else
        update oyun.krediler set kalan = kalan - iade, gecikmis = gecikmis - gec,
          gecikme_gun = case when gecikmis - gec <= 0 then 0 else gecikme_gun end where id = z.id;
      end if;
      insert into oyun.banka_hareket(user_id, zaman, hesap, tutar, aciklama)
        values (z.user_id, t, 'kredi', -iade, 'Fazla faiz iadesi borcundan düşüldü');
    end if;
  end loop;

  if (select sum(tutar) from oyun.kredi_faiz_iade) not between 3500000 and 4300000 then
    raise exception 'İade toplamı onaylanan aralığın dışında: %', (select sum(tutar) from oyun.kredi_faiz_iade);
  end if;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select user_id, t, 'Kredi ara ödemelerinde fazla faiz alındığını tespit ettik ve düzelttik.'
    || case when sum(tutar) filter (where tur = 'cuzdan') > 0 then format(' Kapanan kredin için %s ₺ cüzdanına iade edildi.', oyun.tl(sum(tutar) filter (where tur = 'cuzdan'))) else '' end
    || case when sum(tutar) filter (where tur = 'borc') > 0 then format(' Açık kredinin borcundan %s ₺ düşüldü.', oyun.tl(sum(tutar) filter (where tur = 'borc'))) else '' end
  from oyun.kredi_faiz_iade group by user_id;
end $iade$;
