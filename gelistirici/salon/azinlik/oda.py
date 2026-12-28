import sys;sys.path.insert(0,'.')
from sahne import *
T=float(sys.argv[1]) if len(sys.argv)>1 else 1
N=int(sys.argv[2]) if len(sys.argv)>2 else 64
W,H=int(1080*T),int(1240*T)
s=sil();cam=kamera((0,-15.5,10.2),(0,-.55,1.0),62)
A,B='#ff7a2f','#22b8f0';PX,PR=2.12,1.86;UST=.4
def isiklar():
    isik(0,-6,11,700,5,'#fff1dd',(0,0,0));isik(-8,-5,6,170,3,'#ffb98a',(0,0,0));isik(8,-5,6,170,3,'#9fd8ff',(0,0,0));isik(0,1,9,160,4,'#ffffff',(0,3,2))
al=oda('#7a1230','#22040e','#ffb0a8',R=2.75,h=2.5);isiklar()
zem=kut(20,14.5,.5,0,-3,-.25,mat('#150a14',.13,.3,0,.5),0)
for x in(-PX,PX):
    bpy.ops.mesh.primitive_cylinder_add(radius=PR+.08,depth=3,location=(x,0,0),vertices=128);k=C.object;k.hide_render=True;k.hide_set(True)
    m=zem.modifiers.new('d','BOOLEAN');m.operation='DIFFERENCE';m.object=k;m.solver='EXACT'
for x,r in((-PX,A),(PX,B)):
    hal(PR+.13,.055,x,0,.02,al);hal(PR+.26,.035,x,0,.015,mat(r,.3,0,7))
    bpy.ops.mesh.primitive_cylinder_add(radius=PR+.08,depth=4,location=(x,0,-2.3),vertices=96,end_fill_type='NOTHING');bit(C.object,mat('#2a0f14',.5,.3))
    for z in(-.7,-1.5,-2.3):hal(PR+.06,.03,x,0,z,mat(r,.3,0,2.2))
C.scene.render.resolution_x=W;C.scene.render.resolution_y=H;C.view_layer.update()
def P(x,y,z):v=w2c(C.scene,cam,Vector((x,y,z)));return[round(v.x,5),round(1-v.y,5)]
J={'w':1080,'h':1240,'ust':UST}
for ad,x in(('a',-PX),('b',PX)):
    J[ad]={'delik':[P(x+math.cos(t*math.pi/24)*(PR+.08),math.sin(t*math.pi/24)*(PR+.08),0) for t in range(48)],'c':P(x,0,UST),'l':P(x-PR,0,UST),'r':P(x+PR,0,UST),'on':P(x,-PR,UST),'ar':P(x,PR,UST),'dip':P(x,0,UST-3)}
J['on']={'sol':P(-3.4,-3.4,0),'sag':P(3.4,-3.4,0),'yakin':P(0,-4.3,0),'uzak':P(0,-2.5,0)};J['boy']=[P(0,0,UST),P(0,0,UST+1.82)]
json.dump(J,open('art/yer.json','w'))
ciz('art/oda.png',W,H,N)
# platformlar
for ad,x,r in(('a',-PX,A),('b',PX,B)):
    s=sil();cam=kamera((0,-15.5,10.2),(0,-.55,1.0),62);isiklar();al=mat('#d9a758',.22,1)
    sil_(PR,4.4,x,0,UST-2.2,mat('#17101a',.2,.4,0,.6),.05,128)
    sil_(PR-.16,.04,x,0,UST+.012,mat(r,.38,0,0,.5),.01,128);hal(PR-.13,.035,x,0,UST+.015,al);hal(PR-.02,.03,x,0,UST-.12,mat(r,.3,0,6))
    ciz(f'art/plat_{ad}.png',W,H,N,True)
