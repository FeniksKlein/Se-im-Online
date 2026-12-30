from ort import *
ceviz=gurultu('ceviz','#2b1509','#5a3218',.34,(9,9,.9),9,.12,.35,1.2);cevizk=gurultu('cevizk','#1d0e06','#3b2010',.36,(9,9,.9),9,.12,.35,1.2)
siva=gurultu('siva','#a99c86','#bdb09a',.8,(3,3,3),6,.05);mermer=gurultu('mer','#b9b2a6','#ddd7cc',.09,(1.6,1.6,1.6),9,.0,0,2.4);koyum=gurultu('km','#1c1d22','#33343b',.1,(2,2,2),9,0,0,2)
hali=gurultu('hali','#5c0f14','#7c171d',.95,(140,140,140),3,.8,mes=.004);serit=gurultu('ser','#a57a2c','#c49a48',.8,(120,120,120),3,.5);pir=mat('pir','#c89b4e',.22,1);cam=mat('cam','#ffd9a0',.4,0,5);cams=mat('cams','#ffe6bd',.4,0,14);sic=mat('sic','#ffdca6',.6,0,9);gece=mat('gece','#223b78',.3,0,1.1);siyah=mat('siy','#0c0c0e',.5)
pirp=mat('pirp','#d9b36a',.45,.3,.16);W=3.9;Y=27;H=4.3;hw=W/2
kut(mermer,0,Y/2-1,-.1,W,Y+4,.1,0)
for y in [i*2.4 for i in range(-1,13)]:
    for x in(-1,1):kut(koyum,x*1.55,y,-.0985,.34,.34,.1,0,math.pi/4)
kut(hali,0,Y/2-1,0,1.75,Y+3,.014,.004)
for s in(-1,1):kut(serit,s*.80,Y/2-1,.0135,.035,Y+3,.002,0)
kut(siva,0,Y/2-1,H,W+.4,Y+4,.1,0)
BO=3.0;KAPI=[(1,3),(-1,3)]
for s in(-1,1):
    kut(siva,s*(hw+.1),Y/2-1,0,.2,Y+4,H,0) if s<0 else None
    kut(cevizk,s*(hw-.02),Y/2-1,0,.05,Y+4,.24,.01) if s<0 else None
    kut(ceviz,s*(hw-.05),Y/2-1,H-.26,.12,Y+4,.26,.03);kut(pir,s*(hw-.105),Y/2-1,H-.3,.02,Y+4,.02,.004)
def duvar(s,y0,y1):   # panel bölümü
    L=y1-y0;m=(y0+y1)/2
    if s>0:kut(siva,s*(hw+.1),m,0,.2,L,H,0);kut(cevizk,s*(hw-.02),m,0,.05,L,.24,.01)
    kut(ceviz,s*(hw-.012),m,.2,.03,L,2.9,0);n=max(1,round(L/.75))
    for i in range(n):
        q=y0+(i+.5)*L/n
        for z,h in((.34,.75),(1.22,1.72)):
            kut(cevizk,s*(hw-.032),q,z,.03,L/n-.12,h,.012);kut(ceviz,s*(hw-.046),q,z+.07,.03,L/n-.26,h-.14,.02)
    kut(ceviz,s*(hw-.05),m,3.06,.09,L,.07,.02)
def kapi(s,y,ac=0,no=None):
    g=1.12;h=2.75
    if s>0:kut(siva,s*(hw+.1),y,h,.2,g+.3,H-h,0)
    for d in(-1,1):kut(cevizk,s*(hw-.05),y+d*(g/2+.08),0,.2,.17,h+.1,.02)
    kut(cevizk,s*(hw-.05),y,h,.2,g+.33,.2,.02);kut(ceviz,s*(hw-.09),y,h+.2,.24,g+.46,.07,.02)
    if not ac:
        for d in(-1,1):
            kut(ceviz,s*(hw+.0),y+d*g/4,0.01,.06,g/2-.006,h-.01,.004)
            for z,hh in((.18,.75),(1.1,1.45)):kut(cevizk,s*(hw-.03),y+d*g/4,z,.03,g/2-.16,hh,.012)
            silin(pir,s*(hw-.03),y+d*.06,1.05,.014,.05,ry=-s*math.pi/2);kut(pir,s*(hw-.085),y+d*.095,1.04,.018,.13,.022,.008)
    else:   # içeri açılan kanat, arkası ışıklı oda
        kut(ceviz,s*(hw+.0),y+g/4,0.01,.06,g/2-.006,h-.01,.004)
        for z,hh in((.18,.75),(1.1,1.45)):kut(cevizk,s*(hw-.03),y+g/4,z,.03,g/2-.16,hh,.012)
        a=ac;L=g/2;px,py=s*hw,y-g/2;kut(ceviz,px+math.sin(a)*L/2,py+math.cos(a)*L/2,.01,.05,L,h-.01,.004,-a)
        kut(siva,hw+1.9,y,-.02,.1,3.4,3.4,0);kut(siva,hw+1,y+1.7,0,1.9,.1,3.4,0);kut(siva,hw+1,y-1.7,0,1.9,.1,3.4,0);kut(siva,hw+1,y,3.3,2,3.4,.1,0);kut(hali,hw+1,y,-.09,2,3.4,.1,0)
        isik(hw+1.25,y+.2,1.6,420,'#ffc27a',.12);kut(cevizk,hw+1.7,y+.3,0,.35,1.3,2.4,.01)
    if no:kut(pirp,s*(hw-.10),y-g/2-.44,1.60,.05,.34,.22,.012);yazi(no,siyah,s*(hw-.128),y-g/2-.44,1.71,.17,math.pi/2,0,-s*math.pi/2)
def aplik(s,y,on=1):
    z=2.15;silin(pir,s*(hw-.05),y,z,.05,.03,ry=-s*math.pi/2);silin(pir,s*(hw-.15),y,z-.1,.012,.2);kut(pir,s*(hw-.1),y,z-.01,.12,.016,.016,.004)
    donel(cam if on else siva,[(.05,0),(.075,.06),(.085,.16),(.078,.22)],s*(hw-.15),y,z+.05)
    if on:isik(s*(hw-.17),y,z+.2,26,'#ffb46a',.06)
yy=[1.0+i*4.2 for i in range(7)]
for i,y in enumerate(yy):
    for s in(-1,1):
        kk=y+1.4
        kapi(s,kk,.62 if(s>0 and i==1) else 0,str(210+i*4-(1 if s<0 else 0)) if i<3 else None) if not(s>0 and i==1) else kapi(s,kk,.62,'214')
        duvar(s,kk+.73,kk+4.2-.73);aplik(s,kk+2.1,1 if (i%2==0 or i>4) else 0)
for s in(-1,1):duvar(s,-3,2.4-.73)
# tavan kaset + sarkıt lamba
for i in range(9):
    y=1.4+i*2.8;kut(ceviz,0,y,H-.14,W,.16,.14,.02)
for i in(2,4,6):
    y=2.8*i;silin(pir,0,y,H-.75,.012,.75);donel(cams,[(.02,0),(.17,.05),(.21,.14),(.16,.24),(.03,.27)],0,y,H-1.02);silin(pir,0,y,H-.77,.09,.03)
    isik(0,y,H-1.15,34 if i!=2 else 14,'#ffc58c',.2)
# dip pencere
kut(siva,0,Y+.6,0,W,.2,H,0);kut(gece,0,Y+.48,.9,1.9,.02,2.9,0)
for x in(-.95,-.32,.32,.95):kut(cevizk,x,Y+.44,.85,.07,.08,3.0,.01)
for z in(.85,1.9,2.9,3.8):kut(cevizk,0,Y+.44,z,2,.08,.07,.01)
isik(0,Y+.2,2.4,130,'#6f97ff',1.8,(0,0,.4),'AREA',2.8)
isik(.6,4.3,2.6,34,'#ffd9a8',.05,(1.9,5.62,1.70),'SPOT',aci=14)
if __name__=='__main__':
    v=sys.argv[1];sp=int(sys.argv[2]);k=float(sys.argv[3]) if len(sys.argv)>3 else 1
    if v=='genis':cek('koridor',int(1000*k),int(1500*k),sp,(-.25,-.9,1.62),(.12,10,1.78),24,exp=.55)
    if v=='kapi':cek('kapi',int(1000*k),int(1500*k),sp,(-.95,2.9,1.5),(1.75,6.15,1.42),24,exp=.4)
