# Karakter katmanlarının üçte bir boyu: docs/karakter/{giy,kafa} → docs/karakter/az/{giy,kafa}. Kalabalık fotoğraflarda KRK.az bunları kullanır.
# Yeni kıyafet, yüz ya da saç eklenince yeniden çalıştır: python3 gelistirici/hatira/az.py   (var olanı atlar; hepsini yenilemek için: hepsi)
import os,sys,numpy as np
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
K=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../docs/karakter');HEPSI='hepsi' in sys.argv
def yap(p):
    d,f=p;c=f'{K}/az/{d}/{f}'
    if os.path.exists(c) and not HEPSI:return 0
    a=np.asarray(Image.open(f'{K}/{d}/{f}').convert('RGBA')).astype('float32');h,w=a.shape[:2];al=a[...,3:]/255;b=np.concatenate([a[...,:3]*al,al*255],2)
    W,H=round(w/3),round(h/3);k=np.stack([np.asarray(Image.fromarray(b[...,i]).resize((W,H),Image.BOX if w%3==0 and h%3==0 else Image.LANCZOS)) for i in range(4)],2)
    A=np.clip(k[...,3:],0,255);rgb=np.where(A>.5,k[...,:3]*255/np.maximum(A,.5),0);Image.fromarray(np.concatenate([np.clip(rgb,0,255),A],2).round().astype('uint8'),'RGBA').save(c,'WEBP',quality=80,alpha_quality=85,method=6);return os.path.getsize(c)
if __name__=='__main__':
    l=[]
    for d in('giy','kafa'):os.makedirs(f'{K}/az/{d}',exist_ok=True);l+=[(d,f) for f in sorted(os.listdir(f'{K}/{d}')) if f.endswith('.webp')]
    with ProcessPoolExecutor() as x:s=list(x.map(yap,l,chunksize=20))
    print(len(l),'dosya',sum(s)//1024,'KB')
