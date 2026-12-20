# Copia los resultados generados (art_out, fx_out, lay_out) a la estructura de carpetas de la zona.
# uso: python3 install.py ART_OUT FX_OUT LAY_OUT   (ejecutar desde godot/)
import sys, os, shutil, json
A,F,L=sys.argv[1:4]; Z='zones/Zone_02_Forest'
for d in 'Scene Terrain Tilesets Environment/Trees Environment/Rocks Environment/Ruins Environment/Water Environment/Props VFX Audio Navigation Materials Documentation'.split(): os.makedirs(f'{Z}/{d}',exist_ok=True)
for f in ('terrain_atlas.png','water_atlas.png','terrain_atlas.json','palette.png','palette.json'): shutil.copy(f'{A}/{f}',f'{Z}/Tilesets/{f}')
for f in ('props_atlas.png','props_atlas2.png','props_atlas.json'): shutil.copy(f'{A}/{f}',f'{Z}/Environment/{f}')
for f in os.listdir(F): shutil.copy(f'{F}/{f}',f'{Z}/VFX/{f}')
for f in ('layout.json','collision.bin','preview.jpg'): shutil.copy(f'{L}/{f}',f'{Z}/Terrain/{f}')
shutil.copy(f'{L}/nav_report.json',f'{Z}/Navigation/nav_report.json')
# índice por categoría (organización de recursos visuales)
S=json.load(open(f'{A}/props_atlas.json'))['sprites']
SUB={'tree':'Trees','bush':'Trees','small':'Props','rock':'Rocks','cliff':'Rocks','mount':'Rocks','cave':'Rocks','ruin':'Ruins','bridge':'Water','crystal':'Props','prop':'Props'}
idx={}
for k,v in S.items():
    if v['cat']=='shadow': continue
    idx.setdefault(SUB.get(v['cat'],'Props'),{}).setdefault(v['cat'],[]).append(k)
for sub,d in idx.items(): json.dump(d,open(f'{Z}/Environment/{sub}/index.json','w'),indent=1)
if len(sys.argv)>4:
    for f in ('cave_layout.json','cave_collision.bin'): shutil.copy(f'{sys.argv[4]}/{f}',f'{Z}/Terrain/{f}')
print('ok')
