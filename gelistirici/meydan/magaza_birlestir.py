# 30.12.2026: Hesabım binası Mağaza oldu. Yalnız o bölge yeniden çizilir, eski ana resimlerin üstüne yumuşak kenarla konur.
# Önce: sahne.py aksam|gun (kenarlık 55-100, 76-100) ve olay.py kar 1014 2060 28 55 76 100 100
import subprocess,numpy as np
from PIL import Image
D='../../docs/meydan/'
def oku(p):return np.asarray(Image.open(p).convert('RGB')).astype(np.float32)
for z,f in(('aksam','aksam_ana_1014.png'),('gun','gun_ana_1014.png'),('kar','o_kar_kar_1014.png')):
    if z!='kar':subprocess.run(['python3','sis.py',f,'/tmp/g/s_%s.png'%z,z],check=True);y=oku('/tmp/g/s_%s.png'%z)
    else:
        import cv2
        a=oku(f);h,w=a.shape[:2];g=cv2.GaussianBlur(cv2.resize(np.maximum(a-205,0),None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),w/160);y=np.clip(a+cv2.resize(g,(w,h))*.45,0,255)
    e=oku('/tmp/g/%s_ana.png'%z);H,W=e.shape[:2]
    # maske: bina ve bahçesi (yüzde 60-97 x 79-98), kenarı 26 nokta yumuşak
    X=np.arange(W);Y=np.arange(H);x0,x1,y0,y1=.605*W,.965*W,.79*H,.985*H
    m=np.minimum.outer(np.clip(np.minimum(Y-y0,y1-Y)/22,0,1),np.clip(np.minimum(X-x0,x1-X)/22,0,1))[...,None]
    b=(slice(int(.84*H),int(.95*H)),slice(int(.56*W),int(.59*W)))
    print(z,'dış bölge farkı',np.abs(y[b]-e[b]).mean().round(2))
    c=Image.fromarray(np.clip(e*(1-m)+y*m,0,255).astype(np.uint8));c.save('/tmp/g/y_%s.png'%z);c.save(D+z+'_ana.webp',quality=86,method=6)
for z in('aksam','gun'):Image.open(z+'_magaza_880.png').convert('RGB').save(D+z+'_magaza.webp',quality=80,method=6)
