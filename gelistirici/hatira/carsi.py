from ortak import *
# Çarşı: beş basamakla çıkılan revaklı eski çarşı, altı dükkân, üstünde cumbalı ahşap evler (esnaf, halk, STK ve teşkilat ziyaretleri)
# kullanım: python3 carsi.py 1620 2025 72 ../../is/carsi.png     Basamak ölçüsü (.155/.42) hatira.js yerlesim() ile AYNI kalmalı.
W,H,SP=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]);temel()
MT.update(yer=tas('yer','#8f8574','#b5a990',.6,.6,(.34,.2,.012),.3,False,.3,.45),bas=tas('bas','#bfb39b','#dfd5c0',.55,.7,(1.6,.16,.004),.14,False,.4,.7),golge=duz('golge','#5f574b',.8),tas_=tas('tas_','#c0a67f','#dcc7a2',.7,.6,(.62,.3,.012),.3,True,.4,.5),tasd=tas('tasd','#a88f6c','#c6ae88',.7,.6,(.5,.26,.012),.3,True,.4,.5),
 siva=tas('siva','#ead9b8','#f5ead2',.8,.9,None,.12),siva2=tas('siva2','#c98f73','#dba98c',.8,.9,None,.12),siva3=tas('siva3','#a9bdb4','#c2d2c9',.8,.9,None,.12),ahsap=duz('ahsap','#5a3a22',.55),ahsd=duz('ahsd','#3c2616',.6),kiremit=tas('kiremit','#94492d','#b9633e',.7,3,(.24,.3,.03),.4,False),ic=duz('ic','#e9b36c',.6,0,.75),icd=duz('icd','#4a3322',.8),
 bakir=duz('bakir','#c06a35',.25,.95),por=duz('por','#e8791a',.5),elma=duz('elma','#b3161d',.35),limon=duz('limon','#efc526',.45),yesl=duz('yesl','#5c8a2c',.6),ekmek=duz('ekmek','#b9793a',.75),kasa=duz('kasa','#a67a4a',.8),tente1=duz('tente1','#9e2a2b',.8),tente2=duz('tente2','#f1e6d0',.8),tente3=duz('tente3','#2f5d50',.8),tente4=duz('tente4','#27496d',.8),ampul=duz('ampul','#ffdf9e',.4,0,14),harf=duz('harf','#f3dca4',.4,.5),tabela=duz('tabela','#2c1c12',.5),cini=duz('cini','#2a7f8e',.25),mor=duz('mor','#7a3f8f',.6))
NB,rh,rd=5,.155,.42;P=NB*rh;D=NB*rd
box('yer',0,-30,-.3,90,60,.3)
for i in range(NB):
    box('bas',0,i*rd+(D-i*rd)/2,i*rh,30,D-i*rd,rh);box('golge',0,i*rd-.01,i*rh,29.9,.016,.03)
box('bas',0,D+4,0,40,8,P)
n,g=7,2.5;yk=D+1.0;yd=yk+1.6;KH=2.35
def kemer(m,x,y,z,ac,t,kal,ust):   # iki ayak arası sivri kemer dolgusu
    v,f=V.setdefault(m,([],[]));N=14;r=ac/2
    def yuk(a):u=abs(a)/r;return z+(1-u**1.75)*r*1.08
    pts=[(-r+ac*k/N) for k in range(N+1)]
    for k in range(N):
        a,b=pts[k],pts[k+1];i=len(v);q=[(x+a,yuk(a)),(x+b,yuk(b)),(x+b,ust),(x+a,ust)]
        v+=[(p[0],y-kal/2,p[1]) for p in q]+[(p[0],y+kal/2,p[1]) for p in q];f+=[(i,i+1,i+2,i+3),(i+7,i+6,i+5,i+4),(i+1,i,i+4,i+5)]
ust=P+KH+1.55
for i in range(n+1):
    x=(i-n/2)*g;box('tas_',x,yk,P,.42,.46,KH);box('tasd',x,yk,P,.54,.58,.22);box('tasd',x,yk,P+KH-.1,.56,.6,.16)
for i in range(n):
    x=(i-n/2+.5)*g;kemer('tas_',x,yk,P+KH,g-.42,0,.44,ust)
box('tas_',0,yk,P+KH,n*g+.42,.40,.0001)
for i in range(n+1):box('tas_',(i-n/2)*g,yk,P+KH,.42,.44,1.55)
box('tasd',0,yk-.04,ust,n*g+1,.66,.16);box('ahsd',0,yk+1,ust-.12,n*g,2.2,.1)
AD=['BAKIRCI','KİTABEVİ','FIRIN','KURUYEMİŞ','MANAV','TERZİ','AKTAR'];TN=['tente4','tente3','tente1','tente3','tente1','tente4','tente3']
for i in range(n):
    x=(i-n/2+.5)*g;y=yd
    box('icd',x,y+2.2,P,g,.1,3.2);box('siva',x-g/2,y+1.1,P,.12,2.2,3.2);box('ahsap',x,y,P+2.45,g,.14,.75);box('ahsd',x,y-.05,P,g,.12,.5)
    box('ic',x,y+2.1,P+.7,g-.3,.04,1.7);box('ahsap',x,y+1.2,P+3.1,g,2.4,.08)
    for q in(-1,1):box('ahsap',x+q*(g/2-.12),y-.03,P,.14,.14,2.6)
    for k in range(3):
        box('ahsap',x,y+1.95,P+.8+k*.55,g-.3,.3,.04)
        for j in range(11):
            m=random.choice({0:['bakir'],1:['tente1','tente4','cini','yesl','limon'],2:['ekmek'],3:['kasa','ekmek','bakir'],4:['yesl','limon','elma'],5:['tente1','mor','cini','tente2'],6:['bakir','yesl','tente1','limon']}[i]);h=U(.16,.36);box(m,x-1+j*.2,y+1.85,P+.84+k*.55,.15,.18,h)
    box('tabela',x,y-.1,P+2.62,g-.5,.05,.42);yazi(AD[i],x,y-.14,P+2.83,.25,'harf',kal=.01)
    # tente: kemerin altından öne sarkan çizgili bez
    if i in(1,2,4,5):
        N=10;v0=[]
        for k in range(N):
            m=TN[i] if k%2 else 'tente2';a=x-(g-.5)/2+k*(g-.5)/N;b=a+(g-.5)/N;v,f=V.setdefault(m,([],[]));j=len(v);v+=[(a,yk+1.5,P+2.55),(b,yk+1.5,P+2.55),(b,yk+.55,P+2.12),(a,yk+.55,P+2.12),(b,yk+.55,P+1.94),(a,yk+.55,P+1.94)];f+=[(j,j+1,j+2,j+3),(j+3,j+2,j+4,j+5)]
    # tezgâh
    if i in(2,3,4,6):
        for r in range(2):
            for k in range(3):
                X=x-.72+k*.72;Y=y-.55+r*.4;Z=P+.45+r*.22;box('kasa',X,Y,Z-.45-r*.22,.62,.38,.45+r*.22);box('ahsap',X,Y-.19,Z,.66,.02,.1)
                m={2:'ekmek',3:random.choice(['kasa','ekmek','bakir']),4:['por','elma','limon','yesl','por','elma'][r*3+k],6:random.choice(['limon','elma','yesl','bakir'])}[i]
                for _ in range(26):
                    a,b=U(-.26,.26),U(-.15,.15);s=.055 if i==4 else .04;sil(m,X+a,Y+b,Z+.0+U(0,.05),s*.6,s*.55,8,s);sil(m,X+a,Y+b,Z+.05+U(0,.03)+s*.5,s,s*.7,8,s*.45)
    if i==0:
        for k in range(9):
            X=x-.9+k*.22;Z=P+U(1.7,2.1);sil('bakir',X,y-.25,Z,.05,.12,14,.1);box('koyu',X,y-.25,Z+.12,.006,.006,P+2.5-Z-.12)
    # fener
    sil('koyu',x,yk+.1,P+KH+.95,.008,.3,6);sil('bakir',x,yk+.1,P+KH+.8,.085,.16,8,.04);sil('ampul',x,yk+.1,P+KH+.74,.05,.06,10);alan(x,yd-.35,P+2.3,(18,0,0),1.7,.5,26,'#ffd9a0')
# üst kat: cumbalı evler
Z0=ust+.16
for i,(x,w,m,h) in enumerate(((-7.6,4.4,'siva3',3.4),(-3.3,4.0,'siva',3.9),(1.0,4.4,'siva2',3.5),(5.6,4.6,'siva',3.7),(10.4,4.8,'siva3',3.5))):
    y=yk+.5;box(m,x,y+3,Z0,w-.06,6,h);box('ahsap',x,y+2.9,Z0+h,w+.3,6.5,.12)
    v,f=V.setdefault('kiremit',([],[]));j=len(v);v+=[(x-w/2-.3,y-.6,Z0+h+.12),(x+w/2+.3,y-.6,Z0+h+.12),(x+w/2+.3,y+3,Z0+h+1.3),(x-w/2-.3,y+3,Z0+h+1.3)];f.append((j,j+1,j+2,j+3));box('ahsd',x,y-.6,Z0+h+.02,w+.6,.08,.13)
    cw=1.9;box(m,x,y-.25,Z0+.5,cw,.8,h-.9);box('ahsap',x,y-.25,Z0+.4,cw+.12,.92,.12);box('ahsap',x,y-.25,Z0+h-.42,cw+.12,.92,.12)
    for q in(-1,1):box('ahsap',x+q*cw/2,y-.65,Z0+.5,.1,.08,h-.9);[box('ahsd',x+q*.6,y-.35+.12*t,Z0+.4-.13*(t+1),.1,.5-.12*t,.13) for t in range(3)]
    def pen(X,Y,Zz,ww,hh):
        box('beyaz' if 0 else 'tente2',X,Y,Zz-.06,ww+.16,.05,hh+.12);box('cam',X,Y-.03,Zz,ww,.03,hh);box('tente2',X,Y-.05,Zz,.045,.03,hh);box('tente2',X,Y-.05,Zz+hh*.62,ww,.03,.045)
    for q in(-.45,.45):pen(x+q,y-.66,Z0+.95,.62,1.45)
    for q in(-1,1):
        X=x+q*(w/2-.55);pen(X,y-.02,Z0+.95,.62,1.4);[box('ahsap',X+r*.47,y-.06,Z0+.9,.26,.04,1.5) for r in(-1,1)]
    box('ahsd',x,y-.72,Z0+.72,1.7,.2,.1)
    for k in range(60):
        X=x+U(-.8,.8);sil(random.choice(['yap1','yap2']),X,y-.78+U(-.06,.06),Z0+.8+U(0,.1),.035,.05,5,.01);
        if k%3==0:sil(random.choice(['elma','tente2','mor']),X,y-.84,Z0+.9+U(0,.08),.03,.03,7,.04)
# ışık zinciri: önde iki sıra ampul
for (y0,zz,sar) in((-.2,4.7,.42),(yk-1.0,4.95,.35)):
    for s in range(-3,4):
        for k in range(12):
            u=k/12;X=(s+u-.5)*2.6;Z=zz-sar*4*u*(1-u);box('koyu',X,y0,Z,.22,.012,.012)
            if k%2==0:sil('ampul',X,y0,Z-.08,.03,.07,8)
# saksılar
for q in(-1,1):
    for r in(0,1):
        X,Y=q*(3.35+r*1.7),D+.35;sil('siva2',X,Y,P,.17,.38,18,.25);sil('siva2',X,Y,P+.36,.28,.06,18)
ormanla([(q*(3.35+r*1.7),D+.35,P+.1,1.25) for q in(-1,1) for r in(0,1)])
bayrak(1.25,yk-.42,P+KH+.35,2.9,1.35)
yaz(('kirmizi',));gok('#f3dcc0','#b9cbe0','#5e8cc4',.95,.6);gunes((54,0,-38),3.9,'#ffdcae',1.4)
iz=kamera(0,-9,1.95,38,W,H,.6,0,0,9.6,.9);ciz(sys.argv[4],SP,.12)
