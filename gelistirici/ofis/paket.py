import json,os
from PIL import Image
H='../ofis/ham/';P=['pano','hali','bayrak_tr','bayrak_p','ata','ekran','koltuk','cay','masa','bitki','kursu','kamera','flama'];K={}
import numpy as np
BR={'pano':(300,230,790,760),'hali':(60,700,1020,1010),'bayrak_tr':(180,270,360,760),'bayrak_p':(710,270,900,760),'ata':(90,290,250,480),'ekran':(760,310,1030,500),'koltuk':(0,520,360,870),'cay':(750,420,1080,780),'masa':(60,480,360,860),'bitki':(0,520,1080,860),'kursu':(380,460,700,860),'kamera':(0,480,1080,1180),'flama':(0,60,1080,290)}
def temiz(m,p):   # gölge katmanındaki ortam payını ve çizim sınırındaki izi siler, eşyaya dokunmaz
    n=np.asarray(m).astype('float32').copy();a=n[...,3];x0,y0,x1,y1=BR[p];H,W=a.shape;X=np.arange(W)[None,:]+.5;Y=np.arange(H)[:,None]+.5;R=44.
    r=np.ones_like(a)
    if x0>0:r=r*np.clip((X-x0)/R,0,1)
    if x1<1080:r=r*np.clip((x1-X)/R,0,1)
    r=r*np.clip((Y-y0)/R,0,1)
    if y1<1180:r=r*np.clip((y1-Y)/R,0,1)
    r=r*r*(3-2*r);parlak=n[...,:3].max(2);golge=np.clip((40-parlak)/25,0,1)*(a<215);y=np.clip((a-20)*1.06,0,255)*r;n[...,3]=np.where(golge>0,a*(1-golge)+y*golge,np.where(a<12,0,a));n[...,3][n[...,3]<4]=0;return Image.fromarray(n.round().astype('uint8'),'RGBA')
for i in 1,2,3:
    f=H+f'dis{i}.png'
    if os.path.exists(f):Image.open(f).convert('RGB').save(f'site/g/dis{i}.webp',quality=86,method=6)
    f=H+f'taban{i}.png'
    if os.path.exists(f):Image.open(f).convert('RGB').save(f'site/g/taban{i}.webp',quality=84,method=6)
for p in P:
    f=H+p+'.png'
    if not os.path.exists(f):print('yok',p);continue
    m=temiz(Image.open(f).convert('RGBA'),p);a=m.getchannel('A');b=a.getbbox();m.crop(b).save(f'site/g/{p}.webp',quality=86,alpha_quality=90,method=6);K[p]=b
    if p=='kamera':continue
    # ürün fotoğrafı: açık zemin üstünde, yumuşak temas gölgesiyle kırpım. bitki ve flamada tek parça gösterilir (küçük kalmasın).
    kk=np.asarray(m).astype('float32').copy();ko=kk[...,:3].max(2);g=np.clip((40-ko)/25,0,1)*(kk[...,3]<215);kk[...,3]=kk[...,3]*(1-g)+np.clip((kk[...,3]-70)*.8,0,140)*g
    if p=='bitki':kk[:,540:,3]=0
    if p=='flama':kk[:,:330,3]=0;kk[:,750:,3]=0
    if p in('pano','bayrak_p','flama'):
        ms=np.ones(kk.shape[:2],bool)
        if p=='bayrak_p':ms[:,:781]=False
        kk[...,:3]=np.where(ms[...,None],kk[...,:3]*(np.array([29,111,168])/255),kk[...,:3])
    kk=Image.fromarray(kk.round().astype('uint8'),'RGBA');n=kk.getchannel('A').point(lambda v:0 if v<205 else v).getbbox();w=max(n[2]-n[0],n[3]-n[1])*1.12;cx,cy=(n[0]+n[2])/2,(n[1]+n[3])/2;cx=w/2 if p in('bitki','koltuk') else cx
    z0=Image.new('RGBA',(2400,2400),(0,0,0,0));z0.alpha_composite(kk,(600,600));q=z0.crop([round(v+600) for v in(cx-w/2,cy-w/2,cx+w/2,cy+w/2)]).resize((300,300),Image.LANCZOS);z=Image.new('RGBA',(300,300),(214,210,201,255));z.alpha_composite(q);z.convert('RGB').save(f'site/g/f_{p}.webp',quality=86)
f=H+'isik.png'
if os.path.exists(f):Image.open(f).convert('RGB').save('site/g/isik.webp',quality=80,method=6);Image.open(f).convert('RGB').crop((240,120,840,720)).resize((300,300)).save('site/g/f_isik.webp',quality=82)
json.dump(K,open('site/kutu.json','w'))
for a in ['aday']+['m%d'%i for i in range(1,11)]:
    m=Image.open(f'k/{a}.png').convert('RGBA');m.resize((390,780),Image.LANCZOS).save(f'site/g/{a}.webp',quality=86,alpha_quality=90,method=6)
    h=m.crop((290,80,610,400));z=Image.new('RGBA',h.size,(74,88,128,255));z.alpha_composite(h);z.convert('RGB').resize((96,96),Image.LANCZOS).save(f'site/g/y_{a}.webp',quality=84)
print(K);os.system('du -sh site')
