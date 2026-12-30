from ort import *
v=sys.argv[1];sp=int(sys.argv[2]);k=float(sys.argv[3])
ahsap=gurultu('ah','#2a1409','#643a1d',.42,(1.2,14,14),9,.05,.18,1.6);kagit=gurultu('kg','#e9dfc8','#f4ecd9',.9,(4,4,4),6,.03);pir=mat('pir','#c89b4e',.2,1);siy=mat('siy','#101113',.25,0,0,.6);mur=mat('mur','#23273a',.8)
kirder=gurultu('kd','#5e0d12','#8a1a1e',.42,(90,90,90),5,.35,.15,mes=.0015);lacder=gurultu('ld','#0f1a38','#1c2b56',.42,(90,90,90),5,.4,.2,mes=.0015);altin=mat('alt','#e0b25c',.35,.8,.28)
kut(ahsap,0,.3,-.06,3.4,2.2,.06,.012)
def kalem(x,y,z,rz):
    d=(math.cos(rz),math.sin(rz))
    def p(a,r,h,r2,m):silin(m,x+d[0]*a,y+d[1]*a,z,r,h,r2,32,0,math.pi/2,rz)
    p(0,.0062,.07,.0066,siy);p(.07,.0069,.004,.0069,pir);p(.074,.0068,.055,.0056,siy);p(-.012,.0042,.012,.0058,siy);p(-.036,.0006,.024,.0034,pir);p(.129,.0056,.004,.003,pir)
if v=='dosya':
    # yeşil camlı masa lambası
    yes=mat('yes','#0e5a38',.12,0,0,1);ic=mat('ic','#fff0cc',.5,0,7);x,y=-.20,.36
    donel(pir,[(0,0),(.09,0),(.092,.012),(.06,.022),(.016,.034),(.011,.06),(.011,.27),(0,.272)],x,y,0)
    n=28;L=.30;me=bpy.data.meshes.new('ab');vv=[];ff=[]
    for i in range(n+1):
        a=math.pi*(-.06+1.12*i/n);vv+=[(-L/2,-.075*math.cos(a),.062*math.sin(a)),(L/2,-.075*math.cos(a),.062*math.sin(a))]
    ff=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(n)];me.from_pydata(vv,[],ff)
    for p in me.polygons:p.use_smooth=True
    o=bpy.data.objects.new('ab',me);C.objects.link(o);o.location=(x,y-.02,.27);me.materials.append(yes);q=o.modifiers.new('s','SOLIDIFY');q.thickness=.004
    silin(ic,x-.11,y-.02,.285,.014,.22,ry=math.pi/2);isik(x,y-.02,.268,7.5,'#ffcf8a',.26,(x+.05,y-.12,0),'AREA',.03);silin(pir,x,y-.02,.33,.012,.02)
    # kırmızı dosya
    a=.10;kut(kirder,.0,-.02,0,.27,.36,.006,.003,a);kut(kagit,.004,-.024,.006,.25,.335,.010,.001,a+.012);kut(kagit,.006,-.05,.016,.25,.335,.001,0,a-.03)
    kut(kirder,.0,-.02,.018,.27,.36,.005,.003,a)
    c,s=math.cos(a),math.sin(a)
    for w,h in((.232,.0022),):
        for dy in(-.155,.155):kut(altin,-dy*s,-.02+dy*c,.0225,w,.0022,.001,0,a)
        for dx in(-.116,.116):kut(altin,dx*c,-.02+dx*s,.0225,.0022,.312,.001,0,a)
    def Y(t,dx,dy,b):yazi(t,altin,dx*c-dy*s,-.02+dx*s+dy*c,.0236,b,0,0,a,.0004)
    Y('GİZLİ',0,.045,.046);Y('214',0,-.005,.026)
    # ahizeli telefon
    tx,ty,tr=.215,.33,-.30;ct,st=math.cos(tr),math.sin(tr);P=lambda dx,dy:(tx+dx*ct-dy*st,ty+dx*st+dy*ct)
    kut(siy,*P(0,0),0,.20,.21,.045,.018,tr,.0);kut(siy,*P(0,.03),.03,.18,.13,.04,.02,tr)
    donel(pir,[(.0,0),(.058,0),(.06,.006),(.052,.01),(.0,.01)],*P(0,-.035),.05,48,.30,0,tr);donel(siy,[(.0,0),(.03,0),(.028,.005),(0,.005)],*P(0,-.036),.061,48,.30,0,tr)
    for i in range(10):
        an=math.radians(-60+i*30);silin(siy,*P(.044*math.cos(an),-.035+.044*math.sin(an)*.95),.0605+.044*math.sin(an)*.30,.0075,.0022,n=20,rx=.30,rz=tr)
    for d in(-1,1):kut(siy,*P(d*.055,.055),.068,.02,.03,.03,.006,tr);donel(siy,[(0,0),(.029,.0),(.033,.012),(.028,.03),(.012,.04),(0,.042)],*P(d*.092,.055),.092,40,0,0,tr)
    p=P(-.1,.055);silin(siy,p[0],p[1],.128,.0125,.2,ry=math.pi/2,rz=tr)
    kalem(-.21,-.10,.0068,1.15)
    isik(-.9,.9,1.3,5,'#5f86ff',.6,(0,0,0),'AREA');isik(.9,-.5,1.0,2.2,'#ffb070',.5,(0,0,0),'AREA')
    cek('masa',int(1000*k),int(1500*k),sp,(.02,-.62,.92),(.0,.095,.02),36,exp=.7,f=8,odak=1.12)
if v=='defter':   # kapalı makam defteri
    a=-.16;c,s=math.cos(a),math.sin(a);G=lambda dx,dy:(dx*c-dy*s,dx*s+dy*c)
    kut(lacder,0,0,0,.30,.40,.006,.003,a);kut(kagit,*G(.004,0),.006,.282,.386,.040,.003,a);kut(lacder,0,0,.046,.30,.40,.007,.004,a);kut(lacder,*G(-.148,0),.001,.014,.40,.05,.006,a)
    for dy in(-.13,-.05,.05,.13):kut(lacder,*G(-.149,dy),.002,.020,.012,.054,.004,a)
    z=.0528
    for w,h,t in((.262,.36,.003),(.248,.346,.0012)):
        for d in(-1,1):kut(altin,*G(.006,d*h/2),z,w,t,.0008,0,a);kut(altin,*G(.006+d*w/2,0),z,t,h,.0008,0,a)
    for dx in(-1,1):
        for dy in(-1,1):kut(altin,*G(.006+dx*.133,dy*.183),.0455,.036,.036,.0092,.003,a)
    def Y(t,dy,b):yazi(t,altin,*G(.006,dy),z+.0006,b,0,0,a,.0005)
    Y('MAKAM',.075,.043);Y('DEFTERİ',.028,.043)
    def yildiz(cx,cy,r):
        vv=[(cx+(r if i%2==0 else r*.4)*math.cos(math.pi/2+i*math.pi/5+a),cy+(r if i%2==0 else r*.4)*math.sin(math.pi/2+i*math.pi/5+a),z) for i in range(10)];me=bpy.data.meshes.new('y');me.from_pydata(vv+[(q[0],q[1],z+.0012) for q in vv],[],[tuple(range(10,20))]+[(i,(i+1)%10,10+(i+1)%10,10+i) for i in range(10)]);o=bpy.data.objects.new('y',me);C.objects.link(o);me.materials.append(altin)
    yildiz(*G(.006,-.07),.026)
    rib=mat('rib','#a3161d',.6);kut(rib,*G(.05,-.205),.012,.012,.09,.0012,0,a)
    kalem(.215,-.10,.0068,1.25)
    isik(-.45,.42,.75,9,'#ffd3a0',.35,(0,0,0),'AREA');isik(.55,.5,.6,2.4,'#7f9dff',.4,(0,0,0),'AREA');isik(.15,-.75,.45,1.6,'#ffc796',.4,(0,0,.05),'AREA')
    cek('defter',int(1000*k),int(900*k),sp,(.05,-.55,.56),(.012,-.005,.02),50,exp=.55)
