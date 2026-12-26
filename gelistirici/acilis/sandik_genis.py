from ortak import *
s=reset(); random.seed(7); world((.004,.004,.012),1)
W,D,H,T=1.0,.8,1.15,.022
paper=[mat('p%d'%i,c,.65,sss=.0) for i,c in enumerate(['#f4efe4','#efe8da','#e9e2f7','#d8ccf6'])]
flapm=mat('flap','#d9d0bf',.7)
gold=mat('gold','#e2b358',.22,1); viol=mat('viol','#5b3fd6',.28,coat=.6)
def zarf(loc,rot,m,seal=False):
    L,B,t=.37,.235,.010
    o=box(L,B,t,loc,m,.004,rot,2,'zarf')
    # kapak üçgeni (iki yüzde de)
    for sg in (1,-1):
        z=sg*(t/2+.0016); v=[(-L/2+.006,B/2-.004,z),(L/2-.006,B/2-.004,z),(.03,-.02,z),(-.03,-.02,z)]
        v2=[(a,b,c+sg*.0022) for a,b,c in v]
        me=bpy.data.meshes.new('f'); me.from_pydata(v+v2,[],[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]); f=link(bpy.data.objects.new('f',me),m); f.parent=o
    if seal:
        k=lathe([(0,0),(.03,0),(.034,.003),(.031,.008),(.022,.007),(0,.007)],viol,(0,-.03,t/2+.003),48); k.parent=o
    return o
# fizik: zarflar kutuya gerçekten dökülüyor
bpy.ops.rigidbody.world_add()
def rb(o,typ,shape='BOX',mass=.05):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.rigidbody.object_add(type=typ); o.rigid_body.collision_shape=shape; o.rigid_body.friction=.6; o.rigid_body.restitution=.05
    o.rigid_body.use_margin=True; o.rigid_body.collision_margin=.001
    if typ=='ACTIVE': o.rigid_body.mass=mass; o.rigid_body.angular_damping=.3
walls=[box(W,D,.2,(0,0,-.1),None,0),box(.2,D+.4,5,(-W/2-.1+T,0,2.5),None,0),box(.2,D+.4,5,(W/2+.1-T,0,2.5),None,0),box(W+.4,.2,5,(0,-D/2-.1+T,2.5),None,0),box(W+.4,.2,5,(0,D/2+.1-T,2.5),None,0)]
for w in walls: rb(w,'PASSIVE')
zs=[]
for i in range(150):
    z=zarf((random.uniform(-.24,.24),random.uniform(-.2,.2),.12+i*.045),(random.uniform(-.35,.35),random.uniform(-.35,.35),random.uniform(0,6.28)),random.choice(paper)); zs.append(z); rb(z,'ACTIVE')
s.rigidbody_world.point_cache.frame_end=330; s.rigidbody_world.substeps_per_frame=20; s.frame_end=330
for f in range(1,331): s.frame_set(f)
dg=bpy.context.evaluated_depsgraph_get(); ms=[z.evaluated_get(dg).matrix_world.copy() for z in zs]
print('üst', max(m.translation.z for m in ms))
bpy.ops.rigidbody.world_remove()
for z,m in zip(zs,ms):
    if z.rigid_body: pass
    z.matrix_world=m
    if m.translation.z>H-.08 or abs(m.translation.x)>W/2 or abs(m.translation.y)>D/2: z.hide_render=True; [setattr(c,'hide_render',True) for c in z.children]
for w in walls: bpy.data.objects.remove(w)
g=glass('g','#f3f5ff')
for a in [(T,D,H,(-W/2+T/2,0,H/2)),(T,D,H,(W/2-T/2,0,H/2)),(W-2*T-.002,T,H,(0,-D/2+T/2,H/2)),(W-2*T-.002,T,H,(0,D/2-T/2,H/2))]: box(a[0],a[1],a[2],a[3],g,.004,seg=2)
dark=mat('dark','#0c0f22',.25,.6,coat=.5)
box(W+.06,D+.06,.07,(0,0,-.035),dark,.018); box(W+.03,D+.03,.012,(0,0,.004),gold,.004)
# kapak: yarıklı, dört parça
SL,SW=.56,.05; z=H+.035; hh=.07
bw,bd=W+.07,D+.07
for a in [(bw,(bd-SW)/2,(0,-(SW+(bd-SW)/2)/2,z)),(bw,(bd-SW)/2,(0,(SW+(bd-SW)/2)/2,z)),((bw-SL)/2,SW+.002,(-(SL+(bw-SL)/2)/2,0,z)),((bw-SL)/2,SW+.002,((SL+(bw-SL)/2)/2,0,z))]: box(a[0],a[1],hh,a[2],dark,.0 if a[0]<.5 else .012)
box(W+.075,D+.075,.012,(0,0,H+.002),gold,.004) if False else None
for y in (-SW/2-.012,SW/2+.012): box(SL+.05,.018,.014,(0,y,z+hh/2+.004),gold,.005)
for x in (-SL/2-.016,SL/2+.016): box(.018,SW+.03,.014,(x,0,z+hh/2+.004),gold,.005)
for q in (-1,1): box(W+.076,.01,.012,(0,q*(D/2+.036),H+.006),gold,.004)
for q in (-1,1): box(.01,D+.076,.012,(q*(W/2+.036),0,H+.006),gold,.004)
# ön yüzde yıldız madalyon
lathe([(0,0),(.115,0),(.122,.006),(.118,.016),(.106,.018),(.104,.012),(0,.012)],gold,(0,-D/2-.001,.56),96,rot=(math.pi/2,0,0))
v=[];[v.append(((.075 if i%2==0 else .031)*math.cos(math.pi/2+i*math.pi/5),(.075 if i%2==0 else .031)*math.sin(math.pi/2+i*math.pi/5))) for i in range(10)]
me=bpy.data.meshes.new('st'); vv=[(x,y,0) for x,y in v]+[(0,0,.016)]; me.from_pydata(vv,[],[((i+1)%10,i,10) for i in range(10)]); st=link(bpy.data.objects.new('st',me),mat('stm','#ffe9b0',.5,.5,emit='#ffcf7a',es=.5)); st.location=(0,-D/2-.013,.56); st.rotation_euler=(math.pi/2,0,0)
# düşen zarf
zarf((.0,0,H+.235),(math.radians(90),math.radians(-9),math.radians(0)),paper[0],True)
# zemin
fl=mat('floor','#070913',.16,.0,coat=.4); box(30,30,.1,(0,0,-.121),fl,0)
# ışık
light('AREA',(0,.1,3.6),(0,0,.6),95,'#ffe2b0',.7)
light('AREA',(0,-3.4,3.4),(0,0,.5),90,'#fff0d8',2.2,1.0)
light('AREA',(-1.2,-4.5,.2),(0,-.4,.56),14,'#ffe0a8',1.6)
light('AREA',(-3.2,-2.2,.9),(0,0,.5),60,'#a48cff',.5,2.6)
light('AREA',(-2.6,.9,1.6),(0,0,.6),150,'#7a5cff',1.0,2.4)
light('AREA',(2.6,1.2,1.5),(0,0,.6),110,'#5a78ff',.8,2.4)
light('AREA',(1.4,-3.2,1.9),(0,0,.7),46,'#ffd9a0',1.2)
light('POINT',(0,0,.95),(0,0,0),34,'#ffb652',.2)
light('POINT',(0,.22,.35),(0,0,0),18,'#ff9f3d',.08)
# arka sis ışığı
bk=mat('bk','#000000',1,emit='#6a3fd8',es=0); 
b=box(14,.05,10,(-1.25,6,3),bk,0); nt=bk.node_tree; p=P(bk); tc=nt.nodes.new('ShaderNodeTexCoord'); gr=nt.nodes.new('ShaderNodeTexGradient'); gr.gradient_type='SPHERICAL'; mp=nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.24,1,.2); mp.inputs['Location'].default_value=(0,0,.42); mu=nt.nodes.new('ShaderNodeMath'); mu.operation='POWER'; mu.inputs[1].default_value=2.0; m2=nt.nodes.new('ShaderNodeMath'); m2.operation='MULTIPLY'; m2.inputs[1].default_value=.26
nt.links.new(tc.outputs['Object'],mp.inputs[0]); nt.links.new(mp.outputs[0],gr.inputs[0]); nt.links.new(gr.outputs[1],mu.inputs[0]); nt.links.new(mu.outputs[0],m2.inputs[0]); nt.links.new(m2.outputs[0],p.inputs['Emission Strength'])
for o in bpy.context.scene.objects:
    if o.type=='LIGHT' and abs(o.location.x)>2.5: o.visible_glossy=False
cam((1.15,-5.6,1.75),(0,0,.42),36,4,(0,-.4,.6),shift=-.02)
render('cikti/genis-sandik.png',.3,bounces=12)
