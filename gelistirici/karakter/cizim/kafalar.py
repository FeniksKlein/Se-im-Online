"""Oyun icin kafa katmanlari (tam boy kamera, 900x1800): yuz x sac, sakal, basortusu.
   Cikti kafa/<ad>.png (RGBA) + kafa/<ad>_m.png (R=sac, G=ten). Kullanim: python3 kafalar.py <surec> <surec_sayisi>"""
import os,sys
SUREC=int(sys.argv[1]) if len(sys.argv)>1 else 0; ADET=int(sys.argv[2]) if len(sys.argv)>2 else 1; SEC=sys.argv[3:]
import dolap as D
from dolap import *
import kadro2 as KD
YK=os.environ.get('YK','/home/claude/kisi/kafa/'); NOTR=(80,66,54); SACR=None; SACK={}; TMP=f'/tmp/_kf{SUREC}'
SE=['kisa','yan','geri','modern','kivircik','seyrek']; SK_=['uzundalga','kut','altopuz','kisakadin','omuz','topuz']; SB=['kirli','kisa','gur','biyik','pos','keci']
def cek(z0,z1,x=.42):
    """bolgesel ciz: RGBA + nesne indeksi (1 kil, 2 ten, 0 diger)"""
    import OpenEXR
    from bpy_extras.object_utils import world_to_camera_view as wc
    s=bpy.context.scene; s.render.threads_mode='FIXED'; s.render.threads=1 if ADET>1 else 2; vl=bpy.context.view_layer; vl.cycles.denoising_store_passes=True; vl.use_pass_object_index=True; vl.update(); cam=s.camera
    for o in s.objects: n=o.name.split('.')[0]; o.pass_index=1 if n in('sac','sakal') else 3 if n in('kas','kirpik') else 2 if n.startswith('kafa') else 0
    q=[wc(s,cam,Vector((a,b,z))) for a in(-x,x) for b in(-.2,.2) for z in(z0,z1)]; s.render.use_border=True; s.render.use_crop_to_border=True; s.render.border_min_x=max(0,min(p.x for p in q)); s.render.border_max_x=min(1,max(p.x for p in q)); s.render.border_min_y=max(0,min(p.y for p in q)); s.render.border_max_y=min(1,max(p.y for p in q))
    r=s.render.image_settings; r.media_type='MULTI_LAYER_IMAGE'; r.file_format='OPEN_EXR_MULTILAYER'; r.color_depth='32'; r.exr_codec='ZIP'; s.render.filepath=TMP; bpy.ops.render.render(write_still=True)
    f=TMP+'.exr'; f=f if os.path.exists(f) else TMP; C={n:v for p in OpenEXR.File(f,separate_channels=True).parts for n,v in p.channels.items()}; g=lambda ek:next(np.asarray(v.pixels,dtype=np.float32) for n,v in C.items() if n.endswith(ek)); T=np.stack([g('Combined.'+a) for a in 'RGBA'],-1); N_=np.stack([g('Noisy Image.'+a) for a in 'RGB'],-1); ix=g('Index.X'); os.remove(f)
    m=cv2.GaussianBlur(((ix>.5)&(ix!=2)).astype(np.float32),(0,0),1.)[...,None]; w=.10+float(os.environ.get('KM','.14'))*m; L=T[...,:3].max(-1,keepdims=True); N_=np.minimum(N_,L*2.2+.02); T[...,:3]=T[...,:3]*(1-w)+N_*w
    h,wd=T.shape[:2]; im=bpy.data.images.new('son',wd,h,alpha=True,float_buffer=True); im.colorspace_settings.name='Linear Rec.709'; im.alpha_mode='PREMUL'; im.pixels.foreach_set(T[::-1].astype(np.float32).ravel()); r.media_type='IMAGE'; r.file_format='PNG'; r.color_mode='RGBA'; r.color_depth='8'; im.save_render(TMP+'.png',scene=s); bpy.data.images.remove(im); a=np.array(Image.open(TMP+'.png').convert('RGBA')); X0=int(round(W_*s.render.border_min_x)); Y0=H_-int(round(H_*s.render.border_max_y)); X0=min(X0,W_-wd); Y0=min(max(Y0,0),H_-h); A=np.zeros((H_,W_,4),np.uint8); I=np.zeros((H_,W_),np.float32); A[Y0:Y0+h,X0:X0+wd]=a; I[Y0:Y0+h,X0:X0+wd]=ix; return A,I
KOYU_,ACIK_=(15,12,11),(232,222,212)
def ikili(z0,z1,x,ad='sac',puruz=.28):
    """ayni sac bir koyu bir acik cizilir; her sac rengi ikisinin arasindan bulunur (parlama ve kenar isigi korunur)"""
    a,ix=cek(z0,z1,x); o=next(o for o in bpy.context.scene.objects if o.name.split('.')[0]==ad); o.data.materials[0]=sacmalz(ACIK_,puruz=puruz,ad=ad+'2'); bpy.context.scene.cycles.samples=8; b,_=cek(z0,z1,x); return a,ix,b
def yaz_(ad,a,ix,b=None):
    if b is not None: Image.fromarray(b).save(YK+ad+'_a.png')
    k=ss(.04,.34,cv2.GaussianBlur((ix==1).astype(np.float32),(0,0),1.7)); t=cv2.GaussianBlur((ix==2).astype(np.float32),(0,0),.8); Image.fromarray(a).save(YK+ad+'.png'); Image.fromarray(np.dstack([k*255,t*255,k*0]).clip(0,255).astype(np.uint8)).save(YK+ad+'_m.png')
def kisi(f,sac,sakal_=None,ortu_=None):
    q=dict(O_[f]); q.setdefault('kasrenk',q['sac'][1]); q.update(sac=(sac,NOTR),kir=0,sakal=sakal_,gozluk=None,ortu=ortu_); q['ton_kir']=0; return q
def yuzsac(f,s):
    q=kisi(f,s); c=q['c']; sahne(W_,H_,15); y,tex=hazirla(q,.20); y.o.name='kafa'; kenarsol(y); ek=None
    if s in('uzun','uzundalga','omuz'): kd=kiyafet('Business_Female_01',None,None,kol=40); ek=yuzeyal(kd[3]); bpy.data.objects.remove(kd[3])
    if s: sk=q.get('sacek',{}) if s=='yan' else {}; hh,rr=stil(y,s,ekc=ek,yog=.60 if s not in('uzundalga','omuz') else .48,**sk); egriler('sac',hh,rr*2.,rr*.8,sacmalz(SACR or KOYU_,**SACK))
    ortam(c); return ikili(1.30,1.86,.30) if s and not SACR else cek(1.30,1.86,.30)
def sakalli(f,s):
    q=kisi(f,'',s); sahne(W_,H_,14); y,tex=hazirla(q,.20); y.o.name='kafa'; kenarsol(y); egriler('sakal',sakal(y,s),.000062,.000024,sacmalz(KOYU_,puruz=.35,ad='sk')); ortam('e'); a,ix,b=ikili(1.54,1.71,.11,'sakal',.35)
    k=(ix==1).astype(np.float32); o=ss(.02,.55,cv2.GaussianBlur(k,(0,0),3.4)*1.6); a=a.copy(); a[...,3]=(a[...,3]*o).clip(0,255).astype(np.uint8); return a,ix,b
def ortulu(f):
    q=kisi(f,'',None,(1.,1.,1.)); sahne(W_,H_,20); y,tex=hazirla(q,.20); y.o.name='kafa'; P2,T,uv=ortu(); P2=orteit(P2,T,(cKDTree(np.zeros((8,3))+9),np.zeros((8,3))+9,np.zeros((8,3))),y,True); tepekes(y); o=nesne('ortu',P2,T,uv,kumasmalz('Female_Adult_06','f202_head',(.86,.84,.80),.72),sub=1); o.modifiers[0].uv_smooth='PRESERVE_BOUNDARIES'; ortam('k'); a,ix=cek(1.05,1.86,.42)
    # sac kanali yerine kumas kanali: ortu pikselleri
    k=((ix==0)&(a[...,3]>8)).astype(np.float32); goz=cv2.morphologyEx(k.astype(np.uint8),cv2.MORPH_OPEN,np.ones((5,5),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(goz); k=(lab==1+st[1:,4].argmax()).astype(np.float32); ix=np.where(k>0,1.,np.where(ix==1,0,ix)); return a,ix
IS=[]; ON_={**{f'e{i:02d}':O_[f'e{i:02d}']['sac'][0] for i in range(1,21)},**{f'k{i:02d}':{'uzun':'uzundalga','':'kut'}.get(O_[f'k{i:02d}']['sac'][0],O_[f'k{i:02d}']['sac'][0]) for i in range(1,21)}}
EL,KL=[f'e{i:02d}' for i in range(1,21)],[f'k{i:02d}' for i in range(1,21)]; yz=lambda f,s:(f'{f}_{s}',lambda:yuzsac(f,s))
for e,k in zip(EL,KL): IS+=[yz(e,''),(f'{k}_ortu',lambda k=k:ortulu(k)),yz(k,ON_[k])]+([yz(e,ON_[e])] if ON_[e] else [])
for s in SB: IS+=[(f'{e}_b_{s}',lambda e=e,s=s:sakalli(e,s)) for e in EL]
for n in range(max(len(SE),len(SK_))):
    for e,k in zip(EL,KL): IS+=([yz(e,SE[n])] if n<len(SE) and SE[n]!=ON_[e] else [])+([yz(k,SK_[n])] if n<len(SK_) and SK_[n]!=ON_[k] else [])
if __name__=='__main__':
    print(len(IS))
    for n,(ad,f) in enumerate(IS):
        if SEC and ad not in SEC: continue
        if not SEC and n%ADET!=SUREC: continue
        if os.path.exists(YK+ad+'_m.png'): continue
        t=time.time()
        try: yaz_(ad,*f()); print('TAMAM',ad,round(time.time()-t),flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc(); sys.stdout.flush()
