# Tek Mühür çizimleri (sahne.py ile aynı düzen, ek sahneler: muhur = salon kartı, masa = kâğıtlı masa, damga = saydam mühür).
# python3 muhur.py masa 1080 1080 40 · damga 1080 1080 40 (sonra kutusuna kırpılır) · muhur 936 1152 40. KOSE satırı kâğıdın köşeleridir (tek_muhur.js).
import bpy,sys,math,random
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
NE,W,H,SP=A[0],int(A[1]),int(A[2]),int(A[3])
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene;C=S.collection
def lin(h):
    h=h.lstrip('#');r=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    return tuple(((x/12.92) if x<=.04045 else ((x+.055)/1.055)**2.4) for x in r)+(1,)
_m={}
def mat(ad,renk='#888888',r=.5,m=0,coat=0,em=0,tex=None,spec=.5,sheen=0,trans=0):
    if ad in _m:return _m[ad]
    M=bpy.data.materials.new(ad);M.use_nodes=True;n=M.node_tree.nodes;l=M.node_tree.links;b=n['Principled BSDF'];I=b.inputs
    I['Base Color'].default_value=lin(renk);I['Roughness'].default_value=r;I['Metallic'].default_value=m;I['Coat Weight'].default_value=coat;I['Coat Roughness'].default_value=.06
    I['Transmission Weight'].default_value=trans;I['Sheen Weight'].default_value=sheen
    if em:I['Emission Color'].default_value=lin(renk);I['Emission Strength'].default_value=em
    if tex:t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(tex);l.new(t.outputs[0],I['Base Color'])
    _m[ad]=M;return M
def ahsap(ad,a,b,r=.32,coat=.7,olc=(1,9,1)):
    if ad in _m:return _m[ad]
    M=mat(ad,a,r,0,coat);n=M.node_tree.nodes;l=M.node_tree.links
    tc=n.new('ShaderNodeTexCoord');mp=n.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=olc;ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=3.2;ns.inputs['Detail'].default_value=9;ns.inputs['Distortion'].default_value=1.4
    cr=n.new('ShaderNodeValToRGB');cr.color_ramp.elements[0].position=.32;cr.color_ramp.elements[1].position=.68;cr.color_ramp.elements[0].color=lin(a);cr.color_ramp.elements[1].color=lin(b)
    l.new(tc.outputs['Object'],mp.inputs[0]);l.new(mp.outputs[0],ns.inputs['Vector']);l.new(ns.outputs[0],cr.inputs[0]);l.new(cr.outputs[0],n['Principled BSDF'].inputs['Base Color']);return M
def mermer(ad,a,b,r=.12):
    M=mat(ad,a,r,0,.4);n=M.node_tree.nodes;l=M.node_tree.links
    tc=n.new('ShaderNodeTexCoord');ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=1.1;ns.inputs['Detail'].default_value=12;ns.inputs['Distortion'].default_value=2.2
    cr=n.new('ShaderNodeValToRGB');e=cr.color_ramp.elements;e[0].position=.47;e[0].color=lin(a);e[1].position=.53;e[1].color=lin(a);x=cr.color_ramp.elements.new(.5);x.color=lin(b)
    l.new(tc.outputs['Object'],ns.inputs['Vector']);l.new(ns.outputs[0],cr.inputs[0]);l.new(cr.outputs[0],n['Principled BSDF'].inputs['Base Color']);return M
def bit(o,m,bev=0,seg=3,sm=True):
    o.data.materials.clear();o.data.materials.append(m)
    if bev:x=o.modifiers.new('b','BEVEL');x.width=bev;x.segments=seg;x.limit_method='ANGLE'
    if sm:
        for p in o.data.polygons:p.use_smooth=True
        if hasattr(o.data,'set_sharp_from_angle'):o.data.set_sharp_from_angle(angle=.6)
    return o
def kutu(p,s,m,bev=.01,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=rot);o=bpy.context.object;o.scale=s;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);return bit(o,m,bev)
def sil(p,r,h,m,bev=0,v=64,rot=(0,0,0),r2=None):
    bpy.ops.mesh.primitive_cone_add(radius1=r,radius2=r if r2 is None else r2,depth=h,vertices=v,location=p,rotation=rot);return bit(bpy.context.object,m,bev)
def kure(p,r,m):bpy.ops.mesh.primitive_uv_sphere_add(radius=r,location=p,segments=40,ring_count=20);return bit(bpy.context.object,m)
def halka(p,R,r,m,rot=(0,0,0)):bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=96,minor_segments=16,location=p,rotation=rot);return bit(bpy.context.object,m)
def boru(pts,r,m,kap=False):
    cu=bpy.data.curves.new('c','CURVE');cu.dimensions='3D';cu.bevel_depth=r;cu.bevel_resolution=5;cu.use_fill_caps=True;s=cu.splines.new('NURBS');s.points.add(len(pts)-1)
    for q,p in zip(s.points,pts):q.co=(*p,1)
    s.use_endpoint_u=True;s.order_u=4;s.resolution_u=16;o=bpy.data.objects.new('c',cu);C.objects.link(o);cu.materials.append(m);return o
def yazi(t,p,s,m,rot=(math.pi/2,0,0),ex=.03):
    cu=bpy.data.curves.new('t','FONT');cu.body=t;cu.font=bpy.data.fonts.load('/home/claude/lobi/tex/kurul700.otf');cu.size=s;cu.extrude=ex;cu.bevel_depth=0;cu.align_x='CENTER';cu.align_y='CENTER';o=bpy.data.objects.new('t',cu);C.objects.link(o);o.location=p;o.rotation_euler=rot;cu.materials.append(m);return o
def isik(p,hedef,g,renk,boy=1.0):
    l=bpy.data.lights.new('l','AREA');l.energy=g;l.size=boy;l.color=lin(renk)[:3];o=bpy.data.objects.new('l',l);C.objects.link(o);o.location=p;o.rotation_euler=(Vector(hedef)-Vector(p)).to_track_quat('-Z','Y').to_euler();return o
altin=mat('altin','#d9a94e',.2,1);ceviz=ahsap('ceviz','#2a130b','#6d3b1f');koyu=ahsap('koyu','#120a0a','#2c1a18')
RENK={'muhur':('#4fe0a8','#06301f'),'tavla':('#ffb35c','#3a1410'),'manset':('#6fd6ff','#0b2036'),'tercuman':('#ff5a78','#3b0a1c'),'duvar':('#9d86ff','#1a1240')}
def salon(vur,duvar):
    zem=mermer('zemin','#0b0d18','#4a4f6e',.09);bpy.ops.mesh.primitive_plane_add(size=1,location=(0,-1,0));o=bpy.context.object;o.scale=(14,10,1);bit(o,zem)
    lk=mat('lake',duvar,.34,0,.6)
    kutu((0,1.95,2.4),(12,.1,5),lk,0)
    for i in range(-40,41):sil((i*.1,1.9,2.4),.047,4.8,lk,v=20)
    kutu((0,1.86,.14),(12,.12,.28),koyu,.02);kutu((0,1.8,.29),(12,.03,.025),altin,.005)
    g=mat('serit',vur,.5,em=5.5);R=1.12;y=1.78;z0=1.95
    boru([(-R,y,.3),(-R,y,.9),(-R,y,1.5),(-R,y,z0-.01)],.022,g);boru([(R,y,.3),(R,y,.9),(R,y,1.5),(R,y,z0-.01)],.022,g)
    n=24;cu=[(R*math.cos(math.pi*i/n),y,z0+R*math.sin(math.pi*i/n)) for i in range(n+1)];boru(cu,.022,g)
    for dr,kr in((.085,.03),(-.085,.018)):
        q=R+dr;boru([(-q,y,.3),(-q,y,.9),(-q,y,1.5),(-q,y,z0-.01)],kr,altin);boru([(q,y,.3),(q,y,.9),(q,y,1.5),(q,y,z0-.01)],kr,altin);boru([(q*math.cos(math.pi*i/n),y,z0+q*math.sin(math.pi*i/n)) for i in range(n+1)],kr,altin)
    for s in(-1.62,1.62,-4.86,4.86):
        sil((s,1.2,2.4),.17,4.8,koyu,v=48)
        for k in range(16):
            a=k*math.pi/8;sil((s+.17*math.cos(a),1.2+.17*math.sin(a),2.4),.02,4.8,altin if k%4==0 else koyu,v=10)
        sil((s,1.2,.12),.27,.24,koyu,.02);sil((s,1.2,.27),.23,.06,altin,.015);sil((s,1.2,3.9),.23,.06,altin,.015)
        kure((s,.92,2.55),.085,mat('ampul','#ffe2b0',.4,em=9));halka((s,.92,2.55),.1,.009,altin);halka((s,.92,2.55),.1,.009,altin,(0,math.pi/2,0));kutu((s,1.02,2.4),(.03,.1,.05),altin,.004)
    sil((0,.35,.11),1.02,.22,mermer('kaide','#15131d','#8c7a62',.14),.02,128);halka((0,.35,.21),1.02,.014,altin);sil((0,.35,.26),.9,.1,koyu,.02,128);halka((0,.35,.305),.9,.01,altin)
    halka((0,.35,.03),1.035,.012,g)
    isik((0,-2.2,4.4),(0,.3,.8),190,'#fff1dd',1.6);isik((-2.6,-2.2,2.4),(0,.3,.9),70,vur,1.2);isik((2.6,-1.6,2.8),(0,.3,.9),60,'#cfd8ff',1.2);isik((0,1.4,3.5),(0,.35,.6),120,vur,.9)
def cam(ad,renk,tr=1):return mat(ad,renk,.02,0,0,trans=tr)
def tahta(k,ust=False):
    """k: parent empty; tek yarım tavla (yerel: x -.8.. .8, y 0..1 , z yukarı)"""
def tavla_yarim(yer,donus,taslar,ust):
    E=bpy.data.objects.new('e',None);C.objects.link(E);E.location=yer;E.rotation_euler=donus;ob=[]
    ic=ahsap('ic','#1a0f12','#33201f',.4,.4,(6,1,1));G,D=1.66,.82
    ob.append(kutu((0,D/2,.03),(G,D,.06),ceviz,.008));ob.append(kutu((0,D/2,.066),(G-.12,D-.12,.012),ic,0))
    for x in(-G/2+.03,G/2-.03):ob.append(kutu((x,D/2,.08),(.06,D,.09),ceviz,.012))
    for y in(.03,D-.03):ob.append(kutu((0,y,.08),(G,.06,.09),ceviz,.012))
    ob.append(kutu((0,D/2,.08),(.07,D-.1,.075),ceviz,.01))
    pw=(G-.12-.07)/12;m1=ahsap('akca','#b98a4e','#e2bd82',.35,.5,(8,1,1));m2=ahsap('gul','#5a1216','#8f2a2c',.35,.5,(8,1,1))
    X=lambda i:-G/2+.06+(i+.5)*pw+(.07 if i>5 else 0)
    for i in range(12):
        y0,y1=(.065,.065+.5) if not ust else (D-.065,D-.565)
        me=bpy.data.meshes.new('u');me.from_pydata([(X(i)-pw*.46,y0,.0735),(X(i)+pw*.46,y0,.0735),(X(i),y1,.0735)],[],[(0,1,2)] if not ust else [(1,0,2)]);o=bpy.data.objects.new('u',me);C.objects.link(o);me.materials.append(m1 if (i+ust)%2 else m2);ob.append(o)
    r=pw*.47;b=mat('tb','#f0e4cb',.18,0,.8);s=mat('ts','#7a101b',.18,0,.8)
    for i,(n,rk) in taslar.items():
        for q in range(n):
            y=.07+r+q*2*r*1.01;y=y if not ust else D-y
            ob.append(sil((X(i),y,.073+.02),r,.036,b if rk else s,.008,48));ob.append(halka((X(i),y,.112),r*.62,.004,altin if rk else mat('ts2','#c04a4f',.25,0,.6)))
    for o in ob:o.parent=E
    return E,X,r
def zar(p,s,rot,ust):
    m=mat('zar','#f6efe0',.16,0,.8);o=kutu((0,0,0),(s,s,s),m,s*.16,(0,0,0));N=mat('nokta','#1b1420',.3);E=bpy.data.objects.new('z',None);C.objects.link(E);o.parent=E
    P={1:[(0,0)],2:[(-1,-1),(1,1)],3:[(-1,-1),(0,0),(1,1)],4:[(-1,-1),(1,1),(-1,1),(1,-1)],5:[(-1,-1),(1,1),(-1,1),(1,-1),(0,0)],6:[(-1,-1),(-1,0),(-1,1),(1,-1),(1,0),(1,1)]}
    for ek,yon,n in((2,1,ust),(1,-1,(ust%6)+1 if (ust%6)+1!=7-ust else 2),(0,1,3 if ust not in(3,4) else 5),(0,-1,4),(1,1,1)):
        for a,b in P[n]:
            q=[0,0,0];q[ek]=yon*s*.5;w=[i for i in range(3) if i!=ek];q[w[0]]=a*s*.26;q[w[1]]=b*s*.26
            k=kure(q,s*.085,N);sc=[1,1,1];sc[ek]=.25;k.scale=sc;k.parent=E
    E.location=p;E.rotation_euler=rot
def cay(x,y,z,o=1):
    g=cam('cam','#ffffff');pr=[(.0,.0),(.052,.0),(.062,.012),(.06,.05),(.044,.1),(.052,.15),(.068,.19)]
    def don(pr,m,ad):
        me=bpy.data.meshes.new(ad);v=[];f=[];N=48
        for r,h in pr:
            for i in range(N):a=2*math.pi*i/N;v.append((r*math.cos(a),r*math.sin(a),h))
        for j in range(len(pr)-1):
            for i in range(N):f.append((j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i))
        me.from_pydata(v,[],f);ob=bpy.data.objects.new(ad,me);C.objects.link(ob);bit(ob,m);ob.modifiers.new('s','SUBSURF').render_levels=2;ob.location=(x,y,z);ob.scale=(o,o,o);return ob
    sil((x,y,z+.008*o),.12*o,.014*o,mat('tabak','#f4f1ea',.12,0,.8),.005);halka((x,y,z+.016*o),.118*o,.004*o,altin)
    c=don(pr,g,'bardak');c.location.z+=.016*o;sd=c.modifiers.new('k','SOLIDIFY');sd.thickness=.004
    t=don([(0,.01),(.048,.01),(.056,.018),(.054,.05),(.038,.1),(.046,.15),(.0,.15)],mat('cay','#8a1c04',.05,0,0,trans=.55,em=.12),'cay');t.location.z+=.016*o;halka((x,y,z+.206*o),.068*o,.003*o,altin)
def torna(pr,m,p,o=1,N=64,donus=0):
    """profil (yarıçap, yükseklik) döndürülür: piyon, şah, kupa"""
    me=bpy.data.meshes.new('t');v=[];f=[]
    for r,h in pr:
        for i in range(N):a=2*math.pi*i/N;v.append((r*math.cos(a),r*math.sin(a),h))
    for j in range(len(pr)-1):
        for i in range(N):f.append((j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i))
    me.from_pydata(v,[],f);ob=bpy.data.objects.new('t',me);C.objects.link(ob);bit(ob,m);ob.location=p;ob.scale=(o,o,o);return ob
def oyunkolu(p,o,rot):
    """markasız oyun kolu: parçalar tek gövdeye eritilir"""
    E=bpy.data.objects.new('k',None);C.objects.link(E);l=[];gm=mat('kol','#f3ecdf',.24,0,.8);kr=mat('kolk','#1a1626',.4,0,.4)
    pr=[];kutu((0,0,.03),(.62,.2,.3),gm,0);pr.append(bpy.context.object)
    for s_ in(-1,1):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.2,location=(s_*.3,0,.02),segments=32,ring_count=16);q=bpy.context.object;q.scale=(1,.62,.98);pr.append(q)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.13,location=(s_*.4,.0,-.2),rotation=(0,s_*-.42,0),segments=32,ring_count=16);q=bpy.context.object;q.scale=(.95,.72,1.75);pr.append(q)
    bpy.ops.object.select_all(action='DESELECT')
    for q in pr:q.select_set(True)
    bpy.context.view_layer.objects.active=pr[0];bpy.ops.object.join();g=bpy.context.object;bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    x=g.modifiers.new('r','REMESH');x.mode='VOXEL';x.voxel_size=.012;x.use_smooth_shade=True;y=g.modifiers.new('s','SMOOTH');y.factor=.6;y.iterations=22;bit(g,gm);l.append(g)
    dd=-.118
    for w_,h_ in((.15,.05),(.05,.15)):l.append(kutu((-.29,dd,.07),(w_,.05,h_),kr,.01))
    for a_,b_,c_ in((0,.062,'#ffc24a'),(.062,0,'#ff5a78'),(0,-.062,'#3ddc97'),(-.062,0,'#5cc8ff')):l.append(sil((.29+a_,dd-.004,.07+b_),.028,.05,mat('d'+c_,c_,.2,0,.8,em=.5),.008,32,(math.pi/2,0,0)))
    for s_ in(-1,1):l.append(sil((s_*.125,dd+.01,-.075),.075,.06,kr,.012,40,(math.pi/2,0,0)));l.append(sil((s_*.125,dd-.045,-.075),.05,.05,mat('cub','#2c2640',.5),.014,40,(math.pi/2,0,0)));l.append(halka((s_*.125,dd-.02,-.075),.076,.006,altin,(math.pi/2,0,0)))
    l.append(kutu((0,dd+.012,.09),(.13,.03,.07),kr,.012))
    for q in l:q.parent=E
    E.location=p;E.rotation_euler=rot;E.scale=(o,o,o)
def galeri():
    """genel oyun salonu: her oyunun kendi rengiyle parlayan kemerli nişler"""
    zem=mermer('zemin','#0a0c1a','#3d4470',.07);bpy.ops.mesh.primitive_plane_add(size=1,location=(0,-1,0));o=bpy.context.object;o.scale=(16,10,1);bit(o,zem)
    lk=mat('lake','#1d1838',.36,0,.6);kutu((0,1.98,2.4),(14,.1,5),lk,0)
    for i in range(-62,63):sil((i*.1,1.93,2.4),.047,4.8,lk,v=16)
    kutu((0,1.84,.1),(14,.14,.2),koyu,.02);kutu((0,1.77,.21),(14,.03,.025),altin,.005)
    R=.37;z0=1.66;n=24
    for k,(x,v,d) in enumerate(((-2.4,'#ff5a78','#3b0a1c'),(-1.45,'#6fd6ff','#0b2036'),(-.5,'#9d86ff','#1a1240'),(.45,'#6fd6ff','#0a3550'),(1.4,'#ffb35c','#5a2a10'),(2.35,'#ff5a78','#5a1028'))):
        g=mat('s'+v,v,.5,em=2.3);y=1.76
        # niş içi: ışıklı zemin levha
        me=bpy.data.meshes.new('n');vv=[(x-R,y+.06,.2),(x+R,y+.06,.2)]+[(x+R*math.cos(math.pi*i/n),y+.06,z0+R*math.sin(math.pi*i/n)) for i in range(n+1)];me.from_pydata(vv,[],[tuple(range(len(vv)))]);q=bpy.data.objects.new('n',me);C.objects.link(q);bit(q,mat('n'+v+str(k),d,.95,em=.5),sm=False)
        for rr,kl,m_ in((R,.017,g),(R+.055,.02,altin),(R-.045,.008,altin)):
            boru([(x-rr,y,.2),(x-rr,y,.7),(x-rr,y,1.2),(x-rr,y,z0-.01)],kl,m_);boru([(x+rr,y,.2),(x+rr,y,.7),(x+rr,y,1.2),(x+rr,y,z0-.01)],kl,m_);boru([(x+rr*math.cos(math.pi*i/n),y,z0+rr*math.sin(math.pi*i/n)) for i in range(n+1)],kl,m_)
        # sütun kaide
        sil((x,1.2,.46),.2,.92,koyu,.02,64);sil((x,1.2,.93),.27,.05,mermer('kaide','#15131d','#8c7a62',.14),.014,96);halka((x,1.2,.93),.272,.009,altin);halka((x,1.2,.89),.215,.01,g);sil((x,1.2,.03),.27,.06,altin,.015,64)
        isik((x,.7,2.6),(x,1.2,1.1),9,'#fff1dd',.4);isik((x,1.62,1.95),(x,1.15,1.1),9,v,.4);isik((x-.5,.2,1.5),(x,1.2,1.2),5,v,.5)
    for x in(-1.925,-.975,-.025,.925,1.875,2.825):
        sil((x,1.72,2.4),.05,4.8,altin,v=32);kure((x,1.6,1.98),.055,mat('ampul','#ffe2b0',.4,em=9));halka((x,1.6,1.98),.066,.006,altin)
    zar((.33,1.1,1.085),.25,(0,0,.5),6);zar((.6,1.16,1.07),.215,(0,0,-.35),3);zar((.44,1.14,1.31),.2,(0,0,.12),5)
    oyunkolu((1.4,1.08,1.36),.74,(math.radians(-14),math.radians(-9),math.radians(8)))
    boru([(1.4,1.2,.95),(1.4,1.2,1.05),(1.4,1.18,1.15),(1.4,1.16,1.24)],.02,altin);sil((1.4,1.2,.965),.1,.02,altin,.006)
    f=mat('fil','#f4ead6',.16,0,.9);b_=mat('bordo','#a3172f',.16,0,.9)
    piyon=[(0,0),(.115,0),(.12,.02),(.115,.05),(.09,.06),(.085,.085),(.055,.12),(.04,.2),(.038,.24),(.07,.255),(.07,.27),(.035,.285),(.055,.31),(.068,.345),(.062,.385),(.035,.415),(0,.425)]
    sah=[(0,0),(.125,0),(.13,.025),(.125,.06),(.095,.075),(.09,.1),(.06,.15),(.045,.28),(.043,.36),(.085,.38),(.085,.4),(.05,.415),(.06,.44),(.085,.53),(.08,.545),(.03,.57),(.02,.59),(0,.595)]
    torna(sah,f,(2.27,1.24,.955),1.05);kutu((2.27,1.24,1.625),(.022,.022,.12),altin,.004);kutu((2.27,1.24,1.635),(.08,.022,.022),altin,.004);halka((2.27,1.24,1.365),.088,.006,altin)
    torna(piyon,b_,(2.47,1.08,.955),.92)
    isik((0,-2.6,4.2),(1.2,1.2,1),60,'#dfe3ff',2.2)
if NE in('tahta','masa','damga'):
    pass
elif NE=='genel':
    galeri()
else:
    v,d=RENK[NE];salon(v,d)
if NE=='tavla':
    a={0:(4,1),4:(2,0),5:(4,0),7:(2,1),11:(3,0)};b={0:(4,0),4:(3,1),6:(3,1),9:(2,0),11:(2,1)}
    E1,X,r=tavla_yarim((0,-.52,.44),(math.radians(15),0,0),a,False);E2,_,_=tavla_yarim((0,.31,.7),(math.radians(68),0,0),b,True)
    for e in(E1,E2):e.scale=(1.06,1.2,1.1)
    kutu((0,.1,.4),(1.5,.7,.2),koyu,.03);kutu((0,-.25,.31),(1.62,.1,.04),altin,.01)
    zar((.3,-.28,.66),.15,(.2,0,.5),6);zar((.56,-.16,.69),.15,(.2,0,-.35),5)
    cay(-.56,-.66,.31,1.45);cay(.6,-.62,.31,1.45)
    # sarkit lamba
    sil((0,.1,3.6),.012,2.0,altin,v=16);sil((0,.1,2.52),.42,.3,mat('abaj','#1d5a48',.22,.1,.9),.01,96,r2=.12);sil((0,.1,2.69),.13,.07,altin,.02);halka((0,.1,2.37),.42,.014,altin);sil((0,.1,2.375),.4,.012,mat('abajic','#ffd9a0',.5,em=7),0,96)
    isik((0,.05,2.3),(0,0,.5),46,'#ffcf90',.5)
if NE=='manset':
    # kıvrımlı dik gazete
    me=bpy.data.meshes.new('g');N,Mh=40,50;gw,gh=1.2,1.6;v=[];f=[];
    for j in range(Mh+1):
        for i in range(N+1):
            u=i/N;w=j/Mh;x=(u-.5)*gw;v.append((x,.10*math.sin(u*math.pi*1.0)*-1+.05*math.sin(u*7+w*2)*(1-w)*.6+.12*w*w,w*gh))
    for j in range(Mh):
        for i in range(N):k=j*(N+1)+i;f.append((k,k+1,k+N+2,k+N+1))
    me.from_pydata(v,[],f);uv=me.uv_layers.new()
    for p in me.polygons:
        for li in p.loop_indices:q=me.loops[li].vertex_index;uv.data[li].uv=((q%(N+1))/N,(q//(N+1))/Mh)
    o=bpy.data.objects.new('g',me);C.objects.link(o);bit(o,mat('kagit',r=.75,tex='/home/claude/lobi/tex/gazete.png'));o.location=(-.06,.3,.33);o.rotation_euler=(math.radians(-8),0,math.radians(7));o.modifiers.new('k','SOLIDIFY').thickness=.006
    ky=mat('kagityan','#e9e2d2',.8)
    for i in range(9):kutu((.02+random.uniform(-.02,.02),-.12+random.uniform(-.015,.015),.325+i*.022),(1.36,.42,.019),ky,.006,(0,0,random.uniform(-.03,.03)))
    # dev kalem
    def kalem(p,rot,renk,L=1.25,r=.062):
        E=bpy.data.objects.new('k',None);C.objects.link(E);l=[sil((0,0,0),r,L,mat('kal'+renk,renk,.25,0,.7),.004,6),sil((0,0,L/2+.05),r*1.04,.1,altin,.004,32),sil((0,0,L/2+.14),r*.98,.09,mat('silgi','#ff8f9e',.7),.02,32),sil((0,0,-L/2-.09),r*.02,.18,ahsap('kalemuc','#d9ab73','#efcf9f',.6,0),0,6,r2=r),sil((0,0,-L/2-.158),.001,.05,mat('uc'+renk,renk if renk!='#f4b52c' else '#1d1d26',.4),0,16,r2=r*.3)]
        for q in l:q.parent=E
        E.location=p;E.rotation_euler=rot
    kalem((.63,-.16,.93),(math.radians(14),math.radians(20),.3),'#f4b52c');kalem((-.42,-.42,.56),(math.radians(90),math.radians(12),math.radians(68)),'#ef4349',.62,.04);kalem((.2,-.52,.36),(math.radians(90),0,math.radians(100)),'#6e56f8',.62,.04)
    for p,s in(((-.82,-.12,.42),.11),((.72,-.45,.39),.085),((-.68,-.5,.39),.08)):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4,radius=s,location=p);b=bpy.context.object;t=bpy.data.textures.new('n','VORONOI');t.noise_scale=.07;m=b.modifiers.new('d','DISPLACE');m.texture=t;m.strength=.06;bit(b,ky,sm=False)
if NE=='tercuman':
    kutu((0,.25,.74),(.92,.44,.86),ceviz,.02);kutu((0,.02,.74),(.66,.03,.62),koyu,.012);kutu((0,.21,1.2),(1.08,.6,.06),ceviz,.018,(math.radians(8),0,0));kutu((0,-.09,1.16),(1.09,.02,.02),altin,.004);kutu((0,.2,.36),(1.02,.54,.08),koyu,.012)
    bpy.ops.mesh.primitive_circle_add(vertices=10,radius=.17,fill_type='NGON',location=(0,-.01,.76),rotation=(math.pi/2,0,0));y=bpy.context.object
    for i,q in enumerate(y.data.vertices):
        if i%2:q.co*=.42
    y.modifiers.new('s','SOLIDIFY').thickness=.03;bit(y,altin,.004)
    mk=mat('mik','#23242e',.35,.7)
    for s in(-1,1):
        boru([(s*.16,.12,1.22),(s*.17,.1,1.4),(s*.2,0,1.52),(s*.13,-.16,1.55)],.012,mk);k=sil((s*.115,-.2,1.555),.045,.13,mat('sunger','#15151b',.95),.03,32,(math.radians(80),0,s*.3));halka((s*.14,-.14,1.553),.03,.006,altin,(math.radians(80),0,s*.3))
    for s in(-1,1):
        sil((s*.86,.72,1.3),.018,2.0,altin,v=24);kure((s*.86,.72,2.33),.045,altin);sil((s*.86,.72,.33),.15,.05,altin,.01)
        me=bpy.data.meshes.new('f');N=30;v=[];f=[]
        for j in range(N+1):
            for i in range(N+1):
                u,w=i/N,j/N;xx=u*.56;v.append((s*-xx*(1-.12*w),.05*math.sin(u*9+w*2.4)*u+(-.05*u),-w*.95-.30*u*(1-w*.2)))
        for j in range(N):
            for i in range(N):k=j*(N+1)+i;f.append((k,k+1,k+N+2,k+N+1))
        me.from_pydata(v,[],f);uv=me.uv_layers.new()
        for p in me.polygons:
            for li in p.loop_indices:
                q=me.loops[li].vertex_index;a,b=(q%(N+1))/N,1-(q//(N+1))/N;uv.data[li].uv=(b*1.0,a) 
        o=bpy.data.objects.new('f',me);C.objects.link(o);bit(o,mat('bayrak',r=.7,sheen=.4,tex='/home/claude/lobi/tex/bayrak.png'));o.location=(s*.86,.72,2.25);o.modifiers.new('k','SOLIDIFY').thickness=.008
    def balon(p,w,h,m,t,ts,rot,yon):
        E=bpy.data.objects.new('b',None);C.objects.link(E);l=[]
        l.append(kutu((0,0,0),(w,.12,h),m,.09));l[-1].modifiers['b'].segments=8
        me=bpy.data.meshes.new('u');me.from_pydata([(yon*.05,-.05,-h/2+.03),(yon*.22,-.05,-h/2+.03),(yon*.24,-.05,-h/2-.15),(yon*.05,.05,-h/2+.03),(yon*.22,.05,-h/2+.03),(yon*.24,.05,-h/2-.15)],[],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)]);u=bpy.data.objects.new('u',me);C.objects.link(u);bit(u,m,.01);l.append(u)
        l.append(yazi(t,(0,-.075,0),ts,mat('yz','#1b2140',.6),ex=.004))
        for q in l:q.parent=E
        E.location=p;E.rotation_euler=rot
    balon((-.36,.05,2.1),1.08,.44,mat('beyazb','#f7f4ff',.2,0,.8),'Brogna vuşti!',.2,(0,math.radians(5),.12),1);balon((.44,-.05,1.72),.8,.38,mat('sarib','#f6c945',.2,0,.8),'Ne dedi?',.215,(0,math.radians(-5),-.14),-1)
    halka((.47,-.02,1.33),.13,.016,mk,(math.radians(75),0,.2));
    for s in(-1,1):sil((.47+s*.13,-.03,1.27),.055,.05,mat('kulak','#ef4349',.3,0,.6),.015,32,(0,math.pi/2,.2))
if NE=='duvar':
    P=['................','....ss....ss....','....sss..sss....','....ssssssss....','...sswsssswss...','...sswksskwss...','...ssssssssss...','...ssspnnpsss..s','....ssssssss..ss','.....ssssss...ss','....ssssssss..ss','....sswwwwss.ss.','....sswwwwssss..','....ssssssss....','....ss....ss....','................']
    R={'s':'#ff8a3c','w':'#fff6e6','k':'#1a1420','p':'#ff7fb0','n':'#e2323a','.':None}
    zm=['#3d7bff','#2f62e0','#5b4aa3','#4a3b94'];s=.098
    for j,r in enumerate(P):
        for i,c in enumerate(r):
            x=(i-7.5)*s;z=.4+(15-j)*s
            if c=='.':
                h=(i*7+j*13)%17
                if (i>12 and j<5 and (i+j*3)%4) or h==3:continue
                ren=zm[(i*3+j*5)%4]
            else:ren=R[c]
            dy=random.uniform(0,.035)-(.05 if c!='.' else 0)
            kutu((x,.42+dy,z),(s*.94,s*1.7,s*.94),mat('k'+ren,ren,.22,0,.7),.012)
    for p,c,a in(((.52,-.1,2.05),'#ffd24a',.5),((.78,.05,1.78),'#2fc389',.9),((.86,-.2,2.24),'#ff7fb0',.2),((.62,.1,1.58),'#ef4349',1.2),((.4,-.05,2.28),'#4cc3ff',.7)):kutu(p,(s*1.05,)*3,mat('k'+c,c,.22,0,.7),.012,(a,a*.7,a*1.3))
    kova=mat('kova','#dfe3ee',.22,.9);sil((-.62,-.32,.44),.12,.27,kova,.006,48,r2=.155);sil((-.62,-.32,.565),.147,.02,mat('boya','#ef4349',.08,0,1),0,48);halka((-.62,-.32,.575),.155,.008,kova)
    sil((.62,-.38,.375),.05,.3,mat('rulo','#7c66fa',.85,sheen=.5),.012,40,(0,math.pi/2,.35));boru([(.78,-.33,.38),(.86,-.33,.4),(.84,-.5,.42),(.66,-.52,.4),(.6,-.6,.38)],.009,kova);sil((.56,-.66,.36),.022,.18,mat('sap','#ffd24a',.3,0,.6),.01,24,(math.pi/2,0,-.6))

def muhur_nesne(p,o=1,rot=(0,0,0)):
    """ahşap saplı pirinç mühür; taban altta z=0"""
    E=bpy.data.objects.new('mh',None);C.objects.link(E);l=[]
    mr=ahsap('maun','#3a0f0b','#8a3a1c',.2,1,(3,3,1.2))
    l.append(torna([(0,0),(.2,0),(.205,.01),(.205,.03),(.2,.035)],mat('lastik','#8f1420',.5),(0,0,0)))
    l.append(torna([(.195,.035),(.222,.04),(.226,.06),(.226,.1),(.218,.115),(.15,.13),(.1,.16),(.078,.2),(.08,.225),(.098,.235),(.098,.262),(.07,.275),(0,.275)],altin,(0,0,0)))
    l.append(torna([(.0,.27),(.068,.272),(.062,.31),(.058,.36),(.066,.43),(.09,.52),(.122,.61),(.14,.69),(.138,.77),(.112,.84),(.07,.885),(.03,.9),(0,.902)],mr,(0,0,0)))
    l.append(halka((0,0,.62),.1245,.008,altin))
    for q in l:q.parent=E
    E.location=p;E.scale=(o,o,o);E.rotation_euler=rot;return E
def yuvkutu(p,s,m,r,bev=.004,rot=(0,0,0)):
    """köşesi yuvarlak levha"""
    w,h,d=s;v=[];n=10
    for cx,cy,a0 in((w/2-r,h/2-r,0),(-w/2+r,h/2-r,1),(-w/2+r,-h/2+r,2),(w/2-r,-h/2+r,3)):
        for i in range(n+1):a=(a0+i/n)*math.pi/2;v.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    N=len(v);me=bpy.data.meshes.new('y');me.from_pydata([(x,y,-d/2) for x,y in v]+[(x,y,d/2) for x,y in v],[],[tuple(range(N-1,-1,-1)),tuple(range(N,2*N))]+[(i,(i+1)%N,N+(i+1)%N,N+i) for i in range(N)])
    o=bpy.data.objects.new('y',me);C.objects.link(o);bit(o,m,bev);o.location=p;o.rotation_euler=rot;return o
def cerceve(p,w,h,k,m,r,rot=(0,0,0)):
    q=[];n=8
    for cx,cy,a0 in((w/2-r,h/2-r,0),(-w/2+r,h/2-r,1),(-w/2+r,-h/2+r,2),(w/2-r,-h/2+r,3)):
        for i in range(n+1):a=(a0+i/n)*math.pi/2;q.append((cx+r*math.cos(a),cy+r*math.sin(a),0))
    cu=bpy.data.curves.new('c','CURVE');cu.dimensions='3D';cu.bevel_depth=k;s_=cu.splines.new('POLY');s_.points.add(len(q)-1)
    for a,b in zip(s_.points,q):a.co=(*b,1)
    s_.use_cyclic_u=True;o=bpy.data.objects.new('c',cu);C.objects.link(o);cu.materials.append(m);o.location=p;o.rotation_euler=rot;return o
kag=mat('kagitk','#f6ecd6',.7,0,0,sheen=.2);mur=mat('murekkep','#16203a',.5);kir=mat('kirmizi','#c81e2c',.35,0,.5)
def sayikart(t,p,rot,o=1,muh=False,ciz=False):
    E=bpy.data.objects.new('k',None);C.objects.link(E);l=[yuvkutu((0,0,0),(.62,.84,.03),kag,.06,.008,(math.pi/2,0,0)),cerceve((0,-.018,0),.54,.76,.0045,altin,.04,(math.pi/2,0,0)),yazi(t,(0,-.018,.03),.62,mat('soluk','#9a8f7c',.6) if ciz else mur,ex=.006)]
    if ciz:l.append(yuvkutu((0,-.03,.02),(.6,.035,.012),kir,.016,.003,(math.pi/2,math.radians(-32),0)))
    if muh:
        l.append(torna([(0,.03),(.1,.03),(.112,.022),(.12,.03),(.142,.028),(.152,.012),(.15,0)],mat('balmumu','#b3121f',.25,0,.9),(.2,-.012,-.3)));l[-1].rotation_euler=(math.pi/2,0,0)
        me=l[-1].data
        for i,v in enumerate(me.vertices):
            a=math.atan2(v.co.y,v.co.x);r=math.hypot(v.co.x,v.co.y)
            if r>.13:k=1+.07*math.sin(a*5+1)+.04*math.sin(a*9);v.co.x*=k;v.co.y*=k
    for q in l:q.parent=E
    E.location=p;E.rotation_euler=rot;E.scale=(o,o,o)
if NE=='muhur':
    sayikart('3',(-.63,.42,1.12),(math.radians(-9),math.radians(-13),math.radians(8)),1.12,ciz=True)
    sayikart('4',(.63,.42,1.12),(math.radians(-9),math.radians(13),math.radians(-8)),1.12,ciz=True)
    sayikart('7',(0,.3,1.2),(math.radians(-8),0,0),1.36,muh=True)
    muhur_nesne((-.5,-.42,.31),.86,(0,0,.4))
    sil((.42,-.42,.345),.25,.07,altin,.02,96);sil((.42,-.42,.375),.215,.03,mat('istampa','#9c1420',.75,sheen=.6),.01,96);halka((.42,-.42,.38),.235,.008,altin)
if NE in('masa','damga'):
    MW,MH=1.34,1.0
    if NE=='masa':
        kutu((0,0,-.12),(6,5,.1),ahsap('masa','#1c0c08','#4a2415',.25,.8,(1,6,1)),0)
        dr=mat('deri','#0b5239',.6,0,0);n=dr.node_tree.nodes;ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=95;ns.inputs['Detail'].default_value=4;bp=n.new('ShaderNodeBump');bp.inputs['Strength'].default_value=.22;bp.inputs['Distance'].default_value=.01;dr.node_tree.links.new(ns.outputs[0],bp.inputs['Height']);dr.node_tree.links.new(bp.outputs[0],n['Principled BSDF'].inputs['Normal'])
        yuvkutu((0,.05,-.045),(2.5,2.1,.05),dr,.09,.014);cerceve((0,.05,-.018),2.36,1.96,.006,altin,.06);cerceve((0,.05,-.018),2.3,1.9,.0028,altin,.05)
        yuvkutu((.02,-.015,-.012),(MW+.02,MH+.02,.01),mat('k2','#d9cba9',.8),.04,.003,(0,0,math.radians(-2.2)))
        yuvkutu((0,0,-.002),(MW,MH,.012),kag,.04,.003);cerceve((0,0,.004),MW-.09,MH-.09,.0036,altin,.03);cerceve((0,0,.004),MW-.125,MH-.125,.0016,altin,.022)
        sil((-.62,.8,.01),.23,.06,altin,.016,128);sil((-.62,.8,.035),.198,.03,mat('istampa','#a01522',.8,sheen=.6),.008,128);halka((-.62,.8,.04),.214,.007,altin);sil((-.98,.6,.0),.23,.03,altin,.012,128)
        # dolma kalem
        E=bpy.data.objects.new('kl',None);C.objects.link(E);kk=mat('kalemg','#0c1a16',.12,0,1)
        for q in(sil((0,0,0),.034,.62,kk,.01,48),sil((0,0,.12),.0365,.02,altin,.004,48),sil((0,0,.315),.03,.03,altin,.008,48),boru([(.036,0,.3),(.052,0,.28),(.05,0,.1),(.04,0,.06)],.006,altin),sil((0,0,-.35),.022,.09,kk,.004,48,r2=.03),sil((0,0,-.43),.002,.09,altin,0,32,r2=.018)):q.parent=E
        E.location=(.9,.2,.02);E.rotation_euler=(math.radians(90),0,math.radians(-14))
        cay(.62,.84,-.02,1.35)
    else:
        muhur_nesne((.4,-.2,.004),.92,(math.radians(0),0,0))
    ls=[isik((-1.9,.9,2.7),(0,0,0),118,'#ffe6c6',.8),isik((1.6,-1.8,2.6),(0,0,0),46,'#e6eeff',1.6),isik((0,2.8,1.5),(0,.2,0),20,'#4fe0a8',1.2)]
    if NE=='masa':
        dr.node_tree.nodes['Principled BSDF'].inputs['Specular IOR Level'].default_value=.06;isik((.2,3.4,2.6),(0,.4,0),30,'#ffe9c8',2.4)
cd=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cd);C.objects.link(co);S.camera=co
wo=bpy.data.worlds.new('w');S.world=wo;wo.use_nodes=True;wo.node_tree.nodes['Background'].inputs[0].default_value=(.02,.024,.05,1);wo.node_tree.nodes['Background'].inputs[1].default_value=.9
if NE=='tahta':
    a={0:(5,1),4:(3,0),5:(2,0),6:(4,0),7:(2,1),11:(2,1)};b={0:(4,0),2:(2,1),4:(2,1),6:(4,1),9:(1,0),11:(2,0)}
    tavla_yarim((0,-.82,0),(0,0,0),a,False);tavla_yarim((0,0,0),(0,0,0),b,True);zar((.36,.02,.17),.1,(0,0,.5),6);zar((.53,-.03,.17),.1,(0,0,-.3),5)
    isik((-1.6,1.4,2.6),(0,0,0),95,'#ffe6c4',1.1);isik((1.8,-1.6,2.8),(0,0,0),45,'#dfe5ff',1.6)
    cd.type='ORTHO';cd.ortho_scale=1.7;co.location=(0,0,4);wo.node_tree.nodes['Background'].inputs[1].default_value=2
else:
    co.location=(0,-6.4,2.35);co.rotation_euler=(Vector((0,.6,1.36))-co.location).to_track_quat('-Z','Y').to_euler();cd.sensor_fit='HORIZONTAL';cd.lens=36*7.55/3.24
if len(A)>4 and A[4]=='kart':
    co.location=(-.75,-5.2,1.75);co.rotation_euler=(Vector((-.75,.6,1.12))-co.location).to_track_quat('-Z','Y').to_euler();cd.lens=36*6.0/4.3;cd.shift_x=0
if NE=='genel':
    co.location=(.17,-5.6,1.5);co.rotation_euler=(Vector((.17,1.2,1.22))-co.location).to_track_quat('-Z','Y').to_euler();cd.lens=36*6.8/5.15
if NE in('masa','damga'):
    co.location=(0,-2.1,3.0);co.rotation_euler=(Vector((0,.12,0))-co.location).to_track_quat('-Z','Y').to_euler();cd.lens=36*3.75/2.02;wo.node_tree.nodes['Background'].inputs[1].default_value=.7
    S.render.resolution_x=W;S.render.resolution_y=H;bpy.context.view_layer.update()
    from bpy_extras.object_utils import world_to_camera_view as w2c
    print('KOSE',[[round(c,5) for c in(lambda q:(q.x,1-q.y))(w2c(S,co,Vector(p)))] for p in((-MW/2,MH/2,.005),(MW/2,MH/2,.005),(MW/2,-MH/2,.005),(-MW/2,-MH/2,.005),(0,0,.005))],flush=True)
    if NE=='damga':S.render.film_transparent=True
R=S.render;R.engine='CYCLES';R.resolution_x=W;R.resolution_y=H;S.cycles.samples=SP;S.cycles.use_denoising=True;S.cycles.denoiser='OPENIMAGEDENOISE';S.cycles.max_bounces=7;S.cycles.sample_clamp_indirect=6;S.cycles.caustics_reflective=False;S.cycles.caustics_refractive=False;S.cycles.use_adaptive_sampling=True;S.cycles.adaptive_threshold=.03
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=.35
R.image_settings.file_format='PNG';R.image_settings.color_mode='RGBA' if NE=='damga' else 'RGB';R.filepath=f'/home/claude/lobi/r/{A[4]+'-' if len(A)>4 else ''}{NE}.png';bpy.ops.render.render(write_still=True)
