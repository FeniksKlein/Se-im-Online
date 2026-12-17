-- 2026.12.17-6 · YARGI TARAFSIZLIK KİLİDİ (Ercan: "Canlıya al")
-- Neden: Yüksek Mahkeme Başkanı görevdeyken Burdur eylemine 130.000 ₺ fon aktardı, 3 eyleme eylemci tarafında katıldı,
-- 3 çağrıya imza verdi. Kural "yargıç partisiz ve tarafsız" diyordu ama yalnız parti üyeliği/makam engelleniyordu.
-- Kural: Yüksek Mahkeme üyesi görevdeyken sokak eylemi çağrısı açamaz/imzalayamaz, eyleme (iki tarafta da) katılamaz,
-- eylem hamlelerine giremez, kamuoyu nabzı veremez, eyleme fon/kaynak aktaramaz (bastırma fonu dahil), partiye bağış yapamaz.
-- Göreve başlayınca süren eylem katılımları "eylemden ayrıl" adımlarıyla düşer; yapılmış harcamalar geri alınmaz.
-- Engel tablolara yazılırken konur: hangi ekrandan/RPC'den gelirse gelsin aynı kapı.

create or replace function oyun.tg_yargi_tarafsizlik()
 returns trigger language plpgsql set search_path to ''
as $f$
declare j jsonb := to_jsonb(new); u uuid; c text;
begin
 if tg_table_name = 'serbest_bagis_kayit' and coalesce(j->>'alici_tur','') <> 'parti' then return new; end if;
 foreach c in array tg_argv loop
  begin u := nullif(j->>c, '')::uuid; exception when others then u := null; end;
  if u is not null and oyun.mahkeme_uyesi_mi(u) then
   raise exception 'Yüksek Mahkeme üyeleri siyasi faaliyette bulunamaz: sokak eylemlerine katılamaz, çağrı imzalayamaz, eylemi fonlayamaz ya da bastırmak için para yatıramaz, partilere bağış yapamaz. Görevin bitince bu kısıt kalkar.';
  end if;
 end loop;
 return new;
end $f$;

do $$
declare r record;
begin
 for r in select * from (values
   ('sokak_cagri', 'acan'), ('sokak_cagri_imza', 'user_id'), ('sokak_eylem_destek', 'temsilci,destekci_id'),
   ('sokak_eylem_fon', 'oyuncu_id'), ('sokak_kaynak', 'user_id'), ('sokak_hamle_kisi', 'user_id'),
   ('sokak_aclik', 'user_id'), ('sokak_kalkan', 'user_id'), ('sokak_vardiya', 'user_id'), ('sokak_nabiz', 'user_id'),
   ('gm_bagis', 'user_id'), ('sirket_bagis', 'veren'), ('serbest_bagis_kayit', 'gonderen'), ('m2_bagisci', 'user_id')
 ) v(tablo, kolonlar) loop
  if to_regclass('oyun.' || r.tablo) is not null then
   execute format('drop trigger if exists yargi_tarafsizlik on oyun.%I', r.tablo);
   execute format('create trigger yargi_tarafsizlik before insert on oyun.%I for each row execute function oyun.tg_yargi_tarafsizlik(%s)',
     r.tablo, (select string_agg(quote_literal(x), ',') from unnest(string_to_array(r.kolonlar, ',')) x));
  end if;
 end loop;
end $$;

-- Yargıcı süren eylemlerden "eylemden ayrıl" adımlarıyla çıkarır.
create or replace function oyun.yargi_eylem_birak(u uuid)
 returns integer language plpgsql security definer set search_path to ''
as $f$
declare t timestamptz := oyun.simdi(); r record; n int := 0; adlar text := '';
begin
 for r in
   select distinct d.eylem_id, d.taraf, (select ad from oyun.iller where id = e.il_id) il
   from oyun.sokak_eylem_destek d join oyun.sokak_eylem e on e.id = d.eylem_id
   where d.destekci_tur = 'oyuncu' and d.destekci_id = u::text and d.destek_turu = 'katilim' and e.durum = 'aktif' and e.bitis > t
 loop
  delete from oyun.sokak_eylem_destek where eylem_id = r.eylem_id and destekci_tur = 'oyuncu' and destekci_id = u::text and destek_turu = 'katilim';
  delete from oyun.sokak_soz_oy where eylem_id = r.eylem_id and user_id = u and oy is null;
  update oyun.sokak_taktik set bitis = t where eylem_id = r.eylem_id and user_id = u and bitis > t;
  update oyun.sokak_aclik set bitis = t where eylem_id = r.eylem_id and user_id = u and bitis > t;
  insert into oyun.sokak_ayrilma(eylem_id, user_id, rol, zaman) values (r.eylem_id, u, case when r.taraf = 'iktidar' then 'karsi' else 'katilimci' end, t);
  perform oyun.sokak_yenile(r.eylem_id);
  n := n + 1; adlar := adlar || case when adlar = '' then '' else ', ' end || coalesce(r.il, '#' || r.eylem_id);
 end loop;
 update oyun.sokak_vardiya set bitis = t where user_id = u and bitis > t;
 if n > 0 then
  perform oyun.sokak_kriz_kontrol();
  perform oyun.bildir(u, format('Yüksek Mahkeme üyesi olduğun için katıldığın sokak eylemlerinden ayrıldın (%s). Yargıçlar görevleri boyunca siyasi faaliyette bulunamaz.', adlar), t);
 end if;
 return n;
end $f$;

create or replace function oyun.tg_yargi_goreve_basladi()
 returns trigger language plpgsql set search_path to ''
as $f$
begin
 if new.user_id is not null and (tg_op = 'INSERT' or new.user_id is distinct from old.user_id) then
  perform oyun.yargi_eylem_birak(new.user_id);
 end if;
 return new;
end $f$;
drop trigger if exists yargi_goreve_basladi on oyun.mahkeme_uye;
create trigger yargi_goreve_basladi after insert or update of user_id on oyun.mahkeme_uye
 for each row execute function oyun.tg_yargi_goreve_basladi();

revoke all on function oyun.yargi_eylem_birak(uuid) from public, anon, authenticated;

-- Şu an görevde olan yargıçlar için bir kez uygula.
select oyun.yargi_eylem_birak(user_id) from oyun.mahkeme_uye where user_id is not null;
