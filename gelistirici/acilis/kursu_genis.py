from ortak import *
s=reset(); random.seed(11); world((.006,.007,.03),1)
wd=wood('w','#1a0a05','#5c2b13',2.2,.25,.8); gold=mat('g','#e0b055',.2,1); blk=mat('blk','#0b0b0f',.35,.5); foam=mat('foam','#101014',.95); pap=mat('pap','#f5f0e4',.7)
# kürsü üstü (konuşmacının gözünden)
tilt=math.radians(12)
top=box(1.25,.62,.05,(0,0,1.12),wd,.014,(tilt,0,0)); box(1.27,.02,.075,(0,-.31,1.055),gold,.006,(tilt,0,0)); box(1.05,.45,1.1,(0,.05,.5),wd,.02)
for i,(x,r) in enumerate([(-.13,.05),(.145,-.04)]): box(.25,.35,.003,(x,-.03,1.1435+i*.001),pap,.001,(tilt,0,r))
im_l=mat('ink','#3a3c55',.8)
for x0,r in ((-.13,.05),(.145,-.04)):
    for j in range(11):
        w=random.uniform(.13,.2); y=.11-j*.026
        box(w,.0055,.0006,(x0-.1+w/2+(.004*j if r<0 else -.004*j)*.2, -.03+y,1.1435+.0035+ y*math.tan(tilt)),im_l,0,(tilt,0,r))
# mikrofonlar
cubes=[('#5b3fd6','#ffffff'),('#d9a63e','#1a1230'),('#c8323a','#ffffff'),('#1f8a63','#ffffff'),('#2b62c9','#ffffff')]
def mic(bx,hx,hy,hz,k):
    base=Vector((bx,.27,1.18)); head=Vector((hx,hy,hz)); 
    c=bpy.data.curves.new('n','CURVE'); c.dimensions='3D'; sp=c.splines.new('BEZIER'); sp.bezier_points.add(1); a,b=sp.bezier_points
    a.co=base; a.handle_right=base+Vector((0,.06,.2)); a.handle_left=base; dr=Vector((-hx*.25,-1,.42)).normalized(); tail=head-dr*.10
    b.co=tail; b.handle_left=tail-dr*.12; b.handle_right=tail; c.bevel_depth=.0065; c.resolution_u=24; link(bpy.data.objects.new('n',c),blk)
    q=dr.to_track_quat('Z','Y').to_euler()
    lathe([(0,0),(.012,0),(.0165,.03),(.0185,.10),(0,.10)],blk,tail,32,rot=q)
    lathe([(0,-.045),(.02,-.043),(.031,-.03),(.036,-.008),(.037,.012),(.033,.034),(.022,.05),(.01,.056),(0,.057)],foam,head+dr*.045,48,rot=q)
    ca,cb=cubes[k%5]; o=box(.052,.052,.05,tail+dr*.045,mat('cu%d'%k,ca,.35,coat=.4),.006,q)
mc=[(-.3,-.34,.10,1.52),(-.2,-.215,.03,1.60),(-.09,-.095,.10,1.56),(.02,.02,.0,1.64),(.13,.13,.09,1.57),(.24,.24,.03,1.60),(.33,.36,.10,1.51)]
for k,m in enumerate(mc): mic(*m,k)
# kalabalık
bodym=[mat('b%d'%i,c,.8) for i,c in enumerate(['#14151f','#1c1a2c','#201a1a','#10141d','#2a2333'])]
def kisi(m):
    a=lathe([(0,0),(.15,0),(.17,.5),(.2,.95),(.21,1.02),(.24,1.2),(.22,1.36),(.13,1.45),(.06,1.48),(.055,1.53),(.085,1.57),(.105,1.65),(.1,1.74),(.06,1.80),(0,1.815)],m,(0,0,-50),14); a.scale=(1,.75,1); return a.data
prot=[kisi(m) for m in bodym]; Z0=-1.35
ph=mat('ph','#000',1,emit='#fff1d6',es=26) if False else mat('ph','#000000',1,emit='#ffe9c4',es=38); ph2=mat('ph2','#000000',1,emit='#a48cff',es=26)
fm=[mat('f%d'%i,c,.6) for i,c in enumerate(['#6a48ea','#e2b04a','#f3efe6'])]
for fl_ in fm: P(fl_).inputs['Emission Color'].default_value=P(fl_).inputs['Base Color'].default_value; P(fl_).inputs['Emission Strength'].default_value=.12
flm=[]
for m in fm:
    v=[];f=[]
    for i in range(13):
        for z in(0,.5): v.append((i*.065,.13*math.sin(i*.75)*(i/12)**.6,z-.16*(i/12)+.04*math.sin(i*.6)))
    f=[(2*i,2*i+2,2*i+3,2*i+1) for i in range(12)]; me=bpy.data.meshes.new('fl'); me.from_pydata(v,[],f); [setattr(p,'use_smooth',True) for p in me.polygons]; me.materials.append(m); flm.append(me)
y=2.3
while y<34:
    n=int(11+y*1.75); wx=3.2+y*.9
    for i in range(n):
        x=-wx+2*wx*(i+random.uniform(.15,.85))/n; yy=y+random.uniform(-.25,.25); sc=random.uniform(.92,1.06)
        o=link(bpy.data.objects.new('k',random.choice(prot))); o.location=(x,yy,Z0); o.scale=(sc,.75*sc,sc); o.rotation_euler=(0,0,random.uniform(-.3,.3))
        r=random.random()
        if r<.2: 
            t=lathe([(0,-.03),(.022,-.02),(.03,0),(.022,.02),(0,.03)],ph if random.random()<.8 else ph2,(x+.15,yy-.1,Z0+1.95+random.random()*.25),10)
        elif r<.29 and yy>11:
            g=link(bpy.data.objects.new('fl',random.choice(flm))); g.location=(x,yy,Z0+2.05+random.random()*.6); g.rotation_euler=(0,random.uniform(-.25,.25),random.choice((0,math.pi))+random.uniform(-.5,.5)); g.scale=(1.0,)*3
    y+=.62+y*.018
# uzak ışıklar, spot kuleleri
for i in range(90):
    x=random.uniform(-30,30); lathe([(0,-.1),(.09,0),(0,.1)],mat('c%d'%i,'#000000',1,emit=random.choice(['#ffc36b','#ff9d4a','#8f7bff','#cfe0ff']),es=random.uniform(4,16)),(x,45+random.random()*8,random.uniform(-1,2.2+3*random.random()**3)),8)
for sx in(-1,1):
    for i in range(4):
        X=sx*(5.2+.55*i); lathe([(0,-.2),(.2,0),(0,.2)],mat('sp','#000000',1,emit='#dfe4ff' if i%2 else '#b9a6ff',es=70),(X,24,6.8+.35*i),16)
box(60,60,.1,(0,30,Z0-.05),mat('yer','#0a0a12',.6),0)
light('AREA',(-9,26,9),(0,8,-.5),15000,'#8a74ff',3); light('AREA',(9,26,9),(0,8,-.5),12000,'#ffc98a',3)
light('AREA',(0,3,9),(0,12,-.5),900,'#8f8cff',6)
light('AREA',(-1.7,1.5,2.6),(0,0,1.5),110,'#a08cff',.5); light('AREA',(1.8,1.4,2.6),(0,0,1.5),130,'#ffd29a',.5); light('AREA',(.2,-2.2,3.3),(0,0,1.2),22,'#ffeeda',1)
cam((0,-1.95,2.03),(0,1.2,1.33),46,1.1,(0,.05,1.6),shift=-.12)
render('cikti/genis-kursu.png',.15)
