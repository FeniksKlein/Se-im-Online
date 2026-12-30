from ortak import *
# Kabul salonu: kırmızı halılı mermer merdiven, sütunlar, iki bayrak, avize (heyet görüşmeleri)
# kullanım: python3 salon.py 1620 2025 72 ../../is/salon.png     Basamak ölçüsü (.155/.42) hatira.js yerlesim() ile AYNI kalmalı.
W,H,SP=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]);temel()
MT.update(yer=tas('yer','#d8ccb6','#efe6d5',.1,.6,(1.2,1.2,.008,0),.01,False,1.6,.6),yerk=tas('yerk','#4a231c','#6b352a',.1,.7,None,.01,False,1.6),bas=tas('bas','#e2d8c7','#f6f0e4',.18,.8,(1.8,.16,.003),.02,False,1.8,.8),golge=duz('golge','#8b8070',.8),duvar=tas('duvar','#e2d5bd','#efe6d3',.45,.6,None,.03,True,1.2),
 sutun=tas('sutun','#7d4030','#a86550',.14,1.1,None,.01,False,2.4),hali=duz('hali','#8c0f1b',.95),halik=duz('halik','#c79a3e',.8),ahsap=tas('ahsap','#4a2b18','#6d4125',.3,3,None,.04),ahsd=duz('ahsd','#3a2113',.35),bez=duz('bez','#f7f1e4',.6),isik=duz('isik','#ffe2ae',.5,0,16),kristal=duz('kristal','#fff3da',.05,0,2.2),perde=duz('perde','#7b1420',.85),disari=duz('disari','#cfdff0',1,0,2.4))
NB,rh,rd=5,.155,.42;P=NB*rh;D=NB*rd;GN=11.5;YK=7.6
box('yer',0,-12,-.3,GN+6,40,.3)
for q in(-1,1):box('yerk',q*3.6,-10,0,.32,20,.004)
box('yerk',0,-1.2,0,7.2,.32,.004)
for i in range(NB):
    box('bas',0,i*rd+(D-i*rd)/2,i*rh,GN,D-i*rd,rh);box('golge',0,i*rd-.006,i*rh,GN-.02,.01,.02)
box('bas',0,D+3,0,GN,6,P)
hw=5.0   # halı
for i in range(NB):
    box('hali',0,i*rd-.012,i*rh,hw,.02,rh+.008);box('hali',0,i*rd+rd/2,(i+1)*rh,hw,rd,.01)
    for q in(-1,1):box('halik',q*(hw/2-.16),i*rd-.016,i*rh,.08,.02,rh+.01);box('halik',q*(hw/2-.16),i*rd+rd/2,(i+1)*rh+.002,.08,rd,.01)
    sil('altin',0,0,-9,.01,.01)
    v,f=V.setdefault('altin',([],[]));box('altin',0,i*rd+rd-.03,(i+1)*rh+.012,hw+.16,.018,.018)
box('hali',0,-6,.004,hw,12,.01);[box('halik',q*(hw/2-.16),-6,.007,.08,12,.01) for q in(-1,1)];box('hali',0,D+3,P,hw,6,.01)
# yan korkuluk: mermer ve pirinç
for q in(-1,1):
    X=q*(GN/2-1.55);box('bas',X,-.1,0,.42,.42,1.25);box('bas',X,-.1,1.25,.5,.5,.09);sil('altin',X,-.1,1.34,.13,.05,24,.05);sil('altin',X,-.1,1.38,.03,.5,12);sil('isik',X,-.1,1.86,.14,.24,20,.17)
yb=D+3.4
box('duvar',0,yb+.3,0,GN+2,.5,YK)
# ahşap lambri ve altın çıtalı panolar
box('ahsap',0,yb,P,GN,.1,1.25);box('ahsd',0,yb-.05,P+1.25,GN,.16,.09);box('ahsd',0,yb-.05,P,GN,.14,.16)
for i in range(9):
    x=(i-4)*1.24
    for (a,b,w,h) in((0,.34,1.0,.03),(0,1.08,1.0,.03)):box('ahsd',x,yb-.07,P+b,w,.05,h)
    for q in(-1,1):box('ahsd',x+q*.5,yb-.07,P+.34,.03,.05,.77)
for i,(x,w) in enumerate(((-3.55,2.2),(0,3.3),(3.55,2.2))):
    z0,h=P+1.62,3.3
    for t,o in((.045,0),(.02,.12)):
        for q in(-1,1):box('altin',x+q*(w/2-o),yb-.0,z0+o,t,.08,h-2*o);box('altin',x,yb,z0+(o if q<0 else h-o)-t/2,w-2*o+t,.08,t)
# orta pano: turkuaz çini zemin üstünde sekiz kollu Selçuklu yıldızları (kurum amblemi yoktur)
MT.update(cini=duz('cini','#1f7f8c',.16),cinik=duz('cinik','#123e63',.16),cinib=duz('cinib','#f0e6d0',.2))
box('cinik',0,yb+.02,P+1.8,2.94,.06,2.94)
def yildiz(m,x,z,r,y,n=8,ic_=.765,don=0):
    v,f=V.setdefault(m,([],[]));j=len(v);v.append((x,y,z))
    for k in range(2*n):a=don+k*math.pi/n;q=r if k%2==0 else r*ic_;v.append((x+q*math.cos(a),y,z+q*math.sin(a)))
    f+=[(j,j+1+k,j+1+(k+1)%(2*n)) for k in range(2*n)]
AR=2.94/4
for a in range(4):
    for b in range(4):
        x,z=-1.47+(a+.5)*AR,P+1.8+(b+.5)*AR
        for (m,r,e) in(('cinib',.352,.02),('cini',.318,.025),('cinib',.19,.03),('cinik',.16,.035),('altin',.07,.04)):yildiz(m,x,z,r,yb-e+.005)
for a in range(3):
    for b in range(3):
        x,z=-1.47+(a+1)*AR,P+1.8+(b+1)*AR
        for (m,r,e) in(('cinib',.17,.02),('cini',.135,.025),('altin',.05,.03)):yildiz(m,x,z,r,yb-e+.005,4,.45)
# sütunlar
for q in(-1,1):
    for X,Y in((q*2.05,yb-.55),(q*5.0,yb-.55),(q*5.35,-1.6)):
        z=P if Y>0 else 0;box('bas',X,Y,z,.62,.62,.28);sil('altin',X,Y,z+.28,.27,.06,32,.25);sil('sutun',X,Y,z+.34,.225,YK-1.5-z-.34,36,.2);sil('altin',X,Y,YK-1.5,.21,.12,32,.24);sil('altin',X,Y,YK-1.38,.22,.3,32,.36);box('bas',X,Y,YK-1.08,.7,.7,.14)
box('duvar',0,yb-.45,YK-.94,GN+2,.95,.5);box('altin',0,yb-.95,YK-.92,GN+2,.04,.05);box('altin',0,yb-.95,YK-.5,GN+2,.05,.06);box('duvar',0,-8,YK-.3,GN+4,30,.3)
for i in range(46):box('bas',-5.7+i*.253,yb-.96,YK-.66,.12,.12,.13)
for q in(-1,1):   # yan duvar: uzun pencereler
    X=q*(GN/2+.4);box('duvar',X+q*.35,-8,0,.3,30,YK)
    for k in range(4):
        y=1.5-k*3.4;box('disari',X+q*.12,y,1.0,.04,1.5,4.6);[box('perde',X-q*.05,y+r*.85,.4,.14,.42,5.6) for r in(-1,1)];box('altin',X-q*.05,y,6.0,.16,2.3,.07)
# bayraklar: salon tipi, saçaklı, direkte asılı duran
def salonbayrak(x,y,z,h=2.75,s=1):
    sil('altin',x,y,z,.17,.05,28,.14);sil('altin',x,y,z+.05,.022,h,12);sil('altin',x,y,z+h+.05,.045,.09,12,.005)
    nx,nz=46,30;bw,bh=.62,1.75;z1=z+h-.06
    def yer(u,v_):   # kumaş direkten sarkar: kıvrımlar aşağı doğru açılır
        w=bw*(.55+.45*v_);a=u*w;k=.055*(.5+.7*v_)
        return (x+s*(.02+a),y-.02-k*(1+math.sin(u*19+.6*v_)),z1-v_*bh-(.32*u*(1-v_*.45)))
    v,f=V.setdefault('kirmizi',([],[]));i=len(v)
    for j in range(nz+1):
        for k in range(nx+1):v.append(yer(k/nx,j/nz))
    f+=[(i+j*(nx+1)+k,i+j*(nx+1)+k+1,i+(j+1)*(nx+1)+k+1,i+(j+1)*(nx+1)+k) for j in range(nz) for k in range(nx)]
    v,f=V.setdefault('altin',([],[]))
    for k in range(nx):
        p,q=yer(k/nx,1),yer((k+1)/nx,1);j=len(v);v+=[(p[0],p[1]-.004,p[2]+.01),(q[0],q[1]-.004,q[2]+.01),(q[0],q[1]-.004,q[2]-.05),(p[0],p[1]-.004,p[2]-.05)];f.append((j,j+1,j+2,j+3))
    # ay ve yıldız, kumaşın üstüne oturur (90 derece dönük: bayrak sarkınca hilal yukarı bakar)
    def nok(a,b):   # a: uçkurdan uzaklık (G biriminde), b: en; kumaşta v boyunca
        u=.5+b*.62*(1/.8);v_=.16+a*.40;p=yer(min(1,max(0,u)),v_);return (p[0],p[1]-.012,p[2])
    v,f=V.setdefault('bezb',([],[]));N=40;r1,r2,ox,ix=.25,.2,.5,.5625;d=ix-ox;ac=math.acos((r1*r1+d*d-r2*r2)/(2*r1*d));j=len(v)
    for k in range(N+1):
        a=ac+(math.tau-2*ac)*k/N;a2=math.atan2(r1*math.sin(a),r1*math.cos(a)-d);v+=[nok(ox+r1*math.cos(a),r1*math.sin(a)),nok(ix+r2*math.cos(a2),r2*math.sin(a2))]
    f+=[(j+2*k,j+2*k+2,j+2*k+3,j+2*k+1) for k in range(N)];j=len(v);cx=.83;v.append(nok(cx,0))
    for k in range(10):r=.125 if k%2==0 else .0478;a=math.pi+k*math.pi/5;v.append(nok(cx+r*math.cos(a),r*math.sin(a)))
    f+=[(j,j+1+k,j+1+(k+1)%10) for k in range(10)]
salonbayrak(-3.05,D+1.7,P,3.0,1);salonbayrak(3.05,D+1.7,P,3.0,-1)
# avize
cx,cy,cz=0,D-.4,5.35
sil('altin',cx,cy,cz+.4,.02,2.2,8);sil('altin',cx,cy,cz-.25,.06,.75,20,.13);sil('altin',cx,cy,cz-.42,.03,.18,20,.1)
for (r,z,m) in((1.05,cz,14),(.66,cz+.42,8)):
    for k in range(m):
        a=k*math.tau/m;X,Y=cx+r*math.cos(a),cy+r*math.sin(a)
        for t in range(10):
            u=(t+.5)/10;box('altin',cx+(X-cx)*u,cy+(Y-cy)*u,z-.18*math.sin(u*math.pi),r/9,.02,.022,a)
        sil('altin',X,Y,z,.05,.03,12,.07);sil('bez',X,Y,z+.03,.016,.13,8);sil('isik',X,Y,z+.16,.018,.07,8,.004)
        for q in range(4):sil('kristal',X,Y,z-.09-q*.06,.004,.045,6,.017)
yaz(('kirmizi','sutun'));gok('#dfe6ee','#dfe6ee','#dfe6ee',.35)
for q in(-1,1):alan(q*5.6,-3,3.6,(0,q*90,0),6,4,170,'#dfeaff')
alan(0,-6,7,(38,0,0),6,3,330,'#ffe9cd');alan(0,D+.4,6.9,(0,0,0),5,3,190,'#ffdca8');alan(0,yb-1.6,6.4,(-22,0,0),7,.6,120,'#ffe0b0')
iz=kamera(0,-9,1.95,38,W,H,.6,0,0,9.6,1.1);ciz(sys.argv[4],SP,.05)
