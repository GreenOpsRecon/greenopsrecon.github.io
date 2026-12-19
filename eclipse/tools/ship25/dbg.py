import numpy as np,cv2,json,sys; sys.path.insert(0,'.')
from iso import *
import struct
b=open('../../assets/ship25/ship25.bin','rb').read(); X0,Z0,CELL,NX,NZ=struct.unpack('<5f',b[:20]); NX,NZ=int(NX),int(NZ)
flat=np.zeros(NX*NZ,np.uint8); p=0
for o in range(20,len(b),3):
    v,n=struct.unpack('<BH',b[o:o+3]); flat[p:p+n]=v; p+=n
Hq=flat.reshape(NZ,NX); im=cv2.imread('../../assets/ship25/ship.jpg')
ys,xs=np.nonzero(Hq); h=(Hq[ys,xs].astype(float)-1)*0.02
X=X0+(xs+.5)*CELL; Z=Z0+(ys+.5)*CELL
px=(OX+(X-Z)*C*S).astype(int); py=(OY+(X+Z)*C*T*S-h*CP*S).astype(int)
ov=im.copy()
for dx in (-1,0,1):
  for dy in (-1,0,1):
    ok=(px+dx>=0)&(px+dx<im.shape[1])&(py+dy>=0)&(py+dy<im.shape[0]); ov[py[ok]+dy,px[ok]+dx]=np.where(h[ok,None]>2,(255,80,80),np.where(h[ok,None]>.7,(80,255,80),(60,60,255)))
out=cv2.addWeighted(im,.45,ov,.55,0)
J=json.load(open('../../assets/ship25/ship25.json'))
for w in J['walls']:
    a=P(*w['a'],0); b=P(*w['b'],0); at=P(*w['a'],w['h']); bt=P(*w['b'],w['h'])
    cv2.polylines(out,[np.array([a,b,bt,at],np.int32)],True,(0,255,255),2)
    L=np.hypot(w['b'][0]-w['a'][0],w['b'][1]-w['a'][1])
    for d in w['doors']:
        t=d/L; q=(w['a'][0]+(w['b'][0]-w['a'][0])*t,w['a'][1]+(w['b'][1]-w['a'][1])*t); cv2.circle(out,tuple(int(v) for v in P(*q,0)),8,(255,0,255),-1)
cv2.imwrite(sys.argv[1] if len(sys.argv)>1 else 'dbg.jpg',cv2.resize(out,(1600,900),interpolation=cv2.INTER_AREA))
