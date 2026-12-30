"""Çiçekçi: çiçek, buket, çelenk katmanları. Makam odası kamerası/ışığı (oda) ve koridor (dik) + mağaza çekimi (urun)."""
import odaparca as OP
from odaparca import *
from mathutils import Quaternion
CIK='/home/claude/kisi/cicek/'; os.makedirs(CIK,exist_ok=True)
GA=2.399963
# ---------------------------------------------------------------- yaprak ağı
def yap_ag(L,W,kiv=.0,cup=.2,dalga=0.,uc=.5,nu=9,nv=7,r=None,kok=.12,yuv=0,dis=0.):
    v=[];k=[]
    for i in range(nu):
        u=i/(nu-1)
        w=W*(kok+(1-kok)*math.sin(math.pi*min(1,u**uc*.5+.0))**.9) if uc<9 else W
        w*= (1-max(0,(u-.72)/.28)**2.6*.72) if not yuv else 1
        if yuv: w=W*(kok+(1-kok)*math.sin(math.pi/2*min(1,u/.62))**1.1)
        for j in range(nv):
            s=j/(nv-1)*2-1; dz=kiv*u*u*L+cup*s*s*w
            if dalga: dz+=dalga*L*math.sin(s*7+(r or 0)*3+u*2)*u**3; 
            if yuv: ge=1-math.sqrt(max(0,1-(abs(s)*.985)**2.3)); x=L*u*(1-ge*.62*u); dz=kiv*(x/L)**2*L+cup*s*s*w*(1-.35*u)-dis*L*max(0,u-.70)**2*9+dalga*L*math.sin(s*5+(r or 0))*u**3; v.append((x,s*w/2*(1-.10*u*u),dz)); k.append(u); continue
            v.append((u*L-(abs(s)**2.5)*L*.12*u,s*w/2,dz)); k.append(u)
    f=[(i*nv+j,i*nv+j+1,(i+1)*nv+j+1,(i+1)*nv+j) for i in range(nu-1) for j in range(nv-1)]
    return np.array(v),f,np.array(k)
def don_(v,egim,az,ofs=(0,0,0)):
    c,s=math.cos(egim),math.sin(egim); x=v[:,0]*c-v[:,2]*s; z=v[:,0]*s+v[:,2]*c; y=v[:,1]; x=x+ofs[0]; z=z+ofs[2]; c,s=math.cos(az),math.sin(az)
    return np.stack([x*c-y*s,x*s+y*c,z],1)
class Ag:
    def __init__(s): s.v=[];s.f=[];s.k=[];s.m=[];s.n=0
    def ek(s,v,f,k,mi=0): s.v.append(v); s.f+=[tuple(q+s.n for q in g) for g in f]; s.m+=[mi]*len(f); s.k.append(k); s.n+=len(v)
    def ag(s,ad,mats):
        me=bpy.data.meshes.new(ad); me.from_pydata(np.concatenate(s.v).tolist(),[],s.f); at=me.attributes.new('k','FLOAT','POINT'); at.data.foreach_set('value',np.concatenate(s.k).astype(np.float32)); me.shade_smooth(); [me.materials.append(m) for m in mats]; me.polygons.foreach_set('material_index',s.m); return me
def tac(ad,dip,uc,puruz=.6,sheen=.1,oyn=.07):
    """taç yaprağı: dipten uca renk geçişi, nesne başına küçük ton oynaması, ince ışık geçirme"""
    m=bpy.data.materials.new(ad); t,b=dugum(m); N=t.nodes.new; L=t.links.new; at=N('ShaderNodeAttribute'); at.attribute_name='k'; cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; G=lambda c:(*[(q/255)**2.2 for q in c],1); e[0].position=.10; e[0].color=G(dip); e[1].position=.85; e[1].color=G(uc); L(at.outputs['Fac'],cr.inputs[0]); hs=N('ShaderNodeHueSaturation'); oi=N('ShaderNodeObjectInfo'); mr=N('ShaderNodeMapRange'); mr.inputs[3].default_value=1-oyn*2; mr.inputs[4].default_value=1+oyn; L(oi.outputs['Random'],mr.inputs[0]); L(mr.outputs[0],hs.inputs['Value']); L(cr.outputs[0],hs.inputs['Color']); L(hs.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=puruz; b.inputs['Sheen Weight'].default_value=sheen; b.inputs['Subsurface Weight'].default_value=.18; b.inputs['Subsurface Radius'].default_value=(.02,.01,.006); return m
def yesil(ad='yes',a=(30,66,34),b=(74,122,58)): return tac(ad,a,b,.42,.15,.12)
# ---------------------------------------------------------------- çiçekler (birim: metre, +Z yukarı bakar)
def gerbera(ad,uc,dip,orta=(58,34,20),R_=.050):
    g=Ag(); r=R(1)
    for kat,(n,L,eg) in enumerate(((22,1.,.10),(20,.86,.26),(18,.42,.62))):
        for i in range(n): v,f,k=yap_ag(R_*L*r.uniform(.94,1.04),R_*(.25 if kat<2 else .13),-.12,.35,kok=.5,uc=.8); g.ek(don_(v,eg+r.uniform(-.06,.06),i/n*6.2832+kat*.14,(R_*.16,0,R_*.03*kat)),f,k)
    n=20
    for i in range(70): a=i*GA; q=R_*.24*math.sqrt(i/70); v,f,k=yap_ag(R_*.09,R_*.05,0,0,nu=4,nv=3); g.ek(don_(v,1.3,a,(q,0,R_*.07)),f,k*0+.5,1)
    return g.ag(ad,[tac(ad+'t',dip,uc),mal(ad+'o',orta,.8)])
def karanfil(ad,uc,dip,R_=.036):
    g=Ag(); r=R(2)
    for kat,(n,L,eg) in enumerate(((9,1.,.12),(9,.95,.42),(8,.86,.78),(7,.74,1.1),(5,.62,1.38))):
        for i in range(n): v,f,k=yap_ag(R_*L*r.uniform(.9,1.06),R_*.98,.05,.10,.16,nu=9,nv=11,r=r.uniform(0,6),kok=.2); g.ek(don_(v,eg+r.uniform(-.12,.12),i/n*6.2832+kat*.5+r.uniform(-.1,.1),(R_*.03,0,0)),f,k)
    return g.ag(ad,[tac(ad+'t',dip,uc)])
def gul(ad,uc,dip,R_=.036,ac=1.):
    """sarmal açılan gül: iç yapraklar kapalı, dış yapraklar geniş, uçları dışa kıvrık"""
    g=Ag(); r=R(3); n=24
    for i in range(n):
        t=i/(n-1); eg=1.62-1.05*t**1.7*ac; L=R_*(1.02+.16*t); W=R_*(.80+1.05*t); v,f,k=yap_ag(L,W,.10-.10*t,.46-.20*t,.018,nu=13,nv=13,r=i*1.7,kok=.45,yuv=1,dis=.10+.34*t); q=don_(v,eg,i*GA+r.uniform(-.1,.1),(R_*(.03+.24*t),0,R_*(.10-.20*t))); g.ek(q,f,k)
    for i in range(5): v,f,k=yap_ag(R_*.95,R_*.30,-.35,.2); g.ek(don_(v,-.25,i*1.2566,(R_*.1,0,-R_*.10)),f,k,1)
    v,f,k=yap_ag(R_*.5,R_*.4); 
    return g.ag(ad,[tac(ad+'t',dip,uc,.58,.12),yesil(ad+'y')])
def papatya(ad,uc,dip,R_=.030):
    g=Ag(); r=R(4)
    for kat,(n,L,eg) in enumerate(((20,1.,.06),(18,.88,.38),(16,.72,.74),(12,.55,1.1),(8,.40,1.4))):
        for i in range(n): v,f,k=yap_ag(R_*L,R_*.20,.10,.5,nu=6,nv=4,kok=.5); g.ek(don_(v,eg+r.uniform(-.08,.08),i/n*6.2832+kat*.2),f,k)
    return g.ag(ad,[tac(ad+'t',dip,uc)])
def yaprak(ad,L=.13,W=.042,m=None):
    g=Ag(); v,f,k=yap_ag(L,W,-.22,.55,nu=10,nv=7,uc=.75,kok=.05); g.ek(v,f,k); return g.ag(ad,[m or yesil(ad+'m')])
def egrelti(ad,L=.26,m=None):
    g=Ag()
    for i in range(17):
        t=i/16
        for s in(-1,1): v,f,k=yap_ag(L*(.34*math.sin(math.pi*(t*.82+.14))+.03),L*.075,-.15,.4,nu=6,nv=4,uc=.8); q=don_(v,.05,s*(1.05-.35*t)); q[:,0]+=t*L; q[:,2]-=.30*L*t*t; g.ek(q,f,k)
    return g.ag(ad,[m or yesil(ad+'m',(26,60,30),(64,112,52))])
def cipso(ad,renk=(250,248,244)):
    g=Ag(); r=R(6)
    for i in range(26):
        p=r.normal(0,1,3); p=p/np.linalg.norm(p)*.036*r.uniform(.5,1); p[2]=abs(p[2])
        for j in range(5): v,f,k=yap_ag(.0055,.005,.1,.2,nu=4,nv=3); g.ek(don_(v,.5,j*1.2566)+p,f,k)
    return g.ag(ad,[tac(ad+'t',(226,230,214),renk)])
def koy(me,yer,yon,ol=1.,don=None,r=R(0)):
    o=bpy.data.objects.new(me.name,me); bpy.context.scene.collection.objects.link(o); o.location=yer; o.rotation_mode='QUATERNION'; q=Vector(yon).to_track_quat('Z','Y'); o.rotation_quaternion=q@Quaternion((0,0,1),r.uniform(0,6.28) if don is None else don); o.scale=(ol,)*3; return o
def koy_yap(me,yer,uz,ust,ol=1.):
    """yaprak: +X yönü uz, +Z yönü ust"""
    X=Vector(uz).normalized(); Z=Vector(ust); Z=(Z-X*Z.dot(X)).normalized(); Y=Z.cross(X); from mathutils import Matrix
    o=bpy.data.objects.new(me.name,me); bpy.context.scene.collection.objects.link(o); M=Matrix((X,Y,Z)).transposed().to_4x4(); o.matrix_world=Matrix.Translation(yer)@M@Matrix.Scale(ol,4); return o
def saten(ad,rk): return mal(ad,rk,.36,0,.12,sheen=.15)
# ---------------------------------------------------------------- çelenk
def kusak(X,Y,Z,w,h,m,kenar,bom=.045):
    """isim kuşağı: ortası dışa bombeli saten şerit, altın kenarlı"""
    n=40; v=[];f=[]
    for i in range(n):
        s=i/(n-1)*2-1
        for z in(-1,1): v.append((X+s*w/2,Y-bom*math.cos(s*1.45)-.004*math.sin(s*9),Z+z*h/2+.006*math.cos(s*3)))
    f=[(2*i,2*i+2,2*i+3,2*i+1) for i in range(n-1)]; me=bpy.data.meshes.new('ks'); me.from_pydata(v,[],f); o=bpy.data.objects.new('ks',me); bpy.context.scene.collection.objects.link(o); ekle(o,m,1); q=o.modifiers.new('k','SOLIDIFY'); q.thickness=.003
    for z in(-1,1): boru([(a[0],a[1]-.003,a[2]-z*.010) for a in v[(0 if z<0 else 1)::2][::3]+[v[-2 if z<0 else -1]]],.0026,kenar)
def fiyonk(X,Y,Z,s,m,uzun=.42):
    def bant(p,en,m):
        v=[]; n=len(p)
        for a,w in zip(p,en): v+=[(a[0],a[1]+.10*w*abs(z)*1.2,a[2]+z*w) for z in(-1,-.5,0,.5,1)]
        me=bpy.data.meshes.new('fy'); me.from_pydata(v,[],[(5*i+j,5*i+5+j,5*i+6+j,5*i+1+j) for i in range(n-1) for j in range(4)]); o=bpy.data.objects.new('fy',me); bpy.context.scene.collection.objects.link(o); ekle(o,m,1); o.modifiers.new('k','SOLIDIFY').thickness=.0025
    for q in(-1,1):
        t=np.linspace(0,1,40); x=np.sin(t*math.pi)**.85; p=[(X+q*s*(.06+1.0*x[i]),Y-.05*s-.42*s*math.sin(t[i]*2*math.pi+.25)*(.35+.65*x[i])-.05*s,Z+s*(.10*x[i]+.05*math.sin(t[i]*6.28))) for i in range(40)]; bant(p,[s*(.10+.26*x[i]) for i in range(40)],m)
        v=[]; n=30
        for i in range(n):
            u=i/(n-1); cx=X+q*(.04*s+.40*s*u**.8+.05*s*math.sin(u*5)); cz=Z-uzun*u; cy=Y-.05*s-.10*s*math.sin(u*6+q); w=s*(.07+.15*min(1,u*3)); e=.10*s if i==n-1 else 0; v+=[(cx-w,cy+.03*s*math.sin(u*9),cz-e*.4),(cx,cy-.02*s,cz+e),(cx+w,cy-.03*s*math.sin(u*9),cz-e*.4)]
        me=bpy.data.meshes.new('fk'); me.from_pydata(v,[],[(3*i+j,3*i+j+1,3*i+j+4,3*i+j+3) for i in range(n-1) for j in(0,1)]); o=bpy.data.objects.new('fk',me); bpy.context.scene.collection.objects.link(o); ekle(o,m,1); o.modifiers.new('k','SOLIDIFY').thickness=.0025
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.14*s,location=(X,Y-.12*s,Z+.02*s)); o=bpy.context.object; o.scale=(.95,.7,1.05); ekle(o,m)
def sehpa(X,Y,zt,w,m,geri=.34):
    for q in(-1,1): boru([(X+q*w*.98,Y+.03,0),(X+q*w*.16,Y+.05,zt)],.017,m,False,'POLY')
    boru([(X,Y+geri,0),(X,Y+.07,zt)],.012,m,False,'POLY'); boru([(X-w*.72,Y+.035,.30*zt),(X+w*.72,Y+.035,.30*zt)],.009,m,False,'POLY')
def halkacelenk(X,Y,Z,R0,R1,bolge,aralik,yapmat=None,sd=1,yap_ol=1.,derin=.10):
    """bolge(t,aci) -> (ağ, ölçek). t: 0 iç, 1 dış. Çiçekler torusun ön yarısını sık örter."""
    r=R(sd); Rm=(R0+R1)/2; h=(R1-R0)/2; bpy.ops.mesh.primitive_torus_add(major_radius=Rm,minor_radius=h*.80,location=(X,Y,Z),rotation=(math.pi/2,0,0),major_segments=96,minor_segments=24); o=bpy.context.object; o.scale=(1,1,derin/h); ekle(o,yesil('dolgu',(20,40,22),(20,40,22)))
    P=[]; dene=0
    while dene<24000:
        dene+=1; a=r.uniform(0,6.2832); t=math.sqrt(r.uniform(R0**2,R1**2)); p=np.array([math.cos(a)*t,math.sin(a)*t])
        if all((p[0]-q[0])**2+(p[1]-q[1])**2>aralik**2 for q in P[-9999:]): P.append((p[0],p[1]))
    for x,z in P:
        t=math.hypot(x,z); s=(t-Rm)/h; a=math.atan2(z,x); nx,nz=math.cos(a)*s,math.sin(a)*s; y=-derin*math.sqrt(max(0,1-s*s*.92)); yon=np.array([nx*.9,-max(.35,math.sqrt(max(0,1-s*s))),nz*.9])+r.normal(0,.11,3); me,ol=bolge((s+1)/2,a,r); koy(me,(X+x,Y+y,Z+z),yon,ol*r.uniform(.92,1.08),r=r)
    ya=yaprak('yp1',.15*yap_ol,.045*yap_ol,yapmat); eg=egrelti('eg1',.24*yap_ol,yapmat)
    n=int(2*math.pi*R1/.040)
    for i in range(n):
        a=i/n*6.2832+r.uniform(-.05,.05); rr=R1-.045+r.uniform(-.02,.01); d=np.array([math.cos(a+r.uniform(-.3,.3)),-.25+r.uniform(-.2,.15),math.sin(a+r.uniform(-.3,.3))]); koy_yap(eg if i%3==0 else ya,(X+math.cos(a)*rr,Y-.005+r.uniform(-.03,.04),Z+math.sin(a)*rr),d,(0,-1,.25),r.uniform(.8,1.1))
    for i in range(int(n*.35)):
        a=i/(n*.35)*6.2832; d=(-math.cos(a+.5),-.3,-math.sin(a+.5)); koy_yap(ya,(X+math.cos(a)*(R0+.03),Y-.02,Z+math.sin(a)*(R0+.03)),d,(0,-1,.2),.6)
    return len(P)
KIR=((196,16,34),(110,4,16)); BEY=((250,247,240),(226,226,196)); PEM=((240,150,172),(206,86,120)); SAR=((248,196,52),(222,132,22)); KRE=((248,232,206),(226,196,150)); MOR_=((132,72,150),(78,34,96)); SIY=((40,30,38),(14,10,14)); SMR=((66,28,48),(24,10,20))
def celenk(X=0,Y=0,renk='kirmizi',vaz=None):
    tahta=C1(); al=PR(); Z=1.12; sehpa(X,Y,1.62,.36,tahta)
    if renk=='siyah':
        k,p,g=karanfil('ks',*SIY),papatya('ps',*SMR),gerbera('gs',*SIY,(20,14,16)); ym=yesil('yks',(16,18,16),(38,42,36))
        f=lambda t,a,r:(k,1.05) if t<.34 or t>.72 else ((g,.95) if r.rand()<.55 else (p,1.15))
        halkacelenk(X,Y,Z,.20,.47,f,.047,ym,3); kusak(X,Y-.115,Z-.02,.98,.20,saten('kk',(18,17,20)),mal('gm',(150,152,160),.3,1.)); fiyonk(X,Y-.13,Z-.40,.17,saten('kk2',(20,18,22)),.36); return
    a,b,c={'kirmizi':(KIR,BEY,KIR),'pembe':(PEM,BEY,KRE),'sari':(SAR,BEY,SAR)}[renk]
    k1,k2,g1=karanfil('k1',*a),karanfil('k2',*b),gerbera('g1',*c); p=papatya('p2',*b)
    def f(t,an,r):
        if t<.22: return (p,1.05)
        if t<.62: return (g1,.98) if r.rand()<.55 else (k1,1.05)
        return (k2,1.08) if r.rand()<.8 else (p,1.1)
    halkacelenk(X,Y,Z,.20,.47,f,.047,None,2); kusak(X,Y-.115,Z-.02,.98,.20,saten('kb',(250,247,240)),al); fiyonk(X,Y-.13,Z-.40,.17,saten('kr',{'kirmizi':(176,14,32),'pembe':(214,96,130),'sari':(214,150,30)}[renk]),.36)
def dev(X=0,Y=0):
    al=PR(); Z=1.20; sehpa(X,Y,1.95,.50,C1(),.4); k1,k2,g1,g2,p=karanfil('k1',*KIR),karanfil('k2',*BEY),gerbera('g1',*KIR),gerbera('g2',*BEY,(196,150,40)),papatya('p2',*BEY); gu=gul('gu',*KIR)
    def f(t,a,r):
        if t<.16: return (p,1.05)
        if t<.42: return (gu,1.12) if r.rand()<.8 else (k1,1.1)
        if t<.74: return (g2,1.0) if r.rand()<.6 else (k2,1.12)
        return (k1,1.12) if r.rand()<.75 else (g1,.9)
    halkacelenk(X,Y,Z,.24,.62,f,.050,None,4,1.25,.12)
    r=R(8); ya=yaprak('yp2',.22,.055); eg=egrelti('eg2',.40)
    for cx,cz,n,s in((0,Z+.60,34,.17),(-.44,Z-.44,20,.12),(.44,Z-.44,20,.12)):
        for i in range(15): a=r.uniform(-.3,3.44) if cz>Z else r.uniform(2.6,6.8); koy_yap(eg if i%2 else ya,(X+cx,Y-.08,cz),(math.cos(a),-.3,math.sin(a)*(1 if cz>Z else .7)),(0,-1,.2),r.uniform(.75,1.05))
        for i in range(n): q=s*math.sqrt((i+.5)/n); a=i*GA; d=np.array([math.cos(a)*q,-math.sqrt(max(0,s*s-q*q))*.85,math.sin(a)*q]); koy([gu,g2,k1][i%3],(X+cx+d[0],Y-.10+d[1],cz+d[2]),d+np.array([0,-.03,0]),[1.3,1.1,1.2][i%3],r=r)
    kusak(X,Y-.15,Z-.02,1.28,.25,saten('kb',(250,247,240)),al,.055); fiyonk(X,Y-.17,Z-.52,.24,saten('kr',(176,14,32)),.52)
# ---------------------------------------------------------------- buket ve gül
def demet(X,Y,Z,s=1.,sd=5,yan=1):
    r=R(sd); L=[(gul('bg1',*PEM),1.18),(gul('bg2',*KRE),1.18),(gul('bg3',*KIR),1.22),(papatya('bp',*BEY),1.1),(karanfil('bk',*PEM),1.05)]; cp=cipso('cp'); ya=yaprak('by',.11,.040); eg=egrelti('be',.16); n=34; son=[]
    for i in range(n):
        q=.95*math.sqrt((i+.5)/n); a=i*GA; d=np.array([math.cos(a)*q,math.sin(a)*q,math.sqrt(max(0,1-q*q))*.85+.10]); p=np.array((X+d[0]*.150*s,Y+d[1]*.150*s,Z+d[2]*.115*s))
        yk=[jj for pp,jj in son if np.linalg.norm(pp-p)<.075*s]; W_=np.array([4,4,4,2,2],float); W_[[k for k in set(yk)]]*=.12; j=r.choice(5,p=W_/W_.sum()); son.append((p,j)); koy(L[j][0],tuple(p),d+r.normal(0,.08,3),L[j][1]*s,r=r)
    for i in range(16): a=i*GA+.7; q=r.uniform(.2,1.); d=np.array([math.cos(a)*q,math.sin(a)*q,math.sqrt(1-q*q)*.85+.12]); koy(cp,(X+d[0]*.162*s,Y+d[1]*.162*s,Z+d[2]*.128*s),d,.9*s,r=r)
    for i in range(20): a=i/20*6.2832+r.uniform(-.1,.1); d=(math.cos(a)*.75,math.sin(a)*.75,r.uniform(.45,1.0) if yan else r.uniform(-.1,.6)); koy_yap(eg if i%2==0 else ya,(X+d[0]*.15*s,Y+d[1]*.15*s,Z-.005*s),d,(-d[0],-d[1],.9),r.uniform(.8,1.05)*s)
def ag_yuzey(f,n,m_,mat,kal=.0015):
    v=[f(i/(n),j/(m_-1)) for j in range(m_) for i in range(n)]; F=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m_-1) for i in range(n)]; me=bpy.data.meshes.new('yz'); me.from_pydata(v,[],F); o=bpy.data.objects.new('yz',me); bpy.context.scene.collection.objects.link(o); ekle(o,mat,1); o.modifiers.new('k','SOLIDIFY').thickness=kal; return o
def buket(X=0,Y=0,Z=0,s=1.):
    """kâğıda sarılı el buketi"""
    demet(X,Y,Z+.435*s,s)
    for kat,(rk,ek) in enumerate((((240,232,220),0.),((206,128,146),1.9))):
        def f(u,t,kat=kat,ek=ek): a=u*6.2832; rr=(.026+(.158+.010*kat)*((t-.24)/.76)**.80 if t>.24 else .026+.034*(1-t/.24)**1.3)*s; rr+=.002*kat*s; rr*=1+(.05*t)*math.sin(a*9+ek*9)*max(0,t-.24); ust=.455+.030*math.sin(a*5+ek*3) if kat==0 else .30+.115*max(0,math.sin(a*.5+.35))**1.5+.02*math.sin(a*6); return (X+math.cos(a)*rr*(1 if t<1 else 1.03),Y+math.sin(a)*rr*(1 if t<1 else 1.03),Z+ust*t*s)
        def f2(u,t,f=f,kat=kat,ek=ek):
            # yarıçap yüksekliğe bağlı: iki kat birbirini kesmez
            a=u*6.2832; ust=(.445+.028*math.sin(a*5+1)) if kat==0 else (.345+.085*math.sin(a+4.1)+.016*math.sin(a*6)); z=ust*t; w=max(0,(z-.105)/.36); rr=(.027+.180*w**.82 if z>.105 else .027+.036*((.105-z)/.105)**1.3)+.010*kat*min(1,abs(z-.105)*12); rr*=1+.040*w*math.sin(a*9); return (X+math.cos(a)*rr*s,Y+math.sin(a)*rr*s,Z+z*s)
        ag_yuzey(f2,220,36,mal('kg%d'%kat,rk,.75))
    silindir(.0335*s,.024*s,(X,Y,Z+.105*s),saten('br',(176,14,32)),48,.004); fiyonk(X,Y-.032*s,Z+.105*s,.062*s,saten('br2',(176,14,32)),.10*s)
def vazobuket(X,Y,Z,s=.62):
    pr=[(.030,0),(.040,.004),(.058,.045),(.060,.085),(.046,.125),(.038,.145),(.046,.165),(.043,.165)]; n=72; v=[(X+r*s*1.15*math.cos(i/n*6.2832),Y+r*s*1.15*math.sin(i/n*6.2832),Z+z*s*1.15) for r,z in pr for i in range(n)]; f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(pr)-1) for i in range(n)]; me=bpy.data.meshes.new('vz'); me.from_pydata(v,[],f); o=bpy.data.objects.new('vz',me); bpy.context.scene.collection.objects.link(o); ekle(o,mal('por',(244,243,240),.14,0,.9),1,0,1); demet(X,Y,Z+.205*s,s,yan=0)
def tekgul(X,Y,Z,s=1.,vazo=True):
    g=gul('tg',*KIR,R_=.040,ac=.92); ys=yesil('gs'); boru([(X,Y,Z+.02*s),(X+.006*s,Y,Z+.16*s),(X-.004*s,Y-.004*s,Z+.33*s)],.0030*s,ys); koy(g,(X-.004*s,Y-.006*s,Z+.345*s),(-.10,-.42,1),1.12*s); ya=yaprak('gy',.085,.040,ys)
    for z,a in((.20,.4),(.225,2.9),(.27,-.9)): koy_yap(ya,(X,Y,Z+z*s),(math.cos(a),math.sin(a)*.6-.2,.55),(-math.cos(a)*.4,-.5,1),s)
    if vazo:
        cam=mal('cv',(236,244,246),.02); cam.node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value=.94; pr=[(.026,0),(.030,.004),(.032,.05),(.017,.105),(.015,.145),(.019,.158)]; n=64; v=[(X+r*s*math.cos(i/n*6.2832),Y+r*s*math.sin(i/n*6.2832),Z+z*s) for r,z in pr for i in range(n)]; f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(pr)-1) for i in range(n)]+[tuple(range(n))[::-1]]; me=bpy.data.meshes.new('vz'); me.from_pydata(v,[],f); o=bpy.data.objects.new('vz',me); bpy.context.scene.collection.objects.link(o); ekle(o,cam,1,0,1)
def orkide(): PARCA['ust_orkide'][0]()
# ---------------------------------------------------------------- koridor (dik kamera: her parça yan yana eklenebilir)
PX=440; HM=2.62   # piksel/metre, görünen yükseklik
def kor_kam(w,h=HM,x=0):
    s=bpy.context.scene; s.render.resolution_x=int(round(w*PX)); s.render.resolution_y=int(h*PX); c=bpy.data.cameras.new('k'); c.type='ORTHO'; c.ortho_scale=max(w,h); o=bpy.data.objects.new('k',c); s.collection.objects.link(o); eg=math.radians(9); d=6.; hz=h/2-.42; o.location=(x,-d*math.cos(eg),hz+d*math.sin(eg)); o.rotation_euler=(math.pi/2-eg,0,0); s.camera=o
def kor_isik():
    l=bpy.data.lights.new('g','SUN'); l.energy=2.5; l.angle=.35; l.color=(1,.95,.88); o=bpy.data.objects.new('g',l); bpy.context.scene.collection.objects.link(o); o.rotation_euler=(math.radians(48),0,math.radians(-28)); dunya((.62,.62,.66),.62)
def koridor(x0,x1):
    c1,c2=C1(),C2(); duzlem(60,12,(0,0,0),(0,0,0),mermer('zm',(222,214,200),(150,136,118),1.0)); duzlem(60,1.25,(0,-1.02,.004),(0,0,0),mal('hali',(104,8,20),1.))
    for y in(-.43,-1.61): duzlem(60,.030,(0,y,.006),(0,0,0),mal('hk',(206,170,100),.6))
    duzlem(60,5,(0,.62,2.5),(math.pi/2,0,0),mal('dvr',(214,206,190),.9)); kutu((60,.05,.16),(0,.585,.08),c2,.01); kutu((60,.07,.05),(0,.575,1.12),c2,.012); kutu((60,.02,.90),(0,.605,.62),c2,.004)
    for i in range(-30,31): kutu((.50,.03,.72),(i*.6,.585,.63),c1,.012)
def aplik(x):
    P=PR(); kutu((.09,.02,.26),(x,.60,1.86),P,.012); boru([(x,.59,1.80),(x,.50,1.78),(x,.47,1.86)],.008,P); bpy.ops.mesh.primitive_cone_add(radius1=.085,radius2=.055,depth=.15,location=(x,.47,1.95),vertices=64,end_fill_type='NOTHING'); ekle(bpy.context.object,isikli('ap',(255,214,150),2.4)); bpy.ops.object.light_add(type='POINT',location=(x,.44,2.02)); q=bpy.context.object.data; q.energy=7; q.color=(1,.80,.55); q.shadow_soft_size=.06
def kapi():
    c1,c2=ahsap('kp1',(66,36,20),(132,82,46)),ahsap('kp2',(38,20,12),(84,48,27)); P=PR(); kutu((1.86,.10,2.42),(0,.57,1.21),c2,.012); kutu((2.00,.13,.14),(0,.56,2.44),c2,.02)
    for q in(-1,1):
        kutu((.78,.05,2.20),(q*.40,.515,1.12),c1,.008)
        for z,h in((.52,.72),(1.52,.98)): kutu((.56,.02,h),(q*.40,.485,z),c2,.012); kutu((.48,.02,h-.08),(q*.40,.478,z),c1,.012)
        kutu((.035,.02,.24),(q*.055,.475,1.08),P,.006); boru([(q*.055,.47,1.10),(q*.055,.43,1.10),(q*.15,.42,1.10)],.010,P)
    kutu((.62,.016,.17),(0,.455,1.94),P,.006)
# ---------------------------------------------------------------- çizim işleri
URUN={'gul':(lambda:tekgul(0,0,0,1.),(0,0,.205),.50),'buket':(lambda:buket(0,0,0,1.),(0,0,.30),.74),'celenk':(lambda:celenk(),(0,0,.86),1.92),'celenk_pembe':(lambda:celenk(renk='pembe'),(0,0,.86),1.92),'celenk_sari':(lambda:celenk(renk='sari'),(0,0,.86),1.92),'dev':(lambda:dev(),(0,0,1.0),2.30),'siyah':(lambda:celenk(renk='siyah'),(0,0,.86),1.92)}
URUN['orkide']=(orkide,(-.52,-.63,T_+.235),.62)
def kova(X,Y,h,rk,cins,n,sd,s=1.,z0=0.):
    onc=set(bpy.context.scene.objects); r=R(sd); m=mal('cnk%d'%sd,rk,.32,.85 if sum(rk)>400 else 0,.2); pr=[(.085,0),(.115,h),(.120,h+.004),(.118,h+.008),(.110,h),(.082,.02)]; N=64; v=[(X+a*s*math.cos(i/N*6.2832),Y+a*s*math.sin(i/N*6.2832),z) for a,z in [(p[0],p[1]) for p in pr] for i in range(N)]; f=[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for j in range(len(pr)-1) for i in range(N)]; me=bpy.data.meshes.new('kv'); me.from_pydata(v,[],f); o=bpy.data.objects.new('kv',me); bpy.context.scene.collection.objects.link(o); ekle(o,m,1); ys=yesil('kvy%d'%sd); ya=yaprak('kvp%d'%sd,.12,.04,ys)
    for i in range(n):
        q=math.sqrt((i+.5)/n); a=i*GA+sd; d_=np.array([math.cos(a)*q,math.sin(a)*q]); z=h+.24-.10*q*q+r.uniform(-.02,.02); p=(X+d_[0]*.19*s,Y+d_[1]*.17*s,z); boru([(X+d_[0]*.05,Y+d_[1]*.05,h-.04),p],.003,ys,False,'POLY'); koy(cins[i%len(cins)],p,(d_[0]*.8,d_[1]*.8-.55,1),1.18,r=r)
        if i%2==0: koy_yap(ya,(X+d_[0]*.10,Y+d_[1]*.10,h+.05),(d_[0],d_[1]-.3,.6),(0,-.6,1),1.)
    bpy.context.view_layer.update()
    from mathutils import Matrix
    for o in set(bpy.context.scene.objects)-onc: o.matrix_world=Matrix.Translation((0,0,z0))@o.matrix_world
def dukkan():
    c1,c2=ahsap('dk1',(92,58,34),(156,108,68),yon='X'),ahsap('dk2',(44,26,16),(96,58,34),yon='X'); cy=mal('cin',(24,66,54),.18,0,.7); fg=mal('fug',(16,42,36),.8); duzlem(12,8,(0,0,0),(0,0,0),ahsap('dz',(70,46,30),(124,86,56),1.2,.35,'X')); duzlem(9,4,(0,1.30,2),(math.pi/2,0,0),fg)
    for j in range(16):
        for i in range(-9,10): kutu((.294,.02,.144),(i*.30+(j%2)*.15,1.29,.075+j*.15),cy,.006)
    for z,y in((.52,.62),(1.02,.92)): kutu((3.3,.34,.045),(0,y,z),c1,.008); [kutu((.05,.30,z),(x,y,z/2),c2,.006) for x in(-1.58,1.58)]
    kutu((2.1,.05,.36),(0,1.24,2.02),c2,.012); kutu((2.16,.03,.42),(0,1.26,2.02),PR(),.01)
    for x in(-.85,0,.85): boru([(x,1.22,2.36),(x,1.02,2.44),(x,.96,2.36)],.010,PR()); bpy.ops.mesh.primitive_cone_add(radius1=.085,radius2=.03,depth=.11,location=(x,.96,2.32),vertices=48,end_fill_type='NOTHING'); ekle(bpy.context.object,PR()); isik('sp%d'%x,(x,.92,2.28),(x,1.1,1.6),9,.12,(1,.84,.62))
    G=lambda n,c:gul(n,*c); K_=lambda n,c:karanfil(n,*c); E=lambda n,c:gerbera(n,*c); gk,gp,gb,kk,kb,es,ek,pb=G('dgk',KIR),G('dgp',PEM),G('dgb',KRE),K_('dkk',KIR),K_('dkb',BEY),E('des',SAR),E('dek',KIR),papatya('dpb',*BEY); cn=(178,184,186); by=(236,232,222)
    for x,c,sd,rk in((-1.25,[gk],1,cn),(-.75,[gb,gp],2,by),(-.25,[es],3,cn),(.25,[pb,kb],4,by),(.75,[gp],5,cn),(1.25,[ek,gk],6,by)): kova(x,.62,.19,rk,c,20,sd,.95,.545)
    for x,c,sd,rk in((-1.02,[kb,pb],7,by),(-.36,[gk,gp],8,cn),(.36,[gb],9,by),(1.02,[kk],10,cn)): kova(x,.94,.19,rk,c,20,sd,.95,1.045)
    for x,c,sd,rk in((-1.02,[es,pb],11,cn),(-.40,[gp,gb],12,by),(.45,[gk],13,cn)): kova(x,.12,.30,rk,c,24,sd,1.25)
    onc=set(bpy.context.scene.objects); buket(1.05,.02,0,1.45)
def dukkan_ciz():
    s=baslat(SP_,1200,1130); s.render.film_transparent=False; dukkan(); h=(0,.6,1.); isik('a',(-1.8,-3.2,3.0),h,190,1.6,(1,.94,.86)); isik('b',(2.6,-2.8,2.0),h,70,2.2,(.92,.95,1)); isik('c',(0,.2,3.4),(0,.8,.8),60,1.6,(1,.9,.76)); dunya((.6,.6,.62),.34); kamera((0,-6.4,1.75),(0,.5,1.14),82); ciz('/tmp/_ck').convert('RGB').save(CIK+'dukkan.png')
def kaydet(ad): 
    a=np.array(ciz('/tmp/_ck%d'%os.getpid()).convert('RGBA')); al=a[...,3].astype(np.float32); a[...,3]=np.where(al<5,0,al).astype(np.uint8); Image.fromarray(a).save(CIK+ad+'.png')
def urun(ad):
    f,h,boy=URUN[ad]; s=baslat(SP_,720,900); s.render.film_transparent=True; f(); bpy.ops.mesh.primitive_plane_add(size=20,location=(0,0,T_ if ad=='orkide' else 0)); bpy.context.object.is_shadow_catcher=True; b=boy; h=np.array(h); isik('a',h+np.array([-1.1,-1.3,1.5])*b,h,34*b*b,.9*b,(1,.96,.90)); isik('b',h+np.array([1.6,-1.1,.5])*b,h,13*b*b,1.2*b,(.92,.95,1)); isik('c',h+np.array([.5,1.5,1.2])*b,h,26*b*b,.8*b); dunya((.8,.82,.86),.45); d=np.array([.12,-1,.16]); d/=np.linalg.norm(d); kamera(tuple(h+d*b*3.3),tuple(h),108); kaydet('u_'+ad)
def oda(ad,f,ust):
    s=baslat(SP_); s.render.film_transparent=True; z=yeniler((lambda:masa('ceviz')) if ust else (lambda:kabuk('krem')))
    for o in z: o.is_shadow_catcher=True
    f(); isikla(); r=s.render; r.use_border=True; r.use_crop_to_border=False; B=(0,1,.05,.72) if ust else (0,.62,.0,.95); r.border_min_x,r.border_max_x,r.border_min_y,r.border_max_y=B; kaydet('o_'+ad)
def kor(ad):
    if ad in('duvar','kapi'):
        s=baslat(SP_); s.render.film_transparent=False; koridor(0,0); w=2.4 if ad=='kapi' else 3.6
        if ad=='kapi': kapi()
        else: aplik(-1.2),aplik(0),aplik(1.2)
        kor_isik(); kor_kam(w); ciz('/tmp/_ck').convert('RGB').save(CIK+'k_%s.png'%ad); return
    f,_,_=URUN[ad]; s=baslat(SP_); s.render.film_transparent=True; z=yeniler(lambda:koridor(0,0))
    for o in z: o.is_shadow_catcher=True
    f(); kor_isik(); kor_kam(2.2 if ad=='dev' else 1.6); kaydet('k_'+ad)
IS={'dukkan':dukkan_ciz,**{'u_'+k:(lambda k=k:urun(k)) for k in URUN},**{'k_'+k:(lambda k=k:kor(k)) for k in('duvar','kapi','celenk','celenk_pembe','celenk_sari','dev','siyah')},
 'o_celenk':lambda:oda('celenk',lambda:celenk(-.72,1.45),0),'o_celenk_pembe':lambda:oda('celenk_pembe',lambda:celenk(-.72,1.45,'pembe'),0),'o_celenk_sari':lambda:oda('celenk_sari',lambda:celenk(-.72,1.45,'sari'),0),'o_siyah':lambda:oda('siyah',lambda:celenk(-.72,1.45,'siyah'),0),
 'o_buket':lambda:oda('buket',lambda:vazobuket(-.50,-.62,T_,.80),1),'o_gul':lambda:oda('gul',lambda:tekgul(-.50,-.66,T_,.92),1)}
if __name__=='__main__':
    for ad in (sys.argv[1:] or IS):
        t0=time.time()
        try: IS[ad](); print('TAMAM',ad,round(time.time()-t0),flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc(); sys.stdout.flush()
