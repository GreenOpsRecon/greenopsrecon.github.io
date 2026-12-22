# Genera las baldosas isométricas del terreno (rombos CELL x CELL m) como funciones puras de la posición del mundo -> costuras imposibles.
# base: 4 variantes (paridad i%2,j%2); capas superpuestas: 16 máscaras de esquina x 4 paridades; agua: 16 x 8 fotogramas.
# uso: python3 terrain_tiles.py OUTDIR
import sys, os, json, math
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from common import *; from grade import grade
SRC=os.path.join(HERE,'..','..','zone_src','Zone_02_Forest','sources','textures'); OUT=sys.argv[1] if len(sys.argv)>1 else '.'
W,H=TILE_W,TILE_H; SSN=3; PER=4.0       # periodo del mundo (m) = 2 baldosas
_t={}
def tex(n):
    if n not in _t: _t[n]=np.asarray(Image.open(f'{SRC}/{n}_d.jpg').convert('RGB')).astype(np.float32)/255
    return _t[n]
def samp(a,u,v):
    h,w=a.shape[:2]; x=(u%1)*w; y=(v%1)*h; x0=np.floor(x).astype(int); y0=np.floor(y).astype(int); fx=(x-x0)[...,None]; fy=(y-y0)[...,None]
    x0%=w; y0%=h; x1=(x0+1)%w; y1=(y0+1)%h
    return (a[y0,x0]*(1-fx)*(1-fy)+a[y0,x1]*fx*(1-fy)+a[y1,x0]*(1-fx)*fy+a[y1,x1]*fx*fy)
def coords(ss):
    """para cada píxel (supermuestreado) de la baldosa: (a,b) metros locales dentro del rombo, y si cae dentro"""
    xs=(np.arange(W*ss)+.5)/ss; ys=(np.arange(H*ss)+.5)/ss; X,Y=np.meshgrid(xs,ys); dx=X-W/2; dy=Y-H/2
    ab=(dx/(W/2)*CELL/2); apb=(dy/(H/2)*CELL/2)   # (a-b)/... ver abajo
    a=CELL/2+ (dx/(W/2)*CELL/2) + (dy/(H/2)*CELL/2); b=CELL/2 - (dx/(W/2)*CELL/2) + (dy/(H/2)*CELL/2)
    inside=(np.abs(dx)/(W/2)+np.abs(dy)/(H/2))<1
    return a,b,inside
def noise(x,z,seed,oct=3):
    """ruido de valor periódico en PER metros"""
    rng=np.random.RandomState(seed); out=0; amp=1; tot=0
    for o in range(oct):
        n=int(PER*(2**o)/1.0*1.0)//1 or 1; n=max(2,int(PER*(1.6*2**o))); g=rng.rand(n,n).astype(np.float32)
        u=(x/PER)%1*n; v=(z/PER)%1*n; i0=np.floor(u).astype(int); j0=np.floor(v).astype(int); fu=u-i0; fv=v-j0; fu=fu*fu*(3-2*fu); fv=fv*fv*(3-2*fv)
        i1=(i0+1)%n; j1=(j0+1)%n; i0%=n; j0%=n
        val=g[j0,i0]*(1-fu)*(1-fv)+g[j0,i1]*fu*(1-fv)+g[j1,i0]*(1-fu)*fv+g[j1,i1]*fu*fv
        out=out+val*amp; tot+=amp; amp*=.5
    return out/tot
def ground(name,rep,par,ss=SSN,cat=None,light=1.0,seed=0):
    """rgb de la baldosa (H,W,3) con paridad par=(pi,pj)"""
    a,b,ins=coords(ss); X=a+CELL*par[0]; Z=b+CELL*par[1]
    c=samp(tex(name),X/PER*rep,Z/PER*rep)
    # variación de gran escala (parches) periódica
    n=noise(X,Z,seed+7)[...,None]; c=c*(.72+.56*n)*light
    c=grade(c,cat or name)
    c=c.reshape(H,ss,W,ss,3).mean((1,3)); return c
def marks(img,par,seed,n,light,dark,shape='blade',minsep=0):
    """pinta n marcas (briznas/guijarros) por periodo de 4x4 m, repetidas en los periodos vecinos: función pura del mundo -> sin costuras"""
    rng=np.random.RandomState(seed); P=rng.rand(n,2)*PER; K=rng.rand(n)
    for dx in (-1,0,1,2):
        for dz in (-1,0,1,2):
            for (x,z),kk in zip(P,K):
                X=x+dx*PER-CELL*par[0]; Z=z+dz*PER-CELL*par[1]   # a,b locales
                sx=W/2+(X-Z)*(W/2)/CELL; sy=H/2+(X+Z-CELL)*(H/2)/CELL
                if shape=='blade':
                    px=[(0,0,dark),(1,0,dark),(0,-1,light),(0,-2,light),(1,-3 if kk>.5 else -2,light)]
                    if kk>.8: px+=[(-1,-1,light),(-1,-2,light)]
                else: px=[(0,0,dark),(1,0,dark),(0,-1,light),(1,-1,light)]
                for ox,oy,col in px:
                    ix=int(round(sx))+ox; iy=int(round(sy))+oy
                    if 0<=ix<W and 0<=iy<H and (abs(ix+.5-W/2)/(W/2)+abs(iy+.5-H/2)/(H/2))<1: img[iy,ix]=col
    return img
def field(mask,par,seed,ss=1,wob=.34):
    """g(a,b) > 0 dentro de la capa. f = suma de pesos bilineales de las esquinas activas; seamless: depende solo de las esquinas del borde y de ruido periódico."""
    a,b,ins=coords(ss); u=a/CELL; v=b/CELL
    wts=[(1-u)*(1-v),u*(1-v),u*v,(1-u)*v]; f=sum(wts[k] for k in range(4) if mask>>k&1)
    X=a+CELL*par[0]; Z=b+CELL*par[1]; n=noise(X,Z,seed)-.5
    # máscara 15 -> f=1: siempre dentro; máscara 0 -> f=0: nunca (n limitado)
    g=(f-.5)+n*wob*2*np.clip(np.minimum(f,1-f)*2.6,0,1)
    return g,ins
def save(arr,alpha,path):
    im=np.dstack([np.clip(arr*255,0,255).astype(np.uint8),(alpha*255).astype(np.uint8)]); Image.fromarray(im,'RGBA').save(path)
def main():
    os.makedirs(OUT,exist_ok=True)
    meta={'tile':[W,H],'cell':CELL,'groups':{}}
    PAR=[(0,0),(1,0),(0,1),(1,1)]
    # --- base: hierba (4 variantes)
    for k,p in enumerate(PAR):
        c=ground('grass',2,p,cat='grass',light=1.05); ins=coords(1)[2]
        c=marks(c,p,5,70,np.array([.62,.85,.30]),np.array([.10,.26,.18])); c=marks(c,p,9,26,np.array([.85,.92,.45]),np.array([.16,.32,.20]))
        save(c,ins,f'{OUT}/base_grass_{k}.png')
    LIGHT={'dirt':1.9,'forest':1.5,'rockg':1.4,'sand':1.0,'moss':1.15,'stone':1.25}
    LAYERS={ # nombre: (textura, repeticiones, categoría de color, semilla, borde claro?)
     'dirt':('mud',2,'dirt',11,.30),'sand':('sand',2,'sand',23,.30),'forest':('forest',2,'forest',31,.42),'stone':('cobble',4,'stone',41,.08),
     'moss':('moss',2,'moss',53,.40),'rockg':('rock',1,'rockg',61,.30)}
    for ln,(tx,rep,cat,seed,wob) in LAYERS.items():
        for k,p in enumerate(PAR):
            col=ground(tx,rep,p,cat=cat,seed=seed,light=LIGHT.get(ln,1.0))
            if ln=='forest': col=marks(col,p,seed+3,34,np.array([.62,.44,.18]),np.array([.12,.14,.10]))
            if ln=='moss': col=marks(col,p,seed+3,40,np.array([.58,.88,.40]),np.array([.10,.30,.18]))
            if ln=='sand': col=marks(col,p,seed+3,18,np.array([.95,.90,.72]),np.array([.62,.52,.34]),shape='pebble')
            if ln=='dirt': col=marks(col,p,seed+3,26,np.array([.72,.56,.38]),np.array([.20,.12,.08]),shape='pebble')
            for m in range(1,16):
                g,ins=field(m,p,seed+13,ss=1,wob=wob)
                alpha=(g>0)&ins; col2=col.copy()
                if ln!='stone':   # reborde oscuro (sombra de la capa) y luz interior
                    rim=(g>0)&(g<.075)&ins; col2[rim]=col2[rim]*.62
                save(col2,alpha,f'{OUT}/{ln}_{m}_{k}.png')
            if m==15 or True:   # máscara 15 completa (sin ruido)
                pass
        meta['groups'][ln]={'tex':tx}
    # --- agua: 16 máscaras x 8 fotogramas (loop exacto con t = 2*pi*f/8)
    def water(m,par,fr,seed=71):
        g,ins=field(m,par,seed,ss=1,wob=.36); a,b,_=coords(1); X=a+CELL*par[0]; Z=b+CELL*par[1]
        ph=2*math.pi*fr/8
        base=np.array([.10,.30,.40]); deep=np.array([.09,.30,.40]); shal=np.array([.26,.60,.58])
        n1=noise(X,Z,seed+1); tp=2*math.pi/PER
        st=np.sin((X+Z)*tp*5+ph+n1*3.0); env=np.sin((X-Z)*tp*2+n1*6+ph*0)*.5+.5
        depth=np.clip(g*3.2,0,1); col=shal[None,None]*(1-depth[...,None])+deep[None,None]*depth[...,None]
        band=np.sin((X+Z)*tp*3+n1*2.0)*.5+.5; col=col*(.9+.2*band[...,None])
        hl=(st>.95)&(env>.55)&(depth>.12); col[hl]=col[hl]*.45+np.array([.70,.92,.94])*.55
        dk=(st<-.93)&(env>.5); col[dk]=col[dk]*.8
        foam=(g>0)&(g<.04); col[foam]=col[foam]*.4+np.array([.88,.97,.96])*.6
        col=grade(col,'water'); return col,((g>0)&ins)
    for m in range(1,16):
        for k,p in enumerate(PAR):
            if k>0: continue   # el agua usa sólo la paridad (0,0) (periodo del ruido 4 m: costuras iguales gracias a 4 variantes; se generan abajo)
    for k,p in enumerate(PAR):
        for m in range(1,16):
            for fr in range(8):
                c,al=water(m,p,fr); save(c,al,f'{OUT}/water_{m}_{k}_{fr}.png')
    meta['water_frames']=8; json.dump(meta,open(f'{OUT}/tiles_meta.json','w'))
    print('tiles ok',len(os.listdir(OUT)))

if __name__=='__main__': main()
