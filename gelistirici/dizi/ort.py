import bpy,math,random,sys
from mathutils import Vector
random.seed(7);U=random.uniform
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;C=S.collection
def lin(h):
    h=h.lstrip('#');r=[int(h[i:i+2],16)/255 for i in(0,2,4)];return tuple((x/12.92) if x<=.04045 else ((x+.055)/1.055)**2.4 for x in r)+(1,)
def mat(ad,c,r=.5,m=0,em=0,kat=0):
    M=bpy.data.materials.new(ad);M.use_nodes=True;b=M.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=lin(c);b.inputs['Roughness'].default_value=r;b.inputs['Metallic'].default_value=m
    if kat:b.inputs['Coat Weight'].default_value=kat;b.inputs['Coat Roughness'].default_value=.12
    if em:b.inputs['Emission Color'].default_value=lin(c);b.inputs['Emission Strength'].default_value=em
    return M
def gurultu(ad,a,c,r=.5,olc=(3,3,3),det=8,bump=.1,kat=0,dis=0,mes=.004,lo=.35,hi=.68):
    M=mat(ad,a,r,0,0,kat);n=M.node_tree.nodes;l=M.node_tree.links;b=n['Principled BSDF'];g=n.new('ShaderNodeTexCoord');mp=n.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=olc;l.new(g.outputs['Object'],mp.inputs[0])
    t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=1;t.inputs['Detail'].default_value=det;t.inputs['Distortion'].default_value=dis;l.new(mp.outputs[0],t.inputs['Vector']);cr=n.new('ShaderNodeValToRGB');e=cr.color_ramp.elements;e[0].position=lo;e[1].position=hi;e[0].color=lin(a);e[1].color=lin(c);l.new(t.outputs[0],cr.inputs[0]);l.new(cr.outputs[0],b.inputs['Base Color'])
    bp=n.new('ShaderNodeBump');bp.inputs['Strength'].default_value=bump;bp.inputs['Distance'].default_value=mes;l.new(t.outputs[0],bp.inputs['Height']);l.new(bp.outputs[0],b.inputs['Normal']);return M
def kut(m,x,y,z,sx,sy,sz,pah=.008,rz=0,rx=0,ry=0):   # merkez x,y; taban z
    a,b,c=sx/2,sy/2,sz/2;me=bpy.data.meshes.new('k');me.from_pydata([(i*a,j*b,k*c) for k in(-1,1) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))],[],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
    o=bpy.data.objects.new('k',me);C.objects.link(o);o.location=(x,y,z+c);o.rotation_euler=(rx,ry,rz);me.materials.append(m)
    if pah:q=o.modifiers.new('b','BEVEL');q.width=min(pah,a*.9,b*.9,c*.9);q.segments=3
    return o
def silin(m,x,y,z,r,h,r2=None,n=40,rx=0,ry=0,rz=0):
    r2=r if r2 is None else r2;me=bpy.data.meshes.new('s');v=[(q*math.cos(k*math.tau/n),q*math.sin(k*math.tau/n),zz) for q,zz in((r,0),(r2,h)) for k in range(n)];me.from_pydata(v,[],[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(k,(k+1)%n,n+(k+1)%n,n+k) for k in range(n)])
    for p in me.polygons:p.use_smooth=len(p.vertices)==4
    o=bpy.data.objects.new('s',me);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=(rx,ry,rz);me.materials.append(m);return o
def donel(m,prof,x,y,z,n=48,rx=0,ry=0,rz=0):   # profil (r,z)
    me=bpy.data.meshes.new('d');v=[(r*math.cos(k*math.tau/n),r*math.sin(k*math.tau/n),h) for r,h in prof for k in range(n)];f=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(prof)-1) for k in range(n)];me.from_pydata(v,[],f)
    for p in me.polygons:p.use_smooth=True
    o=bpy.data.objects.new('d',me);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=(rx,ry,rz);me.materials.append(m);return o
def isik(x,y,z,g,c='#ffc58a',b=.2,hedef=None,tur='POINT',by=None,aci=60):
    L=bpy.data.lights.new('i',tur);L.energy=g;L.color=lin(c)[:3]
    if tur=='AREA':L.size=b;L.shape='RECTANGLE';L.size_y=by or b
    else:L.shadow_soft_size=b
    if tur=='SPOT':L.spot_size=math.radians(aci);L.spot_blend=.6
    o=bpy.data.objects.new('i',L);C.objects.link(o);o.location=(x,y,z)
    if hedef:o.rotation_euler=(Vector(hedef)-Vector((x,y,z))).to_track_quat('-Z','Y').to_euler()
    return o
def yazi(t,m,x,y,z,b,rx=0,ry=0,rz=0,kal=.002,font='/tmp/dizi/kurul.ttf'):
    c=bpy.data.curves.new('y','FONT');c.body=t;c.size=b;c.extrude=kal;c.bevel_depth=kal*.3;c.align_x='CENTER';c.align_y='CENTER'
    try:c.font=bpy.data.fonts.load(font)
    except Exception as e:print('font',e)
    o=bpy.data.objects.new('y',c);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=(rx,ry,rz);c.materials.append(m);return o
def cek(ad,W,H,sp,yer,hedef,mm=28,ortho=None,f=None,odak=None,exp=0,dunya=('#0a1024',.05)):
    k=bpy.data.cameras.new('c');k.lens=mm;k.sensor_fit='VERTICAL';k.sensor_height=36
    if ortho:k.type='ORTHO';k.ortho_scale=ortho
    if f:k.dof.use_dof=True;k.dof.aperture_fstop=f;k.dof.focus_distance=odak
    o=bpy.data.objects.new('c',k);C.objects.link(o);o.location=yer;o.rotation_euler=(Vector(hedef)-Vector(yer)).to_track_quat('-Z','Y').to_euler();S.camera=o
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;b=w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground');b.inputs[0].default_value=lin(dunya[0]);b.inputs[1].default_value=dunya[1]
    S.render.engine='CYCLES';S.cycles.device='CPU';S.cycles.samples=sp;S.cycles.use_adaptive_sampling=True;S.cycles.adaptive_threshold=.03;S.cycles.use_denoising=True;S.cycles.denoiser='OPENIMAGEDENOISE';S.cycles.max_bounces=7;S.cycles.sample_clamp_indirect=4
    S.render.resolution_x=W;S.render.resolution_y=H;S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=exp;S.render.image_settings.file_format='PNG';S.render.filepath='/tmp/dizi/'+ad+'.png';bpy.ops.render.render(write_still=True)
