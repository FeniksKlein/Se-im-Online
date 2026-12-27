"""27.12.2026 ek sac ve sakal modelleri (Ercan: secenekler cogalsin). kafalar.py uzerine kurulur; eskiler degismez."""
import sac as S0
from sac import *
from yuz import sakal_maske
YE=['asker','firca','yansol','kahkul','kabarik','dalgali','perde','afro','topuze','uzune']; YK_=['uzun','atkuyrugu','kivircik','uzunkivir','kutkahkul','uzunkahkul','pixie','orgu']; YB=['uzun','badem','ince','pala','hilal','cene','kirlibiyik']
UZUN=['uzundalga','omuz','uzun','uzunkivir','uzunkahkul','uzune']
def kakul(y,R,yog=1.,z=.021,gen=.056):
    """alna dusen kahkul"""
    C=merkez(y.c); m=kokmaske(y.c,ilk=0,gen=.008); p,no,_=ornekle(y,m,90000,R); r=p-C; k=(r[:,1]<-.004)&(np.abs(r[:,0])<gen)&(r[:,2]>.035); k&=R.rand(len(k))<(1-ss(.62,1.,np.abs(r[:,0])/gen))*(.35+.65*ss(-.002,-.040,r[:,1])); p,no=p[k],no[k]; n0=int(19000*yog); p,no=p[:n0],no[:n0]; n=len(p); l=R.rand(n); r=p-C
    a=lambda q,s:np.c_[(q-C)[:,0]*(5.+4*s),np.full(len(q),-1.+.7*s),np.full(len(q),-.25-1.1*s)]+gur3(q,30)*.05
    h=yur(y,p,no,a,np.full(n,.165),(.0055+.0065*ss(-.030,-.08,r[:,1]))*(.35+.65*l),K=26,kalk=.7,atalet=.6); h,i=ipla(h,46,.55,R); h=dalga(h,.0010,.06,i,R); x=np.abs(h[:,-1,0]); zc=C[2]+z+.0045*R.randn(n)-.034*np.clip(np.abs(p[:,0])/gen,0,1)**2.4*(.6+.8*R.rand(n)); return kesz(telgur(h,.0006,R),zc)
def stil(y,ad,seed=1,ekc=None,yog=1.,**kw):
    c=y.c; C=merkez(c); R=rs(seed); rel=lambda p:p-C; tz=lambda p:ss(-.01,.07,rel(p)[:,2])
    def al(m,n): p,no,_=ornekle(y,m,int(n*yog),R); return p,no,len(p),R.rand(len(p))
    if ad=='yansol': return S0.stil(y,'yan',seed,ekc,yog,yon=-1)
    if ad=='topuze':   # geriye toplanmis, tepede kucuk topuz
        h,r=S0.stil(y,'geri',seed,ekc,yog); B=C+np.array([0,.046,.098]); m=int(20000*yog); K=30; rad=.027; ek=nrm(np.array([0,.45,1.])); u1=nrm(np.cross(ek,[1,0,.2])); u2=np.cross(ek,u1); th0=R.rand(m)*6.28; ph=R.rand(m); s=np.linspace(0,1,K)[None,:]; th=th0[:,None]+s*(3.4+1.6*R.rand(m))[:,None]; kt=(R.rand(m)**.5)[:,None]; v=(-.9+1.9*ph)[:,None]+.55*np.sin(th+ph[:,None]*3)*.35; lat=np.clip(v,-1,1)*1.25; rr=rad*(.55+.45*kt); c2=B+ek*rad*.70+(ek*(np.sin(lat)*rr*.80)[...,None]+(u1*np.cos(th)[...,None]+u2*np.sin(th)[...,None])*(np.cos(lat)*rr)[...,None]); c2,i=ipla(c2,90,.55,R,.2); return np.concatenate([yenile(h,K),telgur(c2,.0009,R)]),.000051
    if ad=='asker':
        p,no,n,l=al(kokmaske(c,favori=.014),70000); L=.0032+.0014*tz(p)+.0008*R.rand(n); a=lambda q,s:np.c_[np.zeros(len(q)),np.where(rel(q)[:,2]>.045,-.6,.1),-.5-.4*(1-tz(q))]+gur3(q,60)*.2
        h=yur(y,p,no,a,L,L*.7,K=4,kalk=1.9,atalet=.8); return h,.000046
    if ad=='firca':    # yanlar kisa, ust yukari firca
        p,no,n,l=al(kokmaske(c,favori=.014),66000); t0=ss(.034,.058,rel(p)[:,2]); on=ss(.03,-.085,rel(p)[:,1])*t0
        a=lambda q,s:np.c_[gur3(q,45)[:,0]*.30,.22+gur3(q,45,2)[:,1]*.22,np.full(len(q),1.4)]*ss(.03,.055,rel(q)[:,2])[:,None]+np.array([0,.25,-1.])*(1-ss(.03,.055,rel(q)[:,2]))[:,None]
        L=.0050+(.020+.013*on)*t0*(.8+.35*R.rand(n)); h=yur(y,p,no,a,L,(.0018+(.021+.016*on)*t0)*(.45+.55*l),K=9,kalk=3.,atalet=.80); h,i=ipla(h,30,.62,R,1.2); return telgur(h,.0008,R),.000052
    if ad=='kahkul':   # one taranmis, kisa kahkullu
        p,no,n,l=al(kokmaske(c,favori=.018),66000); t0=ss(.020,.056,rel(p)[:,2]); r0=rel(p)
        a=lambda q,s:np.c_[rel(q)[:,0]*2.+gur3(q,40)[:,0]*.28,np.full(len(q),-1.),np.full(len(q),-.35)]*ss(.02,.05,rel(q)[:,2])[:,None]+np.array([0,-.10,-1.])*(1-ss(.02,.05,rel(q)[:,2]))[:,None]
        L=.0070+.030*t0*(.75+.45*R.rand(n)); h=yur(y,p,no,a,L,(.0020+.0095*t0)*(.3+.7*l),K=10,kalk=1.4,atalet=.6); h,i=ipla(h,34,.66,R); h=dalga(h,.0014,.05,i,R); return telgur(h,.0008,R),.000052
    if ad=='kabarik':  # onu yuksek, geriye
        p,no,n,l=al(kokmaske(c,ilk=0,favori=.022),66000); t0=ss(.022,.060,rel(p)[:,2]); on=np.exp(-((rel(p)[:,1]+.085)/.045)**2)*t0
        a=lambda q,s:np.c_[gur3(q,30)[:,0]*.16+.18,np.full(len(q),-.55+1.7*min(1,s*2.2)),np.full(len(q),1.3-2.*min(1,s*1.5))-1.1*ss(.02,.09,rel(q)[:,1])]*ss(.018,.05,rel(q)[:,2])[:,None]+np.array([0,.75,-.7])*(1-ss(.018,.05,rel(q)[:,2]))[:,None]
        L=.014+.074*t0*(.8+.3*R.rand(n)); h=yur(y,p,no,a,L,(.0028+.012*t0+.026*on)*(.30+.70*l),K=14,kalk=2.2,atalet=.66); h,i=ipla(h,46,.70,R); h=dalga(h,.0016,.055,i,R); return telgur(h,.0006,R),.000052
    if ad=='perde':    # ortadan ayrik, sakaklara dusen
        xp=.004; p,no,n,l=al(kokmaske(c,favori=.028),66000); sg=np.where(p[:,0]>xp,1,-1); r0=rel(p); t0=tz(p); on=ss(-.02,-.080,r0[:,1])*t0; ayr=np.exp(-((p[:,0]-xp)/.0040)**2)*t0
        def a(q,s): t=ss(.005,.070,rel(q)[:,2])[:,None]; return np.c_[sg*1.,.30-.62*on*(1-min(1,s*2.)),np.zeros(len(q))]*t+np.c_[sg*.10,.10-.05*on,-np.ones(len(q))]*(1-t)+gur3(q,28)*.10
        L=.034+.082*t0*(.85+.25*R.rand(n)); h=yur(y,p,no,a,L,(.0045+.0115*t0+.010*on)*(.2+.8*l)*(1-.5*ayr),K=18,kalk=1.3,atalet=.62); h,i=ipla(h,54,.70,R); h=dalga(h,.0026,.075,i,R); return telgur(h,.0008,R),.000052
    if ad=='afro':
        p,no,n,l=al(kokmaske(c,favori=.022),70000); t0=tz(p); a=lambda q,s:nrm(rel(q)*np.array([1,1,1.1]))*.9+gur3(q,70)*.8
        L=(.030+.026*t0)*(.8+.35*R.rand(n)); h=yur(y,p,no,a,L,(.013+.030*t0)*(.35+.65*l),K=22,kalk=2.6,atalet=.75); h,i=ipla(h,38,.80,R,.7); h=dalga(h,.0036,.0105,i,R,bas=.02,tel=.3); return telgur(h,.0009,R),.000054
    if ad=='uzune':    # erkek, omuza yakin
        xp=-.022; p,no,n,l=al(kokmaske(c,ilk=0,gen=.010,favori=.02),68000); sg=np.where(p[:,0]>xp,1,-1); r0=rel(p); t0=tz(p); ayr=np.exp(-((p[:,0]-xp)/.0045)**2)*ss(.10,.02,r0[:,1]); on=ss(-.02,-.075,r0[:,1]); ez=C[2]-.035
        def a(q,s): t=ss(.0,.075,rel(q)[:,2])[:,None]; return np.c_[sg*1.,.62+.2*on,np.zeros(len(q))]*t+np.c_[np.zeros(len(q)),.30+.15*on,-np.ones(len(q))]*(1-t)+gur3(q,22)*.10
        dsg=lambda q:np.c_[np.sign(q[:,0])*.05,np.full(len(q),.06),np.zeros(len(q))]
        h=yur(y,p,no,a,.30*np.ones(n),(.006+.0095*t0+.006*on*t0)*(.18+.82*l)*(1-.55*ayr),K=28,kalk=.9,atalet=.62,esik=ez-.02,ekc=ekc,dis=dsg); dd=y.kd.query(h.reshape(-1,3))[0].reshape(h.shape[:2]); ok=~((dd>.040)&(h[...,2]>C[2]-.07)).any(1); h=h[ok]; n=len(h); h,i=ipla(h,70,.66,R,1.2); h=dalga(h,.0048,.085,i,R,bas=.30); zc=C[2]-.150+.014*R.randn(n); return kesz(telgur(h,.0009,R),zc),.000050
    if ad in('kutkahkul','uzunkahkul'):
        h,r=S0.stil(y,'kut' if ad[0]=='k' else 'uzun',seed,ekc,yog,ayrim=0.); q=h[:,0]-C; h=h[~((q[:,1]<-.002)&(np.abs(q[:,0])<.053)&(q[:,2]>.03))]; f=kakul(y,R,yog*1.15); return np.concatenate([h,yenile(f,h.shape[1])]),r
    if ad=='uzunkivir':
        xp=.020; p,no,n,l=al(kokmaske(c,ilk=0,gen=.010),74000); sg=np.where(p[:,0]>xp,1,-1); r0=rel(p); t0=tz(p); ayr=np.exp(-((p[:,0]-xp)/.005)**2)*ss(.10,.02,r0[:,1]); on=ss(-.02,-.075,r0[:,1]); ez=C[2]-.035
        def a(q,s): t=ss(.0,.075,rel(q)[:,2])[:,None]; return np.c_[sg*1.,.32+.5*on*(1-min(1,s*3)),np.zeros(len(q))]*t+np.c_[sg*.12,.16+.10*on,-np.ones(len(q))]*(1-t)+gur3(q,30)*.16
        dsg=lambda q:np.c_[np.sign(q[:,0])*.10,np.where(rel(q)[:,1]<-.0,-.03,.06),np.zeros(len(q))]
        h=yur(y,p,no,a,.42*np.ones(n),(.010+.016*t0+.008*on*t0)*(.2+.8*l)*(1-.5*ayr),K=44,kalk=1.1,atalet=.62,esik=ez+.0,ekc=ekc,dis=dsg); dd=y.kd.query(h.reshape(-1,3))[0].reshape(h.shape[:2]); ok=~((dd>.050)&(h[...,2]>C[2]-.07)).any(1); h=h[ok]; n=len(h); h,i=ipla(h,75,.80,R,.8); h=dalga(h,.0082,.030,i,R,bas=.0,tel=.22); return kesz(telgur(h,.0011,R),C[2]-.235+.020*R.randn(n)),.000050
    if ad=='pixie':
        xp=.026; p,no,n,l=al(kokmaske(c,ilk=0,favori=.024),66000); sg=np.where(p[:,0]>xp,1,-1); r0=rel(p); t0=ss(.0,.06,r0[:,2]); on=ss(-.02,-.080,r0[:,1])*t0
        def a(q,s): t=ss(.012,.055,rel(q)[:,2])[:,None]; return np.c_[np.full(len(q),-.75)+gur3(q,40)[:,0]*.35,-.70+gur3(q,40,3)[:,1]*.3,np.full(len(q),-.1)]*t+np.c_[np.zeros(len(q)),np.full(len(q),.05),-np.ones(len(q))]*(1-t)+gur3(q,40)*.10
        L=.016+.036*t0*(.75+.45*R.rand(n))+.012*on; h=yur(y,p,no,a,L,(.0028+.0125*t0+.006*on)*(.25+.75*l),K=13,kalk=1.5,atalet=.62); h,i=ipla(h,34,.74,R,1.1); h=dalga(h,.0014,.05,i,R); return telgur(h,.0008,R),.000050
    if ad=='orgu':     # yandan omuza dusen orgu
        B=C+np.array([.050,.040,-.082]); p,no,n,l=al(kokmaske(c,ilk=0,gen=.010),58000); xp=-.020; sg=np.where(p[:,0]>xp,1,-1)
        def a(q,s):
            r=rel(q); v=nrm(B-q); t=ss(.01,.07,r[:,2])[:,None]*(1-min(1,s*1.5)); f=ss(.0,-.06,r[:,1])*ss(-.03,.02,r[:,2]); arka=np.c_[sg*.55,np.full(len(q),.75),np.full(len(q),-.35)]; son=v+np.c_[np.zeros(len(q)),f*.7+(r[:,0]<.0)*.6,-.2*f]; return arka*t+son*(1-t)+gur3(q,26)*.05
        d0=np.linalg.norm((p-B)*np.array([1.35,1.2,1.05]),axis=1); h=yur(y,p,no,a,d0*1.22+.012,(.0052+.0110*tz(p))*(.25+.75*l),K=24,kalk=.6,atalet=.40); w=np.linspace(0,1,24)[None,:,None]**5; hd=B+R.randn(n,3)*np.array([.006,.006,.004]); h=h*(1-w)+hd[:,None]*w; h,i=ipla(h,48,.60,R); parc=[telgur(h,.0006,R)]
        # orgunun yolu
        yo=np.array([[.050,.040,-.082],[.066,.022,-.108],[.078,-.012,-.140],[.080,-.034,-.180],[.078,-.046,-.230],[.074,-.050,-.285]]); u=np.linspace(0,1,60); from scipy.interpolate import CubicSpline; cs=CubicSpline(np.linspace(0,1,len(yo)),yo); PX=C+cs(u)
        if ekc is not None:
            for _ in range(14):
                dd,ii=ekc[0].query(PX); e=((PX-ekc[1][ii])*ekc[2][ii]).sum(1); PX[:,1]-=np.where(dd<.08,np.maximum(0,.014-e),0)*.5*u**.5
                for _ in range(12): PX[1:-1]=.5*PX[1:-1]+.25*(PX[2:]+PX[:-2]); PX[-1]=2*PX[-2]-PX[-3]
        T=nrm(np.gradient(PX,axis=0)); yan=nrm(np.cross(T,np.array([0,-1.,.15]))); on_=nrm(np.cross(yan,T)); K=60; dar=(1-.35*u)*ss(-.02,.05,u); th=u*2*np.pi*5.2
        for q in range(3):
            f=th+q*2*np.pi/3; ox=.0118*np.sin(f)*dar; oy=.0052*np.sin(2*f)*dar; m=int(7500*yog); e=R.randn(m,2); e/=np.maximum(1,np.linalg.norm(e,axis=1)/1.5)[:,None]; g=(.0046*dar)[None,:]; X=PX[None]+yan[None]*(ox[None]+e[:,:1]*g)[...,None]+on_[None]*(oy[None]+e[:,1:]*g*.8)[...,None]; parc.append(telgur(X,.0009,R))
        m=int(2600*yog); K2=14; o=R.randn(m,3)*np.array([.0045,.004,.002]); s=np.linspace(0,1,K2); d=nrm(T[-1]+R.randn(m,3)*.10); X=(PX[-1]+o)[:,None]+d[:,None]*(s[None,:,None]*(.030+.012*R.rand(m))[:,None,None]); parc.append(telgur(X,.0018,R))
        for sg_ in(-1,1): # yuz kenarinda birkac tutam
            hm=kokmaske(c,ilk=.004,gen=.006)*(1-kokmaske(c,ilk=-.010,gen=.006)); pp,nn_,_=ornekle(y,hm,14000,R); q=pp-C; se=(q[:,0]*sg_>.036)&(q[:,0]*sg_<.060)&(q[:,1]<-.030)&(q[:,2]>.015)&(q[:,2]<.075); pp,nn_=pp[se][:int(420*yog)],nn_[se][:int(420*yog)]; m=len(pp)
            if m<20: continue
            f=yur(y,pp,nn_,lambda q,s:np.c_[np.full(len(q),sg_*.75),np.full(len(q),-.10+.25*s),np.full(len(q),-1.)],.120*(.55+.5*R.rand(m)),.0085*(.5+.6*R.rand(m)),K=22,kalk=1.1,atalet=.70,esik=C[2]-.03); f,i=ipla(f,90,.72,R,.9); parc.append(telgur(dalga(f,.0055,.075,i,R,bas=.2),.0012,R))
        return np.concatenate([yenile(q,60) for q in parc]),.000050
    return S0.stil(y,ad,seed,ekc,yog,**kw)
def sakal(y,tip,seed=2):
    if tip not in YB: return S0.sakal(y,tip,seed)
    R=rs(seed); pos,dol,h=maske('e'); gn=blur(np.random.RandomState(9).randn(512,512).astype(np.float32),3); gn=cv2.resize(gn/gn.std(),(2048,2048)); s1=lambda m,k=5:blur(m,k)*(1-np.clip(blur(dud,3)*1.6,0,1))
    dud=poli([(300,226),(282,230),(270,238),(282,254),(300,258)]); biyik=poli([(300,216),(284,218),(270,229),(262,243),(268,250),(276,240),(284,232),(300,229)]); alt=poli([(300,259),(292,259),(290,268),(300,270)]); cene=poli([(300,268),(280,264),(268,252),(258,250),(256,275),(262,300),(300,312)]); yan=poli([(200,170),(206,200),(208,222),(232,238),(256,250),(262,300),(300,312),(300,318),(240,315),(205,292),(188,250),(192,215),(194,170)])
    badem=poli([(299,219),(286,221),(274,229),(268,236),(273,238),(283,232),(299,229)]); ince=poli([(298,224),(286,225),(275,231),(269,237),(273,238),(284,232),(298,229)]); inen=poli([(300,216),(284,218),(270,229),(259,243),(256,262),(258,284),(268,284),(268,262),(270,250),(276,240),(284,232),(300,229)]); cenex=poli([(300,270),(284,266),(272,270),(266,290),(276,306),(300,312)]); fav=poli([(194,150),(204,150),(206,196),(210,214),(205,222),(196,216),(192,196)])
    fv=ss(172,214,np.arange(2048,dtype=np.float32)*600/2048)[:,None]
    M={'biyik':s1(biyik,4),'cene':np.maximum(s1(cene,6),s1(alt,4)*.8),'yan':s1(yan,9)*fv,'badem':s1(badem,2.5),'ince':s1(ince,1.8),'inen':s1(inen,3.5),'cenex':np.maximum(s1(cenex,5),s1(alt,4)*.9),'fav':blur(fav,9)}
    f=lambda p:np.c_[np.sign(p[:,0])*.35,np.full(len(p),-.05),-np.ones(len(p))]; by=lambda p:np.c_[np.sign(p[:,0])*(.55+.55*ss(.004,.02,np.abs(p[:,0]))),np.full(len(p),-.1),-np.full(len(p),.75)]; ya=lambda p:np.c_[np.sign(p[:,0])*1.5,np.full(len(p),-.1),-.42+.0*p[:,0]]; ic=lambda p:np.c_[-p[:,0]*9.,np.full(len(p),-.25),-np.ones(len(p))]; inb=lambda p:np.c_[np.sign(p[:,0])*(.9*ss(1.603,1.613,p[:,2])+.04),np.full(len(p),-.1),-np.full(len(p),.9)]
    T={'uzun':(('biyik',6200,by,.014,.42),('cene',13000,ic,.052,.55),('yan',24000,f,.024,.5)),'badem':(('badem',4200,by,.0052,.40),),'ince':(('ince',3000,ya,.0042,.35),),'pala':(('biyik',7800,ya,.019,.42),),'hilal':(('inen',9000,inb,.0100,.42),),'cene':(('cenex',9000,ic,.022,.5),),'kirlibiyik':(('biyik',5600,by,.0105,.42),('cene',4600,f,.0034,.8),('yan',10500,f,.0030,.8)),'favori':(('fav',4200,f,.0070,.45),)}[tip]
    out=[]
    for ad,n,yn,L,kl in T:
        m=np.clip(M[ad]*1.25+(gn*.10 if ad=='yan' else 0)*(M[ad]>.05),0,1); a=kisatel(y,m.astype(np.float32),n,yn,lambda p,R_:L*(.55+.65*R_.rand(len(p))),kl,k=10 if L>.03 else 7,dag=.22 if L<.012 else .28,seed=seed+len(out),egri=.55)
        if tip=='pala': # uclar yukari kivrilir
            s=np.linspace(0,1,a.shape[1])[None,:]; u=ss(.012,.026,np.abs(a[:,0,0]))[:,None]; a[...,2]+=(s**2)*u*.0125
        if L>.007: a,i=ipla(a,14 if L<.03 else 30,.45 if L<.03 else .6,R); a=dalga(a,.0018,.03,i,R) if L>.03 else a
        out.append(telgur(a,L*.05,R))
    Kx=max(q.shape[1] for q in out); return np.concatenate([yenile(q,Kx) for q in out])
