"""yeni kafa katmanlarini oyun dosyasina cevirir: python3 ekpaket.py <kaynak klasor> <hedef karakter klasoru>"""
import sys,os,json; KY,HD=sys.argv[1].rstrip('/')+'/',sys.argv[2].rstrip('/')+'/'; sys.argv=[sys.argv[0]]
sys.path[:0]=['/home/claude/uret']; os.chdir('/home/claude/uret')
import oyunpaket as O
from oyunpaket import *
import yenisac_ad as YA
O.HEDEF=HD; O.KF=KY; os.makedirs(HD+'gozr',exist_ok=True); K=json.load(open(HD+'katman.json'))
K['uzun']=sorted(set(K['uzun'])|set(YA.UZUN)); K.setdefault('gozyer',{})
for f in sorted(os.listdir(KY+'goz')):
    if f.endswith('.json'): j=json.load(open(KY+'goz/'+f)); y=f[:3]; K['goz'][y]=j['goz']; O.GOZ[y]=j['goz']; K['gozyer'][y]=j['yer']; kay(Image.open(KY+'goz/'+y+'.png'),f'gozr/{y}.webp',95)
n=0
for ad in sorted(f[:-6] for f in os.listdir(KY) if f.endswith('_m.png')):
    O.kafa(ad); n+=1; y=ad[:3]
    if y not in K['ten'] and '_b_' not in ad: K['ten'][y]=O.tenort(ad); K['ten0'][y]=int(np.argmin([sum(abs(p-q) for p,q in zip(K['ten'][y],v)) for v in O.TEN]))
json.dump(K,open(HD+'katman.json','w'),ensure_ascii=False,separators=(',',':')); print(n,len(K['ten']))
