"""Parti binası çizim takımı. Oda ön yüzü kameraya tam oturur; parti renginde olacak yüzeyler beyaz çizilir ve AOV maskesi çıkar (oyunda renk CSS ile verilir)."""
import bpy,math,os,random,time,numpy as np
from mathutils import Vector
from PIL import Image,ImageDraw,ImageFont,ImageFilter
pi=math.pi; HAM='/home/claude/bina/ham/'; SP=int(os.environ.get('SP','72')); OL=float(os.environ.get('OL','1'))
F='/usr/share/fonts/opentype/inter/Inter-'
R=random.Random(5)
def G(h):
    h=h.lstrip('#'); r=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    return tuple((x/12.92) if x<=.04045 else ((x+.055)/1.055)**2.4 for x in r)
_m={}; ISIK=[]; GLOW=[]
def bas():
    bpy.ops.wm.read_factory_settings(use_empty=True); _m.clear(); ISIK.clear(); GLOW.clear(); s=bpy.context.scene; s.render.engine='CYCLES'; c=s.cycles; c.samples=SP; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.max_bounces=8; c.diffuse_bounces=4; c.glossy_bounces=4; c.transmission_bounces=6; c.transparent_max_bounces=12; c.caustics_reflective=c.caustics_refractive=False; c.sample_clamp_indirect=6; c.use_light_tree=True
    s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'; s.view_settings.exposure=.95; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.25,.32,.5,1); w.node_tree.nodes['Background'].inputs[1].default_value=.12
    v=s.view_layers[0]; a=v.aovs.add(); a.name='parti'; a.type='VALUE'; return s
def M(ad,renk='#888',p=.5,metal=0,coat=0,tr=0,em=0,doku=None,parti=0,sheen=0,img=None,alfa=0):
    """doku=(ikinci renk, ölçek üçlüsü, kabartma, keskinlik)"""
    if ad in _m: return _m[ad]
    if len(renk)==4: renk='#'+''.join(q*2 for q in renk[1:])
    m=bpy.data.materials.new(ad); m.use_nodes=True; t=m.node_tree; N=t.nodes.new; L=t.links.new; b=t.nodes['Principled BSDF']; I=b.inputs
    I['Base Color'].default_value=(*G(renk),1); I['Roughness'].default_value=p; I['Metallic'].default_value=metal; I['Coat Weight'].default_value=coat; I['Coat Roughness'].default_value=.08; I['Transmission Weight'].default_value=tr; I['Sheen Weight'].default_value=sheen
    if em: I['Emission Color'].default_value=(*G(renk),1); I['Emission Strength'].default_value=em
    if doku:
        r2,o,kb,kes=doku; tc=N('ShaderNodeTexCoord'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=o; ns=N('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=1; ns.inputs['Detail'].default_value=8; ns.inputs['Distortion'].default_value=1.2; L(tc.outputs['Object'],mp.inputs[0]); L(mp.outputs[0],ns.inputs['Vector']); cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.5-kes; e[1].position=.5+kes; e[0].color=(*G(renk),1); e[1].color=(*G(r2),1); L(ns.outputs[0],cr.inputs[0]); L(cr.outputs[0],I['Base Color'])
        if kb: bu=N('ShaderNodeBump'); bu.inputs['Strength'].default_value=kb; bu.inputs['Distance'].default_value=.01; L(ns.outputs[0],bu.inputs['Height']); L(bu.outputs[0],I['Normal'])
    if img is not None:
        a=np.asarray(img.convert('RGBA'),np.float32)/255; h,w=a.shape[:2]; i=bpy.data.images.new(ad,w,h,alpha=True); i.colorspace_settings.name='sRGB'; i.pixels.foreach_set(a[::-1].ravel()); i.pack(); ti=N('ShaderNodeTexImage'); ti.image=i; ti.extension='EXTEND'
        if em: L(ti.outputs[0],I['Emission Color']); I['Base Color'].default_value=(.01,.01,.01,1)
        else: L(ti.outputs[0],I['Base Color'])
    if parti: ao=N('ShaderNodeOutputAOV'); ao.aov_name='parti'; ao.inputs['Value'].default_value=parti
    if tr>.5:
        lp=N('ShaderNodeLightPath'); mx=N('ShaderNodeMath'); mx.operation='MAXIMUM'; L(lp.outputs['Is Shadow Ray'],mx.inputs[0]); L(lp.outputs['Is Diffuse Ray'],mx.inputs[1]); tb=N('ShaderNodeBsdfTransparent'); mi=N('ShaderNodeMixShader'); o=[q for q in t.nodes if q.type=='OUTPUT_MATERIAL'][0]; L(mx.outputs[0],mi.inputs[0]); L(b.outputs[0],mi.inputs[1]); L(tb.outputs[0],mi.inputs[2]); L(mi.outputs[0],o.inputs[0])
    if em: (GLOW if parti==1 and ad.startswith('led') else ISIK).append((b,em))
    _m[ad]=m; return m
# hazır malzemeler
def ceviz(): return M('ceviz','#3a1f12',.38,0,.35,doku=('#6b4026',(1.2,1.2,14),.05,.22))
def cevizY(): return M('cevizY','#3a1f12',.32,0,.5,doku=('#6b4026',(14,1.2,1.2),.05,.22))
def mese(): return M('mese','#b98a57',.45,0,.2,doku=('#d7ac78',(1.4,1.4,16),.05,.25))
def meseY(): return M('meseY','#ad7f4e',.38,0,.35,doku=('#cfa06a',(1.2,12,1.2),.05,.25))
def parke(): return M('parke','#7a5232',.3,0,.45,doku=('#a5764a',(1.1,9,1),.05,.25))
def siyah(p=.4): return M('siyah%s'%p,'#14161b',p)
def beyaz(p=.55): return M('beyaz%s'%p,'#e9e6df',p)
def gri(): return M('gri','#5b6069',.6)
def krom(): return M('krom','#c9ccd2',.22,1)
def pirinc(): return M('pirinc','#c89a4a',.25,1)
def mermer(): return M('mermer','#e8e4dc',.14,0,.4,doku=('#c9c2b6',(.9,.9,.9),0,.12))
def mermerK(): return M('mermerK','#14171f',.1,0,.5,doku=('#3b4152',(1.1,1.1,1.1),0,.1))
def beton(): return M('beton','#7d8086',.8,doku=('#989a9e',(2.2,2.2,2.2),.25,.3))
def cam(): return M('cam','#eef6f8',.02,tr=1)
def deri(c='#5b3320'): return M('deri'+c,c,.42,0,.15,doku=(c,(30,30,30),.12,.2))
def kumas(c): return M('kumas'+c,c,.9,sheen=.3,doku=(c,(70,70,70),.2,.2))
def P(p=.85): return M('parti%s'%p,'#f4f2ee',p,parti=1,sheen=.2 if p>.6 else 0)
def halP(): return M('partihali','#e6e3dc',.95,parti=1,doku=('#f6f4ef',(60,60,60),.5,.3))
def led(g=9): return M('led%s'%g,'#ffffff',.5,em=g,parti=1)
def sicak(g=6,c='#ffd6a0'): return M('sicak%s%s'%(g,c),c,.5,em=g)
def yesil(): return M('yesil','#1f5a2b',.55,doku=('#4b8a3c',(6,6,6),0,.3))
# geometri
def ag(v,f,m,yer=(0,0,0),rot=(0,0,0),bev=0,aci=40,uv=None):
    me=bpy.data.meshes.new('a'); me.from_pydata([tuple(map(float,q)) for q in v],[],f)
    if uv: u=me.uv_layers.new(name='u'); u.data.foreach_set('uv',np.asarray(uv,np.float32).ravel())
    me.update(); me.materials.append(m); o=bpy.data.objects.new('a',me); bpy.context.scene.collection.objects.link(o); o.location=yer; o.rotation_euler=rot; me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(aci))
    if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=3; q.limit_method='ANGLE'
    return o
def K(x,y,z,w,d,h,m,bev=.008,rot=0,rx=0,ry=0):
    """kutu: x,y taban ortası, z alt"""
    a,b,c=w/2,d/2,h/2; v=[(i*a,j*b,k*c) for i in(-1,1) for j in(-1,1) for k in(-1,1)]; return ag(v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],m,(x,y,z+c),(rx,ry,rot),min(bev,min(w,d,h)*.45))
def T(x,y,z,pr,m,n=40,rot=(0,0,0),aci=40):
    v=[(r*math.cos(i/n*2*pi),r*math.sin(i/n*2*pi),q) for r,q in pr for i in range(n)]; f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(pr)-1) for i in range(n)]; f+=[tuple(range(n-1,-1,-1)),tuple(range((len(pr)-1)*n,len(pr)*n))]; return ag(v,f,m,(x,y,z),rot,0,aci)
def C(x,y,z,r,h,m,r2=None,rot=(0,0,0),n=36): return T(x,y,z,[(r,0),(r if r2 is None else r2,h)],m,n,rot)
def S(x,y,z,r,m,o=(1,1,1),n=24):
    v=[];
    for j in range(n//2+1):
        for i in range(n): a=i/n*2*pi;b=j/(n//2)*pi; v.append((r*o[0]*math.sin(b)*math.cos(a),r*o[1]*math.sin(b)*math.sin(a),-r*o[2]*math.cos(b)))
    return ag(v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(n//2) for i in range(n)],m,(x,y,z),aci=80)
def boru(p,r,m):
    cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=4; s=cu.splines.new('POLY' if len(p)<3 else 'NURBS'); s.points.add(len(p)-1)
    for q,a in zip(s.points,p): q.co=(*a,1)
    if len(p)>2: s.use_endpoint_u=True; s.order_u=min(4,len(p)); s.resolution_u=10
    cu.materials.append(m); o=bpy.data.objects.new('c',cu); bpy.context.scene.collection.objects.link(o); return o
def res(x,y,z,w,h,m,rot=0,rx=0):
    """öne bakan resim (z alt kenar)"""
    return ag([(-w/2,0,-h/2),(w/2,0,-h/2),(w/2,0,h/2),(-w/2,0,h/2)],[(0,1,2,3)],m,(x,y,z+h/2),(rx,0,rot),uv=[(0,0),(1,0),(1,1),(0,1)])
def isik(p,hedef,g,renk='#ffe2bd',boy=1.,boy2=None):
    l=bpy.data.lights.new('l','AREA'); l.energy=g; l.color=G(renk); l.size=boy
    if boy2: l.shape='RECTANGLE'; l.size_y=boy2
    o=bpy.data.objects.new('l',l); bpy.context.scene.collection.objects.link(o); o.location=p; o.rotation_euler=(Vector(hedef)-Vector(p)).to_track_quat('-Z','Y').to_euler(); o.visible_camera=False; o.visible_glossy=boy<.6; return o
def spot(p,hedef,g,renk='#ffdcae',ac=50):
    l=bpy.data.lights.new('s','SPOT'); l.energy=g; l.color=G(renk); l.spot_size=math.radians(ac); l.spot_blend=.7; l.shadow_soft_size=.05; o=bpy.data.objects.new('s',l); bpy.context.scene.collection.objects.link(o); o.location=p; o.rotation_euler=(Vector(hedef)-Vector(p)).to_track_quat('-Z','Y').to_euler(); return o
# ---- görseller
def fnt(b,k='Bold'): return ImageFont.truetype(F+k+'.otf',b)
def sehir(w=900,h=420,seed=1):
    r=random.Random(seed); i=Image.new('RGB',(w,h)); d=ImageDraw.Draw(i)
    for y in range(h): q=y/h; d.line((0,y,w,y),fill=(int(26+150*q**2),int(36+92*q**2),int(78+44*q)))
    for kat in range(3):
        x=0
        while x<w:
            b=r.randint(30,80); t=int(h*(.42+.16*kat)-r.randint(0,int(h*.2))); c=(14+kat*4,18+kat*4,38+kat*3); d.rectangle((x,t,x+b,h),fill=c)
            for yy in range(t+7,h,13):
                for xx in range(x+5,x+b-6,11):
                    if r.random()<.42: d.rectangle((xx,yy,xx+5,yy+6),fill=r.choice([(255,206,130),(255,226,170),(200,215,255),(255,180,96)]))
            x+=b+r.randint(-4,14)
    return i.filter(ImageFilter.GaussianBlur(2.2))
def ekran(tip,w=640,h=360):
    i=Image.new('RGB',(w,h),'#0c1530'); d=ImageDraw.Draw(i); r=random.Random(tip); A='#ffb547'; Bz='#e9eefc'; M_='#5aa2ff'; Y='#46d39a'
    if tip in('grafik','para'):
        d.rounded_rectangle((20,20,w-20,64),8,fill='#16224a'); d.rectangle((36,36,220,48),fill=Bz); p=[(30+k*(w-60)/11,h-60-(60+k*13+r.randint(-26,26))) for k in range(12)]
        for k,(x,y) in enumerate(p): d.rectangle((x-12,y+30,x+12,h-30),fill='#23417e' if k%2 else M_)
        d.line(p,fill=A,width=7)
    elif tip=='liste':
        for k in range(8): y=24+k*41; d.rounded_rectangle((20,y,w-20,y+32),6,fill='#16224a'); d.ellipse((30,y+6,50,y+26),fill=r.choice([A,M_,Y])); d.rectangle((64,y+11,64+r.randint(120,300),y+20),fill='#aab7dd'); d.rectangle((w-120,y+11,w-40,y+20),fill=Y if k%3 else '#ff7a6a')
    elif tip=='pasta':
        t=0
        for c,a in((A,130),(M_,95),(Y,70),('#ff7a6a',40),('#8a93b5',25)): d.pieslice((50,50,310,310),t,t+a,fill=c); t+=a
        d.ellipse((115,115,245,245),fill='#0c1530'); [d.rectangle((370,70+k*44,370+r.randint(120,230),90+k*44),fill=c) for k,c in enumerate((A,M_,Y,'#ff7a6a','#8a93b5'))]
    elif tip=='tasarim':
        i.paste('#20242f',(0,0,w,h)); d.rectangle((0,0,56,h),fill='#14161d'); d.rounded_rectangle((180,24,470,h-24),6,fill='#f5f1e8'); d.rectangle((180,220,470,h-24),fill='#e8743b'); d.ellipse((255,70,395,210),fill='#2b3a67'); d.rectangle((210,245,440,262),fill='#fff'); d.rectangle((210,276,380,288),fill='#fff'); [d.rounded_rectangle((500,30+k*62,w-20,80+k*62),6,fill='#343a4a') for k in range(5)]
    elif tip=='harita': i=harita(w,h)
    return i
def harita(w=1600,h=760,pt=None):
    import pickle
    V=pickle.load(open('/home/claude/bina/iller.pkl','rb')); i=Image.new('RGB',(w,h),'#0a1330'); d=ImageDraw.Draw(i); r=random.Random(8); P_=['#ffb547','#5aa2ff','#46d39a','#c77dff','#ff7a6a','#3b4a78']
    X=[a for q in V for a in q]; x0,x1,y0,y1=min(a[0] for a in X),max(a[0] for a in X),min(a[1] for a in X),max(a[1] for a in X); o=min(w*.93/(x1-x0),h*.86/(y1-y0)); dx=(w-(x1-x0)*o)/2; dy=(h-(y1-y0)*o)/2
    for q in V: d.polygon([(dx+(a-x0)*o,dy+(b-y0)*o) for a,b in q],fill=r.choice(P_),outline='#0a1330',width=max(1,w//500))
    return i
def bayrakR():
    w,h=900,600; i=Image.new('RGB',(w*2,h*2),'#e30a17'); d=ImageDraw.Draw(i); g=h*2; cx=g*.5; d.ellipse((cx-g*.25,g*.25,cx+g*.25,g*.75),fill='#fff'); cx+=g*.0625; d.ellipse((cx-g*.2,g*.3,cx+g*.2,g*.7),fill='#e30a17'); c=g*.5-g*.25+g*.0+g*(.25+.0625-.2+1/3+.125); c=cx-g*.2+g/3+g*.125*0+g*.125
    d.polygon([(c+g*.125*(1 if k%2==0 else .382)*math.cos(pi+k*pi/5),g/2+g*.125*(1 if k%2==0 else .382)*math.sin(pi+k*pi/5)) for k in range(10)],fill='#fff'); return i.resize((w,h),Image.LANCZOS)
# ---- eşya
def masa(x,y,w,d,m,h=.74,ayak=None,rot=0):
    c,s=math.cos(rot),math.sin(rot); f=lambda a,b:(x+a*c-b*s,y+a*s+b*c); K(x,y,h-.04,w,d,.04,m,.01,rot); ayak=ayak or siyah()
    for a in(-1,1): p=f(a*(w/2-.08),0); K(p[0],p[1],0,.05,d*.86,h-.04,ayak,.006,rot)
def koltukO(x,y,rot=0,m=None,yuk=.55):
    """ofis koltuğu; rot=0 öne (kameraya) bakar"""
    m=m or siyah(.6); c,s=math.cos(rot),math.sin(rot); f=lambda a,b:(x+a*c-b*s,y+a*s+b*c); C(x,y,.08,.03,.36,krom())
    for k in range(5): a=k*2*pi/5; boru([(x,y,.09),(x+.27*math.cos(a),y+.27*math.sin(a),.06)],.018,siyah()); S(x+.27*math.cos(a),y+.27*math.sin(a),.035,.03,siyah())
    K(x,y,.44,.5,.5,.09,m,.035,rot); p=f(0,.24); K(p[0],p[1],.56,.46,.07,yuk,m,.03,rot,-.12*0)
    for a in(-1,1): p=f(a*.27,.02); K(p[0],p[1],.66,.05,.3,.03,siyah(),.012,rot); K(p[0],p[1],.5,.03,.03,.17,siyah(),.004,rot)
def makamK(x,y,m,rot=0):
    koltukO(x,y,rot,m,.8); c,s=math.cos(rot),math.sin(rot)
    for a in(-1,1): K(x+a*.2*c-.2*s,y+a*.2*s+.2*c,.62,.07,.1,.66,m,.03,rot)
def tekli(x,y,m,rot=0,w=.8):
    c,s=math.cos(rot),math.sin(rot); f=lambda a,b:(x+a*c-b*s,y+a*s+b*c); K(x,y,.12,w,.76,.2,m,.03,rot); n=max(1,round(w/.75))
    for i in range(n): q=(w-.28)/n; p=f(-(w-.28)/2+q*(i+.5),-.04); K(p[0],p[1],.31,q-.01,.62,.15,m,.05,rot); p=f(-(w-.28)/2+q*(i+.5),.24); K(p[0],p[1],.42,q-.01,.2,.42,m,.06,rot)
    p=f(0,.32); K(p[0],p[1],.12,w,.14,.68,m,.04,rot)
    for a in(-1,1): p=f(a*(w/2-.07),0); K(p[0],p[1],.12,.14,.76,.46,m,.04,rot); [K(*f(a*(w/2-.08),b),0,.04,.04,.12,pirinc(),.003,rot) for b in(-.3,.3)]
def sandalye(x,y,m,rot=0):
    c,s=math.cos(rot),math.sin(rot); f=lambda a,b:(x+a*c-b*s,y+a*s+b*c); K(x,y,.43,.46,.46,.06,m,.025,rot); p=f(0,.21); K(p[0],p[1],.5,.44,.05,.4,m,.022,rot)
    for a in(-1,1):
        for b in(-1,1): p=f(a*.19,b*.19); C(p[0],p[1],0,.014,.44,siyah())
def sehpa(x,y,r,m=None,h=.4): C(x,y,h-.03,r,.03,m or mermer(),n=60); C(x,y,.02,.03,h-.04,pirinc()); C(x,y,0,r*.55,.02,pirinc(),n=48)
def bitki(x,y,h=1.4,sak=None,n=46):
    T(x,y,0,[(.14,0),(.2,.38),(.18,.38),(.17,.34)],sak or beyaz()); r=random.Random(int(x*77+y*31)); v=[];f=[]
    for k in range(n):
        a=r.random()*2*pi; u=r.uniform(.35,1)*h*.62; eg=r.uniform(.15,.95); gen=r.uniform(.035,.07); pr=None; t0=len(v)
        for j in range(8):
            q=j/7; R_=u*q*math.sin(eg*(.4+q)); Z=.36+u*q*math.cos(eg*(.25+q*.95))*1.25; g=gen*math.sin(pi*min(1,q*.92+.08))
            for si in(-1,1): v.append((R_*math.cos(a)-si*g*math.sin(a),R_*math.sin(a)+si*g*math.cos(a),Z))
        f+=[(t0+2*j,t0+2*j+1,t0+2*j+3,t0+2*j+2) for j in range(7)]
    ag(v,f,yesil(),(x,y,0),aci=80)
def ekranK(x,y,z,w,tip,rot=0,ayak=True,g=1.5):
    h=w*.58; c,s=math.cos(rot),math.sin(rot); K(x,y,z,w,.03,h,siyah(.3),.006,rot); i=ekran(tip) if isinstance(tip,str) else tip; res(x+.018*s,y-.018*c,z+.012,w-.024,h-.024,M('ek'+(tip if isinstance(tip,str) else str(id(tip))),p=.2,em=g,img=i),rot)
    if ayak: C(x-.03*s,y+.03*c,z-.14,.018,.16,krom()); C(x-.03*s,y+.03*c,z-.15,.11,.012,krom())
def dizust(x,y,z,rot=0,tip='liste'): c,s=math.cos(rot),math.sin(rot); K(x,y,z,.34,.24,.015,krom(),.004,rot); ekranK(x-.0*c,y+.0,z+.02,.34,tip,rot,False,1.2)
def raf(x,y,z,w,h,n,m,d=.3,dolu=.85,seed=1):
    r=random.Random(seed); K(x,y+d/2-.01,z,w,.02,h,m,.002); [K(x+a*(w/2),y,z,.03,d,h,m,.003) for a in(-1,1)]
    RN=['#7b2f2a','#284a6e','#c9b48a','#33513f','#6b5a49','#d9d3c5','#3a3f4c','#93663a']
    for k in range(n+1): K(x,y,z+k*(h-.03)/n,w,d,.03,m,.003)
    for k in range(n):
        q=-w/2+.05; zz=z+k*(h-.03)/n+.03; H=(h-.03)/n-.05
        while q<w/2-.08:
            if r.random()>dolu:
                if r.random()<.5 and q+.3<w/2: (S(x+q+.13,y,zz+.09,.09,pirinc()) if r.random()<.5 else K(x+q+.13,y,zz,.18,.06,min(H,.2),beyaz(),.01)); q+=.32
                else: q+=.15
                continue
            t=r.uniform(.022,.05); b=min(H,r.uniform(.2,.29)); K(x+q+t/2,y-.03,zz,t,.2,b,M('kt'+str(r.randint(0,7)),RN[r.randint(0,7)],.7) if 1 else 0,.002); q+=t+.002
def lamba(x,y,z,h=.6,r=.16): boru([(x,y,z+.1),(x,y,3.4)],.006,siyah()); T(x,y,z,[(r,0),(r*.55,.12),(.02,.16)],siyah(.35)); S(x,y,z+.02,.05,sicak(24))
def serit(x,y,z,w,d,g=5,m=None): K(x,y,z,w,d,.02,m or sicak(g,'#ffe9cf'),.002)
def bayrak(x,y,tur='tr',h=2.2,ez=.25):
    """salon bayrağı: direkten sarkan kumaş"""
    C(x,y,0,.14,.03,pirinc()); C(x,y,.03,.016,h,pirinc()); S(x,y,h+.05,.035,pirinc()); m=M('trbay',p=.75,img=bayrakR()) if tur=='tr' else P(.75); v=[];f=[];uv=[]; n,k=60,16; W=.98;H=.8
    for j in range(k+1):
        for i in range(n+1): a=i/n;b=j/k; X=.02+a*W*(.62+.1*b); Y=-.055*math.sin(a*15+b*1.6)*min(1,a*4)-.02; Z=h-.03-b*H-.62*a**1.25*(1-.12*b); v.append((X,Y,Z)); 
    for j in range(k):
        for i in range(n): q=[(j,i),(j+1,i),(j+1,i+1),(j,i+1)]; f.append([A*(n+1)+B for A,B in q]); uv+=[(B/n,1-A/k) for A,B in q]
    ag(v,f,m,(x,y,0),aci=80,uv=uv)
def cerceve(x,y,z,w,h,img,ad,ce=None,rot=0): c,s=math.cos(rot),math.sin(rot); K(x,y,z,w+.08,.03,h+.08,ce or pirinc(),.008,rot); res(x+.018*s,y-.018*c,z+.04,w,h,M('cr'+ad,p=.35,img=img),rot)
def kursu(x,y,m=None):
    m=m or ceviz(); K(x,y,0,.7,.5,.05,siyah(),.01); T(x,y,.05,[(.27,0),(.24,.5),(.3,.98)],m,4,(0,0,pi/4)); K(x,y,1.02,.74,.52,.05,m,.012); K(x,y-.262,.35,.36,.012,.36,P(.5),.004); [boru([(x+a*.12,y+.05,1.07),(x+a*.12,y+.05,1.25),(x+a*.05,y+.12,1.36)],.007,siyah()) for a in(-1,1)]; [S(x+a*.05,y+.12,1.37,.022,siyah()) for a in(-1,1)]
def fincan(x,y,z): T(x,y,z,[(.05,0),(.05,.006)],beyaz(.3)); T(x,y,z+.006,[(.018,0),(.026,.05),(.024,.05)],M('cay','#7a1f0c',.1,0,.5))
# ---- oda kabuğu ve çekim
W,H_,D=5.6,3.4,4.6
def oda(w=W,d=D,duvar=None,yan=None,zemin=None,tavan=None,pencere=0,isikG=150,renk='#ffe6c6'):
    global GW; GW=w; duvar=duvar or beyaz(); yan=yan or duvar; zemin=zemin or parke(); tavan=tavan or M('tavan','#d9d6cf',.9)
    K(0,d/2,-.1,w,d,.1,zemin,0); K(0,d/2,H_,w,d,.1,tavan,0); [K(a*(w/2+.05),d/2,-.1,.1,d,H_+.2,yan,0) for a in(-1,1)]
    if pencere:
        K(0,d+.05,-.1,w,.1,.35,duvar,0); K(0,d+.05,3.0,w,.1,.5,duvar,0); n=max(2,round(w/1.4)); [K(-w/2+w/n*i,d+.03,.25,.05,.07,2.75,siyah(.3),.003) for i in range(n+1)]; res(0,d+1.2,-.6,w*1.7,w*1.7*.46,M('sehir%d'%pencere,em=.9,img=sehir(1100,506,pencere)))
    else: K(0,d+.05,-.1,w,.1,H_+.2,duvar,0)
    [K(a*(w/2-.012),d/2,0,.02,d,.09,siyah(.5),0) for a in(-1,1)]; 
    if not pencere: K(0,d-.012,0,w,.02,.09,siyah(.5),0)
    n=max(1,round(w/5.6))
    for i in range(n): x=-w/2+w/n*(i+.5); isik((x,d*.5,H_-.06),(x,d*.5,0),isikG,renk,w/n*.75,d*.6); isik((x,-2.6,2.5),(x,d*.6,1.),isikG*.32,'#fff2e2',2.6)
def cek(ad,w=None,px=960,D_=7.4,kz=1.62):
    w=w or GW; s=bpy.context.scene; cd=bpy.data.cameras.new('k'); k=bpy.data.objects.new('k',cd); s.collection.objects.link(k); s.camera=k; D_=D_*max(1,w/W*.62); k.location=(0,-D_,kz); k.rotation_euler=(pi/2,0,0); cd.sensor_width=36; cd.lens=36*D_/w; cd.shift_y=(H_/2-kz)/w; cd.clip_end=200; bitir(ad,int(px*OL),int(round(px*H_/w*OL)))
def bitir(ad,X,Y,glow=True):
    s=bpy.context.scene; r=s.render; r.resolution_x=X; r.resolution_y=Y; t0=time.time(); r.image_settings.file_format='OPEN_EXR_MULTILAYER' if 0 else 'PNG'
    # maske: hızlı ikinci çekim (parti yüzeyi=beyaz yayan, gerisi siyah)
    for b,e in GLOW: b.inputs['Emission Strength'].default_value=min(e,1.3)
    r.filepath=HAM+ad+'.png'; r.image_settings.color_mode='RGB'; bpy.ops.render.render(write_still=True); t1=time.time()
    if glow and GLOW:
        for b,e in ISIK: b.inputs['Emission Strength'].default_value=0
        for b,e in GLOW: b.inputs['Emission Strength'].default_value=e if e!=.85 else 1.5
        L=[o for o in s.objects if o.type=='LIGHT']; [setattr(o,'hide_render',True) for o in L]; wv=s.world.node_tree.nodes['Background'].inputs[1]; wv.default_value=0; s.cycles.samples=max(16,SP//2); r.resolution_percentage=60; r.filepath=HAM+ad+'_g.png'; r.image_settings.color_mode='BW'; s.view_settings.look='None'; s.view_settings.view_transform='Standard'; s.view_settings.exposure=.3; bpy.ops.render.render(write_still=True); r.resolution_percentage=100
    # maske
    s.cycles.samples=12; s.cycles.use_denoising=False; s.view_settings.view_transform='Raw'; s.view_settings.look='None'; s.view_settings.exposure=0; s.world.node_tree.nodes['Background'].inputs[1].default_value=0; [setattr(o,'hide_render',True) for o in s.objects if o.type=='LIGHT']
    for m in bpy.data.materials:
        if not m.use_nodes: continue
        t=m.node_tree; o=[q for q in t.nodes if q.type=='OUTPUT_MATERIAL'][0]; p=any(q.type=='OUTPUT_AOV' for q in t.nodes); cam_=m.name.startswith('cam')
        n=t.nodes.new('ShaderNodeBsdfTransparent' if cam_ else 'ShaderNodeEmission'); 
        if not cam_: n.inputs[0].default_value=(1,1,1,1) if p else (0,0,0,1)
        t.links.new(n.outputs[0],o.inputs[0])
    s.cycles.max_bounces=0; r.filepath=HAM+ad+'_m.png'; r.image_settings.color_mode='BW'; bpy.ops.render.render(write_still=True); print('BITTI',ad,round(t1-t0),round(time.time()-t0),flush=True)
