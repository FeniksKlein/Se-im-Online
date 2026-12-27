import bpy,sys,glob,os,numpy as np,pickle,re
K='/home/claude/kaynak/rb/Assets/Avatars/'
out={}
fs=sorted(glob.glob(K+'*/*/Export/*_facial.fbx')); 
for f in fs:
    ad=f.split('/')[-3]
    if 'Child' in ad: continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    try: bpy.ops.import_scene.fbx(filepath=f)
    except Exception as e: print('HATA',ad,e); continue
    arm=[o for o in bpy.context.scene.objects if o.type=='ARMATURE'][0]
    d={'mesh':[], 'kemik':[(b.name,b.parent.name if b.parent else None,np.array(arm.matrix_world@b.matrix_local)) for b in arm.data.bones]}
    for o in bpy.context.scene.objects:
        if o.type!='MESH': continue
        me=o.data; n=len(me.vertices); co=np.empty(n*3,np.float32); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
        M=np.array(o.matrix_world); co=co@M[:3,:3].T+M[:3,3]
        me.calc_loop_triangles(); t=len(me.loop_triangles); T=np.empty(t*3,np.int32); me.loop_triangles.foreach_get('loops',T); mi=np.empty(t,np.int32); me.loop_triangles.foreach_get('material_index',mi)
        nl=len(me.loops); li=np.empty(nl,np.int32); me.loops.foreach_get('vertex_index',li); uv=np.empty(nl*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); no=np.empty(nl*3,np.float32); me.corner_normals.foreach_get('vector',no); no=no.reshape(-1,3)@np.linalg.inv(M[:3,:3]).T if 0 else no.reshape(-1,3)@M[:3,:3].T
        W=[[(o.vertex_groups[g.group].name,g.weight) for g in v.groups] for v in me.vertices]
        sk={}
        if me.shape_keys:
            for k in me.shape_keys.key_blocks:
                c=np.empty(n*3,np.float32); k.data.foreach_get('co',c); sk[k.name]=(c.reshape(-1,3)@M[:3,:3].T+M[:3,3]-co).astype(np.float16)
        d['mesh'].append(dict(ad=o.name,co=co,tri=T.reshape(-1,3),mi=mi,li=li,uv=uv.reshape(-1,2),no=no/np.linalg.norm(no,axis=1,keepdims=True),mat=[m.name for m in me.materials],w=W,sk=sk))
    pickle.dump(d,open(f'ham/{ad}.pkl','wb'))
    m=max(d['mesh'],key=lambda m:len(m['co'])); s=[]
    for i,x in enumerate(m['mat']):
        lt=m['tri'][m['mi']==i]; s.append((x,len(np.unique(m['li'][lt])),len(lt)))
    print(ad,len(d['mesh']),s,'boy %.2f'%(m['co'][:,2].max()-m['co'][:,2].min()),len(m['sk']),flush=True)
