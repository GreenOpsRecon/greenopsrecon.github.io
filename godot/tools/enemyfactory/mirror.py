#!/usr/bin/env python3
"""Aligera un enemigo SIMÉTRICO ya empaquetado con 8 direcciones: deja S SE E NE N (el juego refleja las otras tres) y recorta cada clip por separado.
uso: python3 mirror.py ID [ID…]   (reescribe assets/enemies/ID/*.png y meta.json; si ya está reflejado no hace nada)"""
import sys, os, json
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','enemies'))
for i in sys.argv[1:]:
    p=f'{R}/{i}/meta.json'; m=json.load(open(p)); a=b=0
    if m.get('mirror'): print(i,'ya'); continue
    fw,fh=m['frame_w'],m['frame_h']; px,py=m['pivot']
    for c,q in m['clips'].items():
        f=f'{R}/{i}/{c}.png'; im=Image.open(f).convert('RGBA'); n=q['frames']; a+=os.path.getsize(f); fr=[[im.crop((k*fw,r*fh,(k+1)*fw,(r+1)*fh)) for k in range(n)] for r in range(5)]; bb=[x.getchannel('A').getbbox() for r in fr for x in r]; bb=[x for x in bb if x]
        x0,y0,x1,y1=max(0,min(v[0] for v in bb)-1),max(0,min(v[1] for v in bb)-1),min(fw,max(v[2] for v in bb)+1),min(fh,max(v[3] for v in bb)+1); w,h=x1-x0,y1-y0; o=Image.new('RGBA',(w*n,h*5))
        for r in range(5):
            for k in range(n): o.paste(fr[r][k].crop((x0,y0,x1,y1)),(k*w,r*h))
        o.save(f,optimize=True); b+=os.path.getsize(f); q.update(fw=w,fh=h,pv=[px-x0,py-y0])
    json.dump({'mirror':True,'px_per_m':m['px_per_m'],'clips':m['clips']},open(p,'w'),indent=1); print(i,'%.1f → %.1f MiB'%(a/2**20,b/2**20))
