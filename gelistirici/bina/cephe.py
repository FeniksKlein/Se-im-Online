from kit import *
import sys,json
from bpy_extras.object_utils import world_to_camera_view as wcv
def agac(x,y,h=6,s=1):
    r=random.Random(s*31+int(x*7)); C(x,y,0,.13,h*.45,M('govde','#3b2a1e',.9),.08,n=10); v=[];f=[]
    for k in range(900):
        a=r.random()*2*pi;b=math.acos(r.uniform(-1,1));q=h*.3*r.random()**.4; p=Vector((q*math.sin(b)*math.cos(a),q*math.sin(b)*math.sin(a),h*.66+q*1.15*math.cos(b))); d=Vector((r.uniform(-1,1),r.uniform(-1,1),r.uniform(-1,1))).normalized()*.2; e=d.cross(Vector((r.uniform(-1,1),r.uniform(-1,1),1))).normalized()*.13; i=len(v); v+=[p-d,p+e,p+d,p-e]; f.append((i,i+1,i+2,i+3))
    ag(v,f,M('yaprak%d'%(s%2),('#2f5a2c','#3f6d33')[s%2],.6),(x,y,0),aci=10)
def direk(x,y,h,tur):
    C(x,y,0,.16,.25,beton()); C(x,y,.2,.055,h,krom(),.03,n=16); m=M('trbay',p=.7,img=bayrakR()) if tur=='tr' else P(.75); W,H=h*.3,h*.2; n,k=50,8; v=[];f=[];uv=[]
    for j in range(k+1):
        for i in range(n+1): a=i/n;b=j/k; v.append((.06+a*W,.16*math.sin(a*8+b)*a**.6,h-.1-b*H-.12*a*a))
    for j in range(k):
        for i in range(n): q=[(j,i),(j+1,i),(j+1,i+1),(j,i+1)]; f.append([A*(n+1)+B for A,B in q]); uv+=[(B/n,1-A/k) for A,B in q]
    ag(v,f,m,(x,y,0),aci=80,uv=uv)
def blok(x0,x1,y0,y1,kat,fh=3.6,z0=0,fin=True,dolu=.8,sd=1,onpan=1.5):
    """cam giydirme blok: döşemeler, sıcak ışıklı iç mekân, dikey kanatlar"""
    r=random.Random(sd); w=x1-x0; d=y1-y0; cx=(x0+x1)/2; cy=(y0+y1)/2; top=z0+kat*fh; bey=M('ic','#d9cdb8',.8); K(cx,cy+.4,z0,w-3.2,d-3.6,kat*fh-.2,bey,0)
    for k in range(kat+1): K(cx,cy,z0+k*fh-.22,w+.25,d+.25,.34,M('dos','#d8d5ce',.5),.02)
    n=round(w/onpan); nd=round(d/onpan); PR=['#ffdcae','#ffe6c4','#ffcf94','#fff0dc']
    for k in range(kat):
        z=z0+k*fh+.12; t=0
        while t<n:
            u=r.randint(2,4); u=min(u,n-t); xa=x0+w*t/n; xb=x0+w*(t+u)/n
            if r.random()<dolu: g=r.choice((3,4.5,6)); K((xa+xb)/2,y0+1.05,z+fh-.46,(xb-xa)*.8,.42,.03,sicak(g,r.choice(PR)),0)
            if r.random()<.3: K((xa+xb)/2,y0+.22,z+fh*r.uniform(.1,.55),(xb-xa)-.16,.02,fh*.9,M('stor%d'%r.randint(0,1),r.choice(('#ecd3a8','#e8dcc6')),.9,em=.38),0)
            K(xa,y0+.95,z,.1,1.7,fh-.4,bey,0)
            for i in range(u):
                q=r.random(); X=xa+(xb-xa)*(i+.5)/u
                if q<.35: K(X,y0+.75,z,1.0,.5,.75,cevizY(),0); K(X,y0+.8,z+.8,.5,.04,.3,siyah(),0)
                elif q<.5: S(X,y0+.7,z+.7,.42,yesil(),(1,1,1.3),12); C(X,y0+.7,z,.2,.4,beyaz(),n=12)
                elif q<.62: K(X,y0+1.75,z+.4,.9,.05,1.5,M('kits%d'%r.randint(0,3),['#7b3f2a','#33506e','#a98a55','#e8743b'][r.randint(0,3)],.8),0)
                elif q<.72: K(X,y0+.5,z,.42,.24,1.55,M('siluet','#1c1d26',.9),.1); S(X,y0+.5,z+1.68,.13,M('siluet','#1c1d26',.9),n=12)
            t+=u
        for sx,xs in((-1,x0),(1,x1)):
            for i in range(0,nd,3):
                if r.random()<dolu: K(xs-sx*1.05,y0+d*(i+1.5)/nd,z+fh-.46,.5,d/nd*2.4,.03,sicak(r.choice((4,6)),r.choice(PR)),0)
    G_=M('camg','#7f9db3',.02,tr=1,coat=1); K(cx,cy,z0+.1,w+.02,d+.02,kat*fh-.3,G_,0)
    kn=M('kanat','#6e5239',.35,.5,.2) if fin else siyah(.35)
    for i in range(n+1): K(x0+w*i/n,y0-.16,z0+.1,.09 if fin else .06,.62 if fin else .16,kat*fh-.2,kn,.01)
    for i in range(nd+1): [K(xs+sx*.16,y0+d*i/nd,z0+.1,.36 if fin else .12,.07,kat*fh-.2,kn,.01) for sx,xs in((-1,x0),(1,x1))]
    K(cx,cy,top,w-.6,d-.6,.5,M('dam','#3a3d45',.8),.02); return top
def sahne(ad,kademe):
    s=bas(); s.view_settings.exposure=.55; s.cycles.samples=SP
    # gök + uzak şehir
    w=s.world.node_tree; tc=w.nodes.new('ShaderNodeTexCoord'); sx=w.nodes.new('ShaderNodeSeparateXYZ'); cr=w.nodes.new('ShaderNodeValToRGB'); w.links.new(tc.outputs['Generated'],sx.inputs[0]); w.links.new(sx.outputs['Z'],cr.inputs[0]); e=cr.color_ramp.elements; e[0].position=0; e[0].color=(*G('#f0a878'),1); e[1].position=.55; e[1].color=(*G('#16245a'),1); x=e.new(.07); x.color=(*G('#d58aa0'),1); x=e.new(.2); x.color=(*G('#5b6aac'),1); w.links.new(cr.outputs[0],w.nodes['Background'].inputs[0]); w.nodes['Background'].inputs[1].default_value=.42
    r=random.Random(6); 
    for k in range(120):
        x=r.uniform(-150,150); y=r.uniform(75,190); 
        W_=r.uniform(9,20); h=r.uniform(8,20)+ (y-70)*.09+(r.random()<.12)*r.uniform(8,20); K(x,y,0,W_,12,h,M('uz%d'%(k%4),['#59607a','#6a6880','#4b5470','#77707f'][k%4],.9),0); v=[];f=[]
        for zz in range(1,int(h/3)):
            for xx in range(int(W_/2)):
                if r.random()<.4: X=x-W_/2+1+xx*2; Z=zz*3; i=len(v); v+=[(X-.45,y-6.05,Z),(X+.45,y-6.05,Z),(X+.45,y-6.05,Z+1.2),(X-.45,y-6.05,Z+1.2)]; f.append((i,i+1,i+2,i+3))
        if v: ag(v,f,sicak((3,5)[k%2],('#ffc98a','#ffe2b8')[k%2]))
    # meydan
    K(0,-10,-.3,300,220,.28,M('asf','#23262e',.35,0,.5),0); K(0,-3,-.1,64,34,.12,M('tas','#9a958c',.32,0,.35,doku=('#aaa59b',(.5,.5,.5),0,.2)),0)
    for i in range(33): K(-32+i*2,-3,.02,.03,34,.004,siyah(.6),0)
    for i in range(18): K(0,-20+i*2,.02,64,.03,.004,siyah(.6),0)
    pn=None
    def tabela(x,y,z,w_,h): 
        K(x,y,z,w_,.25,h,siyah(.3),.02); K(x,y-.15,z+.12,w_-.24,.06,h-.24,M('ledpan','#ffffff',.5,em=.85,parti=1),0); GLOW.append((_mget('ledpan'),.85)); return [(x-w_/2+.12,y-.19,z+h-.12),(x+w_/2-.12,y-.19,z+h-.12),(x+w_/2-.12,y-.19,z+.12),(x-w_/2+.12,y-.19,z+.12)]
    def _mget(a): return bpy.data.materials[a].node_tree.nodes['Principled BSDF']
    def giris(x,y,w_,d_,h): 
        K(x,y-d_/2,h,w_,d_,.35,M('sac','#e6e0d4',.4),.03); K(x,y-d_/2,h-.03,w_-.6,d_-.5,.04,sicak(5,'#ffe2b8'),0); [K(x+a*(w_/2-.3),y-d_+.3,0,.18,.18,h,siyah(.3),.01) for a in(-1,1)]; K(x,y-d_,h+.06,w_,.05,.2,led(12),0); K(x,y-d_/2-1.2,.02,3.2,d_+4.5,.025,P(.95),0)
        [K(x,y-d_-.6+k*.4,.0,w_+2.4-k*.0,.42,.13*(k+1),M('bas','#d6d1c7',.4),.01) for k in range(0)]
    def cizgi(x,y,z,h,w_=.35): K(x,y,z,w_,.3,h,led(12),.01)
    r2=random.Random(3)
    if kademe==1:
        t=blok(-7,7,0,9,3,3.6,sd=4); pn=tabela(-1.6,-.35,7.9,9.2,2.2); giris(3.2,-.1,5,3,3.2); cizgi(7.35,-.2,.1,11.2); cam_=((-13,-25,3.2),(.4,2,5.9),33); direk(-11,-3.5,8,'tr'); direk(-8.2,-3.5,8,'p'); A=[(-11,3),(10.5,-1.5),(13,4),(-14.5,6)]
        K(-21,8,0,14,12,9,M('kom','#8a8078',.8),.05); K(20,9,0,13,12,13,M('kom2','#7b808c',.8),.05)
    elif kademe==2:
        t=blok(-9,9,0,12,6,3.6,sd=5); K(9.9,6,0,1.6,12.4,t+2.2,M('omurga','#e7e2d8',.5),.03); cizgi(9.0,-.35,.1,t+2,.3); pn=tabela(0,-.45,t+.4,13,2.9); giris(-1,-.1,8,4,3.5); cam_=((-17,-35,3.4),(.3,3,12.6),32.5); [direk(-14.5+k*4.4,-7,10.5,('tr','p')[k%2]) for k in range(2)]; A=[(-14,2),(-17,8),(13.5,-3),(16,4),(18.5,-1)]
    elif kademe==3:
        t=blok(-8,8,0,13,9,3.6,sd=6); blok(-24,-8.6,2,14,5,3.6,sd=8,fin=False); blok(8.6,24,2,14,5,3.6,sd=9,fin=False); cizgi(-8.3,-.3,.1,t+1.6,.32); cizgi(8.3,-.3,.1,t+1.6,.32); pn=tabela(0,-.5,t+.4,14,3.2); giris(0,-.1,10,5,3.8); cam_=((-19,-46,3.6),(.4,3,18.6),31.5); [direk(-18+k*5,-9,12.5,('tr','p','p')[k]) for k in range(2)]; [direk(13+k*3,-9,12.5,'p') for k in range(1)]; A=[(-20,-3),(-24,-1),(-28,4),(19,-3),(23,-1),(28,3)]
        for a in(-1,1): K(a*16.3,8,18.5,15,11.6,.05,meseY(),0); K(a*16.3,2.3,18.4,15.2,.05,1.1,cam(),0); [S(a*(10.5+k*2.2),4,19.4,.7,yesil(),(1,1,1.1),12) for k in range(6)]
    else:
        t=blok(-8,8,0,14,14,3.6,sd=7); blok(-27,-8.7,1,15,7,3.6,sd=10,fin=True); blok(8.7,27,1,15,7,3.6,sd=11,fin=True); 
        for a in(-1,1): cizgi(a*8.35,-.3,.1,t+3.2,.36); cizgi(a*27.2,.7,.1,26,.22); K(a*17.8,8,25.7,17.6,13.6,.05,meseY(),0); K(a*17.8,1.3,25.6,18,.05,1.1,cam(),0); [S(a*(11+k*2.5),3.2,26.7,.85,yesil(),(1,1,1.15),12) for k in range(6)]
        K(0,7,t,13,11,3.4,M('taç','#e7e2d8',.5),.05); K(0,1.4,t+3.3,13.6,.4,.12,led(12),0); pn=tabela(0,-.5,t-.2,15,3.6); giris(0,-.1,13,6,4.4); cam_=((-22,-60,3.8),(.2,3,28.5),32); [direk(-25+k*5.6,-12,14.5,('tr','p','tr')[k]) for k in range(3)]; [direk(15+k*5.6,-12,14.5,('p','tr')[k]) for k in range(2)]; A=[(-24,-5),(-29,-3),(-33,3),(26,-5),(31,-3),(35,3)]
        K(0,-16,.02,10,6.5,.3,mermer(),.03); K(0,-16,.25,9.2,5.7,.08,M('su','#0d2a3a',.03,0,1),0); [C(x,-16,.3,.035,2.0,M('fis','#dff3ff',.1,em=1.5),.0,n=8) for x in(-3,-1.5,0,1.5,3)]; K(0,-16,.3,9.3,.05,.05,led(),0)
    for i,(x,y) in enumerate(A): agac(x,y,6.2+i%3,i+1); K(x,y,.02,1.6,1.6,.06,siyah(),0); spot((x+.6,y-.9,.2),(x,y,5),120,'#ffe0a8',70)
    for x in range(-4,5):
        if abs(x)>0 or kademe<3: X=x*6.2; K(X,-13.5 if kademe>2 else -8.5,0,.14,.14,.85,siyah(.4),.01); K(X,-13.5 if kademe>2 else -8.5,.72,.15,.15,.08,sicak(12),0)
    r3=random.Random(kademe+20)
    for k in range(0 if kademe==1 else 9+kademe*4):
        x=r3.uniform(-14,14)*(1+.25*kademe); y=r3.uniform(-13 if kademe>2 else -5.5,-4); m=M('ins%d'%(k%5),['#20242f','#3a3431','#4c4438','#2b3a4e','#5a2f2a'][k%5],.85); K(x,y,.75,.4,.24,.68,m,.1); [K(x+a*.1,y,.02,.15,.18,.76,M('pnt','#191b22',.9),.05) for a in(-1,1)]; S(x,y,1.6,.115,M('ten','#b98563',.6),n=14); S(x,y+.02,1.65,.118,M('sac_','#231a14',.8),(1,1,.9),14)
    # otomobil
    isik((-40,-60,50),(0,0,10),9000,'#8fa8ff',40); isik((60,-30,14),(0,0,8),2500,'#ffb488',20)
    cd=bpy.data.cameras.new('k'); k=bpy.data.objects.new('k',cd); s.collection.objects.link(k); s.camera=k; k.location=cam_[0]; h=Vector(cam_[1]); d=h-k.location; k.rotation_euler=(pi/2,0,-math.atan2(d.x,d.y)); cd.sensor_fit='HORIZONTAL'; cd.lens=cam_[2]; cd.clip_end=600; cd.shift_y=(h.z-k.location.z)/math.hypot(d.x,d.y)*cd.lens/36
    X,Y=1080,1240; s.render.resolution_x=X; s.render.resolution_y=Y; bpy.context.view_layer.update(); json.dump([[wcv(s,k,Vector(p))[i] if i==0 else 1-wcv(s,k,Vector(p))[1] for i in(0,1)] for p in pn],open(HAM+ad+'.json','w')); bitir(ad,int(X*OL),int(Y*OL))
for a in sys.argv[1:]: sahne('dis'+a,int(a))
