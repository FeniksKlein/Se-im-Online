from oyuncular import *
Y=dict(e=1,k=1)
def E(n,yas_,yuz,goz,sac,yn,**k): return dict(ad=f'e{n:02d}',yas_=yas_,yuz=yuz,goz=goz,sac=sac,giy=('Business_Male_01',None),ifade=k.pop('ifade',g(.24)),yontu=yn,c='e',donus=.24,**k)
def KD(n,yas_,yuz,goz,sac,yn,**k): q=dict(ad=f'k{n:02d}',yas_=yas_,yuz=yuz,goz=goz,sac=sac,giy=('Business_Female_01',None),ifade=g(.30),yontu=yn,c='k',donus=.24,**k); q['ifade']={a:(v*1.35 if 'Smile' in a or 'Cheek' in a else (.10 if 'Close' in a else v)) for a,v in q['ifade'].items()}; return q
YENI=[
 E(21,'genc','Business_Male_02',koy,('perde',SY),dict(cene=.2),boyun=1),
 E(22,'genc','Male_Adult_04',koy,('asker',SY),dict(burunen=.2),temiz=1),
 E(23,'genc','Male_Adult_10',koy,('dalgali',SY),dict(burunkemer=.3)),
 E(24,'genc','Male_Adult_07',bal,('kahkul',KA),dict(burunen=-.2,cene=.3)),
 E(25,'genc','Sports_Male_03',kah,('afro',SY),dict(dudak=-.2),temiz=1),
 E(26,'genc','Male_Adult_18',koy,('asker',SY),{},boyun=1),
 E(27,'orta','Construction_Male_03',koy,('kisa',SY),dict(cene=.3)),
 E(28,'ileri','Security_Male_01',mav,('kabarik',(92,84,76)),dict(burunkemer=.4),kir=.8,yas=.35),
 E(29,'orta','Construction_Male_07',ela,('kabarik',KA),dict(cene=.6,kas=.4)),
 E(30,'genc','Male_Adult_02',yes,('uzune',KU),dict(ceneuc=.3),kasrenk=(84,60,38)),
 E(31,'genc','Pilot_Male_01',kah,('firca',KK),dict(burunboy=.3)),
 E(32,'orta','Police_Male_01',koy,('topuze',SY),dict(burunkemer=.5),temiz=1),
 E(33,'genc','Male_Adult_06',gri,('perde',KE),dict(elmacik=.4),boyun=1),
 E(34,'orta','Medical_Male_01',ela,('dalgali',KE),dict(yanak=.3),temiz=1,yas=.25),
 E(35,'ileri','Mix_E1',kah,('yansol',(84,76,70)),dict(burunen=.5,yanak=.5),kir=.7,yas=1.),
 E(36,'ileri','Mix_E3',ela,('seyrek',(90,82,76)),dict(yanak=.9,burunen=.4),kir=.8,yas=.6),
 KD(21,'genc','Medical_Female_01',koy,('uzunkahkul',SY),dict(dudak=.4)),
 KD(22,'genc','Medical_Female_02',mav,('uzun',KU),dict(elmacik=.4),kasrenk=(82,58,38)),
 KD(23,'orta','Medical_Female_03',yes,('orgu',KE),dict(burunkemer=.3),yas=.2),
 KD(24,'orta','Pilot_Female_01',kah,('kutkahkul',KK),dict(cene=.3),yas=.25),
 KD(25,'genc','Pilot_Female_02',koy,('uzunkivir',SY),dict(dudak=.3)),
 KD(26,'orta','Security_Female_01',ela,('pixie',KA),dict(ceneuc=.3),yas=.3),
 KD(27,'orta','Construction_Female_01',gri,('atkuyrugu',KU),dict(yanak=.4),kasrenk=(82,58,38),yas=.15),
 KD(28,'genc','Female_Adult_07',mav,('orgu',KU),dict(burunen=-.2,dudak=.4),kasrenk=(82,58,38)),
 KD(29,'ileri','Emale_Mix_1',kah,('kutkahkul',(84,74,66)),dict(yanak=.5),kir=.7,yas=.72),
 KD(30,'ileri','Emale_Mix_2',ela,('pixie',(92,86,80)),dict(burunen=.4,yanak=.3),kir=.85,yas=.62),
 KD(31,'genc','Emale_Mix_3',bal,('uzunkivir',KA),dict(dudak=.6,elmacik=.3)),
 KD(32,'orta','Emale_Mix_4',kah,('uzun',KK),dict(cene=-.3,elmacik=.5),yas=.25),
]
