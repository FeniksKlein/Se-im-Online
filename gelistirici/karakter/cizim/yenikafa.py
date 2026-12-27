"""python3 yenikafa.py <surec> <adet> [ad ...]  -> kafa/ (yeni sac, sakal ve yuzler)"""
import kafalar as KF
from kafalar import *
import yenisac as YS
KF.stil=YS.stil; KF.sakal=YS.sakal
try:
    from yenioyuncu import YENI; O_.update({q['ad']:q for q in YENI})
except ImportError: YENI=[]
O_['k12']=dict(O_['k12'],boyun=1)   # dokusundaki kolye izi silinir
def yuzsac(f,s):
    q=kisi(f,s); c=q['c']; sahne(W_,H_,15); y,tex=hazirla(q,.20); y.o.name='kafa'; kenarsol(y); ek=None
    if s in YS.UZUN+['orgu']:
        kd=kiyafet('Business_Female_01' if c=='k' else 'Business_Male_01',None,None,kol=40); ek=yuzeyal(kd[3]); bpy.data.objects.remove(kd[3])
    if s: sk=q.get('sacek',{}) if s=='yan' else {}; hh,rr=YS.stil(y,s,ekc=ek,yog=.60 if s not in YS.UZUN else .48,**sk); egriler('sac',hh,rr*2.,rr*.8,sacmalz(KOYU_))
    ortam(c); return ikili(1.24,1.92,.30) if s else cek(1.30,1.86,.30)
def sakalli(f,s):
    q=kisi(f,'',{'uzun':'gur','kirlibiyik':'kirli','favori':'biyik'}.get(s,s if s in SB else 'biyik')); sahne(W_,H_,14); y,tex=hazirla(q,.20); y.o.name='kafa'; kenarsol(y); egriler('sakal',YS.sakal(y,s),.000062,.000024,sacmalz(KOYU_,puruz=.35,ad='sk')); ortam('e'); a,ix,b=ikili(1.50,1.75,.11,'sakal',.35)
    k=(ix==1).astype(np.float32); o=ss(.02,.55,cv2.GaussianBlur(k,(0,0),3.4)*1.6); a=a.copy(); a[...,3]=(a[...,3]*o).clip(0,255).astype(np.uint8); return a,ix,b
def isle(ad):
    f=ad[:3]; k=ad[4:]
    return ortulu(f) if k=='ortu' else sakalli(f,k[2:]) if k.startswith('b_') else yuzsac(f,k)
if __name__=='__main__':
    for n,ad in enumerate(SEC):
        if n%ADET!=SUREC or os.path.exists(YK+ad+'_m.png'): continue
        t=time.time()
        try: yaz_(ad,*isle(ad)); print('TAMAM',ad,round(time.time()-t),flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc(); sys.stdout.flush()
