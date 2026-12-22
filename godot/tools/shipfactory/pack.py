# Convierte los renders de render.py en arte pixel del juego (assets/ship/):
#   floor.png  capa de suelo (px de arte; el juego la dibuja x3 con filtro nearest)
#   atlas.png  sprites de muros/parapetos/barandillas/marcos y hojas de puerta (8 fotogramas por puerta)
#   atlas_fx.png  máscara de animación de los muebles con la misma disposición (tipo*40: 1 pantalla, 2 holograma, 3 luz, 4 piloto, 5 agua)
#   ship.json  encuadre, sprites (rect en atlas, esquina en pantalla, punto de orden Y, geometría) y puertas
# Uso: python3 pack.py <renders> [destino=../../assets/ship]
import sys, os, json, math
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
R=sys.argv[1]; DST=sys.argv[2] if len(sys.argv)>2 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/ship')
os.makedirs(DST,exist_ok=True)
J=json.load(open(f'{R}/scene.json')); BOX=J['box']; PIX=J['pix']; SS=J['ss']
S=52.0; T=0.5106251612405703; C=2**-.5; CP=(1-T*T)**.5; OX,OY=2000.0,480.0
def to_px(x,z,y=0.0): return (OX+(x-z)*C*S, OY+(x+z)*C*T*S-y*CP*S)
def down(im):
    a=np.asarray(im.convert('RGBA')).astype(np.float32); h,w=a.shape[0]//SS,a.shape[1]//SS; a=a[:h*SS,:w*SS]
    al=a[...,3:4]/255; pm=(a[...,:3]*al).reshape(h,SS,w,SS,3).mean((1,3)); am=al.reshape(h,SS,w,SS,1).mean((1,3))
    rgb=np.where(am>1e-3,pm/np.maximum(am,1e-3),0); A=am[...,0]
    A=np.where(A>.82,255,np.where(A>.5,170,np.where(A>.18,90,0))).astype(np.uint8)   # cristal semitransparente en 2 niveles
    return np.dstack([rgb.clip(0,255).astype(np.uint8),A])
floor=down(Image.open(f'{R}/floor.png')); walls=down(Image.open(f'{R}/walls.png'))
doorf={}
for i,d in enumerate(J['doors']):
    for f in range(8): doorf[i,f]=down(Image.open(f'{R}/door_{i}_{f}.png'))
# ---- paleta común (corte de mediana) y cuantización sin tramado
samp=np.concatenate([floor[floor[...,3]>0][:,:3],walls[walls[...,3]>0][:,:3]]+[v[v[...,3]>0][:,:3] for v in doorf.values()])
samp=samp[np.random.RandomState(1).choice(len(samp),min(len(samp),120000),False)]
pal=Image.fromarray(samp.reshape(-1,1,3)).quantize(96,method=Image.MEDIANCUT)
def quant(a):
    q=np.asarray(Image.fromarray(a[...,:3]).quantize(palette=pal,dither=Image.NONE).convert('RGB')).copy()
    out=np.dstack([q,a[...,3]]); out[a[...,3]==0]=0; return out
def outline(a,mask=None,k=.42):
    s=a[...,3]>0 if mask is None else mask; p=np.pad(s,1)
    e=s&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); a[e,:3]=(a[e,:3]*k).astype(np.uint8); return a
floor=outline(quant(floor),k=.55)
walls=outline(quant(walls))
# ---- ids de módulo (Workbench, mismo encuadre a resolución de arte)
ids=np.asarray(Image.open(f'{R}/ids.png').convert('RGBA')).astype(int)
idm=np.where(ids[...,3]>128,(ids[...,0]//16)+(ids[...,1]//16)*16+(ids[...,2]//16)*256,0)
idm=np.where((ids[...,0]<6)&(ids[...,1]<6)&(ids[...,2]<6),0,idm)
has=walls[...,3]>0
fx=np.rint(np.asarray(Image.open(f'{R}/fx.png').convert('RGBA'))[...,0]/40.).astype(np.uint8)*40
_,ix=ndi.distance_transform_edt(idm==0,return_indices=True); idf=np.where(idm>0,idm,idm[ix[0],ix[1]]); idf[~has]=0
# ---- recorte por módulo + atlas (estantes)
items=[]
for k,m in enumerate(J['mods']):
    mk=idf==k+1
    if not mk.any(): continue
    ys,xs=np.nonzero(mk); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
    im=np.zeros((y1-y0,x1-x0,4),np.uint8); sub=mk[y0:y1,x0:x1]; im[sub]=walls[y0:y1,x0:x1][sub]
    fm=np.zeros(sub.shape,np.uint8)
    if m['kind']=='prop': fm[sub]=fx[y0:y1,x0:x1][sub]; fm[im[...,3]==0]=0
    a=np.array(m['a']); b=np.array(m['b']); c=(a+b)/2
    sx,sy=to_px(c[0],c[1],m['h'])
    if m['kind']=='rail' or m['kind']=='low': sx,sy=to_px(*(c+np.array(m['n'])*.15),m['h'])   # delante del borde: el que camina por encima queda detrás
    items.append(dict(img=im,fx=fm,kind=m['kind'],tl=[BOX[0]+x0*PIX,BOX[1]+y0*PIX],pos=[round(sx,1),round(sy,1)],a=m['a'],b=m['b'],h=m['h'],n=m['n'],door=m['door']))
dmeta=[]
for i,d in enumerate(J['doors']):
    bx0,by0,bx1,by1=d['box']; c=d['c']; sx,sy=to_px(c[0],c[1],d['h']); fr=[]
    for f in range(8):
        im=outline(quant(doorf[i,f])); fr.append(len(items))
        items.append(dict(img=im,kind='panel',tl=[BOX[0]+bx0,BOX[1]+by0],pos=[round(sx,1),round(sy+.5,1)]))
    dmeta.append(dict(c=c,t=d['t'],n=d['n'],w=d['w'],h=d['h'],frames=fr,name=d.get('name','')))
order=sorted(range(len(items)),key=lambda i:-items[i]['img'].shape[0]); AW=1024; x=y=sh=0; rects={}
for i in order:
    h,w=items[i]['img'].shape[:2]
    if x+w>AW: x=0; y+=sh+1; sh=0
    rects[i]=(x,y,w,h); x+=w+1; sh=max(sh,h)
AH=y+sh; atlas=np.zeros((AH,AW,4),np.uint8)
fxa=np.zeros((AH,AW),np.uint8)
for i,(x,y,w,h) in rects.items():
    atlas[y:y+h,x:x+w]=items[i]['img']
    if 'fx' in items[i]: fxa[y:y+h,x:x+w]=items[i]['fx']
Image.fromarray(fxa,'L').save(f'{DST}/atlas_fx.png',optimize=True)
Image.fromarray(atlas,'RGBA').save(f'{DST}/atlas.png',optimize=True)
Image.fromarray(floor,'RGBA').save(f'{DST}/floor.png',optimize=True)
spr=[]
for i,it in enumerate(items):
    d=dict(r=[int(v) for v in rects[i]],tl=[int(v) for v in it['tl']],p=it['pos'],k=it['kind'])
    if it['kind']!='panel': d.update(a=it['a'],b=it['b'],h=it['h'],n=it['n'])
    spr.append(d)
json.dump(dict(box=BOX,pix=PIX,sprites=spr,doors=dmeta,holos=J.get('holos',[])),open(f'{DST}/ship.json','w'),separators=(',',':'))
print('atlas',AW,AH,'sprites',len(spr),'puertas',len(dmeta),'suelo',floor.shape)
