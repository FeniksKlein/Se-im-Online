import bpy,pickle,re,json,base64,numpy as np,os
from PIL import Image
S=pickle.load(open('pisen.pkl','rb'));M=S['MATS'];OUT='../../../docs/meydan/3b/';os.makedirs(OUT,exist_ok=True)
def lin(h):
    r=[int(h[i:i+2],16)/255 for i in(1,3,5)];return [(x/12.92) if x<=.04045 else ((x+.055)/1.055)**2.4 for x in r]
src=open('../sahne.py').read()
doku={m[0]:m[1:] for m in re.findall(r"doku\('(\w+)','(#\w+)','(#\w+)',([\d.]+),([\d.]+)(?:,(None|\([^)]*\)))?(?:,([\d.]+))?",src)}
duz={m[0]:m[1:] for m in re.findall(r"duz\('(\w+)','(#\w+)',([\d.]+)(?:,([\d.]+))?",src)}
W=[('#ffc885',1.0),('#ffd9a3',1.25),('#ffb764',.8),('#ffe9c8',1.3),('#ffcf94',.5),('#f0a860',.22),('#c98d4a',.12),('#ffd2a0',.32)]
A=['#c9ccd0','#1d1f23','#7a1c20','#e7e6e2','#31445c','#5d6167']
TIP=dict(cam=1,camg=1,bina=2,su=5,havuz=5,asf=7,cizgi=7,cim=8,toprak=8,scam=6,ten=9,insan=9,insan2=9,cam_ag=10)
KAT=dict(beton=1,cati=1,cati2=1,asf=1,cim=2,toprak=2)   # doku katmanı
rows=[]
for m in M:
    a=b='#888888';r=.6;me=0;sc=6;dz=(0,0,0);bu=.1;em=0;t=TIP.get(m,0);k=KAT.get(m,0)
    if m in doku:
        a,b,r,sc,d,bu_=doku[m];r=float(r);sc=float(sc);bu=float(bu_ or .1);dz=eval(d) if d and d!='None' else dz
    elif m in duz:a=b=duz[m][0];r=float(duz[m][1]);me=float(duz[m][2] or 0)
    if m[0]=='w' and len(m)==2:a=b=W[int(m[1])][0];em=W[int(m[1])][1];t=1;r=.12
    if m[0]=='a' and len(m)==2:a=b=A[int(m[1])];r=.22;me=.35
    if m=='bina':a,b='#8f8a80','#b5a893';r=.75;k=1
    if m=='ten':a=b='#b98a68'
    if m=='cam_ag':a,b='#17402a','#2c5f38'
    if m=='sus1':em=6;a=b='#ffb02e';t=3
    if m=='led2':em=2.2;a=b='#ff3a33';t=3
    if m=='ledy':em=3;a=b='#ffffff';t=3
    if m=='lamba':em=16;a=b='#ffe2b0';t=3
    if m=='far':em=14;a=b='#fff3d8';t=3
    if m=='stop':em=7;a=b='#ff2a1c';t=3
    if m=='zarf':em=.36;a=b='#f1ece0';t=4
    if m=='tunc':a,b='#4a3724','#6b5236';r=.38;me=.8
    if m in('cim','toprak'):bu=.16
    if m=='tunc':a,b='#6b4f33','#957349'
    if m=='cam_ag':a,b='#1c5231','#357a49'
    rows.append([*lin(a),r,*lin(b),me,k,sc,bu,em,*dz,t])
mat=np.array(rows,np.float32).reshape(-1,4);print(len(M),dict(zip(M,range(len(M)))))
kh=np.array([ (k[8][0] if k[0]=='bina' else rz) for k,rz in zip(S['K'],S['RZ'])])
kut=np.concatenate([S['P'],S['D'],kh[:,None],(S['KM']+100*S['KAR'])[:,None]],1).astype(np.float32)
# cam sandığın içini dolduran zarf yığını (dolgu)
kut=np.concatenate([kut,np.array([[0,19.2,.176,.95,.95,.40,0,M.index('zarf')]],np.float32)]);S['B']=np.concatenate([S['B'],np.full((1,5,4,2),150,np.uint8)])
at=[i for i,m in enumerate(M) if m in('su','tepe')];vm=S['vm'];tr=S['tr'];tr=tr[~np.isin(vm[tr[:,0]],[M.index('tepe')])]
u,iv=np.unique(tr,return_inverse=True);tr=iv.reshape(-1,3);vp,vn,vm,vk,mb=[S[k][u] for k in('vp','vn','vm','vk','mb')]
lo,hi=vp.min(0),vp.max(0);qp=np.round((vp-lo)/(hi-lo)*65535).astype(np.uint16);qp=np.concatenate([qp,(vm+100*vk)[:,None].astype(np.uint16)],1)
qn=np.concatenate([np.round(vn*127),np.zeros((len(vn),1))],1).astype(np.int8)
ag=[];
for tip,t,x,y,z,b,bz,r in S['ag']:
    ag.append((0 if tip=='c' and y<46 else 1 if tip=='c' else 2,x,y,z,b,bz,r,t))
ag=np.array(ag,np.float32)
b64=lambda a:base64.b64encode(np.ascontiguousarray(a).tobytes()).decode()
d=dict(mat=b64(mat),nmat=len(M),M={m:i for i,m in enumerate(M)},kut=b64(kut),kisik=b64(S['B']),mp=b64(qp),mn=b64(qn),mb=b64(mb),mi=b64(tr.astype(np.uint32 if len(vp)>65535 else np.uint16)),lo=lo.tolist(),hi=hi.tolist(),ag=b64(ag),sus=b64(np.array(S['sus'],np.float32)),bay=[[round(q,3) for q in b[:4]]+[1 if b[4]=='kar' else 0] for b in S['bay']],
 blk=[[round(q,3) for q in b] for b in S['blk'] if b[1]<32 and abs(b[0])<9])
import io
def gri(im,q=88):
    f=io.BytesIO();im.save(f,'WEBP',quality=q,method=6);return 'data:image/webp;base64,'+base64.b64encode(f.getvalue()).decode()
for a in 'AB':
    r,g_,_=Image.open(f'isik{a}.png').split();d['is'+a]=[gri(r),gri(g_.resize((r.width//2,r.height//2),Image.LANCZOS),80),r.width,r.height]
open(OUT+'veri.js','w').write('// Şehrin 3B verisi (gelistirici/meydan/sahne.py kaynağından üretildi, elle değiştirilmez)\nwindow.SO_M3_VERI='+json.dumps(d,separators=(',',':'))+';\n')
print('kutu',len(kut),'köşe',len(vp),'üçgen',len(tr),'ağaç',np.bincount(ag[:,0].astype(int)),'bayrak',d['bay'],'blk',len(d['blk']));os.system('ls -la '+OUT)
