from cek3 import calis
import os
from PIL import Image
os.makedirs('/tmp/k',exist_ok=True)
D='/home/claude/se-im-online/docs/karakter/oda/'
calis([(D+'sol_logo.webp',1000,1120,"c.width=1000;c.height=1120;const s=AMBLEM;window.AMBLEM=()=>{};const x=c.getContext('2d');const F=x.fillText;x.fillText=()=>{};await CERCEVE(x,'logo')"),
 (D+'sol_tugra.webp',1000,1120,"c.width=1000;c.height=1120;await CERCEVE(c.getContext('2d'),'tugra')")],.9)
sac=['kisa','asker','yan','dalga','kivir','uzune']; L=[]
import json
ks=[('e01','kisa'),('e02','asker')]
kf=sorted(os.listdir('/home/claude/se-im-online/docs/karakter/kafa')); 
var={}
for f in kf:
    y,_,r=f[:-5].partition('_')
    if r!='ortu' and not r.startswith('b_'): var.setdefault(r,[]).append(y)
print({k:len(v) for k,v in var.items()})
i=0
for r,v in var.items():
    y=v[len(v)//2]; e=y[0]=='e'; giy='e1.0~ea1.0~es1.0~~~~~~' if e else 'k1.0~ka1.0~ks4.0~~~~~~'
    kod=f"K1~{y}~2~{r}~{i%6}~~{giy}~{'esk' if e else 'ksk'}.{i%3}"
    L.append((f'/tmp/k/{i:02d}.webp',200,248,f"await KRK.ciz(c,'{kod}','yakin')")); L.append((f'/tmp/k/m{i:02d}.webp',132,146,f"const u=await KRK.mini('{kod}');const im=new Image();im.src=u;await im.decode();c.width=132;c.height=146;c.getContext('2d').drawImage(im,0,0)")); i+=1
calis(L)
n=i; im=Image.new('RGB',(10*200,((n+9)//10)*394),(90,98,120))
for j in range(n):
    a=Image.open(f'/tmp/k/{j:02d}.webp').convert('RGBA'); im.paste(a,(j%10*200,j//10*394),a); a=Image.open(f'/tmp/k/m{j:02d}.webp').convert('RGBA'); im.paste(a,(j%10*200+34,j//10*394+248),a)
im.save('/tmp/k/hepsi.png'); print(n)
