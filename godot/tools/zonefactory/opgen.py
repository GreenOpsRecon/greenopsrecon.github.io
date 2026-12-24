# Un mapa PROPIO por operación y por luna (d1-d18, estilo `moon`: superficie abierta al espacio + cámaras interiores, ver moon_specs.py). Mismo formato que mapgen.py: layout JSON + colisión ShipGrid.
# Reutiliza las baldosas y props de la zona 1 o 2 + el atlas común assets/objs, recoloreados por TEMA (meta.theme, ver world_sprite.gdshader).
# Planetas 3-6 (zone 2-5): decorados y ambientaciones en KITS (planet_kits.py), estilos `sea` (islas en líquido), `void` (islas flotantes), `ice` (hielo transitable).
# uso: python3 opgen.py [id,id,...] [--prev DIR]   -> zones/ops/<id>.{json,bin} + index.json
import sys, os, json, math, re
import numpy as np
from scipy import ndimage as ndi
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE); ROOT=os.path.abspath(f'{HERE}/../..'); OUT=f'{ROOT}/zones/ops'
import mapcommon as MC, props_manifest as PM
from opspecs import SPECS, THEMES
from planet_kits import KITS, dress as pdress
import moon_specs as MS
CELL=2.0; CG=.25; ISO_S=44.0; C=math.sqrt(.5); T=0.5106251612; PPM=60.33
ZDIR=['Zone_01_Corruption','Zone_02_Forest','Zone_03_Sahir','Zone_04_Nivara','Zone_05_Pyraxis','Zone_06_Aetheris','Zone_07_Moons']; MOON=6; rd=lambda p:json.load(open(p))['sprites']
OBJ=rd(f'{ROOT}/assets/objs/objs.json'); ATL=[dict(rd(f'{ROOT}/zones/{z}/Environment/props_atlas.json'),**OBJ) for z in ZDIR if os.path.exists(f'{ROOT}/zones/{z}/Environment/props_atlas.json')]
DEFS=open(f'{ROOT}/scripts/missions/mission_defs.gd').read()+open(f'{ROOT}/scripts/missions/planet_ops.gd').read()
def spots_of(oid):
    """posiciones con desplazamiento usadas por las etapas de la operación (se reservan libres de obstáculos)"""
    m=re.search(r'\{"id": "%s",(.*?)(?=\n\t\{"id"|\n\]\n)'%oid,DEFS,re.S); return re.findall(r'"([a-z_0-9]+):(-?\d+),(-?\d+)"',m.group(1)) if m else ([('heart','0','9'),('sup','-6','1'),('sup','6','-2'),('sup','0','7')] if oid[0]=='d' else [])
class Gen:
    def __init__(s,oid,sp):
        s.oid,s.sp=oid,sp; s.rng=np.random.RandomState(sp['seed']); s.M=float(sp['size']); s.zone=sp['zone']; s.cave=sp.get('cave',False); s.A=ATL[s.zone]; s.K=KITS.get(s.zone); s.sty=sp.get('style',''); s.moon=s.sty=='moon'
        if s.moon: s.A=ATL[MOON]; s.K=MS.kit(sp['fam'])
        s.under=[]; s.brg=[]
        MAN={j['id']:dict(j) for j in PM.J}
        for k,v in s.A.items():
            if not k.endswith('_sh'): MAN.setdefault(k,{})['col']=v.get('col')
        s.PL=MC.Props(MAN); s.lights=[]; s.fx=[]; s.deco=[]; s.nodes=[]; s.enemies=[]; s.pois=sp['pois']; s.keep=[]
        s.N=int(s.M/CELL); s.V=s.N+1; v=np.arange(s.V)*CELL; s.VX,s.VZ=np.meshgrid(v,v)
        s.n=[MC.fbm(s.V,k,sp['seed']+i) for i,k in enumerate((12,7,18,4))]
        s.NC=int(s.M/CG); f=(np.arange(s.NC)+.5)*CG; s.FX,s.FZ=np.meshgrid(f,f)
    def fine(s,F): q=s.FX[0]/CELL; return ndi.map_coordinates(F.astype(float),np.meshgrid(q,q)[::-1],order=1,mode='nearest')
    def at(s,F,x,z): i=int(np.clip(x/CG,0,s.NC-1)); j=int(np.clip(z/CG,0,s.NC-1)); return F[j,i]
    # ------------------------------------------------ terreno
    def terrain(s):
        sp=s.sp; d=np.full((s.V,s.V),1e9); s.linkd=np.full((s.V,s.V),1e9); s.lines=[]
        dO=np.full((s.V,s.V),1e9); op=sp.get('opn',[])   # dO: distancia a la parte al aire libre (lunas)
        for n,(x,z,r,k) in s.pois.items():
            q=np.hypot(s.VX-x,s.VZ-z)-r*(.90+.24*(s.n[1]-.3)); d=np.minimum(d,q); dO=np.minimum(dO,q) if n in op else dO
        for lk in sp['links']:
            a,b,w=lk[0],lk[1],lk[2]; mid=lk[3] if len(lk)>3 else []; p=lambda q:s.pois[q][:2]
            if isinstance(mid,str):   # puente centrado entre los bordes de los dos puntos: gira a su eje antes de cruzar
                (x0,z0,r0),(x1,z1,r1)=s.pois[a][:3],s.pois[b][:3]; L=math.hypot(x1-x0,z1-z0); q=(r0+(L-r0-r1)/2)/L; mx,mz=round(x0+(x1-x0)*q),round(z0+(z1-z0)*q); e=(1 if (x1>x0 if mid=='x' else z1>z0) else -1); s.brg.append((mx,mz,mid)); mid=[(mx-e*9,mz),(mx,mz),(mx+e*9,mz)] if mid=='x' else [(mx,mz-e*9),(mx,mz),(mx,mz+e*9)]
            if len(mid)==0:   # curva suave automática
                (x0,z0),(x1,z1)=p(a),p(b); L=math.hypot(x1-x0,z1-z0); o=s.rng.uniform(-.13,.13)*L; mid=[((x0+x1)/2+(z1-z0)/L*o,(z0+z1)/2-(x1-x0)/L*o)]
            P=MC.smooth([p(a)]+list(mid)+[p(b)],12); s.lines.append((a,b,w,P)); q=MC.dist_poly(s.VX,s.VZ,P); s.linkd=np.minimum(s.linkd,q); q=q-w*(.92+.3*(s.n[3]-.5)); d=np.minimum(d,q); dO=np.minimum(dO,q) if a in op and b in op else dO
        s.water=np.zeros((s.V,s.V),bool); s.bridges=list(sp.get('bridges',[]))+s.brg
        for x,z,o in s.brg: q=(np.abs(s.VX-x),np.abs(s.VZ-z)); q=q if o=='x' else q[::-1]; d=np.where((q[0]<5.4)&(q[1]<7.5),9.0,d)   # hueco bajo el puente
        for poly,w in sp.get('rivers',[]): s.water|=MC.dist_poly(s.VX,s.VZ,MC.smooth(poly,10))<w+1.4*(s.n[3]-.5)
        for x,z,r in sp.get('ponds',[]): s.water|=np.hypot(s.VX-x,s.VZ-z)<r*(.8+.4*s.n[1])
        wild=0.0 if s.cave else sp.get('wild',7.0); edge=np.minimum.reduce([s.VX,s.VZ,s.M-s.VX,s.M-s.VZ]); s.dO=d
        s.walkv=(d<wild*(.6+.8*s.n[0]))&(edge>4)
        for x,z,o in s.brg: q=(np.abs(s.VX-x),np.abs(s.VZ-z)); q=q if o=='x' else q[::-1]; s.walkv&=~((q[0]<4.4)&(q[1]<6.5)&(d>0))
        if s.sty=='sea': s.water|=~s.walkv
        if s.moon: s.moon_land(d,dO)
        s.rock=~s.walkv&~s.water; s.core=(d<0)
        shore=ndi.binary_dilation(s.water,iterations=1)&~s.water&~s.rock; stone=np.zeros_like(s.water)
        for n,(x,z,r,k) in s.pois.items():
            f={'plaza':.72,'temple':.75,'bunker':.8,'landing':.55,'fort':.6,'lab':.72,'outpost':.5,'throne':.45,'prison':.7,'crypt':.8,'forge':.7,'camp':.3}.get(k,0)
            if f: stone|=np.hypot(s.VX-x,s.VZ-z)<r*f+1.6*(s.n[3]-.5)
        stone&=~s.water&~s.rock; path=(s.linkd<sp.get('road',2.0)+(s.n[3]-.5))&~s.water&~s.rock&~stone
        moss=((s.n[2]>.56)|(ndi.binary_dilation(stone,iterations=2)&(s.n[1]>.5)))&~stone&~path&~s.water&~s.rock&~shore; forest=(s.n[0]>.5)&(d>-1.5)&~stone&~path&~s.water&~s.rock&~shore&~moss
        dirt=path; order=['forest','moss','rockg','sand','dirt','stone']
        s.lay={'dirt':dirt,'moss':moss,'sand':shore,'stone':stone,'rockg':s.rock,'forest':forest}; s.order=order
        if s.moon: s.moon_ground(d)
        elif s.zone>=2:
            for x,z,q in sp.get('ice',[]): ic=(np.hypot(s.VX-x,s.VZ-z)<q*(.84+.32*s.n[1]))&~s.water&~s.rock&~stone; s.lay['moss']=s.lay['moss']|ic; s.lay['forest']&=~ic; s.lay['dirt']&=~ic; s.lay['sand']&=~ic   # lago helado transitable
            if s.sty=='void':   # islas flotantes: la capa rockg es el césped de la isla, sin base ni roca
                land=s.walkv&~s.water; inn=ndi.binary_erosion(land,iterations=1); s.lay['rockg']=land; s.order=['rockg','forest','moss','sand','dirt','stone']
                for k in ('forest','moss','sand','dirt','stone'): s.lay[k]=s.lay[k]&inn
        moss=s.lay['moss']; s.moss=s.fine(moss); s.stone=s.fine(stone)
        s.walk=s.fine(s.walkv)>.55; s.wf=s.fine(s.water); s.walk&=~(s.wf>.45); s.dF=s.fine(d); s.lF=s.fine(s.linkd)
        for x,z,o in s.bridges: hx,hz=(1.5,6.8) if o=='z' else (6.8,1.5); s.walk|=(np.abs(s.FX-x)<hx)&(np.abs(s.FZ-z)<hz); s.PL.reserve(x,z,3.5)
        s.dryd=ndi.distance_transform_edt(~s.walk)*CG
        cs=[(x,z,3.4) for x,z,r,k in s.pois.values()]
        for n,dx,dz in spots_of(s.oid):
            if n in s.pois: cs.append((s.pois[n][0]+int(dx),s.pois[n][1]+int(dz),3.0))
        s.portals=sp.get('portals',{}); cs+=[(s.pois[n][0],s.pois[n][1]-5,3.0) for n in s.portals]+[(s.pois[n][0]+dx,s.pois[n][1]+dz,1.6) for n,dx,dz,_ in sp.get('inter',[])]
        if sp.get('altar'): a=s.pois[sp['altar']]; cs.append((a[0],a[1]+11,3.0))
        s.keep=cs+[(x,z,r) for x,z,r in sp.get('keep',[])]
    def moon_land(s,d,dO):
        """masa de la luna: fina en la superficie (se camina hasta el borde del espacio), gruesa alrededor de las cámaras (lleva los riscos)"""
        L=(dO<1.4)|((d<s.sp.get('rim',9)*(.8+.4*s.n[0]))&(np.minimum(dO,99)>-1)); edge=np.minimum.reduce([s.VX,s.VZ,s.M-s.VX,s.M-s.VZ]); L&=edge>2
        for x,z,o in s.brg: a,b=(np.abs(s.VX-x),np.abs(s.VZ-z)) if o=='x' else (np.abs(s.VZ-z),np.abs(s.VX-x)); L&=~((a<4.4)&(b<13)); s.walkv&=~((a<4.4)&(b<9))
        s.walkv&=L; s.land=L; s.dOp=dO; s.opf=s.fine(np.minimum(dO,50)); s.water&=L
        if s.sp.get('sea'): s.water|=~L
    def moon_ground(s,d):
        L=s.land; er=ndi.binary_erosion(L,iterations=1); F=s.sp['floor']; P='stone' if F!='stone' else 'dirt'; Q=next(k for k in('moss','dirt','stone') if k not in(F,P)); ins=(d<.6)&(s.dOp>1.5)&er&~s.water; Z={k:np.zeros_like(L) for k in('dirt','moss','sand','stone','forest')}
        path=(s.linkd<1.5+(s.n[3]-.5))&ins; h=s.pois['heart']; q=np.hypot(s.VX-h[0],s.VZ-h[1]); path|=((q<h[2]*.42)|((q>h[2]*.62)&(q<h[2]*.76)))&ins
        for n,(x,z,r,k) in s.pois.items():
            if k=='mroom': q=np.hypot(s.VX-x,s.VZ-z); path|=(q<r*.30)&ins
        Z[F]=ins; Z[P]=path; Z[Q]=(s.n[2]>.60)&ins&~path; Z['sand']=ndi.binary_dilation(s.water,iterations=1)&er&~s.water if not s.sp.get('sea') else np.zeros_like(L)
        e=s.pois['entry']; Z['stone']|=(np.hypot(s.VX-e[0],s.VZ-e[1])<e[2]*.42)&er; Z['forest']=(s.n[0]>.55)&er&~ins&(s.dOp<0)
        s.lay={**Z,'rockg':L&~s.water}; s.order=['rockg','forest',F,Q,'sand',P]
    # ------------------------------------------------ colocación
    def ok(s,x,z,rad,link=2.4):
        if not(2<x<s.M-2 and 2<z<s.M-2) or not s.at(s.walk,x,z) or s.at(s.wf,x,z)>.05 or s.at(s.lF,x,z)<link+rad: return False
        return all(math.hypot(x-a,z-b)>r+rad for a,b,r in s.keep) and s.PL.free_pt(x,z,rad)
    def rad(s,pid):
        c=s.A[pid].get('col'); 
        if not c: return .8
        if c[0]=='wall': return 1.6
        if c[0]=='arch': return 2.2
        if c[0]=='box': return max(c[1],c[2])*.8
        return .9 if isinstance(c[0],str) else max(c)
    def put(s,pid,x,z,link=2.4,force=False,col=True):
        r=s.rad(pid)
        if not force and not s.ok(x,z,r,link): return False
        s.PL.put(pid,x,z,r,col and not (s.moon and (s.A[pid].get('col') or [0])[0]=='arch')); 
        g={'lantern':('glow_warm',1.7,2.6,.6),'torch':('glow_warm',1.3,2.8,.6),'brazier':('glow_warm',1.0,3.2,.6),'flood':('glow_cyan',3.6,3.2,.5),'pylon_cy':('glow_cyan',1.8,3,.5),'pylon_vi':('glow_violet',1.8,3,.5),'pylon_or':('glow_warm',1.8,3,.5),'reactor':('glow_cyan',2,6,.5)}.get(pid)
        if pid.startswith('crystal'): g=('glow_violet' if pid[-1] in '13' else 'glow_cyan',1.2,3.0,.5)
        if pid.startswith('lavarock') or pid.startswith('fpillar') : g=('glow_warm',1.0,3.0,.45)
        if s.zone>=2: g=s.K['glow'].get(pid,s.K['glow'].get(pid[:-1],g))
        if s.moon: g=s.K['glow'].get(pid) or next((v for k,v in s.K['glow'].items() if pid.startswith(k)),None if pid in s.K['glow'] or pid[0]=='s' else g); (s.arch(pid,x,z) if (s.A[pid].get('col') or [0])[0]=='arch' else 0)
        if pid.startswith('sarc'): g=('glow_violet',1.0,2.6,.4)
        if g: s.lights.append({'k':g[0],'x':round(x,2),'z':round(z,2),'h':g[1],'s':g[2],'a':g[3]})
        if pid=='torch': s.fx.append({'k':'flame','x':round(x,2),'z':round(z,2),'h':1.25})
        return True
    def arch(s,pid,x,z):   # pilares de los arcos: a lo largo de su eje (los del kit) o en horizontal de pantalla (los de seña)
        u,v,h=(1,0,3.05) if pid=='gate_x' else (0,1,3.05) if pid=='gate_z' else (C,-C,2.8)
        for e in (-h,h): s.PL.blockers.append(('circ',x+e*u,z+e*v,1.1 if pid[0]=='g' else .7))
    def ring(s,ids,x,z,r,n,a0=0.0,j=.25,link=2.4):
        for k in range(n):
            a=a0+2*math.pi*k/n+s.rng.uniform(-j,j)*2*math.pi/n; q=r*s.rng.uniform(.94,1.06); s.put(ids[k%len(ids)] if n<=len(ids)*2 else ids[s.rng.randint(len(ids))],x+q*math.cos(a),z+q*math.sin(a),link)
    def room(s,x,z,hx,hz,wx,wz):
        """recinto rectangular de muros de 4 m; los pasos de los caminos quedan abiertos"""
        for k in range(int(hx/2)): q=-hx+2+4*k; [s.put(wx[s.rng.randint(len(wx))],x+q,z+e*hz,1.0) for e in (-1,1)] if q<hx else 0
        for k in range(int(hz/2)): q=-hz+2+4*k; [s.put(wz[s.rng.randint(len(wz))],x+e*hx,z+q,1.0) for e in (-1,1)] if q<hz else 0
    def dress(s,n,x,z,r,k):
        if s.moon: return MS.dress(s,n,x,z,r,k)
        if s.zone>=2: return pdress(s,n,x,z,r,k)
        R=s.ring; z1=s.zone==0; hive=['spire0','spire1','spire2','spire3','pods0','pods1','tendril0','tendril1','mound0'] if z1 else ['crystal0','crystal1','roots0','roots1','tree_w0','boulder0']
        WX,WZ=['wallb_x0','wallb_x1','wallb_x2','wall_x'],['wallb_z0','wallb_z1','wallb_z2','wall_z']; col=['col0','colb0','col1','colb1','colb2']
        if k=='landing': R(['crates0','lantern','crates1','flood','barx','tent' if r>8 else 'crates2'],x,z,r*.74,6,.5); s.put('hsign',x-r*.45,z-r*.5)
        elif k=='camp': R(['tent','crates0','genset','crates1','lantern','barz','tent','crates2'],x,z,r*.72,8,.3); s.put('log0',x-3.8,z+2.8,1.6)
        elif k=='outpost': R(['contx','radar','crates0','bunkx','tent','flood','contz','genset','sandx','crates2'],x,z,r*.76,10,.2); R(['sandz','crates1','lantern'],x,z,r*.46,3,1.0)
        elif k=='lab': s.room(x,z,r*.74,r*.62,['bunkx'],['bunkz']); R(['reactor','tank','genset','hsign','tank'],x,z,r*.5,5,.7); R(['flood','flood','crates1'],x,z,r*.95,3)
        elif k=='bunker': s.room(x,z,r*.72,r*.72,['bunkx'],['bunkz']); R(['crates0','genset','crates1','hsign','tank','crates2'],x,z,r*.5,6,.5); R(['radar','flood','contx'],x,z,r*.95,3,.9)
        elif k=='fort':
            for a in np.arange(0,6.28,math.pi/8): ii=abs(math.cos(a))>abs(math.sin(a)); s.put(['sandz','barz'][s.rng.randint(2)] if ii else ['sandx','barx'][s.rng.randint(2)],x+r*.55*math.cos(a),z+r*.55*math.sin(a),2.2)
            R(['pylon_cy','crates0','pylon_cy','genset','pylon_cy','crates1'],x,z,r*.38,6,.5); R(['flood','contx','tank','flood','radar','contz'],x,z,r*.88,6)
        elif k=='prison': s.room(x,z,r*.76,r*.66,['bunkx','bunkx'],['bunkz']); R(['cage','cage','flood','cage','cage','flood'],x,z,r*.52,6,.4); R(['crates1','genset','radar'],x,z,r*.95,3)
        elif k in('plaza','temple'):
            s.deco.append(['rune_big',x,z]); s.lights.append({'k':'glow_cyan','x':x,'z':z,'h':.2,'s':6.0,'a':.35}); R(col,x,z,r*.68,12 if r>16 else 8)
            if k=='temple': s.room(x,z,r*.86,r*.82,WX,WZ); R(['statue_gothic','urn','obelisk0','statue_horse','urn','grave0'],x,z,r*.5,6,.4); s.put('arch1',x,z-r*.9)
            else: R(['obelisk0','lantern','urn','lantern'],x,z,r*.46,4,.8); R(['wallb_x0','debris0','stairs1','wallb_z1'],x,z,r*.92,6,.2)
            for q in range(4): s.put('debris%d'%(q%2),x+s.rng.uniform(-.6,.6)*r,z+s.rng.uniform(-.6,.6)*r,0,col=False)
        elif k in('hive','spires','cocoons','incub','nest','throne'):
            R(hive,x,z,r*.80,int(r*1.1),j=.5); 
            if k=='spires' and z1: R(['spire2','spire0','spire2'],x,z,r*.5,3,.6)
            if k in('cocoons','incub'): R(['pods0','pods1','pods2'] if z1 else ['roots1','crystal1'],x,z,r*.56,6,.3)
            if k in('nest','throne'):
                if z1: s.put('hivegate',x,z-r*.92,force=True,col=False)
                R((['comb0','comb1','pods1','spire2'] if z1 else ['roots2','crystal1','roots1','boulder1']),x,z,r*.88,int(r*.7),j=.5); s.lights.append({'k':'glow_violet','x':x,'z':z-r*.6,'h':1.5,'s':8.0,'a':.5})
            s.lights.append({'k':'glow_violet','x':x,'z':z,'h':.4,'s':r*.5,'a':.3})
        elif k=='crater': R(['rockm0','rockm1','boulder1','rock7_1','boulder0','rockm2'],x,z,r*.86,int(r*.9),j=.4); s.put('crashpod' if z1 else 'boulder1',x-r*.55,z-r*.35); R(['crystal0','mound1'] if z1 else ['crystal0','crystal1'],x,z,r*.6,4)
        elif k=='quarry': R(['rock7_1','boulder0','rockm0','rock9_2'],x,z,r*.84,int(r*.8),j=.4); R(['crates0','flood','genset','contx','crates1'],x,z,r*.62,5,.5)
        elif k=='icor': R(['mound0','pods0','mound1','tendril1'] if z1 else ['crystal0','reeds0','crystal2'],x,z,r*.78,8)
        elif k=='glade': R(['crystal0','crystal1','crystal2','crystal3'],x,z,r*.74,6); s.fx.append({'k':'fireflies','x':x,'z':z,'r':r})
        elif k=='ruins': R(col+['wallb_x1','wallb_z0'],x,z,r*.7,9); R(['obelisk1','statue_gothic','arch0'],x,z,r*.5,3,.9); R(['urn','grave0','grave1','lantern'],x,z,r*.42,4)
        elif k=='seal': R(['pylon_vi','colb0','pylon_vi','colb1'] if z1 else ['pylon_or','roots0','pylon_or','roots1'],x,z,r*.66,6,.4)
        # ---- cámaras de mazmorra: despejadas en el centro, decoración pegada a la pared
        elif k=='comb': R(['comb0','comb1','pods1','comb0','mound0'],x,z,r*.9,int(r*.7),j=.5); R(['brazier'],x,z,r*.72,4,.8)
        elif k=='crypt': s.deco.append(['rune_big',x,z]); R(['sarc0','col0','sarc1','colb0','statue_gothic','col1'],x,z,r*.84,10); R(['pylon_vi'],x,z,r*.6,4,.8)
        elif k=='reson': R(['crystal0','crystal1','stalag1','crystal2','stalag2','crystal3'],x,z,r*.88,int(r*.8),j=.5); R(['pylon_cy'],x,z,r*.62,3,.5)
        elif k=='forge': R(['fpillar0','lavarock1','fpillar1','anvil','lavarock2','fpillar0'],x,z,r*.86,10); R(['brazier','anvil'],x,z,r*.62,4,.6)
        elif k=='ice': R(['icesp0','icesp1','icesp2','icesp1'],x,z,r*.88,int(r*.8),j=.5); s.fx.append({'k':'mist','x':x,'z':z,'r':8})
        elif k=='rootc': R(['roots0','roots1','roots2','mush1','roots1'],x,z,r*.87,int(r*.8),j=.5); s.fx.append({'k':'fireflies','x':x,'z':z,'r':r*.8})
    def hides(s,pid,x,z,F):
        """True si el sprite taparía suelo jugable situado detrás (arriba en pantalla)"""
        v=s.A[pid]; H=v['h']/PPM/T*.86; w=v['w']/PPM*.30
        for q in np.arange(1.2,H,1.1):
            for e in (-w,0,w):
                a,b=x-q*C+e*C,z-q*C-e*C
                if 0<=a<s.M and 0<=b<s.M and s.at(F,a,b)<.0: return True
        return False
    def walls(s):
        """pared de roca alrededor del suelo: altas al fondo, bajas delante, para no tapar nunca la zona de combate"""
        big=['mount0','mount1','mount2']; mid=['cliff2','cliffm2','cliffm1','cliff1']; low=['cliff0','cliffm0','rockm2','boulder1']; sm=['rockm0','rockm1','boulder0','rock7_1']
        if s.zone>=2: big,mid,low,sm=(s.K[q] for q in ('big','mid','low','sm'))
        F=np.where(s.walk&(s.dF<(0 if s.cave else 3)),-1.0,1.0); r=s.rng
        s.hid=F
        if s.moon: return s.crags(F)
        if s.sty in('sea','void'): return s.isles(F)
        for ids,dm,dx,rad,n in ((mid,.8,5.5,2.1,9000),(low,.6,6,1.7,9000),(sm,.5,3.5,1.25,9000),(big,5.0,60,4.4,14000),(mid,2.0,30,2.6,9000),(low,2.0,30,2.0,6000)):
            for _ in range(n):
                x,z=r.uniform(-34,s.M+34,2); q=s.at(s.dryd,x,z); out=max(0,-x,x-s.M,-z,z-s.M)
                if out==0 and (s.at(s.walk,x,z) or s.at(s.wf,x,z)>.02): continue
                d=q+out
                if d<dm or d>dx or not s.PL.free_pt(x,z,rad): continue
                pid=ids[r.randint(len(ids))]
                if s.hides(pid,x,z,F): continue
                s.PL.put(pid,x,z,rad,False)
    def crags(s,F):
        """luna: riscos sobre la masa que rodea las cámaras (nunca tapan suelo), esclusas en la entrada y asteroides alrededor"""
        r=s.rng; K=s.K; ld=s.fine(s.land&~s.water)>.5; di=ndi.distance_transform_edt(ld)*CG; op=s.opf
        for a,b in s.sp.get('gates',[]):
            P=next(P if u==a else P[::-1] for u,v,w,P in s.lines if {u,v}=={a,b}); ra,rb=s.pois[a],s.pois[b]
            i=min(range(1,len(P)-1),key=lambda i:abs(math.hypot(P[i][0]-ra[0],P[i][1]-ra[1])-ra[2]-(math.hypot(P[i][0]-rb[0],P[i][1]-rb[1])-rb[2]))); gx,gz=P[i]; tx=abs(rb[0]-ra[0])>abs(rb[1]-ra[1]); pid='gate_z' if tx else 'gate_x'; s.PL.put(pid,gx,gz,2.0,False); s.arch(pid,gx,gz); s.lights.append({'k':'glow_cyan','x':gx,'z':gz,'h':1.5,'s':3.4,'a':.5})
        for ids,dm,dx,rad,n in ((K['mid'],.8,12,2.3,9000),(K['mid'],.8,12,1.8,9000),(K['low'],.6,12,1.6,9000),(K['sm'],.5,12,1.15,9000)):
            for _ in range(n):
                x,z=r.uniform(2,s.M-2,2); q=s.at(s.dryd,x,z)
                if s.at(s.walk,x,z) or q<dm or q>dx or s.at(di,x,z)<rad*.55 or s.at(op,x,z)<3.2 or not s.PL.free_pt(x,z,rad): continue
                pid=ids[r.randint(len(ids))]
                if not s.hides(pid,x,z,F): s.PL.put(pid,x,z,rad,False)
        s.isles(F)
    def isles(s,F):
        """alrededor de las islas: roca colgante bajo el borde (void) y macizos lejanos que nunca tapan suelo"""
        r=s.rng; land=s.fine(s.land if s.moon else s.walkv)>.5; void=s.sty=='void' or (s.moon and not s.sp.get('sea')); sea=s.sty=='sea' or s.moon and not void; dl=ndi.distance_transform_edt(~land)*CG; di=ndi.distance_transform_edt(land)*CG; pts=[]
        if void:
            g={}
            for x,z in np.argwhere((di>1.2)&(di<1.9))[:, ::-1]*CG:
                if s.at(land,x+2.6,z+2.6) and s.at(land,x+3.2,z) and s.at(land,x,z+3.2): continue
                if any(math.hypot(x-a,z-b)<1.7 for i in (-1,0,1) for j in (-1,0,1) for a,b in g.get((int(x//2)+i,int(z//2)+j),())): continue
                g.setdefault((int(x//2),int(z//2)),[]).append((x,z)); pts.append((x,z))
            pts.sort(key=sum); s.under+=[[f'edge{r.randint(4)}',round(float(x),2),round(float(z),2)] for x,z in pts]
        for ids,dm,rad,n in ((s.K['big'],10,16 if s.moon else 11,int((260 if s.moon else 900)*(s.M/100)**2)),(s.K['mid'],5,5,int(500*(s.M/100)**2)) if sea else ([],0,0,0)):
            for _ in range(n):
                x,z=r.uniform(-34,s.M+34,2); out=max(0,-x,x-s.M,-z,z-s.M)
                if s.at(dl,x,z)+out<dm or not s.PL.free_pt(x,z,rad): continue
                pid=ids[r.randint(len(ids))]
                if void: s.PL.reserve(x,z,rad); s.under.insert(0,[pid,round(x,2),round(z,2)]); continue
                if s.hides(pid,x,z,F) or r.rand()<.55: continue
                s.PL.put(pid,x,z,rad,False)
    def pgreen(s):
        sp=s.sp; K=s.K; k=(s.M/100)**2; dn=sp.get('trees',1.0); vis=lambda x,z:s.at(s.dF,x,z); P=s.PL; ice=s.fine(s.lay['moss']) if sp.get('ice') else None; dry=lambda x,z:ice is None or s.at(ice,x,z)<.3
        F=np.where(s.walk&(s.lF<.9),-1.0,1.0)
        for x,z,r in s.keep+[(b[0],b[1],6) for b in s.bridges]: F[np.hypot(s.FX-x,s.FZ-z)<max(2.5,r*.8)]=-1.0
        if s.moon: s.scatter(K['cave'],int(10*k),lambda x,z:-3.0<vis(x,z)<-.6,1.6); s.scatter(['pebble_cr0','pebble_cr1','pebble_cr2'],int(14*k),lambda x,z:s.at(s.opf,x,z)<-2,1.6,col=False)
        elif s.cave: s.scatter(K['cave'],int(16*k),lambda x,z:-3.0<vis(x,z)<-.6,1.6)
        else:
            for q in range(5): s.scatter(sp.get('species') or K['tree'],int(K['nt']*k*dn),lambda x,z:vis(x,z)>(.8 if s.sty!='void' else -2.5) and dry(x,z),1.5+.35*q,F=F)
            s.scatter(K['feat'],int(K['nf']*k*sp.get('feat',1)),lambda x,z:vis(x,z)>-.4,2.0,F=F)
            s.scatter(['bush0','bush1','bush2'],int(K['nb']*k*dn),lambda x,z:vis(x,z)>-1.2 and dry(x,z),1.1); s.scatter(['rock0','rock2','boulder1'],int(22*k),lambda x,z:vis(x,z)>-.8,1.6,F=F)
        soft=lambda x,z:s.at(s.stone,x,z)<.2 and s.at(s.lF,x,z)>1.5 and dry(x,z)
        def fl(ids,n,c,r):
            for x,z in s.rng.uniform(3,s.M-3,(int(n*k*3),2)):
                if s.at(s.walk,x,z) and s.at(s.wf,x,z)<.02 and c(x,z) and P.free_pt(x,z,r*.5): P.put(ids[s.rng.randint(len(ids))],x,z,r*.5,False)
        fl(['tuft0','tuft1','tuft2','tuft3'],K['ng'],soft,.9); fl(K['fl'],K['ng']*.4,soft,1.0); fl(['pebble0','pebble1','pebble2'],55,lambda x,z:s.at(s.stone,x,z)<.2,1.0); fl(['debris0','debris1'],10,lambda x,z:s.at(s.stone,x,z)>.6,1.5)
        for _ in range(420):
            x,z=s.rng.uniform(3,s.M-3,2); w=s.at(s.wf,x,z)
            if (.15<w<.42 if s.zone in(2,5) else .5<w<.99) and P.free_pt(x,z,1.2) and all(math.hypot(x-b[0],z-b[1])>8 for b in s.bridges): P.put(['reeds0','reeds1'][s.rng.randint(2)],x,z,1.2,False)
    def scatter(s,ids,n,cond,rad,col=True,link=2.0,F=None):
        g=0   # F: mapa de suelo que no se puede tapar (caminos, puentes y puntos de interés)
        for _ in range(n*30):
            if g>=n: break
            x,z=s.rng.uniform(3,s.M-3,2)
            if not s.at(s.walk,x,z) or not cond(x,z) or not s.ok(x,z,rad,link): continue
            pid=ids[s.rng.randint(len(ids))]
            if F is not None and s.hides(pid,x,z,F): continue
            s.PL.put(pid,x,z,rad,col); g+=1
        return g
    def green(s):
        if s.zone>=2 or s.moon: return s.pgreen()
        sp=s.sp; k=(s.M/100)**2; dn=sp.get('trees',1.0); z1=s.zone==0; vis=lambda x,z:s.at(s.dF,x,z)
        if not s.cave:
            tr=sp.get('species') or ([f'tree_a{i}' for i in range(5)]+[f'tree_w{i}' for i in range(4)] if z1 else [f'tree_a{i}' for i in range(5)]+[f'tree_g{i}' for i in range(4)]+[f'tree_w{i}' for i in range(4)])
            F=np.where(s.walk&(s.lF<.9),-1.0,1.0)
            for x,z,r in s.keep+[(b[0],b[1],5) for b in s.bridges]: F[np.hypot(s.FX-x,s.FZ-z)<max(2.5,r*.8)]=-1.0
            for q in range(5): s.scatter(tr,int(60*k*dn),lambda x,z:vis(x,z)>.8,1.5+.35*q,F=F)
            if z1: s.scatter([f'spire{i}' for i in range(4)]+['tendril0','tendril1','mound0'],int(38*k*sp.get('hive',1)),lambda x,z:vis(x,z)>.2,1.9,F=F)
            s.scatter(['bush0','bush1','bush2'],int(70*k*dn),lambda x,z:vis(x,z)>-.6,1.1)
            s.scatter(['rock7_0','rock7_2','rock9_0','rock9_1','stump0','log1'],int(26*k),lambda x,z:vis(x,z)>-.8,1.5)
        else: s.scatter(sp.get('rocks',['stalag0','stalag1','rock7_0']),int(14*k),lambda x,z:-3.0<vis(x,z)<-.6,1.6)   # pocas rocas y siempre pegadas a la pared
        P=s.PL; fl=lambda ids,n,c,r:[P.put(ids[s.rng.randint(len(ids))],x,z,r*.5,False) for x,z in s.rng.uniform(3,s.M-3,(int(n*k*3),2)) if s.at(s.walk,x,z) and s.at(s.wf,x,z)<.02 and c(x,z) and P.free_pt(x,z,r*.5)][:0]
        soft=lambda x,z:s.at(s.stone,x,z)<.2 and s.at(s.lF,x,z)>1.6
        if s.cave: fl(['pebble0','pebble1','pebble2','pebble3','mush0','mush1']+(['fungus0','fungus1','fungus2'] if z1 else ['fern0','fern2']),70,soft,1.2)
        else:
            fl(['tuft0','tuft1','tuft2','tuft3'],150,soft,.9); fl(['fern0','fern1','fern2','fern3'],80,soft,1.1); fl(['dry0','dry1','dry2'],70,soft,.9); fl(['flower0','flower1','flower2'] if not z1 else ['fungus0','fungus1','fungus2'],80,soft,1.0)
            fl(['pebble0','pebble1','pebble2','pebble3'],50,lambda x,z:s.at(s.lF,x,z)<2.4,1.0)
        fl(['debris0','debris1'],10,lambda x,z:s.at(s.stone,x,z)>.6,1.5)
        wl=lambda x,z:0<x<s.M and 0<z<s.M
        for _ in range(500):
            x,z=s.rng.uniform(3,s.M-3,2); w=s.at(s.wf,x,z)
            if .15<w<.42 and P.free_pt(x,z,1.0) and all(math.hypot(x-b[0],z-b[1])>7 for b in s.bridges): P.put(['reeds0','reeds1'][s.rng.randint(2)],x,z,1.0,False)
            elif w>.95 and not z1 and s.rng.rand()<.1 and P.free_pt(x,z,1.6) and all(math.hypot(x-b[0],z-b[1])>7 for b in s.bridges): P.put('lily0',x,z,1.6,False)
    def extras(s):
        """vetas, cofres, puntos de enemigos, luces de cueva y niebla"""
        sp=s.sp; r=s.rng; pid='veta'; free=ndi.binary_erosion(s.walk,iterations=4)
        def spot(x,z,a,b,rad=1.4):
            for _ in range(120):
                an=r.uniform(0,6.283); q=r.uniform(a,b); X,Z=x+q*math.cos(an),z+q*math.sin(an)
                if 3<X<s.M-3 and 3<Z<s.M-3 and s.at(free,X,Z) and s.at(s.lF,X,Z)>2.0 and all(math.hypot(X-u,Z-v)>w+.6 for u,v,w in s.keep) and s.PL.free_pt(X,Z,rad): s.PL.reserve(X,Z,rad); return round(X,2),round(Z,2)
            return None
        for n,(x,z,R,k) in s.pois.items():
            if n=='entry': continue
            for kind,c in (('vein',sp.get('veins',1)),('chest',int(n in sp['chestpois']) if 'chestpois' in sp else sp.get('chests',0))):
                for _ in range(c):
                    p=spot(x,z,R*.55,R*.95)
                    if p: s.nodes.append({'k':kind,'x':p[0],'z':p[1]})
        nd=lambda k,x,z,**o:s.nodes.append({'k':k,'x':x,'z':z,**o})
        for n,d in s.portals.items(): nd('portal',s.pois[n][0],s.pois[n][1]-5,to=d); s.lights.append({'k':'glow_violet','x':s.pois[n][0],'z':s.pois[n][1]-4,'h':1.2,'s':5.0,'a':.45})
        for i,n in enumerate(sp.get('seals',[])): nd('seal',s.pois[n][0],s.pois[n][1],i=i)
        if sp.get('altar'): a=s.pois[sp['altar']]; nd('altar',a[0],a[1]+11,bx=a[0],bz=a[1])
        if sp.get('foes'):
            for n,(x,z,R,k) in s.pois.items():
                if n in('entry',sp.get('altar')): continue
                for c in range(sp['foes']+(1 if R>15 else 0)-(1 if k in('none','seal') else 0)):
                    p=spot(x,z,1.5,R*.8,.8)
                    if p: s.enemies.append(list(p))
        for q in range(int(9*(s.M/100)**2)): x,z=r.uniform(8,s.M-8,2); s.fx.append({'k':'mist' if (s.cave or q%2 or s.zone>1) else 'shaft','x':round(x,1),'z':round(z,1),'r':8}) if s.at(s.walk,x,z) else 0
        if s.cave:
            for a,b,w,P in (s.lines if s.sty!='void' else []):
                for q in P[6:-6:9]:
                    for e in (-1,1):
                        X,Z=q[0]+e*(w-.4)*C,q[1]-e*(w-.4)*C
                        if s.at(s.walk,X,Z) and s.PL.free_pt(X,Z,.6): s.put(sp.get('lamp','torch'),X,Z,force=True); break
    def finish(s):
        s.PL.carve(s.walk,s.FX,s.FZ); 
        for x,z,o in s.bridges:
            s.PL.put('bridge_'+o,x,z,None,False)
        MC.bridge_walk(s.walk,s.bridges,CG)
        for x,z,r in s.keep: s.walk|=(np.hypot(s.FX-x,s.FZ-z)<1.4)&(s.wf<.45)
        lab,_=ndi.label(ndi.binary_erosion(s.walk,iterations=2)); e=s.pois['entry']; c=s.at(lab,e[0],e[1]); rep={k:bool(s.at(lab,v[0],v[1])==c and c>0) for k,v in s.pois.items()}; rep.update({'obj%d'%i:bool(s.at(lab,x,z)==c) for i,(x,z,r) in enumerate(s.keep)})
        route=[]; rt=s.sp.get('route')
        if rt:
            seq=rt; 
            for a,b in zip(seq[:-1],seq[1:]): 
                P=next((P if (u,v)==(a,b) else P[::-1]) for u,v,w,P in s.lines if {u,v}=={a,b}); route+=P if not route else P[1:]
            wide=ndi.binary_erosion(s.walk,iterations=5); bad=[p for p in route if not s.at(wide,*p)]; rep['route']=not bad
            if bad: print('   ruta estrecha',s.oid,[tuple(round(v) for v in b) for b in bad[:6]])
        d=[k for k,v in rep.items() if not v]; M=s.M; W=2*M*C*ISO_S+800; OX=M*C*ISO_S+400; th=THEMES[s.sp['theme']]
        meta={'size':M,'cell':CELL,'N':s.N,'zone':s.zone,'spawn_front':[e[0]-1.5,e[1]-1.5],'pois':{k:[v[0],v[1]] for k,v in s.pois.items()},'order':s.order,'mood':th['mood'],'theme':{k:v for k,v in th.items() if k!='mood'},'iso':{'S':ISO_S,'OX':round(OX),'OY':1000.0},'w':round(W),'h':round(1000+2*M*C*T*ISO_S+500)}
        if route: meta['route']=[[round(p[0],2),round(p[1],2)] for p in route[::2]]+[[round(route[-1][0],2),round(route[-1][1],2)]]
        if s.cave: meta['cave']=True
        if s.moon: meta['moon']=s.sp['sig']; meta['sea' if s.sp.get('sea') else 'void']=True
        elif s.sty: meta[s.sty]=True
        dr=lambda o:{k:(round(float(v),2) if isinstance(v,(float,np.floating)) else v) for k,v in o.items()}
        lay={'meta':meta,'layers':{k:MC.hexs(MC.cellmask(s.lay[k])) for k in s.order},'water':MC.hexs(MC.cellmask(s.water)),'props':s.PL.props,**({'under':s.under} if s.under else {}),'deco':s.deco,'lights':[dr(l) for l in s.lights],'fx':[dr(f) for f in s.fx],'interact':[{**d,'x':s.pois[n][0]+dx,'z':s.pois[n][1]+dz} for n,dx,dz,d in s.sp.get('inter',[])],'enemies':s.enemies,'nodes':s.nodes}; MC.bridge_banks(lay); json.dump(lay,open(f'{OUT}/{s.oid}.json','w'),separators=(',',':'))
        MC.write_collision(f'{OUT}/{s.oid}.bin',s.walk,CG); print('%-4s %3dm props %4d vetas %d transitable %.0f%% (%.0f m²) %s'%(s.oid,M,len(s.PL.props),len(s.nodes),100*s.walk.mean(),s.walk.sum()*CG*CG,'OK' if not d else 'SIN CONEXIÓN '+str(d)),flush=True)
        return {'size':M,'zone':s.zone,'pois':meta['pois'],'theme':s.sp['theme'],'name':s.sp['name'],'cave':s.cave,**({'art':MOON} if s.moon else {}),**({'route':meta['route'][::4]} if route else {})}, not d
def run(oid):
    g=Gen(oid,SPECS[oid]); g.terrain()
    for n,(x,z,r,k) in g.pois.items(): g.dress(n,x,z,r,k)
    g.extras(); g.walls(); g.green(); return oid,g.finish()
if __name__=='__main__':
    from multiprocessing import Pool
    os.makedirs(OUT,exist_ok=True); ids=sys.argv[1].split(',') if len(sys.argv)>1 and not sys.argv[1].startswith('--') else list(SPECS)
    idx=json.load(open(f'{OUT}/index.json')) if os.path.exists(f'{OUT}/index.json') else {}
    with Pool(int(os.environ.get('JOBS',2))) as p: R=dict(p.imap_unordered(run,ids))
    for k in R: idx[k]=R[k][0]
    idx={k:idx[k] for k in SPECS if k in idx}; json.dump(idx,open(f'{OUT}/index.json','w'),separators=(',',':')); bad=[k for k in R if not R[k][1]]; print('mapas',len(R),'fallos',bad); sys.exit(bool(bad))
