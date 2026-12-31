"""Makam odaları (31.12.2026): bakanlar, vali, belediye başkanı, il başkanı, Meclis, yüksek kurumlar. python3 odalar.py [ad ..]   HAM=çıktı SP=örnek OL=ölçek
Kabuk, kamera ve ağır eşya ../kulliye/odalar.py'den gelir (kamera www/kulliye.js KAM ile aynı). Her oda bir TEMA satırıdır: renk, ahşap, iki yan niş, masa üstü, ön köşe.
Çıktı: <ad>.png, <ad>_on_m.png (öne gelen eşya maskesi), il başkanında ayrıca <ad>_p_m.png (parti renginin geleceği yüzeyler; rengi telefon verir).
Resmî arma, kurum logosu, fors ya da gerçek kişi çizilmez; tek istisna oyunda zaten bulunan Atatürk portresidir."""
import sys,os,importlib.util as U
BU=os.path.dirname(os.path.abspath(__file__)); _s=U.spec_from_file_location('klyoda',os.path.join(BU,'../kulliye/odalar.py')); k=U.module_from_spec(_s); _s.loader.exec_module(k)
globals().update({a:b for a,b in vars(k).items() if not a.startswith('__')}); import kit,json
HAM=k.HAM; EN=1200; BOY,KAY=1500,.085
fil=lambda: M('fildisiD','#e6dcc9',.6)
AH={'ceviz':('#3a1f12','#6b4026'),'mese':('#a9794a','#cfa06a'),'acik':('#8a5c34','#b48352'),'maun':('#3c120b','#742c18'),'beyaz':('#e4ded2','#efeae0'),'gri':('#59616c','#6d7580'),'abanoz':('#1d1613','#33261f')}
def ahsap(a,y=0): c,d=AH[a]; return M('ah%s%d'%(a,y),c,.36,0,.4,doku=(d,(12,1.2,1.2) if y else (1.2,1.2,13),.04,.24))
# ================================================================ resimler
def Im(w,h,c): i=Image.new('RGB',(w,h),c); return i,ImageDraw.Draw(i)
def yz(d,x,y,t,b,c,k_='Bold',a='lm'): d.text((x,y),t,font=ImageFont.truetype(F+k_+'.otf',b),fill=c,anchor=a)
def iDunya(zem='#14264a',kara=('#c9a355','#b98f43','#d9b86c')):
    i,d=Im(1500,1060,zem); L=json.load(open(BU+'/dunya.json')); r=random.Random(2); f=lambda x,y:(750+x*4.05,560-y*5.0)
    for q in range(-150,181,30): d.line((*f(q,-60),*f(q,84)),fill='#24406e',width=2)
    for q in range(-60,91,30): d.line((*f(-180,q),*f(180,q)),fill='#24406e',width=2)
    for q in L: d.polygon([f(*p) for p in q],fill=r.choice(kara),outline=zem)
    a=f(33,39)
    for q in((-74,41),(0,51),(37,56),(116,40),(140,36),(3,49),(-47,-16),(51,25),(28,-26)): b=f(*q); m=((a[0]+b[0])/2,min(a[1],b[1])-60); d.line([((1-t)**2*a[0]+2*t*(1-t)*m[0]+t*t*b[0],(1-t)**2*a[1]+2*t*(1-t)*m[1]+t*t*b[1]) for t in [z/20 for z in range(21)]],fill='#ff6b5e',width=4); d.ellipse((b[0]-8,b[1]-8,b[0]+8,b[1]+8),fill='#fff3dc')
    d.ellipse((a[0]-13,a[1]-13,a[0]+13,a[1]+13),fill='#e30a17',outline='#fff',width=4); return i
def dikey(i,w=900,h=1500,zem='#101a30'):
    o=Image.new('RGB',(w,h),zem); s=w*.94/i.width; j=i.resize((int(i.width*s),int(i.height*s)),Image.LANCZOS); return o,j
def iTurkiye(isikli=True,b='81 İL'):
    o,d=Im(1000,1300,'#0b1630'); t=turkiye(1000,520,'#0b1630',('#1f4a8a','#27579d','#1a3f78','#2f66b4') if isikli else ('#d9b25b','#c99c44','#e6c67c')); o.paste(t,(0,150)); r=random.Random(3); yz(d,60,90,b,60,'#eaf0ff')
    for q in range(46): x,y=r.randint(110,890),r.randint(290,540); d.ellipse((x-5,y-5,x+5,y+5),fill=r.choice(['#ffcf6b','#ffcf6b','#5de0a0','#ff7466']))
    for q in range(6): y=740+q*88; d.rounded_rectangle((60,y,940,y+66),12,fill='#142449'); d.ellipse((82,y+18,112,y+48),fill=['#5de0a0','#ffcf6b','#5de0a0','#ff7466','#5de0a0','#ffcf6b'][q]); d.rectangle((140,y+26,140+r.randint(220,480),y+40),fill='#9fb2dd'); d.rectangle((790,y+26,900,y+40),fill='#5b7cf0')
    return o
def iGrafik(b='BÜTÇE',c='#46d39a',c2='#ffb547'):
    i,d=Im(1000,1300,'#0b1630'); r=random.Random(7); yz(d,60,90,b,60,'#eaf0ff'); d.line((60,560,940,560),fill='#31456f',width=4)
    p=[(90+q*91,520-(40+q*30+r.randint(-34,34))) for q in range(10)]; [d.rounded_rectangle((x-26,y+40,x+26,558),6,fill='#23417e') for x,y in p]; d.line(p,fill=c,width=12); [d.ellipse((x-12,y-12,x+12,y+12),fill='#fff') for x,y in p]
    t=-90
    for z,a in((c,130),(c2,95),('#5aa2ff',75),('#ff7a6a',60)): d.pieslice((70,660,470,1060),t,t+a,fill=z); t+=a
    d.ellipse((175,765,365,955),fill='#0b1630')
    for q in range(5): y=680+q*78; d.rectangle((540,y,580,y+40),fill=[c,c2,'#5aa2ff','#ff7a6a','#8a93b5'][q]); d.rectangle((610,y+12,610+r.randint(120,300),y+28),fill='#aebce0')
    for q in range(3): y=1120+q*56; d.rectangle((60,y,60+r.randint(400,850),y+20),fill='#22396b')
    return i
def iTahta():
    i,d=Im(1000,1300,'#1d3b30'); c='#e9efe6'; f=lambda b:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',b)
    d.text((80,80),'a² + b² = c²',font=f(86),fill=c); d.polygon([(120,560),(120,270),(500,560)],outline=c,width=8); d.rectangle((120,520,160,560),outline=c,width=6); d.ellipse((610,250,900,540),outline='#ffd97a',width=8); d.line((755,395,900,395),fill='#ffd97a',width=8); d.text((800,340),'r',font=f(48),fill='#ffd97a')
    d.text((80,650),'A B C Ç D E',font=f(84),fill='#ffb3a8'); d.text((80,790),'F G Ğ H I İ',font=f(84),fill=c); d.line([(80+q*8,1090-90*math.sin(q/13)) for q in range(105)],fill='#8fd3ff',width=8); d.line((80,1090,920,1090),fill=c,width=4); d.text((640,1190),'E = mc²',font=f(56),fill=c)
    a=np.asarray(i,np.float32); a+=np.random.RandomState(2).randn(1300,1000,1)*5; return Image.fromarray(a.clip(0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
def iNabiz():
    i,d=Im(1000,1300,'#e9f6f5'); x,y=500,420
    d.polygon([(x+17*13*math.sin(t)**3*1.25,y-13*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))*1.25) for t in[q*2*pi/200 for q in range(200)]],fill='#19a99a')
    d.line([(150,440),(370,440),(410,340),(470,560),(530,280),(580,500),(610,440),(850,440)],fill='#fff',width=20,joint='curve'); yz(d,500,820,'Önce sağlık',92,'#0f5d57',a='mm')
    for q in range(3): X=130+q*260; d.rounded_rectangle((X,930,X+220,1150),26,fill='#fff'); d.rounded_rectangle((X+30,1090,X+190,1110),8,fill='#bfe3df'); d.ellipse((X+65,960,X+155,1050),fill=['#19a99a','#ff8f7a','#4d8fe0'][q])
    return i
def iYol():
    i,d=Im(1000,1300,'#eef0ea'); t=turkiye(1000,560,'#eef0ea',('#cfd8c8','#c5d0bd','#d8dfd0')); i.paste(t,(0,120)); yz(d,60,80,'Ulaşım Ağı',64,'#26313c')
    n=[(130,330),(230,420),(360,360),(470,430),(590,350),(700,430),(840,390)]; d.line(n,fill='#d8402f',width=11,joint='curve'); d.line([(230,300),(360,360),(400,540),(560,560),(700,430)],fill='#2f6fd0',width=9,joint='curve'); d.line([(160,520),(300,560),(470,430),(560,270),(820,310)],fill='#e0a021',width=9,joint='curve')
    [d.ellipse((x-13,y-13,x+13,y+13),fill='#fff',outline='#26313c',width=5) for x,y in n]
    d.rectangle((0,1130,1000,1300),fill='#5c93b8'); d.rectangle((0,1040,1000,1062),fill='#4a5560')
    for x in(260,740): d.rectangle((x-13,740,x+13,1180),fill='#b8342b')
    for a,b in((260,740),(-220,260),(740,1220)): d.line([(a+(b-a)*q/30,760+250*(1-(2*q/30-1)**2)) for q in range(31)],fill='#b8342b',width=9); [d.line((a+(b-a)*q/12,760+250*(1-(2*q/12-1)**2),a+(b-a)*q/12,1040),fill='#b8342b',width=3) for q in range(1,12)]
    return i
def gok(d,w,h,a,b): [d.line((0,y,w,y),fill=tuple(int(a[q]+(b[q]-a[q])*y/h) for q in range(3))) for y in range(h)]
def iBalon():
    i,d=Im(1000,1300,'#fff'); gok(d,1000,1300,(88,132,196),(250,200,150)); r=random.Random(4)
    for x,y,b,c in((300,330,130,'#d8402f'),(690,230,95,'#e8b23a'),(800,560,70,'#2f7fd0'),(520,600,60,'#2c9a76'),(150,640,48,'#a14ac0')):
        for q in range(6): a=1-q/6; d.ellipse((x-b*a,y-b*1.06,x+b*a,y+b*1.06),fill=c if q%2==0 else '#fff3dc')
        d.polygon([(x-b*.7,y+b*.76),(x+b*.7,y+b*.76),(x+b*.18,y+b*1.5),(x-b*.18,y+b*1.5)],fill=c); d.rectangle((x-b*.16,y+b*1.62,x+b*.16,y+b*1.86),fill='#6b4026')
    for kat,c in((850,'#d8a97c'),(960,'#c68d60'),(1080,'#a96f48')):
        x=-40
        while x<1040: b=r.randint(60,130); h=r.randint(80,230); d.polygon([(x,1300),(x+b*.32,kat-h*.6),(x+b*.5,kat-h),(x+b*.68,kat-h*.6),(x+b,1300)],fill=c); x+=b*r.uniform(.6,.9)
        d.rectangle((0,kat+60,1000,1300),fill=c)
    return i.filter(ImageFilter.GaussianBlur(1.6))
def iOrman():
    i,d=Im(1000,1300,'#fff'); gok(d,1000,1300,(140,190,222),(232,240,226)); r=random.Random(6)
    for q,c in((520,'#9db8ac'),(640,'#7fa491')): d.polygon([(0,1300)]+[(x,q+120*math.sin(x/170+q)+50*math.sin(x/61)) for x in range(0,1001,20)]+[(1000,1300)],fill=c)
    d.ellipse((-200,900,900,1260),fill='#6fb0cc')
    for n,y0,b,c in((26,820,90,'#4b7f5e'),(20,960,140,'#33694a'),(12,1180,230,'#1f4f36')):
        for z in range(n): x=r.randint(-20,1020); y=y0+r.randint(-30,60); s=b*r.uniform(.7,1.2); [d.polygon([(x-s*(.24+.09*q),y-s*(1.1-.36*q)),(x+s*(.24+.09*q),y-s*(1.1-.36*q)),(x,y-s*(1.9-.36*q))],fill=c) for q in range(3)]; d.rectangle((x-s*.04,y-s*.4,x+s*.04,y),fill='#5a3b26')
    return i.filter(ImageFilter.GaussianBlur(1.6))
def iLiman():
    i,d=Im(1000,1300,'#fff'); gok(d,1000,1300,(110,160,206),(246,214,170)); d.rectangle((0,860,1000,1300),fill='#2f6a92'); r=random.Random(9); [d.line((x,y,x+r.randint(40,140),y),fill='#4d88ae',width=4) for x,y in[(r.randint(0,950),r.randint(880,1290)) for _ in range(60)]]
    d.polygon([(90,860),(910,860),(850,1010),(170,1010)],fill='#8c2a26'); d.rectangle((130,838,890,864),fill='#e9e4d8')
    for q in range(9):
        for j in range(r.randint(2,5)): d.rectangle((160+q*70,790-j*46,222+q*70,832-j*46),fill=r.choice(['#d8402f','#2f6fd0','#e0a021','#2c9a76','#e9e4d8','#7a5ac0'])); [d.line((168+q*70+z*13,796-j*46,168+q*70+z*13,828-j*46),fill='#00000040',width=2) for z in range(4)]
    d.rectangle((800,560,870,840),fill='#f3efe4'); [d.rectangle((810,580+q*44,860,600+q*44),fill='#3b5870') for q in range(5)]
    for x in(250,620): d.rectangle((x-9,240,x+9,860),fill='#e0852a'); d.rectangle((x-150,300,x+260,318),fill='#e0852a'); d.line((x,240,x+250,300),fill='#e0852a',width=6); d.line((x,240,x-140,300),fill='#e0852a',width=6); d.line((x+190,318,x+190,520),fill='#333',width=3)
    return i.filter(ImageFilter.GaussianBlur(1.2))
def iPlan():
    i,d=Im(1000,1300,'#f4f1e8'); r=random.Random(12); yz(d,60,80,'Şehir Planı',64,'#26313c'); d.polygon([(0,760),(260,700),(520,820),(1000,690),(1000,800),(520,930),(260,810),(0,870)],fill='#9fcbe2')
    for x in range(60,940,126):
        for y in range(160,1240,120):
            if 640<y+50<930: continue
            c=r.choice(['#e8c98a','#e8c98a','#d99a7b','#c9c2b4','#9cc79a','#9cc79a','#b7a4d6']); d.rectangle((x,y,x+102,y+94),fill=c); 
            if c=='#9cc79a': [d.ellipse((x+q*24,y+18+z*30,x+20+q*24,y+38+z*30),fill='#5f9c68') for q in range(4) for z in range(2)]
            else: [d.rectangle((x+8+q*32,y+8+z*42,x+32+q*32,y+42+z*42),fill='#fff8ea') for q in range(3) for z in range(2)]
    d.line((0,1010,1000,560),fill='#d8402f',width=12); return i
def iMeclis():
    i,d=Im(1000,1300,'#17323c'); yz(d,500,110,'600',150,'#f3e2b4',a='mm'); yz(d,500,220,'milletvekili',52,'#9fc3c9','Medium',a='mm')
    for q in range(9):
        R_=170+q*36; n=int(R_*pi/27)
        for j in range(n): a=pi*j/(n-1); x,y=500-R_*math.cos(a),800-R_*math.sin(a)*1.0; d.ellipse((x-10,y-10,x+10,y+10),fill=['#e07a3a','#e07a3a','#d9b25b','#3fa7a0','#5b7cf0','#c44d5c'][int(j/n*6)])
    d.rounded_rectangle((400,760,600,830),10,fill='#d9b25b')
    for q in range(5): d.rounded_rectangle((110,930+q*66,890,972+q*66),10,fill='#214550'); d.rounded_rectangle((110,930+q*66,110+[620,430,340,260,150][q],972+q*66),10,fill=['#e07a3a','#d9b25b','#3fa7a0','#5b7cf0','#c44d5c'][q])
    return i
def iAfis(l,zem='#e9e2d3'):
    i,d=Im(1000,1300,zem); r=random.Random(5)
    for q,(t,c,c2) in enumerate(l[:4]):
        x,y=50+(q%2)*460,50+(q//2)*610; d.rectangle((x+10,y+12,x+440,y+580),fill='#b9b0a0'); d.rectangle((x,y,x+430,y+570),fill=c); d.ellipse((x+75,y+60,x+355,y+340),fill=c2); f=50
        [d.polygon([(x+215+a*70-34,y+290),(x+215+a*70+34,y+290),(x+215+a*70+24,y+190),(x+215+a*70-24,y+190)],fill=c) or d.ellipse((x+215+a*70-26,y+130,x+215+a*70+26,y+182),fill=c) for a in(-1,0,1)]
        for j,s in enumerate(t.split('|')): yz(d,x+215,y+410+j*66,s,54,'#fff','ExtraBold',a='mm')
    return i
def iKitabe(b,l,zem='#f2ead7',c='#4a1720'):
    i,d=Im(1000,1300,zem); d.rectangle((40,40,960,1260),outline='#b98f43',width=10); d.rectangle((62,62,938,1238),outline='#b98f43',width=3); f=ImageFont.truetype(SER,74)
    y=230
    for s in b.split('|'): d.text((500,y),s,font=f,fill=c,anchor='mm'); y+=96
    y+=40; r=random.Random(1)
    for q in range(l): d.rectangle((150,y,850 if q%4 else 640,y+9),fill='#8d7a66'); y+=40
    return i
# ================================================================ yan nişler: f(x, a) — x orta, a=-1 sol / +1 sağ
Y=5.3
def nKitap(tohum=4,m='ceviz',dolu=.88):
    def f(x,a): raf(x,Y-.32,.14,1.5,3.5,6,ahsap(m,1),.34,dolu,tohum+int(a)); cita(x,Y-.5,.12,1.58,3.56,altin(.26),.03,.03); serit(x,Y-.42,3.6,1.3,.03,12)
    return f
def nPencere(p='#17463a',tur='gunduz'):
    def f(x,a):
        pencere(x,Y-.05,.7,3.75,1.0,tur,2.3); q=M('pr'+p,p,.75,sheen=.7,doku=(p,(30,30,30),.08,.2)); perdeK(x-.5,Y-.27,.03,3.8,.44,q,-1); perdeK(x+.5,Y-.27,.03,3.8,.44,q,1); pelmet(x,Y-.25,3.86,1.28,q); isik((x,Y-.4,2.4),(x*.5,1.5,.6),55,'#f3f6ff',.9,2.2)
    return f
def nCam(img=None,s=3):
    """modern boydan cam"""
    def f(x,a): res(x,Y-.045,.2,1.5,3.5,M('cm%d'%s,p=.9,em=2.2,img=img() if img else manzara('gunduz'))); [K(x+q*.5,Y-.08,.14,.05,.08,3.6,siyah(.35),.004) for q in(-1.5,-.5,.5,1.5)]; K(x,Y-.08,.14,1.55,.08,.06,siyah(.35),.004); K(x,Y-.08,3.7,1.55,.08,.06,siyah(.35),.004); K(x,Y-.08,1.3,1.5,.05,.035,siyah(.35),.003); isik((x,Y-.4,2.4),(x*.5,1.5,.6),55,'#f3f6ff',.9,2.2)
    return f
def nPano(img,ad,em=0,z=1.12,ce=None,dolap='ceviz',ust=None):
    """büyük pano/ekran, altında dolap; ust(x): dolabın üstündeki eşya"""
    def f(x,a):
        w=1.36; h=w*1.3; res(x,Y-.12,z+.28,w,h,M('pn'+ad,p=.35,em=em,img=img())); K(x,Y-.08,z+.24,w+.08,.06,h+.08,siyah(.3) if em else (ce or altin(.26)),.012)
        if not em: cita(x,Y-.12,z+.2,w+.16,h+.16,ce or altin(.26),.05,.05); spot((x*.9,3.3,4.0),(x,Y,z+1.2),45,'#ffe9cc',46)
        K(x,Y-.32,.02,1.5,.42,.86,ahsap(dolap,1),.012); [cita(x+q*.37,Y-.54,.1,.68,.7,ahsap(dolap),.045,.03) or S(x+q*.08,Y-.57,.5,.016,altin()) for q in(-1,1)]
        if ust: ust(x,a)
    return f
def nEsya(lst,m='mese',zem=None):
    """aydınlık vitrin: lst = her raf için f(x,y,z)"""
    def f(x,a):
        H=3.5; K(x,Y-.1,.14,1.5,.04,H,zem or fil(),.004); [K(x+q*.76,Y-.28,.14,.05,.38,H,ahsap(m,1),.006) for q in(-1,1)]; n=len(lst); dz=H/n
        for j in range(n+1): K(x,Y-.28,.14+j*dz-.02,1.56,.38,.045,ahsap(m,1),.006); (serit(x,Y-.4,.14+j*dz-.045,1.3,.03,7) if j else None)
        for j,g in enumerate(lst): g(x,Y-.29,.14+j*dz+.03)
    return f
# ================================================================ eşyalar (x,y,z,o)
def kaide(x,y,h=.78,m=None): T(x,y,0,[(.2,0),(.2,.05),(.14,.1),(.13,h-.1),(.2,h)],m or mermer(),n=40)
def terazi(x,y,z,o=1,g=None):
    g=g or altin(.2); T(x,y,z,[(.17*o,0),(.17*o,.03*o),(.05*o,.08*o),(.03*o,.2*o),(.045*o,.32*o),(.02*o,.4*o),(.018*o,.86*o),(.035*o,.9*o),(.008*o,1.0*o)],g,n=32); boru([(x-.36*o,y,z+.82*o),(x-.16*o,y,z+.9*o),(x,y,z+.86*o),(x+.16*o,y,z+.9*o),(x+.36*o,y,z+.82*o)],.014*o,g)
    for a in(-1,1):
        X=x+a*.36*o; T(X,y,z+.36*o,[(.02*o,0),(.12*o,.025*o),(.165*o,.07*o),(.16*o,.07*o),(.11*o,.032*o)],g,n=36); [boru([(X,y,z+.82*o),(X+.155*o*math.cos(q),y+.155*o*math.sin(q),z+.43*o)],.004*o,g) for q in(pi/2,pi*7/6,pi*11/6)]
def kureD(x,y,z,o=1):
    i,d=Im(1024,512,'#2a5f94'); [d.polygon([((a+180)/360*1024,(90-b)/180*512) for a,b in q],fill='#d2b46a',outline='#8d7338') for q in json.load(open(BU+'/dunya.json'))]; n,m_=48,24; v=[];f=[];uv=[]; r=.3*o; dn=2.3
    for j in range(m_+1):
        for t in range(n+1): a=t/n*2*pi+dn; b=j/m_*pi; v.append((r*math.sin(b)*math.cos(a),r*math.sin(b)*math.sin(a),-r*math.cos(b)))
    for j in range(m_):
        for t in range(n): q=[(j,t),(j,t+1),(j+1,t+1),(j+1,t)]; f.append([A*(n+1)+B_ for A,B_ in q]); uv+=[(B_/n,A/m_) for A,B_ in q]
    ag(v,f,M('dunya',p=.25,coat=.5,img=i),(x,y,z+.52*o),(0,.38,0),aci=80,uv=uv); g=altin(.22); boru([(x+.34*o*math.cos(q),y,z+.52*o+.34*o*math.sin(q)) for q in[-pi*.62+w*pi*1.24/16 for w in range(17)]],.013*o,g); T(x,y,z,[(.19*o,0),(.18*o,.03*o),(.05*o,.07*o),(.035*o,.18*o)],g if o<.8 else ceviz(),n=36)
def jet(x,y,z,o=1):
    m=M('jet','#8d98a6',.25,.7,.4); T(x,y,z,[(.13*o,0),(.12*o,.02*o),(.02*o,.05*o),(.012*o,.3*o)],altin(),n=30); s0=set(bpy.context.scene.objects)
    T(0,0,0,[(.001,-.46*o),(.03*o,-.36*o),(.058*o,-.15*o),(.06*o,.2*o),(.04*o,.4*o)],m,n=24); S(0,-.045*o,-.18*o,.035*o,M('kbn','#23344f',.05,0,1),(.8,.7,2.2),16)
    for a in(-1,1): ag([(a*.04*o,0,-.08*o),(a*.4*o,0,.2*o),(a*.4*o,0,.27*o),(a*.04*o,0,.26*o),(a*.04*o,-.015*o,.1*o)],[(0,1,2,3),(0,1,4),(1,2,4),(2,3,4)],m); ag([(a*.03*o,0,.3*o),(a*.19*o,0,.42*o),(a*.19*o,0,.46*o),(a*.03*o,0,.42*o)],[(0,1,2,3)],m); ag([(a*.04*o,-.02*o,.2*o),(a*.09*o,-.19*o,.38*o),(a*.09*o,-.19*o,.44*o),(a*.04*o,-.02*o,.4*o)],[(0,1,2,3)],m)
    from mathutils import Matrix; W_=Matrix.Translation((x,y,z+.42*o))@Matrix.Rotation(.75,4,'Z')@Matrix.Rotation(pi/2+.42,4,'X')@Matrix.Rotation(.25,4,'Z')
    bpy.context.view_layer.update(); [setattr(q,'matrix_world',W_@q.matrix_world) for q in set(bpy.context.scene.objects)-s0]
def gemi(x,y,z,o=1,c='#7d8894'):
    m=M('gm'+c,c,.4,.3); v=[]; f=[]; n=16
    for j,(zz,b) in enumerate(((0,.6),(.13,1))):
        for q in range(n+1): t=q/n; w=.085*b*min(1,(1-t)*3.2)**.7*(min(1,.6+t*3)); v+=[(-.5*o+t*o*(.94+.06*j),-w*o,zz*o),(-.5*o+t*o*(.94+.06*j),w*o,zz*o)]
    N=2*(n+1); [f.append((q*2+e,q*2+2+e,N+q*2+2+e,N+q*2+e)) for q in range(n) for e in(0,1)]; [f.append((N+q*2,N+q*2+2,N+q*2+3,N+q*2+1)) for q in range(n)]; f.append((0,1,N+1,N)); ag(v,f,m,(x,y,z+.05*o))
    K(x-.05*o,y,z+.18*o,.34*o,.1*o,.07*o,m,.006); K(x,y,z+.25*o,.16*o,.08*o,.08*o,m,.006); C(x,y,z+.33*o,.012*o,.2*o,m); K(x,y,z+.45*o,.1*o,.012*o,.02*o,m,.002); C(x-.14*o,y,z+.25*o,.035*o,.09*o,M('bca','#3c4650',.5)); K(x,y,z,.7*o,.16*o,.03*o,ceviz(),.006)
def disli(x,y,z,r,m,rot=0,d=.09,n=14):
    v=[]; 
    for q in range(n*4): a=rot+q/(n*4)*2*pi; R_=r*(1 if q%4 in(1,2) else .82); v.append((R_*math.cos(a),R_*math.sin(a)))
    N=len(v); ic=[(r*.36*math.cos(q/N*2*pi+rot),r*.36*math.sin(q/N*2*pi+rot)) for q in range(N)]; P_=[(a,-d/2,b) for a,b in v]+[(a,d/2,b) for a,b in v]+[(a,-d/2,b) for a,b in ic]+[(a,d/2,b) for a,b in ic]; f=[]
    for q in range(N): w=(q+1)%N; f+=[(q,w,N+w,N+q),(2*N+q,2*N+w,w,q),(3*N+q,N+q,N+w,3*N+w),(2*N+q,3*N+q,3*N+w,2*N+w)]
    ag(P_,f,m,(x,y,z),bev=.004)
def disliler(x,y,z,o=1): p=M('celik','#aab2bd',.25,1); K(x,y,z,.5*o,.24*o,.05*o,siyah(.3),.008); disli(x-.08*o,y,z+.34*o,.27*o,altin(.25),0,.09*o); disli(x+.25*o,y+.01,z+.6*o,.17*o,p,.12,.08*o,10); C(x-.08*o,y+.06*o,z+.34*o,.05*o,.13*o,p,rot=(pi/2,0,0))
def robot(x,y,z,o=1):
    t=M('rbt','#ef7f22',.3,.1,.6); s=siyah(.3); C(x,y,z,.15*o,.06*o,s); C(x,y,z+.06*o,.1*o,.1*o,t); a=[(0,.2),(-.17,.55),(.18,.74),(.3,.55)]
    for (x0,z0),(x1,z1) in zip(a,a[1:]): boru([(x+x0*o,y,z+z0*o),(x+x1*o,y,z+z1*o)],.042*o,t)
    for q,w in a[:-1]: C(x+q*o,y+.075*o,z+w*o,.065*o,.15*o,s,rot=(pi/2,0,0))
    [boru([(x+.3*o,y,z+.55*o),(x+.3*o+q*.05*o,y,z+.49*o),(x+.3*o+q*.03*o,y,z+.42*o)],.012*o,s) for q in(-1,1)]
def ruzgar(x,y,z,o=1,rot=.3):
    b=beyaz(.35); T(x,y,z,[(.13*o,0),(.12*o,.02),(.03*o,.03),(.014*o,.8*o)],b,n=24); K(x,y,z+.8*o,.05*o,.12*o,.05*o,b,.012)
    for q in range(3): a=rot+q*2*pi/3; ag([(0,0,0),(.03*math.cos(a+1.2)*o,-.01,.03*math.sin(a+1.2)*o),(.38*math.cos(a)*o,0,.38*math.sin(a)*o),(.02*math.cos(a-1.2)*o,.004,.02*math.sin(a-1.2)*o)],[(0,1,2),(0,2,3)],b,(x,y-.08*o,z+.825*o))
    S(x,y-.08*o,z+.825*o,.026*o,b)
def tren(x,y,z,o=1,c='#c9252d'):
    K(x,y,z,1.02*o,.2*o,.03*o,ceviz(),.006); [K(x,y+a*.045*o,z+.03*o,.98*o,.012*o,.012*o,krom(),0) for a in(-1,1)]; b=M('trn','#f2f3f5',.18,0,.8); k_=M('trc'+c,c,.2,0,.7); s=M('tcm','#1b2738',.05,0,1); w=.075*o
    v=[];f=[]; prof=[(-1,0),(-1,.55),(-.82,.92),(-.4,1.05),(.4,1.05),(.82,.92),(1,.55),(1,0)]; n=20
    for j in range(n+1):
        t=j/n; e=min(1,(1-t)*3.4)**.55 if t>.72 else 1; [v.append((-.46*o+t*.94*o,a*w*(.35+.65*e),.0+h*.17*o*(.25+.75*e))) for a,h in prof]
    m=len(prof); [f.append((j*m+q,(j+1)*m+q,(j+1)*m+q+1,j*m+q+1)) for j in range(n) for q in range(m-1)]; f.append(tuple(range(m))); ag(v,f,b,(x,y,z+.055*o),aci=50); K(x-.12*o,y,z+.08*o,.72*o,w*2+.006,.03*o,k_,.002); K(x-.12*o,y,z+.15*o,.68*o,w*2+.004,.035*o,s,.002)
def konteyner(x,y,z,o=1,tohum=1):
    r=random.Random(tohum); R_=['#d8402f','#2f6fd0','#e0a021','#2c9a76','#e9e4d8','#7a5ac0']
    for j in range(3):
        for q in range(3-j if j<2 else 1):
            c=r.choice(R_); X=x+(q-(2-j)/2)*.31*o; m=M('kn'+c,c,.45,.2); K(X,y,z+j*.15*o,.29*o,.16*o,.14*o,m,.004); [K(X-.13*o+w*.026*o,y-.082*o,z+j*.15*o+.012*o,.01*o,.008*o,.116*o,m,0) for w in range(11)]
def baret(x,y,z,o=1,c='#f2b91d'):
    m=M('brt'+c,c,.25,0,.6); T(x,y,z,[(.17*o,0),(.17*o,.012*o),(.14*o,.02*o),(.135*o,.07*o),(.11*o,.115*o),(.06*o,.145*o),(.001,.152*o)],m,n=40); K(x,y-.14*o,z+.002,.2*o,.12*o,.012*o,m,.005); K(x,y,z+.1*o,.03*o,.24*o,.055*o,m,.012)
def amfora(x,y,z,o=1,c='#b4562f'):
    m=M('amf'+c,c,.7,doku=(c,(8,8,8),.1,.3)); s=M('amfs','#2a1a14',.6); T(x,y,z,[(.05*o,0),(.06*o,.02*o),(.14*o,.2*o),(.17*o,.36*o),(.13*o,.5*o),(.05*o,.58*o),(.045*o,.7*o),(.075*o,.74*o),(.06*o,.74*o)],m,n=48); [T(x,y,z+h*o,[(r*o,0),(r*o,.02*o)],s,n=48) for h,r in((.33,.171),(.4,.165),(.2,.142))]; [boru([(x+a*.045*o,y,z+.68*o),(x+a*.15*o,y,z+.68*o),(x+a*.13*o,y,z+.5*o)],.013*o,m) for a in(-1,1)]
def kupa(x,y,z,o=1): g=altin(.16); K(x,y,z,.18*o,.18*o,.07*o,mermerK(),.006); T(x,y,z+.07*o,[(.06*o,0),(.02*o,.05*o),(.02*o,.12*o),(.09*o,.18*o),(.12*o,.36*o),(.125*o,.4*o),(.11*o,.4*o)],g,n=40); [boru([(x+a*.115*o,y,z+.44*o),(x+a*.2*o,y,z+.42*o),(x+a*.17*o,y,z+.3*o),(x+a*.085*o,y,z+.26*o)],.011*o,g) for a in(-1,1)]
def top(x,y,z,r=.11,c='#f3f1ea'): S(x,y,z+r,r,M('top'+c,c,.4,0,.2)); [S(x+r*.62*math.cos(a)*math.cos(b),y-r*.62*math.cos(b) if 0 else y+r*.62*math.sin(a)*math.cos(b),z+r+r*.62*math.sin(b),r*.42,siyah(.4),n=12) for a in[-pi/2+q*2*pi/5 for q in range(5)] for b in(-.35,.6)]
def kitapY(x,y,z,n=4,o=1,t=1): r=random.Random(t+n); [K(x+r.uniform(-.015,.015),y,z+q*.045*o,.24*o,.17*o,.042*o,M('ky%d'%((q+t)%6),['#7b2f2a','#284a6e','#c9a35a','#33513f','#efe6d2','#5a3a78'][(q+t)%6],.6),.004,r.uniform(-.2,.2)) for q in range(n)]
def kitapD(x,y,z,n=9,w=.6,t=1,rk=None): r=random.Random(t); q0=x-w/2; [K(q0+(j+.5)*w/n,y,z,w/n*.9,.2,r.uniform(.24,.34),M('kd%d%s'%((j+t)%5,rk or ''),(rk and [rk,rk,'#c9a35a',rk,rk] or ['#7b2f2a','#284a6e','#c9b48a','#33513f','#6b5a49'])[(j+t)%5],.6),.003) for j in range(n)]
def kasa(x,y,z=0,o=1):
    m=M('kasa','#3b444f',.35,.6,.3); K(x,y,z,.72*o,.55*o,.9*o,m,.02); K(x,y-.28*o,z+.05*o,.62*o,.04*o,.8*o,M('kasa2','#4c5764',.3,.7,.3),.012); T(x+.0,y-.3*o,z+.45*o,[(.09*o,0),(.09*o,.02*o),(.05*o,.035*o)],krom(),n=40,rot=(pi/2,0,0)); [boru([(x,y-.34*o,z+.45*o),(x+.14*o*math.cos(a),y-.34*o,z+.45*o+.14*o*math.sin(a))],.012*o,krom()) for a in(pi/2,pi*7/6,pi*11/6)]; C(x-.18*o,y-.3*o,z+.62*o,.035*o,.02*o,krom(),rot=(pi/2,0,0))
def kulce(x,y,z,o=1,sat=3):
    g=altin(.18)
    for j in range(sat):
        for q in range(sat-j):
            X=x+(q-(sat-j-1)/2)*.15*o; a,b=.068*o,.05*o; L=.09*o; h=.05*o; Z=z+j*h; ag([(X-a,y-L,Z),(X+a,y-L,Z),(X+a,y+L,Z),(X-a,y+L,Z),(X-b,y-L*.85,Z+h*.96),(X+b,y-L*.85,Z+h*.96),(X+b,y+L*.85,Z+h*.96),(X-b,y+L*.85,Z+h*.96)],[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)],g,bev=.004)
def mikroskop(x,y,z,o=1): b=beyaz(.3); s=siyah(.3); K(x,y,z,.18*o,.24*o,.03*o,s,.008); K(x,y+.08*o,z+.03*o,.05*o,.05*o,.26*o,b,.012); K(x,y,z+.12*o,.14*o,.13*o,.015*o,s,.004); C(x,y-.02*o,z+.17*o,.028*o,.18*o,b); C(x,y-.02*o,z+.35*o,.02*o,.08*o,s); K(x,y+.03*o,z+.26*o,.05*o,.12*o,.04*o,b,.01); C(x,y-.02*o,z+.14*o,.014*o,.03*o,krom())
def ilac(x,y,z,n=5,t=0): [C(x+(q-(n-1)/2)*.1,y,z,.035,.12+.03*((q+t)%3),M('il%d'%((q+t)%4),['#e9f6f5','#19a99a','#ff8f7a','#4d8fe0'][(q+t)%4],.2,0,.6)) or C(x+(q-(n-1)/2)*.1,y,z+.12+.03*((q+t)%3),.026,.03,beyaz(.3)) for q in range(n)]
def steteskop(x,y,z): s=M('stt','#0f6f68',.35); boru([(x-.1,y+.05,z+.01),(x-.06,y-.06,z+.01),(x+.02,y-.02,z+.01),(x+.1,y-.08,z+.01),(x+.16,y,z+.01)],.009,s); C(x+.17,y+.01,z,.034,.016,krom())
def cubbe(x,y,kol='#8c1420'):
    w=ceviz(); C(x,y,0,.17,.03,w); C(x,y,.03,.018,1.7,w); boru([(x-.24,y,1.5),(x,y,1.62),(x+.24,y,1.5)],.016,w); m=M('cubbe','#15151a',.85,sheen=.5); n=40; v=[];f=[]
    for j in range(25):
        t=j/24; W_=(.2+.1*min(1,t*6)+.05*t); 
        for q in range(n): a=q/n*2*pi; R_=1+.09*math.sin(a*9)*min(1,t*2); v.append((x+W_*R_*math.cos(a),y+W_*.55*R_*math.sin(a),1.57-t*1.27-.09*abs(math.cos(a))*(1-t)))
    [f.append((j*n+q,j*n+(q+1)%n,(j+1)*n+(q+1)%n,(j+1)*n+q)) for j in range(24) for q in range(n)]; ag(v,f,m,aci=80); [boru([(x+a*.07,y-.15,1.53),(x+a*.07,y-.185,1.2),(x+a*.09,y-.2,.36)],.028,M('yaka'+kol,kol,.6,sheen=.4)) for a in(-1,1)]
def megafon(x,y,z,o=1): r_=M('mgk','#d8302b',.3,0,.5); T(x-.12*o,y,z+.14*o,[(.03*o,0),(.035*o,.1*o),(.05*o,.18*o),(.13*o,.32*o),(.125*o,.32*o)],r_,n=36,rot=(0,pi/2-.25,-.5)); K(x-.06*o,y,z,.03*o,.04*o,.13*o,siyah(.4),.008)
def makSehir(x,y,z,w=.9,d=.6,t=1,yuk=1):
    r=random.Random(t); K(x,y,z,w,d,.03,ahsap('mese',1),.006); K(x,y,z+.03,w-.04,d-.04,.008,M('mkz','#dfe6da',.8),0); K(x,y,z+.038,w-.04,.045,.002,M('mky','#59616c',.8),0); K(x-.12*w,y,z+.038,.045,d-.04,.0022,M('mky','',.8),0); K(x+.3*w,y+.17*d,z+.038,w*.26,d*.3,.004,M('mkp','#6fae6a',.9),0)
    nx,ny=8,5
    for i in range(nx):
        for j in range(ny):
            X=x+(i-(nx-1)/2)*(w-.12)/(nx-1); Y_=y+(j-(ny-1)/2)*(d-.1)/(ny-1)
            if abs(Y_-y)<.05 or abs(X-x+.12*w)<.05: continue
            if X>x+.17*w and Y_>y+.02: S(X,Y_,z+.075,.03,yesil(),(1,1,1.1),8); continue
            b=r.uniform(.05,.072); h=r.uniform(.05,.3)*yuk*(1.25 if j>2 else .7); K(X,Y_,z+.04,b,b,h,M('mb%d'%r.randint(0,3),['#f4f2ec','#e8e2d4','#d6dde6','#efd9b8'][r.randint(0,3)],.5),.003)
def agacik(x,y,z,o=1): C(x,y,z,.02*o,.18*o,ceviz()); r=random.Random(int(x*90)); [S(x+r.uniform(-.09,.09)*o,y+r.uniform(-.07,.07)*o,z+(.24+r.uniform(-.03,.14))*o,.085*o,yesil(),n=12) for _ in range(9)]; T(x,y,z-.0,[(.06*o,0),(.09*o,.07*o),(.08*o,.07*o)],beyaz(),n=30)
def saksi(x,y,z,o=1): agacik(x,y,z,o)
def cicekV(x,y,z,o=.36,c='#e8e2d2'): vazo(x,y,z,o,c,('#f3ece0','#e9c46a','#d9808a'))
def plaket(x,y,z,o=1,c='#7a1420'): K(x,y,z,.2*o,.07*o,.03*o,ceviz(),.004); K(x,y,z+.03*o,.17*o,.025*o,.23*o,M('plk'+c,c,.3,0,.5),.006); C(x,y-.015*o,z+.16*o,.05*o,.008*o,altin(),rot=(pi/2,0,0))
def vit(*g):
    """raf üstüne yan yana: (f, kayma, ek...)"""
    return lambda x,y,z: [f(x+dx,y,z,*a) for f,dx,*a in g]
def halkaA(z=3.35,r=.75):
    g=altin(.25)
    for q,(R_,Z) in enumerate(((r,z),(r*.62,z+.26))):
        c=[(R_*math.cos(w*pi/24),2.7+R_*math.sin(w*pi/24)) for w in range(49)]; boru([(x,y,Z) for x,y in c],.034,g); boru([(x,y,Z-.022) for x,y in c],.026,sicak(7,'#ffe6c4')); [boru([(R_*math.cos(w),2.7+R_*math.sin(w),Z),(0,2.7,4.36)],.004,g) for w in(.5,.5+2*pi/3,.5+4*pi/3)]
    l=bpy.data.lights.new('hl','POINT'); l.energy=90; l.color=G('#ffdcae'); l.shadow_soft_size=.5; o=bpy.data.objects.new('hl',l); bpy.context.scene.collection.objects.link(o); o.location=(0,2.7,z-.2)
# ================================================================ kabuk
def oda_(ad,t):
    H=4.3; W=8.4; g=altin(.26); bpy.context.scene.view_settings.exposure=t.get('poz',.74); a_=t.get('ahsap','ceviz'); pan,panY=ahsap(a_),ahsap(a_,1); rk=t['renk']; parti=t.get('parti'); fi=fil(); kad=P(.85) if parti else M('kad'+ad,rk,.85,sheen=.6,doku=(t.get('renk2',rk),(26,26,26),.12,.25))
    K(0,-1,-.1,W,13,.1,{'parke':parke,'mermer':mermer,'mese':meseY}[t.get('zemin','parke')](),0); haliKoy(-3.0,4.7,5.9,hali(4.7,5.9,*t['hali']),'hal'+ad)
    K(0,Y+.1,0,W,.2,H+.2,fi,0); [K(a*(W/2+.05),-1,0,.1,13,H+.2,fi,0) for a in(-1,1)]; K(0,-1,H+.1,W,13,.1,M('tvD','#ece4d5',.8),0); ww,dd=6.2,7.4
    for x in(-1,1): K(x*ww/2,.8,H-.02,.24,dd,.12,fi,.03); K(x*(ww/2-.16),.8,H,.04,dd-.3,.05,g,.01); serit(x*(ww/2-.3),.8,H+.06,.04,dd-.6,9)
    for y in(-1,1): K(0,.8+y*dd/2,H-.02,ww+.24,.24,.12,fi,.03); K(0,.8+y*(dd/2-.16),H,ww-.3,.04,.05,g,.01)
    serit(0,.8+dd/2-.3,H+.06,ww-.5,.04,9); n=9; pw=W/n
    for i in range(n):
        x=-W/2+(i+.5)*pw
        if not 1.3<abs(x)<2.7: K(x,Y-.03,.12,pw-.02,.06,H-.35,pan,.008); cita(x,Y-.065,.22,pw-.16,.82,panY,.018,.02); cita(x,Y-.065,1.2,pw-.16,H-1.75,panY,.03,.025)
        else: K(x,Y-.005,.12,pw-.02,.03,H-.35,pan,.004)
    K(0,Y-.06,0,W,.09,.14,panY,.012); K(0,Y-.1,H-.24,W,.18,.14,panY,.02); K(0,Y-.12,H-.27,W,.05,.03,g,.006)
    K(0,Y-.1,.14,2.0,.08,H-.46,kad,.01); cita(0,Y-.13,.14,2.08,H-.42,g,.045,.05); atam(0,Y-.14,2.0,.8,.1); spot((0,3.6,4.1),(0,Y,2.5),110,'#ffe6c2',46)
    t['sol'](-2.0,-1); t['sag'](2.0,1); (halkaA() if t.get('isik')=='halka' else avize(0,2.7,3.42,.55,H+.1,10,2))
    makamKoltugu(0,3.45,(P(.6) if parti else deri(t.get('koltuk',rk))),M('klt'+ad,AH[a_][0] if a_ not in('beyaz','gri') else '#5a3318',.35,0,.4)); bayrak(-1.12,3.65,'tr',2.35); bayrak(.72,3.65,'pt' if parti else 'tr',2.35)
    def m():
        makamMasa(2.4,2.5,.95,pan,panY,g if a_ in('ceviz','maun','abanoz') else M('mkoyu'+ad,AH['ceviz'][0],.35,0,.4),None,.79,t.get('oyma',False)); z=.792; K(0,2.25,z,.66,.44,.006,P(.8) if parti else deri(rk),.002); K(0,2.23,z+.007,.29,.4,.004,beyaz(.8),.001); w=min(.95,.2+.031*len(t['ad'])); i=plaka(0,1.97,z,w,.09,t['ad'],'y',*t.get('plk',('#d6b262','#2b1605'))); res(0,1.933,z+.002,w-.02,.08,M('ply'+ad,p=.35,img=i),0,-.35); t['masa'](z)
    on(m)
    def o1():
        [tekli(a*1.42,.4,(P(.8) if parti else deri(t.get('tekli','#c9b48f'))),-a*pi/2*.92,.82) for a in(-1,1)]
        if 'on' in t: t['on']()
        else: sehpa(0,.3,.42,mermer() if a_ in('ceviz','maun','abanoz') else mermerK(),.42); fincan(-.17,.24,.42); fincan(.17,.34,.42); t.get('sehpa',lambda x,y,z:cicekV(x,y,z,.26))(0,.36,.42)
    on(o1); 
    if 'yer' in t: t['yer']()
    isiklar(H,t.get('guc',120),t.get('is','#ffe6c4')); cek_(ad,parti)
def cek_(ad,parti):
    k.KAM[ad]=(BOY,KAY); k.cekim(ad)
    if parti:
        s=bpy.context.scene; a,b=[bpy.data.materials['ms%d'%q] for q in(1,0)]
        for o in s.objects:
            if o.type in('MESH','CURVE') and o.name in PT: o.data.materials.clear(); o.data.materials.append(a)
            elif o.type in('MESH','CURVE'): o.data.materials.clear(); o.data.materials.append(b)
        s.render.filepath=HAM+ad+'_p_m.png'; bpy.ops.render.render(write_still=True)
PT=set(); _ag=kit.ag
def telC(x=.92): telefonK(x,2.5,.792,siyah(.3))
def dosyaC(c,x=1.0): K(x,2.14,.792,.25,.32,.035,deri(c),.006)
dsya=lambda c:(lambda z:(telC(),dosyaC(c)))
def L(*f): return lambda z:[q(z) for q in f]
HK={'lac':('#1b2b57','#8c1c2a','#d9b25b','#101a38'),'yes':('#16473b','#8a5c34','#e0c27a','#0d2a24'),'bor':('#6d1220','#8c1c2a','#d9b25b','#1c2f5c'),'mav':('#24507e','#e0c27a','#f1e4c4','#132c4a'),'gri':('#3c4756','#7e8a99','#d6b262','#222a35'),'tur':('#13635f','#d98c4a','#f1e4c4','#0b3a3a'),'kah':('#5a3a22','#8a5c34','#e0c27a','#33200f'),'tmr':('#8a3f1f','#d98c4a','#f1e4c4','#3a1a10'),'mor':('#4a2352','#8c3a6a','#e0c27a','#2a1230'),'hak':('#4b5236','#7a7448','#d6c28a','#2b3020'),'bej':('#a88a62','#8a5c34','#f1e4c4','#5a4128')}
cm=lambda x,y,z,o=1:cicekV(x,y,z,.4*o)
AF=[('Hoş|geldiniz','#2f7fd0','#ffd97a'),('Birlikte|güçlüyüz','#d8402f','#ffe3b0'),('Fidan|dikiyoruz','#2c9a76','#d9f0d0'),('Gönüllü|ol','#7a4ac0','#ffd0e8')]; AS=[('Emek|en yüce','#b3202a','#ffe3b0'),('Güvenli|iş','#e08a1d','#fff3dc'),('Hakkımız|için','#22406f','#ffd97a'),('Birlik|dayanışma','#8c1420','#ffcf9a')]
def TEMALAR():   # malzemeler sahne kurulduktan SONRA üretilir
 return {
 'bk_adalet':dict(ad='ADALET BAKANI',renk='#1a2a55',renk2='#22366b',ahsap='ceviz',hali=HK['lac'],sol=nKitap(4),sag=nKitap(9),oyma=True,masa=L(dsya('#7a1420'),lambda z:terazi(-.86,2.45,z,.5),lambda z:abajur(.6,2.62,z,.8)),yer=lambda:(kaide(2.0,4.25,.7),terazi(2.0,4.25,.7,1.15),kaide(-2.0,4.25,.7),cm(-2.0,4.25,.7,1.9))),
 'bk_disisleri':dict(ad='DIŞİŞLERİ BAKANI',renk='#0f3350',renk2='#16405f',ahsap='ceviz',hali=HK['mav'],sol=nPano(iDunya,'dun',.0),sag=nPencere('#1b3f66'),masa=L(dsya('#0f3350'),lambda z:kureD(-.86,2.5,z,.55),lambda z:telefonK(.66,2.55,z,M('kirD','#8f1220',.25,0,.7))),yer=lambda:(kureD(-1.95,4.15,0,1.75),kaide(2.0,4.35),cm(2.0,4.35,.78,2))),
 'bk_icisleri':dict(ad='İÇİŞLERİ BAKANI',renk='#1d2d3f',renk2='#26394e',ahsap='ceviz',hali=HK['gri'],isik='halka',sol=nPano(iTurkiye,'tr81',1.25,dolap='abanoz'),sag=nPano(lambda:iTurkiye(True,'KOORDİNASYON'),'tr82',1.25,dolap='abanoz'),koltuk='#15191f',tekli='#33404f',masa=L(dsya('#1d2d3f'),lambda z:ekranK(-.86,2.5,z+.16,.46,'liste',.35),lambda z:telefonK(.66,2.55,z,M('kirI','#8f1220',.25,0,.7)))),
 'bk_maliye':dict(ad='HAZİNE VE MALİYE BAKANI',renk='#0f3d33',renk2='#15503f',ahsap='maun',hali=HK['yes'],oyma=True,sol=nPano(iGrafik,'but',1.2,dolap='maun'),sag=nKitap(6,'maun'),masa=L(dsya('#0f3d33'),lambda z:ekranK(-.86,2.5,z+.16,.46,'grafik',.35),lambda z:kulce(.52,2.5,z,.62)),yer=lambda:kasa(2.02,4.2,0,1.05)),
 'bk_savunma':dict(ad='MİLLÎ SAVUNMA BAKANI',renk='#3b4227',renk2='#4a5232',ahsap='ceviz',hali=HK['hak'],sol=nPano(lambda:turkiyeD('#2b3020'),'trs',.0),sag=nEsya([vit((kitapD,-.3,7,.5,3),(plaket,.35,1,'#1a2a55')),vit((gemi,0,.05,1.15) if 0 else (lambda x,y,z:gemi(x,y,z,1.2),0)),vit((plaket,-.4,1,'#7a1420'),(kupa,0,.8),(plaket,.4,1,'#1a2a55')),vit((lambda x,y,z:gemi(x,y,z,1.1,'#93806a'),0))],'ceviz',M('vyz','#2b3020',.9)),koltuk='#2b3020',tekli='#5d5a42',masa=L(dsya('#2b3020'),lambda z:jet(-.86,2.45,z,.62)),yer=lambda:(kaide(-2.0,4.2,.95,mermerK()),jet(-2.0,4.2,.95,1.25))),
 'bk_egitim':dict(ad='MİLLÎ EĞİTİM BAKANI',renk='#1f5a86',renk2='#276a9c',ahsap='mese',hali=HK['mav'],sol=nPano(iTahta,'tah',.0,ce=ahsap('acik'),dolap='mese'),sag=nEsya([vit((kitapD,0,14,1.2,1)),vit((kitapD,-.25,8,.7,2),(lambda x,y,z:kureD(x,y,z,.7),.42)),vit((kitapD,.25,9,.75,3),(kitapY,-.45,5)),vit((kitapD,-.1,12,1.0,4))],'mese'),koltuk='#1f3f5e',tekli='#d9a441',masa=L(dsya('#1f5a86'),lambda z:kitapY(-.92,2.5,z,5,1.05),lambda z:kureD(.55,2.55,z,.48)),yer=lambda:(kaide(-2.0,4.25,.6),kureD(-2.0,4.25,.6,1.25))),
 'bk_saglik':dict(ad='SAĞLIK BAKANI',renk='#0f7a72',renk2='#168f86',ahsap='beyaz',zemin='mese',hali=HK['tur'],isik='halka',poz=.56,sol=nPano(iNabiz,'nab',.0,ce=krom,dolap='beyaz') if 0 else nPano(iNabiz,'nab',.0,dolap='beyaz'),sag=nEsya([vit((kitapD,-.2,8,.8,2,'#168f86'),(plaket,.45,1,'#168f86')),vit((ilac,-.3,5,0),(ilac,.35,4,2)),vit((mikroskop,-.35,.95),(cm,.35,.75)),vit((ilac,0,8,1))],'beyaz',M('vzs','#cfe9e6',.8)),koltuk='#0f5d57',tekli='#e9e6df',plk=('#e6f3f1','#0f5d57'),masa=L(lambda z:telC(),lambda z:dosyaC('#0f7a72'),lambda z:mikroskop(-.9,2.5,z,1.05),lambda z:steteskop(.52,2.35,z)),yer=lambda:bitki(-2.35,3.9,1.4)),
 'bk_sanayi':dict(ad='SANAYİ VE TEKNOLOJİ BAKANI',renk='#28333f',renk2='#33414f',ahsap='gri',hali=HK['gri'],isik='halka',poz=.7,sol=nPano(lambda:iGrafik('ÜRETİM','#5aa2ff','#ef7f22'),'ure',1.2,dolap='gri'),sag=nCam(None,1),koltuk='#1b2129',tekli='#ef7f22' if 0 else '#4a5663',plk=('#dfe4ea','#1b2129'),masa=L(dsya('#28333f'),lambda z:robot(-.9,2.5,z,.62),lambda z:disliler(.52,2.55,z,.42)),yer=lambda:(kaide(2.0,4.2,.6,mermerK()),ruzgar(2.0,4.2,.6,1.5),kaide(-2.0,4.15,.62,mermerK()),disliler(-2.05,4.15,.62,1.1))),
 'bk_ticaret':dict(ad='TİCARET BAKANI',renk='#7a3414',renk2='#8d4019',ahsap='ceviz',hali=HK['tmr'],sol=nPano(iLiman,'lim',.0),sag=nEsya([vit((konteyner,-.1,1.1,2)),vit((kitapD,-.3,7,.6,3),(terazi,.4,.55)),vit((lambda x,y,z:gemi(x,y,z,1.15,'#8c2a26'),0)),vit((amfora,-.42,.75),(kulce,.05,.8),(kupa,.45,.8))],'ceviz'),koltuk='#5a2a16',tekli='#c9925a',masa=L(dsya('#7a3414'),lambda z:konteyner(-.86,2.48,z,.62,5),lambda z:abajur(.6,2.62,z,.8)),yer=lambda:(kaide(-2.0,4.2,.7),terazi(-2.0,4.2,.7,1.05))),
 'bk_ulastirma':dict(ad='ULAŞTIRMA VE ALTYAPI BAKANI',renk='#1f3c5c',renk2='#29507a',ahsap='acik',hali=HK['bor'],isik='halka',sol=nPano(iYol,'yol',.0,dolap='acik'),sag=nCam(None,2),koltuk='#1b2c42',tekli='#7f8a97',masa=L(dsya('#b3202a'),lambda z:tren(-.78,2.55,z,.6)),yer=lambda:(K(-2.0,4.15,0,1.3,.4,.72,ahsap('acik',1),.012),tren(-2.0,4.15,.72,1.2),K(2.0,4.15,0,1.3,.4,.5,ahsap('acik',1),.012),lambda:0,kopru(2.0,4.15,.5,1.25))),
 'bk_calisma':dict(ad='ÇALIŞMA VE SOSYAL GÜVENLİK BAKANI',renk='#1f5561',renk2='#286a78',ahsap='mese',hali=HK['tur'],sol=nPano(lambda:iAfis([('Güvenli|iş','#e08a1d','#fff3dc'),('Emeğe|saygı','#1f5561','#ffd97a'),('Adil|ücret','#b3422a','#ffe3b0'),('Sosyal|güvenlik','#2c7a5a','#d9f0d0')]),'cal',.0,dolap='mese'),sag=nEsya([vit((kitapD,0,14,1.2,2)),vit((baret,-.42,1,'#f2b91d'),(baret,0,1,'#ffffff'),(baret,.42,1,'#d8302b')),vit((kitapD,-.3,7,.6,3),(plaket,.35,1,'#1f5561')),vit((baret,-.42,1,'#2f6fd0'),(disliler,.2,.6))],'mese'),koltuk='#17414a',tekli='#d08a4a',masa=L(dsya('#1f5561'),lambda z:baret(-.88,2.45,z,.95),lambda z:cicekV(.55,2.6,z,.36))),
 'bk_kultur':dict(ad='KÜLTÜR, TURİZM, GENÇLİK VE SPOR BAKANI',renk='#5a2350',renk2='#6d2d61',ahsap='ceviz',hali=HK['mor'],sol=nPano(iBalon,'bal',.0),sag=nEsya([vit((top,-.45,.13),(top,-.1,.12,'#e0852a'),(kitapD,.35,6,.5,2)),vit((kupa,-.45,.95),(kupa,0,1.15),(kupa,.45,.95)),vit((amfora,-.35,.9),(amfora,.35,.9,'#c9925a')),vit((kitapD,-.25,8,.7,4),(plaket,.4,1,'#5a2350'))],'ceviz'),koltuk='#451a3d',tekli='#c9925a',masa=L(dsya('#5a2350'),lambda z:amfora(-.9,2.5,z,.55),lambda z:kupa(.52,2.55,z,.62)),yer=lambda:(kaide(-2.0,4.2,.6),amfora(-2.0,4.2,.6,1.2))),
 'bk_cevre':dict(ad='TARIM, ORMAN, ÇEVRE VE ŞEHİRCİLİK BAKANI',renk='#2f5a34',renk2='#3a6c40',ahsap='mese',zemin='mese',hali=HK['yes'],isik='halka',sol=nPano(iOrman,'orm',.0,ce=ahsap('acik'),dolap='mese'),sag=nCam(iOrman,4),koltuk='#24462a',tekli='#d3c39a',masa=L(dsya('#2f5a34'),lambda z:agacik(-.9,2.5,z,.95),lambda z:makSehir(.55,2.55,z,.34,.26,3,.6)),yer=lambda:(bitki(-2.35,3.9,1.5),bitki(2.35,3.9,1.7),bitki(1.72,4.4,1.0))),
 'bk_genel':dict(ad='BAKAN',renk='#5d0f1b',renk2='#741624',ahsap='ceviz',hali=HK['bor'],sol=nKitap(3),sag=nPencere('#7c1322'),oyma=True,masa=L(dsya('#5d0f1b'),lambda z:abajur(-.95,2.5,z,.95),lambda z:cicekV(.55,2.6,z,.36)),yer=lambda:(kaide(2.0,4.35),cm(2.0,4.35,.78,2))),
 'vali':dict(ad='VALİ',renk='#6a1420',renk2='#7d1b29',ahsap='maun',hali=HK['bor'],sol=nPencere('#6a1420'),sag=nPencere('#6a1420'),oyma=True,koltuk='#4a0f18',tekli='#dcc9a0',masa=L(dsya('#6a1420'),lambda z:abajur(-.95,2.5,z,.95),lambda z:telefonK(.66,2.55,z,M('filV','#efe6d2',.25,0,.7))),yer=lambda:[(kaide(a*2.0,4.35),cm(a*2.0,4.35,.78,2.1)) for a in(-1,1)]),
 'bel':dict(ad='BELEDİYE BAŞKANI',renk='#1f5f8b',renk2='#2a73a6',ahsap='mese',zemin='mese',hali=HK['mav'],isik='halka',sol=nPano(iPlan,'pln',.0,ce=siyah(.35),dolap='mese'),sag=nCam(None,5),koltuk='#1d3f5c',tekli='#e2ded4',plk=('#eef3f7','#1d3f5c'),masa=L(dsya('#1f5f8b'),lambda z:K(-.95,2.5,z,.2,.2,.18,M('brk','#d8402f',.4),.004) if 0 else baret(-.92,2.48,z,.85,'#ffffff'),lambda z:agacik(.58,2.6,z,.8)),on=lambda:(K(0,.32,0,.78,.46,.4,ahsap('mese',1),.012),makSehir(0,.32,.4,1.16,.74,7,.85)),yer=lambda:bitki(2.35,3.9,1.5)),
 'ilb':dict(ad='İL BAŞKANI',renk='#ffffff',ahsap='acik',parti=1,hali=('#4a4d57','#6b6f7a','#d6b262','#2b2e36'),isik='halka',poz=.66,sol=nPano(lambda:turkiyeD('#22252d'),'tri',.0,ce=siyah(.35),dolap='acik'),sag=nEsya([vit((kitapD,0,14,1.2,5)),vit((plaket,-.42,1,'#1a2a55'),(kupa,0,.9),(plaket,.42,1,'#7a1420')),vit((kitapD,-.25,8,.7,3),(megafon,.4,1)),vit((kitapY,-.4,5),(cm,.3,.8))],'acik'),masa=L(lambda z:telC(),lambda z:dosyaC('#2b2e36'),lambda z:megafon(-.88,2.45,z,.95),lambda z:kitapY(.55,2.55,z,3)),yer=lambda:bitki(-2.35,3.9,1.35)),
 'tbmm':dict(ad='TBMM BAŞKANI',renk='#0f4f55',renk2='#156169',ahsap='maun',zemin='mermer',hali=HK['tur'],oyma=True,sol=nPano(iMeclis,'mec',.0,dolap='maun'),sag=nPencere('#0f4f55'),koltuk='#0c3d42',tekli='#d9b98a',masa=L(dsya('#0f4f55'),lambda z:tokmak(-.88,2.4,z),lambda z:abajur(.62,2.62,z,.85)),yer=lambda:(kaide(2.0,4.35),cm(2.0,4.35,.78,2),)),
 'mv':dict(ad='MİLLETVEKİLİ',renk='#7a3f22',renk2='#8d4b2b',ahsap='acik',hali=HK['kah'],isik='halka',sol=nKitap(5,'acik'),sag=nPencere('#8a5c34'),koltuk='#4a2c1a',tekli='#8a5c34',masa=L(dsya('#7a3f22'),lambda z:dizust(-.86,2.42,z,.35,'liste'),lambda z:kitapY(.55,2.55,z,4)),yer=lambda:bitki(2.35,3.9,1.35)),
 'elci':dict(ad='BÜYÜKELÇİ',renk='#1b2f52',renk2='#243d69',ahsap='beyaz',hali=HK['bej'],poz=.6,oyma=False,sol=nPano(lambda:iDunya('#ece2cc',('#b98f5a','#a67c49','#c9a271')),'dun2',.0,dolap='beyaz'),sag=nPencere('#1b2f52'),koltuk='#1b2f52',tekli='#b7c3d6',masa=L(dsya('#1b2f52'),lambda z:kureD(-.88,2.5,z,.52),lambda z:cicekV(.56,2.6,z,.4,'#1c3f86')),yer=lambda:(kaide(-2.0,4.25,.62),kureD(-2.0,4.25,.62,1.2),kaide(2.0,4.35),vazo(2.0,4.35,.78,.85,'#1c3f86'))),
 'ym':dict(ad='YÜKSEK MAHKEME',renk='#4a0f16',renk2='#5a151e',ahsap='abanoz',hali=HK['bor'],oyma=True,poz=.92,sol=nKitap(11,'abanoz',.95),sag=nPano(lambda:iKitabe('Adalet|mülkün|temelidir',11),'adl',.0,dolap='abanoz'),koltuk='#3a0d12',tekli='#6b2a22',masa=L(dsya('#4a0f16'),lambda z:tokmak(-.88,2.4,z),lambda z:terazi(.56,2.55,z,.48)),yer=lambda:(cubbe(-2.35,3.95,'#8c1420'),kaide(2.0,4.25,.7),terazi(2.0,4.25,.7,1.2))),
 'tcmb':dict(ad='MERKEZ BANKASI BAŞKANI',renk='#3a2f1a',renk2='#4a3d23',ahsap='abanoz',hali=HK['kah'],poz=.92,sol=nPano(lambda:iGrafik('PİYASALAR','#ffcf6b','#46d39a'),'piy',1.2,dolap='abanoz'),sag=nPano(lambda:iGrafik('ENFLASYON','#ff7a6a','#5aa2ff'),'enf',1.2,dolap='abanoz'),koltuk='#241c10',tekli='#8a6a3a',masa=L(dsya('#3a2f1a'),lambda z:kulce(-.88,2.5,z,.72),lambda z:telefonK(.66,2.55,z,M('kirM','#8f1220',.25,0,.7))),yer=lambda:(kaide(-2.0,4.1,.62,mermerK()),kulce(-2.0,4.1,.62,1.25),kaide(2.0,4.1,.62,mermerK()),kulce(2.0,4.1,.62,1.25))),
 'oda':dict(ad='TİCARET ODASI BAŞKANI',renk='#17324f',renk2='#1f4166',ahsap='ceviz',hali=HK['lac'],sol=nPano(lambda:iGrafik('TİCARET','#46d39a','#ffb547'),'tic',1.15),sag=nEsya([vit((konteyner,-.2,.95,4),(plaket,.5,1,'#17324f')),vit((kitapD,-.25,8,.7,1),(kupa,.42,.9)),vit((amfora,-.42,.8),(cm,.1,.75),(baret,.48,.8)),vit((plaket,-.42,1,'#7a1420'),(plaket,0,1,'#17324f'),(plaket,.42,1,'#0f5d57'))],'ceviz'),koltuk='#122840',tekli='#a87f52',masa=L(dsya('#17324f'),lambda z:dizust(-.86,2.42,z,.35,'grafik'),lambda z:cicekV(.55,2.6,z,.36))),
 'baro':dict(ad='BARO BAŞKANI',renk='#12382c',renk2='#184838',ahsap='maun',hali=HK['yes'],sol=nKitap(7,'maun',.95),sag=nPano(lambda:iKitabe('Savunma|kutsaldır',13,c='#12382c'),'svn',.0,dolap='maun'),koltuk='#0d2a21',tekli='#7a4a30',masa=L(dsya('#12382c'),lambda z:terazi(-.88,2.5,z,.5),lambda z:kitapY(.56,2.55,z,4)),yer=lambda:(cubbe(2.35,3.95,'#8c1420'),)),
 'sendika':dict(ad='SENDİKA BAŞKANI',renk='#8c1c1c',renk2='#a02525',ahsap='acik',hali=HK['tmr'],isik='halka',sol=nPano(lambda:iAfis(AS),'afs',.0,ce=siyah(.35),dolap='acik'),sag=nEsya([vit((kitapD,0,13,1.15,2)),vit((baret,-.42,1,'#f2b91d'),(baret,0,1,'#ffffff'),(baret,.42,1,'#d8302b')),vit((megafon,-.3,1),(plaket,.35,1,'#8c1c1c')),vit((kitapY,-.4,5),(cm,.3,.8))],'acik'),koltuk='#5a1414',tekli='#a8623a',masa=L(dsya('#8c1c1c'),lambda z:baret(-.9,2.45,z,.95),lambda z:megafon(.6,2.5,z,.7))),
 'dernek':dict(ad='DERNEK BAŞKANI',renk='#a8491a',renk2='#ba5a26',ahsap='mese',zemin='mese',hali=HK['tur'],isik='halka',poz=.66,sol=nPano(lambda:iAfis(AF),'afd',.0,ce=siyah(.35),dolap='mese'),sag=nCam(None,6),koltuk='#7a3f1a',tekli='#2f8f86',masa=L(dsya('#c8662a'),lambda z:dizust(-.86,2.42,z,.35,'pasta'),lambda z:cicekV(.56,2.6,z,.4)),yer=lambda:(bitki(2.35,3.9,1.6),bitki(-2.4,3.8,1.2))),
 }
def turkiyeD(z='#2b3020'):
    i,d=Im(1000,1300,z); t=turkiye(1000,560,z); i.paste(t,(0,330)); d.rectangle((40,40,960,1260),outline='#b98f43',width=8); f=ImageFont.truetype(SER,92); d.text((500,200),'TÜRKİYE',font=f,fill='#e9d7a4',anchor='mm'); d.line((250,1010,750,1010),fill='#b98f43',width=6); d.text((500,1090),'81 il',font=ImageFont.truetype(SER,60),fill='#e9d7a4',anchor='mm'); return i
def kopru(x,y,z,o=1):
    r_=M('kpr','#b8342b',.35,.3); K(x,y,z,o,.24*o,.03,M('kps','#3f7fa6',.1,0,.8),.004); K(x,y,z+.17*o,o,.12*o,.014*o,M('kpy','#59616c',.7),0)
    for a in(-1,1): [K(x+a*.27*o,y+b*.055*o,z+.03,.03*o,.02*o,.5*o,r_,.002) for b in(-1,1)]; K(x+a*.27*o,y,z+.48*o,.03*o,.13*o,.03*o,r_,.002)
    for b in(-1,1):
        f=lambda X:.2+.3*((abs(X)/.27)**2 if abs(X)<=.27 else max(0,(.5-abs(X))/.23)**1.4); p=[(-.5+q/40) for q in range(41)]; boru([(x+X*o,y+b*.055*o,z+f(X)*o) for X in p],.005*o,r_); [boru([(x+X*o,y+b*.055*o,z+.18*o),(x+X*o,y+b*.055*o,z+f(X)*o)],.002*o,r_) for X in p[2:-1:2]]
def tokmak(x,y,z): w=ceviz(); C(x,y,z,.1,.03,w); C(x+.02,y,z+.075,.042,.16,w,rot=(0,pi/2,.4)); boru([(x+.09,y+.02,z+.075),(x+.3,y-.16,z+.05)],.014,w); [C(x+.05+q*.05,y+.02+q*.02,z+.075,.044,.014,altin(),rot=(0,pi/2,.4)) for q in(0,1)]
ADLAR='bk_adalet bk_disisleri bk_icisleri bk_maliye bk_savunma bk_egitim bk_saglik bk_sanayi bk_ticaret bk_ulastirma bk_calisma bk_kultur bk_cevre bk_genel vali bel ilb tbmm mv elci ym tcmb oda baro sendika dernek'.split()
if __name__=='__main__':
    for ad in(sys.argv[1:] or ADLAR):
        if os.path.exists(HAM+ad+'_on_m.png') and os.environ.get('ATLA'): continue
        k.ON.clear(); PT.clear(); bas(); s=bpy.context.scene; tm=TEMALAR()[ad]; _r=k.cekim
        if tm.get('parti'):
            def cekim2(a,*z):
                PT.update(o.name for o in s.objects if o.type in('MESH','CURVE') and o.data.materials and o.data.materials[0] and o.data.materials[0].name.startswith('parti')); _r(a,*z)
            k.cekim=cekim2
        oda_(ad,tm); k.cekim=_r
