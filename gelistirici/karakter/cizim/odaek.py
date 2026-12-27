"""27.12.2026 ikinci oda paketi (Ercan: "makama koyulabilecek seyleri arttiralim"). odaparca.py icinden cagrilir."""
import numpy as np,math,cv2,os
from mathutils import Vector,Matrix
from PIL import Image,ImageDraw,ImageFont
ATA=os.environ.get('ATA','/home/claude/kisi/ata.jpg')   # Ercan'in 27.12.2026'da gonderdigi fotograf; uzerinde oynanmaz, yalniz cercevelenir
def turkbayragi(G=1000):
    """Turk Bayragi Kanunu olculeri: en 1.5G; dis daire .5G, ic daire .4G, yildiz .25G"""
    s=2; g=G*s; im=Image.new('RGB',(int(1.5*g),g),(227,10,23)); q=ImageDraw.Draw(im); d=lambda x,r,c:q.ellipse((x*g-r*g,g/2-r*g,x*g+r*g,g/2+r*g),fill=c); d(.5,.25,(255,255,255)); d(.5625,.2,(227,10,23)); cx=.5625-.2+1/3+.125; R=.125; p=[]
    for i in range(10): a=math.pi+i*math.pi/5; r=R if i%2==0 else R*.381966; p.append(((cx+r*math.cos(a))*g,g/2+r*math.sin(a)*g))
    q.polygon(p,fill=(255,255,255)); return np.array(im.resize((int(1.5*G),G),Image.LANCZOS))
def EK(g):
    globals().update({k:v for k,v in g.items() if not k.startswith('__')}); K=mal
    def kure(r,yer,m,ol=(1,1,1),rot=(0,0,0),seg=48): bpy.ops.mesh.primitive_uv_sphere_add(radius=r,location=yer,segments=seg,ring_count=seg//2,rotation=rot); o=bpy.context.object; o.scale=ol; return ekle(o,m)
    def halka(R,r,yer,m,rot=(0,0,0)): bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,location=yer,rotation=rot,major_segments=96,minor_segments=16); return ekle(bpy.context.object,m)
    def koni(r1,r2,h,yer,m,v=64): bpy.ops.mesh.primitive_cone_add(radius1=r1,radius2=r2,depth=h,location=yer,vertices=v); return ekle(bpy.context.object,m)
    def torna(pr,m,X,Y,z0,n=72,tex=None):
        v=[];f=[]; 
        for r,z in pr:
            for i in range(n): a=i/n*6.283185; v.append((X+r*math.cos(a),Y+r*math.sin(a),z0+z))
        for j in range(len(pr)-1):
            for i in range(n): f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
        me=bpy.data.meshes.new('t'); me.from_pydata(v,[],f)
        if tex is not None:
            u=me.uv_layers.new(name='u'); H=pr[-1][1]
            for p in me.polygons:
                for k,l in enumerate(p.loop_indices): j=me.loops[l].vertex_index//n; i=p.index%n+(1 if k in(1,2) else 0); u.data[l].uv=(i/n,pr[j][1]/H)
        o=bpy.data.objects.new('t',me); bpy.context.scene.collection.objects.link(o); return ekle(o,m,1,0,1)
    def resmat(ad,arr,pr=.5,coat=0.):
        m=bpy.data.materials.new(ad); t,b=dugum(m); ti=t.nodes.new('ShaderNodeTexImage'); ti.image=imaj(ad,arr); t.links.new(ti.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=pr; b.inputs['Coat Weight'].default_value=coat; return m
    def altin(): return K('alt',(214,172,92),.26,1.)
    # ------------------------------------------- duvar
    def ata():
        a=np.array(Image.open(ATA).convert('RGB')); h=.61; w=h*a.shape[1]/a.shape[0]; X,Z=-.14,2.40; P=altin(); c=C2()
        kutu((w+.17,.04,h+.17),(X,3.16,Z),c,.012); kutu((w+.10,.05,h+.10),(X,3.15,Z),P,.012); kutu((w+.055,.02,h+.055),(X,3.125,Z),K('pas',(240,236,226),.8),.002); duzlem(w,h,(X,3.112,Z),(math.pi/2,0,0),resmat('ata',a,.6)); kutu((.20,.012,.035),(X,3.118,Z-h/2-.062),P,.003)
    def bayrakc():
        a=turkbayragi(900).astype(np.float32); y,x=np.mgrid[0:a.shape[0],0:a.shape[1]].astype(np.float32); d=np.sin(x/170+y/420)*.035+np.sin(x/71+1)*.012; r=np.random.RandomState(1); a=a*(1+d+.012*r.randn(*d.shape))[...,None]; g['cerceve'](.96,.64,-1.16,2.06,a.clip(0,255).astype(np.uint8))
    def bayrakd():
        X,Y=.27,2.72; P=PR(); silindir(.016,2.42,(X,Y,1.21),P,24); silindir(.12,.05,(X,Y,.025),P,64,.006)
        halka(.032,.007,(X,Y,2.485),P,(math.pi/2,0,.0)); kure(.020,(X,Y,2.44),P); G=.80; U=90; V=50; v=[];f=[]
        for j in range(V):
            t=j/(V-1)
            for i in range(U):
                u=i/(U-1); xx=X+.016+.50*u**.92-.05*t*u; zz=2.40-t*G-(.98*u**1.35)*(1-.16*t); yy=Y-.03-.045*math.sin(u*15+t*1.6)*min(1,u*4)-.018*math.sin(u*31+2+t*3)*u; v.append((xx,yy,zz))
        for j in range(V-1):
            for i in range(U-1): q=j*U+i; f.append((q,q+U,q+U+1,q+1))
        me=bpy.data.meshes.new('tb'); me.from_pydata(v,[],f); uv=me.uv_layers.new(name='u')
        for l in me.loops: k=l.vertex_index; uv.data[l.index].uv=((k%U)/(U-1),1-(k//U)/(V-1))
        m=resmat('tb',turkbayragi(1000),.55); m.node_tree.nodes['Principled BSDF'].inputs['Sheen Weight'].default_value=.4; o=bpy.data.objects.new('tb',me); bpy.context.scene.collection.objects.link(o); ekle(o,m,1,0,1)
        for t in(.02,.5,.98): halka(.020,.004,(X,Y,2.40-t*G),P)
    def bogaz():
        H,W=700,1100; y,x=np.mgrid[0:H,0:W].astype(np.float32); t=(y/H)[...,None]; a=np.array([96,120,168])*(1-t*2.0).clip(0,1)+np.array([250,196,150])*(t*2.0).clip(0,1); r=np.random.RandomState(3); n=cv2.GaussianBlur(r.randn(H,W).astype(np.float32),(0,0),sigmaX=60,sigmaY=9); n/=n.std(); a+=np.clip(n,0,2)[...,None]*np.array([20,12,10]); a+=np.exp(-(((x-820)/60)**2+((y-330)/60)**2))[...,None]*np.array([40,50,60])
        for h0,am,p,rk in((372,34,190,(134,116,146)),(404,30,140,(96,88,122))): k=h0+am*np.sin(x/p+h0)+am*.4*np.sin(x/61+h0); a[y>k]=rk
        d=y>440; dl=cv2.GaussianBlur(r.randn(H,W).astype(np.float32),(0,0),sigmaX=24,sigmaY=2.); dl/=dl.std(); a[d]=(np.array([70,98,140])+dl[...,None]*15+np.exp(-((x-820)/80)**2)[...,None]*np.array([120,70,30])*(dl[...,None]>.1))[d]
        im=Image.fromarray(a.clip(0,255).astype(np.uint8)); q=ImageDraw.Draw(im); kb=(58,54,74); f1=lambda X:408
        for X in(250,850): q.rectangle((X-13,238,X-5,446),fill=kb); q.rectangle((X+5,238,X+13,446),fill=kb); [q.rectangle((X-13,z,X+13,z+6),fill=kb) for z in(238,300,362)]
        q.rectangle((0,398,W,406),fill=kb); cb=lambda X:240+ (398-240-14)*(1-((X-550)/300)**2) if 250<=X<=850 else (240+(X-850)*.62 if X>850 else 240+(250-X)*.62); pt=[(X,cb(X)) for X in range(0,W,6) if cb(X)<400]; q.line([p for p in pt if p[0]<=250],fill=kb,width=4); q.line([p for p in pt if 250<=p[0]<=850],fill=kb,width=4); q.line([p for p in pt if p[0]>=850],fill=kb,width=4); [q.line((X,cb(X),X,400),fill=kb,width=1) for X in range(262,850,18)]
        # vapur ve yelkenli
        q.polygon([(480,540),(720,540),(700,574),(500,574)],fill=(236,232,224)); q.rectangle((512,512,690,540),fill=(246,242,234)); q.rectangle((540,492,650,512),fill=(238,232,220)); q.rectangle((586,456,610,492),fill=(214,150,50)); [q.rectangle((X,520,X+10,530),fill=(70,84,110)) for X in range(522,682,20)]; q.polygon([(484,560),(716,560),(700,576),(500,576)],fill=(40,42,56)); g['cerceve'](1.30,.82,-1.25,2.0,g['_tuv'](im))
    def kapadokya():
        H,W=700,1100; y,x=np.mgrid[0:H,0:W].astype(np.float32); t=(y/H)[...,None]; a=np.array([120,164,212])*(1-t*1.7).clip(0,1)+np.array([252,214,176])*(t*1.7).clip(0,1); r=np.random.RandomState(7)
        for h0,am,p,rk in((420,26,150,(206,158,138)),(480,30,110,(216,170,130)),(560,26,170,(190,142,104))): k=h0+am*np.sin(x/p+h0)+am*.4*np.sin(x/37+h0); m=y>k; n=cv2.GaussianBlur(r.randn(H,W).astype(np.float32),(0,0),sigmaX=16,sigmaY=3); n/=n.std(); a[m]=(np.array(rk)+n[...,None]*9)[m]
        im=Image.fromarray(a.clip(0,255).astype(np.uint8)); q=ImageDraw.Draw(im)
        for X,b,h,w in((180,640,230,64),(290,650,180,52),(860,640,260,70),(980,650,190,56),(640,620,130,38)): q.polygon([(X-w,b),(X-w*.45,b-h*.75),(X+w*.45,b-h*.75),(X+w,b)],fill=(222,184,146)); q.polygon([(X,b-h*.75),(X+w*.45,b-h*.75),(X+w,b)],fill=(196,154,118)); q.polygon([(X-w*.72,b-h*.72),(X,b-h*1.08),(X+w*.72,b-h*.72)],fill=(132,96,78)); q.ellipse((X-9,b-h*.45,X+7,b-h*.45+26),fill=(92,62,48))
        for X,Y,s,c1,c2 in((420,170,1.,(200,52,48),(244,214,150)),(700,110,.72,(38,92,140),(236,236,226)),(560,300,.5,(214,140,44),(120,52,70)),(930,210,.6,(120,60,110),(240,200,130)),(180,250,.55,(40,120,96),(240,226,190))):
            R=74*s; [q.pieslice((X-R*k,Y-R,X+R*k,Y+R),0,360,fill=c) for k,c in((1,c1),(.72,c2),(.40,c1),(.12,c2))]; q.polygon([(X-R*.72,Y+R*.68),(X+R*.72,Y+R*.68),(X+R*.18,Y+R*1.34),(X-R*.18,Y+R*1.34)],fill=c1); q.rectangle((X-R*.17,Y+R*1.5,X+R*.17,Y+R*1.72),fill=(96,62,40)); q.line((X-R*.16,Y+R*1.34,X-R*.15,Y+R*1.5),fill=(80,60,44)); q.line((X+R*.16,Y+R*1.34,X+R*.15,Y+R*1.5),fill=(80,60,44))
        g['cerceve'](1.30,.82,-1.25,2.0,g['_tuv'](im,6),(58,34,20))
    def somine():
        X=-1.30; m=mermer('sm',(236,232,224),(150,140,132),1.4); P=altin(); s_=K('is',(18,15,14),.9)
        for q in(-1,1): kutu((.26,.34,1.30),(X+q*.60,2.98,.65),m,.012); kutu((.16,.03,.92),(X+q*.60,2.80,.66),m,.02); kutu((.32,.40,.10),(X+q*.60,2.96,.05),m,.01)
        kutu((1.46,.34,.30),(X,2.98,1.24),m,.012); kutu((1.62,.44,.07),(X,2.94,1.425),m,.014); kutu((.40,.03,.12),(X,2.80,1.24),P,.02); kutu((.96,.30,1.10),(X,3.06,.55),s_,.002); r=R(3)
        for i in range(5): silindir(.045,.62,(X+r.uniform(-.06,.06),2.84+i*.012,.16+.05*(i%3)),C2(),20,.004,(0,math.pi/2+r.uniform(-.2,.2),r.uniform(-.15,.15)))
        for i in range(16): h=r.uniform(.16,.46)*(1-abs(i-7.5)/11); kure(.05,(X-.32+i*.043,2.86+r.uniform(-.03,.03),.28+h/2),isikli('al%d'%i,[(255,150,40),(255,110,24),(255,190,90)][i%3],7),(.55,.4,h/.075),seg=20)
        isik('ates',(X,2.72,.50),(X,2.,.5),9,.5,(1,.55,.22)); q=altin(); halka(.33,.026,(X,3.14,2.10),q,(math.pi/2,0,0)); halka(.295,.006,(X,3.118,2.10),q,(math.pi/2,0,0)); silindir(.325,.01,(X,3.125,2.10),K('ay',(196,204,212),.22,1.),96,0,(math.pi/2,0,0))
        for q_ in(-.56,.56): silindir(.045,.015,(X+q_,2.92,1.47),P,40,.003); silindir(.010,.14,(X+q_,2.92,1.55),P,20); silindir(.030,.012,(X+q_,2.92,1.625),P,32,.002); silindir(.014,.17,(X+q_,2.92,1.71),K('mum',(244,236,216),.5),24,.003); kure(.011,(X+q_,2.92,1.815),isikli('mumi',(255,190,90),9),(1,1,2.1),seg=16)
    def ekran():
        X=-1.17; H,W=720,1280; im=Image.new('RGB',(W,H),(14,24,52)); q=ImageDraw.Draw(im); F=lambda b:ImageFont.truetype(FONT,b); q.rectangle((0,0,W,86),fill=(24,44,96)); q.text((36,16),'ÜLKE GÜNDEMİ',font=F(50),fill=(255,255,255)); q.text((1060,20),'20.00',font=F(46),fill=(255,214,120))
        c=(640,560)
        for j in range(6):
            R_=170+j*52
            for i in range(15+j*5): a=math.pi*(i+.5)/(15+j*5); f_=a/math.pi; rk=(220,72,72) if f_<.34 else (242,176,66) if f_<.55 else (74,144,220) if f_<.86 else (110,190,140); x_,y_=c[0]-R_*math.cos(a),c[1]-R_*math.sin(a); q.ellipse((x_-15,y_-15,x_+15,y_+15),fill=rk)
        q.text((c[0],c[1]-30),'600',font=F(96),fill=(255,255,255),anchor='mm'); q.rectangle((0,620,W,H),fill=(178,24,36)); q.text((36,640),'MECLİS’TE SANDALYE DAĞILIMI',font=F(52),fill=(255,255,255)); kutu((1.16,.05,.68),(X,3.13,2.04),K('ek',(14,14,17),.25,.2,.6),.010); duzlem(1.12,.63,(X,3.10,2.043),(math.pi/2,0,0),resimli('ekr',np.array(im),1.5)); kutu((1.5,.28,.40),(X,3.0,.95),C2(),.012); kutu((1.54,.30,.03),(X,2.99,1.165),C1(),.006); kutu((.98,.09,.07),(X,2.95,1.22),K('ses',(28,28,32),.6),.02); isik('ekr',(X,2.95,2.0),(X,2.0,1.6),3,.8,(.6,.75,1))
    def dsaat():
        X,Z=-.13,2.36; P=altin(); c=C2(); silindir(.31,.06,(X,3.14,Z),c,128,.014,(math.pi/2,0,0)); halka(.275,.014,(X,3.105,Z),P,(math.pi/2,0,0)); silindir(.27,.012,(X,3.11,Z),K('kd',(246,241,228),.5),128,0,(math.pi/2,0,0)); k=K('ib',(26,20,18),.4); im=Image.new('RGB',(900,900),(246,241,228)); q=ImageDraw.Draw(im); f_=ImageFont.truetype(FONT,104); q.ellipse((30,30,870,870),outline=(150,116,60),width=5); RO='XII I II III IIII V VI VII VIII IX X XI'.split()
        for i in range(60): a=i/60*6.28319; r1=410; r2=386 if i%5==0 else 398; q.line((450+r1*math.sin(a),450-r1*math.cos(a),450+r2*math.sin(a),450-r2*math.cos(a)),fill=(40,30,24),width=8 if i%5==0 else 3)
        for i in range(12): a=i/12*6.28319; q.text((450+320*math.sin(a),450-320*math.cos(a)),RO[i],font=f_,fill=(40,30,24),anchor='mm')
        bpy.ops.mesh.primitive_circle_add(radius=.258,location=(X,3.102,Z),rotation=(math.pi/2,0,0),vertices=128,fill_type='NGON'); o=bpy.context.object
        uv=o.data.uv_layers.new(name='q') if not o.data.uv_layers else o.data.uv_layers[0]
        for l in o.data.loops: co=o.data.vertices[l.vertex_index].co; uv.data[l.index].uv=(co.x/.258*.48+.5,co.y/.258*.48+.5)
        ekle(o,resmat('kdr',np.array(im),.5),0)
        for a,L,w in((-1.02,.135,.016),(.94,.205,.011)): kutu((w,.006,L),(X+math.sin(a)*L*.42,3.094,Z+math.cos(a)*L*.42),k,.002,(0,a,0))
        silindir(.016,.012,(X,3.09,Z),P,40,.003,(math.pi/2,0,0))
    def cinides(W,H,s=1,kenar=True):
        """Iznik tarzi: beyaz zemin, kobalt, firuze, mercan; kendi cizimimiz"""
        im=Image.new('RGB',(W,H),(240,241,236)); q=ImageDraw.Draw(im); KB,FR,MR,YS=(26,58,132),(38,150,166),(196,62,44),(46,116,84)
        def yap(x,y,a,L,w,c): dx,dy=math.cos(a),math.sin(a); p=[(x+dx*L*t-dy*w*math.sin(math.pi*t)*k,y+dy*L*t+dx*w*math.sin(math.pi*t)*k) for k,rg in((1,np.linspace(0,1,12)),(-1,np.linspace(1,0,12))) for t in rg]; q.polygon(p,fill=c)
        def lale(x,y,b,a,c): [yap(x,y,a+o_,b*(1 if o_==0 else .95),b*.22,c) for o_ in(-.34,.34,0)]; yap(x,y,a,b*.7,b*.07,(250,246,240))
        def rozet(x,y,b): [yap(x,y,i*math.pi/6,b,b*.16,KB) for i in range(12)]; [yap(x,y,i*math.pi/4+.2,b*.66,b*.15,FR) for i in range(8)]; q.ellipse((x-b*.26,y-b*.26,x+b*.26,y+b*.26),fill=MR); q.ellipse((x-b*.12,y-b*.12,x+b*.12,y+b*.12),fill=(250,246,240))
        S=150*s; ny,nx=int(H/S)+2,int(W/S)+2
        for j in range(ny):
            for i in range(nx):
                x,y=i*S+(S/2 if j%2 else 0),j*S; rozet(x,y,S*.34); [lale(x+math.cos(a)*S*.36,y+math.sin(a)*S*.36,S*.24,a,MR if k%2 else KB) for k,a in enumerate((math.pi/4,3*math.pi/4,5*math.pi/4,7*math.pi/4))]; [yap(x+math.cos(a)*S*.36,y+math.sin(a)*S*.36,a+.5,S*.18,S*.035,YS) for a in(0,math.pi/2,math.pi,3*math.pi/2)]
        if kenar:
            e=int(W*.085); q.rectangle((0,0,W,e),fill=KB); q.rectangle((0,H-e,W,H),fill=KB); q.rectangle((0,0,e,H),fill=KB); q.rectangle((W-e,0,W,H),fill=KB)
            for u in range(int(e*1.5),W-e,int(e*.95)): [q.ellipse((u-e*.22,v-e*.22,u+e*.22,v+e*.22),fill=(240,241,236)) for v in(e/2,H-e/2)]; [q.ellipse((u-e*.1,v-e*.1,u+e*.1,v+e*.1),fill=MR) for v in(e/2,H-e/2)]
            for v in range(int(e*1.5),H-e,int(e*.95)): [q.ellipse((u-e*.22,v-e*.22,u+e*.22,v+e*.22),fill=(240,241,236)) for u in(e/2,W-e/2)]; [q.ellipse((u-e*.1,v-e*.1,u+e*.1,v+e*.1),fill=MR) for u in(e/2,W-e/2)]
        return im
    def cini():
        X,Z=-.14,2.36; im=cinides(900,1200,2.); a=np.array(im); 
        for u in(300,600): a[:,u-2:u+2]=(196,196,188)
        for v in(300,600,900): a[v-2:v+2]=(196,196,188)
        kutu((.68,.04,.88),(X,3.16,Z),C2(),.012); kutu((.625,.05,.825),(X,3.15,Z),altin(),.008); duzlem(.585,.78,(X,3.122,Z),(math.pi/2,0,0),resmat('cn',a,.14,.8))
    # ------------------------------------------- yer
    def asaat():
        n0=set(bpy.context.scene.objects)
        X,Y=-.74,2.35; c,c1=C2(),ahsap('c4',(60,28,16),(120,62,36)); P=altin(); kutu((.46,.30,.34),(X,Y,.17),c,.012); kutu((.36,.24,1.05),(X,Y,.86),c1,.010); kutu((.46,.30,.50),(X,Y,1.62),c,.012); kutu((.52,.34,.05),(X,Y,1.89),c,.012); kutu((.52,.34,.04),(X,Y,1.37),c,.010); [kure(.032,(X+q*.20,Y-.1,1.945),P) for q in(-1,1)]; koni(.14,.02,.12,(X,Y,1.97),c); kure(.034,(X,Y,2.05),P)
        kutu((.24,.02,.84),(X,Y-.12,.88),K('ic',(16,11,9),.8),.002); silindir(.006,.56,(X,Y-.135,.98),P,16); silindir(.062,.012,(X,Y-.138,.68),P,64,.003,(math.pi/2,0,0)); [silindir(.022,.17,(X+q*.065,Y-.133,1.04-.06*q),P,32,.003) for q in(-1,1)]
        for q in((.26,.012,.014,0,.43),(.26,.012,.014,0,-.43),(.014,.012,.87,.125,0),(.014,.012,.87,-.125,0)): kutu(q[:3],(X+q[3],Y-.132,.88+q[4]),P,.002)
        silindir(.185,.012,(X,Y-.153,1.62),P,96,.004,(math.pi/2,0,0)); silindir(.165,.006,(X,Y-.161,1.62),K('kd',(246,240,224),.5),96,0,(math.pi/2,0,0)); k=K('ib',(20,18,18),.4)
        for i in range(12): a=i/12*6.2832; kutu((.007,.003,.026),(X+.14*math.sin(a),Y-.166,1.62+.14*math.cos(a)),k,0,(0,a,0))
        for a,L in((-.9,.075),(.85,.115)): kutu((.007,.003,L),(X+math.sin(a)*L*.45,Y-.169,1.62+math.cos(a)*L*.45),k,0,(0,a,0))
        piv=Vector((-.74,2.35,0))   # cerceveli bayragin onune gecmeyecek boy
        for o in set(bpy.context.scene.objects)-n0:
            for q in o.modifiers:
                if q.type=='BEVEL': q.width*=.80
            o.matrix_world=Matrix.Translation(piv)@Matrix.Scale(.80,4)@Matrix.Translation(-piv)@o.matrix_world
    def vazo():
        X,Y=-.70,1.80; pr=[(.001,0),(.115,0),(.12,.03),(.10,.06),(.15,.18),(.21,.36),(.225,.50),(.20,.64),(.13,.78),(.085,.88),(.085,.98),(.125,1.06),(.118,1.065)]; im=cinides(2400,1800,1.6,False); a=np.array(im); q=1800; KB=(26,58,132)
        for z0,z1 in((0,.05),(.74,.79),(.95,1.)): a[int((1-z1)*q):int((1-z0)*q)]=KB
        for z in(.06,.73,.94): a[int((1-z)*q)-8:int((1-z)*q)+8]=(204,160,70)
        kutu((.42,.42,.16),(X,Y,.08),C2(),.012); torna(pr,resmat('cv',a,.10,.9),X,Y,.16,96,1)
    def lambader():
        X,Y=-.66,2.05; P=altin(); silindir(.15,.025,(X,Y,.0125),P,72,.006); silindir(.013,1.24,(X,Y,.64),P,24); kure(.030,(X,Y,.58),P); kure(.026,(X,Y,1.12),P); bpy.ops.mesh.primitive_cone_add(radius1=.23,radius2=.15,depth=.30,location=(X,Y,1.35),vertices=96,end_fill_type='NOTHING'); ekle(bpy.context.object,isikli('lb',(255,212,146),1.7)); halka(.231,.005,(X,Y,1.20),P); halka(.151,.005,(X,Y,1.50),P); bpy.ops.object.light_add(type='POINT',location=(X,Y,1.32)); q=bpy.context.object.data; q.energy=9; q.color=(1,.78,.5); q.shadow_soft_size=.08
    def zeytin():
        X,Y=-.68,1.95; r=R(11); koni(.15,.20,.36,(X,Y,.18),K('tk',(176,98,62),.8)); halka(.20,.018,(X,Y,.35),K('tk2',(186,108,70),.8)); silindir(.185,.02,(X,Y,.345),K('tp',(52,38,28),.95),48); gv=K('gv',(112,96,78),.85); dal=[]
        boru([(X,Y,.34),(X+.03,Y,.62),(X-.03,Y,.86),(X+.01,Y,1.08)],.026,gv,False,'NURBS')
        for i in range(26):
            a=r.uniform(0,6.28); z0=r.uniform(.86,1.10); L=r.uniform(.22,.44); e=r.uniform(.2,1.25); u=np.array([math.cos(a)*math.cos(e),math.sin(a)*math.cos(e)*.8,math.sin(e)]); p0=np.array([X,Y,z0]); p1=p0+u*L; boru([tuple(p0),tuple(p0+u*L*.5+np.array([0,0,.02])),tuple(p1)],.006,gv,False,'POLY'); dal.append((p0,p1))
        V=[];F_=[]; V2=[];F2=[]
        for p0,p1 in dal:
            for k in range(44):
                t=r.uniform(.25,1.08); c=p0+(p1-p0)*t+r.randn(3)*.030; d=r.randn(3); d[2]=abs(d[2])*.4; d/=np.linalg.norm(d); s=np.cross(d,r.randn(3)); s/=np.linalg.norm(s); L=r.uniform(.034,.056); w=L*.15; A,B=(V,F_) if r.rand()<.72 else (V2,F2); n=len(A); A+=[tuple(c),tuple(c+d*L*.45+s*w),tuple(c+d*L),tuple(c+d*L*.45-s*w)]; B.append((n,n+1,n+2,n+3))
        for v_,f_,rk in((V,F_,(92,116,72)),(V2,F2,(150,164,130))): me=bpy.data.meshes.new('z'); me.from_pydata(v_,[],f_); o=bpy.data.objects.new('z',me); bpy.context.scene.collection.objects.link(o); ekle(o,K('zy',rk,.5),0)
        ol=K('zt',(44,46,32),.25,0,.5)
        for p0,p1 in dal: c=p0+(p1-p0)*r.uniform(.6,1)+r.randn(3)*.02; kure(.012,tuple(c),ol,(1,1,1.35),seg=14)
    # ------------------------------------------- masa ustu
    def radyo():
        X,Y=.53,-.64; c=ahsap('rd',(92,44,22),(164,92,50),yon='X',coat=.7); P=altin(); kutu((.36,.17,.22),(X,Y,T_+.118),c,.030); kutu((.20,.006,.150),(X-.055,Y-.086,T_+.122),K('kb',(196,172,128),.9),.004); [kutu((.004,.008,.150),(X-.145+i*.020,Y-.088,T_+.122),c,.001) for i in range(10)]; kutu((.088,.006,.062),(X+.112,Y-.086,T_+.165),isikli('kdr',(255,206,126),1.3),.003); kutu((.002,.008,.056),(X+.10,Y-.09,T_+.165),K('ibr',(190,30,30),.4),0); [silindir(.018,.018,(X+.112+q*.026,Y-.090,T_+.085),P,40,.003,(math.pi/2,0,0)) for q in(-1,1)]; [silindir(.012,.012,(X+q*.14,Y,T_+.006),K('ay',(20,20,22),.6),24) for q in(-1,1)]
    def orkide():
        X,Y=-.56,-.63; koni(.042,.060,.09,(X,Y,T_+.045),K('ps',(246,246,244),.12,0,.9)); silindir(.055,.008,(X,Y,T_+.088),K('ys',(96,110,60),.9),40); ys=K('yp',(44,96,48),.35,0,.4); 
        for a,L in((.3,.15),(2.7,.16),(4.2,.12),(5.4,.12)): kure(.05,(X+math.cos(a)*L*.5,Y+math.sin(a)*L*.4,T_+.105),ys,(L/.075,.55,.10),(0,-.22,a),32)
        for s,ex in((1,.10),(-1,-.08)):
            p=[(X,Y,T_+.09),(X+ex*.2,Y,T_+.24),(X+ex*.7,Y-.01,T_+.38),(X+ex*1.5,Y-.02,T_+.43),(X+ex*2.1,Y-.03,T_+.40)]; boru(p,.003,ys); by=K('or%d'%s,(248,240,246),.45,sheen=.3); mr=K('om',(190,60,120),.4)
            for k,t in enumerate((1.9,2.4,2.9,3.4,3.95)):
                i=int(t); u=t-i; c=np.array(p[i])*(1-u)+np.array(p[min(4,i+1)])*u+np.array([0,-.018,-.006])
                for j in range(5): a=math.pi/2+j*1.2566; kure(.017,(c[0]+math.cos(a)*.017,c[1],c[2]+math.sin(a)*.017),by,(1.25 if j in(1,4) else 1.05,.22,.85),(0,-a,0),18)
                kure(.007,(c[0],c[1]-.006,c[2]-.002),mr,(1,1,1.1),seg=12)
    def semaver():
        X,Y=-.56,-.62; P=K('sp',(206,152,72),.20,1.); torna([(.001,0),(.062,0),(.064,.012),(.030,.030),(.026,.050),(.055,.070),(.082,.115),(.088,.175),(.074,.230),(.050,.248),(.050,.262),(.060,.268),(.030,.276),(.026,.300),(.036,.304)],P,X,Y,T_)
        for q in(-1,1): boru([(X+q*.084,Y,T_+.20),(X+q*.122,Y,T_+.212),(X+q*.122,Y,T_+.158),(X+q*.086,Y,T_+.150)],.0055,P); 
        boru([(X,Y-.084,T_+.105),(X,Y-.115,T_+.103),(X,Y-.125,T_+.088)],.007,P); kutu((.004,.006,.030),(X,Y-.110,T_+.122),P,.001); kutu((.030,.006,.006),(X,Y-.110,T_+.138),C2(),.002); by=K('dm',(248,248,246),.12,0,.9); kure(.044,(X,Y,T_+.342),by,(1,1,.86)); silindir(.020,.006,(X,Y,T_+.380),by,32,.002); kure(.008,(X,Y,T_+.390),P,seg=16); boru([(X+.040,Y,T_+.335),(X+.066,Y,T_+.345),(X+.076,Y,T_+.372)],.006,by); boru([(X-.040,Y,T_+.362),(X-.070,Y,T_+.360),(X-.066,Y,T_+.322),(X-.040,Y,T_+.320)],.0045,by)
    def terazi():
        X,Y=-.06,-.60; P=altin(); silindir(.075,.018,(X,Y,T_+.009),C2(),64,.004); silindir(.055,.010,(X,Y,T_+.023),P,64,.003); silindir(.008,.27,(X,Y,T_+.16),P,24); kure(.014,(X,Y,T_+.10),P); kure(.013,(X,Y,T_+.305),P); boru([(X-.125,Y,T_+.272),(X-.06,Y,T_+.284),(X,Y,T_+.278),(X+.06,Y,T_+.284),(X+.125,Y,T_+.272)],.0055,P)
        for q in(-1,1):
            cx=X+q*.125; [boru([(cx,Y,T_+.272),(cx+math.cos(a)*.045,Y+math.sin(a)*.045,T_+.135)],.0011,P,False,'POLY') for a in(.5,2.6,4.7)]; torna([(.001,0),(.022,.002),(.040,.010),(.049,.022),(.047,.022)],P,cx,Y,T_+.113)
    def gemi():
        X,Y=-.06,-.58; c=ahsap('gm',(96,50,26),(160,98,56),yon='X'); by=K('yl',(240,230,208),.8); ip=K('ip',(70,52,38),.8); kutu((.24,.07,.014),(X,Y,T_+.007),C2(),.004); [kutu((.008,.03,.035),(X+q*.06,Y,T_+.03),altin(),.002) for q in(-1,1)]
        n=24; v=[];f=[]
        for i in range(n):
            u=i/(n-1)*2-1; w=.026*(1-abs(u)**2.6)+.001; z1=T_+.082+.022*u*u+(.012 if u<-.62 else 0); z0=T_+.040+.022*abs(u)**3
            for k in range(9): a=math.pi*k/8; v.append((X+u*.135,Y+math.cos(a)*w,z1-(z1-z0)*math.sin(a)**.7))
        for i in range(n-1):
            for k in range(8): q=i*9+k; f.append((q,q+1,q+10,q+9))
            f.append((i*9,(i+1)*9,(i+1)*9+8,i*9+8))
        me=bpy.data.meshes.new('gv'); me.from_pydata(v,[],f); o=bpy.data.objects.new('gv',me); bpy.context.scene.collection.objects.link(o); ekle(o,c)
        for dx,h in((-.070,.185),(.0,.225),(.068,.175)):
            silindir(.0032,h,(X+dx,Y,T_+.08+h/2),c,16)
            for z,w,hh in((.055,.040,.060),(.120,.032,.050),(.170,.022,.036)):
                if z+hh/2>h: continue
                vv=[];ff=[]
                for j in range(8):
                    for i in range(8): s,t=i/7*2-1,j/7; vv.append((X+dx+.004+.016*math.sin(math.pi*t)*(1-.3*s*s),Y+s*w*1.25*(1.05-.12*t),T_+.08+z-hh/2+t*hh))
                for j in range(7):
                    for i in range(7): q=j*8+i; ff.append((q,q+1,q+9,q+8))
                me=bpy.data.meshes.new('yk'); me.from_pydata([(a_*.55+(b_-Y)*.95+X*.45,Y+(a_-X-dx)*.6,c_) for a_,b_,c_ in vv],[],ff); o=bpy.data.objects.new('yk',me); bpy.context.scene.collection.objects.link(o); o.location=(dx*.45,0,0); ekle(o,by,1,0,1)
        boru([(X+.13,Y,T_+.10),(X+.185,Y,T_+.135)],.0026,c,False,'POLY'); [boru([(X+a,Y,T_+b),(X+d,Y,T_+e)],.0008,ip,False,'POLY') for a,b,d,e in((.185,.135,.068,.25),(.068,.25,0,.30),(0,.30,-.07,.26),(-.07,.26,-.134,.11))]; bpy.ops.mesh.primitive_plane_add(size=1); 
        o=bpy.context.object; o.scale=(.03,.02,1); o.location=(X+.016,Y,T_+.315); o.rotation_euler=(math.pi/2,0,0); ekle(o,resmat('gb',turkbayragi(300),.6),0)
    def kahve():
        X,Y=.27,-.93; by=K('fn',(248,247,244),.12,0,.9); P=altin(); torna([(.001,0),(.030,.001),(.052,.006),(.058,.011),(.056,.012)],by,X,Y,T_); halka(.057,.0013,(X,Y,T_+.012),P); torna([(.001,.004),(.018,.004),(.020,.008),(.028,.028),(.032,.050),(.0300,.050),(.026,.028),(.001,.012)],by,X,Y,T_); halka(.031,.0013,(X,Y,T_+.050),P); silindir(.0285,.002,(X,Y,T_+.044),K('kv',(58,32,18),.35),48); silindir(.021,.0012,(X+.004,Y,T_+.0455),K('kp',(150,104,64),.7),32); halka(.013,.003,(X+.040,Y,T_+.030),by,(math.pi/2,0,0)); halka(.0325,.0016,(X,Y,T_+.030),K('kob',(26,58,132),.2)); lk=K('lk',(214,110,130),.8); kutu((.018,.018,.014),(X-.042,Y-.016,T_+.017),lk,.003,(0,0,.4))
    def tespih():
        X,Y=.27,-.93; kh=K('kh',(206,112,24),.08,0,1.); kh.node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value=.45; gm=K('gu',(208,210,216),.2,1.); n=33
        for i in range(n): a=i/n*6.2832; r_=1+.16*math.sin(3*a+.6); kure(.0072,(X+math.cos(a)*.078*r_,Y+math.sin(a)*.050*r_,T_+.0075),kh if i%11 else gm,(1,1,1.),seg=20)
        a=-.9; x0,y0=X+math.cos(a)*.078*1.05,Y+math.sin(a)*.052; boru([(x0,y0,T_+.007),(x0+.030,y0-.018,T_+.007)],.0052,kh,False,'POLY'); kure(.007,(x0+.034,y0-.020,T_+.008),gm,seg=16); [boru([(x0+.036,y0-.021,T_+.007),(x0+.062+r*.004,y0-.036+r*.005,T_+.003)],.0009,gm,False,'POLY') for r in range(-3,4)]
    def muhur():
        X,Y=.29,-.92; P=altin(); c=C2(); kutu((.13,.085,.016),(X+.05,Y,T_+.008),K('ist',(22,22,26),.3,.2,.6),.004); kutu((.112,.068,.004),(X+.05,Y,T_+.0165),K('mur',(140,22,34),.7),.002); torna([(.001,0),(.024,0),(.024,.016),(.012,.022),(.010,.040),(.017,.062),(.019,.078),(.010,.090),(.001,.092)],c,X-.055,Y-.01,T_); halka(.0243,.0022,(X-.055,Y-.01,T_+.010),P); halka(.012,.0022,(X-.055,Y-.01,T_+.026),P)
    def mermerisim(): kutu((.34,.05,.080),(-.14,-1.01,T_+.039),mermer('im',(240,238,234),(176,172,168),3.),.006,(-.3,0,0)); kutu((.37,.075,.012),(-.14,-1.00,T_+.006),PR(),.003); [kutu((.010,.054,.084),(-.14+q*.168,-1.01,T_+.039),PR(),.002,(-.3,0,0)) for q in(-1,1)]
    return {'duvar_bordo':(lambda:kabuk('bordo'),'kabuk'),'duvar_antrasit':(lambda:kabuk('antrasit'),'kabuk'),'duvar_mermer':(lambda:kabuk('mermer'),'kabuk'),
     'perde_altin':(lambda:perde((186,142,72)),'arka'),'perde_zumrut':(lambda:perde((22,78,62)),'arka'),
     'koltuk_krem':(lambda:koltuk((212,192,160),True),'arka'),'koltuk_lacivert':(lambda:koltuk((26,40,84),True),'arka'),
     'masa_maun':(lambda:masa('maun'),'masa'),'masa_oniks':(lambda:masa('oniks'),'masa'),
     'orta_ata':(ata,'arka'),'orta_saat':(dsaat,'arka'),'orta_cini':(cini,'arka'),'sol_bayrak':(bayrakc,'arka'),'bayrak_turk':(bayrakd,'arka'),'sol_bogaz':(bogaz,'arka'),'sol_kapadokya':(kapadokya,'arka'),'sol_somine':(somine,'arka'),'sol_ekran':(ekran,'arka'),
     'yer_saat':(asaat,'arka'),'yer_vazo':(vazo,'arka'),'yer_lambader':(lambader,'arka'),'yer_zeytin':(zeytin,'arka'),
     'ust_radyo':(radyo,'ust'),'ust_orkide':(orkide,'ust'),'ust_semaver':(semaver,'ust'),'ust_terazi':(terazi,'ust'),'ust_gemi':(gemi,'ust'),'ust_kahve':(kahve,'ust'),'ust_tespih':(tespih,'ust'),'ust_muhur':(muhur,'ust'),'ust_mermer':(mermerisim,'ust')}
