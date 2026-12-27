"""odap/*.png -> docs/karakter/oda + foto. python3 ekoda.py <docs/karakter>"""
import sys,os; sys.path.insert(0,'/home/claude/kisi')
import numpy as np,cv2; from PIL import Image; import yenikatalog as K
D=sys.argv[1].rstrip('/')+'/'; P='/home/claude/kisi/odap/'
def kay(a,y,q): Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(D+y,'WEBP',quality=q,method=6,alpha_quality=90)
def onc(a): al=a[...,3]; m=al<6; k=cv2.blur((a[...,:3]*(al[...,None]/255.)).astype(np.float32),(9,9)); w=cv2.blur(al.astype(np.float32)/255,(9,9))[...,None]; a[...,:3]=np.where(m[...,None]&(w>.01),(k/np.maximum(w,1e-3)).clip(0,255),a[...,:3]); return a
def kenar(al,k):
    """bolgesel cizimde yumusak golgenin kesik kenari: dusuk alfa sinira dogru sonumlenir"""
    B=next((v for q,v in {'orta_':(380,0,760,420),'sol_somine':(0,0,560,1120),'sol_ekran':(0,60,620,1120),'sol_':(0,60,480,520),'bayrak_turk':(640,40,980,1120),'yer_':(40,120,520,1120)}.items() if k.startswith(q)),None)
    if not B: return al
    y,x=np.mgrid[0:1120,0:1000].astype(np.float32); d=np.full(al.shape,999.,np.float32)
    for v,s,lim in((x,1,B[0]),(x,-1,B[2]),(y,1,B[1]),(y,-1,B[3])):
        if lim not in(0,1000,1120): d=np.minimum(d,s*(v-lim))
    r=np.clip(d/130,0,1); r=r*r*(3-2*r); w=np.clip((200-al)/60,0,1); return al*(1-w*(1-r))
L=[o[0] for o in K.ODA]
for k in L+['bayrak_cift']:
    if not os.path.exists(P+k+'.png'): print('YOK',k); continue
    im=Image.open(P+k+'.png')
    if k.startswith('duvar'): kay(np.array(im.convert('RGB')),f'oda/{k}.webp',84); continue
    a=np.array(im.convert('RGBA')).astype(np.float32); a[...,3]=np.clip((a[...,3]-9)*255/246,0,255); a[...,3]=kenar(a[...,3],k); kay(onc(a),f'oda/{k}.webp',90 if k=='orta_ata' else 84)
o={}
def al(k):
    if k not in o: o[k]=np.array(Image.open(D+'oda/'+k+'.webp').convert('RGBA')).astype(np.float32)
    return o[k]
def ust(l):
    t=al(l[0])[...,:3].copy()
    for a in l[1:]: q=al(a); m=q[...,3:]/255; t=t*(1-m)+q[...,:3]*m
    return t
for k,yer in [(o_[0],o_[2]) for o_ in K.ODA]+[('bayrak_cift','bayrak')]:
    if not os.path.exists(D+f'oda/{k}.webp'): continue
    l=[k,'perde_krem'] if yer=='duvar' else ['duvar_krem','masa_ceviz',k] if yer.startswith('masa_') or yer=='isimlik' else ['duvar_krem','koltuk_siyah',k] if yer=='masa' else ['duvar_krem',k]
    t=ust(l); H,W=t.shape[:2]
    if yer=='duvar': x0,y0,g=60,90,880
    elif yer=='masa': x0,y0,g=210,540,580
    else:
        n,lab,st,_=cv2.connectedComponentsWithStats((al(k)[...,3]>200).astype(np.uint8)); iy=[i for i in range(1,n) if st[i,4]>30]; x0=min(st[i,0] for i in iy); y0=min(st[i,1] for i in iy); x1=max(st[i,0]+st[i,2] for i in iy); y1=max(st[i,1]+st[i,3] for i in iy); g=int(min(1000,max(max(x1-x0,y1-y0)*1.18,190))); cx,cy=(x0+x1)/2,(y0+y1)/2; x0=int(max(0,min(W-g,cx-g/2))); y0=int(max(0,min(H-g,cy-g/2)))
    Image.fromarray(t[y0:y0+g,x0:x0+g].clip(0,255).astype(np.uint8)).resize((480,480),Image.LANCZOS).save(D+f'foto/{k}.webp','WEBP',quality=82,method=6)
print('oda tamam')
