import sys;sys.path.insert(0,'.')
from sahne import *
T=float(sys.argv[1]);N=int(sys.argv[2])
R=['#8d6bff','#ffc83d','#34c98a','#ff6f9c','#4aa8ff','#ff8a3c']
# figürler
for i,r in enumerate(R+['#e3203a']):
    s=sil();me=i==6
    c=kamera((0,-15.5*.6,.95+9.3*.6),(0,0,1.06 if me else .95),50);c.data.type='ORTHO';c.data.ortho_scale=1.5
    isik(-3,-5,7,620,3,'#fff1dd',(0,0,.8));isik(4,-3,3,170,3,'#bfe0ff',(0,0,.8));isik(0,4,5,160,3,'#ffffff',(0,0,1));kisi(0,0,0,1,r,me)
    ciz(f'art/k{i}.png',int(300*T),int(500*T),N,True)
# salon kartı
s=sil();kamera((0,-13.2,4.1),(0,0,2.45),61);al=oda('#8a1330','#22040e','#ffd2c4',R=2.75,h=3.9,y=3)
isik(0,-6,9,680,5,'#fff1dd',(0,0,1.5));isik(-7,-5,5,150,3,'#ffc59a',(0,0,1));isik(7,-5,5,150,3,'#a9d8ff',(0,0,1));isik(0,1,9.5,120,4,'#ffffff',(0,2.6,2))
kut(24,20,.5,0,-4,-.25,mat('#14090f',.1,.3,0,.5),0)
mer=mat('#1b1420',.14,.3,0,.7)
sil_(2.95,.55,0,-.4,.3,mer,.08,128);hal(2.99,.05,0,-.4,.5,al);hal(3.03,.055,0,-.4,.12,mat('#ffd2c4',.3,0,6));sil_(2.7,.05,0,-.4,.6,mat('#2b1a26',.12,.3,0,.6),.01,128)
def platform(x,h,r,a):
    sil_(1.17,h,x,-.35,.6+h/2,mat(r,.33,0,0,.5),.06,96);hal(1.18,.04,x,-.35,.6+h-.1,al);hal(1.18,.04,x,-.35,.72,al);return .6+h
hA=platform(-1.33,1.55,'#22b8f0',0);hB=platform(1.33,.45,'#ff7a2f',0)
kisi(-1.33,-.4,hA,1.02,'#e3203a',True,al,.15)
random.seed(3)
for j,(x,y,q) in enumerate([(-.62,-.62,.66),(.02,-.95,.66),(.64,-.6,.66),(-.36,-.02,.66),(.34,.02,.66),(0,.55,.66),(-.72,.35,.66),(.74,.38,.66)]):kisi(1.33+x*.98,-.35+y*.9,hB,q*.88,R[[0,1,2,3,4,1,2,0][j]],bak=random.uniform(-.5,.4))
fo=bpy.data.fonts.load('art/k.otf')
def tabela(t,x,z,zem,yazi,kuy):
    kut(1.75,.16,.82,x,-.1,z,mat(zem,.35,0,0,.4),.07)
    bpy.ops.mesh.primitive_cone_add(vertices=3,radius1=.22,radius2=.0,depth=.42,location=(x+kuy,-.1,z-.55),rotation=(math.pi,0,0));C.object.scale=(1,.35,1);bit(C.object,mat(zem,.35),0,False)
    c=bpy.data.curves.new('t','FONT');c.body=t;c.font=fo;c.size=.62;c.align_x='CENTER';c.align_y='CENTER';c.extrude=.02;o=bpy.data.objects.new('t',c);C.collection.objects.link(o);o.location=(x,-.21,z-.02);o.rotation_euler=(math.pi/2,0,0);c.materials.append(mat(yazi,.4))
tabela('Kahve',-1.38,4.85,'#f7f2ee','#12384a',.1);tabela('Çay',1.38,3.35,'#ffd9a6','#6b2408',-.1)
ciz('art/azinlik.png',int(936*T),int(1152*T),N)
