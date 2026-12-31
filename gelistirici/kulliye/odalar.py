"""Cumhurbaşkanlığı makam odaları (31.12.2026). python3 odalar.py [cb|cby1|cby2|basd ..]   HAM=çıktı klasörü SP=örnek OL=ölçek
Her oda iki resim verir: <ad>.png (oda) ve <ad>_on_m.png (masa ve öndeki eşyanın maskesi). Karakter ikisinin arasına telefonda çizilir (www/kulliye.js).
Resmî arma, fors ya da gerçek kişi çizilmez; tek istisna oyunda zaten bulunan Atatürk portresidir."""
import sys,os; B=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../bina'); sys.path.insert(0,B)
import kit; from kit import *; from PIL import ImageOps
import json
KOK=os.path.join(B,'..'); HAM=os.path.join(os.environ.get('HAM','/home/claude/kulliye/ham'),''); os.makedirs(HAM,exist_ok=True); kit.HAM=HAM
BL='/home/claude/kulliye/kurul-bold.otf' if os.path.exists('/home/claude/kulliye/kurul-bold.otf') else F+'Bold.otf'
SER='/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
# ---- kamera: bütün odalarda aynı (kulliye.js'teki KAM ile aynı kalmalı)
KY,KZ,GEN_D,EN=-8.4,1.62,4.55,1200     # GEN_D: y=2.4 derinliğinde görünen genişlik (m)
KAM={'cb':(1700,.166),'cby1':(1500,.085),'cby2':(1500,.085),'basd':(1500,.085)}   # yükseklik (px), dikey kayma
altin=lambda p=.24: M('altin%s'%p,'#d6a648',p,1); eskia=lambda: M('eskialtin','#a8782c',.36,1)
fildisi=lambda: M('fildisi','#efe6d4',.42,0,.25); maun=lambda: M('maun','#3c120b',.26,0,.75,doku=('#742c18',(1.2,1.2,13),.04,.24)); maunY=lambda: M('maunY','#3c120b',.2,0,.9,doku=('#742c18',(12,1.2,1.2),.04,.24))
ON=[]
def on(f,*a,**k):
    """öne gelen eşya: maskeye girer"""
    s=set(bpy.context.scene.objects); r=f(*a,**k); ON.extend(o for o in bpy.context.scene.objects if o not in s); return r
def cita(x,y,z,w,h,m,k=.05,d=.035):
    """dikdörtgen altın çıta çerçeve"""
    K(x,y,z,w,d,k,m,.01); K(x,y,z+h-k,w,d,k,m,.01); K(x-w/2+k/2,y,z+k,k,d,h-2*k,m,.01); K(x+w/2-k/2,y,z+k,k,d,h-2*k,m,.01)
def yildiz8(x,y,z,r,m,d=.03,rx=pi/2):
    """Selçuklu yıldızı (iki kare)"""
    for q in(0,pi/4):
        o=K(0,0,0,r*1.42,r*1.42,d,m,.004); o.location=(x,y,z); o.rotation_euler=(rx,0,0); o.rotation_mode='XYZ'
        from mathutils import Matrix; o.matrix_world=Matrix.Translation((x,y,z))@Matrix.Rotation(rx,4,'X')@Matrix.Rotation(q,4,'Z')@Matrix.Translation((0,0,.003 if q else 0))
def gunes(x,y,z,r,m,n=24):
    """ışın demeti: duvar süsü"""
    for i in range(n):
        a=i/n*2*pi; L=r*(1 if i%2==0 else .72); w=r*.075; p=[(math.cos(a)*r*.36-math.sin(a)*w,math.sin(a)*r*.36+math.cos(a)*w),(math.cos(a)*r*.36+math.sin(a)*w,math.sin(a)*r*.36-math.cos(a)*w),(math.cos(a)*L,math.sin(a)*L)]
        ag([(p[0][0],0,p[0][1]),(p[1][0],0,p[1][1]),(p[2][0],0,p[2][1]),(math.cos(a)*r*.5,-.05,math.sin(a)*r*.5)],[(0,1,3),(1,2,3),(2,0,3)],m,(x,y,z))
    C(x,y,z,r*.33,.05,m,rot=(pi/2,0,0),n=64); yildiz8(x,y-.05,z,r*.17,M('sunk','#7a1420',.3,0,.6))
def sutun(x,y,h,m,r=.2):
    n=20; v=[]; H=[.42,h-.55]
    for z in H:
        for i in range(n*4): a=i/(n*4)*2*pi; q=r*(1-.07*max(0,math.sin(a*n))**.6)*(1 if z<1 else .9); v.append((q*math.cos(a),q*math.sin(a),z))
    N=n*4; ag(v,[(i,(i+1)%N,N+(i+1)%N,N+i) for i in range(N)],m,(x,y,0),aci=30)
    K(x,y,0,r*2.8,r*2.8,.22,m,.012); T(x,y,.22,[(r*1.35,0),(r*1.35,.05),(r*1.12,.09),(r*1.25,.14),(r*1.02,.2)],altin(),n=60)
    T(x,y,h-.56,[(r*.92,0),(r*1.02,.03),(r*.95,.07),(r*1.05,.2),(r*1.5,.42)],altin(),n=60); K(x,y,h-.15,r*3.0,r*3.0,.15,m,.015)
    for k in range(12):
        a=k*2*pi/12
        for zz,rr,s in((h-.44,1.08,.07),(h-.28,1.3,.08)): S(x+r*rr*math.cos(a+(zz>h-.3)*.26),y+r*rr*math.sin(a+(zz>h-.3)*.26),zz,s,altin(),(.55,.55,1.1),12)
def avize(x,y,z,r,ust,kol=12,kat=2):
    """kristal avize"""
    g=altin(.18); kr=M('kristal','#f7fbff',.03,0,.6,tr=.92); boru([(x,y,z+.3),(x,y,ust)],.014,g); T(x,y,z-.28,[(.03,0),(.11,.06),(.05,.16),(.14,.3),(.06,.42),(.09,.52),(.02,.62)],g,n=48); S(x,y,z-.34,.07,kr)
    for q in range(kat):
        R_=r*(1-.42*q); Z=z+q*.36; n=max(6,kol-4*q)
        for i in range(n):
            a=i/n*2*pi+q*.2; c,s=math.cos(a),math.sin(a); boru([(x,y,Z),(x+c*R_*.45,y+s*R_*.45,Z-.17),(x+c*R_*.85,y+s*R_*.85,Z-.13),(x+c*R_,y+s*R_,Z+.03)],.011,g)
            T(x+c*R_,y+s*R_,Z+.02,[(.012,0),(.055,.02),(.05,.03)],g,n=24); C(x+c*R_,y+s*R_,Z+.05,.013,.1,M('mum','#fbf3df',.5)); S(x+c*R_,y+s*R_,Z+.185,.021,sicak(30,'#ffd9a0'),(1,1,1.7),12)
            for k in range(3): S(x+c*R_,y+s*R_,Z-.03-k*.045,.015-.002*k,kr,(1,1,1.4),8)
            b=a+pi/n
            for k in range(1,8): u=k/8; t=a+(2*pi/n)*u; S(x+math.cos(t)*R_*.985,y+math.sin(t)*R_*.985,Z-.005-.11*math.sin(pi*u),.012,kr,n=8)
    l=bpy.data.lights.new('av','POINT'); l.energy=150*r; l.color=G('#ffd6a0'); l.shadow_soft_size=r*.6; o=bpy.data.objects.new('av',l); bpy.context.scene.collection.objects.link(o); o.location=(x,y,z-.45)
def aplik(x,y,z):
    g=altin(.2); C(x,y,z,.07,.03,g,rot=(pi/2,0,0))
    for q in(-1,1): boru([(x,y-.03,z),(x+q*.07,y-.1,z-.05),(x+q*.13,y-.12,z+.04)],.008,g); T(x+q*.13,y-.12,z+.04,[(.01,0),(.035,.015)],g,n=20); T(x+q*.13,y-.12,z+.1,[(.055,0),(.032,.09)],M('sapka','#ffe6bd',.7,em=3.2),n=28)
def perdeK(x,y,z0,z1,w,m,yon=1,bag=True):
    """bağlı kadife perde; yon: toplandığı yan"""
    n,k=70,40; v=[]; f=[]
    for j in range(k+1):
        t=j/k; Z=z1-(z1-z0)*t; b=abs(t-.62); dar=1-.62*math.exp(-(b/.16)**2) if bag else 1
        for i in range(n+1): u=i/n; X=yon*(w/2-w*(1-u)*dar) ; v.append((X,-.05*math.sin(u*34+t*.6)*(.55+.45*dar)-.03*math.sin(u*13),Z))
    for j in range(k):
        for i in range(n): q=j*(n+1)+i; f.append((q,q+1,q+n+2,q+n+1))
    ag(v,f,m,(x,y,0),aci=80)
    if bag: zz=z1-(z1-z0)*.62; X=x+yon*(w/2-w*.19); boru([(X-w*.21,y-.09,zz+.03),(X,y-.14,zz-.03),(X+w*.2,y-.07,zz+.05)],.022,altin(.35)); T(X+yon*w*.12,y-.13,zz-.3,[(.02,0),(.045,.02),(.03,.14),(.04,.18),(.015,.24)],altin(.35),n=20)
def pelmet(x,y,z,w,m):
    n=60; v=[];f=[]
    for j in range(9):
        t=j/8
        for i in range(n+1): u=i/n; sark=.34+.2*abs(math.sin(u*pi*3)); v.append((-w/2+w*u,-.1-.07*math.sin(t*pi)-.02*math.sin(u*60)*t,-sark*t))
    for j in range(8):
        for i in range(n): q=j*(n+1)+i; f.append((q,q+1,q+n+2,q+n+1))
    ag(v,f,m,(x,y,z),aci=80); boru([(x-w/2+w*i/60,y-.12,z-.35-.2*abs(math.sin(i/60*pi*3))) for i in range(61)],.014,altin(.35)); K(x,y-.08,z-.02,w+.16,.2,.12,altin(),.02)
def manzara(tur='gunduz',w=900,h=1300):
    r=random.Random(4); i=Image.new('RGB',(w,h)); d=ImageDraw.Draw(i)
    for y in range(h): q=y/h; d.line((0,y,w,y),fill=(int(120+118*q),int(168+62*q),int(222+18*q)) if tur=='gunduz' else (int(26+190*q**2),int(38+110*q**2),int(92+40*q)))
    for k in range(5): x,y,b=r.randint(0,w),r.randint(100,500),r.randint(120,260); [d.ellipse((x+j*b*.4-b*.4,y-b*.12+r.randint(-14,14),x+j*b*.4+b*.4,y+b*.2),fill=(246,248,252)) for j in range(3)] if tur=='gunduz' else None
    d.polygon([(0,820)]+[(x,790+40*math.sin(x/140)+20*math.sin(x/53)) for x in range(0,w+1,20)]+[(w,h),(0,h)],fill=(128,150,140) if tur=='gunduz' else (40,48,80))
    x=0
    while x<w: b=r.randint(30,80); t=880-r.randint(0,90); d.rectangle((x,t,x+b,h),fill=r.choice([(206,200,192),(188,184,182),(222,214,200)]) if tur=='gunduz' else (24,28,52)); [d.rectangle((x+6+k*14,t+10+j*18,x+12+k*14,t+18+j*18),fill=(126,140,158) if tur=='gunduz' else r.choice([(255,206,130),(34,40,70)])) for k in range(int(b/14)-1) for j in range(5)]; x+=b+r.randint(0,12)
    for k in range(120): x,y,b=r.randint(0,w),r.randint(960,h),r.randint(30,90); d.ellipse((x-b,y-b*.7,x+b,y+b*.7),fill=(r.randint(74,104),r.randint(104,130),r.randint(76,96)) if tur=='gunduz' else (18,34,38))
    return i.filter(ImageFilter.GaussianBlur(9))
def pencere(x,y,z0,z1,w,tur='gunduz',em=2.6):
    """kemerli pencere"""
    r=w/2; res(x,y+.02,z0,w,z1-z0,M('mnz'+tur,p=.9,em=em,img=manzara(tur))); bz=fildisi()
    for a in(-1,1): K(x+a*(r+.05),y-.03,z0,.12,.14,z1-z0-r,bz,.015); K(x+a*(r+.13),y-.05,z0,.045,.1,z1-z0-r,altin(),.01)
    for R_,k,m in((r+.05,.06,bz),(r+.14,.024,altin())): boru([(x+R_*math.cos(pi*i/24),y-.05,z1-r+R_*math.sin(pi*i/24)) for i in range(25)],k,m)
    # kemer üstünü duvarla kapat
    n=24; v=[]; f=[]
    for i in range(n+1): a=pi*i/n; v+=[(r*math.cos(a),0,r*math.sin(a)),((r+.01)*(1 if math.cos(a)>0 else -1) if abs(math.cos(a))>.001 else 0,0,r+.02)]
    v=[]; 
    for i in range(n+1): a=pi*i/n; X=r*math.cos(a); v+=[(X,0,r*math.sin(a)),(X,0,r+.03)]
    f=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(n)]; ag(v,f,bz,(x,y,z1-r),aci=10)
    for q in(-.33,0,.33): K(x+q*w,y-.01,z0,.03,.05,z1-z0-(r-math.sqrt(max(0,r*r-(q*w)**2))),bz,.004)
    for k in range(1,5): K(x,y-.014,z0+k*(z1-z0-r)/4.0-.015,w,.05,.03,bz,.004)
    K(x,y-.1,z0-.09,w+.42,.26,.09,mermer(),.012)
def tavanK(w,d,y0,h,ana,cit,n=6,m_=5,oyuk=.16):
    K(0,y0+d/2,h+oyuk,w,d,.1,M('tavi','#e9dcc0',.7),0); a=w/n; b=d/m_
    for i in range(n+1): K(-w/2+i*a,y0+d/2,h,.2,d,oyuk,ana,.02)
    for j in range(m_+1): K(0,y0+j*b,h+.004,w,.2,oyuk,ana,.02)
    for i in range(n):
        for j in range(m_):
            x=-w/2+(i+.5)*a; y=y0+(j+.5)*b
            for ax,ay,ww,dd in((0,b/2-.13,a-.24,.035),(0,-b/2+.13,a-.24,.035),(a/2-.13,0,.035,b-.24),(-a/2+.13,0,.035,b-.24)): K(x+ax,y+ay,h+.02,ww,dd,.05,cit,.008)
            T(x,y,h+oyuk-.07,[(.02,0),(.1,.02),(.16,.07)],cit,n=32); 
            for k in range(8): q=k*pi/4; S(x+.13*math.cos(q),y+.13*math.sin(q),h+oyuk-.03,.045,cit,(1,1,.5),10)
def hali(w,d,zem='#6d1220',ic='#8c1c2a',alt='#d9b25b',gok='#1c2f5c'):
    """el dokuması görünümlü halı: orta madalyon, köşe göbekleri, iki bordür"""
    W=1100; H_=int(W*d/w); i=Image.new('RGB',(W,H_),zem); q=ImageDraw.Draw(i); r=random.Random(3)
    def cicek(x,y,b,c1,c2): 
        for k in range(8): a=k*pi/4; q.ellipse((x+math.cos(a)*b*.6-b*.34,y+math.sin(a)*b*.6-b*.34,x+math.cos(a)*b*.6+b*.34,y+math.sin(a)*b*.6+b*.34),fill=c1)
        q.ellipse((x-b*.34,y-b*.34,x+b*.34,y+b*.34),fill=c2)
    q.rectangle((0,0,W,H_),fill=gok); q.rectangle((26,26,W-26,H_-26),outline=alt,width=7)
    for k in range(int(W/62)): cicek(48+k*62,62,20,alt,ic); cicek(48+k*62,H_-62,20,alt,ic)
    for k in range(int(H_/62)): cicek(62,48+k*62,20,alt,ic); cicek(W-62,48+k*62,20,alt,ic)
    q.rectangle((98,98,W-98,H_-98),fill=zem,outline=alt,width=9); q.rectangle((116,116,W-116,H_-116),outline='#f1e4c4',width=3)
    for k in range(260): cicek(r.randint(140,W-140),r.randint(140,H_-140),r.randint(6,10),r.choice([ic,'#a5404a','#3a4f86']),alt)
    cx,cy=W/2,H_/2
    for s,c in((1,alt),(.95,gok),(.8,alt),(.76,ic),(.5,alt),(.46,gok),(.24,alt)):
        a_,b_=W*.27*s,min(H_*.36,W*.3)*s; q.polygon([(cx+a_*(1+.1*math.cos(12*t))*math.cos(t),cy+b_*(1+.1*math.cos(12*t))*math.sin(t)) for t in [x*2*pi/240 for x in range(240)]],fill=c)
    for k in range(12): a=k*pi/6; cicek(cx+W*.17*math.cos(a),cy+min(H_*.36,W*.3)*.63*math.sin(a),17,'#f1e4c4',ic)
    for a in(0,1):
        for b in(0,1):
            X,Y=(98 if a==0 else W-98),(98 if b==0 else H_-98)
            for s,c in((150,alt),(140,gok),(100,alt),(92,ic)): q.pieslice((X-s,Y-s,X+s,Y+s),[0,270,90,180][a*2+b] if 0 else (0 if (a,b)==(0,0) else 270 if (a,b)==(0,1) else 90 if (a,b)==(1,0) else 180),(90 if (a,b)==(0,0) else 360 if (a,b)==(0,1) else 180 if (a,b)==(1,0) else 270),fill=c)
    a=np.asarray(i,np.float32); a*=(1+np.random.RandomState(1).randn(H_,W,1)*.07); return Image.fromarray(a.clip(0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7))
def haliKoy(y0,w,d,img,ad):
    m=M(ad,p=.95,sheen=.06,img=img); ag([(-w/2,0,0),(w/2,0,0),(w/2,d,0),(-w/2,d,0)],[(0,1,2,3)],m,(0,y0,.014),uv=[(0,0),(1,0),(1,1),(0,1)]); K(0,y0+d/2,0,w,d,.012,M('hsac','#caa65a',.9),0)
def atam(x,y,z,w,kal=.13):
    i=Image.open(KOK+'/karakter/ata.jpg').convert('RGB'); h=w*i.height/i.width; res(x,y-.06,z,w,h,M('ata',p=.3,img=i)); g=altin(.22)
    for k,(o,t) in enumerate(((kal,.05),(kal*.62,.085),(kal*.22,.065))): cita(x,y-t/2,z-o,w+2*o,h+2*o,g if k!=1 else eskia(),kal*.42,t)
    for a in(-1,1):
        for b in(0,1): yildiz8(x+a*(w/2+kal*.6),y-.1,z+b*h+(b*2-1)*kal*.55,.06,g,.03)
    return h
def makamKoltugu(x,y,m,g):
    K(x,y,.44,.7,.62,.13,m,.05); K(x,y+.3,.5,.74,.12,.98,m,.05); cita(x,y+.25,.5,.82,1.05,g,.045,.09); K(x,y+.25,1.53,.6,.09,.06,g,.02); yildiz8(x,y+.18,1.66,.085,g,.05); [S(x+a*.4,y+.25,1.6,.038,g) for a in(-1,1)]
    for j in range(4):
        for i in range(-2,3-(j%2)): S(x+i*.125+(j%2)*.0625,y+.235,.78+j*.17,.014,g,n=10)
    for a in(-1,1): K(x+a*.38,y,.72,.09,.58,.06,g,.02); K(x+a*.38,y-.02,.76,.08,.44,.04,m,.018); K(x+a*.38,y-.24,0,.07,.07,.72,g,.015); S(x+a*.38,y-.29,.76,.05,g)
def makamMasa(y,w,d,m,mY,g,ust=None,h=.8,oyma=True):
    """ağır makam masası (öne girer)"""
    K(0,y,0,w-.16,d-.16,.09,g,.015); K(0,y-d/2+.07,.09,w-.2,.09,h-.17,mY,.012); [K(a*(w/2-.14),y,.09,.12,d-.12,h-.17,m,.012) for a in(-1,1)]
    K(0,y,h-.08,w-.04,d-.02,.035,g,.01); K(0,y,h-.048,w,d+.04,.05,ust or mY,.018)
    n=3; pw=(w-.62)/n
    for i in range(n):
        X=(i-1)*(pw+.05); cita(X,y-d/2+.015,.16,pw,h-.34,g,.026,.03); cita(X,y-d/2+.018,.2,pw-.08,h-.42,eskia(),.01,.02)
    if oyma: gunes(0,y-d/2+.0,.42,.19,g,16); [yildiz8(q*(pw+.05),y-d/2+.0,.42,.09,g,.03) for q in(-1,1)]
    for a in(-1,1): 
        C(a*(w/2-.09),y-d/2+.06,.09,.052,h-.17,m,n=32); T(a*(w/2-.09),y-d/2+.06,h-.2,[(.055,0),(.07,.05),(.075,.11)],g,n=32); T(a*(w/2-.09),y-d/2+.06,.09,[(.075,0),(.07,.05),(.055,.09)],g,n=32)
def yaldizliKoltuk(x,y,rot,m,g):
    c,s=math.cos(rot),math.sin(rot); f=lambda a,b:(x+a*c-b*s,y+a*s+b*c); K(*f(0,0),.36,.68,.64,.14,m,.055,rot); K(*f(0,.31),.42,.66,.1,.72,m,.05,rot); K(*f(0,0),.3,.74,.7,.07,g,.02,rot)
    for a in(-1,1): K(*f(a*.37,.02),.66,.07,.6,.05,g,.02,rot); K(*f(a*.37,.02),.7,.075,.42,.035,m,.016,rot); K(*f(a*.35,.33),.3,.06,.07,.9,g,.02,rot); S(*f(a*.35,.33),1.22,.045,g); [T(*f(a*.32,b),0,[(.022,0),(.034,.1),(.024,.2),(.04,.32)],g,n=16) for b in(-.29,.29)]; K(*f(a*.37,-.27),.3,.05,.05,.38,g,.012,rot)
    K(*f(0,.35),1.12,.7,.07,.07,g,.025,rot); yb=f(0,.33); S(yb[0],yb[1],1.24,.06,g)
def vazo(x,y,z,o=1,rk='#1c3f86',cic=('#b3192c','#f3ece0','#d9808a')):
    T(x,y,z,[(.07*o,0),(.06*o,.03*o),(.13*o,.18*o),(.14*o,.28*o),(.07*o,.42*o),(.085*o,.47*o)],M('vz'+rk,rk,.12,0,.9,doku=('#e8eef8',(16,16,16),0,.03)),n=48); T(x,y,z+.45*o,[(.088*o,0),(.088*o,.025*o)],altin(),n=40); r=random.Random(int(x*50)+7)
    for k in range(44): a=r.uniform(0,6.28); e=r.uniform(0,1); R_=.24*o*math.sqrt(e); Z=z+(.62+.2*(1-e)+r.uniform(-.03,.05))*o; S(x+R_*math.cos(a),y+R_*math.sin(a),Z,.05*o*r.uniform(.8,1.25),M('ck'+cic[k%3],cic[k%3],.7,sheen=.4),(1,1,.8),10)
    for k in range(26): a=r.uniform(0,6.28); S(x+.24*o*math.cos(a),y+.24*o*math.sin(a),z+r.uniform(.5,.66)*o,.055*o,yesil(),(1.3,.5,.35),8)
def kalemlik(x,y,z): K(x,y,z,.34,.14,.02,mermerK(),.006); K(x,y,z+.02,.3,.1,.012,altin(),.004); [boru([(x+a*.08,y,z+.03),(x+a*.14,y-.02,z+.2)],.006,altin() if a<0 else siyah(.3)) for a in(-1,1)]; T(x,y,z+.03,[(.035,0),(.03,.04)],altin(),n=24)
def abajur(x,y,z,o=1,rk='#ffe3b0',g=None): g=g or altin(); T(x,y,z,[(.09*o,0),(.09*o,.02),(.03*o,.05),(.05*o,.12*o),(.015*o,.2*o),(.012*o,.34*o)],g,n=32); T(x,y,z+.32*o,[(.19*o,0),(.11*o,.2*o)],M('abj'+rk,rk,.7,em=2.2)); T(x,y,z+.315*o,[(.192*o,0),(.192*o,.012)],g)
def telefonK(x,y,z,m): K(x,y,z,.2,.18,.045,m,.02); K(x,y+.01,z+.045,.13,.1,.05,m,.025); C(x,y-.055,z+.075,.045,.012,altin(),rot=(.6,0,0)); boru([(x-.11,y+.01,z+.13),(x-.05,y+.01,z+.15),(x+.05,y+.01,z+.15),(x+.11,y+.01,z+.13)],.013,m); [S(x+a*.112,y+.01,z+.118,.027,m) for a in(-1,1)]
def plaka(x,y,z,w,h,yazi,ad,bg='#d6b262',fg='#2b1605',rx=-.35):
    i=Image.new('RGB',(1000,int(1000*h/w)),bg); d=ImageDraw.Draw(i); b=int(i.height*.52); f=ImageFont.truetype(SER,b)
    while d.textlength(yazi,font=f)>900: b-=2; f=ImageFont.truetype(SER,b)
    d.rectangle((14,14,985,i.height-15),outline=fg,width=5); d.text((500,i.height/2),yazi,font=f,fill=fg,anchor='mm'); K(x,y,z,w+.02,.05,h+.015,altin(.3),.006,0,rx); return i
def sarkit(x,y,z,o=1): # sarkaçlı duvar saati
    g=altin(); K(x,y,z,.3*o,.1,.62*o,maun(),.02); C(x,y-.05,z+.44*o,.12*o,.02,g,rot=(pi/2,0,0),n=60); C(x,y-.072,z+.44*o,.105*o,.006,M('kadran','#f7f1e0',.4),rot=(pi/2,0,0),n=60); [K(x+.085*o*math.sin(a),y-.08,z+.44*o+.085*o*math.cos(a)-.006,.008,.004,.012,siyah(.4),0) for a in[k*pi/6 for k in range(12)]]; boru([(x,y-.085,z+.44*o),(x+.05*o,y-.085,z+.47*o)],.005,siyah(.3)); boru([(x,y-.085,z+.44*o),(x-.02*o,y-.085,z+.52*o)],.004,siyah(.3)); boru([(x,y-.05,z+.3*o),(x+.02,y-.05,z+.13*o)],.004,g); C(x+.02,y-.05,z+.12*o,.035*o,.012,g,rot=(pi/2,0,0))
def samdan(x,y,z,o=1):
    g=altin(.18); T(x,y,z,[(.1*o,0),(.1*o,.02),(.03*o,.06),(.05*o,.14*o),(.02*o,.22*o),(.03*o,.4*o)],g,n=32)
    for q in range(5):
        a=q*2*pi/5+.3; X,Y_=(x+.17*o*math.cos(a),y+.17*o*math.sin(a)); boru([(x,y,z+.36*o),(x+.1*o*math.cos(a),y+.1*o*math.sin(a),z+.3*o),(X,Y_,z+.43*o)],.009*o,g); T(X,Y_,z+.42*o,[(.012*o,0),(.04*o,.015)],g,n=16); C(X,Y_,z+.44*o,.012*o,.13*o,M('mum','#fbf3df',.5),n=14); S(X,Y_,z+.6*o,.02*o,sicak(30,'#ffd9a0'),(1,1,1.7),10)
def isiklar(h,g,renk='#ffe4c2',on_=1.):
    isik((0,1.6,h-.25),(0,2.6,0),g,renk,3.6,3.2); isik((-3.2,-4.6,3.6),(0,2.4,1.1),g*.55*on_,'#fff0dd',2.4); isik((3.4,-4.2,3.2),(0,2.6,1.2),g*.36*on_,'#eef2ff',2.6)
def cekim(ad,dunya=.4):
    s=bpy.context.scene; bg=s.world.node_tree.nodes['Background'].inputs; bg[0].default_value=(1,.86,.7,1); bg[1].default_value=dunya; cd=bpy.data.cameras.new('k'); k=bpy.data.objects.new('k',cd); s.collection.objects.link(k); s.camera=k; k.location=(0,KY,KZ); k.rotation_euler=(pi/2,0,0); cd.sensor_fit='HORIZONTAL'; cd.sensor_width=36; cd.lens=36*(2.4-KY)/GEN_D; BOY,cd.shift_y=KAM[ad]; cd.clip_end=200
    r=s.render; r.resolution_x=int(EN*OL); r.resolution_y=int(BOY*OL); r.image_settings.file_format='PNG'; r.image_settings.color_mode='RGB'; t0=time.time(); r.filepath=HAM+ad+'.png'; bpy.ops.render.render(write_still=True); t1=time.time()
    ONs=set(ON); s.cycles.samples=16; s.cycles.use_denoising=False; s.cycles.max_bounces=0; s.view_settings.view_transform='Raw'; s.view_settings.look='None'; s.view_settings.exposure=0; s.world.node_tree.nodes['Background'].inputs[1].default_value=0
    def em(v):
        m=bpy.data.materials.new('ms%d'%v); m.use_nodes=True; t=m.node_tree; o=[q for q in t.nodes if q.type=='OUTPUT_MATERIAL'][0]; n=t.nodes.new('ShaderNodeEmission'); n.inputs[0].default_value=(v,v,v,1); t.links.new(n.outputs[0],o.inputs[0]); return m
    a,b=em(1),em(0)
    for o in s.objects:
        if o.type=='LIGHT': o.hide_render=True
        elif o.type in('MESH','CURVE'): o.data.materials.clear(); o.data.materials.append(a if o in ONs else b)
    r.filepath=HAM+ad+'_on_m.png'; r.image_settings.color_mode='BW'; bpy.ops.render.render(write_still=True); print('BITTI',ad,round(t1-t0),round(time.time()-t0),flush=True)

# ================================================================ CUMHURBAŞKANI MAKAMI
def cb():
    H=5.7; W=9.2; Y=5.6; g=altin(); fi=fildisi(); bpy.context.scene.view_settings.exposure=.38
    K(0,-1,-.1,W,14,.1,M('mzem','#efe5d3',.1,0,.6,doku=('#cdb99a',(.7,.7,.7),0,.1)),0)
    for q in np.arange(-5.5,5.6,1.1): K(0,q,0,W,.035,.002,M('kosz','#7b4a22',.12,0,.6),0)
    for q in np.arange(-4.4,4.5,1.1): K(q,0,0,.035,12,.002,M('kosz','',.12),0)
    haliKoy(-3.4,5.2,6.6,hali(5.2,6.6),'halcb')
    K(0,Y+.1,0,W,.2,H+.3,fi,0); [K(a*(W/2+.05),-1,0,.1,14,H+.3,fi,0) for a in(-1,1)]; tavanK(W,11,-5.2,H,fi,g,7,8,.2)
    # kartonpiyer ve süpürgelik
    for z,d,k in((H-.12,.34,.12),(H-.22,.24,.1),(H-.3,.14,.06)): K(0,Y-d/2,z,W,d,k,fi if k!=.06 else g,.02)
    for i in range(46): K(-W/2+.1+i*.2,Y-.27,H-.3,.09,.09,.09,fi,.01)
    K(0,Y-.03,0,W,.07,.26,mermerK(),.01); K(0,Y-.04,.26,W,.06,.035,g,.008); K(0,Y-.03,1.08,W,.07,.05,g,.01)
    # orta niş: kadife + portre + ışın demeti
    K(0,Y-.05,.3,2.3,.1,4.55,maun(),.015); K(0,Y-.1,.5,2.02,.05,3.95,M('kadife','#5d0f1b',.85,sheen=.7,doku=('#741624',(26,26,26),.12,.25)),.01); cita(0,Y-.13,.42,2.2,4.12,g,.07,.07); cita(0,Y-.13,.55,1.9,3.86,eskia(),.025,.04)
    h=atam(0,Y-.14,2.06,1.02); gunes(0,Y-.14,4.02,.3,g,24); K(0,Y-.17,1.78,.9,.03,.09,g,.01)
    spot((0,3.5,5.4),(0,Y,2.7),210,'#ffe6bf',44)
    # sütunlar
    for a in(-1,1): sutun(a*1.46,Y-.32,H-.32,M('smer','#e9dfcd',.16,0,.5,doku=('#bfa985',(1.4,1.4,1.4),0,.12)),.2); sutun(a*3.12,Y-.32,H-.32,M('smer','',.16),.2)
    # pencereler
    for a in(-1,1):
        x=a*2.29; pencere(x,Y-.02,.62,4.75,1.08); k=M('kperde','#7c1322',.75,sheen=.8,doku=('#8f1b2c',(30,30,30),.08,.2)); perdeK(x-.5,Y-.26,.04,4.86,.52,k,-1); perdeK(x+.5,Y-.26,.04,4.86,.52,k,1); pelmet(x,Y-.24,4.92,1.36,k); isik((x,Y-.35,2.7),(x*.5,1.5,.6),70,'#f3f6ff',1.0,2.6); aplik(a*1.46,Y-.56,2.35) if 0 else None
    avize(0,2.9,4.35,.86,H+.1,14,3)
    # makam: koltuk, bayraklar, masa
    K(0,3.0,0,3.9,2.5,.13,mermerK(),.02); K(0,3.0,.13,3.8,2.4,.02,g,.006); K(0,3.0,.15,3.74,2.34,.02,M('kursuh','#5d0f1b',.95,sheen=.4,doku=('#6d1522',(50,50,50),.3,.3)),.004)
    z0=.17; s0=set(bpy.context.scene.objects); makamKoltugu(0,3.55,M('dbordo','#5a0e18',.36,0,.3,doku=('#6b1420',(26,26,26),.1,.2)),g); bayrak(-1.12,3.75,'tr',2.45); bayrak(.72,3.75,'tr',2.45)
    for o in bpy.context.scene.objects:
        if o not in s0: o.location.z+=z0
    s0=set(bpy.context.scene.objects)
    def m():
        makamMasa(2.35,2.75,1.0,maun(),maunY(),g); t=.802; K(0,2.2,t,.74,.48,.006,M('sumen','#4a0b15',.45,0,.2),.002); cita(0,2.2,t,.76,.5,g,.01,.008) if 0 else None; K(0,2.18,t+.007,.3,.42,.004,beyaz(.8),.001); kalemlik(0,2.6,t); telefonK(.98,2.42,t,M('fil','#efe6d2',.25,0,.7)); telefonK(.72,2.5,t,M('kir','#8f1220',.25,0,.7)); abajur(-1.08,2.4,t,1.05); vazo(-.72,2.55,t,.42)
        K(1.13,2.1,t,.24,.3,.03,deri('#3b1010'),.006); K(1.13,2.1,t+.03,.22,.28,.02,deri('#22304f'),.006); i=plaka(0,1.88,t,.52,.085,'CUMHURBAŞKANI','cb'); res(0,1.843,t+.002,.5,.075,M('plcb',p=.35,img=i),0,-.35)
    on(m)
    for o in bpy.context.scene.objects:
        if o not in s0: o.location.z+=z0
    # konuk köşesi
    kk=M('kkrem','#efe0c2',.7,sheen=.4,doku=('#e2cc9f',(22,22,22),.1,.12))
    def on1():
        for a in(-1,1): yaldizliKoltuk(a*1.55,.35,-a*pi/2*.92,kk,g)
        C(0,.25,.46,.46,.045,mermer(),n=72); T(0,.25,.43,[(.47,0),(.48,.03)],g,n=72); T(0,.25,0,[(.3,0),(.28,.04),(.07,.1),(.05,.3),(.14,.43)],g,n=40); vazo(0,.25,.505,.5,'#7c1322',('#f3ece0','#e9c46a','#f7f3ea')); fincan(-.28,.12,.505); fincan(.28,.12,.505)
    on(on1)
    for a in(-1,1): T(a*2.05,4.3,0,[(.24,0),(.24,.06),(.17,.1),(.15,.8),(.22,.9),(.24,.94)],mermer(),n=48); vazo(a*2.05,4.3,.94,1.0)
    for a in(-1,1): K(a*2.72,3.0,0,.0+.44,.44,.06,mermerK(),.01); T(a*2.72,3.0,.06,[(.2,0),(.16,.05),(.06,.12),(.05,.7),(.1,.8),(.17,.86)],g,n=40); C(a*2.72,3.0,.92,.2,.03,mermer(),n=48); samdan(a*2.72,3.0,.95,1.15)
    isiklar(H,150,'#ffe2ba'); isik((0,.4,2.6),(0,3.2,5.9),60,'#ffd9a2',3.2,2.0); cekim('cb',.5)

# ================================================================ YARDIMCI MAKAMLARI
def turkiye(w=1500,h=700,z='#13264c',k=('#d9b25b','#c99c44','#e6c67c','#b98a35','#f0d896')):
    V=json.load(open(B+'/iller.json')); L=[p for q in V for p in ([q] if isinstance(q[0][0],(int,float)) else q)]; i=Image.new('RGB',(w,h),z); d=ImageDraw.Draw(i); X=[a for q in L for a in q]; x0,x1,y0,y1=min(a[0] for a in X),max(a[0] for a in X),min(a[1] for a in X),max(a[1] for a in X); o=min(w*.9/(x1-x0),h*.8/(y1-y0)); dx=(w-(x1-x0)*o)/2; dy=(h-(y1-y0)*o)/2; r=random.Random(5)
    for q in L: d.polygon([(dx+(a-x0)*o,dy+(b-y0)*o) for a,b in q],fill=r.choice(k),outline=z)
    return i
def yardimci(no):
    lac=no==1; H=4.3; W=8.4; Y=5.3; g=altin(.26); bpy.context.scene.view_settings.exposure=.72
    pan=ceviz() if lac else M('acikm','#8a5c34',.4,0,.3,doku=('#b48352',(1.2,1.2,13),.05,.24)); panY=cevizY() if lac else M('acikmY','#8a5c34',.32,0,.45,doku=('#b48352',(12,1.2,1.2),.05,.24)); rk='#1a2a55' if lac else '#17463a'; kad=M('kad%d'%no,rk,.85,sheen=.6,doku=('#22366b' if lac else '#1f5a4a',(26,26,26),.12,.25)); fi=M('fil2','#e6dcc9',.6)
    K(0,-1,-.1,W,13,.1,parke(),0); haliKoy(-3.0,4.7,5.9,hali(4.7,5.9,*(('#1b2b57','#8c1c2a','#d9b25b','#101a38') if lac else ('#16473b','#8a5c34','#e0c27a','#0d2a24'))),'hal%d'%no)
    K(0,Y+.1,0,W,.2,H+.2,fi,0); [K(a*(W/2+.05),-1,0,.1,13,H+.2,fi,0) for a in(-1,1)]; K(0,-1,H+.1,W,13,.1,M('tv2','#ece4d5',.8),0)
    for a,b in((0,0),): cita_=0
    for ww,dd,z in((6.2,7.4,.0),): 
        for x in(-1,1): K(x*ww/2,.8,H-.02,.24,dd,.12,fi,.03); K(x*(ww/2-.16),.8,H,.04,dd-.3,.05,g,.01)
        for y in(-1,1): K(0,.8+y*dd/2,H-.02,ww+.24,.24,.12,fi,.03); K(0,.8+y*(dd/2-.16),H,ww-.3,.04,.05,g,.01)
        serit(0,.8+dd/2-.3,H+.06,ww-.5,.04,9); [serit(x*(ww/2-.3),.8,H+.06,.04,dd-.6,9) for x in(-1,1)]
    # lambri duvar
    n=9; pw=W/n
    for i in range(n):
        x=-W/2+(i+.5)*pw
        if lac or not 1.3<abs(x)<2.7: K(x,Y-.03,.12,pw-.02,.06,H-.35,pan,.008); cita(x,Y-.065,.22,pw-.16,.82,g if lac else panY,.018,.02); cita(x,Y-.065,1.2,pw-.16,H-1.75,panY,.03,.025)
        else: K(x,Y-.03,.12,pw-.02,.06,.5,pan,.008)
    K(0,Y-.06,0,W,.09,.14,panY,.012); [K(a,Y-.06,1.08,b,.08,.06,panY,.012) for a,b in(((0,W),) if lac else ((0,2.6),(-3.6,1.6),(3.6,1.6)))]; K(0,Y-.1,H-.24,W,.18,.14,panY,.02); K(0,Y-.12,H-.27,W,.05,.03,g,.006)
    K(0,Y-.1,.14,2.0,.08,H-.46,kad,.01); cita(0,Y-.13,.14,2.08,H-.42,g,.045,.05); atam(0,Y-.14,2.0,.8,.1); spot((0,3.6,4.1),(0,Y,2.5),110,'#ffe6c2',46)
    if lac:
        for a in(-1,1): raf(a*2.0,Y-.32,.14,1.5,3.5,6,cevizY(),.34,.86,4+a); cita(a*2.0,Y-.5,.12,1.58,3.56,g,.03,.03); serit(a*2.0,Y-.42,3.6,1.3,.03,12)
    else:
        for a in(-1,1): 
            x=a*2.0; pencere(x,Y-.05,.7,3.75,1.0,'gunduz',2.3); k=M('ypr','#17463a',.75,sheen=.7,doku=('#1f5a4a',(30,30,30),.08,.2)); perdeK(x-.5,Y-.27,.03,3.8,.44,k,-1); perdeK(x+.5,Y-.27,.03,3.8,.44,k,1); pelmet(x,Y-.25,3.86,1.28,k); isik((x,Y-.4,2.4),(x*.5,1.5,.6),55,'#f3f6ff',.9,2.2)
    avize(0,2.7,3.42,.55,H+.1,10,2)
    makamKoltugu(0,3.45,deri('#17213f' if lac else '#123229'),altin(.3) if 0 else M('klt%d'%no,'#5a3318',.35,0,.4)); bayrak(-1.12,3.65,'tr',2.35); bayrak(.72,3.65,'tr',2.35)
    def m():
        makamMasa(2.4,2.5,.95,pan,panY,g if lac else M('mkoyu','#4c2f18',.35,0,.4),None if lac else deri('#17463a') if 0 else None,.79,False); t=.79+.002; K(0,2.25,t,.66,.44,.006,deri(rk),.002); K(0,2.23,t+.007,.29,.4,.004,beyaz(.8),.001); telefonK(.9,2.5,t,siyah(.3)); i=plaka(0,1.97,t,.62,.085,'CUMHURBAŞKANI YARDIMCISI','y',*(('#d6b262','#2b1605') if lac else ('#e6e2d6','#123229'))); res(0,1.933,t+.002,.6,.075,M('ply',p=.35,img=i),0,-.35)
        if lac: abajur(-.95,2.5,t,.95,'#bfe3c9' if 0 else '#ffe3b0'); K(-.55,2.52,t,.24,.17,.02,ceviz(),.004); S(-.55,2.52,t+.15,.095,M('kure','#24507e',.3,0,.5,doku=('#c9b06a',(9,9,9),0,.04))); K(1.0,2.12,t,.25,.32,.035,deri('#7a1420'),.006)
        else: dizust(-.85,2.42,t,.35,'grafik'); vazo(.55,2.6,t,.36,'#e8e2d2',('#f3ece0','#e9c46a','#8fb48a')); K(1.0,2.12,t,.25,.32,.035,deri('#17463a'),.006)
    on(m); dk=deri('#5b2f1c' if lac else '#c9b48f')
    def on1():
        for a in(-1,1): tekli(a*1.42,.4,dk,-a*pi/2*.92,.82)
        sehpa(0,.3,.42,mermerK() if lac else mermer(),.42); fincan(-.16,.24,.42); fincan(.16,.34,.42); vazo(0,.36,.42,.26,'#1c3f86' if lac else '#e8e2d2')
    on(on1)
    if lac: abajur(-2.55,4.2,.72,1.1) if 0 else None
    else: pass
    [bitki(a*2.35,3.9,1.5) for a in(-1,1)] if lac else [T(a*2.0,4.35,0,[(.2,0),(.2,.05),(.14,.1),(.13,.68),(.2,.78)],mermer(),n=40) for a in(-1,1)]+[vazo(a*2.0,4.35,.78,.8,'#e8e2d2',('#f3ece0','#e9c46a','#8fb48a')) for a in(-1,1)]
    isiklar(H,120,'#ffe6c4'); cekim('cby%d'%no)

# ================================================================ BAŞDANIŞMAN: ÖZEL KALEM
def ajanda(w=1500,h=900):
    i=Image.new('RGB',(w,h),'#0e1a38'); d=ImageDraw.Draw(i); f=lambda b,k='Bold':ImageFont.truetype(F+k+'.otf',b); d.text((46,34),'Cumhurbaşkanı Programı',font=f(54),fill='#f3e2b4'); r=random.Random(9); G_=['Pzt','Sal','Çar','Per','Cum','Cmt','Paz']; cw=(w-150)/7
    for k,x in enumerate(G_): d.text((110+k*cw+cw/2,142),x,font=f(34,'SemiBold'),fill='#aebbe0',anchor='mm')
    for j in range(8): y=180+j*86; d.text((92,y+10),'%02d.00'%(9+j*2 if j<7 else 23),font=f(26,'Medium'),fill='#7f8dba',anchor='ra'); d.line((110,y,w-40,y),fill='#24325f',width=2)
    for k in range(8): d.line((110+k*cw,168,110+k*cw,h-30),fill='#24325f',width=2)
    for k in range(7):
        for j in sorted(r.sample(range(8),r.choice([2,3,3]))): y=180+j*86; c=r.choice(['#c8993a','#2f6fd0','#2c9a76','#a63a4a']); d.rounded_rectangle((116+k*cw,y+6,104+(k+1)*cw,y+76),10,fill=c); d.rectangle((130+k*cw,y+22,130+k*cw+r.randint(60,130),y+32),fill='#ffffff'); d.rectangle((130+k*cw,y+46,130+k*cw+r.randint(40,100),y+53),fill='#e8ecf8')
    return i
def basd():
    H=3.9; W=7.8; Y=5.1; g=altin(.26); bpy.context.scene.view_settings.exposure=.82; du=M('dbej','#d9cbb2',.7); pan=ceviz(); panY=cevizY()
    K(0,-1,-.1,W,13,.1,parke(),0); haliKoy(-2.6,4.3,5.2,hali(4.3,5.2,'#5a2630','#7b2f3a','#d9b98a','#3a1a24'),'halb'); K(0,Y+.1,0,W,.2,H+.2,du,0); [K(a*(W/2+.05),-1,0,.1,13,H+.2,du,0) for a in(-1,1)]; K(0,-1,H,W,13,.1,M('tv3','#ece4d5',.8),0)
    for a in(-1,1): K(a*2.6,.6,H-.14,.3,8,.14,du,.03); serit(a*2.42,.6,H-.06,.03,7.6,9)
    n=8; pw=W/n
    for i in range(n): x=-W/2+(i+.5)*pw; K(x,Y-.03,.12,pw-.02,.06,.94,pan,.008); cita(x,Y-.065,.22,pw-.16,.74,panY,.03,.025)
    K(0,Y-.06,0,W,.09,.14,panY,.012); K(0,Y-.06,1.05,W,.1,.06,panY,.012); K(0,Y-.08,H-.16,W,.16,.16,du,.03)
    # ajanda panosu
    K(-.62,Y-.06,1.42,2.36,.07,1.46,siyah(.3),.012); res(-.62,Y-.1,1.46,2.28,1.37,M('ajn',p=.3,em=1.25,img=ajanda())); cita(-.62,Y-.07,1.36,2.5,1.58,g,.03,.05)
    # Cumhurbaşkanı makamına açılan kapı
    x=1.68; K(x,Y-.05,0,1.5,.12,2.95,panY,.015); K(x,Y-.09,.0,1.24,.06,2.62,maun(),.01)
    for a in(-1,1): 
        for z,h in((.16,.9),(1.2,1.28)): cita(x+a*.31,Y-.125,z,.5,h,g,.02,.02); cita(x+a*.31,Y-.125,z+.06,.38,h-.12,maunY(),.03,.03)
        S(x+a*.05,Y-.16,1.12,.032,g); C(x+a*.05,Y-.12,1.12,.03,.02,g,rot=(pi/2,0,0))
    K(x,Y-.12,2.62,1.44,.16,.12,panY,.02); i=plaka(x,Y-.14,2.76,1.2,.17,'CUMHURBAŞKANI MAKAMI','kp',rx=0); res(x,Y-.17,2.765,1.18,.155,M('plkp',p=.35,img=i)); gunes(x,Y-.12,3.22,.17,g,20)
    sarkit(-2.25,Y-.05,1.75,1.0); spot((-.6,3.4,3.7),(-.6,Y,2.1),40,'#ffeccd',60); spot((x,3.4,3.7),(x,Y,1.6),75,'#ffe2b4',44)
    # dolaplar
    K(-.62,Y-.3,0,2.6,.42,.98,panY,.012); [cita(-.62+q*.64,Y-.52,.1,.6,.8,pan,.05,.03) for q in(-1.5,-.5,.5,1.5)]; [S(-.62+q*.64+.2,Y-.55,.56,.016,g) for q in(-1.5,-.5,.5,1.5)]; r=random.Random(3)
    for k in range(22): 
        if k in(8,9,10,14): continue
        K(-1.78+k*.075,Y-.3,.98,.06,.26,.3,M('kls%d'%(k%4),['#26406f','#7a1f2a','#2c5a48','#c9a35a'][k%4],.6),.004); K(-1.78+k*.075,Y-.435,1.12,.04,.006,.08,beyaz(.8),0)
    vazo(.38,Y-.3,.98,.42,'#1c3f86')
    koltukO(0,3.35,0,deri('#3a2418'),.8); bayrak(-1.62,3.95,'tr',2.2) if 0 else bayrak(2.28,4.35,'tr',2.2) if 0 else None
    def m():
        w,d,y=2.7,.92,2.4; K(0,y,.0,w-.2,d-.2,.08,siyah(.4),.01); K(0,y-d/2+.08,.08,w-.24,.06,.63,pan,.01); [K(a*(w/2-.2),y,.08,.3,d-.12,.63,pan,.012) for a in(-1,1)]; K(0,y,.71,w,d,.05,panY,.016); K(0,y,.7,w-.02,d-.02,.012,g,.004); [cita(q*.8,y-d/2+.045,.16,.72,.46,g,.016,.02) for q in(-1,0,1)]
        t=.762; telefonK(.74,2.5,t,siyah(.3)); telefonK(.98,2.42,t,M('kir2','#8f1220',.25,0,.7)); telefonK(1.2,2.32,t,M('fil3','#efe6d2',.25,0,.7)); ekranK(-.78,2.5,t+.15,.52,'liste',0+pi*0+.5); abajur(-1.18,2.55,t,.85)
        K(0,2.2,t,.56,.38,.02,deri('#5a1a22'),.004); [K(a*.135,2.2,t+.02,.255,.35,.012,beyaz(.85),.003) for a in(-1,1)]; [K(a*.135,2.08+k*.045,t+.0325,.19,.006,.001,gri(),0) for a in(-1,1) for k in range(6)]; boru([(.2,2.08,t+.04),(.3,2.24,t+.045)],.006,altin())
        for k in range(4): K(.44,2.3,t+k*.028,.24,.32,.026,M('dsy%d'%k,['#c9a35a','#26406f','#efe6d2','#7a1f2a'][k],.6),.003,.05*k)
        i=plaka(-.32,2.01,t,.6,.08,'BAŞDANIŞMAN','bd'); res(-.32,1.976,t+.002,.58,.07,M('plbd',p=.35,img=i),0,-.35); fincan(-.42,2.3,t)
    on(m)
    def on1():
        for a in(-1,1): tekli(a*1.5,.5,kumas('#5b6d8f'),-a*pi/2*.9,.78)
        sehpa(0,.35,.38,mese(),.4); [K(-.05+.03*k,.33,.4+k*.012,.26,.34,.012,M('drg%d'%k,['#a63a4a','#2f6fd0','#efe6d2'][k],.5),.002,.3*k) for k in range(3)]; fincan(.2,.42,.4)
    on(on1); bitki(-2.15,4.2,1.35); isiklar(H,105,'#ffe9cb'); cekim('basd')
if __name__=='__main__':
    for ad in(sys.argv[1:] or ['cb','cby1','cby2','basd']): ON.clear(); bas(); {'cb':cb,'cby1':lambda:yardimci(1),'cby2':lambda:yardimci(2),'basd':basd}[ad]()
