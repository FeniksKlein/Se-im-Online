import sys,os,json,base64,io; sys.path[:0]=['/home/claude/kisi','/home/claude/magaza']
import numpy as np,cv2
from PIL import Image,ImageFilter
from birlestir import *
from katalog import P
AK='/home/claude/kisi/aks/'; KT='/home/claude/kisi/katman/'; SON='/home/claude/kisi/son/'; C='/home/claude/magaza/site/'; os.makedirs(C+'paket',exist_ok=True); os.makedirs(C+'g',exist_ok=True)
var=lambda a:os.path.exists(Y+a+'.png')
def acik(im,tepe=(243,241,238),alt=(214,210,205)):
    """acik studyo fonu"""
    a=np.array(im).astype(np.float32); h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; r=np.hypot((x-w*.5)/(w*.85),(y-h*.35)/(h*.85)); t=np.clip(r,0,1)[...,None]**1.6; f=np.array(tepe)*(1-t)+np.array(alt)*t; al_=a[...,3:4]/255 if a.shape[2]==4 else 1; return Image.fromarray((a[...,:3]*al_+f*(1-al_)).clip(0,255).astype(np.uint8))
def b64(im,q=84,fmt='WEBP',**k): b=io.BytesIO(); im.save(b,fmt,quality=q,method=6,**k); return base64.b64encode(b.getvalue()).decode()
def kirp(im,x0,y0,w): h=int(w*4/3); return im.crop((x0,y0,x0+w,y0+h)).resize((480,640),Image.LANCZOS)
def krboya(a,hedef,kutu=None):
    """kirmizi kravati hedef renge cek"""
    a=a.copy(); u=a[...,:3].clip(0,255).astype(np.uint8); H=cv2.cvtColor(u,cv2.COLOR_RGB2HSV); h_,s,v=H[...,0].astype(int),H[...,1],H[...,2]; m=(((h_>=170)|(h_<=8))&(s>120)&(v>45)).astype(np.uint8)
    if kutu: k=np.zeros_like(m); k[kutu[1]:kutu[3],kutu[0]:kutu[2]]=1; m&=k
    n,lab,st,_=cv2.connectedComponentsWithStats(m)
    if n>1: m=(lab==1+st[1:,4].argmax()).astype(np.uint8)
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); w=cv2.GaussianBlur(cv2.dilate(m,np.ones((3,3),np.uint8)).astype(np.float32),(0,0),.8)[...,None]; L=a[...,:3]@np.array([.3,.59,.11]); o=np.median(L[m>0]); q=(L/o)[...,None]*np.array(hedef,np.float32); a[...,:3]=a[...,:3]*(1-w)+q*w; return a,w[...,0]
KR={'kr0':None,'kr1':(94,22,40),'kr2':(26,38,74),'kr3':(22,72,56),'kr4':(150,112,52)}
# ---------------------------------------------------------------- fotograflar
E_H=['h_e1','h_e2','h_e3','h_e4','h_e6','h_e5','h_e8','h_e7']; K_H=['h_k2','h_k1','h_k3','h_k4','h_k5','h_k8','h_k9']
TK=['h_k6','h_k7']
EALT={'takim':'a_e1a','ust':'a_e4','dis':'a_e3'}; KALT={'takim':'a_k1a','ust':'a_k1a','dis':'a_k3','elbise':'a_k14'}
OZEL={'e1':['h_e1','h_e4','h_e8'],'e2':['h_e2','h_e1'],'e3':['h_e3'],'e4':['h_e4'],'e5':['h_e5'],'e17':['h_e7'],'e16':['h_e8'],'e6':['h_e2'],'e7':['h_e6'],'e8':['h_e8'],'e9':['h_e6'],'e18':['h_e3'],'e19':['h_e5'],'k1':['h_k2','h_k5','h_k3'],'k2':['h_k9','h_k2'],'k3':['h_k9'],'k4':['h_k1','h_k3'],'k5':['h_k4'],'k6':['h_k8'],'k7':['h_k3'],'k8':['h_k9'],'k10':['h_k1','h_k2'],'k16':['h_k8']}
ALTU={'e1':['a_e1b','a_e1a','a_e1c'],'e2':['a_e1a','a_e1b'],'e4':['a_e2'],'e5':['a_e4'],'k3':['a_k4'],'k14':['a_k14'],'k5':['a_k2'],'k9':['a_k6'],'k10':['a_k5','a_k5'],'k2':['a_k1a','a_k1b'],'k1':['a_k1a','a_k1a','a_k1b']}
foto={}
def sacboya(ad,hedef,n=(96,80,64)):
    a=np.array(Image.open(KT+ad+'.png')).astype(np.float32); m=np.array(Image.open(KT+ad+'_m.png').convert('L')).astype(np.float32)[...,None]/255; l=(a[...,:3]/255)**2.2; t=(np.array(hedef)/255)**2.2; z=(np.array(n)/255)**2.2; h=l*(t/z)+np.maximum(0,l@np.array([.3,.59,.11])-.10)[...,None]*.4*max(0,1-t.sum()/z.sum()); a[...,:3]=((l*(1-m)+h*m).clip(0,1))**(1/2.2)*255; return a
def cizF():
    sira={'e':0,'k':0}
    for p in P:
        for j,r in enumerate(p['r']):
            k=r['k']; c=p['c']; f=None
            if p['yuva']=='ust':
                if not var(k): print('yok',k); continue
                hs=OZEL.get(p['id']); H=hs[j%len(hs)] if hs else (E_H if c=='e' else K_H)[sira[c]%(8 if c=='e' else 7)]; sira[c]+=j==0 and not hs
                a=(ALTU.get(p['id']) or [None])[min(j,len(ALTU.get(p['id'],[0]))-1)] or (EALT if c=='e' else KALT)[p['kat']]; im=res(kur(H,k,a,'s_%s1'%c)); f=kirp(acik(im),172,52 if c=='e' else 88,556) if p['kat']!='elbise' else kirp(acik(res(kur(H,k,'a_k14','s_k5',True))),60,95,780)
            elif p['yuva']=='alt':
                t={'e':'t_e7','k':'t_k12'}[c]; s=SAB.get(k) or {'e':'s_e2','k':'s_k4'}[c] ; 
                if c=='k' and p.get('etek') and k not in SAB: s='s_k1'
                f=kirp(acik(res(kur('h_%s1'%c,t,k,s,bool(p.get('etek'))))),118,858 if c=='e' else 900,664)
            elif p['yuva']=='ayak':
                a={'e':'a_e1a','k':'a_k4'}[c]; a={'s_k2':'a_k6','s_k3':'a_k2','s_k4':'a_k2','s_e4':'a_e3','s_e5':'a_e4','s_e2':'a_e2','s_e3':'a_e5'}.get(k,a); f=kirp(acik(res(kur('h_%s1'%c,'t_%s1a'%c,a,k,k in('s_k1','s_k2')))),248,1250 if c=='e' else 1240,392)
            elif p['yuva']=='gozluk':
                y0={'e':'e01','k':'k01'}[c]; tip=k.split('_')[2]; sc={'e':{'metal':'geri','kemik':'modern','gunes':'yan'},'k':{'metal':'altopuz','kemik':'kisakadin','gunes':'kut'}}[c][tip]; im=np.zeros((800,640,4),np.float32)
                im=ust(im,sacboya(f'{y0}_s_{sc}',{'metal':(54,38,28),'kemik':(24,18,16),'gunes':(120,92,62)}[tip]))
                for ad in(f'{c}_g'+{'metal':'2' if c=='e' else '1','kemik':'5','gunes':'1' if c=='e' else '3'}[tip],f'{y0}_z_{tip}'): im=ust(im,np.array(Image.open(KT+ad+'.png')).astype(np.float32))
                f=acik(res(im)).crop((110,60,500,580)).resize((480,640),Image.LANCZOS)
            elif p['yuva']=='ortu': f=acik(Image.open(SON+{0:'k09',1:'k03',2:'k13'}[j]+'.png')).crop((20,20,620,820)).resize((480,640),Image.LANCZOS) if j!=1 and 0 else kirp(acik(res(kur(k,'t_k1c' if j==0 else 't_k3','a_k21a','s_k7',ortu=True))),236,92,428)
            elif p['yuva']=='kolye': f=acik(Image.open(AK+'inci.png')).resize((480,640),Image.LANCZOS) if os.path.exists(AK+'inci.png') else None
            elif p['yuva']=='kravat':
                if os.path.exists(AK+'kravat.png'): a=np.array(Image.open(AK+'kravat.png').convert('RGBA')).astype(np.float32); f=acik(res(krboya(a,KR[k])[0] if KR[k] else a)).resize((480,640),Image.LANCZOS)
            else:
                yol=AK+k+'.png'
                if os.path.exists(yol): i=Image.open(yol).convert('RGBA'); w,h=i.size; hh=h; ww=int(h*3/4); f=acik(i).crop(((w-ww)//2,0,(w-ww)//2+ww,h)).resize((480,640),Image.LANCZOS)
            if p['id']=='k20': f=kirp(acik(res(kur(['h_k6','h_k7','h_k10','h_k1o6','h_k11'][j],k,'a_k1a','s_k7',ortu=True))),110,60,680)
            if p['id']=='ka7': f=kirp(acik(res(kur('h_k1','t_k3',k,'s_k7'))),60,760,780)
            if f: foto[p['id']+'_'+str(j)]=f
            else: print('foto yok',p['id'],k)
def cizO():
    """kapali giyim urunlerinin basortulu fotograflari: id_rk"""
    H=['h_k7','h_k6','h_k1o3','h_k11','h_k1o6','h_k1o5','h_k10','h_k1o4','h_k1o2','h_k1o1']; A={'k1':['a_k21a','a_k1a','a_k21b'],'k2':['a_k21d','a_k21a'],'k3':['a_k21e'],'k5':['a_k21c'],'k8':['a_k1a'],'k9':['a_k21b']}; n=0
    for p in P:
        if not p.get('kap') or p['id'] in('kes','k20'): continue
        for j,r in enumerate(p['r']):
            h=H[n%10]; n+=1; k=r['k']
            if p['yuva']=='ust': f=kirp(acik(res(kur(h,k,A[p['id']][j],'s_k7',ortu=True))),110,60,680)
            elif p['yuva']=='alt': f=kirp(acik(res(kur('h_k1o1',['t_k9','t_k3','t_k5','t_k1a','t_k2a'][j] if p.get('uzun') else ['t_k20e','t_k1c'][j],k,'s_k7',ortu=True))),60,760,780)
            else: f=kirp(acik(res(kur('h_k1o1','t_k20e','a_k1a',k,ortu=True))),248,1240,392)
            foto[f"{p['id']}_{j}k"]=f
SAB={'a_k5':'s_k6'}
ELB={'t_k14':['a_k14','s_k5']}
# ---------------------------------------------------------------- katmanlar (600x1200)
kat={}
def kucuk(a): p=a.copy(); p[...,:3]*=p[...,3:]/255; p=cv2.resize(p,(600,1200),interpolation=cv2.INTER_AREA); p[...,:3]/=np.maximum(p[...,3:]/255,1e-3); return p
def cizK():
    for f in sorted(os.listdir(Y)):
        if not f.endswith('.png') or f.endswith('_t.png'): continue
        ad=f[:-4]
        if ad[:2]=='t_':
            a,z=al(ad); m=on(z,al('zk_'+ad[2])[1]); o=a.copy(); o[...,3]*=m; at=np.zeros((1200,1200,4),np.float32); at[:,:600]=kucuk(a); at[:400,600:]=kucuk(o)[:400]; at[400:1000,600:]=kucuk(golge(a))[400:1000]; kat[ad]=res(at)
            if ad=='t_e1a':
                for k,h in KR.items():
                    q,w=krboya(a,h or (190,40,42),(330,330,520,620)); q[...,3]*=w; kat[k]=res(kucuk(q))
        elif ad in('h_e1','h_k1') or ad[:2] in('a_','s_','g_','n_') or ad.startswith('h_k1o'): kat[ad]=res(kucuk(bacak(ad,np.array(Image.open(Y+f)).astype(np.float32))));  ad[:3]=='s_k' and kat.update({ad+'f':res(kucuk(bacak(ad,np.array(Image.open(Y+f)).astype(np.float32),True)))})
def paket():
    fp={}; kp={}; idx={'f':{},'k':{}}
    for p in P:
        for j,_ in enumerate(p['r']):
            k=p['id']+'_'+str(j)
            if k in foto: fp.setdefault(f"foto-{p['c']}-{p['kat']}",[]).append((k,b64(foto[k],80)))
    fp['foto-k-kapali']=[(k,b64(f,80)) for k,f in foto.items() if k.endswith('k')]
    def grup(ad):
        if ad.startswith('h_k1o'): return 'katman-k-ortu'
        if ad.startswith('a_k21') or ad[:4]=='s_k7': return 'katman-k-kapali'
        if ad[:3] in('t_e','t_k'):
            l=sorted([a for a in kat if a[:3]==ad[:3]],key=lambda a:(int(''.join(c for c in a[3:] if c.isdigit())),a)); return f'katman-{ad[2]}-ust{l.index(ad)//7+1}'
        if ad[:2]=='kr': return 'katman-e-temel'
        if ad[:2]=='n_': return 'katman-k-temel'
        return f'katman-{ad[2]}-'+('temel' if ad[:2] in('h_','g_') and 'o' not in ad[3:] or ad in('a_e1a','s_e1','a_k1a','s_k4','s_k4f') else 'alt')
    for ad,im in kat.items(): kp.setdefault(grup(ad),[]).append((ad,b64(im,84,alpha_quality=85)))
    for d,t in((fp,'f'),(kp,'k')):
        for g,l in d.items():
            open(C+f'paket/{g}.json','w').write('[\n'+',\n'.join(json.dumps(dict(a=a,d=b)) for a,b in l)+'\n]\n')
            for a,_ in l: idx[t][a]=g
            print(g,len(l),os.path.getsize(C+f'paket/{g}.json')//1024,'KB')
    vj='const URUN='+json.dumps(P,ensure_ascii=False).replace('}, {"id"','},\n{"id"')+';\nconst YER='+json.dumps(idx)+';\nconst SAB='+json.dumps(SAB)+';\nconst ELB='+json.dumps(ELB)+';\n'; open(C+'urunler.js','w').write(vj)
def afis():
    """magaza afisleri"""
    def gr(l,w,h,ad,zm):
        c=Image.new('RGBA',(w,h)); a=np.zeros((h,w,3),np.float32); y,x=np.mgrid[0:h,0:w]; t=(x/w)[...,None]; a=np.array(zm[0])*(1-t)+np.array(zm[1])*t; c=Image.fromarray(a.astype(np.uint8)).convert('RGBA')
        for H,T,A,S,etek,ortu_,x0,y0,g in l: i=res(kur(H,T,A,S,etek,ortu_)); i=i.resize((g,g*2),Image.LANCZOS); t=Image.new('RGBA',c.size); t.paste(i,(x0,y0)); c.alpha_composite(t)
        c.convert('RGB').save(C+'g/'+ad+'.jpg',quality=86)
    gr([('h_e2','t_e2b','a_e1b','s_e1',0,0,470,-10,560),('h_k2','t_k1b','a_k1a','s_k1',0,0,760,-10,560)],1200,620,'afis1',((224,21,79),(150,12,50)))
    gr([('h_k6','t_k3','a_k21e','s_k7',0,1,480,-10,560),('h_k4','t_k5','a_k2','s_k4',0,0,770,-10,560)],1200,620,'afis2',((66,44,38),(150,112,96)))
    gr([('h_e7','t_e17','a_e3','s_e4',0,0,470,-10,560),('h_e6','t_e9','a_e4','s_e4',0,0,770,-10,560)],1200,620,'afis3',((22,58,92),(80,132,168)))
    gr([('h_k7','t_k20b','a_k1a','s_k7',0,1,470,-10,560),('h_k11','t_k1b','a_k21a','s_k7',0,1,770,-10,560)],1200,620,'afis4',((38,84,74),(124,166,150)))
if __name__=='__main__': cizF(); cizO(); cizK(); paket(); afis(); print(len(foto),len(kat))
