from ortak import *
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np
s=reset(); random.seed(3); world((.02,.022,.035),1)
# --- oy pusulası dokusu (kurgusal, numaralı sütunlar ve soyut amblemler)
W,H=4200,2560; im=Image.new('RGB',(W,H),(243,238,226)); d=ImageDraw.Draw(im)
F=lambda n,z:ImageFont.truetype('/usr/share/fonts/opentype/inter/InterDisplay-%s.otf'%n,z)
ink=(38,40,62)
d.rectangle((60,60,W-60,H-60),outline=ink,width=10)
d.text((W/2,190),'SEÇİM SİMÜLASYONU',font=F('ExtraBold',150),fill=ink,anchor='mm'); d.text((W/2,330),'BİRLEŞİK OY PUSULASI',font=F('Medium',84),fill=ink,anchor='mm'); d.line((60,430,W-60,430),fill=ink,width=8)
n=6; cw=(W-120)/n; cols=['#7c5cff','#d9b25b','#e5484d','#2fa37a','#3b7de0','#e08a2e']
def emb(k,x,y,r,c):
    if k==0:
        pts=[(x+(r if i%2==0 else r*.42)*math.cos(-math.pi/2+i*math.pi/5),y+(r if i%2==0 else r*.42)*math.sin(-math.pi/2+i*math.pi/5)) for i in range(10)]; d.polygon(pts,fill=c)
    elif k==1:
        d.ellipse((x-r*.5,y-r*.5,x+r*.5,y+r*.5),fill=c); [d.line((x+r*.65*math.cos(a),y+r*.65*math.sin(a),x+r*math.cos(a),y+r*math.sin(a)),fill=c,width=22) for a in [i*math.pi/6 for i in range(12)]]
    elif k==2: d.polygon([(x,y-r),(x+r*.87,y+r*.5),(x-r*.87,y+r*.5)],fill=c)
    elif k==3: d.polygon([(x,y-r),(x+r*.8,y),(x,y+r),(x-r*.8,y)],fill=c)
    elif k==4: d.ellipse((x-r,y-r,x+r,y+r),outline=c,width=44); d.ellipse((x-r*.35,y-r*.35,x+r*.35,y+r*.35),fill=c)
    else: d.polygon([(x+r*math.cos(i*math.pi/3),y+r*math.sin(i*math.pi/3)) for i in range(6)],fill=c)
for i in range(n):
    x=60+cw*i; cx=x+cw/2
    if i: d.line((x,430,x,H-60),fill=ink,width=6)
    d.text((cx,530),str(i+1),font=F('Bold',120),fill=ink,anchor='mm'); emb(i,cx,830,150,cols[i])
    d.ellipse((cx-250,1330-250,cx+250,1330+250),outline=ink,width=12)
    d.line((x,1680,x+cw,1680),fill=ink,width=5)
    for j in range(10): d.text((x+50,1750+j*76),str(j+1),font=F('Medium',44),fill=(90,92,112),anchor='lm'); d.rounded_rectangle((x+130,1740+j*76,x+130+random.randint(260,470),1760+j*76),8,fill=(150,150,165))
# mühür izi: 3. sütun
col=2; mx,my=60+cw*(col+.5)+6,1330
st=Image.new('L',(620,620),0); q=ImageDraw.Draw(st); q.ellipse((90,90,530,530),outline=255,width=24); q.text((310,312),'EVET',font=F('Black',138),fill=255,anchor='mm')
a=np.asarray(st.rotate(-8,resample=3)).astype(float); rn=np.random.default_rng(1)
no=np.asarray(Image.fromarray((rn.random((78,78))*255).astype('uint8')).resize((620,620),3)).astype(float)/255; no2=np.asarray(Image.fromarray((rn.random((310,310))*255).astype('uint8')).resize((620,620),3)).astype(float)/255
a=a*np.clip(.62+.5*no,0,1)*np.clip(.55+.8*no2,0,1); st=Image.fromarray(np.clip(a,0,255).astype('uint8'))
im.paste((58,30,168),(int(mx-310),int(my-310)),st); im.save('pusula.png')
# --- kâğıt
PW,PH=4.2*.5,2.56*.5; nx=90
me=bpy.data.meshes.new('k'); vs=[];uv=[]
for j in range(nx+1):
    for i in range(nx+1):
        u,v=i/nx,j/nx; x=(u-.5)*PW; y=(v-.5)*PH
        zz=.004+.05*max(0,u-.8)**2*8+.012*math.exp(-((v-.36)/.012)**2)*.35+.006*abs(math.sin(u*9))*v
        vs.append((x,y,zz)); uv.append((u,v))
fs=[(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i) for j in range(nx) for i in range(nx)]
me.from_pydata(vs,[],fs); ul=me.uv_layers.new()
for p in me.polygons:
    p.use_smooth=True
    for l in p.loop_indices: ul.data[l].uv=uv[me.loops[l].vertex_index]
pm=mat('kagit','#ffffff',.75); nt=pm.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath('pusula.png')); nt.links.new(t.outputs[0],P(pm).inputs['Base Color'])
no=nt.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=260; bu=nt.nodes.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=.12; bu.inputs['Distance'].default_value=.002; nt.links.new(no.outputs[0],bu.inputs['Height']); nt.links.new(bu.outputs[0],P(pm).inputs['Normal'])
k=link(bpy.data.objects.new('k',me),pm)
ix=(mx/W-.5)*PW; iy=(.5-my/H)*PH
# --- masa
box(9,9,.2,(0,0,-.1),wood('masa','#120805','#3f1f10',1.1,.22,.7),0)
# --- mühür: pirinç + ceviz sap, izin hemen üstünde yana yatık
br=mat('pirinc','#d8a548',.17,1); br2=mat('pirinc2','#b9842f',.3,1); wd=wood('sap','#1c0a05','#6b2f16',5,.18,1,'Z'); lv=mat('ist','#3a1ea8',.45)
r=.125
parts=[lathe([(0,0),(r*.9,0),(r*.92,.012),(r*.92,.03)],lv),
 lathe([(r*.92,.02),(r,.022),(r,.05),(r*.94,.056),(r*.94,.066),(r,.072),(r,.17),(r*.95,.182),(r*.6,.2),(r*.46,.225),(r*.46,.25),(r*.6,.262),(r*.6,.285),(r*.42,.3),(0,.3)],br),
 lathe([(r*.4,.29),(r*.5,.31),(r*.72,.37),(r*.8,.45),(r*.72,.55),(r*.5,.64),(r*.42,.69),(r*.5,.73),(r*.66,.78),(r*.7,.84),(r*.64,.88),(r*.54,.91),(r*.4,.93),(r*.22,.941),(0,.945)],wd),
 lathe([(r*.43,.675),(r*.5,.68),(r*.5,.7),(r*.43,.705)],br)]
e=bpy.data.objects.new('muhur',None); link(e)
for o in parts: o.parent=e
e.location=(ix+.13,iy+.37,.012); e.rotation_euler=(0,0,0)
# ıstampa kutusu arkada, bulanık
box(.62,.42,.07,(ix-.62,iy+.95,.035),mat('kt','#0c0d16',.3,.7),.02,(0,0,.3)); box(.52,.32,.02,(ix-.62,iy+.95,.074),mat('ks','#2a1590',.8),.01,(0,0,.3))
light('AREA',(-1.8,1.9,1.5),(ix,iy,.1),52,'#ffd39a',.8)
light('AREA',(0,3.2,1.6),(ix,iy,.5),60,'#ffc27a',2.4,.5)
light('AREA',(2.2,1.6,1.2),(ix,iy,.2),34,'#7d62ff',.5,1.4)
light('AREA',(.2,-1.4,2.4),(ix,iy,.1),14,'#fff2dd',1.2)
light('AREA',(-1.1,-.4,.9),(ix,iy,.35),7,'#ffffff',.12,1.2)
for o in bpy.context.scene.objects:
    if o.type=='LIGHT' and (o.location.x-ix<-1.2 or abs(o.location.x-2.2)<.01 or o.data.size_y>1 and o.data.size<.3): o.visible_glossy=False
cam((ix-.32,iy-2.55,1.75),(ix+.03,iy+.13,.17),37,2.2,(ix,iy+.03,.03),shift=-.045)
render('cikti/genis-muhur.png',.2)
