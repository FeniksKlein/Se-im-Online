from ortak import *
W,H,SP=int(sys.argv[1]),int(sys.argv[2]),int(sys.argv[3]);KAM=sys.argv[5];temel()
MT.update(golge=duz('golge','#6f675b',.8),trav=tas('trav','#c9b795','#e6d9bf',.6,.35,(1.4,.7,.01),.18,True,.5,.5),travd=tas('travd','#b9a583','#d6c6a6',.65,.45,(1.2,.6,.012),.2,True,.5,.5),bas=tas('bas','#c4b89f','#e0d6c0',.5,.7,(2.2,.16,.004),.1,False,.4,.75),yer=tas('yer','#9d9382','#bdb29e',.55,.5,(1.2,1.2,.012,0),.1,False,.3,.6),harf=duz('harf','#8f6a34',.3,.95),icis=duz('icis','#ffcf90',.5,0,1.5))
NB,rh,rd=20,.155,.42;P=NB*rh;D=NB*rd
box('yer',0,-40,-.3,140,80,.3)
for i in range(NB):
    box('bas',0,i*rd+(D-i*rd)/2,i*rh,30,D-i*rd,rh);box('golge',0,i*rd-.01,i*rh+rh*.0,29.9,.016,.03)
for q in(-1,1):
    box('trav',q*16.6,D/2,0,3.2,D+.8,P+.55);box('travd',q*16.6,D/2,P+.55,3.5,D+1.1,.2)
box('travd',0,D+30,0,90,60,P);yo=D+3.2;HH=13.3;n=10;w=44;c=1.35
box('travd',0,yo+15,P,w+2,20,HH)
for i in range(n):
    x=-w/2+c/2+i*(w-c)/(n-1);box('trav',x,yo+c/2,P,c,c*1.25,HH);box('travd',x,yo+c/2,P,c+.16,c*1.25+.16,.5);box('travd',x,yo+c/2,P+HH-.35,c+.14,c*1.25+.14,.35)
fy=yo+4.9
for i in range(n-1):
    x=-w/2+c/2+(i+.5)*(w-c)/(n-1);box('cam',x,fy,P+.3,3.0,.08,HH-1.2)
    for k in range(4):box('bronz',x-1.5+k*1.0,fy-.08,P+.2,.12,.12,HH-1.1)
    for k in range(8):box('bronz',x,fy-.08,P+.2+k*1.88,3.1,.1,.16)
    if i in(3,4,5):box('icis',x,fy+.02,P+.4,2.8,.02,3.4) if 0 else None;box('bronz',x,fy-.14,P,3.0,.12,3.7);[box('cam',x+q*.72,fy-.22,P+.35,1.15,.05,3.0) for q in(-1,1)];[box('altin',x+q*.1,fy-.3,P+1.3,.05,.05,1.0) for q in(-1,1)]
z=P+HH;box('trav',0,yo+12,z,w+2.4,26,1.9);box('travd',0,yo+12,z+1.9,w+3.4,27,.35);box('trav',0,yo+14,z+2.25,w-2,22,2.6);box('travd',0,yo+14,z+4.85,w-1,23,.35)
yazi('TÜRKİYE BÜYÜK MİLLET MECLİSİ',0,yo-1.04,z+.92,1.15,'harf',kal=.05)
for q in(-1,1):   # yan kanatlar
    X=q*52;box('travd',X,yo+8,0,56,16,14.5);box('trav',X,yo+8,14.5,57.5,17.5,.9)
    for i in range(14):
        x=X-26+i*4;box('trav',x-2,yo-.3,0,.9,.9,14.5)
        for k in range(3):box('cam',x,yo-.02,3.4+k*3.7,2.5,.08,2.7);box('travd',x,yo-.1,3.1+k*3.7,2.8,.25,.25)
    bayrak({-1:-7.6,1:4.3}[q],yo-1.6,P,9.4,3.3) if KAM!='tek' else (bayrak(1.35,yo-1.6,P,4.5,2.5) if q>0 else None)
for q in(-1,1):   # saksı çiçekleri
    for i in range(3):
        x,y,zz=q*13.6,1.0+i*2.94,(2.5+i*7)*rh
ormanla([(q*U(22,44),U(-1,yo-3),0,U(5,9)) for q in(-1,1) for _ in range(22)])
yaz(('kirmizi',));gok('#e3e6e6','#adc7df','#5285bd',.9,.7);gunes((50,0,-34),4.3,'#ffe4bd',.9)
sira=[]
if KAM=='grup':
    iz=kamera(0,-16,2.4,38,W,H,.71)
    # sıralar: iki basamakta bir; önden arkaya
    for r,(b,m,ar) in enumerate(((0,11,.68),(2,12,.68),(4,13,.68),(6,12,.70),(8,13,.70),(10,12,.72))):
        y=b*rd-.21+.0 if b else -.35
        zz=b*rh
        for i in range(m):sira.append(dict(r=r,p=iz((i-(m-1)/2)*ar+(.0),y+ (0 if b==0 else .0),zz)))
else:
    iz=kamera(.1,-5.6,1.35,34,W,H,.5,0,0,4.3,.9)
    sira=[dict(r=0,p=iz(0,-1.3,0))]
json.dump(sira,open(f'meclis_{KAM}.json','w'));ciz(sys.argv[4],SP,.1)
