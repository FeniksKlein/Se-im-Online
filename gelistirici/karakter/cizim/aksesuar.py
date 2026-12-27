"""Urun cekimleri: saat, canta, inci kolye (boyunda)"""
import kadro2 as KD, oyuncular as O
from kadro2 import *
YER='/home/claude/kisi/aks/'; os.makedirs(YER,exist_ok=True)
def mal(ad,renk,puruz=.4,metal=0.,coat=0.,deri=0.,olcek=900,sheen=0):
    m=bpy.data.materials.new(ad); t,b=dugum(m); b.inputs['Base Color'].default_value=(*[(q/255)**2.2 for q in renk],1); b.inputs['Roughness'].default_value=puruz; b.inputs['Metallic'].default_value=metal; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.12; b.inputs['Sheen Weight'].default_value=sheen
    if deri:
        N=t.nodes.new; L=t.links.new; tc=N('ShaderNodeTexCoord'); v=N('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value=olcek; v.feature='DISTANCE_TO_EDGE'; L(tc.outputs['Object'],v.inputs['Vector']); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=olcek*.12; n.inputs['Detail'].default_value=6; L(tc.outputs['Object'],n.inputs['Vector']); mr=N('ShaderNodeMapRange'); mr.inputs[2].default_value=.12; L(v.outputs[0],mr.inputs[0]); bu=N('ShaderNodeBump'); bu.inputs['Strength'].default_value=deri; bu.inputs['Distance'].default_value=.0006; L(mr.outputs[0],bu.inputs['Height']); L(bu.outputs[0],b.inputs['Normal'])
        cr=N('ShaderNodeMix'); cr.data_type='RGBA'; cr.inputs[0].default_value=.5; hs=N('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value=b.inputs['Base Color'].default_value; mr2=N('ShaderNodeMapRange'); mr2.inputs[1].default_value=.3; mr2.inputs[2].default_value=.7; mr2.inputs[3].default_value=.72; mr2.inputs[4].default_value=1.22; L(n.outputs[0],mr2.inputs[0]); L(mr2.outputs[0],hs.inputs['Value']); L(hs.outputs[0],b.inputs['Base Color'])
    return m
def ekle(o,m,yum=True,bev=0,sub=0):
    o.data.materials.clear(); o.data.materials.append(m)
    if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=4; q.limit_method='ANGLE'
    if sub: q=o.modifiers.new('s','SUBSURF'); q.levels=q.render_levels=sub
    if yum: bpy.context.view_layer.objects.active=o; [setattr(p,'use_smooth',True) for p in o.data.polygons]
    return o
def silindir(r,h,yer,m,v=96,bev=0,rot=(0,0,0)): bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=h,location=yer,vertices=v,rotation=rot); return ekle(bpy.context.object,m,1,bev)
def kutu(b,yer,m,bev=.001,rot=(0,0,0)): bpy.ops.mesh.primitive_cube_add(size=1,location=yer,rotation=rot); o=bpy.context.object; o.scale=b; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); return ekle(o,m,1,bev)
def boru(pts,r,m,kap=False,tip='NURBS'):
    cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=6; cu.resolution_u=12; s=cu.splines.new(tip); s.points.add(len(pts)-1); [setattr(s.points[i],'co',(*p,1)) for i,p in enumerate(pts)]; s.use_cyclic_u=kap; s.use_endpoint_u=not kap; s.order_u=4; cu.materials.append(m); o=bpy.data.objects.new('c',cu); bpy.context.scene.collection.objects.link(o); return o
def serit(yol,en,kal,m,bev=.0006):
    """yol: (n,3) merkez cizgi; x yonunde en; kalin serit"""
    n=len(yol); T=np.gradient(yol,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); X=np.array([1,0,0.]); N=np.cross(T,X); v=[];f=[]
    en=np.broadcast_to(en,(n,))
    for i in range(n):
        for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): v.append(yol[i]+X*a*en[i]/2+N[i]*b*kal/2)
    for i in range(n-1):
        for k in range(4): a=i*4+k;b=i*4+(k+1)%4; f.append((a,b,b+4,a+4))
    f+=[(3,2,1,0),((n-1)*4,(n-1)*4+1,(n-1)*4+2,(n-1)*4+3)]; me=bpy.data.meshes.new('s'); me.from_pydata([tuple(q) for q in v],[],f); o=bpy.data.objects.new('s',me); bpy.context.scene.collection.objects.link(o); return ekle(o,m,1,bev)
def studyo3(hedef,uz,boy,yon=(.35,-1,.55),mm=85,guc=1.):
    h=np.array(hedef); s=boy; isik('a',h+np.array([-1.2,-1.2,1.9])*s,h,3.2*guc*s*s*10,1.3*s); isik('b',h+np.array([1.8,-1.0,.8])*s,h,1.3*guc*s*s*10,1.4*s,(.92,.95,1)); isik('c',h+np.array([.3,1.6,1.4])*s,h,2.2*guc*s*s*10,1.*s); W=bpy.context.scene.world.node_tree.nodes['Background']; W.inputs[0].default_value=(.8,.82,.86,1); W.inputs[1].default_value=.55
    d=np.array(yon,float); d/=np.linalg.norm(d); kamera(tuple(h+d*uz),tuple(h),mm)
def bitir(ad,w,h):
    bpy.ops.mesh.primitive_plane_add(size=20,location=(0,0,0)); bpy.context.object.is_shadow_catcher=True; im=ciz('/tmp/_ak'); im.save(YER+ad+'.png'); print('TAMAM',ad,flush=True)
def saat(ad,metal,kad,kayis=None,sp=48):
    sahne(800,1000,sp); s=bpy.context.scene; s.cycles.max_bounces=8; M=mal('met',metal,.16,1.); M2=mal('met2',metal,.30,1.); K=mal('kad',kad,.35,0,.6); koyu_=mal('ib',(24,24,28) if sum(kad)>300 else (235,235,235),.3,.6); cam=mal('cam',(255,255,255),0); cam.node_tree.nodes['Principled BSDF'].inputs['Alpha'].default_value=.06
    # saat dik bir yastik uzerinde degil; hafif egik duruyor: tum parcalar ebeveyn altinda
    R=.0200; par=[]
    par.append(silindir(R,.0080,(0,0,0),M,128,.0012)); par.append(silindir(R*.93,.0012,(0,0,.0044),M2,128,.0004)); par.append(silindir(R*.84,.0006,(0,0,.0050),K,128)); 
    bpy.ops.mesh.primitive_torus_add(major_radius=R*.90,minor_radius=.0013,location=(0,0,.0050),major_segments=128,minor_segments=20); par.append(ekle(bpy.context.object,M))
    for i in range(12):
        a=i*math.pi/6; r0=R*.70; L=.0030 if i%3 else .0042; par.append(kutu((.0009 if i%3 else .0014,L,.0005),(math.sin(a)*r0,math.cos(a)*r0,.0056),M2,.0002,(0,0,-a)))
    for i in range(60):
        if i%5: a=i*math.pi/30; par.append(kutu((.00022,.0011,.0002),(math.sin(a)*R*.785,math.cos(a)*R*.785,.0054),koyu_,0,(0,0,-a)))
    for a,L,wd,z in((-50,.0085,.0013,.0060),(62,.0128,.0010,.0064)): a=math.radians(a); par.append(kutu((wd,L,.0004),(math.sin(a)*L*.42,math.cos(a)*L*.42,z),M2,.0002,(0,0,-a)))
    a=math.radians(200); par.append(kutu((.0003,.0150,.0002),(math.sin(a)*.0045,math.cos(a)*.0045,.0067),koyu_,0,(0,0,-a))); par.append(silindir(.0010,.0012,(0,0,.0067),M)); par.append(silindir(R*.86,.0009,(0,0,.0078),cam,128,.0003)); par.append(silindir(.0026,.0042,(R+.0022,0,0),M2,40,.0004,(0,math.pi/2,0)))
    for sx in(-1,1):
        for sy in(-1,1): par.append(kutu((.0036,.0090,.0052),(sx*.0118,sy*.0200,-.0012),M,.0010,(sy*-.22,0,0)))
    if kayis:
        D=mal('deri',kayis,.52,0,.12,.55,1500); dk=mal('dikis',tuple(min(255,int(q*1.7+40)) for q in kayis),.7)
        for sy in(1,-1):
            t=np.linspace(0,1,40); y=sy*(.0195+.052*np.sin(t*1.45)/math.sin(1.45)*1.0); z=-.0010-.046*(1-np.cos(t*1.45)); yol=np.c_[np.zeros(40),y,z]; en=.0195-.0035*t; par.append(serit(yol,en,.0030,D,.0009))
            for sx in(-1,1):
                T=np.gradient(yol,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); N=np.cross(T,[1,0,0]); N*=np.sign(N[:,2].mean()+1e-9); P=yol+N*.0016+np.c_[sx*(en/2-.0016),np.zeros((40,2))]; u=np.linspace(1,38,46)
                for k in range(0,45): p0=np.array([np.interp(u[k],range(40),P[:,e]) for e in range(3)]); p1=np.array([np.interp(u[k]+.42,range(40),P[:,e]) for e in range(3)]); par.append(boru([p0,(p0+p1)/2,p1],.00022,dk,False,'POLY'))
    else:
        for sy in(1,-1):
            t=np.linspace(0,1,30); par.append(serit(np.c_[np.zeros(30),sy*(.0205+.056*np.sin(t*1.5)),-.0016-.050*(1-np.cos(t*1.5))],.0192-.0045*t,.0018,M2,.0004))
            for i in range(13):
                t=(i+.3)/13; y=sy*(.0205+.056*math.sin(t*1.5)); z=-.0012-.050*(1-math.cos(t*1.5)); eg=sy*-t*1.5; g=.0200-.0045*t
                for sx,wd,mm_ in((-1,.31,M2),(0,.36,M),(1,.31,M2)): par.append(kutu((g*wd-.0003,.0064,.0030),(sx*g*.335,y,z),mm_,.0007,(eg,0,0)))
    e=bpy.data.objects.new('e',None); bpy.context.scene.collection.objects.link(e)
    for o in par: o.parent=e
    e.rotation_euler=(math.radians(52),math.radians(0),math.radians(-20)); e.location=(0,0,.0585); studyo3((.004,0,.050),.46,.13,(.0,-1,.32),100,1.0); bitir(ad,800,1000)
def canta(ad,renk,met,tip='evrak',sp=40):
    sahne(800,1000,sp); D=mal('deri',renk,.46,0,.22,.42,620); D2=mal('deri2',tuple(int(q*.72) for q in renk),.5,0,.15,.4,620); M=mal('met',met,.20,1.); dk=mal('dikis',tuple(min(255,int(q*1.5+45)) for q in renk),.7)
    if tip=='evrak': w,dp,h=.40,.095,.285
    else: w,dp,h=.30,.13,.225
    def govde(w,dp,h,ust,m):
        n=9; v=[];f=[]; Z=np.linspace(0,1,n)
        for i,z in enumerate(Z):
            k=1-(1-ust)*z**1.4; bom=1+.05*math.sin(z*math.pi); ww=w*(1-.03*z)*bom/2; dd=dp*k*bom/2; r=min(ww,dd)*.55
            for a in range(32):
                th=a/32*2*math.pi+math.pi/32; c_,s_=math.cos(th),math.sin(th); v.append(((ww-r)*np.sign(c_)+r*c_ if abs(c_)>1e-6 else 0,(dd-r)*np.sign(s_)+r*s_,z*h))
        for i in range(n-1):
            for a in range(32): f.append((i*32+a,i*32+(a+1)%32,(i+1)*32+(a+1)%32,(i+1)*32+a))
        f.append(tuple(range(31,-1,-1))); f.append(tuple((n-1)*32+a for a in range(32))); me=bpy.data.meshes.new('g'); me.from_pydata(v,[],f); o=bpy.data.objects.new('g',me); bpy.context.scene.collection.objects.link(o); return ekle(o,m,1,.004,1)
    govde(w,dp,h,.62 if tip=='evrak' else .50,D); on_=-dp/2
    # kapak: ustten one donen levha
    kd=h*(.52 if tip=='evrak' else .40); t=np.linspace(0,1,46); ybas=dp*.62/2*.75; yol=[]
    for q in t:
        if q<.34: u=q/.34; yol.append((0,ybas+.004-(ybas+dp*.31+.010)*u,h+.004+.006*math.sin(u*math.pi)))
        else: u=(q-.34)/.66; z=h+.004-kd*u; yy=on_*(.62+(1-.62)*(1-(max(0,z)/h)**1.4))*1.05-.0045 if tip=='evrak' else on_*(.50+(1-.50)*(1-(max(0,z)/h)**1.4))*1.05-.0045; yol.append((0,yy,z))
    yol=np.array(yol); yol[:,1]=np.convolve(np.pad(yol[:,1],3,'edge'),np.ones(7)/7,'valid'); yol[:,2]=np.convolve(np.pad(yol[:,2],3,'edge'),np.ones(7)/7,'valid'); serit(yol,(w*.985)*np.r_[np.ones(38),np.linspace(1,.965,8)],.0042,D,.0016)
    alt=yol[-1]
    for sx in(-1,1):
        for k in range(16,45): 
            p=yol[k]+np.array([sx*(w*.985/2-.008),-.0029,0]); q=yol[k]+(yol[min(k+1,45)]-yol[k])*.6+np.array([sx*(w*.985/2-.008),-.0029,0]); boru([p,(p+q)/2,q],.0006,dk,False,'POLY')
    n=int(w/.0075)
    for i in range(3,n-3): x=-w/2+i*.0075+.004; boru([(x,alt[1]-.0030,alt[2]+.0085),(x+.0022,alt[1]-.0032,alt[2]+.0085),(x+.0044,alt[1]-.0030,alt[2]+.0085)],.0006,dk,False,'POLY')
    if tip=='evrak':
        for sx in(-1,1):
            x=sx*w*.27; yy=np.interp(np.linspace(h*.10,h*.93,24),yol[::-1,2][:30],yol[::-1,1][:30]); zz=np.linspace(h*.93,h*.20,24); yy=np.array([np.interp(z,yol[::-1,2][:30],yol[::-1,1][:30]) if z>alt[2] else alt[1]-.001 for z in zz]); serit(np.c_[np.full(24,x),yy-.0045,zz],.026,.0034,D2,.0012); zt=alt[2]+.012; kutu((.036,.004,.030),(x,np.interp(zt,yol[::-1,2][:30],yol[::-1,1][:30])-.0085,zt),M,.0016); kutu((.024,.006,.018),(x,np.interp(zt,yol[::-1,2][:30],yol[::-1,1][:30])-.0088,zt),D2,.0012); kutu((.004,.005,.022),(x,np.interp(zt,yol[::-1,2][:30],yol[::-1,1][:30])-.0118,zt),M,.0012)
        a=.075; boru([(-a,-.004,h+.008),(-a,-.004,h+.030),(-a*.72,-.004,h+.052),(0,-.004,h+.058),(a*.72,-.004,h+.052),(a,-.004,h+.030),(a,-.004,h+.008)],.0078,D2)
        for sx in(-1,1): kutu((.026,.020,.010),(sx*a,-.004,h+.012),M,.003)
        hdf=(0,0,h*.56); uz=1.80
    else:
        kutu((.044,.007,.030),(0,alt[1]-.006,alt[2]+.018),M,.004); silindir(.0085,.007,(0,alt[1]-.011,alt[2]+.018),M,48,.0015,(math.pi/2,0,0)); a=.078
        for yy in(-.024,.024): boru([(-a,yy,h-.012),(-a,yy,h+.045),(-a*.80,yy*.8,h+.105),(0,yy*.6,h+.128),(a*.80,yy*.8,h+.105),(a,yy,h+.045),(a,yy,h-.012)],.0062,D2)
        for sx in(-1,1): 
            bpy.ops.mesh.primitive_torus_add(major_radius=.0125,minor_radius=.0022,location=(sx*a,-.030,h-.006),rotation=(math.pi/2,0,0)); ekle(bpy.context.object,M)
        hdf=(0,0,h*.74); uz=1.55
    studyo3(hdf,uz,.62,(.42,-1,.24),85,1.); bitir(ad,800,1000)
def inci_diz(y):
    from mathutils.bvhtree import BVHTree
    bv=BVHTree.FromPolygons(y.v.tolist(),y.t.tolist()); C=np.array([0,.055,0]); P=[]
    for th in np.linspace(0,2*np.pi,721)[:-1]:
        d=np.array([math.sin(th),-math.cos(th),0]); on_=(1+math.cos(th))/2; z=1.512-.062*on_**1.3; hit=bv.ray_cast(Vector(tuple(C+d*.25+np.array([0,0,z]))),Vector(tuple(-d)))[0]; P.append(np.array(hit)+d*.0036 if hit else C+d*.06+np.array([0,0,z]))
    P=np.array(P); Q=np.r_[P,P[:1]]; L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(Q,axis=0),axis=1))]; n=int(L[-1]/.0088); m=bpy.data.materials.new('inci'); t,b=dugum(m); b.inputs['Base Color'].default_value=(.86,.80,.74,1); b.inputs['Roughness'].default_value=.20; b.inputs['Coat Weight'].default_value=.8; b.inputs['Coat Roughness'].default_value=.06; b.inputs['Subsurface Weight'].default_value=.15; b.inputs['Subsurface Scale'].default_value=.002; b.inputs['Sheen Weight'].default_value=.3
    for i in range(n): u=i/n*L[-1]; p=[np.interp(u,L,Q[:,e]) for e in range(3)]; bpy.ops.mesh.primitive_uv_sphere_add(radius=.0043,location=p,segments=24,ring_count=16); o=bpy.context.object; o.data.materials.append(m); bpy.ops.object.shade_smooth()
def inci(ad,sp=26):
    """k01 boynunda tek sira inci katmani"""
    import dolap as DL
    sahne(900,1800,sp); y,tex=DL.tex_ana('k'); kafa=list(bpy.context.scene.objects); inci_diz(y)
    for o in kafa: o.is_holdout=True
    DL.ortam('k'); a,z=DL.cizd(1.38,1.58,'k',.2); Image.fromarray(a).save(DL.YER+'n_inci.png'); print('TAMAM',ad,flush=True)
if __name__=='__main__':
    I={'saat1':lambda:saat('saat1',(205,208,214),(238,234,226),(96,52,28)),'saat2':lambda:saat('saat2',(226,178,96),(20,26,48)),'canta1':lambda:canta('canta1',(104,54,26),(214,178,104)),'canta2':lambda:canta('canta2',(128,22,34),(222,186,112),'el'),'inci':lambda:inci('inci')}
    for k,f in I.items():
        if len(sys.argv)>1 and k not in sys.argv[1:]: continue
        try: f()
        except Exception: import traceback; print('HATA',k); traceback.print_exc()
