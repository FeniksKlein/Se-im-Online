import bpy,math,json,random,sys
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view as w2c
C=bpy.context
def sil():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=C.scene;s.render.engine='CYCLES';s.cycles.device='CPU';s.cycles.use_denoising=True
    s.cycles.max_bounces=6;s.cycles.glossy_bounces=4;s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
    s.view_settings.view_transform='Standard' ;s.cycles.sample_clamp_indirect=4
    w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True
    n=w.node_tree.nodes;bg=n.get('Background') or n.new('ShaderNodeBackground')
    bg.inputs[0].default_value=(.35,.38,.55,1);bg.inputs[1].default_value=.18
    return s
def lin(h):
    h=h.lstrip('#');v=[int(h[i:i+2],16)/255 for i in(0,2,4)]
    return tuple(((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in v)+(1,)
def mat(h,r=.35,m=0,e=0,coat=0):
    a=bpy.data.materials.new('m');a.use_nodes=True;p=next(x for x in a.node_tree.nodes if x.type=='BSDF_PRINCIPLED')
    p.inputs['Base Color'].default_value=lin(h);p.inputs['Roughness'].default_value=r;p.inputs['Metallic'].default_value=m
    p.inputs['Coat Weight'].default_value=coat;p.inputs['Coat Roughness'].default_value=.08
    if e:p.inputs['Emission Color'].default_value=lin(h);p.inputs['Emission Strength'].default_value=e
    return a
def bit(o,m,bev=0,sm=True):
    o.data.materials.append(m)
    if bev:
        b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=4;b.limit_method='ANGLE'
    if sm:
        for p in o.data.polygons:p.use_smooth=True
        try:
            C.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.shade_auto_smooth(angle=.7);o.select_set(False)
        except Exception:pass
    return o
def sil_(r,h,x,y,z,m,bev=0,v=96,r2=None):
    if r2 is None:bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=h,location=(x,y,z),vertices=v)
    else:bpy.ops.mesh.primitive_cone_add(radius1=r,radius2=r2,depth=h,location=(x,y,z),vertices=v)
    return bit(C.object,m,bev)
def kut(sx,sy,sz,x,y,z,m,bev=.03):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z));o=C.object;o.scale=(sx,sy,sz);bpy.ops.object.transform_apply(scale=True);return bit(o,m,bev)
def hal(R,r,x,y,z,m):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,location=(x,y,z),major_segments=128,minor_segments=16);return bit(C.object,m)
def top(r,x,y,z,m,sc=(1,1,1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r,location=(x,y,z),segments=48,ring_count=24);o=C.object;o.scale=sc;return bit(o,m)
def boru(pts,r,m):
    c=bpy.data.curves.new('c','CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=6;s=c.splines.new('POLY');s.points.add(len(pts)-1)
    for p,q in zip(s.points,pts):p.co=(*q,1)
    o=bpy.data.objects.new('c',c);C.collection.objects.link(o);c.materials.append(m);return o
def isik(x,y,z,g,b,renk='#ffffff',hedef=(0,0,0)):
    l=bpy.data.lights.new('l','AREA');l.energy=g;l.size=b;l.color=lin(renk)[:3];o=bpy.data.objects.new('l',l);C.collection.objects.link(o);o.location=(x,y,z);o.visible_glossy=(z<8);o.rotation_euler=(Vector(hedef)-o.location).to_track_quat('-Z','Y').to_euler();return o
def kamera(yer,hedef,lens):
    c=bpy.data.cameras.new('c');c.lens=lens;c.sensor_fit='HORIZONTAL';o=bpy.data.objects.new('c',c);C.collection.objects.link(o);o.location=yer;o.rotation_euler=(Vector(hedef)-Vector(yer)).to_track_quat('-Z','Y').to_euler();C.scene.camera=o;return o
def kemer(R,h,y,r,m,x=0,z=0):
    boru([(x-R,y,z)]+[(x-R*math.cos(a),y,z+h+R*math.sin(a)) for a in[i*math.pi/48 for i in range(49)]]+[(x+R,y,z)],r,m)
def oda(ana,koyu,neon,y=4,en=9,yuk=11,R=2.6,h=3.4,adim=.32):
    al=mat('#d9a758',.22,1);w=mat(ana,.32,.35)
    n=int(en*2/adim)
    for i in range(n):sil_(adim*.46,yuk,-en+i*adim,y+.1,yuk/2,w,v=20)
    kut(en*2,.2,yuk,0,y+.35,yuk/2,mat(koyu,.6),0)
    kemer(R,h,y-.25,.1,mat(neon,.3,0,5));kemer(R+.24,h,y-.25,.06,al);kemer(R-.24,h,y-.25,.045,al)
    sm=mat('#241d2b',.25,.7)
    for s in(-1,1):
        sil_(.5,yuk,s*(R+1.65),y-.5,yuk/2,sm);sil_(.66,.5,s*(R+1.65),y-.5,.25,al,.06);sil_(.56,.12,s*(R+1.65),y-.5,.62,al,.03)
    return al
def kisi(x,y,z,s,renk,tac=False,al=None,bak=0):
    g=mat(renk,.28,0,0,.6);t=mat('#f3cda4',.4,0,0,.25);go=mat('#2b1a16',.3);al=al or mat('#e0ad55',.2,1)
    sil_(.46*s,1.12*s,x,y,z+.58*s,g,.04*s,64,.2*s);sil_(.47*s,.06*s,x,y,z+.03*s,g,.02*s,64)
    hal(.2*s,.04*s,x,y,z+1.14*s,al);top(.36*s,x,y,z+1.46*s,t)
    for k in(-1,1):
        a=bak+k*.36;top(.045*s,x+math.sin(a)*.345*s,y-math.cos(a)*.345*s,z+1.5*s,go)
    if tac:
        sil_(.27*s,.13*s,x,y,z+1.83*s,al,.015*s,48,.29*s)
        for i in range(6):
            a=i*math.pi/3+.52;sil_(.075*s,.2*s,x+math.cos(a)*.25*s,y+math.sin(a)*.25*s,z+1.96*s,al,0,12,.012*s);top(.04*s,x+math.cos(a)*.26*s,y+math.sin(a)*.26*s,z+2.07*s,al)
def ciz(yol,w,h,n,saydam=False):
    s=C.scene;s.render.resolution_x=w;s.render.resolution_y=h;s.render.resolution_percentage=100;s.cycles.samples=n;s.render.film_transparent=saydam;s.render.filepath=yol;bpy.ops.render.render(write_still=True)
