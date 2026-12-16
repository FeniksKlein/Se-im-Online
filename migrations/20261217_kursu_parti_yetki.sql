-- =====================================================================
--  17.12.2026 · KÜRSÜ: PARTİ HESABINDAN YETKİLİ PAYLAŞIM
--  Genel başkan, partinin Kürsü hesabından parti adına kurumsal paylaşım yapma yetkisini
--   • bir genel başkan yardımcısına (yetki kataloğundaki yeni "Kürsü hesabı" yetkisi; mevcut
--     gby_yetki_ver / gby_yetki_al ile verilir-alınır),
--   • parti sözcüsüne (parti_sozcu.kursu_yetki; parti_sozcu_kursu_yetki ile açılır-kapanır)
--  verebilir. Yetki açıkça verilmeden kimse parti adına paylaşamaz; sözcü değişince yetki
--  kendiliğinden kalkar; görev ya da üyelik bitince yetki de biter. Paylaşımda yazanın
--  unvanı (Genel Başkan Yardımcısı / Parti Sözcüsü) görünür ve kimin yazdığı kayıtlıdır.
--  Yalnız ekler; oyuncu verisi silinmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================
insert into oyun.parti_yetki_katalog(kod, ad, aciklama, sira, limitli)
values ('kursu', 'Kürsü hesabı', 'Partinin Kürsü hesabından parti adına kurumsal paylaşım yapma.', 7, false)
on conflict (kod) do update set ad=excluded.ad, aciklama=excluded.aciklama, sira=excluded.sira, limitli=excluded.limitli;

alter table oyun.parti_sozcu add column if not exists kursu_yetki boolean not null default false;

create or replace function oyun.parti_sozcu_kursu_sifirla_tg() returns trigger language plpgsql set search_path to '' as $$
begin
  if new.user_id is distinct from old.user_id then new.kursu_yetki := false; end if;
  return new;
end $$;
drop trigger if exists parti_sozcu_kursu_sifirla on oyun.parti_sozcu;
create trigger parti_sozcu_kursu_sifirla before update on oyun.parti_sozcu for each row execute function oyun.parti_sozcu_kursu_sifirla_tg();

create or replace function public.parti_sozcu_kursu_yetki(p_parti bigint, p_ver boolean)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; s oyun.parti_sozcu; t timestamptz := oyun.simdi();
begin
  if p_ver is null then raise exception 'Yetkiyi aç ya da kapat.'; end if;
  select * into pa from oyun.partiler where id=p_parti and not kapali;
  if pa.id is null or pa.gb is distinct from p.id then raise exception 'Kürsü yetkisini yalnız partinin genel başkanı verebilir.'; end if;
  select * into s from oyun.parti_sozcu where parti_id=pa.id for update;
  if s.user_id is null then raise exception 'Partinin atanmış bir sözcüsü yok. Önce sözcü ata.'; end if;
  if s.kursu_yetki is not distinct from p_ver then return jsonb_build_object('tamam', true, 'kursu_yetki', p_ver); end if;
  update oyun.parti_sozcu set kursu_yetki=p_ver where parti_id=pa.id;
  perform oyun.parti_yetki_log(pa.id, s.user_id, 'kursu', case when p_ver then 'verildi' else 'alindi' end, null, 'Parti Sözcüsü · Kürsü hesabı');
  perform oyun.bildir(s.user_id, case when p_ver
     then format('%s Genel Başkanı sana partinin Kürsü hesabından paylaşım yetkisi verdi. Kürsü''de paylaşım yaparken hesap olarak partini seçebilirsin.', pa.kisa)
     else format('%s Genel Başkanı partinin Kürsü hesabından paylaşım yetkini kaldırdı.', pa.kisa) end, t);
  return jsonb_build_object('tamam', true, 'kursu_yetki', p_ver);
end $$;
revoke all on function public.parti_sozcu_kursu_yetki(bigint, boolean) from public, anon;
grant execute on function public.parti_sozcu_kursu_yetki(bigint, boolean) to authenticated;
revoke all on function oyun.parti_sozcu_kursu_sifirla_tg() from public, anon, authenticated;

create or replace function public.parti_sozcu_bilgi(p_parti bigint)
 returns jsonb language sql stable security definer set search_path to '' as $function$
 select jsonb_build_object(
  'parti_id',pa.id,'sozcu',oyun.kad(s.user_id),
  'gb_miyim',pa.gb=auth.uid(),'genel_baskan',oyun.kad(pa.gb),
  'kursu_yetki',coalesce(s.kursu_yetki,false) and s.user_id is not null,'sozcu_miyim',s.user_id=auth.uid())
 from oyun.partiler pa left join oyun.parti_sozcu s on s.parti_id=pa.id
 where pa.id=p_parti and not pa.kapali and auth.uid() is not null;
$function$;

-- Kürsü kurumsal kimlikleri: yetkilendirilmiş yardımcı ve sözcü de parti hesabını kullanır
do $$
declare d text := pg_get_functiondef('oyun.kursu_kurum_yetkileri(uuid)'::regprocedure); y text;
begin
  if position('KURSU_YETKILI' in d) > 0 then return; end if;
  y := replace(d, $a$  union all
  select 'dernek'::text, d.id::text, d.ad, 'Dernek Başkanı'::text$a$,
$a$  union all /*KURSU_YETKILI: genel başkanın Kürsü için yetkilendirdiği yardımcı ve sözcü*/
  select 'parti'::text, p.id::text, p.ad, 'Genel Başkan Yardımcısı'::text
  from oyun.partiler p
  where not coalesce(p.kapali,false) and p.gb is distinct from p_user and p.gb_vekil is distinct from p_user
    and oyun.gby_yetkili(p_user, p.id, 'kursu')
  union all
  select 'parti'::text, p.id::text, p.ad, 'Parti Sözcüsü'::text
  from oyun.partiler p join oyun.parti_sozcu s on s.parti_id=p.id and s.user_id=p_user and s.kursu_yetki
       join oyun.profiller pr on pr.id=p_user and pr.parti_id=p.id and not coalesce(pr.yasakli,false)
  where not coalesce(p.kapali,false) and p.gb is distinct from p_user and p.gb_vekil is distinct from p_user
    and not oyun.gby_yetkili(p_user, p.id, 'kursu')
  union all
  select 'dernek'::text, d.id::text, d.ad, 'Dernek Başkanı'::text$a$);
  if y = d then raise exception 'kursu_kurum_yetkileri yaması tutmadı'; end if;
  execute y;
end $$;
