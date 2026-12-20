#!/usr/bin/env python3
"""Reúne las FUENTES 3D/texturas (todas CC0) de la Zona 02 en godot/zone_src/Zone_02_Forest/sources:
 - Poly Haven (API pública, CC0): rock_face_01/02, boulder_01 (glTF 1k).
 - Espejo CC0 de Kenney/Quaternius (MIRROR, clonar con `git clone --depth 1 https://github.com/beep2bleep/freeassetsbykenneynlandquaternius`).
 - Vegetación/rocas ya procesadas del repo (eclipse/assets/forest: Poly Haven CC0 + vegetación propia del proyecto), sólo lectura.
uso: MIRROR=/ruta/al/espejo python3 stage_sources.py"""
import os, json, shutil, urllib.request
urllib.request.install_opener(urllib.request.build_opener()); _o=urllib.request.build_opener(); _o.addheaders=[('User-Agent','Mozilla/5.0 (asset-fetch)')]; urllib.request.install_opener(_o)
ROOT=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); REPO=os.path.dirname(ROOT)
OUT=f'{ROOT}/zone_src/Zone_02_Forest/sources'; MIRROR=os.environ.get('MIRROR','/home/user/beep2bleep/freeassetsbykenneynlandquaternius')
QD=f'{MIRROR}/FreeModels by Quaternius[Patreon]/Medieval/Updated Modular Dungeon - May 2019/FBX'
QN=f'{MIRROR}/FreeModels by Quaternius[Patreon]/Nature/.Textured Fantasy Nature - Mar 2017'
KG=f'{MIRROR}/Kenny NL Assets/Graveyard Kit (0.2)/Models'; KC=f'{MIRROR}/Kenny NL Assets/Castle Kit (1.0)/Models'
EF=f'{REPO}/eclipse/assets/forest'
def cp(src,dst):
    os.makedirs(os.path.dirname(dst),exist_ok=True); shutil.copy(src,dst)
def get(url,dst):
    if os.path.exists(dst): return
    os.makedirs(os.path.dirname(dst),exist_ok=True); urllib.request.urlretrieve(url,dst)
for a in ['rock_face_01','rock_face_02','boulder_01']:
    d=json.load(urllib.request.urlopen(f'https://api.polyhaven.com/files/{a}'))['gltf']['1k']['gltf']
    get(d['url'],f'{OUT}/polyhaven/{a}/{a}.gltf')
    for k,v in d['include'].items(): get(v['url'],f'{OUT}/polyhaven/{a}/{k}')
for n in ['Column','Column2','Arch','Arch_Door','Wall_Modular','Stairs_Modular','Pedestal','Pedestal2','Statue_Horse','Torch','Floor_Modular','Brick','Decorative_Wall','Vase']: cp(f'{QD}/{n}.fbx',f'{OUT}/quaternius_dungeon/{n}.fbx')
for n in ['BigTree','BigTree2','Tree','SmallTree','Bush','BigBush','BiggerBush','Flower','Flower2','Flower3','Mushroom']: cp(f'{QN}/FBX/{n}.fbx',f'{OUT}/quaternius_nature/{n}.fbx')
for f in os.listdir(f'{QN}/Blends/Textures'): cp(f'{QN}/Blends/Textures/{f}',f'{OUT}/quaternius_nature/Textures/{f}')
for n in ['pillarObelisk','pillarSquare','lanternSingle','lanternCandle','lanternGlass','crypt','urn','gravestoneBroken','gravestoneRound','borderPillar','debris','fenceBroken','trunk','cross']: cp(f'{KG}/{n}.fbx',f'{OUT}/kenney_graveyard/{n}.fbx')
for n in ['bridge','stairsStone','wall','wallHalf','wallNarrow','wallCorner','wallPillar','towerSquareBase','towerSquareMid','towerSquareArch','wallDoor']: cp(f'{KC}/{n}.fbx',f'{OUT}/kenney_castle/{n}.fbx')
for n in ['atree','gtree','wtree','bush','fern2','tuft1','tuft2','rock7','rock9','rocks1','stump','trunk','statue']: cp(f'{EF}/props/{n}.glb',f'{OUT}/project_props/{n}.glb')
for n in ['grass_d','forest_d','mud_d','sand_d','rock_d','moss_d','cobble_d','brick_d']: cp(f'{EF}/tex/{n}.jpg',f'{OUT}/textures/{n}.jpg')
lic={'quaternius_dungeon':'CC0 1.0 (Quaternius)','quaternius_nature':'CC0 1.0 (Quaternius)','kenney_graveyard':'CC0 1.0 (Kenney)','kenney_castle':'CC0 1.0 (Kenney)','polyhaven':'CC0 1.0 (Poly Haven)','project_props':'CC0 (Poly Haven procesados) + vegetación propia del proyecto','textures':'CC0 (Poly Haven)'}
json.dump(lic,open(f'{OUT}/LICENSES.json','w'),indent=1,ensure_ascii=False)
print('ok',sum(len(f) for _,_,f in os.walk(OUT)),'archivos')
