# Genel Kurul salonu. python3 meclis.py W H SP
import sys;W,H,SP=map(int,sys.argv[1:4]);KAT=sys.argv[4];ACI=46.5;sys.argv=['x','aksam',str(W),str(H),str(SP)]
exec(open('temel.py').read().replace("os.path.dirname(os.path.abspath(__file__))","'/home/claude/calisma'"))
random.seed(3)
MT['deri']=doku('deri',*(('#e9e9e9','#f8f8f8') if KAT=='koltuk' else ('#3a241b','#4a2f23')),.45,14,None,.08);MT['deri2']=duz('deri2','#e4e4e4' if KAT=='koltuk' else '#33201a',.5);MT['deri3']=doku('deri3','#c25218','#dd6e26',.45,14,None,.08);MT['ceviz']=doku('ceviz','#4a2c18','#6d4425',.38,5,None,.05);MT['acik']=doku('acik','#a87b4c','#bf9160',.4,6,None,.04)
MT['hali']=doku('hali','#3f1118','#54181f',.95,30,None,.1);MT['mermer']=doku('mermer','#d9d4ca','#efebe3',.25,3,None,.02);MT['siva']=duz('siva','#e9e4da',.8);MT['altin']=duz('altin','#c39a4e',.25,.9);MT['isik']=duz('isik','#ffe8c4',.4,0,9);MT['koyu']=duz('koyu','#15161a',.4);MT['kagit']=duz('kagit','#f3f1ea',.8)
# koltuklar: yarım daire, 13 sıra, 6 blok = 600
S0=3.7;SA=17;ADIM=.76;KOL=[];yay=math.radians(122);n_=[]
top=0;rs=[S0+i*ADIM for i in range(SA)];say=[r for r in rs];t=sum(rs);n_=[max(1,round(600*r/t/6)) for r in rs]
while sum(n_)*6>600:n_[n_.index(max(n_))]-=1
i_=0
while sum(n_)*6<600:n_[(i_*5+4)%SA]+=1;i_+=1
def Z(k):return .02+k*.155
ara=.62
def yerles(k,b,j):
    r=rs[k];blokA=yay/6;pay=ara/r;a0=-yay/2+b*blokA+pay/2;w=(blokA-pay);return a0+(j+.5)*w/n_[k],r,w/n_[k]
halka('hali',0,0,-.05,.0,3.2,.05,96)
for k in range(SA):
    r=rs[k];halka('hali',0,0,-.3,r-.42 if k else 3.0,r-.42+ADIM+.02,Z(k)+.3,180)
halka('hali',0,0,-.3,rs[-1]+.32,rs[-1]+1.5,Z(SA)+.3,180);halka('ceviz',0,0,-.3,rs[-1]+1.5,rs[-1]+1.62,Z(SA)+1.1,180);halka('altin',0,0,Z(SA)+.8,rs[-1]+1.48,rs[-1]+1.64,.04,180)
for i in range(34):
    q=-1.25+i*2.5/33;nokta(0,0,0,0)
def kb(m,a,r,dr,da,z,sx,sy,sz):   # koltuk ekseninde kutu: dr dışa, da yana
    x=(r+dr)*math.sin(a)+da*math.cos(a);y=-(r+dr)*math.cos(a)+da*math.sin(a);box(m,x,y,z,sx,sy,sz,a)
for k in range(SA):
    for b in range(6):
        for j in range(n_[k]):
            a,r,da=yerles(k,b,j);z=Z(k);g=min(.6,r*da*.9)
            kb('deri',a,r,.1,0,z+.2,g,.36,.12);kb('deri',a,r,.28,0,z+.24,g,.1,.5);kb('deri2',a,r,.34,0,z+.26,g*.94,.03,.46)
            for s in(-1,1):kb('ceviz',a,r,.1,s*g*.5,z+.3,.035,.34,.05)
            kb('koyu',a,r,.1,0,z,.08,.08,.2)
            kb('koyu',a,r,-.19,g*.2,z+.435,.1,.07,.012);sil('metal',(r-.19)*math.sin(a)-g*.2*math.cos(a),-(r-.19)*math.cos(a)-g*.2*math.sin(a),z+.43,.004,.13,5)
            if R()<.35:kb('kagit',a,r,-.17,-g*.05,z+.433,.12,.09,.004)
            KOL.append((k,b,j,a,r,z))
        # sıra masası (kavisli parçalar)
        a0,_,_=yerles(k,b,0);a1,_,_=yerles(k,b,n_[k]-1);dd=yerles(k,b,0)[2]/2;q0,q1=a0-dd,a1+dd;m=max(6,int((q1-q0)*rs[k]/.3))
        for i in range(m):
            q=q0+(i+.5)*(q1-q0)/m;u=(q1-q0)/m*(rs[k]-.18)*1.03;kb('acik',q,rs[k],-.22,0,Z(k)+.4,u,.17,.03);kb('ceviz',q,rs[k],-.3,0,Z(k),u,.03,.4)
# divan: başkanlık kürsüsü (üç kademe) ve hitabet kürsüsü
def yayk(m,y0,r,a,z,d,h,n=26):
    for i in range(n):
        q=-a/2+(i+.5)*a/n;x=r*math.sin(q);y=y0-r*math.cos(q);box(m,x,y,z,a/n*r*1.05,d,h,q)
box('mermer',0,3.0,-.02,9.4,4.6,.3);box('hali',0,2.9,.28,9.0,4.2,.02);box('mermer',0,3.5,.28,6.6,2.9,.5);box('hali',0,3.6,.78,6.3,2.7,.02);box('mermer',0,4.2,.78,4.4,1.7,.45)
yayk('ceviz',5.2,3.9,1.0,.3,.1,.72);yayk('acik',5.2,3.85,1.02,1.0,.36,.04)
yayk('ceviz',6.6,3.9,.86,.8,.1,.85);yayk('acik',6.6,3.85,.88,1.65,.38,.04);yayk('altin',6.6,3.965,.86,1.5,.01,.02)
box('ceviz',0,3.62,1.23,2.6,.12,1.0);box('acik',0,3.7,2.23,2.8,.5,.05);box('altin',0,3.55,1.3,2.4,.01,.03)
for q in(-.8,0,.8):box('deri3',q,4.35,1.5,.55,.14,1.5 if q==0 else 1.2);box('altin',q,4.27,2.92 if q==0 else 2.62,.56,.02,.03)
box('ceviz',0,.72,.0,1.05,.6,1.02);box('acik',0,.7,1.02,1.2,.7,.05);box('altin',0,.41,.2,.8,.01,.6) if 0 else None;box('altin',0,.412,.86,.9,.01,.02);sil('metal',-.12,.72,1.07,.008,.3,6);sil('metal',.12,.72,1.07,.008,.3,6);box('kagit',0,.6,1.072,.3,.2,.006)
# duvar
box('mermer',0,6.6,-.3,40,.3,7.9);box('altin',0,6.44,7.55,40,.05,.05);
for i in range(27):
    x=-13+i
    if abs(x)>3.7:box('acik',x,6.4,.3,.62,.12,6.6);box('ceviz',x+.5,6.42,.3,.3,.06,6.6)
box('ceviz',0,6.38,.3,7.2,.14,6.6);
for i in range(24):box('acik',-3.4+i*.296,6.3,1.2,.1,.05,4.0)
box('siva',0,6.3,5.75,13.4,.24,1.4);box('altin',0,6.17,5.73,13.4,.03,.05);box('altin',0,6.17,7.15,13.4,.03,.05)
def yazi(t,x,y,z,b,m):
    cu=bpy.data.curves.new('y','FONT');cu.body=t;cu.size=b;cu.extrude=.03;cu.align_x='CENTER';cu.font=bpy.data.fonts.load('/usr/share/fonts/opentype/inter/InterDisplay-Bold.otf');cu.space_character=1.05;o=bpy.data.objects.new('y',cu);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=(math.pi/2,0,0);cu.materials.append(MT[m])
yazi('EGEMENLİK KAYITSIZ ŞARTSIZ MİLLETİNDİR',0,6.2,6.2,.5,'altin')
# bayraklar: dökümlü kumaş
def sancak(x,y,z):
    sil('altin',x,y,z,.03,3.1,12);sil('altin',x,y,z+3.1,.06,.1,12,.01);sil('ceviz',x,y,z,.2,.08,20)
    for i in range(16):t=i/16;box('kirmizi',x+(t-.5)*.62,y-.08-.05*math.sin(i*1.5),z+.95-.25*abs(t-.5),.045,.05,2.05+.25*abs(t-.5))
    q=[(.15*math.cos(i*math.tau/28),.15*math.sin(i*math.tau/28)) for i in range(28)];dik('bezb',q,x-.05,y-.175,z+2.05,.01);dik('kirmizi',[(a*.8+.036,b*.8) for a,b in q],x-.05,y-.186,z+2.05,.012)
    s=[((.075 if i%2==0 else .03)*math.cos(math.pi+i*math.pi/5),(.075 if i%2==0 else .03)*math.sin(math.pi+i*math.pi/5)) for i in range(10)];dik('bezb',s,x+.17,y-.186,z+2.05,.012)
sancak(-2.55,5.2,1.23);sancak(2.55,5.2,1.23)
# yan ekranlar (gövde; görüntüyü sayfa çizer)
for s in(-1,1):box('koyu',s*6.6,6.2,2.6,4.2,.12,2.5);box('altin',s*6.6,6.18,2.55,4.3,.1,.04)
for m,(v,f) in V.items():
    me=bpy.data.meshes.new(m);me.from_pydata(v,[],f);me.materials.append(MT[m]);C.objects.link(bpy.data.objects.new(m,me))
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.9,.85,.78,1);w.node_tree.nodes['Background'].inputs[1].default_value=.16
def alan(x,y,z,sx,sy,g,c,hd=None):
    a=bpy.data.lights.new('a','AREA');a.shape='RECTANGLE';a.size=sx;a.size_y=sy;a.energy=g;a.color=lin(c)[:3];o=bpy.data.objects.new('a',a);C.objects.link(o);o.location=(x,y,z)
    if hd:o.rotation_euler=(Vector(hd)-Vector((x,y,z))).to_track_quat('-Z','Y').to_euler()
alan(0,-6,13,15,12,1500,'#ffe2be');alan(0,-1.5,9.5,3,2,520,'#fff0dc',(0,5,1.5));alan(0,-3,11,3,3,900,'#fff0dc',(0,3.2,1));alan(-7,-1,9.3,2,2,420,'#ffe0b8',(-6,6.3,4));alan(7,-1,9.3,2,2,420,'#ffe0b8',(6,6.3,4))
cd=bpy.data.cameras.new('k');k=bpy.data.objects.new('k',cd);C.objects.link(k);S.camera=k
k.location=(0,-28,30);k.rotation_euler=(Vector((0,-5.2,1.5))-Vector(k.location)).to_track_quat('-Z','Y').to_euler();cd.sensor_fit='HORIZONTAL';cd.angle=math.radians(ACI)
S.render.resolution_x=W;S.render.resolution_y=H
bpy.data.objects.remove([o for o in bpy.data.objects if o.name=='siva'][0]) if 0 else None
S.render.film_transparent=True;S.render.engine='CYCLES';cy=S.cycles;cy.samples=SP;cy.use_adaptive_sampling=True;cy.adaptive_threshold=.03;cy.use_denoising=True;cy.denoiser='OPENIMAGEDENOISE';cy.max_bounces=6;cy.diffuse_bounces=4;cy.sample_clamp_indirect=3
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=.2
bpy.context.view_layer.update()

def pr(x,y,z):p=w2c(S,k,Vector((x,y,z)));return p.x,1-p.y
T0=pr(0,6.4,7.62)[1]-.004;q=rs[-1]+1.6;T1=pr(0,-q,Z(SA)+.9)[1]+.012
S.render.use_border=True;S.render.use_crop_to_border=True;S.render.border_min_x=0;S.render.border_max_x=1;S.render.border_max_y=1-T0;S.render.border_min_y=1-T1
f=lambda x,y,z:(lambda p:[round(p[0],5),round((p[1]-T0)/(T1-T0),5)])(pr(x,y,z))
# izdüşüm matrisi: (X,Y,Z,1) -> (x,y,w), x ve y kırpılmış resmin 0..1 payı
import numpy as np
P=np.array(k.calc_matrix_camera(bpy.context.evaluated_depsgraph_get(),x=W,y=H))@np.array(k.matrix_world.inverted())
A=np.array([[.5,0,0,.5],[0,-.5/(T1-T0),0,(.5-T0)/(T1-T0)],[0,0,0,1]])@P
t=A@np.array([1,-5,2,1]);print('denet',t[:2]/t[2],f(1,-5,2))
json.dump(dict(m=[float('%.6g'%v) for v in A.flatten()],n=n_,s0=S0,adim=ADIM,yay=yay,ara=ara,oran=(T1-T0)*H/W,e=[f(x,6.13,z) for x,z in((-8.6,5.02),(-4.6,5.02),(-4.6,2.68),(-8.6,2.68),(4.6,5.02),(8.6,5.02),(8.6,2.68),(4.6,2.68))],kursu=f(0,.7,1.5),divan=f(0,4.3,2.6)),open('salon_geo.json','w'))
if KAT=='koltuk':
    for o in bpy.data.objects:
        if o.type in('MESH','FONT') and o.name not in('deri','deri2'):o.is_holdout=True
S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA';S.render.filepath=f'/home/claude/calisma/salon_{KAT}_{W}.png';bpy.ops.render.render(write_still=True)
