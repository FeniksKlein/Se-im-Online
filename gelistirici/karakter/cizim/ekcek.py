"""Ek katmanlar: gozluk (e01,k01), basortusu (k01); yakin urun fotograflari: inci, kravat"""
from dolap import *
import aksesuar as AK
def gz(ad,c,tip):
    sahne(W_,H_,22); y,tex=tex_ana(c); n=set(bpy.context.scene.objects); gozluk(y,tip); yeni=[o for o in bpy.context.scene.objects if o not in n]
    for o in n: o.is_holdout=True
    ortam(c); a,z=cizd(1.40,1.86,c,.2); yaz(ad,a)
def yakin_foto(ad,kim,sac,giy,renk,hedef,uz,inciv=False,sp=30,**ek):
    q=dict(O_[kim]); q.update(sac=sac,sakal=None,gozluk=None,ortu=None,**ek); c=q['c']; sahne(900,1200,sp); y,tex=hazirla(q,.20); kd=kiyafet(giy,renk,elten(tex,giy)); boyunluk(giy,tex,y); kaynat(kd[3]); kenarsol(y); s,r=sac
    if s: hh,rr=stil(y,s); egriler('sac',hh,rr,rr*.35,sacmalz(r))
    if inciv: AK.inci_diz(y)
    studyo2(c,.8,.20)
    for o in [o for o in bpy.context.scene.objects if o.type=='CAMERA']: bpy.data.objects.remove(o)
    h=np.array(hedef); kamera(tuple(h+np.array([math.sin(.22)*uz,-math.cos(.22)*uz,.03*uz])),tuple(h),85); im=ciz('/tmp/_yf'); im.save('/home/claude/kisi/aks/'+ad+'.png')
L=[('g_e_metal',lambda:gz('g_e_metal','e','metal')),('g_e_kemik',lambda:gz('g_e_kemik','e','kemik')),('g_e_gunes',lambda:gz('g_e_gunes','e','gunes')),('g_k_metal',lambda:gz('g_k_metal','k','metal')),('g_k_kemik',lambda:gz('g_k_kemik','k','kemik')),('g_k_gunes',lambda:gz('g_k_gunes','k','gunes')),
 ('h_k1o1',lambda:kafa_ciz('h_k1o1','k01',('',KK),None,None,(.95,.90,.80))),('h_k1o2',lambda:kafa_ciz('h_k1o2','k01',('',KK),None,None,(.26,.32,.48))),('h_k1o3',lambda:kafa_ciz('h_k1o3','k01',('',KK),None,None,(.80,.58,.58))),
 ('aks/inci',lambda:yakin_foto('inci','k19',('altopuz',KK),'Female_Adult_11',None,(0,-.02,1.535),.78,True,ifade=O_['k19']['ifade'])),
 ('aks/kravat',lambda:yakin_foto('kravat','e01',('yan',KK),'Business_Male_01',LAC,(0,-.09,1.475),.80))]
if __name__=='__main__':
    for ad,f in L:
        if len(sys.argv)>1 and ad not in sys.argv[1:]: continue
        yol='/home/claude/kisi/'+ad+'.png' if '/' in ad else YER+ad+'.png'
        if os.path.exists(yol): continue
        try: f(); print('TAMAM',ad,flush=True)
        except Exception: import traceback; print('HATA',ad); traceback.print_exc()
