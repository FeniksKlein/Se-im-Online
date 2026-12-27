"""Tam boy: ust / alt / ayakkabi ayri kiyafetlerden; ayni kisi, farkli kombin"""
import kadro2 as KD, oyuncular as O
from kadro2 import *
from oyuncular import koyu,hue,ard,LAC,KOM,GRI,BOR
YER='/home/claude/kisi/boy/'; os.makedirs(YER,exist_ok=True)
def P_z(p,lab,i): return p[lab==i][:,2].min()>.30   # tunik etek panelleri
def korua(ad,renk):
    """kumasi boya, eli boyama"""
    m,lt=parca(ad,'_body'); P_,U_,t_,_v=ucgenle(m,lt); g_=coo_matrix((np.ones(len(t_)*2),(np.r_[t_[:,0],t_[:,1]],np.r_[t_[:,1],t_[:,2]])),(len(P_),)*2); nc,lab=connected_components(g_,False); el=np.array([np.abs(P_[lab==i][:,0]).min()>.485 and P_[lab==i][:,2].max()<1.09 and (lab[t_[:,0]]==i).sum()>400 for i in range(nc)]); k=el[lab[t_[:,0]]]; uv=m['uv'][lt[k]]; ms=np.zeros((2048,2048),np.uint8); cv2.fillPoly(ms,list(np.stack([uv[...,0]*2048,(1-uv[...,1])*2048],-1).round().astype(np.int32)),1); ms=cv2.dilate(ms,np.ones((7,7),np.uint8))[...,None]
    return lambda a:np.where(ms>0,a,renk(a))
def parcaayir(ad):
    m,lt=parca(ad,'_body'); p,uv,t,vi=ucgenle(m,lt); g=coo_matrix((np.ones(len(t)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),(len(p),)*2); nc,lab=connected_components(g,False); tip=np.zeros(nc,int)
    for i in range(nc):
        q=p[lab==i]; z0,z1,x=q[:,2].min(),q[:,2].max(),np.abs(q[:,0]).max(); tip[i]=2 if z1<.17 else(1 if (z1<1.10 and x<.27 and z0<.95 and not z0>.86) else 0)
    if ad=='Female_Adult_06': tip[(tip==1)&np.array([P_z(p,lab,i) for i in range(nc)])]=0
    return m,lt,tip[lab[t[:,0]]]
def elboya(ad,tex,ten):
    """eller: kendi doku adasindan bulunur, yuzun boyun tenine esitlenir"""
    m,lt=parca(ad,'_body'); P_,U_,t_,_v=ucgenle(m,lt); g_=coo_matrix((np.ones(len(t_)*2),(np.r_[t_[:,0],t_[:,1]],np.r_[t_[:,1],t_[:,2]])),(len(P_),)*2); nc,lab=connected_components(g_,False); el=np.array([np.abs(P_[lab==i][:,0]).min()>.485 and P_[lab==i][:,2].max()<1.09 and (lab[t_[:,0]]==i).sum()>400 for i in range(nc)]); k=el[lab[t_[:,0]]]; uv=m['uv'][lt[k]]; ms=np.zeros((2048,2048),np.uint8); pt=np.stack([uv[...,0]*2048,(1-uv[...,1])*2048],-1).round().astype(np.int32); cv2.fillPoly(ms,list(pt),255); ms=cv2.dilate(ms,np.ones((5,5),np.uint8)); h=np.median(tex[BOY].reshape(-1,3).astype(np.float32),0)*.97
    def g(rgb):
        r0=ten(rgb) if ten else rgb; q=rgb.astype(np.float32); hsv=cv2.cvtColor(q.clip(0,255).astype(np.uint8),cv2.COLOR_RGB2HSV); et=(ms>0)&((hsv[...,0]<24)|(hsv[...,1]<60))&(hsv[...,1]>12)&(q.max(-1)>60)
        if et.sum()<2000: return r0
        w=cv2.GaussianBlur(cv2.morphologyEx(et.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)).astype(np.float32),(0,0),1.5)[...,None]*(ms>0)[...,None]; md=np.median(q[et],0); L=(q@np.array([.3,.59,.11],np.float32))/float(md@np.array([.3,.59,.11])); n=np.clip(h*(L[...,None]**.9)*.75+q*(h/md)*.25,0,255); return r0*(1-w)+n*w
    return g
def etekbel(P,T):
    """uzun etegin belini kapat: ust kenari bele oturt"""
    e=np.sort(np.r_[T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]],1); u,s=np.unique(e,axis=0,return_counts=True); k=np.unique(u[s==1]); P=P.copy(); yc=np.median(P[(P[:,2]>.75)][:,1]); ust_=k[P[k,2]>.60]; z0=P[:,2].copy(); P[ust_,2]=1.035
    # ara noktalar: komsu ortalamasiyla yukari dogru yay
    n=len(P); A=coo_matrix((np.ones(len(u)*2),(np.r_[u[:,0],u[:,1]],np.r_[u[:,1],u[:,0]])),(n,n)).tocsr(); d=np.asarray(A.sum(1)).ravel(); ser=(z0>.62)&~np.isin(np.arange(n),ust_)
    for _ in range(60): q=(A@P[:,2])/np.maximum(d,1); P[ser,2]=P[ser,2]*.4+q[ser]*.6
    w=ss(.74,1.0,P[:,2]); th=np.arctan2((P[:,1]-yc)/.105,P[:,0]/.150); P[:,0]=P[:,0]*(1-w)+np.cos(th)*.146*w; P[:,1]=P[:,1]*(1-w)+(yc+np.sin(th)*.102)*w; return P
ESNET={('Delivery_Male_01',0):(1.16,-.045),('Female_Adult_02',1):(.84,.045),('Male_Adult_08',1):(.86,.02)}
def esnet(P,ad,tip):
    q=ESNET.get((ad,tip))
    if not q: return P
    z0,dz=q; P=P.copy(); g=np.abs(P[:,0])<.23; k=g&((P[:,2]<z0) if tip==0 else (P[:,2]>z0)); uc=P[k,2].min() if tip==0 else P[k,2].max(); P[k,2]+=dz*np.abs((P[k,2]-z0)/(uc-z0))**1.2; return P
def koy(ad,tip,renk,ten,kol=40):
    m,lt,tt=parcaayir(ad); lt=lt[tt==tip]; v=m['li'][lt]; u,inv=np.unique(v,return_inverse=True); P=pozla(ad,m['co'][u],[m['w'][i] for i in u],kol=kol,on=4,dirsek=14); P=etekbel(P,inv.reshape(-1,3)) if ad=='Female_Adult_10' and tip==1 else esnet(P,ad,tip); kod=[n for n in m['mat'] if n.endswith('_body')][0]; o=nesne('govde%d'%tip,P,inv.reshape(-1,3),m['uv'][lt.ravel()],kumasmalz(ad,kod,renk,.8,ten),sub=2 if tip==0 else 1); o.modifiers[0].uv_smooth='PRESERVE_BOUNDARIES'; return o
def tam(kim,ad,ust,alt,ayak,sac=None,gozluk_=None,sakal_=None,w=620,h=1240,sp=30,**ek):
    if os.path.exists(YER+ad+'.png'): return
    t0=time.time(); q=dict({x['ad']:x for x in O.E_+O.K_}[kim]); q.update(ek); 
    if sac: q['sac']=sac
    if sakal_ is not None: q['sakal']=sakal_ or None
    c=q['c']; sahne(w,h,sp); y,tex=hazirla(q,.20); u=koy(ust[0],0,ust[1],elboya(ust[0],tex,elten(tex,ust[0]))); boyunluk(ust[0],tex,y); kaynat(u); kenarsol(y); koy(alt[0],1,alt[1],elten(tex,alt[0])); koy(ayak[0],2,ayak[1],elten(tex,ayak[0]) if c=='k' else None)
    s,r=q['sac']; 
    if s: hh,rr=stil(y,s,ekc=yuzeyal(u) if s in('uzun','uzundalga','omuz') else None,yog=.75,**q.get('sacek',{})); egriler('sac',hh,rr*1.25,rr*.45,sacmalz(r,kir=q.get('kir',0)))
    if q.get('sakal'): egriler('sakal',sakal(y,q['sakal']),.000065,.000025,sacmalz(r,puruz=.35,kir=q.get('kir',0),ad='sk'))
    if gozluk_: gozluk(y,gozluk_)
    H=1.80 if c=='e' else 1.72; m=(0,0,H*.52); isik('a',(-1.7,-2.9,2.6),(0,0,1.15),150,1.3,(1,.955,.90)); isik('b',(2.4,-2.6,1.3),(0,0,.95),62,2.4,(.84,.90,1)); isik('k',(1.6,1.9,2.3),(0,0,1.2),115,.9,(1,.93,.85)); isik('k2',(-1.8,1.8,1.8),(0,0,1.1),75,.9,(.80,.88,1)); W=bpy.context.scene.world.node_tree.nodes['Background']; W.inputs[0].default_value=(.42,.46,.55,1); W.inputs[1].default_value=.22
    bpy.ops.mesh.primitive_plane_add(size=6,location=(0,0,0)); bpy.context.object.is_shadow_catcher=True
    d=7.4; kamera((d*math.sin(.20),-d*math.cos(.20),1.25),(0,0,H*.505),130); im=ciz('/tmp/_tb'); im=im.resize((int(w/1.25),int(h/1.25)),Image.LANCZOS); im.save(YER+ad+'.png'); fon(im).save(YER+ad+'.jpg',quality=93); print('TAMAM',ad,round(time.time()-t0),flush=True)
KZ=koyu((58,40,30)); AC=koyu((96,98,104),110)
IS=[
 lambda:tam('e01','be1',('Business_Male_01',LAC),('Business_Male_06',LAC),('Business_Male_01',None)),
 lambda:tam('e01','be2',('Male_Adult_03',None),('Male_Adult_14',None),('Male_Adult_14',None),sac=('geri',(36,25,19)),sakal_='kisa'),
 lambda:tam('e01','be3',('Male_Adult_12',None),('Construction_Male_01',None),('Male_Adult_12',None),sac=('modern',(54,38,28)),sakal_='kirli',gozluk_='gunes'),
 lambda:tam('e01','be4',('Male_Adult_02',None),('Business_Male_06',KOM),('Male_Adult_07',None),sac=('kivircik',(36,25,19)),gozluk_='kemik',sakal_='gur'),
 lambda:tam('k19','bk1',('Business_Female_01',None),('Pilot_Female_01',None),('Female_Adult_14',None)),
 lambda:tam('k19','bk2',('Business_Female_03',None),('Business_Female_03',None),('Business_Female_03',None),sac=('altopuz',(54,38,28))),
 lambda:tam('k19','bk3',('Female_Adult_05',None),('Female_Adult_05',None),('Female_Adult_05',None),sac=('uzundalga',(74,50,36))),
 lambda:tam('k19','bk4',('Female_Adult_14',None),('Pilot_Female_01',koyu((34,40,60))),('Female_Adult_14',None),sac=('atkuyrugu',(98,76,54)),gozluk_='gunes'),
]
if __name__=='__main__':
    for i,f in enumerate(IS):
        if len(sys.argv)>1 and str(i) not in sys.argv[1:]: continue
        try: f()
        except Exception: import traceback; print('HATA',i); traceback.print_exc()
