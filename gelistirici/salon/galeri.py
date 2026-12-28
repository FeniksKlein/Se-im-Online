# 28.12.2026 · Büyük Duvar'ın arkasındaki galeri (docs/salon/galeri.webp). Kullanım: python3 galeri.py galeri 1000 1500 64 cikti.png
# Çerçevenin içi tam 2x2 birimdir ve resmin tam ortasındadır: resim genişliği = 2 tuval, yükseklik = 3 tuval (duvar.js bu orana göre yerleştirir).
import os,sys
_k=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'sahne.py'),encoding='utf8').read()
exec(_k[:_k.index('def salon(')])
VUR='#9d86ff';ZC=1.55;Y=1.62
zem=mermer('zemin','#0c0b1a','#4b4670',.07);bpy.ops.mesh.primitive_plane_add(size=1,location=(0,-2,0));o=bpy.context.object;o.scale=(16,12,1);bit(o,zem)
lk=mat('lake','#1b1346',.36,0,.6)
kutu((0,1.95,2.6),(14,.1,6),lk,0)
for i in range(-46,47):sil((i*.1,1.9,2.6),.047,5.4,lk,v=20)
kutu((0,1.84,.1),(14,.14,.2),koyu,.02);kutu((0,1.76,.215),(14,.03,.022),altin,.005)
g=mat('serit',VUR,.5,em=5);R=1.19;n=28;zk=2.42;yy=1.76
def kemer(r,k,m,y=yy):boru([(-r,y,.23),(-r,y,1),(-r,y,1.8),(-r,y,zk-.01)]+[(r*math.cos(math.pi*(1-i/n)),y,zk+r*math.sin(math.pi*(1-i/n))) for i in range(n+1)]+[(r,y,zk-.01),(r,y,1.8),(r,y,1),(r,y,.23)],k,m)
kemer(R,.016,g);kemer(R+.06,.022,altin);kemer(R-.05,.01,altin)
for s in(-1.75,1.75,-4,4):
    sil((s,1.45,2.6),.17,5.2,koyu,v=48)
    for k in range(16):a=k*math.pi/8;sil((s+.17*math.cos(a),1.45+.17*math.sin(a),2.6),.02,5.2,altin if k%4==0 else koyu,v=10)
    sil((s,1.45,.12),.27,.24,koyu,.02);sil((s,1.45,.27),.23,.06,altin,.015);kure((s,1.17,2.6),.08,mat('ampul','#ffe2b0',.4,em=9))
# çerçeve
def cer(ic,kal,der,y,m,bev):
    d=ic+kal/2;u=2*ic+2*kal
    for s in(-1,1):kutu((0,y,ZC+s*d),(u,der,kal),m,bev);kutu((s*d,y,ZC),(kal,der,2*ic),m,bev)
cer(1.0,.018,.1,Y+.0,mat('lip','#f3d38a',.14,1),.004);cer(1.018,.02,.05,Y+.03,koyu,.003);cer(1.036,.062,.13,Y+.0,altin,.022);cer(1.052,.012,.15,Y-.0,mat('lip','#f3d38a',.14,1),.004)
for a in(-1,1):
    for b in(-1,1):kutu((a*1.067,Y-.02,ZC+b*1.067),(.1,.14,.1),altin,.02);kutu((a*1.067,Y-.1,ZC+b*1.067),(.045,.045,.045),mat('tas','#a796ff',.1,0,.8,em=.5),.008,(math.pi/4,0,math.pi/4))
kutu((0,Y+.05,ZC),(2.0,.02,2.0),mat('tuval','#ffffff',.9,em=.55),0)
# resim lambası
boru([(0,1.7,2.72),(0,1.6,2.86),(0,1.4,2.88),(0,1.3,2.82)],.012,altin);sil((0,1.28,2.8),.035,.8,altin,.01,48,(0,math.pi/2,0));sil((0,1.28,2.775),.022,.74,mat('lamba','#fff0d0',.4,em=12),0,32,(0,math.pi/2,0))
# yerde boya küpleri
PL=['#e30a17','#ff8b1f','#ffd635','#35bf5c','#27c5d9','#2f78ff','#7b46e3','#ff7db4']
def kup(x,y,z,s,i,r):kutu((x,y,z+s/2),(s,s,s),mat('b%d'%i,PL[i%8],.22,0,.7),s*.1,(0,0,r))
s=.17
for x,y,z,i,r in[(-.98,1.1,0,0,.1),(-.79,1.12,0,5,-.14),(-.89,1.1,s,2,.35),(-.62,.86,0,3,.5),(-1.02,.78,0,6,-.3),(.96,1.1,0,4,-.08),(.76,1.08,0,1,.2),(.86,1.1,s,7,-.3),(.86,1.1,2*s,0,.15),(.58,.8,0,2,-.45),(1.03,.76,0,5,.4)]:kup(x,y,z,s,i,r)
isik((0,-1.6,4.6),(0,1.6,1.4),150,'#fff1dd',1.4);isik((-2.8,-2,2.6),(-.6,1,.3),80,VUR,1.2);isik((2.8,-2,2.6),(.6,1,.3),70,'#ff9ad0',1.2);isik((0,1.3,4.6),(0,1.7,2),70,VUR,.9)
c=bpy.data.cameras.new('c');o=bpy.data.objects.new('c',c);C.objects.link(o);uz=10;o.location=(0,Y-.05-uz,1.95);o.rotation_euler=(math.pi/2,0,0);c.sensor_fit='HORIZONTAL';c.sensor_width=36;c.lens=36*uz/4;c.shift_y=(ZC-1.95)/4;S.camera=o
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=lin('#120e2a');w.node_tree.nodes['Background'].inputs[1].default_value=.5
S.render.engine='CYCLES';S.cycles.samples=SP;S.cycles.use_denoising=True;S.cycles.max_bounces=6;S.render.resolution_x=W;S.render.resolution_y=H;S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast'
S.render.filepath=A[4];bpy.ops.render.render(write_still=True)
