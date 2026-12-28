"""Dama, Amiral Battı, Adam Asmaca çizimleri (sahne.py'nin malzeme ve salon parçalarını kullanır). python3 ikili.py <sahne> W H örnek"""
import sys,os,math
KOK=os.environ.get('SALON_KOK',os.path.dirname(os.path.abspath(__file__)));CIK=os.environ.get('CIK','/tmp/ikili/')
IS,_W,_H,SP0=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
sys.argv=[sys.argv[0],'yok','8','8','1']
_k=open(os.path.join(KOK,'sahne.py'),encoding='utf8').read().split("if NE=='tahta':\n    pass")[0];exec(compile(_k,'s','exec'))
EG=math.radians(50);W,H=_W,_H
def kamera(tip,p,h):
    cd=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cd);C.objects.link(co);S.camera=co;co.location=p;co.rotation_euler=(Vector(h)-Vector(p)).to_track_quat('-Z','Y').to_euler();cd.type=tip;return cd,co
def dunya(r,g):
    wo=bpy.data.worlds.new('w');S.world=wo;wo.use_nodes=True;b=wo.node_tree.nodes['Background'].inputs;b[0].default_value=(*r,1);b[1].default_value=g
def cek(ad,saydam=False,poz=.35,w=None,h=None):
    R=S.render;R.engine='CYCLES';R.resolution_x=w or W;R.resolution_y=h or H;S.cycles.samples=SP0;S.cycles.use_denoising=True;S.cycles.denoiser='OPENIMAGEDENOISE';S.cycles.max_bounces=7;S.cycles.sample_clamp_indirect=6;S.cycles.caustics_reflective=False;S.cycles.caustics_refractive=False;S.cycles.use_adaptive_sampling=True;S.cycles.adaptive_threshold=.03
    R.film_transparent=saydam;R.image_settings.color_mode='RGBA' if saydam else 'RGB';S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=poz;R.image_settings.file_format='PNG';R.filepath=CIK+ad+'.png';bpy.ops.render.render(write_still=True)
def grup(l):
    E=bpy.data.objects.new('e',None);C.objects.link(E)
    for o in l:o.parent=E
    return E
def temizle(E):
    for o in list(E.children_recursive)+[E]:bpy.data.objects.remove(o,do_unlink=True)
def salonKamera(kart=False,mer=1.36):
    dunya((.02,.03,.05),.9);cd,co=kamera('PERSP',(0,-6.4,2.35),(0,.6,mer));cd.sensor_fit='HORIZONTAL';cd.lens=36*7.55/3.24
    if kart:cd.lens*=1.16;cd.shift_y=-.2
# ------------------------------------------------------------------ DAMA
FIL=mat('dfil','#f0dcb4',.22,0,.85);BOR=mat('dbor','#6d0d1a',.2,0,.9);KEC=mat('kece','#2a1212',.95)
def tas(beyaz,dama=False):
    m=FIL if beyaz else BOR;l=[]
    def pul(z):
        l.append(torna([(0,z),(.36,z),(.385,z+.015),(.39,z+.05),(.39,z+.12),(.38,z+.15),(.355,z+.168),(.33,z+.17),(.318,z+.158),(.3,z+.15),(.27,z+.15),(.255,z+.162),(.24,z+.166),(.215,z+.158),(.2,z+.146),(0,z+.142)],m,(0,0,0),1,96));l.append(halka((0,0,z+.085),.39,.011,altin))
    pul(0)
    if dama:
        pul(.172);z=.172+.15
        bpy.ops.mesh.primitive_circle_add(vertices=10,radius=.17,fill_type='NGON',location=(0,0,z));y=bpy.context.object
        for i,q in enumerate(y.data.vertices):
            if i%2:q.co*=.44
        y.rotation_euler=(0,0,math.pi/2);y.modifiers.new('s','SOLIDIFY').thickness=.05;bit(y,altin,.006);l.append(y);l.append(halka((0,0,z+.0),.228,.012,altin))
    else:l.append(halka((0,0,.152),.1,.012,altin))
    return grup(l)
def damaTahta(kal=.22):
    gul=ahsap('gulagac','#3a0d0d','#74231a',.24,.9,(1,7,1));l=[kutu((0,0,-kal/2-.03),(9.0,9.0,kal),gul,.05)]
    for s in(-1,1):l.append(kutu((s*4.27,0,-.01),(.46,9.0,.09),gul,.03));l.append(kutu((0,s*4.27,-.01),(8.09,.46,.09),gul,.03))
    for s in(-1,1):l.append(kutu((s*4.03,0,.005),(.045,8.1,.07),altin,.012));l.append(kutu((0,s*4.03,.005),(8.02,.045,.07),altin,.012))
    for a in range(8):
        for b in range(8):
            q=kutu((a-3.5,b-3.5,-.03),(.965,.965,.06),ahsap('akca%d'%((a*5+b*3)%4),*(('#c99a5c','#dcb67c'),('#c4945a','#d8b078'),('#cfa267','#e0bd86'),('#c69a60','#dab47c'))[(a*5+b*3)%4],.3,.75,((1,6,1),(6,1,1))[(a+b)%2]),.012);bpy.ops.object.transform_apply(location=True,rotation=False,scale=False);l.append(q)
    l.append(kutu((0,0,-.045),(8.05,8.05,.06),mat('derz','#2a0f0a',.6),0))
    for x in(-1,1):
        for y in(-1,1):l.append(sil((x*4.27,y*4.27,.035),.13,.02,altin,.008,48))
    return l
if IS=='dama-tahta':
    damaTahta();dunya((.95,.86,.75),.5);isik((-7,6,9),(0,0,0),1500,'#fff0da',4);isik((7,-6,9),(0,0,0),520,'#e2ebff',5)
    v=Vector((0,-math.cos(EG),math.sin(EG)));cd,co=kamera('ORTHO',tuple(v*20),(0,0,0));cd.ortho_scale=9.04;cek(IS,True,.2)
if IS=='dama-tas':
    bpy.ops.mesh.primitive_plane_add(size=6);bpy.context.object.is_shadow_catcher=True;dunya((.95,.92,.9),.34)
    v=Vector((0,-math.cos(EG),math.sin(EG)));yk=Vector((0,math.sin(EG),math.cos(EG)));m0=yk*(1.2/2-.5);cd,co=kamera('ORTHO',tuple(m0+v*12),tuple(m0));cd.ortho_scale=1.2
    isik((-3.2,-3.2,5.2),(0,0,.2),400,'#fff0da',2.2);isik((3.6,-2.2,3),(0,0,.2),110,'#cfe4ff',2.4);isik((1.6,3.6,3.6),(0,0,.2),200,'#ffe6d8',1.4)
    for b in(1,0):
        for d in(0,1):E=tas(b,d);cek(f'dt{0 if b else 1}{d}',True,.3 if b else .55);temizle(E)
if IS in('dama','dama-k'):
    salon('#ff8a5c','#3c1210');o=.205;T=bpy.data.objects.new('t',None);C.objects.link(T)
    for q in damaTahta():q.parent=T
    T.location=(0,.08,.92);T.scale=(o,o,o);T.rotation_euler=(math.radians(27),0,0)
    kutu((0,.12,.82),(1.5,1.4,.05),koyu,.02,(math.radians(27),0,0));kutu((0,.5,.6),(1.3,.12,.75),koyu,.03);kutu((0,-.5,.4),(1.3,.1,.2),koyu,.02)
    for j,s in enumerate(['........','bbb.bbbb','bb.bbb.b','..b...b.','.w..w...','ww.ww.ww','wwww.www','...W....']):
        for i,c in enumerate(s):
            if c!='.':E=tas(c in'wW',c in'WB');E.parent=T;E.location=(i-3.5,3.5-j,0);E.scale=(1.1,1.1,1.3)
    for b,x,g in((1,-.92,.78),(0,.92,.78)):
        E=tas(b,True);E.location=(x,-1.2,.30);E.scale=(g,g,g);E.rotation_euler=(math.radians(62),0,math.radians(12 if b else -12))
    isik((0,-1.9,2.9),(0,-.5,.4),34,'#fff1dd',.9);isik((-1.4,.7,1.9),(0,0,.5),12,'#ff8a5c',.6);isik((1.4,.7,1.9),(0,0,.5),12,'#ff8a5c',.6)
    sil((0,.1,3.6),.012,2.0,altin,v=16);sil((0,.1,2.6),.4,.26,mat('abaj','#7a1420',.22,.1,.9),.01,96,r2=.14);halka((0,.1,2.47),.4,.014,altin);sil((0,.1,2.475),.385,.012,mat('abajic','#ffd9a0',.5,em=7),0,96);isik((0,.05,2.4),(0,0,.5),14,'#ffcf90',.5)
    salonKamera(IS=='dama-k');cek(IS)
# ------------------------------------------------------------------ AMİRAL
def su(boy,ad='su',derin='#04283f',acik='#0b5f78',yuk=.12,tohum=1,olc=1.0):
    bpy.ops.mesh.primitive_plane_add(size=1);o=bpy.context.object;m=o.modifiers.new('o','OCEAN');m.geometry_mode='GENERATE';m.resolution=14;m.viewport_resolution=14;m.spatial_size=int(boy*6);m.size=1/6*1.0;m.wave_scale=yuk*6;m.choppiness=1.1;m.wind_velocity=5*olc;m.random_seed=tohum;m.time=3
    M=mat(ad,derin,.3,0,.15);n=M.node_tree.nodes;lk=M.node_tree.links;b=n['Principled BSDF'];g=n.new('ShaderNodeNewGeometry');sx=n.new('ShaderNodeSeparateXYZ');r=n.new('ShaderNodeMapRange');r.inputs[1].default_value=-.1*yuk/.12;r.inputs[2].default_value=.16*yuk/.12;cr=n.new('ShaderNodeValToRGB');cr.color_ramp.elements[0].color=lin(derin);cr.color_ramp.elements[1].color=lin(acik)
    lk.new(g.outputs['Position'],sx.inputs[0]);lk.new(sx.outputs[2],r.inputs[0]);lk.new(r.outputs[0],cr.inputs[0]);lk.new(cr.outputs[0],b.inputs['Base Color']);o.data.materials.append(M)
    for p in o.data.polygons:p.use_smooth=True
    return o
GRI=mat('ggri','#8f9ca6',.38,.35,.25);KGR=mat('gkoyu','#59646e',.4,.4,.2);GUV=ahsap('guverte','#8a6238','#b88a54',.5,.2,(1,14,1));KIR=mat('gkir','#c8262e',.35,0,.4);SIY=mat('gsiy','#20262c',.4,.3);DEN=mat('den','#39454f',.35,.5,.3)
def govde(n,m,gen=.34,yuk=.16,burun=.34):
    """n birim uzunlukta gemi gövdesi, +x yönünde"""
    L=n-.24;N=40;v=[];f=[];kes=[(1.0,yuk),(.94,.08),(.72,0)]
    def hat(t):
        x=-L/2+t*L;u=max(0,(t-(1-burun))/burun);k=max(0,(.1-t)/.1);return x,gen*(1-u**2.1)*(1-.38*k*k)
    for sc,z in kes:
        for i in range(N+1):x,y=hat(i/N);v.append((x*(1 if sc==1 else 1-.03*(1-sc)*4),y*sc+.004,z))
        for i in range(N,-1,-1):x,y=hat(i/N);v.append((x*(1 if sc==1 else 1-.03*(1-sc)*4),-y*sc-.004,z))
    K=2*(N+1)
    for j in range(2):
        for i in range(K):f.append((j*K+i,(j+1)*K+i,(j+1)*K+(i+1)%K,j*K+(i+1)%K))
    f.append(tuple(range(K)))
    me=bpy.data.meshes.new('g');me.from_pydata(v,[],f);me.validate();o=bpy.data.objects.new('g',me);C.objects.link(o);bit(o,m,.008);return o
def kule(x,z,o,yon=1,n=2):
    l=[sil((x,0,z+.03*o),.13*o,.06*o,KGR,.01,40),kutu((x+.01*yon,0,z+.095*o),(.24*o,.2*o,.08*o),GRI,.025*o)]
    for k in range(n):
        y=(k-(n-1)/2)*.075*o;l.append(sil((x+yon*.24*o,y,z+.105*o),.017*o,.3*o,SIY,0,16,(0,math.pi/2,0)))
    return l
def gemi(tur):
    if tur=='4':
        l=[govde(4,GRI,.36,.17)];l+=[kutu((-.05,0,.178),(2.9,.5,.012),GUV,.005)];l+=kule(1.12,.18,1.15,1,3)+kule(.72,.23,1.05,1,2)+kule(-1.25,.18,1.15,-1,3)
        l+=[kutu((.1,0,.27),(.62,.34,.18),GRI,.03),kutu((.18,0,.4),(.34,.26,.12),KGR,.03),kutu((.24,0,.49),(.2,.18,.08),GRI,.02),sil((.05,0,.6),.012,.34,SIY,v=12),kutu((.05,0,.66),(.02,.26,.02),SIY,0)]
        for x in(-.32,-.6):l+=[sil((x,0,.33),.1,.3,KGR,.01,32),sil((x,0,.47),.103,.05,KIR,.005,32),sil((x,0,.5),.075,.01,SIY,0,32)]
        for x in(-.1,.35):
            for s in(-1,1):l+=[kure((x,s*.25,.215),.05,KGR),sil((x+.07,s*.25,.235),.009,.12,SIY,0,10,(0,math.pi/2,0))]
        return grup(l)
    if tur=='3':
        l=[govde(3,GRI,.33,.16)];l+=[kutu((-.05,0,.168),(2.1,.44,.012),GUV,.005)];l+=kule(.75,.17,1.05,1,2)+kule(-.92,.17,1.0,-1,2)
        l+=[kutu((.15,0,.25),(.5,.3,.16),GRI,.03),kutu((.22,0,.36),(.26,.22,.09),KGR,.02),sil((.1,0,.48),.011,.28,SIY,v=12),kutu((.1,0,.53),(.02,.2,.018),SIY,0),sil((-.28,0,.3),.095,.26,KGR,.01,32),sil((-.28,0,.42),.098,.045,KIR,.005,32),sil((-.28,0,.446),.07,.01,SIY,0,32)]
        for s in(-1,1):l.append(kutu((-.55,s*.18,.2),(.3,.09,.06),mat('filika','#e8e2d4',.5),.03))
        return grup(l)
    if tur=='d':
        pr=[(0,-1.36),(.07,-1.33),(.15,-1.15),(.22,-.8),(.25,-.3),(.25,.5),(.23,.95),(.17,1.22),(.09,1.34),(0,1.37)];g=torna(pr,DEN,(0,0,.06),1,40);g.rotation_euler=(0,math.pi/2,0);l=[g,kutu((-.02,0,.29),(2.1,.14,.03),KGR,.01),kutu((.2,0,.4),(.5,.17,.2),DEN,.05),sil((.25,.02,.6),.014,.26,altin,v=14),sil((.14,-.02,.56),.012,.18,SIY,v=14),kutu((-1.2,0,.12),(.16,.62,.03),KGR,.01),kutu((-1.2,0,.18),(.18,.035,.32),KGR,.01),kutu((.3,0,.42),(.12,.52,.025),KGR,.01)]
        return grup(l)
    l=[govde(2,GRI,.29,.15,.42)];l+=[kutu((-.05,0,.158),(1.2,.36,.012),GUV,.005)]+kule(.46,.16,.85,1,1)+[kutu((.03,0,.23),(.34,.26,.14),GRI,.03),kutu((.09,0,.32),(.18,.18,.07),mat('cam2','#1c4a5e',.08,.2,1),.015),sil((-.02,0,.42),.009,.24,SIY,v=12)]
    for s in(-1,1):l.append(sil((-.42,s*.15,.2),.055,.42,mat('torpil','#c9a24a',.25,.8),.015,24,(0,math.pi/2,0)))
    return grup(l)
def seren(E,z=0):return E
if IS in('deniz1','deniz2'):
    a=IS=='deniz1';su(9.4,'su'+IS,'#053b57' if a else '#0a1f3a','#1c8a9e' if a else '#1b4f78',.05,3 if a else 8);dunya((.5,.72,.9) if a else (.3,.4,.62),.75 if a else .6);isik((-5,6,8),(0,0,0),900,'#fff1dc' if a else '#dfe6ff',5);isik((6,-4,8),(0,0,0),350,'#cfeaff',4)
    cd,co=kamera('ORTHO',(0,0,20),(0,0,0));co.rotation_euler=(0,0,0);cd.ortho_scale=8.0;cek(IS,False,.3)
if IS=='gemiler':
    dunya((.8,.88,.95),.5);isik((-3,4,6),(0,0,0),420,'#fff0da',1.8);isik((4,-3,5),(0,0,0),130,'#cfe6ff',2.4)
    cd,co=kamera('ORTHO',(0,-3.2,12),(0,-.02,.1));
    for t,n in(('4',4),('3',3),('d',3),('2',2)):
        E=gemi(t);cd.ortho_scale=n;cek('g'+t,True,.35,int(n*W),W);temizle(E)
if IS in('amiral','amiral-k'):
    salon('#5c9dff','#0c1f45')
    M=mat('susahne','#063f63',.12,0,.6);v=[];f=[];NR,NA=70,160
    for a in range(NR+1):
        for b in range(NA):
            r_=.94*a/NR;t=2*math.pi*b/NA;x,y=r_*math.cos(t),r_*math.sin(t);k=1-.6*(a/NR)**6
            v.append((x,y,k*(.03*math.sin(9*x+3.1*y)+.022*math.sin(-6*x+11*y+1.3)+.014*math.sin(21*x+7*y+.6)+.011*math.sin(-13*x+24*y)+.007*math.sin(37*x-29*y))))
    for a in range(NR):
        for b in range(NA):f.append((a*NA+b,(a+1)*NA+b,(a+1)*NA+(b+1)%NA,a*NA+(b+1)%NA))
    me=bpy.data.meshes.new('d');me.from_pydata(v,[],f);q=bpy.data.objects.new('d',me);C.objects.link(q);bit(q,M);q.location=(0,.32,.45)
    n=M.node_tree.nodes;lk=M.node_tree.links;g=n.new('ShaderNodeNewGeometry');sx=n.new('ShaderNodeSeparateXYZ');rr=n.new('ShaderNodeMapRange');rr.inputs[1].default_value=.41;rr.inputs[2].default_value=.52;cr=n.new('ShaderNodeValToRGB');cr.color_ramp.elements[0].color=lin('#043152');cr.color_ramp.elements[1].color=lin('#4cc3d6');lk.new(g.outputs['Position'],sx.inputs[0]);lk.new(sx.outputs[2],rr.inputs[0]);lk.new(rr.outputs[0],cr.inputs[0]);lk.new(cr.outputs[0],n['Principled BSDF'].inputs['Base Color'])
    halka((0,.32,.42),.955,.028,altin);sil((0,.32,.345),.97,.07,ceviz,.01,128)
    E=gemi('4');E.location=(0,.42,.45);E.scale=(.5,.78,1.05);E.rotation_euler=(math.radians(3),math.radians(-4),math.radians(203))
    E=gemi('2');E.location=(-.36,-.24,.45);E.scale=(.32,.44,.62);E.rotation_euler=(0,math.radians(3),math.radians(-24))
    kop=mat('kopuk','#eef9ff',.6);random.seed(3)
    for i in range(46):
        a=random.uniform(0,6.28);r=random.uniform(0,.075);z=random.uniform(0,.62);kure((.52+r*(1.2-z)*math.cos(a),-.22+r*(1.2-z)*math.sin(a),.44+z),random.uniform(.012,.042)*(1.15-z),kop)
    for i in range(22):a=i*.2856;kure((.52+.13*math.cos(a),-.22+.13*math.sin(a),.445),.025,kop)
    # pirinç dürbün
    E=[];g=[sil((0,0,-.2),.1,.3,mat('deri2','#3a1a12',.5,0,.3),.01,48),sil((0,0,.05),.082,.26,altin,.008,48),sil((0,0,.25),.066,.2,altin,.008,48),sil((0,0,-.36),.115,.05,altin,.01,48),sil((0,0,-.385),.095,.01,mat('mercek','#5fb8ff',.03,.2,1,em=.5),0,48)];E=grup(g);E.location=(-.72,-1.15,.3);E.rotation_euler=(math.radians(100),0,math.radians(-52));E.scale=(1.05,)*3
    halka((.78,-1.1,.24),.2,.034,altin);sil((.78,-1.1,.225),.19,.05,mat('pusula','#f4ead2',.4),.005,64)
    for a,c in((.6,KIR),(.6+math.pi,SIY)):
        q=sil((.78+.075*math.cos(a),-1.1+.075*math.sin(a),.262),.026,.15,c,0,3,(0,math.pi/2,a),r2=.002)
    isik((0,-1.8,2.9),(0,.2,.6),95,'#fff1dd',.9);isik((-1.4,.7,2),(0,.3,.6),30,'#5c9dff',.6);isik((1.4,.7,2),(0,.3,.6),30,'#9fd0ff',.6)
    salonKamera(IS=='amiral-k');cek(IS)
# ------------------------------------------------------------------ ADAM ASMACA (balonlu sepet)
RB=['#ef3b45','#ffb52e','#2fb96f','#3a86ff','#ff7eb0','#8b5cf6','#18b7c9']
def balon(r,m):
    pr=[(.02,-1.24),(.06,-1.2),(.035,-1.15),(.06,-1.1)]+[((math.cos(t)*(1 if t>0 else 1-.10*(-t/1.5)**1.4)),(math.sin(t)*(1 if t>0 else 1.09))) for t in[(-1.5+i*.15) for i in range(21)]]+[(0,1.0)]
    return torna([(max(0,a),b) for a,b in pr],m,(0,0,0),r,64)
def balonM(c):
    M=mat('bl'+c,c,.12,0,1);M.node_tree.nodes['Principled BSDF'].inputs['Subsurface Weight'].default_value=.06;M.node_tree.nodes['Principled BSDF'].inputs['Subsurface Radius'].default_value=(.3,.3,.3);return M
def adam(telas=False):
    ten=mat('ten','#e9b48c',.45,0,.25);tak=mat('takim','#24407a',.6,0,0,sheen=.3);bey=mat('gomlek','#f7f4ee',.5);kas=mat('kasket','#5b4632',.8,sheen=.5);kil=mat('kil','#2a1a12',.6);l=[]
    l+=[torna([(0,0),(.2,0),(.215,.1),(.205,.25),(.16,.36),(.1,.41),(0,.42)],tak,(0,0,.02)),kure((0,-.01,.6),.19,ten)]
    l+=[kutu((0,-.155,.3),(.1,.05,.2),bey,.02,(math.radians(-13),0,0)),kutu((0,-.185,.29),(.04,.03,.17),KIR,.012,(math.radians(-13),0,0)),kure((0,-.2,.585),.034,ten)]
    for s in(-1,1):
        l+=[kure((s*.07,-.172,.64),.026 if not telas else .034,bey),kure((s*.07,-.192 if not telas else -.202,.64),.014,kil),kure((s*.19,0,.6),.04,ten)]
        l+=[boru([(s*.105,-.178,.685+(.02 if telas else 0)),(s*.07,-.19,.70+(.035 if telas else 0)),(s*.035,-.19,.69+(.05 if telas else 0))],.009,kil)]
        l+=[boru([(s*.005,-.2,.55),(s*.045,-.2,.553),(s*.085,-.185,.545),(s*.115,-.165,.565)],.018,kil)]
        if telas:l+=[boru([(s*.17,-.02,.33),(s*.27,-.03,.42),(s*.31,-.03,.58),(s*.29,-.04,.76)],.045,tak),kure((s*.288,-.04,.81),.052,ten)]
        else:l+=[boru([(s*.17,-.02,.34),(s*.27,-.07,.3),(s*.25,-.2,.31),(s*.2,-.3,.31)],.045,tak),kure((s*.19,-.345,.3),.055,ten)]
    if telas:l+=[kure((0,-.183,.5),.032,mat('agiz','#5a1418',.5))]
    else:l+=[boru([(-.04,-.188,.505),(0,-.195,.49),(.04,-.188,.505)],.008,mat('agiz','#8c2a2a',.5))]
    l+=[torna([(0,.13),(.12,.12),(.2,.07),(.215,.02),(.2,-.02),(.185,-.03),(0,-.03)],kas,(0,.0,.73)),kutu((0,-.19,.715),(.23,.16,.022),kas,.03,(math.radians(-14),0,0))]
    return l
def sepet(telas=False):
    hs=mat('hasir','#c48a48',.7);hk=mat('hasirk','#9a6430',.7);l=[torna([(0,0),(.3,0),(.33,.05),(.375,.4),(.36,.4),(.32,.06),(0,.05)],hk,(0,0,0))]
    for j in range(9):
        z=.03+j*.042;r=.315+.06*(z/.4)
        pt=[((r+.017*math.sin(i*math.pi/1.5+(j%2)*math.pi))*math.cos(i*math.pi/18),(r+.017*math.sin(i*math.pi/1.5+(j%2)*math.pi))*math.sin(i*math.pi/18),z) for i in range(37)];l.append(boru(pt,.021,hs))
    l+=[halka((0,0,.41),.375,.034,hs),halka((0,0,.02),.31,.026,hs)]
    for a in range(4):t=a*math.pi/2+math.pi/4;l.append(boru([(.375*math.cos(t),.375*math.sin(t),.42),(.3*math.cos(t),.3*math.sin(t),.8),(.15*math.cos(t),.15*math.sin(t),1.2),(0,0,1.5)],.0075,mat('ip','#e8d9b8',.8)))
    l+=[halka((0,0,1.5),.035,.012,altin)]
    A=adam(telas);E=grup(A);E.location=(0,0,.17);E.scale=(.98,)*3;l.append(E);return grup(l)
def bulut(p,o,tohum):
    m=mat('bulut','#ffffff',.95);m.node_tree.nodes['Principled BSDF'].inputs['Subsurface Weight'].default_value=.6;random.seed(tohum);l=[]
    for i in range(16):
        x=random.uniform(-1,1);r=(.42-.24*abs(x))*random.uniform(.75,1.1);k=kure((x*.95,random.uniform(-.12,.12),r*.62*random.uniform(.7,1.2)),r,m);l.append(k)
    a=l[0];bpy.ops.object.select_all(action='DESELECT')
    for q in l:q.select_set(True)
    bpy.context.view_layer.objects.active=a;bpy.ops.object.join();a=bpy.context.object;w=a.modifiers.new('r','REMESH');w.mode='VOXEL';w.voxel_size=.03;w.use_smooth_shade=True;y=a.modifiers.new('s','SMOOTH');y.factor=.6;y.iterations=6
    d=a.modifiers.new('d','DISPLACE');t=bpy.data.textures.new('n','CLOUDS');t.noise_scale=.22;d.texture=t;d.strength=.1;E=grup([a]);E.location=p;E.scale=(o,o,o);return E
def gokIsik():
    dunya((.62,.8,1),.42);isik((-4,-5,6),(0,0,.5),640,'#ffe9c4',1.4);isik((5,-3,2),(0,0,.5),70,'#cfe2ff',3);isik((2,4,4),(0,0,.5),200,'#ffd9b8',2)
if IS=='sepet':
    gokIsik();cd,co=kamera('ORTHO',(0,-10,2.2),(0,0,.78));cd.ortho_scale=1.72
    for t in(0,1):E=sepet(t);cek('sepet%d'%t,True,.25);temizle(E)
if IS=='balonlar':
    gokIsik();cd,co=kamera('ORTHO',(0,-10,.6),(0,0,-.13));cd.ortho_scale=2.5
    for i,c in enumerate(RB):E=grup([balon(1,balonM(c))]);cek('balon%d'%i,True,.25);temizle(E)
if IS=='bulutlar':
    dunya((.7,.84,1),1.0);isik((-4,-5,7),(0,0,.3),620,'#fff0d8',2);cd,co=kamera('ORTHO',(0,-10,1),(0,0,.32));cd.ortho_scale=2.9
    for i in(1,2):E=bulut((0,0,0),1,i*5);cek('bulut%d'%i,True,.4);temizle(E)
if IS=='parasut':
    gokIsik();l=[];n=14
    for i in range(n):
        c=balonM('#ef3b45' if i%2 else '#fff4e2');v=[];f=[];a0,a1=2*math.pi*i/n,2*math.pi*(i+1)/n
        for j in range(13):
            t=j/12*math.pi/2.05
            for k in range(7):
                a=a0+(a1-a0)*k/6;s=1+.05*math.sin(k/6*math.pi);v.append((s*math.sin(t)*math.cos(a),s*math.sin(t)*math.sin(a),s*.8*math.cos(t)))
        for j in range(12):
            for k in range(6):f.append((j*7+k,(j+1)*7+k,(j+1)*7+k+1,j*7+k+1))
        me=bpy.data.meshes.new('p');me.from_pydata(v,[],f);o=bpy.data.objects.new('p',me);C.objects.link(o);bit(o,c);o.modifiers.new('k','SOLIDIFY').thickness=.02;l.append(o)
        l.append(boru([(math.cos(a0),math.sin(a0),.03),(.66*math.cos(a0),.66*math.sin(a0),-.4),(.33*math.cos(a0),.33*math.sin(a0),-.8),(0,0,-1.2)],.006,mat('ip','#f4ead2',.8)))
    cd,co=kamera('ORTHO',(0,-10,-1),(0,0,-.2));cd.ortho_scale=2.2;cek(IS,True,.25)
if IS=='yer':
    dunya((.62,.8,1),.8);isik((-6,-6,9),(0,2,0),1700,'#ffe6bd',2.4);random.seed(11)
    ye=[mat('cim%d'%i,c,.9) for i,c in enumerate(('#6fae3d','#4f9238','#89bb4a','#3c7d3a'))]
    for x,y,r,s,i in((-2.6,4.5,2.6,.42,3),(1.9,5,3.0,.4,3),(-.4,3,2.4,.3,1),(2.9,2.4,2.0,.34,2),(-3,1.8,2.0,.3,2),(.6,.6,2.8,.18,0)):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r,location=(x,y,-r*s*.35),segments=64,ring_count=32);q=bpy.context.object;q.scale=(1,1,s);bit(q,ye[i])
    dv=mat('duvarb','#f8efdd',.7);ct=mat('cati','#d2542f',.6);gv=mat('govdea','#6b4526',.8);yp=[mat('yap%d'%i,c,.8) for i,c in enumerate(('#2f7a3a','#3f9142','#28683a'))]
    dg=bpy.context.evaluated_depsgraph_get()
    def zz(x,y):
        bpy.context.view_layer.update();h=S.ray_cast(bpy.context.evaluated_depsgraph_get(),Vector((x,y,5)),Vector((0,0,-1)));return h[1].z if h[0] else 0
    for x,y in((-.75,.6),(-.3,.95),(.25,.5),(.8,.85),(1.35,.55),(-1.6,1.7),(2.5,1.9)):
        z=zz(x,y);w=random.uniform(.2,.27);kutu((x,y,z+.09),(w,w*.9,.22),dv,.008);k=sil((x,y,z+.265),w*.86,.17,ct,.004,4,(0,0,math.pi/4),r2=.01);kutu((x,y-w*.46,z+.07),(.05,.02,.1),gv,.004);kutu((x+.06,y-w*.46,z+.13),(.045,.02,.045),mat('pencere','#ffd98a',.4,em=.6),.003)
    for i in range(46):
        x=random.uniform(-2.9,2.9);y=random.uniform(.2,3.4)
        if abs(x)<1.6 and y<1.1 and random.random()<.7:continue
        z=zz(x,y);r=random.uniform(.09,.17);sil((x,y,z+.05),.022,.14,gv,0,10);q=sil((x,y,z+.1+r*1.1),r,r*2.4,random.choice(yp),.02,20,r2=.008) if i%2 else kure((x,y,z+.12+r*.8),r,random.choice(yp))
    cd,co=kamera('PERSP',(0,-5.4,1.6),(0,1.5,.62));cd.lens=46;cek(IS,True,.2)
if IS in('adam','adam-k'):
    salon('#ffd24a','#3a2808');E=sepet(False);E.location=(0,.15,.5);E.scale=(.92,)*3;E.rotation_euler=(0,math.radians(3),math.radians(-8))
    for i,(x,y,z,r) in enumerate(((-.5,.25,2.25,.25),(-.17,.1,2.52,.27),(.22,.12,2.48,.26),(.53,.28,2.2,.25),(-.28,.45,2.12,.24),(.28,.45,2.08,.24),(.02,.02,2.12,.26))):
        b=balon(r,balonM(RB[i]));b.location=(x*.92,y,z);b.rotation_euler=(0,math.radians(x*22),0);boru([(x*.92-x*.1,y,z-r*1.2),(x*.5,y*.9+.02,z-r*1.2-.16),(x*.2,.15,2.02-.05),(-.05,.15,1.88)],.004,mat('ip','#e8d9b8',.8))
    # ahşap harf küpleri
    kp=ahsap('kup','#c99a5c','#e2bd86',.4,.4,(1,5,1))
    for t,x,y,z,a,c in(('A',-.62,-.08,.44,.3,'#ef3b45'),('S',.6,-.1,.44,-.3,'#2fb96f'),('?',.36,-.36,.44,.12,'#3a86ff')):
        E=grup([kutu((0,0,0),(.3,.3,.3),kp,.03),yazi(t,(0,-.151,0),.25,mat('hrf'+t,c,.4,0,.4),ex=.006)]);E.location=(x,y,z);E.rotation_euler=(0,0,a);E.scale=(.86,)*3
    isik((0,-1.8,3.1),(0,.2,1.2),100,'#fff1dd',.9);isik((-1.4,.7,2),(0,.2,1),24,'#ffd24a',.6);isik((1.4,.7,2),(0,.2,1),24,'#ffe9b0',.6)
    salonKamera(IS=='adam-k',1.42);cek(IS)
