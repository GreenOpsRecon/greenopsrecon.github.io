# Las 18 lunas del mapa de despliegue: esferas giratorias (12 fotogramas de 64 px) con un relieve propio cada una. Sale assets/ship/space/moons.png (12 columnas x 18 filas, fila = número de luna).
# uso: python3 moon_icons.py
import os
import numpy as np
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/ship/space/moons.png'); W=64; R=22.0; NF=12
def hsh(i,s): v=np.sin(i[...,0]*127.1+i[...,1]*311.7+i[...,2]*74.7+s*19.19)*43758.5453; return v-np.floor(v)
def noise(p,s=0):
    i=np.floor(p); f=p-i; f=f*f*(3-2*f); o=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1): o=o+hsh(i+np.array([a,b,c]),s)*(f[...,0] if a else 1-f[...,0])*(f[...,1] if b else 1-f[...,1])*(f[...,2] if c else 1-f[...,2])
    return o
fbm=lambda p,s=0:noise(p,s)*.5+noise(p*2.1,s+1)*.3+noise(p*4.3,s+2)*.2
def wor(p,s=0):
    i=np.floor(p); d1=np.full(p.shape[:-1],9.); d2=d1.copy(); idv=d1*0
    for a in(-1,0,1):
        for b in(-1,0,1):
            for c in(-1,0,1):
                n=i+np.array([a,b,c]); q=n+np.stack([hsh(n,s),hsh(n,s+5),hsh(n,s+9)],-1); d=np.linalg.norm(p-q,axis=-1); m=d<d1; d2=np.where(m,d1,np.minimum(d2,d)); idv=np.where(m,hsh(n,s+3),idv); d1=np.minimum(d1,d)
    return d1,d2,idv
C=lambda *c:np.array(c,float)
mix=lambda a,b,t:a+(b-a)*np.clip(t,0,1)[...,None]
def surf(k,p,lat):
    """(color, emisión 0-1) de la luna k en el punto p de la esfera unidad"""
    f=fbm(p*2.6,k); g=fbm(p*6,k+20); d1,d2,idv=wor(p*2.6,k); e=d2-d1; cr=np.clip((.34-d1)*5,0,1)*(idv>.55); rim=np.clip(1-np.abs(d1-.36)*14,0,1)*(idv>.55); z=f*0
    pal=lambda lo,hi,t=None:mix(C(*lo),C(*hi),(f*.7+g*.5) if t is None else t)
    if k==1: c=pal((.22,.12,.07),(.78,.52,.26)); s=np.clip((.30-d1)*7,0,1); return mix(c,C(1,.74,.22),s),s*.9
    if k==2: c=pal((.05,.04,.10),(.32,.26,.50)); return c,z
    if k==3: c=mix(C(.10,.26,.42),C(.62,.93,1),idv); s=np.clip((.07-e)*14,0,1); return mix(c,C(.9,1,1),s),s*.8
    if k==4: c=pal((.10,.07,.07),(.42,.32,.28)); s=np.clip((.11-e)*11,0,1); return mix(c,C(1,.52,.10),s),s
    if k==5: c=pal((.70,.84,.94),(1,1,1)); s=np.clip((.06-e)*15,0,1); return mix(c,C(.28,.58,.86),s),z
    if k==6: w=np.abs(np.sin((p[...,0]+p[...,1]*1.4+f*2.2)*5)); c=pal((.12,.22,.10),(.42,.62,.26)); s=np.clip((.22-w)*5,0,1); return mix(c,C(.40,.25,.13),s),np.clip((.06-w)*10,0,1)*.6
    if k==7: b=np.floor((lat*4.6+f*1.1)*2)%3/2; return mix(mix(C(.52,.33,.16),C(.97,.79,.48),b),C(.30,.17,.08),cr),z
    if k==8: c=pal((.05,.14,.34),(.52,.80,1)); a=np.arccos(np.clip(p@(C(.5,.25,.83)/np.linalg.norm([.5,.25,.83])),-1,1)); c=mix(c,C(.01,.02,.08),np.clip((.62-a)*6,0,1)); s=np.clip(1-np.abs(a-.64)*13,0,1); return mix(c,C(.35,.80,1),s),s*.8
    if k==9: c=mix(C(.18,.13,.12),C(.46,.36,.31),idv); s=np.clip((.055-e)*17,0,1)*(g>.44); return mix(mix(c,C(.08,.05,.05),np.clip((.07-e)*20,0,1)),C(1,.45,.12),s),s
    if k==10: c=pal((.16,.10,.34),(.60,.46,.92)); return mix(c,C(.92,.72,1),rim),rim*.4
    if k==11: c=mix(C(.52,.24,.04),C(1,.76,.26),idv*.7+f*.4); s=np.clip((.09-e)*12,0,1); return mix(c,C(.26,.11,.02),s),z+(idv>.8)*.45
    if k==12: c=pal((.36,.46,.44),(.84,.90,.80)); s=np.clip((f-.52)*14,0,1); return mix(c,C(.10,.68,.70),s),s*.25
    if k==13: a=np.floor(p[...,0]*5)*7+np.floor(p[...,1]*5)*13+np.floor(p[...,2]*5)*17; q=hsh(np.stack([a,a*0,a*0],-1),4); c=mix(C(.30,.33,.40),C(.76,.80,.86),q); t=np.clip((.10-np.abs(lat+.1))*16,0,1); s=t*(np.sin(np.arctan2(p[...,0],p[...,2])*14)>.35); return mix(mix(c,C(.10,.11,.15),t),C(1,.35,.25),s),s
    if k==14: w=np.sin(lat*7+f*5+p[...,0]*2); c=pal((.62,.78,.86),(.98,1,1)); s=np.clip((w-.45)*2.4,0,1); return mix(c,mix(C(.32,1,.70),C(.82,.62,1),g),s),s*.6
    if k==15: c=mix(pal((.62,.52,.14),(1,.94,.42)),C(.36,.20,.08),np.clip((g-.56)*9,0,1)); s=np.clip((.14-d1)*12,0,1); return mix(c,C(1,.55,.1),s),s
    if k==16: q=np.maximum.reduce([np.abs(p[...,0]*4%1-.5),np.abs(p[...,1]*4%1-.5)]); c=mix(C(.36,.20,.27),C(.86,.66,.74),f+.1); s=(q<.22)&(idv>.35); return mix(mix(c,C(.20,.10,.14),(q>.42)*1.),C(1,.60,.36),s*1.),s*.55
    if k==17: c=pal((.05,.20,.22),(.24,.62,.54)); a=np.clip((.33-d1)*6,0,1); s=np.clip((.13-d1)*12,0,1); return mix(mix(c,C(.95,.56,.78),a),C(.7,1,.9),s),s*.9
    if k==18: c=pal((.66,.56,.70),(.98,.92,.94)); a=np.arctan2(p[...,0],p[...,2]); s=np.clip((.075-np.abs(np.abs(lat)-.42))*20,0,1); t=(np.abs(lat)<.42)*(np.cos(a*12)>.93); return mix(mix(c,C(.86,.62,.22),s),C(.55,.36,.12),t*1.),z
def frame(k,fr):
    y,x=np.mgrid[0:W,0:W]; X=(x-W/2+.5)/R; Y=-(y-W/2+.5)/R; r2=X*X+Y*Y; ins=r2<1; Z=np.sqrt(np.clip(1-r2,0,1)); a=2*np.pi*fr/NF; ti=.28; X1=X*np.cos(ti)+Y*np.sin(ti); Y1=-X*np.sin(ti)+Y*np.cos(ti)
    p=np.stack([X1*np.cos(a)-Z*np.sin(a),Y1,X1*np.sin(a)+Z*np.cos(a)],-1); col,em=surf(k,p*1.0,Y1); L=np.clip(X*-.55+Y*.55+Z*.62,0,1); L=np.floor((L*.95+.12)*6)/5; rgb=col*(L*(1-em)+em*1.15)[...,None]; rgb=np.where((r2>.86)[...,None]&(em<.3)[...,None],rgb*.72,rgb); al=ins*1.
    def ring(r0,r1,c,sq=.30,seg=None):
        """anillo en perspectiva: la mitad de detrás queda tapada por la esfera"""
        nonlocal rgb,al
        q=np.hypot(X1,Y1/sq); m=(q>r0)&(q<r1)&~(ins&(Y1>0)); 
        if seg is not None: m&=seg(np.arctan2(Y1/sq,X1))
        rgb=np.where(m[...,None],C(*c)*(.75+.25*(Y1<0))[...,None],rgb); al=np.where(m,1.,al)
    if k==2: q=np.sqrt(r2); m=(q>=1)&(q<1.13+.10*(np.sin(np.arctan2(Y,X)*9+a)>.2)); rgb=np.where(m[...,None],C(1,.78,.30),rgb); al=np.where(m,1.,al)
    if k==10:   # luna partida: una grieta la separa y suelta esquirlas
        g=np.abs(X*.8+Y*.6-.22+.10*np.sin(Y*9)); al=np.where(ins&(g<.075),0.,al)
        for i in range(6): an=a+i*1.05; m=np.hypot(X-1.25*np.cos(an),Y-.42*np.sin(an))<.07+.03*(i%3); m&=~(ins&(np.sin(an)>0)); rgb=np.where(m[...,None],C(.62,.50,.92),rgb); al=np.where(m,1.,al)
    if k==12: ring(1.18,1.34,(.95,.78,.34))
    if k==14: ring(1.20,1.27,(.60,1,.86)); ring(1.33,1.38,(.80,.66,1))
    if k==18: ring(1.16,1.40,(.90,.70,.30),.34,lambda t:np.cos((t-a)*12)>-.35)
    if k==7: ring(1.22,1.42,(.78,.62,.38),.26,lambda t:np.sin(t*23+k)>-.55)
    return np.dstack([np.clip(rgb,0,1),al])
im=Image.fromarray((np.vstack([np.hstack([frame(k,f) for f in range(NF)]) for k in range(1,19)])*255).astype(np.uint8),'RGBA')
q=im.convert('RGB').quantize(200,dither=0).convert('RGBA'); q.putalpha(im.getchannel('A')); q.save(OUT,optimize=True); print(q.size,os.path.getsize(OUT)//1024,'KB')
