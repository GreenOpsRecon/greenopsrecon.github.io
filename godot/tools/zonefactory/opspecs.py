# DATOS de los mapas de operación: puntos de interés (x,z,radio,ambientación), caminos (a,b,semiancho[,puntos intermedios]), agua, tema.
# Colores de tema: [lo rgb, hi rgb, fuerza] = duotono por luminancia aplicado a suelo/vegetación/roca/ruina/agua.
def th(mod,fog,clear,ground=None,veg=None,rock=None,ruin=None,water=None,leaves=False,**k):
    d={'mood':{'mod':mod,'fog':fog,'clear':clear,'leaves':leaves}}
    for n,v in (('ground',ground),('veg',veg),('rock',rock),('ruin',ruin),('water',water)):
        if v: d[n]=v
    d.update(k); return d
Z1=dict(mod=[.86,.8,.98],fog=[.5,.24,.58,.26],clear=[.045,.02,.06])
THEMES={
 # ---- zona 1 (corrupción)
 'plaza':th([.92,.86,1.0],[.45,.26,.60,.20],[.045,.02,.06],leaves=True),
 'puesto':th([.72,.80,1.0],[.25,.36,.60,.26],[.02,.03,.07],ground=[.05,.07,.13,.58,.68,.84,.62],rock=[.05,.06,.12,.50,.60,.78,.5],veg=[.05,.08,.14,.40,.62,.70,.45]),
 'icor':th([.84,.96,.80],[.32,.60,.18,.26],[.03,.05,.02],ground=[.06,.08,.04,.62,.72,.40,.55],veg=[.07,.10,.03,.66,.86,.32,.55],water=[.10,.26,.02,.72,1,.25,.6]),
 'colmena':th([1.0,.80,.92],[.62,.18,.40,.30],[.07,.015,.045],ground=[.12,.03,.09,.80,.42,.58,.60],rock=[.10,.03,.09,.66,.36,.52,.55],veg=[.16,.03,.14,.95,.42,.72,.40]),
 'capullos':th([.94,.88,.78],[.58,.40,.22,.24],[.05,.03,.02],ground=[.11,.06,.05,.82,.64,.46,.58],veg=[.12,.05,.08,.92,.62,.50,.45]),
 'ceniza':th([1.0,.84,.74],[.62,.30,.16,.28],[.06,.025,.015],ground=[.07,.06,.07,.58,.50,.48,.72],veg=[.08,.05,.05,.62,.40,.32,.65],rock=[.05,.045,.05,.48,.42,.42,.6],leaves=False),
 'templo':th([.80,.84,1.0],[.30,.24,.62,.30],[.025,.02,.07],ground=[.07,.06,.15,.62,.60,.86,.55],ruin=[.08,.07,.16,.72,.70,.95,.35]),
 'grieta':th([.82,.72,1.0],[.48,.16,.80,.34],[.05,.01,.09],ground=[.09,.03,.17,.66,.44,.92,.66],veg=[.10,.02,.20,.72,.40,1,.60],rock=[.07,.03,.15,.54,.40,.82,.6]),
 'trono':th([1.0,.76,.88],[.72,.14,.42,.32],[.08,.01,.05],ground=[.13,.025,.09,.78,.36,.52,.66],rock=[.10,.02,.08,.60,.30,.48,.6],veg=[.18,.02,.14,1,.38,.72,.5]),
 'ruta':th([.96,.82,.86],[.60,.34,.36,.24],[.055,.025,.035],ground=[.10,.05,.07,.76,.56,.54,.48],leaves=True),
 # ---- zona 2 (bosque)
 'bosque':th([.94,.98,1.0],[.5,.7,.75,.12],[.035,.05,.07],leaves=True),
 'bosque_noche':th([.52,.64,.98],[.20,.34,.62,.26],[.01,.02,.05],ground=[.03,.05,.12,.50,.68,.86,.40],veg=[.02,.06,.12,.40,.72,.78,.40]),
 'otono':th([1.0,.92,.82],[.80,.56,.30,.14],[.06,.04,.02],ground=[.13,.08,.03,.90,.72,.38,.50],veg=[.20,.05,.01,1,.66,.18,.72],leaves=True),
 'tormenta':th([.70,.80,.86],[.42,.54,.60,.34],[.03,.045,.055],ground=[.05,.08,.09,.58,.70,.68,.48],veg=[.04,.08,.08,.46,.66,.58,.48],leaves=True),
 'esporas':th([.92,.94,.72],[.66,.66,.22,.34],[.05,.055,.02],ground=[.09,.09,.02,.82,.82,.42,.52],veg=[.08,.12,.02,.84,.90,.34,.55]),
 'dorado':th([1.0,.96,.80],[.90,.74,.36,.14],[.06,.05,.02],veg=[.14,.10,.02,1,.90,.36,.50],leaves=True),
 'pantano':th([.74,.90,.80],[.34,.52,.40,.36],[.02,.045,.035],ground=[.04,.07,.05,.52,.64,.42,.55],veg=[.03,.08,.05,.46,.68,.40,.50],water=[.03,.10,.07,.42,.66,.40,.6]),
 'cristal':th([.80,.92,1.0],[.34,.60,.90,.24],[.02,.04,.08],ground=[.05,.08,.15,.66,.82,.96,.50],veg=[.04,.09,.20,.52,.88,1,.62],rock=[.05,.08,.18,.62,.80,1,.45]),
 'eter':th([.88,.80,1.0],[.60,.40,.86,.26],[.045,.03,.08],ground=[.10,.06,.16,.84,.72,.96,.50],veg=[.14,.04,.20,1,.66,.96,.62]),
 'nevado':th([.88,.95,1.0],[.80,.90,1.0,.26],[.06,.08,.11],ground=[.26,.33,.45,.98,1,1,.72],veg=[.10,.18,.26,.94,.99,1,.62],rock=[.14,.18,.28,.86,.93,1,.55],water=[.10,.26,.42,.74,.93,1,.55]),
 'primigenio':th([.86,1.0,.80],[.36,.66,.28,.26],[.025,.055,.02],ground=[.05,.09,.03,.60,.80,.36,.50],veg=[.03,.10,.02,.56,.92,.28,.55],leaves=True),
}
import planet_specs
from planet_specs import ZTHEMES as _ZT
THEMES.update(planet_specs.themes(th)); ZTHEMES={0:['plaza','puesto','icor','colmena','capullos','ceniza','templo','grieta','ruta'],1:['bosque','bosque_noche','otono','tormenta','esporas','dorado','pantano','cristal','eter','nevado','primigenio'],**_ZT}
S={}
def m(i,name,zone,size,theme,pois,links,**k): S[i]=dict(name=name,zone=zone,size=size,theme=theme,pois=pois,links=links,seed=1000+sum(ord(c)*7**j for j,c in enumerate(i)),**k)
E=lambda x,z,r=9:(x,z,r,'landing')
# ================= ZONA 1
m('c1','Explanada del Eclipse',0,100,'plaza',{'entry':E(82,84),'arena':(42,42,25,'plaza'),'lado1':(82,34,9,'hive'),'lado2':(24,82,10,'camp')},[('entry','arena',5.5),('arena','lado1',4),('arena','lado2',4.5),('lado2','entry',4,[(50,90)])])
m('c2','Puesto avanzado Halcón',0,112,'puesto',{'entry':E(96,98),'rest1':(78,54,15,'outpost'),'rest2':(30,84,15,'lab'),'arena':(32,30,17,'bunker')},[('entry','rest1',4.5),('rest1','arena',4.5),('entry','rest2',4.5,[(66,96)]),('rest2','arena',4)],trees=.6)
m('c3','Charcas de icor',0,112,'icor',{'entry':E(96,96),'glade':(32,78,16,'icor'),'secret_east':(88,38,14,'crater'),'nw_ruin':(30,28,14,'quarry')},[('entry','secret_east',4.5),('entry','glade',4.5,[(66,92)]),('secret_east','nw_ruin',4.5,[(60,24)]),('glade','nw_ruin',4)],ponds=[(18,84,6),(46,64,5),(74,70,5.5),(100,26,5)],veins=2)
m('c4','Bosque de agujas',0,116,'colmena',{'entry':E(98,100),'nw_ruin':(28,30,16,'spires'),'ruins':(78,28,15,'spires'),'bridge':(46,74,16,'spires')},[('entry','bridge',4.5),('bridge','nw_ruin',4.5),('nw_ruin','ruins',4),('ruins','entry',4.5)],hive=2.2,trees=.4)
m('c5','Campo de capullos',0,100,'capullos',{'entry':E(82,86),'rest2':(40,40,20,'cocoons'),'lado':(82,40,10,'camp')},[('entry','rest2',5.5),('rest2','lado',4),('lado','entry',4)],hive=1.6,trees=.7)
m('c6','Paso del río de icor',0,108,'icor',{'entry':E(84,94),'bridge':(54,58,8,'none'),'cabeza':(54,40,17,'fort'),'sur':(48,80,12,'camp')},[('entry','sur',4.5),('sur','bridge',3.2,[(54,68)]),('bridge','cabeza',3.2,[(54,50)])],rivers=[([(-6,64),(24,60),(54,58),(80,56),(114,50)],4.6)],bridges=[(54,58,'z')])
m('c7','Reducto del monolito',0,112,'templo',{'entry':E(92,96),'arena':(54,52,22,'fort'),'norte':(54,14,8,'hive'),'oeste':(14,58,8,'hive'),'este':(98,48,8,'hive')},[('entry','arena',5),('norte','arena',4.5),('oeste','arena',4.5),('este','arena',4.5)])
m('c8','Criadero',0,116,'colmena',{'entry':E(98,100),'ruins':(32,30,15,'incub'),'glade':(30,84,15,'incub'),'cave':(86,36,17,'nest')},[('entry','cave',4.5),('entry','glade',4.5,[(66,98)]),('glade','ruins',4),('ruins','cave',4.5)],hive=1.6,trees=.5)
m('c9','Cráter de impacto',0,120,'ceniza',{'entry':E(18,102),'secret_east':(74,54,27,'crater'),'lado':(72,106,9,'camp'),'lado2':(24,24,9,'quarry')},[('entry','lado',4.5),('lado','secret_east',5.5),('entry','lado2',4,[(14,62)]),('lado2','secret_east',4.5)],trees=.6)
m('c10','Templo hundido',0,120,'templo',{'entry':E(60,16),'ruins':(60,74,28,'temple'),'lado':(18,40,9,'hive'),'lado2':(102,40,9,'hive')},[('entry','ruins',5.5),('entry','lado',4),('entry','lado2',4),('lado','ruins',4),('lado2','ruins',4)])
m('c11','Umbral del nido',0,104,'colmena',{'entry':E(86,90),'cave':(44,40,22,'nest'),'lado':(24,82,9,'cocoons')},[('entry','cave',5),('lado','cave',4),('entry','lado',4)],hive=1.8,trees=.4)
m('c12','Trono de la Reina',0,136,'trono',{'entry':E(116,120,10),'cave':(48,42,28,'throne'),'rest1':(104,54,13,'camp'),'arena':(64,104,14,'plaza')},[('rest1','cave',5.5),('entry','arena',5.5),('rest1','arena',5.5,[(98,82),(82,96)]),('arena','cave',5,[(50,80)]),],hive=2,trees=.4,route=['rest1','arena','entry'],veins=1)
m('c13','Ruta de la plaga',0,136,'ruta',{'entry':E(118,120),'rest2':(66,110,13,'camp'),'glade':(26,88,13,'icor'),'nw_ruin':(30,32,13,'ruins'),'ruins':(78,28,14,'temple'),'secret_east':(112,64,14,'crater')},[('entry','rest2',4.5),('rest2','glade',4.5),('glade','nw_ruin',4.5),('nw_ruin','ruins',4.5),('ruins','secret_east',4.5),('secret_east','entry',4.5),('rest2','ruins',4,[(70,68)])],ponds=[(16,98,5),(48,58,6),(94,92,5)])
m('c14','Falla de la corrupción',0,140,'grieta',{'entry':E(120,122),'arena':(100,78,16,'plaza'),'bridge':(56,62,15,'hive'),'glade':(26,22,15,'cocoons')},[('entry','arena',4.5),('arena','bridge',4.5),('bridge','glade',4.5)],hive=1.4,trees=.7,ponds=[(60,100,7),(94,34,7)])
# ================= ZONA 2
m('f1','Linde del bosque',1,120,'bosque',{'entry':E(18,60),'rest1':(62,60,22,'camp'),'lado1':(102,24,10,'glade'),'lado2':(102,96,10,'ruins')},[('entry','rest1',5.5),('rest1','lado1',4),('rest1','lado2',4),('lado1','lado2',4,[(108,60)])],rivers=[([(-6,96),(30,100),(56,96),(76,104),(84,130)],4)])
m('f2','Estación de campo',1,116,'bosque_noche',{'entry':E(98,100),'arena':(82,46,16,'outpost'),'rest2':(32,86,15,'lab'),'glade':(34,30,16,'bunker')},[('entry','arena',4.5),('arena','glade',4.5),('glade','rest2',4),('rest2','entry',4.5,[(66,98)])],trees=1.2)
m('f3','Emisores del barranco',1,116,'otono',{'entry':E(98,102),'bridge':(56,64,15,'quarry'),'ruins':(82,26,15,'ruins'),'nw_ruin':(28,30,15,'temple')},[('entry','bridge',4.5),('bridge','nw_ruin',4.5),('nw_ruin','ruins',4.5),('ruins','entry',4.5,[(98,62)])])
m('f4','Colina de la baliza',1,120,'dorado',{'entry':E(20,20),'arena':(74,76,22,'fort'),'norte':(100,26,10,'ruins'),'oeste':(24,72,9,'glade'),'este':(60,18,9,'ruins')},[('entry','este',4.5),('este','norte',4.5),('norte','arena',5),('entry','oeste',4.5),('oeste','arena',4.5)],ponds=[(52,46,6)])
m('f5','Claro de las esporas',1,124,'esporas',{'entry':E(104,24),'rest1':(44,78,25,'camp'),'lado':(104,100,10,'glade'),'fondo':(28,24,10,'glade')},[('entry','rest1',5,[(78,38)]),('rest1','lado',4.5),('fondo','rest1',4),('entry','lado',4,[(114,62)])],ponds=[(82,68,6)])
m('f6','Santuario del guardián',1,120,'cristal',{'entry':E(60,106),'secret_east':(60,34,24,'temple'),'lado':(20,84,9,'glade'),'lado2':(100,84,9,'crystals')},[('entry','secret_east',5),('entry','lado',4),('entry','lado2',4),('lado','secret_east',4,[(20,50)]),('lado2','secret_east',4,[(100,50)])])
m('f7','Corazón de la Colmena',1,136,'tormenta',{'entry':E(118,120),'arena':(74,76,19,'fort'),'rest2':(34,112,14,'lab'),'glade':(26,62,14,'bunker'),'secret_east':(96,30,22,'throne')},[('entry','arena',5),('arena','rest2',4.5),('rest2','glade',4.5),('glade','arena',4.5),('arena','secret_east',5)])
m('f8','Cultivo de éter',1,132,'eter',{'entry':E(66,66,11),'rest2':(66,20,14,'glade'),'glade':(108,98,15,'glade'),'nw_ruin':(24,98,14,'quarry')},[('entry','rest2',4.5),('entry','glade',4.5),('entry','nw_ruin',4.5)],veins=2,ponds=[(92,46,6),(40,46,6),(66,98,6)])
m('f9','Prisión del puesto',1,104,'tormenta',{'entry':E(86,90),'glade':(42,42,21,'prison'),'lado':(84,42,10,'outpost')},[('entry','glade',5.5),('entry','lado',4),('lado','glade',4)])
m('f10','Nodo de datos',1,112,'bosque_noche',{'entry':E(92,96),'arena':(52,50,23,'lab'),'oeste':(14,72,8,'glade'),'este':(98,46,8,'ruins')},[('entry','arena',5),('oeste','arena',4.5),('este','arena',4.5)],trees=1.2)
m('f11','Vado del río',1,108,'pantano',{'entry':E(86,94),'bridge':(54,56,12,'none'),'norte':(48,24,14,'ruins'),'sur':(50,84,12,'camp')},[('entry','sur',4.5),('sur','bridge',3.4,[(54,68)]),('bridge','norte',3.4,[(54,44)])],rivers=[([(-6,50),(26,52),(54,56),(84,60),(114,66)],4.4)],bridges=[(54,56,'z')],ponds=[(84,30,8),(20,80,6)])
m('f12','Ruinas de caza',1,104,'primigenio',{'entry':E(86,90),'ruins':(44,42,23,'ruins'),'lado':(22,84,9,'glade')},[('entry','ruins',5),('lado','ruins',4),('entry','lado',4)],trees=1.2)
m('f13','Línea de suministro',1,116,'nevado',{'entry':E(98,100),'ruins':(82,34,16,'outpost'),'nw_ruin':(32,32,15,'incub'),'glade':(34,86,15,'quarry')},[('entry','ruins',4.5),('ruins','nw_ruin',4.5),('nw_ruin','glade',4.5),('glade','entry',4.5,[(66,98)])])
m('f14','Carretera del convoy',1,140,'otono',{'entry':E(122,122,11),'rest2':(26,30,14,'outpost'),'mitad':(66,60,13,'ruins'),'cruce':(104,72,12,'camp'),'lado':(44,104,10,'glade')},[('rest2','mitad',5.5,[(50,34)]),('mitad','cruce',5.5,[(82,72)]),('cruce','entry',5.5,[(100,98)]),('mitad','lado',4),('lado','entry',4,[(80,118)])],route=['rest2','mitad','cruce','entry'],road=3.0)
m('f15','Senda del norte',1,136,'nevado',{'entry':E(118,120),'rest2':(66,108,13,'camp'),'glade':(26,86,13,'glade'),'nw_ruin':(30,30,13,'temple'),'ruins':(78,28,14,'ruins'),'bridge':(110,62,13,'quarry')},[('entry','rest2',4.5),('rest2','glade',4.5),('glade','nw_ruin',4.5),('nw_ruin','ruins',4.5),('ruins','bridge',4.5),('bridge','entry',4.5),('rest2','ruins',4,[(68,68)])],ponds=[(48,58,6),(92,90,5)])
m('f16','Fractura del éter',1,136,'eter',{'entry':E(20,118),'arena':(56,92,16,'plaza'),'bridge':(60,42,15,'glade'),'ruins':(114,24,15,'ruins')},[('entry','arena',4.5),('arena','bridge',4.5),('bridge','ruins',4.5,[(92,46)])],ponds=[(86,74,8)])
m('f17','Raíz del mundo',1,136,'primigenio',{'entry':E(114,118,10),'cave':(48,42,28,'throne'),'rest1':(106,58,12,'seal'),'arena':(66,104,13,'seal'),'glade':(20,88,12,'seal')},[('entry','rest1',5),('entry','arena',5),('arena','glade',4.5),('rest1','cave',5),('arena','cave',5),('glade','cave',4.5)],trees=1.2)
# ================= ZONAS ABIERTAS (208x208 m): todos los puntos de interés, sellos + altar del jefe final
HEAL=lambda n,l,tx,p,dx,dz:(p,dx,dz,{'id':n,'r':3.0,'label':l,'text':tx,'heal':1}); TXT=lambda n,l,tx,p,dx,dz:(p,dx,dz,{'id':n,'r':3.0,'label':l,'text':tx})
m('z1','Plaza del Eclipse',0,208,'plaza',{'entry':E(182,186,11),'rest1':(152,158,13,'outpost'),'arena':(112,126,20,'plaza'),'bridge':(92,92,7,'none'),'puente2':(166,92,7,'none'),'rest2':(66,172,13,'lab'),'glade':(30,140,14,'icor'),
  'secret_east':(184,124,14,'crater'),'ruins':(58,56,16,'temple'),'nw_ruin':(24,24,12,'spires'),'guarida':(106,38,22,'throne'),'cave':(154,44,14,'cocoons'),'cripta':(188,28,11,'ruins'),'forja':(24,184,11,'crater'),'sello1':(24,82,10,'seal'),'sello2':(134,72,9,'seal'),'sello3':(112,182,10,'seal')},
 [('entry','rest1',4.5),('rest1','arena',4.5),('arena','bridge',3.4,[(94,108)]),('bridge','ruins',3.4,[(90,76)]),('arena','glade',4.5),('arena','rest2',4.5),('rest2','glade',4),('rest2','forja',4),('rest1','sello3',4),('sello3','rest2',4),('rest1','secret_east',4.5),('secret_east','puente2',3.4,[(168,106)]),('puente2','sello2',3.4,[(160,78)]),('puente2','cave',3.4,[(166,74)]),('sello2','guarida',4),('cave','guarida',4.5),('cave','cripta',4),('ruins','guarida',4.5),('ruins','nw_ruin',4),('ruins','sello1',4),('sello1','nw_ruin',4)],
 rivers=[([(-6,104),(40,98),(92,92),(130,94),(166,92),(214,84)],4.2)],bridges=[(92,92,'z'),(166,92,'z')],ponds=[(16,148,5),(42,150,4),(20,128,4),(196,136,4),(74,132,6)],wild=13,trees=1.0,hive=1.3,veins=1,seals=['sello1','sello2','sello3'],altar='guarida',foes=3,chestpois=['nw_ruin','secret_east','cripta','forja','rest2'],
 inter=[HEAL('camp1','Puesto avanzado','Botiquines de campaña intactos. Recuperas fuerzas.','rest1',0,3),TXT('obelisk','Monolito del Eclipse','Venas de la colmena perforan la piedra. Las runas parpadean: «La sombra se alimenta de la luz.»','arena',0,-5),TXT('pod','Cápsula de escape','Registro de a bordo: «La Reina duerme al norte. Tres sellos de biomasa protegen su trono.»','secret_east',-4,2)])
m('z2','Bosque de las Ruinas',1,208,'bosque',{'entry':E(30,184,11),'rest1':(62,158,13,'camp'),'arena':(104,122,20,'plaza'),'bridge':(104,86,7,'none'),'puente2':(40,82,7,'none'),'ruins':(150,52,17,'temple'),'nw_ruin':(28,30,13,'ruins'),'cave':(64,38,12,'glade'),
  'glade':(176,142,14,'glade'),'rest2':(150,174,13,'outpost'),'secret_east':(186,74,13,'glade'),'guarida':(104,34,22,'throne'),'glaciar':(188,188,11,'ruins'),'raices':(148,122,10,'hive'),'sello1':(24,130,10,'seal'),'sello2':(110,182,10,'seal'),'sello3':(186,28,10,'seal')},
 [('entry','rest1',4.5),('rest1','arena',4.5),('rest1','sello1',4),('sello1','puente2',3.4,[(38,100)]),('puente2','nw_ruin',3.4,[(38,64)]),('nw_ruin','cave',4),('cave','guarida',4.5),('arena','bridge',3.4,[(104,102)]),('bridge','guarida',3.4,[(104,70)]),('guarida','ruins',4.5),('ruins','sello3',4),('ruins','secret_east',4),('arena','raices',4),('raices','glade',4),('glade','rest2',4.5),('rest2','glaciar',4),('rest2','sello2',4),('sello2','rest1',4),('sello2','arena',4)],
 rivers=[([(-6,78),(40,82),(104,86),(150,98),(214,106)],4.2)],bridges=[(104,86,'z'),(40,82,'z')],ponds=[(192,154,6),(76,184,5),(66,112,6),(136,146,5)],wild=13,trees=1.35,veins=1,seals=['sello1','sello2','sello3'],altar='guarida',foes=3,chestpois=['nw_ruin','secret_east','glaciar','raices','rest2'],
 inter=[HEAL('camp1','Fogata de descanso','Descansas junto al fuego. Recuperas fuerzas.','rest1',0,3),TXT('obelisk','Monolito del Eclipse','Las runas despiertan... «Lo que cae en la sombra renace en la luz del eclipse.»','arena',0,-5),HEAL('altar_claro','Altar del claro','Un viejo altar cubierto de musgo. Te sientes en calma.','glade',0,3)])
planet_specs.specs(m,HEAL,TXT)
import moon_specs   # mazmorras d1-d18: cada una en su luna
moon_specs.specs(m); THEMES.update(moon_specs.themes(th))
SPECS=S
