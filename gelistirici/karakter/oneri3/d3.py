from cek3 import calis
from PIL import Image
F='/home/claude/se-im-online/docs/karakter/foto/'
def kisi(ad,kod,bol): return (F+ad+'.webp',480,640,f"const q=document.createElement('canvas');q.dataset.w=480;q.dataset.h=640;await KRK.ciz(q,'{kod}','{bol}');c.width=480;c.height=640;const x=c.getContext('2d'),g=x.createRadialGradient(240,230,40,240,300,520);g.addColorStop(0,'#f3f1ee');g.addColorStop(1,'#dcd7d1');x.fillStyle=g;x.fillRect(0,0,480,640);x.drawImage(q,0,0)")
def oda(ad,y,kes): return (F+ad+'.webp',480,480,f"await KRK.oda(c,{y},[],{{foto:true,kes:{kes}}});")
Y="{duvar:'duvar_krem',%s}"
P="_parti:{renk:'#167884',amblem:'yildiz',kisa:'PARTİN'}"
e="K1~e01~2~kisa~1~~e1.0~ea1.0~es1.0~~kr~~~~1"
L=[kisi('e25_3','K1~e05~2~yan~2~~e25.3~ea1.0~es1.0~~~~~~1','ust')]
for i,(y,s) in enumerate((('e01','kisa'),('e09','asker'),('e12','yan'))): L.append(kisi(f'esk_{i}',f'K1~{y}~{2+i}~{s}~{i*2}~{["","pos","pala"][i]}~{["e25.3","e25.1","e25.0"][i]}~ea1.0~es1.0~~~~~~1~esk.{i}','yakin'))
for i,(y,s) in enumerate((('k03','omuz'),('k05','uzundalga'),('k09','topuz'))): L.append(kisi(f'ksk_{i}',f'K1~{y}~{1+i}~{s}~{i+1}~~k1.0~ka1.0~ks4.0~~~~~~~ksk.{i}','yakin'))
L+=[oda('bayrak_parti',Y%("parti:'bayrak_parti',"+P),'[0,60,620,620]'),oda('sol_logo',Y%("sol:'sol_logo',"+P),'[0,60,420,420]'),oda('sol_tugra',Y%"sol:'sol_tugra'",'[0,60,420,420]')]
calis(L,.84)
im=Image.new('RGB',(10*200,270),'white')
for i,x in enumerate(L): a=Image.open(x[0]).convert('RGB'); a.thumbnail((198,268)); im.paste(a,(i*200,0))
im.save('/tmp/k/foto.png')
