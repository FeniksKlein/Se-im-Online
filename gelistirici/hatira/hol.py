from ortak import *
W,H,SP=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]);temel()
# Şeref Holü: uzun mermer salon, sonda büyük pencere önünde yekpare kızıl mermer lahit
MT.update(yer=tas('yer','#5e2a23','#7c3b31',.12,.5,(1.2,1.2,.012,0),.02,False,1.2,.35),yerk=tas('yerk','#1d1a19','#36312e',.12,.7,(1.2,1.2,.012,0),.02,False,1.0,.4),yerb=tas('yerb','#c9bba3','#e2d8c6',.14,.6,(1.2,1.2,.012,0),.02,False,1.2,.6),
 duvar=tas('duvar','#d8cdb8','#f3ecdf',.3,.45,(1.6,1.15,.006),.03,True,1.6,.6),duvark=tas('duvark','#7a4034','#9b5a49',.25,.5,(1.6,1.15,.006),.03,True,1.8,.5),lahit=tas('lahit','#5a231c','#96503f',.13,.9,None,.02,False,3.2),zem=tas('zem','#d9cfbd','#f1eadf',.18,.6,None,.03,False,2.2),
 tavan=duz('tavan','#a87b34',.35,.75),tavk=duz('tavk','#7a1f1c',.5),tavm=duz('tavm','#1f3d38',.5),isik=duz('isik','#ffe7bd',.5,0,9),disari=duz('disari','#bcd4ea',1,0,1.9),yaprak=duz('yaprak','#24451f',.45),yap_=duz('yap_','#3c6330',.45),gulk=duz('gulk','#b50f22',.6),gulb=duz('gulb','#f5f1ea',.6),serit=duz('serit','#b00012',.45))
GN,UZ,YK=15.5,34,17
box('yer',0,UZ/2-6,-.3,GN,UZ+12,.3)
for q in(-1,1):
    box('yerk',q*(GN/2-1.6),UZ/2-6,0,.9,UZ+12,.004);box('yerb',q*(GN/2-2.4),UZ/2-6,0,.35,UZ+12,.004)
for j in range(-2,9):
    y=j*3.4;box('yerb',0,y,.0,7.6,.22,.004)
    for r,m in((1.25,'yerb'),(1.0,'yerk'),(.6,'yerb')):
        v,f=V.setdefault(m,([],[]));q=len(v);z=.004+.002*(1.4-r);v+=[(-r*2,y+1.7,z),(0,y+1.7-r,z),(r*2,y+1.7,z),(0,y+1.7+r,z)];f.append((q,q+1,q+2,q+3))
# yan duvarlar: derin nişler ve ayaklar
for q in(-1,1):
    X=q*(GN/2+2.2);box('duvark',X+q*1.2,UZ/2-6,0,.4,UZ+12,YK)
    for i in range(9):
        y=-7+i*4.6;box('duvar',q*(GN/2+.9),y,0,2.0,1.5,8.4)
        # meşale
        sil('bronz',q*(GN/2-.35),y,2.1,.05,1.6,12,.1);sil('bronz',q*(GN/2-.35),y,3.65,.2,.25,18,.32);sil('isik',q*(GN/2-.35),y,3.9,.22,.05,18);box('bronz',q*(GN/2-.2),y,2.5,.3,.08,.08)
    box('duvar',q*(GN/2+.9),UZ/2-6,8.4,2.0,UZ+12,YK-8.4);box('duvark',q*(GN/2-.12),UZ/2-6,8.7,.06,UZ+12,.35)
    for i in range(8):box('duvark',q*(GN/2+2.6),-7+i*4.6+2.3,0,.6,3.2,8.4)
# tavan: altın zemin üstünde kilim desenli mozaik ve kirişler
box('tavan',0,UZ/2-6,YK,GN+4,UZ+12,.5)
for i in range(12):
    y=-9+i*3.7;box('tavan',0,y,YK-.9,GN,.85,.9)
    for k in range(-9,10):
        m=('tavk','tavm')[k%2];v,f=V.setdefault(m,([],[]));q=len(v);x=k*.8;v+=[(x-.34,y-.35,YK-.91),(x,y-.02-.35,YK-.91),(x+.34,y,YK-.91),(x,y+.35,YK-.91)];f.append((q+3,q+2,q+1,q))
        v,f=V.setdefault(m,([],[]));q=len(v);v+=[(x-.3,y-.43,YK-.45),(x,y-.43,YK-.72),(x+.3,y-.43,YK-.45),(x,y-.43,YK-.18)];f.append((q,q+1,q+2,q+3))
# son duvar: büyük pencere
yb=UZ-1;pw,ph=7.2,11.5
for q in(-1,1):box('duvar',q*(GN/4+pw/4+.2),yb+.6,0,(GN-pw)/2+.6,1.2,YK)
box('duvar',0,yb+.6,ph+.8,6.995,1.2,YK-ph-.8);box('disari',0,yb+7,-2,30,.1,24)
for q in(-1,1):box('zem',q*(pw/2+.05),yb-.05,0,.5,.4,ph+1)
box('zem',0,yb-.05,ph+.6,pw+.6,.4,.5)
for i in range(1,8):box('bronz',-pw/2+i*pw/8,yb+.3,.0,.13,.16,ph+.6)
for i in range(1,14):box('bronz',0,yb+.3,i*.88,pw,.13,.11)
# lahit
Y=yb-3.4;box('zem',0,Y,0,7.0,4.6,.22);box('zem',0,Y,.22,6.0,3.8,.22)
v,f=V.setdefault('lahit',([],[]));i=len(v)
for (a,b,z) in((2.25,1.0,.44),(2.25,1.0,.95),(1.85,.72,1.2),(1.95,.8,2.55),(2.2,1.0,2.72),(2.2,1.0,2.95)):v+=[(-a,Y-b,z),(a,Y-b,z),(a,Y+b,z),(-a,Y+b,z)]
for k in range(5):f+=[(i+k*4+q,i+k*4+(q+1)%4,i+k*4+4+(q+1)%4,i+k*4+4+q) for q in range(4)]
f.append((i+20,i+21,i+22,i+23))
# çelenk (sehpada)
def celenk(X,Y,Z,R,ey=.2):
    mz=Z+R+.42
    for q in(-1,1):box('bronz',X+q*.38,Y+.25,Z,.05,.05,1.3)
    random.seed(3)
    for k in range(1500):
        a=U(0,math.tau);b=U(0,math.tau);r=.2*R/.7*U(.75,1.05);cx=(R+r*math.cos(b));p=Vector((X+cx*math.cos(a),Y-abs(r*math.sin(b))*U(.5,1),mz+cx*math.sin(a)));t=Vector((-math.sin(a),0,math.cos(a)));n=Vector((math.cos(a)*math.cos(b),-abs(math.sin(b))-.25,math.sin(a)*math.cos(b))).normalized()
        d=(t*U(.5,1.2)+n*U(.1,.7)+Vector((U(-.4,.4),U(-.3,.1),U(-.4,.4)))).normalized();s=n.cross(d).normalized();L=U(.1,.17);g=U(.022,.035);m=random.choice(['yaprak','yap_','yaprak']);v,f=V.setdefault(m,([],[]));i=len(v);v+=[tuple(p),tuple(p+d*L*.45+s*g+n*.008),tuple(p+d*L),tuple(p+d*L*.45-s*g+n*.008)];f.append((i,i+1,i+2,i+3))
    def gul(m,x,y,z,r):
        for k in range(16):
            a=k*2.4;q=r*(k/16)**.6;v,f=V.setdefault(m,([],[]));i=len(v);c=Vector((x+q*math.cos(a),y-(r-q)*.7,z+q*math.sin(a)));u=Vector((-math.sin(a),0,math.cos(a)))*r*.42;w=Vector((math.cos(a)*.6,-.75,math.sin(a)*.6))*r*.5
            v+=[tuple(c-u),tuple(c+u),tuple(c+u*.7+w),tuple(c+w*1.15),tuple(c-u*.7+w)];f.append((i,i+1,i+2,i+3,i+4))
    for k in range(64):
        a=k*math.tau/64+U(-.04,.04);rr=R+U(-.09,.09);gul('gulk' if (k//8)%2==0 else 'gulb',X+rr*math.cos(a),Y-.2,mz+rr*math.sin(a),U(.05,.07))
    return mz
json.dump({},open('hol.json','w'))
if sys.argv[5:6]==['celenk']:
    V.clear()
celenk(0,Y-2.9,0,.72) if sys.argv[5:6]!=['celenk'] else None
if sys.argv[5:6]!=['celenk']:
    # şerit: çelengin üstünde çapraz kırmızı-beyaz kurdele
    box('serit',0,Y-3.22,1.0,1.75,.02,.27);iz=kamera(0,11.5,1.75,60,W,H,.62)
    alan(0,yb-.3,7,(90,0,180),7,11,900,'#dbe9ff')
    alan(0,8,YK-1.2,(0,0,0),10,26,900,'#ffeccb')
    for q in(-1,1):
        for i in range(9):
            a=bpy.data.lights.new('p','POINT');a.energy=75;a.color=lin('#ffe0b5')[:3];a.shadow_soft_size=.2;o=bpy.data.objects.new('p',a);C.objects.link(o);o.location=(q*(GN/2-.5),-7+i*4.6,4.4)
    yaz(('lahit',) if 0 else ());gok('#ffffff','#ffffff','#ffffff',.12)
    json.dump({'serit':[iz(-.8,Y-3.23,1.13),iz(.8,Y-3.23,1.13)],'lahit':iz(0,Y,0)},open('hol.json','w'));ciz(sys.argv[4],SP,.75)
else:
    MT['serit']=duz('serit2','#b00012',.45);celenk(0,0,0,.72);box('serit',0,-.33,1.0,1.75,.02,.27)
    yaz();gok('#dfe3e4','#a9c4de','#4f82bd',.85,0);gunes((52,0,-38),4.6,'#ffe0b4',.8);cd=bpy.data.cameras.new('k');k=bpy.data.objects.new('k',cd);C.objects.link(k);S.camera=k;k.location=(-.1,-9,1.62);k.rotation_euler=(math.pi/2,0,0);cd.type='ORTHO';cd.ortho_scale=2.4;k.location.z=1.1;S.render.resolution_x=W;S.render.resolution_y=H;ciz(sys.argv[4],SP,.1,True)
