import bpy,sys,math,json,os,numpy as np
from mathutils import Vector
from scipy.interpolate import PchipInterpolator as PI
from scipy.ndimage import map_coordinates,gaussian_filter,distance_transform_edt as edt
S=math.sin;C=math.cos
def lin(h):
    h=h.lstrip('#');r=[int(h[i:i+2],16)/255 for i in(0,2,4)];return tuple((x/12.92) if x<=.04045 else ((x+.055)/1.055)**2.4 for x in r)+(1,)
def sifirla():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def ekle(n,me):
    o=bpy.data.objects.new(n,me);bpy.context.scene.collection.objects.link(o);return o
def mat(ad,c,r=.4,m=0,em=0,coat=0):
    M=bpy.data.materials.new(ad);M.use_nodes=True;b=M.node_tree.nodes['Principled BSDF'];I=b.inputs
    I['Base Color'].default_value=lin(c);I['Roughness'].default_value=r;I['Metallic'].default_value=m;I['Coat Weight'].default_value=coat;I['Coat Roughness'].default_value=.02
    if em:I['Emission Color'].default_value=lin(c);I['Emission Strength'].default_value=em
    return M
BAZ=dict(L=4.9,W=1.9,zb=.21,wb=2.92,on=.90,R=.345,tw=.245,r=.085,
 Z=[(0,.90),(.04,.97),(.15,1.0),(.45,.965),(.70,.93),(.86,.84),(.95,.755),(1,.66)],crown=.045,
 nf=2.9,nr=3.6,
 xf=[(0,-.10),(.25,-.01),(.45,0),(.75,-.025),(1,-.07)],xr=[(0,-.16),(.3,-.03),(.6,0),(.85,-.01),(1,-.03)],
 dw=[(0,-.085),(.14,-.035),(.42,0),(.66,-.016),(.80,-.004),(1,-.022)],
 gf=(.69,.505),gr=(.115,.285),gb=(.835,.60),H=1.45,roof=[(0,-.085),(.35,-.015),(.65,0),(1,-.05)],gn=3.6,
 bp=.47,cp=.20,kap=[.685,.465,.245],grille='izgara',far='ince',jant=10,krom=True,cam='#07090b')
def outline(Af,Ar,B,nf,nr,N):
    t=np.linspace(0,math.pi,2400);c=np.cos(t);s=np.abs(np.sin(t))
    n=np.where(c>=0,nf,nr);x=np.where(c>=0,Af,Ar)*np.sign(c)*np.abs(c)**(2/n);y=B*s**(2/n)
    d=np.r_[0,np.cumsum(np.hypot(np.diff(x),np.diff(y)))];q=np.linspace(0,d[-1],N//2+1);X=np.interp(q,d,x);Y=np.interp(q,d,y)
    return np.r_[X,X[-2:0:-1]],np.r_[Y,-Y[-2:0:-1]],q
def kafes(ad,P,W_,H_):
    nv,n,_=P.shape;v=P.reshape(-1,3);f=[];uv=[]
    for j in range(nv-1):
        for i in range(n):
            k=(i+1)%n;f.append((j*n+i,j*n+k,(j+1)*n+k,(j+1)*n+i));uv+=[(i/n,j/(nv-1)),((i+1)/n,j/(nv-1)),((i+1)/n,(j+1)/(nv-1)),(i/n,(j+1)/(nv-1))]
    f.append(tuple(range(n-1,-1,-1)));uv+=[(0,0)]*n
    me=bpy.data.meshes.new(ad);me.from_pydata(v.tolist(),[],f);u=me.uv_layers.new(name='u');u.data.foreach_set('uv',np.array(uv,float).ravel());me.shade_smooth();return ekle(ad,me)
def texel(A,w,h):
    nv,n=A.shape[:2];jj,ii=np.meshgrid(np.linspace(0,nv-1,h),np.arange(w)*n/w,indexing='ij')
    A2=np.concatenate([A,A[:,:1]],1);return map_coordinates(A2,[jj,ii],order=1)
def resim(ad,a,veri=False):
    h,w=a.shape[:2];o=np.ones((h,w,4),np.float32);o[...,:a.shape[2]]=a
    im=bpy.data.images.new(ad,w,h,alpha=True,float_buffer=False,is_data=veri);im.colorspace_settings.name='Non-Color';im.alpha_mode='CHANNEL_PACKED';im.pixels.foreach_set(o.ravel());im.update();return im
def boya_mat(ad,renk,ovr,mr,hgt,metalik=.55):
    M=bpy.data.materials.new(ad);M.use_nodes=True;n=M.node_tree.nodes;l=M.node_tree.links;b=n['Principled BSDF'];I=b.inputs
    def tx(im):
        t=n.new('ShaderNodeTexImage');t.image=im;t.interpolation='Linear';return t
    o=tx(ovr);m=tx(mr);hh=tx(hgt);sp=n.new('ShaderNodeSeparateColor');l.new(m.outputs[0],sp.inputs[0])
    mx=n.new('ShaderNodeMix');mx.data_type='RGBA';l.new(o.outputs['Alpha'],mx.inputs[0]);mx.inputs[6].default_value=lin(renk);l.new(o.outputs[0],mx.inputs[7]);l.new(mx.outputs[2],I['Base Color'])
    def sec(a,s,hed):
        q=n.new('ShaderNodeMix');l.new(o.outputs['Alpha'],q.inputs[0]);q.inputs[2].default_value=a;l.new(s,q.inputs[3]);l.new(q.outputs[0],I[hed])
    sec(metalik,sp.outputs[0],'Metallic');sec(.34,sp.outputs[1],'Roughness')
    I['Coat Weight'].default_value=1;I['Coat Roughness'].default_value=.015;I['Coat IOR'].default_value=1.55
    e=n.new('ShaderNodeMath');e.operation='MULTIPLY';l.new(sp.outputs[2],e.inputs[0]);e.inputs[1].default_value=FAR;l.new(e.outputs[0],I['Emission Strength']);l.new(o.outputs[0],I['Emission Color'])
    bu=n.new('ShaderNodeBump');bu.inputs['Distance'].default_value=.02;bu.inputs['Strength'].default_value=1;l.new(hh.outputs[0],bu.inputs['Height']);l.new(bu.outputs[0],I['Normal']);l.new(bu.outputs[0],I['Coat Normal'])
    return M
FAR=6
class Kat:
    def __init__(s,sh):
        s.c=np.zeros(sh+(4,),np.float32);s.m=np.zeros(sh+(3,),np.float32);s.h=np.full(sh+(1,),.5,np.float32)
    def koy(s,a,renk,met,rou,em=0,h=None):
        a=np.clip(a,0,1).astype(np.float32);k=a[...,None];c=np.array(lin(renk)[:3],np.float32);o=s.c[...,3:]
        # alttaki boyalı alana karışmasın
        s.c[...,:3]=s.c[...,:3]*(1-k)+c*k;s.c[...,:3]=np.where((o<.01)&(k>0),c,s.c[...,:3]);s.c[...,3:]=np.maximum(o*(1-k)+k,k)
        v=np.array([met,rou,em],np.float32);s.m=np.where((o<.01)&(k>0),np.array([met,rou,em*1.]),s.m*(1-k)+v*k).astype(np.float32)
        if h is not None:s.h=s.h*(1-k)+h*k
def yum(m,px,r=3.):  # köşe yuvarla + kenar yumuşat
    g=gaussian_filter(m.astype(np.float32),px,mode=('nearest','wrap'));return np.clip((g-.5)*r*px*.6+.5,0,1)
def dik(x,a,b,w):return np.clip((x-a)/w+.5,0,1)*np.clip((b-x)/w+.5,0,1)
def govde(p,renk,metalik=.55,plaka_img=None,bt=(8192,2048),gt=(8192,1280)):
    L,W=p['L'],p['W'];N=800;r=p['r'];zb=p['zb'];hl=L/2
    Zs=PI(*zip(*p['Z']));Z=lambda x:Zs(np.clip((x+hl)/L,0,1));xf=PI(*zip(*p['xf']));xr=PI(*zip(*p['xr']));dw=PI(*zip(*p['dw']))
    rows=[];Q=[];T=[]
    def satir(t,ins,zf,tip):
        x,y,q=outline(hl+xf(t)-ins,hl+xr(t)-ins,W/2+dw(t)-ins,p['nf'],p['nr'],N)
        f=(x+hl)/L;y=y*(1-p.get('daral',.05)*np.clip((f-.78)/.22,0,1)**1.5-p.get('darar',.05)*np.clip((.2-f)/.2,0,1)**1.5)
        z=zf(x);rows.append(np.c_[x,y,z]);qq=np.r_[q,-q[-2:0:-1]];Q.append(qq);T.append(np.full(N,t+ins));return x,y
    ns=64
    for j in range(ns):
        t=j/(ns-1);satir(t,0,lambda x:zb+(Z(x)-r-zb)*t,0)
    for j in range(1,15):
        a=j/14*math.pi/2*.93;x0,y0=satir(1,r*(1-C(a)),lambda x:Z(x)-r+r*S(a),1)
    z0=rows[-1][:,2]-Z(x0);yr=W/2;xs=np.clip(x0,-(hl-.75),hl-.75)
    for j in range(1,46):
        s=j/45;s2=s*.985;x=x0+(xs-x0)*s2;y=y0*(1-s2);rows.append(np.c_[x,y,Z(x)+z0*(1-s)**2+p['crown']*(1-(1-s)**2)]);Q.append(Q[-1]);T.append(np.full(N,2+s))
    P=np.array(rows);Q=np.array(Q);T=np.array(T)
    wx=(hl-p['on'],hl-p['on']-p['wb'])
    for cx in wx: # çamurluk kabarması
        d=np.hypot(P[...,0]-cx,P[...,2]-p['R']);k=np.exp(-((d-p['R']-.05)/.075)**2)*(T<1.05)*(P[...,2]>zb+.02);P[...,1]+=np.sign(P[...,1])*k*p.get('kab',.018)
    o=kafes('govde',P,*bt)
    w,h=bt;X,Y,Zz,q,t=[texel(a,w,h) for a in(P[...,0],P[...,1],P[...,2],Q,T)]
    ust=t>=2;K=Kat((h,w));yan=(np.abs(Y)>W/2-.22)&(t<1.2);px=.0022;A_=np.abs(q)
    on=X>hl-.9;ar=X<-hl+.7;G=p.get('fz',.60)
    # kapı, kaput, bagaj çizgileri
    cz='#050505'
    def cizgi(d,m,g=.0035):K.koy(np.clip(1-(np.abs(d)-g)/.002,0,1)*m,cz,0,.7,0,.2)
    fx=(X+hl)/L;kk=p['kap'];zn=(Zz-zb)/(Z(X)-zb)
    for i,a in enumerate(kk):
        x0_=-hl+L*a;e=.10*np.clip((.45-zn)/.45,0,1)**2*(1 if i==0 else 0)-(.13*np.clip((.62-zn)/.62,0,1)**1.3 if i==len(kk)-1 and p.get('arkakap',1) else 0)*-1
        cizgi(X-x0_-e,yan&(zn>.14)&(t<=1.3))
    if kk:cizgi(Zz-(zb+.14*(Z(X)-zb)),yan&(X<-hl+L*kk[0]+.08)&(X>-hl+L*kk[-1]+.10))
    gk=p.get('kaputx',.955);yk=W/2-.20
    cizgi(np.abs(Y)-(yk-.02-.10*np.clip((fx-.72)/.25,0,1)),ust&(fx>p['gf'][0]-.05)&(fx<gk));cizgi(X-(-hl+L*gk)+.10*(Y/yk)**2,(ust|(t>1))&(np.abs(Y)<yk-.11)&on)
    if p.get('bagaj',1):cizgi(np.abs(Y)-(yk-.03),ust&(fx<p['gr'][0]+.05)&(fx>.03))
    # alt siyah etek
    K.koy(np.clip((zb+.055-Zz)/.003,0,1)*(t<1),'#0a0a0b',0,.55)
    if p.get('etek'):
        for cx in wx:
            d=np.hypot(X-cx,Zz-p['R']);K.koy(np.clip((p['R']+.095-d)/.003,0,1)*(t<1.2)*(np.abs(Y)>W/2-.3),'#0c0c0d',0,.6)
        K.koy(np.clip((zb+.13-Zz)/.003,0,1)*(t<1),'#0c0c0d',0,.6)
    if p['krom']:K.koy(dik(Zz,zb+.075,zb+.087,.003)*yan*(X<wx[0]-.45)*(X>wx[1]+.45),'#d9dce0',1,.12,0,.7)
    # farlar
    def far(q0,q1,z0,z1,eg=0,rk=6):
        zc=Zz-eg*(A_-q0);m=(A_>q0)&(A_<q1)&(zc>z0+np.clip((A_-q0)/(q1-q0),0,1)*.02)&(zc<z1)&on&(t<1.9);a=yum(m,rk);K.koy(yum(m,rk*1.0),'#0b0d10',.2,.05,0,.42);return zc,a
    LED='#eef5ff'
    if p['far']=='ince':
        q0,q1=p.get('fq',(.50,.98));z0,z1=G-.01,G+.085;zc,a=far(q0,q1,z0,z1,.05)
        K.koy(dik(zc,z1-.022,z1-.011,.003)*dik(A_,q0+.02,q1-.03,.004),LED,0,.3,1)
        for i in range(3):
            c=q0+.10+i*.105;d=np.hypot(A_-c,zc-(z0+.040));K.koy(np.clip((.030-d)/.003,0,1)*a,'#aab4be',1,.12);K.koy(np.clip((.021-d)/.003,0,1)*a,'#14181d',.6,.03);K.koy(np.clip((.010-d)/.004,0,1)*a,LED,0,.2,1)
    if p['far']=='yuvarlak':
        for c in p['fq']:
            d=np.hypot(A_-c,Zz-G);a=on&(t<1.9);K.koy(np.clip((.098-d)/.002,0,1)*a,'#e3e5e8',1,.07,0,.85);K.koy(np.clip((.082-d)/.002,0,1)*a,'#c9d2da',1,.10,0,.55);K.koy(dik(d,.045,.049,.002)*a,'#5a636c',1,.2,0,.4);K.koy(np.clip((.034-d)/.012,0,1)*a,'#fff3da',0,.2,.8)
    # ızgara
    gz0,gz1,gw=p.get('gz',(.36,.665,.40))
    if p['grille']:
        tr=p.get('gtr',.06);m=(A_<gw-tr*np.clip((gz1-Zz)/(gz1-gz0),0,1))&(Zz>gz0)&(Zz<gz1)&on&(t<1.9);D=yum(m,8)
        dd=edt(D<.5)*px;K.koy(np.clip((.016-dd)/.002,0,1)*on*(t<1.9),'#e6e8ea',1,.07,0,1);K.koy(D,'#050506',0,.5,0,0)
        if p['grille']=='izgara':f=np.abs(((Y/.030)%1)-.5)*2;K.koy(D*np.clip((.52-f)*9,0,1),'#dfe2e5',1,.09,0,.95)
        if p['grille']=='yatay':f=np.abs(((Zz/.034)%1)-.5)*2;K.koy(D*np.clip((.40-f)*9,0,1),'#8c9298',1,.16,0,.8)
        if p['grille']=='petek':
            f=np.maximum(np.abs((((Y+Zz)/.036)%1)-.5),np.abs((((Y-Zz)/.036)%1)-.5))*2;K.koy(D*np.clip((f-.72)*9,0,1),'#3b3f44',.9,.2,0,.8)
        if p['grille']=='petek' :K.koy(D*dik(Zz,(gz0+gz1)/2-.006,(gz0+gz1)/2+.006,.002),'#dfe2e5',1,.1,0,1)
    az=p.get('alt',(.245,.325,.72))
    if az:
        m=(A_<az[2]+.25*(Zz-az[0]))&(Zz>az[0])&(Zz<az[1])&on&(t<1);D=yum(m,7);K.koy(D,'#060607',0,.6,0,.25);f=np.abs(((Zz/.022)%1)-.5)*2;K.koy(D*np.clip((.35-f)*9,0,1),'#1d1f22',.5,.35,0,.5)
        if p['krom']:K.koy(dik(Zz,az[0]-.016,az[0]-.004,.002)*(A_<az[2]-.02)*on*(t<1),'#dfe2e5',1,.1,0,.8)
    if p.get('kromtampon'):K.koy(yum((Zz>.33)&(Zz<.455)&(t<1)&(np.abs(X)>hl-.62),5),'#e6e8ea',1,.06,0,.9)
    # stop
    qa=Q[0].max()-A_;sz=p.get('stop',(.72,.80,.80));m=(qa<sz[2])&(Zz>sz[0])&(Zz<sz[1])&ar&(t<1.5);K.koy(yum(m,5),'#7a0007',.1,.06,.12);K.koy(dik(Zz,(sz[0]+sz[1])/2-.006,(sz[0]+sz[1])/2+.006,.003)*(qa<sz[2]-.03)*ar*(t<1.5),'#ff1a14',0,.3,.6)
    o.data.materials.append(boya_mat('boya',renk,resim('bo',K.c),resim('bm',K.m,1),resim('bh',K.h,1),metalik));del K
    # teker boşluğu
    ic=mat('ic','#040404',.9);o.data.materials.append(ic)
    for cx in wx:
        for s in(1,-1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=128,radius=p['R']+p.get('bos',.048),depth=.62,location=(cx,s*(W/2-.02),p['R']+.005),rotation=(math.pi/2,0,0));c=bpy.context.object;c.data.materials.append(ic);c.hide_render=True;c.hide_set(True)
            m=o.modifiers.new('b','BOOLEAN');m.object=c;m.solver='EXACT'
            try:m.material_mode='TRANSFER'
            except Exception:pass
    def kutu(x,y,z,sx,sy,sz,m,bev=.01,rz=0,ry=0):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z),rotation=(0,ry,rz));b=bpy.context.object;b.scale=(sx,sy,sz);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);b.data.materials.append(m)
        if bev:q_=b.modifiers.new('v','BEVEL');q_.width=bev;q_.segments=4;b.data.shade_smooth()
        return b
    kutu(0,0,zb+.05,L-1.0,W-.75,.16,ic,0);kutu(0,0,zb+.05,p['wb']-.9,W-.16,.12,ic,.02)
    krom=mat('krom','#e4e6e9',.07,1);siyah=mat('siyah','#08080a',.25,0,0,.6)
    # tavan
    if p.get('H'):
        rt=.075;gf,gr,gb=p['gf'],p['gr'],p['gb'];Zr=PI(*zip(*p['roof']));FX=lambda f:-hl+L*f;rows=[];Q=[];U=[]
        x1,x0r=FX(gf[1]),FX(gr[1]);ZR=lambda x:p['H']+Zr(np.clip((x-x0r)/(x1-x0r),0,1))
        nu=54
        def sat(u,ins,fn):
            a=FX(gf[0])+(x1-FX(gf[0]))*(u+p.get('ck',.10)*u*(1-u)*-1)-ins*1.6;b_=FX(gr[0])+(x0r-FX(gr[0]))*(u-p.get('arkb',.18)*u*(1-u))+ins*1.6;c=(a+b_)/2;B=gb[0]+(gb[1]-gb[0])*u+.05*u*(1-u)*1.6-ins
            x,y,q=outline(a-c,c-b_,B,p['gn'],p.get('gnr',p['gn']),N);x=x+c;rows.append(np.c_[x,y,fn(x)]);Q.append(np.r_[q,-q[-2:0:-1]]);U.append(np.full(N,u));return x,y,c,(a-b_)/2
        for j in range(nu):
            u=j/(nu-1);sat(u,0,lambda x:(Z(x)-.03)*(1-u)+(ZR(x)-rt)*u)
        for j in range(1,13):
            a=j/12*math.pi/2*.9;xx,yy,c,hh=sat(1,rt*(1-C(a)),lambda x:ZR(x)-rt+rt*S(a))
        d0=rows[-1][:,2]-ZR(xx);xs=np.clip(xx,c-hh+.55,c+hh-.55)
        for j in range(1,36):
            s=j/35;s2=s*.985;x=xx+(xs-xx)*s2;rows.append(np.c_[x,yy*(1-s2),ZR(x)+d0*(1-s)**2+.035*(1-(1-s)**2)]);Q.append(Q[-1]);U.append(np.full(N,1+s))
        P=np.array(rows);Q=np.array(Q);U=np.array(U);g=kafes('tavan',P,*gt);w,h=gt;X,Y,q,u=[texel(a,w,h) for a in(P[...,0],P[...,1],Q,U)]
        # köşe yayı: ön/arka köşenin yol konumu
        kö=[];ka=[]
        for j in range(P.shape[0]):
            y=P[j,:N//2+1,1];x=P[j,:N//2+1,0];dy=np.abs(np.diff(y));dx=np.abs(np.diff(x));i=np.argmax(dx>dy);k=len(dx)-1-np.argmax((dx>dy)[::-1]);kö.append(Q[j,i]);ka.append(Q[j,k])
        v=np.linspace(0,P.shape[0]-1,h);kö=np.interp(v,range(len(kö)),gaussian_filter(np.array(kö,float),2))[:,None];ka=np.interp(v,range(len(ka)),gaussian_filter(np.array(ka,float),2))[:,None];tam=np.interp(v,range(P.shape[0]),Q.max(1))[:,None]
        A_=np.abs(q);K=Kat((h,w));pxg=.0016;u1=p.get('camust',.93)
        oncam=(A_<kö-.035)&(u<.985)&(u>.02);arcam=(tam-A_<(tam-ka)-p.get('arkadir',.06))&(u<.96)&(u>.10)
        cx0=FX(p['cp']);egim=p.get('cegim',.16);yc=(A_>kö+.045)&(A_<ka-.03)&(u>p.get('camalt',.13))&(u<u1)&(X>cx0+egim*L*.28*u+.0)
        D=yum(yc,9);dis=edt(D<.5)*pxg
        if p['krom']:K.koy(np.clip((.011-dis)/.0025,0,1)*(u<1),'#cfd3d7',1,.16,0,.6)
        else:K.koy(np.clip((.014-dis)/.0025,0,1)*(u<1),'#08080a',0,.3,0,.6)
        for m in(yum(oncam,8),yum(arcam,9),D):K.koy(m,p['cam'],.0,.03,0,.42)
        xb=FX(p['bp'])-.02*u;K.koy(D*dik(X,xb-.045,xb+.045,.002),'#060607',0,.12)
        for xq in p.get('ekd',[]):K.koy(D*dik(X,FX(xq)-.012+.05*u,FX(xq)+.012+.05*u,.002),'#060607',0,.2)
        g.data.materials.append(boya_mat('boyat',renk,resim('to',K.c),resim('tm',K.m,1),resim('th',K.h,1),metalik));del K
        if p.get('ray'):
            for s in(1,-1):
                cu=bpy.data.curves.new('ray','CURVE');cu.dimensions='3D';cu.bevel_depth=.015;sp=cu.splines.new('BEZIER');xa,xb_=FX(gf[1])-.45,FX(gr[1])+.42;sp.bezier_points.add(2);y_=s*(gb[1]-.05)
                for bp_,(x,dz) in zip(sp.bezier_points,((xa,.0),((xa+xb_)/2,.055),(xb_,.0))):bp_.co=(x,y_,float(ZR(np.array(x)))+dz);bp_.handle_left_type=bp_.handle_right_type='AUTO'
                ekle('ray',cu);cu.materials.append(krom)
    # aynalar
    boya2=mat('boya2',renk,.3,metalik,0,1);my=p.get('ayna',(.655,.10))
    for s in(1,-1):
        x=-hl+L*my[0];zc=float(Z(np.array(x)))+my[1];y=W/2+.045
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=1,location=(x,s*y,zc));m=bpy.context.object;m.scale=(.075,.115,.068);m.data.shade_smooth();m.data.materials.append(boya2 if not p.get('kromayna') else krom);kutu(x-.005,s*(W/2-.07),zc-.045,.05,.16,.022,siyah,.008)
    dg=bpy.context.evaluated_depsgraph_get()
    def yuz(x,z,s):
        ok,l_,n_,_=o.ray_cast(Vector((x,s*3,z)),Vector((0,-s,0)));return l_,n_
    o.hide_set(False);bpy.context.view_layer.update()
    for a in p.get('kol',[.475,.262]):
        for s in(1,-1):
            x=-hl+L*a+.04;z=zb+(float(Z(np.array(x)))-zb)*.80;l_,n_=yuz(x,z,s);kutu(x,l_.y+s*.008,z,.20,.026,.022,krom if p['krom'] else boya2,.009)
    # tekerlekler
    R=p['R'];tw=p['tw'];las=mat('lastik','#0d0d0e',.75);jm=mat('jant',p.get('jrenk','#b9bdc2'),p.get('jr',.18),1,0,.3);dsk=mat('disk','#6d7074',.35,1);jk=mat('jk','#050505',.6);tek=[]
    rj=R*p.get('jo',.735)
    def torna(prof,m,n=128):
        v=[(r_*C(k*math.tau/n),y,r_*S(k*math.tau/n)) for r_,y in prof for k in range(n)];f=[(j*n+k,j*n+(k+1)%n,(j+1)*n+(k+1)%n,(j+1)*n+k) for j in range(len(prof)-1) for k in range(n)]
        me=bpy.data.meshes.new('t');me.from_pydata(v,[],f);me.shade_smooth();me.materials.append(m);return me
    h2=tw/2
    lt=torna([(rj-.012,h2-.03),(rj+.006,h2-.008),(rj+.03,h2+.004),((rj+R)/2,h2+.010),(R-.03,h2+.0),(R-.012,h2-.014),(R,h2-.04),(R,0),(R,-h2+.04),(R-.02,-h2+.01),(rj,-h2)],las)
    jt=torna([(rj+.006,h2-.006),(rj+.004,h2+.004),(rj-.008,h2+.004),(rj-.018,h2-.012),(rj-.03,h2-.05),(rj-.035,-h2)],jm);ds=torna([(0,h2-.085),(rj*.72,h2-.085),(rj*.72,h2-.11)],dsk);ar_=torna([(0,h2-.13),(rj,h2-.13)],jk)
    kk_=[];n=p['jant'];cift=p.get('cift')
    def kol_(a,w0,w1):
        v=[];hb=.05;r0=.05;r1=rj-.012
        for rr,ww,y in((r0,w0,h2-.012),((r0+r1)/2,(w0+w1)/2*.86,h2-.020),(r1,w1,h2-.004)):
            for sx,dy in((-1,-hb),(-1,-.004),(-.72,0),(.72,0),(1,-.004),(1,-hb)):v.append((rr*C(a)-sx*ww*S(a),y+dy,rr*S(a)+sx*ww*C(a)))
        return v,[(j*6+i,j*6+(i+1)%6,(j+1)*6+(i+1)%6,(j+1)*6+i) for j in range(2) for i in range(6)]
    V=[];F=[]
    for k in range(n):
        for d in((-.13,.13) if cift else (0,)):
            v,f=kol_(k*math.tau/n+d+.3,p.get('kw',(.018,.016))[0],p.get('kw',(.018,.016))[1]);b=len(V);V+=v;F+=[tuple(i+b for i in q_) for q_ in f]
    if n:
        me=bpy.data.meshes.new('kol');me.from_pydata(V,[],F);me.materials.append(jm);me.update();kk_.append(me)
    gb_=torna([(0,h2+.004),(.028,h2+.004),(.045,h2-.002),(.062,h2-.012),(.066,h2-.05)],jm);kk_.append(gb_)
    if p.get('kapak'):kk_.append(torna([(0,h2+.028),(.05,h2+.026),(rj*.52,h2+.008),(rj*.6,h2-.004),(rj*.9,h2-.002),(rj,h2+.002)],krom))
    for cx in wx:
        for s in(1,-1):
            e=bpy.data.objects.new('teker',None);bpy.context.scene.collection.objects.link(e);e.location=(cx,s*(W/2-tw/2-p.get('icer',.035)),R);e.rotation_euler=(0,0,0 if s>0 else math.pi)
            if cx==wx[0]:e.rotation_euler[2]+=p.get('don',0)
            for me in [lt,jt,ds,ar_]+kk_:
                q_=ekle('tk',me);q_.parent=e
            tek.append(e)
    # plaka
    pz=p.get('pz',.415);ok,l_,n_,_=o.ray_cast(Vector((hl+1,0,pz)),Vector((-1,0,0)));px_=l_.x+.022;pl=dict(k=[(px_+.008,y,z) for y,z in((-.26,pz+.0565),(.26,pz+.0565),(.26,pz-.0565),(-.26,pz-.0565))])
    kutu(px_-.008,0,pz,.016,.545,.138,siyah,.005);kutu(px_,0,pz,.008,.52,.113,mat('pl',p.get('plr','#f4f5f6'),.35,0,0,.4),.004)
    return o,pl,tek
def toprak(kara=True):pass
def isik(x,y,z,sx,sy,g,c='#ffffff',hedef=(0,0,.5)):
    l=bpy.data.lights.new('a','AREA');l.shape='RECTANGLE';l.size=sx;l.size_y=sy;l.energy=g;l.color=lin(c)[:3];o=bpy.data.objects.new('a',l);bpy.context.scene.collection.objects.link(o);o.location=(x,y,z);o.rotation_euler=(Vector(hedef)-Vector((x,y,z))).to_track_quat('-Z','Y').to_euler();return o
def kamera(yer,hedef,mm,w,h):
    s=bpy.context.scene;c=bpy.data.cameras.new('k');c.lens=mm;o=bpy.data.objects.new('k',c);s.collection.objects.link(o);o.location=yer;o.rotation_euler=(Vector(hedef)-Vector(yer)).to_track_quat('-Z','Y').to_euler();s.camera=o;s.render.resolution_x=w;s.render.resolution_y=h;return o
def izdus(pts):
    from bpy_extras.object_utils import world_to_camera_view as f
    s=bpy.context.scene;bpy.context.view_layer.update();return [[round(a.x,5),round(1-a.y,5)] for a in(f(s,s.camera,Vector(p)) for p in pts)]
def cek(yol,orn=64,seffaf=False,poz=0):
    s=bpy.context.scene;s.render.engine='CYCLES';c=s.cycles;c.device='CPU';c.samples=orn;c.use_denoising=True;c.max_bounces=7;c.glossy_bounces=5;c.caustics_reflective=False;c.sample_clamp_indirect=4
    s.render.film_transparent=seffaf;s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast';s.view_settings.exposure=poz;s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA' if seffaf else 'RGB';s.render.filepath=os.path.abspath(yol);bpy.ops.render.render(write_still=True)
def dunya(c,g=1):
    w=bpy.data.worlds.new('w');bpy.context.scene.world=w;w.use_nodes=True;b=w.node_tree.nodes['Background'];b.inputs[0].default_value=lin(c);b.inputs[1].default_value=g
def studyo():
    dunya('#0b0e13',.5);me=bpy.data.meshes.new('z');n=40;pr=[(-30,0)]+[(x,0) for x in(7.0,)]+[(7+4*S(a),4-4*C(a)) for a in np.linspace(.1,math.pi/2,24)]+[(11,14)]
    v=[(s*40,y,z) for y,z in pr for s in(-1,1)];me.from_pydata(v,[],[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(pr)-1)]);me.shade_smooth();M=mat('zemin','#16191f',.16);me.materials.append(M);o=ekle('z',me);return o
