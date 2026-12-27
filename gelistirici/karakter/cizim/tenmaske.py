"""kiyafet katmanlarindaki ten bolgesi maskesi (el, boyun, kol, bacak): dolap/<ad>_t.png"""
import os,sys
import dolap as D
from dolap import *
TMP='/tmp/_tm'
SON={}   # ad -> (av,tip,renk,c)
def topla():
    def p(ad,av,tip,renk,c,sp=18,z0=.60): SON[ad]=(av,tip,renk,c,z0)
    D.parca_ciz=p
    for ad,f in D.U:
        if ad[:2] in('t_','a_','s_'): f()
def isima(m,im=None):
    t=m.node_tree; b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Specular IOR Level'].default_value=0; b.inputs['Coat Weight'].default_value=0; b.inputs['Sheen Weight'].default_value=0; b.inputs['Subsurface Weight'].default_value=0
    if im: ti=t.nodes.new('ShaderNodeTexImage'); ti.image=im; t.links.new(ti.outputs[0],b.inputs['Emission Color'])
    else: b.inputs['Emission Color'].default_value=(1,1,1,1)
    for l in list(b.inputs['Base Color'].links): t.links.remove(l)
    b.inputs['Emission Strength'].default_value=1.
def maske_(ad):
    av,tip,renk,c,z0=SON[ad]; s_=sahne(W_,H_,4); y,tex=tex_ana(c); kafa=[o for o in bpy.context.scene.objects]; SK={}
    def ikili_(fn):
        a,b=fn(tex),fn((tex.astype(np.float32)*.5).astype(np.uint8))
        def g(rgb):
            A=np.asarray(a(rgb),np.float32); B=np.asarray(b(rgb),np.float32); m=np.clip((A-B).sum(-1)/np.maximum(A.sum(-1),30)/.42,0,1); SK['m']=m; return A
        return g
    if tip==0:
        fn=ikili_(lambda t:TB.elboya(av,t,None if av=='Female_Adult_06' else elten(t,av))); u=TB.koy(av,0,TB.korua(av,renk) if renk else renk,fn)
        if av!='Female_Adult_06': boyunluk(av,tex,y); kaynat(u)
    else: u=TB.koy(av,tip,renk,ikili_(lambda t:elten(t,av)) if (tip==1 or c=='k') else None)
    for o in kafa: bpy.data.objects.remove(o)
    m=SK.get('m'); im=imaj('mask',np.repeat((m*255)[...,None],3,-1).astype(np.uint8)) if m is not None else None
    for i,mt in enumerate(u.data.materials):
        if i==0:
            if im is None: return None
            isima(mt,im)
        else: isima(mt)
    b=bpy.data.objects.get('boyun')
    if b: isima(b.data.materials[0])
    ortam(c); [bpy.data.objects.remove(o) for o in list(bpy.context.scene.objects) if o.type=='LIGHT']; W=bpy.context.scene.world.node_tree.nodes['Background']; W.inputs[1].default_value=0
    from bpy_extras.object_utils import world_to_camera_view as wc
    import OpenEXR
    s=bpy.context.scene; s.cycles.samples=6; s.cycles.use_denoising=False; r=s.render.image_settings; r.media_type='MULTI_LAYER_IMAGE'; r.file_format='OPEN_EXR_MULTILAYER'; r.color_depth='32'; s.render.use_border=False; s.render.resolution_percentage=50; s.render.filepath=TMP; bpy.ops.render.render(write_still=True)
    f=TMP+'.exr'; f=f if os.path.exists(f) else TMP; C={n:v for p in OpenEXR.File(f,separate_channels=True).parts for n,v in p.channels.items()}; R_=next(np.asarray(v.pixels,dtype=np.float32) for n,v in C.items() if n.endswith('Combined.R')); A_=next(np.asarray(v.pixels,dtype=np.float32) for n,v in C.items() if n.endswith('Combined.A')); os.remove(f)
    k=np.clip(R_/np.maximum(A_,.02),0,1)*(A_>.02); return cv2.GaussianBlur(ss(.12,.75,k).astype(np.float32),(0,0),.6)
if __name__=='__main__':
    topla(); print(len(SON))
    for ad in SON:
        if len(sys.argv)>1 and ad not in sys.argv[1:]: continue
        if os.path.exists(YER+ad+'_t.png'): continue
        try:
            k=maske_(ad); k=np.zeros((900,450),np.float32) if k is None else k
            if ad=='a_k6': a=np.array(Image.open(YER+'a_k6.png').resize((450,900)))[...,3]/255; k=np.maximum(k,a*(np.arange(900)[:,None]>617))
            Image.fromarray((k*255).astype(np.uint8)).save(YER+ad+'_t.png'); print('TAMAM',ad,int((k>.5).sum()),flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc(); sys.stdout.flush()
