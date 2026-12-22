# Genera la Zona 01 «Plaza del Eclipse · corrupción alienígena» (160x160 m): suelo de ceniza y biomasa, río y lago de icor tóxico con un puente,
# plaza del Eclipse, puesto avanzado humano, campamento científico, templo hundido, campo de agujas, boca del nido, cráter de impacto.
# Mismo formato que mapgen.py (layout.json + collision.bin); los nombres de los puntos de interés coinciden con los de la zona 2 para que
# las misiones (MissionDefs) funcionen igual en ambas zonas.
# uso: python3 mapgen_z1.py ZONA1_DIR(Environment/props_atlas.json) OUT_DIR
import sys, os, json, math
import numpy as np
from scipy import ndimage as ndi
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from common import *; import mapcommon as MC; import props_manifest as PM; import alien_jobs as AJ
Z1,OUT=sys.argv[1:3]; os.makedirs(OUT,exist_ok=True)
A=json.load(open(f'{Z1}/Environment/props_atlas.json'))['sprites']; MAN={j['id']:j for j in PM.J+AJ.J}
rng=np.random.RandomState(1101); SIZE=160.0; N=int(SIZE/CELL); V=N+1
vx=np.arange(V)*CELL; VX,VZ=np.meshgrid(vx,vx)
fbm=lambda scale,seed,oct=3: MC.fbm(V,scale,seed,oct)
N1=fbm(14,11); N2=fbm(8,12); N3=fbm(18,13); N4=fbm(5,14)
dist_poly,smooth=MC.dist_poly,MC.smooth
# ---------------- puntos de interés (m) ----------------
E=(136,140); REST1=(114,116); ARENA=(90,94); RUIN=(44,34); CAVE=(112,22); GLADE=(26,104); REST2=(56,120); S2=(146,84); NW=(22,22)
LAKE=(130,56,8.5)
def zr(x): return 62+7*np.sin(x/19+.4)+1.4*np.sin(x/7.5+1.3)
BR=(70,float(zr(70)))
# ---------------- caminos ----------------
PATHS={'main':(smooth([E,(128,132),(120,122),REST1,(104,106),ARENA,(80,82),(BR[0]+1,BR[1]+8),(BR[0],BR[1]-8),(62,48),RUIN],seed=1),2.2),
 'west':(smooth([(84,100),(72,110),REST2,(44,112),(34,108),GLADE],seed=2),1.8),
 'east':(smooth([(100,96),(118,92),(134,88),S2],seed=3),1.8),
 'north':(smooth([S2,(148,70),(146,50),(138,36),(124,26),(CAVE[0]+2,CAVE[1]+7)],seed=4),1.7),
 'hive':(smooth([(66,50),(80,42),(96,34),(CAVE[0]-2,CAVE[1]+8)],seed=5),1.6),
 'nw':(smooth([RUIN,(34,28),NW],seed=6),1.6)}
# ---------------- campos por vértice ----------------
river=(np.abs(VZ-zr(VX))<(2.8+1.4*(N4-.5)))&(VX<LAKE[0]-2)
lake=np.hypot(VX-LAKE[0],VZ-LAKE[1])<LAKE[2]*(.85+.3*N2)
pools=np.zeros((V,V),bool)
for cx,cz,r in [(GLADE[0]-3,GLADE[1]-6,4.5),(GLADE[0]+7,GLADE[1]+3,3.0),(GLADE[0]-8,GLADE[1]+6,2.6),(S2[0]-2,S2[1]+9,2.4)]: pools|=np.hypot(VX-cx,VZ-cz)<r*(.85+.3*N1)
water=river|lake|pools
pathd=np.full((V,V),1e9); pathmask=np.zeros((V,V),bool)
for k,(pts,hw) in PATHS.items():
    d=dist_poly(VX,VZ,pts); pm=d<(hw+(N4-.5)*1.1); pathmask|=pm; pathd=np.minimum(pathd,d)
pathmask&=~water
border=np.minimum.reduce([VX,VZ,SIZE-VX,SIZE-VZ]); rockband=border<(8.5+7*(N1-.5)*2+1.5)
massifs=[(16,138,6.5),(152,116,5),(84,16,5.5),(30,70,5)]; massif=np.zeros((V,V),bool)
for cx,cz,r in massifs: massif|=np.hypot(VX-cx,VZ-cz)<r*(.85+.3*N2)
def box(cx,cz,hx,hz,n=1.0): return (np.abs(VX-cx)<hx+n*(N2-.5)*3)&(np.abs(VZ-cz)<hz+n*(N4-.5)*3)
stone=np.zeros((V,V),bool)
stone|=np.hypot(VX-ARENA[0],VZ-ARENA[1])<11.5; stone|=box(E[0],E[1],4.5,4.5,.4); stone|=box(*RUIN,12,9); stone|=np.hypot(VX-REST1[0],VZ-REST1[1])<4.5
stone|=np.hypot(VX-REST2[0],VZ-REST2[1])<4.0; stone|=np.hypot(VX-NW[0],VZ-NW[1])<4.0
stone&=~water
shore=ndi.binary_dilation(water,iterations=2)&~water
rockg=(rockband|massif)&~water; pathmask&=~rockg
sand=shore&~rockg; stone&=~rockg
hive=np.zeros((V,V),bool)   # biomasa densa alrededor de los focos de la colmena
for cx,cz,r in [(CAVE[0],CAVE[1]+3,17),(S2[0],S2[1],12),(NW[0],NW[1],13),(RUIN[0],RUIN[1],10),(GLADE[0],GLADE[1],9)]: hive|=np.hypot(VX-cx,VZ-cz)<r*(.75+.5*N3)
clear=np.zeros((V,V),bool)
for cx,cz,r in [(E[0],E[1],11),(ARENA[0],ARENA[1],15),(REST1[0],REST1[1],8),(RUIN[0],RUIN[1],17),(CAVE[0],CAVE[1]+8,10),(GLADE[0],GLADE[1],11),(REST2[0],REST2[1],8),(S2[0],S2[1],10),(NW[0],NW[1],8),(BR[0],BR[1]-10,6),(BR[0],BR[1]+10,6)]:
    clear|=np.hypot(VX-cx,VZ-cz)<r
clear|=pathd<3.4
forest_floor=((N1>.52)|hive)&~stone&~pathmask&~water&~rockg&~sand          # «forest» = moho de corrupción (violeta oscuro)
moss=(((N3>.64)|(hive&(N4>.45)))|(ndi.binary_dilation(water,iterations=4)&(N2>.5)))&~stone&~pathmask&~water&~rockg&~sand   # «moss» = biomasa magenta
layers={'forest':forest_floor,'moss':moss,'rockg':rockg,'sand':sand,'dirt':pathmask,'stone':stone}
LAYM={k:MC.cellmask(v) for k,v in layers.items()}; WM=MC.cellmask(water)
# ---------------- colisión (rejilla 0.25 m) ----------------
CG=.25; NC=int(SIZE/CG)
fine=lambda Vb: ndi.map_coordinates(Vb.astype(float),np.meshgrid(np.arange(NC)*CG/CELL+.5*CG/CELL,np.arange(NC)*CG/CELL+.5*CG/CELL)[::-1],order=1,mode='nearest')
walk=np.ones((NC,NC),bool); walk&=~(fine(water)>.45); walk&=~(fine(rockg)>.45)
fx=(np.arange(NC)+.5)*CG; FX,FZ=np.meshgrid(fx,fx)
bridge=(np.abs(FX-BR[0])<1.5)&(np.abs(FZ-BR[1])<6.8); walk|=bridge
# ---------------- props ----------------
PL=MC.Props(MAN); props,blockers=PL.props,PL.blockers; free_pt,reserve,put=PL.free_pt,PL.reserve,PL.put
deco=[]; lights=[]; fxs=[]; inter=[]; enemies=[]
def terrain_ok(x,z):
    i=min(NC-1,max(0,int(x/CG))); j=min(NC-1,max(0,int(z/CG))); return 0<=x<SIZE and 0<=z<SIZE and walk[j,i]
def at(F,x,z): return float(ndi.map_coordinates(F.astype(float),[[z/CELL],[x/CELL]],order=1,mode='nearest')[0])
def inmap(x,z): return 0<=x<SIZE and 0<=z<SIZE
def nopath(x,z,m=2.6): return at(pathd,x,z)>m
def sample(ids,n,cond,rad,tries=60,col=True):
    got=0
    for _ in range(n*tries):
        if got>=n: break
        x,z=rng.uniform(-3,SIZE+3,2)
        if not cond(x,z): continue
        pid=ids[rng.randint(len(ids))]
        if not free_pt(x,z,rad): continue
        put(pid,x,z,rad,col); got+=1
    return got
def glow(k,x,z,h=1.5,s=3.0,a=.55): lights.append({'k':k,'x':float(x),'z':float(z),'h':h,'s':s,'a':a})
# --- zona de aterrizaje (entrada)
ex,ez=E; put('crashpod',ex-7,ez-3,2.4); put('antenna',ex+5,ez-6,1.2); glow('glow_warm',ex+5,ez-6,4.8,2.2,.6)
for dx,dz in ((-4,4),(4,-1)): put('lantern',ex+dx,ez+dz,.5); glow('glow_warm',ex+dx,ez+dz,1.7,2.4,.6)
put('barricade0',ex-1,ez-8,1.8); put('debris0',ex+2,ez+3,.7,col=False); deco.append(['rune_small',ex,ez])
inter.append({'id':'pod','x':ex-4.5,'z':ez-1,'r':3.0,'label':'Cápsula de escape','text':'Registro de a bordo: «La corrupción avanza desde el nido del norte. La Plaza del Eclipse ha caído.»'})
# --- puesto avanzado humano (rest1)
rx,rz=REST1; put('barricade0',rx-3,rz-5,1.8); put('barricade1',rx+5,rz-1,1.8); put('barricade0',rx+1,rz+5,1.8); put('antenna',rx-5,rz+2,1.2); glow('glow_warm',rx-5,rz+2,4.8,2.2,.6)
put('torch',rx+1,rz-1.5,.4); fxs.append({'k':'flame','x':rx+1,'z':rz-1.5,'h':1.25}); glow('glow_warm',rx+1,rz-1.5,1.3,5.5,.7); put('urn',rx-2,rz+2.5,.6)
inter.append({'id':'camp1','x':rx,'z':rz,'r':3.2,'label':'Puesto avanzado','text':'Botiquines de campaña intactos. Recuperas fuerzas.','heal':1})
# --- plaza del Eclipse (arena)
ax_,az_=ARENA; put('obelisk1',ax_,az_,3.0); deco.append(['rune_big',ax_,az_]); glow('glow_cyan',ax_,az_,.3,7.0,.45); glow('glow_violet',ax_,az_,2.5,4.0,.5)
inter.append({'id':'obelisk','x':ax_,'z':az_+2.8,'r':2.8,'label':'Monolito del Eclipse','text':'Venas de la colmena perforan la piedra. Las runas parpadean: «La sombra se alimenta de la luz.»'})
for k in range(10):
    a=2*math.pi*k/10+.15; r=10.2; pid=['col0','colb0','col1','colb1','colb2'][k%5]
    put(pid if k%3 else ['spire1','tendril0','spire3'][k%3],ax_+math.cos(a)*r,az_+math.sin(a)*r,1.4)
for dx,dz in ((-6,4),(6,-4),(4,6)): put('pods%d'%rng.randint(3),ax_+dx,az_+dz,1.2)
for dx,dz in ((-5,-6),(7,3)): put('debris%d'%rng.randint(2),ax_+dx,az_+dz,.8,col=False)
# --- campamento científico (rest2)
cx_,cz_=REST2; put('crashpod1',cx_-6,cz_+2,2.6); put('barricade1',cx_+4,cz_-2,1.8); put('antenna',cx_+2,cz_+5,1.2); put('lantern',cx_-1,cz_-3,.5); glow('glow_warm',cx_-1,cz_-3,1.7,2.6,.6)
inter.append({'id':'camp2','x':cx_,'z':cz_,'r':3.2,'label':'Campamento científico','text':'Un laboratorio de campo abandonado. Te curas con su equipo médico.','heal':1})
# --- templo hundido (ruins)
rx,rz=RUIN
for k,xx in enumerate(range(-10,11,4)):
    for sz in (-7,7):
        if rng.rand()<.22: continue
        put(['col0','colb0','col1','colb1','colb2'][(k+(sz>0)*2)%5],rx+xx+rng.uniform(-.25,.25),rz+sz,1.1)
for xx in range(-10,11,4): put(['wallb_x0','wallb_x1','wallb_x2','wall_x'][(xx//4)%4],rx+xx+2,rz-10,2.0)
for zz in range(-6,7,4): put(['wallb_z0','wallb_z1','wallb_z2'][(zz//4)%3],rx-12.5,rz+zz+2,2.0)
put('archb',rx+10,rz+9,2.4); put('pedestal0',rx-5,rz+2,1.0); put('statue_gothic',rx-5,rz+2,1.2,col=False); put('obelisk0',rx+5,rz-3,1.0)
for dx,dz in ((-2,-3),(3,3),(7,-6),(-8,5)): put('tendril%d'%rng.randint(3),rx+dx,rz+dz,1.0)
put('node0',rx-2,rz-4.5,1.8); glow('glow_violet',rx-2,rz-4.5,1.5,4.5,.6); deco.append(['rune_big',rx-4,rz+5])
# --- campo de agujas (nw_ruin)
nx,nz=NW; put('node1',nx+3,nz-3.5,1.8); glow('glow_violet',nx+3,nz-3.5,1.5,4.5,.6)
for k in range(7): a=2*math.pi*k/7; put('spire%d'%(k%4),nx+math.cos(a)*6.5,nz+math.sin(a)*6.5,1.3); glow('glow_violet',nx+math.cos(a)*6.5,nz+math.sin(a)*6.5,3.0,1.8,.35)
# --- boca del nido (cave)
cvx,cvz=CAVE; put('hivegate',cvx,cvz,5.0,col=False)
for xx in range(-9,10): walk[(np.abs(FX-(cvx+xx*.5))<1)&(FZ<cvz+1.2)&(FZ>cvz-8)&(np.abs(FX-cvx)<8.5)]=False
front=(cvx+1.5,cvz+6.5); inter.append({'id':'nido','x':front[0],'z':front[1],'r':3.0,'label':'Boca del nido','text':'Un muro de carne palpitante sella el túnel. Hará falta algo más que un arma para entrar.'})
for dx,dz in ((-8,4),(8,5),(-5,9),(6,10)): put('pods%d'%rng.randint(3),cvx+dx,cvz+dz,1.2)
for dx,dz in ((-12,2),(12,3)): put('spire%d'%rng.randint(4),cvx+dx,cvz+dz,1.3)
glow('glow_violet',cvx,cvz+2,1.5,6.0,.6); glow('glow_violet',front[0],front[1],.5,4.0,.45)
# --- cráter de impacto (secret_east)
sx_,sz_=S2; deco.append(['rune_big',sx_,sz_]); glow('glow_violet',sx_,sz_,.4,6.0,.5)
for k in range(8): a=2*math.pi*k/8+.3; put(['mound0','spire0','mound2','spire2'][k%4],sx_+math.cos(a)*9.5,sz_+math.sin(a)*9.5,1.6)
# --- charcas tóxicas (glade)
gx,gz=GLADE
for dx,dz in ((-6,0),(5,-5),(0,7),(-10,-4)): put('fungus%d'%rng.randint(3),gx+dx,gz+dz,.9)
for dx,dz in ((4,4),(-4,-10)): put('pods%d'%rng.randint(3),gx+dx,gz+dz,1.2)
for k in range(4): glow('glow_cyan',gx-3+k*3,gz-6+k*3,.4,3.5,.35)
inter.append({'id':'muestra','x':gx+2,'z':gz,'r':3.0,'label':'Charca de icor','text':'El icor burbujea y brilla. Los sensores registran mutaciones activas.'})
# --- puente
put('bridge_z',BR[0],BR[1],4.0,col=False)
for sx2,sz2 in ((-1.8,-5.2),(1.8,5.2)): put('lantern',BR[0]+sx2,BR[1]+sz2,.4); glow('glow_warm',BR[0]+sx2,BR[1]+sz2,1.7,2.2,.55)
# --- acantilados y montañas del borde
for _ in range(900):
    x,z=rng.uniform(-46,SIZE+46,2); d=min(x,z,SIZE-x,SIZE-z)
    if d>5 and not (-46<d<6): continue
    if d>6.5 or (inmap(x,z) and at(rockg,x,z)<.5):
        if d>-40: continue
    if not free_pt(x,z,3.4): continue
    put(rng.choice(['cliff0','cliff1','cliff2','cliffm0','cliffm1','cliffm2'] if d>-2 else ['mount0','mount1','mount2'] if d<-14 else ['cliff2','cliffm2','mount0']),x,z,3.4,col=False)
for cx,cz,r in massifs:
    for k in range(int(r*1.4)):
        a=rng.uniform(0,6.283); rr=rng.uniform(0,r*.7); put(rng.choice(['cliff0','cliff1','cliffm0','cliffm1','boulder0','boulder1']),cx+math.cos(a)*rr,cz+math.sin(a)*rr,2.2,col=False)
# ---- vegetación marchita y crecimientos de la colmena
def base_ok(x,z,pm=3.6): return inmap(x,z) and terrain_ok(x,z) and nopath(x,z,pm) and at(clear,x,z)<.3 and at(water,x,z)<.01 and at(rockg,x,z)<.05 and at(sand,x,z)<.1
def tree_cond(x,z):
    if not inmap(x,z): return rng.rand()<.4 and min(x,z,SIZE-x,SIZE-z)>-30
    return base_ok(x,z) and rng.rand()<(.25+.5*at(N1,x,z))*(.6 if at(hive.astype(float),x,z)>.5 else 1.0)
ntr=0
for _ in range(10): ntr+=sample([f'tree_a{i}' for i in range(5)]+[f'tree_w{i}' for i in range(4)],60,tree_cond,2.6+rng.rand(),tries=40)
nsp=sample([f'spire{i}' for i in range(4)],80,lambda x,z:base_ok(x,z,3.0) and rng.rand()<.25+.75*at(hive.astype(float),x,z),2.4)
sample([f'tendril{i}' for i in range(3)],90,lambda x,z:base_ok(x,z,2.4) and rng.rand()<.3+.7*at(forest_floor.astype(float),x,z),1.8)
sample([f'pods{i}' for i in range(3)],40,lambda x,z:base_ok(x,z,2.4) and at(hive.astype(float),x,z)>.4,2.0)
sample([f'mound{i}' for i in range(3)],24,lambda x,z:base_ok(x,z,3.0) and at(moss,x,z)>.3,3.0)
sample(['rock7_0','rock7_1','rock7_2','rock9_0','rock9_1','rock9_2','rockm0','rockm1','boulder0'],70,lambda x,z:base_ok(x,z,1.8) and rng.rand()<.7,2.4)
sample(['bush0','bush1','bush2'],110,lambda x,z:base_ok(x,z,1.8) and rng.rand()<.5,1.6)
sample(['stump0','stump1','log0','log1'],30,lambda x,z:base_ok(x,z,2.2),2.3)
def small(ids,n,cond,rad):
    got=0
    for _ in range(n*20):
        if got>=n: break
        x,z=rng.uniform(0,SIZE,2)
        if not cond(x,z) or not free_pt(x,z,rad*.5): continue
        props.append([ids[rng.randint(len(ids))],round(x,2),round(z,2)]); reserve(x,z,rad*.5); got+=1
okg=lambda x,z:terrain_ok(x,z) and at(water,x,z)<.01 and at(rockg,x,z)<.05 and at(stone,x,z)<.2
small(['fungus0','fungus1','fungus2'],110,lambda x,z:okg(x,z) and nopath(x,z,1.4) and (at(moss,x,z)>.3 or at(hive.astype(float),x,z)>.4),1.2)
small(['dry0','dry1','dry2'],360,lambda x,z:okg(x,z) and at(pathmask,x,z)<.3,.8)
small(['tuft0','tuft1','tuft2','tuft3'],220,lambda x,z:okg(x,z) and at(pathmask,x,z)<.3 and at(forest_floor,x,z)<.5,.8)
small(['fern0','fern1','fern2','fern3'],120,lambda x,z:okg(x,z) and nopath(x,z,1.2),1.0)
small(['pebble0','pebble1','pebble2','pebble3'],180,lambda x,z:terrain_ok(x,z) and (at(pathmask,x,z)>.4 or at(sand,x,z)>.4),.7)
small(['debris0','debris1'],18,lambda x,z:terrain_ok(x,z) and at(stone,x,z)>.4,1.5)
small(['mush0','mush1'],40,lambda x,z:okg(x,z) and at(forest_floor,x,z)>.5,1.2)
print('árboles',ntr,'agujas',nsp)
# ---------------- enemigos (despliegue libre) ----------------
for r_,cnt in ((ARENA,4),(RUIN,3),((CAVE[0],CAVE[1]+10),3),((BR[0],BR[1]+9),1),(GLADE,2),(S2,2),(REST2,1),(NW,2)):
    for k in range(cnt):
        a=2*math.pi*k/cnt+rng.rand(); rr=rng.uniform(2.5,5.5); enemies.append([round(r_[0]+math.cos(a)*rr,2),round(r_[1]+math.sin(a)*rr,2)])
# ---------------- ambiente ----------------
for p_ in [GLADE,S2,RUIN,CAVE,NW,ARENA]: fxs.append({'k':'fireflies','x':float(p_[0]),'z':float(p_[1]),'r':10})
for x in range(8,124,14): fxs.append({'k':'mist','x':float(x),'z':float(zr(x)),'r':8})
fxs.append({'k':'mist','x':float(LAKE[0]),'z':float(LAKE[1]),'r':8})
# ---------------- bloqueos -> rejilla, despejar POIs ----------------
PL.carve(walk,FX,FZ); walk|=bridge
EXIT=(E[0]+3.4,E[1]+3.4)
for (px,pz) in [E,REST1,ARENA,REST2,GLADE,S2,RUIN,front,NW,EXIT]: walk[(FX-px)**2+(FZ-pz)**2<1.4**2]=True
MC.write_collision(f'{OUT}/collision.bin',walk,CG)
lab,_=ndi.label(walk); comp=lab[int(E[1]/CG),int(E[0]/CG)]
enemies=[e for e in enemies if 0<=e[0]<SIZE and 0<=e[1]<SIZE and lab[int(e[1]/CG),int(e[0]/CG)]==comp]   # sólo puntos alcanzables
meta={'size':SIZE,'cell':CELL,'N':N,'tile':[TILE_W,TILE_H],'spawn':list(E),'exit':list(EXIT),'spawn_front':[E[0]-2.5,E[1]-2.5],
 'pois':{'entry':list(E),'rest1':list(REST1),'arena':list(ARENA),'bridge':list(BR),'ruins':list(RUIN),'cave':list(front),'glade':list(GLADE),'rest2':list(REST2),'secret_east':list(S2),'nw_ruin':list(NW)},
 'mood':{'clear':[.045,.02,.06],'mod':[.86,.8,.98],'fog':[.5,.24,.58,.26],'leaves':True,'spores':[.95,.45,1.0]}}
json.dump({'meta':meta,'layers':{k:MC.hexs(v) for k,v in LAYM.items()},'water':MC.hexs(WM),'props':props,'deco':deco,'lights':lights,'fx':fxs,'interact':inter,'enemies':enemies,
 'paths':{k:[list(map(float,p)) for p in v[0][::4]] for k,v in PATHS.items()},'river':[[float(x),float(zr(x))] for x in range(0,128,4)]},open(f'{OUT}/layout.json','w'))
rep={k:bool(lab[int(z/CG),int(x/CG)]==comp) for k,(x,z) in meta['pois'].items()}
for i,(x,z) in enumerate(enemies): rep['enemy%d'%i]=bool(lab[min(NC-1,int(z/CG)),min(NC-1,int(x/CG))]==comp)
print('conectividad:',{k:v for k,v in rep.items() if not v} or 'todo alcanzable'); print('props',len(props),'caminable %.1f%%'%(100*walk.mean()),'alcanzable %.1f%%'%(100*(lab==comp).mean()))
json.dump({'reach':rep,'walkable_pct':float(100*walk.mean()),'reachable_pct':float(100*(lab==comp).mean())},open(f'{OUT}/nav_report.json','w'))
