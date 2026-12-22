#!/usr/bin/env python3
"""Efectos de combate en pixel art, generados por funciones: cada efecto es una intensidad 0-1 por fotograma cuantizada en 5 tonos planos (0 = transparente).
La hoja sale en grises y fx2.gd la colorea con la rampa del arma (sombra -> color -> luz -> blanco). 60 px = 1 m. uso: python3 make_fx.py [--sheet salida.png]"""
import sys, os, json, math
import numpy as np
from PIL import Image
OUT=os.path.abspath(os.path.dirname(os.path.abspath(__file__))+'/../../assets/fx2'); T=.5106; PX=60.0
rng=np.random.default_rng(7); TAU=2*math.pi
_L=rng.random((64,64))
def noise(x,y,px=64,py=64):
    """ruido de valor suave y periódico"""
    xi,yi=np.floor(x).astype(int),np.floor(y).astype(int); fx,fy=x-xi,y-yi; fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy); g=lambda a,b:_L[(b%py)%64,(a%px)%64]
    return (g(xi,yi)*(1-fx)+g(xi+1,yi)*fx)*(1-fy)+(g(xi,yi+1)*(1-fx)+g(xi+1,yi+1)*fx)*fy
def fbm(x,y,px=64): return .55*noise(x,y,px)+.3*noise(x*2,y*2+7,px*2)+.15*noise(x*4,y*4+3,px*4)
def sm(a,b,x): u=np.clip((x-a)/(b-a+1e-9),0,1); return u*u*(3-2*u)
def band(d,w): return np.clip(1-np.abs(d)/np.maximum(w,1e-6),0,1)
def eo(t,p=2.5): return 1-(1-t)**p
FX={}
def fx(name,w,h,n,fps,piv=None,loop=False,lv=(.10,.28,.48,.68,.86)):
    def deco(f):
        px,py=piv or (w/2,h/2); y,x=np.mgrid[0:h,0:w]; X=(x+.5-px)/PX; Y=(y+.5-py)/PX; fr=[]
        for i in range(n):
            t=i/n if loop else i/(n-1); v=np.nan_to_num(np.clip(f(X,Y,t),0,1)); q=np.zeros((h,w),np.uint8)
            for k,l in enumerate(lv): q[v>l]=k+1
            fr.append(q)
        FX[name]=dict(fr=fr,w=w,h=h,n=n,fps=fps,piv=[px,py],loop=loop); return f
    return deco
# --- suelo (vista isométrica: Y/T) ---
@fx('shock',420,224,11,24)
def shock(X,Y,t):
    """onda de choque: frente grueso, rasgado en lenguas hacia dentro, que corre por el suelo con un segundo frente más fino"""
    y=Y/T; r=np.hypot(X,y); a=np.arctan2(y,X)/TAU*20; n=fbm(a+r*.6,r*1.3-t*4,20); n2=noise(a*3,r*.8-t*3,60); R=.4+2.85*eo(t,2.3); w=(1.15-.75*t)*(.35+1.0*n2)
    d=(R-r)/np.maximum(w,.05); v=np.where(d>0,np.clip(1.15-d,0,1),band(r-R,.07+.05*(1-t)))*(.70+.55*n); v=np.where(n<t*.72-.05,0,v)*(1.12-.45*t)
    R2=.2+1.9*eo(max(0,t-.18)/.82,2); d=(R2-r)/(.42*(1-t)*(.3+n2)+.04); v=np.maximum(v,np.where(d>0,np.clip(1.1-d,0,1),0)*(n>.25+.5*t)*(t>.18)*(1.05-.6*t)); return np.maximum(v,np.clip(1.5-r/(1.1*(1-t)**1.5+.01),0,1)*(t<.4))
@fx('crack',300,160,9,14)
def crack(X,Y,t):
    """grietas incandescentes que se abren desde el punto de impacto y se apagan"""
    y=Y/T; P=np.stack([X,y],-1); v=np.zeros_like(X); g=np.random.default_rng(11); go=min(1,.35+t*4)
    def seg(p,q,w0,w1,l0,l1):
        nonlocal v
        if l0>go: return
        q=p+(q-p)*min(1,(go-l0)/(l1-l0)); e=q-p; u=np.clip(((P-p)@e)/(e@e+1e-9),0,1); d=np.linalg.norm((P-p)-u[...,None]*e,axis=-1); w=w0+(w1-w0)*u; v=np.maximum(v,np.clip(1.3-d/w,0,1)*(d<w))
    for i in range(8):
        p=np.zeros(2); a=TAU*(i+g.uniform(-.25,.25))/8; m=5
        for j in range(m):
            a+=g.uniform(-.6,.6); q=p+np.array([math.cos(a),math.sin(a)])*g.uniform(.30,.52); W=lambda k:.115*(1-k/m)+.03; seg(p,q,W(j),W(j+1),j/m,(j+1)/m)
            if j in (1,2,3) and g.random()<.75: b=a+g.choice([-1,1])*g.uniform(.6,1.1); seg(q,q+np.array([math.cos(b),math.sin(b)])*g.uniform(.25,.5),.05,.025,(j+1)/m,(j+2)/m)
            p=q
    r=np.hypot(X,y); return np.maximum(v*(1.1-1.0*t**1.3),np.clip(1.2-r/.6,0,1)*(1-t*1.8))
@fx('vortex',400,230,8,24,loop=True)
def vortex(X,Y,t):
    """torbellino: aspas de viento gruesas y afiladas que giran alrededor del cuerpo, a dos alturas"""
    v=np.zeros_like(X)
    for (h,R,W,g,m,o) in ((-.12,2.35,.62,1,3,0),(.55,1.75,.40,.85,2,1.1)):
        y=(Y+h)/T; r=np.hypot(X,y); a=np.arctan2(y,X)
        for j in range(m):
            ph=(TAU*t/m*(1)+TAU*j/m+o-a)%TAU if False else (a-TAU*t/m-TAU*j/m-o)%TAU; u=ph/3.6; w=W*np.clip(u,0,1)**1.3*np.clip((1.02-u)*14,0,1); d=R-r+.10*np.sin(ph*2); n=noise(a/TAU*18-t*0,r*3+j,18); s=np.clip(d/(w+1e-4),0,2)
            v=np.maximum(v,np.where((u<1.02)&(d>0)&(d<w),(1.12-s*.75)*(.62+.5*n)*(.35+.75*u)*g,0))
    return v
# --- impactos (de cara a cámara) ---
def star(X,Y,t,n,R,seed,wd=.16,ax=0.0):
    """estallido anime: púas triangulares desiguales que nacen del centro (dos largas en el eje `ax`) y se vacían por dentro al apagarse"""
    r=np.hypot(X,Y)+1e-6; a=np.arctan2(Y,X); v=np.zeros_like(X); o=eo(min(1,t*1.6+.18),3)
    for i in range(n):
        a0=ax+TAU*(i+.30*math.sin(seed+i*7.1))/n; k=1.0 if i in (0,n//2) else .34+.36*abs(math.sin(seed*3+i*2.3)); ln=R*k*o; d=(a-a0+math.pi)%TAU-math.pi; al=r*np.cos(d); s=np.abs(r*np.sin(d)); w=wd*(.6+.6*k)*(1-t)**.7*np.clip(1-al/ln,0,1)
        v=np.maximum(v,np.where((np.abs(d)<1.3)&(al<ln)&(s<w),1.0-.45*s/(w+1e-6)-.25*al/ln,0))
    return v*(r>R*1.15*max(0,t-.42)**.8)
@fx('hit',170,170,8,30)
def hit(X,Y,t):
    r=np.hypot(X,Y); a=np.arctan2(Y,X); n=noise(a/TAU*12+6,r*2-t*3,12); v=star(X,Y,t,9,1.35,1.3); v=np.maximum(v,np.clip(1.4-r/(.30*(1-t)+.004),0,1)*(t<.55)); return np.maximum(v,band(r-.3-.55*eo(t),.10*(1-t))*(n>.3+t*.5)*(1.05-t)*(t>.1))
@fx('hitbig',320,320,10,30)
def hitbig(X,Y,t):
    r=np.hypot(X,Y); a=np.arctan2(Y,X); n=fbm(a/TAU*14+7,r*1.4-t*3,14); v=star(X,Y,t,14,2.6,4.1,.30); v=np.maximum(v,np.clip(1.5-r/(.62*(1-t)**1.2+.004),0,1)*(t<.6)); R=.45+1.45*eo(t); d=(R-r)/(.55*(1-t)*(.3+n)+.02); return np.maximum(v,np.where(d>0,np.clip(1.05-d,0,1),0)*(n>.2+t*.62)*(1.1-t*.7)*(t>.08))
@fx('cut',300,80,7,30)
def cut(X,Y,t):
    """destello de corte: línea afilada que se estira y se parte"""
    L=.5+2.0*eo(min(1,t*2.2)); w=.20*(1-t)**1.3+.006; u=np.clip(1-np.abs(X)/L,0,1); c=np.clip(1.6-np.abs(Y+.05*X*X)/(w*u**.8+1e-4),0,1)*(np.abs(X)<L); return c*(np.abs(X)>L*max(0,t-.45)*1.7)
@fx('parry',260,260,9,28)
def parry(X,Y,t):
    r=np.hypot(X,Y); a=np.arctan2(Y,X); hx=np.maximum(np.abs(X),np.abs(X)*.5+np.abs(Y)*.866); R=.35+1.4*eo(t); v=band(hx-R,.16*(1-t)+.015)*(1.2-t); v=np.maximum(v,band(hx-R*.66,.07*(1-t)+.01)*(1-t)); return np.maximum(v,np.maximum(star(X,Y,t,8,1.9,2.2,.20,.6),np.clip(1.5-r/(.4*(1-t)+.01),0,1)*(t<.6)))
# --- disparos (hacia +X, pivote en la boca) ---
@fx('muzzle',150,110,5,34,(20,55))
def muzzle(X,Y,t):
    n=fbm(X*4-t*5,Y*7+3); L=1.75*(1-.35*t); w=.36*np.clip(X/.5,0,1)**.6*np.clip(1-X/L,0,1)+.02; v=np.clip(1.55-np.abs(Y)/(w*(1-t*.55)),0,1)*(X>-.04)*(X<L)*(.72+.5*n)
    for s in (-1,1): d=np.abs(Y-s*X*1.05); v=np.maximum(v,np.clip(1.25-d/(.09*np.clip(1-X/.85,0,1)+.003),0,1)*(X>0)*(X<.85*(1-t*.3)))
    return np.maximum(v,np.clip(1.6-np.hypot(X,Y)/(.30*(1-t)+.02),0,1))*(1-.5*t)
@fx('bolt',84,30,4,24,(58,15),True)
def bolt(X,Y,t):
    n=noise(X*7+t*8,Y*9+2,8); head=np.clip(1.7-np.hypot(X*.75,Y*1.25)/.17,0,1); tl=np.clip(1+X/.95,0,1); w=.15*tl**.7; return np.maximum(head,np.clip(1.45-np.abs(Y+.03*np.sin(X*14+t*TAU))/(w+.004),0,1)*(X<0)*(tl>0)*(.55+.6*n*tl+.25*tl))
@fx('boltbig',150,72,4,24,(100,36),True)
def boltbig(X,Y,t):
    r=np.hypot(X*.9,Y); a=np.arctan2(Y,X); n=noise(X*4+t*8,Y*5+2,8); head=np.clip(1.65-r/(.36+.03*np.sin(a*5+t*TAU)),0,1); tl=np.clip(1+X/1.6,0,1); v=np.clip(1.35-np.abs(Y+.07*np.sin(X*8+t*TAU))/(.32*tl+.004),0,1)*(X<0)*(tl>0)*(.4+.75*n*tl+.2*tl); return np.maximum(np.maximum(head,v),band(r-.46,.05)*(np.sin(a*3+t*TAU)>.1)*.7)
@fx('beam',760,150,9,26,(24,75))
def beam(X,Y,t):
    """megadisparo: núcleo blanco, vaina ondulante y anillos que lo recorren"""
    n=fbm(X*1.6-t*9,Y*3+5); w=(.62*(1-t)**1.1+.03)*(1 if t>.05 else .6); L=12.2*min(1,.35+t*3); v=np.clip(1.6-np.abs(Y+.05*np.sin(X*3-t*22))/w,0,1)*(.60+.55*n)*(X>0)*(X<L); v=np.maximum(v,np.clip(1.8-np.hypot(np.where(X<0,X*2.2,X*.8),Y)/(.52*(1-t)+.02),0,1))
    for c in (1.6,4.2,7.2,10): e=np.hypot((X-c-t*1.8)*2.6,Y)-(.55+.55*t); v=np.maximum(v,band(e,.11*(1-t)+.01)*(1.05-t)*(X<L))
    return v*(1.1-t*.55)
@fx('crescent',140,220,4,20,(92,110),True)
def crescent(X,Y,t):
    """media luna de energía que vuela (espada y guadaña)"""
    r=np.hypot(X+1.25,Y*.82); a=np.arctan2(Y*.82,X+1.25); n=noise(X*5-t*8,Y*4+1,8); u=np.clip(1-np.abs(a)/1.18,0,1); w=.62*u**.75; d=1.62-r; return np.where(d>0,np.clip(1.25-d/(w+.004),0,1)**.75*(.62+.5*n),band(d,.05))*(u>0)
@fx('strike',130,440,9,26,(65,400))
def strike(X,Y,t):
    """rayo orbital: columna fina que cae y salpica"""
    y=-Y; n=fbm(X*5,Y*2+t*9); w=.30*(1-t)**1.2+.012; v=np.clip(1.6-np.abs(X)/w,0,1)*(y>0)*(.62+.6*n)*(y>6.6*max(0,.35-t*3)); r=np.hypot(X,Y/T); v=np.maximum(v,band(r-.2-.8*eo(t),.18*(1-t)+.02)*(1.1-t)); return np.maximum(v,np.clip(1.6-r/(.5*(1-t)+.01),0,1)*(t<.75))
@fx('pillar',280,460,12,22,(140,400))
def pillar(X,Y,t):
    """erupción: columna de energía con llamas que suben y anillo en la base"""
    y=-Y; H=6.4*eo(min(1,t*2.4),2); n=fbm(X*2.4+9,Y*1.1+t*7); w=(1.25*(1-t)**.9+.03)*(.55+.45*np.clip(1-y/6.4,0,1))*(.72+.5*n); v=np.clip(1.45-np.abs(X)/(w+.001),0,1)*(y>-.1)*(y<H*(.45+.9*noise(X*4+3,Y*0+t*5)))*(.55+.65*n)*(1-.35*y/6.4); v=np.where(n<t*.72,v*.3,v)
    r=np.hypot(X,Y/T); return np.maximum(v,np.maximum(band(r-.4-1.7*eo(t),.32*(1-t)+.02)*(1.1-t),np.clip(1.6-r/(1.2*(1-t)+.01),0,1)*(t<.7)))
@fx('aura',190,230,8,18,(95,180),True)
def aura(X,Y,t):
    """carga: lenguas de energía que suben alrededor del cuerpo"""
    y=-Y; v=np.zeros_like(X); r=np.hypot(X,Y/T)
    for i in range(10):
        an=TAU*i/10; x0=1.02*math.cos(an); y0=-.52*math.sin(an); ph=(t+i*.37)%1; H=(1.0+.8*abs(math.sin(i*2.3)))*math.sin(math.pi*min(1,ph*1.15))+.05; u=np.clip((y-y0)/H,0,1); xx=x0*(1-.25*u)+.07*np.sin(u*5+ph*TAU); w=.15*(1-u)**.8*np.clip(u*8+.3,0,1); v=np.maximum(v,np.where((np.abs(X-xx)<w)&(y>y0-.05)&(y<y0+H),(1.1-.6*np.abs(X-xx)/(w+1e-4))*(1-.45*u),0)*(1 if math.sin(an)<=.2 else .62))
    return np.maximum(v,band(r-1.05,.10)*.95)
@fx('streak',260,110,6,28,(150,55))
def streak(X,Y,t):
    """líneas de velocidad de la esquiva"""
    v=np.zeros_like(X)
    for i in range(9):
        y0=-.72+.18*i; ln=.7+1.1*abs(math.sin(i*2.7)); c=-.5-1.1*t+.35*math.sin(i*4.1); u=np.clip(1-np.abs(X-c)/(ln*(1-.5*t)),0,1); v=np.maximum(v,np.clip(1.3-np.abs(Y-y0)/(.045*u*(1-t)+.002),0,1)*(u>0)*(.5+.5*abs(math.sin(i*1.9))))
    return v
@fx('dust',170,80,9,20,(85,62),lv=(.16,.34,.52,.72,.95))
def dust(X,Y,t):
    """polvareda baja que se abre a los lados (se dibuja con tonos tierra)"""
    v=np.zeros_like(X); n=fbm(X*4+t*2,Y*5+t*3)
    for i in range(13):
        s=(i/12*2-1); cx=s*(.2+1.05*eo(t))+.08*math.sin(i*5); cy=-.10-.34*abs(math.sin(i*2.9))*eo(t)*(1-.35*abs(s)); R=(.15+.20*abs(math.sin(i*1.7)))*(1-t)**.5*(.6+.8*min(1,t*4)); d=np.hypot(X-cx,(Y-cy)*1.2)/max(R,.001); v=np.maximum(v,np.where(d<1,.55+.45*(cy-Y)/max(R,.001)*.8,0)*(n>t*.62))
    return v*(Y<.12)
def main():
    os.makedirs(OUT,exist_ok=True); G=np.array([0,60,110,160,210,255],np.uint8); meta={}
    for k,f in FX.items():
        C=max(1,min(f['n'],2048//f['w'])); Rr=-(-f['n']//C); im=np.zeros((Rr*f['h'],C*f['w']),np.uint8)
        for i,q in enumerate(f['fr']): im[i//C*f['h']:(i//C+1)*f['h'],i%C*f['w']:(i%C+1)*f['w']]=q
        a=np.zeros(im.shape+(2,),np.uint8); a[...,0]=G[im]; a[...,1]=(im>0)*255; Image.fromarray(a,'LA').save(f'{OUT}/{k}.png',optimize=True); meta[k]={q:f[q] for q in ('w','h','n','fps','piv','loop')}; meta[k]['cols']=C; meta[k]['rows']=Rr   # en rejilla: ninguna hoja pasa de 2048 px
    json.dump(meta,open(f'{OUT}/fx2.json','w'))
    if '--sheet' in sys.argv:
        ramp=np.array([[52,56,68],[16,60,110],[30,130,190],[60,215,240],[170,250,255],[255,255,255]],np.uint8); rows=[ramp[np.concatenate([np.pad(q,((0,2),(0,2))) for q in f['fr']],1)] for f in FX.values()]; W=max(r.shape[1] for r in rows); s=np.concatenate([np.pad(r,((0,4),(0,W-r.shape[1]),(0,0)),constant_values=40) for r in rows],0); im=Image.fromarray(s); im.save(sys.argv[sys.argv.index('--sheet')+1])
    print({k:(f['n'],os.path.getsize(f'{OUT}/{k}.png')//1024) for k,f in FX.items()})
main()
