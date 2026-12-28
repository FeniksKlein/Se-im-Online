"""28.12.2026 · OYUN SALONU SATRANÇ ÇİZİMLERİ (sahne.py'nin malzeme ve salon parçalarını kullanır; pip install bpy numpy scipy pillow)
   python3 satranc.py sahne 936 1152 96   → lobi sahnesi (docs/salon/satranc.webp) · sahne 432 549 128 kart → satranc-k.webp
   python3 satranc.py duz 200 48          → düz görünüm taşları (önden)      · tas: her kare 1x1 birim, 200 piksel
   python3 satranc.py egik 200 48         → 3B görünüm taşları (50° yukarıdan) · tas: 1 birim eninde, 1.9 birim boyunda
   python3 satranc.py tahtaduz 1200 64 | tahtaegik 1200 64  → tahta
   python3 satranc.py topla               → docs/salon/satranc-tas.webp (iki takım tek dosyada) ve tahtalar"""
import sys,os,math
KOK=os.path.dirname(os.path.abspath(__file__));CIK='/home/claude/lobi/r/';DOCS=os.path.join(KOK,'../../docs/salon/')
IS=sys.argv[1]
ADLAR=['P','N','B','R','Q','K'];EG=math.radians(50)   # EG: 3B görünümde bakış yüksekliği
if IS=='topla':
    from PIL import Image,ImageFilter,ImageChops
    import numpy as np
    n=200;s=Image.new('RGBA',(6*n,2*n+2*380))
    def duz(q,r):
        # düz taş: ince koyu kontur + yumuşak gölge (beyaz taş açık karede de okunur)
        a=q.getchannel('A');k=a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.1));g=ImageChops.offset(a.filter(ImageFilter.GaussianBlur(7)),3,6)
        t=Image.new('RGBA',q.size);t.putalpha(g.point(lambda v:int(v*.42)));c=Image.new('RGBA',q.size,(58,34,12) if r=='w' else (240,226,196));c.putalpha(k.point(lambda v:int(v*(.78 if r=='w' else .34))));t.alpha_composite(c);t.alpha_composite(q);return t
    def egik(q):
        # gölge kare sınırında kesilmesin: kenarlara doğru söner
        a=np.array(q).astype(float);H,W=a.shape[:2];x=np.minimum(np.arange(W),W-1-np.arange(W))/22;y=(H-1-np.arange(H))/26;a[...,3]*=np.clip(x,0,1)[None,:]*np.clip(y,0,1)[:,None];q=Image.fromarray(a.astype('uint8'))
        k=q.getchannel('A').point(lambda v:255 if v>225 else 0).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2));c=Image.new('RGBA',q.size,(48,28,10));c.putalpha(k.point(lambda v:int(v*.5)));c.alpha_composite(q);return c
    for j,r in enumerate('wb'):
        for i,a in enumerate(ADLAR):
            s.paste(duz(Image.open(f'{CIK}duz_{r}{a}.png').convert('RGBA'),r),(i*n,j*n));s.paste(egik(Image.open(f'{CIK}egik_{r}{a}.png').convert('RGBA')),(i*n,2*n+j*380))
    s.save(DOCS+'satranc-tas.webp',quality=86,method=6)
    for a in('tahtaduz','tahtaegik'):Image.open(f'{CIK}{a}.png').save(DOCS+f'satranc-{a}.webp',quality=82,method=6)
    if os.path.exists(CIK+'satranc_936.png'):
        q=Image.open(f'{CIK}satranc_936.png').convert('RGB');q.save(DOCS+'satranc.webp',quality=84,method=6);Image.open(f'{CIK}satranc_kart.png').convert('RGB').save(DOCS+'satranc-k.webp',quality=84,method=6)
    sys.exit()
sys.argv=[sys.argv[0],'yok','8','8','1']+sys.argv[1:]
_k=open(os.path.join(KOK,'sahne.py'),encoding='utf8').read().split("if NE=='tahta':\n    pass")[0];exec(compile(_k,'sahne','exec'))
import numpy as np
from scipy import ndimage as nd
ARG=sys.argv[5:]
VUR,DUV='#ffe2a6','#1a1715'   # siyah ve altın: yeşil Tek Mühür'ün rengi
FIL=mat('sfil','#ecd3a4',.24,0,.8);ABA=mat('saba','#0b080a',.2,0,.9);KEC=mat('kece','#123d30',.95)
ACIKK=mermer('akare','#dcc9a2','#ccb688',.2);KOYUK=mermer('kkare','#1f6a52','#185643',.16)
def tornaS(pr,m,o=1,N=72):
    """profili yumuşak eğriyle sıklaştırıp döndürür; (r,h,1) = keskin köşe"""
    q=[];ek=[]
    for i,p in enumerate(pr):
        q.append((p[0],p[1]))
        if len(p)>2:q.append((p[0]*.999,p[1]+.0006))
    return torna(q,m,(0,0,0),o,N)
TABAN=[(0,0),(.33,0),(.345,.012),(.35,.04),(.34,.075),(.318,.09),(.314,.1),(.318,.112),(.3,.15),(.262,.178),(.235,.19),(.23,.2)]
def grup(l,ad):
    E=bpy.data.objects.new(ad,None);C.objects.link(E)
    for o in l:o.parent=E
    return E
def at_govde(m):
    """yandan at başı: kontur → mesafe alanı → şişirilmiş oyma, yele ve göz kabartması"""
    K=[(-.215,.0),(-.235,.05),(-.2,.13),(-.115,.23),(-.05,.33),(-.055,.385),(-.11,.395),(-.17,.36),(-.225,.325),(-.27,.315),(-.315,.335),(-.335,.385),(-.32,.44),(-.27,.50),(-.215,.565),(-.17,.625),(-.125,.68),(-.095,.715),(-.085,.775),(-.05,.83),(-.02,.775),(.0,.735),(.075,.715),(.15,.66),(.21,.575),(.245,.47),(.255,.35),(.25,.22),(.245,.1),(.25,.04),(.225,.0)]
    n=520;olc=1/n;from PIL import Image,ImageDraw
    # Catmull-Rom ile yuvarlat
    P=np.array(K);t=[]
    for i in range(len(P)):
        a,b,c,d=P[i-1],P[i],P[(i+1)%len(P)],P[(i+2)%len(P)]
        for u in np.linspace(0,1,10,endpoint=False):t.append(.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    g=Image.new('L',(n*4,n*4));ImageDraw.Draw(g).polygon([((x+.5)*n*4,(.95-y)*n*4) for x,y in t],fill=255);M=np.array(g.resize((n,n),Image.LANCZOS))>127
    D=nd.distance_transform_edt(M)*olc;Y,X=np.mgrid[0:n,0:n];x=X*olc-.5;y=.95-Y*olc
    # genişlik: boyunda kalın, burunda ince
    T=np.interp(y,[0,.2,.45,.7,.85],[.2,.175,.15,.105,.05])*np.where(x<-.12,np.interp(x,[-.34,-.12],[.68,1]),1)
    R=np.interp(y,[0,.5,.8],[.14,.13,.07]);k=np.clip(D/R,0,1);H=T*np.sqrt(1-(1-k)**2)
    ciz=lambda pts,w,d:_ciz(pts,w,d)
    def _ciz(pts,w,d):
        nonlocal H
        g=Image.new('L',(n*2,n*2));ImageDraw.Draw(g).line([((a+.5)*n*2,(.95-b)*n*2) for a,b in pts],fill=255,width=int(w*n*2),joint='curve');q=np.array(g.resize((n,n)))/255.;q=nd.gaussian_filter(q,3.2);H=H-d*q*(H>0)
    # yele ayrımı ve tutamlar
    _ciz([(-.0,.7),(.07,.63),(.125,.54),(.15,.43),(.155,.3),(.15,.16),(.15,.06)],.016,.034)
    for a,b,c,d in((.085,.62,.155,.665),(.12,.55,.215,.585),(.145,.46,.25,.485),(.155,.36,.262,.38),(.155,.26,.26,.275),(.152,.16,.255,.17)):_ciz([(a,b),((a+c)/2,(b+d)/2-.012),(c,d)],.013,.022)
    # göz, burun, ağız, yanak
    E=lambda cx,cy,r,h:h*np.exp(-(((x-cx)**2+(y-cy)**2)/(r*r)))
    H=H+(H>0)*(E(-.128,.575,.034,.028)-E(-.128,.575,.013,.03)-E(-.292,.4,.014,.03)+E(-.05,.49,.085,.022)+E(-.12,.62,.03,.014))
    _ciz([(-.33,.365),(-.28,.372),(-.235,.385)],.009,.026);_ciz([(-.045,.41),(-.0,.45),(.02,.52)],.012,.014);_ciz([(-.06,.8),(-.045,.74)],.012,.02)
    H=nd.gaussian_filter(np.maximum(H,0),1.1);H=np.where(M,np.maximum(H,.004),-.01-nd.distance_transform_edt(~M)*olc)[::3,::3]
    from skimage.measure import marching_cubes
    d=np.arange(-.24,.2401,olc*3);vol=H[:,:,None]-np.abs(d)[None,None,:];v,f,_,_=marching_cubes(vol,0)
    v=[(b*3*olc-.5,-(-.24+c*3*olc),.95-a*3*olc) for a,b,c in v];me=bpy.data.meshes.new('at');me.from_pydata(v,[],f.tolist());o=bpy.data.objects.new('at',me);C.objects.link(o)
    for q in me.polygons:q.use_smooth=True
    w=o.modifiers.new('s','SMOOTH');w.factor=.5;w.iterations=4
    o.data.materials.append(m);return o
def tas(tur,renk):
    m=FIL if renk=='w' else ABA;l=[]
    def alt(o=1):
        l.append(tornaS([(a*o,b*o) for a,b in TABAN]+[(0,.2*o)],m));l.append(halka((0,0,.1*o),.318*o,.011*o,altin));l.append(sil((0,0,.002),.325*o,.012,KEC))
    if tur=='P':
        o=.86;alt(o);l.append(tornaS([(.235*o,.17),(.19,.2),(.145,.26),(.112,.34),(.098,.42),(.096,.47),(.12,.485),(.165,.497),(.175,.512),(.165,.53),(.12,.545),(.1,.553),(0,.56)],m));l.append(kure((0,0,.655),.148,m));l.append(halka((0,0,.512),.166,.009,altin))
    if tur=='N':
        alt();g=at_govde(m);g.location=(0.01,0,.175);g.scale=(1.0,1.0,1.0);l.append(g)
    if tur=='B':
        alt();l.append(tornaS([(.24,.18),(.19,.23),(.145,.32),(.115,.45),(.103,.57),(.102,.62),(.13,.635),(.185,.65),(.195,.668),(.185,.688),(.13,.703),(.108,.712),(.125,.73),(.158,.79),(.168,.85),(.155,.92),(.118,.99),(.07,1.045),(.03,1.072),(0,1.078)],m));l.append(kure((0,0,1.102),.044,altin));l.append(halka((0,0,.668),.186,.01,altin))
        k=kutu((.115,0,.955),(.2,.6,.028),m,0,(0,math.radians(-52),0));g=l[-3];b=g.modifiers.new('y','BOOLEAN');b.operation='DIFFERENCE';b.object=k;k.hide_render=True;l.append(k)
    if tur=='R':
        alt();l.append(tornaS([(.25,.18),(.215,.23),(.185,.33),(.172,.45),(.17,.55),(.182,.58),(.225,.605),(.24,.62),(.243,.65),(.243,.79),(.235,.8),(.175,.8),(.17,.79),(.17,.7),(0,.695)],m));l.append(halka((0,0,.6),.215,.011,altin));g=l[-2]
        for i in range(3):
            k=kutu((0,0,.79),(.7,.085,.13),m,0,(0,0,math.pi*i/3+math.pi/6));b=g.modifiers.new('y%d'%i,'BOOLEAN');b.operation='DIFFERENCE';b.object=k;k.hide_render=True;l.append(k)
    if tur=='Q':
        alt(1.04);l.append(tornaS([(.25,.19),(.2,.25),(.152,.36),(.122,.52),(.112,.68),(.112,.73),(.145,.745),(.2,.76),(.21,.78),(.2,.8),(.14,.815),(.118,.825),(.13,.87),(.165,.96),(.215,1.06),(.222,1.075),(.208,1.085),(.165,1.075),(.14,1.075),(.11,1.1),(.05,1.125),(0,1.128)],m));l.append(halka((0,0,.78),.2,.011,altin));l.append(kure((0,0,1.165),.05,altin))
        for i in range(9):
            a=2*math.pi*i/9;l.append(kure((.205*math.cos(a),.205*math.sin(a),1.1),.03,m if i%3 else m));
    if tur=='K':
        alt(1.06);l.append(tornaS([(.255,.19),(.205,.26),(.16,.38),(.13,.55),(.12,.74),(.12,.79),(.152,.805),(.208,.82),(.218,.84),(.208,.862),(.148,.877),(.126,.888),(.138,.93),(.17,1.03),(.2,1.13),(.203,1.15),(.19,1.165),(.13,1.185),(.07,1.215),(0,1.225)],m));l.append(halka((0,0,.84),.208,.011,altin));l.append(halka((0,0,1.142),.2,.008,altin));l.append(kutu((0,0,1.31),(.05,.045,.19),altin,.01));l.append(kutu((0,0,1.325),(.15,.05,.05),altin,.01))
    return grup(l,tur)
def kamera(tip,p,h):
    cd=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cd);C.objects.link(co);S.camera=co;co.location=p;co.rotation_euler=(Vector(h)-Vector(p)).to_track_quat('-Z','Y').to_euler();cd.type=tip;return cd,co
def dunya(r,g):
    wo=bpy.data.worlds.new('w');S.world=wo;wo.use_nodes=True;b=wo.node_tree.nodes['Background'].inputs;b[0].default_value=(*r,1);b[1].default_value=g
def cek(ad,W,H,sp,saydam=False,poz=.35):
    R=S.render;R.engine='CYCLES';R.resolution_x=W;R.resolution_y=H;S.cycles.samples=sp;S.cycles.use_denoising=True;S.cycles.denoiser='OPENIMAGEDENOISE';S.cycles.max_bounces=7;S.cycles.sample_clamp_indirect=6;S.cycles.caustics_reflective=False;S.cycles.caustics_refractive=False;S.cycles.use_adaptive_sampling=True;S.cycles.adaptive_threshold=.03
    R.film_transparent=saydam;R.image_settings.color_mode='RGBA' if saydam else 'RGB';S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=poz;R.image_settings.file_format='PNG';R.filepath=CIK+ad+'.png';bpy.ops.render.render(write_still=True)
def tahtaKur(acik=ACIKK,koyuk=KOYUK,kal=.22):
    """1 birim kareli tahta, ortası (0,0), yüzeyi z=0"""
    l=[kutu((0,0,-kal/2-.03),(9.0,9.0,kal),ceviz,.05)]
    for s in(-1,1):l.append(kutu((s*4.27,0,-.01),(.46,9.0,.09),ceviz,.03));l.append(kutu((0,s*4.27,-.01),(8.09,.46,.09),ceviz,.03))
    for s in(-1,1):l.append(kutu((s*4.03,0,.005),(.045,8.1,.07),altin,.012));l.append(kutu((0,s*4.03,.005),(8.02,.045,.07),altin,.012))
    for a in range(8):
        for b in range(8):
            q=kutu((a-3.5,b-3.5,-.03),(.985,.985,.06),acik if (a+b)%2 else koyuk,.012);bpy.ops.object.transform_apply(location=True,rotation=False,scale=False);l.append(q)   # damarlar kareden kareye değişsin
    l.append(kutu((0,0,-.045),(8.05,8.05,.05),mat('derz','#0a1c16',.6),0));return l
if IS in('duz','egik'):
    n,sp=int(ARG[1]),int(ARG[2]);secili=ARG[3] if len(ARG)>3 else None
    egik=IS=='egik';dunya((.9,.9,.92),.34);W=n;H=n if not egik else int(n*1.9)
    if egik:
        bpy.ops.mesh.primitive_plane_add(size=6);z=bpy.context.object;z.is_shadow_catcher=True
        # kare merkezi (0,0,0) görüntünün altından .62 birim yukarıda
        v=Vector((0,-math.cos(EG),math.sin(EG)));yk=Vector((0,math.sin(EG),math.cos(EG)));m0=yk*(1.9/2-.62);cd,co=kamera('ORTHO',tuple(m0+v*12),tuple(m0));cd.ortho_scale=1.9
    else:
        e=math.radians(13);v=Vector((0,-math.cos(e),math.sin(e)));cd,co=kamera('ORTHO',(0,0,1),(0,0,0));cd.ortho_scale=1
    isik((-3.2,-3.2,5.2),(0,0,.5),430,'#fff0da',2.2);isik((3.6,-2.2,3),(0,0,.5),120,'#cfe4ff',2.4);isik((1.6,3.6,3.6),(0,0,.7),260,'#d8ffe9',1.4)
    BOY={'P':.8,'N':1.0,'B':1.15,'R':.8,'Q':1.22,'K':1.42}
    for r in 'wb':
        for a in ADLAR:
            if secili and r+a not in secili.split(','):continue
            E=tas(a,r)
            if a=='N' and egik:E.rotation_euler=(0,0,math.radians(-24))
            if a=='B':E.rotation_euler=(0,0,math.radians(-35 if egik else -20))
            if not egik:
                # düz takım: piyon küçük, şah büyük ama hepsi kareye sığar
                o={'P':.9,'N':.86,'B':.755,'R':.94,'Q':.735,'K':.64}[a];E.scale=(o*{'K':1.42,'Q':1.26,'B':1.24,'P':1.08}.get(a,1.02),)*2+(o,);b=BOY[a]*o
                yk=Vector((0,math.sin(e),math.cos(e)));m0=yk*(.425);co.location=m0+v*8;co.rotation_euler=(m0-(m0+v*8)).to_track_quat('-Z','Y').to_euler()
            else:E.scale=(1.12,1.12,1.0)
            cek(f'{IS}_{r}{a}',W,H,sp,True,.3 if r=='w' else .6)
            for o in list(E.children)+[E]:bpy.data.objects.remove(o,do_unlink=True)
if IS in('tahtaduz','tahtaegik'):
    n,sp=int(ARG[1]),int(ARG[2]);egik=IS=='tahtaegik';tahtaKur();dunya((.7,.8,.95),.5)
    isik((-7,6,9),(0,0,0),1500,'#fff0da',4);isik((7,-6,9),(0,0,0),500,'#d5e8ff',5)
    v=Vector((0,-math.cos(EG),math.sin(EG))) if egik else Vector((0,-1e-4,1));cd,co=kamera('ORTHO',tuple(v*20),(0,0,0));cd.ortho_scale=9.04
    if not egik:co.rotation_euler=(0,0,0);co.location=(0,0,20)
    cek(IS,n,n if not egik else int(n*.8),sp,True,.25)
if IS=='sahne':
    W,H,sp=int(ARG[1]),int(ARG[2]),int(ARG[3]);salon(VUR,DUV)
    o=.205;T=bpy.data.objects.new('t',None);C.objects.link(T)
    for q in tahtaKur():q.parent=T
    T.location=(0,.08,.92);T.scale=(o,o,o);T.rotation_euler=(math.radians(27),0,0)
    kutu((0,.12,.82),(1.5,1.4,.05),koyu,.02,(math.radians(27),0,0));kutu((0,.5,.6),(1.3,.12,.75),koyu,.03);kutu((0,-.5,.4),(1.3,.1,.2),koyu,.02)
    D=['r..q.rk.','pp..bppp','..n.....','..pp....','....P...','..NQ.N..','PPP..PPP','R.B..RK.']
    for j,s in enumerate(D):
        for i,c in enumerate(s):
            if c=='.':continue
            E=tas(c.upper(),'w' if c.isupper() else 'b');E.parent=T;E.location=(i-3.5,3.5-j,0);E.scale=(1.05,1.05,1.05)
            if c in 'nN':E.rotation_euler=(0,0,math.radians(-20 if c=='N' else 200))
    # büyük şah ve vezir: iki yanda heykel gibi
    for a,r,x,y,b,d in(('K','w',-.93,-1.3,.6,0),('Q','b',.93,-1.3,.63,0)):
        E=tas(a,r);E.location=(x,y,0);E.scale=(b,b,b)
    isik((0,-1.6,2.9),(0,-.1,.5),70,'#fff1dd',.9);isik((-1.4,.7,1.9),(0,0,.5),26,VUR,.6);isik((1.4,.7,1.9),(0,0,.5),26,VUR,.6)
    # sarkıt pirinç avize halkası
    for R_,z in((.46,2.5),(.3,2.62)):
        halka((0,.1,z),R_,.014,altin);halka((0,.1,z-.022),R_,.009,mat('avize','#fff0cf',.5,em=9))
    for a in range(3):
        t=a*2*math.pi/3+.5;boru([(.46*math.cos(t),.1+.46*math.sin(t),2.5),(.24*math.cos(t),.1+.24*math.sin(t),2.8),(.08*math.cos(t),.1+.08*math.sin(t),3.1),(0,.1,3.4)],.005,altin)
    sil((0,.1,3.9),.01,1.1,altin,v=16);isik((0,.05,2.4),(0,0,.5),30,'#ffe6bd',.7)
    wo=bpy.data.worlds.new('w');S.world=wo;wo.use_nodes=True;wo.node_tree.nodes['Background'].inputs[0].default_value=(.02,.03,.045,1);wo.node_tree.nodes['Background'].inputs[1].default_value=.9
    cd,co=kamera('PERSP',(0,-6.4,2.35),(0,.6,1.36));cd.sensor_fit='HORIZONTAL';cd.lens=36*7.55/3.24
    cd.shift_y=-.05
    if len(ARG)>4:cd.lens*=1.22;cd.shift_y=-.3;co.location=(0,-6.4,2.6)   # kart: tahta üst yarıda, yazı altta
    cek(f'satranc_{ARG[4] if len(ARG)>4 else W}',W,H,sp)
