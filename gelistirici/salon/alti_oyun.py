"""Yalancı Ansiklopedi, Halk Ne Der, Aynı Kafadan, Köstebek, İsim Şehir, Blöf çizimleri. python3 yeni.py <sahne> W H örnek"""
import sys,os,math
IS,_W,_H,SP0=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
SAL=os.environ.get('SALON','/home/claude/oyun/gelistirici/salon/')
sys.argv=[sys.argv[0],'yok','8','8','1']
_k=open(SAL+'ikili.py',encoding='utf8').read().split("# ------------------------------------------------------------------ DAMA")[0].split("sys.argv=[sys.argv[0],'yok'")[0]
exec(compile(open(SAL+'sahne.py',encoding='utf8').read().split("if NE=='tahta':\n    pass")[0],'s','exec'))
_i=open(SAL+'ikili.py',encoding='utf8').read();exec(compile(_i[_i.index('def kamera('):_i.index('# ------------------------------------------------------------------ DAMA')],'i','exec'))
W,H=_W,_H;CIK=os.environ.get('CIK','/home/claude/is/r/')
kart=IS.endswith('-k');AD=IS[:-2] if kart else IS
PI=math.pi;ra=math.radians
def don(l,p,rot=(0,0,0),o=1):
    E=grup(l);E.location=p;E.rotation_euler=rot;E.scale=(o,o,o);return E
def balon(txt,p,renk,yz,o=1,sag=1,g=None,s=.17):
    """konuşma balonu"""
    g=g or .16*len(txt)*.62+.22;m=mat('bal'+renk,renk,.3,0,.7)
    l=[kutu((0,0,0),(g,.07,.36),m,.05)];me=bpy.data.meshes.new('u');x=sag*g*.18
    v=[(x-.07,-.03,-.16),(x+.07,-.03,-.16),(x+sag*.1,-.03,-.32),(x-.07,.03,-.16),(x+.07,.03,-.16),(x+sag*.1,.03,-.32)]
    me.from_pydata(v,[],[(0,1,2),(5,4,3),(0,2,5,3),(1,4,5,2),(0,3,4,1)]);q=bpy.data.objects.new('u',me);C.objects.link(q);q.data.materials.append(m);l.append(q)
    l.append(yazi(txt,(0,-.045,0),s,mat('by'+yz,yz,.5),ex=.008));return don(l,p,(ra(4),0,ra(-3*sag)),o)
def piyon(p,renk,o=1,sap=None):
    """yuvarlak hatlı küçük insan"""
    m=mat('pi'+renk,renk,.25,0,.8);l=[torna([(0,0),(.17,0),(.19,.03),(.18,.1),(.13,.24),(.085,.36),(.07,.4),(0,.41)],m,(0,0,0)),kure((0,0,.5),.135,mat('ten','#f2c8a4',.4,0,.4)),halka((0,0,.385),.075,.018,altin)]
    for s in(-1,1):l.append(kure((s*.045,-.122,.52),.017,mat('goz','#1b1420',.2)))
    if sap:l+= [sil((0,0,.6),.15,.03,mat('sp'+sap,sap,.4),.008,40),sil((0,.0,.66),.1,.12,mat('sp'+sap,sap,.4),.02,40)]
    return don(l,p,(0,0,0),o)
def sayfa_kitap(p,o):
    """açık ansiklopedi"""
    dr=mat('deri','#6b1f1a',.42,0,.5);kg=mat('kg','#f3e8cf',.8);l=[]
    for s in(-1,1):
        N,M_=30,2;v=[];f=[]
        for j in range(M_+1):
            for i in range(N+1):
                u=i/N;v.append((s*(.02+u*.86),(j/M_-.5)*1.16,.05+.17*math.sin(min(1,u*2.4)*PI/2)*(1-.55*u)))
        for j in range(M_):
            for i in range(N):k=j*(N+1)+i;f.append((k,k+1,k+N+2,k+N+1))
        me=bpy.data.meshes.new('s');me.from_pydata(v,[],f);uv=me.uv_layers.new()
        for pl in me.polygons:
            for li in pl.loop_indices:
                q=me.loops[li].vertex_index;u=(q%(N+1))/N;uv.data[li].uv=(u if s>0 else 1-u,(q//(N+1))/M_)
        x=bpy.data.objects.new('s',me);C.objects.link(x);bit(x,mat('sy%d'%s,r=.75,tex='/home/claude/lobi/tex/%s.png'%('ans_sag' if s>0 else 'ans_sol')));x.modifiers.new('k','SOLIDIFY').thickness=.05;l.append(x)
        for t in range(4):l.append(kutu((s*(.46),0,.012+t*.018),(.86-.008*t,1.18,.014),kg,.003))
        l.append(kutu((s*.47,0,-.015),(.97,1.28,.04),dr,.014))
    l.append(sil((0,0,-.01),.05,1.28,dr,.01,32,(PI/2,0,0)))
    for s in(-1,1):
        for y in(-1,1):l.append(kutu((s*.9,y*.58,-.012),(.13,.13,.055),altin,.012))
    if 0:me=bpy.data.meshes.new('r');me.from_pydata([(.1,-.55,.17),(.18,-.55,.17),(.18,-.86,-.02),(.1,-.86,-.02)],[],[(0,1,2,3)]);x=bpy.data.objects.new('r',me);C.objects.link(x);x.data.materials.append(mat('kurdele','#e23b4a',.5));l.append(x)
    return don(l,p,(ra(52),0,0),o)
def kup(harf,p,renk,s,rot,yz='#ffffff'):
    m=mat('ku'+renk,renk,.28,0,.75);l=[kutu((0,0,0),(s,s,s),m,s*.12)]
    l.append(kutu((0,-s*.492,0),(s*.78,.012,s*.78),mat('kub','#f7f0df',.45),.01));l.append(yazi(harf,(0,-s*.505,-.0),s*.74,mat('kh'+renk,renk,.4),ex=.012));return don(l,p,rot)
def zarT(p,s,rot,ust,on,sag,renk='#f6efe0',nk='#1b1420'):
    m=mat('z'+renk,renk,.14,0,.9);N=mat('n'+nk,nk,.3);l=[kutu((0,0,0),(s,s,s),m,s*.17)]
    P={1:[(0,0)],2:[(-1,-1),(1,1)],3:[(-1,-1),(0,0),(1,1)],4:[(-1,-1),(1,1),(-1,1),(1,-1)],5:[(-1,-1),(1,1),(-1,1),(1,-1),(0,0)],6:[(-1,-1),(-1,0),(-1,1),(1,-1),(1,0),(1,1)]}
    for ek,yon,n in((2,1,ust),(1,-1,on),(0,1,sag),(0,-1,7-sag)):
        for a,b in P[n]:
            q=[0,0,0];q[ek]=yon*s*.5;w=[i for i in range(3) if i!=ek];q[w[0]]=a*s*.27;q[w[1]]=b*s*.27;k=kure(q,s*(.125 if n==1 else .09),N);sc=[1,1,1];sc[ek]=.22;k.scale=sc;l.append(k)
    return don(l,p,rot)
def bardak(p,rot=(0,0,0),o=1,renk='#7a1c1a'):
    m=mat('brd'+renk,renk,.45,0,.35);pr=[(0,.0),(.27,0),(.29,.02),(.295,.06),(.335,.62),(.345,.66),(.335,.69),(.31,.68),(.3,.64),(.265,.08),(0,.06)]
    l=[torna(pr,m,(0,0,0),1,96),halka((0,0,.62),.337,.014,altin),halka((0,0,.09),.3,.012,altin),halka((0,0,.665),.33,.018,altin)]
    for i in range(12):
        a=i*PI/6;r=.32;l.append(kure((r*math.cos(a),r*math.sin(a),.52),.013,altin))
    bpy.ops.mesh.primitive_circle_add(vertices=10,radius=.11,fill_type='NGON',location=(0,-.325,.34),rotation=(PI/2+ra(4),0,0));y=bpy.context.object
    for i,q in enumerate(y.data.vertices):
        if i%2:q.co*=.44
    y.modifiers.new('s','SOLIDIFY').thickness=.02;bit(y,altin,.003);l.append(y);return don(l,p,rot,o)
def kostebek(p,o=1,sap=True):
    kr=mat('kurk','#4a3a44',.75,sheen=.8);kr2=mat('kurk2','#6d5862',.75,sheen=.8);pm=mat('pembe','#ff9fa8',.35,0,.5);sy=mat('siyah','#14101a',.12,0,.9)
    def el(pp,sc,m,rot=(0,0,0)):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1,location=pp,segments=48,ring_count=24,rotation=rot);x=bpy.context.object;x.scale=sc;return bit(x,m)
    l=[el((0,0,.32),(.36,.32,.46),kr),el((0,-.13,.2),(.25,.22,.3),kr2),el((0,-.3,.44),(.15,.17,.115),kr2),el((0,-.46,.47),(.062,.05,.05),pm)]
    for s in(-1,1):
        l+=[el((s*.13,-.275,.585),(.075,.045,.085),mat('gozak','#ffffff',.15,0,.9)),el((s*.125,-.315,.58),(.036,.02,.045),sy),kure((s*.115,-.335,.6),.011,mat('isl','#ffffff',.2,em=2))]
        l+=[el((s*.29,-.24,.2),(.12,.08,.1),pm,(0,0,s*.4))]
        for k in(-1,0,1):l.append(el((s*.29+k*.062+s*.02,-.315,.175),(.026,.05,.024),mat('tirnak','#fff1e2',.3,0,.5)))
        for k in(0,1,2):boru_=boru([(s*.1,-.4,.44-.02*k),(s*.2,-.42,.45-.035*k),(s*.3,-.4,.47-.06*k)],.004,mat('biyik','#efe6ea',.4));l.append(boru_)
    for s in(-1,1):l.append(kutu((s*.022,-.415,.345),(.036,.02,.055),mat('dis','#ffffff',.2,0,.7),.006))
    if sap:
        f=mat('fotr','#23202e',.7,sheen=.5);l+=[torna([(0,.0),(.36,.0),(.4,.02),(.39,.035),(.22,.03),(.2,.05),(.185,.2),(.15,.23),(.07,.205),(0,.21)],f,(0,0,.68),1,80),sil((0,0,.735),.203,.05,mat('serit2','#e0a83c',.4),.005,64)]
    return don(l,p,(0,0,0),o)
def tumsek(p,o=1):
    t=mat('toprak','#4a2f1e',.95);t2=mat('toprak2','#6d4a30',.95);l=[torna([(0,.02),(.3,.02),(.36,.1),(.42,.12),(.52,.06),(.66,0),(0,0)],t,(0,0,0),1,96)]
    random.seed(3)
    for i in range(74):
        a=random.uniform(0,2*PI);r=random.uniform(.36,.66);z=max(0,.12-abs(r-.42)*.42);b=random.uniform(.025,.07);q=kutu((r*math.cos(a),r*math.sin(a),z+b*.3),(b*1.3,b,b),t if i%3 else t2,b*.3,(random.random()*3,random.random()*3,0));l.append(q)
    return don(l,p,(0,0,0),o)
def fincan(p,ic,renk,o=1):
    c=mat('por'+renk,renk,.14,0,.9);l=[torna([(0,0),(.09,0),(.1,.012),(.15,.09),(.17,.19),(.172,.2),(.16,.2),(.14,.1),(0,.03)],c,(0,0,.02),1,64),sil((0,0,.185),.158,.006,mat('ic'+ic,ic,.1,0,.8),0,64),torna([(0,0),(.14,0),(.25,.03),(.25,.038),(.13,.014),(0,.012)],c,(0,0,0),1,64),halka((0,0,.222),.167,.005,altin),halka((.185,0,.125),.05,.014,c,(PI/2,0,0))]
    return don(l,p,(0,0,0),o)
def buhar(x,y,z):
    m=mat('buhar','#ffffff',.9,em=.5)
    for k in(-1,1):boru([(x+k*.04,y,z),(x+k*.04+.035,y,z+.08),(x+k*.04-.03,y,z+.17),(x+k*.04+.02,y,z+.26)],.007,m)
RE={'ansik':('#FFC48A','#4a1a12'),'halk':('#C6EC6A','#263a0c'),'kafa':('#FF8AE2','#3d1240'),'kostebek':('#6FE8D6','#0a3733'),'isim':('#8FB4FF','#14265c'),'blof':('#FF6B5E','#3f0c0c')}
if AD in RE:
    v,d=RE[AD];salon(v,d);poz=.35
    if AD=='ansik':
        kutu((0,.62,.5),(1.05,.16,.62),koyu,.03,(ra(-12),0,0));sayfa_kitap((0,.22,.87),1.03)
        for i,(r_,t_) in enumerate((('#1f4a7a','A'),('#7a5a14','B'),('#2c6a45','C'))):
            kutu((-.46+i*.02,-.36,.36+i*.105),(.74-i*.05,.42,.095),mat('ci'+r_,r_,.4,0,.5),.018,(0,0,ra(6-i*7)));kutu((-.455+i*.02,-.37,.36+i*.105),(.7-i*.05,.42,.07),mat('kg','#f3e8cf',.8),.004,(0,0,ra(6-i*7)))
        balon('Gerçek mi?',(-.62,-.12,1.98),'#ffffff','#1b2140',1.0,1,1.12,.2);balon('Yalan!',(.72,-.3,1.72),'#e23b4a','#ffffff',1,-1,.78,.22)
        # büyüteç
        l=[halka((0,0,0),.19,.026,altin,(PI/2,0,0)),sil((0,0,0),.18,.012,cam('camb','#eaf6ff'),0,64,(PI/2,0,0)),sil((0,0,-.36),.032,.34,ahsap('sapb','#2a130b','#6d3b1f'),.01,32),sil((0,0,-.2),.038,.05,altin,.008,32)]
        don(l,(.52,-.52,.72),(ra(-14),ra(-32),0),.95)
    if AD=='halk':
        # oy sandığı ve sütunlar
        for i,(x,h,r_) in enumerate(((-.6,.62,'#5aa9ff'),(-.2,1.22,'#ffd24a'),(.2,.86,'#ff7f96'),(.6,.4,'#9d86ff'))):
            kutu((x,.45,.31+h/2),(.32,.32,h),mat('st'+r_,r_,.2,0,.9),.035);kutu((x,.45,.31+h+.012),(.33,.33,.025),altin,.008)
        for x,h,r_ in((-.6,.62,'#2f6fc0'),(-.2,1.22,'#d98b12'),(.2,.86,'#c23a5a'),(.6,.4,'#5a44b8')):piyon((x,.45,.345+h),r_,.72)
        tx=mat('sdk','#f4f1ea',.2,0,.8);kutu((0,-.115,.53),(.76,.012,.42),mat('arka','#dfeabf',.5),0)
        for x in(-.38,.38):
            for y in(-.52,-.12):kutu((x,y,.52),(.035,.035,.44),altin,.008)
        kutu((0,-.32,.755),(.86,.5,.05),tx,.015);kutu((0,-.32,.784),(.34,.05,.012),mat('yarik','#14101a',.6),0);kutu((0,-.32,.315),(.84,.48,.04),tx,.012)
        random.seed(5)
        for i in range(16):kutu((random.uniform(-.27,.27),-.32+random.uniform(-.13,.13),.36+i*.013),(.2,.13,.006),mat('zr%d'%(i%3),('#ffffff','#ffe9a8','#d8f3a0')[i%3],.7),0,(random.uniform(-.3,.3),random.uniform(-.3,.3),random.random()*3))
        don([kutu((0,0,0),(.27,.012,.2),mat('zarf','#ffffff',.6),.004),yazi('?',(0,-.01,0),.17,mat('zy','#c23a5a',.5),ex=.004)],(0,-.32,.87),(0,0,0),1)
        balon('Ne derler?',(.55,-.05,2.0),'#ffffff','#1b2a08',1,-1,1.05,.2)
    if AD=='kafa':
        for s,r_,tx in((-1,'#7c4bff','balık'),(1,'#ff6a3d','balık')):
            E=piyon((s*.47,.05,.31),r_,1.75)
        balon('Hamsi!',(-.5,-.1,1.86),'#ffffff','#3d1240',1,-1,.8,.22);balon('Hamsi!',(.5,-.1,1.86),'#ffd24a','#3d1240',1,1,.8,.22)
        am=mat('ampul2','#ffe27a',.2,em=5);kure((0,.25,2.42),.17,am);sil((0,.25,2.24),.075,.1,altin,.01,32);sil((0,.25,2.17),.05,.05,koyu,.01,32);isik((0,-.1,2.45),(0,.2,1),16,'#ffe27a',.4)
        g=mat('bag','#ffe27a',.4,em=3);boru([(-.5,.1,2.08),(-.4,.2,2.24),(-.2,.25,2.3),(-.1,.25,2.32)],.01,g);boru([(.5,.1,2.08),(.4,.2,2.24),(.2,.25,2.3),(.1,.25,2.32)],.01,g)
        # yapboz: iki parça
        for s,r_ in():kutu((s*.2,-.62,.36),(.36,.3,.08),mat('yp'+r_,r_,.25,0,.8),.03)
    if AD=='kostebek':
        for i in range(5):
            a=ra(-62+i*31);x=.86*math.sin(a);y=.62-.3*math.cos(a)+.05
        pass
        tumsek((0,-.02,.29),1.18);kostebek((0,-.02,.42),1.42)
        fincan((-.62,-.52,.31),'#8a2a08','#f7f3ea',1.05);fincan((.62,-.52,.31),'#2a130a','#1d6f69',1.05);buhar(-.62,-.52,.55);buhar(.62,-.52,.55)
        balon('Çay?',(-.68,-.1,1.88),'#ffffff','#0a3733',1,1,.62,.22);balon('Kahve?',(.68,-.1,2.02),'#ffd24a','#0a3733',1,-1,.8,.22)
    if AD=='isim':
        # sarmal defter
        df=[kutu((0,0,0),(1.18,.05,1.42),mat('kap','#2f5bd0',.35,0,.6),.03),kutu((0,-.04,0),(1.12,.05,1.36),mat('dyaprak',r=.8),.006)]
        me=bpy.data.meshes.new('d');me.from_pydata([(-.56,-.068,-.68),(.56,-.068,-.68),(.56,-.068,.68),(-.56,-.068,.68)],[],[(0,1,2,3)]);uv=me.uv_layers.new()
        for li,u in enumerate(((0,0),(1,0),(1,1),(0,1))):uv.data[li].uv=u
        q=bpy.data.objects.new('d',me);C.objects.link(q);q.data.materials.append(mat('dtex',r=.8,tex='/home/claude/lobi/tex/isim.png'));df.append(q)
        for i in range(13):df.append(halka((-.5+i*.0835,-.03,.69),.05,.008,altin,(0,PI/2,0)))
        don(df,(0,.42,1.06),(ra(-10),0,ra(4)),1.05)
        for h_,p_,r_,s_,t_ in(('K',(-.56,-.38,.5),'#e23b4a',.38,(0,0,ra(-16))),('A',(-.12,-.55,.44),'#ffb020',.27,(0,0,ra(8))),('Z',(.27,-.5,.44),'#2fc389',.27,(0,0,ra(-7)))):kup(h_,p_,r_,s_,t_)
        E=bpy.data.objects.new('k',None);C.objects.link(E);L=1.0;r=.055
        for q in(sil((0,0,0),r,L,mat('kalm','#ffd24a',.25,0,.7),.004,6),sil((0,0,L/2+.05),r*1.04,.1,altin,.004,32),sil((0,0,L/2+.13),r*.98,.08,mat('silgi','#ff8f9e',.7),.02,32),sil((0,0,-L/2-.09),r*.02,.18,ahsap('kalemuc','#d9ab73','#efcf9f',.6,0),0,6,r2=r)):q.parent=E
        E.location=(.66,-.2,.92);E.rotation_euler=(ra(-10),ra(20),0)
        me=0
    if AD=='blof':
        bardak((-.46,.12,.31),(0,0,ra(-8)),1.35);bardak((.8,.3,.68),(ra(78),0,ra(-38)),1.2,'#1c2a4a')
        for p_,s_,rt,u_,o_,g_ in(((-.02,-.42,.42),.24,(0,0,.5),5,1,4),((.3,-.6,.41),.22,(0,0,-.3),5,3,1),((-.36,-.62,.41),.22,(0,0,.15),5,4,6),((.02,-.36,.655),.21,(0,0,-.35),5,6,3),((.62,-.42,.41),.22,(0,0,.9),2,1,3)):zarT(p_,s_,rt,u_,o_,g_)
        balon('Yalan!',(.55,-.1,1.9),'#e23b4a','#ffffff',1.05,-1,.8,.23);balon('Beş tane beş',(-.45,.05,1.6),'#ffffff','#3f0c0c',1,1,1.12,.19)
        poz=.45
    salonKamera(kart,1.36);
    cek('son-'+IS,False,poz)
if AD=='zarlar':
    dunya((.95,.92,.9),.45);v=Vector((0,-math.cos(ra(62)),math.sin(ra(62))));cd,co=kamera('ORTHO',tuple(v*8),(0,0,0));cd.ortho_scale=1.72
    isik((-2.6,-2.4,4.6),(0,0,0),330,'#fff0da',1.8);isik((3,-1.6,3),(0,0,0),80,'#cfe4ff',2.4)
    on={1:2,2:1,3:2,4:1,5:1,6:2};sg={1:3,2:3,3:1,4:2,5:3,6:3}
    for n in range(1,7):E=zarT((0,0,0),1,(0,0,ra(-9)),n,on[n],sg[n]);cek('zar%d'%n,True,.2);temizle(E)
if AD=='bardak':
    dunya((.9,.88,.95),.5);cd,co=kamera('ORTHO',(0,-6,2.0),(0,0,.36));cd.ortho_scale=1.02;isik((-2.4,-3,3),(0,0,.3),260,'#fff0da',1.6);isik((3,-1.6,2),(0,0,.3),90,'#ff8a7a',2)
    # masada ters duran bardak
    E=bardak((0,0,.69),(PI,0,PI));cek('bardak',True,.35)
if AD=='kosparca':
    dunya((.8,.95,.95),.5);cd,co=kamera('ORTHO',(0,-6,1.2),(0,0,.5));cd.ortho_scale=1.5;isik((-2.4,-3,3),(0,0,.4),260,'#fff0da',1.6);isik((3,-1.6,2),(0,0,.4),110,'#7fe3d4',2)
    tumsek((0,0,-.05));kostebek((0,0,.06),1.1);cek('kosparca',True,.35)
