"""var olan oyun katmanlarindan yeni renk/desen (kravat, kalem etek, stiletto, kolye, gozluk). python3 ekrenk.py <docs/karakter>"""
import sys,numpy as np,cv2,math
from PIL import Image
D=sys.argv[1].rstrip('/')+'/'; W=np.array([.3,.59,.11],np.float32)
al=lambda y:np.array(Image.open(D+y+'.webp').convert('RGBA')).astype(np.float32)
def yaz(a,y,q=86): Image.fromarray(a.clip(0,255).astype(np.uint8)).save(D+y+'.webp','WEBP',quality=q,method=6,alpha_quality=90)
def boya(a,h,m=None,g=1.):
    L=a[...,:3]@W; k=a[...,3]>200; k=k if m is None else k&(m>.5); o=np.median(L[k]); t=np.clip(L/o,0,2.4)[...,None]**g*np.asarray(h,np.float32); m=np.ones(L.shape,np.float32) if m is None else m; a=a.copy(); a[...,:3]=a[...,:3]*(1-m[...,None])+t*m[...,None]; return a
# kravat: desen, dugumden asagi capraz cizgi / puantiye / kucuk kare
def kravat(ad,z,c,tip):
    for y,ol in(('giy/',1.),('mini/',132/190)):
        a=al(y+'kr0'); h,w=a.shape[:2]; Y,X=np.mgrid[0:h,0:w].astype(np.float32)/ol; z_,c_=np.array(z,np.float32),np.array(c,np.float32)
        if tip=='cizgi': k=np.clip(1.6-np.abs(((X*.8+Y)%13)-3),0,1)
        elif tip=='nokta': k=np.clip(2.0-np.hypot((X+((Y//7)%2)*3.5)%7-3.5,Y%7-3.5),0,1)
        else: k=np.clip(1.2-np.abs(((X+Y)%9)-4.5),0,1)*.7+np.clip(1.2-np.abs(((X-Y)%9)-4.5),0,1)*.7
        yaz(boya(a,(z_*(1-k[...,None].clip(0,1))+c_*k[...,None].clip(0,1)),g=.9),y+ad,88)
kravat('kr5',(28,38,78),(206,212,224),'cizgi'); kravat('kr6',(98,20,38),(238,226,216),'nokta'); kravat('kr7',(34,34,40),(168,172,180),'kare'); kravat('kr8',(20,80,68),(214,186,120),'cizgi')
def tenmask(a,w=600): m=a[:600,600:900,0]/255*(a[:600,600:900,3]/255); return cv2.resize(m,(w,1200))
def kareli(Y,X,z,c1,c2,p=30): f=lambda v,o,g:np.clip(g-np.abs((v%p)-o),0,1); K=np.clip((f(X,9,1.1)+f(X,13,1.1)+f(Y,9,1.1)+f(Y,13,1.1))*.5,0,1)[...,None]; B=np.clip((f(X,24,1.2)+f(Y,24,1.2))*.55,0,1)[...,None]; T=np.array(z,np.float32)*(1-K)+np.array(c1,np.float32)*K; return T*(1-B)+np.array(c2,np.float32)*B
Y,X=np.mgrid[0:1200,0:600].astype(np.float32)
def parca(kay,ad,h):
    a=al('giy/'+kay); g=a[:,:600]; m=1-np.clip(tenmask(a)*1.6,0,1); a[:,:600]=boya(g,h,m,.8); yaz(a,'giy/'+ad)
for ad,h in(('a_k11a',(40,40,44)),('a_k11b',(34,44,78)),('a_k11c',(120,36,50)),('a_k11d',kareli(Y,X,(112,110,110),(60,58,60),(128,60,64)))): parca('a_k4',ad,h)
for ad,h in(('s_k11a',(168,28,40)),('s_k11b',(38,50,92)),('s_k11c',(206,180,150))): parca('s_k2',ad,h); parca('s_k2f',ad+'f',h)
for y in('giy/','mini/'):
    for ad,h in(('n_siyah',(74,78,90)),('n_pembe',(226,176,172))): a=al(y+'n_inci'); yaz(boya(a,h,g=1.25),y+ad,88)
    for c in 'ek':
        a=al(y+f'g_{c}_kemik'); r=np.random.RandomState(3); n=cv2.GaussianBlur(r.randn(*a.shape[:2]).astype(np.float32),(0,0),3 if y=='giy/' else 2); n/=n.std(); T=np.where((n>.1)[...,None],np.array((150,88,40)),np.array((74,38,20))).astype(np.float32); T=cv2.GaussianBlur(T,(0,0),.8); L=a[...,:3]@W; b=a.copy(); k=np.clip((a[...,3]-110)/80,0,1)[...,None]; b[...,:3]=a[...,:3]*(1-k)+np.clip(T*(.42+L[...,None]/125),0,255)*k; yaz(b,y+f'g_{c}_baga',88)
        a=al(y+f'g_{c}_gunes'); ys,xs=np.where(a[...,3]>100); t=np.clip((np.mgrid[0:a.shape[0],0:a.shape[1]][0]-ys.min())/max(1,ys.max()-ys.min()),0,1)[...,None]; L=(a[...,:3]@W)[...,None]; b=a.copy(); b[...,:3]=np.clip((np.array((70,40,24))*(1-t)+np.array((176,112,64))*t)*(.75+L/120),0,255); b[...,3]=a[...,3]*(1-.28*t[...,0]); yaz(b,y+f'g_{c}_kahveg',88)
print('tamam')
