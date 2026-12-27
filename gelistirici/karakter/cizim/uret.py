"""Toplu uretim. Ayni yuzun butun saclari tek kurulumda cizilir. python3 uret.py <surec> <adet> [yuz...]"""
import yenikafa as Q
from yenikafa import *
TEMIZ=['k04','k06','k12','k13','k15','k20']   # boynunda kolye/yaka izi kalan eski yuzler bastan cizilir
for f_ in TEMIZ: O_[f_]['boyun']=1
SE_,SK2=SE+YS.YE,SK_+YS.YK_
ESKI_E,ESKI_K=EL,KL; YE_=[q['ad'] for q in YENI if q['c']=='e']; YK2=[q['ad'] for q in YENI if q['c']=='k']
def liste(f):
    e=f[0]=='e'; yeni=int(f[1:])>20
    if e: return ([''] if yeni else [])+(SE_ if yeni else YS.YE), (SB+YS.YB if yeni else YS.YB)
    return (SK2 if yeni or f in TEMIZ else YS.YK_), (['ortu'] if yeni or f in TEMIZ else [])
BAS=time.time(); SURE=float(os.environ.get('SURE','1e9'))
def doldu(pay=45): return time.time()-BAS>SURE-pay   # sure dolmadan yeni cizime baslama
def var(ad): return os.path.exists(YK+ad+'_m.png')
def saclar(f,L):
    gr={}
    for s in L:
        if not var(f'{f}_{s}'): gr.setdefault('yok' if not s else 'seyrek' if s=='seyrek' else 'sac',[]).append(s)
    for g_,l in gr.items():
        if doldu(60): return
        q=kisi(f,l[0]); c=q['c']; sahne(W_,H_,15); y,tex=hazirla(q,.20); y.o.name='kafa'; kenarsol(y); ek=None
        if any(s in YS.UZUN+['orgu'] for s in l): kd=kiyafet('Business_Female_01' if c=='k' else 'Business_Male_01',None,None,kol=40); ek=yuzeyal(kd[3]); bpy.data.objects.remove(kd[3])
        ortam(c)
        for s in l:
            if doldu(95 if f[0]=='k' else 60): return
            t=time.time(); bpy.context.scene.cycles.samples=15
            try:
                if s:
                    sk=q0.get('sacek',{}) if (q0:=O_[f]) and s=='yan' else {}; uz=s in YS.UZUN or s=='orgu'
                    hh,rr=YS.stil(y,s,ekc=ek if uz else None,yog=.60 if s not in YS.UZUN else .48,**sk); egriler('sac',hh,rr*2.,rr*.8,sacmalz(KOYU_)); r=ikili(1.24,1.92,.30)
                else: r=cek(1.30,1.86,.30)
                yaz_(f'{f}_{s}',*r); print('TAMAM',f'{f}_{s}',round(time.time()-t),flush=True)
            except Exception: import traceback; print('HATA',f,s); traceback.print_exc(); sys.stdout.flush()
            for o in [o for o in bpy.context.scene.objects if o.name.split('.')[0]=='sac']:
                d=o.data; bpy.data.objects.remove(o); bpy.data.hair_curves.remove(d)
if __name__=='__main__' and '--kalan' in sys.argv: pass
if __name__=='__main__':
    T=SEC or [f for z in zip(YE_+ESKI_E,YK2+[None]*4+ESKI_K) for f in z if f]
    import fcntl
    for f in T:
        if doldu(60): break
        try: kl=os.open(YK+f'.{f}.kilit',os.O_CREAT|os.O_RDWR); fcntl.flock(kl,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except OSError: continue
        s,b=liste(f); saclar(f,s)
        for x in b:
            ad=f'{f}_{x}' if x=='ortu' else f'{f}_b_{x}'
            if var(ad): continue
            if doldu(40): break
            t=time.time()
            try: yaz_(ad,*isle(ad)); print('TAMAM',ad,round(time.time()-t),flush=True)
            except Exception: import traceback; print('HATA',ad); traceback.print_exc(); sys.stdout.flush()
        os.close(kl)
