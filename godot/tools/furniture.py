# Muebles a partir de dos imagenes alineadas (nave vacia / amueblada):
#  - assets/furn.png (RGBA, solo siluetas de muebles) + assets/furn.json (tiras con y de base) -> oclusion
#  - assets/ship25f.bin = rejilla de colision con la huella de los muebles bloqueada
# Uso: cd godot/tools && python3 furniture.py
import numpy as np, cv2, json, struct
from PIL import Image
A='../assets/'
E=np.array(Image.open(A+'ship_empty.jpg').convert('RGB')).astype(np.int16)
F=np.array(Image.open(A+'ship_full.jpg').convert('RGB')).astype(np.int16)
J=json.load(open(A+'ship25.json')); S,OX,OY,T=J['S'],J['OX'],J['OY'],J['T']; CP=(1-T*T)**.5; C=2**-.5
d=np.abs(F-E).sum(2); m=(d>60).astype(np.uint8)
m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9)))
cnt,_=cv2.findContours(m,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
sil=np.zeros_like(m)
for c in cnt:
    if cv2.contourArea(c)>120: cv2.drawContours(sil,[c],-1,1,-1)
H,W=sil.shape
# --- atlas RGBA
rgba=np.dstack([F.astype(np.uint8),sil*255]); rgba[sil==0,:3]=0
Image.fromarray(rgba,'RGBA').save(A+'furn.png',optimize=True)
# --- tiras verticales de 24 px con su y de base (suelo)
SW=24; strips=[]
for x0 in range(0,W,SW):
    col=sil[:,x0:x0+SW]
    n,lab,st,_=cv2.connectedComponentsWithStats(col,connectivity=8)
    for i in range(1,n):
        x,y,w,h,ar=st[i]
        if ar<60: continue
        strips.append([int(x0+x),int(y),int(w),int(h),int(y+h)])
json.dump(strips,open(A+'furn.json','w'),separators=(',',':')); print('tiras',len(strips))
# --- huella de colision
er=cv2.erode(sil,np.ones((11,11),np.uint8))
nm=(1-er).astype(np.uint8)
band=er&cv2.dilate(nm,np.ones((24,1),np.uint8),anchor=(0,0))
b=open(A+'ship25.bin','rb').read(); X0,Z0,CELL,NX,NZ=struct.unpack('<5f',b[:20]); NX=int(NX);NZ=int(NZ)
G=np.zeros(NX*NZ,np.uint8); p=0
for o in range(20,len(b),3):
    v,n=struct.unpack('<BH',b[o:o+3]); G[p:p+n]=v; p+=n
G=G.reshape(NZ,NX)
blk=np.zeros((NZ,NX),np.uint8)
jj,ii=np.nonzero(G)
X=X0+(ii+.5)*CELL; Z=Z0+(jj+.5)*CELL; Y=(G[jj,ii].astype(float)-1)*.02
px=np.round(OX+(X-Z)*C*S).astype(int); py=np.round(OY+(X+Z)*C*T*S-Y*CP*S).astype(int)
ok=(px>=0)&(px<W)&(py>=0)&(py<H)
hit=np.zeros(len(px),bool); hit[ok]=band[py[ok],px[ok]]>0
blk[jj[hit],ii[hit]]=1
blk=cv2.dilate(blk,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5)))   # radio del jugador .3 m
spawn=J['spawn']; si=int((spawn[0]-X0)/CELL); sj=int((spawn[1]-Z0)/CELL)
blk[sj-6:sj+7,si-6:si+7]=0
G2=G.copy(); G2[blk>0]=0
# reconectar: cada isla aislada se une a la principal abriendo el camino mas corto por celdas bloqueadas
from collections import deque
for _ in range(60):
    n,l,st,_c=cv2.connectedComponentsWithStats((G2>0).astype(np.uint8),connectivity=4)
    if n<3: break
    order=np.argsort(-st[1:,4])+1; mainl=order[0]
    iso=[i for i in order[1:] if st[i,4]>=15]
    if not iso: break
    src=iso[0]; prev={}; q=deque(); 
    for j,i in zip(*np.nonzero(l==src)): prev[(j,i)]=None; q.append((j,i))
    end=None
    while q and end is None:
        j,i=q.popleft()
        for dj,di in((1,0),(-1,0),(0,1),(0,-1)):
            a,b2=j+dj,i+di
            if (a,b2) in prev or not(0<=a<NZ and 0<=b2<NX) or G[a,b2]==0: continue
            prev[(a,b2)]=(j,i)
            if l[a,b2]==mainl: end=(a,b2); break
            q.append((a,b2))
    if end is None: break
    c=prev[end]
    while c is not None:
        j,i=c
        for dj in(-1,0,1):
            for di in(-1,0,1):
                if G[j+dj,i+di]>0: G2[j+dj,i+di]=G[j+dj,i+di]
        c=prev[c]
blk=((G>0)&(G2==0)).astype(np.uint8)
# conectividad: la mayor componente debe conservar casi todo
def big(g): n,l,s,_=cv2.connectedComponentsWithStats((g>0).astype(np.uint8),connectivity=4); return s[1:,4].max(), (g>0).sum()
print('antes',big(G),'despues',big(G2),'bloqueadas',int((G2==0)[G>0].sum()))
flat=G2.reshape(-1); runs=[]; i=0
while i<len(flat):
    j=i
    while j<len(flat) and flat[j]==flat[i] and j-i<65535: j+=1
    runs.append((int(flat[i]),j-i)); i=j
open(A+'ship25f.bin','wb').write(struct.pack('<5f',X0,Z0,CELL,NX,NZ)+b''.join(struct.pack('<BH',v,l) for v,l in runs))
dbg=cv2.cvtColor(F.astype(np.uint8),cv2.COLOR_RGB2BGR)
dbg[py[hit],px[hit]]=(0,0,255)
cv2.imwrite('/tmp/claude-0/s/647138643862/scratchpad/furn_dbg.jpg',dbg)
# depuracion: celdas bloqueadas (rojo) y componentes aisladas (amarillo)
n,l,s,_=cv2.connectedComponentsWithStats((G2>0).astype(np.uint8),connectivity=4)
big_i=1+np.argmax(s[1:,4])
ov=cv2.cvtColor(F.astype(np.uint8),cv2.COLOR_RGB2BGR).copy()
jj2,ii2=np.nonzero(G)
for j,i in zip(jj2,ii2):
    x=int(OX+((X0+(i+.5)*CELL)-(Z0+(j+.5)*CELL))*C*S); y=int(OY+((X0+(i+.5)*CELL)+(Z0+(j+.5)*CELL))*C*T*S-(G[j,i]-1)*.02*CP*S)
    if blk[j,i]: cv2.circle(ov,(x,y),2,(0,0,255),-1)
    elif l[j,i]!=big_i and G2[j,i]>0: cv2.circle(ov,(x,y),2,(0,255,255),-1)
cv2.imwrite('/tmp/claude-0/s/647138643862/scratchpad/fd2.jpg',cv2.resize(ov,(1800,1012)))
