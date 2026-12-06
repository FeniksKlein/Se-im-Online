-- Parti birleşme teklifleri geri çekilebilsin ve hiçbir teklif iki partiyi süresiz kilitlemesin.
-- 1) Teklifi, kaynak partinin O ANKİ genel başkanı geri çekebilir (teklifi yapan GB değişmiş olsa da).
-- 2) Geçersizleşen teklifler (kaynak GB'si değişti, taraflardan biri kapandı/lidersiz kaldı)
--    ve 7 günü geçen yanıtsız teklifler kendiliğinden düşer; taraflar bilgilendirilir.

create or replace function oyun.parti_birlesme_temizle(p_t timestamptz default null)
returns integer language plpgsql security definer set search_path to '' as $fn$
declare t timestamptz := coalesce(p_t, oyun.simdi()); r record; n integer := 0; neden text;
begin
 for r in
  select b.id, b.teklif_eden, b.teklif_at, k.id kid, k.kisa kkisa, k.gb kgb, k.kapali kkap,
         h.id hid, h.kisa hkisa, h.gb hgb, h.kapali hkap
    from oyun.parti_birlesmeler b
    join oyun.partiler k on k.id = b.kaynak_parti
    join oyun.partiler h on h.id = b.hedef_parti
   where b.durum = 'bekliyor'
     and (k.kapali or h.kapali or h.gb is null or k.gb is distinct from b.teklif_eden
          or b.teklif_at < t - interval '7 days')
   for update of b skip locked
 loop
  neden := case
    when r.kkap or r.hkap then 'taraflardan biri kapandığı için'
    when r.kgb is distinct from r.teklif_eden then 'teklif veren partinin genel başkanı değiştiği için'
    when r.hgb is null then 'karşı partinin genel başkanı bulunmadığı için'
    else '7 gün içinde yanıtlanmadığı için' end;
  update oyun.parti_birlesmeler set durum = 'iptal', karar_at = t where id = r.id;
  if r.kgb is not null and not r.kkap then
   perform oyun.bildir(r.kgb, format('%s → %s birleşme teklifi %s düştü.', r.kkisa, r.hkisa, neden), t);
  end if;
  if r.hgb is not null and not r.hkap then
   perform oyun.bildir(r.hgb, format('%s → %s birleşme teklifi %s düştü.', r.kkisa, r.hkisa, neden), t);
  end if;
  n := n + 1;
 end loop;
 return n;
end $fn$;
revoke all on function oyun.parti_birlesme_temizle(timestamptz) from public, anon, authenticated;

create or replace function public.parti_birlesme_iptal(p_id bigint)
returns jsonb language plpgsql security definer set search_path to '' as $fn$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b oyun.parti_birlesmeler; k oyun.partiler; h oyun.partiler;
begin
 select * into b from oyun.parti_birlesmeler where id = p_id for update;
 if b.id is null or b.durum <> 'bekliyor' then raise exception 'Geri çekilecek bekleyen birleşme teklifi yok.'; end if;
 select * into k from oyun.partiler where id = b.kaynak_parti;
 select * into h from oyun.partiler where id = b.hedef_parti;
 if k.id is null or k.kapali or k.gb is distinct from p.id then
  raise exception 'Birleşme teklifini yalnız teklif veren partinin genel başkanı geri çekebilir.'; end if;
 update oyun.parti_birlesmeler set durum = 'iptal', karar_at = t where id = p_id;
 if h.gb is not null and not h.kapali then
  perform oyun.bildir(h.gb, format('%s partisi birleşme teklifini geri çekti.', k.kisa), t);
 end if;
 perform oyun.olay('parti', format('%s, %s ile birleşme teklifini geri çekti.', k.kisa, h.kisa), null, k.id, t);
 return public.parti_isbirligi_durum(k.id);
end $fn$;

-- Yeni teklif verilmeden önce geçersiz/süresi dolmuş teklifler temizlenir (eski teklif yeni teklifi engellemesin).
create or replace function public.parti_birlesme_teklif(p_hedef bigint)
returns jsonb language plpgsql security definer set search_path to '' as $fn$
declare p oyun.profiller:=oyun.profilim(); t timestamptz:=oyun.simdi(); kaynak oyun.partiler; hedef oyun.partiler; kilit text;
begin
 kaynak:=oyun.gb_partim(p);
 kilit:=oyun.parti_birlesme_kilit(t); if kilit is not null then raise exception '%',kilit; end if;
 perform oyun.parti_birlesme_temizle(t);
 select * into hedef from oyun.partiler where id=p_hedef and not kapali and gb is not null;
 if hedef.id is null or hedef.id=kaynak.id then raise exception 'Birleşilecek partinin aktif bir genel başkanı bulunmalı.'; end if;
 if kaynak.kurulus_bit is not null or hedef.kurulus_bit is not null then raise exception 'Kuruluşu tamamlanmamış partiler birleşemez.'; end if;
 if exists(select 1 from oyun.parti_birlesmeler b where b.durum='bekliyor' and
 (kaynak.id in(b.kaynak_parti,b.hedef_parti) or hedef.id in(b.kaynak_parti,b.hedef_parti))) then
  raise exception 'Taraflardan birinin bekleyen birleşme teklifi var. Kendi teklifini Parti sayfasından geri çekebilirsin.'; end if;
 insert into oyun.parti_birlesmeler(kaynak_parti,hedef_parti,teklif_eden,teklif_at)
 values(kaynak.id,hedef.id,p.id,t);
 perform oyun.bildir(hedef.gb,format('%s partisi senin partine katılarak birleşmek istiyor. Parti sayfandan kabul et / reddet. Teklif 7 gün içinde yanıtlanmazsa düşer.',kaynak.kisa),t);
 perform oyun.olay('parti',format('%s, %s ile birleşme görüşmelerini başlattı.',kaynak.kisa,hedef.kisa),null,kaynak.id,t);
 return public.parti_isbirligi_durum(kaynak.id);
end $fn$;

-- Durum: geçersiz teklifler önce düşer; "Teklifi geri çek" düğmesi kaynak partinin o anki GB'sine görünür.
create or replace function public.parti_isbirligi_durum(p_parti bigint)
returns jsonb language plpgsql security definer set search_path to '' as $fn$
declare p oyun.profiller:=oyun.profilim(); t timestamptz:=oyun.simdi();
begin
 if exists(select 1 from oyun.parti_birlesmeler where durum='bekliyor' and p_parti in(kaynak_parti,hedef_parti)) then
  perform oyun.parti_birlesme_temizle(t);
 end if;
 return jsonb_build_object(
  'gb_miyim',exists(select 1 from oyun.partiler where id=p_parti and gb=p.id and not kapali),
  'birlesme_kilit',oyun.parti_birlesme_kilit(t),
  'birlesmeler',coalesce((select jsonb_agg(jsonb_build_object(
   'id',b.id,'kaynak',oyun.parti_json(b.kaynak_parti),'hedef',oyun.parti_json(b.hedef_parti),
   'durum',b.durum,'teklif_at',b.teklif_at,'tasınan_uye',b.tasinan_uye,
   'tasinan_kasa',b.tasinan_kasa,'yanitlayabilirim',b.durum='bekliyor' and p.parti_id=b.hedef_parti
      and exists(select 1 from oyun.partiler where id=b.hedef_parti and gb=p.id),
   'iptal_edebilirim',b.durum='bekliyor'
      and exists(select 1 from oyun.partiler where id=b.kaynak_parti and gb=p.id and not kapali)) order by b.id desc)
   from (select * from oyun.parti_birlesmeler where kaynak_parti=p_parti or hedef_parti=p_parti order by id desc limit 20) b),'[]'::jsonb),
  'mv_secim', (select jsonb_build_object('id',s.id,'donem',s.donem,'oy_bas',s.oy_bas)
                from oyun.secimler s where s.tur='mv' and s.durum='bekliyor' and s.oy_bas>t
                order by s.oy_bas limit 1),
  'ortak_listeler',coalesce((select jsonb_agg(jsonb_build_object(
   'id',x.id,'secim_id',x.secim_id,'il_id',x.il_id,'il',(select ad from oyun.iller where id=x.il_id),
   'teklif_eden',oyun.parti_json(x.teklif_eden_parti),'ortak',oyun.parti_json(x.ortak_parti),
   'lider',oyun.parti_json(x.lider_parti),'durum',x.durum,'teklif_at',x.teklif_at,
   'yanitlayabilirim',x.durum='bekliyor' and p.parti_id=x.ortak_parti and exists(select 1 from oyun.partiler where id=x.ortak_parti and gb=p.id),
   'iptal_edebilirim',x.durum='bekliyor' and exists(select 1 from oyun.partiler where id=x.teklif_eden_parti and gb=p.id)
   ) order by x.il_id,x.id desc)
   from oyun.mv_ortak_listeler x
   where (x.teklif_eden_parti=p_parti or x.ortak_parti=p_parti)
    and (x.durum='bekliyor' or (x.durum='kabul' and exists(select 1 from oyun.secimler s where s.id=x.secim_id and s.sonuc_at>t)) or x.karar_at>t-interval '7 days')),'[]'::jsonb)
 );
end $fn$;
