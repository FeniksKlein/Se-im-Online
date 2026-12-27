from kadro import *
import sys
c=sys.argv[1]; f=sorted(x[:-4] for x in os.listdir('ham') if x.endswith('.pkl') and (('emale' in x)==(c=='k')) and 'Child' not in x)
print(len(f)); W,H=150,300; sat=12; G=Image.new('RGB',(W*sat,(H+14)*((len(f)+sat-1)//sat)),(40,45,55)); from PIL import ImageDraw; dr=ImageDraw.Draw(G)
for i,a in enumerate(f):
    try:
        sahne(W,H,6); bpy.context.scene.cycles.max_bounces=1; kiyafet(a,None,None); boy=(0,.05,.86); isik('a',(-1.2,-2.4,2.2),(0,0,1),90,1.6); isik('b',(1.5,-2,1.),(0,0,1),40,1.6); kamera((0,-4.9,.95),(0,0,.80),85 if 0 else 78); s=bpy.context.scene; s.render.film_transparent=False; s.render.filepath='/tmp/gv.png'; bpy.ops.render.render(write_still=True); G.paste(Image.open('/tmp/gv.png').convert('RGB'),((i%sat)*W,(i//sat)*(H+14)+14)); dr.text(((i%sat)*W+2,(i//sat)*(H+14)+1),a.replace('_Male_','M').replace('_Female_','F').replace('_Adult',''),fill=(255,255,255))
    except Exception as e: print(a,repr(e)[:200])
G.save(f'/tmp/gov_{c}.png')
