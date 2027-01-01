# Araba hatıra fotoğrafı: makam kapısında duran araba (4:5). python3 kapida.py <model> [renk no] [ölçek] [örnek]
import sys,time
src=open('bina.py').read().split("kamera((0,-18,1.5)")[0]
exec(src);src2=open('son.py').read().split("for a in sys.argv[1:]")[0].split('\n',1)[1];exec(open('modeller.py').read());B={};exec(src2[src2.index('def renkle'):])
a=sys.argv[1];RN=[int(sys.argv[2])] if len(sys.argv)>2 and sys.argv[2]!='h' else range(len(RENK[a]));OL=float(sys.argv[3]) if len(sys.argv)>3 else 1;OR=int(sys.argv[4]) if len(sys.argv)>4 else 40
once=set(bpy.data.objects);p=AR[a];p['don']=.32;r=RENK[a];govde(p,r[0][1],r[0][2],bt=(6144,2048),gt=(6144,1100))
L=p['L'];pz=p.get('pz',.415);bpy.context.view_layer.update();ok,l_,_,_=bpy.data.objects['govde'].ray_cast(Vector((L/2+1,0,pz)),Vector((-1,0,0)));x=l_.x+.027
e=bpy.data.objects.new('araba',None);bpy.context.scene.collection.objects.link(e)
for o in list(bpy.data.objects):
    if o not in once and o is not e and o.parent is None:o.parent=e
e.rotation_euler[2]=math.radians(-63);e.location=(.50-(L/2-1.99)*.95,.55,0);bpy.context.view_layer.update()
isik(-4.2,-6.5,4.2,4,2,330,'#ffe6c8',(.6,-.5,.5));isik(4.6,-6,2.6,3,2,240,'#cfdcff',(1.1,-1.2,.5));isik(1.2,-7.5,1.1,2.6,.8,60,'#ffffff',(1.1,-1.8,.5))
kamera((-.15,-11.2,1.55),(-.1,0,1.86),66,int(1080*OL),int(1350*OL))
M=e.matrix_world;q=izdus([M@Vector((x,y,z)) for y,z in((-.26,pz+.0565),(.26,pz+.0565),(.26,pz-.0565),(-.26,pz-.0565))])
yer=izdus([Vector((X,Y,0)) for X,Y in((-1.62,-1.75),(-1.62,-1.75))]);us=izdus([Vector((-1.62,-1.75,1))]);print('BILGI',json.dumps(dict(model=a,plaka=q,kisi=yer[0],m1=us[0])),flush=True)
for i in RN:
    t=time.time();renkle(r[i][1],r[i][2]);cek(f'r/kapi_{a}_{i}.png',OR);print('SUR',a,i,round(time.time()-t),flush=True)
