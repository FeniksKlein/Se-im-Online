import json,sys
import dolap as D
from dolap import *
from bpy_extras.object_utils import world_to_camera_view as wc
O={}
for f,q0 in O_.items():
    q=dict(q0); q.update(sac=('',(80,66,54)),kir=0,sakal=None,gozluk=None,ortu=None); q.setdefault('kasrenk',q0['sac'][1]); sahne(W_,H_,2); y,tex=hazirla(q,.20); ortam(q['c']); bpy.context.view_layer.update(); s=bpy.context.scene; r=[]
    for (m,_) in sorted(y.goz,key=lambda g:g[0][0]): p=wc(s,s.camera,Vector((m[0],y.goz[0][0][1]-.0405+.03,m[2]))); r.append([round(p.x*W_,1),round((1-p.y)*H_,1)])
    O[f]=r; print(f,r,flush=True)
json.dump(O,open('/home/claude/uret/goz.json','w'))
