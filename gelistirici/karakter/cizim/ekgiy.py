"""yeni.py ciktilari -> docs/karakter/{giy,mini}. python3 ekgiy.py <docs/karakter>"""
import sys,os,json,glob; sys.path[:0]=['/home/claude/kisi','/home/claude/magaza']
import numpy as np,cv2
from PIL import Image
from birlestir import on,golge
D=sys.argv[1].rstrip('/')+'/'; Y='/home/claude/kisi/dolap/'; MINI=(205,38,190); MW,MH=132,146
def kay(a,yol,q=86): Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(D+yol,'WEBP',quality=q,method=6,alpha_quality=90)
def kucuk(a): p=a.copy(); p[...,:3]*=p[...,3:]/255; p=cv2.resize(p,(600,1200),interpolation=cv2.INTER_AREA); p[...,:3]/=np.maximum(p[...,3:]/255,1e-3); return p
def gri(m): m=np.clip(m,0,255); return np.dstack([m,m,m,np.full(m.shape,255.)])
def kucult(a,b,w,h):
    x,y,bw,bh=b; f=a.astype(np.float32); f=np.dstack([f[...,:3]*f[...,3:]/255,f[...,3]]); M=np.float32([[w/bw,0,-x*w/bw],[0,h/bh,-y*h/bh]]); f=cv2.GaussianBlur(f,(0,0),max(.3,bw/w*.42)); r=cv2.warpAffine(f,M,(w,h),flags=cv2.INTER_LINEAR); r[...,:3]/=np.maximum(r[...,3:]/255,1e-3); return np.clip(r,0,255)
def mini6(a,c): x,y,w=MINI[0],MINI[1]+(22 if c=='k' else 0),MINI[2]; return kucult(a,(x,y,w,w*MH/MW),MW,MH)
def tmaske(ad):
    f=Y+ad+'_t.png'
    if not os.path.exists(f) or ad.startswith('a_e'): return None
    m=np.array(Image.open(f)).astype(np.float32)
    return cv2.GaussianBlur(cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)),(0,0),.7)
T={}; ZK={c:np.load(Y+f'zk_{c}_z.npz')['z'] for c in 'ek'}
for f in sorted(glob.glob(Y+'*.png')):
    ad=os.path.basename(f)[:-4]
    if ad.endswith('_t') or ad[:2] not in('t_','a_','s_') or ad=='t_e1a': continue
    c=ad[2]; a=np.array(Image.open(f)).astype(np.float32); mk=tmaske(ad)
    if ad[:2]=='t_':
        z=np.load(Y+ad+'_z.npz')['z']
        if not ad.startswith(('t_k25','t_k26')):   # onu acik ceket/palto: arka astar pantolonun onune gecmesin
            k=((z>7.45)&(z<90)); k[:760]=0; k[:,:330]=0; k[:,570:]=0; k=cv2.dilate(k.astype(np.uint8),np.ones((3,3),np.uint8)); a[...,3]*=1-cv2.GaussianBlur(k.astype(np.float32),(0,0),.8)
        o=a.copy(); o[...,3]*=on(z,ZK[c]); at=np.zeros((1200,1500,4),np.float32); at[:,:600]=kucuk(a); at[:400,600:1200]=kucuk(o)[:400]; at[400:1000,600:1200]=kucuk(golge(a))[400:1000]; at[:600,1200:]=gri(cv2.resize(mk,(300,600),interpolation=cv2.INTER_AREA) if mk is not None else np.zeros((600,300))); kay(at,f'giy/{ad}.webp')
        on_=np.zeros((1200,600,4),np.float32); on_[:400]=at[:400,600:1200]; m6=cv2.resize(mk if mk is not None else np.zeros((600,300),np.float32),(600,1200)); kay(np.concatenate([mini6(at[:,:600],c),mini6(on_,c),gri(mini6(np.dstack([m6]*3+[m6*0+255]),c)[...,0])],1),f'mini/{ad}.webp',84)
    else:
        p=kucuk(a); ten=mk is not None and (mk>120).sum()>120 and not ad.startswith(('a_k9','a_k10','a_k8','s_k10'))
        if ten: T[ad]=1; at=np.zeros((1200,900,4),np.float32); at[:,:600]=p; at[:600,600:]=gri(cv2.resize(mk,(300,600),interpolation=cv2.INTER_AREA)); p=at
        kay(p,f'giy/{ad}.webp')
import yenikatalog as K
j=json.load(open(D+'katman.json')); v={u['id'] for u in K.U}; j['urun']=[u for u in j['urun'] if u['id'] not in v]+[dict(id=u['id'],k=[r['k'] for r in u['r']],**({'etek':1} if u.get('etek') else {})) for u in K.U]
T.update({k:1 for k in('a_k11a','a_k11b','a_k11c','a_k11d','s_k11a','s_k11b','s_k11c','s_k11af','s_k11bf','s_k11cf')}); j['tenli'].update(T); j['ortu'].update({k:[round(a/b,3) for a,b in zip(w,(.86,.84,.80))] for k,w in K.ORT.items()}); j['elbise'].update(K.ELB); json.dump(j,open(D+'katman.json','w'),ensure_ascii=False,separators=(',',':')); print('giy tamam',T)
eks=[r['k'] for u in K.U for r in u['r'] if not r['k'].startswith('h_') and not os.path.exists(D+f"giy/{r['k']}.webp")]; print('eksik',eks)
