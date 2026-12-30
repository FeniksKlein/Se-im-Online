import sys,glob,os
from PIL import Image,ImageDraw
d=sys.argv[1]; ad=sys.argv[3:] or [os.path.basename(f)[:-4] for f in sorted(glob.glob(d+'/*.png'))]
B=int(os.environ.get('B','330')); S=int(os.environ.get('S','4')); r=-(-len(ad)//S); L=Image.new('RGB',(B*S,B*r),(240,240,242)); dr=ImageDraw.Draw(L)
for i,a in enumerate(ad):
    p=d+'/'+a+'.png'
    if os.path.exists(p): im=Image.open(p).convert('RGBA').resize((B,B),Image.LANCZOS); L.paste(im,(i%S*B,i//S*B),im)
    dr.text((i%S*B+6,i//S*B+4),a,fill=(90,90,90))
L.save(sys.argv[2],quality=90)
