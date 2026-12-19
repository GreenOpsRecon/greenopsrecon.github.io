# Hornea la nave 2.5D: rejilla de colisión/altura (0,1 m) + paredes oclusoras + puertas. Salida: assets/ship25/{ship25.bin,ship25.json,ship.jpg}
import cv2,numpy as np,json,math,struct,sys,shutil; sys.path.insert(0,'.')
from iso import *; import world,floors
CELL,X0,Z0,NX,NZ=world.CELL,world.X0,world.Z0,world.NX,world.NZ
OUT='../assets/'
RAD=.28
W=world.build()
H=np.zeros((NZ,NX),np.float32); walk=np.zeros((NZ,NX),np.uint8)
for k in 'DUT': m=W[k]>0; walk[m]=1; H[m]=LV[k]
# suelo oculto tras paredes frontales (la imagen no lo muestra): [X0,X1,Z0,Z1,nivel]
HIDDEN=[(4.9,10.0,9.0,14.3,0.0)]
for x0,x1,z0,z1,lv in HIDDEN:
    i0,j0=int((x0-X0)/CELL),int((z0-Z0)/CELL); i1,j1=int((x1-X0)/CELL),int((z1-Z0)/CELL); walk[j0:j1,i0:i1]=1; H[j0:j1,i0:i1]=lv
comp0=cv2.connectedComponents(walk,connectivity=8)[1]
def cell(X,Z): return int((X-X0)/CELL),int((Z-Z0)/CELL)
def wpoly(pts): return np.array([cell(*p) for p in pts],np.int32)
def inq(a,b,c,d,p): pass
def ramp_quad(bl,br,tr,tl,h0,h1,wide=False):
    """cuadrilátero (mundo) con altura lineal de la base (h0) a la cima (h1)."""
    m=np.zeros((NZ,NX),np.uint8); cv2.fillPoly(m,[wpoly([bl,br,tr,tl])],1)
    mb=((bl[0]+br[0])/2,(bl[1]+br[1])/2); mt=((tl[0]+tr[0])/2,(tl[1]+tr[1])/2)
    d=np.array([mt[0]-mb[0],mt[1]-mb[1]]); L=np.hypot(*d); d/=L
    gx=(np.arange(NX)+.5)*CELL+X0; gz=(np.arange(NZ)+.5)*CELL+Z0; GX,GZ=np.meshgrid(gx,gz)
    t=np.clip(((GX-mb[0])*d[0]+(GZ-mb[1])*d[1])/L,0,1)
    sel=m>0; walk[sel]=1; H[sel]=(h0+(h1-h0)*t)[sel]
    return m
def pix2w(px,py,lv): return inv(px,py,LV[lv] if isinstance(lv,str) else lv)
# --- escaleras ---
SL=[pix2w(620,600,'D'),pix2w(700,640,'D'),pix2w(792,535,'U'),pix2w(702,492,'U')]
ramp_quad(*SL,0,1.4)
DL=[pix2w(988,448,'U'),pix2w(1073,482,'U'),pix2w(1148,397,'T'),pix2w(1050,352,'T')]
ramp_quad(*DL,1.4,2.8)
mir=lambda p:(p[1]-19.4,p[0]+19.4)
DR=[mir(p) for p in DL]; DR=[DR[1],DR[0],DR[3],DR[2]]   # al reflejar se invierte el orden: base izq/der
ramp_quad(*DR,1.4,2.8)
# --- grosor de las paredes oclusoras: la franja tras la cara frontal no es suelo (salvo en las puertas, que se reabren despues) ---
WT=0.4
WALLS_PX=[ # A px, B px (base de la cara frontal, nivel D)
 ((1004,677),(1201,580)),((1201,580),(1372,580)),((1372,580),(1570,678)),
 ((990,1087),(1210,978)),((1210,978),(1365,978)),((1365,978),(1560,1078)),
 ((1645,798),(1905,938)),((1310,1360),(2150,958)),((1632,653),(2000,483)),((500,961),(850,1127))]
for pa,pb in WALLS_PX:
    A_=np.array(pix2w(*pa,0)); B_=np.array(pix2w(*pb,0)); d_=B_-A_; d_/=np.hypot(*d_); n_=np.array([-d_[1],d_[0]])
    if n_[0]+n_[1]<0: n_=-n_
    cv2.fillPoly(walk,[wpoly([tuple(A_),tuple(B_),tuple(B_-n_*WT),tuple(A_-n_*WT)])],0)
# --- pasillos ocultos tras las puertas ---
comp_lb=comp0
def corridor(p,n,width=2.1,back=1.0,maxlen=3.6,name=''):
    """desde el punto p (centro de la puerta en la base de la pared) avanza por la normal n (hacia fuera) hasta tocar otro suelo."""
    n=np.array(n,float); n/=np.hypot(*n); t=np.array([-n[1],n[0]])
    p=np.array(p,float); start=p-n*back
    x0,z0=cell(*start); own=comp_lb[z0,x0] if 0<=z0<NZ and 0<=x0<NX else 0
    L=0; hit=None; hl=H[z0,x0] if own else 0.0
    # primero salir del suelo propio, después buscar otro componente
    out=False
    while L<maxlen:
        q=start+n*L; cx,cz=cell(*q)
        v=comp_lb[cz,cx] if walk[cz,cx] else 0
        if v and v!=own and L>back+.3: hit=(L,v,H[cz,cx]); break
        L+=CELL
    ln=hit[0]+.3 if hit else back+1.0
    end=start+n*ln; ln_wall=ln-back
    hs=hl; he=hit[2] if hit else hl
    # tramo interior (hasta el plano de la pared): solo abre suelo donde no lo había; la rampa empieza en la pared
    pre=walk.copy(); m0=np.zeros((NZ,NX),np.uint8); cv2.fillPoly(m0,[wpoly([tuple(start-t*width/2),tuple(start+t*width/2),tuple(p+t*width/2),tuple(p-t*width/2)])],1)
    new=(m0>0)&(pre==0); walk[new]=1; H[new]=hs
    ramp_quad(tuple(p-t*width/2),tuple(p+t*width/2),tuple(end+t*width/2),tuple(end-t*width/2),hs,he)
    print('puerta',name,'long',round(ln,1),'enlaza' if hit else 'ALCOBA','h',round(hs,2),'→',round(he,2))
    return hit
WALLS0={ # pared -> (A px, B px, [puertas px x]) igual que WALLS mas abajo
 'ct_i':((1004,677),(1201,580),[1120]),'ct_d':((1372,580),(1570,678),[1456]),'sala_der_O':((1632,653),(2000,483),[1720]),
 'oct_i':((990,1087),(1210,978),[1125]),'oct_d':((1365,978),(1560,1078),[1470]),'lw':((1310,1360),(2150,958),[1525,1925]),
 'roja_d':((500,961),(850,1127),[650]),'pared_frontal':((1645,798),(1905,938),[1745])}
DFIX={'ct_d0':.14,'ct_i0':0,'lw0':.1,'lw1':-.1,'oct_d0':0,'oct_i0':-.3,'pared_frontal0':.35,'roja_d0':.2,'sala_der_O0':.95}   # = DOORFIX de godot/ship_map.gd
def door_pt(w,i):
    a,b,ds=WALLS0[w]; A=np.array(pix2w(*a,0)); B=np.array(pix2w(*b,0)); L=np.hypot(*(B-A)); t=((ds[i]-a[0])/(b[0]-a[0]))*L+DFIX[f'{w}{i}']
    return tuple(A+(B-A)/L*t)
DOORS=[('ct_izq','ct_i',0,(-1,0)),('ct_der','ct_d',0,(0,-1)),('sala_der_O','sala_der_O',0,(-1,0)),
 ('oct_izq','oct_i',0,(-1,0)),('oct_der','oct_d',0,(0,-1)),('lw_amarilla','lw',0,(-1,0)),('lw_crema','lw',1,(-1,0)),('roja','roja_d',0,(0,-1)),('pared_frontal','pared_frontal',0,(0,-1))]
for nm,w,ix,n in DOORS: corridor(door_pt(w,ix),n,name=nm)
# --- conectividad garantizada: MST de componentes restantes ---
def components(): return cv2.connectedComponents(walk,connectivity=8)
n,lb=components()
def comp_pts(i,step=4):
    ys,xs=np.where(lb==i); return np.stack([xs[::step],ys[::step]],1)
while True:
    n,lb=components(); ids=[i for i in range(1,n) if (lb==i).sum()>200]
    if len(ids)<=1: break
    main=ids[0]; best=None
    A=comp_pts(main,3)
    for j in ids[1:]:
        B=comp_pts(j,3); d=((A[:,None,:]-B[None,:,:])**2).sum(2); a,b=np.unravel_index(d.argmin(),d.shape); dd=math.sqrt(d[a,b])*CELL
        if best is None or dd<best[0]: best=(dd,A[a],B[b],j)
    dd,a,b,j=best; pa=(X0+(a[0]+.5)*CELL,Z0+(a[1]+.5)*CELL); pb=(X0+(b[0]+.5)*CELL,Z0+(b[1]+.5)*CELL)
    v=np.array(pb)-np.array(pa); nn=v/np.hypot(*v); t=np.array([-nn[1],nn[0]]); w=1.5
    ha,hb=H[a[1],a[0]],H[b[1],b[0]]
    ramp_quad(tuple(np.array(pa)-t*w/2),tuple(np.array(pa)+t*w/2),tuple(np.array(pb)+t*w/2),tuple(np.array(pb)-t*w/2),ha,hb)
    print('MST enlace',round(dd,1),'m',pa,'->',pb)
# --- erosión por el radio del jugador ---
er=cv2.erode(walk,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(int(RAD*2/CELL)+1,)*2))
# --- conectividad tras la erosion: une cada componente grande restante con la principal por el par de celdas mas cercano (pasillo de 1,1 m ya erosionado) ---
def carve(pa,pb,w=1.1):
    pa=np.array(pa,float); pb=np.array(pb,float); v=pb-pa; L=np.hypot(*v); d=v/L; t=np.array([-d[1],d[0]])
    m=np.zeros((NZ,NX),np.uint8); cv2.fillPoly(m,[wpoly([tuple(pa-t*w/2),tuple(pa+t*w/2),tuple(pb+t*w/2),tuple(pb-t*w/2)])],1)
    gx=(np.arange(NX)+.5)*CELL+X0; gz=(np.arange(NZ)+.5)*CELL+Z0; GX,GZ=np.meshgrid(gx,gz)
    tt=np.clip(((GX-pa[0])*d[0]+(GZ-pa[1])*d[1])/L,0,1); ha=H[cell(*pa)[1],cell(*pa)[0]]; hb=H[cell(*pb)[1],cell(*pb)[0]]
    sel=m>0; sel&=(er==0); er[sel]=1; H[sel]=(ha+(hb-ha)*tt)[sel]
while True:
    n_,lb_=cv2.connectedComponents(er,connectivity=8); sz=np.bincount(lb_.ravel()); sz[0]=0
    ids=[i for i in range(1,n_) if sz[i]>150]
    if len(ids)<=1: break
    main=max(ids,key=lambda i:sz[i]); best=None
    ys,xs=np.where(lb_==main); A_=np.stack([xs[::3],ys[::3]],1)
    for j in ids:
        if j==main: continue
        ys2,xs2=np.where(lb_==j); B_=np.stack([xs2[::3],ys2[::3]],1)
        d2=((A_[:,None,:]-B_[None,:,:])**2).sum(2); a,b=np.unravel_index(d2.argmin(),d2.shape); dd=math.sqrt(d2[a,b])*CELL
        if best is None or dd<best[0]: best=(dd,A_[a],B_[b])
    dd,a,b=best; pa=(X0+(a[0]+.5)*CELL,Z0+(a[1]+.5)*CELL); pb=(X0+(b[0]+.5)*CELL,Z0+(b[1]+.5)*CELL)
    carve(pa,pb); print('enlace post-erosion',round(dd,1),'m',[round(v,1) for v in pa],'->',[round(v,1) for v in pb])
Hq=np.where(er>0,np.clip(np.round(H/0.02),0,254)+1,0).astype(np.uint8)   # 0 = bloqueado; v-1 = altura/0.02
# RLE (valor u8, longitud u16)
flat=Hq.ravel(); runs=[]; i=0
while i<len(flat):
    j=i; v=flat[i]
    while j<len(flat) and flat[j]==v and j-i<65535: j+=1
    runs.append((int(v),j-i)); i=j
bin_=struct.pack('<5f',X0,Z0,CELL,NX,NZ)+b''.join(struct.pack('<BH',v,l) for v,l in runs)
open(OUT+'ship25.bin','wb').write(bin_); print('bin',len(bin_),'bytes',len(runs),'runs')
# --- paredes ---
WALLS=[ # nombre, A px, B px (base, nivel D), altura m, puertas [px x]
 ('ct_i',(1004,677),(1201,580),3.0,[1120]),('ct_f',(1201,580),(1372,580),3.0,[]),('ct_d',(1372,580),(1570,678),3.0,[1456]),
 ('oct_i',(990,1087),(1210,978),2.9,[1125]),('oct_f',(1210,978),(1365,978),2.9,[]),('oct_d',(1365,978),(1560,1078),2.9,[1470]),
 ('pared_frontal',(1645,798),(1905,938),3.2,[1745]),('lw',(1310,1360),(2150,958),3.2,[1525,1925]),
 ('sala_der_O',(1632,653),(2000,483),3.3,[1720]),('roja_d',(500,961),(850,1127),3.2,[650])]
walls=[]
for nm,a,b,h,ds in WALLS:
    A=pix2w(*a,0); B=pix2w(*b,0); L=math.hypot(B[0]-A[0],B[1]-A[1]); dr=[]
    for cx in ds:
        t=((cx-a[0])/(b[0]-a[0]))*L; dr.append(round(t,2))
    walls.append({'n':nm,'a':[round(A[0],2),round(A[1],2)],'b':[round(B[0],2),round(B[1],2)],'h':h,'doors':dr})
spawn=list(pix2w(1290,700,0))
json.dump({'S':S,'OX':OX,'OY':OY,'T':T,'W':2576,'H':1449,'walls':walls,'doorW':1.3,'doorH':2.2,'levels':LV,'spawn':[round(spawn[0],2),round(spawn[1],2)],'dome':[-10.85,8.55],'ct':[-4.9,18.3]},open(OUT+'ship25.json','w'),indent=1)
