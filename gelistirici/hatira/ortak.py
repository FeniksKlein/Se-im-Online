import bpy,sys,math,random,json,os
from mathutils import Vector
random.seed(7);U=random.uniform
bpy.ops.wm.read_factory_settings(use_empty=True);S=bpy.context.scene;C=S.collection
def lin(h):
    h=h.lstrip('#');r=[int(h[i:i+2],16)/255 for i in(0,2,4)];return tuple((x/12.92) if x<=.04045 else ((x+.055)/1.055)**2.4 for x in r)+(1,)
def yeni(ad):
    M=bpy.data.materials.new(ad);M.use_nodes=True;return M,M.node_tree.nodes,M.node_tree.links,M.node_tree.nodes['Principled BSDF']
def duz(ad,c,r=.6,m=0,em=0):
    M,n,l,b=yeni(ad);b.inputs['Base Color'].default_value=lin(c);b.inputs['Roughness'].default_value=r;b.inputs['Metallic'].default_value=m
    if em:b.inputs['Emission Color'].default_value=lin(c);b.inputs['Emission Strength'].default_value=em
    return M
def tas(ad,a,b_,r=.6,olc=.8,derz=None,bump=.15,duvar=False,damar=0,derzk=.55):
    """taş/mermer, metre ölçüsünde: iri gürültü + ince gözenek + derz; damar: mermer damarı"""
    M,n,l,b=yeni(ad);g=n.new('ShaderNodeNewGeometry');sx=n.new('ShaderNodeSeparateXYZ');l.new(g.outputs['Position'],sx.inputs[0]);cm=n.new('ShaderNodeCombineXYZ')
    if duvar:
        q=n.new('ShaderNodeMath');l.new(sx.outputs[0],q.inputs[0]);l.new(sx.outputs[1],q.inputs[1]);l.new(q.outputs[0],cm.inputs[0]);l.new(sx.outputs[2],cm.inputs[1])
    else:l.new(sx.outputs[0],cm.inputs[0]);l.new(sx.outputs[1],cm.inputs[1])
    ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=olc;ns.inputs['Detail'].default_value=12;ns.inputs['Roughness'].default_value=.66;ns.inputs['Distortion'].default_value=damar;l.new(g.outputs['Position'],ns.inputs['Vector'])
    cr=n.new('ShaderNodeValToRGB');e=cr.color_ramp.elements;e[0].position=.34;e[1].position=.66;e[0].color=lin(a);e[1].color=lin(b_);l.new(ns.outputs[0],cr.inputs[0]);c=cr.outputs[0]
    if derz:
        br=n.new('ShaderNodeTexBrick');br.inputs['Scale'].default_value=1;br.offset=derz[3] if len(derz)>3 else .5;br.inputs['Brick Width'].default_value=derz[0];br.inputs['Row Height'].default_value=derz[1];br.inputs['Mortar Size'].default_value=derz[2];br.inputs['Mortar Smooth'].default_value=.2;br.inputs['Color1'].default_value=(1,1,1,1);br.inputs['Color2'].default_value=(.84,.83,.81,1);br.inputs['Mortar'].default_value=(derzk,)*3+(1,);l.new(cm.outputs[0],br.inputs['Vector'])
        mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=1;l.new(c,mx.inputs[6]);l.new(br.outputs['Color'],mx.inputs[7]);c=mx.outputs[2]
    l.new(c,b.inputs['Base Color']);b.inputs['Roughness'].default_value=r
    if bump:
        n2=n.new('ShaderNodeTexNoise');n2.inputs['Scale'].default_value=22;n2.inputs['Detail'].default_value=8;l.new(g.outputs['Position'],n2.inputs['Vector']);bp=n.new('ShaderNodeBump');bp.inputs['Strength'].default_value=bump;bp.inputs['Distance'].default_value=.02;l.new(n2.outputs[0],bp.inputs['Height']);l.new(bp.outputs[0],b.inputs['Normal'])
    return M
MT={};V={}
def box(m,x,y,z,sx,sy,sz,rz=0):
    v,f=V.setdefault(m,([],[]));i=len(v);a,b=sx/2,sy/2;c,s=(math.cos(rz),math.sin(rz)) if rz else (1,0)
    for zz in(z,z+sz):
        for px,py in((-a,-b),(a,-b),(a,b),(-a,b)):v.append((x+px*c-py*s,y+px*s+py*c,zz))
    f+=[(i+3,i+2,i+1,i),(i+4,i+5,i+6,i+7),(i,i+1,i+5,i+4),(i+1,i+2,i+6,i+5),(i+2,i+3,i+7,i+6),(i+3,i,i+4,i+7)]
def sil(m,x,y,z,r,h,n=24,r2=None):
    v,f=V.setdefault(m,([],[]));i=len(v);r2=r if r2 is None else r2
    for q,zz in((r,z),(r2,z+h)):v+=[(x+q*math.cos(k*math.tau/n),y+q*math.sin(k*math.tau/n),zz) for k in range(n)]
    f+=[tuple(range(i+n-1,i-1,-1)),tuple(range(i+n,i+2*n))]+[(i+k,i+(k+1)%n,i+n+(k+1)%n,i+n+k) for k in range(n)]
def dik(m,p,x,y,z,t):
    v,f=V.setdefault(m,([],[]));i=len(v);n=len(p);v+=[(x+a,y,z+b) for a,b in p]+[(x+a,y+t,z+b) for a,b in p]
    f+=[tuple(range(i,i+n)),tuple(range(i+2*n-1,i+n-1,-1))]+[(i+k,i+n+k,i+n+(k+1)%n,i+(k+1)%n) for k in range(n)]
def yazi(t,x,y,z,b,m,al='CENTER',kal=.02):
    cu=bpy.data.curves.new('t','FONT');cu.body=t;cu.size=b;cu.align_x=al;cu.align_y='CENTER';cu.extrude=kal;cu.materials.append(MT[m]);o=bpy.data.objects.new('t',cu);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=(math.pi/2,0,0);return o
def bayrak(x,y,z,h,w=3,m='direk'):
    """direkte dalgalı Türk bayrağı (ölçüler: en = boy*1.5)"""
    sil(m,x,y,z,.06,h,12,.035);hh=w/1.5;z0=z+h-hh-.1;nx,nz=40,24
    def yer(u,v):a=u*w;return (x+.05+a*.96,y+.16*math.sin(u*7+v*1.2)*u**.6*1.0,z0+v*hh-.16*u*u*w/3)
    def kat(m2,ic,ek):
        vv,f=V.setdefault(m2,([],[]))
        for s in(1,):
            i=len(vv)
            for a,b in ic:
                p=yer(a,b);vv.append((p[0],p[1]-ek,p[2]))
        return i
    vv,f=V.setdefault('kirmizi',([],[]));i=len(vv)
    for j in range(nz+1):
        for k in range(nx+1):vv.append(yer(k/nx,j/nz))
    f+=[(i+j*(nx+1)+k,i+j*(nx+1)+k+1,i+(j+1)*(nx+1)+k+1,i+(j+1)*(nx+1)+k) for j in range(nz) for k in range(nx)]
    # ay: iki çember arası şerit; G=hh birim
    g=hh/w
    ox,r1,ix,r2=.5*g,.25,.5625*g,.2
    vv,f=V.setdefault('bezb',([],[]));i=len(vv);N=40
    d=(ix-ox)/g;ac=math.acos((r1*r1+d*d-r2*r2)/(2*r1*d));ac2=math.acos((d*d+r2*r2-r1*r1)/(2*d*r2))
    for k in range(N+1):
        a=ac+(math.tau-2*ac)*k/N;b=(math.pi-ac2)+( -(math.tau-2*(math.pi-(math.pi-ac2))) )*0
        b=(math.pi-ac2)+(2*ac2-0)*0
        p=yer(ox+r1*g*math.cos(a),.5+r1*math.sin(a));vv.append((p[0],p[1]-.012,p[2]))
        t=(math.pi-ac2)+(math.tau-2*(math.pi-ac2))*0
        a2=(math.pi-ac2)+(2*ac2)*k/N if False else math.atan2(r1*math.sin(a),r1*math.cos(a)-d)
        q=yer(ix+r2*g*math.cos(a2),.5+r2*math.sin(a2));vv.append((q[0],q[1]-.012,q[2]))
    f+=[(i+2*k,i+2*k+2,i+2*k+3,i+2*k+1) for k in range(N)]
    i=len(vv);cx=ox+(r1*0+.0)*g+ .5*g*.0;cx=.7958*g+.02
    c=yer(cx,.5);vv.append((c[0],c[1]-.014,c[2]))
    for k in range(10):
        r=.125 if k%2==0 else .0478;a=math.pi+k*math.pi/5;p=yer(cx+r*g*math.cos(a),.5+r*math.sin(a));vv.append((p[0],p[1]-.014,p[2]))
    f+=[(i,i+1+k,i+1+(k+1)%10) for k in range(10)]
def ormanla(yer,olc=1):
    """koyu yeşil ağaçlar: küçük yaprak öbeklerinden"""
    for x,y,z,h in yer:
        sil('govde',x,y,z,.16,h*.4,8)
        for k in range(26):
            t=U(0,1);r=h*.26*(1-abs(t-.35)*.9)*U(.3,1);a=U(0,6.28);s=h*U(.07,.13);X,Y,Z=x+r*math.cos(a),y+r*math.sin(a),z+h*(.3+.65*t)
            v,f=V.setdefault(random.choice(['yap1','yap2','yap3']),([],[]))
            for q in range(9):
                i=len(v);d=[U(-s,s) for _ in range(3)];n=Vector((U(-1,1),U(-1,1),U(-1,1))).normalized();t1=n.orthogonal().normalized()*s*.6;t2=n.cross(t1)
                b=Vector((X+d[0],Y+d[1],Z+d[2]));v+=[tuple(b+t1),tuple(b+t2),tuple(b-t1),tuple(b-t2)];f.append((i,i+1,i+2,i+3))
def yaz(duzgun=()):
    for m,(v,f) in V.items():
        me=bpy.data.meshes.new(m);me.from_pydata(v,[],f);me.materials.append(MT[m]);o=bpy.data.objects.new(m,me);C.objects.link(o)
        if m in duzgun:
            for p in me.polygons:p.use_smooth=True
def gok(ufuk,orta,ust,k,bulut=.0):
    w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;n=w.node_tree.nodes;l=w.node_tree.links;bg=n['Background'];tc=n.new('ShaderNodeTexCoord');sx=n.new('ShaderNodeSeparateXYZ');cr=n.new('ShaderNodeValToRGB');l.new(tc.outputs['Generated'],sx.inputs[0]);l.new(sx.outputs[2],cr.inputs[0]);e=cr.color_ramp.elements;e[0].color=lin(ufuk);x=e.new(.16);x.color=lin(orta);e[-1].color=lin(ust);e[-1].position=.62;c=cr.outputs[0]
    if bulut:
        mp=n.new('ShaderNodeMapping');mp.inputs['Scale'].default_value=(1.5,1.5,6);l.new(tc.outputs['Generated'],mp.inputs[0]);ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=1.5;ns.inputs['Detail'].default_value=11;ns.inputs['Roughness'].default_value=.58;l.new(mp.outputs[0],ns.inputs['Vector']);r2=n.new('ShaderNodeValToRGB');r2.color_ramp.elements[0].position=.5;r2.color_ramp.elements[1].position=.74;r2.color_ramp.elements[1].color=(bulut,)*3+(1,);l.new(ns.outputs[0],r2.inputs[0]);mx=n.new('ShaderNodeMix');mx.data_type='RGBA';l.new(r2.outputs[0],mx.inputs[0]);l.new(c,mx.inputs[6]);mx.inputs[7].default_value=lin('#f6f3ee');c=mx.outputs[2]
    l.new(c,bg.inputs[0]);bg.inputs[1].default_value=k
def gunes(rot,g,c,ac=1):a=bpy.data.lights.new('s','SUN');a.energy=g;a.color=lin(c)[:3];a.angle=math.radians(ac);o=bpy.data.objects.new('s',a);C.objects.link(o);o.rotation_euler=[math.radians(q) for q in rot]
def alan(x,y,z,rot,sx,sy,g,c):a=bpy.data.lights.new('a','AREA');a.shape='RECTANGLE';a.size=sx;a.size_y=sy;a.energy=g;a.color=lin(c)[:3];o=bpy.data.objects.new('a',a);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=[math.radians(q) for q in rot]
def kamera(x,y,z,hfov,W,H,ufuk,sx=0,yaw=0,dof=None,f=2.8):
    """düşeyler dik kalsın: bakış yatay, ufuk çizgisi resimde yukarıdan 'ufuk' oranında"""
    cd=bpy.data.cameras.new('k');k=bpy.data.objects.new('k',cd);C.objects.link(k);S.camera=k;k.location=(x,y,z);k.rotation_euler=(math.pi/2,0,math.radians(yaw));cd.sensor_fit='HORIZONTAL';cd.angle=math.radians(hfov);cd.shift_y=(ufuk-.5)*H/W;cd.shift_x=sx;cd.clip_end=2000
    if dof:cd.dof.use_dof=True;cd.dof.focus_distance=dof;cd.dof.aperture_fstop=f
    S.render.resolution_x=W;S.render.resolution_y=H;F=W/2/math.tan(math.radians(hfov/2));cs,sn=math.cos(math.radians(yaw)),math.sin(math.radians(yaw))
    def iz(X,Y,Z):
        dx,dy=X-x,Y-y;r=dx*cs+dy*sn;d=-dx*sn+dy*cs;return [round(W/2-sx*W+F*r/d,2),round(ufuk*H-F*(Z-z)/d,2),round(F/d,3)]
    return iz
def ciz(yol,sp,poz=0,saydam=False,look='AgX - Medium High Contrast'):
    S.render.engine='CYCLES';cy=S.cycles;cy.samples=sp;cy.use_adaptive_sampling=True;cy.adaptive_threshold=.025;cy.use_denoising=True;cy.denoiser='OPENIMAGEDENOISE';cy.max_bounces=6;cy.diffuse_bounces=4;cy.sample_clamp_indirect=4;cy.caustics_reflective=False;cy.caustics_refractive=False;S.render.film_transparent=saydam
    S.view_settings.view_transform='AgX';S.view_settings.look=look;S.view_settings.exposure=poz;S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGBA' if saydam else 'RGB';S.render.filepath=os.path.abspath(yol);bpy.ops.render.render(write_still=True)
def temel():
    MT.update(kirmizi=duz('kirmizi','#b00012',.85),bezb=duz('bezb','#f4f2ee',.75),direk=duz('direk','#c9ccd0',.35,.7),govde=duz('govde','#3d3128',.9),yap1=duz('yap1','#35552b',.8),yap2=duz('yap2','#476a33',.8),yap3=duz('yap3','#27431f',.85),bronz=duz('bronz','#5d452a',.38,.85),altin=duz('altin','#c39a45',.3,.95),koyu=duz('koyu','#15120f',.6),cam=duz('cam','#26313a',.05,.3))
