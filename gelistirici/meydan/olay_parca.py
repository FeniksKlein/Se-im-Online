import os,numpy as np,cv2,sys
from PIL import Image
D='../../docs/meydan/'
def parla(im,k=.5,e=205):
    a=np.asarray(im.convert('RGB')).astype(np.float32);h,w=a.shape[:2];g=cv2.GaussianBlur(cv2.resize(np.maximum(a-e,0),None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),w/160);return Image.fromarray(np.clip(a+cv2.resize(g,(w,h))*k,0,255).astype(np.uint8))
K={'eylem':(36,41,64,60),'miting':(30,62,74,100),'kuyruk':(28,55,72,86)};KK={'miting':(30,54,74,100),'kuyruk':(28,55,72,76)}
if os.path.exists('o_kar_kar_1014.png'):parla(Image.open('o_kar_kar_1014.png'),.45).save(D+'kar_ana.webp',quality=84,method=6)
for z in('gun','aksam','kar'):
    for o in K:
        f=f'o_{o}_{z}_1014.png'
        if z=='aksam' and not os.path.exists(f):f=f'o_{o}_1014.png'
        if z=='gun' and o=='kuyruk':f='o_kuyruk_1014.png'
        if not os.path.exists(f):print('yok',f);continue
        b=KK.get(o,K[o]) if z=='kar' else K[o];im=Image.open(f).convert('RGB');W,H=im.size;bx=[round(W*b[0]/100),round(H*b[1]/100),round(W*b[2]/100),round(H*b[3]/100)]
        if z!='gun':im=parla(im,.45 if z=='kar' else .5)
        c=im.crop(bx);w,h=c.size;x=np.minimum(np.arange(w),np.arange(w)[::-1])/26;y=np.arange(h);yy=y/26 if b[3]==100 else np.minimum(y,y[::-1])/26
        m=np.minimum.outer(np.clip(yy,0,1),np.clip(x,0,1));c=c.convert('RGBA');c.putalpha(Image.fromarray((np.clip(m*1.2-.2,0,1)*255).astype(np.uint8)));c.save(f'{D}{z}_{o}.webp',quality=84,method=6);print(z,o,os.path.getsize(f'{D}{z}_{o}.webp')//1024,'KB')
