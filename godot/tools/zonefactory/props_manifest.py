"""Catálogo de sprites de entorno de la Zona 02. Cada entrada genera 1+ trabajos de render (render_props.py).
cat: tree|bush|rock|cliff|ruin|prop|small|bridge|crystal|cave  (define tratamiento de color, sombra y colisión)
col: colisión funcional en metros (círculo r) respecto al ancla; (rx,rz) elipse alineada a ejes del mundo; None = sin colisión."""
import json, sys, math
J=[]
def add(id,src,cat,col=None,**k): J.append(dict(id=id,src=src,cat=cat,col=col,**k))
STONE={'img':'brick_d.jpg','scale':2.5,'tint':[1.9,1.95,1.85]}
STONE2={'img':'cobble_d.jpg','scale':2.0,'tint':[1.5,1.55,1.5]}
ROCKT={'img':'rock_d.jpg','scale':2.2,'tint':[1.25,1.3,1.45]}
# --- árboles (vegetación propia del proyecto: 3 especies x 5/4/4 variaciones de giro y tamaño)
for i,(y,h) in enumerate([(0,10),(70,9),(140,11.5),(215,8.5),(290,10.5)]): add(f'tree_a{i}','project_props/atree.glb','tree',(.55,),h=h,yaw=y)
for i,(y,h) in enumerate([(20,8.5),(110,9.5),(200,7.5),(300,10)]): add(f'tree_g{i}','project_props/gtree.glb','tree',(.5,),h=h,yaw=y)
for i,(y,h) in enumerate([(0,7.5),(95,8.5),(180,7),(270,9)]): add(f'tree_w{i}','project_props/wtree.glb','tree',(.45,),h=h,yaw=y)
# --- arbustos / helechos / hierba / flores / setas
for i,(y,h) in enumerate([(0,1.3),(120,1.6),(240,1.1)]): add(f'bush{i}','project_props/bush.glb','bush',(.45,),h=h,yaw=y)
for i,(y,h) in enumerate([(0,.55),(90,.7),(200,.45),(300,.6)]): add(f'fern{i}','project_props/fern2.glb','small',None,h=h,yaw=y)
for i,(y,h) in enumerate([(0,.7),(90,.9),(200,.6),(300,.8)]): add(f'tuft{i}','project_props/tuft1.glb','small',None,h=h,yaw=y)
for i,(y,h) in enumerate([(30,.7),(130,.9),(250,.6)]): add(f'dry{i}','project_props/tuft2.glb','small',None,h=h,yaw=y)
for i,n in enumerate(['Flower','Flower2','Flower3']):
    add(f'flower{i}',f'quaternius_nature/{n}.fbx','small',None,**({'h':.55+.1*i} if i<2 else {'w':.5}),yaw=40*i)
add('mush0','quaternius_nature/Mushroom.fbx','small',None,h=.45); add('mush1','quaternius_nature/Mushroom.fbx','small',None,h=.7,yaw=140)
# --- rocas
for i,(y,w) in enumerate([(0,2.4),(120,3.4),(240,1.6)]): add(f'rock7_{i}','project_props/rock7.glb','rock',(w*.36,),w=w,yaw=y)
for i,(y,w) in enumerate([(30,2.6),(150,1.7),(260,3.8)]): add(f'rock9_{i}','project_props/rock9.glb','rock',(w*.36,),w=w,yaw=y)
for i,(y,w) in enumerate([(0,4.2),(100,3.0),(200,5.0)]): add(f'rockm{i}','project_props/rocks1.glb','rock',(w*.34,),w=w,yaw=y)
for i,(y,w) in enumerate([(10,3.6),(200,5.2)]): add(f'boulder{i}','polyhaven/boulder_01/boulder_01.gltf','rock',(w*.38,),w=w,yaw=y)
for i,(y,w) in enumerate([(0,.7),(90,.5),(180,.9),(270,.6)]): add(f'pebble{i}','project_props/rock7.glb','small',None,w=w,yaw=y)
add('stump0','project_props/stump.glb','prop',(.5,),w=1.3); add('stump1','project_props/stump.glb','prop',(.45,),w=1.0,yaw=120)
add('log0','project_props/trunk.glb','prop',(1.4,.5),w=4.2,yaw=0); add('log1','project_props/trunk.glb','prop',(.5,1.4),w=3.6,yaw=90)
# --- acantilados / montañas: masas de roca escaneadas (Poly Haven) a gran escala, apiladas por el generador
for i,(y,w) in enumerate([(10,7.5),(130,9.5),(250,11)]): add(f'cliff{i}','polyhaven/boulder_01/boulder_01.gltf','cliff',None,w=w,yaw=y)
for i,(y,w) in enumerate([(30,9),(150,12),(270,14)]): add(f'cliffm{i}','project_props/rocks1.glb','cliff',None,w=w,yaw=y)
for i,(y,w) in enumerate([(0,16),(120,20),(240,24)]): add(f'mount{i}','polyhaven/boulder_01/boulder_01.gltf','cliff',None,w=w,yaw=y)
# --- ruinas (Quaternius/Kenney CC0 con texturas Poly Haven, rotas con booleanas)
add('col0','quaternius_dungeon/Column.fbx','ruin',(.7,),h=4.6,mat=STONE)
add('col1','quaternius_dungeon/Column2.fbx','ruin',(.7,),h=5.2,mat=STONE)
for i,(z,sd) in enumerate([(.45,3),(.62,7),(.30,11)]): add(f'colb{i}','quaternius_dungeon/Column.fbx','ruin',(.7,),h=4.6,mat=STONE,cut={'z':z,'noise':.55,'seed':sd},yaw=60*i)
add('arch0','quaternius_dungeon/Arch.fbx','ruin',('arch',),w=5.2,mat=STONE)
add('arch1','quaternius_dungeon/Arch.fbx','ruin',('arch',),w=5.2,mat=STONE,yaw=90)
add('archb','quaternius_dungeon/Arch.fbx','ruin',('arch',),w=5.2,mat=STONE,cut={'z':.8,'noise':.6,'tx':.2,'seed':4})
for ax,yaw in (('x',0),('z',90)):
    add(f'wall_{ax}','quaternius_dungeon/Wall_Modular.fbx','ruin',('wall',ax),w=4.0,mat=STONE,yaw=yaw)
    for i,(z,sd) in enumerate([(.55,2),(.40,5),(.70,9)]): add(f'wallb_{ax}{i}','quaternius_dungeon/Wall_Modular.fbx','ruin',('wall',ax),w=4.0,mat=STONE,yaw=yaw,cut={'z':z,'noise':.7,'tx':.3*(1 if i%2 else -1),'seed':sd})
for i,y in enumerate([0,90,180,270]): add(f'stairs{i}','kenney_castle/stairsStone.fbx','ruin',('stairs',),w=3.2,mat=STONE2,yaw=y)
add('pedestal0','quaternius_dungeon/Pedestal.fbx','ruin',(.6,),h=1.6,mat=STONE); add('pedestal1','quaternius_dungeon/Pedestal2.fbx','ruin',(.6,),h=1.8,mat=STONE)
add('statue_horse','quaternius_dungeon/Statue_Horse.fbx','ruin',(.9,),h=3.2,mat=STONE)
add('statue_gothic','project_props/statue.glb','ruin',(.7,),h=4.0)
add('obelisk0','kenney_graveyard/pillarObelisk.fbx','ruin',(.6,),h=5.0,mat=ROCKT); add('obelisk1','kenney_graveyard/pillarObelisk.fbx','ruin',(.8,),h=8.0,mat=ROCKT,yaw=45)
#add('tower0','kenney_castle/towerSquareMid.fbx','ruin',(2.0,),w=4.5,mat=STONE2,cut={'z':.6,'noise':.8,'seed':8})
#add('tower1','kenney_castle/towerSquareBase.fbx','ruin',(2.0,),w=4.5,mat=STONE2,cut={'z':.8,'noise':.5,'seed':2},yaw=90)
add('urn','kenney_graveyard/urn.fbx','prop',(.35,),h=1.0,mat=STONE2); add('grave0','kenney_graveyard/gravestoneBroken.fbx','prop',(.4,),h=1.3,mat=STONE2); add('grave1','kenney_graveyard/gravestoneRound.fbx','prop',(.4,),h=1.4,mat=STONE2,yaw=30)
add('debris0','kenney_graveyard/debris.fbx','small',None,w=1.6,mat=STONE2); add('debris1','kenney_graveyard/debris.fbx','small',None,w=1.1,mat=STONE2,yaw=120)
add('lantern','kenney_graveyard/lanternSingle.fbx','prop',(.2,),h=1.9,mat={'img':'rock_d.jpg','scale':1,'tint':[.6,.6,.7]})
add('torch','quaternius_dungeon/Torch.fbx','prop',(.2,),h=1.5)
# --- elementos fantásticos propios (geometría original)
for i,(rgb,sd,n,sz) in enumerate([((.25,.85,.95),1,6,1.0),((.7,.45,1.0),2,5,1.1),((.3,.9,.9),3,4,.7),((.75,.5,1.0),4,3,.55)]): add(f'crystal{i}',None,'crystal',(.6*sz,),proc='crystal',rgb=rgb,seed=sd,n=n,sz=sz)
for i,n in enumerate([7,11]): add(f'reeds{i}',None,'small',None,proc='reeds',n=n,seed=i+3)
add('lily0',None,'small',None,proc='lily',n=3,seed=5); add('lily1',None,'small',None,proc='lily',n=2,seed=9)
add('cavemass','polyhaven/boulder_01/boulder_01.gltf','cliff',None,w=14,yaw=205,compose=1)
add('cavearch','quaternius_dungeon/Arch.fbx','ruin',None,w=4.6,mat=STONE,yaw=0,compose=1)
# --- puentes
add('bridge_x','kenney_castle/bridge.fbx','bridge',('bridge','x'),w=8.0,mat=STONE2,yaw=0); add('bridge_z','kenney_castle/bridge.fbx','bridge',('bridge','z'),w=8.0,mat=STONE2,yaw=90)
if __name__=='__main__':
    json.dump(J,open(sys.argv[1],'w'),indent=1); print(len(J),'trabajos')
