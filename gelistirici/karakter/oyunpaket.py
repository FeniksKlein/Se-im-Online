"""Cizilen katmanlari oyunun kullandigi dosyalara cevirir: docs/karakter/ ... python3 oyunpaket.py [kafa] [giy] [sahne] [oda] [vitrin] [katman]"""
import sys,os,json,math; sys.path[:0]=['/home/claude/kisi','/home/claude/magaza','/home/claude/uret']
import numpy as np,cv2
from PIL import Image
import paketle as PK
from paketle import *
import sahnekur as SK
HEDEF='/home/claude/feniksklein/se-im-online/docs/karakter/'; KF='/home/claude/kisi/kafa/'; OD='/home/claude/kisi/odap/'
for d in('giy','kafa','mini','sahne','oda','foto'): os.makedirs(HEDEF+d,exist_ok=True)
SECIM=[a for a in sys.argv[1:]] or ['kafa','giy','sahne','oda','katman']
KUTU=(290,60,330,470); KUTU_O=(200,100,500,650); KUTU_S=(360,200,180,170); OLCEK=4.9; MINI=(205,38,190); MW,MH=132,146
GOZ=json.load(open('/home/claude/uret/goz.json')) if os.path.exists('/home/claude/uret/goz.json') else {}
KAT=json.load(open('/home/claude/uret/katalog.json'))
ims=lambda a:Image.fromarray(np.clip(a,0,255).astype(np.uint8))
def kay(im,yol,q=86): im.save(HEDEF+yol,'WEBP',quality=q,method=6,alpha_quality=90)
def kes(a,b): x,y,w,h=b; return a[y:y+h,x:x+w]
def gri(m): m=np.clip(m,0,255).astype(np.uint8); return np.dstack([m,m,m,np.full(m.shape,255,np.uint8)])
def onc(a): # yari saydam kenarda renk tasmasi olmasin: saydam pikseli komsu renkle doldur
    a=a.copy(); al_=a[...,3]; m=(al_<6).astype(np.uint8)
    if m.all(): return a
    d=cv2.inpaint(a[...,:3],cv2.dilate(m,np.ones((2,2),np.uint8)) if 0 else m,3,cv2.INPAINT_TELEA) if m.sum()<1 else None
    k=cv2.blur((a[...,:3]*(al_[...,None]/255.)).astype(np.float32),(9,9)); w=cv2.blur(al_.astype(np.float32)/255,(9,9))[...,None]; f=k/np.maximum(w,1e-3); a[...,:3]=np.where((m>0)[...,None]&(w>.01),f.clip(0,255),a[...,:3]); return a
def kucult(a,b,w,h):
    """900 birimlik goruntuden bolge -> w x h (on carpimli)"""
    x,y,bw,bh=b; M=np.float32([[w/bw,0,-x*w/bw],[0,h/bh,-y*h/bh]]); f=a.astype(np.float32); 
    if f.ndim==2: f=f[...,None]; tek=True
    else: tek=False
    if f.shape[2]==4: f=np.dstack([f[...,:3]*f[...,3:]/255,f[...,3]])
    s=bw/w; f=cv2.GaussianBlur(f,(0,0),max(.3,s*.42)); 
    if f.ndim==2: f=f[...,None]
    r=cv2.warpAffine(f,M,(w,h),flags=cv2.INTER_LINEAR); r=r[...,None] if r.ndim==2 else r
    if r.shape[2]==4: r[...,:3]/=np.maximum(r[...,3:]/255,1e-3)
    return r[...,0] if tek else r
MB=lambda c:(MINI[0]*1.5,(MINI[1]+(22 if c=='k' else 0))*1.5,MINI[2]*1.5,MINI[2]*1.5*MH/MW)
def kafa(ad):
    """ad: e01_yan, e01_, k01_ortu, e01_b_kisa"""
    c=ad[0]; m=np.array(Image.open(KF+ad+'_m.png')).astype(np.float32); a=np.array(Image.open(KF+ad+'.png')); sak='_b_' in ad; ort=ad.endswith('_ortu'); b=KUTU_S if sak else KUTU_O if ort else KUTU
    if os.path.exists(KF+ad+'_a.png'):
        l=np.array(Image.open(KF+ad+'_a.png')); g=np.log((l[...,:3].astype(np.float32)+2)/(a[...,:3].astype(np.float32)+2)).mean(-1); g=np.clip(g,0,OLCEK)/OLCEK*255; g*=cv2.GaussianBlur((m[...,0]>4).astype(np.float32),(0,0),1.5)>.02; g=np.where(g<3,0,g); taban=np.dstack([l[...,:3],a[...,3]]); orta=g
    else: taban=a; orta=m[...,0] if ort else np.zeros(m.shape[:2],np.float32)
    ten=m[...,1]
    if sak: ten=ten*0
    r=np.concatenate([kes(onc(taban),b),gri(kes(orta,b)),gri(kes(ten,b))],1); kay(Image.fromarray(r),f'kafa/{ad}.webp',88)
    mb=MB(c); t=kucult(taban,mb,MW,MH); r=np.concatenate([onc(np.clip(t,0,255).astype(np.uint8)),gri(kucult(orta,mb,MW,MH)),gri(kucult(ten,mb,MW,MH))],1); kay(Image.fromarray(r),f'mini/{ad}.webp',84)
def tenort(ad):
    a=np.array(Image.open(KF+ad+'.png')).astype(np.float32); m=np.array(Image.open(KF+ad+'_m.png'))[...,1]; (x0,y0),(x1,y1)=GOZ[ad[:3]]; d=x1-x0; k=np.zeros(m.shape,bool); k[int(y0+d*.35):int(y0+d*1.05),int(x0-d*.12):int(x1+d*.12)]=1; k&=(m>220)&(a[...,3]>250); return [round(float(q),1) for q in np.median(a[k][:,:3],0)]
def yapkafa():
    hz=sorted(f[:-6] for f in os.listdir(KF) if f.endswith('_m.png')); n=0
    for ad in hz:
        if os.path.exists(HEDEF+f'mini/{ad}.webp') and os.path.getmtime(HEDEF+f'mini/{ad}.webp')>os.path.getmtime(KF+ad+'_m.png') and 'zorla' not in sys.argv: continue
        kafa(ad); n+=1
    print('kafa',len(hz),'yeni',n)
def tmaske(ad):
    f=Y+ad+'_t.png'
    if not os.path.exists(f) or ad.startswith('a_e'): return None      # erkek pantolonunda ten yok
    m=np.array(Image.open(f)).astype(np.float32)
    if ad=='a_k14': a=np.array(Image.open(Y+ad+'.png').resize((450,900)))[...,3]; m[455:654]=np.maximum(m[455:654],a[455:654])   # diz bolgesindeki bosluklar
    if m.shape[0]==900: m=cv2.GaussianBlur(cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)),(0,0),.7)
    return m
def mini6(im600,c): # 600x1200 -> mini
    x,y,w=MINI[0],MINI[1]+(22 if c=='k' else 0),MINI[2]; return np.clip(kucult(np.array(im600),(x,y,w,w*MH/MW),MW,MH),0,255).astype(np.uint8)
def yapgiy():
    PK.kat.clear(); cizK(); T={}; kul={r['k'] for u in KAT['urun'] for r in u['renkler']}|{'a_k14','s_k5','s_k6'}
    for ad,im in PK.kat.items():
        c='e' if ad.startswith('kr') else ad[2]; kok=ad[:-1] if ad.startswith('s_k') and ad.endswith('f') else ad
        if ad.startswith('h_') or kok not in kul: continue
        a=np.array(im); mk=tmaske(kok)
        if ad.startswith('t_'):
            at=np.zeros((1200,1500,4),np.uint8); at[:,:1200]=a; q=gri(cv2.resize(mk,(300,600),interpolation=cv2.INTER_AREA) if mk is not None else np.zeros((600,300))); at[:600,1200:]=q; kay(Image.fromarray(at),f'giy/{ad}.webp',86)
            on_=np.zeros((1200,600,4),np.uint8); on_[:400]=a[:400,600:1200]; mk6=cv2.resize(mk if mk is not None else np.zeros((600,300),np.float32),(600,1200)); r=np.concatenate([mini6(a[:,:600],c),mini6(on_,c),gri(mini6(np.dstack([mk6]*3+[mk6*0+255]).astype(np.uint8),c)[...,0])],1); kay(Image.fromarray(r),f'mini/{ad}.webp',84)
        elif ad[:2] in('a_','s_'):
            if mk is not None and (mk>120).sum()>120:
                T[ad]=1; at=np.zeros((1200,900,4),np.uint8); at[:,:600]=a; at[:600,600:]=gri(cv2.resize(mk,(300,600),interpolation=cv2.INTER_AREA)); kay(Image.fromarray(at),f'giy/{ad}.webp',86)
            else: kay(im,f'giy/{ad}.webp',86)
        else: kay(im,f'giy/{ad}.webp',88); kay(Image.fromarray(mini6(a,c)),f'mini/{ad}.webp',84)
    json.dump(T,open('/home/claude/uret/tenli.json','w')); print('giy',len(os.listdir(HEDEF+'giy')),T)
ORT={'h_k1o1':(.95,.90,.80),'h_k1o2':(.26,.32,.48),'h_k1o3':(.80,.58,.58),'h_k1o4':(.17,.17,.18),'h_k1o5':(.34,.52,.45),'h_k1o6':(.66,.55,.46)}
TEN=[[228,191,171],[217,174,150],[203,155,126],[176,126,97],[138,94,70],[98,65,48]]
def yapkatman():
    ten={f:tenort(f+('_' if f[0]=='e' else '_ortu')) for f in GOZ if os.path.exists(KF+f+('_' if f[0]=='e' else '_ortu')+'_m.png')}
    j=dict(surum=1,urun=[dict(id=u['kod'],k=[r['k'] for r in u['renkler']],**({'etek':1} if u['etek'] else {})) for u in KAT['urun']],sac_olcek=OLCEK,kutu=KUTU,kutu_ortu=KUTU_O,kutu_sakal=KUTU_S,omuz=[300,360],uzun=['uzundalga','omuz'],ten=ten,goz=GOZ,ortu={k:[round(a/b,3) for a,b in zip(v,(.86,.84,.80))] for k,v in ORT.items()},tenli=json.load(open('/home/claude/uret/tenli.json')),elbise=PK.ELB,cizme=PK.SAB,mini=[MINI[0],MINI[1],MINI[2]],isimlik=ISIM,ten0={f:int(np.argmin([sum(abs(p-q) for p,q in zip(t,v)) for t in TEN])) for f,v in ten.items()},fotok={f[:-5]:1 for f in sorted(os.listdir(HEDEF+'foto')) if f.endswith('k.webp') and f[0]=='k'})
    json.dump(j,open(HEDEF+'katman.json','w'),ensure_ascii=False,separators=(',',':')); print('katman',os.path.getsize(HEDEF+'katman.json'),ORT)
ISIM=[325,925,212,40,.012]
def yapsahne():
    for s in('meclis','siralar','studyo','miting','kadro'):
        kay(Image.open(SK.SH+s+'_arka.png').convert('RGB'),f'sahne/{s}.webp',82)
        if os.path.exists(SK.SH+s+'_on.png'): kay(Image.fromarray(onc(np.array(Image.open(SK.SH+s+'_on.png').convert('RGBA')))),f'sahne/{s}_on.webp',84)
    print('sahne',os.listdir(HEDEF+'sahne'))
def yapoda():
    for f in sorted(os.listdir(OD)):
        im=Image.open(OD+f)
        if not f.startswith('duvar'):
            a=np.array(im.convert('RGBA')); a[...,3]=np.clip((a[...,3].astype(np.float32)-9)*255/246,0,255).astype(np.uint8)   # golge yakalayicinin cok zayif benegi silinir
            if f=='ust_kristal.png': y,x=np.mgrid[0:a.shape[0],0:a.shape[1]]; k=cv2.GaussianBlur(((x>216)&(x<442)&(y>897+(x-210)*.012)&(y<937+(x-210)*.012)).astype(np.float32),(0,0),1.5); a[...,3]=(a[...,3]*(1-.42*k)).astype(np.uint8)   # kristalin arkasindaki masa gorunsun
            im=Image.fromarray(onc(a))
        kay(im,f'oda/{f[:-4]}.webp',84)
    print('oda',len(os.listdir(HEDEF+'oda')))
ODFON=((240,236,229),(196,186,172))
def yapfoto():
    PK.foto.clear(); cizF(); cizO(); var_={u['kod'] for u in KAT['urun']}
    for k,f in PK.foto.items():
        if k.split('_')[0] in var_: kay(f,f'foto/{k}.webp',82)
    print('foto',len(PK.foto))
def odafoto():
    # esyanin kendi fotografi: parca, sade odada yakin kirpilir (duvar: butun oda)
    o={k:np.array(Image.open(HEDEF+'oda/'+k+'.webp').convert('RGBA')).astype(np.float32) for k,*_ in KAT['oda'] if os.path.exists(HEDEF+'oda/'+k+'.webp')}
    def kat_(l):
        t=o[l[0]][...,:3].copy()
        for a in l[1:]: q=o[a]; m=q[...,3:]/255; t=t*(1-m)+q[...,:3]*m
        return t
    for k,ad,yer,*_ in KAT['oda']:
        if k not in o: print('yok',k); continue
        l=['duvar_krem']
        if yer=='duvar': l=[k,'perde_krem' if k!='duvar_krem' else 'perde_bordo']
        elif yer.startswith('masa_') or yer=='isimlik': l+=['masa_ceviz',k]
        elif yer=='masa': l+=['koltuk_siyah',k]
        else: l+=[k]
        t=kat_(l); H,W=t.shape[:2]
        if yer=='duvar': x0,y0,g=60,90,880
        elif yer=='masa': x0,y0,g=210,540,580
        else:
            al_=o[k][...,3]>200; n,lab,st,_=cv2.connectedComponentsWithStats(al_.astype(np.uint8)); iy=[i for i in range(1,n) if st[i,4]>30]; x0=min(st[i,0] for i in iy); y0=min(st[i,1] for i in iy); x1=max(st[i,0]+st[i,2] for i in iy); y1=max(st[i,1]+st[i,3] for i in iy); g=int(min(1000,max(max(x1-x0,y1-y0)*(1.18 if yer not in('masa',) else 1.04),190))); cx,cy=(x0+x1)/2,(y0+y1)/2; x0=int(max(0,min(W-g,cx-g/2))); y0=int(max(0,min(H-g,cy-g/2)))
        kay(ims(t[y0:y0+g,x0:x0+g]).resize((480,480),Image.LANCZOS),f'foto/{k}.webp',82)
    print('odafoto',len(o))
def yapafis():
    afis(); 
    for i in(1,2,3,4): kay(Image.open(C+f'g/afis{i}.jpg'),f'foto/afis{i}.webp',84)
    o=lambda k:np.array(Image.open(HEDEF+'oda/'+k+'.webp').convert('RGBA')).astype(np.float32); t=o('duvar_zumrut')[...,:3]
    for a in('perde_krem','sol_vitrin','yer_kure','bayrak_tek','koltuk_bordo','masa_mermer','ust_satranc','ust_cicek','ust_abajur','ust_cay'): q=o(a); m=q[...,3:]/255; t=t*(1-m)+q[...,:3]*m
    # sag tarafta oda, solda yazi icin koyu yesil gecis
    h=620; w=1200; g=cv2.resize(t,(1000,1120),interpolation=cv2.INTER_AREA)[330:330+620,0:1000]; im=np.zeros((h,w,3),np.float32); im[:]=(20,52,44); im[:,200:]=g; x=np.clip((np.arange(w)-300)/420,0,1)[None,:,None]; x=x*x*(3-2*x); im=np.array((20,52,44),np.float32)*(1-x)+im*x; kay(ims(im),'foto/afis5.webp',84)
if __name__=='__main__':
    for k,f in(('kafa',yapkafa),('giy',yapgiy),('sahne',yapsahne),('oda',yapoda),('foto',yapfoto),('odafoto',odafoto),('afis',yapafis),('katman',yapkatman)):
        if k in SECIM: f()
    print(sum(os.path.getsize(os.path.join(d,x)) for d,_,l in os.walk(HEDEF) for x in l)//1024,'KB')
