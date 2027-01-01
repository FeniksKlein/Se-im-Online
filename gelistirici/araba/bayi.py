# Bayi/garaj salonu (arabalı, 1-2 kişilik) ve plaka duvarı. python3 bayi.py <model|plaka> [renk] [ölçek] [örnek]
import sys,time
b=open('bina.py').read();exec(b.split("tas=mat(")[0]);exec('def k('+b.split('def k(')[1].split('bpy.ops.mesh.primitive_plane_add')[0])
src2=open('son.py').read().split("for a in sys.argv[1:]")[0].split('\n',1)[1];exec(open('modeller.py').read());exec(src2[src2.index('def renkle'):])
a=sys.argv[1];PLK=a=='plaka';RN=[int(sys.argv[2])] if len(sys.argv)>2 and sys.argv[2]!='h' else range(1 if PLK else len(RENK[a]));OL=float(sys.argv[3]) if len(sys.argv)>3 else 1;OR=int(sys.argv[4]) if len(sys.argv)>4 else 40
dunya('#0a0e18',.35);duv=mat('duv','#3a4152',.62);pan=mat('pan','#232a3a',.5);zem=mat('zem','#15181f',.12);led=mat('led','#ffe2b8',.3,0,9);ledm=mat('ledm','#bcd2ff',.3,0,6);tav=mat('tav','#0d1018',.8);lev=mat('lev','#10141e',.35)
bpy.ops.mesh.primitive_plane_add(size=60);bpy.context.object.data.materials.append(zem)
k(0,5.2,0,24,.4,7,duv,0)
for i in range(-5,6):k(i*1.9,4.97,0,1.84,.08,5.6,pan,.02)
k(0,4.9,.02,24,.05,.05,led,0)
k(0,3.2,5.6,24,9,.3,tav,0)
for x in(-3.4,-1.1,1.2,3.5):k(x,1.2,5.52,.10,6.5,.06,ledm,0)
k(0,4.84,3.02,5.0,.10,1.05,lev,.03)                     # tabela: yazısı telefonda yazılır
for z in(2.98,4.07):k(0,4.82,z,5.0,.05,.03,led,0)
for x in(-5.5,5.5):isik(x,3.9,.25,1,.3,90,'#ffcf96',(x,5.2,4))
isik(0,4.1,5.3,6,.4,140,'#ffe2bd',(0,5.1,2.5))
if PLK:
    k(0,2.0,.95,3.5,.16,1.02,lev,.05)
    for z in(.90,1.98):k(0,1.93,z,3.56,.08,.035,led,0)
    for x in(-1.765,1.765):k(x,1.93,.9,.035,.08,1.115,led,0)
    for x in(-1.1,1.1):k(x,2.05,0,.09,.09,.95,lev,.01)
else:
    once=set(bpy.data.objects);p=AR[a];p['don']=.32;r=RENK[a];govde(p,r[0][1],r[0][2],bt=(6144,2048),gt=(6144,1100))
    L=p['L'];pz=p.get('pz',.415);bpy.context.view_layer.update();ok,l_,_,_=bpy.data.objects['govde'].ray_cast(Vector((L/2+1,0,pz)),Vector((-1,0,0)));x=l_.x+.027
    e=bpy.data.objects.new('araba',None);bpy.context.scene.collection.objects.link(e)
    for o in list(bpy.data.objects):
        if o not in once and o is not e and o.parent is None:o.parent=e
    e.rotation_euler[2]=math.radians(-60);e.location=(.62-(L/2-1.99)*.95,.7,0);bpy.context.view_layer.update()
isik(-4,-6,4.5,4,2,420,'#fff0dd',(.4,0,.6));isik(4.6,-5.5,3,3,2,300,'#cfdcff',(1,-.8,.5));isik(0,-.5,5.3,5,1.4,260,'#eef3ff',(0,.6,0));isik(1.2,-7.2,1.1,2.6,.8,60,'#ffffff',(1.1,-1.8,.5))
kamera((-.1,-11.2,1.5),(-.1,0,1.72),70,int(1080*OL),int(1350*OL))
if PLK:q=izdus([(x,1.915,z) for x,z in((-1.6,1.79),(1.6,1.79),(1.6,1.095),(-1.6,1.095))])
else:
    M=e.matrix_world;q=izdus([M@Vector((x,y,z)) for y,z in((-.26,pz+.0565),(.26,pz+.0565),(.26,pz-.0565),(-.26,pz-.0565))])
pt=lambda X,Y:dict(p=izdus([(X,Y,0)])[0],u=izdus([(X,Y,1)])[0])
print('BILGI',json.dumps(dict(model=a,plaka=q,tabela=izdus([(x,4.78,z) for x,z in((-2.4,4.0),(2.4,4.0),(2.4,3.06),(-2.4,3.06))]),bir=pt(-1.62,-1.75),iki=[pt(-1.72,-1.75),pt(-.98,-1.85)],plk=pt(-1.15,-.2),plk2=pt(0,-.4))),flush=True)
for i in RN:
    t=time.time()
    if not PLK:renkle(r[i][1],r[i][2])
    cek(f'r/bayi_{a}_{i}.png',OR);print('SUR',a,i,round(time.time()-t),flush=True)
