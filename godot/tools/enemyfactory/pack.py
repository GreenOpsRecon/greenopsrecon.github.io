#!/usr/bin/env python3
"""Pixel art + hojas de sprites de un enemigo: python3 pack.py ID RAWDIR   (RAWDIR = salida de build.py)
   python3 pack.py ID RAWDIR --add air,flip,land,rise   añade solo esos clips a un enemigo ya empaquetado (paleta de sus hojas; recorte y pivote propios por clip: fw, fh, pv)
-> assets/enemies/ID/<clip>.png (filas = 8 direcciones S,SE,E,NE,N,NW,W,SW; columnas = fotogramas) + meta.json. Reutiliza pixel.py del héroe (paleta global, contorno selectivo, alfa duro)."""
import sys, os, json, glob, importlib.util
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(os.path.join(HERE,'..','..'))
sp=importlib.util.spec_from_file_location('pixel',os.path.join(HERE,'..','charfactory','stages','pixel.py')); px=importlib.util.module_from_spec(sp); sp.loader.exec_module(px)
DIRS=['S','SE','E','NE','N','NW','W','SW']
EID,RAW=sys.argv[1],sys.argv[2]; info=json.load(open(RAW+'/render_info.json')); SIZE=info['size']
OUT=f'{ROOT}/assets/enemies/{EID}'; os.makedirs(OUT,exist_ok=True)
ADD=sys.argv[sys.argv.index('--add')+1].split(',') if '--add' in sys.argv else []
if ADD:
    old=json.load(open(OUT+'/meta.json')); cnt={}
    for n,p in Image.open(OUT+'/idle.png').convert('RGBA').getcolors(1<<24)+Image.open(OUT+'/alert.png').convert('RGBA').getcolors(1<<24):
        if p[3]: cnt[p[:3]]=cnt.get(p[:3],0)+n
    pal=np.array(sorted(cnt,key=cnt.get,reverse=True)[:80],np.uint8)
    for c in ADD:
        ai=info['anims'][c]; n=ai['frames']; g=[[px.to_pixel(f'{RAW}/{c}/{d}/{k:03d}.png',SIZE,pal) for k in range(n)] for d in DIRS]
        bbs=[im.getchannel('A').getbbox() for r in g for im in r]; m=2
        assert min(b[0] for b in bbs)>0 and min(b[1] for b in bbs)>0 and max(b[2] for b in bbs)<SIZE and max(b[3] for b in bbs)<SIZE,'fotograma cortado: '+c
        bx=(min(b[0] for b in bbs)-m,min(b[1] for b in bbs)-m,max(b[2] for b in bbs)+m,max(b[3] for b in bbs)+m); fw,fh=bx[2]-bx[0],bx[3]-bx[1]; sheet=Image.new('RGBA',(fw*n,fh*8))
        for r,row in enumerate(g):
            for k,im in enumerate(row): sheet.paste(im.crop(bx),(k*fw,r*fh))
        sheet.save(f'{OUT}/{c}.png',optimize=True); old['clips'][c]={'frames':n,'fps':ai['fps'],'loop':ai['loop'],'fw':fw,'fh':fh,'pv':[info['pivot'][0]-bx[0],info['pivot'][1]-bx[1]]}; print('ADD',EID,c,sheet.size,flush=True)
    json.dump(old,open(f'{OUT}/meta.json','w'),indent=1); sys.exit()
sample=[f for c in ('idle','walk','claw','shoot','swipe','alert') for f in sorted(glob.glob(f'{RAW}/{c}/*/*.png'))[::3]]
pal=px.build_palette(sample,SIZE,int(os.environ.get('COLORS',48)))
meta={}; ims={}
from multiprocessing import Pool   # 1.ª pasada: pixel art de todos los fotogramas (JOBS procesos)
def _px(q): return q,px.to_pixel(f'{RAW}/{q[0]}/{q[1]}/{q[2]:03d}.png',SIZE,pal)
with Pool(int(os.environ.get('JOBS',4))) as pool: ims.update(pool.imap_unordered(_px,[(c,d,k) for c,ai in info['anims'].items() for d in DIRS for k in range(ai['frames'])],8))
print('PIX',len(ims),flush=True)
# recorte común: caja mínima que contiene TODOS los fotogramas (el pivote se desplaza igual) -> hojas compactas y nada recortado
bx=[SIZE,SIZE,0,0]
for im in ims.values():
    bb=im.getchannel('A').getbbox()
    if bb: bx=[min(bx[0],bb[0]),min(bx[1],bb[1]),max(bx[2],bb[2]),max(bx[3],bb[3])]
m=2; bx=[max(0,bx[0]-m),max(0,bx[1]-m),min(SIZE,bx[2]+m),min(SIZE,bx[3]+m)]; fw,fh=bx[2]-bx[0],bx[3]-bx[1]
for c,ai in info['anims'].items():
    n=ai['frames']; sheet=Image.new('RGBA',(fw*n,fh*8))
    for r,d in enumerate(DIRS):
        for k in range(n): sheet.paste(ims[(c,d,k)].crop(tuple(bx)),(k*fw,r*fh))
    sheet.save(f'{OUT}/{c}.png',optimize=True); meta[c]={'frames':n,'fps':ai['fps'],'loop':ai['loop'],**{x:ai[x] for x in ('hit','fire') if x in ai}}
json.dump({'frame_w':fw,'frame_h':fh,'pivot':[info['pivot'][0]-bx[0],info['pivot'][1]-bx[1]],'px_per_m':info['px_per_m'],'clips':meta},open(f'{OUT}/meta.json','w'),indent=1)
print('CROP',bx,fw,fh)
