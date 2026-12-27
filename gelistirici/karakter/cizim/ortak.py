import bpy,numpy as np,pickle,glob,os,math
from mathutils import Vector
K='/home/claude/kaynak/rb/Assets/Avatars/'
def yol(ad): return glob.glob(K+f'*/{ad}')[0]
def doku(ad,tip,mat=None):
    p=[x for x in glob.glob(yol(ad)+'/Textures/*') if tip in x.lower()]
    return p[0] if p else None
def sahne(w,h,sp=64,dunya=.35):
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene
    s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=sp; s.cycles.use_adaptive_sampling=True; s.cycles.adaptive_threshold=.008; s.cycles.use_denoising=True; s.cycles.denoiser='OPENIMAGEDENOISE'; s.cycles.max_bounces=5; s.cycles.denoising_input_passes="RGB_ALBEDO_NORMAL"; s.cycles.denoising_prefilter="ACCURATE"; s.cycles.transparent_max_bounces=24
    s.render.resolution_x=w; s.render.resolution_y=h; s.render.image_settings.file_format='PNG'; s.cycles_curves.shape='RIBBONS'; s.cycles_curves.subdivisions=2; s.render.film_transparent=True; s.render.image_settings.color_mode='RGBA'; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'
    W=bpy.data.worlds.new('w'); s.world=W; W.use_nodes=True; W.node_tree.nodes['Background'].inputs[0].default_value=(.55,.60,.70,1); W.node_tree.nodes['Background'].inputs[1].default_value=dunya
    return s
def isik(ad,yer,hedef,g,boy,renk=(1,1,1)):
    l=bpy.data.lights.new(ad,'AREA'); l.energy=g; l.size=boy; l.color=renk; o=bpy.data.objects.new(ad,l); bpy.context.scene.collection.objects.link(o); o.location=yer; o.rotation_euler=(Vector(hedef)-Vector(yer)).to_track_quat('-Z','Y').to_euler(); return o
def kamera(yer,hedef,mm=85,f=None):
    c=bpy.data.cameras.new('k'); c.lens=mm; o=bpy.data.objects.new('k',c); bpy.context.scene.collection.objects.link(o); o.location=yer; o.rotation_euler=(Vector(hedef)-Vector(yer)).to_track_quat('-Z','Y').to_euler(); bpy.context.scene.camera=o
    if f: c.dof.use_dof=True; c.dof.focus_distance=(Vector(hedef)-Vector(yer)).length-.09; c.dof.aperture_fstop=f
    return o
def yukle(ad): return pickle.load(open(f'/home/claude/kisi/ham/{ad}.pkl','rb'))
def nesne(ad,co,tri,uv,mat,no=None,sub=0):
    me=bpy.data.meshes.new(ad); me.from_pydata(co.tolist(),[],tri.tolist()); u=me.uv_layers.new(name='u'); u.data.foreach_set('uv',np.asarray(uv,np.float32).ravel()); me.shade_smooth(); me.materials.append(mat)
    o=bpy.data.objects.new(ad,me); bpy.context.scene.collection.objects.link(o)
    if sub: m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=sub; m.uv_smooth='PRESERVE_BOUNDARIES'
    return o
