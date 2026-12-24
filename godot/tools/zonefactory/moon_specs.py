# LUNAS: cada mazmorra (d1-d18) es un pequeño cuerpo celeste propio: superficie abierta al espacio (aterrizaje, cráteres) -> esclusa -> cámaras interiores.
# Arte: zones/Zone_07_Moons (tools/objfactory/moons.py + planet_pack.py 7). Lo usan opspecs.py (datos) y opgen.py (estilo `moon`).
# Seña de la luna k: props s<k>_0..3. `fam` = familia de paredes (cliff cráteres, cliffm estratos, cliffc agujas). `floor` = capa del suelo de las cámaras.
import math
KIND={'entry':'mland','cofre':'mvault','heart':'mheart'}
MOONS={}; ZN={}
W=lambda h,s,a=.5:('glow_warm',h,s,a); CY=lambda h,s,a=.5:('glow_cyan',h,s,a); VI=lambda h,s,a=.5:('glow_violet',h,s,a)
SIG_GLOW={1:W(1.2,3),2:W(2.6,3),3:CY(1.6,3),4:W(1.6,3.4,.6),5:CY(1.2,3,.4),6:CY(1.2,3,.4),7:W(1.6,3,.4),8:CY(1.6,3),9:W(1.4,3.4,.6),10:VI(2,3.2),11:W(1.4,3),12:CY(1.4,3),13:CY(1.4,3),14:CY(2,3.2),15:W(1.4,3.4,.6),16:W(1.6,3.2),17:CY(1.6,3.2),18:W(2,3,.45)}
def kit(fam):
    return dict(big=['mount0','mount1','mount2'],mid=[fam+'2',fam+'1',fam+'2','cliff1'],low=[fam+'0','rock1','boulder0',fam+'1'],sm=['rock0','rock2','boulder1','bush1'],cave=['rock0','boulder1','crystal2','bush1'],tree=['rock1'],feat=['crystal0'],fl=['flower0','flower1','pebble_cr2'],nt=0,nf=0,nb=0,ng=46,
        glow={**{f's{k}_':v for k,v in SIG_GLOW.items()},'crystal':CY(1.0,2.6,.4),'lantern':W(2.0,3.0,.6),'lander0':CY(1.4,3.6,.5),'mast0':W(4.4,2.4,.35)})
def moon(m,k,did,name,zone,fam,floor,pois,links,opn,gates,**o):
    MOONS[did]=k; ZN[did]=zone; m(did,name,zone,176,did,{n:(*v,KIND.get(n,'msurf' if n in opn else 'mroom')) for n,v in pois.items()},links,cave=True,style='moon',sig=k,fam=fam,floor=floor,opn=['entry']+opn,gates=gates,veins=3,chests=1,lamp='lantern',keep=[(pois['heart'][0],pois['heart'][1]+9,3.0)]+o.pop('keep',[]),road=1.6,**o)
def specs(m):
    M=lambda *a,**k:moon(m,*a,**k)
    # 1 Umbría: espiral hacia dentro · 2 Velada: cruz simétrica · 4 Brasa: rodeo entre charcos de lava
    M(1,'d1','Nido Profundo',0,'cliffm','dirt',{'entry':(24,150,13),'sup':(66,150,15),'s1':(114,150,16),'s2':(150,110,16),'s3':(148,58,16),'s4':(104,28,16),'cofre':(48,34,11),'heart':(86,88,22)},[('entry','sup',5),('sup','s1',4,[(90,150)]),('s1','s2',5),('s2','s3',5),('s3','s4',5),('s4','cofre',4.5),('s4','heart',5.5)],['sup'],[('sup','s1')])
    M(2,'d2','Cripta del Eclipse',0,'cliffc','stone',{'entry':(88,158,13),'sup':(88,122,14),'s1':(88,82,17),'s2':(34,88,15),'s3':(142,88,15),'s4':(30,38,15),'cofre':(148,38,12),'heart':(88,32,21)},[('entry','sup',5),('sup','s1',4,[(88,104)]),('s1','s2',4.5),('s1','s3',4.5),('s2','s4',4.5),('s4','heart',5),('s3','cofre',4.5),('cofre','heart',5)],['sup'],[('sup','s1')])
    M(4,'d4','Forja Magmática',0,'cliff','moss',{'entry':(152,24,13),'sup':(152,66,15),'s1':(104,66,16),'s2':(58,30,15),'s3':(28,82,16),'s4':(78,114,16),'cofre':(30,142,11),'heart':(136,134,22)},[('entry','sup',5),('sup','s1',4,[(128,66)]),('s1','s2',5),('s2','s3',5),('s3','s4',5),('s3','cofre',4.5),('s4','heart',5.5)],['sup'],[('sup','s1')],ponds=[(94,54,4.5),(38,70,4.5),(66,122,5),(150,146,5),(122,122,4.5),(48,22,4),(142,76,4)])
    # 3 Eco: nudo central con radios · 5 Albor: dos galerías paralelas · 6 Savia: ramas
    M(3,'d3','Caverna Resonante',1,'cliffc','moss',{'entry':(22,50,13),'sup':(46,88,14),'s1':(98,88,18),'s2':(92,34,15),'s3':(146,54,15),'s4':(88,146,15),'cofre':(34,140,11),'heart':(146,124,22)},[('entry','sup',5),('sup','s1',4,[(70,88)]),('s1','s2',5),('s2','s3',5),('s1','s4',5),('s4','cofre',4.5),('s3','heart',5.5),('s4','heart',5.5)],['sup'],[('sup','s1')],ponds=[(88,98,4),(100,28,3.6),(156,46,3.6)])
    M(5,'d5','Glaciar Enterrado',1,'cliffm','moss',{'entry':(156,150,13),'sup':(118,150,14),'s1':(72,150,15),'s2':(26,122,16),'s3':(76,100,15),'s4':(28,64,16),'cofre':(74,44,12),'heart':(134,72,23)},[('entry','sup',5),('sup','s1',4,[(96,150)]),('s1','s2',5),('s2','s3',5),('s2','s4',5),('s4','cofre',5),('s3','heart',5.5),('cofre','heart',5)],['sup'],[('sup','s1')],ponds=[(18,132,4),(148,60,5),(120,86,4),(66,94,3.6)])
    M(6,'d6','Raíces Ancestrales',1,'cliff','dirt',{'entry':(20,20,12),'sup':(60,22,14),'s1':(60,68,16),'s2':(22,104,15),'s3':(64,130,16),'s4':(114,102,16),'cofre':(112,152,11),'heart':(142,46,24)},[('entry','sup',5),('sup','s1',4,[(60,46)]),('s1','s2',5),('s2','s3',5),('s1','s4',5),('s3','cofre',4.5),('s3','s4',5),('s4','heart',5.5)],['sup'],[('sup','s1')],ponds=[(50,60,4),(152,36,5),(72,138,4)])
    # 7 Osario: avenida con tumbas · 11 Vitria: zigzag · 12 Aljibe: anillo alrededor del lago
    M(7,'d7','Necrópolis de Arena',2,'cliffm','stone',{'entry':(18,88,12),'sup':(50,88,14),'s1':(98,88,16),'s2':(80,34,14),'s3':(80,142,14),'s4':(130,34,15),'cofre':(128,146,11),'heart':(148,92,21)},[('entry','sup',5),('sup','s1',4,[(74,88)]),('s1','s2',4.5),('s1','s3',4.5),('s2','s4',4.5),('s3','cofre',4.5),('s4','heart',5),('cofre','heart',4.5)],['sup'],[('sup','s1')])
    M(11,'d11','Hormiguero de Vidrio',2,'cliffc','dirt',{'entry':(24,22,12),'sup':(24,62,14),'s1':(74,62,14),'s2':(70,112,15),'s3':(26,148,14),'s4':(116,110,15),'cofre':(118,58,11),'heart':(148,148,21)},[('entry','sup',5),('sup','s1',4,[(48,62)]),('s1','s2',5),('s2','s3',5),('s2','s4',5),('s4','cofre',4.5),('s4','heart',5.5)],['sup'],[('sup','s1')])
    M(12,'d12','Cisterna de los Reyes',2,'cliff','stone',{'entry':(62,158,12),'sup':(24,146,14),'s1':(24,96,15),'s2':(34,48,15),'s3':(86,26,15),'s4':(138,40,15),'cofre':(156,90,11),'heart':(128,140,22)},[('entry','sup',5),('sup','s1',4,[(24,122)]),('s1','s2',4.5),('s2','s3',4.5),('s3','s4',4.5),('s4','cofre',4.5),('cofre','heart',5),('s1','heart',4.5,[(60,112),(94,124)])],['sup'],[('sup','s1')],ponds=[(88,78,22),(60,66,7),(112,60,8),(116,96,7),(138,150,4),(14,88,3.6)])
    # 8 Sima: dos orillas y puentes sobre el vacío · 13 Dique: naves industriales · 14 Vitral: planta de catedral
    M(8,'d8','Abismo de Hielo',3,'cliffc','moss',{'entry':(18,88,12),'sup':(50,88,14),'s1':(50,36,15),'s2':(104,36,15),'s3':(50,140,15),'s4':(104,140,15),'cofre':(154,30,11),'heart':(140,90,22)},[('entry','sup',5),('sup','s1',4,'z'),('s1','s2',4,'x'),('sup','s3',4,'z'),('s3','s4',4,'x'),('s2','cofre',4.5),('s2','heart',5),('s4','heart',5)],['sup'],[],rim=6)
    M(13,'d13','Hangar de los Titanes',3,'cliffm','stone',{'entry':(22,152,13),'sup':(22,110,15),'s1':(72,110,17),'s2':(68,56,15),'s3':(120,54,16),'s4':(124,106,16),'cofre':(24,42,11),'heart':(146,152,20)},[('entry','sup',6),('sup','s1',4,[(46,110)]),('s1','s2',5.5),('s2','cofre',4.5),('s2','s3',5.5),('s3','s4',5.5),('s1','s4',5.5),('s4','heart',5.5)],['sup'],[('sup','s1')])
    M(14,'d14','Catedral de la Aurora',3,'cliffc','stone',{'entry':(88,16,12),'sup':(88,46,13),'s1':(88,86,14),'s2':(42,86,13),'s3':(134,86,13),'s4':(88,118,12),'cofre':(26,126,11),'heart':(88,152,19)},[('entry','sup',5),('sup','s1',4,[(88,66)]),('s1','s2',4.5),('s1','s3',4.5),('s1','s4',5),('s2','cofre',4.5),('s4','heart',5),('s3','heart',4.5,[(136,128)])],['sup'],[('sup','s1')])
    # 9 Crisol: cadena de producción en bucle · 15 Fumara: islas en un mar de lava · 16 Matriz: serpentín
    M(9,'d9','Fundición Primordial',4,'cliffm','stone',{'entry':(158,20,12),'sup':(124,22,14),'s1':(76,22,14),'s2':(28,38,15),'s3':(24,92,15),'s4':(38,146,15),'cofre':(98,154,11),'heart':(98,90,24)},[('entry','sup',5),('sup','s1',4,[(100,22)]),('s1','s2',5),('s2','s3',5),('s3','s4',5),('s3','heart',5.5),('s4','cofre',4.5),('cofre','heart',5)],['sup'],[('sup','s1')],ponds=[(20,30,4),(110,78,5),(88,104,5),(30,154,4)])
    M(15,'d15','Tubos de Lava',4,'cliff','dirt',{'entry':(20,20,12),'sup':(22,60,14),'s1':(72,60,14),'s2':(72,114,15),'s3':(124,60,14),'s4':(156,22,12),'cofre':(22,122,11),'heart':(138,132,23)},[('entry','sup',5),('sup','s1',4,'x'),('s1','s2',4,'z'),('s1','s3',4,'x'),('s3','s4',4.5),('s3','heart',4,'z'),('s2','cofre',4,'x'),('s2','heart',4,'x')],['sup'],[],sea=True,rim=4)
    M(16,'d16','Sala de los Moldes',4,'cliffc','moss',{'entry':(20,158,12),'sup':(22,118,13),'s1':(22,70,15),'s2':(66,34,15),'s3':(72,94,15),'s4':(116,60,16),'cofre':(74,146,11),'heart':(142,126,22)},[('entry','sup',5),('sup','s1',4,[(22,94)]),('s1','s2',5),('s1','s3',5),('s2','s4',5),('s3','cofre',4.5),('s4','heart',5.5),('cofre','heart',4.5)],['sup'],[('sup','s1')],ponds=[(14,62,4),(108,52,4),(152,138,5)])
    # 10 Umbral: salas sueltas unidas por puentes · 17 Espora: caverna orgánica ancha · 18 Cronia: esfera de reloj
    M(10,'d10','Santuario del Vacío',5,'cliffc','moss',{'entry':(88,162,10),'sup':(88,122,14),'s1':(40,122,13),'s2':(20,76,12),'s3':(34,28,14),'s4':(136,122,13),'cofre':(158,78,11),'heart':(98,62,22)},[('entry','sup',4,'z'),('sup','s1',4,'x'),('s1','s2',4,'z'),('s2','s3',4,'z'),('sup','s4',4,'x'),('s4','cofre',4,'z'),('s3','heart',4,'x'),('cofre','heart',4,'x')],['sup'],[],rim=4)
    M(17,'d17','Micelio Abisal',5,'cliff','dirt',{'entry':(158,26,12),'sup':(122,26,15),'s1':(74,26,17),'s2':(26,46,15),'s3':(28,96,16),'s4':(76,106,18),'cofre':(26,148,12),'heart':(132,130,24)},[('entry','sup',6),('sup','s1',4,[(98,26)]),('s1','s2',7),('s2','s3',7),('s1','s4',7),('s3','cofre',6),('s3','s4',7),('s4','heart',7)],['sup'],[('sup','s1')],ponds=[(66,98,4.5),(144,142,5),(120,118,4.5),(20,104,4)])
    M(18,'d18','Relojería Astral',5,'cliffm','stone',{'entry':(62,160,11),'sup':(22,146,13),'s1':(22,96,14),'s2':(34,40,14),'s3':(92,20,14),'s4':(150,42,14),'cofre':(158,100,11),'heart':(92,92,23)},[('entry','sup',5),('sup','s1',4,[(22,121)]),('s1','s2',4.5),('s2','s3',4.5),('s3','s4',4.5),('s4','cofre',4.5),('s4','heart',5),('cofre','heart',5)],['sup'],[('sup','s1')])
def themes(th):
    AM=lambda t,n,g,c,s=(1.0,2.2),v=(4,18): dict(t=t,n=n,g=list(g),c=list(c),s=list(s),v=list(v)); o={}
    DU=AM('dust',36,(2,-5),(1,.95,.85,.45)); 
    def t(n,mod,fog,sky,amb,g,**k):   # g = duotono del suelo; las rocas usan el mismo tono algo más oscuro
        o[n]=th(mod,fog,sky[:3],ground=g,rock=k.pop('rock',[v*.72 for v in g[:3]]+[v*.86 for v in g[3:6]]+[g[6]]),veg=k.pop('veg',g),**k); o[n]['mood'].update(amb=amb,sky=sky)
    t('d1',[.92,.80,.68],[.60,.36,.12,.18],[.03,.015,.02,.34,.17,.08],AM('firefly',26,(0,-6),(1,.72,.25,.8)),[.16,.08,.05,.86,.62,.36,.80])
    t('d2',[.74,.70,1],[.34,.24,.66,.18],[.01,.005,.035,.20,.11,.36],AM('dust',40,(0,-8),(.75,.6,1,.6)),[.06,.05,.13,.62,.58,.84,.80],moss=[.10,.05,.20,.62,.44,.92,.8])
    t('d3',[.72,.86,1],[.22,.48,.84,.18],[.005,.02,.06,.07,.24,.46],AM('firefly',24,(0,-4),(.45,.95,1,.8)),[.05,.10,.20,.60,.78,.95,.80],moss=[.03,.16,.28,.40,.86,1,.8],water=[.02,.16,.30,.40,.90,1,.8])
    t('d4',[1,.80,.68],[.86,.30,.08,.20],[.03,.005,.005,.42,.12,.04],AM('dust',44,(3,-16),(1,.55,.2,.8)),[.09,.06,.06,.62,.50,.46,.88],moss=[.14,.05,.04,.74,.42,.30,.85],water=[.62,.06,0,1,.80,.18,.95])
    t('d5',[.88,.95,1],[.72,.88,1,.16],[.02,.05,.10,.30,.52,.70],AM('dust',60,(0,10),(.95,.98,1,.75)),[.30,.42,.58,.96,.99,1,.88],moss=[.26,.52,.74,.86,.98,1,.85],water=[.10,.36,.60,.74,.95,1,.8])
    t('d6',[.80,.94,.80],[.26,.62,.34,.18],[.005,.03,.025,.10,.32,.20],AM('firefly',30,(0,-5),(.65,1,.45,.85)),[.10,.09,.05,.68,.70,.44,.80],moss=[.04,.16,.06,.46,.92,.50,.8],water=[.03,.24,.12,.45,1,.60,.75])
    t('d7',[.98,.88,.74],[.76,.54,.28,.18],[.04,.02,.03,.50,.28,.14],AM('dust',60,(16,3),(1,.86,.58,.6)),[.24,.14,.08,.98,.80,.54,.82])
    t('d11',[1,.88,.68],[.96,.58,.18,.18],[.04,.02,.005,.48,.24,.05],AM('dust',44,(4,6),(1,.8,.4,.7)),[.22,.11,.04,1,.76,.40,.85])
    t('d12',[.80,.97,.97],[.18,.64,.62,.18],[0,.03,.05,.05,.34,.36],AM('firefly',22,(0,-5),(.5,1,.95,.7)),[.10,.20,.20,.76,.90,.82,.80],water=[.02,.28,.34,.44,.96,.90,.8])
    t('d8',[.72,.86,1],[.24,.50,.92,.18],[0,.01,.05,.03,.16,.42],AM('dust',56,(0,12),(.8,.95,1,.7)),[.10,.20,.38,.72,.88,1,.85],moss=[.05,.24,.46,.50,.86,1,.85])
    t('d13',[.88,.93,1],[.46,.54,.70,.14],[.01,.015,.03,.14,.20,.32],DU,[.16,.17,.21,.80,.82,.88,.72],stone=[.12,.15,.22,.78,.84,.92,.72])
    t('d14',[.80,1,.95],[.24,.84,.62,.16],[.01,.02,.07,.10,.48,.42],AM('dust',50,(0,8),(.8,1,.95,.75)),[.24,.34,.44,.88,.98,.98,.82])
    t('d9',[1,.86,.76],[.88,.36,.12,.18],[.04,.015,.01,.40,.14,.05],AM('dust',50,(3,-18),(1,.6,.25,.85)),[.12,.07,.06,.74,.52,.42,.82],stone=[.10,.07,.07,.66,.48,.40,.82])
    t('d15',[1,.95,.68],[.90,.70,.12,.18],[.05,.03,.005,.52,.30,.03],AM('dust',44,(3,-14),(1,.9,.4,.8)),[.18,.15,.05,.92,.84,.42,.80],rock=[.08,.07,.07,.52,.47,.38,.82])
    t('d16',[.97,.84,.93],[.72,.28,.52,.16],[.035,.01,.03,.34,.10,.24],AM('dust',40,(1,-8),(1,.7,.7,.6)),[.16,.09,.13,.82,.64,.74,.82],moss=[.20,.10,.14,.88,.66,.72,.8],water=[.62,.10,.02,1,.72,.34,.95])
    t('d10',[.82,.78,1],[.42,.26,.90,.16],[.005,0,.03,.14,.05,.34],AM('firefly',26,(0,-8),(.8,.6,1,.85)),[.12,.09,.28,.70,.66,.98,.82],moss=[.10,.06,.30,.60,.50,1,.85])
    t('d17',[.78,1,.92],[.18,.80,.60,.18],[0,.03,.04,.04,.32,.30],AM('firefly',44,(3,-5),(.6,1,.9,.85)),[.06,.16,.18,.58,.86,.76,.82],water=[.02,.26,.24,.44,1,.80,.8])
    t('d18',[1,.94,.98],[.80,.64,.84,.12],[.03,.015,.06,.40,.24,.42],AM('firefly',20,(0,-4),(1,.86,.5,.8)),[.26,.20,.32,.96,.88,.94,.80],stone=[.30,.22,.20,1,.92,.76,.75])
    PL=[(.62,.42,.74),(.34,.66,.38),(.92,.68,.34),(.62,.84,.98),(.92,.36,.16),(.66,.56,.98)]   # planeta en el cielo
    for n in o: z=ZN[n]; o[n]['mood']['pl']=[*PL[z],2.6]
    return o
def dress(s,n,x,z,r,k):
    g=s.sp['sig']; S=[f's{g}_{i}' for i in range(4)]; F=lambda ids,q,c,**o:s.ring(ids,x,z,r*q,c,**o); glow=lambda q,a:s.lights.append({'k':SIG_GLOW[g][0],'x':x,'z':z,'h':.4,'s':q,'a':a}); arch=lambda i:(s.A[i].get('col') or [0])[0]=='arch'; P=[i for i in S if not arch(i)]
    cr=lambda c,q:[s.put('pebble_cr%d'%s.rng.randint(3),x+r*q*s.rng.uniform(-1,1),z+r*q*s.rng.uniform(-1,1),0.4,col=False) for _ in range(c)]
    if k=='mland': s.put('lander0',x-r*.50,z-r*.50,1.0,force=True); F(['solar0','mast0','crates0','lantern','rover0','flood','crates1'],.80,7,a0=.35); cr(3,.8)
    elif k=='msurf': F(['mast0','boulder0','solar0',P[0],'rock1','crystal0','lantern'],.82,7,a0=.5); cr(7,.8)
    elif k=='mroom':
        q=int(n[1]); i=(q-1)%len(P); F([P[i],'lantern',P[(i+1)%len(P)],'bush1',P[i],'crystal%d'%(q%4)],.84,9,a0=.4*q,j=.3); glow(r*.5,.28); cr(2,.5)
        if q%2: F([P[(i+2)%len(P)],'rock0'],.60,2,a0=1.0*q)
    elif k=='mvault': F([P[-1],'crates1','lantern',P[0],'tank','crates2'],.76,6,a0=.6); glow(r*.6,.35)
    elif k=='mheart':
        s.deco.append(['rune_big',x,z]); F([P[0],'lantern',P[1],P[2%len(P)],'lantern',P[-1]],.88,12,a0=.2,j=.15); glow(9,.4); cr(3,.6)
        for i in S:
            if arch(i): s.put(i,x,z-r*.92,1.0)
