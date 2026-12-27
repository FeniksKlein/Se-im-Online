import pickle,numpy as np,sys
from scipy.spatial import cKDTree
def kafa(ad):
    d=pickle.load(open(f'ham/{ad}.pkl','rb')); m=max(d['mesh'],key=lambda q:len(q['co'])); i=[k for k,n in enumerate(m['mat']) if n.endswith('_head')][0]
    lt=m['tri'][m['mi']==i]; return m,lt,m['uv'][lt.ravel()],m['co'][m['li'][lt.ravel()]]
ref={'m':'Business_Male_04','f':'Female_Adult_01'}
for r,l in (('Business_Male_04',['Business_Male_01','Male_Adult_03','Business_Male_07','Male_Adult_09','Male_Adult_11','Male_Adult_15','Female_Adult_01']),('Female_Adult_01',['Female_Adult_05','Female_Adult_02','Business_Female_02','Female_Adult_06','Female_Adult_11','Medical_Female_01'])):
    _,_,u0,c0=kafa(r); t=cKDTree(u0)
    for a in l:
        _,_,u,c=kafa(a); dd,ix=t.query(u); ok=(dd<.004)&(u[:,0]>.28)&(u[:,0]<.72)&(u[:,1]>.45)&(u[:,1]<.85); f=(u[:,0]>.28)&(u[:,0]<.72)&(u[:,1]>.45)&(u[:,1]<.85); df=np.linalg.norm(c[ok]-c0[ix[ok]],axis=1); print(r,a,'eslesme %.2f'%(ok.sum()/max(f.sum(),1)),'fark ort %.1fmm max %.1fmm'%(df.mean()*1000,df.max()*1000), 'uvfark',np.median(dd[f]))
