"""27.12.2026 ikinci dolap: yeni kesimler, desenli kumaslar, yeni renkler. python3 yeni.py [ad..]; maske: python3 yeni.py maske [ad..]"""
import dolap as D
from dolap import *
D.U.clear(); W4=np.array([.3,.59,.11],np.float32)
def carp(h,g=1.):
    """acik kumasi (beyaz onluk, gomlek) hedef renge cek; kivrimlar kalir"""
    h=np.array(h,np.float32)
    def f(a): L=a@W4; o=np.percentile(L[L>90],70) if (L>90).any() else 200.; t=np.clip(L/o,0,1.25)[...,None]**g; return np.clip(t*h,0,255)
    return f
def beyaz(h,esik=120,doy=70,g=1.):
    """yalniz beyaz/acik kumas; ten ve koyu yerler kalir"""
    h=np.array(h,np.float32)
    def f(a):
        u=a.clip(0,255).astype(np.uint8); H=cv2.cvtColor(u,cv2.COLOR_RGB2HSV); L=a@W4; m=np.clip((L-esik)/25,0,1)*np.clip((doy-H[...,1].astype(np.float32))/20,0,1); m=cv2.GaussianBlur(m.astype(np.float32),(0,0),1.)[...,None]; o=np.percentile(L[m[...,0]>.6],65); t=np.clip(L/o,0,1.2)[...,None]**g; return np.clip(a*(1-m)+t*h*m,0,255)
    return f
def _des(f,esik,ters=False,doy=46):
    """deseni yalniz ceket kumasina uygula (koyu pikseller)"""
    def g(a):
        L=a@W4; s=a.max(-1)-a.min(-1); m=np.clip((esik-L)/22,0,1)*np.clip((doy-s)/16,0,1); m=cv2.GaussianBlur(m.astype(np.float32),(0,0),1.)[...,None]; return np.clip(a*(1-m)+f(a)*m,0,255)
    return g
YX=np.mgrid[0:2048,0:2048].astype(np.float32)
def kareli(z,c1,c2,p=74):
    """Prens Galler: ince cift cizgi + genis ekose"""
    y,x=YX; z,c1,c2=[np.array(q,np.float32) for q in(z,c1,c2)]
    d=lambda v:((np.abs((v%p)-p*.30)<1.6)|(np.abs((v%p)-p*.42)<1.6)).astype(np.float32); b=lambda v:(np.abs((v%p)-p*.80)<2.0).astype(np.float32); q=(((x+y)%6)<3).astype(np.float32)
    K=np.clip((d(x)+d(y))*.55*(.55+.45*q),0,1)[...,None]; B=np.clip((b(x)+b(y))*.6,0,1)[...,None]; T=z*(1-K)+c1*K; T=T*(1-B)+c2*B; T*= (1+.05*(q[...,None]*2-1)); T=cv2.GaussianBlur(T,(0,0),.7)
    return lambda a:T*(np.clip((a@W4)/30.,0,2.4)[...,None]**.8)
def cizgili(z,c1,p=30):
    y,x=YX; z,c1=np.array(z,np.float32),np.array(c1,np.float32); K=np.clip(1-np.abs((x%p)-p/2)/1.5,0,1)[...,None]*.6; T=cv2.GaussianBlur(z*(1-K)+c1*K,(0,0),.6); return lambda a:T*(np.clip((a@W4)/30.,0,2.4)[...,None]**.8)
def tuvit(z,c1,c2,s=3):
    r=np.random.RandomState(s); n=[cv2.GaussianBlur(r.randn(2048,2048).astype(np.float32),(0,0),1.3) for _ in range(2)]; n=[q/q.std() for q in n]; y,x=YX; bal=((((x+np.abs((y%28)-14))%10)<5)*2-1.)[...,None]; z,c1,c2=[np.array(q,np.float32) for q in(z,c1,c2)]; T=z*(1+.10*bal)+np.clip(n[0]-1,0,1.5)[...,None]*(c1-z)*.6+np.clip(n[1]-1.2,0,1.5)[...,None]*(c2-z)*.6; return lambda a:T*(np.clip((a@W4)/30.,0,2.4)[...,None]**.8)
def cicekli(z,renkler,adet=520,s=5,boy=17):
    """serpme cicek deseni (basortulu tunik ve uzun etek icin)"""
    im=np.zeros((2048,2048,3),np.uint8); im[:]=z; r=np.random.RandomState(s)
    for _ in range(adet):
        X,Y=r.randint(0,2048,2); b=boy*r.uniform(.55,1.15); a0=r.uniform(0,6.28); rk=renkler[r.randint(len(renkler))]
        for k in range(2): a=a0+1+k*2.4; cv2.ellipse(im,(int(X+math.cos(a)*b*1.5),int(Y+math.sin(a)*b*1.5)),(int(b*.8),int(b*.30)),math.degrees(a),0,360,tuple(int(q) for q in renkler[-1]),-1,cv2.LINE_AA)
        for k in range(5): a=a0+k*1.2566; cv2.ellipse(im,(int(X+math.cos(a)*b*.62),int(Y+math.sin(a)*b*.62)),(int(b*.60),int(b*.40)),math.degrees(a),0,360,tuple(int(q) for q in rk),-1,cv2.LINE_AA)
        cv2.circle(im,(X,Y),max(2,int(b*.24)),(226,190,110),-1,cv2.LINE_AA)
    T=im.astype(np.float32); 
    def f(a): L=a@W4; o=np.median(L[L>25]); return np.clip(T*np.clip(L/o,0,1.5)[...,None],0,255)
    return f
def ceket(f,esik=78): return _des(f,esik)
P5=[]
exec(open('yeni_liste.py').read())
if __name__=='__main__':
    a=sys.argv[1:]
    if a and a[0]=='maske':
        import tenmaske as TM; TM.topla()
        for ad in TM.SON:
            if len(a)>1 and ad not in a[1:] or os.path.exists(YER+ad+'_t.png'): continue
            try:
                k=TM.maske_(ad); k=np.zeros((900,450),np.float32) if k is None else k; Image.fromarray((k*255).astype(np.uint8)).save(YER+ad+'_t.png'); print('TAMAM',ad,int((k>.5).sum()),flush=True)
            except Exception: import traceback; print('HATA',ad); traceback.print_exc()
    else:
        for ad,f in D.U:
            if a and ad not in a or os.path.exists(YER+ad+'.png'): continue
            t=time.time()
            try: f(); print('TAMAM',ad,round(time.time()-t),flush=True)
            except Exception: import traceback; print('HATA',ad); traceback.print_exc()
