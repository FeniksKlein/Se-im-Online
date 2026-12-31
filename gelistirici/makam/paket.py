"""ham/<ad>.png + <ad>_on_m.png (+ ilb_p_m.png) -> docs/kulliye/<ad>.webp, _on, _k (il başkanında _p: parti rengi maskesi). python3 paket.py <ham> <docs/kulliye> [ad ..]"""
import sys,os,glob; from PIL import Image
H,D=sys.argv[1].rstrip('/')+'/',sys.argv[2].rstrip('/')+'/'; s=(1200,1500); T=0
for ad in sys.argv[3:] or sorted(os.path.basename(x)[:-9] for x in glob.glob(H+'*_on_m.png')):
    a=Image.open(H+ad+'.png').convert('RGB').resize(s,Image.LANCZOS); m=Image.open(H+ad+'_on_m.png').convert('L').resize(s,Image.LANCZOS).point(lambda v:255 if v>235 else 0 if v<14 else v)
    a.save(D+ad+'.webp',quality=82,method=6); o=a.copy(); o.putalpha(m); o.save(D+ad+'_on.webp',quality=82,method=6,alpha_quality=90); a.resize((480,600),Image.LANCZOS).save(D+ad+'_k.webp',quality=78,method=6); E=['','_on','_k']
    if os.path.exists(H+ad+'_p_m.png'): p=Image.new('RGBA',s,(255,255,255,0)); p.putalpha(Image.open(H+ad+'_p_m.png').convert('L').resize(s,Image.LANCZOS)); p.save(D+ad+'_p.webp',lossless=False,quality=60,alpha_quality=92,method=6); E.append('_p')
    b=[os.path.getsize(D+ad+x+'.webp')//1024 for x in E]; T+=sum(b); print(ad,b)
print('toplam KB',T)
