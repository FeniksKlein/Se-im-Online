"""kot etegin (a_k6) bilekte biten bacagini kalem etegin (a_k4) bacagiyla ayakkabinin icine kadar uzatir; a_k6 yeniden cizilirse bir kez calistir"""
from birlestir import *
a=np.array(Image.open(Y+'a_k6.png')).astype(np.float32); b=np.array(Image.open(Y+'a_k4.png')).astype(np.float32)
al=a[...,3]>200; y1=[np.where(al[:,s].any(1))[0].max() for s in(slice(0,450),slice(450,900))]; ye=min(y1); print('bacak sonu',y1,'k4 sonu',np.where((b[...,3]>200).any(1))[0].max())
if ye<1540:
    r0,r1=ye-120,ye-30; sa=a[r0:r1][al[r0:r1]][:,:3]; sb=b[r0:r1][b[r0:r1,:,3]>200][:,:3]; b[...,:3]=(b[...,:3]*(np.median(sa,0)/np.median(sb,0))).clip(0,255)
    # yatay hizalama: her bacak icin orta cizgi farki
    o=b.copy(); o[...]=0
    for s in(0,1):
        x0,x1=(0,450) if s==0 else (450,900); f=lambda m:np.where(m)[1].mean(); A_=a[r0:r1,x0:x1,3]>200; B_=b[r0:r1,x0:x1,3]>200; dx=f(A_)-f(B_); wa=A_.sum(1).mean(); wb=B_.sum(1).mean(); print('kayma',dx,'genislik',wa,wb); cx=x0+f(B_); M=np.float32([[1,0,dx],[0,1,0]]); t=np.zeros_like(b); t[:,x0:x1]=b[:,x0:x1]; o+=cv2.warpAffine(t,M,(900,1800),flags=cv2.INTER_LINEAR)
    w=np.clip((np.arange(1800)-(ye-70))/50,0,1)[:,None,None]; o[:ye-80]=0; c=a.copy(); pa,po=a[...,3:]/255,o[...,3:]/255; k=pa*(1-w)+po*w; c[...,:3]=np.where(k>1e-3,(a[...,:3]*pa*(1-w)+o[...,:3]*po*w)/np.maximum(k,1e-3),0); c[...,3:]=k*255; Image.fromarray(c.clip(0,255).astype(np.uint8)).save(Y+'a_k6.png')
