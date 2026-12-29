import sys;sys.argv=['x','aksam','640','420','60'];src=open('masa.py').read()
bas=src.split("T=.76")[0].replace("LAMBA=sys.argv[4]=='on';SEHIR=sys.argv[5];","LAMBA=True;").replace("import sys;W,H,SP=map(int,sys.argv[1:4]);","W,H,SP=640,420,60;")
exec(bas);exec('def cub('+src.split('def cub(')[1].split('\nP0=')[0])
PR=[(.001,-.075),(.03,-.074),(.034,-.068),(.034,-.058),(.03,-.054),(.031,-.045),(.036,-.038),(.036,.038),(.031,.045),(.03,.054),(.034,.058),(.034,.068),(.03,.074),(.001,.075)]
o=torna('masa',PR,0,0,.036,64)
for a,b in((-.05,-.047),(.047,.05)):torna('altin',[(.0318,a),(.0325,a),(.0325,b),(.0318,b)],0,0,.036,64)
sap=cub('masa',(.03,0,.036),(.29,0,.036),.0085,.0115);cub('altin',(.03,0,.036),(.042,0,.036),.0125);o=torna('masa',[(.001,0),(.0115,.0),(.016,.012),(.015,.026),(.008,.034),(.001,.035)],0,0,0,32);o.location=(.285,0,.036);o.rotation_euler=(0,math.pi/2,0)
S.render.film_transparent=True;w=bpy.data.worlds.new('w');S.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.8,.75,.7,1);w.node_tree.nodes['Background'].inputs[1].default_value=.35
for x,y,z,g,c in((-.3,-.5,.6,9,'#ffe6c4'),(.5,-.2,.5,4,'#cfe0ff')):
    a=bpy.data.lights.new('a','AREA');a.size=.3;a.energy=g;a.color=lin(c)[:3];o=bpy.data.objects.new('a',a);C.objects.link(o);o.location=(x,y,z);o.rotation_euler=(Vector((.1,0,.03))-Vector((x,y,z))).to_track_quat('-Z','Y').to_euler()
cd=bpy.data.cameras.new('k');k=bpy.data.objects.new('k',cd);C.objects.link(k);S.camera=k;k.location=(.125,-1.4,.04);k.rotation_euler=(math.radians(90),0,0);cd.sensor_fit='HORIZONTAL';cd.angle=math.radians(16)
S.render.resolution_x=W;S.render.resolution_y=H;S.render.engine='CYCLES';S.cycles.samples=SP;S.cycles.use_denoising=True;S.cycles.denoiser='OPENIMAGEDENOISE'
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=.4
S.render.image_settings.color_mode='RGBA';S.render.filepath='/home/claude/calisma/tokmak.png';bpy.ops.render.render(write_still=True)
