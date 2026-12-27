from yuz import *
from PIL import Image
import sys
A='Construction_Male_01 Construction_Male_03 Construction_Male_04 Construction_Male_05 Construction_Male_06 Construction_Male_07 Gardener_Male_01 Male_Adult_12 Male_Adult_18 Medical_Male_02 Medical_Male_04 Medical_Male_05 Pilot_Male_01 Police_Male_01 Police_Male_02 Police_Male_03 Police_Male_05 Security_Male_01 Wood_Male_01'.split()
K='Medical_Female_01 Medical_Female_02 Medical_Female_03 Pilot_Female_01 Pilot_Female_02 Security_Female_01 Chef_Female_01 Construction_Female_01 Police_Female_01'.split()
for c,l in(('k',K),('e',A)):
    for ad in l:
        if os.path.exists(f'taban/{ad}.npy'): continue
        try:
            P,o=aktar(c,ad); t,n=[np.clip(q,0,255).astype(np.uint8) for q in temizle(c,ad)]; np.save(f'taban/{ad}.npy',P.astype(np.float32)); Image.fromarray(t).save(f'taban/{ad}_c.png'); Image.fromarray(n).save(f'taban/{ad}_n.png'); print(c,ad,round(o,2),flush=True)
        except Exception as e: print('HATA',ad,repr(e)[:160],flush=True)
