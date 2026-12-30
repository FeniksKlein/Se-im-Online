"""Ürün görseli çizim takımı: bütün ürünler aynı ışık, aynı bakış, saydam zemin + yumuşak gölge."""
import bpy,math,os,sys,time,numpy as np
from mathutils import Vector,noise,Matrix,Euler
from PIL import Image,ImageDraw,ImageFont,ImageFilter
CIK=os.environ.get('CIK','/home/claude/urun/ham/'); SP=int(os.environ.get('SP','56')); PX=int(os.environ.get('PX','600'))
pi=math.pi; R=np.random.default_rng; F='/usr/share/fonts/opentype/inter/'
_n=[0]
def G(c): return tuple((q/255)**2.2 for q in c[:3])
def baslat():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; r=s.render; r.engine='CYCLES'; r.resolution_x=r.resolution_y=PX; r.film_transparent=False; c=s.cycles; c.samples=SP; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.max_bounces=22; c.diffuse_bounces=4; c.glossy_bounces=6; c.transmission_bounces=26; c.transparent_max_bounces=26; c.caustics_reflective=False; c.caustics_refractive=False; c.use_adaptive_sampling=True; c.adaptive_threshold=.05
    s.view_settings.view_transform='Khronos PBR Neutral'; s.view_settings.look='None'
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; t=w.node_tree; N=t.nodes.new; L=t.links.new; tc=N('ShaderNodeTexCoord'); sx=N('ShaderNodeSeparateXYZ'); L(tc.outputs['Generated'],sx.inputs[0]); cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.30; e[0].color=(.30,.29,.28,1); e[1].position=.95; e[1].color=(1,1,1,1); m=N('ShaderNodeMapRange'); m.inputs[1].default_value=-1; L(sx.outputs[2],m.inputs[0]); L(m.outputs[0],cr.inputs[0]); b=t.nodes['Background']; L(cr.outputs[0],b.inputs[0]); b.inputs[1].default_value=.62
def M(renk,p=.45,metal=0,coat=0,tr=0,ior=1.45,sub=0,sheen=0,doku=None,isik=0,alfa=1):
    """doku=(ölçek, kabartma, ikinci renk ya da None)"""
    _n[0]+=1; m=bpy.data.materials.new('m%d'%_n[0]); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; I=b.inputs; I['Base Color'].default_value=(*G(renk),1); I['Roughness'].default_value=p; I['Metallic'].default_value=metal; I['Coat Weight'].default_value=coat; I['Coat Roughness'].default_value=.06; I['Transmission Weight'].default_value=tr; I['IOR'].default_value=ior; I['Sheen Weight'].default_value=sheen; I['Alpha'].default_value=alfa
    if sub: I['Subsurface Weight'].default_value=sub; I['Subsurface Radius'].default_value=(1,.5,.3); I['Subsurface Scale'].default_value=.05
    if isik: I['Emission Color'].default_value=(*G(renk),1); I['Emission Strength'].default_value=isik
    if doku:
        N=t.nodes.new; L=t.links.new; tc=N('ShaderNodeTexCoord'); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=doku[0]; n.inputs['Detail'].default_value=7; n.inputs['Roughness'].default_value=.62; L(tc.outputs['Object'],n.inputs['Vector'])
        if len(doku)>3: mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=doku[3]; L(tc.outputs['Object'],mp.inputs[0]); L(mp.outputs[0],n.inputs['Vector'])
        if doku[1]: bu=N('ShaderNodeBump'); bu.inputs['Strength'].default_value=doku[1]; bu.inputs['Distance'].default_value=.02; L(n.outputs[0],bu.inputs['Height']); L(bu.outputs[0],I['Normal'])
        if doku[2]: cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.38; e[1].position=.64; e[0].color=(*G(renk),1); e[1].color=(*G(doku[2]),1); L(n.outputs[0],cr.inputs[0]); L(cr.outputs[0],I['Base Color'])
    if tr>.5:
        N=t.nodes.new; L=t.links.new; lp=N('ShaderNodeLightPath'); mx=N('ShaderNodeMath'); mx.operation='MAXIMUM'; L(lp.outputs['Is Shadow Ray'],mx.inputs[0]); L(lp.outputs['Is Diffuse Ray'],mx.inputs[1]); tb=N('ShaderNodeBsdfTransparent'); tb.inputs[0].default_value=(*[.35+.65*q for q in G(renk)],1); mi=N('ShaderNodeMixShader'); o=[q for q in t.nodes if q.type=='OUTPUT_MATERIAL'][0]; L(mx.outputs[0],mi.inputs[0]); L(b.outputs[0],mi.inputs[1]); L(tb.outputs[0],mi.inputs[2]); L(mi.outputs[0],o.inputs[0])
    return m
def RES(im,p=.5,metal=0,coat=0,isik=0,sheen=0):
    """görselden malzeme"""
    _n[0]+=1; a=np.asarray(im.convert('RGBA'),np.float32)/255; h,w=a.shape[:2]; i=bpy.data.images.new('i%d'%_n[0],w,h,alpha=True); i.colorspace_settings.name='sRGB'; i.pixels.foreach_set(a[::-1].ravel()); i.pack(); m=M((255,255,255),p,metal,coat,sheen=sheen); t=m.node_tree; b=t.nodes['Principled BSDF']; ti=t.nodes.new('ShaderNodeTexImage'); ti.image=i; ti.extension='EXTEND'
    t.links.new(ti.outputs[0],b.inputs['Base Color'])
    if isik: t.links.new(ti.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=isik; b.inputs['Base Color'].default_value=(0,0,0,1); [t.links.remove(l) for l in list(b.inputs['Base Color'].links)]
    if im.mode=='RGBA': t.links.new(ti.outputs[1],b.inputs['Alpha'])
    return m
def bag(o,m,bev=0,aci=38,seg=4,sub=0):
    o.data.materials.clear(); o.data.materials.append(m)
    if o.type=='MESH': o.data.shade_smooth(); o.data.set_sharp_from_angle(angle=math.radians(aci))
    if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=seg; q.limit_method='ANGLE'; q.harden_normals=False
    if sub: q=o.modifiers.new('s','SUBSURF'); q.levels=q.render_levels=sub
    return o
def AG(v,f,m,uv=None,yer=(0,0,0),rot=(0,0,0),bev=0,aci=38,sub=0,kal=0):
    me=bpy.data.meshes.new('a'); me.from_pydata([tuple(map(float,q)) for q in v],[],f)
    if uv is not None: u=me.uv_layers.new(name='u'); u.data.foreach_set('uv',np.asarray(uv,np.float32).ravel())
    me.update(); o=bpy.data.objects.new('a',me); bpy.context.scene.collection.objects.link(o); o.location=yer; o.rotation_euler=rot; bag(o,m,0,aci)
    if kal: q=o.modifiers.new('k','SOLIDIFY'); q.thickness=kal; q.offset=0
    if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=4; q.limit_method='ANGLE'
    if sub: q=o.modifiers.new('s','SUBSURF'); q.levels=q.render_levels=sub
    return o
def K(b,yer,m,bev=.01,rot=(0,0,0),sub=0):
    x,y,z=[q/2 for q in b]; v=[(a*x,c*y,d*z) for a in(-1,1) for c in(-1,1) for d in(-1,1)]; f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    return AG(v,f,m,None,yer,rot,min(bev,min(b)*.49),60,sub)
def T(pr,m,yer=(0,0,0),rot=(0,0,0),n=96,yum=0,olc=(1,1,1),aci=38):
    """torna: (yarıçap, yükseklik) listesi; uv ile etiket sarılır, ortası öne bakar"""
    if yum: pr=egri(pr,yum)
    v=[];uv=[];f=[]; m0=len(pr); L=[0]
    for a,b in zip(pr,pr[1:]): L.append(L[-1]+math.hypot(a[0]-b[0],a[1]-b[1]))
    for r,z in pr:
        for i in range(n): a=pi/2+.37+i/n*2*pi; v.append((r*math.cos(a)*olc[0],r*math.sin(a)*olc[1],z*olc[2]))
    for j in range(m0-1):
        for i in range(n): f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i)); uv+=[(i/n,L[j]/L[-1]),((i+1)/n,L[j]/L[-1]),((i+1)/n,L[j+1]/L[-1]),(i/n,L[j+1]/L[-1])]
    return AG(v,f,m,uv,yer,rot,aci=aci)
def egri(p,k=6):
    p=[np.array(q,float) for q in p]; q=[2*p[0]-p[1]]+p+[2*p[-1]-p[-2]]; o=[]
    for i in range(1,len(q)-2):
        for j in range(k): t=j/k; o.append(tuple(.5*((2*q[i])+(-q[i-1]+q[i+1])*t+(2*q[i-1]-5*q[i]+4*q[i+1]-q[i+2])*t*t+(-q[i-1]+3*q[i]-3*q[i+1]+q[i+2])*t**3)))
    return o+[tuple(p[-1])]
def C(r,h,yer,m,bev=.008,rot=(0,0,0),n=72,r2=None):
    r2=r if r2 is None else r2; v=[(q*math.cos(i/n*2*pi),q*math.sin(i/n*2*pi),z) for q,z in((r,-h/2),(r2,h/2)) for i in range(n)]; f=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]
    return AG(v,f,m,None,yer,rot,min(bev,h*.45),50)
def S(r,yer,m,olc=(1,1,1),rot=(0,0,0),gur=0,fr=2.,td=0,nu=48,nv=28,kes=None):
    """küre; gur: yüzey dalgası; kes: bu yüksekliğin altı düzleşir"""
    v=[]
    for j in range(nv+1):
        for i in range(nu):
            a=i/nu*2*pi; b=j/nv*pi; p=Vector((math.sin(b)*math.cos(a),math.sin(b)*math.sin(a),-math.cos(b))); k=1+(gur*noise.fractal(p*fr+Vector((td*7.3,td*3.1,td)),1.,2.,3) if gur else 0); q=p*r*k; q=Vector((q.x*olc[0],q.y*olc[1],q.z*olc[2]))
            if kes is not None and q.z<kes: q.z=kes+(q.z-kes)*.08
            v.append(q)
    f=[(j*nu+i,j*nu+(i+1)%nu,(j+1)*nu+(i+1)%nu,(j+1)*nu+i) for j in range(nv) for i in range(nu)]
    return AG(v,f,m,None,yer,rot,aci=80)
def B(pts,r,m,kap=False,tip='NURBS',rs=None):
    cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=6; cu.resolution_u=14; cu.use_fill_caps=True; s=cu.splines.new(tip); s.points.add(len(pts)-1)
    for i,p in enumerate(pts): s.points[i].co=(*p,1); s.points[i].radius=1 if rs is None else rs[i]
    s.use_cyclic_u=kap; s.use_endpoint_u=not kap; s.order_u=min(4,len(pts)); cu.materials.append(m); o=bpy.data.objects.new('c',cu); bpy.context.scene.collection.objects.link(o); return o
def LF(hal,m,kapa=True,yer=(0,0,0),rot=(0,0,0),sub=0,aci=60,olc=1):
    """kesit halkalarından gövde"""
    n=len(hal[0]); v=[np.array(q)*olc for h in hal for q in h]; f=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(hal)-1) for i in range(n)]
    if kapa: f+=[tuple(range(n-1,-1,-1)),tuple(range((len(hal)-1)*n,len(hal)*n))]
    return AG(v,f,m,None,yer,rot,aci=aci,sub=sub)
def PG(p,d,m,yer=(0,0,0),rot=(0,0,0),bev=.01,aci=38):
    """düzlemdeki (x,z) çokgeni y yönünde d kadar kalınlaştırır"""
    n=len(p); v=[(x,-d/2,z) for x,z in p]+[(x,d/2,z) for x,z in p]; f=[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n)]
    return AG(v,f,m,None,yer,rot,bev,aci)
def YU(w,h,r,k=8):
    """köşesi yuvarlak dikdörtgen (x,z)"""
    o=[]
    for cx,cz,a0 in((w/2-r,-h/2+r,-pi/2),(w/2-r,h/2-r,0),(-w/2+r,h/2-r,pi/2),(-w/2+r,-h/2+r,pi)): o+=[(cx+r*math.cos(a0+i/k*pi/2),cz+r*math.sin(a0+i/k*pi/2)) for i in range(k+1)]
    return o
def P(w,h,yer,m,rot=(pi/2,0,0),bom=0):
    """dik duran resim düzlemi; öne (-Y) bakar"""
    if not bom: return AG([(-w/2,-h/2,0),(w/2,-h/2,0),(w/2,h/2,0),(-w/2,h/2,0)],[(0,1,2,3)],m,[(0,0),(1,0),(1,1),(0,1)],yer,rot)
    n=24; v=[];uv=[];f=[]
    for j in range(n+1):
        for i in range(n+1): s,t=i/n*2-1,j/n*2-1; v.append((s*w/2,t*h/2,bom*(1-s**4)*(1-t**4)))
    for j in range(n):
        for i in range(n): f.append((j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i)); uv+=[(i/n,j/n),((i+1)/n,j/n),((i+1)/n,(j+1)/n),(i/n,(j+1)/n)]
    return AG(v,f,m,uv,yer,rot,aci=80)
def kopya(o,yer,rot=None,ol=None,m=None):
    q=o.copy(); bpy.context.scene.collection.objects.link(q); q.location=yer
    if rot is not None: q.rotation_euler=rot
    if ol: q.scale=(ol,)*3 if not hasattr(ol,'__len__') else ol
    return q
def grup(f,yer=(0,0,0),rot=0,ol=1,egim=(0,0)):
    n=set(bpy.context.scene.objects); f(); bpy.context.view_layer.update(); X=Matrix.Translation(yer)@Euler((egim[0],egim[1],rot)).to_matrix().to_4x4()@Matrix.Scale(ol,4)
    for o in set(bpy.context.scene.objects)-n: o.matrix_world=X@o.matrix_world
def isik(yer,h,g,b,renk=(1,1,1),b2=None):
    l=bpy.data.lights.new('l','AREA'); l.energy=g; l.size=b; l.color=renk
    if b2: l.shape='RECTANGLE'; l.size_y=b2
    o=bpy.data.objects.new('l',l); bpy.context.scene.collection.objects.link(o); o.location=yer; o.rotation_euler=(Vector(h)-Vector(yer)).to_track_quat('-Z','Y').to_euler()
ZEM=(224,226,232)
YON=(.42,-1,.46)
def cek(ad,yon=None,pay=1.16,golge=True,mm=85):
    s=bpy.context.scene; bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); co=[]
    for o in s.objects:
        if o.type in('MESH','CURVE') and not o.hide_render:
            e=o.evaluated_get(dg)
            if o.type=='MESH':
                a=np.empty(len(e.data.vertices)*3,np.float32); e.data.vertices.foreach_get('co',a); a=a.reshape(-1,3); a=a[::max(1,len(a)//400)]
            else: a=np.array([[q.co[0]+i*o.data.bevel_depth*.7,q.co[1]+j*o.data.bevel_depth*.7,q.co[2]+k*o.data.bevel_depth*.7] for sp in o.data.splines for q in sp.points for i in(-1,1) for j in(-1,1) for k in(-1,1)])
            W=np.array(o.matrix_world); co.append(a@W[:3,:3].T+W[:3,3])
    co=np.concatenate(co); lo,hi=co.min(0),co.max(0); h=(lo+hi)/2; b=float(np.linalg.norm(hi-lo))*.62
    d=np.array(yon or YON,float); d/=np.linalg.norm(d); c=bpy.data.cameras.new('k'); c.lens=mm; k=bpy.data.objects.new('k',c); s.collection.objects.link(k); s.camera=k; k.rotation_euler=(-Vector(d)).to_track_quat('-Z','Y').to_euler(); k.location=h+d*b*4; bpy.context.view_layer.update(); y,_=k.camera_fit_coords(bpy.context.evaluated_depsgraph_get(),co.ravel().tolist()); g=(np.array(y)-h)@d; k.location=Vector(np.array(y)+d*g*(pay-1)); c.clip_end=1e4; c.clip_start=.001
    isik(h+np.array([-1.5,-1.5,1.9])*b,h,46*b*b,1.5*b,(1,.97,.93)); isik(h+np.array([2.1,-1.3,.9])*b,h,17*b*b,1.7*b,(.94,.97,1)); isik(h+np.array([.7,2.1,1.6])*b,h,34*b*b,1.*b); isik(h+np.array([-2.3,.5,.6])*b,h,9*b*b,.35*b,(1,1,1),2*b)
    if golge:
        a=math.atan2(-d[0],-d[1]); z0=lo[2]-.0005*b; ar=max(3.2*b,1.6*float(np.linalg.norm((hi-lo)[:2]))*.5+1.6*b); rr=2.6*b; pr=[(-14*b,0),(-6*b,0),(0,0),(ar*.6,0)]+[(ar+rr*math.sin(t),rr-rr*math.cos(t)) for t in np.linspace(0,pi/2,16)]+[(ar+rr,14*b)]; v=[(x,y,z) for y,z in pr for x in(-18*b,18*b)]
        AG(v,[(2*q,2*q+1,2*q+3,2*q+2) for q in range(len(pr)-1)],M(ZEM,.8,isik=.20),None,(h[0],h[1],z0),(0,0,-a),aci=80)
    s.render.filepath=CIK+ad+'.png'; s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGB'; bpy.ops.render.render(write_still=True)
# ------------------------------------------------ etiket çizimi
def fo(b,k='Bold'): return ImageFont.truetype(F+{'Bold':'Inter-Bold.otf','Black':'Inter-Black.otf','Reg':'Inter-Medium.otf','Disp':'InterDisplay-ExtraBold.otf','It':'Inter-BoldItalic.otf'}[k],int(b))
def SER(b): return ImageFont.truetype('/usr/share/texmf/fonts/opentype/public/tex-gyre/texgyrebonum-bold.otf',int(b))
def ET(w,h,zem,ciz=None,yaz=()):
    """yaz: (metin, x, y, boy, renk, yazı tipi)"""
    im=Image.new('RGBA' if len(zem)==4 else 'RGB',(w,h),tuple(zem)); d=ImageDraw.Draw(im)
    if ciz: ciz(d,w,h,im)
    for q in yaz: t,x,y,b,c=q[:5]; f=q[5] if len(q)>5 else 'Bold'; d.text((x*w,y*h),t,font=SER(b) if f=='Ser' else fo(b,f),fill=c,anchor='mm')
    return im
U={}
def u(ad,**k):
    def s(f): U[ad]=(f,k); return f
    return s
def calis():
    for ad in(sys.argv[1:] or U):
        t0=time.time()
        try: baslat(); f,k=U[ad]; f(); cek(ad,**k); print('TAMAM',ad,round(time.time()-t0),flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc(); sys.stdout.flush()
