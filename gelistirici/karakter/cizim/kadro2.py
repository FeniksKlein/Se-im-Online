from sac import *
from yuz import oku,parca,ucgenle,tut_maske,sakal_maske,maske,aktar,BAG,temizle,doldur
import bmesh,sys,time,json,os
from functools import lru_cache
from temel import ham
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
# ---------------------------------------------------------------- yaslandirma
ESKI=['Male_Adult_03','Business_Male_07','Construction_Male_02']
def yuzic(): # goz, kas, dudak, burun deligi haric
    m=poli([(300,112),(236,114),(214,136),(206,170),(204,215),(196,240),(180,262),(150,300),(300,330)]); g=np.maximum(poli([(292,176),(232,178),(222,160),(232,140),(292,140)]),poli([(300,212),(284,214),(268,238),(282,256),(300,260)])); g=np.maximum(g,poli([(300,205),(284,205),(282,217),(300,218)])); return blur(m,14)*(1-blur(g,7))
@lru_cache(None)
def erkek_ort():
    f='Business_Male_01 Male_Adult_01 Male_Adult_02 Male_Adult_06 Male_Adult_11 Male_Adult_07 Male_Adult_08 Male_Adult_09 Business_Male_03 Business_Male_02 Male_Adult_20 Sports_Male_04 Sports_Male_01 Male_Adult_16 Police_Male_06 Police_Male_07 Business_Male_06 Business_Male_05 Construction_Male_08 Male_Adult_17 Male_Adult_10 Male_Adult_15 Male_Adult_19 Male_Adult_21 Male_Adult_03 Business_Male_07 Business_Male_04 Male_Adult_13 Male_Adult_14 Male_Adult_05 Construction_Male_02 Pilot_Male_02 Pilot_Male_03 Medical_Male_03 Police_Male_04 Medical_Male_01 Sports_Male_02 Sports_Male_03 Male_Adult_04 Delivery_Male_01'.split(); return np.mean([np.load(f'taban/{q}.npy') for q in f],0)
def yaslandir(c,P,tex,nor,k,kay='Male_Adult_03'):
    """k 0..1: kirisik dokusu + kabartma + yercekimi"""
    t=tex.astype(np.float32); n=nor.astype(np.float32); o=np.array(Image.open(f'taban/{kay}_c.png')).astype(np.float32); on=np.array(Image.open(f'taban/{kay}_n.png')).astype(np.float32); m=yuzic()*k; W=np.array([.3,.59,.11],np.float32)
    L=np.log(np.maximum(blur(o@W,1.),8)); hi=np.clip(L-blur(L,26),-.35,.25); t=t*np.exp(hi*m*1.05)[...,None]; ga=blur(t,60)@W; t=t*(1-.10*m[...,None])+(ga[...,None]*np.array([1.03,1,.97]))*.10*m[...,None]
    n=n+(on-blur(on,34))*m[...,None]*1.15; be=B_('e'); D=np.load(f'taban/{kay}.npy')-erkek_ort(); b=B_(c); tr=cKDTree(be.uv[be.lab==be.ana]); d,i=tr.query(b.uv); De=D[be.lab==be.ana][i]; De[(d>.03)|(b.lab!=b.ana)]=0; De[np.abs(b.p[:,0])>.062]=0
    if c=='k': mp=m[((1-b.uv[:,1])*2048).astype(int).clip(0,2047),(b.uv[:,0]*2048).astype(int).clip(0,2047)]/max(k,1e-6); P=P+De*(mp*.55*k)[:,None]
    return P,np.clip(t,0,255),np.clip(n,0,255)
def ifade(c,P,**k):
    b=B_(c)
    for a,w in k.items(): P=P+b.sk[a]*w
    return P
# RBF yuz ayarlari: burun, cene, elmacik, dudak, goz
def yontu(c,P,a):
    z0=1.686 if c=='e' else 1.612; y0=-.094 if c=='e' else -.029; q=P-np.array([0,y0,z0]); x,y,z=q.T; X=np.abs(x); sg=np.sign(x); d=np.zeros_like(P); G=lambda cx,cy,cz,s:np.exp(-(((X-cx)/s)**2+((y-cy)/(s*1.6))**2+((z-cz)/s)**2))
    v=a.get('burunen',0); d[:,0]+=sg*v*.004*G(.012,-.035,-.030,.013); v=a.get('burunboy',0); d[:,2]-=v*.005*G(0,-.04,-.030,.017); v=a.get('burunkemer',0); d[:,1]-=v*.0045*G(0,-.03,-.008,.013)
    v=a.get('cene',0); d[:,0]+=sg*v*.0065*G(.055,.02,-.072,.030); v=a.get('ceneuc',0); d[:,2]-=v*.0060*G(0,-.02,-.098,.024); d[:,1]-=v*.003*G(0,-.02,-.098,.022); v=a.get('elmacik',0); d[:,0]+=sg*v*.0045*G(.052,-.005,-.028,.020); d[:,1]-=v*.002*G(.045,-.01,-.028,.018)
    v=a.get('dudak',0); d[:,1]-=v*.0032*G(.008,-.035,-.058,.013); d[:,2]+=v*.0016*(G(.01,-.035,-.052,.007)-G(.01,-.035,-.066,.008)); v=a.get('yanak',0); d[:,0]+=sg*v*.006*G(.045,0,-.055,.024); v=a.get('alin',0); d[:,2]+=v*.004*np.clip((z-.02)/.05,0,1.2)*(np.abs(y)<.2); v=a.get('kas',0); d[:,1]-=v*.0032*G(.028,-.012,.020,.014); v=a.get('kafaen',0); d[:,0]+=x*v*.055
    b=B_(c); eye=np.isin(b.lab,np.where(b.say==73)[0]); d[eye]=0; return P+d
# ---------------------------------------------------------------- kiyafet
def kumasmalz(ad,kod,renk=None,sert=.8,ten=None):
    """renk: carpim (R,G,B 0-2)"""
    m=bpy.data.materials.new('k'+kod); t,b=dugum(m); N=t.nodes.new; L=t.links.new; f=[x for x in glob.glob(K+f'*/{ad}/Textures/*') if os.path.basename(x).lower().startswith(kod.lower()+'_')]; fc=[x for x in f if 'color' in x.lower()][0]; fn=[x for x in f if 'normal' in x.lower()]; fs=[x for x in f if 'specular' in x.lower()]
    a=np.array(Image.open(fc)); alfa=a.shape[2]==4 and 'opacity' in kod
    rgb=a[...,:3].astype(np.float32)
    if '_body' in kod: rgb=siyahdoldur(rgb)
    if renk is not None: rgb=renk(rgb) if callable(renk) else np.clip(rgb*np.array(renk),0,255)
    if ten is not None: rgb=ten(rgb)
    im=imaj('c'+kod,np.dstack([rgb,a[...,3]]) if alfa else rgb); ti=N('ShaderNodeTexImage'); ti.image=im; L(ti.outputs[0],b.inputs['Base Color'])
    if alfa: L(ti.outputs[1],b.inputs['Alpha'])
    if fn: tn=N('ShaderNodeTexImage'); tn.image=imaj('n'+kod,np.array(Image.open(fn[0]).convert('RGB')),1); nm=N('ShaderNodeNormalMap'); nm.inputs[0].default_value=1.0; L(tn.outputs[0],nm.inputs[1]); L(nm.outputs[0],b.inputs['Normal'])
    b.inputs['Roughness'].default_value=sert; b.inputs['Specular IOR Level'].default_value=.3; b.inputs['Sheen Weight'].default_value=.12; b.inputs['Sheen Roughness'].default_value=.4; return m
def parcala(ad,son):
    m,lt=parca(ad,son); v=m['li'][lt]; u,inv=np.unique(v,return_inverse=True); return m['co'][u],inv.reshape(-1,3),m['uv'][lt.ravel()],[m['w'][i] for i in u],[n for n in m['mat'] if n.endswith(son)][0]
def rotY(a):
    c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rotX(a):
    c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def rotZ(a):
    c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def pozla(ad,co,W,kol=36,on=6,dirsek=10):
    """kollari yana indir: dogrusal deri baglama"""
    K_={q[0]:(q[1],np.array(q[2])[:3,3]) for q in ham(ad)['kemik']}; M={}
    for y_,s in(('L',1),('R',-1)):
        a=math.radians; cl=K_[f'Bip01 {y_} Clavicle'][1]; ua=K_[f'Bip01 {y_} UpperArm'][1]; fa=K_[f'Bip01 {y_} Forearm'][1]
        def T(R,o): m=np.eye(4); m[:3,:3]=R; m[:3,3]=o-R@o; return m
        A=T(rotY(s*a(kol*.12)),cl); B=A@T(rotX(-a(on))@rotY(s*a(kol*.88)),ua); C=B@T(rotX(-a(dirsek)),fa); M[f'Bip01 {y_} Clavicle']=A; M[f'Bip01 {y_} UpperArm']=B; M[f'Bip01 {y_} Forearm']=C
    mm={}
    def bul(n):
        if n in mm: return mm[n]
        if n in M: r=M[n]
        elif n in K_ and K_[n][0]: r=bul(K_[n][0])
        else: r=np.eye(4)
        mm[n]=r; return r
    out=np.zeros_like(co,dtype=float)
    for i,w in enumerate(W):
        t=sum(q for _,q in w) or 1; X=sum(bul(n)*q for n,q in w)/t if w else np.eye(4); out[i]=(X@np.r_[co[i],1])[:3]
    return out
def siyahdoldur(rgb):
    """kafanin altinda kalan bos (siyah) doku bolgesi: komsu tenle doldur"""
    u=rgb.astype(np.uint8); m=(u.max(-1)<5).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)); m=cv2.dilate(m,np.ones((9,9),np.uint8)); s=4; k=cv2.resize(m,None,fx=1/s,fy=1/s,interpolation=cv2.INTER_NEAREST); d=cv2.resize(u,None,fx=1/s,fy=1/s,interpolation=cv2.INTER_AREA); _,lab=cv2.distanceTransformWithLabels(k,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL); ys,xs=np.where(k==0); L=np.zeros(lab.max()+1,int); L[lab[ys,xs]]=np.arange(len(ys)); f=d[ys[L[lab]],xs[L[lab]]]; f=cv2.GaussianBlur(f,(0,0),5); f=cv2.resize(f,(u.shape[1],u.shape[0])); return np.where(m[...,None]>0,f,rgb).astype(np.float32)
def kiyafet(ad,renk=None,ten=None,sert=.82,kol=36):
    co,t,uv,w,kod=parcala(ad,'_body'); co=pozla(ad,co,w,kol=kol); o=nesne('govde'+ad,co,t,uv,kumasmalz(ad,kod,renk,sert,ten),sub=1); o.modifiers[0].uv_smooth='PRESERVE_BOUNDARIES'; me=o.data; n=np.zeros(len(co)*3,np.float32); me.vertices.foreach_get('normal',n); return cKDTree(co),co,n.reshape(-1,3),o
def ortu(renk=None):
    """basortusu: Female_Adult_06 kafa parcasindaki kumas adalari"""
    m,lt=parca('Female_Adult_06','_head'); p,uv,t,vi=ucgenle(m,lt); from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    g=coo_matrix((np.ones(len(t)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),(len(p),)*2); nc,lab=connected_components(g,False); sec=np.isin(lab[t[:,0]],[0,1,2,3,4,5,6]); T=t[sec]; UV=uv[T].reshape(-1,2); key=np.round(p*1e5).astype(int); _,ix,kk=np.unique(key,axis=0,return_index=True,return_inverse=True); T=kk[T]; P=p[ix]; W=[m['w'][vi[q]] for q in ix]; P=pozla('Female_Adult_06',P,W,kol=22); u,inv=np.unique(T,return_inverse=True); return P[u],inv.reshape(-1,3),UV
def tepekes(y):
    """ortunun altinda kalan kafatasi cizilmez"""
    b=y.b; hk=maske(y.c)[2]; N=2048; me=y.o.data; bm=__import__('bmesh').new(); bm.from_mesh(me); ul=bm.loops.layers.uv.active; sil=[]
    for f in bm.faces:
        u=sum((l[ul].uv for l in f.loops),Vector((0,0)))/len(f.loops); q=hk[min(N-1,max(0,int((1-u.y)*N))),min(N-1,max(0,int(u.x*N)))]
        if q>.012 and f.calc_center_median().z>1.60: sil.append(f)
    __import__('bmesh').ops.delete(bm,geom=sil,context='FACES'); bm.to_mesh(me); bm.free()
def orteit(P,T,ek,y,oz=False):
    """ortu kumasi kiyafetin ve basin icine girmesin"""
    kd,cp,cn=ek
    for _ in range(4):
        d,i=kd.query(P,k=4); w=1/(d+1e-4); w/=w.sum(1,keepdims=True); n=nrm((cn[i]*w[...,None]).sum(1)); q=(cp[i]*w[...,None]).sum(1); s=((P-q)*n).sum(1); P=P+(0 if oz else 1)*n*(np.clip(.0085-s,0,.03)*(d[:,0]<.07)*(P[:,2]<1.52))[:,None]
        sd,nn=yakin(y,P); u=(sd<.0062)&(sd>-.03)&(P[:,2]>1.55); P=P+nn*(np.where(u,.0062-sd,0))[:,None]
    return P
BOY=(slice(int(.36*2048),int(.40*2048)),slice(int(.40*2048),int(.47*2048)))
def tenoran(ad,tex): return np.clip(np.median(tex[BOY].reshape(-1,3).astype(np.float32),0)/np.maximum(np.median(oku(ad,'head_color')[BOY].reshape(-1,3).astype(np.float32),0),20),.35,2.2)
def tenmask(rgb,ad):
    """govde dokusunda ten pikselleri: sahibinin boyun rengine yakin olanlar"""
    q=np.median(oku(ad,'head_color')[BOY].reshape(-1,3).astype(np.float32),0); s=cv2.resize(rgb,(1024,1024),interpolation=cv2.INTER_AREA); L=s.sum(-1)+1; cr=s/L[...,None]; cq=q/q.sum(); d=np.abs(cr-cq).max(-1); l=L/q.sum(); m=((d<.040)&(l>.45)&(l<1.75)).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((7,7),np.uint8)); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((15,15),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(m); 
    for i in range(1,n):
        if st[i,4]<1500: m[lab==i]=0
    return cv2.resize(cv2.GaussianBlur(m.astype(np.float32),(0,0),1.5),(2048,2048))
def elten(tex,ad):
    r=tenoran(ad,tex)
    def g(rgb):
        if rgb.shape[0]!=2048: return rgb
        m=tenmask(rgb,ad)[...,None]; return np.clip(rgb*(1-m)+rgb*r*m,0,255)
    return g
# ---------------------------------------------------------------- sahne + cekim
def studyo2(c,yak=1.,donus=.24,sac=1.):
    cz,cy=(1.668,-.045) if c=='e' else (1.590,.015); h=(0,cy,cz)
    isik('ana',(-.85,cy-1.15,cz+.55),h,23,.60,(1,.955,.90)); isik('dolgu',(1.3,cy-1.05,cz+.0),h,8.5,1.5,(.84,.90,1)); isik('kontur',(.95,cy+.95,cz+.55),h,17*sac,.5,(1,.93,.85)); isik('kontur2',(-1.0,cy+.85,cz+.35),h,10*sac,.5,(.80,.88,1)); isik('alt',(0,cy-.9,cz-.8),h,2.2,.8,(1,.93,.88))
    W=bpy.context.scene.world.node_tree.nodes['Background']; W.inputs[0].default_value=(.42,.46,.55,1); W.inputs[1].default_value=.16
    r=1.62*yak; kamera((r*math.sin(donus),cy-r*math.cos(donus),cz+.030),(0,cy+.005,cz-.046),85); return h
def fon(im,renk=((58,66,84),(20,23,32))):
    a=np.array(im).astype(np.float32); h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; r=np.hypot((x-w*.5)/(w*.72),(y-h*.40)/(h*.72)); t=np.clip(r,0,1)[...,None]**1.3; f=np.array(renk[0])*(1-t)+np.array(renk[1])*t; al=a[...,3:]/255; o=a[...,:3]*al+f*(1-al); o+=np.random.RandomState(1).randn(h,w,1)*1.1; return Image.fromarray(np.clip(o,0,255).astype(np.uint8))
def ciz(cikti,maske_ad=None):
    """gurultu gidericinin sac tellerini silmemesi icin ham pikselle karistirilir"""
    import OpenEXR
    s=bpy.context.scene; vl=bpy.context.view_layer; vl.cycles.denoising_store_passes=True; vl.use_pass_object_index=True
    for o in s.objects: o.pass_index=1 if o.name.split('.')[0] in('sac','sakal','kas','kirpik') else 0
    r=s.render.image_settings; r.media_type='MULTI_LAYER_IMAGE'; r.file_format='OPEN_EXR_MULTILAYER'; r.color_depth='16'; r.exr_codec='ZIP'; s.render.filepath=cikti+'_x'; bpy.ops.render.render(write_still=True)
    f=cikti+'_x.exr'; f=f if os.path.exists(f) else cikti+'_x'; C={n:v for q in OpenEXR.File(f,separate_channels=True).parts for n,v in q.channels.items()}; g=lambda ek:next(np.asarray(v.pixels,dtype=np.float32) for n,v in C.items() if n.endswith(ek)); T=np.stack([g('Combined.'+q) for q in 'RGBA'],-1); N_=np.stack([g('Noisy Image.'+q) for q in 'RGB'],-1); ix=g('Index.X'); os.remove(f)
    global KAPLAMA; KAPLAMA=((ix>.5)&(ix<1.5)).astype(np.float32); m=cv2.GaussianBlur((ix>.5).astype(np.float32),(0,0),1.)[...,None]; w=.15+.35*m; L=T[...,:3].max(-1,keepdims=True); N_=np.minimum(N_,L*2.2+.02); T[...,:3]=T[...,:3]*(1-w)+N_*w
    h,wd=T.shape[:2]; im=bpy.data.images.new('son',wd,h,alpha=True,float_buffer=True); im.colorspace_settings.name='Linear Rec.709'; im.alpha_mode='PREMUL'; im.pixels.foreach_set(T[::-1].astype(np.float32).ravel()); r.media_type='IMAGE'; r.file_format='PNG'; r.color_mode='RGBA'; r.color_depth='8'; im.save_render(cikti+'_ham.png',scene=s); return Image.open(cikti+'_ham.png').convert('RGBA')
def kenarnok(y):
    t=y.t; e=np.sort(np.r_[t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]],1); u,s=np.unique(e,axis=0,return_counts=True); k=np.unique(u[s==1]); return y.v[k[y.v[k,2]<(1.50 if y.c=='k' else 1.57)]]
def kenarsol(y,gen=.030):
    """boyun alt kenari kiyafetin tenine yumusak gecer"""
    from collections import Counter
    t=y.t; e=np.sort(np.r_[t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]],1); u,s=np.unique(e,axis=0,return_counts=True); k=np.unique(u[s==1]); k=k[y.v[k,2]<(1.50 if y.c=='k' else 1.57)]; me=y.o.data; co=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',co); d=cKDTree(y.v[k]).query(co.reshape(-1,3))[0]; a=me.attributes.new('kenar','FLOAT','POINT'); a.data.foreach_set('value',ss(.002,gen,d).astype(np.float32)); m=me.materials[0]; t,b=dugum(m); n=t.nodes.new('ShaderNodeAttribute'); n.attribute_name='kenar'; g=t.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.97; t.links.new(n.outputs['Fac'],g.inputs[0]); lp=t.nodes.new('ShaderNodeLightPath'); mx=t.nodes.new('ShaderNodeMix'); t.links.new(lp.outputs['Is Camera Ray'],mx.inputs[0]); t.links.new(g.outputs[0],mx.inputs[2]); t.links.new(n.outputs['Fac'],mx.inputs[3]); t.links.new(mx.outputs[0],b.inputs['Alpha'])
def boyunluk(ad,tex,y):
    """kiyafetin kendi boyun/dekolte derisi: kafa parcasinin altinda kalan bosluk kapanir"""
    m,lt=parca(ad,'_head'); p,uv,t,vi=ucgenle(m,lt); zt=1.50 if y.c=='k' else 1.57; g=coo_matrix((np.ones(len(t)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),(len(p),)*2); nc,lab=connected_components(g,False); cu=uv[t].mean(1); ic=(cu[:,1]>.45)&(np.abs(cu[:,0]-.5)<.2)&(cu[:,1]<.85); yz=np.bincount(lab[t[:,0]][ic]).argmax(); sec=(lab[t[:,0]]==yz)&(p[t][...,2].max(1)<zt); 
    if not sec.any(): return
    T=t[sec]; u,inv=np.unique(T,return_inverse=True); P=pozla(ad,p[u],[m['w'][vi[q]] for q in u]); sd,nn=yakin(y,P); alt=y.v[:,2].min(); dd=y.kd.query(P)[0]; ke=kenarnok(y); ic=ss(.012,.034,cKDTree(ke).query(y.v[y.kd.query(P)[1]])[0]); P=P-nn*(np.clip(sd+.0009+.007*ic,-.012,.016)*np.exp(-(np.maximum(dd-np.abs(sd),0)/.022)**2))[:,None]
    im=np.clip(oku(ad,'head_color').astype(np.float32)*tenoran(ad,tex),0,255); nr=oku(ad,'head_normal')
    if y.c=='k': q=slice(int(.33*2048),int(.56*2048)); u=im[q].astype(np.uint8); b_=cv2.resize(cv2.GaussianBlur(cv2.medianBlur(cv2.resize(u,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA),41),(0,0),4),(2048,u.shape[0])).astype(np.float32); im[q]=b_+np.clip(im[q]-b_,-7,7); nr=nr.astype(np.float32); nr[q]=cv2.GaussianBlur(nr[q],(0,0),9)
    o=nesne('boyun',P,inv.reshape(-1,3),uv[T].reshape(-1,2),tenmalz('btn',im,nr),sub=1); o.modifiers[0].uv_smooth='PRESERVE_BOUNDARIES'
def yuzeyal(o,sev=2):
    """carpisma icin sik yuzey noktalari"""
    m=o.modifiers[0]; e0=m.levels; m.levels=sev; dg=bpy.context.evaluated_depsgraph_get(); dg.update(); ev=o.evaluated_get(dg); e=ev.to_mesh(); n=len(e.vertices); co=np.empty(n*3,np.float32); e.vertices.foreach_get('co',co); no=np.empty(n*3,np.float32); e.vertices.foreach_get('normal',no); ev.to_mesh_clear(); m.levels=e0; co=co.reshape(-1,3); no=no.reshape(-1,3); k=co[:,2]>1.05; return cKDTree(co[k]),co[k],no[k]
def kaynat(g):
    """dekolte derisini kiyafet agina kaynat: arada cizgi kalmasin"""
    b=bpy.data.objects.get('boyun')
    if b is None: return
    bm=bmesh.new(); bm.from_mesh(g.data); n0=len(bm.faces); bm.from_mesh(b.data); bm.faces.ensure_lookup_table()
    for f in bm.faces[n0:]: f.material_index=1
    kv=[v for v in bm.verts if v.is_boundary]; bmesh.ops.remove_doubles(bm,verts=kv,dist=.0045); g.data.materials.append(b.data.materials[0]); bm.to_mesh(g.data); bm.free(); bpy.data.objects.remove(b)
def hazirla(K_,donus):
    c=K_['c']; y0=K_['yuz']; P=np.load(f'taban/{y0}.npy').astype(float); tex=np.array(Image.open(f'taban/{K_.get("doku",y0)}_c.png')); nor=np.array(Image.open(f'taban/{K_.get("doku",y0)}_n.png'))
    if K_.get('temiz'): t_,n_=temizle(c,K_.get('doku',y0),True); tex,nor=np.clip(t_,0,255),np.clip(n_,0,255)
    if K_.get('boyun'): # boyundaki yaka/kolye izi temiz ciltle degisir
        bk_='Business_Male_04' if c=='e' else 'Female_Adult_01'; bt=np.array(Image.open(f'taban/{bk_}_c.png')).astype(np.float32); bn=np.array(Image.open(f'taban/{bk_}_n.png')).astype(np.float32); t=tex.astype(np.float32); w=ss(*((.455,.485) if c=='e' else (.385,.425)),np.arange(2048,dtype=np.float32)/2048)[:,None,None]; a_=slice(int((.40 if c=='e' else .36)*2048),int((.45 if c=='e' else .385)*2048)); o_=np.median(t[a_,850:1200].reshape(-1,3),0)/np.median(bt[a_,850:1200].reshape(-1,3),0); tex=np.clip(t*(1-w)+bt*o_*w,0,255); nor=np.clip(nor*(1-w)+bn*w,0,255)
    if K_.get('ayna'): # lekeli yarimi temiz yarimla degistir
        t=tex.astype(np.float32); n=nor.astype(np.float32); m=np.zeros(t.shape[:2],np.float32); N=2048; m[int(.17*N):int(.36*N),(slice(int(.60*N),int(.72*N)) if K_['ayna']>0 else slice(int(.28*N),int(.465*N)))]=1; ab=K_.get('aynalt',0); m[int(.30*N):int(ab*N),(slice(int(.56*N),int(.72*N)) if K_['ayna']>0 else slice(int(.28*N),int(.44*N)))]=1 if ab else 0; m=blur(m,18)[...,None]; tf=t[:,::-1]; nf=n[:,::-1].copy(); nf[...,0]=255-nf[...,0]; tex=t*(1-m)+tf*m; nor=n*(1-m)+nf*m
    P=yontu(c,P,K_.get('yontu',{})); yas=K_.get('yas',0)
    if yas: P,tex,nor=yaslandir(c,P,tex,nor,yas,K_.get('yaskay','Male_Adult_03'))
    if K_.get('ton') is not None: tex=np.clip(tex.astype(np.float32)*np.array(K_['ton']),0,255)
    P=ifade(c,P,**K_.get('ifade',{})); r=K_['sac'][1]; kir=K_.get('kir',0); s=K_['sac'][0]
    if s and not K_.get('ortu'): # sac dibi golgesi
        g=blur(kokmaske(c,ilk=-.004 if s!='seyrek' else -.012,acik=1. if s=='seyrek' else None,tepe=.6 if s=='seyrek' else 0),7)[...,None]*(.62 if s!='seyrek' else .35); q=np.array(r,np.float32)*(1-kir*.0)+np.array([120,118,115])*0; q=q*(1-kir)+np.array([150,146,140])*kir; tex=tex*(1-g)+q*g
    if K_.get('sakal') in('kirli','kisa','gur','keci','pos','biyik'):
        q=np.array(r,np.float32)*(1-kir)+np.array([140,137,132])*kir; g=blur(sakal_maske('e'),6)[...,None]*{'kirli':.16,'kisa':.30,'gur':.42}.get(K_['sakal'],0); tex=tex*(1-g)+q*g
    if c=='k': # kolye izini sil, dudak rengi
        t=tex.astype(np.float32); q=slice(int(.35*2048),int(.52*2048)); bl=cv2.medianBlur(cv2.resize(t[q].astype(np.uint8),None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA),41); bl=cv2.resize(cv2.GaussianBlur(bl,(0,0),4),(2048,t[q].shape[0])).astype(np.float32); fa=t[q]-bl; fa=np.clip(fa,-7,7); r_=np.linspace(0,1,t[q].shape[0],dtype=np.float32); wy=ss(0,.18,r_)[:,None,None]; t[q]=t[q]*(1-wy)+(bl+fa)*wy
        n_=nor.astype(np.float32); nb=cv2.GaussianBlur(n_[q],(0,0),9); n_[q]=n_[q]*(1-wy)+nb*wy; nor=n_
        rn=blur(poli([(292,150),(226,150),(214,172),(232,200),(292,198)]),9)[...,None]*.62; gr=t@np.array([.3,.59,.11],np.float32); tn=np.median(t[int(.42*2048):int(.46*2048),int(.36*2048):int(.42*2048)].reshape(-1,3),0) if 0 else np.median(t[int(.30*2048):int(.33*2048),int(.33*2048):int(.37*2048)].reshape(-1,3),0); hd=gr[...,None]*(tn/(tn@np.array([.3,.59,.11]))); t=t*(1-rn)+hd*rn
        ruj=K_.get('ruj',(1.02,.86,.86)); dm=blur(poli([(300,226),(282,230),(270,238),(282,254),(300,258)]),3)[...,None]; t=t*(1-dm)+t*np.array(ruj,np.float32)*dm; tex=np.clip(t,0,255)
    if c=='e': t=tex.astype(np.float32); rn=blur(poli([(292,150),(226,150),(214,172),(232,200),(292,198)]),9)[...,None]*.40; gr=t@np.array([.3,.59,.11],np.float32); tn=np.median(t[int(.30*2048):int(.33*2048),int(.33*2048):int(.37*2048)].reshape(-1,3),0); tex=np.clip(t*(1-rn)+gr[...,None]*(tn/(tn@np.array([.3,.59,.11])))*rn,0,255)
    y=kafa_kur(c,P,tex,nor,yas=max(yas,K_.get('puruz',0))); y.goz=gozler(y.b,P,K_.get('goz',(92,58,34)),bak=(math.sin(donus)*.62,-1,.01),s=len(y0))
    kr=tuple(q*.85 for q in K_.get('kasrenk',r)); k=kas(y,tex,n=1500 if c=='e' else 1200); egriler('kas',k,.000048,.00001,sacmalz(kr,ad='kas',kir=kir*.45)); ki=kirpik(y); egriler('kirpik',ki,.000058 if c=='k' else .000046,.000012,sacmalz((14,10,9),ad='kir'))
    return y,tex
def cek(K_,cikti,w=960,h=1200,sp=20,yak=1.,donus=.24,kucult=1.5,ham=False,boy=None):
    t0=time.time(); c=K_['c']; sahne(w,h,sp); y0=K_['yuz']; r=K_['sac'][1]; kir=K_.get('kir',0); s=K_['sac'][0]; y,tex=hazirla(K_,donus)
    ek=None; giy=K_['giy']; kd=kiyafet(giy[0],giy[1] if len(giy)>1 else None,None if giy[0]=='Female_Adult_06' else elten(tex,giy[0]),kol=22 if K_.get('ortu') else 36); K_.get('ortu') or (boyunluk(giy[0],tex,y),kaynat(kd[3]),kenarsol(y)); ek=yuzeyal(kd[3]) if s in('uzun','uzundalga','omuz') else kd[:3]
    if K_.get('ortu'):
        P2,T,uv=ortu(); P2=orteit(P2,T,ek,y,giy[0]=='Female_Adult_06'); tepekes(y); o=nesne('ortu',P2,T,uv,kumasmalz('Female_Adult_06','f202_head',K_['ortu'],.72),sub=1); o.modifiers[0].uv_smooth='PRESERVE_BOUNDARIES'
    elif s: hh,rr=stil(y,s,ekc=ek if s in('uzun','uzundalga','omuz') else None,**K_.get('sacek',{})); egriler('sac',hh,rr,rr*.35,sacmalz(r,kir=kir))
    if K_.get('sakal'): egriler('sakal',sakal(y,K_['sakal']),.000058,.00002,sacmalz(K_.get('sakalrenk',r),puruz=.35,kir=K_.get('sakalkir',kir),ad='sk'))
    if K_.get('gozluk'): gozluk(y,K_['gozluk'])
    t1=time.time(); studyo2(c,yak,donus,**K_.get('isik',{})); im=ciz(cikti)
    a=np.array(im).astype(np.float32); al=a[...,3:]/255; a[...,:3]*=1; im=Image.fromarray(np.dstack([a[...,:3],a[...,3]]).clip(0,255).astype(np.uint8)); im=im.resize((int(w/kucult),int(h/kucult)),Image.LANCZOS); im.save(cikti+'.png'); fon(im).save(cikti+'.jpg',quality=93); os.remove(cikti+'_ham.png'); print('TAMAM',K_.get('ad',y0),round(t1-t0,1),round(time.time()-t1,1),flush=True)
def gozluk(y,tip):
    """ince metal ya da kemik cerceve; goz konumuna oturur"""
    (m1,r1),(m2,r2)=sorted(y.goz,key=lambda q:q[0][0]); fy=y.goz[0][0][1]-.0405; cz=(m1[2]+m2[2])/2-.004; m=bpy.data.materials.new('cer'); t,b=dugum(m); ren={'kemik':(.012,.010,.009),'metal':(.55,.45,.30),'kahve':(.10,.04,.015),'gunes':(.01,.01,.012)}[tip]; b.inputs['Base Color'].default_value=(*ren,1); b.inputs['Roughness'].default_value=.22; b.inputs['Metallic'].default_value=1. if tip=='metal' else 0; b.inputs['Coat Weight'].default_value=.6
    cam=bpy.data.materials.new('cam'); t,b=dugum(cam); b.inputs['Roughness'].default_value=.0; b.inputs['Base Color'].default_value=(.02,.02,.025,1) if tip=='gunes' else (.30,.32,.35,1); b.inputs['Alpha'].default_value=.90 if tip=='gunes' else .035; b.inputs['Specular IOR Level'].default_value=.6
    kal=.0011 if tip=='metal' else .0021; W,H,us={'metal':(.0285,.0190,3.0),'kemik':(.0290,.0188,3.6),'kahve':(.0290,.0188,3.6)}[tip] if tip!='gunes' else (.0294,.0212,2.8)
    def tup(pts,r,kap=False,mt=m):
        cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=4; s=cu.splines.new('POLY'); s.points.add(len(pts)-1); [setattr(s.points[i],'co',(*p,1)) for i,p in enumerate(pts)]; s.use_cyclic_u=kap; cu.materials.append(mt); o=bpy.data.objects.new('c',cu); bpy.context.scene.collection.objects.link(o)
    for m0 in(m1,m2):
        sg=np.sign(m0[0]); cx=m0[0]*1.02; th=np.linspace(0,2*np.pi,72,endpoint=False); X=np.sign(np.cos(th))*np.abs(np.cos(th))**(2/us)*W; Z=np.sign(np.sin(th))*np.abs(np.sin(th))**(2/us)*H*(1+.10*np.sin(th)*0); Y=fy+(np.abs(cx+X)/.06)**2*.006; pts=np.c_[cx+X,Y,cz+Z]; tup(pts,kal,True); me=bpy.data.meshes.new('l'); me.from_pydata(pts.tolist(),[],[list(range(72))]); me.materials.append(cam); o=bpy.data.objects.new('l',me); bpy.context.scene.collection.objects.link(o)
        kx=.0775 if y.c=='e' else .0715; ky=.004 if y.c=='e' else .058; dx=abs(cx)+W; Q=np.array([(sg*(dx-.001),Y.max()+.0005,cz+.007),(sg*(dx+.0035),Y.max()+.003,cz+.0075),(sg*(dx+.0050),Y.max()+.012,cz+.007),(sg*((dx+kx)/2+.0025),(fy+ky)/2,cz+.004),(sg*kx,ky-.004,cz+.002),(sg*(kx-.003),ky+.012,cz-.018)]); tt=np.linspace(0,5,26); Q=np.stack([np.interp(tt,range(6),Q[:,e]) for e in range(3)],1); Q0=Q[:,0].copy()
        for _ in range(8): sd,nn=yakin(y,Q); Q[:,0]+=sg*np.clip(.0022-sd,0,.004)*(tt>1.2)*(tt<4.6)
        ds=np.convolve(np.pad(Q[:,0]-Q0,4,'edge'),np.ones(9)/9,'valid'); ds=np.where(sg*ds>sg*(Q[:,0]-Q0),ds,Q[:,0]-Q0); Q[:,0]=Q0+np.convolve(np.pad(ds,2,'edge'),np.ones(5)/5,'valid'); tup([tuple(q) for q in Q],kal*.9)
    a=m2[0]*1.02-W; tup([(-a*np.cos(q),fy-.0015*np.sin(q),cz+.004+.004*np.sin(q)) for q in np.linspace(0,np.pi,14)],kal)
G_={'AK_44_MouthSmileLeft':.22,'AK_45_MouthSmileRight':.22}
if __name__=='__main__':
    T=[dict(ad='a',c='e',yuz='Business_Male_01',sac=('yan',(38,25,18)),giy=('Business_Male_01',),ifade=G_),
     dict(ad='b',c='e',yuz='Male_Adult_08',sac=('geri',(26,18,14)),sakal='kisa',giy=('Business_Male_03',),ifade={'AK_27_MouthClose':.3}),
     dict(ad='c',c='k',yuz='Female_Adult_05',ayna=1,sac=('uzundalga',(46,28,18)),giy=('Business_Female_04',),ifade=G_),
     dict(ad='d',c='k',yuz='Female_Adult_01',sac=('kut',(74,56,42)),kir=.35,yas=.85,giy=('Business_Female_02',),gozluk='metal',ifade=G_),
     dict(ad='e',c='k',yuz='Female_Adult_11',sac=('',(20,15,13)),ortu=(.62,.70,.80),giy=('Female_Adult_06',),ifade=G_)]
    sec=sys.argv[1] if len(sys.argv)>1 else 'abcde'
    for t in T:
        if t['ad'] in sec:
            try: cek(t,'/tmp/k_'+t['ad'],yak=.86,sp=int(os.environ.get('SP','32')))
            except Exception: import traceback; traceback.print_exc()
