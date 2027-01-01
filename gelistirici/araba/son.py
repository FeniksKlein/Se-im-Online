import sys,time;exec(open('araba.py').read());exec(open('modeller.py').read())
B=json.load(open('bilgi.json')) if os.path.exists('bilgi.json') else {}
def renkle(h,mt):
    for M in bpy.data.materials:
        if M.name.startswith('boya'):
            n=M.node_tree.nodes;b=n['Principled BSDF']
            if M.name.startswith('boya2'):b.inputs['Base Color'].default_value=lin(h);b.inputs['Metallic'].default_value=mt
            else:
                for q in n:
                    if q.type=='MIX' and q.data_type=='RGBA':q.inputs[6].default_value=lin(h)
                    elif q.type=='MIX' and abs(q.inputs[2].default_value-.34)>1e-4:q.inputs[2].default_value=mt
def gizle(l,v):
    for o in l:o.hide_render=v
for a in sys.argv[1:]:
    t=time.time();sifirla();p=AR[a];p['don']=.32;r=RENK[a];govde(p,r[0][1],r[0][2],bt=(6144,2048),gt=(6144,1100))
    PL=[o for o in bpy.data.objects]
    once=set(bpy.data.objects)
    sahne();st=[o for o in bpy.data.objects if o not in once];kam34(p,1280,720)
    pz=p.get('pz',.415);o=bpy.data.objects['govde'];bpy.context.view_layer.update();ok,l_,_,_=o.ray_cast(Vector((p['L']/2+1,0,pz)),Vector((-1,0,0)));x=l_.x+.027
    q34=izdus([(x,y,z) for y,z in((-.26,pz+.0565),(.26,pz+.0565),(.26,pz-.0565),(-.26,pz-.0565))])
    for i,(ad,h,m) in enumerate(r):
        if i:renkle(h,m)
        cek(f'r/{a}_{i}.png',32);print('SUR',a,i,round(time.time()-t),flush=True)
    # yan: saydam gövde + teker
    gizle(st,True);dunya('#2a2a33',.45);L=p['L']
    tek=[e for e in bpy.data.objects if e.name.startswith('teker')];
    for e in tek:e.rotation_euler[2]=0 if e.location.y>0 else math.pi
    isik(0,-3,4.6,8,1.2,300,'#ffe2b8',(0,0,.6));isik(0,-9,2.5,12,1.2,330,'#c5d6f5');isik(-1,3.5,3.5,10,1.5,500,'#ffc98a',(0,0,1));o=isik(0,-7,.1,10,1.5,40,'#ffb978',(0,0,.6))
    yer=(0,-18,.95);kamera(yer,(0,0,.80),100,1100,440);bpy.context.scene.camera.data.lens=36/(L*1.06)*(18-p['W']/2)
    wc=[o for e in tek for o in e.children];on_=[o for e in tek if e.location.y<0 for o in e.children];R=p['R']
    wx=[L/2-p['on'],L/2-p['on']-p['wb']];yy=-(p['W']/2)
    yb=izdus([(wx[0],yy,R),(wx[1],yy,R),(wx[0]+R,yy,R),(0,yy,0),(L/2-.1,yy+.3,p.get('fz',.6)+.04),(-L/2+.05,yy+.3,p.get('stop',(.72,.8))[0]+.04)])
    gizle(wc,True)
    for i,(ad,h,m) in enumerate(r):renkle(h,m);cek(f'r/{a}_y{i}.png',20,True)
    gizle([o for o in bpy.data.objects if o.type in('MESH','CURVE')],True);e=[e for e in tek if e.location.y<0 and e.location.x>0][0];gizle(e.children,False)
    kamera((e.location.x,-18,R),(e.location.x,0,R),60,360,360);bpy.context.scene.camera.data.lens=36/(2*R*1.02)*(18-p['W']/2)
    cek(f'r/{a}_t.png',32,True);B[a]=dict(p34=q34,yan=yb,L=L);json.dump(B,open('bilgi.json','w'));print('BITTI',a,round(time.time()-t),flush=True)
