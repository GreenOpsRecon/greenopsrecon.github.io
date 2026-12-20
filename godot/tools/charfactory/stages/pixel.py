# Etapa PIXEL: renders 3D (RGBA, supermuestreados) -> pixel art híbrido anime con paleta global, contorno selectivo y alfa duro.
# uso: python3 pixel.py RAWDIR OUTDIR [--size 192] [--colors 40] [--palette palette.json]
import sys, os, json, glob
import numpy as np
from PIL import Image, ImageFilter
def opt(a,k,d): return a[a.index(k)+1] if k in a else d
def grade(rgb):
    """los renders Workbench salen oscuros/planos: sube luz, saturación y contraste antes de cuantizar (look anime)"""
    x=rgb.astype(np.float32)/255.0
    x=np.clip(x*1.32,0,1)**0.86
    g=x.mean(2,keepdims=True); x=np.clip(g+(x-g)*1.28,0,1)
    x=np.clip((x-.5)*1.12+.5,0,1)
    return (x*255+.5).astype(np.uint8)
def down(img,size):
    """reducción por área con alfa premultiplicado (sin halos), nítida"""
    a=np.asarray(img.convert('RGBA')).astype(np.float32); al=a[...,3:]/255.0; pm=a[...,:3]*al
    im=Image.fromarray(np.concatenate([pm,a[...,3:]],2).astype(np.uint8),'RGBA') if False else None
    h,w=al.shape[:2]; f=w//size
    pm=pm.reshape(size,f,size,f,3).mean((1,3)); al2=al.reshape(size,f,size,f,1).mean((1,3))
    rgb=np.where(al2>1e-3,pm/np.maximum(al2,1e-3),0)
    return np.clip(rgb,0,255).astype(np.uint8), (al2[...,0])
def build_palette(files,size,n):
    tiles=[]
    for f in files:
        rgb,al=down(Image.open(f),size); rgb=grade(rgb); m=al>0.5
        if m.any(): tiles.append(rgb[m])
    px=np.concatenate(tiles,0); side=int(np.sqrt(len(px)))+1
    buf=np.zeros((side*side,3),np.uint8); buf[:len(px)]=px; buf[len(px):]=px[:side*side-len(px)] if len(px)<side*side else 0
    img=Image.fromarray(buf.reshape(side,side,3),'RGB')
    q=img.quantize(colors=n,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
    pal=np.array(q.getpalette()[:n*3],np.uint8).reshape(-1,3)
    # colores de acento (brillos turquesa/dorados, poco frecuentes): paleta propia para que el cuantizador no los funda con grises
    f=px.astype(np.float32)/255; mx=f.max(1); mn=f.min(1); sat=(mx-mn)/np.maximum(mx,1e-3); acc=px[(sat>0.42)&(mx>0.55)]
    if len(acc)>200:
        m=int(np.sqrt(len(acc)))+1; bb=np.zeros((m*m,3),np.uint8); bb[:len(acc)]=acc; bb[len(acc):]=acc[:m*m-len(acc)] if len(acc)<m*m else 0
        q2=Image.fromarray(bb.reshape(m,m,3),'RGB').quantize(colors=14,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE)
        pal=np.concatenate([pal,np.array(q2.getpalette()[:14*3],np.uint8).reshape(-1,3)],0)
    return pal
def to_pixel(path,size,pal):
    rgb,al=down(Image.open(path),size); rgb=grade(rgb)
    # sin suavizado: cada píxel -> color más cercano de la paleta global (sin dithering)
    d=((rgb[:,:,None,:].astype(np.int32)-pal[None,None,:,:].astype(np.int32))**2).sum(3); idx=d.argmin(2); out=pal[idx]
    m=al>0.5
    # contorno selectivo de 1 px: color vecino oscurecido (nunca negro puro), solo hacia fuera
    pad=np.pad(m,1); ring=~m & (pad[:-2,1:-1]|pad[2:,1:-1]|pad[1:-1,:-2]|pad[1:-1,2:])
    outp=np.zeros((size,size,4),np.uint8); outp[m,:3]=out[m]; outp[m,3]=255
    ys,xs=np.nonzero(ring)
    for y,x in zip(ys,xs):
        c=[]
        for dy,dx in ((1,0),(-1,0),(0,1),(0,-1)):
            yy,xx=y+dy,x+dx
            if 0<=yy<size and 0<=xx<size and m[yy,xx]: c.append(out[yy,xx])
        col=np.mean(c,0)*0.28+np.array([10,8,22])*0.72*0+np.array([12,10,26])*0.0
        outp[y,x,:3]=np.clip(np.mean(c,0)*0.30+np.array([6,6,14]),0,255); outp[y,x,3]=255
    return Image.fromarray(outp,'RGBA')
if __name__=='__main__':
    a=sys.argv[1:]; RAW,OUT=a[0],a[1]; SIZE=int(opt(a,'--size',192)); N=int(opt(a,'--colors',40)); PALF=opt(a,'--palette',os.path.join(OUT,'palette.json'))
    if os.path.exists(PALF): pal=np.array(json.load(open(PALF))['colors'],np.uint8)
    else:
        sample=[f for an in ('combat_idle','relaxed_idle','walk_forward','melee_attack_1','heavy_attack') for f in sorted(glob.glob(f'{RAW}/{an}/*/*.png'))[::3]]
        pal=build_palette(sample,SIZE,N); os.makedirs(os.path.dirname(PALF),exist_ok=True); json.dump({'colors':pal.tolist()},open(PALF,'w'))
    if '--palette-only' in a: print('PALETTE',len(pal)); sys.exit(0)
    cnt=0
    ON=opt(a,'--anims','').split(',') if opt(a,'--anims','') else None
    for f in sorted(glob.glob(f'{RAW}/*/*/*.png')):
        if ON and f[len(RAW)+1:].split('/')[0] not in ON: continue
        rel=os.path.relpath(f,RAW); o=os.path.join(OUT,rel); os.makedirs(os.path.dirname(o),exist_ok=True)
        to_pixel(f,SIZE,pal).save(o,optimize=True); cnt+=1
    print('PIXEL frames',cnt)
