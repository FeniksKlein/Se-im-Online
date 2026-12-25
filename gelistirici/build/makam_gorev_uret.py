# 25.12.2026 · Makam görevleri SQL üreticisi: içerik icerik/ klasöründe. Çalıştır: python3 gelistirici/build/makam_gorev_uret.py
import json,re,runpy,sys
import os; B=os.path.dirname(os.path.abspath(__file__)); I=os.path.join(B,'..','icerik'); sys.path.insert(0,I)
from gorev_icerik import GELIR,GOREV
from dosya_icerik import D
# elçi olayları
src=open(os.path.join(I,'elci_icerik.py'),encoding='utf8').read(); a=src.index("def s(m,p"); b=src.index("assert len({k[0]"); ns={}; exec(src[a:b],ns); K=ns['K']
q=lambda x:"null" if x is None else "'"+str(x).replace("'","''")+"'"
j=lambda o:q(json.dumps(o,ensure_ascii=False))+"::jsonb"
arr=lambda l:"array["+",".join(q(x) for x in l)+"]"
GENEL_EK=['cb','tbmm','vali','bel','bakan','elci']
rows=[]
for kod,mk,bk,bas,met,sec in D:
    mk=list(mk)
    if kod in('cocuk_sorusu','elektrik_kesik','cay_diplomasisi','eski_fotograf','hediye_koc','acik_mikrofon'): mk+= [x for x in GENEL_EK if x not in mk and x!='elci']
    rows.append(f"  ({q(kod)}, {arr(mk)}, {q(bk)}, 'hepsi', {q(bas)}, {q(met)}, {j(sec)})")
for kod,bas,kos,met,sec in K: rows.append(f"  ({q('el_'+kod)}, array['elci'], null, {q(kos)}, {q(bas)}, {q(met)}, {j(sec)})")
KISA={'ek_ad7aae55ee324d':'kultur','ek_cf7e880bcda046':'cevre','ek_9be6893741ad41':'insan'}
gel=",\n".join(f"  ({q('gel_'+KISA.get(b,b)+'_'+k)}, {q(b)}, {q('Gelir: '+ad)}, {q(ac)}, {ml}, {bk}, {'true' if il else 'false'}, {j(e)})" for b,k,ad,ac,ml,bk,il,e in GELIR)
BUYUK={'cb','cb_yardimcisi','bakan','tbmm','tcmb_bsk'}
gr=[]
for mk,l in GOREV.items():
    for n,x in enumerate(l):
        o=x['o']; ek=dict(o.get('ek') or {})
        if mk not in BUYUK and not o.get('katilim'): ek['sessiz']=True
        ip=o.get('ip') or 'İstersen kısa bir not ekle.'
        ekj=j(ek) if ek else "'{}'::jsonb"
        kay=o.get('kaynak','yok')
        gr.append(f"  ({q(x['kod'])}, {q(mk)}, {q(x['kat'])}, {q(x['ad'])}, {q(x['ac'])}, {200+n}, {x['bek']}, {q(kay)}, {o.get('maliyet',0)}, {q(x['il'])}, false, {o.get('katilim',0)}, {j(x['e'])}, {j(x['ie'])}, {x['kd']}, 0, {o.get('kk',0)}, null, null, {q(ip)}, {ekj})")
sql=open(os.path.join(I,'makam_govde.sql'),encoding='utf8').read()
sql=sql.replace('--@GELIR@',gel).replace('--@GOREV@',",\n".join(gr)).replace('--@DOSYA@',",\n".join(rows))
open(os.path.join(B,'..','sql','zz_20261225_makam_gorevleri.sql'),'w',encoding='utf8').write(sql)
print(len(GELIR),len(gr),len(rows),len(sql))
