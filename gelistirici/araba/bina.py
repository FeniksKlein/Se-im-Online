exec(open('araba.py').read());sifirla();dunya('#0b1430',.55);import random;random.seed(4)
tas=mat('tas','#b9ab94',.55);koyu=mat('koyu','#2b2622',.4);cam=mat('cam','#ffb765',.2,0,1.0);zem=mat('zem','#1b1d22',.13);hali=mat('hali','#7d0a12',.8);pir=mat('pir','#a67c3c',.2,1);yap=mat('yap','#16301c',.8);lam=mat('lam','#ffdba6',.3,0,14);kar=mat('basamak','#8f8779',.5)
def k(x,y,z,a,b,c,m,bev=.012):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z+c/2));o=bpy.context.object;o.scale=(a,b,c);bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
    if bev:v=o.modifiers.new('b','BEVEL');v.width=bev;v.segments=2
    return o
bpy.ops.mesh.primitive_plane_add(size=80);bpy.context.object.data.materials.append(zem)
k(0,9.5,0,30,1,11,tas)
for x in(-11.6,-8.7,-5.8,5.8,8.7,11.6):
    for z in(.9,5.2):
        k(x,8.98,z,1.7,.1,3.1,cam,0);k(x,8.9,z-.12,2.05,.35,.12,tas);k(x,8.9,z+3.1,2.05,.35,.2,tas)
        for d in(-.85,0,.85):k(x+d,8.93,z,.06,.08,3.1,koyu,0)
        k(x,8.93,z+2.1,1.7,.08,.06,koyu,0)
for x in(-3.9,-1.9,1.9,3.9):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=.34,depth=5.1,location=(x,6.9,3.15));o=bpy.context.object;o.data.materials.append(tas);o.data.shade_smooth();k(x,6.9,.6,.95,.95,.22,tas);k(x,6.9,5.5,.95,.95,.25,tas)
k(0,7.9,5.75,9.4,3.0,.9,tas);k(0,7.9,6.65,9.9,3.4,.18,tas);k(0,6.36,5.98,7.6,.05,.05,pir,0);k(0,6.36,6.36,7.6,.05,.05,pir,0)
for i in range(4):k(0,7.6-.0,i*.15,10.4-i*.5,4.6-i*.75,.15,kar)
k(0,8.95,.6,3.0,.1,3.9,cam,0)
for x in(-1.5,-.75,0,.75,1.5):k(x,8.88,.6,.09,.1,3.9,koyu,0)
k(0,8.88,3.2,3.1,.1,.1,koyu,0)
for s in(-.1,.1):k(s,8.8,1.4,.03,.05,1.0,pir,0)
k(0,4.6,.0,2.0,5.0,.012,hali,0)
for i in range(4):k(0,7.6-i*.18,i*.15+.15,2.0,4.6-i*.75+.02,.01,hali,0)
for x in(-3.9,-1.9,1.9,3.9):k(x,6.5,2.9,.16,.12,.5,lam,.03)
for x in(-10,-5,5,10):isik(x,7.6,.15,.5,.3,120,'#ffc27a',(x,9.3,6))
isik(0,7.6,5.6,6,1.6,260,'#ffd7a0',(0,7.4,0));isik(0,-6,9,16,4,500,'#7f9be0',(0,8,2))
kamera((0,-18,1.5),(0,0,2.35),62,1280,1000);cek('r/bina.png',48)
