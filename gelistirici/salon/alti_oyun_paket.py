from PIL import Image
import os
D='site/'
for a in ['ansik','halk','kafa','kostebek','isim','blof']:
    for e in ['','-k']:
        p=f'r/son-{a}{e}.png'
        if os.path.exists(p):Image.open(p).convert('RGB').save(D+a+e+'.webp',quality=82,method=6)
        elif e=='' and os.path.exists(f'r/{a}.png'):Image.open(f'r/{a}.png').convert('RGB').resize((936,1152)).save(D+a+'.webp',quality=70)
for i in range(1,7):
    q=Image.open(f'r/zar{i}.png').convert('RGBA');q=q.crop(q.getbbox());m=max(q.size);w=Image.new('RGBA',(m,m));w.paste(q,((m-q.width)//2,(m-q.height)//2));w.resize((160,160),Image.LANCZOS).save(D+f'zar{i}.webp',quality=88,method=6)
q=Image.open('r/bardak.png').convert('RGBA');q.crop(q.getbbox()).save(D+'bardak.webp',quality=86,method=6)
q=Image.open('r/kosparca.png').convert('RGBA');q.crop(q.getbbox()).save(D+'kosparca.webp',quality=86,method=6)
