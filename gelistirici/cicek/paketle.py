from PIL import Image
import numpy as np,glob,os,shutil
C='/home/claude/kisi/cicek/'; o='/home/claude/on/'
for f in glob.glob(C+'*.png'):
    n=os.path.basename(f)[:-4]; im=Image.open(f)
    if n in('k_duvar','k_kapi','dukkan'): im=im.convert('RGB'); q=82
    else: im=im.convert('RGBA'); q=84
    if n[:2] in('u_','k_') and im.mode=='RGBA':
        a=np.array(im).astype(np.float32); h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; d=np.minimum(np.minimum(x,w-1-x)/(w*.16),np.minimum(y,h-1-y)/(h*.09)).clip(0,1); d=d*d*(3-2*d); al=a[...,3]; k=((al-150)/70).clip(0,1); a[...,3]=al*(k+(1-k)*d); im=Image.fromarray(a.astype(np.uint8))
    im.save(o+n+'.webp',quality=q,method=6)
shutil.copy('/home/claude/feniksklein/se-im-online/docs/karakter/oda/ust_orkide.webp',o+'o_orkide.webp')
t=0
for f in sorted(os.listdir(o)): s=os.path.getsize(o+f); t+=s
print(len(os.listdir(o)),t//1024,'KB')
