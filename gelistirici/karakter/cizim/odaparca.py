"""Makam odasi parcalari: ayni kamera/isik; her esya kendi saydam katmani (golgesiyle). python3 odaparca.py [ad..]"""
import sahneler as SH
from sahneler import *
YO='/home/claude/kisi/odap/'; os.makedirs(YO,exist_ok=True); SP_=int(os.environ.get('SP','40')); TM='/tmp/_od%d'%os.getpid()
def C1(): return ahsap('c1',(70,40,23),(142,90,54))
def C2(): return ahsap('c2',(44,25,15),(98,58,34))
def PR(): return mal('pir',(206,170,100),.28,1.)
def isikla():
    h=(0,0,1.4); isik('ana',(-1.9,-2.6,2.7),h,85,1.2,(1,.93,.85)); isik('dol',(2.4,-2.2,2.),h,38,2.,(.90,.94,1)); isik('pen',(1.5,2.6,2.3),(-.6,-.5,1.),75,1.1,(.92,.96,1)); isik('tv',(0,1.2,2.95),(0,1.9,0),70,2.2,(1,.90,.78)); dunya((.55,.53,.50),.24); kamera((.55,-5.2,1.55),(0,0,1.36),96,3.)
# ------------------------------------------------ oda kabugu
def kabuk(tip='krem',zemin='parke'):
    D_={'krem':((214,206,190),C1,C2),'lacivert':((38,50,86),lambda:mal('lb',(232,230,224),.45,0,.1),lambda:mal('lb2',(216,214,208),.45,0,.1)),'zumrut':((34,74,62),C2,lambda:ahsap('c3',(26,15,9),(62,36,20))),'ceviz':(None,C1,C2),'bordo':((104,30,42),C2,lambda:ahsap('c3',(26,15,9),(62,36,20))),'antrasit':((74,79,90),C1,C2),'mermer':(None,lambda:mermer('dm',(240,238,233),(150,146,142),1.2),C1)}[tip]; c1,c2=D_[1](),D_[2]()
    duzlem(10,10,(0,1,0),(0,0,0),ahsap('prk',(84,54,34),(150,104,68),1.2,.22,'X',.5)); 
    if D_[0]: duzlem(9,4,(0,3.2,2),(math.pi/2,0,0),mal('dvr',D_[0],.9))
    else:
        duzlem(9,4,(0,3.2,2),(math.pi/2,0,0),c2)
        for x in np.arange(-3.6,3.7,.9): kutu((.82,.04,1.62),(x,3.17,2.12),c1,.012); kutu((.60,.02,1.34),(x,3.14,2.12),c2,.014)
    for x in np.arange(-3.6,3.7,.9): kutu((.82,.04,1.1),(x,3.17,.62),c1,.012); kutu((.60,.02,.82),(x,3.14,.62),c2,.014)
    kutu((9,.07,.06),(0,3.15,1.20),c2,.012); kutu((9,.08,.14),(0,3.15,.07),c2,.012); kutu((9,.10,.12),(0,3.14,3.0),c2,.02)
    y_,x_=np.mgrid[0:400,0:300]; g=np.zeros((400,300,3)); t_=y_/400; g[...,0]=170+60*t_; g[...,1]=205+30*t_; g[...,2]=240-10*t_; u=(np.sin(x_/300*9)*14+np.sin(x_/300*23+1)*6+255)<y_; g[u]=(116,140,110); u2=(np.sin(x_/300*6+2)*18+312)<y_; g[u2]=(82,112,80); duzlem(1.3,1.75,(1.55,3.16,1.95),(math.pi/2,0,0),resimli('pen',g.astype(np.uint8),2.6)); bz=mal('pb',(240,238,232),.4)
    for a in((-.66,.07,1.86),(.66,.07,1.86),(0,.04,1.80)): kutu((a[1],.06,a[2]),(1.55+a[0],3.12,1.95),bz,.008)
    for z in(1.04,2.86): kutu((1.42,.06,.07),(1.55,3.12,z),bz,.008)
# ------------------------------------------------ esyalar
def perde(rk):
    pr=mal('per',rk,.7,sheen=.6)
    for sx in(-1,1):
        v=[];f=[]
        for i in range(60):
            u=i/59
            for j in range(14): w=j/13; v.append((1.55+sx*(.58+u*.44),2.98+.045*math.sin(u*32)*(.7+.3*w),3.0-w*2.93))
        for i in range(59):
            for j in range(13): a=i*14+j; f.append((a,a+1,a+15,a+14))
        me=bpy.data.meshes.new('pr'); me.from_pydata(v,[],f); o=bpy.data.objects.new('pr',me); bpy.context.scene.collection.objects.link(o); ekle(o,pr,1)
    boru([(.45,2.97,3.0),(2.65,2.97,3.0)],.014,PR(),False,'POLY')
def kitaplar(kx,gen,y,ys,zs,r_,m_ek=None):
    P=PR()
    for z in zs:
        x=kx-gen/2
        while x<kx+gen/2-.06:
            w=r_.uniform(.028,.062); h_=r_.uniform(.25,.36); c_=[(96,26,30),(28,44,78),(36,70,54),(150,112,60),(60,44,36),(196,186,168)][r_.randint(6)]
            if r_.rand()<.90: kutu((w-.003,.20,h_),(x+w/2,y,z+h_/2+.01),mal('kt',c_,.6),.003,(0,r_.uniform(-.03,.03),0)); kutu((w-.002,.004,.012),(x+w/2,y-.103,z+h_*.8),P,0)
            x+=w+(.10 if r_.rand()<.06 else 0)
def kitaplik():
    c1,c2=C1(),C2(); kx=-1.35; kutu((1.7,.34,2.55),(kx,3.0,1.28),c2,.012); Z=[.26+i*.48 for i in range(5)]
    for z in Z: kutu((1.56,.04,.42),(kx,2.835,z+.21),mal('ic',(28,17,11),.8),0); kutu((1.62,.30,.035),(kx,2.86,z-.01),c1,.006)
    kitaplar(kx,1.46,2.80,0,Z,R(6))
def vitrin():
    c2=mal('lak',(24,24,28),.25,0,.7); P=PR(); kx=-1.30; kutu((1.6,.06,2.45),(kx,3.10,1.24),mal('arka',(66,54,44),.6),.004); r_=R(9)
    for x in(-.78,.78): kutu((.05,.36,2.5),(kx+x,2.95,1.25),c2,.006)
    kutu((1.62,.36,.06),(kx,2.95,2.50),c2,.006); kutu((1.62,.36,.44),(kx,2.95,.22),c2,.008)
    for i,z in enumerate((.95,1.42,1.90)): kutu((1.52,.30,.02),(kx,2.96,z),mal('cm',(200,216,222),.05,0,.6),.002); isik('v%d'%i,(kx,2.80,z+.42),(kx,2.95,z),2.6,.5,(1,.86,.62))
    kutu((1.5,.012,.012),(kx,2.80,2.45),isikli('led',(255,214,150),6),.001)
    def kupa(x,z,s): silindir(.05*s,.03,(x,2.94,z+.015),c2,48,.003); silindir(.012*s,.09*s,(x,2.94,z+.03+.045*s),P,32); bpy.ops.mesh.primitive_uv_sphere_add(radius=.062*s,location=(x,2.94,z+.03+.14*s)); o=bpy.context.object; o.scale=(1,1,1.15); ekle(o,P); [boru([(x+q*.055*s,2.94,z+.03+.17*s),(x+q*.105*s,2.94,z+.03+.15*s),(x+q*.05*s,2.94,z+.03+.10*s)],.006*s,P) for q in(-1,1)]
    kupa(kx-.48,.46,1.2); kupa(kx+.42,1.43,1.05); kupa(kx-.30,1.91,.95)
    kitaplar(kx+.18,.80,2.95,0,[.45],r_); kitaplar(kx-.30,.62,2.95,0,[.96],r_)
    for x,rk in((kx+.40,(150,40,46)),(kx+.55,(40,66,110)),(kx+.22,(196,170,120))): bpy.ops.mesh.primitive_uv_sphere_add(radius=.055,location=(x,2.94,1.02)); o=bpy.context.object; o.scale=(1,1,1.3); ekle(o,mal('vz',rk,.15,0,.9)); silindir(.028,.09,(x,2.94,1.11),mal('vz2',rk,.15,0,.9),40,.004)
    for i in range(3): kutu((.17,.02,.23),(kx-.05+i*.25,3.0,2.05),P,.003,(-.12,0,0)); kutu((.135,.012,.19),(kx-.05+i*.25,2.985,2.05),mal('bl%d'%i,[(236,232,222),(222,214,196),(230,226,216)][i],.6),0,(-.12,0,0))
def cerceve(w,h,x,z,arr,rk=None,g=.0):
    P=PR() if rk is None else mal('cr',rk,.35,0,.4); kutu((w+.10,.05,h+.10),(x,3.15,z),P,.014); kutu((w+.03,.02,h+.03),(x,3.12,z),mal('pp',(236,232,222),.8),.002)
    bm=bpy.data.materials.new('res'); t_,b_=dugum(bm); ti=t_.nodes.new('ShaderNodeTexImage'); ti.image=imaj('rs',arr); t_.links.new(ti.outputs[0],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.55; duzlem(w-.04,h-.04,(x,3.105,z),(math.pi/2,0,0),bm)
def _tuv(im,gu=10):
    a=np.array(im).astype(np.float32); r=np.random.RandomState(3); a+=cv2.resize(r.randn(a.shape[0]//2,a.shape[1]//3,1).astype(np.float32),(a.shape[1],a.shape[0]))[...,None]*gu*.6; f=cv2.bilateralFilter(a.clip(0,255).astype(np.uint8),9,60,7); return f
def tablo_deniz():
    H,W=700,1100; y,x=np.mgrid[0:H,0:W].astype(np.float32); a=np.zeros((H,W,3),np.float32); t=(y/H)[...,None]; a[:]=np.array([246,190,120])*(1-t*1.4).clip(0,1)+np.array([120,96,132])*(t*1.4).clip(0,1); a[...,:]+=np.exp(-(((x-760)/70)**2+((y-235)/70)**2))[...,None]*np.array([60,60,50]); r=np.random.RandomState(1)
    for h0,am,rk in((330,46,(118,92,120)),(362,34,(84,70,104))): k=h0+am*np.sin(x/210+h0)+am*.4*np.sin(x/77); a[y>k]=rk
    d=y>400; dl=cv2.GaussianBlur(r.randn(H,W).astype(np.float32),(0,0),sigmaX=26,sigmaY=2.0); dl/=dl.std(); a[d]=(np.array([64,84,120])+dl[...,None]*16+np.exp(-((x-760)/90)**2)[...,None]*np.array([110,72,30])*(dl[...,None]>.2))[d]
    im=Image.fromarray(a.clip(0,255).astype(np.uint8)); from PIL import ImageDraw; q=ImageDraw.Draw(im); q.polygon([(300,470),(430,470),(410,500),(318,500)],fill=(56,38,34)); q.polygon([(362,466),(362,300),(440,462)],fill=(238,226,204)); q.polygon([(356,466),(356,330),(300,462)],fill=(222,206,182)); cerceve(1.30,.82,-1.25,2.0,_tuv(im))
def tablo_bozkir():
    H,W=700,1100; y,x=np.mgrid[0:H,0:W].astype(np.float32); t=(y/H)[...,None]; a=np.array([150,186,214])*(1-t*1.6).clip(0,1)+np.array([238,220,180])*(t*1.6).clip(0,1); r=np.random.RandomState(5)
    for h0,am,p,rk in((300,60,260,(140,132,150)),(380,30,190,(176,150,96)),(450,40,310,(206,166,78)),(560,34,240,(150,118,52))): k=h0+am*np.sin(x/p+h0*.7)+am*.3*np.sin(x/60+h0); m=y>k; g=cv2.GaussianBlur(r.randn(H,W).astype(np.float32),(0,0),sigmaX=2,sigmaY=9); g/=g.std(); a[m]=(np.array(rk)+g[...,None]*13)[m]
    im=Image.fromarray(a.clip(0,255).astype(np.uint8)); from PIL import ImageDraw; q=ImageDraw.Draw(im)
    for X,Yy,s in((180,470,1.),(236,486,.8),(820,452,.9),(890,470,1.15),(960,462,.8)): q.ellipse((X-13*s,Yy-150*s,X+13*s,Yy),fill=(62,82,48)); q.rectangle((X-2,Yy-6,X+2,Yy+10),fill=(70,48,30))
    cerceve(1.30,.82,-1.25,2.0,_tuv(im),(40,24,16))
def harita():
    S=json.load(open('/tmp/tr_il.json')); H,W=700,1500; im=Image.new('RGB',(W,H),(196,214,220)); from PIL import ImageDraw; q=ImageDraw.Draw(im); r=np.random.RandomState(2); K=[(226,206,160),(214,190,140),(232,214,176),(206,184,136),(220,198,150)]
    for i,pl in enumerate(S):
        for p in pl: p=[((u-S_X[0])/(S_X[1]-S_X[0])*(W-120)+60,(v-S_Y[0])/(S_Y[1]-S_Y[0])*(H-140)+70) for u,v in p]; q.polygon(p,fill=K[i%5]); q.line(p+[p[0]],fill=(124,92,60),width=3)
    cerceve(1.78,.83,-1.22,2.0,np.array(im),(58,34,20))
def bayrak1(): bayrak(.30,2.75,0,2.35,mal('by',(150,12,24),.55,sheen=.6),.35,.56,2); silindir(.11,.05,(.30,2.75,.025),PR(),64,.006)
def bayrak2(): bayrak1(); bayrak(.66,2.62,0,2.35,mal('by3',(236,234,228),.55,sheen=.6),.35,.56,4); silindir(.11,.05,(.66,2.62,.025),PR(),64,.006)
def bitki():
    r_=R(4); X,Y=-.62,1.75; silindir(.17,.36,(X,Y,.18),mal('sk',(226,222,214),.35,0,.4),64,.02); silindir(.15,.02,(X,Y,.355),mal('tp',(48,34,24),.95),48); yp=mal('yp',(38,84,44),.38,0,.35); gv=mal('gv',(84,66,44),.8)
    for i in range(20):
        a=r_.uniform(0,6.28); e=r_.uniform(.25,1.05); L=r_.uniform(.65,1.15); p=[np.array([X,Y,.36])+np.array([math.cos(a)*e*.55*u**1.3*L,math.sin(a)*e*.45*u**1.3*L,L*(u-.33*e*u**2.4)*1.15]) for u in np.linspace(0,1,14)]; boru([tuple(q) for q in p[:9]],.0055,gv,False,'POLY'); v=[];f=[]; w0=r_.uniform(.055,.085)
        for k,q in enumerate(p[5:]): u=k/8; w=w0*math.sin(math.pi*min(1,u*.93+.07))**.8; n=np.array([-math.sin(a),math.cos(a),0]); v+=[tuple(q-n*w+np.array([0,0,.012*w/.07])),tuple(q),tuple(q+n*w+np.array([0,0,.012*w/.07]))]
        for k in range(8): f+=[(k*3,k*3+1,k*3+4,k*3+3),(k*3+1,k*3+2,k*3+5,k*3+4)]
        me=bpy.data.meshes.new('y'); me.from_pydata(v,[],f); o=bpy.data.objects.new('y',me); bpy.context.scene.collection.objects.link(o); ekle(o,yp,1,0,1)
def kure_ayakli():
    X,Y=-.72,1.55; P=PR(); c2=C2(); silindir(.20,.03,(X,Y,.06),c2,64,.008); silindir(.028,.62,(X,Y,.36),c2,40,.006); bpy.ops.mesh.primitive_torus_add(major_radius=.245,minor_radius=.010,location=(X,Y,.95),rotation=(.41,0,0)); ekle(bpy.context.object,P); bpy.ops.mesh.primitive_torus_add(major_radius=.250,minor_radius=.013,location=(X,Y,.95)); ekle(bpy.context.object,c2)
    r=np.random.RandomState(8); n=cv2.GaussianBlur(r.randn(256,512).astype(np.float32),(0,0),15); n+=.35*cv2.GaussianBlur(r.randn(256,512).astype(np.float32),(0,0),6)*n.std()*0+n*0; a=np.where((n>n.std()*.35)[...,None],np.array([206,176,118]),np.array([92,118,128])).astype(np.float32); e=cv2.dilate((n>n.std()*.35).astype(np.uint8),np.ones((3,3)))-(n>n.std()*.35); a[e>0]=(120,84,48); a[::32]=a[::32]*.86; a[:,::32]=a[:,::32]*.86
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.215,location=(X,Y,.95),segments=96,ring_count=48,rotation=(.41,0,.6)); o=bpy.context.object; bm=bpy.data.materials.new('kr'); t_,b_=dugum(bm); ti=t_.nodes.new('ShaderNodeTexImage'); ti.image=imaj('kr',cv2.resize(a.astype(np.uint8),(2048,1024),interpolation=cv2.INTER_CUBIC)); t_.links.new(ti.outputs[0],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.3; b_.inputs['Coat Weight'].default_value=.5; ekle(o,bm)
    for q in(-1,1): boru([(X,Y,.67),(X+q*.17,Y,.72),(X+q*.245,Y,.93)],.012,c2)
def koltuk(rk,kap=False):
    m=mal('klt',rk,.42,0,.2,0 if min(rk)>140 else .45,420); kutu((.66,.16,.95),(.0,.62,1.02),m,.07); kutu((.60,.09,.80),(.0,.545,1.03),m,.05)
    for sx in(-1,1): kutu((.13,.30,.60),(sx*.31,.50,1.0),m,.055) if kap else kutu((.10,.46,.09),(sx*.37,.42,.80),m,.035)
    if kap:
        P=PR()
        for j in range(5):
            for i in range(-2,3):
                x=i*.115+(j%2)*.0575-.0; z=.78+j*.135
                if abs(x)<.27: bpy.ops.mesh.primitive_uv_sphere_add(radius=.012,location=(x,.497,z)); ekle(bpy.context.object,P)
        kutu((.70,.05,.05),(0,.60,1.50),C2(),.02)
def mermer(ad,zem=(238,236,232),damar=(112,110,112),ol=1.):
    a=bpy.data.materials.new(ad); t_,q=dugum(a); r=np.random.RandomState(4); n=cv2.GaussianBlur(r.randn(1024,2048).astype(np.float32),(0,0),30); n2=cv2.GaussianBlur(r.randn(1024,2048).astype(np.float32),(0,0),9); v=np.abs(n/n.std()+.35*n2/n2.std()); d=np.exp(-(v/.07)**2)*.55+np.exp(-(v/.5)**2)*.12; ar=(np.array(zem)*(1-d[...,None])+np.array(damar)*d[...,None]).astype(np.uint8); ti=t_.nodes.new('ShaderNodeTexImage'); ti.image=imaj(ad,ar); ti.projection='BOX'; ti.projection_blend=.1; tc=t_.nodes.new('ShaderNodeTexCoord'); mp=t_.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.45*ol,.9*ol,.9*ol); t_.links.new(tc.outputs['Object'],mp.inputs[0]); t_.links.new(mp.outputs[0],ti.inputs[0]); t_.links.new(ti.outputs[0],q.inputs['Base Color']); q.inputs['Roughness'].default_value=.12; q.inputs['Coat Weight'].default_value=.6; return a
def masa(tip):
    if tip=='mese': a,b=ahsap('m1',(128,90,54),(190,146,98)),ahsap('m2',(104,72,42),(160,118,76)); P=mal('gm',(150,150,154),.35,1.)
    if tip=='ceviz': a,b=C1(),C2(); P=PR()
    if tip=='siyah': a=b=mal('lk',(20,20,24),.16,0,1.); P=PR()
    if tip=='mermer':
        P=PR(); b=C2(); a=mermer('mr')
    if tip=='maun': a=b=ahsap('mn',(72,20,14),(136,50,32),coat=.8); P=PR()
    if tip=='oniks': P=PR(); b=mal('lk',(20,20,24),.16,0,1.); a=mermer('on',(22,62,52),(196,206,170),1.)
    kutu((2.6,.86,.06),(0,-.72,.80),a if tip in('mermer','oniks') else b,.014); g=C1() if tip=='mermer' else b if tip=='oniks' else a; kutu((2.5,.05,.76),(0,-1.08,.39),g,.012); kutu((2.6,.014,.02),(0,-1.152,.80),P,.003)
    for sx in(-1,1): kutu((.95,.02,.54),(sx*.62,-1.11,.42),b,.014)
    if tip in('siyah','mermer','maun','oniks'):
        for sx in(-1,1):
            for q in((.95,.006,.012,0,.27),(.95,.006,.012,0,-.27),(.012,.006,.54,.47,0),(.012,.006,.54,-.47,0)): kutu((q[0],q[1],q[2]),(sx*.62+q[3],-1.124,.42+q[4]),P,.001)
T_=.832; S_X=(8.4,990.1); S_Y=(6.7,420.7)
def abajur(): P=PR(); silindir(.075,.02,(.55,-.64,T_+.01),P,48,.004); silindir(.010,.34,(.55,-.64,1.01),P,20); bpy.ops.mesh.primitive_cone_add(radius1=.15,radius2=.085,depth=.17,location=(.55,-.64,1.24),vertices=64,end_fill_type='NOTHING'); ekle(bpy.context.object,isikli('abj',(255,214,150),1.9)); bpy.ops.object.light_add(type='POINT',location=(.55,-.64,1.20)); q=bpy.context.object.data; q.energy=3.2; q.color=(1,.78,.5); q.shadow_soft_size=.05
def telefon(): k=mal('tel',(24,24,28),.35,0,.5); P=PR(); X=-.56; kutu((.20,.18,.05),(X,-.66,T_+.025),k,.02); kutu((.13,.11,.05),(X,-.65,T_+.075),k,.025); silindir(.048,.012,(X,-.715,T_+.085),P,64,.003,(.55,0,0)); boru([(X-.11,-.65,T_+.125),(X-.06,-.65,T_+.142),(X+.06,-.65,T_+.142),(X+.11,-.65,T_+.125)],.013,k); [(bpy.ops.mesh.primitive_uv_sphere_add(radius=.026,location=(X+q*.112,-.65,T_+.115)),ekle(bpy.context.object,k)) for q in(-1,1)]
def isimlik(kristal=False):
    if kristal: g=mal('kr',(236,244,250),.02); n=g.node_tree.nodes['Principled BSDF']; n.inputs['Transmission Weight'].default_value=1; n.inputs['IOR'].default_value=1.5; kutu((.34,.06,.085),(-.14,-1.00,T_+.043),g,.008,(-.22,0,0)); kutu((.37,.085,.014),(-.14,-1.00,T_+.007),PR(),.003)
    else: kutu((.34,.05,.080),(-.14,-1.01,T_+.039),PR(),.006,(-.3,0,0))
def kalem():
    X=.50; silindir(.030,.10,(X,-.66,T_+.05),mal('kl',(22,22,26),.3,.2,.6),40,.004)
    for a in range(3): boru([(X+.008*a-.008,-.66,.90),(X+.02*a-.03,-.66,1.02)],.0036,mal('km%d'%a,[(30,40,90),(150,30,36),(206,170,100)][a],.3),False,'POLY')
def dosya(): kutu((.30,.21,.02),(.32,-.90,T_+.012),mal('dos',(96,22,32),.5,0,.2,.4,500),.004,(0,0,.12)); kutu((.19,.25,.003),(.32,-.90,T_+.0245),mal('kg',(240,238,232),.7),0,(0,0,1.62)); boru([(.27,-.93,T_+.029),(.37,-.87,T_+.029)],.0035,mal('dk',(16,16,20),.2,.3,.8),False,'POLY')
def cicek():
    X,Y=-.56,-.62; r_=R(3); g=mal('cv',(232,240,244),.03); g.node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value=.9; bpy.ops.mesh.primitive_cone_add(radius1=.034,radius2=.052,depth=.17,location=(X,Y,T_+.085),vertices=64); ekle(bpy.context.object,g); ys=mal('sp',(48,104,52),.5)
    for i in range(11):
        a=r_.uniform(0,6.28); e=r_.uniform(.02,.105); z=T_+r_.uniform(.23,.33); c=(X+math.cos(a)*e,Y+math.sin(a)*e*.8,z); boru([(X,Y,T_+.03),((X+c[0])/2,(Y+c[1])/2,z-.09),c],.0028,ys); rk=[(176,20,36),(206,40,54),(236,226,220)][r_.randint(3)] if i%4 else (236,226,220); m=mal('gl%d'%i,rk,.6,sheen=.4)
        for k in range(9): b=k*2.4; q=.006+.0022*k; bpy.ops.mesh.primitive_uv_sphere_add(radius=.017,location=(c[0]+math.cos(b)*q,c[1]+math.sin(b)*q,c[2]+.008-k*.0016),segments=16,ring_count=10,rotation=(math.sin(b)*.8,-math.cos(b)*.8,b)); o=bpy.context.object; o.scale=(.55,1,1.05); ekle(o,m)
    for i in range(7): a=r_.uniform(0,6.28); p=(X+math.cos(a)*.09,Y+math.sin(a)*.07,T_+r_.uniform(.17,.25)); bpy.ops.mesh.primitive_uv_sphere_add(radius=.032,location=p,segments=16,ring_count=8,rotation=(r_.uniform(-.8,.8),r_.uniform(-.8,.8),a)); o=bpy.context.object; o.scale=(1.5,.6,.10); ekle(o,ys)
def cay():
    X,Y=.27,-.93; ca=mal('cb',(240,246,248),.02); ca.node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value=1; silindir(.052,.008,(X,Y,T_+.005),mal('tb',(244,242,238),.15,0,.8),64,.003); bpy.ops.mesh.primitive_torus_add(major_radius=.049,minor_radius=.0022,location=(X,Y,T_+.010)); ekle(bpy.context.object,mal('kz',(176,24,36),.3)); v=[];f=[]; pr=[(.018,0),(.024,.010),(.021,.028),(.019,.040),(.023,.058),(.029,.078)]
    def don(pr,m,z0,k=1.):
        n=48; v=[];f=[]
        for r,z in pr:
            for i in range(n): a=i/n*6.2832; v.append((X+r*k*math.cos(a),Y+r*k*math.sin(a),z0+z))
        for j in range(len(pr)-1):
            for i in range(n): f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
        f.append(tuple(range(n))[::-1]); me=bpy.data.meshes.new('d'); me.from_pydata(v,[],f); o=bpy.data.objects.new('d',me); bpy.context.scene.collection.objects.link(o); return ekle(o,m,1,0,1)
    don(pr,ca,T_+.010); cy=mal('cy',(168,46,10),.05); cy.node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value=.7; o=don(pr[:-1],cy,T_+.012,.90); boru([(X+.03,Y-.02,T_+.013),(X+.075,Y-.045,T_+.018)],.0028,mal('ks',(200,204,210),.2,1.),False,'POLY')
def satranc():
    X,Y=-.05,-.60; kutu((.30,.30,.022),(X,Y,T_+.011),C2(),.004); a,b=mal('s1',(226,206,170),.35,0,.4),mal('s2',(74,42,24),.35,0,.4); r_=R(2)
    for i in range(8):
        for j in range(8): kutu((.032,.032,.004),(X-.112+i*.032,Y-.112+j*.032,T_+.0235),a if (i+j)%2 else b,0)
    ta,tb=mal('t1',(238,226,200),.3,0,.5),mal('t2',(40,24,16),.3,0,.5)
    for (i,j),m in [((q,p),ta) for q in range(8) for p in(0,1) if r_.rand()<.8]+[((q,p),tb) for q in range(8) for p in(6,7) if r_.rand()<.8]+[((3,3),ta),((4,4),tb)]:
        x,y=X-.112+i*.032,Y-.112+j*.032; h=.052 if j in(0,7) else .034; silindir(.0095,.006,(x,y,T_+.028),m,24,.001); bpy.ops.mesh.primitive_cone_add(radius1=.0085,radius2=.0042,depth=h,location=(x,y,T_+.028+h/2),vertices=24); ekle(bpy.context.object,m); bpy.ops.mesh.primitive_uv_sphere_add(radius=.0072,location=(x,y,T_+.032+h),segments=16,ring_count=10); ekle(bpy.context.object,m)
def masakure():
    X,Y=.52,-.60; P=PR(); silindir(.055,.018,(X,Y,T_+.009),C2(),64,.004); silindir(.007,.07,(X,Y,T_+.05),P,24); r=np.random.RandomState(12); n=cv2.GaussianBlur(r.randn(256,512).astype(np.float32),(0,0),14); k=n>n.std()*.4; a=np.where(k[...,None],np.array([198,170,96]),np.array([26,58,92])).astype(np.uint8); bpy.ops.mesh.primitive_uv_sphere_add(radius=.085,location=(X,Y,T_+.18),segments=80,ring_count=40,rotation=(.41,0,1.2)); o=bpy.context.object; bm=bpy.data.materials.new('mk'); t_,b_=dugum(bm); ti=t_.nodes.new('ShaderNodeTexImage'); ti.image=imaj('mk',cv2.resize(a,(1024,512),interpolation=cv2.INTER_CUBIC)); t_.links.new(ti.outputs[0],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.18; b_.inputs['Coat Weight'].default_value=.7; ekle(o,bm)
    bpy.ops.mesh.primitive_torus_add(major_radius=.097,minor_radius=.0042,location=(X,Y,T_+.18),rotation=(math.pi/2,.41,0)); ekle(bpy.context.object,P)
def saatm():
    X,Y=-.08,-.58; P=PR(); c2=C2(); kutu((.19,.075,.022),(X,Y,T_+.011),c2,.006); kutu((.155,.065,.17),(X,Y,T_+.107),c2,.012); silindir(.060,.012,(X,Y-.034,T_+.112),P,72,.003,(math.pi/2,0,0)); silindir(.053,.004,(X,Y-.042,T_+.112),mal('kd',(246,242,230),.4),72,0,(math.pi/2,0,0)); k=mal('ib',(20,18,18),.4)
    for i in range(12): a=i/12*6.2832; kutu((.003,.002,.010),(X+.044*math.sin(a),Y-.0455,T_+.112+.044*math.cos(a)),k,0,(0,a,0))
    kutu((.004,.002,.030),(X-.010,Y-.046,T_+.122),k,0,(0,-.75,0)); kutu((.003,.002,.042),(X+.012,Y-.047,T_+.128),k,0,(0,.70,0)); bpy.ops.mesh.primitive_uv_sphere_add(radius=.013,location=(X,Y,T_+.203)); ekle(bpy.context.object,P)
def cercevem():
    X,Y=-.54,-.68; P=mal('gm',(206,208,214),.22,1.); kutu((.17,.014,.22),(X,Y,T_+.115),P,.006,(-.22,0,.25)); H,W=440,340; y,x=np.mgrid[0:H,0:W].astype(np.float32); t=(y/H)[...,None]; a=np.array([184,206,226])*(1-t)+np.array([120,150,110])*t; 
    for cx,h,w,rk in((120,150,46,(70,62,84)),(212,176,42,(150,60,66)),(168,230,30,(206,178,96))): a[((x-cx)/w)**2+((y-(h+120))/130)**2<1]=rk; a[((x-cx)/(w*.52))**2+((y-h+30)/30)**2<1]=(206,160,128)
    bm=bpy.data.materials.new('ft'); t_,b_=dugum(bm); ti=t_.nodes.new('ShaderNodeTexImage'); ti.image=imaj('ft',cv2.GaussianBlur(a.clip(0,255).astype(np.uint8),(0,0),4)); t_.links.new(ti.outputs[0],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.12; duzlem(.14,.19,(X+.002,Y-.0095,T_+.117),(math.pi/2-.22,0,.25),bm)
from odaek import EK
# ------------------------------------------------ katalog: ad -> (islev, tur)   tur: arka | masa (on plan) | ust (masanin ustu)
ON_M=lambda:masa('ceviz')
PARCA={'duvar_krem':(lambda:kabuk('krem'),'kabuk'),'duvar_lacivert':(lambda:kabuk('lacivert'),'kabuk'),'duvar_zumrut':(lambda:kabuk('zumrut'),'kabuk'),'duvar_ceviz':(lambda:kabuk('ceviz'),'kabuk'),
 'perde_bordo':(lambda:perde((112,30,38)),'arka'),'perde_lacivert':(lambda:perde((34,46,86)),'arka'),'perde_krem':(lambda:perde((214,202,178)),'arka'),
 'sol_kitaplik':(kitaplik,'arka'),'sol_vitrin':(vitrin,'arka'),'sol_harita':(harita,'arka'),'sol_deniz':(tablo_deniz,'arka'),'sol_bozkir':(tablo_bozkir,'arka'),
 'bayrak_tek':(bayrak1,'arka'),'bayrak_cift':(bayrak2,'arka'),'yer_bitki':(bitki,'arka'),'yer_kure':(kure_ayakli,'arka'),
 'koltuk_siyah':(lambda:koltuk((26,22,22)),'arka'),'koltuk_taba':(lambda:koltuk((122,66,34)),'arka'),'koltuk_bordo':(lambda:koltuk((92,20,30),True),'arka'),
 'masa_mese':(lambda:masa('mese'),'masa'),'masa_ceviz':(lambda:masa('ceviz'),'masa'),'masa_siyah':(lambda:masa('siyah'),'masa'),'masa_mermer':(lambda:masa('mermer'),'masa'),
 'ust_dosya':(dosya,'ust'),'ust_kalem':(kalem,'ust'),'ust_abajur':(abajur,'ust'),'ust_telefon':(telefon,'ust'),'ust_pirinc':(isimlik,'ust'),'ust_kristal':(lambda:isimlik(True),'ust'),'ust_cicek':(cicek,'ust'),'ust_cay':(cay,'ust'),'ust_satranc':(satranc,'ust'),'ust_kure':(masakure,'ust'),'ust_saat':(saatm,'ust'),'ust_cerceve':(cercevem,'ust')}
PARCA.update(EK(globals()))
def yap(ad):
    f,tur=PARCA[ad]; s=baslat(SP_); s.render.film_transparent=True
    if tur=='kabuk': isikla(); f(); s.render.film_transparent=False
    else:
        zem=yeniler(lambda:kabuk('krem')) if tur=='arka' else []
        if tur=='ust': zem=yeniler(ON_M)
        for o in zem:
            if tur=='ust' or True: o.is_shadow_catcher=True
        f(); isikla()
    if tur=='ust': r=s.render; r.use_border=True; r.use_crop_to_border=False; r.border_min_x,r.border_max_x,r.border_min_y,r.border_max_y=0.,1.,.09,.62   # masa ustu: yalniz masanin oldugu serit
    if ad in('orta_ata','orta_cini','orta_saat','sol_bayrak','sol_ekran'): s.camera.data.dof.use_dof=False   # duvardaki portre, bayrak ve yazi net gorunsun
    KU=next((v for k,v in {'orta_':(380,0,760,420),'sol_somine':(0,0,560,1120),'sol_ekran':(0,60,620,1120),'sol_':(0,60,480,520),'bayrak_turk':(640,40,980,1120),'yer_':(40,120,520,1120)}.items() if ad.startswith(k)),None)
    if KU and ad!='bayrak_cift': r=s.render; r.use_border=True; r.use_crop_to_border=False; r.border_min_x,r.border_max_x,r.border_min_y,r.border_max_y=KU[0]/1000,KU[2]/1000,1-KU[3]/1120,1-KU[1]/1120   # yalniz esyanin oldugu bolge cizilir
    im=ciz(TM); a=np.array(im)
    if tur!='kabuk':
        # golge yakalayicinin cok zayif kalintisini temizle
        al=a[...,3].astype(np.float32); al=np.where(al<5,0,al); a[...,3]=al.astype(np.uint8)
    Image.fromarray(a if tur!='kabuk' else a[...,:3]).save(YO+ad+'.png')
if __name__=='__main__':
    for ad in PARCA:
        if len(sys.argv)>1 and ad not in sys.argv[1:]: continue
        if len(sys.argv)==1 and os.path.exists(YO+ad+'.png'): continue
        t0=time.time()
        try: yap(ad); print('TAMAM',ad,round(time.time()-t0),flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc(); sys.stdout.flush()
