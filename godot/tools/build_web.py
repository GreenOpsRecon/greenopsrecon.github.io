#!/usr/bin/env python3
"""Compila la versión web: importa, aplica la compresión de imágenes, exporta el paquete principal (nave, menús, datos y protagonista) y escribe aparte los paquetes que se descargan bajo demanda (scripts/core/packs.gd):
  w_<arma>  atlas de combate (Moves/<clase>/<arma>_<n>.bin; el de la clase base lleva además body_<n>.bin) · m_<arma> coreografía propia (Moves/own) · i_<arma>  figura del Arsenal
  p_z<n>    arte de la zona n · e_<especie>  enemigos y jefes · mus_<tema>.txt  música (MP3 que reproduce el navegador)
uso: GODOT=/ruta/godot python3 tools/build_web.py [--pub DIR]   (--pub deja la publicación completa: *.pck.txt, índice y binario comprimidos e index.html de tools/web con tamaños y huellas; límites: 32 MiB por archivo, 256 MiB en total)"""
import os, sys, glob, gzip, re, shutil, struct, subprocess, hashlib, json
G=os.environ.get('GODOT','godot'); ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(ROOT)
SHEETS='assets/characters/Eclipse/Spritesheets'; MOVES='assets/characters/Eclipse/Moves'
LOSSY=['alien','mech','golem']   # enemigos con textura fotográfica; el arte plano sin pérdida ocupa menos y se ve nítido
SOBRA='Abilities/*,Combat/air_attack*,Combat/block*,Combat/charged*,Combat/heavy*,Combat/knock*,Combat/melee*,Combat/ranged*,Combat/reload*,Combat/run_attack*,Combat/victory*,Dodge/air*,Dodge/get_up*,Idle/combat_idle*,Jump/double*,Jump/landing*,Run/run.*,Run/slide*,Walk/st*,Walk/turn*,Walk/walk_back*'.split(',')   # clips sin arma que el juego no usa
def run(*a):
    r=subprocess.run([G,'--headless','--path','.',*a],capture_output=True,text=True)
    if r.returncode and 'export' in ' '.join(a): sys.exit(r.stdout[-1500:]+r.stderr[-1500:])
def mode(files,m,q=0.7):
    n=0
    for f in files:
        t=open(f).read(); u=re.sub(r'^compress/lossy_quality=.*',f'compress/lossy_quality={q}',re.sub(r'^compress/mode=\d',f'compress/mode={m}',t,flags=re.M),flags=re.M)
        if u!=t: open(f,'w').write(u); n+=1
    return n
run('--import'); en=glob.glob('assets/enemies/*/*.png.import'); lo=[f for f in en if f.split('/')[2] in LOSSY]
if mode([f for f in en if f not in lo],0)+mode(glob.glob(f'{SHEETS}/*/*.png.import')+lo,1,0.9)+mode(glob.glob('assets/*.jpg.import')+glob.glob('assets/previews/*.import'),1,0.8): run('--import')
P={}
for f in glob.glob(f'{SHEETS}/Idle/*_*_idle.png'):
    if os.path.basename(f) not in ('relaxed_idle.png','combat_idle.png'): P['i_'+os.path.basename(f)[:-len('_combat_idle.png')]]=[f]
for f in glob.glob(f'{MOVES}/*/*.bin'):
    c,b=f.split('/')[-2:]; sk=b.rsplit('_',1)[0]; P.setdefault('m_'+sk if c=='own' else 'w_'+(c if sk=='body' else sk),[]).append(f)
for d in glob.glob('assets/enemies/*/'): P['e_'+d.split('/')[2]]=glob.glob(d+'*.png')
for d in glob.glob('zones/Zone_0*/'): P['p_z'+d[12]]=[f for x in ('png','jpg') for f in glob.glob(d+f'**/*.{x}',recursive=True)]
for d in glob.glob('zones/Zone_0*/'):   # sin efectos propios usan los del bosque (forest.gd: vdir); son 60 KB
    if not os.path.isdir(d+'VFX'): P['p_z'+d[12]]+=glob.glob('zones/Zone_02_Forest/VFX/*.png')
def pck(path,files):
    """Paquete .pck de Godot 4 (formato 2): los recursos importados van como su .import recortado + el archivo de .godot/imported."""
    L=[]
    for f in sorted(files):
        if f.endswith('.bin'): L.append((f,open(f,'rb').read())); continue
        t=open(f+'.import').read(); L.append((f+'.import',t.split('[deps]')[0].encode())); L+=[(d,open(d,'rb').read()) for d in sorted(set(re.findall(r'^path[\w.]*="res://([^"]+)"',t,flags=re.M)))]
    names=[]; off=0
    for n,b in L: q=('res://'+n).encode(); q+=b'\0'*(-len(q)%4); names.append(struct.pack('<I',len(q))+q+struct.pack('<QQ',off,len(b))+hashlib.md5(b).digest()+struct.pack('<I',0)); off+=len(b)+(-len(b)%16)
    d=b''.join(names); base=100+len(d); base+=-base%16
    with open(path,'wb') as o:
        o.write(struct.pack('<4sIIIIIQ',b'GDPC',2,4,3,0,0,base)+b'\0'*64+struct.pack('<I',len(L))+d); o.write(b'\0'*(base-o.tell()))
        for n,b in L: o.write(b+b'\0'*(-len(b)%16))
opts=open('export_presets.cfg').read().split('[preset.0.options]')[1].split('[preset.1]')[0]
excl=f'tools/*,tests/*,docs/*,assets/ship_empty.jpg,assets/props_sheet.jpg,build/*,{SHEETS}/Idle/*_combat_idle.png,{MOVES}/*/*.bin,assets/enemies/*/*.png,assets/music/*,zones/*.png,zones/*.jpg,'+','.join(f'{SHEETS}/{x}' for x in SOBRA)
open('export_presets.cfg','w').write(f'''[preset.0]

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
''')
os.makedirs('build/web',exist_ok=True)
for f in glob.glob('build/web/*.pck'): os.remove(f)
run('--export-release','Web','build/web/index.html')
for n,l in P.items(): pck(f'build/web/{n}.pck',l)
sizes={os.path.basename(f):os.path.getsize(f) for f in sorted(glob.glob('build/web/*.pck'))}
print({k:round(v/1048576,1) for k,v in sizes.items()})
if '--pub' in sys.argv:
    pub=sys.argv[sys.argv.index('--pub')+1]; ver={}
    for f in glob.glob(f'{pub}/*.pck.txt'): os.remove(f)
    for f in sizes:
        if sizes[f]>=32<<20: sys.exit(f'{f} supera 32 MiB')
        b=open('build/web/'+f,'rb').read(); ver[f]=hashlib.sha256(b).hexdigest()[:10]
        open(f'{pub}/{f}.gz.txt' if f=='index.pck' else f'{pub}/{f}.txt','wb').write(gzip.compress(b,9,mtime=0) if f=='index.pck' else b)   # index.html descomprime el principal y el .wasm al cargar
    w=gzip.open(f'{pub}/index.wasm.gz.txt').read(); sizes['index.wasm']=len(w); ver['index.wasm']=hashlib.sha256(w).hexdigest()[:10]
    mus={}
    for f in glob.glob(f'{pub}/mus_*.txt'): os.remove(f)
    for f in sorted(glob.glob('assets/music/*.mp3')):
        k=os.path.basename(f)[:-4]; b=open(f,'rb').read(); ver['mus_'+k]=hashlib.sha256(b).hexdigest()[:10]; open(f'{pub}/mus_{k}.txt','wb').write(b)
        if not k.endswith('_c'): mus[k]=json.load(open(f'assets/music/{k}.json')) | {'c':os.path.exists(f'assets/music/{k}_c.mp3')}
    h=open('tools/web/index.html').read().replace('/*MUS*/{}',json.dumps(mus)).replace('/*SIZES*/{}',json.dumps(sizes)).replace('/*VER*/{}',json.dumps(ver)); open(f'{pub}/index.html','w').write(h)
    tot=sum(e.stat().st_size for e in os.scandir(pub))/1048576; ini=sum(os.path.getsize(f'{pub}/{f}') for f in ('index.html','index.js','index.wasm.gz.txt','index.pck.gz.txt'))/1048576; print(f'total {tot:.1f} MiB · arranque {ini:.1f} MiB')
    if tot>=256: sys.exit('la publicación supera 256 MiB en total')
