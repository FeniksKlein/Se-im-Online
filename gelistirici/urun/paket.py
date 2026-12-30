import glob,os,sys,numpy as np
from PIL import Image,ImageFilter
o='../../docs/urun/'; H='/tmp/urun/'; k={os.path.basename(f)[:-4] for f in glob.glob(H+'*.png')}
def ortala(im):
    a=np.asarray(im,np.float32); b=np.asarray(im.filter(ImageFilter.GaussianBlur(im.width/60)),np.float32); d=np.abs(a-b).max(2)>9; W=im.width
    x=np.where(d.sum(0)>2)[0]; y=np.where(d.sum(1)>2)[0]
    if len(x)<5: return im
    x0,x1,y0,y1=x[0],x[-1],y[0],y[-1]; s=min(W,int(max(x1-x0,y1-y0)*1.13)); cx,cy=(x0+x1)/2,(y0+y1)/2+s*.01; l=int(min(max(0,cx-s/2),W-s)); t=int(min(max(0,cy-s/2),W-s)); return im.crop((l,t,l+s,t+s))
for ad in k|{os.path.basename(f)[:-4] for f in glob.glob('/tmp/urun/*.png')}:
    f=H+ad+'.png' if ad in k else '/tmp/urun/%s.png'%ad; ortala(Image.open(f).convert('RGB')).resize((480,480),Image.LANCZOS).save(o+ad+'.webp',quality=82,method=6)
print(len(k),'son',len(os.listdir(o)),sum(os.path.getsize(o+f) for f in os.listdir(o))//1024,'KB')
