"""Okey ve 101 Okey çizimleri (sahne.py'nin malzeme ve salon parçalarını kullanır). python3 okey.py <okey|okey101>[-k] W H örnek"""
import sys,os,math
KOK=os.environ.get('SALON_KOK',os.path.dirname(os.path.abspath(__file__)));CIK=os.environ.get('CIK','/tmp/okey/')
IS,_W,_H,SP0=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
sys.argv=[sys.argv[0],'yok','8','8','1']
_k=open(os.path.join(KOK,'ikili.py'),encoding='utf8').read().split("# ------------------------------------------------------------------ DAMA")[0]
_k=_k.split("sys.argv=[sys.argv[0],'yok','8','8','1']")[1];exec(compile(_k,'i','exec'))
W,H=_W,_H;kart=IS.endswith('-k');AD=IS[:-2] if kart else IS;PI=math.pi;ra=math.radians
FIL=mat('ofil','#f7ecd2',.2,0,.8);RK=[mat('ork','#c8102e',.3),mat('ors','#c98a00',.3),mat('orm','#0b4fc4',.3),mat('ors2','#15151a',.3)]
def yz(t,p,s,m,ex=.004):
    o=yazi(t,p,s,m,ex=ex);return o
def tas(sayi,renk,p,o=1,rot=(0,0,0),yildiz=False):
    """yüzü -y'ye bakan taş; taban z=0"""
    g,d,h=.2,.062,.285;l=[kutu((0,0,h/2),(g,d,h),FIL,.022)]
    l.append(yz(str(sayi),(0,-d/2-.0005,h*.62),.205 if sayi<10 else .175,RK[renk]))
    if yildiz:
        v=[];n=5
        for i in range(10):
            r=.036 if i%2==0 else .016;a=PI/2+i*PI/n;v.append((r*math.cos(a),0,r*math.sin(a)))
        me=bpy.data.meshes.new('y');me.from_pydata(v,[],[tuple(range(9,-1,-1))]);q=bpy.data.objects.new('y',me);C.objects.link(q);q.location=(0,-d/2-.002,h*.22);q.data.materials.append(RK[renk]);l.append(q)
    else:l.append(sil((0,-d/2-.001,h*.22),.02,.004,RK[renk],0,32,(PI/2,0,0)))
    E=grup(l);E.location=p;E.rotation_euler=rot;E.scale=(o,o,o);return E
def istaka(p,rot,o,ust,alt,gen=1.72):
    ah=ahsap('istaka','#4a2410','#9a5a2a',.28,.8,(1,7,1));l=[]
    l.append(kutu((0,.02,.03),(gen,.4,.06),ah,.02))
    for k,(y,z) in enumerate(((-.12,.06),(.07,.21))):
        l.append(kutu((0,y,z+.0),(gen,.16,.05 if k==0 else .3),ah,.015));l.append(kutu((0,y-.085,z+(.045 if k==0 else .165)),(gen,.02,.05),altin if k==9 else ah,.008))
    l.append(kutu((0,.17,.34),(gen,.05,.5),ah,.02))
    for s in(-1,1):l.append(kutu((s*(gen/2+.02),.02,.24),(.05,.44,.48),ah,.02));l.append(halka((s*(gen/2+.047),.02,.3),.07,.008,altin,(0,PI/2,0)))
    for sira,(y,z,li) in enumerate(((-.125,.09,alt),(.065,.36,ust))):
        n=len(li)
        for i,q in enumerate(li):
            if q is None:continue
            l.append(tas(q[0],q[1],((i-(n-1)/2)*.207,y,z),1,(ra(-9),0,0),len(q)>2))
    E=grup(l);E.location=p;E.rotation_euler=rot;E.scale=(o,o,o);return E
def yatik(sayi,renk,x,y,d,z=.317):
    return tas(sayi,renk,(x,y,z+.03),1,(-PI/2,0,ra(d)))
if AD=='okey':
    salon('#ffc24a','#0f5c45');T=.31
    istaka((0,.7,T),(0,0,0),1.22,[(4,1),(5,1),(6,1),(7,1),None,(9,0),(9,2),(9,3)],[(11,2),(12,2),(13,2),None,(3,3),(3,1),(3,0),None])
    for a in((8,0,-.66,.0,14),(2,3,.68,.02,-16),(12,1,.5,-.3,24),(1,2,-.48,-.33,-22)):yatik(*a)
    tas(7,2,(0,-.04,T),2.5,(ra(-7),0,ra(-5)),True)
else:
    salon('#ffc24a','#1b3f7a');T=.31
    istaka((0,.72,T),(0,0,0),1.22,[(10,2),(11,2),(12,2),None,(12,0),(12,1),(12,3),None],[(11,1),(12,1),(13,1),None,(8,3),(9,3),(10,3),None])
    for a in((5,1,-.72,.02,12),(6,3,.74,.04,-14)):yatik(*a)
    tas(10,0,(-.285,-.06,T),2.4,(ra(-7),0,ra(5)));tas(1,2,(.295,-.08,T),2.4,(ra(-7),0,ra(-6)))
salonKamera(kart,1.28)
if kart:S.camera.data.shift_y=-.42;S.camera.data.lens*=1.06
cek(IS,poz=.45)
