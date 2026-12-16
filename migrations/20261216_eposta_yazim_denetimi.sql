-- 16.12.2026 — E-posta yazım denetimi (destek talebi: hesabına giremeyen oyuncu)
-- Sorun: kayıt ekranı "@gmail.con" gibi var olmayan adresleri kabul ediyordu. Şifre yenileme
-- kodu bu adreslere hiç ulaşmadığı için oyuncu hesabına bir daha giremiyordu.
-- İstemci tarafı düzeltmesi index.html içinde (epostaOner). Burada sunucu tarafında, mağazadaki
-- ESKİ uygulamayı kullanan oyuncular için de çalışan bir tespit listesi kurulur.
-- Hiçbir oyuncu verisi değişmez; yalnız okuma amaçlı işlev ve görünüm eklenir.

create or replace function oyun_yonetim.eposta_oneri(p_eposta text)
returns text language plpgsql immutable as $$
declare
  s text := lower(btrim(coalesce(p_eposta, '')));
  ad text; alan text; par text[]; uz text; yeni text;
  uzanti_hata jsonb := '{"con":"com","cpm":"com","vom":"com","xom":"com","cim":"com","comm":"com","c0m":"com","ocm":"com","om":"com","cmo":"com","co":"com","cm":"com","nte":"net","ner":"net","ogr":"org","orgg":"org"}'::jsonb;
  alan_hata jsonb := '{"gmial.com":"gmail.com","gmai.com":"gmail.com","gmil.com":"gmail.com","gamil.com":"gmail.com","gmaill.com":"gmail.com","hotmai.com":"hotmail.com","hotmial.com":"hotmail.com","hotmaill.com":"hotmail.com","hotmil.com":"hotmail.com","outlok.com":"outlook.com","outllook.com":"outlook.com","iclod.com":"icloud.com","icoud.com":"icloud.com","windowslive.com":"hotmail.com"}'::jsonb;
begin
  if s = '' or s like '%@silindi.invalid' then return null; end if;
  if s !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' then return 'GEÇERSİZ'; end if;
  ad   := left(s, length(s) - position('@' in reverse(s)));
  alan := right(s, position('@' in reverse(s)) - 1);
  if alan_hata ? alan then return ad || '@' || (alan_hata ->> alan); end if;
  par := string_to_array(alan, '.');
  uz  := par[array_length(par, 1)];
  if uzanti_hata ? uz then
    par[array_length(par, 1)] := uzanti_hata ->> uz;
    return ad || '@' || array_to_string(par, '.');
  end if;
  if uz !~ '^[a-z]{2,}$' then return 'GEÇERSİZ'; end if;
  return null;
end $$;

comment on function oyun_yonetim.eposta_oneri(text) is
  'Yazım hatalı e-posta adresi için doğrusunu önerir; sorun yoksa NULL döner.';

-- Yönetim listesi: adresi hatalı olduğu için şifresini yenileyemeyecek hesaplar.
create or replace view oyun_yonetim.eposta_supheli as
select p.id as user_id, p.kad, p.ad_soyad, u.email,
       oyun_yonetim.eposta_oneri(u.email) as oneri,
       p.olusturma, p.son_gorulme, p.yasakli
  from oyun.profiller p
  join auth.users u on u.id = p.id
 where oyun_yonetim.eposta_oneri(u.email) is not null
 order by p.son_gorulme desc nulls last;

comment on view oyun_yonetim.eposta_supheli is
  'E-posta adresi yazım hatalı görünen hesaplar. Şifre yenileme kodu bu adreslere ulaşmaz.';
