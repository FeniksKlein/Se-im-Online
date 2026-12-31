from kit import *
import sys
def lata(w,y,z0,z1,m,adim=.12,x0=None,x1=None):
    x0=-w/2 if x0 is None else x0; x1=w/2 if x1 is None else x1; n=int((x1-x0)/adim); [K(x0+adim*(i+.5),y,z0,adim*.55,.04,z1-z0,m,.004) for i in range(n)]
def ledc(x,y,z,w,h): # parti renkli çerçeve ışık
    [K(x,y,q,w,.03,.03,led(),.002) for q in(z,z+h)]; [K(x+a*w/2,y,z,.03,.03,h,led(),.002) for a in(-1,1)]
def ata(x,y,z,w=.7): i=Image.open('/home/claude/oyun/gelistirici/karakter/ata.jpg').convert('RGB'); cerceve(x,y,z,w,w*i.height/i.width,i,'ata')
def gb():
    oda(duvar=M('dk','#241c18',.6),zemin=parke(),pencere=0,isikG=130)
    lata(W,4.56,.0,3.4,ceviz(),.14); K(0,4.5,.0,2.5,.08,3.4,M('panL','#1d2230',.35,0,.3),.01); ledc(0,4.44,.06,2.5,3.26); ata(0,4.44,1.62,.82)
    for a in(-1,1): raf(a*2.03,4.35,.12,1.35,2.9,5,cevizY(),.3,.78,3+a); serit(a*2.03,4.18,3.06,1.3,.03,14)
    K(0,2.2,0,4.3,2.7,.012,halP(),0); K(0,2.55,0,2.25,.85,.05,siyah(),.01); K(0,2.12,.05,2.15,.06,.66,cevizY(),.012); [K(a*1.0,2.55,.05,.1,.8,.66,cevizY(),.012) for a in(-1,1)]; K(0,2.52,.71,2.4,1.0,.05,cevizY(),.015); K(0,2.085,.2,1.5,.012,.36,pirinc(),.003); K(0,2.078,.215,1.46,.012,.33,cevizY(),.003)
    makamK(0,3.35,deri('#3b1d14')); K(0,2.45,.76,.62,.42,.006,deri('#20160f'),.002); K(0,2.45,.767,.3,.4,.004,beyaz(.8),.001); dizust(.72,2.62,.76,-.4,'grafik'); T(-.85,2.55,.76,[(.09,0),(.09,.02),(.012,.03),(.012,.3)],pirinc()); T(-.85,2.55,1.05,[(.2,0),(.11,.17)],M('abj','#ffe3b0',.6,em=2.2)); K(-.45,2.2,.76,.34,.05,.07,pirinc(),.004)
    bayrak(-1.32,3.6,'tr',2.3); bayrak(1.0,3.6,'p',2.3)
    for a in(-1,1): tekli(a*1.35,1.15,deri('#6b3a22'),-a*pi/2*.86+pi*0)
    sehpa(0,1.05,.38,mermerK()); fincan(-.12,1.0,.4); fincan(.12,1.12,.4); bitki(-2.4,.75,1.7); bitki(2.4,3.2,1.5); lamba(-2.35,2.7,2.35,.6,.2) if 0 else None; spot((0,2.8,3.3),(0,4.4,2.),90,ac=60); cek('gb')
def basin():
    oda(duvar=M('dn','#171c2c',.7),zemin=M('halk','#2a3040',.95,doku=('#343b4e',(50,50,50),.4,.3)),tavan=siyah(.8),isikG=170)
    K(0,4.45,.25,4.7,.08,2.9,P(.55),.01); ledc(0,4.4,.25,4.7,2.9); K(0,3.7,0,5.0,1.7,.16,cevizY(),.015); serit(0,2.84,.03,5.0,.02,8); 
    kursu(-1.0,3.45); K(1.05,3.5,.16,1.9,.6,.7,ceviz(),.012); K(1.05,3.45,.86,2.05,.72,.05,cevizY(),.012); K(1.05,3.19,.35,1.5,.01,.3,P(.5),.003); [koltukO(1.05+a*.48,4.05,0,siyah(.6),.6) for a in(-1,1)]
    for a in(-1,1): boru([(1.05+a*.45,3.4,.91),(1.05+a*.45,3.4,1.05),(1.05+a*.45,3.52,1.16)],.007,siyah()); S(1.05+a*.45,3.53,1.17,.022,siyah()); C(1.05+a*.75,3.35,.91,.03,.13,cam())
    for j,y in enumerate((2.0,1.2,.4)):
        for i in range(8): 
            if abs(i-3.5)>.9: sandalye(-2.28+i*.65,y,P(.8) if 0 else siyah(.6),pi)
    for x,rt in((-.0,0),): 
        for k in range(3): a=k*2*pi/3+.5; boru([(x,1.35,1.2),(x+.42*math.cos(a),1.35+.42*math.sin(a),0)],.014,siyah())
        K(x,1.35,1.25,.2,.42,.22,siyah(.35),.02); C(x,1.56,1.36,.075,.18,siyah(.2),rot=(-pi/2,0,0)); K(x+.17,1.22,1.4,.02,.16,.11,M('kek',p=.2,em=1.2,img=ekran('tasarim')),.002); S(x-.06,1.14,1.42,.014,M('rec','#ff2a2a',em=25))
    bayrak(-2.45,3.9,'tr',2.2); bayrak(1.98,4.1,'p',2.15) 
    for a in(-1,0,1): C(a*1.7,2.4,3.1,.08,.2,siyah(.3)); spot((a*1.7,2.4,3.1),(a*1.2,4.1,1.3),170,'#fff1dc',44)
    cek('basin')
def lokal():
    oda(duvar=M('yk','#2f4a3e',.75),yan=M('tug','#8a4f38',.85,doku=('#a96a4c',(5,5,14),.4,.3)),zemin=parke(),pencere=0,isikG=120,renk='#ffd9a4')
    lata(W,4.54,0,1.15,mese(),.11); K(0,4.5,1.15,W,.1,.05,meseY(),.006); K(-1.35,3.95,0,2.7,.55,1.05,ceviz(),.01); K(-1.35,3.92,1.05,2.85,.66,.05,mermer(),.01); serit(-1.35,3.655,.98,2.6,.02,8); [K(-1.35,4.45,1.55+k*.45,2.5,.24,.03,cevizY(),.004) for k in range(3)]; serit(-1.35,4.32,2.92,2.5,.02,14)
    r=random.Random(2)
    for k in range(3):
        for i in range(14): x=-2.5+i*.17; (T(x,4.42,1.58+k*.45,[(.03,0),(.045,.02),(.028,.05),(.05,.11),(.044,.11)],cam() if 0 else beyaz(.25)) if (i+k)%3 else T(x,4.42,1.58+k*.45,[(.045,0),(.045,.2),(.015,.25),(.015,.3)],M('sis%d'%(i%3),['#23402b','#6b2a14','#c79a3a'][i%3],.15,0,.6)))
    for q in(-2.2,-1.85): T(q,3.95,1.1,[(.13,0),(.16,.1),(.13,.32),(.06,.38),(.09,.42),(.1,.52),(.05,.56)],pirinc())
    C(-1.35,3.95,1.1,.16,.28,krom()); 
    for k,q in enumerate((-.75,-.45,-.15)): fincan(q,3.8,1.1)
    im=Image.new('RGB',(900,560),'#16201b'); d=ImageDraw.Draw(im); [d.text((60,50+k*78),t,font=fnt(50,'SemiBold'),fill='#f4ead2') for k,t in enumerate(('Çay','Türk kahvesi','Salep','Gözleme','Mercimek çorbası'))]; [d.line((560,86+k*78,830,86+k*78),fill='#7d8a80',width=4) for k in range(5)]; cerceve(1.55,4.5,1.6,1.5,.93,im,'menu',siyah(.4)); lamba(1.55,4.1,2.85,.5,.1)
    for x,y,b in((-1.5,1.9,.5),(1.5,2.75,.5),(1.35,.95,.55)):
        C(x,y,.71,b,.035,meseY(),n=60); C(x,y,.03,.04,.68,siyah()); C(x,y,0,.26,.03,siyah()); lamba(x,y,2.15,.6,.19); [fincan(x+.24*math.cos(a),y+.24*math.sin(a),.745) for a in(.4,2.2,4.3)]; spot((x,y,2.12),(x,y,0),45,ac=95)
        for k in range(4): a=k*pi/2+.5; sandalye(x+.85*math.cos(a),y+.85*math.sin(a),P(.8) if k%2 else deri('#5b3320'),a-pi/2)
    K(1.35,.95,.746,.42,.36,.03,ceviz(),.008); K(1.35,.95,.777,.38,.32,.004,mese(),.001)
    tekli(-2.3,1.0,deri('#6b3a22'),-pi/2+pi,1.5); bitki(-2.5,3.0,1.5); bitki(2.45,4.1,1.6); cek('lokal')

GEN=11.4
def karsilama():
    oda(w=GEN,d=5.2,duvar=M('kd','#cfc6b8',.5),yan=mermer(),zemin=mermer(),pencere=0,isikG=125); lata(GEN,5.14,0,3.4,cevizY(),.16,-5.7,-2.0); lata(GEN,5.14,0,3.4,cevizY(),.16,2.0,5.7); K(0,5.1,0,4.0,.1,3.4,P(.5),.01); ledc(0,5.03,.03,4.0,3.3)
    K(0,3.6,0,3.6,.8,1.05,mermerK(),.02); K(0,3.55,1.05,3.8,.95,.05,cevizY(),.012); serit(0,3.16,.1,3.5,.02,10); K(0,3.18,.35,1.5,.02,.45,P(.5),.004); [koltukO(a*.8,4.35,0,siyah(.6),.6) for a in(-1,1)]; [ekranK(a*.8,3.75,1.24,.5,'liste',pi) for a in(-1,1)]; T(0,3.6,1.1,[(.06,0),(.1,.12),(.06,.26)],pirinc()); bitki(1.45,3.6,.1) if 0 else None
    K(0,1.2,0,3.0,2.9,.012,halP(),0)
    for a in(-1,1):
        bayrak(a*2.35,4.4,'tr' if a<0 else 'p',2.4); tekli(a*3.9,1.15,kumas('#39414f'),0 if 0 else pi*0+(-a)*pi/2+pi*0,1.9) ; tekli(a*3.0,3.0,deri('#6b3a22'),0,1.7) if 0 else None; sehpa(a*2.95,1.1,.42,mermer()); fincan(a*2.95,1.05,.4); bitki(a*5.2,4.4,1.9); bitki(a*5.25,.5,1.4)
        K(a*5.0,2.9,0,.9,.35,1.9,siyah(.3),.02); res(a*5.0,2.72,.75,.78,1.05,M('kiosk%d'%a,p=.2,em=1.6,img=ekran('liste',360,480)))
        # turnike / asansör
        K(a*3.75,5.08,0,1.25,.08,2.35,krom(),.01); [K(a*3.75+b*.29,5.03,.02,.56,.05,2.25,M('ask','#8d939c',.3,1),.004) for b in(-1,1)]; serit(a*3.75,5.02,2.42,1.25,.03,8); ekranK(a*3.75,5.02,2.55,.4,'liste',0,False)
    for k in range(9): a=k*2*pi/9; boru([(.75*math.cos(a),1.9+.75*math.sin(a),3.4),(.75*math.cos(a),1.9+.75*math.sin(a),2.75)],.004,pirinc()); C(.75*math.cos(a),1.9+.75*math.sin(a),2.35+.12*(k%3),.035,.38,sicak(7))
    cek('karsilama',px=1700)
def konferans():
    oda(w=GEN,d=8.5,duvar=M('kn','#20222c',.8),yan=ceviz(),zemin=M('halk2','#2b2f3d',.95,doku=('#363b4c',(50,50,50),.4,.3)),tavan=siyah(.8),isikG=125); [K(a*5.62,.6+k*1.15,0,.12,.55,3.4,cevizY(),.01) for a in(-1,1) for k in range(7)]
    K(0,7.4,0,9.6,2.2,.55,cevizY(),.015); serit(0,6.28,.08,9.6,.02,9); im=Image.new('RGB',(1600,500),'#0d1530'); K(0,8.4,.85,7.6,.06,2.35,P(.45),.01); ledc(0,8.35,.85,7.6,2.35); kursu(-2.6,7.0); 
    for o in bpy.context.scene.objects: pass
    for a in(-1,1): bayrak(a*4.4,7.6,'tr' if a<0 else 'p',2.6)
    K(1.3,7.2,.55,3.0,.65,.72,ceviz(),.012); K(1.3,7.15,1.27,3.15,.75,.05,cevizY(),.012); [koltukO(1.3+a*.75,7.75,0,siyah(.6),1.05) for a in(-1,0,1)]
    kf=M('salon','#f4f2ee',.9,parti=1,sheen=.3)
    for j in range(5):
        y=.5+j*1.05; z=.0
        for i in range(16):
            x=-4.6+i*.6+(.3 if 0 else 0)
            if 7<=i<=8: continue
            K(x,y+.05,.36,.5,.48,.13,kf,.04); K(x,y-.22,.42,.5,.12,.62,kf,.045); [K(x+b*.29,y,.05,.05,.5,.55,siyah(.5),.012) for b in(-1,1)]
    K(0,3.0,0,1.15,6.2,.012,M('yol','#7a1420',.95),0)
    for k in range(7): x=-4.5+k*1.5; C(x,5.0,3.05,.09,.25,siyah(.3)); spot((x,5.0,3.05),(x*.75,7.6,1.),260,'#fff0d8',40)
    [spot((x,2.4,3.35),(x,2.4,0),60,ac=100) for x in(-3.6,-1.2,1.2,3.6)]
    cek('konferans',px=1700,kz=2.05)
def ufuk(w=2600,h=1090):
    r=random.Random(12); i=Image.new('RGB',(w,h)); d=ImageDraw.Draw(i); H=int(h*.60)
    for y in range(h): q=min(1,y/H); d.line((0,y,w,y),fill=(int(16+190*q**3.2),int(26+110*q**2.6),int(74+66*q**1.6)))
    for k in range(3):
        x=0
        while x<w:
            b=r.randint(28,74)-k*4; t=int(H-60+k*62-r.random()**2*(120-k*20)); c=((52,50,84),(30,34,66),(15,19,42))[k]; d.rectangle((x,t,x+b,h),fill=c)
            for yy in range(t+8,h,15):
                for xx in range(x+5,x+b-5,12):
                    if r.random()<(.2,.26,.32)[k]: d.rectangle((xx,yy,xx+4,yy+5),fill=r.choice([(255,206,130),(255,226,170),(235,196,140)]))
            x+=b+r.randint(-3,18)
    return i.filter(ImageFilter.GaussianBlur(2.4))
def teras():
    global GW
    import kit; s=bpy.context.scene; w=GEN; d=6; kit.GW=w; res(0,30,-9.5,62,26,M('gok',em=.8,img=ufuk())); K(0,d/2,-.1,w,d,.1,meseY(),0); [K(0,.1+k*.2,-.0,w,.19,.02,M('deck','#8a5f3c',.5,doku=('#a87850',(1.5,20,1),.1,.3)),.004) for k in range(30)]
    for x in(-5.55,-1.9,1.9,5.55): [K(x,y,0,.12,.12,3.1,siyah(.4),.006) for y in(.25,5.4)]; K(x,2.8,3.1,.12,5.4,.16,siyah(.4),.006)
    [K(0,.2+k*.36,3.24,w,.05,.13,ceviz(),.004) for k in range(16)]; K(0,.2,3.1,w,.12,.18,siyah(.4),.006); K(0,5.85,.05,w,.02,1.05,cam(),.002); K(0,5.85,1.1,w,.06,.04,krom(),.01)
    r=random.Random(4)
    for q in(.6,2.6,4.6):
        P0=[]; n=23
        for i in range(n+1): x=-w/2+w*i/n; z=3.02-.38*abs(math.sin(i/n*pi*3))**.8; P0.append((x,q,z)); S(x,q,z-.06,.042,sicak(26,'#ffd08a'))
        boru(P0,.006,siyah())
    K(4.1,4.9,0,2.5,.6,1.05,cevizY(),.01); K(4.1,4.85,1.05,2.7,.75,.05,mermer(),.01); serit(4.1,4.58,.95,2.4,.02,8); [koltukO(3.3+k*.75,4.2,pi,P(.8),.3) for k in range(3)]
    ek=ekran('harita',1600,760); K(-.2,5.35,1.05,3.1,.1,1.75,siyah(.3),.01); res(-.2,5.29,1.11,2.98,1.63,M('dev',p=.2,em=1.7,img=ek)); [K(-.2+a*1.2,5.35,0,.08,.08,1.1,siyah(),.004) for a in(-1,1)]
    for x,y,rt in((-3.9,3.6,0),(-4.9,1.9,pi/2),(-2.75,1.9,-pi/2)): tekli(x,y,kumas('#d8d0c2'),rt,1.9 if rt==0 else 1.5); 
    sehpa(-3.85,2.0,.5,cevizY(),.36); [fincan(-3.85+a,2.0+b,.36) for a,b in((-.2,.1),(.2,0),(0,-.25))]; K(-3.85,2.2,0,3.3,2.8,.024,halP(),0)
    for x,y in((1.0,2.2),(2.9,2.4),(4.6,1.6)): C(x,y,1.02,.33,.03,mermer(),n=50); C(x,y,.03,.03,1.0,siyah()); C(x,y,0,.24,.03,siyah()); [fincan(x+a,y+b,1.05) for a,b in((-.12,.06),(.14,-.05))]
    bitki(-5.2,.8,1.7); bitki(5.2,.8,1.6); bitki(-5.2,5.2,1.9); bitki(2.1,5.3,1.7); bayrak(-1.75+.1,5.2,'tr',2.5) if 0 else bayrak(-2.15,5.1,'tr',2.6); bayrak(1.5,5.1,'p',2.6)
    isik((0,2.5,3.0),(0,2.5,0),230,'#ffcf96',10,4.5); isik((0,-3,3),(0,3,1),150,'#ffe6cc',6); led(); K(0,5.8,.03,w,.03,.03,led(),.002); K(0,.12,3.08,w,.03,.03,led(),.002); cek('teras',px=1700)
def akademi():
    oda(duvar=M('ak','#e6dfd1',.7),yan=mese(),zemin=parke(),pencere=3,isikG=130); K(0,4.35,1.0,2.9,.07,1.62,siyah(.3),.01); im=Image.new('RGB',(1200,670),'#12264d'); d=ImageDraw.Draw(im); d.text((70,70),'Siyaset Akademisi',font=fnt(84),fill='#fff'); d.text((70,190),'Ders 4 · Bütçe nasıl yapılır?',font=fnt(50,'Medium'),fill='#ffcf7a'); [d.rounded_rectangle((70+k*180,600-h,200+k*180,600),8,fill=c) for k,(h,c) in enumerate(((160,'#5aa2ff'),(230,'#ffb547'),(120,'#46d39a'),(280,'#c77dff')))]; res(0,4.3,1.04,2.82,1.54,M('tahta',p=.2,em=1.35,img=im))
    [K(a*2.2,4.4,0,1.1,.4,2.9,meseY(),.01) for a in()] ; raf(-2.15,4.25,0,1.15,2.95,6,meseY(),.32,.93,5); raf(2.15,4.25,0,1.15,2.95,6,meseY(),.32,.93,6); kursu(1.45,3.7,meseY())
    for j,y in enumerate((2.55,1.45,.35)):
        for i in range(4): x=-1.95+i*1.3; masa(x,y,1.1,.5,beyaz(.4),.74,krom()); sandalye(x,y-.42,P(.7),pi); (dizust(x-.1,y+.02,.74,pi) if (i+j)%2 else K(x,y,.74,.3,.22,.03,M('kitap%d'%i,['#2c5f8a','#a33b2c','#3c7a50','#d9a441'][i],.6),.003))
    for y in(1.2,2.8): serit(0,y,3.36,4.6,.09,9)
    spot((0,3.2,3.3),(0,4.3,1.6),60); cek('akademi')
def genclik():
    oda(duvar=M('gn','#f0ebe2',.8),yan=M('gy','#e7b64a',.8),zemin=M('gz','#c8a077',.4,0,.3,doku=('#dbb78f',(1.2,10,1),.05,.25)),pencere=0,isikG=140)
    P0=['#e8743b','#2f7fb8','#e9b93a','#3aa17e','#b8487c']; r=random.Random(9)
    for k in range(9): x=-2.5+k*.62; h=r.uniform(.8,2.6); K(x,4.57,0,.6,.03,h,M('ren%d'%(k%5),P0[k%5],.8),.0) if k%2==0 else S(x,4.6,h,.42,M('ren%d'%((k+2)%5),P0[(k+2)%5],.8),(1,.05,1))
    im=Image.new('RGB',(1000,420),'#fff'); d=ImageDraw.Draw(im); d.text((60,50),'Söz gençlerin',font=fnt(110,'ExtraBold'),fill='#20305c'); d.text((60,220),'Gençlik ve Kadın Merkezi',font=fnt(62,'SemiBold'),fill='#d2552c'); cerceve(-.9,4.5,1.75,2.3,.97,im,'genc',siyah(.4))
    K(1.75,4.35,0,1.5,.4,.8,meseY(),.01); ekranK(1.75,4.45,1.35,1.5,'liste',0,False,1.4); 
    K(1.5,2.6,.32,1.5,.84,.5,cevizY(),.03); K(1.5,2.6,.8,1.36,.7,.03,M('cim','#2f8a48',.9),.0); [boru([(1.5-.95,2.6+(k-1)*.26,.9),(1.5+.95,2.6+(k-1)*.26,.9)],.009,krom()) or [K(1.5+q*.32,2.6+(k-1)*.26,.835,.05,.03,.12,M('oyc%d'%(k%2),['#c9302c','#2c5fc9'][k%2],.5),.008) for q in(-1,0,1)] for k in range(3)]; [K(1.5+a*.65,2.6+b*.34,0,.07,.07,.34,siyah(),.004) for a in(-1,1) for b in(-1,1)]
    pf=lambda x,y,c: T(x,y,0,[(.18,0),(.44,.12),(.46,.26),(.32,.5),(.14,.68),(.02,.72)],kumas(c),40,aci=80)
    [pf(*q) for q in((-2.05,1.3,'#e8743b'),(-1.05,.75,'#2f7fb8'),(-.35,1.75,'#e9b93a'))]; C(-1.2,1.65,0,1.35,.014,halP(),n=70); C(-1.25,1.6,.02,.3,.3,mese(),n=50); masa(-1.2,3.35,2.0,.8,meseY()); [dizust(-1.2+a*.5,3.3,.74,0 if 0 else .0,'tasarim') for a in(-1,1)]; [sandalye(-1.2+a*.5,3.95,P(.7),0) for a in(-1,1)]; [sandalye(-1.2+a*.5,2.75,P(.7),pi) for a in(-1,1)]
    [lamba(x,3.35,2.2,.5,.2) for x in(-1.8,-.6)]; bitki(2.4,1.0,1.4); bitki(-2.45,4.1,1.5); cek('genclik')
def muze():
    oda(duvar=M('mz','#5c1f28',.8),yan=M('mz','#5c1f28',.8),zemin=parke(),pencere=0,isikG=125); K(0,4.5,2.95,W,.12,.14,pirinc(),.01); K(0,4.52,0,W,.08,.95,ceviz(),.01); K(0,4.5,.95,W,.1,.05,cevizY(),.01)
    def afis(t,a,b,c,s): i=Image.new('RGB',(420,600),a); d=ImageDraw.Draw(i); d.rectangle((0,400,420,600),fill=b); d.ellipse((95,70,325,300),fill=c); [d.rectangle((60,450+k*44,360-k*70,474+k*44),fill='#fff') for k in range(3)]; return i
    ata(0,4.46,1.42,.85); [cerceve(x,4.46,1.5,.72,1.03,afis(*q,k),'af%d'%k) for k,(x,q) in enumerate(((-2.2,('','#e9d9b4','#9c2f2a','#23406b')),(-1.22,('','#23406b','#e8a33a','#e9d9b4')),(1.22,('','#d4572e','#22252e','#f3e6c8')),(2.2,('','#dfe4e2','#2f6b57','#b8402e'))))]
    def vit(x,y,w,ic): K(x,y,0,w,.6,.9,cevizY(),.012); K(x,y,.9,w,.6,.03,kumas('#2a1a1c'),.002); K(x,y,.93,w,.6,.55,cam(),.004); [K(x+a*w/2,y+b*.3,.93,.018,.018,.56,pirinc(),.002) for a in(-1,1) for b in(-1,1)]; K(x,y,1.48,w+.02,.62,.02,pirinc(),.003); ic(x,y); spot((x,y-.6,3.2),(x,y,.95),110,ac=38)
    vit(-1.75,2.2,1.3,lambda x,y:[K(x-.3,y,.94,.34,.26,.05,M('def','#5b2b1c',.6),.006),T(x+.3,y,.93,[(.09,0),(.09,.02),(.03,.06),(.03,.12),(.12,.26),(.1,.26)],pirinc())])
    vit(1.75,2.2,1.3,lambda x,y:[K(x-.25,y,.93,.34,.34,.36,cam(),.004),K(x-.25,y,1.29,.36,.36,.025,pirinc(),.004),K(x+.3,y,.94,.3,.22,.012,beyaz(.8),.001)]); vit(0,3.0,.9,lambda x,y:[T(x,y,.93,[(.14,0),(.14,.04),(.05,.07),(.045,.16),(.17,.34),(.16,.42),(.15,.42)],pirinc())])
    [C(a*.95,1.0,0,.13,.02,pirinc()) or C(a*.95,1.0,.02,.02,.92,pirinc()) or S(a*.95,1.0,.97,.04,pirinc()) for a in(-1,1)]; boru([(-.95,1.0,.88),(-.5,1.0,.66),(.5,1.0,.66),(.95,1.0,.88)],.022,P(.6)); K(0,1.9,0,1.2,5.,.012,halP(),0); [spot((x,3.5,3.3),(x,4.45,1.9),45,ac=36) for x in(-2.2,-1.22,0,1.22,2.2)]; bayrak(-2.55,4.1,'tr',2.1) if 0 else None; cek('muze')
def gby():
    oda(duvar=M('gbd','#d8dade',.7),yan=M('gby_','#3a4a63',.7),zemin=M('hl','#4a5264',.95,doku=('#5a6377',(50,50,50),.4,.3)),pencere=5,isikG=130)
    for k,x in enumerate((-1.85,0,1.85)):
        masa(x,3.0,1.5,.72,meseY()); K(x,2.68,.1,1.4,.02,.6,P(.6),.004); koltukO(x,3.65,0,siyah(.6),.65); ekranK(x+.32,3.05,.9,.55,('liste','grafik','pasta')[k],pi) ; K(x-.42,2.95,.745,.3,.22,.03+.02*k,beyaz(.8),.002); K(x-.05,2.72,.745,.32,.05,.07,pirinc(),.004); T(x-.62,3.2,.745,[(.07,0),(.07,.015),(.01,.02),(.01,.3)],krom()); T(x-.62,3.2,1.04,[(.12,0),(.07,.1)],M('abj','#ffe3b0',.6,em=2.2)); sandalye(x-.35,2.1,siyah(.6),pi); sandalye(x+.35,2.1,siyah(.6),pi)
        if k<2: K(x+.925,3.1,0,.04,1.7,1.9,cam(),.003); K(x+.925,3.1,1.9,.05,1.7,.04,siyah(.3),.003)
    masa(0,.75,3.0,.75,cevizY()); [sandalye(-1.1+k*.73,.2,P(.7),pi) for k in range(4)]; [K(-1.0+k*.7,.8,.74,.21,.29,.008,beyaz(.8),.001) for k in range(4)]; bitki(-2.45,1.2,1.5); bitki(2.45,1.2,1.5); [serit(x,2.6,3.36,.09,3.2,8) for x in(-1.85,0,1.85)]; cek('gby')
def myk():
    oda(duvar=M('mk','#1c2436',.6),yan=cevizY(),zemin=M('hm','#39405a',.95,doku=('#454d69',(50,50,50),.4,.3)),pencere=0,isikG=120); lata(W,4.55,0,3.4,ceviz(),.14); K(0,4.5,.95,2.7,.06,1.7,siyah(.3),.01); res(0,4.45,1.0,2.6,1.6,M('mykt',p=.2,em=1.4,img=ekran('grafik',960,590))); ledc(0,4.44,.88,2.85,1.86)
    n=44; v=[(1.75*math.copysign(abs(math.cos(i/n*2*pi))**.62,math.cos(i/n*2*pi)),1.32*math.copysign(abs(math.sin(i/n*2*pi))**.62,math.sin(i/n*2*pi)),z) for z in(.7,.76) for i in range(n)]; ag(v,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))],cevizY(),(0,2.15,0),bev=.01); K(0,2.15,0,1.9,1.1,.7,ceviz(),.02); K(0,2.15,.762,1.7,.5,.008,P(.6),.002)
    makamK(0,3.75,deri('#3b1d14')); [koltukO(a*2.15,1.45+k*.72,a*pi/2*-1+pi*0,siyah(.55),.62) for a in(-1,1) for k in range(3)] ; [koltukO(-1.1+k*.73,.5,pi,siyah(.55),.6) for k in range(4)]
    for a in(-1,1):
        for k in range(3): K(a*1.4,1.45+k*.72,.762,.24,.3,.008,beyaz(.8),.001); C(a*1.2,1.62+k*.72,.762,.03,.12,cam())
    K(0,2.15,2.55,2.6,.5,.08,siyah(.4),.02); K(0,2.15,2.535,2.4,.36,.02,sicak(7),.002); [boru([(a,2.15,2.6),(a,2.15,3.4)],.006,siyah()) for a in(-1,1)]; bayrak(-2.3,4.0,'tr',2.2); bayrak(1.75,4.0,'p',2.2); cek('myk',kz=1.8)
def secim():
    oda(duvar=M('sc','#12182a',.6),yan=M('sc','#12182a',.6),zemin=M('sz','#1d2234',.4,0,.4),tavan=siyah(.8),isikG=95,renk='#c9dcff'); K(0,4.5,1.0,4.9,.08,2.15,siyah(.3),.01); res(0,4.45,1.05,4.8,2.05,M('dvm',p=.2,em=1.6,img=ekran('harita',1600,690))); ledc(0,4.43,.93,5.02,2.28)
    for a in(-1,1): ekranK(a*2.72,3.3,1.45,1.3,'liste' if a<0 else 'pasta',-a*pi/2,False,1.4); ekranK(a*2.72,1.8,1.45,1.3,'grafik' if a<0 else 'liste',-a*pi/2,False,1.4)
    for j,y in enumerate((2.9,1.35)):
        for a in(-1,1): 
            masa(a*1.4,y,2.3,.75,siyah(.35),.74); K(a*1.4,y+.36,.3,2.3,.02,.44,P(.6),.003)
            for k in(-.55,.55): ekranK(a*1.4+k,y+.15,.9,.62,('liste','grafik','pasta','harita')[(j*2+(k>0)+(a>0))%4],0,True,1.5); K(a*1.4+k,y-.12,.745,.4,.14,.015,siyah(.5),.003); koltukO(a*1.4+k,y-.62,pi,siyah(.6),.6); fincan(a*1.4+k+.36,y-.1,.745)
    C(0,2.1,3.2,.6,.06,siyah(.4),n=60); C(0,2.1,3.18,.55,.02,sicak(5,'#cfe0ff'),n=60); [serit(a*1.7,2.2,3.36,.06,3.6,7,sicak(7,'#cfe0ff')) for a in(-1,1)]; cek('secim',kz=1.8)
def mali():
    oda(duvar=M('ml','#dfe3e0',.7),yan=M('mly','#2d4a42',.7),zemin=mermer(),pencere=0,isikG=135); lata(W,4.55,0,3.4,meseY(),.16,-2.8,.3)
    K(1.75,4.3,.15,1.9,.5,2.7,M('celik','#8b929b',.3,1),.03); C(1.75,4.03,1.5,.82,.12,M('celik2','#aab0b8',.22,1),rot=(pi/2,0,0),n=80); C(1.75,3.92,1.5,.6,.05,krom(),rot=(pi/2,0,0),n=80); [boru([(1.75,3.85,1.5),(1.75+.36*math.cos(a),3.85,1.5+.36*math.sin(a))],.025,pirinc()) for a in(.3,.3+2*pi/5,.3+4*pi/5,.3+6*pi/5,.3+8*pi/5)]; [C(1.75+.71*math.cos(k*pi/6),3.93,1.5+.71*math.sin(k*pi/6),.035,.05,pirinc(),rot=(pi/2,0,0)) for k in range(12)]
    ekranK(-1.25,4.45,1.45,2.0,'para',0,False,1.4); masa(-1.1,2.7,2.3,.85,cevizY()); K(-1.1,2.3,.08,2.2,.02,.62,P(.55),.004); koltukO(-1.1,3.4,0,deri('#5b3320'),.75); ekranK(-.55,2.8,.9,.6,'grafik',pi); [K(-1.75+k*.13,2.65,.745,.09,.26,.32,M('klas%d'%k,['#a33b2c','#2c5f8a','#d9a441','#3c7a50'][k],.6),.005) for k in range(4)]; K(-1.1,2.5,.745,.3,.22,.01,beyaz(.8),.001)
    [sandalye(-1.1+a*.5,1.55,siyah(.6),pi) for a in(-1,1)]; K(1.7,2.3,0,1.3,.6,.75,cevizY(),.01); [C(1.35+k*.2,2.25,.75,.075,.05+.04*(k%3)+.03*k,pirinc(),n=30) for k in range(5)]; raf(-2.6+.0,1.4,0,.1,.1,1,meseY()) if 0 else None; bitki(2.4,1.1,1.5); bitki(-2.4,1.0,1.4); [serit(0,y,3.36,4.6,.09,8) for y in(1.3,3.1)]; spot((1.2,1.2,3.2),(1.75,4.1,1.5),190,'#fff2dc',50); cek('mali')
def hukuk():
    oda(duvar=M('hk','#1f3a33',.6),yan=ceviz(),zemin=parke(),pencere=0,isikG=110); [raf(-2.05+k*1.37,4.35,.0,1.33,3.1,7,cevizY(),.32,.97,20+k) for k in range(4)]; serit(0,4.1,3.2,5.4,.03,14); K(0,2.0,0,3.6,2.6,.012,halP(),0)
    K(0,2.8,.05,2.2,.8,.68,cevizY(),.015); K(0,2.77,.73,2.4,.98,.05,cevizY(),.015); K(0,2.38,.2,1.6,.012,.36,pirinc(),.003); K(0,2.372,.215,1.56,.012,.33,ceviz(),.003); makamK(0,3.6,deri('#2a3d33'))
    x,y,z=.75,2.75,.78; T(x,y,z,[(.11,0),(.11,.02),(.02,.04),(.015,.42)],pirinc()); boru([(x-.24,y,z+.4),(x,y,z+.44),(x+.24,y,z+.4)],.011,pirinc()); [T(x+a*.24,y,z+.17,[(.02,0),(.085,.03),(.09,.035)],pirinc()) or [boru([(x+a*.24,y,z+.4),(x+a*.24+b*.08,y,z+.2)],.003,pirinc()) for b in(-1,1)] for a in(-1,1)]
    C(-.75,2.6,.78,.09,.03,cevizY()); boru([(-.9,2.6,.86),(-.52,2.52,.86)],.014,cevizY()); C(-.84,2.66,.86,.05,.14,cevizY(),rot=(pi/2,0,.2)); K(0,2.68,.78,.32,.24,.05,M('kan','#7a1f22',.5),.004); T(-.45,2.95,.78,[(.08,0),(.08,.02),(.012,.03),(.012,.3)],pirinc()); K(-.45,2.95,1.06,.3,.14,.08,M('bnk','#1d6b4a',.15,0,.6,em=.6),.03)
    for a in(-1,1): tekli(a*1.25,1.2,deri('#5a2a1c'),a*-pi/2*.8+0)
    sehpa(0,1.1,.36,cevizY()); K(0,1.1,.4,.26,.2,.03,beyaz(.8),.002); bitki(-2.45,2.6,1.6); bayrak(2.2,3.7,'tr',2.2); spot((0,1.6,3.3),(0,2.7,.8),70,ac=60); cek('hukuk')
def medya():
    oda(duvar=M('md','#191c26',.7),yan=M('mdy','#2a2f3f',.7),zemin=M('mz_','#22252e',.35,0,.4),tavan=siyah(.8),isikG=120); K(-1.35,4.4,0,2.5,.1,3.0,P(.7),.01); K(-1.35,3.2,0,2.5,2.4,.03,P(.7),.006); ledc(-1.35,4.33,.03,2.5,2.95); C(-1.35,3.3,.03,.03,.7,krom()); C(-1.35,3.3,.7,.19,.06,deri('#222222'),n=40); C(-1.35,3.3,.03,.22,.02,krom())
    for a in(-1,1): x=-1.35+a*1.25; boru([(x,2.1,0),(x,2.1,2.1)],.016,siyah()); K(x,2.1,1.95,.55,.12,.75,siyah(.4),.02,rot=a*-.0+a*.55); ob=res(x+a*-.03,2.02 if 0 else 2.17,1.99,.5,.68,M('sft','#fff3df',.5,em=5),rot=pi+a*.55); spot((x,2.1,2.3),(-1.35,3.6,1.2),45,'#fff1dc',70)
    K(-1.35,1.25,1.25,.2,.4,.2,siyah(.35),.02); C(-1.35,1.42,1.35,.07,.2,siyah(.2),rot=(-pi/2,0,0)); [boru([(-1.35,1.25,1.25),(-1.35+.38*math.cos(k*2*pi/3+.5),1.25+.38*math.sin(k*2*pi/3+.5),0)],.013,siyah()) for k in range(3)]
    masa(1.4,3.4,2.3,.8,siyah(.35)); [ekranK(1.4+a*.58,3.5,.95,.95,t,0,True,1.6) for a,t in((-1,'tasarim'),(1,'grafik'))]; [koltukO(1.4+a*.58,2.75,pi,P(.7),.62) for a in(-1,1)]; [K(1.4+a*.58,3.25,.745,.42,.14,.015,siyah(.5),.003) for a in(-1,1)]; [K(1.4+a*1.02,3.5,.745,.16,.2,.28,siyah(.6),.01) for a in(-1,1)]
    im=Image.new('RGB',(700,300),'#c8102e'); ImageDraw.Draw(im).text((60,72),'YAYINDA',font=fnt(124,'ExtraBold'),fill='#fff'); K(1.4,4.5,2.35,1.3,.08,.56,siyah(.3),.02); res(1.4,4.45,2.38,1.22,.5,M('yay',em=2.6,img=im)); [K(.45+k*.63,4.56,1.55 if 0 else 0,.01,.01,.01,siyah()) for k in range(1)]; masa(1.6,1.2,1.7,.75,cevizY()); im2=ekran('tasarim').crop((180,24,470,336)); [K(1.15+k*.42,1.2,.745,.3,.42,.006,M('bas%d'%k,p=.6,img=im2.rotate(0)),.001) for k in range(3)]; bitki(2.45,4.1,1.4); serit(0,1.2,3.34,4.8,.05,7); cek('medya')
def cagri():
    oda(duvar=M('cg','#d5dbe3',.75),yan=M('cgy','#d5dbe3',.75),zemin=M('ch','#3d4658',.95,doku=('#4b5569',(50,50,50),.4,.3)),pencere=7,isikG=95)
    kf=kumas('#8e9ab0')
    for j,y in enumerate((3.45,2.1,.75)):
        for i in range(4):
            x=-2.03+i*1.35; masa(x,y,1.25,.65,beyaz(.4),.74,krom()); K(x,y+.35,.6,1.28,.05,.72,P(.85),.01); [K(x+a*.66,y+.06,.6,.04,.6,.6,kf,.01) for a in(-1,1)]; ekranK(x,y+.12,.88,.5,('liste','pasta','liste','grafik')[(i+j)%4],0,True,1.5); koltukO(x+(.12 if (i+j)%2 else -.1),y-.5,pi+(.3 if i%2 else -.25),siyah(.6),.55); boru([(x+.42,y-.02,.76),(x+.42,y-.02,1.0)],.008,siyah()); boru([(x+.34,y-.02,.93),(x+.34,y-.02,1.03),(x+.5,y-.02,1.03),(x+.5,y-.02,.93)],.012,siyah()); 
    [serit(x,2.2,3.36,.09,3.8,8) for x in(-1.6,0,1.6)]; bitki(-2.5,4.2,1.7); bitki(2.5,4.2,1.7); cek('cagri',kz=1.95)
def garaj():
    oda(w=GEN,duvar=beton(),yan=beton(),zemin=M('ep','#5b606a',.18,0,.6),tavan=M('gt','#6e7178',.9),isikG=130,renk='#eef3ff'); [K(x,4.5,0,2.2,.06,2.7,M('kapi','#3a3f49',.4,.6),.01) for x in(0,)]; [K(0,4.45,.3+k*.42,2.2,.02,.02,siyah(),0) for k in range(6)]
    [K(a*2.0,4.3,0,.35,.35,3.4,beton(),.02) for a in(-1,1)]; [K(a*2.0,4.1,.0,.37,.02,1.0,M('cizgi','#f2c230',.6),0) for a in(-1,1)]
    g=P(.28); L_=4.4; by=2.75
    def oto(bx,yon):
        K(bx,by,.42,L_,1.55,1.9,g,.12); K(bx,by-.01,1.3,L_-.12,1.57,.72,M('koyucam','#0c1016',.06,0,1),.02); [K(bx-L_/2+.62+k*.78,by-.79,1.3,.05,.02,.72,g,.002) for k in range(5)]; K(bx,by,.34,L_-.1,1.5,.14,siyah(.5),.02); K(bx+.1,by,2.32,2.6,1.2,.06,siyah(.5),.01)
        [boru([(bx-1.15,by+a*.58,2.36),(bx-1.15,by+a*.58,2.9),(bx+1.35,by+a*.58,2.9),(bx+1.35,by+a*.58,2.36)],.018,krom()) for a in(-1,1)]; K(bx+yon*1.75,by,2.35,.5,1.1,.42,siyah(.6),.03); C(bx+yon*1.75,by-.56,2.56,.15,.02,gri(),rot=(pi/2,0,0))
        for x in(bx-1.35,bx+1.4): C(x,by-.68,.42,.42,.16,siyah(.8),rot=(pi/2,0,0),n=50); C(x,by-.8,.42,.24,.06,krom(),rot=(pi/2,0,0),n=40); C(x,by-.7,.42,.47,.1,siyah(.5),rot=(pi/2,0,0),n=50)
        K(bx-yon*(L_/2+.01),by-.5,.75,.05,.3,.14,sicak(16,'#fff4dd'),.01); K(bx-yon*(L_/2-.35),by-.785,1.18,.5,.03,.86,M('koyucam','#0c1016',.06,0,1),.02)
    oto(-3.0,1); oto(3.0,-1)
    for x,y in((-.5,1.2),(.1,1.25),(.7,1.15),(-.2,.75),(.4,.7)): K(x,y,0,.5,.5,.5,mese(),.008); K(x,y-.255,.16,.3,.01,.18,P(.6),.001)
    K(.1,1.2,.5,.5,.5,.5,mese(),.008); [C(-5.35+k*.15,.8+.05*k,0,.02,1.9,mese(),rot=(.12,.05*k,0)) for k in range(4)]; K(5.0,.9,0,1.0,.03,.7,P(.7),.004,rx=.15); [C(x,.6,0,.16,.03,M('duba','#e8591f',.5)) or C(x,.6,.03,.12,.5,M('duba','#e8591f',.5),.03) for x in(-1.5,1.6,-4.6)]
    [serit(x,2.2,3.36,.12,3.9,9,sicak(9,'#f2f6ff')) for x in(-4.2,-1.4,1.4,4.2)]; [K(0,y,.0,11.2,.07,.004,M('cizgi','#f2c230',.6),0) for y in(1.6,3.9)]; cek('garaj',px=1700,kz=1.75)
def arge():
    oda(duvar=M('ar','#eceae4',.8),yan=M('ary','#24465c',.7),zemin=parke(),pencere=0,isikG=140); r=random.Random(3); NT=['#ffd84d','#ff9e7a','#8fd3ff','#a6e39a','#e3b0ff']
    K(-1.2,4.52,.95,2.7,.05,1.75,beyaz(.2),.01); [K(-2.4+i*.29+r.uniform(-.03,.03),4.48,1.1+j*.38+r.uniform(-.04,.04),.2,.006,.2,M('nt%d'%r.randint(0,4),NT[r.randint(0,4)],.8),0) for i in range(9) for j in range(4) if r.random()<.72]; [boru([(-2.2,4.46,1.3),(-1.5,4.46,2.0),(-.6,4.46,1.6),(-.1,4.46,2.4)],.006,M('ip','#d23b2e',.7))]
    ekranK(1.5,4.45,1.3,2.0,'pasta',0,False,1.4); raf(1.5,4.4,0,2.0,1.0,2,meseY(),.32,.9,8); masa(0,2.3,3.4,1.25,meseY()); [sandalye(-1.2+k*.8,3.3,P(.7),0) for k in range(4)]; [sandalye(-1.2+k*.8,1.3,P(.7),pi) for k in range(4)]; [dizust(-1.1+k*1.1,2.55,.74,0 if 0 else .0,('grafik','liste','pasta')[k]) for k in range(3)]; [K(-1.3+k*.6,1.95,.745,.21,.29,.006,beyaz(.8),.001,rot=r.uniform(-.4,.4)) for k in range(5)]
    # il maketi
    K(0,2.2,.745,.9,.5,.02,siyah(.5),.004); [K(-.35+i*.14,2.02+j*.12,.765,.08,.07,r.uniform(.05,.26),beyaz(.6) if r.random()<.7 else P(.6),.003) for i in range(6) for j in range(4)]; [lamba(x,2.3,2.25,.6,.22) for x in(-1.1,0,1.1)]; bitki(-2.45,3.9,1.5); bitki(2.45,1.1,1.5); K(-2.55,1.6,0,.4,1.4,.8,meseY(),.01); cek('arge')
def bos():
    oda(duvar=beton(),yan=beton(),zemin=beton(),tavan=M('bt','#5c5f66',.95),isikG=26,renk='#cfe0ff'); [K(a*2.0,4.3,0,.3,.3,3.4,beton(),.02) for a in(-1,1)]; [K(x,4.52,0,.06,.05,3.3,M('prf','#aeb4bd',.35,1),.003) for x in(-1.4,-.7,0,.7,1.4)]; K(-.35,4.56,.5,1.4,.03,1.6,M('alci','#c9c6be',.9),.002)
    for a in(-1,1): boru([(1.1+a*.28,2.6,0),(1.1+a*.16,3.0,2.1)],.022,pirinc()); 
    [K(1.1,2.65+k*.058,.28+k*.3,.52-.03*k,.08,.03,pirinc(),.003) for k in range(7)]; [K(-1.3+.1*k,2.2+.05*k,.14*k,1.7,.5,.12,mese(),.004,rot=.06*k) for k in range(3)]; [C(-.1+k*.4,1.5,0,.15,.32,M('kova','#e4e6ea',.5),.17) for k in range(2)]; [T(x,1.2+.2*k,0,[(.21,0),(.2,.02),(.05,.42)],M('duba','#e8591f',.5)) for k,x in enumerate((2.1,-2.2))]; boru([(0,2.4,3.4),(0,2.4,2.5)],.008,siyah()); S(0,2.4,2.42,.06,sicak(40)); spot((0,2.4,2.4),(0,2.4,0),160,'#ffcf8f',150); boru([(-2.2,4.4,3.1),(0,4.3,2.95),(2.2,4.4,3.15)],.02,siyah()); cek('bos')
if __name__=='__main__':
    for a in sys.argv[1:]:
        try: bas(); globals()[a]()
        except Exception as e:
            import traceback; traceback.print_exc()
