# Sahne kaynağını (oyundaki Meydan) çalıştırır, geometriyi 3B motora uygun parçalara toplar.
import sys,re,math,random,pickle,glob,numpy as np
import bpy
import os
BU=os.path.dirname(os.path.abspath(__file__));K=os.path.dirname(BU)+'/'
src=open(K+'sahne.py').read()
f=['/usr/share/fonts/opentype/inter/Inter-SemiBold.otf']
src=src.replace('/usr/share/fonts/opentype/inter/InterDisplay-SemiBold.otf',f[0]);print('font',f[0])
ol=open(K+'olay.py').read();EK=ol.split("EK='''")[1].split("'''")[0]
src=src.replace("m='a'+str(random.choice([0,1,1,2,3,3,4,5]));u,g","m='a'+str(random.choice([0,1,1,2,3,3,4,5]))\n    ETIKET[0]='arabaY' if yon>1 else 'arabaX';ETIKET[1]=yon\n    u,g")
i=src.index('def pri(');bs=src.index('def box(')
src=src[:bs]+'''
KUT=[];ETIKET=['',0];SUS=[0]
def box(m,x,y,z,sx,sy,sz,rz=0):
    if SUS[0]:return
    KUT.append((m,x,y,z,sx,sy,sz,rz,ETIKET[0]))
'''+src[i:]
# uzak bloklar: tek kutu + işlemsel cephe
src=src.replace("def blok(x,y,o=1):","def blok(x,y,o=1):\n    SUS[0]=1 if (y>32 or abs(x)>7.9) else 0")
src=src.replace("catı(x,y,w,d,.02+k*kh,random.choice(['cati','cati2']),.8)","catı(x,y,w,d,.02+k*kh,random.choice(['cati','cati2']),.8)\n    if SUS[0]:SUS[0]=0;KUT.append(('bina',x,y,0,w,d,.02+k*kh,0,(kh,w/max(4,int(w/.24/o)))))")
src=src.replace("    SUS[0]=1 if (y>32","    BLK.append((x,y));SUS[0]=1 if (y>32").replace("w,d=U(.9,1.7)*o,U(.8,1.3)*o;k=random.choice([4,5,5,6,7]);kh=.19*o;","w,d=U(.9,1.7)*o,U(.8,1.3)*o;k=random.choice([4,5,5,6,7]);kh=.19*o;BLK[-1]=(x,y,w,d,.02+k*kh);")
src=src.replace("n_=0\nwhile n_<1900","ETIKET[0]='';n_=0\nwhile n_<1900").replace("def kisi(x,y,z=.03):","def kisi(x,y,z=.03):\n    ETIKET[0]='kisi'\n    ").replace("def direk(x,y,cift=False,g=7):","def direk(x,y,cift=False,g=7):\n    ETIKET[0]=''")
src=src.replace("    sil('metal',x,y,0,.018,h,8,.01);w,hh=","    BAY.append((x,y,h,k,ETIKET[0]));sil('metal',x,y,0,.018,h,8,.01);return\n    w,hh=").replace("KUT=[];","KUT=[];BAY=[];BLK=[];")
src=src.replace("def sohbet(x=2.22","# KEMER\ndef kemer(m,x,y,z,w,h,n,t):\n    a=w/n\n    for i in range(n):\n        c=a*.33;X=x-w/2+(i+.5)*a;A=[(c*math.cos(math.pi-k*math.pi/12),h*.5+c*math.sin(math.pi-k*math.pi/12)) for k in range(13)]\n        for s in(-1,1):dik(m,[(-a/2,0),(-c,0),(-c,h),(-a/2,h)] if s<0 else [(c,0),(a/2,0),(a/2,h),(c,h)],X,y,z,t)\n        for p,q in zip(A,A[1:]):dik(m,[p,q,(q[0],h),(p[0],h)],X,y,z,t)\ndef sohbet(x=2.22",1)
kes=src.index('# --- örgüleri yaz');src=src[:kes]
# ağaç örgüsü üretme, yalnız yerleri al
src=src.replace("AG=[]\ndef agac(tip,t):","AG=[]\ndef agac(tip,t):\n    return (tip,t)\ndef agac_(tip,t):")
src=re.sub(r"def dik_agac\(.*","def dik_agac(x,y,b=1,s=False,z=.01):q=random.choice(SER if s else CIN);b*=U(.85,1.15);AG.append((q[0],q[1],x,y,z,b,b*U(.9,1.1),U(0,6.28)))",src)
# yılbaşı eki: ışık topları nokta olur
kar=EK.split("if ZM=='kar':")[1];kar="if 1:"+kar
kar=kar.replace("range(26000)","range(7000)").replace("p-b*.008,p+b*.008,p+d*s","p-b*.016,p+b*.016,p+d*s*1.5").replace("ell('sus","SUSLE('sus")
kisi2=EK.split("MT['ten']")[0]
src+='''
ANA=(len(KUT),{k:(len(v[0]),len(v[1])) for k,v in V.items()},len(ISIK))
Z=random.Random(5);ZU=Z.uniform;ol='kar';ZM='kar';SUSN=[]
def SUSLE(m,x,y,z,*a,**k):SUSN.append((int(m[3:]),x,y,z,a[0]))
ETIKET[0]='kar'
'''+kisi2+"\nMT['ten']=duz('ten','#b98a68',.7)\n"+kar
import os
sys.argv=['sahne.py','aksam','1014','2060','4'];g={'__file__':K+'sahne.py','__name__':'x'}
os.chdir(K);exec(compile(src,'sahne','exec'),g);os.chdir(BU)
# atlı anıt ve yazı → örgü
ek={}
dg=bpy.context.evaluated_depsgraph_get();bpy.context.view_layer.update()
for o in list(bpy.data.objects):
    if o.name.startswith(('atli','y')):
        if o.name.startswith('atli'):
            d=o.modifiers.new('d','DECIMATE');d.ratio=.09
        dg=bpy.context.evaluated_depsgraph_get();e=o.evaluated_get(dg);me=e.to_mesh();me.calc_loop_triangles();M=o.matrix_world
        ek[o.name]=([tuple(M@v.co) for v in me.vertices],[tuple(t.vertices) for t in me.loop_triangles]);print(o.name,len(ek[o.name][0]),len(ek[o.name][1]))
pickle.dump(dict(kut=g['KUT'],V={k:([tuple(float(c) for c in p) for p in v[0]],[tuple(q) for q in v[1]]) for k,v in g['V'].items()},isik=g['ISIK'],ana=g['ANA'],ag=g['AG'],sus=g['SUSN'],bay=g['BAY'],blk=g['BLK'],ek=ek),open('sahne.pkl','wb'))
from collections import Counter
print(len(g['KUT']),g['ANA'][0]);print(Counter(k[0] for k in g['KUT']).most_common(60));print({k:len(v[1]) for k,v in g['V'].items()});print(len(g['AG']),len(g['ISIK']),len(g['SUSN']))
