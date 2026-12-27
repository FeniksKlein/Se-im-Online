"""goz konumu + iris rengi icin koyu/acik cift: goz/<yuz>.png (sol: koyu, sag: acik; 104x30 er). python3 gozrenk.py <surec> <adet> [yuz...]"""
import yenikafa as Q
from yenikafa import *
from bpy_extras.object_utils import world_to_camera_view as wc
import json
GY=os.environ.get('GY','/home/claude/kisi/goz/'); os.makedirs(GY,exist_ok=True); GW,GH=104,30
for f_ in ['k04','k06','k12','k13','k15','k20']: O_[f_]['boyun']=1
for n,f in enumerate(SEC or sorted(O_)):
    if n%ADET!=SUREC or os.path.exists(GY+f+'.json'): continue
    out=[]
    for i,v in enumerate((30,215)):
        q=kisi(f,''); q['goz']=(v,v,v); sahne(W_,H_,24); y,tex=hazirla(q,.20); y.o.name='kafa'; ortam(q['c']); bpy.context.view_layer.update(); s=bpy.context.scene; r=[]
        for (m,_) in sorted(y.goz,key=lambda g:g[0][0]): p=wc(s,s.camera,Vector((m[0],y.goz[0][0][1]-.0405+.03,m[2]))); r.append([round(p.x*W_,1),round((1-p.y)*H_,1)])
        a,ix=cek(1.665 if q['c']=='e' else 1.592,1.705 if q['c']=='e' else 1.632,.055); cx,cy=(r[0][0]+r[1][0])/2,(r[0][1]+r[1][1])/2; x0,y0=int(round(cx-GW/2)),int(round(cy-GH/2)); out.append(a[y0:y0+GH,x0:x0+GW,:3])
    Image.fromarray(np.concatenate(out,1)).save(GY+f+'.png'); json.dump(dict(goz=r,yer=[x0,y0]),open(GY+f+'.json','w')); print('TAMAM',f,r,flush=True)
