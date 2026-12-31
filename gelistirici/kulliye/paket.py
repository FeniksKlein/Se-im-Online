"""ham/<ad>.png + <ad>_on_m.png -> docs/kulliye/<ad>.webp, <ad>_on.webp (masa ve öndeki eşya), <ad>_k.webp (küçük). python3 paket.py <ham> <docs/kulliye>"""
import sys,os; from PIL import Image,ImageFilter
H,D=sys.argv[1].rstrip('/')+'/',sys.argv[2].rstrip('/')+'/'; os.makedirs(D,exist_ok=True); BOY={'cb':1700}
for ad in('cb','cby1','cby2','basd'):
    s=(1200,BOY.get(ad,1500)); a=Image.open(H+ad+'.png').convert('RGB'); m=Image.open(H+ad+'_on_m.png').convert('L'); a=a.resize(s,Image.LANCZOS) if a.size!=s else a; m=(m.resize(s,Image.LANCZOS) if m.size!=s else m).point(lambda v:255 if v>235 else 0 if v<14 else v)
    a.save(D+ad+'.webp',quality=84,method=6); o=a.copy(); o.putalpha(m); o.save(D+ad+'_on.webp',quality=84,method=6,alpha_quality=90); k=a.resize((480,round(480*s[1]/1200)),Image.LANCZOS); k.save(D+ad+'_k.webp',quality=80,method=6); print(ad,[os.path.getsize(D+ad+x+'.webp')//1024 for x in('','_on','_k')])
