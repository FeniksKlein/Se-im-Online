# Seçim ofisi içi. python3 ic.py <taban1|taban2|taban3|parça> W SP çıktı
import sys;ARG=sys.argv[1:];from ortak import *
NE,W,SP,CIK=ARG[0],int(ARG[1]),int(ARG[2]),ARG[3];H=round(W*1180/1080);temel()
HW,HT=3.0,3.1
def ahsap(ad,a,b_,r=.35,yon='z',olc=1.6,kal=None):
    M,n,l,b=yeni(ad);g=n.new('ShaderNodeNewGeometry');mp=n.new('ShaderNodeMapping');mp.inputs['Scale'].default_value={'z':(9,9,.7),'x':(.7,9,9),'y':(9,.7,9)}[yon];l.new(g.outputs['Position'],mp.inputs[0])
    ns=n.new('ShaderNodeTexNoise');ns.inputs['Scale'].default_value=olc;ns.inputs['Detail'].default_value=10;ns.inputs['Roughness'].default_value=.62;ns.inputs['Distortion'].default_value=.8;l.new(mp.outputs[0],ns.inputs['Vector']);cr=n.new('ShaderNodeValToRGB');e=cr.color_ramp.elements;e[0].position=.32;e[1].position=.68;e[0].color=lin(a);e[1].color=lin(b_);l.new(ns.outputs[0],cr.inputs[0]);c=cr.outputs[0]
    if kal:
        sx=n.new('ShaderNodeSeparateXYZ');l.new(g.outputs['Position'],sx.inputs[0]);cm=n.new('ShaderNodeCombineXYZ');l.new(sx.outputs[1],cm.inputs[0]);l.new(sx.outputs[0],cm.inputs[1]);br=n.new('ShaderNodeTexBrick');br.inputs['Scale'].default_value=1;br.offset=.37;br.inputs['Brick Width'].default_value=kal[0];br.inputs['Row Height'].default_value=kal[1];br.inputs['Mortar Size'].default_value=.003;br.inputs['Color1'].default_value=(1,1,1,1);br.inputs['Color2'].default_value=(.68,.66,.63,1);br.inputs['Mortar'].default_value=(.3,.28,.26,1);l.new(cm.outputs[0],br.inputs['Vector']);mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=1;l.new(c,mx.inputs[6]);l.new(br.outputs['Color'],mx.inputs[7]);c=mx.outputs[2]
    l.new(c,b.inputs['Base Color']);b.inputs['Roughness'].default_value=r;return M
def yuv(m,x,y,z,sx,sy,sz,r=.04,rz=0,yum=3):
    """köşesi yuvarlak kutu (z: taban)"""
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z+sz/2),rotation=(0,0,rz));o=bpy.context.object;o.scale=(sx,sy,sz);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);q=o.modifiers.new('b','BEVEL');q.width=min(r,sx/2.02,sy/2.02,sz/2.02);q.segments=yum+1;o.data.materials.append(MT[m]);[setattr(p,'use_smooth',True) for p in o.data.polygons];w=o.modifiers.new('n','WEIGHTED_NORMAL');return o
def don(m,x,y,z,pr,n=40):
    """dönel yüzey: pr=[(yarıçap,z)...]"""
    v,f=V.setdefault(m,([],[]));i=len(v)
    for r,q in pr:v+=[(x+r*math.cos(k*math.tau/n),y+r*math.sin(k*math.tau/n),z+q) for k in range(n)]
    for j in range(len(pr)-1):f+=[(i+j*n+k,i+j*n+(k+1)%n,i+(j+1)*n+(k+1)%n,i+(j+1)*n+k) for k in range(n)]
def boru(m,p,r=.01):
    cu=bpy.data.curves.new('b','CURVE');cu.dimensions='3D';cu.bevel_depth=r;cu.bevel_resolution=4;s=cu.splines.new('BEZIER');s.bezier_points.add(len(p)-1)
    for b,q in zip(s.bezier_points,p):b.co=q;b.handle_left_type=b.handle_right_type='AUTO'
    cu.materials.append(MT[m]);o=bpy.data.objects.new('b',cu);C.objects.link(o);return o
MT.update(beyazt=duz('beyazt','#e9e8e6',.6),beyazp=duz('beyazp','#f1efec',.35),siyah=duz('siyah','#15161a',.42),siyahm=duz('siyahm','#202126',.3,.6),krom=duz('krom','#d5d8db',.16,1),pirinc=duz('pirinc','#c8a04e',.22,1),
 ceviz=ahsap('ceviz','#3a2114','#6a4128',.32),cevizx=ahsap('cevizx','#3a2114','#6a4128',.3,'x'),mese=ahsap('mese','#8f7354','#b2977a',.42),mesex=ahsap('mesex','#8f7354','#b2977a',.4,'x'),deri=duz('deri','#8a5530',.42),derik=duz('derik','#2b2f3a',.5),ekran=duz('ekran','#0c1220',.12),isik=duz('isik','#fff1d8',.5,0,9),yesil=duz('yesil','#3c6a35',.55),yesil2=duz('yesil2','#54833f',.5),toprak=duz('toprak','#33251b',.95),saksi=duz('saksi','#d9d4ca',.45),cayr=duz('cayr','#8a2408',.12),porselen=duz('porselen','#f7f4ee',.2),kagit=duz('kagit','#fbfaf6',.7),kagitm=duz('kagitm','#3767a6',.6))
# ---------- oda kabuğu
sev={'taban1':1,'taban2':2,'taban3':3}.get(NE,2);YT=(-9.5,0)
def kabuk(s):
    if s==1:MT.update(zemin=tas('zemin','#b9b4ab','#cfcac1',.28,1.4,(.6,.6,.006,0),.02,False,.4,.62),duvar=tas('duvar','#ddd5c4','#e6dfd0',.85,1.2,None,.03,True),tavan=duz('tavan','#eeece7',.9),sup=duz('sup','#8d8a84',.6))
    if s==2:MT.update(zemin=ahsap('zemin','#7d6650','#a88f74',.34,'y',1.5,(1.35,.16)),duvar=tas('duvar','#e8e1d3','#f1ebdf',.8,1.2,None,.02,True),tavan=duz('tavan','#f3f1ec',.9),sup=MT['mesex'])
    if s==3:MT.update(zemin=tas('zemin','#d6cbb8','#f1e9da',.1,.7,(1.1,1.1,.005,0),.01,False,1.8,.72),duvar=ahsap('duvar','#3f2516','#6b432a',.3,'z',1.5),tavan=duz('tavan','#f1ede4',.9),sup=duz('sup','#2a1a10',.4))
    box('zemin',0,-5,-.1,2*HW+.4,11,.1);box('duvar',0,.1,0,2*HW+.4,.2,HT)
    for q in(-1,1):box('duvar',q*(HW+.1),-5,0,.2,10,HT)
    box('tavan',0,-5,HT,2*HW+.4,11,.15);box('sup',0,-.012,0,2*HW,.03,.11)
    for q in(-1,1):box('sup',q*(HW-.012),-5,0,.03,10,.11)
    if s==1:
        for y in(-1.4,-3.8):
            for q in(-1.35,1.35):box('beyazp',q,y,HT-.06,.34,1.35,.06);box('isik1',q,y,HT-.068,.28,1.27,.01)
    if s==2:
        for i in range(47):box('mese',-HW+.065+i*.1277,-.03,.11,.062,.045,.92)
        box('mesex',0,-.04,1.03,2*HW,.09,.05);MT['koyub']=duz('koyub','#6d4a2b',.7);box('koyub',0,-.006,.11,2*HW,.012,.92)
        for y in(-1.0,-2.6,-4.2):
            for q in(-2.1,-.7,.7,2.1):sil('beyazp',q,y,HT-.012,.095,.012,28);sil('isik1',q,y,HT-.016,.07,.01,24)
        box('beyazp',0,-.04,HT-.09,2*HW,.09,.09)
    if s==3:
        for i in range(79):box('duvar',-HW+.04+i*.0759,-.03,.11,.042,.05,HT-.32)
        MT['koyub']=duz('koyub','#1c110a',.7);box('koyub',0,-.004,.11,2*HW,.01,HT-.3)
        box('pirinc',0,-.06,.11,2*HW,.02,.025);box('pirinc',0,-.07,HT-.24,2*HW,.03,.03)
        box('tavan',0,-.5,HT-.2,2*HW,1.0,.2);[box('tavan',q*(HW-.4),-4.5,HT-.2,.8,8,.2) for q in(-1,1)]
        box('isik1',0,-.985,HT-.05,2*HW-1.6,.03,.04);[box('isik1',q*(HW-.785),-4.5,HT-.05,.03,7,.04) for q in(-1,1)]
        for q in(-2.2,-.75,.75,2.2):sil('pirinc',q,-.5,HT-.212,.075,.012,28);sil('isik1',q,-.5,HT-.216,.055,.01,24)
MT['isik1']=duz('isik1','#fff3df',.5,0,{1:7,2:14,3:11}[sev])
kabuk(sev);yaz();KAB=list(C.objects);V.clear()
# ---------- eşyalar
def salonbayrak(x,y,z,h,s,kum,saclak,tr):
    don('pirinc',x,y,z,[(0,0),(.16,0),(.165,.025),(.12,.05),(.04,.075),(.016,.1)]);sil('pirinc',x,y,z+.08,.016,h,14);don('pirinc',x,y,z+h+.06,[(.016,0),(.035,.02),(.042,.05),(.03,.08),(.008,.13),(0,.16)])
    nx,nz=60,40;bw,bh=.56,1.55;z1=z+h-.05
    def yer(u,v_):w=bw*(.52+.48*v_);a=u*w;k=.045*(.5+.7*v_);return (x+s*(.018+a),y-.02-k*(1+math.sin(u*19+.6*v_)),z1-v_*bh-(.28*u*(1-v_*.45)))
    v,f=V.setdefault(kum,([],[]));i=len(v)
    for j in range(nz+1):
        for k in range(nx+1):v.append(yer(k/nx,j/nz))
    f+=[(i+j*(nx+1)+k,i+j*(nx+1)+k+1,i+(j+1)*(nx+1)+k+1,i+(j+1)*(nx+1)+k) for j in range(nz) for k in range(nx)]
    v,f=V.setdefault(saclak,([],[]))
    for k in range(nx):p,q=yer(k/nx,1),yer((k+1)/nx,1);j=len(v);v+=[(p[0],p[1]-.004,p[2]+.01),(q[0],q[1]-.004,q[2]+.01),(q[0],q[1]-.004,q[2]-.04),(p[0],p[1]-.004,p[2]-.04)];f.append((j,j+1,j+2,j+3))
    if not tr:return
    def nok(a,b):p=yer(min(1,max(0,.5+b*.775)),.16+a*.40);return (p[0],p[1]-.012,p[2])
    v,f=V.setdefault('bezb',([],[]));N=60;r1,r2,ox,ix=.25,.2,.5,.5625;d=ix-ox;ac=math.acos((r1*r1+d*d-r2*r2)/(2*r1*d));j=len(v)
    for k in range(N+1):a=ac+(math.tau-2*ac)*k/N;a2=math.atan2(r1*math.sin(a),r1*math.cos(a)-d);v+=[nok(ox+r1*math.cos(a),r1*math.sin(a)),nok(ix+r2*math.cos(a2),r2*math.sin(a2))]
    f+=[(j+2*k,j+2*k+2,j+2*k+3,j+2*k+1) for k in range(N)];j=len(v);v.append(nok(.83,0))
    for k in range(10):r=.125 if k%2==0 else .0478;a=math.pi+k*math.pi/5;v.append(nok(.83+r*math.cos(a),r*math.sin(a)))
    f+=[(j,j+1+k,j+1+(k+1)%10) for k in range(10)]
def bitki(x,y,h,tip):
    don('saksi',x,y,0,[(0,0),(.13,0),(.15,.02),(.2,.36),(.215,.38),(.215,.41),(.19,.41),(.185,.37)]);sil('toprak',x,y,.35,.185,.02,28)
    rn=random.Random(tip)
    for k in range(34 if tip%2 else 26):
        a=rn.uniform(0,6.28);eg=rn.uniform(.12,1.0);uz=h*rn.uniform(.55,1)*(1.05-.35*eg);w=rn.uniform(.05,.085);m=rn.choice(['yesil','yesil2']);v,f=V.setdefault(m,([],[]));i=len(v);n=9
        for t in range(n+1):
            u=t/n;r=eg*u*u*.52*h;z=.37+uz*(u-.22*eg*u*u*u);ww=w*math.sin(math.pi*min(1,.10+u*.93))**.8;X,Y=x+r*math.cos(a),y+r*math.sin(a);v+=[(X-ww*math.sin(a),Y+ww*math.cos(a),z+.012),(X,Y,z-.012),(X+ww*math.sin(a),Y-ww*math.cos(a),z+.012)]
        for t in range(n):f+=[(i+3*t,i+3*t+1,i+3*t+4,i+3*t+3),(i+3*t+1,i+3*t+2,i+3*t+5,i+3*t+4)]
def ata():
    x,z,w,h=-2.32,1.62,.62,.82
    MT['resim']=M=bpy.data.materials.new('resim');M.use_nodes=True;n=M.node_tree.nodes;l=M.node_tree.links;b=n['Principled BSDF'];t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load('/home/claude/repo/gelistirici/karakter/ata.jpg');l.new(t.outputs[0],b.inputs['Base Color']);b.inputs['Roughness'].default_value=.35
    iw,ih=t.image.size;o=w-.12,h-.12;me=bpy.data.meshes.new('r');me.from_pydata([(x-o[0]/2,-.05,z+.06),(x+o[0]/2,-.05,z+.06),(x+o[0]/2,-.05,z+h-.06),(x-o[0]/2,-.05,z+h-.06)],[],[(0,1,2,3)]);uv=me.uv_layers.new();ho=o[0]/o[1];io=iw/ih
    du,dv=(ho/io,1) if io>ho else (1,io/ho);u0=(1-du)/2;v0=(1-dv)*.75;[setattr(uv.data[i],'uv',q) for i,q in enumerate([(u0,v0),(u0+du,v0),(u0+du,v0+dv),(u0,v0+dv)])];me.materials.append(M);C.objects.link(bpy.data.objects.new('r',me))
    for q in(-1,1):yuv('ceviz',x+q*(w/2-.02),-.045,z,.045,.05,h,.012);yuv('pirinc',x+q*(w/2-.052),-.055,z+.045,.014,.03,h-.09,.005)
    for q in(0,1):yuv('cevizx',x,-.045,z+q*(h-.045),w+.005,.05,.045,.012);yuv('pirinc',x,-.055,z+.045+q*(h-.104),w-.09,.03,.014,.005)
def pano():
    yuv('beyazt',0,-.13,.3,2.36,.05,2.3,.012);box('krom',0,-.1,.27,2.42,.03,.03);box('krom',0,-.1,2.6,2.42,.03,.02)
    for q in(-1,1):box('krom',q*1.2,-.1,0,.03,.03,2.62);box('krom',q*1.2,-.2,0,.05,.5,.02)
def koltuk():
    X,Y=-2.12,-.72;w=1.5
    for q in(-1,1):
        for r in(-1,1):sil('pirinc',X+q*(w/2-.12),Y+r*.27,0,.014,.15,12,.02)
    yuv('deri',X,Y,.14,w-.02,.74,.2,.05);yuv('deri',X,Y+.29,.2,w-.04,.2,.62,.08)
    for q in(-1,1):yuv('deri',X+q*(w/2-.09),Y-.01,.16,.19,.76,.44,.07)
    for q in(-1,1):yuv('deri',X+q*.283,Y-.08,.32,.555,.6,.16,.065,0,4);o=yuv('deri',X+q*.283,Y+.17,.45,.545,.17,.4,.075,0,4);o.rotation_euler[0]=-.16
    for q,m in((-1,'beyazt'),(1,'derik')):o=yuv(m,X+q*.4,Y+.02,.46,.34,.11,.32,.05,q*.22,4);o.rotation_euler[0]=-.32
    x,y=-1.75,-1.62;don('cevizx',x,y,.36,[(0,0),(.34,0),(.36,.012),(.36,.03),(.345,.04),(0,.04)],56)
    for k in range(3):a=k*math.tau/3+.5;boru('pirinc',[(x+.1*math.cos(a),y+.1*math.sin(a),.36),(x+.18*math.cos(a),y+.18*math.sin(a),.2),(x+.27*math.cos(a),y+.27*math.sin(a),.005)],.011)
    yuv('kagitm',x-.1,y+.02,.4,.2,.27,.012,.003,.3);yuv('kagit',x-.09,y+.03,.412,.2,.27,.01,.003,.5)
    for (a,b) in((.14,-.1),(.05,.17)):bardak(x+a,y+b,.4,.85)
def bardak(x,y,z,o=1):
    don('porselen',x,y,z,[(0,0),(.03*o,0),(.055*o,.008*o),(.058*o,.012*o),(.03*o,.007*o),(0,.006*o)],24);don('cayr',x,y,z+.01*o,[(0,0),(.019*o,0),(.024*o,.018*o),(.018*o,.04*o),(.026*o,.066*o),(0,.066*o)],24);don('krom',x,y,z+.076*o,[(.0262*o,0),(.028*o,.012*o)],24)
def cay():
    X,Y,w=2.2,-.45,1.35;yuv('ceviz',X,Y,.06,w,.55,.84,.012);yuv('beyazp',X,Y-.01,.9,w+.06,.62,.045,.012);box('siyah',X,Y,0,w-.06,.48,.06)
    for i in range(3):x=X-w/2+w/6+i*w/3;box('koyu',x+w/6-.003 if i<2 else x,Y-.277,.08,.006 if i<2 else 0,.004,.8);boru('pirinc',[(x+.1,Y-.3,.62),(x+.1,Y-.305,.7),(x+.1,Y-.3,.78)],.007)
    x,y,z=X-.38,Y,.945   # semaver
    don('pirinc',x,y,z,[(0,0),(.12,0),(.125,.02),(.08,.05),(.06,.09),(.1,.13),(.155,.2),(.17,.3),(.155,.39),(.12,.43),(.125,.45),(.06,.47),(.055,.52),(.075,.53),(.075,.545),(0,.545)],56)
    for q in(-1,1):boru('siyah',[(x+q*.16,y,z+.36),(x+q*.215,y,z+.35),(x+q*.215,y,z+.27),(x+q*.165,y,z+.25)],.011)
    boru('pirinc',[(x,y-.15,z+.19),(x,y-.21,z+.19),(x,y-.225,z+.15)],.013);box('pirinc',x,y-.195,z+.2,.05,.01,.035);don('porselen',x,y,z+.545,[(0,0),(.045,0),(.075,.03),(.08,.065),(.055,.1),(.045,.105),(.05,.112),(.02,.125),(.015,.145),(0,.15)],40);boru('porselen',[(x+.07,y,z+.6),(x+.115,y,z+.625),(x+.135,y,z+.665)],.012);boru('porselen',[(x-.07,y,z+.63),(x-.12,y,z+.63),(x-.11,y,z+.575),(x-.07,y,z+.575)],.008)
    don('pirinc',X+.18,Y-.03,z,[(0,0),(.24,0),(.25,.015),(.235,.008),(0,.006)],56)
    for k in range(6):a=k*math.tau/6;bardak(X+.18+.155*math.cos(a),Y-.03+.155*math.sin(a),z+.008,1.05)
    bardak(X+.18,Y-.03,z+.008,1.05);don('porselen',X+.54,Y-.02,z,[(0,0),(.05,0),(.09,.05),(.095,.055),(.085,.055),(.05,.012)],36);rn=random.Random(3)
    for k in range(16):yuv('kagit',X+.54+rn.uniform(-.05,.05),Y-.02+rn.uniform(-.05,.05),z+.02+rn.uniform(0,.045),.018,.018,.018,.003,rn.uniform(0,3))
def hali():
    x,y,w,d=0,-2.35,2.7,2.3;yuv('halid',x,y,.0,w,d,.018,.008);box('halic',x,y,.0182,w-.22,d-.22,.0015);box('halid',x,y,.0195,w-.32,d-.32,.0015);box('halic',x,y,.021,w-.38,d-.38,.0012)
def masa():
    x,y=-1.62,-2.05;don('siyahm',x,y,0,[(0,0),(.25,0),(.25,.012),(.05,.03),(.03,.06)],48);sil('siyahm',x,y,.05,.028,.98,20);don('mesex',x,y,1.03,[(0,0),(.33,0),(.345,.01),(.345,.025),(.335,.034),(0,.034)],64)
    for k in range(9):yuv('beyazt' if k%3 else 'kagit',x-.13,y-.02,1.065+k*.007,.15,.21,.006,.002,.12+.03*math.sin(k*2))
    for k in range(6):yuv('kagit',x+.05,y+.08,1.065+k*.006,.15,.21,.005,.002,-.25+.02*k)
    don('porselen',x+.17,y-.1,1.064,[(0,0),(.05,0),(.085,.035),(.09,.04),(.08,.04),(.045,.01)],36);rn=random.Random(5)
    for k in range(14):a=rn.uniform(0,6.28);r=rn.uniform(0,.05);sil('beyazt' if k%2 else 'pirinc',x+.17+r*math.cos(a),y-.1+r*math.sin(a),1.08+rn.uniform(0,.03),.016,.004,18)
def flama():
    for (y,sar,z0) in((-1.05,.16,3.0),(-2.5,.13,3.02)):
        for s in range(3):
            xa=-HW+s*2*HW/3;n=11
            for k in range(n):
                f=lambda u:(xa+u*2*HW/3,z0-sar*4*u*(1-u));a,b=f(k/n),f((k+1)/n);v,fc=V.setdefault('beyazt' if k%2==0 else 'bezb',([],[]));i=len(v);m=(a[0]+b[0])/2;v+=[(a[0]+.012,y,a[1]),(b[0]-.012,y,b[1]),(m,y-.03,(a[1]+b[1])/2-.2)];fc.append((i,i+2,i+1))
            boru('kagit',[(xa+u/8*2*HW/3,y,z0-sar*4*(u/8)*(1-u/8)) for u in range(9)],.005)
def ekran():
    yuv('siyah',2.2,-.06,1.5,1.36,.055,.82,.014);box('ekran',2.2,-.09,1.52,1.32,.004,.78)
def kursu():
    y=-2.15;yuv('ceviz',0,y+.02,.05,.6,.42,1.0,.015);yuv('siyah',0,y+.02,0,.68,.5,.055,.012);yuv('beyazt',0,y-.2,.16,.5,.014,.78,.006);box('pirinc',0,y-.206,.14,.52,.01,.012);box('pirinc',0,y-.206,.945,.52,.01,.012)
    o=yuv('cevizx',0,y,1.05,.74,.52,.045,.012);o.rotation_euler[0]=.16
    for k,(a,b) in enumerate(((-.22,'kagitm'),(-.11,'kirmizi'),(0,'siyah'),(.11,'pirinc'),(.22,'yesil'))):
        boru('siyahm',[(a*.7,y+.0,1.09),(a*.85,y-.03,1.2),(a,y+.03,1.29+.02*(k%2))],.007);sil(b,a,y+.03,1.285+.02*(k%2),.026,.05,20);don('siyah',a,y+.03,1.335+.02*(k%2),[(.022,0),(.034,.02),(.036,.045),(.025,.068),(0,.076)],20)
def kamera_():
    for q in(-1,1):
        x,y=q*1.02,-3.75
        for k in range(3):a=k*math.tau/3+.5*q;boru('siyahm',[(x,y,1.02),(x+.2*math.cos(a),y+.2*math.sin(a),.5),(x+.36*math.cos(a),y+.36*math.sin(a),0)],.014)
        sil('siyah',x,y,1.0,.05,.1,20);rz=q*.24;yuv('siyah',x,y,1.1,.15,.32,.17,.02,rz);yuv('siyahm',x-q*.03,y-.05,1.27,.05,.2,.05,.012,rz);c,s=math.cos(rz),math.sin(rz);o=yuv('siyah',x-q*.13,y-.12,1.16,.13,.02,.09,.006,rz);box('ekran2',x-q*.13+.0,y-.133,1.17,.11,.004,.07,rz)
        sil('kir',x+q*.06,y-.17,1.225,.007,.006,10)
MT.update(halid=duz('halid','#27324f',.95),halic=duz('halic','#bdb19c',.95),ekran2=duz('ekran2','#7fa6cf',.3,0,1.2),kir=duz('kir','#ff2a1c',.4,0,8))
P={'ata':ata,'pano':pano,'koltuk':koltuk,'cay':cay,'hali':hali,'masa':masa,'flama':flama,'ekran':ekran,'kursu':kursu,'kamera':kamera_,'bayrak_tr':lambda:salonbayrak(-1.42,-.3,0,2.3,-1,'kirmizi','pirinc',True),'bayrak_p':lambda:salonbayrak(1.42,-.3,0,2.3,1,'beyazt','bezb',False),'bitki':lambda:[bitki(-2.1,-2.1,.95,1),bitki(2.12,-2.0,1.0,4)]}
isikmi=NE=='isik';secs=NE.split('+') if NE!='hepsi' else list(P)
for p in secs:
    if p in P:P[p]()
yaz(('kirmizi','beyazt','bezb','pirinc','porselen','saksi','yesil','yesil2','cayr','krom','siyah','siyahm') if not any(x in ('kursu','ekran','masa') for x in secs) else ('kirmizi','porselen','krom'))
parca=not NE.startswith('taban') and NE!='hepsi' and not isikmi
if parca:
    for o in KAB:o.is_shadow_catcher=True
w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=lin('#dfe6f2');w.node_tree.nodes['Background'].inputs[1].default_value=0 if isikmi else .25
if isikmi:   # yalnız sıcak halkalar ve duvar yıkama: ekranda 'screen' ile bindirilir
    MT['hal']=duz('hal','#ffd9a0',.5,0,26);V.clear()
    for (x,y,r,z) in((-.95,-2.2,.42,2.62),(.95,-2.2,.42,2.62),(0,-1.3,.62,2.72)):
        v,f=V.setdefault('hal',([],[]));i=len(v);n=72;mm=8
        for k in range(n):
            a=k*math.tau/n
            for j in range(mm):b=j*math.tau/mm;v.append((x+(r+.02*math.cos(b))*math.cos(a),y+(r+.02*math.cos(b))*math.sin(a),z+.02*math.sin(b)))
        f+=[(i+k*mm+j,i+((k+1)%n)*mm+j,i+((k+1)%n)*mm+(j+1)%mm,i+k*mm+(j+1)%mm) for k in range(n) for j in range(mm)]
    yaz()
    for q in(-2.32,-.8,.8,2.2):
        a=bpy.data.lights.new('sp','SPOT');a.energy=75;a.color=lin('#ffcf94')[:3];a.spot_size=math.radians(58);a.spot_blend=.8;a.shadow_soft_size=.05;o=bpy.data.objects.new('sp',a);C.objects.link(o);o.location=(q,-.75,HT-.05);o.rotation_euler=(math.radians(24),0,0)
else:
    sic={1:'#f3f4f2',2:'#fff0dc',3:'#ffe6c6'}[sev]
    alan(0,-2.2,HT-.09,(0,0,0),3.6,2.4,120,sic);alan(0,-5.6,2.7,(58,0,0),4.4,1.4,105,'#f2f3f7');alan(-2.6,-4.6,1.9,(82,0,-52),1.4,1.6,26,'#ffe9cf')
iz=kamera(0,-6.6,1.5,2*math.degrees(math.atan(3.4/6.6)),W,H,.4)
if NE=='iz':
    F=W;K={'pano_ust':iz(0,-.155,2.6),'pano_alt':iz(0,-.155,.3),'pano_sag':iz(1.18,-.155,1),'ek_sol':iz(1.54,-.094,2.3),'ek_sag':iz(2.86,-.094,1.52),'kur_sol':iz(-.25,-2.357,.94),'kur_sag':iz(.25,-2.357,.16),'aday':iz(0,-1.75,0),'on':iz(0,-2.9,0),'mis':iz(1,-2.6,0)};print(json.dumps(K));sys.exit()
BR={'pano':(300,230,790,760),'hali':(60,700,1020,1010),'bayrak_tr':(180,270,360,760),'bayrak_p':(710,270,900,760),'ata':(90,290,250,480),'ekran':(760,310,1030,500),'koltuk':(0,520,360,870),'cay':(750,420,1080,780),'masa':(60,480,360,860),'bitki':(0,520,1080,860),'kursu':(380,460,700,860),'kamera':(0,480,1080,1180),'flama':(0,60,1080,290)}.get(NE)
if BR:R=S.render;R.use_border=True;R.border_min_x,R.border_max_x,R.border_min_y,R.border_max_y=BR[0]/1080,BR[2]/1080,1-BR[3]/1180,1-BR[1]/1180
ciz(CIK,SP,0,parca,'AgX - Medium High Contrast');print('tamam',NE)
