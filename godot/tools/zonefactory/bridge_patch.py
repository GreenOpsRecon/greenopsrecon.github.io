# Puentes: mete los sprites de tools/objfactory/planets.py (bridge_x / bridge_z de las 6 zonas) en los atlas ya hechos, con su paleta y su sombra sobre el líquido,
# y rehace las orillas y la colisión de los puentes de todos los mapas de zones/ops (mapcommon.bridge_banks / bridge_walk; opgen.py ya lo hace al generar).
# uso: python3 bridge_patch.py RAWDIR      (RAWDIR/<zona 1-6>/{bridge_x,bridge_z}.png + meta_0.json)
import sys, os, json, glob
import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(f'{HERE}/../..'); sys.path.insert(0,HERE); import mapcommon as MC
DIRS=['Zone_01_Corruption','Zone_02_Forest','Zone_03_Sahir','Zone_04_Nivara','Zone_05_Pyraxis','Zone_06_Aetheris']; PPM=60.33; C=.70710678; T=.5106251612; CP=(1-T*T)**.5
def sprite(raw,i,meta,pal,tree,K):
    v=meta[i]; pm=(Image.open(f'{raw}/{i}.png').convert('RGBa').reduce(v['ss'])).convert('RGBA'); a=np.asarray(pm).astype(np.float32)/255; al=a[...,3]>=.5
    ys,xs=np.where(al); x0,x1,y0,y1=xs.min()-1,xs.max()+2,ys.min()-1,ys.max()+2; x0,y0=max(0,x0),max(0,y0); rgb=np.clip(.5+(a[y0:y1,x0:x1,:3]-.5)*1.10,0,1); al=al[y0:y1,x0:x1]
    q=lambda c:pal[tree.query((np.clip(c,0,1).reshape(-1,3)*255)*K)[1]].reshape(c.shape); o=q(rgb); p=np.pad(al,1); bd=al&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); o[bd]=q(o.astype(np.float32)/255*np.array([.40,.42,.55]))[bd]
    return np.dstack([o,(al*255).astype(np.uint8)]).astype(np.uint8),[v['anchor'][0]-x0,v['anchor'][1]-y0]
def shadow(ax,ppm):   # tablero proyectado sobre el líquido: 0,9 m más abajo y hacia la derecha, sólo en el hueco
    P=[(u,v) if ax=='x' else (v,u) for u,v in ((-4.3,-1.7),(4.3,-1.7),(4.3,1.7),(-4.3,1.7))]; Q=[((x-z)*C*ppm+.55*ppm,(x+z)*C*T*ppm+.95*CP*ppm) for x,z in P]
    x0=min(q[0] for q in Q)-1; y0=min(q[1] for q in Q)-1; im=Image.new('L',(int(max(q[0] for q in Q)-x0)+2,int(max(q[1] for q in Q)-y0)+2)); ImageDraw.Draw(im).polygon([(q[0]-x0,q[1]-y0) for q in Q],fill=255)
    a=np.asarray(im); o=np.zeros((*a.shape,4),np.uint8); o[a>0]=[14,18,44,255]; return o,[-x0,-y0]
def spot(pages,info,w,h):   # primer hueco libre del atlas
    for n,A in enumerate(pages):
        R=[(s['x'],s['y'],s['x']+s['w']+2,s['y']+s['h']+2) for s in info.values() if s['a']==n]; W,H=A.shape[1],A.shape[0]
        for y in sorted({0}|{r[3] for r in R}):
            for x in sorted({0}|{r[2] for r in R}):
                if x+w<=W and y+h<=H and all(x+w<=r[0] or x>=r[2] or y+h<=r[1] or y>=r[3] for r in R): return n,x,y
    n=min(range(len(pages)),key=lambda k:pages[k].shape[0]); H=pages[n].shape[0]; add=(h+17)//16*16; assert H+add<=4096; pages[n]=np.concatenate([pages[n],np.zeros((add,pages[n].shape[1],4),np.uint8)]); return n,0,H
def atlas(z,raw):
    E=f'{ROOT}/zones/{DIRS[z-1]}/Environment'; J=json.load(open(f'{E}/props_atlas.json')); info=J['sprites']; F=[f'{E}/props_atlas{"" if n==0 else n+1}.png' for n in range(len(J['atlas']))]; pages=[np.array(Image.open(f).convert('RGBA')) for f in F]; ch=set()
    for k in ('bridge_x','bridge_z','bridge_x_sh','bridge_z_sh'):
        if k in info: s=info.pop(k); pages[s['a']][s['y']:s['y']+s['h'],s['x']:s['x']+s['w']]=0; ch.add(s['a'])
    pal=np.unique(np.concatenate([p[p[...,3]==255][:,:3] for p in pages]),axis=0); K=np.array([.9,1.15,.7],np.float32); tree=cKDTree(pal.astype(np.float32)*K); meta=json.load(open(f'{raw}/{z}/meta_0.json')); ppm=PPM
    S={k:(*sprite(f'{raw}/{z}',k,meta,pal,tree,K),'bridge') for k in ('bridge_x','bridge_z')}
    if z!=6: S.update({f'bridge_{a}_sh':(*shadow(a,ppm),'shadow') for a in 'xz'})
    for k,(im,anc,cat) in S.items():
        h,w=im.shape[:2]; n,x,y=spot(pages,info,w,h); pages[n][y:y+h,x:x+w]=im; ch.add(n); info[k]={'a':n,'x':x,'y':y,'w':w,'h':h,'ax':round(float(anc[0]),2),'ay':round(float(anc[1]),2),'cat':cat,**({'alpha':.45} if cat=='shadow' else {'col':['bridge',k[-1]]})}
    for n in ch: Image.fromarray(pages[n],'RGBA').save(F[n],optimize=True)
    J['atlas']=[[p.shape[1],p.shape[0]] for p in pages]; json.dump(J,open(f'{E}/props_atlas.json','w'),separators=(',',':')); print(DIRS[z-1],'colores',len(pal),'páginas',J['atlas'],{k:(info[k]['a'],info[k]['x'],info[k]['y'],info[k]['w'],info[k]['h']) for k in S},flush=True)
if __name__=='__main__':
    from multiprocessing import Pool
    with Pool(4) as p: p.starmap(atlas,[(z,sys.argv[1]) for z in range(1,7)])
    n=0
    for f in sorted(glob.glob(f'{ROOT}/zones/ops/*.json')):
        d=json.load(open(f))
        if 'props' not in d: continue
        br=[(p[1],p[2],p[0][-1]) for p in d['props'] if p[0] in('bridge_x','bridge_z')]
        if br: MC.bridge_banks(d); json.dump(d,open(f,'w'),separators=(',',':')); w,cg=MC.read_collision(f[:-5]+'.bin'); MC.bridge_walk(w,br,cg); MC.write_collision(f[:-5]+'.bin',w,cg); n+=1
    print('mapas con puentes',n)
