# Genera el interior de la cueva (96x96 m): cámaras y túneles, lago subterráneo, sala de ruinas, arena rúnica, cristales.
# Mismo formato que mapgen.py (layout.json + collision.bin). uso: python3 cavegen.py ART_DIR RAW_DIR OUT_DIR
import sys, os, json, math
import numpy as np
from scipy import ndimage as ndi
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from common import *; import mapcommon as MC; import props_manifest as PM
ART,RAW,OUT=sys.argv[1:4]; os.makedirs(OUT,exist_ok=True)
MAN={j['id']:j for j in PM.J}; RM=json.load(open(f'{RAW}/render_meta.json'))
rng=np.random.RandomState(77); SIZE=96.0; N=int(SIZE/CELL); V=N+1
vx=np.arange(V)*CELL; VX,VZ=np.meshgrid(vx,vx)
N1,N2,N3,N4=[MC.fbm(V,s,i+11) for i,s in enumerate((12,7,16,4))]
# ---- cámaras (x,z,r) y túneles
CH={'entry':(48,15,9),'crystal':(74,38,12),'lake':(25,45,13),'hall':(44,72,13),'arena':(74,78,10),'nook':(87,58,5.5)}
TUN=[[(48,15),(55,25),(65,32),(74,38)],[(48,15),(40,26),(31,35),(25,45)],[(74,38),(81,50),(79,65),(74,78)],[(25,45),(28,58),(36,67),(44,72)],[(44,72),(56,78),(66,78)],[(74,38),(82,47),(87,58)]]
TUN=[MC.smooth(t,10,0.0,i) for i,t in enumerate(TUN)]
walk_v=np.zeros((V,V),bool); tun_v=np.zeros((V,V),bool)
for n,(x,z,r) in CH.items(): walk_v|=np.hypot(VX-x,VZ-z)<r*(.84+.34*N2)
for t in TUN:
    d=MC.dist_poly(VX,VZ,t); m=d<(2.0+(N4-.5)*1.4); tun_v|=m; walk_v|=m
border=np.minimum.reduce([VX,VZ,SIZE-VX,SIZE-VZ]); walk_v&=border>5
water_v=np.hypot(VX-23,VZ-47)<(5.6+1.4*(N2-.5)*2)
walk_v|=water_v
shore=ndi.binary_dilation(water_v,iterations=2)&~water_v&walk_v
hall=(np.abs(VX-44)<9+2*N2)&(np.abs(VZ-72)<8+2*N4)
stone=(hall|(np.hypot(VX-74,VZ-78)<6)|(np.hypot(VX-48,VZ-15)<4.6)|(np.hypot(VX-74,VZ-38)<4.2))&walk_v&~water_v
moss=(N3>.58)&walk_v&~stone&~water_v&~shore
layers={'dirt':np.ones((V,V),bool),'moss':moss,'sand':shore,'stone':stone,'rockg':~walk_v}
LAYM={k:MC.cellmask(v) for k,v in layers.items()}; WM=MC.cellmask(water_v)
# ---- rejilla fina
CG=.25; NC=int(SIZE/CG)
fine=lambda F:ndi.map_coordinates(F.astype(float),np.meshgrid(np.arange(NC)*CG/CELL+.5*CG/CELL,np.arange(NC)*CG/CELL+.5*CG/CELL)[::-1],order=1,mode='nearest')
walk=fine(walk_v)>.55; walk&=~(fine(water_v)>.45)
fx=(np.arange(NC)+.5)*CG; FX,FZ=np.meshgrid(fx,fx)
at=lambda F,x,z:float(ndi.map_coordinates(F.astype(float),[[z/CELL],[x/CELL]],order=1,mode='nearest')[0])
PL=MC.Props(MAN); put=PL.put; lights=[]; fxs=[]; inter=[]; enemies=[]; deco=[]
walkd=ndi.distance_transform_edt(~walk)*CG          # distancia a la zona transitable
def rock_sample(ids,dmin,dmax,rad,tries):
    n=0
    for _ in range(tries):
        x,z=rng.uniform(-30,SIZE+30,2); ix=int(np.clip(x/CG,0,NC-1)); iz=int(np.clip(z/CG,0,NC-1))
        inside=0<=x<SIZE and 0<=z<SIZE
        d=walkd[iz,ix] if inside else walkd[iz,ix]+ (0 if inside else max(abs(min(x,SIZE-x)),abs(min(z,SIZE-z))))
        if walk[iz,ix] or d<dmin or d>dmax or not PL.free_pt(x,z,rad): continue
        put(ids[rng.randint(len(ids))],x,z,rad,col=False); n+=1
    return n
# ---- estructuras
ex,ez,_=CH['entry']; DOOR=(ex,6.2)
put('cavearch',DOOR[0],DOOR[1],6.5,col=False)
lights.append({'k':'glow_cyan','x':DOOR[0],'z':DOOR[1]+1.5,'h':1.2,'s':5.5,'a':.6})
for dx in (-4.5,4.5): put('torch',ex+dx,ez-4,.4); lights.append({'k':'glow_warm','x':ex+dx,'z':ez-4,'h':1.3,'s':2.8,'a':.65}); fxs.append({'k':'flame','x':ex+dx,'z':ez-4,'h':1.25})
inter.append({'id':'salida','x':ex,'z':ez-5.4,'r':3.0,'label':'Salir de la cueva','text':'Regresas a la luz del bosque...','goto':1,'alt':'cave'})
put('debris0',ex+3,ez+3,.8,col=False); put('urn',ex-3.5,ez+2.5,.6)
# cámara de cristales
cx,cz,_=CH['crystal']
put('pedestal1',cx,cz,1.0); put('crystal3',cx,cz-.2,1.0,col=False); lights.append({'k':'glow_cyan','x':cx,'z':cz,'h':1.6,'s':7.0,'a':.7})
inter.append({'id':'altar','x':cx,'z':cz+1.8,'r':3.2,'label':'Altar de cristal','text':'El cristal resuena y te devuelve las fuerzas.','heal':1})
for k in range(9):
    a=2*math.pi*k/9+rng.rand()*.3; r=rng.uniform(5.0,8.5); x,z=cx+math.cos(a)*r,cz+math.sin(a)*r
    if walk[int(z/CG),int(x/CG)] and PL.free_pt(x,z,1.2):
        put('crystal%d'%(k%4),x,z,1.2); lights.append({'k':'glow_violet' if k%2 else 'glow_cyan','x':x,'z':z,'h':1.2,'s':3.2,'a':.6})
fxs.append({'k':'fireflies','x':cx,'z':cz,'r':9})
# lago
lx,lz=23,47
for k in range(14):
    a=2*math.pi*k/14+rng.rand()*.2; r=rng.uniform(5.8,7.3); x,z=lx+math.cos(a)*r,lz+math.sin(a)*r
    if walk[int(z/CG),int(x/CG)] and PL.free_pt(x,z,1.2): put(['reeds0','reeds1'][k%2],x,z,1.2,col=False)
for k in range(8):
    x,z=lx+rng.uniform(-4,4),lz+rng.uniform(-4,4)
    if at(water_v,x,z)>.9 and PL.free_pt(x,z,1.5): put(['lily0','lily1'][k%2],x,z,1.5,col=False)
for k,(dx,dz) in enumerate(((-9,-6),(9,-3),(4,10),(-6,8))): 
    x,z=lx+dx,lz+dz
    if walk[int(z/CG),int(x/CG)]: put('crystal%d'%k,x,z,1.1); lights.append({'k':'glow_cyan','x':x,'z':z,'h':1.1,'s':3.0,'a':.55})
fxs.append({'k':'mist','x':lx,'z':lz,'r':8})
# sala de ruinas
hx,hz,_=CH['hall']
for xx in (-8,-3,3,8):
    for zz in (-6,6): put(['col0','colb0','col1','colb1'][(xx+zz)%4],hx+xx,hz+zz,1.2)
put('obelisk1',hx,hz-1,2.4); deco.append(['rune_big',hx,hz-1]); lights.append({'k':'glow_cyan','x':hx,'z':hz-1,'h':2.4,'s':5.0,'a':.55})
inter.append({'id':'monolito','x':hx,'z':hz+1.6,'r':3.0,'label':'Monolito sumergido','text':'Bajo la roca, las runas siguen ardiendo: «Quien descienda hallará el eclipse».'})
put('arch1',hx,hz-10,2.4); put('wallb_x1',hx-9,hz-10.5,2.0); put('wallb_x2',hx+9,hz-10.5,2.0); put('statue_gothic',hx+9,hz+6,1.2); put('pedestal0',hx+9,hz+6,1.0,col=False)
for dx,dz in ((-6,3),(5,-3),(1,8)): put('debris%d'%rng.randint(2),hx+dx,hz+dz,.8,col=False)
for dx,dz in ((-10,0),(10,1)): put('lantern',hx+dx,hz+dz,.5); lights.append({'k':'glow_warm','x':hx+dx,'z':hz+dz,'h':1.7,'s':2.8,'a':.65})
put('stairs1',hx-5,hz+9,1.8,col=False)
# arena rúnica
ax_,az_,_=CH['arena']; deco.append(['rune_big',ax_,az_]); lights.append({'k':'glow_cyan','x':ax_,'z':az_,'h':.2,'s':6.5,'a':.45})
for k in range(7):
    a=2*math.pi*k/7+.4; put(['colb0','boulder0','col0','rock9_0'][k%4],ax_+math.cos(a)*8.6,az_+math.sin(a)*8.6,1.6)
# nicho secreto
nx_,nz_,_=CH['nook']
for k,(dx,dz) in enumerate(((-1.5,-1),(1.5,.5),(0,2))): put('crystal%d'%(k+1),nx_+dx,nz_+dz,1.0); lights.append({'k':'glow_violet','x':nx_+dx,'z':nz_+dz,'h':1.2,'s':3.2,'a':.65})
inter.append({'id':'reliquia','x':nx_,'z':nz_-1,'r':3.0,'label':'Reliquia olvidada','text':'Entre los cristales encuentras una reliquia antigua. (recompensa pendiente)','item':'reliquia'})
# suelo y paredes
for ids,n,r in ((['rock7_0','rock7_1','rock9_0','rockm0','boulder1'],40,2.0),):
    got=0
    for _ in range(600):
        if got>=n: break
        x,z=rng.uniform(6,SIZE-6,2)
        if not walk[int(z/CG),int(x/CG)] or walkd[int(z/CG),int(x/CG)]>0 or at(water_v,x,z)>.01: continue
        if not PL.free_pt(x,z,r): continue
        if min(math.hypot(x-c[0],z-c[1]) for c in [(DOOR[0],DOOR[1]+8)]+[(c[0],c[1]) for c in CH.values()])<3.0: continue
        put(ids[rng.randint(len(ids))],x,z,r); got+=1
for _ in range(120):
    x,z=rng.uniform(5,SIZE-5,2)
    if walk[int(z/CG),int(x/CG)] and at(water_v,x,z)<.01 and PL.free_pt(x,z,.8) and at(stone,x,z)<.2: put(['mush0','mush1','pebble0','pebble1','pebble2','pebble3'][rng.randint(6)],x,z,.8,col=False)
nw=rock_sample(['cliff0','cliff1','cliff2','cliffm0','cliffm1','cliffm2'],.3,6.0,1.7,60000)
nm=rock_sample(['mount0','mount1','mount2'],5.0,60.0,4.2,60000)
print('paredes',nw,'macizos',nm)
for k in range(24):    # cristales incrustados en las paredes
    for _ in range(40):
        x,z=rng.uniform(5,SIZE-5,2); ix=int(z/CG),int(x/CG)
        if not walk[ix] and .5<walkd[ix]<2.5 and PL.free_pt(x,z,1.0):
            put('crystal%d'%(k%4),x,z,1.0,col=False); lights.append({'k':'glow_violet' if k%2 else 'glow_cyan','x':x,'z':z,'h':1.1,'s':2.8,'a':.5}); break
for p_ in (CH['crystal'],CH['arena'],CH['hall'],CH['nook']): fxs.append({'k':'fireflies','x':p_[0],'z':p_[1],'r':8})
PL.carve(walk,FX,FZ)
free=ndi.binary_erosion(walk,iterations=3)      # suelo con holgura de 0,75 m
def snap(x,z):
    iz,ix=np.nonzero(free[max(0,int(z/CG)-20):int(z/CG)+21,max(0,int(x/CG)-20):int(x/CG)+21]); 
    if len(ix)==0: return x,z
    X=(ix+max(0,int(x/CG)-20)+.5)*CG; Z=(iz+max(0,int(z/CG)-20)+.5)*CG; k=np.argmin((X-x)**2+(Z-z)**2); return float(X[k]),float(Z[k])
for it in inter:
    if it['id']!='salida': it['x'],it['z']=snap(it['x'],it['z'])
# enemigos
for (px,pz),n in (((74,38),3),((25,45),3),((44,72),3),((74,78),4),((48,32),1),((80,62),1)):
    for k in range(n):
        for _ in range(30):
            a=rng.uniform(0,6.283); r=rng.uniform(3,7); x,z=px+math.cos(a)*r,pz+math.sin(a)*r
            if free[int(z/CG),int(x/CG)]: enemies.append([round(x,2),round(z,2)]); break
SP=(ex,ez+1.0)
for (px,pz) in [SP,(DOOR[0],DOOR[1]+3.2)]+[(c[0],c[1]) for c in CH.values()]: walk[(FX-px)**2+(FZ-pz)**2<1.2**2]=True
MC.write_collision(f'{OUT}/cave_collision.bin',walk,CG)
meta={'size':SIZE,'cell':CELL,'N':N,'spawn_front':list(SP),'door':list(DOOR),'pois':{k:([14.0,47.0] if k=='lake' else [c[0],c[1]]) for k,c in CH.items()},
 'order':['dirt','moss','sand','stone','rockg'],'mood':{'mod':[0.52,0.6,0.82],'leaves':False,'fog':[0.35,0.5,0.65,0.2],'clear':[0.02,0.025,0.04]}}
json.dump({'meta':meta,'layers':{k:MC.hexs(v) for k,v in LAYM.items()},'water':MC.hexs(WM),'props':PL.props,'deco':deco,'lights':lights,'fx':fxs,'interact':inter,'enemies':enemies},open(f'{OUT}/cave_layout.json','w'))
lab,_=ndi.label(walk); comp=lab[int(SP[1]/CG),int(SP[0]/CG)]
rep={k:bool(lab[int(p[1]/CG),int(p[0]/CG)]==comp) for k,p in meta['pois'].items()}
print('conectividad:',rep,'props',len(PL.props),'enemigos',len(enemies),'transitable %.1f%%'%(100*walk.mean()))
