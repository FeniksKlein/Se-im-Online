def M(**k):d=dict(BAZ);d.update(k);return d
AR=dict(
 halk=M(L=3.98,W=1.77,zb=.20,wb=2.56,on=.80,R=.315,tw=.205,r=.10,H=1.49,nf=3.0,nr=4.2,
  Z=[(0,1.0),(.05,1.03),(.2,1.03),(.5,1.0),(.72,.965),(.86,.90),(.95,.81),(1,.71)],
  gf=(.765,.555),gr=(.012,.085),gb=(.775,.575),roof=[(0,-.07),(.3,-.02),(.65,0),(1,-.05)],gn=3.8,arkb=.5,
  kap=[.725,.455,.225],kol=[.50,.262],bp=.465,cp=.145,cegim=.10,arkadir=.05,grille='petek',gz=(.36,.50,.36),gtr=-.05,fz=.63,fq=(.42,.86),alt=(.235,.315,.52),krom=False,jant=5,cift=1,kw=(.016,.013),bagaj=0,kaputx=.945,stop=(.74,.88,.40),ayna=(.70,.09),arkakap=1,kab=.022,crown=.05),
 aile=M(L=4.72,W=1.85,wb=2.78,on=.86,R=.345,nf=3.3,H=1.485,gf=(.715,.545),gr=(.10,.262),gb=(.825,.62),Z=[(0,.94),(.04,1.0),(.15,1.02),(.45,.975),(.70,.94),(.86,.865),(.95,.79),(1,.70)],
  grille='yatay',gz=(.40,.64,.44),gtr=.10,fz=.635,fq=(.47,.95),alt=(.235,.325,.66),jant=5,cift=1,kw=(.017,.015)),
 suv=M(L=4.96,W=1.98,zb=.27,wb=2.95,on=.86,R=.395,tw=.275,r=.095,H=1.74,nf=3.7,nr=4.4,
  Z=[(0,1.12),(.05,1.155),(.2,1.15),(.5,1.11),(.70,1.085),(.86,1.03),(.95,.96),(1,.87)],
  gf=(.72,.545),gr=(.012,.075),gb=(.88,.665),roof=[(0,-.075),(.35,-.015),(.65,0),(1,-.05)],gn=4.2,arkb=.4,
  kap=[.69,.455,.24],bp=.465,cp=.045,cegim=.07,ekd=[.245],arkadir=.05,grille='petek',gz=(.46,.82,.46),gtr=.03,fz=.84,fq=(.54,1.02),alt=(.30,.39,.72),jant=10,kw=(.022,.020),jo=.75,bagaj=0,stop=(.90,1.0,.9),ray=1,etek=1,pz=.52,ayna=(.655,.11),kab=.026),
 luks=M(L=5.25,W=1.95,zb=.20,wb=3.18,on=.88,R=.372,tw=.265,r=.085,H=1.515,nf=3.6,nr=4.0,
  Z=[(0,.95),(.04,1.01),(.15,1.035),(.45,1.0),(.70,.965),(.86,.90),(.95,.835),(1,.755)],
  gf=(.705,.545),gr=(.095,.262),gz=(.36,.725,.40),gtr=.05,fz=.665,fq=(.50,1.0),alt=(.23,.30,.74),kap=[.69,.475,.245],kol=[.492,.262],bp=.475,cp=.185,jant=14,kw=(.013,.014),jo=.77,jr=.12),
 klasik=M(L=4.62,W=1.76,zb=.24,wb=2.70,on=.86,R=.335,tw=.185,r=.13,H=1.36,nf=2.7,nr=2.5,
  Z=[(0,.72),(.06,.80),(.18,.885),(.34,.90),(.55,.865),(.72,.865),(.86,.84),(.95,.79),(1,.70)],crown=.075,
  xf=[(0,-.16),(.3,-.05),(.6,0),(.8,-.01),(1,-.07)],xr=[(0,-.20),(.35,-.06),(.6,0),(.85,-.03),(1,-.10)],
  gf=(.635,.515),gr=(.11,.285),gb=(.735,.565),roof=[(0,-.09),(.4,-.01),(.65,0),(1,-.04)],gn=3.0,
  kap=[.605,.33],kol=[.385],arkakap=0,bp=.305,cp=.19,cegim=.16,grille='izgara',gz=(.47,.64,.34),gtr=-.02,far='yuvarlak',fz=.655,fq=(.60,),alt=None,kromtampon=1,jant=0,kapak=1,jo=.70,pz=.39,stop=(.56,.70,.0),kromayna=1,ayna=(.60,.09),darar=.14,kab=.03,daral=.10,bos=.035),
)
AR['makam']=dict(AR['luks'],L=5.55,wb=3.45,kap=[.70,.485,.235],kol=[.502,.252],bp=.487,cp=.17,gr=(.088,.245),plr='#b3060f',gz=(.34,.735,.44),jant=14)
RENK=dict(halk=[('Şeker beyazı','#dcdcd6',.0),('Mercan','#a32418',.1),('Gök mavisi','#2c6a8f',.3)],aile=[('Gümüş','#8e949a',.8),('Gece mavisi','#10233f',.6),('Kiremit','#6b1a12',.5)],suv=[('Lacivert','#0c1c36',.6),('Zümrüt','#0b2e25',.6),('Kar beyazı','#d9dad8',.05)],luks=[('Siyah inci','#08090b',.5),('Bordo','#3d0810',.6),('Şampanya','#8d7c62',.8)],klasik=[('Kiraz','#560710',.25),('Krem','#cfc3a2',0),('Çam yeşili','#0c3324',.25)],makam=[('Siyah','#050607',.3)])
def sahne(yon=(6.4,-5.9)):
    dunya('#1a2230',.5);z=studyo();a=math.atan2(yon[1],yon[0])+math.pi;z.rotation_euler[2]=a-math.pi/2
    z.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=lin('#2b323d')
    isik(0,0,5.0,6.5,1.5,430,'#ffffff');isik(.3,-7.0,3.0,8,1.3,230,'#e9f0ff',(0,0,.75));isik(8,2.2,2.6,.9,4.5,230,'#fff0da',(1.5,0,.6));isik(-7,-3.5,2.8,.9,4,120,'#cfe0ff')
    o=isik(-2.6,6.4,6.8,15,9,1500,'#a9bfe0',(.9,0,1.1));o.visible_diffuse=False
    M=z.data.materials[0];n=M.node_tree.nodes;l=M.node_tree.links;b=n['Principled BSDF'];g=n.new('ShaderNodeNewGeometry');x=n.new('ShaderNodeSeparateXYZ');l.new(g.outputs['Position'],x.inputs[0]);r=n.new('ShaderNodeMapRange');r.inputs[1].default_value=0;r.inputs[2].default_value=9;l.new(x.outputs[2],r.inputs[0]);c=n.new('ShaderNodeValToRGB');e=c.color_ramp.elements
    e[0].position=0;e[0].color=(0,0,0,1);e[1].position=1;e[1].color=lin('#07090d')
    for p_,k in((.03,'#232c3a'),(.22,'#2f3a4c'),(.5,'#161c27')):q=e.new(p_);q.color=lin(k)
    r2=n.new('ShaderNodeMapRange');r2.inputs[1].default_value=.001;r2.inputs[2].default_value=.05;r2.inputs[3].default_value=.5;r2.inputs[4].default_value=0;l.new(x.outputs[2],r2.inputs[0]);l.new(r2.outputs[0],b.inputs['Specular IOR Level'])
    l.new(r.outputs[0],c.inputs[0]);l.new(c.outputs[0],b.inputs['Emission Color']);b.inputs['Emission Strength'].default_value=1
def kam34(p,w=1280,h=720):
    k=p['L']/4.9;kamera((6.9*k,-5.9*k,1.28+(p['H']-1.45)*.6),(.10,0,p['H']*.44),60,w,h)
