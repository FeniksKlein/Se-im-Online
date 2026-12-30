# Başkent: gerçek oranlı, mavi saat dron görünümü. python3 sahne.py aksam|gun W H SP [kamera]
import bpy,sys,math,random,json,os
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view as w2c
MOD,W,H,SP=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]);KAM=sys.argv[5] if len(sys.argv)>5 else 'ana';G=MOD=='gun'
random.seed(11);R=random.random;U=random.uniform
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;C=S.collection
def lin(h):
    h=h.lstrip('#');r=[int(h[i:i+2],16)/255 for i in(0,2,4)];return tuple((x/12.92) if x<=.04045 else ((x+.055)/1.055)**2.4 for x in r)+(1,)
def yeni(ad):
    M=bpy.data.materials.new(ad);M.use_nodes=True;return M,M.node_tree.nodes,M.node_tree.links,M.node_tree.nodes['Principled BSDF']
def duz(ad,c,r=.6,m=0,em=0,emc=None):
    M,n,l,b=yeni(ad);b.inputs['Base Color'].default_value=lin(c);b.inputs['Roughness'].default_value=r;b.inputs['Metallic'].default_value=m
    if em:b.inputs['Emission Color'].default_value=lin(emc or c);b.inputs['Emission Strength'].default_value=em
    return M
def doku(ad,a,b_,r=.7,olc=3,derz=None,bump=.12,duvar=False):   # taş, kaplama, asfalt, çim: dünya koordinatlı gürültü + isteğe bağlı derz
    M,n,l,b=yeni(ad);g=n.new('ShaderNodeNewGeometry');sx=n.new('ShaderNodeSeparateXYZ');l.new(g.outputs['Position'],sx.inputs[0]);cm=n.new('ShaderNodeCombineXYZ')
    if duvar:
        ad_=n.new('ShaderNodeMath');l.new(sx.outputs[0],ad_.inputs[0]);l.new(sx.outputs[1],ad_.inputs[1]);l.new(ad_.outputs[0],cm.inputs[0]);l.new(sx.outputs[2],cm.inputs[1])
    else:l.new(sx.outputs[0],cm.inputs[0]);l.new(sx.outputs[1],cm.inputs[1])
    ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=olc;ns.inputs['Detail'].default_value=9;ns.inputs['Roughness'].default_value=.62;l.new(g.outputs['Position'],ns.inputs['Vector'])
    cr=n.new('ShaderNodeValToRGB');e=cr.color_ramp.elements;e[0].position=.33;e[1].position=.68;e[0].color=lin(a);e[1].color=lin(b_);l.new(ns.outputs[0],cr.inputs[0]);c=cr.outputs[0]
    if derz:
        br=n.new('ShaderNodeTexBrick');br.inputs['Scale'].default_value=1;br.inputs['Brick Width'].default_value=derz[0];br.inputs['Row Height'].default_value=derz[1];br.inputs['Mortar Size'].default_value=derz[2];br.inputs['Color1'].default_value=(1,1,1,1);br.inputs['Color2'].default_value=(.86,.86,.86,1);br.inputs['Mortar'].default_value=(.5,.5,.5,1);l.new(cm.outputs[0],br.inputs['Vector'])
        mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=1;l.new(c,mx.inputs[6]);l.new(br.outputs['Color'],mx.inputs[7]);c=mx.outputs[2]
    l.new(c,b.inputs['Base Color']);b.inputs['Roughness'].default_value=r
    if bump:bp=n.new('ShaderNodeBump');bp.inputs['Strength'].default_value=bump;bp.inputs['Distance'].default_value=.02;l.new(ns.outputs[0],bp.inputs['Height']);l.new(bp.outputs[0],b.inputs['Normal'])
    return M
MT=dict(
 trav=doku('trav','#cdbfa6','#e2d7c2',.62,5,(.34,.12,.004),.1,True),travk=doku('travk','#b3a58c','#cbbda3',.7,6,(.3,.1,.004),.1,True),kirec=doku('kirec','#d6d1c6','#e6e2d8',.6,6,(.4,.14,.003),.08,True),
 beton=doku('beton','#8b8d90','#a5a6a6',.75,7,None,.1),koyutas=doku('koyutas','#3a3d42','#50545a',.55,8,(.3,.1,.004),.1,True),cati=doku('cati','#54575c','#6c6f73',.85,9,None,.15),cati2=doku('cati2','#7d7a74','#918d86',.85,8,None,.15),
 asf=doku('asf','#26282c','#34363a',.72,22,None,.1),kald=doku('kald','#827e76','#9b968c',.75,8,(.2,.1,.006),.06),meyd=doku('meyd','#a39a8a','#bcb2a0',.6,6,(.3,.3,.006),.05),cim=doku('cim','#2f4524','#4a6235',.95,9,None,.4),toprak=doku('toprak','#36452a','#55633b',.95,2.2,None,.3),
 bronz=duz('bronz','#6e5434',.35,.85),pirinc=duz('pirinc','#b8935a',.28,.9),metal=duz('metal','#9aa0a6',.35,.8),kmetal=duz('kmetal','#2c2f33',.4,.6),beyaz=duz('beyaz','#dcdad4',.55),cizgi=duz('cizgi','#c9c9c2',.7),bordo=duz('bordo','#7c1f26',.6),kirmizi=duz('kirmizi','#b3202a',.6),bezb=duz('bezb','#f0efeb',.6),semsiye=duz('semsiye','#d8d2c4',.8),
 su=duz('su','#0e2a36',.04),govde=duz('govde','#3d3128',.9),yap1=duz('yap1','#33502a',.75),yap2=duz('yap2','#48632f',.75),yap3=duz('yap3','#2a4327',.8),yap4=duz('yap4','#5d6b34',.75),insan=duz('insan','#2b2d33',.8),insan2=duz('insan2','#6d6257',.8),
 cam=duz('cam','#1c2a36',.06,.25),camg=duz('camg','#34434f',.08,.3),far=duz('far','#fff3d8',.4,0,3 if G else 45),stop=duz('stop','#ff2a1c',.4,0,1 if G else 14),lamba=duz('lamba','#ffe2b0',.4,0,.6 if G else 60))
IS=[('#ffc885',1.0),('#ffd9a3',1.25),('#ffb764',.8),('#ffe9c8',1.3),('#ffcf94',.5),('#f0a860',.22),('#c98d4a',.12),('#ffd2a0',.32)]
for i,(c,k) in enumerate(IS):
    MT[f'w{i}']=duz(f'w{i}',c if not G else '#2b3945',.15,.1,k*(1.15 if not G else 0),c)
    if not G:
        M=MT[f'w{i}'];n=M.node_tree.nodes;l=M.node_tree.links;b=n['Principled BSDF'];g=n.new('ShaderNodeNewGeometry');ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=9;ns.inputs['Detail'].default_value=3;l.new(g.outputs['Position'],ns.inputs['Vector']);mr=n.new('ShaderNodeMapRange');mr.inputs[1].default_value=.3;mr.inputs[2].default_value=.7;mr.inputs[3].default_value=k*.45;mr.inputs[4].default_value=k*1.75;l.new(ns.outputs[0],mr.inputs[0]);l.new(mr.outputs[0],b.inputs['Emission Strength'])
for i,c in enumerate(['#c9ccd0','#1d1f23','#7a1c20','#e7e6e2','#31445c','#5d6167']):MT[f'a{i}']=duz(f'a{i}',c,.25,.4)
def ekran(ad,a,b_,k):   # LED ekran: soyut haber görüntüsü
    M,n,l,b=yeni(ad);g=n.new('ShaderNodeNewGeometry');ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=1.7;ns.inputs['Detail'].default_value=2;l.new(g.outputs['Position'],ns.inputs['Vector']);cr=n.new('ShaderNodeValToRGB');cr.color_ramp.elements[0].position=.4;cr.color_ramp.elements[1].position=.62;cr.color_ramp.elements[0].color=lin(a);cr.color_ramp.elements[1].color=lin(b_);l.new(ns.outputs[0],cr.inputs[0]);l.new(cr.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=k*(.8 if G else 1);b.inputs['Base Color'].default_value=(0,0,0,1);b.inputs['Roughness'].default_value=.2;return M
def yayin(ad,yol,x0,w,z0,h,k):
    M,n,l,b=yeni(ad);g=n.new('ShaderNodeNewGeometry');mp=n.new('ShaderNodeMapping');mp.vector_type='TEXTURE';cb=n.new('ShaderNodeSeparateXYZ');cc=n.new('ShaderNodeCombineXYZ');l.new(g.outputs['Position'],cb.inputs[0]);l.new(cb.outputs[0],cc.inputs[0]);l.new(cb.outputs[2],cc.inputs[1]);mp.inputs[1].default_value=(x0,z0,0);mp.inputs[3].default_value=(w,h,1);l.new(cc.outputs[0],mp.inputs[0]);t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(os.path.dirname(os.path.abspath(__file__))+'/'+yol);t.extension='EXTEND';l.new(mp.outputs[0],t.inputs[0]);l.new(t.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=k;b.inputs['Base Color'].default_value=(0,0,0,1);b.inputs['Roughness'].default_value=.25;return M
MT['led']=yayin('led','led1.png',3.2-1.21,2.42,.59,.92,1.5 if G else 1.15);MT['ledg']=yayin('ledg','led2.png',-1.4-.4,.8,.57,.42,1.5 if G else 1.15);MT['led2']=ekran('led2','#7a0f16','#e8564a',2.6);MT['mgz']=yayin('mgz','magaza.png',1.62+.18-.61,1.22,.832,.24,1.4 if G else 2.0);MT['mgy']=duz('mgy','#e8b23a',.35,.3);MT['ledy']=duz('ledy','#ffffff',.3,0,1.5 if G else 6)
mc=bpy.data.materials.new('scam');mc.use_nodes=True;n=mc.node_tree.nodes;l=mc.node_tree.links;n.clear();o=n.new('ShaderNodeOutputMaterial');mx=n.new('ShaderNodeMixShader');t=n.new('ShaderNodeBsdfTransparent');gl=n.new('ShaderNodeBsdfGlossy');gl.inputs['Roughness'].default_value=.03;t.inputs[0].default_value=(.86,.93,.95,1);fr=n.new('ShaderNodeFresnel');fr.inputs[0].default_value=1.5;l.new(fr.outputs[0],mx.inputs[0]);l.new(t.outputs[0],mx.inputs[1]);l.new(gl.outputs[0],mx.inputs[2]);l.new(mx.outputs[0],o.inputs[0]);MT['scam']=mc
# --- malzeme başına tek örgü
V={};
def box(m,x,y,z,sx,sy,sz,rz=0):
    v,f=V.setdefault(m,([],[]));i=len(v);a,b=sx/2,sy/2;c,s=(math.cos(rz),math.sin(rz)) if rz else (1,0)
    for zz in(z,z+sz):
        for px,py in((-a,-b),(a,-b),(a,b),(-a,b)):v.append((x+px*c-py*s,y+px*s+py*c,zz))
    f+=[(i+3,i+2,i+1,i),(i+4,i+5,i+6,i+7),(i,i+1,i+5,i+4),(i+1,i+2,i+6,i+5),(i+2,i+3,i+7,i+6),(i+3,i,i+4,i+7)]
def pri(m,p,z,h,x=0,y=0):
    v,f=V.setdefault(m,([],[]));i=len(v);n=len(p);v+=[(x+a,y+b,z) for a,b in p]+[(x+a,y+b,z+h) for a,b in p]
    f+=[tuple(range(i+n-1,i-1,-1)),tuple(range(i+n,i+2*n))]+[(i+k,i+(k+1)%n,i+n+(k+1)%n,i+n+k) for k in range(n)]
def sil(m,x,y,z,r,h,n=24,r2=None):
    v,f=V.setdefault(m,([],[]));i=len(v);r2=r if r2 is None else r2
    for q,zz in((r,z),(r2,z+h)):v+=[(x+q*math.cos(k*math.tau/n),y+q*math.sin(k*math.tau/n),zz) for k in range(n)]
    f+=[tuple(range(i+n-1,i-1,-1)),tuple(range(i+n,i+2*n))]+[(i+k,i+(k+1)%n,i+n+(k+1)%n,i+n+k) for k in range(n)]
def halka(m,x,y,z,r0,r1,h,n=72):
    v,f=V.setdefault(m,([],[]));i=len(v)
    for q,zz in((r0,z),(r1,z),(r1,z+h),(r0,z+h)):v+=[(x+q*math.cos(k*math.tau/n),y+q*math.sin(k*math.tau/n),zz) for k in range(n)]
    for a in range(4):
        b=(a+1)%4
        f+=[(i+a*n+k,i+a*n+(k+1)%n,i+b*n+(k+1)%n,i+b*n+k) for k in range(n)]
def dik(m,p,x,y,z,t):   # x-z düzleminde çokgen, y yönünde t kalınlık (kemer, alınlık)
    v,f=V.setdefault(m,([],[]));i=len(v);n=len(p);v+=[(x+a,y,z+b) for a,b in p]+[(x+a,y+t,z+b) for a,b in p]
    f+=[tuple(range(i,i+n)),tuple(range(i+2*n-1,i+n-1,-1))]+[(i+k,i+n+k,i+n+(k+1)%n,i+(k+1)%n) for k in range(n)]
def pen(p=.6):
    if R()<p:return 'w'+str(random.choice([0,0,1,2,3,4,4,5,5,6,7,7]))
    return 'cam'
def cephe(x,y,w,d,z,nk,kh,nx,ny,tas,ayak=.3,kiris=.3,p=.6,der=.035,yon='osga'):
    """Kütle: gömük camlar, önde ayak ve kiriş ızgarası (gerçek gölge derinliği)."""
    h=nk*kh;box(tas,x,y,z,w-2*der,d-2*der,h)
    for t in yon:
        n=nx if t in'oa' else ny;L=w if t in'oa' else d;a=L/n;s={'o':-1,'a':1,'s':-1,'g':1}[t]
        for i in range(n+1):
            q=-L/2+i*a;kw=a*ayak*(1 if 0<i<n else .7)
            if t in'oa':box(tas,x+max(-L/2+kw/2,min(L/2-kw/2,q)),y+s*(d/2-der/2),z,kw,der,h)
            else:box(tas,x+s*(w/2-der/2),y+max(-L/2+kw/2,min(L/2-kw/2,q)),z,der,kw,h)
        for k in range(nk+1):
            kz=z+k*kh-(kh*kiris/2 if k else 0);hh=kh*kiris*(1 if 0<k<nk else .5)
            if t in'oa':box(tas,x,y+s*(d/2-der/2),kz,w,der*.8,hh)
            else:box(tas,x+s*(w/2-der/2),y,kz,der*.8,d,hh)
        for i in range(n):
            for k in range(nk):
                q=-L/2+(i+.5)*a;m=pen(p)
                if t in'oa':box(m,x+q,y+s*(d/2-der+.004),z+k*kh+kh*kiris*.4,a*(1-ayak),.012,kh*(1-kiris))
                else:box(m,x+s*(w/2-der+.004),y+q,z+k*kh+kh*kiris*.4,.012,a*(1-ayak),kh*(1-kiris))
def catı(x,y,w,d,z,m='cati',yog=1):
    box(m,x,y,z,w-.06,d-.06,.012)
    for s in(-1,1):box('travk' if m=='cati2' else 'beton',x,y+s*(d/2-.02),z,w,.04,.07);box('travk' if m=='cati2' else 'beton',x+s*(w/2-.02),y,z,.04,d,.07)
    for _ in range(int(3*yog*max(1,w*d))):
        a,b=U(.08,.2),U(.08,.2);box(random.choice(['metal','beton','cati']),x+U(-.36,.36)*w,y+U(-.3,.3)*d,z,a,b,U(.05,.12))
ISIK=[]
def nokta(x,y,z,g,c='#ffbe7a',r=.08):ISIK.append((x,y,z,g,c,r))
def bayrak(x,y,h,k=1):
    sil('metal',x,y,0,.018,h,8,.01);w,hh=.54*k,.36*k;z=h-hh-.03
    for i in range(9):box('kirmizi',x+.01+(i+.5)*w/9,y+.02*math.sin(i*.9),z-.006*i,w/9+.002,.008,hh)
    q=[(.09*k*math.cos(a),.09*k*math.sin(a)) for a in [i*math.tau/24 for i in range(24)]];dik('bezb',q,x+w*.36,y-.035,z+hh/2,.01);q=[(a*.8+.022*k,b*.8) for a,b in q];dik('kirmizi',q,x+w*.36,y-.041,z+hh/2,.01)
    s=[((.045 if i%2==0 else .018)*k*math.cos(math.pi+i*math.pi/5),(.045 if i%2==0 else .018)*k*math.sin(math.pi+i*math.pi/5)) for i in range(10)];dik('bezb',s,x+w*.6,y-.041,z+hh/2,.01)
# --- zemin, yollar
box('toprak',0,330,-.05,900,700,.04)
BY=1.5
box('asf',0,26,-.008,BY,40,.012);box('kald',0,26,-.012,BY+.7,40,.012)
YOL=[(12.75,.62),(16.35,.72),(23.2,.8),(32.2,1.0)]
for y,g in YOL:box('kald',0,y,-.011,60,g+.44,.0118);box('asf',0,y,-.0075,60,g,.012)
for x in(-4.1,4.1):box('kald',x*1.32,24,-.0112,.95,40,.0118);box('asf',x*1.32,24,-.0074,.6,40,.012)
for i in range(120):
    y=8+i*.24
    if abs(y-19)>2.3 and all(abs(y-a)>.5 for a,_ in YOL):
        for s in(-.36,.36):box('cizgi',s,y,.0046,.018,.11,.001)
box('cim',0,14.55,.004,.2,2.7,.03);box('cim',0,27.6,.004,.26,7.6,.03);box('cim',0,10.6,.004,.2,3.4,.03)
for y,g in YOL:
    for i in range(130):
        x=-15+i*.24
        if abs(x)>1.05:box('cizgi',x,y,.0046,.11,.014,.001)
    for s in(-1,1):
        for i in range(8):box('cizgi',s*.0+(-.62+i*.178),y+s*(g/2+.12),.0048,.09,.16,.001)
# --- MECLİS
def meclis(x=0,y=38.6):
    box('kald',x,y-1.2,0,15.5,8.4,.03);box('meyd',x,y-3.6,.03,6.6,2.8,.02);box('cim',x-5.3,y-3.4,.03,3.6,2.6,.05);box('cim',x+5.3,y-3.4,.03,3.6,2.6,.05)
    pass
    for s in(-1,1):
        cephe(x+s*4.75,y+.35,4.6,2.0,.1,3,.5,17,5,'trav',.36,.22,.72,.09);box('trav',x+s*4.75,y+.35,1.6,4.8,2.2,.14);catı(x+s*4.75,y+.35,4.6,2.0,1.74,'cati2',.5)
        cephe(x+s*7.3,y-.3,1.3,3.1,.1,3,.44,4,9,'trav',.36,.24,.6,.08);box('trav',x+s*7.3,y-.3,1.42,1.45,3.25,.12);catı(x+s*7.3,y-.3,1.3,3.1,1.54,'cati2',.5)
    box('trav',x,y+.7,.1,5.2,2.6,2.3);box('trav',x,y+.1,2.4,5.7,4.0,.2);box('travk',x,y+.1,2.58,5.4,3.7,.06);box('trav',x,y+.9,2.6,3.4,1.9,.5);box('trav',x,y+.9,3.1,3.6,2.1,.1);catı(x,y+.9,3.4,1.9,3.2,'cati2',.4)
    for i in range(10):
        q=x-2.5+i*(5/9);box('trav',q,y-1.55,.3,.2,.34,2.12);box('travk',q,y-1.55,.3,.26,.4,.08);box('travk',q,y-1.55,2.32,.26,.4,.08)
    for i in range(9):
        q=x-2.5+(i+.5)*(5/9)
        for k in range(4):box(pen(.95),q,y-.62,.4+k*.46,.38,.02,.42)
        box('bronz',q,y-.64,.3,.42,.02,.05)
    for i in range(9):box('trav',x,y-1.95-i*.09,.3-i*.03,5.6+i*.08,.12,.03)
    box('trav',x,y-1.3,.05,5.7,1.4,.25)
    for i in range(9):nokta(x-2.2+i*.55,y-1.05,.5,26,'#ffc98c',.1)
    for s in(-1,1):
        for i in range(5):nokta(x+s*(3.1+i*.85),y-.95,.2,12,'#ffc183',.1)
        nokta(x+s*7.3,y-2.15,.2,14,'#ffc183',.1);bayrak(x+s*3.4,y-2.8,2.9,1.5)
# --- ANITKABİR (1 birim yaklaşık 4,2 m): 8x14 kare ayaklı mozole, merdiven, tören meydanı, revaklar, kuleler, Aslanlı Yol
def ell(m,x,y,z,a,b,c,rz=0,ry=0,n=14,k=9):
    v,f=V.setdefault(m,([],[]));i=len(v);cs,sn=math.cos(rz),math.sin(rz);cy,sy=math.cos(ry),math.sin(ry)
    for j in range(k+1):
        t=math.pi*j/k
        for q in range(n):
            p=q*math.tau/n;X=a*math.sin(t)*math.cos(p);Y=b*math.sin(t)*math.sin(p);Z=c*math.cos(t);X,Z=X*cy+Z*sy,-X*sy+Z*cy;v.append((x+X*cs-Y*sn,y+X*sn+Y*cs,z+Z))
    f+=[(i+j*n+q,i+(j+1)*n+q,i+(j+1)*n+(q+1)%n,i+j*n+(q+1)%n) for j in range(k) for q in range(n)]
def ss(t):t=max(0,min(1,t));return t*t*(3-2*t)
def tepe_z(x,y):
    a=ss((21-abs(x))/8)*ss((y-47.5)/6)*ss((104-y)/14);b=ss((y-51.5)/3)*ss((62-y)/4)*ss((-9-x)/2)*ss((x+36)/4);return 2.05*max(a,b)
def aslan(x,y,z,s):
    box('trav',x,y,z,.5,.78,.16);y0=y;z+=.16
    ell('travk',x,y+.06,z+.15,.15,.32,.16);ell('travk',x,y-.2,z+.3,.15,.15,.17);ell('travk',x,y-.31,z+.29,.08,.09,.08)
    for q in(-1,1):ell('travk',x+q*.1,y-.28,z+.05,.05,.17,.05);ell('travk',x+q*.15,y+.22,z+.1,.07,.15,.1)
def kule(x,y,z):
    box('trav',x,y,z,1.5,1.5,1.62);box('travk',x,y,z+1.62,1.66,1.66,.08);sil('cati2',x,y,z+1.7,1.12,.42,4,.04) if 0 else None
    v,f=V.setdefault('travk',([],[]));i=len(v);v+=[(x-.8,y-.8,z+1.7),(x+.8,y-.8,z+1.7),(x+.8,y+.8,z+1.7),(x-.8,y+.8,z+1.7),(x,y,z+2.2)];f+=[(i,i+1,i+4),(i+1,i+2,i+4),(i+2,i+3,i+4),(i+3,i,i+4)]
    sil('bronz',x,y,z+2.15,.03,.62,8,.004);ell('bronz',x,y,z+2.42,.07,.07,.05)
    box('kmetal',x,y-.755,z,.42,.02,.95);box('w4',x,y-.768,z+.02,.34,.01,.86)
def anitkabir(yo=70):
    v,f=V.setdefault('cim',([],[]));i0=len(v);nx,ny=96,72
    for j in range(ny+1):
        for i in range(nx+1):x=-40+i*66/nx;y=46+j*62/ny;v.append((x,y,tepe_z(x,y)-.02))
    f+=[(i0+j*(nx+1)+i,i0+j*(nx+1)+i+1,i0+(j+1)*(nx+1)+i+1,i0+(j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)]
    z=2.1;box('travk',0,yo-7.2,.6,23,15.4,z-.6);box('meyd',0,yo-7.4,z,19,13.4,.02);box('trav',0,yo+7.5,.6,17,17,z-.55)
    # tören meydanı döşemesinde kilim desenli kuşaklar
    for i in range(-4,5):box('kiremit',i*2,yo-7.4,z+.02,.12,13,.004)
    for j in range(5):box('kiremit',0,yo-13+j*2.6,z+.02,18.4,.12,.004)
    P=z+1.25;w,d=9.9,13.6;cy=yo+d/2
    for i in range(16):box('trav',0,yo-.12-i*.21,z,8.2,.24,1.25*(1-(i+1)/17))
    for q in(-1,1):
        box('trav',q*5.05,yo-1.55,z,1.9,3.3,.95);box('travk',q*5.05,yo-3.215,z+.12,1.6,.02,.7)
        for i in range(9):box('trav',q*5.05-.7+i*.175,yo-3.23,z+.16,.09,.02,U(.35,.6))
    box('trav',0,yo-1.75,z+.4,.62,.5,.62);box('travk',0,yo-2.0,z+.5,.4,.02,.4)
    box('trav',0,cy,z,w+.9,d+.6,1.25);box('trav',0,cy,P,w+.34,d+.34,.1)
    H=3.43;c=.44
    box('trav',0,cy,P+.1,w-2.5,d-2.5,H)
    for i in range(8):
        x=-w/2+c/2+i*(w-c)/7
        for y in(yo+c/2,yo+d-c/2):box('trav',x,y,P+.1,c,c,H)
    for i in range(1,13):
        y=yo+c/2+i*(d-c)/13
        for q in(-1,1):box('trav',q*(w/2-c/2),y,P+.1,c,c,H)
    box('trav',0,cy,P+.1+H,w+.1,d+.1,.36);box('travk',0,cy,P+.46+H,w-.04,d-.04,.07);box('trav',0,cy,P+.53+H,w+.24,d+.24,.17);box('cati2',0,cy,P+.7+H,w-.1,d-.1,.02)
    # ön duvar: ortada tunç kapı ve pencereler, iki yanda yazıtlar
    fy=yo+1.25
    for q in(-1,0,1):box('bronz',q*1.36,fy-.02,P+.1,.94,.05,2.9);box('w2',q*1.36,fy-.05,P+.16,.8,.012,2.74)
    for q in(-1,0,1):
        for k in range(1,6):box('bronz',q*1.36,fy-.062,P+.1+k*.47,.8,.012,.035)
        for k in(-1,0,1):box('bronz',q*1.36+k*.2,fy-.062,P+.16,.03,.012,2.74)
    for q in(-1,1):
        box('travk',q*2.95,fy-.015,P+.55,1.05,.04,2.1)
        for k in range(17):box('pirinc',q*2.95,fy-.04,P+2.5-k*.112,U(.74,.88),.008,.03)
    # revaklar ve kuleler
    for q in(-1,1):
        x=q*10.1;box('trav',x+q*.55,yo-7,z,.2,10.6,1.25);box('trav',x,yo-7,z+1.25,1.5,10.6,.14);box('cati2',x,yo-7,z+1.39,1.4,10.4,.02)
        for i in range(19):box('trav',x-q*.55,yo-12.1+i*.567,z,.17,.17,1.25)
        for i in range(5):nokta(x,yo-11.4+i*2.2,z+.7,22,'#ffc98c',.12)
        kule(q*10.2,yo-13.2,z);kule(q*10.2,yo-.9,z);kule(q*10.2,yo+3.2,z)
    kule(-7.6,yo-14.2,z);kule(-3.4,yo-14.2,z);bayrak(-5.5,yo-14.4,1,1)if 0 else None
    # bayrak direği
    X,Y=-5.5,yo-14.1;box('trav',X,Y,z,.7,.7,.3);sil('metal',X,Y,z,.05,6.6,10,.025)
    n0={k:len(v_[0]) for k,v_ in V.items()};bayrak(X,Y,2.4,4.2)
    for k,(vv,_) in V.items():
        for i in range(n0.get(k,0),len(vv)):a=vv[i];vv[i]=(a[0],a[1],a[2]+z+4.15)
    # Aslanlı Yol: 24 aslan, 12 çift
    box('meyd',-23,yo-13.4,.9,25,2.2,z-.9+.02)
    for i in range(12):
        for q in(-1,1):aslan(-12.4-i*1.75,yo-13.4+q*1.05,z+.02,1)
    for q in(-1,1):kule(-35,yo-13.4+q*1.9,z)
    # ışıklandırma
    for i in range(7):nokta(-w/2+(i+.5)*w/7,yo+.75,P+.3,120,'#ffdcae',.12)
    for q in(-1,1):
        for i in range(9):nokta(q*(w/2-.75),yo+1.2+i*1.4,P+.3,80,'#ffd9a8',.12)
        nokta(q*7.4,yo-4.2,z+.35,520,'#ffe2ba',.3);nokta(q*3.4,yo-5.2,z+.3,360,'#ffe2ba',.3)
        nokta(q*5.05,yo-3.7,z+.15,16,'#ffd6a0',.1)
    for i in range(8):nokta(-12.4-i*2.6,yo-13.4,z+.5,26,'#ffd2a0',.15)
anitkabir()
# --- ATLI ANIT (tunç): Meclis'in önünde, traverten kaide üstünde
def atli(x0,y0,z0,s,yaw):
    m='_atli';E=lambda x,y,z,a,b,c,ry=0,rz=0:ell(m,x,y,z,a,b,c,rz,ry,20,14)
    def uz(p,q,r0,r1,n=9):
        for i in range(n+1):k=i/n;a=[p[j]*(1-k)+q[j]*k for j in range(3)];R0=r0*(1-k)+r1*k;E(a[0],a[1],a[2],R0,R0,R0)
    # at: gövde +x yönüne bakar
    E(0,0,.62,.3,.125,.135);E(.2,0,.63,.15,.125,.16);E(-.22,0,.64,.155,.13,.155);uz((.26,0,.7),(.46,0,.97),.105,.058);uz((.45,0,.985),(.6,0,.86),.058,.034,8)
    for q in(-1,1):uz((.43,q*.03,1.02),(.425,q*.035,1.075),.016,.006,3)
    uz((.24,0,.84),(.42,0,1.03),.035,.03,8)
    uz((.26,.07,.55),(.28,.07,.32),.052,.03);uz((.28,.07,.32),(.27,.07,.05),.027,.022);E(.285,.07,.03,.042,.032,.03)
    uz((.27,-.07,.55),(.42,-.07,.45),.052,.032);uz((.42,-.07,.45),(.4,-.07,.24),.027,.021);E(.4,-.07,.21,.035,.028,.035)
    for q,dx in((1,0),(-1,-.1)):uz((-.26+dx*.3,q*.075,.57),(-.24+dx,q*.075,.38),.075,.04);uz((-.24+dx,q*.075,.38),(-.33+dx,q*.075,.27),.038,.028);uz((-.33+dx,q*.075,.27),(-.3+dx,q*.075,.05),.026,.022);E(-.285+dx,q*.075,.03,.042,.032,.03)
    uz((-.36,0,.7),(-.46,0,.55),.03,.045);uz((-.46,0,.55),(-.47,0,.28),.045,.016)
    # süvari: dik oturuş, pelerin, kalpak
    E(0,0,.79,.12,.115,.08);uz((0,0,.82),(.015,0,1.1),.082,.095);E(.01,0,1.1,.075,.135,.06);uz((.015,0,1.14),(.02,0,1.2),.035,.033,4);E(.028,0,1.245,.048,.041,.058);uz((.02,0,1.275),(.018,0,1.325),.05,.046,5)
    for q in(-1,1):uz((.02,q*.1,.8),(.17,q*.155,.63),.06,.045);uz((.17,q*.155,.63),(.11,q*.155,.38),.042,.03);uz((.1,q*.155,.36),(.18,q*.16,.35),.026,.02,5)
    uz((.01,.13,1.09),(.05,.17,.94),.04,.033);uz((.05,.17,.94),(.2,.07,.9),.032,.024);uz((.01,-.13,1.09),(.0,-.18,.94),.04,.033);uz((.0,-.18,.94),(.12,-.17,.84),.032,.024)
    uz((-.06,0,1.08),(-.16,0,.72),.07,.1);uz((-.05,.07,1.06),(-.15,.1,.7),.05,.06);uz((-.05,-.07,1.06),(-.15,-.1,.7),.05,.06)
    v,f=V.pop(m);me=bpy.data.meshes.new('atli');me.from_pydata(v,[],f);o=bpy.data.objects.new('atli',me);C.objects.link(o);md=o.modifiers.new('r','REMESH');md.mode='VOXEL';md.voxel_size=.0085;md.use_smooth_shade=True;sm=o.modifiers.new('s','SMOOTH');sm.factor=.5;sm.iterations=5;me.materials.append(MT['tunc'])
    o.scale=(s,s,s);o.location=(x0,y0,z0);o.rotation_euler.z=yaw
MT['tunc']=duz('tunc','#5a4630',.42,.75)
def anit_meclis(x=0,y=33.95):
    sil('kald',x,y,.0,1.15,.05,64);sil('trav',x,y,.05,.98,.07,64);sil('trav',x,y,.12,.82,.07,64);a=math.radians(-62)
    box('trav',x,y,.19,1.02,.6,.12,a);box('trav',x,y,.31,.9,.48,.72,a);box('travk',x,y,1.03,1.0,.58,.07,a);atli(x,y,1.1,.98,a)
    for i in range(5):q=-math.pi/2+(i-2)*.55;nokta(x+.92*math.cos(q),y+.92*math.sin(q),.26,9,'#ffd9a6',.08)
anit_meclis()
def yazi(t,x,y,z,b,m,al='CENTER'):
    cu=bpy.data.curves.new('y','FONT');cu.body=t;cu.size=b;cu.extrude=.012;cu.align_x=al;cu.font=bpy.data.fonts.load('/usr/share/fonts/opentype/inter/InterDisplay-SemiBold.otf');cu.space_character=1.06;o=bpy.data.objects.new('y',cu);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=(math.pi/2,0,0);cu.materials.append(MT[m])
yazi('EGEMENLİK KAYITSIZ ŞARTSIZ MİLLETİNDİR',0,36.6,2.44,.178,'bronz')
# --- DEVLET: iki katlı revak, geniş saçak
def devlet(x=-3.55,y=26.6):
    box('kald',x,y-.3,0,5.2,4.6,.03);box('meyd',x,y-1.75,.03,3.0,1.2,.02);box('cim',x-1.95,y-1.9,.03,.9,1.1,.04);box('cim',x+1.95,y-1.9,.03,.9,1.1,.04)
    box('trav',x,y+.35,.05,4.5,2.5,.12)
    for z,w,d,h in((.17,4.1,2.2,.82),(1.08,3.0,1.6,.62)):
        box('kirec',x,y+.4,z,w-.7,d-.7,h);nx=int(w/.23)
        for i in range(nx):box(pen(.9),x-(w-.7)/2+(i+.5)*(w-.7)/nx,y+.4-(d-.7)/2-.006,z+.06,(w-.7)/nx*.74,.012,h-.14)
        for s in(-1,1):
            for i in range(6):box(pen(.8),x+s*((w-.7)/2+.006),y+.4-(d-.7)/2+(i+.5)*(d-.7)/6,z+.06,.012,(d-.7)/6*.7,h-.14)
        nc=int(w/.29)
        for i in range(nc+1):
            q=x-w/2+.08+i*(w-.16)/nc
            for s in(-1,1):box('kirec',q,y+.4+s*(d/2-.08),z,.07,.07,h)
        for i in range(1,6):
            for s in(-1,1):box('kirec',x+s*(w/2-.08),y+.4-d/2+.08+i*(d-.16)/6,z,.07,.07,h)
        box('kirec',x,y+.4,z+h,w+.02,d+.02,.05);box('bronz',x,y+.4,z+h+.05,w+.42,d+.42,.035);box('kirec',x,y+.4,z+h+.085,w+.3,d+.3,.03)
        for i in range(7):nokta(x-w*.42+i*w*.14,y+.4-d/2+.2,z+.12,7,'#ffc88c',.06)
    box('cati',x,y+.4,1.8,2.9,1.5,.05);box('kirec',x,y+.45,1.84,1.3,.8,.16);box('bronz',x,y+.45,2.0,1.6,1.1,.03)
    for i in range(6):box('trav',x,y-1.0-i*.07,.17-i*.025,1.5,.08,.025)
    for s in(-1,1):bayrak(x+s*1.25,y-1.55,1.7,.95)
# --- MEDYA: cam kütle, dev ekran, verici
def medya(x=3.55,y=26.6):
    box('kald',x,y-.3,0,5.2,4.6,.03);box('cim',x-1.9,y-1.8,.03,.9,1.0,.04)
    cephe(x-.35,y+.35,3.4,2.0,.05,5,.32,17,10,'kmetal',.12,.14,.62,.03);catı(x-.35,y+.35,3.4,2.0,1.65,'cati',.9)
    for i in range(18):box('metal',x-.35-1.7+i*.2,y-.69,.35,.018,.09,1.32)
    box('kmetal',x-.35,y-.76,.55,2.5,.1,1.0);box('led',x-.35,y-.815,.59,2.42,.01,.92);pass
    box('koyutas',x+1.75,y+.2,.05,.9,1.3,.55);catı(x+1.75,y+.2,.9,1.3,.6)
    tx,ty=x+1.75,y+.35
    for i in range(11):
        z=.62+i*.27;r=.2-.013*i
        for a in range(4):
            q=a*math.pi/2+.785;box('metal' if i%4 else 'bordo',tx+r*math.cos(q),ty+r*math.sin(q),z,.016,.016,.275)
        for a in range(4):
            q=a*math.pi/2;box('metal',tx+r*.7*math.cos(q),ty+r*.7*math.sin(q),z,.012 if a%2==0 else r*1.42,r*1.42 if a%2==0 else .012,.012)
    sil('metal',tx,ty,3.55,.012,.55,8);sil('stop',tx,ty,4.1,.022,.04,8)
    for dx,dy in((-1.3,.5),(-.7,.75),(.4,.6)):sil('beyaz',x+dx,y+dy,1.72,.05,.16,8);sil('beyaz',x+dx,y+dy-.03,1.86,.06,.07,20,.2)
    nokta(x-.35,y-1.5,.7,40,'#8fc0ff',.5)
# --- PARTİ
def parti(x=-2.72,y=19.15):
    box('kald',x,y-.2,0,3.0,3.1,.03);box('cim',x-1.1,y-1.1,.03,.55,.9,.04)
    cephe(x-.12,y+.2,1.95,1.5,.05,7,.27,9,7,'kirec',.2,.34,.58,.04);catı(x-.12,y+.2,1.95,1.5,1.95,'cati2',1.2)
    box('koyutas',x+.72,y-.1,.05,.62,1.2,2.2)
    for k in range(7):
        for i in range(3):box(pen(.8),x+.72-.2+i*.2,y-.706,.16+k*.29,.17,.012,.24)
    box('bordo',x-.55,y-.585,.62,.34,.012,1.18);s=[((.075 if i%2==0 else .03)*math.cos(math.pi/2+i*math.pi/5),(.075 if i%2==0 else .03)*math.sin(math.pi/2+i*math.pi/5)) for i in range(10)];dik('bezb',s,x-.55,y-.6,1.52,.006)
    box('bronz',x+.1,y-.72,.42,.9,.34,.025);nokta(x+.1,y-.75,.3,7);nokta(x-.55,y-.95,.25,9,'#ffd2a0');nokta(x+.72,y-.95,.2,9,'#ffd2a0')
    for i in(-1,0,1):bayrak(x-.12+i*.32,y-1.15,.95,.5)
# --- SEÇİM: meydanda ışıklı cam sandık yapısı
def secim(x=0,y=19.2):
    halka('kald',x,y,-.006,1.9,2.62,.012);sil('asf',x,y,-.0065,2.45,.013,96);sil('kald',x,y,.0,1.72,.04,96);sil('meyd',x,y,.03,1.62,.025,96);halka('koyutas',x,y,.05,1.12,1.42,.035);halka('su',x,y,.07,1.15,1.39,.02);halka('cim',x,y,.045,1.46,1.6,.05)
    for i in range(3):box('trav',x,y,.055+i*.04,1.62-i*.16,1.62-i*.16,.04)
    a=.56;z=.175;h=1.05
    for s in(-1,1):box('scam',x+s*a,y,z,.012,a*2,h);box('scam',x,y+s*a,z,a*2,.012,h)
    for s in(-1,1):
        for t in(-1,1):box('pirinc',x+s*a,y+t*a,z,.03,.03,h)
    
    for q in(-1,1):box('pirinc',x+q*a,y,z+h,.05,a*2+.05,.04);box('pirinc',x,y+q*a,z+h,a*2+.05,.05,.04)
    box('scam',x,y,z+h+.01,a*2,a*2,.012);box('kirec',x,y,z+h+.012,.84,.26,.05);box('kmetal',x,y,z+h+.0625,.62,.06,.003)
    for i in range(420):
        r=a*.86;k=i/420;box('zarf',x+U(-r,r),y+U(-r,r),z+.01+k*.46*(1-.25*R()),.16,.105,.004,U(0,3.1))
    e=(x,y-.0,z+h+.02);dik('zarf',[(-.24,0),(.24,0),(.24,.3),(-.24,.3)],x,y-.004,z+h+.02,.008)
    nokta(x,y,z+h-.12,22 if not G else 1,'#ffe0b0',.25)
    for i in range(8):q=i*math.tau/8+.39;nokta(x+1.28*math.cos(q),y+1.28*math.sin(q),.14,2.2,'#ffd6a0',.04)
MT['zarf']=duz('zarf','#f1ece0',.7,0,.3 if G else .55,'#ffe6c0')
# --- TOPLUM: yuvarlak kültür merkezi
def toplum(x=2.78,y=19.15):
    box('kald',x,y-.2,0,3.0,3.1,.03);sil('meyd',x,y+.05,.03,1.32,.02,72);r=.98
    sil('kirec',x,y+.1,.05,r-.16,.98,64)
    for i in range(44):
        q=i*math.tau/44;box('kirec',x+r*math.cos(q),y+.1+r*math.sin(q),.05,.05,.13,1.0,q+math.pi/2)
        for k in range(2):box(pen(.85),x+(r-.15)*math.cos(q+.07),y+.1+(r-.15)*math.sin(q+.07),.12+k*.47,.09,.012,.4,q+.07+math.pi/2)
    sil('kirec',x,y+.1,1.05,r+.12,.07,72);sil('bronz',x,y+.1,1.12,r+.05,.02,72);sil('cati2',x,y+.1,1.14,r-.1,.05,72);sil('kirec',x,y+.1,1.19,.42,.14,48);sil('w1',x,y+.1,1.33,.36,.02,48)
    for i in range(12):q=-math.pi/2+(i-5.5)*.2;nokta(x+(r-.07)*math.cos(q),y+.1+(r-.07)*math.sin(q),.14,2.6,'#ffc88c',.04)
    box('cim',x+1.05,y-1.15,.03,.7,.7,.04);box('cim',x-1.05,y-1.15,.03,.6,.7,.04);sil('koyutas',x,y-1.3,.03,.3,.07,40);sil('su',x,y-1.3,.09,.26,.02,40)
# --- EKONOMİ: iki kule ve banka
def ekonomi(x=-2.22,y=14.6):
    box('kald',x,y-.1,0,2.7,2.5,.03)
    cephe(x-.62,y+.42,.78,.78,.05,13,.135,8,8,'kmetal',.1,.16,.55,.02);catı(x-.62,y+.42,.78,.78,1.81);box('kmetal',x-.62,y+.42,1.82,.4,.4,.14)
    cephe(x+.28,y+.5,.72,.7,.05,10,.14,7,7,'metal',.12,.2,.55,.02);catı(x+.28,y+.5,.72,.7,1.46)
    box('trav',x+.05,y-.52,.03,1.9,.95,.08);box('trav',x+.05,y-.42,.1,1.66,.68,.52)
    for i in range(8):sil('trav',x-.71+i*.217,y-.88,.11,.034,.5,18);box('travk',x-.71+i*.217,y-.88,.1,.09,.09,.025);box('travk',x-.71+i*.217,y-.88,.585,.09,.09,.025)
    for i in range(7):box(pen(.95),x-.6+i*.217,y-.766,.14,.12,.012,.4)
    box('trav',x+.05,y-.52,.61,1.86,.92,.09);dik('trav',[(-.93,0),(.93,0),(0,.24)],x+.05,y-.98,.7,.92);sil('pirinc',x+.05,y-1.0,.77,.001,.001,3)
    q=[(.07*math.cos(i*math.tau/28),.07*math.sin(i*math.tau/28)) for i in range(28)];dik('pirinc',q,x+.05,y-.995,.79,.02)
    for i in range(4):nokta(x-.55+i*.4,y-.83,.16,2.4,'#ffc88c',.04)
    for i in range(3):box('trav',x+.05,y-1.02-i*.05,.08-i*.025,1.7,.06,.025)
# --- SOHBET: kemerli tarihî çarşı ve teras
def kemer(m,x,y,z,w,h,n,t):
    a=w/n
    for i in range(n):
        c=a*.33;q=[(-a/2,0),(-c,0),(-c,h*.5)]+[(c*math.cos(math.pi-k*math.pi/12),h*.5+c*math.sin(math.pi-k*math.pi/12)) for k in range(13)]+[(c,h*.5),(c,0),(a/2,0),(a/2,h),(-a/2,h)]
        # iki parça: sol ve sağ yarı (içbükey çokgen yerine)
        sol=[(-a/2,0),(-c,0),(-c,h*.5)]+[(c*math.cos(math.pi-k*math.pi/12),h*.5+c*math.sin(math.pi-k*math.pi/12)) for k in range(7)]+[(0,h),(-a/2,h)];dik(m,sol,x-w/2+(i+.5)*a,y,z,t);dik(m,[(-p,r) for p,r in sol][::-1],x-w/2+(i+.5)*a,y,z,t)
def sohbet(x=2.22,y=14.6):
    box('kald',x,y-.1,0,2.7,2.5,.03);box('meyd',x,y-.62,.03,2.5,1.2,.015)
    box('travk',x,y+.62,.05,2.2,.7,1.0);kemer('travk',x,y+.08,.05,2.2,.55,9,.08);kemer('travk',x,y+.12,.62,2.2,.42,12,.06);box('travk',x,y+.2,.58,2.26,.3,.05);box('travk',x,y+.52,1.04,2.34,1.0,.06)
    for i in range(9):box(pen(1),x-1.1+(i+.5)*2.2/9,y+.265,.08,.2,.012,.44)
    for i in range(12):box(pen(.75),x-1.1+(i+.5)*2.2/12,y+.265,.66,.12,.012,.32)
    v=[(-1.2,0),(1.2,0)];dik('kiremit',[(-1.2,0),(1.2,0),(1.05,.2),(-1.05,.2)],x,y+.1,1.1,.86)
    for i in range(5):nokta(x-.88+i*.44,y+.17,.45,1.6,'#ffbf78',.04)
    for dx,dy in((-.95,-.35),(-.42,-.55),(.12,-.32),(.62,-.6),(1.05,-.3),(-.7,-.95),(.3,-.98),(.95,-1.0)):
        X,Y=x+dx,y+dy;sil('kmetal',X,Y,.04,.008,.36,6);sil('semsiye',X,Y,.36,.2,.075,8,.01);sil('beyaz',X,Y,.15,.065,.01,14);nokta(X,Y,.3,.7,'#ffb469',.03)
        for a in range(3):q=a*2.1+R();box(random.choice(['insan','insan2','bordo']),X+.12*math.cos(q),Y+.12*math.sin(q),.045,.035,.035,.1,q)
MT['kiremit']=doku('kiremit','#6b4334','#855442',.85,14,(.05,.05,.01),.2)
# --- GÜNDEM: gazete binası, haber bandı
def gundem(x=-1.62,y=11.25):
    box('kald',x,y-.05,0,1.95,1.9,.03);cephe(x-.05,y+.2,1.5,1.05,.05,5,.21,9,6,'koyutas',.2,.26,.72,.03);catı(x-.05,y+.2,1.5,1.05,1.1,'cati',1.5)
    box('kmetal',x-.05,y+.2,.3,1.6,1.15,.1);box('led2',x-.05,y+.2,.31,1.612,1.162,.08)
    for i in range(16):
        w=U(.03,.1);box('ledy',x-.8+i*.1,y-.384,.335,w*.8,.003,.028)
    box('kmetal',x+.22,y-.35,.55,.84,.05,.46);box('ledg',x+.22,y-.377,.57,.8,.006,.42)
    box('bronz',x-.5,y-.44,.26,.4,.2,.015);nokta(x+.2,y-.75,.4,5,'#9cc4ff',.2);nokta(x-.5,y-.5,.2,1.2)
# --- HESABIM: konut
def ev(x=1.62,y=11.2):
    box('kald',x,y-.05,0,1.95,1.9,.03);box('cim',x,y-.05,.03,1.86,1.8,.03);box('meyd',x,y-.5,.055,1.4,.42,.012)
    box('kirec',x+.05,y+.35,.05,1.3,.72,.38);box('kirec',x+.05,y+.35,.43,1.7,1.1,.035);box('koyutas',x-.42,y+.36,.05,.3,.76,.72);box('kirec',x+.22,y+.42,.46,.95,.58,.33);box('kirec',x+.18,y+.4,.79,1.32,.92,.035);box('bronz',x+.18,y+.4,.785,1.34,.94,.008)
    for i in range(6):box('w1' if i%3 else 'w0',x-.18+i*.15,y-.016,.09,.135,.012,.3)
    for i in range(5):box(pen(.8),x-.13+i*.17,y+.126,.52,.145,.012,.22)
    box('ahsap',x+.6,y-.02,.05,.16,.02,.36)
    for i in range(9):box('metal',x-.2+i*.105,y-.17,.465,.006,.006,.09)
    box('metal',x+.22,y-.17,.555,.86,.008,.008)
    # 30.12.2026: Hesabım alt menüde zaten var, bina Mağaza oldu (Ercan). Çatıda ışıklı tabela, çizgili tente, kırmızı halı, hediye kutuları
    box('kmetal',x+.18,y-.05,.825,1.24,.03,.262);box('mgz',x+.18,y-.069,.832,1.22,.006,.24);box('bronz',x+.18,y-.05,1.087,1.26,.045,.012)
    for i in range(14):box('kirmizi' if i%2==0 else 'bezb',x-.66+i*.1,y-.25,.43,.1,.12,.012);box('kirmizi' if i%2==0 else 'bezb',x-.66+i*.1,y-.31,.375,.1,.008,.06)
    box('bordo',x+.15,y-.56,.07,.24,.7,.006)
    for q,r,s,m in((-.32,-.52,.13,'kirmizi'),(-.2,-.62,.09,'bezb'),(.56,-.5,.14,'bezb'),(.7,-.6,.1,'kirmizi'),(.5,-.66,.08,'mgy')):
        box(m,x+q,y+r,.067,s,s,s*.8);k_='mgy' if m!='mgy' else 'kirmizi';box(k_,x+q,y+r,.066,s*.2,s*1.03,s*.83);box(k_,x+q,y+r,.066,s*1.03,s*.2,s*.83)
    nokta(x+.15,y-.45,.36,3.2,'#ffd08a',.08);nokta(x+.18,y-.35,1.0,2.2,'#ffcf62',.1)
    for s in(-1,1):box('beton',x+s*.92,y-.05,.04,.03,1.8,.14)
    box('beton',x-.4,y-.94,.04,1.05,.03,.14);box('beton',x+.72,y-.94,.04,.42,.03,.14)
MT['ahsap']=duz('ahsap','#6b4a2e',.5);MT['havuz']=duz('havuz','#1d6f86',.04,0,0 if G else .5,'#3fb6d6')
meclis();devlet();medya();parti();secim();toplum();ekonomi();sohbet();gundem();ev()
# --- çevre dokusu: sıradan kent
def blok(x,y,o=1):
    w,d=U(.9,1.7)*o,U(.8,1.3)*o;k=random.choice([4,5,5,6,7]);kh=.19*o;cephe(x,y,w,d,.02,k,kh,max(4,int(w/.24/o)),max(3,int(d/.26/o)),random.choice(['beton','travk','kirec','beton','travk']),.42,.42,.2 if not G else 0,.02,'osg');catı(x,y,w,d,.02+k*kh,random.choice(['cati','cati2']),.8)
for y in(9.4,11.1,14.5):
    for s in(-1,1):blok(s*U(3.55,3.7),y+U(-.1,.1),.95)
for y in(18.2,20.4,25.4,28.2,30.3):
    for s in(-1,1):
        for i in range(3):blok(s*(6.75+i*1.95+U(-.1,.1)),y+U(-.1,.1),1.05)
for y in(35,37.6,40.4):
    for s in(-1,1):
        for i in range(4):blok(s*(9.9+i*2.3),y+U(-.2,.2),1.2)
for yy in range(15):
    y=50+yy*2.7+yy*yy*.12
    for i in range(-13,14):
        if R()<.86 and not(-37<i*2.25*(1+yy*.035)<23 and 45<y<107):blok(i*2.25*(1+yy*.035)+U(-.4,.4),y+U(-.5,.5),1.25+yy*.05)
for _ in range(3600):
    y=118+(R()**1.5)*330;x=U(-1,1)*(26+y*.32);w=U(1.6,3.6);h=U(.9,2.2)*(1.9 if R()<.06 else 1);box(random.choice(['beton','travk','cati2']),x,y,0,w,U(1.6,3),h)
    for _k in range(random.choice([0,1,2,3,4])):box('w'+str(random.choice([0,2,4,7])),x+U(-.42,.42)*w,y-1.52,U(.15,.9)*h,.2+y*.0009,.02,.16+y*.0007)
for j,(yy,hh) in enumerate(((470,9),(560,21))):
    v,f=V.setdefault('tepe',([],[]));i0=len(v);n_=140
    for i in range(n_+1):
        x=-330+i*660/n_;h=hh*(.55+.28*math.sin(x*.013+j*2.1)+.14*math.sin(x*.041+j)+.05*math.sin(x*.13));v+=[(x,yy,-1),(x,yy,h)]
    f+=[(i0+2*i,i0+2*i+2,i0+2*i+3,i0+2*i+1) for i in range(n_)]
MT['tepe']=duz('tepe','#10141c',1,0,.55 if not G else .8,'#6d7391' if not G else '#8fa6bd')
# --- araçlar, insanlar
def araba(x,y,yon):   # yon: 0 +x,1 -x,2 +y(uzaklaşan),3 -y
    m='a'+str(random.choice([0,1,1,2,3,3,4,5]));u,g=.24,.1;d=yon<2;box(m,x,y,.018,u if d else g,g if d else u,.045);box('cam',x,y,.062,u*.52 if d else g*.86,g*.86 if d else u*.52,.034);box(m,x,y,.094,u*.4 if d else g*.8,g*.8 if d else u*.4,.006)
    s={0:(1,0),1:(-1,0),2:(0,1),3:(0,-1)}[yon]
    for t in(-.032,.032):
        box('far',x+s[0]*u/2+(0 if d else t),y+s[1]*u/2+(t if d else 0),.036,.012 if d else .02,.02 if d else .012,.014);box('stop',x-s[0]*u/2+(0 if d else t),y-s[1]*u/2+(t if d else 0),.038,.01 if d else .022,.022 if d else .01,.012)
for i in range(30):
    y=9.6+i*.78+U(-.2,.2)
    if abs(y-19.2)<2.6 or any(abs(y-a)<.6 for a,_ in YOL):continue
    for lx,yn in((.22,2),(.54,2),(-.22,3),(-.54,3)):
        if R()<.42:araba(lx,y+U(-.2,.2),yn)
for y,g in YOL:
    for i in range(34):
        x=-14+i*.84+U(-.2,.2)
        if abs(x)<.95:continue
        if R()<.4:araba(x,y-g/4,0)
        if R()<.4:araba(x+.3,y+g/4,1)
for i in range(9):
    q=i*math.tau/9+.2;box('a'+str(i%6),2.08*math.cos(q),19.2+2.08*math.sin(q),.018,.24,.1,.045,q+math.pi/2);box('cam',2.08*math.cos(q),19.2+2.08*math.sin(q),.062,.12,.086,.034,q+math.pi/2)
def kisi(x,y,z=.03):box(random.choice(['insan','insan','insan2','bordo','a4']),x,y,z,.032,.026,.075,U(0,3));sil('insan2',x,y,z+.075,.011,.022,6)
for _ in range(26):q=U(0,6.28);r=U(.92,1.08) if R()<.5 else U(1.63,1.7);kisi(r*math.cos(q),19.2+r*math.sin(q),.06)
for _ in range(90):kisi(random.choice([-1,1])*U(.82,1.05),U(9.8,31))
for _ in range(40):kisi(U(-3,3),U(33.8,35.2),.05)
for _ in range(50):y,g=random.choice(YOL);kisi(U(-7,7),y+random.choice([-1,1])*(g/2+U(.05,.18)),.01)
# --- lambalar
def direk(x,y,cift=False,g=7):
    sil('kmetal',x,y,0,.012,.62,6,.008)
    for s in((-1,1) if cift else (-1 if x>0 else 1,)):box('kmetal',x+s*.07,y,.62,.15,.012,.01);box('lamba',x+s*.13,y,.608,.06,.022,.01);nokta(x+s*.13,y,.58,g,'#ffbf7d',.04)
for y in [9.9,11.6,13.9,15.2,24.6,26.2,27.8,29.4,31]:direk(0,y,True,8 if y<20 else 16)
for y,g in YOL:
    for x in(-6.6,-4.6,-2.9,-1.55,1.55,2.9,4.6,6.6):direk(x,y+g/2+.12,False,6 if y<20 else 12)
# --- ağaçlar (yapraklı, kopyalanan örgü)
AG=[]
def agac(tip,t):
    random.seed(100+t);v=[];f=[];mi=[]
    def yaprak(p,s):
        n=Vector((U(-1,1),U(-1,1),U(-.3,1))).normalized();a=n.orthogonal().normalized();b=n.cross(a);i=len(v);v.extend([p+a*s,p+b*s,p-a*s,p-b*s]);f.append((i,i+1,i+2,i+3));mi.append(1+(R()<.35))
    def dal(p,q,r):
        d=(q-p);a=d.orthogonal().normalized();b=d.normalized().cross(a);i=len(v)
        for c,k in((p,r),(q,r*.55)):v.extend([c+a*k,c+b*k,c-a*k,c-b*k])
        for k in range(4):f.append((i+k,i+(k+1)%4,i+4+(k+1)%4,i+4+k));mi.append(0)
    if tip=='servi':
        dal(Vector((0,0,0)),Vector((0,0,.2)),.02)
        for _ in range(900):z=R()**.8;r=.1*(1-z)**.6*(.5+.5*R())*min(1,z*8+.3);q=U(0,6.28);yaprak(Vector((r*math.cos(q),r*math.sin(q),.06+z*.85)),.018)
    else:
        dal(Vector((0,0,0)),Vector((0,0,.24)),.02);m=[(Vector((U(-.13,.13),U(-.13,.13),U(.32,.52))),U(.1,.16)) for _ in range(9)]
        for c,r in m:dal(Vector((0,0,.2)),c,.009)
        for _ in range(1500):
            c,r=random.choice(m);d=Vector((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))).normalized()*r*(.55+.45*R());d.z*=.8;yaprak(c+d,.02)
    me=bpy.data.meshes.new('ag');me.from_pydata(v,[],f);me.materials.append(MT['govde'])
    a,b=[('yap1','yap2'),('yap3','yap1'),('yap2','yap4')][t%3];me.materials.append(MT[a]);me.materials.append(MT[b]);me.polygons.foreach_set('material_index',mi);return me
CIN=[agac('c',i) for i in range(5)];SER=[agac('servi',i) for i in range(5,7)];random.seed(23)
def dik_agac(x,y,b=1,s=False,z=.01):o=bpy.data.objects.new('a',random.choice(SER if s else CIN));C.objects.link(o);o.location=(x,y,z);b*=U(.85,1.15);o.scale=(b,b,b*U(.9,1.1));o.rotation_euler.z=U(0,6.28)
for i in range(70):
    y=9.5+i*.36
    if abs(y-19.2)<2.75 or any(abs(y-a)<g/2+.22 for a,g in YOL):continue
    for s in(-1,1):dik_agac(s*.97,y,.92)
for y in(11,11.8,14.0,14.9,25,25.9,26.8,28.4,29.2,30):dik_agac(0,y,.5,True)
for i in range(14):q=i*math.tau/14;dik_agac(1.53*math.cos(q),19.2+1.53*math.sin(q),.42)
for y,g in YOL:
    for i in range(44):
        x=-13+i*.6
        if abs(x)<1.3 or abs(abs(x)-5.4)<.5:continue
        dik_agac(x+U(-.08,.08),y+g/2+.14,.8 if y<20 else 1.05)
for s in(-1,1):
    for i in range(16):dik_agac(s*U(3.8,6.9),U(34.2,36.4),1.35)
    for i in range(6):dik_agac(s*(3.1),34.1+i*.42,1.25,True)
    for i in range(40):dik_agac(s*U(8.4,9.2),U(33.5,43),1.4)
    for x0,y0 in((-3.55,26.6),(3.55,26.6)):
        for i in range(4):dik_agac(x0+s*U(2.0,2.4),y0+U(-2.2,1.2),1.1)
for s in(-1,1):
    for i in range(34):dik_agac(s*U(4.85,5.35) if i%3 else s*U(4.5,5.3),U(17.2,21.6),U(.9,1.3))
    for i in range(7):dik_agac(s*U(2.75,2.95),9.6+i*.42,.8)
    for i in range(10):dik_agac(s*U(5.8,6.4),U(24.6,30.6),1.2)
n_=0
while n_<1900:
    x=U(-34,22);y=U(47.5,100)
    if (abs(x)<12.2 and 54.6<y<87) or (x<-10 and 54.2<y<59.4):continue
    n_+=1;dik_agac(x,y,U(1.2,1.75) if y>52.5 else U(1.0,1.3),R()<.18,tepe_z(x,y)-.03)
for i in range(330):dik_agac(U(-13,13),U(43.6,48.5),1.7)
for x,y in((-3.75,18.0),(-3.9,18.6),(-3.85,17.7),(3.85,18.0),(3.75,17.7),(1.75,18.0),(1.72,17.75),(3.9,19.0),(3.9,20.2),(-4.0,20.0)):dik_agac(x,y,.85)
for x,y,b in((.86,10.6,.7),(.84,11.9,.8),(2.42,10.55,.65),(2.44,11.3,.8),(2.4,12.0,.8),(1.1,12.0,.7),(1.75,12.1,.75),(-2.45,12.1,.7),(-.8,12.05,.7),(-2.5,10.6,.55)):dik_agac(x,y,b)
for i in range(12):dik_agac(.78+i*.145,12.2,.42,True)
# --- örgüleri yaz
for m,(v,f) in V.items():
    me=bpy.data.meshes.new(m);me.from_pydata(v,[],f);me.materials.append(MT[m]);C.objects.link(bpy.data.objects.new(m,me))
# --- ışık
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;n=w.node_tree.nodes;l=w.node_tree.links;bg=n['Background'];tc=n.new('ShaderNodeTexCoord');sx=n.new('ShaderNodeSeparateXYZ');cr=n.new('ShaderNodeValToRGB');l.new(tc.outputs['Generated'],sx.inputs[0]);l.new(sx.outputs[2],cr.inputs[0]);l.new(cr.outputs[0],bg.inputs[0]);e=cr.color_ramp.elements
def gunes(rot,g,c,ac):a=bpy.data.lights.new('s','SUN');a.energy=g;a.color=lin(c)[:3];a.angle=math.radians(ac);o=bpy.data.objects.new('s',a);C.objects.link(o);o.rotation_euler=[math.radians(q) for q in rot]
if G:
    e[0].color=lin('#dfe6ea');x=e.new(.12);x.color=lin('#9dc0e4');e[-1].color=lin('#4f86cc');e[-1].position=.6;bg.inputs[1].default_value=.95;gunes((58,0,-52),4.2,'#ffdcae',1.2)
else:
    e[0].color=lin('#d9a27c');x=e.new(.05);x.color=lin('#b7a4a4');x=e.new(.14);x.color=lin('#7d95b8');e[-1].color=lin('#2d4f86');e[-1].position=.65;bg.inputs[1].default_value=1.0;gunes((66,0,122),1.0,'#ffbd92',6)
    for x,y,z,g,c,r in ISIK:
        a=bpy.data.lights.new('p','POINT');a.energy=g*.36;a.color=lin(c)[:3];a.shadow_soft_size=r;o=bpy.data.objects.new('p',a);C.objects.link(o);o.location=(x,y,z)
# --- kamera
cd=bpy.data.cameras.new('k');k=bpy.data.objects.new('k',cd);C.objects.link(k);S.camera=k;cd.clip_end=1500
YAK=dict(anitkabir=((8.6,48.2,6.0),(-1.6,69,5.05),45),atli=((2.7,30.6,1.35),(.25,33.95,1.62),40),aslanli=((-33.6,56.75,3.55),(-14,57.6,3.5),52),meclis=((3.3,28.0,2.2),(-.15,37.6,1.35),45),devlet=((-2.3,20.9,2.0),(-3.5,26.8,.85),46),medya=((1.5,21.7,2.1),(3.6,26.8,1.05),44),parti=((-1.0,15.6,1.9),(-2.75,19.2,1.0),40),secim=((1.5,15.9,1.5),(0,19.2,.62),36),toplum=((1.1,15.4,2.0),(2.8,19.2,.5),38),ekonomi=((-.75,11.3,1.6),(-2.25,14.7,.75),42),sohbet=((1.15,12.0,1.5),(2.25,14.75,.4),50),gundem=((-1.0,8.9,1.15),(-1.65,11.3,.56),40),ben=((1.05,8.7,1.25),(1.68,11.3,.32),40),magaza=((1.1,8.5,1.35),(1.72,11.2,.5),38))
S.render.resolution_x=W;S.render.resolution_y=H
if KAM=='ana':
    k.location=(0,0,10);k.rotation_euler=(math.radians(90-25),0,0);T=W*1664/1014;cd.sensor_fit='HORIZONTAL';cd.sensor_width=36;cd.lens=36*(T/2/math.tan(math.radians(21)))/W;cd.shift_y=(H-T)/2/W
else:
    p,h,a=YAK[KAM];k.location=p;k.rotation_euler=(Vector(h)-Vector(p)).to_track_quat('-Z','Y').to_euler();cd.sensor_fit='HORIZONTAL';cd.angle=math.radians(a)
S.render.engine='CYCLES';cy=S.cycles;cy.samples=SP;cy.use_adaptive_sampling=True;cy.adaptive_threshold=.03;cy.use_denoising=True;cy.denoiser='OPENIMAGEDENOISE';cy.max_bounces=5;cy.diffuse_bounces=3;cy.transparent_max_bounces=8;cy.sample_clamp_indirect=3;cy.sample_clamp_direct=0;cy.caustics_reflective=False;cy.caustics_refractive=False
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=.15 if G else .75
bpy.context.view_layer.update()
if KAM=='ana':
    A=dict(anitkabir=(0,58,2.1,0,71,5),meclis=(0,36.6,0,0,38.4,1.6),devlet=(-3.55,24.6,0,-3.55,26.9,.9),medya=(3.4,24.6,0,3.4,26.9,.9),parti=(-2.72,17.6,0,-2.72,19.2,1),secim=(0,17.5,0,0,19.2,.7),toplum=(2.78,17.6,0,2.78,19.2,.5),ekonomi=(-2.22,13.4,0,-2.22,14.8,.8),sohbet=(2.22,13.4,0,2.22,14.7,.4),gundem=(-1.62,10.3,0,-1.62,11.3,.5),ben=(1.62,10.3,0,1.62,11.3,.4));out={}
    for a,q in A.items():
        p=w2c(S,k,Vector(q[:3]));r=w2c(S,k,Vector(q[3:]));out[a]=[round(p.x*100,2),round((1-p.y)*100,2),round(r.x*100,2),round((1-r.y)*100,2)]
    json.dump(out,open(os.path.dirname(os.path.abspath(__file__))+'/yer.json','w'))
S.render.image_settings.file_format='PNG';S.render.filepath=os.path.dirname(os.path.abspath(__file__))+'/'+f'{MOD}_{KAM}_{W}.png';bpy.ops.render.render(write_still=True)
