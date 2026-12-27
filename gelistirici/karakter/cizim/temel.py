"""Ortak kafa topolojisi: her yuz = ayni ucgenler + kendi nokta konumlari + kel cilt dokusu"""
import pickle,numpy as np,cv2,glob,os,sys
from scipy.spatial import cKDTree
from scipy.interpolate import LinearNDInterpolator
from scipy.sparse.csgraph import connected_components
from scipy.sparse import coo_matrix
K='/home/claude/kaynak/rb/Assets/Avatars/'
def ham(ad): return pickle.load(open(f'/home/claude/kisi/ham/{ad}.pkl','rb'))
def parca(ad,son):
    d=ham(ad); m=max(d['mesh'],key=lambda q:len(q['co'])); i=[k for k,n in enumerate(m['mat']) if n.endswith(son)][0]
    lt=m['tri'][m['mi']==i]; return m,lt
def oku(ad,tip,b=2048):
    p=[x for x in glob.glob(K+f'*/{ad}/Textures/*') if tip in x.lower()][0]; from PIL import Image; im=np.array(Image.open(p).convert('RGB')); return im
def ucgenle(m,lt):
    """loop -> (kose uv+konum) tekil noktalar"""
    l=lt.ravel(); key=np.c_[m['li'][l],np.round(m['uv'][l]*8192).astype(int)]; _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); return m['co'][m['li'][l[ix]]],m['uv'][l[ix]],inv.reshape(-1,3),m['li'][l[ix]]
class Baz: pass
def baz(c):
    ad={'e':'Business_Male_04','k':'Female_Adult_01'}[c]; m,lt=parca(ad,'_head'); p,uv,t,vi=ucgenle(m,lt); b=Baz()
    # bilesenler (uv adalari)
    n=len(p); g=coo_matrix((np.ones(len(t)*3),(np.r_[t[:,0],t[:,1],t[:,2]],np.r_[t[:,1],t[:,2],t[:,0]])),(n,n)); nc,lab=connected_components(g,False)
    b.p,b.uv,b.t,b.vi,b.lab=p,uv,t,vi,lab; b.say=np.bincount(lab); b.ana=np.argmax(b.say); b.W=[m['w'][i] for i in vi]; b.ad=ad; b.sk={k:v[vi].astype(np.float32) for k,v in m['sk'].items()}; return b
if __name__=='__main__':
    for c in 'ek':
        b=baz(c); print(c,len(b.p),len(b.t),'bilesen',[(i,int(s),np.round(b.p[b.lab==i].mean(0),3).tolist(),np.round(b.uv[b.lab==i].min(0),2).tolist(),np.round(b.uv[b.lab==i].max(0),2).tolist()) for i,s in enumerate(b.say)]); print([k for k in b.sk][:176] if c=='e' else '')
