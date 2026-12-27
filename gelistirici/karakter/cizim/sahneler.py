"""Oyun ici sahneler: arka plan ve on plan ayri; oyuncunun karakteri aradaki katmana girer"""
import aksesuar as AK
from aksesuar import *
from aksesuar import mal,kutu,silindir,boru,serit,ekle
YER='/home/claude/kisi/sahne/'; os.makedirs(YER,exist_ok=True)
R=np.random.RandomState
FONT=next(f for f in('/usr/share/fonts/truetype/liberation/LiberationSansNarrow-Bold.ttf','/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf') if os.path.exists(f))
def ahsap(ad,koyu_,acik_,olcek=2.2,puruz=.38,yon='Z',coat=.25):
    m=bpy.data.materials.new(ad); t,b=dugum(m); N=t.nodes.new; L=t.links.new; tc=N('ShaderNodeTexCoord'); mp=N('ShaderNodeMapping'); s=(9,9,.7) if yon=='Z' else (.7,9,9); mp.inputs['Scale'].default_value=tuple(q*olcek for q in s); L(tc.outputs['Object'],mp.inputs[0]); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=1.6; n.inputs['Detail'].default_value=9; n.inputs['Roughness'].default_value=.62; n.inputs['Distortion'].default_value=1.1; L(mp.outputs[0],n.inputs['Vector']); cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.34; e[0].color=(*[(q/255)**2.2 for q in koyu_],1); e[1].position=.68; e[1].color=(*[(q/255)**2.2 for q in acik_],1); L(n.outputs[0],cr.inputs[0]); L(cr.outputs[0],b.inputs['Base Color']); bu=N('ShaderNodeBump'); bu.inputs['Strength'].default_value=.12; bu.inputs['Distance'].default_value=.002; L(n.outputs[0],bu.inputs['Height']); L(bu.outputs[0],b.inputs['Normal']); b.inputs['Roughness'].default_value=puruz; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.2; return m
def isikli(ad,renk,g): m=bpy.data.materials.new(ad); t,b=dugum(m); b.inputs['Emission Color'].default_value=(*[(q/255)**2.2 for q in renk],1); b.inputs['Emission Strength'].default_value=g; b.inputs['Base Color'].default_value=(0,0,0,1); return m
def resimli(ad,arr,g=1.):
    m=bpy.data.materials.new(ad); t,b=dugum(m); ti=t.nodes.new('ShaderNodeTexImage'); ti.image=imaj(ad,arr); t.links.new(ti.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=g; b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Roughness'].default_value=.25; return m
def duzlem(w,h,yer,rot,m):
    bpy.ops.mesh.primitive_plane_add(size=1,location=yer,rotation=rot); o=bpy.context.object; o.scale=(w,h,1); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); return ekle(o,m,0)
def bayrak(x,y,z0,h,m,alt=.2,w=.62,s=1):
    """direkte sarkan kumas"""
    d=mal('dir',(196,160,92),.25,1.); silindir(.016,h,(x,y,z0+h/2),d,24); bpy.ops.mesh.primitive_uv_sphere_add(radius=.035,location=(x,y,z0+h+.03)); ekle(bpy.context.object,d)
    r=R(s); nx,nz=40,40; v=[];f=[]
    for j in range(nz):
        t=j/(nz-1); 
        for i in range(nx):
            u=i/(nx-1); gen=w*(.36+.10*t); xx=x+(.02+u*gen); yy=y-.02+.045*math.sin(u*19+t*1.5+s)*(.5+.5*u)+.02*math.sin(u*41+s); zz=z0+h-.05-(h-alt)*t*(1-.10*u)-.28*u*(1-t)*.6; v.append((xx,yy,zz))
    for j in range(nz-1):
        for i in range(nx-1): a=j*nx+i; f.append((a,a+1,a+nx+1,a+nx))
    me=bpy.data.meshes.new('b'); me.from_pydata(v,[],f); o=bpy.data.objects.new('b',me); bpy.context.scene.collection.objects.link(o); ekle(o,m,1,0,1); return o
def mikrofon(x,y,z,m,boy=.34,yon=.16):
    p=[(x,y,z),(x,y-.005,z+boy*.45),(x*.92,y+yon*.4,z+boy*.85),(x*.80,y+yon,z+boy)]; boru(p,.0042,m); bpy.ops.mesh.primitive_uv_sphere_add(radius=.017,location=(x*.79,y+yon+.012,z+boy+.004)); o=bpy.context.object; o.scale=(1,1.7,1); ekle(o,mal('mk',(16,16,18),.85))
def baslat(sp=int(os.environ.get("SP","56")),w=1000,h=1120): sahne(w,h,sp); s=bpy.context.scene; s.cycles.max_bounces=7; s.render.film_transparent=False; return s
def cek2(ad,on=(),kam=None):
    s=bpy.context.scene
    for o in on: o.visible_camera=False; o.visible_shadow=True
    im=ciz('/tmp/_sh'); im.convert('RGB').save(YER+ad+'_arka.png')
    if on:
        s.render.film_transparent=True
        for o in s.objects:
            if o.type in('MESH','CURVE','CURVES'): o.visible_camera=o in on
        im=ciz('/tmp/_sh'); im.save(YER+ad+'_on.png')
    print('TAMAM',ad,flush=True)
def dunya(renk,g): W=bpy.context.scene.world.node_tree.nodes['Background']; W.inputs[0].default_value=(*renk,1); W.inputs[1].default_value=g
def yeniler(f):
    n=set(bpy.context.scene.objects); f(); return [o for o in bpy.context.scene.objects if o not in n]
def kursu(m1,m2,met,y=-.62,ust=1.13,w=.74):
    def f():
        kutu((w,.42,ust-.05),(0,y,(ust-.05)/2),m1,.012); kutu((w+.10,.50,.045),(0,y,ust-.02),m2,.012); kutu((w-.16,.02,.62),(0,y-.215,.70),m2,.008)
        for sx in(-1,1): kutu((.035,.03,ust-.10),(sx*(w/2-.03),y-.215,(ust-.05)/2),met,.006)
        kutu((w+.10,.012,.012),(0,y-.252,ust-.02),met,.003); a=mal('kgt',(238,236,230),.7)
        for i in range(3): kutu((.21,.297,.002),(-.02+.012*i,y+.02,ust+.004+.0025*i),a,0,(0,0,.06*i-.05))
        k=mal('sy',(20,20,22),.5,.4); mikrofon(-.20,y-.12,ust,k,.30,.17); mikrofon(.20,y-.12,ust,k,.30,.17); g_=mal('su',(240,246,250),.02); g_.node_tree.nodes['Principled BSDF'].inputs['Transmission Weight'].default_value=1; silindir(.030,.10,(.29,y+.02,ust+.052),g_,48,.003)
    return yeniler(f)
# ---------------------------------------------------------------- 1 meclis kursusu
def meclis():
    baslat(); C=ahsap('ceviz',(58,32,18),(128,78,44)); C2=ahsap('ceviz2',(40,22,13),(92,54,31)); P=mal('pir',(206,170,100),.28,1.); KM=mal('kir',(120,24,30),.62,0,0,.5,300,.3); duv=mal('duv',(206,196,180),.8)
    duzlem(14,12,(0,2,0),(0,0,0),mal('hali',(96,28,32),.95,sheen=.4)); duzlem(12,7,(0,4.6,3),(math.pi/2,0,0),C2)
    for i in range(-13,14): kutu((.20,.07,4.6),(i*.265,4.45,2.5),C,.014); 
    for x in(-2.6,2.6): kutu((.05,.05,4.6),(x,4.38,2.5),P,.006)
    kutu((4.6,.9,1.25),(0,2.9,.62),C,.02); kutu((4.7,1.0,.06),(0,2.9,1.28),C2,.016); kutu((4.7,.02,.03),(0,2.39,1.28),P,.004)
    for i in range(-4,5): kutu((.40,.03,.74),(i*.49,2.44,.72),C2,.012)
    for x in(-1.35,0,1.35):
        kutu((.62,.14,.95 if x else 1.3),(x,3.62,1.55 if x else 1.7),KM,.06); kutu((.50,.05,.03),(x,3.55,2.04 if x else 2.36),P,.01); kutu((.21,.3,.006),(x-.05,2.75,1.315),mal('k2',(236,234,228),.7),0); mikrofon(x+.16,2.62,1.31,mal('s3',(20,20,22),.5,.4),.24,.1)
    bayrak(-1.02,3.3,0,2.75,mal('by1',(150,12,24),.55,sheen=.6),.35,.62,1); bayrak(.70,3.3,0,2.75,mal('by2',(150,12,24),.55,sheen=.6),.35,.62,5)
    on=kursu(C,C2,P); h=(0,0,1.45); isik('ana',(-1.7,-2.6,3.3),h,95,1.1,(1,.94,.86)); isik('dol',(2.4,-2.2,2.0),h,36,2.,(.92,.95,1)); isik('ar',(0,.8,4.4),(0,3.2,1.5),210,2.6,(1,.90,.76)); isik('ar2',(-3.4,1.2,3.6),(-1.4,4.4,1.6),110,1.4,(1,.86,.68)); isik('ar3',(3.4,1.2,3.6),(1.4,4.4,1.6),110,1.4,(1,.86,.68)); dunya((.5,.48,.46),.20)
    kamera((.55,-5.2,1.62),(0,0,1.50),112,2.6); cek2('meclis',on)
# ---------------------------------------------------------------- 2 meclis siralari
def siralar():
    baslat(); C=ahsap('cv',(62,34,19),(134,82,46),yon='X'); C2=ahsap('cv2',(40,22,13),(92,54,31),yon='X'); K_=mal('kol',(168,62,28),.55,0,.05,.5,420,.2); P=mal('pir',(206,170,100),.28,1.)
    duzlem(16,16,(0,3,-.2),(0,0,0),mal('hali',(74,30,32),.95)); duzlem(16,8,(0,8.4,3.4),(math.pi/2,0,0),C2)
    for i in range(-20,21): kutu((.26,.10,6),(i*.40,8.25,3),C,.016)
    r_=R(3)
    for s_ in range(4):
        y=1.05+s_*1.25; z=.18+s_*.30; kutu((14,.42,.05),(0,y-.42,z+.80),C2,.012); kutu((14,.05,.78),(0,y-.62,z+.40),C,.010); kutu((14,1.25,.30+s_*.0),(0,y+.2,z-.16),mal('bs',(64,28,28),.95),.01)
        for i in range(-9,10):
            x=i*.70+(s_%2)*.18; kutu((.54,.12,.66),(x,y+.22,z+.92),K_,.05); kutu((.40,.02,.40),(x,y+.155,z+.96),K_,.02); kutu((.10,.05,.10),(x+.18,y-.40,z+.86),mal('pn',(30,30,34),.4,.3),.008)
    def f():
        kutu((3.6,.5,.05),(0,-.52,1.02),C2,.014); kutu((3.6,.05,1.0),(0,-.76,.52),C,.012); kutu((3.6,.012,.014),(0,-.772,1.02),P,.003)
        for x in(-.78,0,.78): mikrofon(x+.18,-.52,1.045,mal('s4',(20,20,22),.5,.4),.20,.12); kutu((.15,.09,.012),(x-.16,-.50,1.052),mal('ek',(24,26,32),.25,.3,.6),.004); kutu((.21,.29,.003),(x+.02,-.50,1.050),mal('kg',(238,236,230),.7),0,(0,0,.08))
    on=yeniler(f); h=(0,0,1.4); isik('ana',(-2.0,-2.6,3.4),h,130,1.4,(1,.94,.86)); isik('dol',(2.6,-2.2,2.2),h,50,2.2,(.92,.95,1)); isik('t1',(0,3,5.2),(0,3.5,0),430,4.5,(1,.92,.80)); isik('t2',(0,6.6,5.4),(0,8,2),260,3.5,(1,.86,.68)); dunya((.5,.48,.46),.18)
    kamera((.55,-5.2,1.62),(0,0,1.42),80,2.4); cek2('siralar',on)
# ---------------------------------------------------------------- 3 televizyon
def studyo_():
    baslat(); y,x=np.mgrid[0:620,0:1240]; u=x/1240; v=y/620; a=np.zeros((620,1240,3)); g=np.exp(-((u-.5)/.42)**2-((v-.45)/.6)**2); a[...,0]=6+16*g; a[...,1]=16+44*g; a[...,2]=54+96*g; r=R(4); im=Image.fromarray(a.clip(0,255).astype(np.uint8)); from PIL import ImageDraw,ImageFilter; k=Image.new('RGBA',im.size); d=ImageDraw.Draw(k)
    for i in range(16): cx=620; rr=80+i*46; d.arc((cx-rr*1.5,310-rr,cx+rr*1.5,310+rr),0,360,fill=(130,200,255,110),width=3)
    for i in range(-9,10): d.line((620+i*70,0,620+i*120,620),fill=(130,200,255,60),width=3)
    for i in range(26): x0=r.randint(0,1240); h_=r.randint(40,230); d.rectangle((x0,620-h_,x0+r.randint(16,44),620),fill=(90,175,255,95))
    im=Image.alpha_composite(im.convert('RGBA'),k.filter(ImageFilter.GaussianBlur(1.2))).convert('RGB'); ek=np.array(im)
    duzlem(5.6,2.8,(0,3.2,1.75),(math.pi/2,0,0),resimli('led',ek,1.15)); cer=mal('cer',(20,24,36),.3,.6); kutu((5.8,.12,.10),(0,3.18,3.2),cer,.01); kutu((5.8,.12,.10),(0,3.18,.32),cer,.01)
    for sx in(-1,1):
        kutu((.9,.10,3.4),(sx*3.35,2.7,1.7),cer,.02,(0,0,sx*-.55)); 
        for j in range(4): kutu((.055,.03,3.0),(sx*(2.80+j*.24),2.25+j*.10,1.7),isikli('neon%d%d'%(sx,j),(226,42,70) if j%2==0 else (90,170,255),7),.01)
    for x_,rk in((-1.42,(226,42,70)),(-1.34,(90,170,255)),(1.42,(226,42,70)),(1.34,(90,170,255)),(-.02,(90,170,255))): kutu((.030,.03,3.2),(x_,2.6,1.75),isikli('nb%g'%x_,rk,5 if abs(x_)>.1 else 0),.006) if abs(x_)>.1 else None
    kutu((2.5,.05,.035),(0,2.9,2.62),isikli('ust1',(130,200,255),3.5),.006); kutu((2.5,.05,.035),(0,2.9,1.02),isikli('ust2',(226,42,70),3.5),.006)
    duzlem(14,12,(0,1,0),(0,0,0),mal('zemin',(16,20,34),.10,0,.8))
    def f():
        B=mal('beyaz',(232,236,244),.16,0,.9); L_=mal('lac',(18,30,72),.18,0,.9); yol=[]; n=60; v=[];fc=[]
        for i in range(n+1):
            t=-1+2*i/n; xx=t*1.75; yy=-.95+.42*t*t; 
            for z,dy in((.0,.12),(.99,0)): v.append((xx,yy+dy,z))
        for i in range(n): a=i*2; fc.append((a,a+2,a+3,a+1))
        me=bpy.data.meshes.new('ms'); me.from_pydata(v,[],fc); o=bpy.data.objects.new('ms',me); bpy.context.scene.collection.objects.link(o); ekle(o,L_,1)
        v=[];fc=[]
        for i in range(n+1):
            t=-1+2*i/n; xx=t*1.80; yy=-1.0+.42*t*t
            for a_,z in((0,1.0),(0,1.045),(.62,1.045),(.62,1.0)): v.append((xx*(1-a_*.10),yy+a_,z))
        for i in range(n):
            for k_ in range(4): a=i*4+k_;b=i*4+(k_+1)%4; fc.append((a,a+4,b+4,b))
        me=bpy.data.meshes.new('mu'); me.from_pydata(v,[],fc); o=bpy.data.objects.new('mu',me); bpy.context.scene.collection.objects.link(o); ekle(o,B,1)
        boru([(1.80*t,-1.012+.42*t*t,.985) for t in np.linspace(-1,1,41)],.010,isikli('ser',(226,42,70),12),False,'POLY')
        for x in(-.62,.40): kutu((.20,.13,.002),(x,-.72,1.049),mal('kar',(236,238,244),.6),0,(0,0,.1)); silindir(.036,.09,(x+.24,-.68,1.092),mal('kup',(236,238,244),.2,0,.6),48,.004)
    on=yeniler(f); h=(0,0,1.4); isik('ana',(-1.8,-2.8,2.9),h,105,1.3,(1,.97,.93)); isik('dol',(2.4,-2.4,2.1),h,46,1.8,(.88,.93,1)); isik('m',(0,-1.8,2.8),(0,-.7,1),40,1.); dunya((.10,.14,.28),.35)
    kamera((.45,-5.2,1.56),(0,0,1.40),94,4.5); cek2('studyo',on)
# ---------------------------------------------------------------- 4 miting
def kalabalik(kisi,y0,y1,n,xg,r_,z=0):
    from temel import ham
    kac={}; out=[]
    for ad in kisi:
        d=ham(ad); m=max(d['mesh'],key=lambda q:len(q['co'])); me=bpy.data.meshes.new('kl'+ad); me.from_pydata(m['co'].tolist(),[],m['li'][m['tri']].tolist()); u=me.uv_layers.new(name='u'); u.data.foreach_set('uv',m['uv'][m['tri'].ravel()].astype(np.float32).ravel())
        for nm in m['mat']:
            f=[q for q in glob.glob(K+f'*/{ad}/Textures/*') if os.path.basename(q).lower().startswith(nm.lower()+'_') and 'color' in q.lower()]; mt=bpy.data.materials.new('kl'+nm); t,b=dugum(mt); b.inputs['Roughness'].default_value=.75
            if f: im=Image.open(f[0]); im=im.convert('RGBA').resize((512,512)); ti=t.nodes.new('ShaderNodeTexImage'); ti.image=imaj('kl'+nm,np.array(im)); t.links.new(ti.outputs[0],b.inputs['Base Color']); 'opacity' in nm and t.links.new(ti.outputs[1],b.inputs['Alpha'])
            me.materials.append(mt)
        me.polygons.foreach_set('material_index',m['mi'].astype(np.int32)); me.shade_smooth(); kac[ad]=me
    for i in range(n):
        o=bpy.data.objects.new('ki%d'%i,kac[kisi[i%len(kisi)]]); bpy.context.scene.collection.objects.link(o); o.location=(xg*(-1+2*(i+.5+r_.rand()*.5-.25)/n) if n<9 else r_.uniform(-xg,xg),r_.uniform(y0,y1),z-r_.uniform(0,.10)); o.rotation_euler=(0,0,math.pi+r_.uniform(-.35,.35)); s=r_.uniform(.96,1.03); o.scale=(s,s,s); out.append(o)
    return out
def miting():
    s=baslat(); W=bpy.context.scene.world; t=W.node_tree; tc=t.nodes.new('ShaderNodeTexCoord'); sp=t.nodes.new('ShaderNodeSeparateXYZ'); cr=t.nodes.new('ShaderNodeValToRGB'); t.links.new(tc.outputs['Generated'],sp.inputs[0]); t.links.new(sp.outputs[2],cr.inputs[0]); e=cr.color_ramp.elements; e[0].position=.0; e[0].color=(1.0,.52,.24,1); e[1].position=.55; e[1].color=(.12,.24,.52,1); q=e.new(.10); q.color=(.95,.60,.42,1); q=e.new(.24); q.color=(.46,.48,.62,1); t.links.new(cr.outputs[0],t.nodes['Background'].inputs[0]); t.nodes['Background'].inputs[1].default_value=1.05
    r_=R(8); tas=mal('tas',(176,150,126),.9); cam=mal('cmm',(60,74,96),.15,.2)
    for i in range(-7,8):
        h=r_.uniform(5,11); x=i*4.2; y=26+r_.uniform(-2,5); kutu((3.9,4,h),(x,y,h/2),mal('b%d'%i,tuple(int(q*r_.uniform(.75,1.05)) for q in (190,160,136)),.9),.02)
        for a in range(4):
            for b in range(int(h/1.5)-1): kutu((.55,.06,.85),(x-1.35+a*.9,y-2.02,1.5+b*1.5),isikli('w%d%d%d'%(i,a,b),(255,196,120),1.6) if r_.rand()<.35 else cam,0)
    zs=.8; ZM=mal('zm',(48,44,48),.7); kutu((9,5,.8),(0,1.4,.40),ZM,.01); KR=(196,22,40); kr=mal('krm',KR,.55,sheen=.3); bz=mal('bzz',(242,240,238),.6)
    from PIL import ImageDraw,ImageFont; im=Image.new('RGB',(1500,1300),KR); d=ImageDraw.Draw(im); [d.polygon([(0,y0_),(0,y0_+h__),(1500,y0_+h__-520),(1500,y0_-520)],fill=c_) for y0_,h__,c_ in((900,120,(170,14,32)),(1120,60,(226,60,76)),(1300,300,(170,14,32)))]; F=ImageFont.truetype(FONT,190)
    for k_,yz_ in enumerate(('BİRLİKTE','KAZANACAĞIZ')): w_=d.textlength(yz_,font=F); g_=min(1.,1330/w_); f2=ImageFont.truetype(FONT,int(190*g_)); d.text((750-d.textlength(yz_,font=f2)/2,70+k_*225),yz_,font=f2,fill=(248,246,244))
    bm=bpy.data.materials.new('pankart'); t_,b_=dugum(bm); ti=t_.nodes.new('ShaderNodeTexImage'); ti.image=imaj('pn',np.array(im)); t_.links.new(ti.outputs[0],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.6; duzlem(2.55,2.21,(0,2.6,zs+1.92),(math.pi/2,0,0),bm); kutu((2.68,.06,2.34),(0,2.66,zs+1.92),mal('crc',(60,58,62),.5,.6),.01)
    met=mal('trs',(170,174,182),.3,1.)
    for sx in(-1,1):
        for a,b in((0,0),(.28,0),(0,.28),(.28,.28)): silindir(.026,5.2,(sx*(1.62+a),2.6+b,zs+2.4),met,16)
        for z in np.arange(.2,5,.42): boru([(sx*1.62,2.6,zs+z-.2),(sx*1.90,2.6,zs+z+.2)],.012,met,False,'POLY')
        bayrak(sx*1.28-.12,1.9,zs,2.35,mal('mb%d'%sx,(200,20,38) if sx<0 else (240,238,236),.55,sheen=.5),.5,.66,3+sx)
    kr_on=[]
    def f():
        o=kursu(mal('kp',(236,234,232),.4,0,.3),mal('kp2',(190,20,38),.4,0,.3),met,-.62,1.13,.66)
        for q in o: q.location.z+=zs
        L_=['Male_Adult_12','Female_Adult_01','Male_Adult_08','Female_Adult_05','Male_Adult_13','Female_Adult_02','Business_Male_06','Female_Adult_14','Male_Adult_14','Male_Adult_02']; kalabalik(L_,-3.3,-2.6,7,1.25,R(2)); kalabalik(L_[::-1],-2.55,-1.7,9,1.7,R(5))
        for x,y,z,s_ in((-.86,-2.2,2.02,1),(.62,-2.0,2.05,2),(1.02,-2.4,1.95,3)):
            silindir(.007,.62,(x,y,z-.14),mal('cbk',(216,196,160),.6),12); v=[];fc=[]
            for i in range(17):
                for j in range(9): u=i/16; w=j/8; v.append((x+.01+u*.40,y+.03*math.sin(u*9+s_)*u,z+.16-w*.26-.02*math.sin(u*7+s_)))
            for i in range(16):
                for j in range(8): a=i*9+j; fc.append((a,a+9,a+10,a+1))
            me=bpy.data.meshes.new('fl'); me.from_pydata(v,[],fc); o=bpy.data.objects.new('fl',me); bpy.context.scene.collection.objects.link(o); ekle(o,mal('flm%d'%s_,(206,24,42) if s_!=2 else (242,240,238),.6),1)
    on=yeniler(f); h=(0,0,zs+1.45); isik('ana',(-2.6,-3.4,4.8),h,170,1.6,(1,.84,.66)); isik('dol',(3,-3,3),h,70,2.5,(.80,.88,1)); isik('sah',(0,.2,5),(0,2.6,2.6),130,2.2,(1,.92,.84)); isik('kal',(1.5,-5.6,4.6),(0,-2.4,1.6),110,3.,(1,.80,.62)); isik('kar',(2.8,2.0,4.2),(0,-1.2,1.9),190,1.2,(1,.72,.46))
    kamera((.55,-5.4,1.95),(0,0,zs+1.30),84,3.2); cek2('miting',on)
# ---------------------------------------------------------------- 5 makam odasi
def oda():
    baslat(); C=ahsap('c1',(70,40,23),(142,90,54)); C2=ahsap('c2',(44,25,15),(98,58,34)); P=mal('pir',(206,170,100),.28,1.); r_=R(6)
    duzlem(10,10,(0,1,0),(0,0,0),ahsap('prk',(84,54,34),(150,104,68),1.2,.22,'X',.5)); duzlem(9,4,(0,3.2,2),(math.pi/2,0,0),mal('dvr',(214,206,190),.9))
    for x in np.arange(-3.6,3.7,.9): kutu((.82,.04,1.1),(x,3.17,.62),C,.012); kutu((.60,.02,.82),(x,3.14,.62),C2,.014)
    kutu((9,.07,.06),(0,3.15,1.20),C2,.012); kutu((9,.08,.14),(0,3.15,.07),C2,.012); kutu((9,.10,.12),(0,3.14,3.0),C2,.02)
    # kitaplik
    kx=-1.35; kutu((1.7,.34,2.55),(kx,3.0,1.28),C2,.012)
    for i in range(5):
        z=.26+i*.48; kutu((1.56,.04,.42),(kx,2.835,z+.21),mal('ic',(28,17,11),.8),0); x=kx-.76
        while x<kx+.70:
            w=r_.uniform(.028,.062); h_=r_.uniform(.25,.36); c_=[(96,26,30),(28,44,78),(36,70,54),(150,112,60),(60,44,36),(196,186,168)][r_.randint(6)]
            if r_.rand()<.90: kutu((w-.003,.20,h_),(x+w/2,2.80,z+h_/2+.01),mal('kt',c_,.6),.003,(0,r_.uniform(-.03,.03),0)); kutu((w-.002,.004,.012),(x+w/2,2.697,z+h_*.8),P,0)
            x+=w+(.10 if r_.rand()<.06 else 0)
        kutu((1.62,.30,.035),(kx,2.86,z-.01),C,.006)
    # pencere
    y_,x_=np.mgrid[0:400,0:300]; g=np.zeros((400,300,3)); t_=y_/400; g[...,0]=170+60*t_; g[...,1]=205+30*t_; g[...,2]=240-10*t_; u=(np.sin(x_/300*9)*14+np.sin(x_/300*23+1)*6+255)<y_; g[u]=(116,140,110); u2=(np.sin(x_/300*6+2)*18+312)<y_; g[u2]=(82,112,80); duzlem(1.3,1.75,(1.55,3.16,1.95),(math.pi/2,0,0),resimli('pen',g.astype(np.uint8),2.6)); 
    for a in((-.66,0,.07,1.86),(.66,0,.07,1.86),(0,0,.04,1.80)): kutu((a[2],.06,a[3]),(1.55+a[0],3.12,1.95),mal('pb',(240,238,232),.4),.008)
    for z in(1.04,2.86): kutu((1.42,.06,.07),(1.55,3.12,z),mal('pb2',(240,238,232),.4),.008)
    pr=mal('per',(112,30,38),.7,sheen=.6)
    for sx in(-1,1):
        v=[];f=[]
        for i in range(50):
            u=i/49
            for j in range(12): w=j/11; v.append((1.55+sx*(.60+u*.42),2.98+.045*math.sin(u*32),3.0-w*2.9))
        for i in range(49):
            for j in range(11): a=i*12+j; f.append((a,a+1,a+13,a+12))
        me=bpy.data.meshes.new('pr'); me.from_pydata(v,[],f); o=bpy.data.objects.new('pr',me); bpy.context.scene.collection.objects.link(o); ekle(o,pr,1)
    bayrak(.30,2.75,0,2.35,mal('by',(150,12,24),.55,sheen=.6),.35,.56,2); KL=mal('klt',(26,22,22),.42,0,.2,.45,420); kutu((.66,.16,.95),(.0,.62,1.02),KL,.07)
    def f():
        kutu((2.6,.86,.06),(0,-.72,.80),C2,.014); kutu((2.5,.05,.76),(0,-1.08,.39),C,.012); kutu((2.6,.014,.02),(0,-1.152,.80),P,.003)
        for sx in(-1,1): kutu((.95,.02,.54),(sx*.62,-1.11,.42),C2,.014)
        kutu((.30,.21,.02),(-.48,-.78,.845),mal('dos',(96,22,32),.5,0,.2,.4,500),.004,(0,0,.12)); kutu((.21,.297,.003),(.05,-.80,.834),mal('kg',(240,238,232),.7),0,(0,0,-.05)); kutu((.26,.05,.065),(-.02,-1.05,.862),P,.006,(-.3,0,0)); silindir(.075,.02,(.86,-.70,.84),P,48,.004); silindir(.010,.34,(.86,-.70,1.01),P,20); bpy.ops.mesh.primitive_cone_add(radius1=.15,radius2=.085,depth=.17,location=(.86,-.70,1.24),vertices=64,end_fill_type='NOTHING'); ekle(bpy.context.object,isikli('abj',(255,214,150),1.9)); silindir(.028,.10,(.50,-.62,.88),mal('kl',(22,22,26),.3,.2,.6),32,.004)
        for a in range(3): boru([(.50+.008*a,-.62,.90),(.51+.02*a-.02,-.62,.90+.12)],.0035,mal('km%d'%a,[(30,40,90),(150,30,36),(206,170,100)][a],.3),False,'POLY')
        k=mal('tel',(24,24,28),.35,0,.5); kutu((.17,.21,.045),(-.92,-.66,.852),k,.012); kutu((.05,.21,.035),(-.97,-.66,.895),k,.014)
    on=yeniler(f); h=(0,0,1.4); isik('ana',(-1.9,-2.6,2.7),h,85,1.2,(1,.93,.85)); isik('dol',(2.4,-2.2,2.),h,38,2.,(.90,.94,1)); isik('pen',(1.5,2.6,2.3),(-.6,-.5,1.),75,1.1,(.92,.96,1)); isik('tv',(0,1.2,2.95),(0,1.9,0),70,2.2,(1,.90,.78)); dunya((.55,.53,.50),.24)
    kamera((.55,-5.2,1.55),(0,0,1.36),96,3.); cek2('oda',on)
# ---------------------------------------------------------------- 6 parti kadrosu
def kadro():
    baslat(); from PIL import ImageDraw,ImageFont; KR=(150,16,34); im=Image.new('RGB',(2000,1200),KR); d=ImageDraw.Draw(im); F=ImageFont.truetype(FONT,58)
    def yaprak(cx,cy,r,rk):
        d.ellipse((cx-r*.62,cy-r*1.0,cx+r*.62,cy+r*.24),fill=rk); d.ellipse((cx-r*1.0,cy-r*.55,cx+r*.05,cy+r*.45),fill=rk); d.ellipse((cx-r*.05,cy-r*.55,cx+r*1.0,cy+r*.45),fill=rk); d.polygon([(cx-r*.11,cy),(cx+r*.11,cy),(cx+r*.17,cy+r*1.05),(cx-r*.17,cy+r*1.05)],fill=rk)
    for j in range(6):
        for i in range(-1,7):
            cx=i*380+(j%2)*190+40; cy=j*210+90; yaprak(cx,cy-6,34,(236,226,224)); d.text((cx+52,cy-34),'ÇINAR PARTİSİ',font=ImageFont.truetype(FONT,34),fill=(236,226,224))
    bm=bpy.data.materials.new('duvar'); t_,b_=dugum(bm); ti=t_.nodes.new('ShaderNodeTexImage'); ti.image=imaj('dv',np.array(im)); t_.links.new(ti.outputs[0],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.55; duzlem(5.0,3.0,(0,1.5,1.62),(math.pi/2,0,0),bm); kutu((5.1,.08,3.1),(0,1.56,1.62),mal('crv',(40,40,46),.4,.7),.01)
    duzlem(16,12,(0,2,0),(0,0,0),mal('zem',(34,30,34),.28,0,.4)); duzlem(16,8,(0,4,3),(math.pi/2,0,0),mal('ard',(26,24,34),.9))
    for x in(-1.6,-.8,0,.8,1.6): silindir(.05,.16,(x,.9,3.25),mal('sp',(22,22,26),.4,.6),24); isik('sp%g'%x,(x,.75,3.15),(x,1.5,1.6),16,.25,(1,.92,.82))
    h=(0,0,1.4); isik('ana',(-1.9,-2.6,3.0),h,95,1.3,(1,.95,.88)); isik('dol',(2.4,-2.4,2.1),h,46,2.,(.92,.95,1)); dunya((.4,.4,.46),.22); kamera((.55,-5.2,1.50),(0,0,1.12),74,3.); cek2('kadro')
if __name__=='__main__':
    I=dict(kadro=kadro,meclis=meclis,siralar=siralar,studyo=studyo_,miting=miting,oda=oda)
    for k,f in I.items():
        if len(sys.argv)>1 and k not in sys.argv[1:]: continue
        t0=time.time()
        try: f(); print(k,round(time.time()-t0),flush=True)
        except Exception: import traceback; print('HATA',k); traceback.print_exc()
