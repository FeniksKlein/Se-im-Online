import sys; sys.path[:0]=['/home/claude/kisi','/home/claude/magaza']
from birlestir import *
SH='/home/claude/kisi/sahne/'
# olcek px/m, hedef z, (x kaymasi m), zemin
S={'meclis':(664,1.50,0,0),'siralar':(474,1.42,0,0),'studyo':(560,1.40,.36,0),'miting':(458,2.10,0,.8),'oda':(570,1.36,0,0)}
def koyS(c,im,cins,s,x=None,z=None,kar=1.):
    pm,hz,dx,zm=S[s]; dx=dx if x is None else x; zm=zm if z is None else z; o=pm/878; g=im.resize((int(900*o),int(1800*o)),Image.LANCZOS); hr=.909 if cins=='e' else .8686; y0=560-(hr+zm-hz)*pm-900*o; x0=500+dx*pm*.995-450*o
    if kar!=1: a=np.array(g).astype(np.float32); a[...,:3]*=kar; g=Image.fromarray(a.clip(0,255).astype(np.uint8))
    t=Image.new('RGBA',c.size); t.paste(g,(int(x0),int(y0))); c.alpha_composite(t)
def sahnele(s,kisiler):
    c=Image.open(SH+s+'_arka.png').convert('RGBA')
    for im,cins,k in kisiler: koyS(c,im,cins,s,**k)
    c.alpha_composite(Image.open(SH+s+'_on.png').convert('RGBA')); return c.convert('RGB')
if __name__=='__main__':
    e=res(kur('h_e1','t_e1a','a_e1b','s_e1')); k=res(kur('h_k1o1','t_k1a','a_k21a','s_k7',0,1)); n1=res(kur('h_k4','t_k1c','a_k1a','s_k3')); n2=res(kur('h_e2','t_e2a','a_e1a','s_e1')); n3=res(kur('h_k9','t_k3','a_k4','s_k1',1))
    L=[sahnele('meclis',[(e,'e',{})]),sahnele('siralar',[(n2,'e',dict(x=-.80)),(n3,'k',dict(x=.80)),(k,'k',{})]),sahnele('studyo',[(n1,'k',dict(x=-.46)),(e,'e',{})]),sahnele('miting',[(k,'k',{})]),sahnele('oda',[(e,'e',{})])]
    c=Image.new('RGB',(5*500,560))
    for i,x in enumerate(L): c.paste(x.resize((500,560),Image.LANCZOS),(i*500,0))
    c.save('/tmp/d.png')
