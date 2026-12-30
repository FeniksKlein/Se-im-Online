from ortak import *
W,H,SP=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]);temel()
MT.update(golge=duz('golge','#7d7263',.8),trav=tas('trav','#cfbd9b','#e8dabf',.62,.35,(1.5,.62,.012),.18,True,.4),travd=tas('travd','#c0ab86','#dac9a8',.66,.5,(1.2,.6,.014),.2,True,.4),bas=tas('bas','#c9bda6','#e3d9c4',.5,.6,(1.8,.17,.004),.1,False,.3,.75),meyd=tas('meyd','#b5a88f','#d0c4ab',.42,.5,(1,1,.012,0),.08,False,.4,.6),kzl=tas('kzl','#7d3a30','#96493c',.42,.8,(1,1,.012,0),.06),kara=tas('kara','#2f2c2a','#45403c',.4,.8,(1,1,.012,0),.06),sari=tas('sari','#b98f4c','#cfa763',.42,.8,(1,1,.012,0),.06))
box('meyd',0,-60,-.3,130,120,.3)
# tören meydanı: kilim desenli taş kuşaklar
for i in range(-9,10):
    x=i*6
    for y in range(-60,-2,1):
        if (y%6)==0:continue
        box('kzl' if i%2 else 'kara',x,y,-.0,.34,.98,.004)
for j in range(-10,0):
    y=j*6
    for k in range(-60,61):
        if k%6==0:box('sari',k,y,0,.98,.98,.005)
        else:box('kara' if j%2 else 'kzl',k,y,0,.98,.34,.004)
    for i in range(-10,10):
        cx,cy=i*6+3,y+3
        for r,m in((1.35,'kzl'),(.95,'meyd'),(.6,'sari')):
            v,f=V.setdefault(m,([],[]));q=len(v);z=.004+.002*(1.4-r);v+=[(cx-r,cy,z),(cx,cy-r,z),(cx+r,cy,z),(cx,cy+r,z)];f.append((q,q+1,q+2,q+3))
# 42 basamak
NB,rh,rd=42,.142,.32;P=NB*rh;D=NB*rd
for i in range(NB):box('bas',0,i*rd+(D-i*rd)/2,i*rh,34,D-i*rd,rh);box('golge',0,i*rd-.012,i*rh,33.9,.02,.045)
for q in(-1,1):
    box('trav',q*21.2,D/2+.6,0,8.4,D+1.2,5.0);box('travd',q*21.2,D/2+.6,5.0,8.8,D+1.6,.35);box('travd',q*21.2,-.04,.6,7.4,.1,3.9)
    # kabartma: savaş sahnesi (soyut figürler)
    for i in range(34):
        x=q*21.2-3.4+i*.206+U(-.05,.05);h=U(1.4,2.5);sil('trav',x,-.1,.8+U(0,.5),.17,h*.72,9,.11);sil('trav',x+U(-.05,.05),-.12,.8+h*.8,.12,.26,9,.1)
    for i in range(7):box('trav',q*21.2-3+i,-.12,2.6+U(-.4,.4),1.1,.08,.12,0)
# hitabet kürsüsü (merdivenin ortası)
box('trav',0,D*.5,P*.38,2.8,2.4,2.9);box('travd',0,D*.5-1.22,P*.38+.5,2.0,.06,1.9)
box('trav',0,D+30,0,56,60,P);box('travd',0,D+27,P,44.5,56,.45);PP=P+.45;yo=D+1.2;w,d=41.65,57.35;c=1.85;HH=14.4
box('travd',0,yo+d/2,PP,w-9,d-9,HH)
for i in range(8):
    x=-w/2+c/2+i*(w-c)/7;box('trav',x,yo+c/2,PP,c,c,HH)
for i in range(1,14):
    for q in(-1,1):box('trav',q*(w/2-c/2),yo+c/2+i*(d-c)/13,PP,c,c,HH)
z=PP+HH;box('trav',0,yo+d/2,z,w+.4,d+.4,1.7);box('travd',0,yo+d/2,z+1.7,w-.2,d-.2,.3);box('trav',0,yo+d/2,z+2.0,w+1.0,d+1.0,.75);box('travd',0,yo+d/2,z+2.75,w-1,d-1,1.2)
for i in range(60):box('travd',-w/2+.35+i*(w-.7)/59,yo-.24,z+1.72,.34,.12,.26)
fy=yo+4.5
for q in(-1,0,1):
    box('travd',q*6,fy-.1,PP,4.5,.3,12.4);box('koyu',q*6,fy-.27,PP,3.9,.1,11.9)
    for k in range(1,14):box('bronz',q*6,fy-.36,PP+k*.85,3.9,.09,.1)
    for k in range(-3,4):box('bronz',q*6+k*.62,fy-.36,PP,.1,.09,11.9)
for q in(-1,1):   # Gençliğe Hitabe ve Onuncu Yıl Nutku: altın yaldızlı yazıt (uzaktan satır olarak)
    box('trav',q*13.2,fy-.08,PP+2.2,5.6,.2,9.2)
    for k in range(27):
        x=q*13.2-2.4
        while x<q*13.2+2.3:
            g=U(.16,.6);box('altin',x+g/2,fy-.19,PP+10.8-k*.31,min(g,q*13.2+2.4-x),.02,.13);x+=g+.12
# yan revaklar ve kuleler
for q in(-1,1):
    X=q*47;box('trav',X+q*3,-26,0,.8,52,7.2);box('trav',X,-26,6.4,7,52,.9);box('travd',X,-26,7.3,7.4,52.4,.35)
    for i in range(18):box('trav',X-q*3,-51+i*3,0,.85,.85,6.4)
    for y in(-1,):
        box('trav',X,y+4,0,8.5,8.5,9.2);v,f=V.setdefault('travd',([],[]));i=len(v);a=4.6;v+=[(X-a,y+4-a,9.2),(X+a,y+4-a,9.2),(X+a,y+4+a,9.2),(X-a,y+4+a,9.2),(X,y+4,12.4)];f+=[(i,i+1,i+4),(i+1,i+2,i+4),(i+2,i+3,i+4),(i+3,i,i+4)]
        sil('bronz',X,y+4,12.3,.12,2.8,8,.02);box('koyu',X,y-.28,0,2.6,.06,5.2)
ormanla([(q*U(31,60),U(12,70),0,U(8,14)) for q in(-1,1) for _ in range(38)])
yaz();gok('#dfe3e4','#a9c4de','#4f82bd',.85,.75);gunes((52,0,-38),4.6,'#ffe0b4',.8)
iz=kamera(-.6,-36.5,1.62,50,W,H,.655)
Y=-27.0;K={'grup':[iz(x,Y-abs(x)*.06,0) for x in(-3.15,-2.4,-1.65,-.9,.95,1.7,2.45,3.2)],'celenk':iz(0,Y-.55,0),'tek':iz(-.9,-29.5,0)};json.dump(K,open('anit.json','w'));print(K)
ciz(sys.argv[4],SP,.1)
