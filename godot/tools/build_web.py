#!/usr/bin/env python3
"""Compila la versión web: importa, aplica la compresión (hojas con pérdida 0.9, fondos jpg 0.8), genera los presets
(paquete principal sin los atlas de combate + un paquete `w_<arma>.pck` por arma: Moves/<clase>/<arma>_<n>.bin, y además body_<n>.bin en el de cada clase base) y exporta todo a build/web.
También `z_forest.pck` con las imágenes de las zonas 1 y 2 (zones/**/*.png|jpg). Los paquetes externos existen porque un único .pck superaría los 32 MiB que admite la publicación; en la web los precarga index.html.
Los planetas 3-6 van en `p_z3.pck` … `p_z6.pck` (arte + jefe) y NO se precargan: scripts/core/packs.gd los pide a window.eclPack al desplegar por primera vez.
uso: GODOT=/ruta/godot python3 tools/build_web.py [--pub DIR]   (con --pub copia los resultados como *.pck.txt y comprueba el límite de 32 MiB)"""
import os, sys, glob, gzip, re, shutil, subprocess
G=os.environ.get('GODOT','godot'); ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(ROOT)
VARIANTS=['sword_solar','sword_umbra','sword_nebula','pistol_arc','pistol_inc','scythe_blood','scythe_void','spear_storm','spear_thorn','whip_venom','whip_aurora','dagger_umbra','dagger_ember','dagger_frost','dagger_queen','scythe_root','whip_scorp','spear_levi','pistol_magma','sword_seraph']   # arte propio de las variantes: un paquete cada una
WEAPONS=['sword','pistol','scythe','spear','whip','dagger']+VARIANTS; ENEMIES=['alien','mech','golem','queen','root']; PLANETS={'p_z3':('Zone_03_Sahir','scorp'),'p_z4':('Zone_04_Nivara','levi'),'p_z5':('Zone_05_Pyraxis','magma'),'p_z6':('Zone_06_Aetheris','seraph')}; MOBS={'forest':['mantis','mush','boar','astro','yeti'],'p_z3':['worm','anub','scarab'],'p_z4':['wolf','wisp'],'p_z5':['salam','boiler','tort'],'p_z6':['manta','eye']}   # astro y yeti son también guardianes de mazmorras de la zona 2
PLANO=['queen','root','scorp','levi','magma','seraph']+sum(MOBS.values(),[])   # arte plano: sin pérdida ocupa menos que con ella y se ve nítido
ZIMG='zones/*.png,zones/*.jpg'; SHEETS='assets/characters/Eclipse/Spritesheets'; MOVES='assets/characters/Eclipse/Moves'
def run(*a):
    r=subprocess.run([G,'--headless','--path','.',*a],capture_output=True,text=True)
    if r.returncode and 'export' in ' '.join(a): sys.exit(r.stdout[-1500:]+r.stderr[-1500:])
def tune():
    def sub(files,q):
        for f in files:
            t=open(f).read(); t=re.sub(r'^compress/mode=0','compress/mode=1',t,flags=re.M); t=re.sub(r'^compress/lossy_quality=.*',f'compress/lossy_quality={q}',t,flags=re.M); open(f,'w').write(t)
    sub(glob.glob(f'{SHEETS}/*/*.png.import')+[f for f in glob.glob('assets/enemies/*/*.png.import') if f.split('/')[2] not in PLANO],0.9); sub(glob.glob('assets/*.jpg.import')+glob.glob('assets/previews/*.import'),0.8)
def lossless():
    for f in glob.glob('assets/enemies/*/*.png.import'):
        if f.split('/')[2] in PLANO: t=open(f).read(); open(f,'w').write(re.sub(r'^compress/mode=\d','compress/mode=0',t,flags=re.M))
run('--import'); lossless(); tune(); run('--import')
files={w:[f for f in sorted(glob.glob(f'{SHEETS}/*/{w}_*.png')) if w in VARIANTS or not any(os.path.basename(f).startswith(v+'_') for v in VARIANTS)] for w in WEAPONS}
for e in ENEMIES: files['e_'+e]=sorted(glob.glob(f'assets/enemies/{e}/*.png'))
art=lambda *zs:sorted(f for z in zs for x in ('png','jpg') for f in glob.glob(f'zones/{z}/**/*.{x}',recursive=True))
files['forest']=art('Zone_01_Corruption','Zone_02_Forest')
for p,(z,b) in PLANETS.items(): files[p]=art(z)+sorted(glob.glob(f'assets/enemies/{b}/*.png'))   # arte del planeta + su jefe
for z,l in MOBS.items(): files[z]+=[f for e in l for f in sorted(glob.glob(f'assets/enemies/{e}/*.png'))]
bins={w:','.join(f'{MOVES}/{w.split("_")[0]}/{n}_{q}.bin' for n in ([w] if w in VARIANTS else [w,'body']) for q in ('?','??')) for w in WEAPONS}   # `?` = nº de página: no confunde sword_1 con sword_solar_1
PACKS=[(w,f'w_{w}') for w in WEAPONS]+[('forest','z_forest')]+[('e_'+e,'e_'+e) for e in ENEMIES]+[(p,p) for p in PLANETS]
opts=open('export_presets.cfg').read().split('[preset.0.options]')[1].split('[preset.1]')[0]
excl='tools/*,tests/*,docs/*,assets/ship_empty.jpg,assets/props_sheet.jpg,build/*,'+','.join(f'{SHEETS}/*/{w}_*' for w in WEAPONS)+f',{MOVES}/*/*.bin,assets/enemies/*/*.png,'+ZIMG
cfg=f'''[preset.0]

name="Web"
platform="Web"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter="*.json,*.bin"
exclude_filter="{excl}"
export_path="build/web/index.html"

[preset.0.options]{opts.rstrip()}
'''
for i,(w,fn) in enumerate(PACKS,1):
    lst=','.join(f'"res://{f}"' for f in files[w])
    cfg+=f'''
[preset.{i}]

name="Pack_{w}"
platform="Web"
runnable=false
dedicated_server=false
custom_features=""
export_filter="resources"
export_files=PackedStringArray({lst})
include_filter="{bins.get(w,'')}"
exclude_filter=""
export_path="build/web/{fn}.pck"

[preset.{i}.options]{opts.rstrip()}
'''
open('export_presets.cfg','w').write(cfg)
os.makedirs('build/web',exist_ok=True)
run('--export-release','Web','build/web/index.html')
for w,fn in PACKS: run('--export-pack',f'Pack_{w}',f'build/web/{fn}.pck')
sizes={f:os.path.getsize('build/web/'+f)/1048576 for f in ['index.pck']+[f'{fn}.pck' for w,fn in PACKS]}
print({k:round(v,1) for k,v in sizes.items()})
if '--pub' in sys.argv:
    pub=sys.argv[sys.argv.index('--pub')+1]
    for f in sizes:
        if sizes[f]>=32: sys.exit(f'{f} supera 32 MiB')
        if f=='index.pck': open(f'{pub}/index.pck.gz.txt','wb').write(gzip.compress(open('build/web/'+f,'rb').read(),9,mtime=0))   # index.html lo descomprime al cargar (como index.wasm.gz.txt)
        else: shutil.copy('build/web/'+f,f'{pub}/{f}.txt')
    tot=sum(e.stat().st_size for e in os.scandir(pub))/1048576; print(f'total {tot:.1f} MiB')
    if tot>=256: sys.exit('la publicación supera 256 MiB en total')
