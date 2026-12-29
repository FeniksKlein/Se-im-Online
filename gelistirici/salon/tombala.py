# Yılbaşı Tombalası çizimleri (29.12.2026). Yardımcılar muhur.py'den alınır; yazı tipi /home/claude/lobi/tex/kurul700.otf (docs/index.html'deki gömülü yazıdan çıkarılır).
# python3 tombala.py tombala 936 1152 40 · perde 936 1152 32 · fici 420 420 40 (ekranda "tas") · cam|kure|rozet 480 480 48 · odakure 520 520 64 · odacam 760 760 48
# Çıktı /home/claude/lobi/r/<ad>.png; paketleme: tombala_paket.py
import sys,os
K=os.path.join(os.path.dirname(os.path.abspath(__file__)),'muhur.py')
src=open(K,encoding='utf8').read()
exec(compile(src[:src.index("if NE in('tahta','masa','damga'):")],'on','exec'))
exec(compile(src[src.index('def yuvkutu('):src.index("kag=mat('kagitk'")],'orta','exec'))
exec(compile(src[src.index("kag=mat('kagitk'"):src.index("def sayikart(")],'r','exec'))
random.seed(11)
AG=lambda:ahsap('kayin','#b57a3d','#ecc58c',.34,.55,(2.4,2.4,9))
def fici(p,t,o=1,rot=(0,0,0),yz=True):
    """tahta tombala taşı: yüzü -y'ye bakar"""
    E=bpy.data.objects.new('f',None);C.objects.link(E);l=[]
    pr=[(0,-.17),(.135,-.17),(.15,-.16),(.168,-.08),(.174,0),(.168,.08),(.15,.16),(.135,.17),(.128,.163),(0,.163)]
    g=torna(pr,AG(),(0,0,0));g.rotation_euler=(math.pi/2,0,0);l.append(g)
    h=halka((0,-.1635,0),.112,.0045,kir,(math.pi/2,0,0));l.append(h)
    for y in(-.1,.1):l.append(halka((0,y,0),.1665,.004,ahsap('yanik','#3a1a0a','#5a2a12'),(math.pi/2,0,0)))
    if yz:l.append(yazi(t,(0,-.1655,0),.15 if len(t)>1 else .175,mur,ex=.002))
    for q in l:q.parent=E
    E.location=p;E.rotation_euler=rot;E.scale=(o,o,o);return E
def cam_agac(p,o=1,sus=True):
    E=bpy.data.objects.new('a',None);C.objects.link(E);l=[]
    ye=mat('igne','#0f6b3f',.55,0,.25,sheen=.4);ks=mat('karb','#f3f7ff',.6,sheen=.5)
    l.append(sil((0,0,.08),.05,.18,ahsap('govde','#3a1a0a','#6d3b1f'),.004,24))
    kat=[(.42,.16,.42),(.35,.38,.38),(.27,.58,.34),(.18,.77,.30)]
    for r,z,h in kat:
        N=60;me=bpy.data.meshes.new('d');v=[(0,0,z+h)];f=[]
        for k,(q,dz) in enumerate(((.5,h*.42),(1,0),(.86,-.012),(0,.03))):
            for i in range(N):
                a=2*math.pi*i/N;d=r*q*(1+(.07*math.sin(a*10) if k else .03*math.sin(a*10)));v.append((d*math.cos(a),d*math.sin(a),z+dz+(.018*math.sin(a*10+1.5) if k in(1,2) else 0)))
        for i in range(N):f.append((0,1+i,1+(i+1)%N))
        for k in range(3):
            for i in range(N):f.append((1+k*N+i,1+(k+1)*N+i,1+(k+1)*N+(i+1)%N,1+k*N+(i+1)%N))
        me.from_pydata(v,[],f);ob=bpy.data.objects.new('d',me);C.objects.link(ob);bit(ob,ye);l.append(ob)
        if sus:
            n=max(5,int(r*24))
            for i in range(n):
                a=2*math.pi*i/n+z*3;R_=r*1.0
                c=['#ffcf5a','#ff3b4e','#fff1c9'][i%3];l.append(kure((R_*math.cos(a),R_*math.sin(a),z-.012),.027,mat('top'+c,c,.14,.35 if i%3 else 1,.6,em=.5 if i%3!=1 else .15)))
            pts=[]
            for i in range(25):
                a=2*math.pi*i/24;w=.5+.1*math.sin(a*3);pts.append((r*.62*math.cos(a),r*.62*math.sin(a),z+h*.36+.02*math.sin(a*4)))
            for i in range(0,24,2):l.append(kure((pts[i][0]*1.04,pts[i][1]*1.04,pts[i][2]-.01),.012,mat('isi','#ffe3a0',.4,em=14)))
    bpy.ops.mesh.primitive_circle_add(vertices=10,radius=.1,fill_type='NGON',location=(0,0,1.12),rotation=(math.pi/2,0,0));y=bpy.context.object
    for i,q in enumerate(y.data.vertices):
        if i%2:q.co*=.45
    y.modifiers.new('s','SOLIDIFY').thickness=.03;bit(y,mat('yildiz','#ffcf5a',.2,1,em=.5),.004);l.append(y)
    for q in l:
        if q.parent is None:q.parent=E
    E.location=p;E.scale=(o,o,o);return E
def paket(p,s,renk,kur,rot):
    E=bpy.data.objects.new('p',None);C.objects.link(E);w,d,h=s;m=mat('pk'+renk,renk,.32,0,.5);k=mat('kr'+kur,kur,.25,.7 if kur=='#e9c06a' else 0,.5)
    l=[kutu((0,0,h/2),(w,d,h),m,.008),kutu((0,0,h/2),(w*.16,d*1.015,h*1.01),k,.003),kutu((0,0,h/2),(w*1.015,d*.16,h*1.01),k,.003)]
    for s_ in(-1,1):q=halka((s_*w*.16,0,h+.035),w*.14,.016,k,(math.pi/2,s_*.5,0));q.scale=(1,.62,1);l.append(q)
    for q in l:q.parent=E
    E.location=p;E.rotation_euler=(0,0,rot)
KOY=mat('bordok','#5a0d1a',.3,0,.7)
if NE in('tombala','perde'):
    v,d='#ff6b5e','#4d0b18';salon(v,d)
if NE=='tombala':
    # pirinç tel küre
    cx,cy,cz,Rk=0,.36,1.36,.56
    for i in range(9):halka((cx,cy,cz),Rk,.0085,altin,(math.pi/2,0,math.pi*i/9)) if 0 else None
    for i in range(10):
        q=halka((cx,cy,cz),Rk,.008,altin);q.rotation_euler=(math.pi*i/10,0,0)
    for f in(-.36,0,.36):q=halka((cx+f,cy,cz),math.sqrt(Rk*Rk-f*f),.008,altin);q.rotation_euler=(0,math.pi/2,0)
    for s in(-1,1):
        sil((s*Rk,cy,cz),.06,.05,altin,.01,48,(0,math.pi/2,0));boru([(s*(Rk+.03),cy,cz),(s*(Rk+.09),cy,cz-.1),(s*(Rk+.1),cy,cz-.5),(s*(Rk+.02),cy,.5),(s*(Rk+.02),cy,.36)],.026,altin)
    kutu((0,cy,.38),(1.5,.46,.13),ceviz,.02);kutu((0,cy-.235,.38),(1.4,.01,.05),altin,.004)
    boru([(Rk,cy,cz),(Rk+.2,cy,cz),(Rk+.21,cy,cz+.02),(Rk+.21,cy,cz+.2)],.016,altin);sil((Rk+.27,cy,cz+.21),.034,.15,ceviz,.012,32,(0,math.pi/2,0))
    nn=['12','45','8','33','71','60','27','5','84','19','66','38','90','2','54','77','41','16'];poz=[]
    dene=0
    while len(poz)<18 and dene<60000:
        dene+=1;x,y,z=[random.uniform(-.5,.5) for _ in range(3)];z=z*.72-.2+dene/60000*.25
        if math.sqrt(x*x+y*y+z*z)>Rk-.135:continue
        if all((x-a)**2+(y-b)**2+(z-c)**2>.222**2 for a,b,c in poz):poz.append((x,y,z))
    for t,(x,y,z) in zip(nn,poz):fici((cx+x,cy+y,cz+z),t,.7,(random.uniform(-.3,.25),random.uniform(-.6,.6),random.uniform(-.4,.4)))
    # öndeki kart ve taşlar
    E=bpy.data.objects.new('kt',None);C.objects.link(E);l=[yuvkutu((0,0,0),(1.24,.5,.022),kag,.035,.005),cerceve((0,0,.0125),1.17,.43,.004,altin,.025)]
    KR=[['4','','21','','45','','62','','88'],['','13','','37','','50','','71','90'],['8','','29','','49','57','','76','']]
    for r in range(3):
        for c in range(9):
            t=KR[r][c];x=(c-4)*.124;y=(1-r)*.132
            l.append(yuvkutu((x,y,.0125),(.112,.12,.006),mat('hucre','#fffaf0',.6) if t else KOY,.014,.001))
            if t:l.append(yazi(t,(x,y,.0165),.088,mur,(0,0,0),.001))
    for q in l:q.parent=E
    E.location=(-.06,-.27,.55);E.rotation_euler=(math.radians(62),0,math.radians(3))
    fici((.62,-.5,.47),'20',1.0,(math.radians(-12),0,math.radians(14)));fici((-.7,-.52,.45),'27',.82,(math.radians(-10),0,math.radians(-22)));fici((.3,-.74,.41),'7',.56,(math.radians(-10),0,.25))
    cam_agac((-1.18,.62,.0),1.25);cam_agac((1.2,.62,.0),1.05)
    paket((-.98,-.2,0),(.3,.3,.26),'#0f6b4a','#e9c06a',.4);paket((1.0,-.2,0),(.34,.3,.22),'#c81e2c','#f7efe0',-.35)
    isik((0,-1.2,2.8),(0,.3,1.2),45,'#ffe9c8',.7)
cd=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cd);C.objects.link(co);S.camera=co
wo=bpy.data.worlds.new('w');S.world=wo;wo.use_nodes=True;wb=wo.node_tree.nodes['Background'];wb.inputs[0].default_value=(.02,.024,.05,1);wb.inputs[1].default_value=.9
sf=NE not in('tombala','perde')
if not sf:
    co.location=(0,-6.4,2.35);co.rotation_euler=(Vector((0,.6,1.36))-co.location).to_track_quat('-Z','Y').to_euler();cd.sensor_fit='HORIZONTAL';cd.lens=36*7.55/3.24
else:
    wb.inputs[0].default_value=(.35,.36,.42,1);wb.inputs[1].default_value=.55
    def bak(o_,h,ol):cd.type='ORTHO';cd.ortho_scale=ol;co.location=o_;co.rotation_euler=(Vector(h)-Vector(o_)).to_track_quat('-Z','Y').to_euler()
    if NE=='fici':
        fici((0,0,0),'',1,(0,0,0),False);bak((0,-3,0),(0,0,0),.36)
        co.location=(0,-3,.0)
        isik((-.9,-1.6,1.4),(0,0,0),26,'#fff0d8',.6);isik((1.2,-1.5,-.2),(0,0,0),8,'#ffd0c0',.8)
    ODA=NE in('odacam','odakure')
    if NE in('cam','odacam'):
        cam_agac((0,0,.16));sil((0,0,.1),.17,.2,mat('saksi','#c81e2c',.25,0,.7),.012,64,r2=.21);halka((0,0,.2),.208,.01,altin);bak((0,-4,1.3),(0,0,.67),1.42)
        isik((-1.6,-2.2,2.6),(0,0,.6),85,'#fff0d8',1);isik((1.7,-1.6,1.4),(0,0,.6),30,'#ffc9b0',1);isik((0,1.8,2),(0,0,.7),50,'#ff8a7a',.8)
    if NE in('kure','odakure'):
        torna([(0,0),(.36,0),(.37,.02),(.36,.06),(.33,.08),(.31,.17),(.3,.2),(0,.2)],ceviz,(0,0,0));halka((0,0,.195),.303,.014,altin);halka((0,0,.05),.362,.008,altin);yazi('2027',(0,-.335,.118),.1,altin,(math.radians(80),0,0),.004)
        kr=mat('karz','#f4f8ff',.7,sheen=.6);torna([(.0,.0),(.29,.0),(.27,.04),(.18,.075),(0,.09)],kr,(0,0,.2))
        cam_agac((.1,.05,.26),.4,True);cam_agac((-.15,.12,.26),.27,False)
        # karlı küçük ev (Anıtkabir ya da anıt ödüle bağlanmaz: Meydan kuralı)
        bx,by,bz=-.06,-.13,.285;dv=mat('evd','#a8452c',.6,em=.12);pn=mat('pen','#ffd98a',.4,em=5)
        kutu((bx,by,bz+.055),(.17,.13,.11),dv,.004)
        me=bpy.data.meshes.new('cati');me.from_pydata([(-.105,-.085,0),(.105,-.085,0),(.105,.085,0),(-.105,.085,0),(-.105,0,.085),(.105,0,.085)],[],[(0,1,5,4),(2,3,4,5),(1,2,5),(3,0,4),(3,2,1,0)]);q=bpy.data.objects.new('cati',me);C.objects.link(q);q.location=(bx,by,bz+.108);bit(q,kr,.012)
        for x_ in(-.05,.05):kutu((bx+x_,by-.066,bz+.062),(.034,.006,.036),pn,.001)
        kutu((bx,by-.066,bz+.036),(.032,.008,.07),mat('kapi','#3a1a0a',.5),.002);kutu((bx+.06,by+.02,bz+.19),(.026,.026,.07),dv,.002);kutu((bx+.06,by+.02,bz+.228),(.032,.032,.012),kr,.003)
        cz=.52;me=kure((0,0,cz),.355,cam('camk','#ffffff'));sd=me.modifiers.new('k','SOLIDIFY');sd.thickness=.006
        for i in range(90):
            a,b=random.uniform(0,6.28),random.uniform(-.5,1);r=.31*random.random()**.4;z=cz+r*b
            q=math.sqrt(max(0,r*r*(1-b*b)));
            if z>.36:kure((q*math.cos(a),q*math.sin(a),z),random.uniform(.004,.009),mat('tane','#ffffff',.6,em=.7))
        bak((0,-4,1.0),(0,0,.435),.98)
        isik((-1.4,-2,2.4),(0,0,.5),62,'#fff0d8',.7);isik((1.6,-1.4,1.2),(0,0,.5),26,'#ffc9b0',.8);isik((0,1.6,1.8),(0,0,.5),45,'#ffd9b0',.8)
    if NE=='rozet':
        g2=mat('altin2','#e8b94f',.24,1);N=24
        v_=[];
        for i in range(N*2):a=math.pi*i/N;r=.5 if i%2 else .455;v_.append((r*math.cos(a),r*math.sin(a),0))
        me=bpy.data.meshes.new('r');me.from_pydata(v_,[],[tuple(range(N*2))]);q=bpy.data.objects.new('r',me);C.objects.link(q);q.rotation_euler=(math.pi/2,0,0);q.location=(0,.03,0);q.modifiers.new('s','SOLIDIFY').thickness=.05;bit(q,g2,.008,sm=False)
        for s in(-1,1):
            me=bpy.data.meshes.new('k');me.from_pydata([(-.12,0,0),(.12,0,0),(.12,0,-.62),(0,0,-.5),(-.12,0,-.62)],[],[(0,1,2,3,4)]);k=bpy.data.objects.new('k',me);C.objects.link(k);k.location=(s*.16,.09,-.25);k.rotation_euler=(0,-s*.3,0);k.modifiers.new('s','SOLIDIFY').thickness=.02;bit(k,mat('kur','#c81e2c',.45,sheen=.3),.003,sm=False)
        torna([(0,0),(.4,0),(.4,.03),(.385,.04),(.372,.03),(.36,.022),(0,.022)],mat('mine','#8d1020',.18,0,1),(0,.0,0)).rotation_euler=(math.pi/2,0,0)
        halka((0,-.03,0),.385,.014,g2,(math.pi/2,0,0));halka((0,-.025,0),.33,.005,g2,(math.pi/2,0,0))
        yazi('2027',(0,-.03,-.13),.2,g2,ex=.012);yazi('TOMBALA',(0,-.03,-.245),.075,g2,ex=.008);fc=fici((0,-.05,.11),'90',.82,(0,0,0));fc.scale=(.82,.3,.82)
        bak((0,-4,.0),(0,0,-.17),1.5);co.location=(0,-4,-.17+.25)
        isik((-1.4,-2.2,1.8),(0,0,0),70,'#fff0d8',.8);isik((1.6,-1.6,.6),(0,0,0),30,'#ffd9b0',.9);isik((0,-2.6,-1.4),(0,0,0),16,'#ffffff',1.4)
if sf and NE=='odacam':bak((0,-4,.95),(0,0,.67),1.42)
if sf and NE=='odakure':bak((0,-4,1.35),(0,0,.435),1.0)
R=S.render;R.engine='CYCLES';R.resolution_x=W;R.resolution_y=H;S.cycles.samples=SP;S.cycles.use_denoising=True;S.cycles.denoiser='OPENIMAGEDENOISE';S.cycles.max_bounces=7;S.cycles.sample_clamp_indirect=6;S.cycles.caustics_reflective=False;S.cycles.caustics_refractive=False;S.cycles.use_adaptive_sampling=True;S.cycles.adaptive_threshold=.03
if sf:R.film_transparent=True;S.cycles.film_transparent_glass=True
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=.35
R.image_settings.file_format='PNG';R.image_settings.color_mode='RGBA' if sf else 'RGB';R.filepath=f'/home/claude/lobi/r/{NE}.png';bpy.ops.render.render(write_still=True)
