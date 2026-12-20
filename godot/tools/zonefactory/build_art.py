# Etapa de pixelado: gradúa -> paleta común (props + terreno) -> contorno selectivo -> sombras proyectadas -> atlas + JSON.
# uso: python3 build_art.py RAWPROPS TILES_RAW OUTDIR [--colors 72]
import sys, os, json, math
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from common import *; from grade import grade; import props_manifest as PM
RAW,TIL,OUT=sys.argv[1:4]; NC=int(sys.argv[sys.argv.index('--colors')+1]) if '--colors' in sys.argv else 72
os.makedirs(OUT,exist_ok=True); META=json.load(open(f'{RAW}/render_meta.json')); MAN={j['id']:j for j in PM.J}
EXTRA=json.load(open(f'{RAW}/../extra_art.json')) if os.path.exists(f'{RAW}/../extra_art.json') else {}
if 'cave' in META: EXTRA.setdefault('cave',{'cat':'cave','col':None})   # compuesto por compose_cave.py
def load_prop(i):
    im=Image.open(f'{RAW}/{i}.png').convert('RGBA'); ss=META[i]['ss']; w,h=im.size
    pm=im.convert('RGBa').reduce(ss).convert('RGBA'); a=np.asarray(pm).astype(np.float32)/255
    cat=MAN[i]['cat'] if i in MAN else EXTRA[i]['cat']
    rgb=grade(a[...,:3],cat); return rgb,a[...,3],cat
props={i:load_prop(i) for i in META if (i in MAN or i in EXTRA)}
# ---- paleta global
samples=[]
for i,(rgb,al,cat) in props.items():
    m=al>.5; px=rgb[m]; 
    if len(px)>6000: px=px[np.random.RandomState(1).choice(len(px),6000,replace=False)]
    samples.append(px)
tmeta=json.load(open(f'{TIL}/tiles_meta.json'))
for f in sorted(os.listdir(TIL)):
    if f.endswith('.png') and (f.startswith('base_grass') or f.endswith('_15_0.png') or f.endswith('_15_0_0.png')):
        a=np.asarray(Image.open(f'{TIL}/{f}').convert('RGBA')).astype(np.float32)/255; px=a[a[...,3]>.5][:,:3]; samples.append(px[::3])
S=np.concatenate(samples); S8=(np.clip(S,0,1)*255).astype(np.uint8)
q=Image.fromarray(S8[:min(len(S8),4_000_000)].reshape(1,-1,3)[:, :4_000_000//1]).quantize(colors=NC-20,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
pal=np.array(q.getpalette()[:3*(NC-20)],dtype=np.uint8).reshape(-1,3)
FIXED=np.array([[255,255,255],[10,12,24],[120,240,255],[60,200,235],[40,120,200],[190,150,255],[120,70,210],[255,210,120],[255,150,60],[255,230,170],[210,255,200],[90,60,140],[30,40,70],[255,120,160],[25,71,100],[38,104,128],[60,140,150],[18,52,78],[150,210,215],[215,240,235]],dtype=np.uint8)
pal=np.concatenate([pal,FIXED]); tree=cKDTree(pal.astype(np.float32)*np.array([.9,1.15,.7]).astype(np.float32)); W3=np.array([.9,1.15,.7],np.float32)
def quant(rgb01):
    sh=rgb01.shape[:-1]; x=(np.clip(rgb01,0,1).reshape(-1,3)*255).astype(np.float32)*W3; _,ix=tree.query(x); return pal[ix].reshape(*sh,3)
json.dump({'colors':pal.tolist()},open(f'{OUT}/palette.json','w'))
Image.fromarray(pal.reshape(1,-1,3)).resize((len(pal)*8,8),Image.NEAREST).save(f'{OUT}/palette.png')
# ---- props: cuantizar + contorno + sombra
def outline(rgb8,al):
    a=al.copy(); H,W=a.shape; p=np.pad(a,1); border=a&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:])
    dk=quant(rgb8.astype(np.float32)/255*np.array([.42,.45,.62])); out=rgb8.copy(); out[border]=dk[border]; return out
def shadow(al,anchor,k=.55,m=.30):
    H,W=al.shape; ay=anchor[1]; ax=anchor[0]
    hmax=max(1,ay-np.where(al.any(1))[0].min()); nw=int(W+hmax*k*1.2)+4; nh=int(hmax*m)+6
    ys,xs=np.mgrid[0:nh,0:nw]; y0=ys-0.0; hh=(y0-3)/m   # altura sobre el suelo en px
    srcy=ay-hh; srcx=xs-k*hh
    ok=(srcy>=0)&(srcy<H)&(srcx>=0)&(srcx<W)&(hh>=-3)
    sh=np.zeros((nh,nw),bool); sh[ok]=al[srcy[ok].astype(int),srcx[ok].astype(int)]
    return sh,(ax,3)      # ancla del sombra: (ax, 3) -> base en y=3
SHADOW_CATS={'tree','bush','rock','ruin','prop','cliff','bridge','crystal'}
sprites={}
for i,(rgb,al,cat) in props.items():
    m=al>=.5; q8=quant(rgb)
    if cat not in ('small',): q8=outline(q8,m)
    im=np.dstack([q8,(m*255).astype(np.uint8)]); sprites[i]={'img':im,'anchor':META[i]['anchor'],'cat':cat}
    if cat in SHADOW_CATS and i not in EXTRA or (i in EXTRA and EXTRA[i].get('shadow')):
        sh,anc=shadow(m,META[i]['anchor'],*( (.5,.28) if cat!='tree' else (.55,.30)))
        c=np.zeros((*sh.shape,4),np.uint8); c[sh]=[14,18,44,255]; sprites[i+'_sh']={'img':c,'anchor':list(anc),'cat':'shadow','alpha':.40}
for i,e in EXTRA.items(): pass
# ---- atlas de props (shelf packing, 2 atlas: <=4096 px de alto; el 2º agrupa lo grande)
BIGC={'cliff','mount','cave'}
def isbig(k): return sprites[k]['cat'] in BIGC or (k.endswith('_sh') and sprites[k[:-3]]['cat'] in BIGC)
info={}; AWH=[]
for n,grp in enumerate(([k for k in sprites if not isbig(k)],[k for k in sprites if isbig(k)])):
    items=sorted(grp,key=lambda k:-sprites[k]['img'].shape[0]); AW=4096; x=y=rh=0; place={}
    for k in items:
        h,w=sprites[k]['img'].shape[:2]
        if x+w+2>AW: x=0; y+=rh+2; rh=0
        place[k]=(x,y); x+=w+2; rh=max(rh,h)
    AH=int(math.ceil((y+rh+2)/16)*16); print('atlas props',n,AW,AH,'sprites',len(grp)); assert AH<=4096
    atl=np.zeros((AH,AW,4),np.uint8)
    for k in grp:
        v=sprites[k]; px,py=place[k]; h,w=v['img'].shape[:2]; atl[py:py+h,px:px+w]=v['img']
        cc=MAN.get(k.replace('_sh',''),EXTRA.get(k.replace('_sh',''),{})); info[k]={'a':n,'x':px,'y':py,'w':w,'h':h,'ax':round(float(v['anchor'][0]),2),'ay':round(float(v['anchor'][1]),2),'cat':v['cat']}
        if not k.endswith('_sh'): info[k]['col']=cc.get('col')
        else: info[k]['alpha']=v['alpha']
    Image.fromarray(atl,'RGBA').save(f'{OUT}/props_atlas{"" if n==0 else n+1}.png',optimize=True); AWH.append([AW,AH])
json.dump({'atlas':AWH,'sprites':info},open(f'{OUT}/props_atlas.json','w'))
# ---- atlas de terreno
cols=16; rows=4+6*4
LAY=list(tmeta['groups'].keys()); T=np.zeros((rows*TILE_H,cols*TILE_W,4),np.uint8)
def tile(f):
    a=np.asarray(Image.open(f'{TIL}/{f}.png').convert('RGBA')); al=a[...,3]>127; q8=quant(a[...,:3].astype(np.float32)/255); return np.dstack([q8,(al*255).astype(np.uint8)])
for k in range(4): T[k*TILE_H:(k+1)*TILE_H,0:TILE_W]=tile(f'base_grass_{k}')
for li,ln in enumerate(LAY):
    for k in range(4):
        r=4+li*4+k
        for m in range(1,16): T[r*TILE_H:(r+1)*TILE_H,m*TILE_W:(m+1)*TILE_W]=tile(f'{ln}_{m}_{k}')
Image.fromarray(T,'RGBA').save(f'{OUT}/terrain_atlas.png',optimize=True)
nf=tmeta['water_frames']; Wt=np.zeros((15*TILE_H,16*TILE_W,4),np.uint8)
for k in range(4):
    for m in range(1,16):
        for fr in range(nf):
            cx=(k%2)*8+fr; Wt[(m-1)*TILE_H:m*TILE_H,cx*TILE_W:(cx+1)*TILE_W]=tile(f'water_{m}_{k}_{fr}') if k<2 else Wt[0:0,0:0] if False else tile(f'water_{m}_{k}_{fr}')
# paridades 2 y 3 en filas desplazadas (se necesitan 4 variantes): segunda tira de 15 filas
Wt2=np.zeros((30*TILE_H,16*TILE_W,4),np.uint8)
for k in range(4):
    for m in range(1,16):
        for fr in range(nf):
            cx=(k%2)*8+fr; r=(k//2)*15+(m-1); Wt2[r*TILE_H:(r+1)*TILE_H,cx*TILE_W:(cx+1)*TILE_W]=tile(f'water_{m}_{k}_{fr}')
Image.fromarray(Wt2,'RGBA').save(f'{OUT}/water_atlas.png',optimize=True)
json.dump({'layers':LAY,'cols':cols,'water_rows':30,'water_frames':nf,'tile':[TILE_W,TILE_H]},open(f'{OUT}/terrain_atlas.json','w'))
print('ok',OUT)
