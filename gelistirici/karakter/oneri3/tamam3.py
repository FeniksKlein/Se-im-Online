import numpy as np, os, json, sys
from PIL import Image
D='/home/claude/se-im-online/docs/karakter/'
def mini(ad,yaz=True):
    a=np.asarray(Image.open(D+f'giy/{ad}.webp').convert('RGBA')).astype('float32'); out=[]
    for i,(ox,oy,s) in enumerate([(0,0,1),(600,0,1),(1200,0,.5)]):
        x,y,w,h=ox+205*s,oy+38*s,190*s,190*s*146/132; im=a.copy(); al=im[...,3:]/255; im=np.concatenate([im[...,:3]*al,al*255],2)
        ch=[np.asarray(Image.fromarray(im[...,c]).resize((132,146),Image.LANCZOS if s==1 else Image.BICUBIC,box=(x,y,x+w,y+h))) for c in range(4)]; k=np.stack(ch,2); A=np.clip(k[...,3:],0,255); k=np.where(A>.5,k[...,:3]*255/np.maximum(A,.5),0); out.append(np.concatenate([np.clip(k,0,255),A],2))
    r=np.concatenate(out,1).round().astype('uint8')
    if yaz: Image.fromarray(r,'RGBA').save(D+f'mini/{ad}.webp','WEBP',quality=88,alpha_quality=90,method=6)
    return r
g=np.asarray(Image.open(D+'mini/t_e25a.webp').convert('RGBA')).astype(int); b=mini('t_e25a',False).astype(int)
for p in range(3): print(p, np.abs(g[:,p*132:(p+1)*132]-b[:,p*132:(p+1)*132]).mean((0,1)).round(1))
mini('t_e25d')
