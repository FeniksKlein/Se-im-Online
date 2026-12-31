import os,sys,glob,json
from PIL import Image,ImageFilter
D='site/r/'
def al(p,s,q,ad):
    m=Image.open(p).convert('L').resize(s,Image.LANCZOS); i=Image.new('RGBA',s,(255,255,255,0)); i.putalpha(m); i.save(ad,quality=q,method=6,alpha_quality=q)
C={}
for f in sorted(glob.glob('ham/*_m.png')):
    a=os.path.basename(f)[:-6]
    if not os.path.exists(f'ham/{a}.png'): continue
    i=Image.open(f'ham/{a}.png').convert('RGB'); w,h=i.size
    if a.startswith('dis'): b=(1080,1240); k=(270,310)
    elif w/h>2.2: b=(1500,round(1500*h/w)); k=(760,round(760*h/w))
    else: b=(960,round(960*h/w)); k=(440,round(440*h/w))
    for s,e in((b,''),(k,'_k')):
        i.resize(s,Image.LANCZOS).save(f'{D}{a}{e}.webp',quality=80 if e=='' else 76,method=6); al(f,s,60,f'{D}{a}{e}_m.webp')
        if os.path.exists(f'ham/{a}_g.png'): al(f'ham/{a}_g.png',(s[0]//2,s[1]//2),55,f'{D}{a}{e}_g.webp')
    if a.startswith('dis'): C[a]=json.load(open(f'ham/{a}.json'))
print(json.dumps(C)); os.system('du -sh site/r; ls site/r | wc -l')
