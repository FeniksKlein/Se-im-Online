from ortak import *
from yuz import B_,lap,poli,blur,ss
import bmesh,cv2
from scipy.spatial import cKDTree
from PIL import Image
rs=np.random.RandomState
def imaj(ad,arr,veri=False):
    a=np.asarray(arr); h,w=a.shape[:2]; i=bpy.data.images.new(ad,w,h,alpha=a.shape[2]==4,float_buffer=False); i.colorspace_settings.name='Non-Color' if veri else 'sRGB'
    o=np.ones((h,w,4),np.float32); o[...,:a.shape[2]]=a[::-1].astype(np.float32)/255; i.pixels.foreach_set(o.ravel()); i.pack(); return i
def dugum(m): m.use_nodes=True; t=m.node_tree; return t,t.nodes['Principled BSDF']
def tenmalz(ad,c,n,puruz=.47,yas=0):
    m=bpy.data.materials.new(ad); t,b=dugum(m); N=t.nodes.new; L=t.links.new
    ti=N('ShaderNodeTexImage'); ti.image=imaj(ad+'c',c); L(ti.outputs[0],b.inputs['Base Color'])
    tn=N('ShaderNodeTexImage'); tn.image=imaj(ad+'n',n,1); nm=N('ShaderNodeNormalMap'); nm.inputs[0].default_value=.75+yas*.35; L(tn.outputs[0],nm.inputs[1])
    # gozenek: ince iki katmanli kabartma
    tc=N('ShaderNodeTexCoord'); v=N('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value=900; v.feature='SMOOTH_F1'; L(tc.outputs['Object'],v.inputs['Vector']); no=N('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=420; no.inputs['Detail'].default_value=5; L(tc.outputs['Object'],no.inputs['Vector'])
    ad_=N('ShaderNodeMath'); ad_.operation='MULTIPLY_ADD'; L(v.outputs[0],ad_.inputs[0]); ad_.inputs[1].default_value=.6; L(no.outputs[0],ad_.inputs[2]); bu=N('ShaderNodeBump'); bu.inputs['Strength'].default_value=.10; bu.inputs['Distance'].default_value=.0004; L(ad_.outputs[0],bu.inputs['Height']); L(nm.outputs[0],bu.inputs['Normal']); L(bu.outputs[0],b.inputs['Normal'])
    rr=N('ShaderNodeMapRange'); rr.inputs[1].default_value=.3; rr.inputs[2].default_value=.75; rr.inputs[3].default_value=puruz-.06; rr.inputs[4].default_value=puruz+.10; L(no.outputs[0],rr.inputs[0]); L(rr.outputs[0],b.inputs['Roughness'])
    b.inputs['Subsurface Weight'].default_value=.16; b.inputs['Subsurface Radius'].default_value=(1,.40,.24); b.inputs['Subsurface Scale'].default_value=.0055; b.inputs['Specular IOR Level'].default_value=.42; return m
def gozdoku(renk,n=512,s=1):
    y,x=np.mgrid[0:n,0:n]/n*2-1; r=np.hypot(x,y); a=np.arctan2(y,x); R=rs(s); d=np.ones((n,n,3))*np.array([232,224,218.]); 
    d-= (np.clip(r-.42,0,1)**1.4)[...,None]*np.array([20,62,66])*1.3
    for i in range(46): # kilcal damar
        a0=R.rand()*6.28; rr=np.linspace(1,.55+R.rand()*.25,60); aa=a0+np.cumsum(R.randn(60)*.022); X=((rr*np.cos(aa)+1)*n/2).astype(int).clip(0,n-1);Y=((rr*np.sin(aa)+1)*n/2).astype(int).clip(0,n-1); d[Y,X]=d[Y,X]*.90+np.array([190,60,50])*.10
    d=cv2.GaussianBlur(d,(0,0),1.3); ri=.50; k=np.array(renk,float); lif=np.zeros((n,n))
    for f in (23,41,67,97): lif+=np.sin(a*f+R.rand()*6+np.sin(r*18+R.rand()*6)*1.4)/4
    iris=k*(.72+.34*lif[...,None])*(1+.55*np.exp(-((r-.27)/.10)**2))[...,None]; iris*=(1-.80*ss(.36,.50,r))[...,None]; iris*=(ss(.17,.24,r)*.85+.15)[...,None]
    d=d*(1-.34*ss(.45,.95,np.abs(x)))[...,None]*(1-.30*ss(.10,.62,-y))[...,None]
    m=1-ss(ri-.035,ri+.03,r); d=d*(1-m[...,None])+iris*m[...,None]; p=1-ss(.155,.185,r); d=d*(1-p[...,None])+4*p[...,None]; return d.clip(0,255)
def gozler(b,P,renk,bak=(0,-1,0),s=1):
    out=[]; m=bpy.data.materials.new('goz'); t,q=dugum(m); ti=t.nodes.new('ShaderNodeTexImage'); ti.image=imaj('goz',gozdoku(renk,s=s)); t.links.new(ti.outputs[0],q.inputs['Base Color']); q.inputs['Roughness'].default_value=.22; q.inputs['Coat Weight'].default_value=1; q.inputs['Coat Roughness'].default_value=.02; q.inputs['Coat IOR'].default_value=1.45; q.inputs['Subsurface Weight'].default_value=.1; q.inputs['Subsurface Scale'].default_value=.003
    for i,sz in enumerate(b.say):
        if sz!=73: continue
        v=P[b.lab==i]; A=np.c_[2*v,np.ones(len(v))]; c=np.linalg.lstsq(A,(v**2).sum(1),rcond=None)[0]; mer=c[:3]; r=np.sqrt(c[3]+(mer**2).sum()); out.append((mer,r))
        d=Vector(bak)-Vector((0,0,0)); d=Vector((bak[0]+(-.03 if mer[0]>0 else .03),bak[1],bak[2])).normalized()
        bpy.ops.mesh.primitive_uv_sphere_add(segments=64,ring_count=40,radius=r*.985,location=mer); o=bpy.context.object; me=o.data; me.materials.append(m); R=d.to_track_quat('Z','Y'); o.rotation_euler=R.to_euler(); bpy.ops.object.shade_smooth()
        uv=me.uv_layers[0].data
        for l in me.loops:
            co=me.vertices[l.vertex_index].co; uv[l.index].uv=((co.x/r)*.5*1.34+.5,(co.y/r)*.5*1.34+.5) if co.z>0 else (.02,.5)
        for ve in me.vertices: # kornea siskinligi
            rr=math.hypot(ve.co.x,ve.co.y)/r
            if ve.co.z>0: ve.co.z+=r*.085*max(0,1-(rr/.42)**2)
    return out
def kafa_kur(c,P,tex,nor,puruz=.47,yas=0,sev=2):
    b=B_(c); 
    if not hasattr(b,'A'): lap(b)
    m=b.m; Q=np.zeros((m,3)); n=np.zeros(m); np.add.at(Q,b.k,P); np.add.at(n,b.k,1); Q/=n[:,None]
    cen=b.uv[b.t].mean(1); goz=np.isin(b.lab[b.t[:,0]],np.where(b.say==73)[0]); kuyruk=np.isin(b.lab[b.t[:,0]],np.where(b.say==100)[0]) if c=='k' else np.zeros(len(b.t),bool)
    T=b.t[~goz&~kuyruk]; o=nesne('kafa',Q,b.k[T],b.uv[T.ravel()],tenmalz('ten',tex,nor,puruz,yas),sub=0)
    bm=bmesh.new(); bm.from_mesh(o.data); bm.edges.ensure_lookup_table(); ul=bm.loops.layers.uv.active; ed=[e_ for e_ in bm.edges if e_.is_boundary and e_.verts[0].co.z>(1.70 if c=='k' else 1.76)]
    if ed: fr=bmesh.ops.holes_fill(bm,edges=ed,sides=0)['faces']; [setattr(l[ul],'uv',next(q[ul].uv for q in l.vert.link_loops if q.face not in fr)) for f_ in fr for l in f_.loops]; bmesh.ops.triangulate(bm,faces=fr); bm.to_mesh(o.data)
    bm.free(); md=o.modifiers.new('s','SUBSURF'); md.levels=md.render_levels=sev; md.uv_smooth='NONE'; md.boundary_smooth='PRESERVE_CORNERS'
    dg=bpy.context.evaluated_depsgraph_get(); e=o.evaluated_get(dg).to_mesh(); nv=len(e.vertices); co=np.empty(nv*3,np.float32); e.vertices.foreach_get('co',co); no=np.empty(nv*3,np.float32); e.vertices.foreach_get('normal',no); e.calc_loop_triangles(); t=np.empty(len(e.loop_triangles)*3,np.int32); e.loop_triangles.foreach_get('loops',t); li=np.empty(len(e.loops),np.int32); e.loops.foreach_get('vertex_index',li); uv=np.empty(len(e.loops)*2,np.float32); e.uv_layers[0].data.foreach_get('uv',uv)
    class Y: pass
    y=Y(); y.v=co.reshape(-1,3); y.n=no.reshape(-1,3); y.t=li[t].reshape(-1,3); y.uv=uv.reshape(-1,2)[t].reshape(-1,3,2); y.kd=cKDTree(y.v); y.o=o; y.b=b; y.P=P; y.c=c; return y
def _renkver(cu,c):
    """tutam + tel basina renk degeri"""
    n,k=c.shape[:2]; R=rs(11); m=max(4,n//45); q=np.c_[c[:,0],c[:,k//2]*1.3]; j=R.choice(n,m,False); i=cKDTree(q[j]).query(q)[1]; v=np.clip(.5+(R.rand(m)[i]-.5)*.62+(R.rand(n)-.5)*.62,0,1); cu.attributes.new('renk','FLOAT','CURVE').data.foreach_set('value',v.astype(np.float32))
def egriler(ad,noktalar,r0,r1,malz):
    """noktalar: (n,k,3)"""
    n,k=noktalar.shape[:2]; cu=bpy.data.hair_curves.new(ad); cu.add_curves([k]*n); cu.attributes['position'].data.foreach_set('vector',noktalar.astype(np.float32).ravel()); s=np.linspace(0,1,k); r=(np.asarray(r0).reshape(-1,1)*(1-s**1.5)+np.asarray(r1).reshape(-1,1)*s**1.5)*np.ones((n,1)); at=cu.attributes.get('radius') or cu.attributes.new('radius','FLOAT','POINT'); at.data.foreach_set('value',r.astype(np.float32).ravel()); _renkver(cu,noktalar); cu.materials.append(malz); o=bpy.data.objects.new(ad,cu); bpy.context.scene.collection.objects.link(o); return o
def sacmalz(renk,puruz=.28,kir=0.,ad='sac',cesit=.20):
    m=bpy.data.materials.new(ad); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); h=t.nodes.new('ShaderNodeBsdfHairPrincipled'); o=t.nodes.new('ShaderNodeOutputMaterial'); h.parametrization='COLOR'; h.model='CHIANG'; t.links.new(h.outputs[0],o.inputs[0]); lin=[(q/255)**2.2*.62 for q in renk]
    hi=t.nodes.new('ShaderNodeHairInfo'); cr=t.nodes.new('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=0; e[0].color=(*[q*(1-cesit*2.2) for q in lin],1); e[1].position=1; e[1].color=(*[min(1,q*(1+cesit*3)) for q in lin],1)
    if kir>0:
        g=e.new(max(.02,1-kir)); g.color=e[1].color; g2=e.new(min(.999,1-kir+.012)); g2.color=(.60,.59,.57,1); e[-1].color=(.72,.71,.69,1)
    hi=t.nodes.new('ShaderNodeAttribute'); hi.attribute_name='renk'; hi.attribute_type='GEOMETRY'; t.links.new(hi.outputs['Fac'],cr.inputs[0]); t.links.new(cr.outputs[0],h.inputs['Color']); h.inputs['Roughness'].default_value=puruz; h.inputs['Radial Roughness'].default_value=.45; h.inputs['Coat'].default_value=.05; h.inputs['IOR'].default_value=1.55; return m
def ornekle(y,maske,n,R):
    """maske: uv goruntusu; n kok"""
    a=y.v[y.t]; al=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1); N=maske.shape[0]; cu=y.uv.mean(1); w=al*maske[((1-cu[:,1])*N).astype(int).clip(0,N-1),(cu[:,0]*N).astype(int).clip(0,N-1)]; w*=(cu[:,1]>.17)
    if w.sum()<=0: return np.zeros((0,3)),np.zeros((0,3)),np.zeros((0,2))
    i=R.choice(len(w),int(n*1.6),p=w/w.sum()); u=np.sqrt(R.rand(len(i))); v=R.rand(len(i)); B=np.c_[1-u,u*(1-v),u*v]; p=(a[i]*B[...,None]).sum(1); no=(y.n[y.t[i]]*B[...,None]).sum(1); uv=(y.uv[i]*B[...,None]).sum(1); q=maske[((1-uv[:,1])*N).astype(int).clip(0,N-1),(uv[:,0]*N).astype(int).clip(0,N-1)]; k=R.rand(len(i))<q; return p[k][:n],(no/np.linalg.norm(no,axis=1,keepdims=True))[k][:n],uv[k][:n]
def yakin(y,p):
    d,i=y.kd.query(p,k=3); w=1/(d+1e-5); w/=w.sum(1,keepdims=True); n=(y.n[i]*w[...,None]).sum(1); n/=np.linalg.norm(n,axis=1,keepdims=True); v=(y.v[i]*w[...,None]).sum(1); return ((p-v)*n).sum(1),n
nrm=lambda a:a/(np.linalg.norm(a,axis=-1,keepdims=True)+1e-9)
def kisatel(y,maske,n,yon,boy,kalk,r0=.00005,r1=.00001,egri=0.,seed=0,k=5,dag=.25,cek=None):
    R=rs(seed); p,no,uv=ornekle(y,maske,n,R); n=len(p); d=yon(p); d=nrm(d-(d*no).sum(1,keepdims=True)*no); d=nrm(d+R.randn(n,3)*dag); L=boy(p,R) if callable(boy) else boy*(.6+.6*R.rand(n)); out=np.zeros((n,k,3)); q=p-no*.0004; out[:,0]=q
    for j in range(1,k):
        s=j/(k-1); a=kalk*(1-s*.7); g=nrm(d*np.cos(a)+no*np.sin(a)+np.array([0,0,-1])*egri*s); q=q+g*(L/(k-1))[:,None]; out[:,j]=q
    return out
def kas(y,tex,yon_=1,n=1500):
    c=y.c; m=poli([(292,158),(232,162),(212,152),(230,130),(292,140)]); L=tex.astype(np.float32)@np.array([.3,.59,.11]); g=blur(L,26); d=np.clip((g-L)/g*3.2-.12,0,1); d=blur(d.astype(np.float32),2.5)*blur(m,5); goz=poli([(290,163),(236,163),(226,172),(240,186),(290,186)]); d*=1-blur(goz,4); d=np.clip(d*1.5,0,1); d[d<.16]=0
    gz=np.abs(y.goz[0][0][0])
    return kisatel(y,d,n,lambda p:np.c_[np.sign(p[:,0])*np.ones(len(p)),np.full(len(p),.3),.85-1.25*ss(gz-.016,gz+.012,np.abs(p[:,0]))],.0072 if c=='e' else .0056,.30,.000042,.000010,dag=.16,seed=3,egri=.25)
def kirpik(y,R=None):
    from mathutils.bvhtree import BVHTree
    R=R or rs(5); bv=BVHTree.FromPolygons(y.v.tolist(),y.t.tolist()); lst=[]; F=y.c=='k'
    for mer,r in y.goz:
        dis=np.sign(mer[0]); X=mer[0]+np.linspace(-.0165,.0165,56); U=[];A=[]
        for x in X:
            Z=mer[2]+np.arange(-.0095,.0095,.00018); g=[]
            for z in Z:
                k=r*r-(x-mer[0])**2-(z-mer[2])**2; h=bv.ray_cast(Vector((x,mer[1]-.06,z)),Vector((0,1,0)))[0]; yy=h[1] if h else 9
                g.append((k>0 and mer[1]-math.sqrt(max(k,0))<yy-1e-5,yy))
            v=[i for i,q in enumerate(g) if q[0]]
            if len(v)<4: continue
            i=v[-1]+1;j=v[0]-1
            if i<len(Z) and j>=0: U.append((x,g[i][1],Z[i]));A.append((x,g[j][1],Z[j]))
        if len(U)<8: print('goz kapagi yok'); continue
        U=np.array(U);A=np.array(A); y.kapak=getattr(y,'kapak',[])+[(U,A)]
        for hat,say,uz,yuk in((U,120 if F else 95,.0088 if F else .0062,.80),(A,60,.0044 if F else .0036,-.60)):
            f=lambda a:np.convolve(np.pad(a,3,'edge'),np.ones(7)/7,'valid'); t=np.sort(R.rand(say)); x=hat[0,0]+(hat[-1,0]-hat[0,0])*t; p=np.c_[x,np.interp(x,hat[:,0],f(hat[:,1])),np.interp(x,hat[:,0],f(hat[:,2]))]; tt=t if dis>0 else 1-t
            d=nrm(np.c_[dis*(-.35+1.15*tt),np.full(say,-1.),np.full(say,yuk*.15)]+R.randn(say,3)*.09); L=uz*(.45+.6*np.sin(np.pi*np.clip(tt*.78+.24,0,1)))*(.75+.35*R.rand(say)); k=6; c=np.zeros((say,k,3)); q=p+np.array([0,.0004,0]); c[:,0]=q
            for j in range(1,k): s=j/(k-1); d=nrm(d+np.array([0,0,yuk*.50*s])); q=q+d*(L/(k-1))[:,None]; c[:,j]=q
            lst.append(c)
    return np.concatenate(lst) if lst else None
