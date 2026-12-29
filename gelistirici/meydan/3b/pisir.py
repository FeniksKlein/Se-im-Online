import bpy,pickle,math,numpy as np,time,sys,json
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
from mathutils.geometry import tessellate_polygon
from mathutils import Vector
from PIL import Image
S=pickle.load(open('sahne.pkl','rb'));rng=np.random.default_rng(3);np.seterr(all='ignore');t0=time.time()
def say(*a):print(round(time.time()-t0,1),*a,flush=True)
na,Vna,nis=S['ana']
CAR=('arabaX','arabaY','kisi')
# ---- malzeme sırası
MATS=['trav','travk','kirec','beton','koyutas','cati','cati2','asf','kald','meyd','cim','toprak','kiremit','bronz','pirinc','metal','kmetal','beyaz','cizgi','bordo','kirmizi','bezb','semsiye','su','govde','insan','insan2','cam','camg','far','stop','lamba','w0','w1','w2','w3','w4','w5','w6','w7','a0','a1','a2','a3','a4','a5','ledy','led2','zarf','tunc','havuz','ahsap','tepe','bina','scam','led','ledg','cam_ag','ten','sus1']
MI={m:i for i,m in enumerate(MATS)}
ALB=dict(trav=.68,travk=.55,kirec=.72,beton=.35,koyutas=.07,cati=.1,cati2=.2,asf=.03,kald=.24,meyd=.4,cim=.06,toprak=.06,kiremit=.1,bronz=.1)
EM={'w0':1.,'w1':1.25,'w2':.8,'w3':1.3,'w4':.5,'w5':.22,'w6':.12,'w7':.32,'zarf':1.6,'led2':1.2,'ledy':2.5,'led':1.0,'ledg':1.0}
# ---- kutular: ışık için büyük duvarları böl
K=[]
for i,k in enumerate(S['kut']):
    m,x,y,z,sx,sy,sz,rz,e=k
    if isinstance(e,str) and e in CAR:continue
    if m in('led','ledg','scam'):continue
    kar=1 if (i>=na) else 0
    if m in('trav','travk','kirec') and not rz and sz>.55 and y<78:
        nz=max(1,round(sz/.5));nx=max(1,round(sx/1.0)) if sx>1.5 else 1;ny=max(1,round(sy/1.2)) if sy>1.8 else 1
        if nx*ny*nz>1:
            for a in range(nx):
                for b in range(ny):
                    for c in range(nz):
                        if 0<a<nx-1 and 0<b<ny-1 and c<nz-1:continue
                        K.append((m,x-sx/2+(a+.5)*sx/nx,y-sy/2+(b+.5)*sy/ny,z+c*sz/nz,sx/nx,sy/ny,sz/nz,0,e,kar))
            continue
    K.append((m,x,y,z,sx,sy,sz,rz,e,kar))
say('kutu',len(S['kut']),'->',len(K))
N=len(K);P=np.array([[k[1],k[2],k[3]] for k in K]);D=np.array([[k[4],k[5],k[6]] for k in K]);RZ=np.array([k[7] for k in K]);KM=np.array([MI[k[0]] for k in K]);KAR=np.array([k[9] for k in K])
# yüz: 0 ön(-y) 1 sol(-x) 2 sağ(+x) 3 üst 4 arka ; köşe sırası (u0v0,u1v0,u0v1,u1v1)
FC=np.array([[[-.5,-.5,0],[.5,-.5,0],[-.5,-.5,1],[.5,-.5,1]],[[-.5,.5,0],[-.5,-.5,0],[-.5,.5,1],[-.5,-.5,1]],[[.5,-.5,0],[.5,.5,0],[.5,-.5,1],[.5,.5,1]],[[-.5,-.5,1],[.5,-.5,1],[-.5,.5,1],[.5,.5,1]],[[.5,.5,0],[-.5,.5,0],[.5,.5,1],[-.5,.5,1]]],float)
FN=np.array([[0,-1,0],[-1,0,0],[1,0,0],[0,0,1],[0,1,0]],float)
def don(v,rz):
    c,s=np.cos(rz),np.sin(rz);o=v.copy();o[...,0]=v[...,0]*c-v[...,1]*s;o[...,1]=v[...,0]*s+v[...,1]*c;return o
def kose(F):   # N,5,4,3
    q=F[None]*D[:,None,None,:];return don(q,RZ[:,None,None])+P[:,None,None,:]
KC=kose(FC);KNn=don(np.repeat(FN[None],N,0),RZ[:,None])
tri=[];tm=[];tf=[]   # üçgen köşeleri, malzeme, (kaynak)
T=np.concatenate([KC[:,:,[0,1,3]],KC[:,:,[0,3,2]]],2).reshape(-1,3,3)
Tm=np.repeat(KM,10);Tsrc=np.repeat(np.arange(N*5),2)
# ---- örgüler
MV=[];MM=[];MK=[]
def orgu(ad,v,f,kar=0):
    m=MI[ad];v=[tuple(p) for p in v];o=[]
    for q in f:
        if len(q)==3:o.append(q)
        elif len(q)==4 :o+=[(q[0],q[1],q[2]),(q[0],q[2],q[3])]
        else:
            pp=[Vector(v[i]) for i in q];o+=[tuple(q[i] for i in t) for t in tessellate_polygon([pp])]
            # tessellate yönü bozabilir: normali düzelt
            n=sum((a.cross(b) for a,b in zip(pp,pp[1:]+pp[:1])),Vector((0,0,0)));L=len(q)-2
            for j in range(len(o)-L,len(o)):
                a,b,c=[Vector(v[i]) for i in o[j]]
                if (b-a).cross(c-a).dot(n)<0:o[j]=(o[j][0],o[j][2],o[j][1])
    if not o:return
    MV.append(np.array(v)[np.array(o)]);MM.append(np.full(len(o),m));MK.append(np.full(len(o),kar))
for ad,(v,f) in S['V'].items():
    if ad in('su',):pass
    nv,nf=Vna.get(ad,(0,0))
    if nf:orgu(ad,v,f[:nf])
    if len(f)>nf:orgu(ad,v,f[nf:],1)
for ad,(v,f) in S['ek'].items():orgu('tunc' if ad.startswith('atli') else 'bronz',v,f)
MV=np.concatenate(MV);MM=np.concatenate(MM);MK=np.concatenate(MK)
# kişi gövdelerinin başları (insan2 küçük silindirler) çıkarılır: yürüyen insanları motor çizer
ins=(MM==MI['insan2'])&(MK==0);MV,MM,MK=MV[~ins],MM[~ins],MK[~ins]
say('örgü üçgen',len(MV))
AT=[]   # ağaç taçları ışığı keser (yaklaşık)
for tip,t,x,y,z,b,bz,r in S['ag']:
    n=6;ico=[]
    if tip=='servi':a,h0,h1=.07*b,.06*bz,.9*bz
    else:a,h0,h1=.2*b,.22*bz,.6*bz
    for i in range(n):
        q,p=i*math.tau/n,(i+1)*math.tau/n;A=(x+a*math.cos(q),y+a*math.sin(q),z+(h0+h1)/2);B=(x+a*math.cos(p),y+a*math.sin(p),z+(h0+h1)/2);ico+=[[A,B,(x,y,z+h1)],[B,A,(x,y,z+h0)]]
    AT+=ico
AT=np.array(AT)
A0=np.concatenate([T,MV,AT]);Am=np.concatenate([Tm,MM,np.full(len(AT),MI['cim'])]);nT,nM=len(T),len(MV);Ak=np.concatenate([np.repeat(KAR,10),MK,np.zeros(len(AT))])
# ---- görünürlük: kameralardan ışın
YAK=dict(anitkabir=((8.6,48.2,6.0),(-1.6,69,5.05),45),atli=((2.7,30.6,1.35),(.25,33.95,1.62),40),meclis=((3.3,28.0,2.2),(-.15,37.6,1.35),45),devlet=((-2.3,20.9,2.0),(-3.5,26.8,.85),46),medya=((1.5,21.7,2.1),(3.6,26.8,1.05),44),parti=((-1.0,15.6,1.9),(-2.75,19.2,1.0),40),secim=((1.5,15.9,1.5),(0,19.2,.62),36),toplum=((1.1,15.4,2.0),(2.8,19.2,.5),38),ekonomi=((-.6,12.15,1.55),(-2.25,14.7,.75),42),sohbet=((.85,11.9,1.5),(2.25,14.75,.4),50),gundem=((-1.0,8.9,1.15),(-1.65,11.3,.56),40),ben=((1.05,8.7,1.25),(1.68,11.3,.32),40))
def sahne(tris):
    sc=rs.EmbreeScene();TriangleMesh(sc,tris.astype(np.float32));return sc
gor=np.zeros(nT+nM,bool);sv=sahne(A0[:nT+nM])
def isinla(o,yon,w,h,fx,sy=0):
    f=np.array(yon,float);f/=np.linalg.norm(f);r=np.cross(f,[0,0,1]);r/=np.linalg.norm(r);u=np.cross(r,f)
    X,Y=np.meshgrid((np.arange(w)+rng.random())/w*2-1,(np.arange(h)+rng.random())/h*2-1);k=math.tan(fx/2)
    d=f[None]+X.reshape(-1,1)*k*r[None]+(Y.reshape(-1,1)*k*h/w+sy)*u[None];d/=np.linalg.norm(d,axis=1)[:,None]
    q=sv.run(np.repeat(np.array(o,np.float32)[None],len(d),0),d.astype(np.float32),query='INTERSECT');gor[q[q>=0]]=True
A=math.radians(25);T1664=1664/1014
for dx in(-3.4,-1.7,0,1.7,3.4):
    for dy,dz in((0,0),(1.2,-.6),(-.8,.5)):
        fx=2*math.atan(math.tan(math.radians(21))/T1664*1.12);q=math.asin(dx/24);isinla((dx,24-24*math.cos(q)+dy,10+dz),(-math.sin(q)*math.cos(A),math.cos(q)*math.cos(A),-math.sin(A)),1500,3000,fx,-.09)
for k,(o,h,a) in YAK.items():
    for dx in(-.5,0,.5):
        for dz in (0,.25):isinla((o[0]+dx,o[1],o[2]+dz),np.subtract(h,o)-np.array([dx*.6,0,dz]),900,1500,math.radians(a*1.4))
say('görünen üçgen',gor[:nT].sum(),'/',nT,gor[nT:].sum(),'/',nM)
kg=gor[:nT].reshape(N,10).any(1)|(KAR==1)|np.isin(KM,[MI['zarf'],MI['pirinc']]);yuz=gor[:nT].reshape(N,5,2).any(2);yuz|=np.isin(KM,[MI['zarf'],MI['pirinc']])[:,None];say('kutu kalan',kg.sum(),'yüz oranı',yuz[kg].mean(0))
mg=gor[nT:]|(MK==1)
# ---- ışık pişirme
occ=np.isin(Am,[MI[k] for k in('scam','su')],invert=True)&(Ak==0);_a=np.linalg.norm(np.cross(A0[:,1]-A0[:,0],A0[:,2]-A0[:,0]),axis=1)>1e-9;occ&=_a;OT=A0[occ];OM=Am[occ];so=sahne(OT)
L=np.array([(a[0],a[1],a[2],a[3]) for a in S['isik'][:nis]],float)
L=np.concatenate([L,[[x*1.0,36.05,2.06,7.] for x in np.linspace(-2.4,2.4,7)]]);alb=np.full(len(MATS),.25);emi=np.zeros(len(MATS))
for k,v in ALB.items():alb[MI[k]]=v
for k,v in EM.items():emi[MI[k]]=v
nrm=np.cross(OT[:,1]-OT[:,0],OT[:,2]-OT[:,0]);nrm/=np.linalg.norm(nrm,axis=1)[:,None]+1e-12
KE=1/(4*math.pi**2)*.36
def dogrudan(p,n,LL=L):
    E=np.zeros(len(p))
    for l in LL:
        v=l[:3]-p;r2=(v**2).sum(1);c=(v*n).sum(1);g=l[3]*KE*c/np.maximum(r2,.0025)**1.5;s=np.flatnonzero((g>.0005)&(c>0))
        if not len(s):continue
        d=v[s];uz=np.sqrt(r2[s]);j=l[:3]+rng.normal(0,.03,(len(s),3));d=j-p[s];uz=np.linalg.norm(d,axis=1);d/=uz[:,None]
        # yarıçap kadar geri dur
        h=so.run((p[s]+n[s]*.003).astype(np.float32),d.astype(np.float32),(uz-.03).astype(np.float32),query='OCCLUDED');E[s]+=np.minimum(g[s],6)*(h!=0) if False else np.minimum(g[s],6)*(np.asarray(h)==-1 if np.asarray(h).min()<0 else np.asarray(h)==0)
    return E
# OCCLUDED dönüş değeri denetimi
o=np.array([[0,20,5.]],np.float32);print('occ test',so.run(o,np.array([[0,0,1.]],np.float32),np.array([1.],np.float32),query='OCCLUDED'),so.run(o,np.array([[0,0,-1.]],np.float32),np.array([50.],np.float32),query='OCCLUDED'))
ORT=None
def topla(p,n,ns):
    W=np.zeros(len(p));G=np.zeros(len(p));t=np.where(np.abs(n[:,2:])<.9,[[0,0,1.]],[[1.,0,0]]);t=np.cross(t,n);t/=np.linalg.norm(t,axis=1)[:,None];b=np.cross(n,t)
    for k in range(ns):
        u=(k+rng.random(len(p)))/ns;f=rng.random(len(p))*2*math.pi;r=np.sqrt(u);d=(t*(r*np.cos(f))[:,None]+b*(r*np.sin(f))[:,None]+n*np.sqrt(1-u)[:,None])
        h=so.run((p+n*.003).astype(np.float32),d.astype(np.float32),query='INTERSECT');m=h<0
        G+=m*np.clip(.25+d[:,2]*1.2,0,1.2);q=h[~m];ters=(nrm[q]*d[~m]).sum(1)>0;w=emi[OM[q]]*.9+(ORT[q]*alb[OM[q]] if ORT is not None else 0);W[~m]+=np.minimum(w,2)*~ters
    return W/ns,G/ns
c=OT.mean(1);ORT=None
E1=dogrudan(c+nrm*.002,nrm);W1,G1=topla(c+nrm*.002,nrm,16);ORT=np.nan_to_num(E1+W1*.8);say('ilk sıçrama')
def pis(p,n,ns):
    e=np.zeros(len(p));w=np.zeros(len(p));g=np.zeros(len(p))
    for i in range(0,len(p),300000):
        s=slice(i,i+300000);e[s]=dogrudan(p[s],n[s]);w[s],g[s]=topla(p[s],n[s],ns)
    return e+w,g
def kod(e,g):return np.stack([np.clip(np.sqrt(np.maximum(e,0)/4),0,1)*255,np.clip(g,0,1)*255],-1).round().astype(np.uint8)
sel=np.flatnonzero(kg);FI=FC.copy();a_=FI*1.0
q=FC[None]*1.0;q=np.repeat(q,len(sel),0)   # köşeyi yüz merkezine doğru biraz çek
mrk=q.mean(2,keepdims=True);q=mrk+(q-mrk)*.84;q=don(q*D[sel][:,None,None,:],RZ[sel][:,None,None])+P[sel][:,None,None,:]
nn=np.repeat(KNn[sel][:,:,None,:],4,2);mk=yuz[sel]|(KAR[sel]==1)[:,None];mk4=np.repeat(mk[:,:,None],4,2)
B=np.zeros((len(sel),5,4,2),np.uint8);e,g=pis(q[mk4]+nn[mk4]*.004,nn[mk4],64);B[mk4]=kod(e,g);say('kutu ışığı',mk4.sum())
# örgü: düzgün normal + kaynak
mv=MV[mg];mm=MM[mg];mk_=MK[mg];fn=np.cross(mv[:,1]-mv[:,0],mv[:,2]-mv[:,0]);ln=np.linalg.norm(fn,axis=1);ok=ln>1e-10;mv,mm,mk_,fn=mv[ok],mm[ok],mk_[ok],fn[ok]/ln[ok][:,None]
key=np.round(mv.reshape(-1,3)*2000).astype(np.int64);_,inv=np.unique(np.concatenate([key,np.repeat(mm,3)[:,None],],1),axis=0,return_inverse=True);inv=inv.ravel()
cn=np.zeros((len(mv)*3,3));fr=np.repeat(fn,3,0);sr=np.argsort(inv);iv=inv[sr];bas=np.flatnonzero(np.r_[True,iv[1:]!=iv[:-1],True])
for a,b in zip(bas[:-1],bas[1:]):
    s=sr[a:b];n=fr[s];c_=n@n.T>.72;x=c_@n;cn[s]=x/(np.linalg.norm(x,axis=1)[:,None]+1e-9)
vv=np.concatenate([key,np.round(cn*100).astype(np.int64),np.repeat(mm,3)[:,None],np.repeat(mk_,3)[:,None]],1);un,ix,iv=np.unique(vv,axis=0,return_index=True,return_inverse=True);iv=iv.ravel()
vp=mv.reshape(-1,3)[ix];vn=cn[ix];vm=np.repeat(mm,3)[ix];vk=np.repeat(mk_,3)[ix];tr=iv.reshape(-1,3)
ce=np.zeros_like(vp);cs=np.zeros(len(vp));tc=vp[tr].mean(1)
for q in range(3):np.add.at(ce,tr[:,q],tc);np.add.at(cs,tr[:,q],1)
vi=vp+(ce/cs[:,None]-vp)*.22
e,g=pis(vi+vn*.006,vn,64);mb=kod(e,g);say('örgü köşe',len(vp),'üçgen',len(tr))
# zemin ışık haritaları
def harita(ad,x0,x1,y0,y1,z,w,h,ns):
    X,Y=np.meshgrid(x0+(np.arange(w)+.5)*(x1-x0)/w,y0+(np.arange(h)+.5)*(y1-y0)/h);p=np.stack([X.ravel(),Y.ravel(),np.full(w*h,z)],1);n=np.repeat([[0,0,1.]],len(p),0)
    e=np.zeros(len(p))
    for i in range(0,len(p),300000):e[i:i+300000]=dogrudan(p[i:i+300000],n[i:i+300000])
    X,Y=np.meshgrid(x0+(np.arange(w//2)+.5)*(x1-x0)/(w//2),y0+(np.arange(h//2)+.5)*(y1-y0)/(h//2));p=np.stack([X.ravel(),Y.ravel(),np.full(w*h//4,z)],1);n=np.repeat([[0,0,1.]],len(p),0);W=np.zeros(len(p));G=np.zeros(len(p))
    for i in range(0,len(p),300000):W[i:i+300000],G[i:i+300000]=topla(p[i:i+300000],n[i:i+300000],ns)
    import cv2
    # yapı içinde kalan (kapkara) noktaları doldur
    bu=lambda a:cv2.resize(cv2.GaussianBlur(cv2.medianBlur(a.reshape(h//2,w//2).astype(np.float32),3),(0,0),1.1),(w,h),interpolation=cv2.INTER_LINEAR)
    E=cv2.GaussianBlur(e.reshape(h,w).astype(np.float32),(0,0),.7)+bu(W);k=kod(E,bu(G));im=np.zeros((h,w,3),np.uint8);im[...,0]=k[...,0];im[...,1]=k[...,1];Image.fromarray(im[::-1]).save(ad+'.png');say(ad)
harita('isikA',-10,10,8,46,.065,768,1440,48);harita('isikB',-13,13,54,74,2.135,512,400,48)
pickle.dump(dict(MATS=MATS,P=P[sel],D=D[sel],RZ=RZ[sel],KM=KM[sel],KAR=KAR[sel],B=B,K=[K[i] for i in sel],vp=vp,vn=vn,vm=vm,vk=vk,mb=mb,tr=tr,ag=S['ag'],sus=S['sus'],bay=S['bay'],isik=S['isik'],nis=nis,blk=S['blk']),open('pisen.pkl','wb'));say('bitti')
