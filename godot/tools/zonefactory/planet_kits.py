# Vocabulario de decorados de los planetas 3-6 (zone 2-5) y ambientación de sus puntos de interés. Lo usan opgen.py y, exportado a
# zones/ops/kits.json, el generador de contratos del juego (scripts/world/map_gen.gd). `python3 planet_kits.py` reescribe kits.json.
import json, math, os
W,CY,VI=(lambda h,s,a=.5:('glow_warm',h,s,a)),(lambda h,s,a=.5:('glow_cyan',h,s,a)),(lambda h,s,a=.5:('glow_violet',h,s,a))
R3=['rock0','rock1','boulder0']
def K(**k):
    d=dict(big=['mount0','mount1','mount2'],mid=['cliff2','cliffm2','cliffm1','cliff1'],low=['cliff0','cliffm0','rock1','boulder0'],sm=['rock0','rock2','boulder1'],fl=['flower0','flower1'],nt=26,nf=26,nb=34,ng=110,col=['col0','colb0','col1','colb1','colb2'],wx=['wallb_x0','wallb_x1','wallb_x2','wall_x'],wz=['wallb_z0','wallb_z1','wallb_z2','wall_z'],camp=['tent','crates0','genset','crates1','lantern','barz','tent','crates2'],relic=['statue0','urn','obelisk0','urn'],cave=['rock0','boulder1','crystal2'],glow={}); d.update(k); return d
KITS={
2:K(tree=['tree_b0','tree_b1','tree_b2','tree_c0','tree_c1'],feat=['crystal2','crystal3','rock1','skull1','ribs1','boulder0'],nt=15,nb=30,nf=16,hive=['crystal0','ribs1','crystal1','boulder0','skull1'],wild=['ribs0','skull0','ribs1','wreck1'],camp=['awning0','crates0','vane0','urn','awning0','lantern','crates1','urn'],
    glow={'crystal0':W(1.2,3),'crystal1':CY(1.2,3),'crystal2':W(.8,2.2),'crystal3':CY(.7,2),'lantern':W(1.7,2.8,.6),'obelisk':CY(2.4,3,.4)}),
3:K(tree=['tree_a0','tree_a1','tree_a2','tree_a3','tree_a0','tree_b0','tree_b1'],feat=['spike0','spike1','spike2','crystal2','boulder1'],nt=30,nb=26,nf=22,hive=['spike0','crystal0','spike1','crystal1','spike2'],wild=['fmech0','spike1','boulder0'],camp=['dome1','crates0','genset','tent','lantern','crates1','beacon0','tank'],
    glow={'crystal':CY(1.0,2.8,.45),'lantern':CY(1.7,2.8,.6),'beacon0':CY(3.4,4,.6),'obelisk':CY(2.2,3,.4),'statue0':VI(2,3,.4)},cave=['spike0','spike2','boulder1','crystal2']),
4:K(tree=['tree_a0','tree_a1','tree_a2','vent0','vent2'],feat=['vent0','vent1','crystal0','crystal2','boulder0','boulder1','gear1'],nt=16,nb=24,nf=20,ng=70,hive=['vent0','crystal0','vent1','crystal1','vent2'],wild=['smelter0','chimney1','gear0'],camp=['crates0','pipes_x','genset','crates1','lantern','urn','pipes_z','crates2'],
    glow={'crystal0':W(1.2,3),'crystal2':W(.9,2.4),'vent':W(2.0,3.4,.55),'lantern':W(2,3,.6),'smelter0':W(1.2,6,.6),'chimney':W(3,4,.4),'mount0':W(6,9,.5),'mount1':W(6,9,.5),'obelisk':W(2,3,.4),'statue0':W(2,3,.4)},cave=['vent2','boulder1','crystal2']),
5:K(tree=['tree_a0','tree_a1','tree_a2','tree_a3','tree_b0','tree_b1','tree_b2'],feat=['crystal0','crystal1','crystal2','crystal3','rock1'],fl=['flower0','flower1','flower2'],nt=22,nb=36,nf=16,ng=130,hive=['crystal0','tree_a2','crystal1','boulder0','crystal2'],wild=['rotunda0','obelisk1','statue0'],camp=['tent','crates0','lantern','urn','crates1','lantern','urn','genset'],
    glow={'crystal':CY(1.0,2.8,.45),'lantern':CY(1.8,2.8,.6),'tree_a':CY(4.5,4,.35),'obelisk':CY(2.6,3.4,.5),'rotunda0':CY(1.4,4,.5)},cave=['crystal0','boulder1','bush1']),
}
def dress(s,n,x,z,r,k):
    """monta un punto de interés; el centro queda siempre despejado para el combate"""
    R=s.ring; k0=s.K; F=lambda ids,q,n,**o:R(ids,x,z,r*q,n,**o); glow=lambda c,sc,a:s.lights.append({'k':c,'x':x,'z':z,'h':.4,'s':sc,'a':a}); rune=lambda:(s.deco.append(['rune_big',x,z]),glow('glow_cyan',6.0,.35))
    if k=='landing': F(['crates0','lantern','crates1','flood','barx','tent' if r>8 else 'crates2'],.74,6,a0=.5); s.put('hsign',x-r*.45,z-r*.5)
    elif k=='camp': F(k0['camp'],.76,8,a0=.3)
    elif k=='outpost': F(['contx','radar','crates0','bunkx','tent','flood','contz','genset','sandx','crates2'],.78,10,a0=.2); F(['sandz','crates1','lantern'],.46,3,a0=1.0)
    elif k=='lab': s.room(x,z,r*.74,r*.62,['bunkx'],['bunkz']); F(['reactor','tank','genset','hsign','tank'],.5,5,a0=.7); F(['flood','flood','crates1'],.95,3)
    elif k=='bunker': s.room(x,z,r*.72,r*.72,['bunkx'],['bunkz']); F(['crates0','genset','crates1','hsign','tank','crates2'],.5,6,a0=.5); F(['radar','flood','contx'],.95,3,a0=.9)
    elif k=='fort':
        for a in [q*math.pi/8 for q in range(16)]: ii=abs(math.cos(a))>abs(math.sin(a)); s.put(['sandz','barz'][s.rng.randint(2)] if ii else ['sandx','barx'][s.rng.randint(2)],x+r*.55*math.cos(a),z+r*.55*math.sin(a),2.2)
        F(['pylon_cy','crates0','pylon_cy','genset'],.38,4,a0=.5); F(['flood','contx','tank','flood','radar','contz'],.88,6)
    elif k=='prison': s.room(x,z,r*.76,r*.66,['bunkx','bunkx'],['bunkz']); F(['cage','cage','flood','cage','cage','flood'],.52,6,a0=.4); F(['crates1','genset','radar'],.95,3)
    elif k=='plaza': rune(); F(k0['col'],.70,12 if r>16 else 8); F(['obelisk0','lantern','urn','lantern'],.46,4,a0=.8); F(['wallb_x0','debris0','wallb_z1'],.93,6,a0=.2)
    elif k=='temple': rune(); s.room(x,z,r*.86,r*.82,k0['wx'],k0['wz']); F(k0['col'],.62,8,a0=.4); F(k0['relic'],.44,4,a0=.8); s.put('arch1',x,z-r*.9)
    elif k=='ruins': F(k0['col']+['wallb_x1','wallb_z0'],.72,9); F(['obelisk1','statue0','arch0'],.54,3,a0=.9); F(['urn','lantern','debris0'],.40,3)
    elif k=='circle': rune(); F(['obelisk0','obelisk1','obelisk0'],.74,7); F(['lantern','urn'],.90,4,a0=.4)
    elif k=='crystals': F(['crystal0','crystal1','crystal2','crystal3'],.78,int(r*.7),j=.5); glow('glow_cyan' if s.zone!=4 else 'glow_warm',r*.5,.3)
    elif k=='grove': F(k0['tree'][:4],.86,int(r*.6),j=.5); F(['bush0','flower0','bush1','flower1'],.66,8); s.fx.append({'k':'fireflies','x':x,'z':z,'r':r})
    elif k in('nest','throne','hive'): F(k0['hive'],.84,int(r*.95),j=.5); F(k0['wild'] if k=='throne' else k0['hive'],.96,int(r*.35),a0=.6,j=.4); glow('glow_violet',r*.5,.35)
    elif k=='crater': F(['rock1','boulder0','rock0','boulder1'],.86,int(r*.9),j=.4); F(['crystal0','crystal2'],.62,4)
    elif k=='quarry': F(['rock1','boulder0','rock0'],.86,int(r*.8),j=.4); F(['crates0','flood','genset','contx','crates1'],.62,5,a0=.5)
    elif k=='seal': F(['pylon_vi','colb0','pylon_or' if s.zone==4 else 'pylon_cy','colb1'],.66,4,a0=.4)
    # ---- propios de cada planeta
    elif k=='oasis': F(['tree_a0','tree_a1','tree_a2'],.84,int(r*.8),j=.5); F(['bush0','reeds0','bush1','reeds1'],.66,8); F(['awning0','urn'],.92,3,a0=1.0)
    elif k=='bones': F(['ribs0','skull0','ribs1','boulder0','skull1','ribs1'],.78,6,a0=.5); F(['rock0','pebble1'],.5,3)
    elif k=='wreck': F(['wreck0','crates0','wreck1','contx','debris1','wreck1'],.74,6,a0=.7); F(['flood','crates2','genset'],.94,3,a0=.2)
    elif k=='nomad': F(['awning0','vane0','awning0','urn','awning0','lantern'],.74,6,a0=.4); F(['urn','crates1','vane0'],.95,3)
    elif k=='station': F(['dome0','beacon0','dome1','tank','dome1','genset'],.76,6,a0=.6); F(['flood','crates0','radar','crates1'],.95,4,a0=.2)
    elif k=='frozen': F(['fmech0','spike1','fmech0','spike0','boulder0','spike2'],.78,6,a0=.5); F(['debris0','spike2'],.55,3)
    elif k=='icefield': F(['spike0','boulder0','spike1','crystal0','spike2','boulder1'],.90,int(r*.8),j=.5); s.fx.append({'k':'mist','x':x,'z':z,'r':8})
    elif k=='foundry': F(['smelter0','gear0','chimney0','pipes_x','chimney1','urn','gear1','pipes_z'],.80,8,a0=.4); F(['urn','lantern','anvil'],.55,4,a0=.7); glow('glow_warm',r*.5,.35)
    elif k=='vents': F(['vent0','vent1','vent2','crystal0'],.80,int(r*.6),j=.5); glow('glow_warm',r*.5,.35)
    elif k=='titan': F(['statue0','lantern','statue0','lantern','statue0','lantern'],.74,6,a0=.5); F(['gear0','colb0','chimney1'],.95,3)
    elif k=='garden': F(['tree_b0','bush1','tree_b1','flower2','tree_b2','bush0'],.82,int(r*.8),j=.3); F(['urn','lantern'],.55,4,a0=.8); s.fx.append({'k':'fireflies','x':x,'z':z,'r':r})
    elif k=='rotunda': s.put('rotunda0',x-r*.45,z-r*.45); F(['col0','lantern','col1','urn'],.78,8,a0=.2); glow('glow_cyan',r*.5,.3)
    elif k=='shrooms': F(['tree_a0','tree_a2','tree_a1','tree_a3'],.84,int(r*.65),j=.4); F(['bush0','bush2','crystal2'],.62,6)
    elif k=='orbit': F(['obelisk0','statue0','obelisk1','statue0'],.72,6,a0=.5); F(['lantern','colb0'],.92,6); rune()
    # ---- cámaras de mazmorra
    elif k=='tomb': rune(); F(['col0','statue0','col1','urn','colb0','sarc0'],.85,10); F(['brazier'],.62,4,a0=.8)
    elif k=='icecave': F(['spike0','spike1','boulder0','crystal0','spike2','crystal1'],.90,int(r*.8),j=.5); F(['beacon0'],.62,3,a0=.5); s.fx.append({'k':'mist','x':x,'z':z,'r':8})
    elif k=='forgehall': F(['smelter0','col0','vent1','gear0','col1','chimney1'],.86,8); F(['brazier','anvil'],.62,4,a0=.6); glow('glow_warm',r*.6,.35)
    elif k=='sanct': rune(); F(['col0','crystal0','col1','statue0','lantern','obelisk0'],.84,10)
class Trace:
    """graba las órdenes de dress() para que el generador de contratos del juego (scripts/world/map_gen.gd) monte los mismos lugares; r=12 de referencia"""
    def __init__(s,z,K): s.zone,s.K,s.o=z,K,[]; s.rng=__import__('numpy').random.RandomState(5); s.deco=[]; s.lights=[]; s.fx=[]
    def ring(s,ids,x,z,r,n,a0=0.0,j=.25,link=2.4): s.o.append(['r',list(ids),round(r/12,3),int(n),a0,j])
    def put(s,pid,x,z,*a,**k): s.o.append(['p',pid,round(x/12,3),round(z/12,3)]); return True
    def room(s,x,z,hx,hz,wx,wz): s.o.append(['m',round(hx/12,3),round(hz/12,3),wx,wz])
    def scatter(s,*a,**k): pass
    def done(s): return s.o+[['d',d[0]] for d in s.deco]+[['l',l['k'],round(l['x']/12,3),round(l['z']/12,3),l['h'],round(l['s']/12,3),l['a']] for l in s.lights]+[['f',f['k']] for f in s.fx]
# zonas 1 y 2: mismos campos que KITS para los contratos
OLD={0:dict(big=['mount0','mount1','mount2'],mid=['cliff2','cliffm2','cliffm1','cliff1'],low=['cliff0','cliffm0','rockm2','boulder1'],sm=['rockm0','rockm1','boulder0','rock7_1'],tree=[f'tree_a{i}' for i in range(5)]+[f'tree_w{i}' for i in range(4)],feat=[f'spire{i}' for i in range(4)]+['tendril0','tendril1','mound0'],fl=['fungus0','fungus1','fungus2','fern0','fern1'],nt=48,nf=26,nb=50,ng=140,glow={}),
     1:dict(big=['mount0','mount1','mount2'],mid=['cliff2','cliffm2','cliffm1','cliff1'],low=['cliff0','cliffm0','rockm2','boulder1'],sm=['rockm0','rockm1','boulder0','rock7_1'],tree=[f'tree_a{i}' for i in range(5)]+[f'tree_g{i}' for i in range(4)]+[f'tree_w{i}' for i in range(4)],feat=['rock7_0','rock7_2','rock9_0','rock9_1','stump0','log1','crystal0'],fl=['flower0','flower1','flower2','fern0','fern2'],nt=56,nf=24,nb=56,ng=150,glow={})}
GLOW={'lantern':W(1.7,2.6,.6),'torch':W(1.3,2.8,.6),'brazier':W(1.0,3.2,.6),'flood':CY(3.6,3.2,.5),'pylon_cy':CY(1.8,3,.5),'pylon_vi':VI(1.8,3,.5),'pylon_or':W(1.8,3,.5),'reactor':CY(2,6,.5),'crystal0':CY(1.2,3),'crystal2':CY(1.2,3),'crystal1':VI(1.2,3),'crystal3':VI(1.2,3)}
KINDS=['landing','camp','outpost','lab','bunker','fort','prison','plaza','temple','ruins','crater','quarry','seal','throne']
PK={0:['icor','nest','spires','cocoons','hive'],1:['glade','hive'],2:['oasis','bones','wreck','nomad','circle','crystals','grove'],3:['station','frozen','icefield','circle','crystals','grove'],4:['foundry','vents','titan','circle','crystals'],5:['garden','rotunda','shrooms','orbit','circle','crystals','grove']}
if __name__=='__main__':
    from opspecs import THEMES, ZTHEMES
    from opgen import Gen
    kits={**OLD,**KITS}; rec={}
    for z in range(6):
        rec[z]={}
        for k in KINDS+PK[z]:
            T=Trace(z,kits[z]); (Gen.dress if z<2 else dress)(T,k,0,0,12,k); rec[z][k]=T.done(); assert T.o,(z,k)
        kits[z]={k:v for k,v in {**kits[z],'glow':{**GLOW,**kits[z]['glow']}}.items() if k not in('col','wx','wz','camp','relic','hive','wild','cave')}
    p=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','zones','ops','kits.json'); json.dump({'kits':{str(k):kits[k] for k in sorted(kits)},'recipes':rec,'themes':{str(z):{n:THEMES[n] for n in l} for z,l in ZTHEMES.items()}},open(p,'w'),separators=(',',':')); print('kits ok',{z:len(r) for z,r in rec.items()})
