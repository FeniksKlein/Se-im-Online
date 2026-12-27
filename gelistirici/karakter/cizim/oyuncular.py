"""20 erkek + 20 kadin kadrosu"""
import numpy as np,cv2
SY,KK,KA,KE,KU,SA,KI=(17,13,12),(36,25,19),(54,38,28),(74,50,36),(98,76,54),(150,122,86),(104,50,30)
kah,koy,ela,yes,mav,gri,bal=(88,54,31),(56,34,20),(108,80,42),(86,98,60),(84,116,142),(110,118,122),(128,82,38)
def koyu(hedef,esik=78):
    """koyu kumas piksellerini (ceket) hedef renge cek"""
    h=np.array(hedef,np.float32)
    def f(a):
        L=a@np.array([.3,.59,.11],np.float32); m=np.clip((esik-L)/22,0,1); s=a.max(-1)-a.min(-1); m=m*np.clip((46-s)/16,0,1); t=(L/30.)[...,None]*h; return np.clip(a*(1-m[...,None])+t*m[...,None],0,255)
    return f
def hue(lo,hi,hedef,doy=40,guc=1.):
    """belirli renk araligindaki kumasi hedef renge boya (parlakligi korur)"""
    t=np.array(hedef,np.float32); tl=float(t@np.array([.3,.59,.11]))
    def f(a):
        u=a.astype(np.uint8); H=cv2.cvtColor(u,cv2.COLOR_RGB2HSV); h,s=H[...,0].astype(int),H[...,1]; k=((h>=lo)&(h<=hi)) if lo<=hi else ((h>=lo)|(h<=hi)); m=cv2.GaussianBlur((k&(s>doy)).astype(np.float32),(0,0),1.2)[...,None]; L=(a@np.array([.3,.59,.11],np.float32)); o=np.median(L[m[...,0]>.6]) if (m>.6).any() else 100.; n=np.clip((L/o)[...,None]*t,0,255); return a*(1-m)+n*m
    return f
def ard(*f):
    def g(a):
        for q in f: a=q(a)
        return a
    return g
LAC,KOM,GRI,BOR=koyu((22,30,54)),koyu((34,33,36)),koyu((62,64,70)),koyu((58,22,28))
g=lambda v=.22:{'AK_44_MouthSmileLeft':v*1.25,'AK_45_MouthSmileRight':v*1.25,'AK_19_EyeSquintLeft':.30,'AK_20_EyeSquintRight':.30,'AK_09_EyeBlinkLeft':.07,'AK_10_EyeBlinkRight':.07,'AK_07_CheekSquintLeft':v*.8,'AK_08_CheekSquintRight':v*.8,'AK_27_MouthClose':.08}
E_=[
 dict(ad='e01',isim='Genç, yandan ayrık saç',yas_='genc',yuz='Business_Male_01',goz=ela,sac=('yan',KK),giy=('Business_Male_01',LAC),ifade=g()),
 dict(ad='e02',isim='Orta yaş, geriye taranmış saç, sakal',yas_='orta',yuz='Male_Adult_08',goz=kah,sac=('geri',SY),sakal='kisa',giy=('Business_Male_03',KOM),ifade=g(.2),yontu=dict(cene=.5)),
 dict(ad='e03',isim='İleri yaş, pos bıyık',yas_='ileri',yuz='Male_Adult_03',goz=mav,sac=('seyrek',(96,88,80)),kir=.85,sakal='pos',giy=('Male_Adult_03',None),ifade=g(.15),yas=.35),
 dict(ad='e04',isim='İleri yaş, gözlüklü',yas_='ileri',yuz='Business_Male_07',goz=gri,sac=('seyrek',(84,70,58)),kir=.62,gozluk='metal',giy=('Business_Male_07',None),ifade=g(.2)),
 dict(ad='e05',isim='Orta yaş, kırlaşmış saç',yas_='orta',yuz='Male_Adult_14',goz=yes,sac=('yan',KA),kir=.42,sacek=dict(yon=-1),giy=('Business_Male_02',None),ifade=g(.25)),
 dict(ad='e06',isim='İleri yaş, ak sakallı',yas_='ileri',yuz='Male_Adult_05',temiz=1,goz=kah,sac=('kisa',(80,74,68)),kir=.88,sakal='gur',giy=('Male_Adult_13',None),ifade=g(.2),yas=.3),
 dict(ad='e07',isim='Orta yaş, kel ve gür sakallı',yas_='orta',yuz='Business_Male_04',goz=koy,sac=('',KK),sakal='gur',giy=('Business_Male_04',None),ifade=g(.2),yontu=dict(kas=.5,cene=.4)),
 dict(ad='e08',isim='Genç, modern kesim, kirli sakal',yas_='genc',yuz='Police_Male_07',goz=kah,sac=('modern',SY),sakal='kirli',giy=('Male_Adult_12',None),ifade=g(.25)),
 dict(ad='e09',isim='Genç, kumral, geriye taranmış saç',yas_='genc',yuz='Male_Adult_16',goz=mav,sac=('geri',KU),kasrenk=(84,60,38),giy=('Male_Adult_08',None),ifade=g(.3),yontu=dict(burunen=-.4,cene=.4)),
 dict(ad='e10',isim='Genç, esmer, kısa saç',yas_='genc',yuz='Business_Male_05',goz=koy,sac=('kisa',SY),giy=('Business_Male_05',None),ifade=g(.2)),
 dict(ad='e11',isim='Orta yaş, kıvırcık saç, gözlüklü',yas_='orta',yuz='Male_Adult_20',goz=ela,sac=('kivircik',KK),gozluk='kemik',sakal='kirli',giy=('Male_Adult_02',None),ifade=g(.22),yontu=dict(burunkemer=.7)),
 dict(ad='e12',isim='Orta yaş, klasik bıyık',yas_='orta',yuz='Medical_Male_03',temiz=1,goz=kah,sac=('yan',KK),kir=.16,sakal='biyik',giy=('Male_Adult_07',None),ifade=g(.2)),
 dict(ad='e13',isim='İleri yaş, kır saç ve sakal',yas_='ileri',yuz='Construction_Male_02',goz=kah,sac=('geri',(72,64,58)),kir=.80,sakal='kisa',giy=('Male_Adult_05',None),ifade=g(.18),yontu=dict(burunen=.8,burunkemer=.8,ceneuc=.5,yanak=-.6),yas=.25,ton=(.93,.90,.86)),
 dict(ad='e14',isim='Orta yaş, atletik',yas_='orta',yuz='Police_Male_04',goz=mav,sac=('kisa',KE),kir=.12,giy=('Business_Male_06',None),ifade=g(.25),yontu=dict(cene=.7)),
 dict(ad='e15',isim='Genç, esmer, keçi sakalı',yas_='genc',yuz='Male_Adult_17',goz=koy,sac=('kivircik',SY),sakal='keci',giy=('Male_Adult_20',None),ifade=g(.25)),
 dict(ad='e16',isim='Orta yaş, esmer, kısa sakallı',yas_='orta',yuz='Male_Adult_21',goz=kah,sac=('geri',SY),sakal='kisa',giy=('Business_Male_01',ard(KOM,hue(170,8,(38,70,120),110))),ifade=g(.22),yontu=dict(burunkemer=.5)),
 dict(ad='e17',isim='İleri yaş, gümüş saç, gözlüklü',yas_='ileri',yuz='Pilot_Male_02',temiz=1,goz=mav,sac=('yan',(92,86,80)),kir=.92,sacek=dict(yon=-1),gozluk='kemik',giy=('Business_Male_03',LAC),ifade=g(.22),yas=.45),
 dict(ad='e18',isim='Orta yaş, kızıl kahve saç, sakallı',yas_='orta',yuz='Male_Adult_13',goz=yes,sac=('modern',(84,44,24)),sakal='gur',giy=('Construction_Male_01',None),ifade=g(.22)),
 dict(ad='e19',isim='Genç, sarışın, temiz yüzlü',yas_='genc',yuz='Business_Male_06',goz=mav,sac=('yan',(136,100,60)),kasrenk=(92,66,40),giy=('Business_Male_02',koyu((74,78,86),95)),ifade=g(.28),yontu=dict(burunen=-.3,elmacik=.5)),
 dict(ad='e20',isim='Orta yaş, buğday tenli, bıyıklı',yas_='orta',yuz='Male_Adult_15',temiz=1,goz=koy,sac=('kisa',SY),kir=.20,sakal='biyik',giy=('Business_Male_03',GRI),ifade=g(.2),yontu=dict(yanak=.5)),
]
K_=[
 dict(ad='k01',isim='Genç, uzun dalgalı saç',yas_='genc',yuz='Female_Adult_05',ayna=1,goz=ela,sac=('uzundalga',KA),giy=('Business_Female_04',None),ifade=g(.3)),
 dict(ad='k02',isim='İleri yaş, kır küt saç, gözlüklü',yas_='ileri',yuz='Female_Adult_01',goz=gri,sac=('kut',(74,56,42)),kir=.62,yas=.9,gozluk='metal',giy=('Business_Female_02',None),ifade=g(.3)),
 dict(ad='k03',isim='Genç, başörtülü',yas_='genc',yuz='Female_Adult_11',goz=kah,sac=('',KK),ortu=(.60,.69,.80),giy=('Female_Adult_06',hue(15,35,(48,58,78),25)),ifade=g(.35)),
 dict(ad='k04',isim='Orta yaş, topuz',yas_='orta',yuz='Business_Female_04',goz=kah,sac=('altopuz',KK),yas=.30,giy=('Business_Female_01',None),ifade=g(.28)),
 dict(ad='k05',isim='Genç, düz siyah saç',yas_='genc',yuz='Female_Party_02',ton=(1.0,.99,1.14),goz=koy,sac=('uzun',SY),giy=('Female_Adult_15',None),ifade=g(.3),yontu=dict(dudak=.6)),
 dict(ad='k06',isim='Orta yaş, kızıl omuz hizası saç',yas_='orta',yuz='Female_Adult_04',goz=yes,sac=('omuz',KI),kasrenk=(80,42,24),yas=.25,giy=('Female_Adult_14',None),ifade=g(.3)),
 dict(ad='k07',isim='İleri yaş, gümüş kısa saç',yas_='ileri',yuz='Female_Adult_02',goz=mav,sac=('kisakadin',(92,86,80)),kir=.90,yas=.75,giy=('Female_Adult_09',None),ifade=g(.32)),
 dict(ad='k08',isim='Genç, esmer, kıvırcık saç',yas_='genc',yuz='Business_Female_01',goz=koy,sac=('kivircik',SY),giy=('Female_Adult_05',None),ifade=g(.3)),
 dict(ad='k09',isim='Orta yaş, başörtülü',yas_='orta',yuz='Female_Adult_10',goz=ela,sac=('',KK),ortu=(.92,.86,.76),yas=.35,giy=('Female_Adult_06',hue(15,35,(74,40,44),25)),ifade=g(.3)),
 dict(ad='k10',isim='Genç, sarışın, küt saç',yas_='genc',yuz='Female_Adult_13',goz=mav,sac=('kut',SA),kasrenk=(104,74,46),giy=('Business_Female_03',None),ifade=g(.32),yontu=dict(elmacik=.6)),
 dict(ad='k11',isim='Orta yaş, atkuyruğu',yas_='orta',yuz='Sports_Female_02',ayna=-1,goz=kah,sac=('atkuyrugu',KE),yas=.2,giy=('Female_Adult_07',None),ifade=g(.3)),
 dict(ad='k12',isim='Genç, kumral dalgalı saç',yas_='genc',yuz='Female_Party_01',goz=yes,sac=('uzundalga',KU),kasrenk=(82,58,38),giy=('Female_Adult_02',None),ifade=g(.32),yontu=dict(burunen=-.4,dudak=.4)),
 dict(ad='k13',isim='İleri yaş, başörtülü',yas_='ileri',yuz='Female_Adult_06',goz=kah,sac=('',KK),ortu=(.70,.74,.66),yas=.95,giy=('Female_Adult_06',None),ifade=g(.32),yontu=dict(yanak=.4)),
 dict(ad='k14',isim='Orta yaş, kısa saç, gözlüklü',yas_='orta',yuz='Female_Adult_09',goz=ela,sac=('kisakadin',KK),yas=.35,gozluk='kemik',giy=('Business_Female_04',GRI),ifade=g(.28),yontu=dict(cene=.4)),
 dict(ad='k15',isim='Genç, tepe topuz',yas_='genc',yuz='Female_Adult_17',goz=bal,sac=('topuz',KE),giy=('Female_Adult_01',None),ifade=g(.34),yontu=dict(ceneuc=-.4)),
 dict(ad='k16',isim='Orta yaş, omuz hizası koyu saç',yas_='orta',yuz='Female_Adult_15',goz=kah,sac=('omuz',KK),yas=.30,giy=('Business_Female_02',hue(165,12,(34,46,84),40)),ifade=g(.28),yontu=dict(burunkemer=.4)),
 dict(ad='k17',isim='Genç, düz kestane saç',yas_='genc',yuz='Sports_Female_01',goz=mav,sac=('uzun',KE),giy=('Female_Adult_13',None),ifade=g(.3)),
 dict(ad='k18',isim='İleri yaş, toplu kır saç',yas_='ileri',yuz='Business_Female_02',ruj=(.98,1.04,1.04),ayna=1,aynalt=.46,goz=kah,sac=('altopuz',(84,72,62)),kir=.72,yas=.85,giy=('Business_Female_03',None),ifade=g(.3),yontu=dict(burunen=.4)),
 dict(ad='k19',isim='Genç, zarif, yandan ayrık küt saç',yas_='genc',yuz='Female_Adult_08',goz=gri,sac=('kut',KK),giy=('Female_Adult_11',None),ifade=g(.28),yontu=dict(elmacik=.5,cene=-.4)),
 dict(ad='k20',isim='Orta yaş, buğday tenli, dalgalı saç',yas_='orta',yuz='Female_Adult_14',goz=kah,sac=('uzundalga',SY),yas=.2,giy=('Business_Female_01',BOR),ifade=g(.3),yontu=dict(dudak=.5,burunen=.3)),
]
for i,q in enumerate(E_): q['c']='e'; q['donus']=.24 if i%3 else -.22
for q in K_: q['yontu']=dict(k01=dict(dudak=.3,kafaen=-.3),k02=dict(burunkemer=.5,yanak=-.3),k03=dict(elmacik=.4,burunen=-.2),k04=dict(cene=.5,burunen=.35,kafaen=.4,dudak=.3),k05=dict(dudak=.8,elmacik=.6,cene=-.4,burunen=-.4),k06=dict(kafaen=-.6,ceneuc=.4,burunboy=.4),k07=dict(burunboy=.5,cene=-.3),k08=dict(dudak=.7,burunen=.6),k09=dict(burunkemer=.6,elmacik=.5),k10=dict(elmacik=.7,kafaen=.5,ceneuc=-.4,burunen=-.3),k11=dict(kafaen=.7,yanak=.5,burunen=.3,ceneuc=-.3),k12=dict(burunen=-.6,dudak=.5,cene=-.6,ceneuc=-.3),k13=dict(yanak=.4,burunen=.5),k14=dict(cene=.7,burunkemer=.5,kafaen=-.2),k15=dict(ceneuc=-.6,cene=-.5,burunen=-.5,burunboy=-.4,dudak=.3),k16=dict(burunkemer=.8,burunboy=.4,kafaen=-.5),k17=dict(kafaen=-.8,elmacik=.7,ceneuc=.4,burunen=-.3),k18=dict(burunen=.7,yanak=.6,kafaen=.4),k19=dict(elmacik=.8,cene=-.7,dudak=.4,burunen=-.4,ceneuc=.2),k20=dict(dudak=.6,burunen=.4,burunkemer=.6,cene=.3))[q['ad']]
for i,q in enumerate(K_): q['ifade']={k:(v*1.35 if 'Smile' in k or 'Cheek' in k else (.10 if 'Close' in k else v)) for k,v in q['ifade'].items()}; q['c']='k'; q['donus']=.24 if i%3!=1 else -.22
HEP=[q for a in zip(E_,K_) for q in a]
if __name__=='__main__':
    import sys,os,traceback
    from kadro import cek
    kal,sec=sys.argv[1],sys.argv[2:]; yer={'on':'/tmp/on/','son':'/home/claude/kisi/son/'}[kal]; os.makedirs(yer,exist_ok=True)
    for q in HEP:
        if sec and q['ad'] not in sec: continue
        if not sec and os.path.exists(yer+q['ad']+'.png'): continue
        d=q['donus']
        try:
            if kal=='on': cek(q,yer+q['ad'],w=560,h=700,sp=12,kucult=1.,yak=.82,donus=d)
            else: cek(q,yer+q['ad'],w=896,h=1120,sp=30,kucult=1.4,yak=.82,donus=d)
        except Exception: print('HATA',q['ad']); traceback.print_exc()
