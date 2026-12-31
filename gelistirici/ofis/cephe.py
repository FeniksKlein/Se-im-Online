# Seçim ofisi dış cephesi (3 kademe). python3 dis.py <1|2|3> W SP çıktı
import sys;ARG=sys.argv[1:];from ortak import *
s,W,SP,CIK=int(ARG[0]),int(ARG[1]),int(ARG[2]),ARG[3];H=round(W*.8);temel()
def yuv(m,x,y,z,sx,sy,sz,r=.03):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z+sz/2));o=bpy.context.object;o.scale=(sx,sy,sz);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);q=o.modifiers.new('b','BEVEL');q.width=min(r,sx/2.02,sy/2.02,sz/2.02);q.segments=3;o.data.materials.append(MT[m]);return o
def cam():
    M,n,l,b=yeni('vit');mx=n.new('ShaderNodeMixShader');g=n.new('ShaderNodeBsdfGlossy');g.inputs['Roughness'].default_value=.02;t=n.new('ShaderNodeBsdfTransparent');f=n.new('ShaderNodeFresnel');f.inputs[0].default_value=1.45;l.new(f.outputs[0],mx.inputs[0]);l.new(t.outputs[0],mx.inputs[1]);l.new(g.outputs[0],mx.inputs[2]);l.new(mx.outputs[0],n['Material Output'].inputs[0]);return M
MT.update(vit=cam(),kaldirim=tas('kaldirim','#8f8b84','#aaa59c',.55,1.2,(.4,.4,.008,0),.1,False,0,.6),asfalt=tas('asfalt','#2c2d30','#3a3b3e',.5,3,None,.3),bordur=tas('bordur','#a39e95','#bbb6ac',.7,1,(1,.3,.01),.1),
 siva=tas('siva','#c9b795','#d8c8a9',.85,1,None,.15,True),siva2=tas('siva2','#b9c0c4','#ccd2d5',.8,1,None,.1,True),tasc=tas('tasc','#c6b69b','#dccdb2',.6,.9,(.9,.42,.008),.1,True,.6,.6),beyaz=duz('beyaz','#eceae5',.5),siyah=duz('siyah','#17181c',.35,.5),ahsap=tas('ahsap','#3a2114','#5f3a22',.4,4,None,.05,True,2),tabela=duz('tabela','#f4f3f0',.35),ic=duz('ic','#efe3cf',.8),icz=duz('icz','#a07a52',.45),isik=duz('isik','#ffe3b8',.5,0,14),pencere=duz('pencere','#1b2733',.06,.35),pencerei=duz('pencerei','#ffb866',.5,0,.75),krom=duz('krom','#c4c8cb',.25,1),panj=duz('panj','#4b5a4e',.6),tente=duz('tente','#f2f1ee',.8),sac=duz('sac','#23272e',.4,.7),toprak=duz('toprak','#33251b',.95),saksi=duz('saksi','#3a3d42',.5))
box('kaldirim',0,-1.8,-.1,40,3.6,.1);box('bordur',0,-3.68,-.16,40,.18,.18);box('asfalt',0,-14,-.26,40,20.6,.1)
def bosluk(m,x0,x1,z1,Z,kal=.35,ys=0):   # iki kenar + üst: ortası açık cephe
    box(m,(x0-20)/2,ys+kal/2,0,x0+20,kal,Z);box(m,(20+x1)/2,ys+kal/2,0,20-x1,kal,Z);box(m,(x0+x1)/2,ys+kal/2,z1,x1-x0,kal,Z-z1)
def ici(x0,x1,z1,d=3.4,koy=1):
    w=x1-x0;c=(x0+x1)/2;box('ic',c,d,0,w+.6,.1,z1+.5);box('icz',c,d/2,-.02,w+.6,d,.03);box('beyaz',c,d/2,z1+.02,w+.6,d,.06);[box('ic',q,d/2,0,.1,d,z1+.1) for q in(x0-.05,x1+.05)]
    for k in range(koy):X=x0+(k+.5)*w/koy;box('isik',X,d*.45,z1-.03,.9,.18,.03);alan(X,d*.45,z1-.1,(0,0,0),1,.6,60,'#ffdfb4')
    # içeride pano, masa, sandalyeler, bayrak
    box('tabela',c-.1,d-.08,.45,1.9,.04,1.75);box('ahsap',c+.2,1.9,.72,1.5,.7,.05);[box('siyah',c+.2+q*.68,1.9,0,.05,.6,.72) for q in(-1,1)]
    for k in(-1,0,1):X=c+.2+k*.48;box('siyah',X,1.35,.44,.4,.4,.05);box('siyah',X,1.16,.49,.4,.04,.45);[box('krom',X+a*.17,1.35+b*.17,0,.025,.025,.44) for a in(-1,1) for b in(-1,1)]
def dograma(x0,x1,z0,z1,n,m='siyah',kapi=None,t=.06):
    w=(x1-x0)/n
    for k in range(n+1):box(m,x0+k*w,.12,0,t,.09,z1)
    box(m,(x0+x1)/2,.12,z1-t,x1-x0,.09,t);box(m,(x0+x1)/2,.12,2.3 if z1>2.6 else z1-t,x1-x0,.08,t)
    for k in range(n):
        a=x0+k*w
        if k==kapi:box('vit',a+w/2,.13,.08,w-t,.012,z1-.14);box(m,a+w/2,.12,0,w,.08,.09);box('krom',a+w-.16,.04,.75,.025,.03,.7)
        else:
            if z0>0:box('ahsap' if s==1 else m,a+w/2,.12,0,w,.12,z0)
            box('vit',a+w/2,.13,z0,w-t,.012,z1-z0-.06)
def pen(x,z,w=.95,h=1.35,yan=False,m='beyaz'):
    box(m,x,-.03,z-.07,w+.18,.12,h+.14);box('pencerei' if yan else 'pencere',x,-.095,z,w,.02,h);box(m,x,-.105,z,.045,.02,h);box(m,x,-.105,z+h*.66,w,.02,.045);box('bordur',x,-.08,z-.12,w+.3,.24,.06)
def lamba(x,z):boru=box('sac',x,-.25,z,.03,.5,.03);don=sil('sac',x,-.5,z-.12,.11,.13,20,.04);sil('isik',x,-.5,z-.135,.085,.015,20);a=bpy.data.lights.new('sp','SPOT');a.energy=45;a.color=lin('#ffd29a')[:3];a.spot_size=math.radians(95);a.spot_blend=.9;a.shadow_soft_size=.06;o=bpy.data.objects.new('sp',a);C.objects.link(o);o.location=(x,-.52,z-.16);o.rotation_euler=(math.radians(28),0,0)
Zt=8
if s==1:
    x0,x1,z1=-1.75,1.75,2.45;bosluk('siva',x0,x1,z1,Zt);box('tasc',(x0-20)/2,-.02,0,x0+20,.06,.7);box('tasc',(20+x1)/2,-.02,0,20-x1,.06,.7)
    ici(x0,x1,z1,3,1);dograma(x0,x1,.5,z1,3,'ahsap',1,.08);box('tabela',0,-.1,z1+.16,3.7,.16,.68);box('ahsap',0,-.09,z1+.12,3.8,.14,.04);box('ahsap',0,-.09,z1+.84,3.8,.14,.04);T=(-1.85,1.85,z1+.16,z1+.84)
    [lamba(q,z1+1.1) for q in(-1.1,1.1)]
    for x,y in((-3.3,1),(-1.1,0),(1.1,1),(3.3,0)):pen(x,4.35,.95,1.4,bool(y));[box('panj',x+q*.76,-.05,4.28,.46,.05,1.54) for q in(-1,1)]
    for q in(-3.2,3.2):pen(q,1.05,1.0,1.3,q>0)
if s==2:
    x0,x1,z1=-2.75,2.75,2.95;bosluk('siva2',x0,x1,z1,Zt);ici(x0,x1,z1,3.6,2);dograma(x0,x1,.12,z1,4,'siyah',2,.055);box('siyah',0,-.09,z1+.06,5.9,.18,.92);box('tabela',0,-.19,z1+.12,5.76,.04,.8);T=(-2.88,2.88,z1+.12,z1+.92)
    box('isik',0,-.1,z1+.02,5.7,.04,.025);[lamba(q,z1+1.2) for q in(-1.9,0,1.9)]
    for k in range(6):pen(-4.6+k*1.84,4.75,1.25,1.5,k in(1,2,4),'sac')
    for q in(-1,1):box('siyah',q*3.02,-.03,0,.1,.12,z1)
if s==3:
    x0,x1,z1=-3.5,3.5,3.3;bosluk('tasc',x0,x1,z1,Zt);ici(x0,x1,z1,4.2,3);dograma(x0,x1,.1,z1,5,'siyah',2,.05);box('siyah',0,-.12,z1+.05,7.3,.24,1.0);box('tabela',0,-.25,z1+.11,7.16,.04,.88);T=(-3.58,3.58,z1+.11,z1+.99)
    box('altin',0,-.13,z1+.01,7.3,.26,.03);[lamba(q,z1+1.28) for q in(-2.5,-.85,.85,2.5)]
    for k in range(7):
        x=-4.95+k*1.65;box('pencerei' if k in(1,2,3,5) else 'pencere',x,-.0,4.95,1.35,.06,2.6);[box('sac',x+q*.68,-.05,4.9,.05,.1,2.7) for q in(-1,1)];box('sac',x,-.05,6.0,1.4,.09,.05);box('altin',x,-.05,4.88,1.42,.12,.04)
    for q in(-1,1):box('tasc',q*3.72,-.1,0,.42,.3,z1+.05)
def cali(x,y,r=.32,h=.62):
    box('saksi',x,y,0,.62,.42,.42);box('toprak',x,y,.42,.56,.36,.01);rn=random.Random(int(x*100))
    for k in range(420):
        a,b,c=rn.gauss(0,.12),rn.gauss(0,.085),rn.uniform(0,h);t=.045;v,f=V.setdefault(rn.choice(['yap1','yap2','yap3']),([],[]));i=len(v);n=Vector((rn.uniform(-1,1),rn.uniform(-1,1),rn.uniform(-1,1))).normalized();p=n.orthogonal().normalized()*t;q=n.cross(p)*.6;o=Vector((x+a*(1.2-c/h*.5),y+b,.42+c));v+=[tuple(o+p),tuple(o+q),tuple(o-p),tuple(o-q)];f.append((i,i+1,i+2,i+3))
[cali(q*({1:2.35,2:3.3,3:3.95}[s]),-.5) for q in(-1,1)]
bayrak({1:2.15,2:3.35,3:4.1}[s],-.28,{1:2.7,2:3.1,3:3.5}[s],{1:2.1,2:2.3,3:2.6}[s],{1:1.3,2:1.5,3:1.75}[s])
yaz(('kirmizi',));gok('#d9b7a0','#8fa0c6','#3e5a96',.42,.35);gunes((62,0,-48),1.15,'#ffc69a',3)
hw={1:3.55,2:5.05,3:6.05}[s];d=11;iz=kamera(0,-d,1.5,2*math.degrees(math.atan(hw/d)),W,H,.74)
print(json.dumps({'sol_ust':iz(T[0],-.27 if s==3 else -.21 if s==2 else -.18,T[3])[:2],'sag_alt':iz(T[1],-.27 if s==3 else -.21 if s==2 else -.18,T[2])[:2]}))
ciz(CIK,SP,.35)
