import bpy, math, random, sys, os
from mathutils import Vector, Euler, Matrix
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'
    w=bpy.data.worlds.new('w'); s.world=w
    try: w.use_nodes=True
    except Exception: pass
    return s
def world(c,st=1):
    b=[n for n in bpy.context.scene.world.node_tree.nodes if n.type=='BACKGROUND'][0]
    b.inputs[0].default_value=(*c,1); b.inputs[1].default_value=st
def hexc(h):
    f=lambda v:(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4)
    return tuple(f(int(h[i:i+2],16)/255) for i in (1,3,5))
def mat(name,color,rough=.5,metal=0,trans=0,ior=1.45,emit=None,es=0,coat=0,sss=0):
    m=bpy.data.materials.new(name)
    try: m.use_nodes=True
    except Exception: pass
    p=[n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]
    c=hexc(color) if isinstance(color,str) else color
    p.inputs['Base Color'].default_value=(*c,1); p.inputs['Roughness'].default_value=rough
    p.inputs['Metallic'].default_value=metal; p.inputs['Transmission Weight'].default_value=trans; p.inputs['IOR'].default_value=ior
    p.inputs['Coat Weight'].default_value=coat; p.inputs['Subsurface Weight'].default_value=sss
    if emit:
        e=hexc(emit) if isinstance(emit,str) else emit
        p.inputs['Emission Color'].default_value=(*e,1); p.inputs['Emission Strength'].default_value=es
    return m
def P(m): return [n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]
def glass(name,tint='#ffffff',rough=0.0):
    """gölge ışınlarını geçiren cam: içi aydınlık kalır"""
    m=mat(name,tint,rough,0,1,1.45); nt=m.node_tree; p=P(m)
    out=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]
    lp=nt.nodes.new('ShaderNodeLightPath'); tr=nt.nodes.new('ShaderNodeBsdfTransparent'); mx=nt.nodes.new('ShaderNodeMixShader')
    tr.inputs[0].default_value=(.9,.9,.95,1)
    nt.links.new(lp.outputs['Is Shadow Ray'],mx.inputs[0]); nt.links.new(p.outputs[0],mx.inputs[1]); nt.links.new(tr.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],out.inputs[0])
    return m
def wood(name,dark='#1d0d06',light='#5a2f16',scale=3,rough=.32,coat=.5,axis='X'):
    m=mat(name,light,rough,coat=coat); nt=m.node_tree; p=P(m); N=nt.nodes.new
    tc=N('ShaderNodeTexCoord'); mp=N('ShaderNodeMapping'); no=N('ShaderNodeTexNoise'); cr=N('ShaderNodeValToRGB')
    sc={'X':(.35,6,6),'Y':(6,.35,6),'Z':(6,6,.35)}[axis]; mp.inputs['Scale'].default_value=tuple(v*scale for v in sc)
    no.inputs['Detail'].default_value=9; no.inputs['Distortion'].default_value=1.2; no.inputs['Scale'].default_value=1.6
    cr.color_ramp.elements[0].position=.3; cr.color_ramp.elements[0].color=(*hexc(dark),1); cr.color_ramp.elements[1].position=.72; cr.color_ramp.elements[1].color=(*hexc(light),1)
    L=nt.links.new; L(tc.outputs['Object'],mp.inputs[0]); L(mp.outputs[0],no.inputs['Vector']); L(no.outputs[0],cr.inputs[0]); L(cr.outputs[0],p.inputs['Base Color'])
    bu=N('ShaderNodeBump'); bu.inputs['Strength'].default_value=.08; L(no.outputs[0],bu.inputs['Height']); L(bu.outputs[0],p.inputs['Normal'])
    return m
def link(o,m=None):
    bpy.context.scene.collection.objects.link(o)
    if m: o.data.materials.append(m)
    return o
def box(sx,sy,sz,loc=(0,0,0),m=None,bev=.01,rot=(0,0,0),seg=3,name='box'):
    v=[(x*sx/2,y*sy/2,z*sz/2) for x in(-1,1) for y in(-1,1) for z in(-1,1)]
    f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],f); me.update(); o=link(bpy.data.objects.new(name,me),m)
    o.location=loc; o.rotation_euler=rot
    if bev:
        b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg; b.limit_method='NONE'
        smooth(o)
    return o
def smooth(o):
    for p in o.data.polygons: p.use_smooth=True
    n=o.modifiers.new('n','WEIGHTED_NORMAL'); n.keep_sharp=False
def lathe(pts,m=None,loc=(0,0,0),n=96,name='lathe',rot=(0,0,0),sm=True):
    v=[];f=[]
    for i in range(n):
        a=2*math.pi*i/n
        for r,z in pts: v.append((r*math.cos(a),r*math.sin(a),z))
    k=len(pts)
    for i in range(n):
        j=(i+1)%n
        for q in range(k-1): f.append((i*k+q,j*k+q,j*k+q+1,i*k+q+1))
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],f); me.update(); o=link(bpy.data.objects.new(name,me),m); o.location=loc; o.rotation_euler=rot
    if sm:
        for p in me.polygons: p.use_smooth=True
    return o
def light(kind,loc,target,energy,color=(1,1,1),size=1,sy=None,spot=40,blend=.5,name='l'):
    d=bpy.data.lights.new(name,kind); d.energy=energy; d.color=hexc(color) if isinstance(color,str) else color
    if kind=='AREA':
        d.size=size
        if sy: d.shape='RECTANGLE'; d.size_y=sy
    if kind=='SPOT': d.spot_size=math.radians(spot); d.spot_blend=blend; d.shadow_soft_size=size
    if kind=='POINT': d.shadow_soft_size=size
    o=link(bpy.data.objects.new(name,d)); o.location=loc
    o.visible_camera=False; o.visible_transmission=False
    if kind=='POINT': o.visible_glossy=False
    o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler(); return o
def cam(loc,target,fov=30,fstop=None,focus=None,shift=0):
    d=bpy.data.cameras.new('c'); d.sensor_fit='VERTICAL'; d.angle_y=math.radians(fov) if hasattr(d,'angle_y') else 0
    d.lens=d.sensor_height/(2*math.tan(math.radians(fov)/2)); d.shift_y=shift
    o=link(bpy.data.objects.new('c',d)); o.location=loc; o.rotation_euler=(Vector(target)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    if fstop: d.dof.use_dof=True; d.dof.aperture_fstop=fstop; d.dof.focus_distance=(Vector(focus or target)-Vector(loc)).length
    bpy.context.scene.camera=o; return o
def render(out,exposure=0,look='AgX - Medium High Contrast',bounces=8):
    """argv: genişlik yükseklik örnek"""
    a=sys.argv[1:]; w,h,sp=(int(a[0]),int(a[1]),int(a[2])) if len(a)>=3 else (390,844,32)
    s=bpy.context.scene; r=s.render; r.resolution_x=w; r.resolution_y=h; r.resolution_percentage=100
    c=s.cycles; c.samples=sp; c.use_adaptive_sampling=True; c.adaptive_threshold=.02; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'
    c.max_bounces=bounces; c.transmission_bounces=bounces; c.transparent_max_bounces=16; c.caustics_reflective=False; c.caustics_refractive=False; c.sample_clamp_indirect=6
    s.view_settings.view_transform='AgX'
    try: s.view_settings.look=look
    except Exception as e: print(e)
    s.view_settings.exposure=exposure
    r.image_settings.file_format='PNG'; r.filepath=os.path.abspath(out); r.threads_mode='AUTO'
    bpy.ops.render.render(write_still=True)

def logo3d():
    # sandık (oyun logosu) — haritanın üstünde
    e=bpy.data.objects.new('e',None); link(e)
    iv=mat('iv','#efe9dc',.38,coat=.4); wh=mat('wh','#ffffff',.3,coat=.5); vi=mat('vi','#5a35dd',.25,.2,coat=.8); dk=mat('dk','#0a0d22',.5); pp=mat('pp','#fbf8f0',.6)
    def taper(w0,w1,d0,d1,h,z,m):
        v=[(sx*w/2,sy*d/2,zz) for zz,w,d in((z,w0,d0),(z+h,w1,d1)) for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1))]
        me=bpy.data.meshes.new('t'); me.from_pydata(v,[],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]); o=link(bpy.data.objects.new('t',me),m); b=o.modifiers.new('b','BEVEL'); b.width=.018; b.segments=4; smooth(o); return o
    A=[taper(.36,.42,.26,.31,.26,0,iv),box(.47,.36,.055,(0,0,.285),wh,.016),box(.26,.035,.006,(0,0,.3135),dk,.002)]
    ang=math.atan2(.025,.26)
    b1=box(.31,.012,.09,(0,-.146,.135),vi,.005,(ang,0,0)); A.append(b1)
    v=[((.031 if i%2==0 else .013)*math.cos(math.pi/2+i*math.pi/5),(.031 if i%2==0 else .013)*math.sin(math.pi/2+i*math.pi/5),0) for i in range(10)]+[(0,0,.007)]
    me=bpy.data.meshes.new('st'); me.from_pydata(v,[],[(i,(i+1)%10,10) for i in range(10)]); st=link(bpy.data.objects.new('st',me),wh); st.location=(0,-.1535,.135); st.rotation_euler=(math.pi/2+ang,0,0); A.append(st)
    pz=box(.2,.006,.3,(-.005,0,.40),pp,.002,(0,math.radians(-8),0)); A.append(pz)
    tr=lathe([(.041,-.003),(.052,-.003),(.052,.003),(.041,.003),(.041,-.003)],vi,(-.012,-.004,.45),64,rot=(math.pi/2,0,0)); A.append(tr)
    c=bpy.data.curves.new('ck','CURVE'); c.dimensions='3D'; sp=c.splines.new('POLY'); sp.points.add(2)
    for q,co in zip(sp.points,[(-.022,0,.0),(-.005,0,-.018),(.026,0,.02)]): q.co=(*co,1)
    c.bevel_depth=.0058; ck=link(bpy.data.objects.new('ck',c),vi); ck.location=(-.012,-.005,.45); A.append(ck)
    for o in A: o.parent=e
    return e
