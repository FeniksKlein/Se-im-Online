import sys;exec(open('araba.py').read());exec(open('modeller.py').read())
sifirla();p=AR['luks'];p['don']=.32;r=RENK['luks'];once=set();o,pl,tek=govde(p,r[0][1],r[0][2],bt=(8192,2400),gt=(4096,900))
B=bpy.data.objects;pz=p.get('pz',.415);P=[q for q in B if q.type=='MESH' and q.data.materials and q.data.materials[0] and q.data.materials[0].name=='pl'][0];H=[q for q in B if q.type=='MESH' and abs(q.dimensions.y-.545)<.002 and abs(q.location.z-pz)<.01][0]
x=P.location.x
def cerceve(ad,m,w=.56,h=.153,k=.011,d=.016):
    L=[]
    for y,z,a,b in((0,h/2,w,k),(0,-h/2,w,k),(w/2,0,k,h+k),(-w/2,0,k,h+k)):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(x+.004,y,pz+z));c=bpy.context.object;c.scale=(d,a,b);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);c.data.materials.append(m);v=c.modifiers.new('b','BEVEL');v.width=.003;v.segments=3;L.append(c)
    return L
altin=mat('altin','#d9a441',.14,1);kromm=mat('kr','#e4e6e9',.08,1);beyaz=mat('bz','#f1f2f3',.35,0,0,.4);karp=mat('kp','#07070a',.22,0,0,1);led=mat('led','#ffbf5e',.3,0,22);ledb=mat('ledb','#eaf2ff',.3,0,5)
ck=cerceve('k',kromm);ca=cerceve('a',altin)
def cubuk(m,z):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x+.008,0,z));c=bpy.context.object;c.scale=(.006,.50,.0035);c.data.materials.append(m);return c
lb=cubuk(ledb,pz+.0695);la=[cubuk(led,pz+.0695),cubuk(led,pz-.0695)]
sahne();kamera((4.9,-1.75,.62),(2.50,-.03,.475),92,1280,720);bpy.context.scene.camera.data.dof.use_dof=True;bpy.context.scene.camera.data.dof.focus_distance=(Vector((4.9,-1.75,.62))-Vector((x,0,pz))).length;bpy.context.scene.camera.data.dof.aperture_fstop=4
q=izdus([(x+.006,y,z) for y,z in((-.26,pz+.0565),(.26,pz+.0565),(.26,pz-.0565),(-.26,pz-.0565))]);json.dump(q,open('yakin.json','w'))
al=isik(x+.35,0,.16,.6,.25,14,'#ffbe5e',(x,0,pz));al.visible_glossy=False;al.visible_camera=False
al2=isik(x+.1,0,.19,1.5,.3,45,'#ffb347',(x+.3,0,0));al2.visible_camera=False
for ad,pv,pm,k,a,l1,l2 in(('yok',0,None,0,0,0,0),('ozel',1,beyaz,1,0,1,0),('seckin',1,karp,0,1,0,1)):
    P.hide_render=not pv
    if pm:P.data.materials[0]=pm
    for c in ck:c.hide_render=not k
    for c in ca:c.hide_render=not a
    lb.hide_render=not l1
    for c in la+[al,al2]:c.hide_render=not l2
    cek(f'r/yakin_{ad}.png',40);print('OK',ad,flush=True)
