"""iki yuzun sekli karistirilir, cilt dokusu ilkinden: yeni bir yuz"""
import numpy as np,shutil
for ad,a,b,w in [('Mix_K1','Female_Adult_15','Female_Adult_09',.60),('Mix_K2','Medical_Female_03','Pilot_Female_02',.55),('Mix_K3','Female_Party_02','Medical_Female_01',.60),('Mix_K4','Female_Adult_09','Female_Adult_17',.62),('Mix_E1','Male_Adult_01','Male_Adult_15',.60),('Mix_E2','Male_Adult_13','Male_Adult_21',.60),('Mix_E3','Male_Adult_14','Construction_Male_02',.55)]:
    ad=ad.replace('Mix_K','Emale_Mix_'); np.save(f'taban/{ad}.npy',(np.load(f'taban/{a}.npy')*(1-w)+np.load(f'taban/{b}.npy')*w).astype(np.float32)); [shutil.copy(f'taban/{a}_{t}.png',f'taban/{ad}_{t}.png') for t in 'cn']
