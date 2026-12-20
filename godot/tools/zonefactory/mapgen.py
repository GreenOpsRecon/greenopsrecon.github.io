# Genera el diseño de la Zona 02 (160x160 m): capas de terreno por esquinas, caminos, río, puente, ruinas, cueva, props con densidades, colisión y puntos de interés.
# uso: python3 mapgen.py ART_DIR(props_atlas.json) RAW_DIR(render_meta.json) OUT_DIR
import sys, os, json, math
import numpy as np
from scipy import ndimage as ndi
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from common import *; import props_manifest as PM
ART,RAW,OUT=sys.argv[1:4]; os.makedirs(OUT,exist_ok=True)
A=json.load(open(f'{ART}/props_atlas.json'))['sprites']; MAN={j['id']:j for j in PM.J}; RM=json.load(open(f'{RAW}/render_meta.json'))
rng=np.random.RandomState(2026); SIZE=160.0; N=int(SIZE/CELL); V=N+1
vx=np.arange(V)*CELL; VX,VZ=np.meshgrid(vx,vx)       # VX[j,i]=x ; VZ[j,i]=z  (indexado [j,i])
def fbm(scale,seed,oct=3):
    r=np.random.RandomState(seed); out=np.zeros((V,V)); amp=1; tot=0
    for o in range(oct):
        n=max(2,int(V/scale*(2**o))+2); g=r.rand(n,n); z=ndi.zoom(g,(V/(n-1))*1.0,order=3)[:V,:V] if False else ndi.zoom(g,(V+2)/n,order=3)[:V,:V]; out+=z*amp; tot+=amp; amp*=.5
    o=out/tot; return (o-o.min())/(o.max()-o.min())
N1=fbm(14,1); N2=fbm(8,2); N3=fbm(20,3); N4=fbm(5,4)
def dist_poly(X,Z,pts):
    d=np.full(X.shape,1e9)
    for (x0,z0),(x1,z1) in zip(pts[:-1],pts[1:]):
        dx,dz=x1-x0,z1-z0; L2=dx*dx+dz*dz or 1; t=np.clip(((X-x0)*dx+(Z-z0)*dz)/L2,0,1); d=np.minimum(d,np.hypot(X-(x0+t*dx),Z-(z0+t*dz)))
    return d
def smooth(pts,n=14,jit=0.0,seed=0):
    P=np.array(pts,float); r=np.random.RandomState(seed); out=[]
    P=np.vstack([P[0]*2-P[1],P,P[-1]*2-P[-2]])
    for k in range(1,len(P)-2):
        p0,p1,p2,p3=P[k-1],P[k],P[k+1],P[k+2]
        for t in np.linspace(0,1,n,endpoint=False):
            out.append(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t**3)+r.randn(2)*jit)
    out.append(P[-2]); return [tuple(p) for p in out]
# ---------------- puntos de interés (m) ----------------
E=(138,142); REST1=(120,114); ARENA=(98,100); BR=(88,None); RUIN=(48,38); CAVE=(122,10); GLADE=(26,110); REST2=(62,104); S2=(146,88)
def zr(x): return 76+9*np.sin(x/21+.6)+1.3*np.sin(x/8.5+2)
BR=(88,float(zr(88)))
# ---------------- caminos ----------------
PATHS={'main':(smooth([E,(131,134),(124,124),REST1,(110,108),ARENA,(92,92),(BR[0],BR[1]+8),(BR[0],BR[1]-8),(82,58),(70,48),(58,42),RUIN],jit=.0,seed=1),2.2),
 'cave':(smooth([(82,58),(92,46),(104,32),(114,20),(CAVE[0]+.5,CAVE[1]+8)],seed=2),1.8),
 'glade':(smooth([(92,98),(76,104),REST2,(46,112),(34,118),GLADE],seed=3),1.7),
 'east':(smooth([(104,96),(120,94),(134,92),S2],seed=4),1.2),
 'nw':(smooth([RUIN,(40,32),(30,26),(22,22)],seed=5),1.6),
 'rest1':(smooth([REST1,(122,110),(126,102)],seed=6),1.2)}
# ---------------- campos por vértice ----------------
dz_river=np.abs(VZ-zr(VX)); water=dz_river<(3.1+1.6*(N4-.5)); pond=np.hypot(VX-36,VZ-126)<(7+2.2*(N2-.5)*2); water|=pond
# el puente cruza: el agua sigue debajo; el sprite lo cubre
pathd=np.full((V,V),1e9); pathmask=np.zeros((V,V),bool)
for k,(pts,hw) in PATHS.items():
    d=dist_poly(VX,VZ,pts); pm=d<(hw+(N4-.5)*1.1); pathmask|=pm; pathd=np.minimum(pathd,d)
pathmask&=~water
border=np.minimum.reduce([VX,VZ,SIZE-VX,SIZE-VZ]); rockband=border<(8.5+7*(N1-.5)*2+1.5)
massifs=[(134,50,7.5),(18,64,6.5),(44,88,5.5)]; massif=np.zeros((V,V),bool)
for cx,cz,r in massifs: massif|=np.hypot(VX-cx,VZ-cz)<r*(.85+.3*N2)
caveapron=np.hypot(VX-CAVE[0],VZ-(CAVE[1]+5))<6.5
stone=np.zeros((V,V),bool)
def box(cx,cz,hx,hz,n=1.0): return (np.abs(VX-cx)<hx+n*(N2-.5)*3)&(np.abs(VZ-cz)<hz+n*(N4-.5)*3)
stone|=box(*RUIN,13,10); stone|=np.hypot(VX-ARENA[0],VZ-ARENA[1])<5.2; stone|=box(E[0],E[1],3.3,3.3,.4); stone|=caveapron
stone|=np.hypot(VX-GLADE[0]-2,VZ-GLADE[1]+10)<3.2; stone|=np.hypot(VX-REST2[0],VZ-REST2[1])<2.2; stone|=np.hypot(VX-S2[0],VZ-S2[1])<3.0
stone&=~water
shore=ndi.binary_dilation(water,iterations=2)&~water
rockg=(rockband|massif)&~water; rockg&=~caveapron; pathmask&=~rockg
sand=shore&~rockg; stone&=~rockg
clear=np.zeros((V,V),bool)
for cx,cz,r in [(E[0],E[1],12),(ARENA[0],ARENA[1],15),(REST1[0],REST1[1],7.5),(RUIN[0]+0,RUIN[1],19),(CAVE[0],CAVE[1]+6,10),(CAVE[0]+6,CAVE[1]+11,9),(GLADE[0],GLADE[1],13),(REST2[0],REST2[1],6.5),(S2[0],S2[1],6.5),(22,22,6),(BR[0],BR[1]-10,6.5),(BR[0],BR[1]+10,6.5)]: clear|=np.hypot(VX-cx,VZ-cz)<r
clear|=pathd<3.4; forest_floor=(N1>.5)&~stone&~pathmask&~water&~rockg&~sand&~clear
moss=((N3>.62)|(ndi.binary_dilation(stone,iterations=3)&(N2>.45)))&~stone&~pathmask&~water&~rockg&~sand
layers={'forest':forest_floor,'moss':moss,'rockg':rockg,'sand':sand,'dirt':pathmask|(np.hypot(VX-REST1[0],VZ-REST1[1])<2.6),'stone':stone}
def cellmask(Vb):
    m=Vb[:-1,:-1].astype(int)|(Vb[:-1,1:].astype(int)<<1)|(Vb[1:,1:].astype(int)<<2)|(Vb[1:,:-1].astype(int)<<3)   # [j,i]: top=(i,j) right=(i+1,j) bottom=(i+1,j+1) left=(i,j+1)
    return m
hexs=lambda m:''.join('%x'%v for v in m.reshape(-1))
LAYM={k:cellmask(v) for k,v in layers.items()}; WM=cellmask(water)
# ---------------- colisión de terreno (rejilla fina 0.25 m) ----------------
CG=.25; NC=int(SIZE/CG); fine=lambda Vb:ndi.zoom(Vb.astype(float),(NC)/(V-1),order=1)[:NC,:NC] if False else ndi.map_coordinates(Vb.astype(float),np.meshgrid(np.arange(NC)*CG/CELL+.5*CG/CELL,np.arange(NC)*CG/CELL+.5*CG/CELL)[::-1],order=1,mode='nearest')
walk=np.ones((NC,NC),bool)   # [jz,ix]
wf=fine(water); walk&=~(wf>.45); rf=fine(rockg); walk&=~(rf>.45)
# puente: franja transitable sobre el río
fx=(np.arange(NC)+.5)*CG; FX,FZ=np.meshgrid(fx,fx)
bridge=(np.abs(FX-BR[0])<1.5)&(np.abs(FZ-BR[1])<6.8); walk|=bridge
# cueva: la masa es roca; el acceso está delante
walk[(np.abs(FX-CAVE[0])<9)&(FZ<CAVE[1]+1.5)]=False; walk|=(np.abs(FX-(CAVE[0]+.8))<1.6)&(FZ>CAVE[1]-.5)&(FZ<CAVE[1]+6)&False
# ---------------- props ----------------
props=[]; deco=[]; lights=[]; fxs=[]; inter=[]; enemies=[]; blockers=[]    # props: [id,x,z]
hashg={}
def free_pt(x,z,r):
    gi,gj=int(x//6),int(z//6)
    for a in range(gi-2,gi+3):
        for b in range(gj-2,gj+3):
            for (px,pz,pr) in hashg.get((a,b),()):
                if math.hypot(px-x,pz-z)<pr+r: return False
    return True
def reserve(x,z,r): hashg.setdefault((int(x//6),int(z//6)),[]).append((x,z,r))
def collider(pid,x,z):
    c=MAN[pid].get('col') if pid in MAN else None
    if not c: return
    if c[0]=='wall':
        hx,hz=(2.0,.42) if c[1]=='x' else (.42,2.0); blockers.append(('box',x,z,hx,hz))
    elif c[0]=='arch':
        yaw=MAN[pid].get('yaw',0); hw=MAN[pid]['w']/2-.55
        if (yaw//90)%2==0: blockers.append(('circ',x-hw,z,.55)); blockers.append(('circ',x+hw,z,.55))
        else: blockers.append(('circ',x,z-hw,.55)); blockers.append(('circ',x,z+hw,.55))
    elif c[0] in ('stairs','bridge','cave'): pass
    elif len(c)==1: blockers.append(('circ',x,z,c[0]))
    else: blockers.append(('ell',x,z,c[0],c[1]))
def put(pid,x,z,reserve_r=None,col=True):
    props.append([pid,round(x,2),round(z,2)])
    if col: collider(pid,x,z)
    if reserve_r: reserve(x,z,reserve_r)
def terrain_ok(x,z,pad=0.0):
    i=min(NC-1,max(0,int(x/CG))); j=min(NC-1,max(0,int(z/CG)))
    return 0<=x<SIZE and 0<=z<SIZE and walk[j,i]
def at(F,x,z): return float(ndi.map_coordinates(F.astype(float),[[z/CELL],[x/CELL]],order=1,mode='nearest')[0])
def sample(ids,n,cond,rad,tries=60,rr=None,yawfree=True,col=True):
    got=0; 
    for _ in range(n*tries):
        if got>=n: break
        x,z=rng.uniform(-3,SIZE+3,2)
        if not cond(x,z): continue
        pid=ids[rng.randint(len(ids))]; r=rad if rr is None else rr.get(pid,rad)
        if not free_pt(x,z,r): continue
        put(pid,x,z,r,col); got+=1
    return got
def inmap(x,z): return 0<=x<SIZE and 0<=z<SIZE
def nopath(x,z,m=2.6): return at(pathd,x,z)>m
def nowater(x,z,m=0): return at(water,x,z)<.05-m
# ---- estructuras fijas
def disc_mark(x,z,r): reserve(x,z,r)
# ruinas principales
rx,rz=RUIN
put('obelisk1',rx,rz,3.0); deco.append(['rune_big',rx,rz])
inter.append({'id':'obelisk','x':rx,'z':rz+2.6,'r':2.8,'label':'Monolito del Eclipse','text':'Las runas despiertan... «Lo que cae en la sombra renace en la luz del eclipse.»'})
lights+= [{'k':'glow_cyan','x':rx,'z':rz,'h':2.5,'s':5.0,'a':.5}]
for k,xx in enumerate(range(-12,13,4)):
    for sz in (-8,8):
        pid=['col0','colb0','col1','colb1','colb2','col0'][ (k+(sz>0)*2)%6 ]
        if rng.rand()<.18: continue
        put(pid,rx+xx+rng.uniform(-.25,.25),rz+sz+rng.uniform(-.25,.25),1.1)
for xx in range(-12,13,4):
    pid=['wallb_x0','wallb_x1','wallb_x2','wall_x'][ (xx//4)%4 ]; put(pid,rx+xx+2,rz-11.2,2.0)
for zz in range(-8,9,4): put(['wallb_z0','wallb_z1','wallb_z2'][(zz//4)%3],rx-14.2,rz+zz+2,2.0)
put('archb',rx+12.5,rz+11.5,2.4); put('arch0',rx+16,rz+6,2.4); put('stairs1',rx+9,rz-4.5,1.8,col=False); put('stairs2',rx-10,rz+6,1.8,col=False)
put('pedestal0',rx-7,rz+3,1.0); put('statue_gothic',rx-7,rz+3,1.2,col=False); put('pedestal1',rx+8,rz-3,1.0); put('statue_horse',rx+8,rz-3,1.2,col=False)
for dx,dz in ((-4,2),(5,5),(-5,-5),(3,-7)): put('urn',rx+dx,rz+dz,.6)
for dx,dz in ((-11,4),(9,-9),(0,9.5)): put('grave%d'%rng.randint(2),rx+dx,rz+dz,.7)
for dx,dz in ((-3,3),(6,2),(-6,-3),(2,-5),(10,8),(-9,-8)): put('debris%d'%rng.randint(2),rx+dx,rz+dz,.8,col=False)
for dx,dz in ((-12.5,-9),(12.5,-9),(-12.5,9),(12.5,9),(0,-10.5)): put('lantern',rx+dx,rz+dz,.5); lights.append({'k':'glow_warm','x':rx+dx,'z':rz+dz,'h':1.7,'s':2.2,'a':.55})
for dx,dz in ((-3.2,-2.5),(3.0,3.0)): put('crystal%d'%rng.randint(4),rx+dx,rz+dz,.9); 
# ruina NW (templo caído)
nx,nz=24,24; put('arch1',nx,nz,2.2); put('colb1',nx+6,nz-3,1.0); put('colb2',nx-5,nz+4,1.0); put('wallb_x1',nx,nz-7,2.0); put('statue_gothic',nx-1,nz+7,1.2); put('pedestal0',nx-1,nz+7,1,col=False); put('urn',nx+3,nz+5,.6)
lights.append({'k':'glow_violet','x':nx,'z':nz+2,'h':2,'s':4.5,'a':.35}); put('crystal1',nx+4,nz+8,1.2); put('crystal3',nx-6,nz+9,1.0); deco.append(['rune_small',nx,nz+3])
# entrada de la zona (ruinas pequeñas)
ex,ez=E; put('archb',ex-5,ez-6,2.4); put('colb0',ex+4.5,ez-4.5,1.0); put('col0',ex-9,ez+1,1.0); put('wallb_z1',ex+8,ez+2,2.0); put('debris0',ex-2.5,ez-3,.7,col=False); put('lantern',ex+3,ez-7,.5); lights.append({'k':'glow_warm','x':ex+3,'z':ez-7,'h':1.7,'s':2.2,'a':.5})
put('torch',ex-6.5,ez-2.5,.4); lights.append({'k':'glow_warm','x':ex-6.5,'z':ez-2.5,'h':1.3,'s':2.4,'a':.55}); fxs.append({'k':'flame','x':ex-6.5,'z':ez-2.5,'h':1.25})
# arena
ax_,az_=ARENA; deco.append(['rune_big',ax_,az_]); lights.append({'k':'glow_cyan','x':ax_,'z':az_,'h':.2,'s':6.0,'a':.35})
for k in range(8):
    a=2*math.pi*k/8+.2; r=9.8
    put(['col0','colb0','colb1','col1'][k%4] if k%2==0 else ['rock7_0','rock9_0','rockm1'][k%3],ax_+math.cos(a)*r,az_+math.sin(a)*r,1.4)
for dx,dz in ((-6,4),(7,-3)): put('crystal%d'%rng.randint(2,4),ax_+dx,az_+dz,.9)
# campamento 1 (fogata)
cx_,cz_=REST1; put('log0',cx_-2.4,cz_+1.6,1.2,); put('log1',cx_+2.6,cz_-.5,1.2); put('stump0',cx_+1,cz_+2.8,.7); put('lantern',cx_-3,cz_-2.5,.5); lights.append({'k':'glow_warm','x':cx_,'z':cz_,'h':.5,'s':6.0,'a':.75}); fxs.append({'k':'flame','x':cx_,'z':cz_,'h':.15,'s':1.6})
inter.append({'id':'camp1','x':cx_,'z':cz_,'r':3.2,'label':'Fogata de descanso','text':'Descansas junto al fuego. Recuperas fuerzas.','heal':1})
for k in range(6): a=k/6*6.283; put('pebble%d'%(k%4),cx_+math.cos(a)*1.4,cz_+math.sin(a)*1.4,.35,col=False)
# campamento 2 (banco de piedra + farol)
put('pedestal1',REST2[0],REST2[1],1.0); put('lantern',REST2[0]+2.4,REST2[1]-1.4,.5); put('log1',REST2[0]-3,REST2[1]+2,1.2); put('stump1',REST2[0]+3,REST2[1]+2.3,.7); lights.append({'k':'glow_warm','x':REST2[0]+2.4,'z':REST2[1]-1.4,'h':1.7,'s':2.6,'a':.6})
inter.append({'id':'camp2','x':REST2[0],'z':REST2[1]+1,'r':3.2,'label':'Altar del claro','text':'Un viejo altar cubierto de musgo. Te sientes en calma.','heal':1})
# claro secreto (cristales + estanque)
gx,gz=GLADE; 
for k,(dx,dz) in enumerate(((-5,-9),(3,-12),(-9,-3),(-2,-6),(5,-8))): put('crystal%d'%(k%4),gx+dx,gz+dz,1.1); lights.append({'k':'glow_violet' if k%2 else 'glow_cyan','x':gx+dx,'z':gz+dz,'h':1.2,'s':3.0,'a':.6})
deco.append(['rune_small',gx+2,gz-10]); put('obelisk0',gx+2,gz-10.5,1.0)
inter.append({'id':'cristal','x':gx,'z':gz-8,'r':3.2,'label':'Cristal resonante','text':'Recoges un fragmento de cristal resonante.','item':'cristal'})
# nicho secreto este
put('crystal2',S2[0]+1,S2[1]-2,.9); put('crystal0',S2[0]-2,S2[1]+1,1.0); lights.append({'k':'glow_cyan','x':S2[0],'z':S2[1],'h':1.2,'s':3.4,'a':.55}); put('statue_horse',S2[0]+4,S2[1]+1,1.2); put('pedestal0',S2[0]+4,S2[1]+1,1,col=False)
inter.append({'id':'cofre','x':S2[0]-1,'z':S2[1]+3,'r':3.0,'label':'Ofrenda olvidada','text':'Encuentras una ofrenda antigua: +25 de vida máxima (temporal).','item':'ofrenda'})
for ang in (-.6,.6): pass
# cueva
cm=RM['cave']; put('cave',CAVE[0],CAVE[1],6.0,col=False)
mx,my=cm.get('mouth',[0,0]); gdx=mx/ART_PPM/C; gdy=my/(ART_PPM*C*T)    # (u-v) , (u+v)
cu=(gdx+gdy)/2; cv=(gdy-gdx)/2; mouth=(CAVE[0]+cu,CAVE[1]+cv)
cav_front=(mouth[0]+2.1,mouth[1]+2.1)
inter.append({'id':'cueva','x':cav_front[0],'z':cav_front[1],'r':3.0,'label':'Entrada de la cueva','text':'La entrada está sellada por runas antiguas. (Zona subterránea: próximamente)','cave':1})
lights.append({'k':'glow_cyan','x':mouth[0]+.5,'z':mouth[1]+.5,'h':1.5,'s':5.0,'a':.5})
for dx,dz in ((-4,3.5),(4,3.8)): put('lantern',cav_front[0]+dx,cav_front[1]+dz,.5); lights.append({'k':'glow_warm','x':cav_front[0]+dx,'z':cav_front[1]+dz,'h':1.7,'s':2.4,'a':.6})
put('obelisk0',cav_front[0]-7,cav_front[1]+1,1.0); put('colb2',cav_front[0]+7,cav_front[1]+2,1.0); deco.append(['rune_small',cav_front[0],cav_front[1]])
walk[(np.abs(FX-cav_front[0])<3)&(np.abs(FZ-cav_front[1])<3)]=True
# puente
put('bridge_z',BR[0],BR[1],4.0,col=False); put('lantern',BR[0]-1.8,BR[1]-5.2,.4); put('lantern',BR[0]+1.8,BR[1]+5.2,.4)
for sx_,sz_ in ((-1.8,-5.2),(1.8,5.2)): lights.append({'k':'glow_warm','x':BR[0]+sx_,'z':BR[1]+sz_,'h':1.7,'s':2.2,'a':.55})
# acantilados y montañas del borde (también fuera del mapa para tapar el vacío)
def cliff_ring():
    for _ in range(900):
        x,z=rng.uniform(-46,SIZE+46,2); d=min(x,z,SIZE-x,SIZE-z)
        if d>5 and not (-46<d<6): continue
        top=(x<45 or z<45) and (x<SIZE*.7 and z<SIZE*.7)
        if d>6.5 or (inmap(x,z) and at(rockg,x,z)<.5): 
            if d>-40: continue
        if not free_pt(x,z,3.4): continue
        pid=rng.choice(['cliff0','cliff1','cliff2','cliffm0','cliffm1','cliffm2'] if d>-2 else ['mount0','mount1','mount2'] if d<-14 else ['cliff2','cliffm2','mount0'])
        put(pid,x,z,3.4,col=False)
cliff_ring()
# masas interiores
for cx,cz,r in massifs:
    for k in range(int(r*1.4)):
        a=rng.uniform(0,6.283); rr=rng.uniform(0,r*.7); put(rng.choice(['cliff0','cliff1','cliffm0','cliffm1','boulder0','boulder1']),cx+math.cos(a)*rr,cz+math.sin(a)*rr,2.2,col=False)
# ---- árboles
Tid=[f'tree_a{i}' for i in range(5)]+[f'tree_g{i}' for i in range(4)]+[f'tree_w{i}' for i in range(4)]
tw={i:(.5 if i.startswith('tree_a') else .3 if i.startswith('tree_g') else .2) for i in Tid}
def dense(x,z): 
    return .35+.65*at(N1,x,z)*(1.0 if at(forest_floor,x,z)>.2 else .55)
def base_ok(x,z,pm=3.6,wm=1.8): return inmap(x,z) and terrain_ok(x,z) and nopath(x,z,pm) and at(clear,x,z)<.3 and at(water,x,z)<.01 and at(rockg,x,z)<.05 and at(sand,x,z)<.1
def tree_cond(x,z):
    if not inmap(x,z): return rng.rand()<.55 and min(x,z,SIZE-x,SIZE-z)>-30     # bosque más allá del borde
    return base_ok(x,z) and rng.rand()<dense(x,z)
ntr=0
for _ in range(16):    # varias pasadas con distinto espaciado para obtener bosque denso con claros
    ntr+=sample(Tid,80,tree_cond,2.3+rng.rand()*.9,tries=40)
print('árboles',ntr)
# especies por zona: dorado cerca de ruinas, llorón cerca del agua
# ---- rocas, arbustos, helechos, hierba
sample(['rock7_0','rock7_1','rock7_2','rock9_0','rock9_1','rock9_2','rockm0','rockm1','rockm2','boulder0'],95,lambda x,z:base_ok(x,z,1.8) and rng.rand()<.7,2.4,rr={'rockm2':3.4,'boulder0':3.4})
sample(['stump0','stump1','log0','log1'],26,lambda x,z:base_ok(x,z,2.2) and at(forest_floor,x,z)>.3,2.3)
sample(['bush0','bush1','bush2'],300,lambda x,z:base_ok(x,z,1.8) and rng.rand()<dense(x,z)+.15,1.6)
sample(['crystal2','crystal3'],5,lambda x,z:base_ok(x,z,3) and at(N2,x,z)>.62 and at(forest_floor,x,z)>.2,2.0)
for _ in range(40):
    pass
n_small=0
def small(ids,n,cond,rad): 
    global n_small
    got=0
    for _ in range(n*20):
        if got>=n: break
        x,z=rng.uniform(0,SIZE,2)
        if not cond(x,z): continue
        if not free_pt(x,z,rad*.5): continue
        pid=ids[rng.randint(len(ids))]; deco.append([pid,round(x,2),round(z,2)]) if False else props.append([pid,round(x,2),round(z,2)]); reserve(x,z,rad*.5); got+=1
small(['fern0','fern1','fern2','fern3'],340,lambda x,z:terrain_ok(x,z) and at(water,x,z)<.01 and at(rockg,x,z)<.05 and at(stone,x,z)<.2 and nopath(x,z,1.2),1.0)
small(['tuft0','tuft1','tuft2','tuft3'],520,lambda x,z:terrain_ok(x,z) and at(water,x,z)<.01 and at(rockg,x,z)<.05 and at(stone,x,z)<.2 and at(pathmask,x,z)<.3,.8)
small(['dry0','dry1','dry2'],160,lambda x,z:terrain_ok(x,z) and at(forest_floor,x,z)>.3 and at(stone,x,z)<.2,.8)
small(['flower0','flower1','flower2'],260,lambda x,z:terrain_ok(x,z) and at(clear,x,z)>.4 and at(stone,x,z)<.2 and at(pathmask,x,z)<.2 and at(water,x,z)<.01,.9)
small(['mush0','mush1'],55,lambda x,z:terrain_ok(x,z) and at(forest_floor,x,z)>.5 and at(N2,x,z)>.5,1.2)
small(['pebble0','pebble1','pebble2','pebble3'],190,lambda x,z:terrain_ok(x,z) and (at(pathmask,x,z)>.4 or at(sand,x,z)>.4 or at(moss,x,z)>.4),.7)
small(['debris0','debris1'],14,lambda x,z:terrain_ok(x,z) and at(stone,x,z)>.4,1.5)
# juncos y nenúfares en el agua / orilla
def edge_water(x,z): return inmap(x,z) and .05<at(water,x,z)<.55 or (at(sand,x,z)>.5 and at(water,x,z)<.01 and at(ndi.binary_dilation(water,iterations=1).astype(float),x,z)>.4)
for _ in range(2200):
    if sum(1 for p in props if p[0].startswith('reeds'))>=70: break
    x,z=rng.uniform(0,SIZE,2)
    if not (at(sand,x,z)>.5 and at(water,x,z)<.35) or abs(x-BR[0])<4 or not free_pt(x,z,1.4): continue
    put(rng.choice(['reeds0','reeds1']),x,z,1.4,col=False)
nl=0
for _ in range(1500):
    if nl>=28: break
    x,z=rng.uniform(0,SIZE,2)
    if at(water,x,z)>.9 and (math.hypot(x-36,z-126)<8 or abs(z-zr(x))<2.5) and abs(x-BR[0])>5 and free_pt(x,z,1.5): put(rng.choice(['lily0','lily1']),x,z,1.5,col=False); nl+=1
# ---------------- enemigos ----------------
for r_,cnt in ((ARENA,4),(RUIN,3),((CAVE[0],CAVE[1]+9),2),((84,58),1),((GLADE[0]+8,GLADE[1]-4),1),((REST1[0]-10,REST1[1]-8),1)):
    for k in range(cnt):
        a=2*math.pi*k/cnt+rng.rand(); rr=rng.uniform(2.5,5.5); enemies.append([round(r_[0]+math.cos(a)*rr,2),round(r_[1]+math.sin(a)*rr,2)])
# ---------------- fx de ambiente ----------------
for p_ in [GLADE,S2,RUIN,CAVE,(nx,nz),ARENA]: fxs.append({'k':'fireflies','x':p_[0],'z':p_[1],'r':10})
for k in range(18):
    x,z=rng.uniform(10,150,2)
    if at(forest_floor,x,z)>.5 and terrain_ok(x,z): fxs.append({'k':'shaft','x':float(x),'z':float(z)})
for x in range(8,152,14): fxs.append({'k':'mist','x':float(x),'z':float(zr(x)),'r':8})
# ---------------- bloqueos de props -> rejilla ----------------
for b in blockers:
    if b[0]=='circ':
        _,x,z,r=b; walk[(FX-x)**2+(FZ-z)**2<r*r]=False
    elif b[0]=='box':
        _,x,z,hx,hz=b; walk[(np.abs(FX-x)<hx)&(np.abs(FZ-z)<hz)]=False
    else:
        _,x,z,rx_,rz_=b; walk[((FX-x)/rx_)**2+((FZ-z)/rz_)**2<1]=False
walk[(np.abs(FX-BR[0])<1.5)&(np.abs(FZ-BR[1])<6.8)]=True
# despejar spawn, POIs y caminos de bloqueos accidentales (árboles ya excluidos de caminos; este es sólo seguro)
EXIT=(E[0]+3.4,E[1]+3.4)
for (px,pz) in [E,REST1,ARENA,REST2,GLADE,S2,RUIN,cav_front,EXIT]:
    walk[(FX-px)**2+(FZ-pz)**2<1.2**2]=True
# ---------------- ficheros ----------------
H=bytearray(); 
def rle(grid):
    out=bytearray(); flat=grid.reshape(-1); i=0
    while i<len(flat):
        v=int(flat[i]); n=1
        while i+n<len(flat) and flat[i+n]==v and n<65535: n+=1
        out+=bytes([v])+n.to_bytes(2,'little'); i+=n
    return out
import struct
cg=np.where(walk,1,0).astype(np.uint8)
open(f'{OUT}/collision.bin','wb').write(struct.pack('<5f',0.0,0.0,CG,float(NC),float(NC))+bytes(rle(cg)))
lay={k:hexs(v) for k,v in LAYM.items()}
meta={'size':SIZE,'cell':CELL,'N':N,'tile':[TILE_W,TILE_H],'spawn':list(E),'exit':list(EXIT),'spawn_front':[E[0]-2.5,E[1]-2.5],'pois':{'entry':E,'rest1':REST1,'arena':ARENA,'bridge':list(BR),'ruins':RUIN,'cave':list(cav_front),'glade':GLADE,'rest2':REST2,'secret_east':S2,'nw_ruin':(nx,nz)}}
json.dump({'meta':meta,'layers':lay,'water':hexs(WM),'props':props,'deco':deco,'lights':lights,'fx':fxs,'interact':inter,'enemies':enemies,'paths':{k:[list(map(float,p)) for p in v[0][::4]] for k,v in PATHS.items()},'river':[[float(x),float(zr(x))] for x in range(-10,171,6)]},open(f'{OUT}/layout.json','w'))
# vista previa y comprobación de conectividad
lab,nl_=ndi.label(walk); sp=(int(E[1]/CG),int(E[0]/CG)); comp=lab[sp]
rep={}
for k,(x,z) in meta['pois'].items(): rep[k]=bool(lab[int(z/CG),int(x/CG)]==comp)
print('conectividad desde la entrada:',rep); print('props',len(props),'deco',len(deco),'enemigos',len(enemies),'caminable %.1f%%'%(100*walk.mean()),'alcanzable %.1f%%'%(100*(lab==comp).mean()))
json.dump({'reach':rep,'walkable_pct':float(100*walk.mean()),'reachable_pct':float(100*(lab==comp).mean())},open(f'{OUT}/nav_report.json','w'))
np.save(f'{OUT}/walk.npy',walk)
