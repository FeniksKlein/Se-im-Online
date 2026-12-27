"""Tel tel sac: kokler kafa derisinde, yollar tarama yonunu izler"""
from portre import *
from yuz import hat,maske
GR=np.array([0,0,-1.])
def merkez(c): return np.array([0,.0,1.705]) if c=='e' else np.array([0,.062,1.632])
def gur3(p,f,s=0): 
    a=p*f; return np.stack([np.sin(a[:,1]*1.1+a[:,2]*.7+s+1.3*np.sin(a[:,0]*.6+s)),np.sin(a[:,0]*.9+a[:,2]*1.2+s*2+1.1*np.sin(a[:,1]*.7)),np.sin(a[:,0]*1.2+a[:,1]*.8+s*3+1.2*np.sin(a[:,2]*.5))],1)
def kokmaske(c,ilk=.002,gen=.012,acik=None,tepe=0,favori=0):
    pos,dol,h=maske(c); C=merkez(c); n=blur(np.random.RandomState(4).randn(256,256).astype(np.float32),2.2); n=cv2.resize(n/n.std(),(2048,2048)); hh=h+n*.0022
    m=ss(-ilk-gen,-ilk,hh)*dol
    X=np.abs(pos[...,0]); Y=pos[...,1]-C[1]; Z=pos[...,2]
    if acik: # alin kenarlari acilir
        m*=1-acik*np.exp(-((X-.040)/.020)**2-((Y+.075)/.032)**2)
    if tepe: m*=1-tepe*np.exp(-(X/.045)**2-((Y-.015)/.055)**2)*(Z>C[2]+.05)
    if favori: # kulak onu favori
        ey=-.0425 if c=='e' else .0165; ez=1.690 if c=='e' else 1.622; s=np.exp(-((pos[...,1]-ey)/.0080)**4)*ss(ez-favori,ez-favori+.010,Z)*(Z<ez+.03)*(X>.055)*dol; m=np.maximum(m,s*.9)
    return m.astype(np.float32)
def yur(y,kok,no,alan,L,vol,K=10,kalk=1.,atalet=.55,yer=0.,ekc=None,layer=None,R=None,esik=None,dis=None):
    """kok: (n,3); alan(p,s)->tarama yonu; vol: hedef yukseklik; yer: yercekimi gecisi (z esigi)"""
    n=len(kok); out=np.zeros((n,K,3),np.float64); p=kok-no*.0006; out[:,0]=p; d=nrm(no*kalk+alan(kok,0.)*.7); ds=(L/(K-1))
    for j in range(1,K):
        s=j/(K-1); sd,nn=yakin(y,p); 
        if ekc is not None:
            dd,ii=ekc[0].query(p); e=((p-ekc[1][ii])*ekc[2][ii]).sum(1); u=(e<sd)&(dd<.09)&(p[:,2]<merkez(y.c)[2]-.11); sd=np.where(u,e,sd); nn=np.where(u[:,None],ekc[2][ii],nn)
        t=alan(p,s); hv=vol*(1-np.exp(-s*7)); 
        g=np.zeros(n) if esik is None else ss(esik+.012,esik-.035,p[:,2])   # 1: serbest dusus
        tt=t-(t*nn).sum(1,keepdims=True)*nn*(1-g)[:,None]; t=nrm(tt)*(1-g)[:,None]+nrm(GR+(0 if dis is None else dis(p)))*g[:,None]
        d=nrm(d*atalet+nrm(t)*(1-atalet)); p=p+d*ds[:,None]
        sd,nn=yakin(y,p)
        if ekc is not None:
            dd,ii=ekc[0].query(p); e=((p-ekc[1][ii])*ekc[2][ii]).sum(1); u=(e<sd)&(dd<.09)&(p[:,2]<merkez(y.c)[2]-.11); sd=np.where(u,e,sd); nn=np.where(u[:,None],ekc[2][ii],nn)
        it=np.where(g<.5,(hv-sd)*.55,0); it=np.where((sd+it<hv*.55+.0006),hv*.55+.0006-sd,it); uz=y.kd.query(p)[0]; it=np.where((g>.05)&((uz>np.abs(sd)+.012)|(sd<-.03))&(~u if ekc is not None else True),0,it); p=p+nn*np.clip(it,-ds*1.0,.02)[:,None]; out[:,j]=p
    return out
TUTAM={}
def ipla(c,kume,g=.6,R=None,us=1.3):
    """komsu telleri tutam yap"""
    n,K=c.shape[:2]; R=R or rs(1); m=max(8,n//kume); mi=R.choice(n,m,False); t=cKDTree(c[mi,0]*1.0+c[mi,min(2,K-1)]*.35); i=t.query(c[:,0]+c[:,min(2,K-1)]*.35)[1]; s=np.linspace(0,1,K)**us; tg=c[mi[i]]; of=(c[:,:1]-tg[:,:1]); w=(g*s)[None,:,None]*(.55+.6*R.rand(n))[:,None,None]; c=c*(1-w)+(tg+of*.35)*w
    m2=max(8,n//13); mj=R.choice(n,m2,False); t2=cKDTree(c[mj,0]*1.0+c[mj,min(3,K-1)]*.6); j=t2.query(c[:,0]+c[:,min(3,K-1)]*.6)[1]; w2=(.50*np.linspace(0,1,K)**.7)[None,:,None]*(.5+.6*R.rand(n))[:,None,None]; tj=c[mj[j]]; c=c*(1-w2)+(tj+(c[:,:1]-tj[:,:1])*.30)*w2; return c,i
def dalga(c,amp,dalgaboyu,i,R,bas=.15,tel=.15,duz=1.):
    n,K=c.shape[:2]; m=i.max()+1; fz=R.rand(m)*6.28; fr=(.85+.3*R.rand(m)); sg=np.r_[0,0]; ds=np.linalg.norm(np.diff(c,axis=1),axis=2); u=np.c_[np.zeros(n),np.cumsum(ds,1)]; T=nrm(np.gradient(c,axis=1)); a=nrm(np.cross(T,np.array([.13,.9,.4]))); b=np.cross(T,a); w=ss(0,1,np.clip((u/ (u[:,-1:]+1e-6)-bas)/(1-bas)*2.2,0,1)); th=u/dalgaboyu*6.283*fr[i][:,None]+fz[i][:,None]+R.randn(n)[:,None]*tel; return c+(a*np.cos(th)[...,None]+b*np.sin(th)[...,None]*duz)*(amp*w)[...,None]
def telgur(c,amp,R,f=120):
    n,K=c.shape[:2]; s=np.linspace(0,1,K); r=R.randn(n,3,3); e=sum(np.sin(s[None,:]*(2.5+3*q)+R.rand(n)[:,None]*6.28)[...,None]*r[:,q][:,None,:] for q in range(3)); return c+e*amp*(s[None,:,None]**.9)
def kirp(c,uc):
    """uc: her tel icin kalan oran (0-1): yeniden ornekle"""
    n,K=c.shape[:2]; t=np.linspace(0,1,K)[None,:]*uc[:,None]*(K-1); i=np.floor(t).astype(int).clip(0,K-2); f=(t-i)[...,None]; r=np.arange(n)[:,None]; return c[r,i]*(1-f)+c[r,i+1]*f
def kesz(c,z): # z: tel basina kesim yuksekligi
    n,K=c.shape[:2]; b=c[...,2]<z[:,None]; b[:,:2]=False; j=np.where(b.any(1),b.argmax(1),K-1); return kirp(c,np.maximum(j/(K-1),.12))
# ------------------------------------------------------------------ stiller
def stil(y,ad,seed=1,ekc=None,yog=1.,**kw):
    c=y.c; C=merkez(c); R=rs(seed); E=c=='e'; rel=lambda p:p-C; tz=lambda p:ss(-.01,.07,rel(p)[:,2])
    def al(m,n): p,no,_=ornekle(y,m,int(n*yog),R); return p,no,len(p),R.rand(len(p))
    if ad=='kisa':     # asker/kisa
        p,no,n,l=al(kokmaske(c,favori=.018),52000); L=.007+.007*tz(p)+.002*R.rand(n); a=lambda q,s:np.c_[np.zeros(len(q)),np.where(rel(q)[:,2]>.045,-.8,.1),-.6-.4*(1-tz(q))]+gur3(q,60)*.25
        h=yur(y,p,no,a,L,L*.55*(.4+.6*l),K=5,kalk=1.4,atalet=.7); h=telgur(h,.0004,R); return h,.00005
    if ad=='yan':      # yandan ayrik klasik
        xp=.036*kw.get('yon',1); p,no,n,l=al(kokmaske(c,favori=.030),62000); sg=np.where((p[:,0]-xp)*np.sign(xp)>0,1,-1)*np.sign(xp); t0=tz(p)
        def a(q,s):
            t=tz(q)[:,None]; r=rel(q); on=ss(-.03,-.085,r[:,1])[:,None]; return np.c_[sg*1.,np.full(len(q),.42),np.zeros(len(q))]*t+np.array([0,.45,-1.])*(1-t)*.9+on*t*np.array([0,.35,0])+gur3(q,38)*.14
        L=.017+.060*t0*(.8+.3*R.rand(n)); on=np.exp(-((rel(p)[:,1]+.075)/.035)**2)*t0; ayr=np.exp(-((p[:,0]-xp)/.0045)**2)*t0
        h=yur(y,p,no,a,L,(.0032+.0085*t0+.010*on)*(.22+.78*l)*(1-.55*ayr),K=11,kalk=1.1+on*0 if 0 else 1.1,atalet=.5); h,i=ipla(h,42,.62,R); h=dalga(h,.0011,.05,i,R); return telgur(h,.0006,R),.000052
    if ad=='geri':     # geriye taranmis
        p,no,n,l=al(kokmaske(c,ilk=0,favori=.026),62000); t0=tz(p); on=np.exp(-((rel(p)[:,1]+.080)/.030)**2)*t0
        a=lambda q,s:np.c_[-rel(q)[:,0]*2.0*0+gur3(q,30)[:,0]*.16,np.ones(len(q)),.20-1.15*(1-tz(q))-1.2*ss(.02,.09,rel(q)[:,1])]
        L=.020+.070*t0*(.8+.3*R.rand(n)); h=yur(y,p,no,a,L,(.003+.012*t0+.013*on)*(.25+.75*l),K=12,kalk=1.5,atalet=.55); h,i=ipla(h,46,.70,R); h=dalga(h,.0010,.055,i,R); return telgur(h,.0005,R),.000052
    if ad=='modern':   # kisa yan, dokulu ust
        p,no,n,l=al(kokmaske(c,favori=.016),64000); t0=ss(.030,.060,rel(p)[:,2]); 
        a=lambda q,s:np.c_[.45+gur3(q,42)[:,0]*.7,-.75+gur3(q,42,2)[:,1]*.6,np.full(len(q),.05)]*ss(.03,.06,rel(q)[:,2])[:,None]+np.array([0,.2,-1.])*(1-ss(.03,.06,rel(q)[:,2]))[:,None]
        on=np.exp(-((rel(p)[:,1]+.080)/.030)**2)*t0; L=.0075+.046*t0*(.7+.5*R.rand(n)); h=yur(y,p,no,a,L,(.0025+.019*t0+.010*on)*(.3+.7*l),K=10,kalk=2.2,atalet=.72); h,i=ipla(h,34,.72,R,1.1); h=dalga(h,.0022,.045,i,R,duz=.6); return telgur(h,.0009,R),.000052
    if ad=='dalgali':  # orta boy dalgali
        xp=-.030; p,no,n,l=al(kokmaske(c,favori=.034),62000); sg=np.where(p[:,0]>xp,1,-1); t0=tz(p); on=np.exp(-((rel(p)[:,1]+.075)/.035)**2)*t0
        a=lambda q,s:np.c_[sg*.9,np.full(len(q),.62),np.zeros(len(q))]*tz(q)[:,None]+np.array([0,.35,-1.])*(1-tz(q))[:,None]*.9+gur3(q,30)*.35
        L=.040+.070*t0*(.8+.35*R.rand(n)); h=yur(y,p,no,a,L,(.006+.016*t0+.014*on)*(.25+.75*l),K=16,kalk=1.4,atalet=.6); h,i=ipla(h,55,.75,R,1.0); h=dalga(h,.0042,.042,i,R,bas=.1); return telgur(h,.0009,R),.000054
    if ad=='kivircik':
        p,no,n,l=al(kokmaske(c,favori=.026),58000); t0=tz(p); a=lambda q,s:nrm(rel(q)*np.array([1,1,.6]))*.0+gur3(q,55)*.9+np.array([0,-.1,-.35]); uz=.050 if E else .085
        L=uz*(.45+.65*t0)*(.75+.4*R.rand(n)); h=yur(y,p,no,a,L,(.006+.020*t0)*(.25+.75*l)*(1 if E else 1.5),K=20,kalk=2.0,atalet=.72); h,i=ipla(h,60,.82,R,.8); h=dalga(h,.0046 if E else .0060,.017 if E else .024,i,R,bas=.05,tel=.25); return telgur(h,.0008,R),.000054
    if ad=='seyrek':   # one dogru acilmis, geriye kisa
        p,no,n,l=al(kokmaske(c,ilk=-.010,acik=1.0,tepe=kw.get('tepe',.55),favori=.022),40000); t0=tz(p); a=lambda q,s:np.c_[gur3(q,30)[:,0]*.2-.25*np.sign(q[:,0])*0,np.ones(len(q))*.9,.1-1.1*(1-tz(q))-.9*ss(.02,.09,rel(q)[:,1])]
        L=.012+.034*t0*(.7+.4*R.rand(n)); h=yur(y,p,no,a,L,(.0022+.0065*t0)*(.3+.7*l),K=9,kalk=1.0,atalet=.5); h,i=ipla(h,26,.5,R); return telgur(h,.0006,R),.000050
    # -------- kadin
    ez=C[2]-.035
    if ad in('uzun','uzundalga','kut','omuz'):
        xp=kw.get('ayrim',{'uzun':.017,'uzundalga':.034,'kut':.026,'omuz':-.028}[ad]); N={'uzun':70000,'uzundalga':72000,'kut':66000,'omuz':68000}[ad]; p,no,n,l=al(kokmaske(c,ilk=0,gen=.010),N); sg=np.where(p[:,0]>xp,1,-1); r0=rel(p); t0=tz(p); ayr=np.exp(-((p[:,0]-xp)/.0045)**2)*ss(.10,.02,r0[:,1])
        on=ss(-.02,-.075,r0[:,1])
        def a(q,s):
            t=ss(.0,.075,rel(q)[:,2])[:,None]; return np.c_[sg*1.,.30+.55*on*(1-min(1,s*3)),np.zeros(len(q))]*t+np.c_[np.zeros(len(q)),.16+.10*on,-np.ones(len(q))]*(1-t)+gur3(q,22)*.07
        dsg=lambda q:np.c_[np.sign(q[:,0])*.05,np.where(rel(q)[:,1]<-.0,-.03,.06),np.zeros(len(q))]
        L={'uzun':.46,'uzundalga':.44,'kut':.30,'omuz':.34}[ad]*np.ones(n); vol=(.006+.0085*t0+(.008 if ad!='uzun' else .003)*on*t0)*(.18+.82*l)*(1-.55*ayr)*(1.2 if ad=='uzundalga' else 1.)
        h=yur(y,p,no,a,L,vol,K=30,kalk=.9,atalet=.62,esik=ez-.02,ekc=ekc,dis=dsg); dd=y.kd.query(h.reshape(-1,3))[0].reshape(h.shape[:2]); ok=~((dd>.040)&(h[...,2]>C[2]-.07)).any(1); h=h[ok]; r0=r0[ok]; n=len(h)
        h,i=ipla(h,70,.60 if ad!='uzundalga' else .74,R,1.2)
        if ad=='uzun': h=dalga(h,.0022,.17,i,R); zc=C[2]-.30+.030*R.randn(n)*.6-.02*r0[:,1]/.08
        if ad=='uzundalga': h=dalga(h,.0095,.085,i,R,bas=.30); zc=C[2]-.29+.030*R.randn(n)*.7
        if ad=='kut': h=dalga(h,.0016,.12,i,R); zc=C[2]-.128+.0035*R.randn(n)+.10*np.clip(r0[:,1]+.02,-.02,.08)*.22; u=ss(C[2]-.075,C[2]-.13,h[...,2]); h[...,0]-=np.sign(h[...,0])*u*.012; 
        if ad=='omuz': h=dalga(h,.0070,.10,i,R,bas=.35); zc=C[2]-.175+.016*R.randn(n)
        h=kesz(telgur(h,.0008,R),zc)
        if ekc is not None:
            alt=C[2]-.10; m=h[...,2]<alt; q=h[m]
            for _ in range(2):
                dd,ii=ekc[0].query(q,k=3); w=1/(dd+1e-4); w/=w.sum(1,keepdims=True); nn=nrm((ekc[2][ii]*w[...,None]).sum(1)); e=((q-(ekc[1][ii]*w[...,None]).sum(1))*nn).sum(1); q=q+nn*(np.where((e>-.010),np.clip(.0025+.004*R.rand(len(q))-e,0,.012),0)*(dd[:,0]<.03))[:,None]
            h[m]=q
        return h,.000050
    if ad in('topuz','atkuyrugu','altopuz'):
        B=C+{'topuz':np.array([0,.050,.094]),'atkuyrugu':np.array([0,.100,.050]),'altopuz':np.array([.040,.086,-.045])}[ad]; p,no,n,l=al(kokmaske(c,ilk=0,gen=.010),56000); 
        def a(q,s):
            r=rel(q); v=nrm(B-q); f=ss(-.005,-.080,r[:,1])*ss(-.03,.02,r[:,2]); u=ss(.00,.05,np.abs(r[:,0]))
            return v*(1-.55*f)[:,None]+np.stack([-r[:,0]*2.*0,.9*f,f*(1.1-.75*u)],1)+gur3(q,26)*.05
        f0=ss(.02,-.080,rel(p)[:,1]); dist=np.linalg.norm((p-B)*np.array([1.18,1.1,1.1]),axis=1); L=dist*(1.16+.22*f0); h=yur(y,p,no,a,L,(.0050+.0105*tz(p)+.006*f0*tz(p))*(.25+.75*l),K=22,kalk=.6,atalet=.35); w=np.linspace(0,1,22)[None,:,None]**4; hd=B+nrm(p-B)*np.array([1,.5,1])*.010+R.randn(n,3)*.002; h=h*(1-w)+hd[:,None]*w; h,i=ipla(h,44,.55,R); h=telgur(h,.0006,R); parc=[h]
        # ense/sakak tuyleri
        pt,nt,_=ornekle(y,kokmaske(c,ilk=.006,gen=.004)*(1-kokmaske(c,ilk=-.006,gen=.004)),1500,R); sc=(pt[:,1]>C[1]-.045); pt,nt=pt[sc],nt[sc]; m=len(pt); f=yur(y,pt,nt,lambda q,s:np.c_[np.sign(q[:,0])*.3,np.full(len(q),.5),np.full(len(q),-.4)]+gur3(q,70)*.7,.012+.022*R.rand(m),.004*R.rand(m)+.001,K=16,kalk=1.,atalet=.7); parc.append(telgur(f,.002,R))
        for sg in(-1,1):
            m=int(520*yog); hm=kokmaske(c,ilk=.004,gen=.006)*(1-kokmaske(c,ilk=-.010,gen=.006)); pp,nn_,_=ornekle(y,hm,14000,R); q=pp-C; se=(q[:,0]*sg>.034)&(q[:,0]*sg<.060)&(q[:,1]<-.030)&(q[:,2]>.015)&(q[:,2]<.075); pp,nn_=pp[se][:m],nn_[se][:m]; m=len(pp)
            if m<20: continue
            K=22; f=yur(y,pp,nn_,lambda q,s:np.c_[np.full(len(q),sg*.75),np.full(len(q),-.10+.25*s),np.full(len(q),-1.)],.150*(.55+.5*R.rand(m)),.0085*(.5+.6*R.rand(m)),K=K,kalk=1.1,atalet=.70,esik=C[2]-.03); f,i=ipla(f,90,.72,R,.9); f=dalga(f,.0060,.075,i,R,bas=.2); parc.append(telgur(f,.0012,R))
        if ad=='atkuyrugu':
            m=int(26000*yog); K=30; o=nrm(R.randn(m,3))*np.array([1,.6,1])*(R.rand(m)**.5*.011)[:,None]; c2=np.zeros((m,K,3)); q=B+o*.6; v=nrm(np.array([-.95,.75,.35])+o*22); L=.33*(.78+.25*R.rand(m)); c2[:,0]=q
            for j in range(1,K): s=j/(K-1); v=nrm(v+GR*.22+o*3*(1-s)); q=q+v*(L/(K-1))[:,None]; c2[:,j]=q
            sd,nn=yakin(y,c2.reshape(-1,3)); it=np.maximum(0,.014-sd); c2=c2+(nn*it[:,None]).reshape(c2.shape); c2,i=ipla(c2,80,.5,R); c2=dalga(c2,.0075,.12,i,R,bas=.3); K0=16; parc.append(telgur(c2,.0014,R)); 
        else:
            m=int(24000*yog); K=30; rad=.036 if ad=='topuz' else .034; ek=nrm(np.array([0,.55,1.]) if ad=='topuz' else np.array([.75,.75,-.35])); u1=nrm(np.cross(ek,[1,0,0.2])); u2=np.cross(ek,u1); th0=R.rand(m)*6.28; ph=R.rand(m); s=np.linspace(0,1,K)[None,:]; th=th0[:,None]+s*(3.4+1.6*R.rand(m))[:,None]; kat=(R.rand(m)**.5)[:,None]; v=(-.9+1.9*ph)[:,None]+.55*np.sin(th*1.0+ph[:,None]*3)*.35; lat=np.clip(v,-1,1)*1.25; rr=rad*(.55+.45*kat); c2=B+ek*rad*.72+(ek*(np.sin(lat)*rr*.80)[...,None]+(u1*np.cos(th)[...,None]+u2*np.sin(th)[...,None])*(np.cos(lat)*rr)[...,None]); c2,i=ipla(c2,90,.55,R,.2); parc.append(telgur(c2,.0008,R))
        Kx=max(q.shape[1] for q in parc); return np.concatenate([kirp(np.concatenate([q],0),np.ones(len(q))) if q.shape[1]==Kx else yenile(q,Kx) for q in parc]),.000050
    if ad=='kisakadin':
        xp=.030; p,no,n,l=al(kokmaske(c,ilk=0,favori=.030),64000); sg=np.where(p[:,0]>xp,1,-1); r0=rel(p); t0=tz(p); on=ss(-.03,-.085,r0[:,1])*t0
        def a(q,s): t=ss(.005,.065,rel(q)[:,2])[:,None]; return np.c_[sg*1.,.25-.45*on*(1-s),np.zeros(len(q))]*t+np.c_[np.zeros(len(q)),np.full(len(q),.28),-np.ones(len(q))]*(1-t)+gur3(q,30)*.16
        L=.040+.068*t0*(.85+.25*R.rand(n))+.02*on; h=yur(y,p,no,a,L,(.0045+.017*t0+.010*on)*(.2+.8*l),K=16,kalk=1.2,atalet=.6); h,i=ipla(h,50,.68,R); h=dalga(h,.0022,.07,i,R); return telgur(h,.0009,R),.000050
    raise ValueError(ad)
def yenile(c,K2):
    n,K=c.shape[:2]; t=np.linspace(0,K-1,K2); i=np.floor(t).astype(int).clip(0,K-2); f=(t-i)[None,:,None]; return c[:,i]*(1-f)+c[:,i+1]*f
def sakal(y,tip,seed=2):
    """biyik / sakal"""
    R=rs(seed); from yuz import sakal_maske; pos,dol,h=maske('e'); X=np.abs(pos[...,0]); Z=pos[...,2]; Y=pos[...,1]; gn=blur(np.random.RandomState(9).randn(512,512).astype(np.float32),3); gn=cv2.resize(gn/gn.std(),(2048,2048))
    ag=1.6115 # dudak cizgisi yuksekligi yaklasik
    dud=poli([(300,226),(282,230),(270,238),(282,254),(300,258)]); biyik=poli([(300,216),(284,218),(270,229),(262,243),(268,250),(276,240),(284,232),(300,229)]); alt=poli([(300,259),(292,259),(290,268),(300,270)]); cene=poli([(300,268),(280,264),(268,252),(258,250),(256,275),(262,300),(300,312)]); yan=poli([(200,170),(206,200),(208,222),(232,238),(256,250),(262,300),(300,312),(300,318),(240,315),(205,292),(188,250),(192,215),(194,170)])
    s1=lambda m,k=5:blur(m,k)*(1-np.clip(blur(dud,3)*1.6,0,1))
    fv=ss(172,214,np.arange(2048,dtype=np.float32)*600/2048)[:,None]
    M={'biyik':s1(biyik,4),'cene':np.maximum(s1(cene,6),s1(alt,4)*.8),'yan':s1(yan,9)*fv}; f=lambda p:np.c_[np.sign(p[:,0])*(.35+.8*ss(.028,.006,np.abs(p[:,0]))*0),np.full(len(p),-.05),-np.ones(len(p))]
    by=lambda p:np.c_[np.sign(p[:,0])*(.55+.55*ss(.004,.02,np.abs(p[:,0]))),np.full(len(p),-.1),-np.full(len(p),.75)]
    T={'kirli':(('biyik',3000,by,.0028,.7),('cene',4200,f,.0028,.8),('yan',9500,f,.0024,.8)),'kisa':(('biyik',4200,by,.0085,.45),('cene',6500,f,.010,.5),('yan',15000,f,.0075,.45)),'gur':(('biyik',5200,by,.013,.42),('cene',9000,f,.024,.5),('yan',20000,f,.015,.5)),'biyik':(('biyik',5600,by,.0105,.42),),'pos':(('biyik',7500,by,.0165,.55),),'keci':(('biyik',4600,by,.0095,.42),('cene',7500,f,.013,.5))}[tip]
    out=[]
    for ad,n,yn,L,kl in T:
        m=np.clip(M[ad]*1.25+(gn*.10 if ad=='yan' else 0)*(M[ad]>.05),0,1); a=kisatel(y,m.astype(np.float32),n,yn,lambda p,R_:L*(.55+.65*R_.rand(len(p))),kl,k=7,dag=.22 if L<.012 else .30,seed=seed+len(out),egri=.55); 
        if L>.007: a,i=ipla(a,14,.45,R)
        out.append(telgur(a,L*.05,R))
    return np.concatenate(out)
