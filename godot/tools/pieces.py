# Piezas sueltas de mobiliario a partir de la nave vacia y la amueblada (alineadas).
# Cada pieza (props_def.py) es un prisma (huella en el suelo + altura); cada pixel que difiere entre
# ambas imagenes pasa a la pieza mas cercana a camara cuyo prisma lo contiene. Lo no asignado
# (cables, tentaculos, brillos, cosas de pared) se pega al fondo.
# Salida: assets/ship_bg.jpg, assets/props/*.png, assets/pieces.json (sprite + huella exacta en metros).
# Uso: cd godot/tools && python3 pieces.py [debug.jpg]
import numpy as np, cv2, json, struct, sys, os, glob
from PIL import Image
from props_def import PROPS
A='../assets/'; K=2576/2000
ANIM={'brazo','horno','cinta'}   # se sustituyen por sprites animados (tools/anim/forge_render.py)
E=np.array(Image.open(A+'ship_empty.jpg').convert('RGB')).astype(np.int16)
F=np.array(Image.open(A+'ship_full.jpg').convert('RGB')).astype(np.int16)
J=json.load(open(A+'ship25.json')); S,OX,OY,T=J['S'],J['OX'],J['OY'],J['T']; CP=(1-T*T)**.5; C=2**-.5
to_px=lambda X,Z,Y:(OX+(X-Z)*C*S, OY+(X+Z)*C*T*S-Y*CP*S)
def to_w(px,py,h): u=(px-OX)/(C*S); v=(py-OY+h*CP*S)/(C*T*S); return ((u+v)/2,(v-u)/2)
d=np.abs(F-E).sum(2); m=(d>55).astype(np.uint8)
# sombras de suelo: F es E oscurecido de forma uniforme (cociente parecido en los 3 canales) -> van al fondo, nunca tapan al personaje
rt=(F+1.0)/(E+1.0); shadow=(rt.max(2)<0.97)&(rt.min(2)>0.35)&((rt.max(2)-rt.min(2))<0.14)&(d>8)
m[shadow&(d<150)]=0
m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5)))
cnt,hier=cv2.findContours(m,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_SIMPLE)
sil=m.copy()
for c,h in zip(cnt,hier[0]):
    if h[3]<0 and cv2.contourArea(c)>100: cv2.drawContours(sil,[c],-1,1,-1)      # silueta exterior
for c,h in zip(cnt,hier[0]):
    if h[3]>=0 and cv2.contourArea(c)>=80: cv2.drawContours(sil,[c],-1,0,-1)     # huecos grandes (entre patas) siguen vacios
SHADOW=shadow&(m==0)
H,W=sil.shape
# rejilla (alturas del suelo)
b=open(A+'ship25.bin','rb').read(); X0,Z0,CELL,NX,NZ=struct.unpack('<5f',b[:20]); NX=int(NX);NZ=int(NZ)
G=np.zeros(NX*NZ,np.uint8); p=0
for o in range(20,len(b),3):
    v,k=struct.unpack('<BH',b[o:o+3]); G[p:p+k]=v; p+=k
G=G.reshape(NZ,NX)
def floor_h(X,Z):
    i=int((X-X0)/CELL); j=int((Z-Z0)/CELL)
    return (G[j,i]-1)*.02 if 0<=i<NX and 0<=j<NZ and G[j,i]>0 else None
# prismas
info=[]
for (n,fx,fy,wx,wz,ht,sol) in PROPS:
    px,py=fx*K,fy*K
    # nivel del suelo: el que concuerda con la rejilla
    best=(9,0.0)
    for lv in (0.0,1.4,2.8):
        X,Z=to_w(px,py,lv); fh=floor_h(X,Z)
        if fh is not None and abs(fh-lv)<best[0]: best=(abs(fh-lv),lv)
    lv=best[1] if best[0]<.7 else 0.0
    X,Z=to_w(px,py,lv)
    cs=[(X+a*wx/2,Z+b*wz/2) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]
    pts=[to_px(x,z,lv+y) for x,z in cs for y in (0,ht)]
    hull=cv2.convexHull(np.array(pts,np.float32)).astype(np.int32)
    info.append(dict(n=n,X=X,Z=Z,wx=wx,wz=wz,h=lv,ht=ht,hull=hull,cx=px,cy=py,depth=X+Z,sol=sol))
order=sorted(range(len(info)),key=lambda i:-info[i]['depth'])   # primero los mas cercanos a camara
taken=np.zeros((H,W),bool); masks={}
for i in order:
    pm=np.zeros((H,W),np.uint8); cv2.fillConvexPoly(pm,info[i]['hull'],1)
    pm=(pm>0)&(sil>0)&(~taken); taken|=pm; masks[i]=pm.astype(np.uint8)
# pixeles de mueble sin prisma (cantos, patas que se salen): a la pieza mas cercana si esta a <=14 px; si no, al fondo
left=(sil>0)&(~taken)
if left.any():
    best=np.full((H,W),1e9,np.float32); who=np.full((H,W),-1,np.int32)
    for i in range(len(info)):
        hm=np.ones((H,W),np.uint8); cv2.fillConvexPoly(hm,info[i]['hull'],0)
        dd=cv2.distanceTransform(hm,cv2.DIST_L2,3); u=dd<best; best[u]=dd[u]; who[u]=i
    near=left&(best<=14)
    for i in range(len(info)): masks[i]=masks[i]|((near&(who==i)).astype(np.uint8))
    taken|=near
for f in glob.glob(A+'props/*.png'): os.remove(f)
os.makedirs(A+'props',exist_ok=True)
clear_m=np.zeros((H,W),bool); FORJA=np.zeros((H,W),bool); FORJA[330:730,1840:2300]=True; used=np.zeros((H,W),bool); out=[]; dbg=cv2.cvtColor(F.astype(np.uint8),cv2.COLOR_RGB2BGR)
for i,it in enumerate(info):
    pm=cv2.morphologyEx(masks[i],cv2.MORPH_CLOSE,np.ones((5,5),np.uint8))
    nc,cl,st,_=cv2.connectedComponentsWithStats(pm,connectivity=8)
    keep=[k for k in range(1,nc) if st[k,4]>=40]
    pm=np.isin(cl,keep).astype(np.uint8)
    if pm.sum()<60: print('sin pixeles:',it['n']); continue
    if it['n'] in ANIM: clear_m|=cv2.dilate(pm,np.ones((7,7),np.uint8))>0; continue
    used|=pm>0
    ys,xs=np.nonzero(pm); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
    crop=np.dstack([F[y0:y1,x0:x1].astype(np.uint8),pm[y0:y1,x0:x1]*255])
    name=f"props/{it['n']}.png"; Image.fromarray(crop,'RGBA').save(A+name,optimize=True)
    out.append({'n':it['n'],'f':name,'x':int(x0),'y':int(y0),'cx':round(it['cx'],1),'cy':round(it['cy'],1),
                'X':round(it['X'],3),'Z':round(it['Z'],3),'wx':it['wx'],'wz':it['wz'],'h':it['h'],'solid':bool(it['sol'])})
    cv2.polylines(dbg,[it['hull']],True,(0,255,255),1)
    cs=[(it['X']+a*it['wx']/2,it['Z']+b*it['wz']/2) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]
    cv2.polylines(dbg,[np.array([to_px(x,z,it['h']) for x,z in cs],np.int32)],True,(0,0,255),2)
bgi=E.astype(np.uint8).copy(); dec=((sil>0)&(~taken))|SHADOW   # el fondo ya lleva el mobiliario: las piezas se superponen sin costuras
bgi[dec]=F[dec].astype(np.uint8); clear_m|=(sil>0)&(~used)&FORJA
bgi[clear_m]=E[clear_m].astype(np.uint8); Image.fromarray(bgi).save(A+"ship_bg.jpg",quality=94)
json.dump(out,open(A+'pieces.json','w'),separators=(',',':'))
print('piezas',len(out),'pixeles al fondo',int(dec.sum()))
if len(sys.argv)>1: cv2.imwrite(sys.argv[1],cv2.resize(dbg,(2000,1125)))
