import numpy as np, cv2, glob, json
from PIL import Image
D='krk/'
def ac(p): return np.array(Image.open(p).convert('RGBA')).astype(np.float32)
def kaydet(a,p): Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(p,quality=92,exact=True) if p.endswith('webp') else Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(p)
# İttihatçı bıyığı: pala bıyıktan, uçları incelip yukarı kıvrılan
def ittihat(yuz):
    a=ac(D+'kafa/%s_b_pala.webp'%yuz); H,W3=a.shape[:2]; W=W3//3
    al=a[:,:W,3]>60; ys,xs=np.where(al); x0,x1,y0,y1=xs.min(),xs.max(),ys.min(),ys.max(); cx=(x0+x1)/2; hw=(x1-x0)/2
    # orta çizgi
    orta=np.zeros(W); kal=np.zeros(W)
    for x in range(W):
        c=np.where(al[:,x])[0]
        if len(c): orta[x]=c.mean(); kal[x]=len(c)
    sag=np.where(kal>0)[0]; orta=np.interp(np.arange(W),sag,orta[sag]); orta=cv2.GaussianBlur(orta.reshape(1,-1).astype(np.float32),(15,1),3)[0]
    uz=1.34; X,Y=np.meshgrid(np.arange(W,dtype=np.float32),np.arange(H,dtype=np.float32))
    u=(X-cx)/(hw*uz); s=np.sign(u); m=np.abs(u)
    us=np.where(m<.45,m*uz*.93,0); 
    # kaynağa eşleme: içte 1:1'e yakın, dışta sıkışır
    k=.45*uz*.93; us=np.where(m<.45,m*uz*.93, k+(m-.45)/.55*(.93-k))
    xs_=cx+s*us*hw
    ol=np.interp(np.clip(xs_,0,W-1).ravel(),np.arange(W),orta).reshape(H,W)
    t=np.clip((m-.38)/.62,0,1); kiv=-(t**1.9)*hw*.62 + np.sin(np.clip(t,0,1)*np.pi)*hw*.05
    inc=np.where(m<.35,.92,np.clip(.92-(m-.35)/.65*.80,.12,1))
    ic=np.interp(np.clip(xs_,0,W-1).ravel(),np.arange(W),orta).reshape(H,W)
    # iç kısmı düzleştir: uç aşağı sarkmasın
    duz=orta[int(cx)]+ (ic-orta[int(cx)])*.35
    ys_=ol+(Y-(duz+kiv))/inc
    out=np.zeros_like(a)
    for p in range(3):
        q=a[:,p*W:(p+1)*W].copy()
        r=cv2.remap(q,xs_.astype(np.float32),ys_.astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=(0.0,0.0,0.0,float(q[0,0,3]) if p else 0.0))
        r[m>1]= (0,0,0,q[0,0,3] if p else 0); out[:,p*W:(p+1)*W]=r
    kaydet(out,D+'kafa/%s_b_ittihat.webp'%yuz)
for y in ['e01','e05','e09','e12']: ittihat(y)
# haki palto
def haki(kod,yeni,hedef):
    a=ac(D+'giy/%s.webp'%kod); rgb=a[...,:3]/255; h=cv2.cvtColor(rgb,cv2.COLOR_RGB2HSV); H,S,V=h[...,0],h[...,1],h[...,2]
    hh,ww=H.shape; Yy,Xx=np.mgrid[0:hh,0:ww]; Al=a[...,3]
    el=((Yy>596)&((Xx<146)|((Xx>404)&(Xx<460))))&(Yy<700); boy=(Yy<246)&(Xx>262)&(Xx<342)&(H<27)
    cek=(rgb[...,0]-rgb[...,2]); m=np.clip((cek-.03)/.07,0,1); m[(V<.10)]=0
    hand=((H<27)&el); hand=cv2.dilate(hand.astype(np.uint8),np.ones((3,3)))>0; m[hand]=0; m[boy]=0; m[:,1200:]=0
    kenar=(Al>0)&(Al<250)&(Xx<600)&~hand&~boy&(cek>-.02); m[kenar]=1; m=cv2.GaussianBlur(m,(0,0),.7)[...,None]
    L=(rgb@np.array([.3,.59,.11],np.float32))[...,None]; base=np.array(hedef,np.float32)/255; Lb=(base@np.array([.3,.59,.11],np.float32))
    n=np.clip(base*(L/.60)**1.15,0,1); a[...,:3]=(rgb*(1-m)+n*m)*255
    a[:600,1200:1500,:3]=0; # ten maskesi: yalnız eller ve boyun
    mk=np.zeros((1200,600),np.float32); mk[(boy|el)[:1200,:600]&(H[:1200,:600]<27)&(S[:1200,:600]>.25)&(a[:1200,:600,3]>0)]=255
    mk=cv2.resize(cv2.GaussianBlur(mk,(0,0),1.2),(300,600),interpolation=cv2.INTER_AREA); a[:600,1200:1500,:3]=mk[...,None]; a[:600,1200:1500,3]=255
    kaydet(a,D+'giy/%s.webp'%yeni)
haki('t_e25a','t_e25d',(98,92,60))
k=json.load(open(D+'katman.json'))
for u in k['urun']:
    if u['id']=='e25': u['k']=u['k'][:3]+['t_e25d']
json.dump(k,open(D+'katman.json','w'))

# kasket: 900x1800 karakter uzayında gölgeli yün şapka
def kasket(ad,renk):
    o=3; w,h=260,190; ox,oy=319,72   # yerleşim (900'lük uzay)
    Y,X=np.mgrid[0:h*o,0:w*o].astype(np.float32); X=X/o+ox; Y=Y/o+oy; cx=449.
    x=(X-cx); 
    # tepe: önü siperliğe yatan yassı gövde
    ust=92+ (np.abs(x)/93)**2.4*62; alt=178-(np.abs(x)/93)**2*10
    ic=(np.abs(x)<93)&(Y>ust)&(Y<alt); v=np.clip((Y-ust)/(alt-ust+1e-3),0,1); u=np.clip(x/93,-1,1)
    z=np.sqrt(np.clip(1-np.abs(u)**2.6,0,1))*(np.sin(np.clip(v,0,1)*np.pi*.60+.55))
    z+= .035*np.sin(u*9+v*2)*np.exp(-((v-.85)/.22)**2)   # siperlik üstü kıvrımı
    z=cv2.GaussianBlur(z.astype(np.float32),(0,0),5)
    gx=cv2.Sobel(z,cv2.CV_32F,1,0,ksize=5)/18*o*9; gy=cv2.Sobel(z,cv2.CV_32F,0,1,ksize=5)/18*o*9
    n=np.dstack([-gx,-gy,np.ones_like(z)]); n/=np.linalg.norm(n,axis=2,keepdims=True); l=np.array([-.42,-.62,.66]); l/=np.linalg.norm(l)
    p=np.clip((n*l).sum(2),0,1); r2=np.array([.8,-.2,.35]); r2/=np.linalg.norm(r2); q=np.clip((n*r2).sum(2),0,1)**3
    rng=np.random.default_rng(3); g=cv2.GaussianBlur(rng.normal(0,1,X.shape).astype(np.float32),(0,0),1.1)*1.6+cv2.GaussianBlur(rng.normal(0,1,X.shape).astype(np.float32),(0,0),3)*1.6
    bal=np.sin((X*1.0+np.abs(((Y*1.0)%9)-4.5)*1.5)*1.9)  # balıksırtı
    R=np.array(renk,np.float32); isik=(.20+.92*p+.22*q)*(1+.05*g+.055*bal)
    rgb=R[None,None]*isik[...,None]
    im=np.zeros(X.shape+(4,),np.float32); im[...,:3]=rgb; im[...,3]=ic*255
    # siperlik
    s_ust=172-(np.abs(x)/80)**2*7; s_alt=193-(np.abs(x)/80)**2.2*25; sp=(np.abs(x)<80)&(Y>=s_ust)&(Y<s_alt)
    vv=np.clip((Y-s_ust)/(s_alt-s_ust+1e-3),0,1); si=(.50+.42*np.sin(vv*2.3)-.18*(x/80)*1-.35*(vv>.88))*(1+.05*g+.05*bal)
    si*=np.clip((vv)/.18,.45,1); c=R[None,None]*si[...,None]
    im[sp,:3]=c[sp]; im[sp,3]=255
    # alın gölgesi
    gl=np.zeros_like(im); go=(np.abs(x)<74)&(Y>180)&(Y<211-(np.abs(x)/74)**2*16); ga=cv2.GaussianBlur((go*120).astype(np.float32),(0,0),5*o/2); gl[...,3]=ga
    A=im[...,3:]/255; son=np.zeros_like(im); son[...,:3]=im[...,:3]; son[...,3]=np.maximum(im[...,3],0); 
    al=A+(gl[...,3:]/255)*(1-A); son[...,:3]=np.where(al>0,(im[...,:3]*A)/np.maximum(al,1e-4),0); son[...,3]=(al*255)[...,0]
    son=cv2.resize(son,(w*2,h*2),interpolation=cv2.INTER_AREA); kaydet(son,'krk/giy/'+ad+'.webp')
kasket('kasket_haki',(150,140,98)); kasket('kasket_gri',(140,140,146)); kasket('kasket_kahve',(142,104,72))

# parti bayrağı: Türk bayrağı direğinin aynadaki eşi, ay yıldız silinip parti rengine çekilir
def parti_bayrak(renk):
    a=ac('krk/oda/bayrak_turk.webp'); rgb=a[...,:3]; al=a[...,3]
    r,g,b=rgb[...,0],rgb[...,1],rgb[...,2]; hh,ww=al.shape; Yy,Xx=np.mgrid[0:hh,0:ww]
    bez=(Xx>712)&(Xx<912)&(Yy>120)&(Yy<745)&(al>120); kir=bez&(r>90)&(r-np.maximum(g,b)>45)
    dolu=cv2.morphologyEx(kir.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((95,95)))>0; dolu&=bez&(r>70)
    ay=dolu&~(cv2.erode(kir.astype(np.uint8),np.ones((3,3)))>0)&(cv2.erode(dolu.astype(np.uint8),np.ones((9,9)))>0)
    ay=cv2.dilate(ay.astype(np.uint8),np.ones((5,5)))
    t=cv2.inpaint(np.clip(rgb,0,255).astype(np.uint8),ay,7,cv2.INPAINT_TELEA).astype(np.float32)
    v=(t[...,0]/225)[...,None]; parl=np.clip((np.minimum(t[...,1],t[...,2])-55)/200,0,.6)[...,None]
    n=np.array(renk,np.float32)*v*(1-parl)+255*parl; m=cv2.GaussianBlur(dolu.astype(np.float32),(0,0),.8)[...,None]
    a[...,:3]=rgb*(1-m)+n*m; kaydet(a[:,::-1],'krk/oda/bayrak_parti.webp')
parti_bayrak((205,28,34))
