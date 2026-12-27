from temel import *
import scipy.sparse as sp, scipy.sparse.linalg as sla
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def hat(c,p):
    """sac cizgisi ustu >0 (metre)"""
    y,z,x=p[:,1],p[:,2],np.abs(p[:,0])
    if c=='e': ky,kz=[-.12,-.085,-.068,-.060,-.052,-.045,-.037,-.031,-.026,.009,.014,.024,.05,.12],[1.752,1.752,1.746,1.730,1.714,1.695,1.680,1.692,1.705,1.703,1.662,1.634,1.614,1.610]
    else: ky,kz=[-.06,-.015,.000,.008,.015,.021,.026,.055,.061,.070,.09,.13],[1.684,1.682,1.671,1.652,1.632,1.616,1.630,1.630,1.592,1.568,1.550,1.545]
    return z-np.interp(y,ky,kz)
B={}
def B_(c):
    if c not in B: B[c]=baz(c)
    return B[c]
def lap(b):
    n=len(b.p); t=b.t; e=np.r_[t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]; key=np.round(b.p*1e5).astype(int); _,k=np.unique(key,axis=0,return_inverse=True); b.k=k; e=k[e]; m=k.max()+1
    A=sp.coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(m,m)).tocsr(); A=((A+A.T)>0).astype(float); b.A=A; b.m=m; return b
def aktar(c,ad):
    b=B_(c); 
    if not hasattr(b,'A'): lap(b)
    m,lt=parca(ad,'_head'); p,uv,t,vi=ucgenle(m,lt); P=b.p.copy(); tam=np.zeros(len(P),bool)
    tr=cKDTree(uv); d,ix=tr.query(b.uv,k=3)
    # ayni uv'de birden cok nokta olabilir: en yakin konumu sec
    dp=np.linalg.norm(p[ix]-b.p[:,None],axis=2)+(d>.0022)*9; j=dp.argmin(1); ok=dp[np.arange(len(j)),j]<.06; P[ok]=p[ix[np.arange(len(j)),j]][ok]; tam=ok
    ana=b.lab==b.ana; km=tut_maske(c,ad)*blur(cv2.erode(ada_ic(ad).astype(np.uint8),np.ones((25,25))).astype(np.float32),6); kv=km[((1-b.uv[:,1])*2048).astype(int).clip(0,2047),(b.uv[:,0]*2048).astype(int).clip(0,2047)]
    f=~tam|(ana&(kv<.6))|(ana&(np.abs(b.p[:,0])>(.070 if c=='e' else .064))&(b.p[:,2]>(1.63 if c=='e' else 1.565))) 
    # ayni 3B noktayi paylasanlari ortala
    D=np.zeros((b.m,3)); say=np.zeros(b.m); np.add.at(D,b.k[~f],(P-b.p)[~f]); np.add.at(say,b.k[~f],1); sab=say>0; D[sab]/=say[sab,None]
    L=sp.diags(np.asarray(b.A.sum(1)).ravel())-b.A; q=np.where(~sab)[0]; s=np.where(sab)[0]; M=L[q][:,q]+sp.eye(len(q))*.02; D[q]=sla.spsolve(M.tocsc(),-(L[q][:,s]@D[s]))
    # aykiri noktalar: komsusundan 2.2mm'den fazla kopan yeniden cozulur
    for _ in range(3):
        dg=np.asarray(b.A.sum(1)).ravel(); r=np.linalg.norm(D-(b.A@D)/dg[:,None],axis=1); yk=np.zeros(b.m,bool); yk[b.k[ana]]=1; kotu=yk&(r>.0022); q=np.where(kotu)[0]
        if not len(q): break
        s=np.where(~kotu)[0]; M=L[q][:,q]+sp.eye(len(q))*1e-4; D[q]=sla.spsolve(M.tocsc(),-(L[q][:,s]@D[s]))
    # yuz disini yumusat (kafatasi)
    yum=np.zeros(b.m); np.maximum.at(yum,b.k,(ana&(kv<.6)).astype(float))
    for _ in range(12): D=np.where(yum[:,None]>0,.5*D+.5*(b.A@D)/dg[:,None],D)
    return b.p+D[b.k],float(tam[ana].mean())
def raster(b,v,N=2048,sec=None):
    """nokta degeri -> uv goruntusu"""
    im=np.zeros((N,N)+v.shape[1:],np.float32); dol=np.zeros((N,N),bool); uv=np.c_[b.uv[:,0]*N,(1-b.uv[:,1])*N]
    T=b.t if sec is None else b.t[sec]
    _ras(uv[T].astype(np.float64),v[T].reshape(len(T),3,-1).astype(np.float64),im.reshape(N,N,-1),dol); return im,dol
import numba
@numba.njit(cache=True)
def _ras(q,v,im,dol):
    N=im.shape[0]
    for i in range(len(q)):
        a,b,c=q[i,0],q[i,1],q[i,2]; d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(d)<1e-9: continue
        x0=max(int(min(a[0],b[0],c[0]))-1,0);x1=min(int(max(a[0],b[0],c[0]))+2,N);y0=max(int(min(a[1],b[1],c[1]))-1,0);y1=min(int(max(a[1],b[1],c[1]))+2,N)
        for y in range(y0,y1):
            for x in range(x0,x1):
                px,py=x+.5,y+.5; l0=((b[1]-c[1])*(px-c[0])+(c[0]-b[0])*(py-c[1]))/d; l1=((c[1]-a[1])*(px-c[0])+(a[0]-c[0])*(py-c[1]))/d; l2=1-l0-l1
                if l0>=-.02 and l1>=-.02 and l2>=-.02:
                    dol[y,x]=True
                    for k in range(im.shape[2]): im[y,x,k]=l0*v[i,0,k]+l1*v[i,1,k]+l2*v[i,2,k]
def blur(a,s):
    a=np.ascontiguousarray(a,np.float32); k=1
    while s/k>7: k*=2
    if k==1: return cv2.GaussianBlur(a,(0,0),s,borderType=cv2.BORDER_REFLECT)
    h,w=a.shape[:2]; d=cv2.resize(a,(w//k,h//k),interpolation=cv2.INTER_AREA); return cv2.resize(cv2.GaussianBlur(d,(0,0),s/k,borderType=cv2.BORDER_REFLECT),(w,h),interpolation=cv2.INTER_LINEAR)
MASK={}
def maske(c):
    if c in MASK: return MASK[c]
    b=B_(c); ana=(b.lab==b.ana)[b.t[:,0]]; pos,dol=raster(b,b.p,sec=ana); y,x=np.where(dol); h=np.full(dol.shape,-1,np.float32); h[y,x]=hat(c,pos[y,x]); MASK[c]=(pos,dol,h); return MASK[c]
BAG={}
DAR=set('Female_Adult_05 Female_Adult_03 Business_Female_03 Female_Adult_12 Female_Party_01 Female_Adult_08 Female_Adult_14'.split())
def poli(pts,n=2048,ayna=True):
    m=np.zeros((n,n),np.float32); q=np.array(pts,float)*n/600; tum=[q]+([np.c_[n-q[:,0],q[:,1]]] if ayna else [])
    for z in tum: cv2.fillPoly(m,[np.round(z).astype(np.int32)],1.)
    return m
def tut_maske(c,ad):
    """korunacak bolge (1): yuz + kulak + boyun"""
    dar=ad in DAR
    if c=='e': yuz=[(300,111),(236,112),(215,134),(207,165),(204,205),(197,232),(176,250),(152,266),(110,318),(0,330),(0,600),(300,600)]
    elif dar: yuz=[(300,112),(244,114),(222,140),(212,172),(208,215),(206,262),(206,318),(170,352),(0,356),(0,600),(300,600)]
    else: yuz=[(300,110),(242,112),(219,137),(209,170),(203,215),(192,240),(172,257),(120,318),(0,338),(0,600),(300,600)]
    m=poli(yuz); k=np.zeros_like(m)
    return np.maximum(blur(m,16),blur(k,8))
def nc(v,w,ss_=((40,1.),(110,.03),(300,.001))):
    o=0;q=0
    for sg,a in ss_: g=blur(w,sg); o=o+a*blur(v*w[...,None],sg); q=q+a*g
    return o/(q[...,None]+1e-7)
def doldur(t,n,keep,dt,dn,isle):
    """keep disini bagistan, renk oranini koruyarak doldur"""
    k=(keep>.97).astype(np.float32); L=t@np.array([.3,.59,.11],np.float32); D=dt@np.array([.3,.59,.11],np.float32)
    med=np.median(L[k>0]); k*=(L>.55*med)&(L<1.5*med)&(D>40); r=nc(np.log(np.maximum(t,4)/np.maximum(dt,4)),k); d=dt*np.exp(r); m=keep[...,None]
    o=np.where(isle[...,None],t*m+d*(1-m),t); q=np.where(isle[...,None],n*m+dn*(1-m),n); return o,q
def ada_ic(ad):
    m,lt=parca(ad,'_head'); p,uv,t,vi=ucgenle(m,lt); z=Baz(); z.uv,z.t=uv,t; c=uv[t].mean(1); return raster(z,p,sec=(c[:,1]>.40)|((c[:,1]>.17)&(c[:,0]>.33)&(c[:,0]<.72)))[1]
def temizle(c,ad,sakal=False):
    if c not in BAG:
        kt=oku('Business_Male_04','head_color').astype(np.float32); kn=oku('Business_Male_04','head_normal').astype(np.float32)
        if c=='e': BAG[c]=(kt,kn)
        else:
            t=oku('Female_Adult_01','head_color').astype(np.float32); n=oku('Female_Adult_01','head_normal').astype(np.float32); pos,dol,h=maske('k'); BAG[c]=doldur(t,n,tut_maske('k','Female_Adult_01'),kt,kn,dol)
    pos,dol,h=maske(c); t=oku(ad,'head_color').astype(np.float32); n=oku(ad,'head_normal').astype(np.float32); keep=tut_maske(c,ad)
    ic=cv2.erode(ada_ic(ad).astype(np.uint8),np.ones((25,25))).astype(np.float32); keep=keep*blur(ic,6)
    # alin ve sakakta kalan sac / sac golgesi
    alan=blur(poli([(300,90),(200,90),(200,205),(222,205),(224,150),(232,138),(300,138)]),6); L=t@np.array([.3,.59,.11],np.float32); D=BAG[c][0]@np.array([.3,.59,.11],np.float32)
    o=poli([(300,112),(246,118),(236,140),(250,200),(230,240),(300,262)]); g=(o*keep>.9)&(L>40); r=np.log(np.maximum(L,3)/np.maximum(D,3)); md=np.median(r[g]); kot=((r<md-.13)|(r>md+.45)).astype(np.uint8); kot=cv2.morphologyEx(kot,cv2.MORPH_OPEN,np.ones((5,5))); kot=blur(cv2.dilate(kot,np.ones((27,27))).astype(np.float32),8); keep=keep*(1-np.clip(kot*1.4,0,1)*alan)
    if sakal: keep=keep*(1-sakal_maske(c))
    return doldur(t,n,keep,*BAG[c],dol)
def sakal_maske(c):
    m=poli([(300,212),(270,213),(262,222),(222,196),(198,180),(196,232),(182,262),(200,330),(300,350)]); 
    dudak=poli([(300,232),(284,231),(270,239),(284,252),(300,255)]); return np.clip(blur(m,14)-blur(dudak,5),0,1)
if __name__=='__main__':
    E_='Business_Male_01 Male_Adult_01 Male_Adult_02 Male_Adult_06 Male_Adult_11 Male_Adult_07 Male_Adult_08 Male_Adult_09 Business_Male_03 Business_Male_02 Male_Adult_20 Sports_Male_04 Sports_Male_01 Male_Adult_16 Police_Male_06 Police_Male_07 Business_Male_06 Business_Male_05 Construction_Male_08 Male_Adult_17 Male_Adult_10 Male_Adult_15 Male_Adult_19 Male_Adult_21 Male_Adult_03 Business_Male_07 Business_Male_04 Male_Adult_13 Male_Adult_14 Male_Adult_05 Construction_Male_02 Pilot_Male_02 Pilot_Male_03 Medical_Male_03 Police_Male_04 Medical_Male_01 Sports_Male_02 Sports_Male_03 Male_Adult_04 Delivery_Male_01'.split()
    K_=[f'Female_Adult_{i:02d}' for i in (1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17)]+'Female_Party_01 Female_Party_02 Business_Female_01 Business_Female_02 Business_Female_03 Business_Female_04 Sports_Female_01 Sports_Female_02'.split()
    os.makedirs('taban',exist_ok=True); from PIL import Image
    for c,l in(('e',E_),('k',K_)):
        for ad in l:
            P,o=aktar(c,ad); t,n=[np.clip(q,0,255).astype(np.uint8) for q in temizle(c,ad)]; np.save(f'taban/{ad}.npy',P.astype(np.float32)); Image.fromarray(t).save(f'taban/{ad}_c.png'); Image.fromarray(n).save(f'taban/{ad}_n.png'); print(c,ad,round(o,2),flush=True)
