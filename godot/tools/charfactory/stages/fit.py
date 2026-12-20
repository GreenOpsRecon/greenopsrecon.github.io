# Etapa FIT: reencuadra por clip los fotogramas que tocan el borde SIN cambiar la escala (desplaza la cámara con shift_x/shift_y y guarda el pivote propio del clip).
# 1) detecta clips recortados en work/pixel/<variante>  2) los mide renderizando con lienzo doble (mismo px/m)  3) calcula el desplazamiento mínimo  4) vuelve a renderizar y a pixelar solo esos clips.
# uso: python3 fit.py WORK ANIMBLEND SIZE PALETTE PROFILE VARIANTS [--margin 4]
import sys, os, json, glob, subprocess
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); PY=sys.executable; DIRS=['S','SE','E','NE','N','NW','W','SW']
WORK,BL,SIZE,PAL,PROF,VARS=sys.argv[1],sys.argv[2],int(sys.argv[3]),sys.argv[4],sys.argv[5],sys.argv[6].split(',')
M=int(sys.argv[sys.argv.index('--margin')+1]) if '--margin' in sys.argv else 4
def clipped(v):
    out=[]
    for ad in sorted(glob.glob(f'{WORK}/pixel/{v}/*/')):
        for f in glob.glob(ad+'*/*.png'):
            a=np.asarray(Image.open(f).convert('RGBA'))[...,3]
            if a[0].any() or a[-1].any() or a[:,0].any() or a[:,-1].any(): out.append(os.path.basename(ad.rstrip('/'))); break
    return out
def rinfo(v): return json.load(open(f'{WORK}/raw/{v}/render_info.json'))
for v in VARS:
    bad=clipped(v)
    if not bad: print('FIT',v,'sin recortes'); continue
    ri=rinfo(v); ortho=ri['ortho']; tz=ri.get('tz',0.5); an=','.join(bad)
    big=f'{WORK}/fit/{v}'
    subprocess.check_call([PY,f'{HERE}/render.py','--',BL,big,'--size',str(SIZE*2),'--ss','1','--ortho',str(ortho*2),'--tz',str(tz),'--variant',v,'--profile',PROF,'--anims',an],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    sh={}
    for a_ in bad:
        def fit1(lo,hi):
            if hi-lo+1>SIZE-2*M: return None
            if lo<M: return M-lo
            if hi>SIZE-1-M: return SIZE-1-M-hi
            return 0
        sh[a_]={}
        for d in DIRS:
            x0=y0=10**9; x1=y1=-1
            for f in glob.glob(f'{big}/{a_}/{d}/*.png'):
                al=np.asarray(Image.open(f).convert('RGBA'))[...,3]; ys,xs=np.where(al>0)
                if len(xs): x0=min(x0,int(xs.min())-SIZE//2); x1=max(x1,int(xs.max())-SIZE//2); y0=min(y0,int(ys.min())-SIZE//2); y1=max(y1,int(ys.max())-SIZE//2)   # coords del lienzo normal
            dx,dy=fit1(x0,x1),fit1(y0,y1)
            if dx is None or dy is None: print('FIT IMPOSIBLE',v,a_,d,'ancho',x1-x0+1,'alto',y1-y0+1,'> lienzo',SIZE); dx=dx or 0; dy=dy or 0
            sh[a_][d]=[dx,dy]
        print('FIT',v,a_,sh[a_],flush=True)
    sf=f'{WORK}/shifts_{v}.json'; old=json.load(open(sf)) if os.path.exists(sf) else {}; old.update(sh); json.dump(old,open(sf,'w'))
    subprocess.check_call([PY,f'{HERE}/render.py','--',BL,f'{WORK}/raw/{v}','--size',str(SIZE),'--variant',v,'--profile',PROF,'--anims',an,'--shifts',sf],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
    subprocess.check_call([PY,f'{HERE}/pixel.py',f'{WORK}/raw/{v}',f'{WORK}/pixel/{v}','--size',str(SIZE),'--palette',PAL,'--anims',an],stdout=subprocess.DEVNULL)
    print('FIT',v,'rehechos:',an,'| aún recortados:',clipped(v),flush=True)
