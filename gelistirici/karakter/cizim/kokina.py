"""31.12.2026 yılbaşı hediyesi: kokina (masa üstü sol). Oda paketinin kamerası ve ışığıyla çizilir. python3 kokina.py"""
import os,sys; os.environ.setdefault('SP','64')
from odaparca import *
import odaparca as OP
def kokina():
    X,Y=-.57,-.63; r=R(11); T=OP.T_; se=mal('kv',(238,234,226),.22,0,.6); al=mal('ka',(214,172,92),.26,1.); ye=mal('ky',(40,104,50),.42,0,.35); ye2=mal('ky2',(78,138,70),.45,0,.3); me=mal('km',(196,12,20),.16,0,.8); kr=mal('kr',(168,18,30),.45,sheen=.5)
    pr=[(.0,.0),(.040,.0),(.054,.018),(.062,.05),(.058,.088),(.044,.118),(.040,.132),(.046,.142),(.041,.143),(.035,.13)]; v=[];f=[];n=96
    q_=np.array(pr); t_=np.r_[0,np.cumsum(np.hypot(*np.diff(q_,axis=0).T))]
    def hr(k,u):
        i=min(len(t_)-2,max(0,int(np.searchsorted(t_,u,side='right'))-1)); h=t_[i+1]-t_[i]; x=(u-t_[i])/h; g=np.gradient(q_[:,k],t_); return (2*x**3-3*x**2+1)*q_[i,k]+(x**3-2*x**2+x)*h*g[i]+(-2*x**3+3*x**2)*q_[i+1,k]+(x**3-x**2)*h*g[i+1]
    pr=[(max(0,float(hr(0,u))),float(hr(1,u))) for u in np.linspace(t_[1],t_[-1],60)]; pr=[(0,0)]+pr
    for a,z in pr:
        for i in range(n): b=i/n*6.283185; v.append((X+a*math.cos(b),Y+a*math.sin(b),T+z))
    for j in range(len(pr)-1):
        for i in range(n): f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    m=bpy.data.meshes.new('vz'); m.from_pydata(v,[],f); o=bpy.data.objects.new('vz',m); bpy.context.scene.collection.objects.link(o); ekle(o,se,1)
    bpy.ops.mesh.primitive_torus_add(major_radius=.0425,minor_radius=.0065,location=(X,Y,T+.124),major_segments=72,minor_segments=14); ekle(bpy.context.object,kr)
    # fiyonk
    for q in(-1,1):
        bpy.ops.mesh.primitive_torus_add(major_radius=.016,minor_radius=.0052,location=(X+q*.017,Y-.049,T+.127),rotation=(math.pi/2,0,q*.25)); o=bpy.context.object; o.scale=(1.15,.72,1); ekle(o,kr); boru([(X+q*.003,Y-.050,T+.124),(X+q*.012,Y-.058,T+.102),(X+q*.020,Y-.062,T+.080)],.0048,kr)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.008,location=(X,Y-.052,T+.126)); ekle(bpy.context.object,kr)
    # yaprak: sivri, ortası katlı
    def yaprak(c,d,b,g,mt):
        d=Vector(d).normalized(); y=d.cross(Vector((0,0,1))); y=y.normalized() if y.length>.05 else Vector((1,0,0)); u=y.cross(d).normalized(); N=7; v=[];f=[]
        for i in range(N):
            t=i/(N-1); w=g*math.sin(math.pi*min(1,t*.93+.05))**.8*(1-t*.35) if i<N-1 else .0004; p=Vector(c)+d*b*t-u*b*.18*t*t
            v+=[tuple(p-y*w+u*w*.42),tuple(p),tuple(p+y*w+u*w*.42)]
        for i in range(N-1): k=i*3; f+=[(k,k+1,k+4,k+3),(k+1,k+2,k+5,k+4)]
        m=bpy.data.meshes.new('yp'); m.from_pydata(v,[],f); o=bpy.data.objects.new('yp',m); bpy.context.scene.collection.objects.link(o); s=o.modifiers.new('k','SOLIDIFY'); s.thickness=.0012; ekle(o,mt,1)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.0098,segments=20,ring_count=12); B=bpy.context.object; ekle(B,me); bm=B.data; bpy.data.objects.remove(B)
    def tane(p,k):
        o=bpy.data.objects.new('tn',bm); o.location=p; o.scale=(k,k,k*1.04); bpy.context.scene.collection.objects.link(o)
    for i in range(17):
        a=i*2.39996+r.uniform(-.2,.2); e=.115*math.sqrt((i+.6)/17); h=.315-.95*e+r.uniform(-.02,.025); uc=Vector((X+math.cos(a)*e,Y+math.sin(a)*e*.85,T+h)); alt=Vector((X+math.cos(a)*.014,Y+math.sin(a)*.014,T+.10)); ort=(uc+alt)/2+Vector((-math.cos(a)*.012,-math.sin(a)*.012,.02)); boru([tuple(alt),tuple(ort),tuple(uc)],.0026,ye)
        yon=(uc-ort).normalized()
        for k in range(15):
            t=k/14; p=alt.lerp(ort,min(1,t*2)) if t<.5 else ort.lerp(uc,(t-.5)*2); b=k*2.4+a
            if p.z<T+.135: continue
            yaprak(p,(math.cos(b)*.9+yon.x*.8,math.sin(b)*.9+yon.y*.8,.55+yon.z*.5),r.uniform(.044,.062),r.uniform(.0095,.0125),ye if k%3 else ye2)
        # meyveler tepede öbek öbek
        if i%5!=4:
            for k in range(11):
                th=math.acos(1-1.5*(k+.5)/11); ph=k*2.39996; q=.0165+.001*r.uniform(-1,1); tane((uc.x+math.sin(th)*math.cos(ph)*q,uc.y+math.sin(th)*math.sin(ph)*q,uc.z+.004+math.cos(th)*q),r.uniform(.88,1.08))
OP.PARCA['ust_kokina']=(kokina,'ust')
if __name__=='__main__': OP.yap('ust_kokina')
