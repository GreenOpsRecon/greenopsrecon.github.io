#!/usr/bin/env python3
"""Pixel art + hojas de sprites de un enemigo: python3 pack.py ID RAWDIR   (RAWDIR = salida de build.py)
-> assets/enemies/ID/<clip>.png (filas = 8 direcciones S,SE,E,NE,N,NW,W,SW; columnas = fotogramas) + meta.json. Reutiliza pixel.py del héroe (paleta global, contorno selectivo, alfa duro)."""
import sys, os, json, glob, importlib.util
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(os.path.join(HERE,'..','..'))
sp=importlib.util.spec_from_file_location('pixel',os.path.join(HERE,'..','charfactory','stages','pixel.py')); px=importlib.util.module_from_spec(sp); sp.loader.exec_module(px)
DIRS=['S','SE','E','NE','N','NW','W','SW']
EID,RAW=sys.argv[1],sys.argv[2]; info=json.load(open(RAW+'/render_info.json')); SIZE=info['size']
OUT=f'{ROOT}/assets/enemies/{EID}'; os.makedirs(OUT,exist_ok=True)
sample=[f for c in ('idle','walk','claw','shoot','swipe','alert') for f in sorted(glob.glob(f'{RAW}/{c}/*/*.png'))[::3]]
pal=px.build_palette(sample,SIZE,int(os.environ.get('COLORS',48)))
meta={}; ims={}
for c,ai in info['anims'].items():   # 1.ª pasada: pixel art de todos los fotogramas
    for d in DIRS:
        for k in range(ai['frames']): ims[(c,d,k)]=px.to_pixel(f'{RAW}/{c}/{d}/{k:03d}.png',SIZE,pal)
    print('PIX',c,flush=True)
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
