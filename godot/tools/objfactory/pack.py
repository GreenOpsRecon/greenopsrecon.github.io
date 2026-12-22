# Pixelado y atlas de los objetos: python3 pack.py RAWDIR  -> assets/objs/{objs.png,objs.json}
# Formato de props_atlas.json de las zonas: sprites[id]={a,x,y,w,h,ax,ay,cat,col}; animados: sprites[id]['fr']=n y fotogramas id_1..id_n-1; id_x = terminado; id_sh = sombra.
import sys, os, json, glob, re
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
sys.argv_=sys.argv[:]; RAW=sys.argv[1]; sys.argv=['x',RAW]; import objs
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.abspath(f'{HERE}/../../assets/objs'); os.makedirs(OUT,exist_ok=True)
anc={}
for f in sorted(glob.glob(f'{RAW}/anc_*.json'),key=lambda p:('only' in p)): anc.update(json.load(open(f)))
im={}
for k in anc:
    a=np.asarray(Image.open(f'{RAW}/{k}.png').convert('RGBa').reduce(2).convert('RGBA')).astype(np.float32)/255; im[k]=[a[...,:3],a[...,3]>=.5]
def sat(x): l=(x@np.array([.3,.59,.11]))[...,None]; x=l+(x-l)*1.10; return np.clip(.5+(x-.5)*1.07,0,1)
S=[]
for k,(c,m) in im.items():
    p=c[m]
    if len(p): S.append(sat(p[np.random.RandomState(1).choice(len(p),min(len(p),1200),replace=False)]))
S=(np.concatenate(S)*255).astype(np.uint8); q=Image.fromarray(S.reshape(1,-1,3)).quantize(110,method=Image.Quantize.MAXCOVERAGE,dither=0); pal=np.array(q.getpalette()[:330],np.uint8).reshape(-1,3); q2=Image.fromarray(S.reshape(1,-1,3)).quantize(90,dither=0); pal=np.concatenate([pal,np.array(q2.getpalette()[:270],np.uint8).reshape(-1,3)]); tree=cKDTree(pal*np.array([.9,1.15,.8]))
def quant(c): return pal[tree.query((np.clip(c,0,1)*255).reshape(-1,3)*np.array([.9,1.15,.8]))[1]].reshape(c.shape).astype(np.uint8)
def shadow(m,ax,ay,k=.5,s=.28):
    H,W=m.shape; r=np.where(m.any(1))[0]
    if len(r)==0: return None
    hm=max(1,ay-r[0]); nw=int(W+hm*k)+4; nh=int(hm*s)+6; ys,xs=np.mgrid[0:nh,0:nw]; hh=(ys-3)/s; sy=ay-hh; sx=xs-k*hh; ok=(sy>=0)&(sy<H)&(sx>=0)&(sx<W); o=np.zeros((nh,nw),bool); o[ok]=m[sy[ok].astype(int),sx[ok].astype(int)]; return o,ax,3
sp={}
for k,(c,m) in im.items():
    if not m.any(): print('vacío',k); continue
    q8=quant(sat(c)); p=np.pad(m,1); b=m&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); q8=q8.copy(); q8[b]=quant(q8.astype(np.float32)/255*np.array([.36,.38,.52]))[b]
    ys,xs=np.where(m); y0,y1,x0,x1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; ax,ay=anc[k]; H,W=m.shape
    if (x0==0 or y0==0 or x1==W or y1==H): print('TOCA EL BORDE',k,(x0,y0,x1,y1),(W,H))
    sp[k]=(np.dstack([q8,m*255]).astype(np.uint8)[y0:y1,x0:x1],ax-x0,ay-y0)
    base=re.sub(r'_0$','',k)
    if k.endswith('_0') and base in objs.J and base!='pad' or re.match(r'convoy_\d+_0$',k):
        s=shadow(m,ax,int(ay))
        if s: z=np.zeros((*s[0].shape,4),np.uint8); z[s[0]]=(14,18,44,255); yy,xx=np.where(s[0]); sp[(base if base in objs.J else k)+'_sh']=(z[yy.min():yy.max()+1,xx.min():xx.max()+1],s[1]-xx.min(),s[2]-yy.min())
ids=sorted(sp,key=lambda k:-sp[k][0].shape[0]); AW=4096; x=y=rh=0; pos={}
for k in ids:
    h,w=sp[k][0].shape[:2]
    if x+w+2>AW: x=0; y+=rh+2; rh=0
    pos[k]=(x,y); x+=w+2; rh=max(rh,h)
AH=(y+rh+17)//16*16; assert AH<=4096,AH; A=np.zeros((AH,AW,4),np.uint8); J={}
for k in ids:
    v,ax,ay=sp[k]; px,py=pos[k]; h,w=v.shape[:2]; A[py:py+h,px:px+w]=v; J[k]={'a':0,'x':px,'y':py,'w':w,'h':h,'ax':round(float(ax),1),'ay':round(float(ay),1),'cat':'shadow' if k.endswith('_sh') else 'prop'}
    if k.endswith('_sh'): J[k]['alpha']=.38
for n,(fn,fr,done,w,h,dn,cat,col) in objs.J.items():
    if n+'_0' not in J: print('falta',n); continue
    J[n]=dict(J[n+'_0'],cat=cat,col=col,fr=fr)
Image.fromarray(A,'RGBA').save(f'{OUT}/objs.png',optimize=True); json.dump({'atlas':[[AW,AH]],'sprites':J},open(f'{OUT}/objs.json','w')); print('atlas',AW,AH,'sprites',len(J),os.path.getsize(f'{OUT}/objs.png')//1024,'KB')
