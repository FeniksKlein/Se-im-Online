# salon/ikili.py çizimlerini docs/salon ve docs/salon/ikili webp dosyalarına çevirir (R: çizim klasörü, D: çıktı klasörü)
from PIL import Image,ImageFilter,ImageEnhance
R='r/';D='site/'
o=lambda n:Image.open(R+n+'.png').convert('RGBA')
o('dama-tahta').save(D+'dama-tahta.webp',quality=82,method=6)
s=Image.new('RGBA',(880,264))
import numpy as np
for i,n in enumerate(('dt00','dt01','dt10','dt11')):
    a=np.array(o(n)).astype(float);H,W=a.shape[:2];x=np.minimum(np.arange(W),W-1-np.arange(W))/14;y=(H-1-np.arange(H))/16;a[...,3]*=np.clip(x,0,1)[None,:]*np.clip(y,0,1)[:,None];s.paste(Image.fromarray(a.astype('uint8')),(i*220,0))
s.save(D+'dama-tas.webp',quality=86,method=6)
for i,(c,k) in enumerate((((16,104,132),.5),((13,44,86),.42)),1):
    q=o(f'deniz{i}').convert('RGB').filter(ImageFilter.GaussianBlur(3));Image.blend(Image.new('RGB',q.size,c),q,k).save(D+f'deniz{i}.webp',quality=78,method=6)
for t in '43d2':o('g'+t).save(D+f'gemi{t}.webp',quality=86,method=6)
for i in(0,1):
    q=o(f'sepet{i}');q.save(D+f'sepet{i}.webp',quality=86,method=6)
for i in range(7):o(f'balon{i}').save(D+f'balon{i}.webp',quality=84,method=6)
for i in(1,2):q=o(f'bulut{i}');q.crop(q.getbbox()).save(D+f'bulut{i}.webp',quality=80,method=6)
o('parasut').save(D+'parasut.webp',quality=84,method=6);o('yer').save(D+'yer.webp',quality=80,method=6)
for n in('dama','amiral','adam'):o(n).convert('RGB').save(D+n+'.webp',quality=82,method=6);o(n+'-k').convert('RGB').save(D+n+'-k.webp',quality=82,method=6)
