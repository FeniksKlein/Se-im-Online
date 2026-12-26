from ortak import *
s=reset(); random.seed(2); world((.012,.012,.02),1)
wd=wood('w','#2a1208','#7a4120',.8,.28,.5); wd2=wood('w2','#1f0d06','#5b2c14',.9,.35,.3,'Z'); lea=mat('lea','#a3201c',.38,coat=.25); gold=mat('g','#e0b055',.22,1); car=mat('car','#1b1440',.95); st=mat('ste','#23180f',.6)
gold2=mat('g2','#e8b95c',.42,.8,emit='#e8a84a',es=.35); ivory=mat('iv','#e9e2d4',.5); warm=mat('warm','#000000',1,emit='#ffc27a',es=9); halka=mat('halka','#000000',1,emit='#ffc27a',es=2.2); viol=mat('vio','#000000',1,emit='#7a5cff',es=7)
def arc(r0,r1,z0,z1,a0,a1,m,n=None,name='arc'):
    n=n or max(6,int(abs(a1-a0)*r1/.12)); v=[];f=[]
    for i in range(n+1):
        a=a0+(a1-a0)*i/n; c,ss=math.sin(a),-math.cos(a)
        for r,z in((r0,z0),(r1,z0),(r1,z1),(r0,z1)): v.append((r*c,r*ss,z))
    for i in range(n):
        for k in range(4): f.append((i*4+k,i*4+(k+1)%4,(i+1)*4+(k+1)%4,(i+1)*4+k))
    f+= [(3,2,1,0),(n*4,n*4+1,n*4+2,n*4+3)]
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],f); me.validate(); o=link(bpy.data.objects.new(name,me),m)
    b=o.modifiers.new('b','BEVEL'); b.width=.012; b.segments=2; b.limit_method='ANGLE'; b.angle_limit=.9; smooth(o); return o
# koltuk
bpy.ops.object.select_all(action='DESELECT'); ps=[box(.5,.46,.12,(0,0,.42),lea,.045),box(.52,.12,.86,(0,-.25,.86),lea,.05,(math.radians(8),0,0)),box(.07,.42,.07,(-.27,0,.62),wd,.02),box(.07,.42,.07,(.27,0,.62),wd,.02),box(.12,.12,.36,(0,0,.18),gold,.02)]
dg=bpy.context.evaluated_depsgraph_get(); seat=bpy.data.collections.new('seat')
for p in ps: bpy.context.scene.collection.objects.unlink(p); seat.objects.link(p)
R0,DR,DZ=3.6,1.02,.27; rows=9; secs=[(-1.28,-.70),(-.62,-.06),(.06,.62),(.70,1.28)]
for i in range(rows):
    r=R0+i*DR; z=i*DZ
    arc(r-.42,r+DR-.42,-.3,z,-1.42,1.42,car)
    arc(r-.42,r-.395,z-.03,z+.004,-1.42,1.42,warm if i%1==0 else gold)
    for a0,a1 in secs:
        g=.03*R0/r
        arc(r-.30,r-.25,z,z+.74,a0+g,a1-g,wd); arc(r-.33,r+.12,z+.72,z+.765,a0+g,a1-g,wd)
        arc(r-.335,r-.325,z+.70,z+.73,a0+g,a1-g,gold)
        n=int((a1-a0-2*g)*r/.72)
        for k in range(n):
            a=a0+g+(a1-a0-2*g)*(k+.5)/n; o=bpy.data.objects.new('s',None); o.instance_type='COLLECTION'; o.instance_collection=seat; bpy.context.scene.collection.objects.link(o)
            o.location=((r+.4)*math.sin(a),-(r+.4)*math.cos(a),z); o.rotation_euler=(0,0,a+random.uniform(-.05,.05))
            if random.random()<.4: box(.21,.29,.004,((r-.1)*math.sin(a),-(r-.1)*math.cos(a),z+.768),ivory,0,(0,0,a+random.uniform(-.2,.2)))
# zemin ve kürsü
lathe([(0,0),(3.3,0)],mat('fl','#120d2c',.25,coat=.3),(0,0,.0),96)
lathe([(1.0,.006),(1.04,.006)],gold,n=96); lathe([(1.5,.006),(1.53,.006)],gold,n=96)
box(9.5,2.2,.5,(0,3.3,.25),wd,.03); box(7.2,1.5,.5,(0,3.9,.75),wd,.03)
box(6.2,.12,1.0,(0,2.75,1.0),wd2,.02); box(6.4,.6,.06,(0,2.95,1.5),wd,.02); box(6.25,.02,.03,(0,2.68,1.42),gold,.004); box(6.25,.02,.03,(0,2.68,.62),gold,.004)
box(3.4,.12,1.0,(0,3.55,1.5),wd2,.02); box(3.6,.6,.06,(0,3.75,2.03),wd,.02); box(3.45,.02,.03,(0,3.48,1.94),gold,.004)
for x in(-1.0,0,1.0):
    box(.62,.14,1.0+(x==0)*.35,(x,4.35,2.1+(x==0)*.17),lea,.06)
# arka duvar: ceviz çıtalar + ışık bandı + altın yarım daire amblem
for i in range(-46,47):
    a=i*.0305; r=9.2; box(.2,.12,8.5,(r*math.sin(a),r*math.cos(a)-3.6,4.2),wd2,.02,(0,0,-a),1)
arc_w=lathe([(9.42,0),(9.42,9)],mat('bw','#0b0714',.7),(0,-3.6,0),128)
import bmesh
bm=bmesh.new(); bm.from_mesh(arc_w.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_center_median().y<.5],context='FACES'); bm.to_mesh(arc_w.data); bm.free()
for i in(0,):
    v=[]
for R,n in((.62,11),(.84,15),(1.06,19),(1.28,23)):
    for k in range(n):
        a=math.pi*(k+.5)/n; lathe([(0,-.03),(.055,-.02),(.07,0),(.055,.02),(0,.03)],gold2,(R*math.cos(a),5.38,4.35+R*math.sin(a)),24,rot=(math.pi/2,0,0))
v=[((.3 if i%2==0 else .125)*math.cos(math.pi/2+i*math.pi/5),(.3 if i%2==0 else .125)*math.sin(math.pi/2+i*math.pi/5),0) for i in range(10)]+[(0,0,.07)]
me=bpy.data.meshes.new('st'); me.from_pydata(v,[],[((i+1)%10,i,10) for i in range(10)]); q=link(bpy.data.objects.new('st',me),gold2); q.location=(0,5.36,4.52); q.rotation_euler=(math.pi/2,0,0)
# tavan halkaları
for r,z in((1.8,8.3),(3.6,8.6),(5.6,8.9),(7.8,9.2)): lathe([(r,0),(r+.14,0),(r+.14,.05),(r,.05),(r,0)],halka,(0,-1,z),128)
lathe([(0,9.6),(16,9.6)],mat('tv','#150d1c',.8),(0,-1,0),64)
# ortada sandık
lathe([(0,0),(.52,0),(.55,.02),(.55,.10),(.5,.12),(.42,.12),(.42,.86),(.48,.88),(.5,.92),(.5,.96),(0,.96)],wd,(0,0,0),96); lathe([(.505,.89),(.52,.9),(.52,.93),(.505,.94)],gold,n=96)
e=logo3d(); e.location=(0,0,.96); e.scale=(1.9,)*3; e.rotation_euler=(0,0,math.radians(-12))
light('SPOT',(0,-.3,9),(0,0,.8),3400,'#ffe6bd',.25,spot=15,blend=.6)
light('AREA',(0,-1,8.2),(0,-1,0),420,'#ffd4a0',7); light('AREA',(0,-3.5,8.0),(0,5.4,3.6),760,'#ffcf98',3); light('AREA',(-9,-3,6),(0,-3,1),420,'#6f58ff',3); light('AREA',(9,-3,6),(0,-3,1),420,'#6f58ff',3)
# ışık huzmesi
co=lathe([(1.15,0.02),(.25,8.8)],None,n=48); vm=bpy.data.materials.new('v'); 
try: vm.use_nodes=True
except Exception: pass
nt=vm.node_tree; nt.nodes.clear(); o_=nt.nodes.new('ShaderNodeOutputMaterial'); em=nt.nodes.new('ShaderNodeEmission'); tr=nt.nodes.new('ShaderNodeBsdfTransparent'); ad=nt.nodes.new('ShaderNodeAddShader'); lw=nt.nodes.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.5; mu=nt.nodes.new('ShaderNodeMath'); mu.operation='SUBTRACT'; mu.inputs[0].default_value=1; p2=nt.nodes.new('ShaderNodeMath'); p2.operation='POWER'; p2.inputs[1].default_value=2.5; m3=nt.nodes.new('ShaderNodeMath'); m3.operation='MULTIPLY'; m3.inputs[1].default_value=.045
em.inputs[0].default_value=(1,.8,.5,1); L=nt.links.new; L(lw.outputs['Facing'],mu.inputs[1]); L(mu.outputs[0],p2.inputs[0]); L(p2.outputs[0],m3.inputs[0]); L(m3.outputs[0],em.inputs[1]); L(em.outputs[0],ad.inputs[0]); L(tr.outputs[0],ad.inputs[1]); L(ad.outputs[0],o_.inputs[0]); co.data.materials.append(vm); co.visible_shadow=False; co.visible_diffuse=False
cam((0,-13.6,6.7),(0,1.2,1.75),46,None,shift=-.055)
render('cikti/genis-meclis.png',.1)
