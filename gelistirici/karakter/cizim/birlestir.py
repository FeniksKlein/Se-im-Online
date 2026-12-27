import numpy as np,cv2
from PIL import Image
from kare import fon
Y='/home/claude/kisi/dolap/'
def al(ad): return bacak(ad,np.array(Image.open(Y+ad+'.png')).astype(np.float32)),np.load(Y+ad+'_z.npz')['z']
def tenmi(a,s=35): H=cv2.cvtColor(a[...,:3].clip(0,255).astype(np.uint8),cv2.COLOR_RGB2HSV); return (H[...,0]<22)&(H[...,1]>s)&(H[...,2]>60)&(a[...,3]>120)
HEDEF=[None]
def bacak(ad,a,sol=False):
    """kadin bacak ve ayak teni: el tenine esitle; ayakkabi ustundeki ten yumusak gecsin"""
    if ad not in('s_k2','s_k3','s_k4','a_k4','a_k6'): return a
    if HEDEF[0] is None: t=np.array(Image.open(Y+'t_k1a.png')).astype(np.float32); k=tenmi(t,45); k[:820]=0; HEDEF[0]=np.median(t[k][:,:3],0)
    m=tenmi(a,40); m[:{'a_k4':1292,'a_k6':1235}.get(ad,0)]=0
    if m.sum()<400: return a
    a=a.copy(); w=cv2.GaussianBlur(m.astype(np.float32),(0,0),1.5)[...,None]; r=HEDEF[0]/np.median(a[m][:,:3],0); a[...,:3]=a[...,:3]*(1-w)+(a[...,:3]*r).clip(0,255)*w
    if ad[0]=='s' and sol: y0=np.where((a[...,3]>200).any(1))[0][0]; ram=np.clip((np.arange(1800)-y0-2)/30,0,1)[:,None]; a[...,3]*=1-cv2.GaussianBlur(m.astype(np.float32),(0,0),2)*(1-ram)
    return a
def ust(alt,im,mk=None):
    a=im[...,3:]/255*(1 if mk is None else mk[...,None]); b=alt[...,3:]/255; o=a+b*(1-a); c=(im[...,:3]*a+alt[...,:3]*b*(1-a))/np.maximum(o,1e-4); return np.dstack([c,o*255])
def on(zt,zh):
    """giysi kafanin onunde mi (yaka)"""
    m=((zt<zh-.0005)&(zt<90)&(zh<90)).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); return cv2.GaussianBlur(m.astype(np.float32),(0,0),.8)
def golge(t,z0=905,z1=1000):
    """ust giysinin pantolona dusen yumusak golgesi"""
    a=t[...,3]/255; g=cv2.GaussianBlur(np.roll(a,14,0),(0,0),9)*.55; g[:z0-140]=0; g[:, :300]=0; g[:,600:]=0; return np.dstack([np.zeros_like(t[...,:3])+(8,9,14),g*255])
def kur(kafa,t=None,a=None,s=None,etek=False,ortu=False,anak=None):
    im=np.zeros((1800,900,4),np.float32); A=al(a) if a else None; S=al(s) if s else None
    for k in(S,A):
        if k: im=ust(im,k[0])
    if etek and S and A: im=ust(im,bacak(s,np.array(Image.open(Y+s+'.png')).astype(np.float32),True))
    T=al(t); H=al(kafa)
    if A: g=golge(T[0]); g[...,3]*=A[0][...,3]/255; im=ust(im,g)
    im=ust(im,T[0]); h=H[0].copy()
    if not ortu: k=(T[0][...,3]>200)&~tenmi(T[0],30)&(h[...,3]<250)&tenmi(np.dstack([h[...,:3],np.full(h.shape[:2],255.)]),25); k[:300]=0; h[...,3]*=1-cv2.GaussianBlur(k.astype(np.float32),(0,0),.7)
    im=ust(im,h); 
    if not ortu: im=ust(im,T[0],on(T[1],al('zk_'+kafa[2])[1]))
    return im
def res(im): return Image.fromarray(im.clip(0,255).astype(np.uint8))
if __name__=='__main__':
    a=fon(res(kur('h_e1','t_e1a','a_e1a','s_e1'))); b=fon(res(kur('h_k1','t_k1a','a_k1a','s_k1'))); c=Image.new('RGB',(1800+1300,1800)); c.paste(a,(0,0)); c.paste(b,(900,0)); c.paste(a.crop((200,60,700,760)).resize((650,910)),(1800,0)); c.paste(b.crop((200,60,700,760)).resize((650,910)),(2450,0)); c.paste(a.crop((200,800,700,1500)).resize((650,890)),(1800,910)); c.paste(b.crop((200,1200,700,1800)).resize((650,780)),(2450,910)); c.save('/tmp/d.png')
