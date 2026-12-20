# Sprites de efectos 100 % propios (generados por código): runas de suelo, brillos, haces de luz, luciérnagas, hojas, polvo, niebla tileable, llama.
# uso: python3 fx_sprites.py OUTDIR
import sys, os, math, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from common import *
OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True); rng=np.random.RandomState(4)
def save(a,n): Image.fromarray(a,'RGBA').save(f'{OUT}/{n}.png')
def rune(R,name,seed):
    """círculo rúnico sobre el suelo: elipse de relación T (cámara isométrica)"""
    rx=int(R*ART_PPM); ry=int(R*ART_PPM*T); W=2*rx+8; H=2*ry+8; S=3
    im=Image.new('RGBA',(W*S,H*S),(0,0,0,0)); d=ImageDraw.Draw(im); cx,cy=W*S/2,H*S/2; r2=np.random.RandomState(seed)
    def pt(rr,a): return (cx+math.cos(a)*rr*rx*S*.97,cy+math.sin(a)*rr*ry*S*.97)
    cy_=(110,240,255,255); dim=(60,170,230,255)
    for rr,wd,col in ((1,3,cy_),(.86,2,dim),(.52,2,cy_)):
        d.ellipse((cx-rr*rx*S*.97,cy-rr*ry*S*.97,cx+rr*rx*S*.97,cy+rr*ry*S*.97),outline=col,width=wd*S)
    n=int(8+R*2)
    for k in range(n):   # glifos entre los anillos
        a=2*math.pi*k/n; p0=pt(.89,a); p1=pt(.99,a); d.line([p0,p1],fill=cy_,width=2*S)
        a2=a+math.pi/n; q=[pt(.62+.08*r2.rand(),a2),pt(.80,a2+.05),pt(.66,a2+.1)]; d.line(q,fill=dim,width=2*S)
    for k in range(3):   # triángulo / estrella central
        a=2*math.pi*k/3-math.pi/2; b=2*math.pi*(k+1)/3-math.pi/2; d.line([pt(.5,a),pt(.5,b)],fill=cy_,width=2*S)
    for k in range(6):
        a=2*math.pi*k/6; d.line([pt(.12,a),pt(.34,a)],fill=dim,width=2*S)
    im=im.resize((W,H),Image.LANCZOS); a=np.asarray(im).copy(); a[...,3]=(a[...,3]>90)*255; save(a,name)
rune(3.2,'rune_big',1); rune(1.4,'rune_small',2)
def radial(n,name,size,col,pw=2.0):
    y,x=np.mgrid[0:size,0:size]; r=np.hypot(x-size/2+.5,y-size/2+.5)/(size/2); a=np.clip(1-r,0,1)**pw
    out=np.zeros((size,size,4),np.uint8); out[...,:3]=col; out[...,3]=(a*255).astype(np.uint8); save(out,name)
radial(1,'glow',128,(255,255,255),1.8); radial(1,'glow_cyan',128,(90,220,255),1.8); radial(1,'glow_warm',128,(255,190,110),1.8); radial(1,'glow_violet',128,(180,120,255),1.8)
# haz de luz: paralelogramo suave
W,H=110,460; y,x=np.mgrid[0:H,0:W]; off=(y/H)*60; xx=x-off-10; prof=np.exp(-((xx-30)/18.0)**2)*(1-(y/H)**1.4)*np.clip(y/40,0,1)
out=np.zeros((H,W,4),np.uint8); out[...,:3]=(255,240,200); out[...,3]=(np.clip(prof,0,1)*255).astype(np.uint8); save(out,'shaft')
# luciérnaga: punto + halo
out=np.zeros((16,16,4),np.uint8); y,x=np.mgrid[0:16,0:16]; r=np.hypot(x-7.5,y-7.5); out[...,:3]=(230,255,150); out[...,3]=np.where(r<1.2,255,np.where(r<2.2,150,np.where(r<7,(np.clip(1-r/7,0,1)**2*110),0))).astype(np.uint8); save(out,'firefly')
# hojas (3 colores) 6x5 px y polvo
for i,c in enumerate([(120,190,70),(220,180,70),(80,150,90)]):
    out=np.zeros((6,6,4),np.uint8)
    for (px,py) in [(1,2),(2,1),(2,2),(3,2),(3,3),(4,3),(2,3)]: out[py,px]=(*c,255)
    out[2,2]=(int(c[0]*1.2) if c[0]*1.2<255 else 255,int(min(255,c[1]*1.2)),int(min(255,c[2]*1.2)),255); save(out,f'leaf{i}')
out=np.zeros((4,4,4),np.uint8); out[1:3,1:3]=(255,245,220,255); out[0,1:3]=out[3,1:3]=out[1:3,0]=out[1:3,3]=(255,245,220,90); save(out,'dust')
# niebla tileable (ruido de valor periódico)
def vnoise(n,seed,sz=256):
    g=np.random.RandomState(seed).rand(n,n); u=np.arange(sz)/sz*n; i0=np.floor(u).astype(int); f=u-i0; f=f*f*(3-2*f); i1=(i0+1)%n
    A=g[np.ix_(i0,i0)]; B=g[np.ix_(i0,i1)]; C=g[np.ix_(i1,i0)]; D=g[np.ix_(i1,i1)]; fx=f[None,:]; fy=f[:,None]
    return A*(1-fx)*(1-fy)+B*fx*(1-fy)+C*(1-fx)*fy+D*fx*fy
f=vnoise(3,1)*.5+vnoise(6,2)*.3+vnoise(12,3)*.2; f=np.clip((f-.35)*2.2,0,1)
out=np.zeros((256,256,4),np.uint8); out[...,:3]=(200,225,235); out[...,3]=(f**1.4*255).astype(np.uint8); save(out,'fog')
# llama (6 fotogramas 24x32)
for fr in range(6):
    out=np.zeros((32,24,4),np.uint8); y,x=np.mgrid[0:32,0:24]; t=fr/6*2*math.pi
    cx=12+np.sin(t+y*.15)*1.8*(1-y/32); w=np.clip((y-4)/28,0,1)**.7*7.5*(1-np.clip((y-26)/6,0,1)*.7)
    m=np.abs(x-cx)<w*(1-(1-y/32)*.1); inner=np.abs(x-cx)<w*.5
    out[m]=(255,150,40,255); out[m&inner]=(255,220,110,255); core=np.abs(x-cx)<w*.22; out[m&core&(y>14)]=(255,250,210,255); save(out,f'flame{fr}')
print('fx ok',len(os.listdir(OUT)))
