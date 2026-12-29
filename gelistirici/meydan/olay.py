# python3 olay.py <kar|eylem|miting|kuyruk> W H SP [x0 y0 x1 y1 kırpma, yüzde, üstten]
import sys,math,random
import os
ol=sys.argv[1];ZM=os.environ.get('ZM') or {'kar':'kar','kuyruk':'gun'}.get(ol,'aksam');W,H,SP=map(int,sys.argv[2:5]);kr=[float(a)/100 for a in sys.argv[5:9]];BK=ol=='balkon'
src=open('sahne.py').read()
sys.argv=['sahne.py','gun' if ZM=='gun' else 'aksam',str(W),str(H),str(SP)]+(['balkon'] if BK else [])
src=src.replace("m='a'+str(random.choice([0,1,1,2,3,3,4,5]));u,g","m='a'+str(random.choice([0,1,1,2,3,3,4,5]))\n    if KAPALI(x,y):return\n    u,g")
KAPALI={'eylem':lambda x,y:abs(x)<1 and 23.7<y<33,'miting':lambda x,y:abs(x)<1 and 9<y<17.2,'kuyruk':lambda x,y:abs(x)<.9 and 13<y<17.6,'balkon':lambda x,y:x<-1 and 15<y<18.4,'kar':lambda x,y:abs(x)<.45 and 13.6<y<16.2}[ol]
Z=random.Random(5);ZU=Z.uniform
EK='''
def kisi2(x,y,z=.02,b=1):
    m=Z.choice(['insan','insan','insan2','a4','a5','bordo','a0','kmetal']);box(m,x,y,z,.034*b,.026*b,.05*b,ZU(-.5,.5)+0);box('insan',x,y,z-.005,.026*b,.02*b,.012);sil('ten',x,y,z+.052*b,.0115*b,.021*b,7)
MT['ten']=duz('ten','#b98a68',.7);MT['tel']=duz('tel','#eaf3ff',.3,0,22);MT['mes']=duz('mes','#ff8a2a',.4,0,60);MT['mavi']=duz('mavi','#2f6bff',.3,0,60)
if ol=='eylem':
    n=0
    while n<1900:
        x=ZU(-.74,.74);y=24.1+Z.random()**.85*7.7
        if abs(x)<.13 and y<31.4:continue
        kisi2(x,y);n+=1
        if Z.random()<.13:sil('tel',x+.012,y-.012,.105,.0045,.006,5)
        if Z.random()<.03:sil('mes',x,y,.13,.008,.022,6,.003);nokta(x,y,.17,1.0,'#ff9a45',.03)
    for i in range(15):
        y=24.6+i*.48;x=ZU(-.5,.5);w=ZU(.3,.55);m=Z.choice(['bezb','bezb','kirmizi','bezb']);box('kmetal',x-w/2,y,.02,.008,.008,.25);box('kmetal',x+w/2,y,.02,.008,.008,.25);box(m,x,y-.006,.16,w,.004,.09)
        for k in range(int(w/.05)-1):box('kmetal' if m=='bezb' else 'bezb',x-w/2+.045+k*.05,y-.0095,.185,.03,.002,.04)
    for i in range(26):bayrak(ZU(-.7,.7),24.3+i*.28,ZU(.24,.34),.3)
    for i in range(24):x=-.72+i*.0626;box('kmetal',x,32.05,.02,.045,.03,.09);box('camg',x,32.02,.03,.05,.004,.075)
    for s in(-1,1):
        box('a3',s*.5,32.5,.02,.42,.16,.13);box('cam',s*.5,32.417,.09,.34,.004,.04);box('mavi',s*.5,32.5,.15,.14,.03,.018);nokta(s*.5,32.3,.3,22,'#3f74ff',.05)
    for y in(25.5,28,30.5):nokta(0,y,1.1,16,'#ffc58c',.2)
if ol=='miting':
    box('kmetal',0,16.35,.02,1.5,.75,.13);box('bordo',0,15.97,.02,1.5,.01,.13);box('kmetal',0,16.66,.15,1.44,.05,.92);box('mled',0,16.63,.2,1.36,.008,.8)
    for s in(-1,1):
        for z in range(9):box('metal',s*.8,16.55,.02+z*.13,.05,.05,.012);
        for a in(-.022,.022):
            for b in(-.022,.022):box('metal',s*.8+a,16.55+b,.02,.006,.006,1.2)
        for k in range(5):box('insan',s*.8,16.45,.72+k*.07,.12,.09,.062)
        nokta(s*.66,15.95,1.15,16,'#ffe9cc',.05);bayrak(s*.62,16.1,.62,.55)
    box('metal',0,16.55,1.2,1.65,.05,.03)
    for i in range(9):sil('lamba',-.7+i*.175,16.5,1.17,.022,.03,8)
    box('beyaz',0,16.1,.15,.07,.05,.085);kisi2(0,16.16,.17,1.5)
    for q in(-.45,-.35,.35,.45):kisi2(q,16.3,.17,1.4)
    n=0
    while n<2300:
        x=ZU(-1.0,1.0);y=15.8-Z.random()**1.15*6.6
        if abs(x)<.09 and (10.2<y<12.4 or 13.2<y<15.9):continue
        if 12.3<y<13.2 and Z.random()<.2:continue
        kisi2(x,y);n+=1
        if Z.random()<.16:sil('tel',x+.012,y+.012,.1,.0045,.006,5)
    for i in range(70):bayrak(ZU(-.85,.85),9.5+Z.random()*6,ZU(.2,.3),.27)
    for y in(14.8,13.3,11.8,10.4):nokta(0,y,.9,5,'#ffcf9d',.2)
if ol=='balkon':
    X,Y=-2.84,18.6-.02
    def insan3(x,y,z,b=1,m=None,kol=0,on=0):
        m=m or Z.choice(['insan','a5','a4','insan2','kmetal','bordo']);t=ZU(-.3,.3)
        ell(m,x,y,z+.062*b,.021*b,.014*b,.03*b,n=10,k=6);sil(m,x,y,z,.012*b,.045*b,8,.017*b);ell('ten',x,y,z+.108*b,.0105*b,.0115*b,.0135*b,n=10,k=7);ell('insan',x,y+.003*b*(1 if on else -1),z+.112*b,.0112*b,.0112*b,.012*b,n=10,k=6)
        if kol:
            for s in(-1,1) if kol>1 else (Z.choice([-1,1]),):
                for i in range(6):ell(m if i<4 else 'ten',x+s*(.02+.002*i)*b,y,z+(.082+.011*i)*b,.0055*b,.0055*b,.0075*b,n=6,k=4)
    box('kirec',X,Y-.2,.78,1.5,.42,.05);box('bordo',X,Y-.415,.62,1.42,.012,.36);box('kirec',X,Y-.42,.98,1.5,.02,.018)
    for i in range(31):sil('pirinc',X-.74+i*.0493,Y-.41,.83,.005,.15,6)
    box('mled',X,Y+.02,1.12,1.36,.02,.8);box('kmetal',X,Y+.035,1.09,1.42,.02,.86)
    insan3(X,Y-.3,.83,1.75,'insan',2,1);insan3(X-.13,Y-.24,.83,1.6,'bordo',1,1);insan3(X+.15,Y-.24,.83,1.65,'a4',1,1);insan3(X-.3,Y-.22,.83,1.6,'a5',1,1);insan3(X+.33,Y-.22,.83,1.6,'insan',1,1)
    for q in(-.68,.68):bayrak(X+q-.05,Y-.36,1.95,.62)
    for q in(-.9,-.45,0,.45,.9):nokta(X+q,Y-.75,1.55,7,'#fff0d8',.05)
    nokta(X,Y-1.1,1.0,18,'#ffe2b8',.2)
    n=0
    while n<1500:
        x=X+ZU(-2.1,2.1);y=18.0-Z.random()**1.1*1.95
        if (x-X)**2+(y-15.75)**2<.09:continue
        insan3(x,y,.02,ZU(.95,1.1),None,1 if Z.random()<.3 else 0);n+=1
        if Z.random()<.14:box('tel',x+.02,y-.004,.17,.012,.003,.02)
    for i in range(95):bayrak(X+ZU(-1.9,1.9),16.0+Z.random()*1.9,ZU(.26,.36),.24)
    for x in(-1.2,0,1.2):nokta(X+x,16.7,.8,5,'#ffcf9d',.2)
if ol=='kuyruk':
    p=[]
    for i in range(150):q=-math.pi/2-.2-i*.036;p.append((1.0*math.cos(q),19.2+1.0*math.sin(q),.06))
    for i in range(230):q=-math.pi/2+.3+i*.0262;p.append((1.63*math.cos(q),19.2+1.63*math.sin(q),.06))
    for i in range(0 if ZM=='kar' else 26):p.append((.12+.006*i,17.5-i*.045,.02))
    for i in range(0 if ZM=='kar' else 170):p.append((.3+.24*math.sin(i*.075),16.3-i*.017,.02))
    for x,y,z in p+p:kisi2(x+ZU(-.03,.03),y+ZU(-.03,.03),z,1.15)
    for i in range(12):kisi2(ZU(-.4,.4),18.45+ZU(-.12,.05),.09)
    for q in range(20):a=-math.pi/2+.25+q*.3;sil('pirinc',1.52*math.cos(a),19.2+1.52*math.sin(a),.055,.006,.1,6)
if ZM=='kar':
    MT['sus']=[duz('sus%d'%i,c,.3,0,k,c) for i,(c,k) in enumerate((('#ff2a1f',20),('#ffb02e',22),('#ffd99a',20),('#ff5a2a',18)))]
    for i,m in enumerate(MT.pop('sus')):MT['sus%d'%i]=m
    X,Y=0,14.9 if ol!='miting' else -60;sil('govde',X,Y,.02,.06,.2,10);sil('bordo',X,Y,.03,.3,.09,32,.26)
    v,f=V.setdefault('cam_ag',([],[]))
    for i in range(26000):
        z=Z.random();r=(.66*(1-z)+.015)*(.72+.28*Z.random())*(.86+.14*math.sin(z*70));q=ZU(0,6.283);p=Vector((X+r*math.cos(q),Y+r*math.sin(q),.2+z*1.95));d=Vector((math.cos(q),math.sin(q),-.45)).normalized();b=d.cross(Vector((0,0,1))).normalized();k=len(v);s=.05;v+=[p-b*.008,p+b*.008,p+d*s];f.append((k,k+1,k+2))
    MT['cam_ag']=duz('cam_ag','#1f4a2c',.7)
    for i in range(300):
        z=i/300;r=.7*(1-z)+.03;q=i*.62;ell('sus%d'%Z.choice([0,1,1,2,2,3]),X+r*math.cos(q),Y+r*math.sin(q),.22+z*1.9,.0125,.0125,.0125,n=6,k=4)
    s=[((.13 if i%2==0 else .052)*math.cos(math.pi/2+i*math.pi/5),(.13 if i%2==0 else .052)*math.sin(math.pi/2+i*math.pi/5)) for i in range(10)];dik('sus1',s,X,Y,2.24,.02)
    nokta(X,Y-.9,.7,16,'#ffcf8a',.3);nokta(X,Y-.3,2.4,8,'#ffdf9a',.1)
    for s in(-1,1):
        for i in range(58):
            y=9.8+i*.36
            if abs(y-19.2)<2.75 or any(abs(y-a)<g/2+.22 for a,g in YOL):continue
            for k in range(20):
                a=ZU(0,6.28);z=ZU(.26,.56);r=.27*math.sin((z-.18)/.45*math.pi)+.02;ell('sus%d'%(1+Z.randrange(2)),s*.97+r*math.cos(a),y+r*math.sin(a),z,.008,.008,.008,n=5,k=3)
    for y in(12.2,16.95,24.3,27,29.6):
        for i in range(41):
            t=i/40;ell('sus%d'%(1+i%2),-.95+1.9*t,y,.72-.16*math.sin(t*math.pi),.009,.009,.009,n=5,k=3)
    for _ in range(0 if ol=='miting' else 170):kisi2(X+ZU(-.7,.7),Y+ZU(-1.6,-.5))
'''
if BK:
    EK="MT['mled']=yayin('mled','balkon_led.png',-2.84-.68,1.36,1.12,.8,1.3)\n"+EK
if ol=='miting':
    EK="MT['mled']=yayin('mled','miting_led.png',-.68,1.36,.2,.8,2.2)\n"+EK
src=src.replace("# --- örgüleri yaz",EK+"\n# --- örgüleri yaz")
KAR='''
if BK:
    for q,c in zip(list(cr.color_ramp.elements),('#5a5f7d','#3c4668','#24304f','#0f1830')):q.color=lin(c)
    bg.inputs[1].default_value=.5
if ZM=='kar':
    for M in bpy.data.materials:
        if not M.use_nodes or 'Principled BSDF' not in M.node_tree.nodes or M.name.startswith(('w','led','sus','tel','lamba','far','stop','scam','tepe','havuz','ten','insan','ledy')) or M.name in('cam','camg','kirmizi','bezb'):continue
        n=M.node_tree.nodes;l=M.node_tree.links;b=n['Principled BSDF'];o=[q for q in n if q.type=='OUTPUT_MATERIAL'][0]
        s=n.new('ShaderNodeBsdfPrincipled');s.inputs['Base Color'].default_value=(.78,.83,.92,1);s.inputs['Roughness'].default_value=.6
        g=n.new('ShaderNodeNewGeometry');x=n.new('ShaderNodeSeparateXYZ');l.new(g.outputs['True Normal'],x.inputs[0]);t=n.new('ShaderNodeTexNoise');t.inputs['Scale'].default_value=5;t.inputs['Detail'].default_value=6;l.new(g.outputs['Position'],t.inputs['Vector'])
        yol=M.name in('asf','cizgi','a0','a1','a2','a3','a4','a5');mr=n.new('ShaderNodeMapRange');mr.inputs[1].default_value=.52 if yol else (.34 if M.name=='kald' or M.name=='meyd' else .1);mr.inputs[2].default_value=.72 if yol else (.5 if M.name in('kald','meyd') else .32);l.new(t.outputs[0],mr.inputs[0])
        k=n.new('ShaderNodeMapRange');esik=.35 if not M.name.startswith(('yap','cam_ag')) else .42;k.inputs[1].default_value=esik;k.inputs[2].default_value=esik+.25;l.new(x.outputs[2],k.inputs[0])
        c=n.new('ShaderNodeMath');c.operation='MULTIPLY';l.new(mr.outputs[0],c.inputs[0]);l.new(k.outputs[0],c.inputs[1])
        if yol and M.name in('asf','cizgi'):
            c2=n.new('ShaderNodeMath');c2.operation='MULTIPLY';c2.inputs[1].default_value=.55;l.new(c.outputs[0],c2.inputs[0]);c=c2;b.inputs['Roughness'].default_value=.28
        m=n.new('ShaderNodeMixShader');l.new(c.outputs[0],m.inputs[0]);l.new(b.outputs[0],m.inputs[1]);l.new(s.outputs[0],m.inputs[2]);l.new(m.outputs[0],o.inputs[0])
    for q,c in zip(list(cr.color_ramp.elements),('#5a5f7d','#3c4668','#24304f','#0f1830')):q.color=lin(c)
    bg.inputs[1].default_value=1.0
    for ob in bpy.data.objects:
        if ob.type=='LIGHT' and ob.data.type=='SUN':ob.data.energy=1.1;ob.data.color=(.6,.72,1)
    bpy.data.materials['tepe'].node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value=lin('#3b4563')
'''
src=src.replace("S.render.image_settings.file_format='PNG'",KAR+'''
if kr:
    S.render.use_border=True;S.render.use_crop_to_border=False;S.render.border_min_x=kr[0];S.render.border_max_x=kr[2];S.render.border_min_y=1-kr[3];S.render.border_max_y=1-kr[1]
S.render.image_settings.file_format='PNG\'''').replace("f'{MOD}_{KAM}_{W}.png'","f'o_{ol}_{ZM}_{W}.png'").replace("os.path.dirname(os.path.abspath(__file__))","os.path.dirname(os.path.abspath(__file__))")
src=src.replace("YAK=dict(","YAK=dict(balkon=((-2.72,15.55,.42),(-2.84,18.4,.98),52),")
exec(compile(src,'sahne+olay','exec'))
