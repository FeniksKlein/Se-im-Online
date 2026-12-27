"""Magaza + gardirop katmanlari: tek kamera, tek isik; ust / alt / ayakkabi / kafa ayri resim. Depth ile yaka onu ayrilir."""
import kadro2 as KD, oyuncular as O
from kadro2 import *
from oyuncular import koyu,hue,ard,LAC,KOM,GRI,BOR,SY,KK,KA,KE,KU,SA,KI
import tamboy as TB
YER='/home/claude/kisi/dolap/'; os.makedirs(YER,exist_ok=True); W_,H_=900,1800
O_={q['ad']:q for q in O.E_+O.K_}; ANA={'e':'e01','k':'k01'}
def ortam(c,golge=False):
    H=1.80 if c=='e' else 1.72; isik('a',(-1.7,-2.9,2.6),(0,0,1.15),150,1.3,(1,.955,.90)); isik('b',(2.4,-2.6,1.3),(0,0,.95),70,2.4,(.84,.90,1)); isik('k',(1.6,1.9,2.3),(0,0,1.2),115,.9,(1,.93,.85)); isik('k2',(-1.8,1.8,1.8),(0,0,1.1),75,.9,(.80,.88,1)); W=bpy.context.scene.world.node_tree.nodes['Background']; W.inputs[0].default_value=(.42,.46,.55,1); W.inputs[1].default_value=.26
    if golge: bpy.ops.mesh.primitive_plane_add(size=6,location=(0,0,0)); bpy.context.object.is_shadow_catcher=True
    d=7.4; kamera((d*math.sin(.20),-d*math.cos(.20),1.25),(0,0,H*.505),130)
def cizd(z0,z1,c,x=.42):
    """bolgesel ciz; RGBA (float, on carpimsiz) + derinlik"""
    import OpenEXR
    from bpy_extras.object_utils import world_to_camera_view as wc
    s=bpy.context.scene; vl=bpy.context.view_layer; vl.cycles.denoising_store_passes=True; vl.use_pass_z=True; vl.use_pass_object_index=True; vl.pass_alpha_threshold=.5; bpy.context.view_layer.update(); cam=s.camera
    for o in s.objects: o.pass_index=1 if o.name.split('.')[0] in('sac','sakal','kas','kirpik') else 0
    q=[wc(s,cam,Vector((a,b,z))) for a in(-x,x) for b in(-.2,.2) for z in(z0,z1)]; s.render.use_border=True; s.render.use_crop_to_border=False; s.render.border_min_x=max(0,min(p.x for p in q)); s.render.border_max_x=min(1,max(p.x for p in q)); s.render.border_min_y=max(0,min(p.y for p in q)); s.render.border_max_y=min(1,max(p.y for p in q))
    r=s.render.image_settings; r.media_type='MULTI_LAYER_IMAGE'; r.file_format='OPEN_EXR_MULTILAYER'; r.color_depth='32'; r.exr_codec='ZIP'; s.render.filepath='/tmp/_dl_x'; bpy.ops.render.render(write_still=True)
    f='/tmp/_dl_x.exr'; f=f if os.path.exists(f) else '/tmp/_dl_x'; C={n:v for p in OpenEXR.File(f,separate_channels=True).parts for n,v in p.channels.items()}; g=lambda ek:next(np.asarray(v.pixels,dtype=np.float32) for n,v in C.items() if n.endswith(ek)); T=np.stack([g('Combined.'+a) for a in 'RGBA'],-1); N_=np.stack([g('Noisy Image.'+a) for a in 'RGB'],-1); Z=g('Depth.Z') if any(n.endswith('Depth.Z') and 'Denois' not in n for n in C) else g('.Z'); Z=next(np.asarray(v.pixels,dtype=np.float32) for n,v in C.items() if n.endswith('.Depth.Z') or n.endswith('.Z') and 'Denois' not in n); ix=g('Index.X'); os.remove(f)
    m=cv2.GaussianBlur((ix>.5).astype(np.float32),(0,0),1.)[...,None]; w=.12+.36*m; L=T[...,:3].max(-1,keepdims=True); N_=np.minimum(N_,L*2.2+.02); T[...,:3]=T[...,:3]*(1-w)+N_*w
    h,wd=T.shape[:2]; im=bpy.data.images.new('son',wd,h,alpha=True,float_buffer=True); im.colorspace_settings.name='Linear Rec.709'; im.alpha_mode='PREMUL'; im.pixels.foreach_set(T[::-1].astype(np.float32).ravel()); r.media_type='IMAGE'; r.file_format='PNG'; r.color_mode='RGBA'; r.color_depth='8'; im.save_render('/tmp/_dl.png',scene=s); return np.array(Image.open('/tmp/_dl.png').convert('RGBA')),np.where(Z>1e6,99,Z)
def yaz(ad,a,z=None):
    Image.fromarray(a).save(YER+ad+'.png'); 
    if z is not None: np.savez_compressed(YER+ad+'_z.npz',z=z.astype(np.float16) if 0 else z.astype(np.float32))
def tex_ana(c):
    q=dict(O_[ANA[c]]); q.update(sac=('',KK),sakal=None,gozluk=None,ortu=None); q['c']=c; y,tex=hazirla(q,.20); return y,tex
def parca_ciz(ad,av,tip,renk,c,sp=18,z0=.60):
    sahne(W_,H_,sp); y,tex=tex_ana(c); kafa=[o for o in bpy.context.scene.objects]
    if tip==0:
        u=TB.koy(av,0,TB.korua(av,renk) if renk else renk,TB.elboya(av,tex,None if av=='Female_Adult_06' else elten(tex,av))); 
        
        if av!='Female_Adult_06': boyunluk(av,tex,y); kaynat(u)
    else: TB.koy(av,tip,renk,elten(tex,av) if (tip==1 or c=='k') else None)
    for o in kafa: bpy.data.objects.remove(o)
    ortam(c,tip==2); a,z=cizd(*{0:(z0,1.64),1:(-.02,1.10),2:(-.06,.40)}[tip],c); yaz(ad,a,z)
def kafa_ciz(ad,kim,sac,sakal_=None,gz=None,ortu_=None,kir=None,sp=26):
    q=dict(O_[kim]); q.update(sac=sac,sakal=sakal_,gozluk=gz,ortu=ortu_); 
    if kir is not None: q['kir']=kir
    c=q['c']; sahne(W_,H_,sp); y,tex=hazirla(q,.20)
    if ortu_:
        P2,T,uv=ortu(); P2=orteit(P2,T,(cKDTree(np.zeros((8,3))+9),np.zeros((8,3))+9,np.zeros((8,3))),y,True); tepekes(y); o=nesne('ortu',P2,T,uv,kumasmalz('Female_Adult_06','f202_head',ortu_,.72),sub=1); o.modifiers[0].uv_smooth='PRESERVE_BOUNDARIES'
    else:
        kenarsol(y); s,r=q['sac']
        if s: hh,rr=stil(y,s,yog=.85,**q.get('sacek',{})); egriler('sac',hh,rr*1.2,rr*.42,sacmalz(r,kir=q.get('kir',0)))
    if q.get('sakal'): egriler('sakal',sakal(y,q['sakal']),.000062,.000024,sacmalz(q['sac'][1],puruz=.35,kir=q.get('kir',0),ad='sk'))
    if gz: gozluk(y,gz)
    ortam(c); a,z=cizd(1.05 if ortu_ else 1.30,1.86,c,.42 if ortu_ else .2); yaz(ad,a,z)
def derinlik(ad,c):
    sahne(W_,H_,2); y,tex=tex_ana(c); ortam(c); a,z=cizd(1.30,1.86,c,.2); np.savez_compressed(YER+ad+'_z.npz',z=z); Image.fromarray(a).save(YER+ad+'.png')
KOT=lambda a:np.clip((a.astype(np.float32)/255)**1.35*np.array([112,140,176],np.float32),0,255);
MOR=(96,72,140); YES=(38,74,58); MAV=(64,92,140)
U=[] # (ad, tur, fonksiyon)
def E(ad,av,renk=None): U.append((ad,lambda:parca_ciz(ad,av,0,renk,'e')))
def EA(ad,av,renk=None): U.append((ad,lambda:parca_ciz(ad,av,1,renk,'e')))
def ES(ad,av,renk=None): U.append((ad,lambda:parca_ciz(ad,av,2,renk,'e')))
def W(ad,av,renk=None): U.append((ad,lambda:parca_ciz(ad,av,0,renk,'k')))
def WA(ad,av,renk=None): U.append((ad,lambda:parca_ciz(ad,av,1,renk,'k')))
def WS(ad,av,renk=None): U.append((ad,lambda:parca_ciz(ad,av,2,renk,'k')))
def KF(ad,*a,**k): U.append((ad,lambda:kafa_ciz(ad,*a,**k)))
U.append(('zk_e',lambda:derinlik('zk_e','e'))); U.append(('zk_k',lambda:derinlik('zk_k','k'))); KF('h_e1','e01',('yan',KK)); KF('h_k1','k01',('kut',(30,21,16)))
E('t_e1a','Business_Male_01',LAC); EA('a_e1a','Business_Male_06'); ES('s_e1','Business_Male_01'); W('t_k1a','Business_Female_01'); WA('a_k1a','Pilot_Female_01'); WS('s_k1','Business_Female_03')
E('t_e1b','Business_Male_01',ard(KOM,hue(170,8,(38,70,120),110))); E('t_e1c','Business_Male_01',ard(GRI,hue(170,8,(96,24,38),110))); E('t_e2a','Business_Male_03',KOM); E('t_e2b','Business_Male_03',LAC); E('t_e3','Business_Male_05'); E('t_e4','Male_Adult_03'); E('t_e5','Male_Adult_07'); E('t_e6','Business_Male_04'); E('t_e7','Business_Male_06'); E('t_e8','Business_Male_07'); E('t_e9','Male_Adult_08'); E('t_e10','Male_Adult_14'); E('t_e11a','Construction_Male_01'); E('t_e11b','Delivery_Male_01'); E('t_e12','Wood_Male_01'); E('t_e13','Male_Adult_11'); E('t_e14','Male_Adult_02'); E('t_e15','Male_Adult_13'); E('t_e16','Male_Adult_05'); E('t_e17','Male_Adult_12'); E('t_e18','Male_Adult_10'); E('t_e19','Male_Adult_20'); E('t_e20a','Male_Adult_06'); E('t_e20b','Male_Adult_06',hue(170,8,YES,140)); E('t_e21','Male_Adult_01')
EA('a_e1b','Business_Male_06',LAC); EA('a_e1c','Business_Male_06',GRI); EA('a_e2','Male_Adult_14'); EA('a_e3','Construction_Male_01'); EA('a_e4','Construction_Male_01',KOT); EA('a_e5','Male_Adult_08')
ES('s_e2','Male_Adult_14'); ES('s_e3','Male_Adult_07'); ES('s_e4','Male_Adult_12'); ES('s_e5','Male_Adult_05')
W('t_k1b','Business_Female_01',BOR); W('t_k1c','Business_Female_01',LAC); W('t_k2a','Business_Female_02'); W('t_k2b','Business_Female_02',hue(165,12,(34,46,84),40)); W('t_k3','Business_Female_03'); W('t_k4a','Business_Female_04'); W('t_k4b','Business_Female_04',GRI); W('t_k5','Female_Adult_05'); W('t_k6','Female_Adult_07'); W('t_k7','Female_Adult_14'); W('t_k8','Female_Adult_09'); W('t_k9','Female_Adult_02'); W('t_k10a','Female_Adult_15'); W('t_k10b','Female_Adult_15',hue(100,150,(30,98,78),40)); W('t_k11','Female_Adult_01'); W('t_k11b','Female_Adult_01',hue(150,179,(150,182,214),30)); W('t_k12','Female_Adult_01',hue(150,179,(226,226,230),30)); W('t_k13','Female_Adult_13'); U.append(('t_k14',lambda:parca_ciz('t_k14','Female_Adult_11',0,None,'k',z0=.30))); W('t_k15','Female_Adult_17'); W('t_k16','Female_Adult_04')
WA('a_k1b','Pilot_Female_01',LAC); WA('a_k2','Female_Adult_05'); WA('a_k3','Female_Adult_01'); WA('a_k4','Business_Female_03'); WA('a_k5','Female_Adult_15'); WA('a_k6','Female_Adult_02'); WA('a_k14','Female_Adult_11')
WS('s_k2','Female_Adult_02'); WS('s_k3','Female_Adult_14'); WS('s_k4','Female_Adult_05'); WS('s_k5','Female_Adult_11'); WS('s_k6','Female_Adult_15')
KF('h_e2','e02',('geri',SY),'kisa'); KF('h_e3','e08',('modern',SY),'kirli'); KF('h_e4','e05',('yan',KA),kir=.42); KF('h_e5','e11',('kivircik',KK),'kirli','kemik'); KF('h_e6','e09',('geri',KU)); KF('h_e7','e02',('modern',KA),'kisa','gunes'); KF('h_e8','e04',('seyrek',(84,70,58)),None,'metal',kir=.62)
KF('h_k2','k19',('altopuz',KK)); KF('h_k3','k10',('kut',SA)); KF('h_k4','k15',('topuz',KE)); KF('h_k5','k16',('kisakadin',KK),None,'kemik'); KF('h_k6','k03',('',KK),None,None,(.60,.69,.80)); KF('h_k7','k09',('',KK),None,None,(.92,.86,.76)); KF('h_k8','k19',('altopuz',KI),None,'gunes'); KF('h_k9','k02',('altopuz',(74,56,42)),None,'metal',kir=.62)
TUN=lambda h:hue(12,38,h,22)
def UT(ad,h=None): U.append((ad,lambda:parca_ciz(ad,'Female_Adult_06',0,h,'k',z0=.28)))
UT('t_k20a'); UT('t_k20b',TUN((44,56,92))); UT('t_k20c',TUN((112,44,56))); UT('t_k20d',TUN((176,122,124))); UT('t_k20e',TUN((40,40,44)))

for n_,h_ in(('a',None),('b',koyu((30,38,66),110)),('c',koyu((76,30,38),110)),('d',koyu((104,84,70),110)),('e',koyu((150,132,110),110))): WA('a_k21'+n_,'Female_Adult_10',h_)
WS('s_k7','Pilot_Female_01')
KF('h_k1o4','k01',('',KK),None,None,(.17,.17,.18)); KF('h_k1o5','k01',('',KK),None,None,(.34,.52,.45)); KF('h_k1o6','k01',('',KK),None,None,(.66,.55,.46)); KF('h_k10','k13',('',KK),None,None,(.70,.74,.66)); KF('h_k11','k03',('',KK),None,None,(.80,.58,.58))
if __name__=='__main__':
    sec=sys.argv[1:]; print(len(U))
    for ad,f in U:
        if (sec and ad not in sec) or os.path.exists(YER+ad+'.png'): continue
        t=time.time()
        try: f(); print('TAMAM',ad,round(time.time()-t),flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc()
