# Render → docs/meclis: python3 salon_paket.py 2000
import sys,numpy as np,cv2
from PIL import Image
W=sys.argv[1];D='/home/claude/feniksklein/se-im-online/docs/meclis/'
def parla(im,k,e):
    a=np.asarray(im.convert('RGB')).astype(np.float32);h,w=a.shape[:2];g=cv2.GaussianBlur(cv2.resize(np.maximum(a-e,0),None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),w/160);return Image.fromarray(np.clip(a+cv2.resize(g,(w,h))*k,0,255).astype(np.uint8))
a=Image.open(f'salon_salon_{W}.png').convert('RGBA');al=a.getchannel('A');c=parla(a,.35,215).point([round(255*(v/255)**.82) for v in range(256)]*3);f=Image.new('RGB',a.size,'#0b1022');f.paste(c,(0,0),al)
f.save(D+'salon.webp',quality=82,method=6)
# kapi.webp: oy renkleriyle dolu salonun kırpılmış hâli; ekrandan (.msl-a tuvali) alındı.
b=np.asarray(Image.open(f'salon_koltuk_{W}.png').convert('RGBA')).astype(np.float32);g=b[...,:3].mean(-1)/255;m=b[...,3]>200;q=np.percentile(g[m],[3,85]);print(q)
g=np.clip((g-q[0])/(q[1]-q[0]),0,1)**.8*.62+.38   # gölge en koyu .38, aydınlık yüz 1
o=np.dstack([g*255]*3+[b[...,3]]).clip(0,255).astype(np.uint8);Image.fromarray(o,'RGBA').save(D+'koltuk.webp',quality=80,method=6,alpha_quality=90)
Image.open('site/img/tokmak.webp').save(D+'tokmak.webp',quality=88)
