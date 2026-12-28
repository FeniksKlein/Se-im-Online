import sys,numpy as np,cv2,math
a,o,mod=sys.argv[1:4];im=cv2.imread(a).astype(np.float32);H,W=im.shape[:2];T=W*1664/1014;f=T/2/math.tan(math.radians(21));cy=(H-T)+T/2
y=np.arange(H);ang=np.radians(25)+np.arctan((y-cy)/f);d=np.where(ang>.003,10/np.tan(np.maximum(ang,.003)),900);h=1-np.exp(-np.maximum(d-76,0)/200);hor=cy-f*math.tan(math.radians(25))
h=np.where(y<hor,np.clip(1-(hor-y)/(H*.05),0,1)*.6,np.minimum(h,.74))
c=np.array((150,140,150) if mod=='aksam' else (222,206,190),np.float32)
k=(h*(.62 if mod=='aksam' else .8))[:,None,None];im=im*(1-k)+c*k
g=cv2.GaussianBlur(cv2.resize(np.maximum(im-205,0),None,fx=.25,fy=.25,interpolation=cv2.INTER_AREA),(0,0),W/160)
if mod=='aksam':im+=cv2.resize(g,(W,H))*.55
cv2.imwrite(o,np.clip(im,0,255).astype(np.uint8))
