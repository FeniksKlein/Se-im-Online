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
MT['led']=yayin('led','led1.png',3.2-1.21,2.42,.59,.92,1.5 if G else 1.15);MT['ledg']=yayin('ledg','led2.png',-1.4-.4,.8,.57,.42,1.5 if G else 1.15);MT['led2']=ekran('led2','#7a0f16','#e8564a',2.6);MT['ledy']=duz('ledy','#ffffff',.3,0,1.5 if G else 6)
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
