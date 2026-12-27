"""urun fotograflari: oyunun kendi cizimi (karakter.js) tarayicida calistirilir. python3 ekfoto.py <docs/karakter> [kontrol.png]"""
import sys,os,json,base64,io,threading,http.server,functools; sys.path.insert(0,'/home/claude/kisi')
import numpy as np; from PIL import Image; from playwright.sync_api import sync_playwright; import yenikatalog as K
D=os.path.abspath(sys.argv[1]); JS='/home/claude/se-im-online/gelistirici/www/karakter.js'
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(s,*a): pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',8765),functools.partial(H,directory=D)); threading.Thread(target=srv.serve_forever,daemon=True).start()
def acik(a,tepe=(243,241,238),alt=(214,210,205)):
    h,w=a.shape[:2]; y,x=np.mgrid[0:h,0:w]; r=np.hypot((x-w*.5)/(w*.85),(y-h*.35)/(h*.85)); t=np.clip(r,0,1)[...,None]**1.6; f=np.array(tepe)*(1-t)+np.array(alt)*t; m=a[...,3:4]/255; return Image.fromarray((a[...,:3]*m+f*(1-m)).clip(0,255).astype(np.uint8))
E_=[('e01',2,'yan',1,''),('e02',2,'geri',0,'kisa'),('e08',3,'modern',0,'kirli'),('e05',1,'yan',19,''),('e12',2,'yan',1,'biyik'),('e16',9,'geri',0,'kisa'),('e19',2,'yan',3,''),('e11',2,'kivircik',1,'kirli'),('e23',1,'dalgali',2,'kirli'),('e17',2,'yan',8,'')]
K_=[('k01',2,'uzundalga',2,''),('k03',1,'kut',1,''),('k05',2,'uzundalga',4,''),('k10',2,'kut',5,''),('k09',2,'altopuz',1,''),('k19',3,'altopuz',0,''),('k15',1,'topuz',3,''),('k22',2,'uzun',1,'')]
KN={'e24':('ea7',{0:0,1:2,2:3}),'e23':('ea6',{0:0,1:1}),'e22':('ea1',{0:1,1:0,2:0}),'e31':('ea1',{0:0,1:0}),'e25':('ea1',{0:0,1:2,2:0}),'k22':('ka8',{0:3,1:2}),'k23':('ka8',{0:0,1:0,2:0}),'k21':('ka1',{0:0,1:0,2:0}),'k30':('ka11',{0:0,1:0,2:3})}
def kod(kim,**g): p=lambda y:f'{g[y][0]}.{g[y][1]}' if g.get(y) else ''; return 'K1~'+'~'.join(map(str,kim))+'~'+'~'.join(p(y) for y in('ust','alt','ayak','gozluk','kravat','ortu','kolye','canta'))
IS=[]; ni=0
for u in K.U:
    c,y=u['c'],u['yuva']; ks=E_ if c=='e' else K_
    for j,_ in enumerate(u['r']):
        kim=ks[ni%len(ks)]; ni+=1; g=dict(ust=('e7',0),alt=('ea1',0),ayak=('es1',0)) if c=='e' else dict(ust=('k11',0),alt=('ka1',0),ayak=('ks4',0)); d=0 if c=='e' else 36; b=(172,52+d,556)
        if y=='ust':
            if u['id'] in KN: g['alt']=(KN[u['id']][0],KN[u['id']][1][j])
            elif c=='e': g['alt']=('ea4',0) if u['kat']!='takim' else ('ea1',0)
            if u['kat']=='elbise': b=(60,95,780)
            if u['id'] in('e25','k21'): b=(120,52+d,660)
            if u.get('yalniz'): g.update(ortu=('kes2',[0,4,2][j]),ayak=('ks5',0)); b=(110,60,680)
        if y=='alt': b=(118,858 if c=='e' else 900,664); g['ayak']=('es2',0) if c=='e' else ('ks2',0) if u.get('etek') else ('ks5',0)
        if y=='alt' and u.get('uzun'): b=(60,760,780); g['ust']=('k9',0)
        if y=='alt' and u['id'] in('ea6','ea7'): g['ust']=('e33',0)
        if y=='ayak': b=(248,1250 if c=='e' else 1240,392); g['alt']={'es6':('ea7',2),'es7':('ea3',0),'ks6':('ka11',0),'ks7':('ka3',0),'ks8':('ka1',0)}[u['id']]
        if y=='gozluk': b=(290,95+d,285); g['ust']=('e33',0) if c=='e' else ('k23',0)
        if y=='kravat': g['ust']=('e1',[2,0,2,1][j]); b=(330,310,210)
        if y=='kolye': g['ust']=('k14',0); b=(330,310,200)
        if y=='ortu': g.update(ust=('k23',0),alt=('ka7',0),ayak=('ks5',0)); b=(236,92,428)
        g[y]=(u['id'],j); IS.append((f"{u['id']}_{j}",kod(kim,**g),b))
        if u.get('kap') and y not in('ortu','gozluk') and not u.get('yalniz'):
            g2=dict(g); g2['ortu']=('kes2',(ni*2)%5); g2['ayak']=('ks5',0) if y!='ayak' else g2['ayak']; b2=b
            if y=='ust': g2['alt']=('ka7',[0,3,1][j]); b2=(110,60,680)
            else: g2['ust']=('k1',0)
            if y=='alt': b2=(60,760,780)
            IS.append((f"{u['id']}_{j}k",kod(kim,**g2),b2))
with sync_playwright() as p:
    b=p.chromium.launch(); pg=b.new_page(); pg.goto('http://127.0.0.1:8765/lisans.txt'); pg.evaluate("()=>{window.KRK_ADRES='http://127.0.0.1:8765/'}"); pg.add_script_tag(path=JS); im=[]
    for ad,k,(x,y,w) in IS:
        s=pg.evaluate("([k,x,y,w])=>KRK.kur(k).then(a=>{const h=w*4/3,c=document.createElement('canvas');c.width=960;c.height=1280;const f=c.getContext('2d');f.imageSmoothingQuality='high';f.drawImage(a,x,y,w,h,0,0,960,1280);return c.toDataURL('image/png')},e=>'HATA '+e.message)",[k,x,y,w])
        if s.startswith('HATA'): print(ad,k,s); continue
        a=np.array(Image.open(io.BytesIO(base64.b64decode(s.split(',')[1]))).convert('RGBA')).astype(np.float32); f=acik(a).resize((480,640),Image.LANCZOS); f.save(f'{D}/foto/{ad}.webp','WEBP',quality=82,method=6); im.append((ad,f))
    b.close()
j=json.load(open(D+'/katman.json')); j['fotok'].update({a:1 for a,_,_ in IS if a.endswith('k') and a[0]=='k'}); json.dump(j,open(D+'/katman.json','w'),ensure_ascii=False,separators=(',',':')); print(len(im),'foto')
if len(sys.argv)>2:
    n=12; G=Image.new('RGB',(n*165,((len(im)+n-1)//n)*220))
    for i,(a,f) in enumerate(im): G.paste(f.resize((165,220)),((i%n)*165,(i//n)*220))
    G.save(sys.argv[2])
