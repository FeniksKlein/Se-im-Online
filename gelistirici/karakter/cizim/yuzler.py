from kadro import *
from PIL import ImageDraw
c=sys.argv[1]; f=sorted(x[:-4] for x in os.listdir('taban') if x.endswith('.npy') and (('emale' in x)==(c=='k'))); W,H,sat=180,215,11; G=Image.new('RGB',(W*sat,(H+13)*((len(f)+sat-1)//sat)),(40,45,55)); dr=ImageDraw.Draw(G)
for i,a in enumerate(f):
    sahne(W,H,8); P=np.load(f'taban/{a}.npy').astype(float); y=kafa_kur(c,P,np.array(Image.open(f'taban/{a}_c.png').resize((1024,1024))),np.array(Image.open(f'taban/{a}_n.png').resize((1024,1024))),sev=1); y.goz=gozler(y.b,P,(80,52,32),bak=(.15,-1,.01)); studyo2(c,.62); s=bpy.context.scene; s.render.film_transparent=False; s.render.filepath='/tmp/gv.png'; bpy.ops.render.render(write_still=True); G.paste(Image.open('/tmp/gv.png').convert('RGB'),((i%sat)*W,(i//sat)*(H+13)+13)); dr.text(((i%sat)*W+2,(i//sat)*(H+13)+1),a,fill=(255,255,255))
G.save(f'/tmp/yuz_{c}.png')
