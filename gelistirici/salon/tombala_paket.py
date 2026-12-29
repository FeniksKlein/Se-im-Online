# tombala.py çıktısını docs/ altına koyar: salon görselleri ve iki makam odası katmanı (1000x1120, öteki eşyalarla aynı tuval) + mağaza/döşeme küçük resmi
import os
from PIL import Image,ImageDraw,ImageFilter
D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../docs/');r='/home/claude/lobi/r/';ac=lambda n:Image.open(r+n+'.png')
ac('tombala').save(D+'salon/tombala.webp',quality=84);ac('tombala').resize((468,576),1).save(D+'salon/tombala-k.webp',quality=80);ac('perde').crop((0,0,936,640)).save(D+'salon/tombala-perde.webp',quality=82)
ac('fici').resize((360,360),1).save(D+'salon/tombala-tas.webp',quality=86)
for n in('kure','cam','rozet'):ac(n).resize((400,400),1).save(D+'salon/tombala-'+n+'.webp',quality=82)
def kirp(n):i=ac(n).convert('RGBA');return i.crop(i.getchannel('A').point(lambda a:255 if a>20 else 0).getbbox())
def katman(n,boy,x,alt,golge,ad):
    i=kirp(n);i=i.resize((round(i.width*boy/i.height),boy),1);t=Image.new('RGBA',(1000,1120))
    g=Image.new('L',(1000,1120));w=i.width*golge;ImageDraw.Draw(g).ellipse((x-w/2,alt-w*.13,x+w/2,alt+w*.09),fill=120);t.paste((10,5,4,255),(0,0,1000,1120),g.filter(ImageFilter.GaussianBlur(9)));z=Image.new('RGBA',(1000,1120));z.paste(i,(round(x-i.width/2),alt-i.height));t=Image.alpha_composite(t,z);t.save(D+f'karakter/oda/{ad}.webp',quality=86);return t
k=katman('odakure',236,742,936,1.05,'ust_karkure');c=katman('odacam',690,238,1116,.6,'yer_cam')
def oda(l):
    t=Image.new('RGBA',(1000,1120))
    for a in l:t.alpha_composite(a if not isinstance(a,str) else Image.open(D+f'karakter/oda/{a}.webp').convert('RGBA'))
    return t
# küçük resim: gerçek odadan kesit
oda(['duvar_krem','perde_bordo','masa_ceviz',k]).crop((582,650,902,970)).resize((480,480),1).convert('RGB').save(D+'karakter/foto/ust_karkure.webp',quality=84)
oda(['duvar_ceviz',c]).crop((0,390,476,866)).resize((480,480),1).convert('RGB').save(D+'karakter/foto/yer_cam.webp',quality=84)
