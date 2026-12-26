"""Açılış ekranı üretimi: 3B çizimler → docs/acilis/*.webp ; yazılar → gelistirici/www/acilis_ekrani.js içindeki YAZI verisi.
Kullanım: python3 acilis_uret.py <çizim klasörü> <depo kökü>"""
import sys, os, re, json, numpy as np
from PIL import Image, ImageFilter
from lib import font, fit
SRC,KOK=sys.argv[1],sys.argv[2]; os.makedirs(f'{KOK}/docs/acilis',exist_ok=True)
D={'meclis':('kurul-b',1,"Türkiye'yi oyuncular yönetiyor"),'kursu':('kurul-b',1,'Söz sende.'),'muhur':('cardo-b',0,None),'sandik':('inter-b',0,None)}
def isle(im,W,H):
    im=im.convert('RGB').resize((W,H),Image.LANCZOS); sm=im.resize((W//4,H//4),Image.BOX); a=np.asarray(sm).astype('float32')
    gl=Image.fromarray(np.clip(np.clip(a-165,0,None)*1.6,0,255).astype('uint8')); k=H/2532
    g=np.asarray(gl.filter(ImageFilter.GaussianBlur(5*k))).astype('float32')*.45+np.asarray(gl.filter(ImageFilter.GaussianBlur(22*k))).astype('float32')*.55
    gl=np.asarray(Image.fromarray(np.clip(g,0,255).astype('uint8')).resize((W,H),Image.BICUBIC)).astype('float32')
    x=np.asarray(im).astype('float32'); x=255-(255-x)*(255-gl*.8)/255
    yy,xx=np.mgrid[0:H,0:W].astype('float32'); r=((xx/W-.5)/.75)**2+((yy/H-.46)/.72)**2; x*=(1-.42*np.clip(r-.25,0,1))[...,None]
    x+=np.random.default_rng(4).normal(0,.7,(H,W,1)); return Image.fromarray(np.clip(x,0,255).astype('uint8'))
top=0; Y={}
for k,(f,up,tag) in D.items():
    for on,ad,(W,H) in (('3d-','dik',(1000,2164)),('genis-','genis',(1600,1200))):
        p=f'{SRC}/{on}{k}.png'
        if not os.path.exists(p): print('yok',p); continue
        o=f'{KOK}/docs/acilis/{k}-{ad}.webp'; isle(Image.open(p),W,H).save(o,quality=74,method=6); n=os.path.getsize(o); top+=n; print(o[-22:],n//1024,'KB')
    t='SEÇİM SİMÜLASYONU' if up else 'Seçim Simülasyonu'; tr=6.4 if up else (-1 if 'inter' in f else 0)
    sz=fit(t,f,955,142,tr); q=lambda d:re.sub(r'-?\d+\.\d+',lambda m:str(round(float(m[0]))),d)
    def q1(d): return d
    T=font(f).path(t,sz,500,120,tracking=tr)[0]; O,ow=font('inter-sb').path('ONLINE',45,508,219,tracking=28)
    Y[k]={'t':q(T),'o':q1(O),'w':round(ow/2+36),'s':font('inter-m').path(tag,41,500,304)[0] if tag else ''}
json.dump(Y,open('yazi.json','w'),separators=(',',':')); print('toplam görsel',top//1024,'KB · yazı',os.path.getsize('yazi.json')//1024,'KB')
