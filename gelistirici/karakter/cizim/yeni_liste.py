# ---- rozet/kart geometrisi ve baski temizligi
SIL={'Medical_Male_03':[(.275,.955,.34,1.0),(.415,.93,.465,.955),(.645,.955,.745,1.0)],'Medical_Female_02':[(.52,-.01,.68,.075)]}
_pa=TB.parcaayir
def _parcaayir(ad):
    m,lt,t=_pa(ad)
    if ad in SIL:
        uv=m['uv'][lt].mean(1); y=1-uv[:,1]; t=t.copy()
        for x0,y0,x1,y1 in SIL[ad]: t[(uv[:,0]%1>x0)&(uv[:,0]%1<x1)&(y>y0)&(y<y1)]=-1
    return m,lt,t
TB.parcaayir=_parcaayir
def bolge(b): x0,y0,x1,y1=[int(q*2048) for q in b]; m=np.zeros((2048,2048),np.float32); m[y0:y1,x0:x1]=1; return cv2.GaussianBlur(m,(0,0),8)[...,None]
def duzle(b,k=31):
    """baskiyi sil: bolgenin kenarindaki kumas rengi + yumusak golge"""
    M=bolge(b); x0,y0,x1,y1=[int(q*2048) for q in b]
    def f(a):
        kn=np.concatenate([a[y0-30:y0-6,x0:x1].reshape(-1,3),a[y1+6:y1+30,x0:x1].reshape(-1,3)]); c=np.median(kn,0); r=np.random.RandomState(1); n=cv2.GaussianBlur(r.randn(2048,2048).astype(np.float32),(0,0),40); n/=n.std(); g=cv2.GaussianBlur(r.randn(2048,2048).astype(np.float32),(0,0),1.); g/=g.std(); return a*(1-M)+np.clip(c*(1+.05*n+.02*g)[...,None],0,255)*M
    return f
def disinda(b,f):
    m=np.zeros((2048,2048,1),np.float32)
    for x0,y0,x1,y1 in b: m[int(y0*2048):int(y1*2048),int(x0*2048):int(x1*2048)]=1
    return lambda a:a*m+f(a)*(1-m)
def kumas(h,esik=95,doy=60,us=.42,gec=4):
    """koyu kumasi acik/orta bir renge cek: kivrim kontrasti yumusar"""
    h=np.array(h,np.float32)
    def f(a):
        L=a@W4; s=a.max(-1)-a.min(-1); m=np.clip((esik-L)/22,0,1)*np.clip((doy-s)/16,0,1)*(L>gec); m=cv2.GaussianBlur(m.astype(np.float32),(0,0),1.)[...,None]; o=np.median(L[m[...,0]>.6]); t=np.clip(L/o,.15,2.6)[...,None]**us; return np.clip(a*(1-m)+t*h*m,0,255)
    return f
def TT(ad,av,renk,c,z0=.60): D.U.append((ad,lambda:D.parca_ciz(ad,av,0,renk,c,z0=z0)))
def AA(ad,av,renk,c): D.U.append((ad,lambda:D.parca_ciz(ad,av,1,renk,c)))
def SS_(ad,av,renk,c): D.U.append((ad,lambda:D.parca_ciz(ad,av,2,renk,c)))
B2,B1,BF='Business_Male_02','Business_Male_01','Business_Female_01'
# ---- erkek ust
KV=[(.35,.855,.60,1.01)]; Z2=lambda f:disinda(KV,f)   # kravat kendi renginde kalir
TT('t_e22a',B2,None,'e'); TT('t_e22b',B2,Z2(kumas((62,46,37))),'e'); TT('t_e22c',B2,Z2(kumas((40,48,40))),'e')
TT('t_e23a',B2,Z2(_des(kareli((62,62,66),(98,98,102),(104,62,60)),95,doy=60)),'e'); TT('t_e23b',B2,Z2(_des(kareli((27,34,56),(66,76,104),(98,80,62)),95,doy=60)),'e')
TT('t_e24a',B2,Z2(kumas((190,174,146))),'e'); TT('t_e24b',B2,Z2(kumas((138,144,152))),'e'); TT('t_e24c',B2,Z2(kumas((70,88,112))),'e')
PM=lambda h:ard(duzle((.588,.566,.610,.604)),disinda([(.36,.883,.62,1.01)],beyaz(h,70,42,.9)))
TT('t_e25a','Medical_Male_03',PM((172,130,86)),'e',.40); TT('t_e25b','Medical_Male_03',PM((38,38,42)),'e',.40); TT('t_e25c','Medical_Male_03',PM((34,42,66)),'e',.40)
TE=lambda h:hue(80,178,h,60)
TT('t_e27a','Male_Adult_04',TE((54,56,60)),'e'); TT('t_e27b','Male_Adult_04',ard(TE((206,202,194)),disinda([(.30,.84,.70,1.01)],kumas((104,62,38),75,34,.7))),'e')
MO=lambda h:ard(duzle((.622,.555,.658,.598)),hue(0,9,(20,60,130),90),hue(170,179,(20,60,130),90),hue(95,125,h,90))
TT('t_e28a','Construction_Male_05',MO((36,46,74)),'e'); TT('t_e28b','Construction_Male_05',MO((82,78,56)),'e'); TT('t_e28c','Construction_Male_05',MO((78,28,34)),'e')
TS=lambda h:ard(duzle((.42,.50,.58,.76)),hue(88,125,h,45))
TT('t_e29a','Male_Adult_16',TS((226,226,226)),'e'); TT('t_e29b','Male_Adult_16',TS((40,40,44)),'e'); TT('t_e29c','Male_Adult_16',TS((44,92,80)),'e')
RU=lambda h:ard(duzle((.51,.496,.56,.522)),hue(100,125,h,120))
TT('t_e30a','Male_Adult_17',RU((30,40,70)),'e'); TT('t_e30b','Male_Adult_17',RU((130,34,40)),'e'); TT('t_e30c','Male_Adult_17',RU((34,88,66)),'e')
TT('t_e31a','Male_Adult_07',kumas((74,20,32),100,60,.7),'e'); TT('t_e31b','Male_Adult_07',kumas((20,54,46),100,60,.7),'e')
TT('t_e32a','Male_Adult_02',carp((52,66,104)),'e'); TT('t_e32b','Male_Adult_02',carp((122,42,52)),'e'); TT('t_e32c','Male_Adult_02',carp((78,80,86)),'e')
TT('t_e33a','Business_Male_06',carp((150,184,220)),'e'); TT('t_e33b','Business_Male_06',carp((44,44,50)),'e'); TT('t_e33c','Business_Male_06',carp((226,184,190)),'e')
# ---- erkek alt, ayakkabi
AA('a_e6a','Business_Male_06',_des(kareli((112,112,114),(52,52,56),(96,44,46)),110,doy=70),'e'); AA('a_e6b','Business_Male_06',_des(kareli((44,58,92),(148,162,190),(150,112,70)),110,doy=70),'e')
AA('a_e7a','Business_Male_06',kumas((190,174,146),110,70,gec=-1),'e'); AA('a_e7b','Business_Male_06',kumas((62,46,37),110,70,gec=-1),'e'); AA('a_e7c','Business_Male_06',kumas((138,144,152),110,70,gec=-1),'e'); AA('a_e7d','Business_Male_06',kumas((70,88,112),110,70,gec=-1),'e')
SS_('s_e6a',B1,kumas((46,14,19),110,70,.6,gec=-1),'e'); SS_('s_e6b',B1,kumas((19,25,44),110,70,.6,gec=-1),'e')
SS_('s_e7','Male_Adult_17',None,'e'); SS_('s_e7b','Male_Adult_16',None,'e')
# ---- kadin ust
PK_=lambda h:beyaz(h,70,34,.9)
TT('t_k21a','Medical_Female_02',PK_((182,138,92)),'k',.40); TT('t_k21b','Medical_Female_02',PK_((42,42,46)),'k',.40); TT('t_k21c','Medical_Female_02',PK_((138,34,46)),'k',.40)
TT('t_k22a',BF,_des(kareli((116,114,114),(54,52,54),(122,58,62)),95,doy=60),'k'); TT('t_k22b',BF,_des(kareli((120,92,68),(62,42,30),(196,170,130)),95,doy=60),'k')
TT('t_k23a',BF,kumas((222,208,184)),'k'); TT('t_k23b',BF,kumas((208,152,156)),'k'); TT('t_k23c',BF,kumas((24,70,57),us=.7),'k')
TT('t_k24a','Female_Party_02',None,'k')
TT('t_k25a','Female_Adult_06',cicekli((38,50,84),[(222,150,160),(236,220,206),(196,84,100),(96,130,112)]),'k',.28); TT('t_k25b','Female_Adult_06',cicekli((232,222,206),[(188,84,92),(214,138,120),(120,92,140),(118,140,104)]),'k',.28); TT('t_k25c','Female_Adult_06',cicekli((40,84,70),[(236,206,150),(240,226,212),(214,130,110),(134,166,120)]),'k',.28)
TT('t_k26a','Female_Adult_11',kumas((116,34,48),100,60,.8),'k',.30); TT('t_k26b','Female_Adult_11',kumas((40,54,92),100,60,.8),'k',.30); TT('t_k26c','Female_Adult_11',kumas((36,92,76),100,60,.8),'k',.30)
TT('t_k28a','Female_Adult_07',kumas((34,33,36),100,60,.9),'k'); TT('t_k28b','Female_Adult_07',kumas((112,30,42),100,60,.8),'k')
IP=lambda h:hue(100,150,h,40)
TT('t_k30a','Female_Adult_15',IP((226,212,190)),'k'); TT('t_k30b','Female_Adult_15',IP((124,34,50)),'k'); TT('t_k30c','Female_Adult_15',IP((44,44,50)),'k')
# ---- kadin alt, ayakkabi
WA_=lambda ad,av,r:AA(ad,av,r,'k')
WA_('a_k8a','Pilot_Female_01',kumas((222,208,184),110,70)); WA_('a_k8b','Pilot_Female_01',kumas((112,34,48),110,70,.7)); WA_('a_k8c','Pilot_Female_01',kumas((110,84,64),110,70,.6)); WA_('a_k8d','Pilot_Female_01',_des(kareli((116,114,114),(54,52,54),(122,58,62)),110,doy=70))
WA_('a_k9a','Female_Adult_10',cicekli((38,50,84),[(222,150,160),(236,220,206),(196,84,100),(96,130,112)])); WA_('a_k9b','Female_Adult_10',cicekli((92,34,48),[(236,206,150),(240,226,212),(222,150,150),(134,150,110)])); WA_('a_k9c','Female_Adult_10',cicekli((232,222,206),[(188,84,92),(214,138,120),(120,92,140),(118,140,104)]))
WA_('a_k10a','Female_Adult_10',lambda a:kareli((108,106,106),(54,52,54),(122,58,62),110)(np.clip(a*1.0,0,255)*0+30)*np.clip((a@W4)/max(1,np.median((a@W4)[(a@W4)>4])),.2,1.6)[...,None]**.5); WA_('a_k10b','Female_Adult_10',lambda a:kareli((52,64,96),(128,140,168),(160,120,80),110)(a*0+30)*np.clip((a@W4)/max(1,np.median((a@W4)[(a@W4)>4])),.2,1.6)[...,None]**.5)
SS_('s_k9','Female_Adult_08',None,'k'); SS_('s_k10a','Pilot_Female_01',kumas((60,18,26),130,90,.55,gec=-1),'k'); SS_('s_k10b','Pilot_Female_01',kumas((92,58,34),130,90,.55,gec=-1),'k')
