"""Karistirici katmanlari: ayni kamera, ayni isik; yuz / sac / sakal / gozluk / ortu / kiyafet ayri ayri"""
import oyuncular as O
import kadro2 as KD
from kadro2 import *
YER='/home/claude/kisi/katman/'; os.makedirs(YER,exist_ok=True)
W_,H_,SP,KU=800,1000,20,1.25
NOTR=(96,80,64)
def boy(o): return
def kaydet(im,ad,maske=None,kap=None):
    w,h=int(W_/KU),int(H_/KU); a=np.array(im).astype(np.float32)
    if maske is not None: a[...,3]*=maske
    # onceden carpilmis kucultme
    al=a[...,3:]/255; p=np.dstack([a[...,:3]*al,a[...,3]]); p=cv2.resize(p,(w,h),interpolation=cv2.INTER_AREA); al=np.maximum(p[...,3:]/255,1e-4); Image.fromarray(np.dstack([p[...,:3]/al,p[...,3]]).clip(0,255).astype(np.uint8)).save(YER+ad+'.png')
    if kap is not None: Image.fromarray((cv2.resize(cv2.GaussianBlur(kap,(0,0),1.0),(w,h),interpolation=cv2.INTER_AREA)*255).clip(0,255).astype(np.uint8)).save(YER+ad+'_m.png')
def temel(f,donus=.24,**ek):
    q=dict(O_[f]); q.update(sac=('',NOTR),sakal=None,gozluk=None,ortu=None,kir=0); q.update(ek); q.setdefault('kasrenk',O_[f].get('kasrenk',O_[f]['sac'][1])); sahne(W_,H_,SP); y,tex=hazirla(q,donus); return q,y,tex
def boyun(q,y,tex,g):
    if q.get('ortu'): return
    boyunluk(g,tex,y); kenarsol(y)
VG={'e':'Business_Male_03','k':'Female_Adult_02'}
def tut(*adlar):
    for o in bpy.context.scene.objects:
        if o.type in('MESH','CURVES','CURVE') and not any(o.name.startswith(a) for a in adlar): o.is_holdout=True
def bas(c): studyo2(c,.82,.24)
def yap(ad,f,kaplama=False,maske=None):
    if os.path.exists(YER+ad+'.png'): return
    t=time.time()
    try: im,mk=f(); kaydet(im,ad,mk,KD.KAPLAMA if kaplama else None); os.remove('/tmp/_kt_ham.png'); print('TAMAM',ad,round(time.time()-t),flush=True)
    except Exception: import traceback; print('HATA',ad); traceback.print_exc()
def yuzK(f):
    def g(): q,y,tex=temel(f); boyun(q,y,tex,VG[q['c']]); bas(q['c']); return ciz('/tmp/_kt'),None
    return g
def sacK(f,h,on=False):
    def g():
        q,y,tex=temel(f,sac=(h,NOTR)); boyun(q,y,tex,VG[q['c']]); ek=None
        if h in('uzun','uzundalga','omuz') or on:
            kd=kiyafet(VG2[q['c']],None,None); ek=kd[:3]
            if not on: bpy.data.objects.remove(kd[3])
        hh,rr=stil(y,h,ekc=ek); egriler('sac',hh,rr,rr*.35,sacmalz(NOTR)); 
        if on: tut('sac')
        bas(q['c']); return ciz('/tmp/_kt'),None
    return g
VG2={'e':'Business_Male_03','k':'Business_Female_01'}
def sakalK(f,s):
    def g():
        q,y,tex=temel(f,sakal=s); boyun(q,y,tex,VG['e']); egriler('sakal',sakal(y,s),.000058,.00002,sacmalz(NOTR,puruz=.35,ad='sk')); bas('e'); sc=bpy.context.scene; sc.render.use_border=True; sc.render.use_crop_to_border=False; sc.render.border_min_x,sc.render.border_max_x,sc.render.border_min_y,sc.render.border_max_y=.18,.82,.30,.75; im=ciz('/tmp/_kt'); k=KD.KAPLAMA; k2=ss(.02,.55,cv2.GaussianBlur((k>0).astype(np.float32),(0,0),5)*1.6); return im,k2
    return g
def gozlukK(f,t):
    def g():
        q,y,tex=temel(f,gozluk=t); boyun(q,y,tex,VG[q['c']]); n=set(bpy.context.scene.objects); gozluk(y,t); yeni=[o for o in bpy.context.scene.objects if o not in n]; bas(q['c'])
        for o in yeni: o['gz']=1
        sc=bpy.context.scene; sc.render.use_border=True; sc.render.border_min_x,sc.render.border_max_x,sc.render.border_min_y,sc.render.border_max_y=.18,.82,.48,.80
        im=ciz2('/tmp/_kt',yeni); k=KD.KAPLAMA; return im,ss(.05,.6,cv2.GaussianBlur(cv2.dilate(k,np.ones((3,3))),(0,0),2.2)*1.5)
    return g
def ciz2(c,yeni):
    for o in yeni: o.name='sac'  # indeks 1 sayilsin
    return ciz(c)
def ortuK(f):
    def g():
        q,y,tex=temel(f,ortu=(.86,.84,.80)); P2,T,uv=ortu(); P2=orteit(P2,T,(cKDTree(np.zeros((8,3))+9),np.zeros((8,3))+9,np.zeros((8,3))),y,True); tepekes(y); o=nesne('sacortu',P2,T,uv,kumasmalz('Female_Adult_06','f202_head',(1.0,1.0,1.0),.72),sub=1); o.modifiers[0].uv_smooth='PRESERVE_BOUNDARIES'; tut('sacortu'); bas('k')
        for o in bpy.context.scene.objects:
            if o.name.startswith('sacortu'): o.name='sac.ortu'
        return ciz('/tmp/_kt'),None
    return g
def giyK(c,ad,renk,f):
    def g():
        q,y,tex=temel(f); kd=kiyafet(ad,renk,None if ad=='Female_Adult_06' else elten(tex,ad)); boyunluk(ad,tex,y); 
        for o in bpy.context.scene.objects: 
            if o.name.startswith('boyun'): o.is_holdout=ad not in ACIK
        tut('govde','boyun') if ad in ACIK else tut('govde'); bas(c); return ciz('/tmp/_kt'),None
    return g
ACIK=()
O_={q['ad']:q for q in O.E_+O.K_}
YE,YK=['e01','e02','e03'],['k01','k05','k02']
SE,SK_=['yan','geri','modern','kisa','kivircik'],['uzundalga','kut','altopuz','kisakadin']
SA=['kirli','kisa','gur','biyik','keci']; GZ=['metal','kemik','gunes']
from oyuncular import LAC,KOM,GRI,BOR,hue,ard
GE=[('g1','Business_Male_01',LAC),('g2','Business_Male_03',KOM),('g3','Business_Male_05',None),('g4','Male_Adult_13',None),('g5','Male_Adult_12',None),('g6','Male_Adult_03',None)]
GK=[('g1','Business_Female_01',None),('g2','Business_Female_02',None),('g3','Business_Female_03',None),('g4','Female_Adult_05',None),('g5','Female_Adult_02',None),('g6','Business_Female_01',BOR)]
if __name__=='__main__':
    dene=sys.argv[1:] 
    IS=[]
    for f in YE:
        IS.append((f,yuzK(f),0)); IS+=[(f'{f}_s_{h}',sacK(f,h),1) for h in SE]+[(f'{f}_b_{s}',sakalK(f,s),1) for s in SA]+[(f'{f}_z_{t}',gozlukK(f,t),0) for t in GZ]
    IS+=[(f'e_{n}',giyK('e',a,r,'e01'),0) for n,a,r in GE]
    for f in YK:
        IS.append((f,yuzK(f),0)); IS+=[(f'{f}_s_{h}',sacK(f,h),1) for h in SK_]+[(f'{f}_o_{h}',sacK(f,h,True),1) for h in SK_[:1]]+[(f'{f}_z_{t}',gozlukK(f,t),0) for t in GZ]+[(f'{f}_ortu',ortuK(f),1)]
    IS+=[(f'k_{n}',giyK('k',a,r,'k01'),0) for n,a,r in GK]
    print(len(IS))
    for ad,f,kp in IS:
        if dene and ad not in dene: continue
        yap(ad,f,bool(kp))
