"""Dibujos de la pantalla de carga (pixel art propio; héroe y planetas salen de los sprites del juego).
uso: python3 tools/web/load/gen.py   → tools/web/load/*.png + chakra.woff2 (build_web.py los incrusta en index.html; thumb.png = portada, va suelta) y assets/boot.png (arranque de la versión de escritorio)"""
import numpy as np, subprocess, sys, os
from PIL import Image, ImageDraw
O='tools/web/load/'; W,H=640,360; CX,CY,R=320,118,74; rng=np.random.default_rng(7)
B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0+1/32
hx=lambda s:tuple(int(s[i:i+2],16) for i in (0,2,4))
def noise(h,w,c,seed):
    r=np.random.default_rng(seed); g=r.random((h//c+3,w//c+3)); y,x=np.mgrid[0:h,0:w]/c; i,j=y.astype(int),x.astype(int); u,v=y-i,x-j; u,v=u*u*(3-2*u),v*v*(3-2*v)
    return (g[i,j]*(1-v)+g[i,j+1]*v)*(1-u)+(g[i+1,j]*(1-v)+g[i+1,j+1]*v)*u
def fbm(h,w,c,seed): return sum(noise(h,w,max(2,c>>k),seed+k)*.5**k for k in range(4))/1.875
def ramp(v,cols,al=None):
    """v 0-1 → paleta escalonada con tramado; el nivel 0 es transparente"""
    h,w=v.shape; n=len(cols); d=np.tile(B,(h//4+1,w//4+1))[:h,:w]; k=np.clip(np.floor(np.clip(v,0,1)*n+d),0,n).astype(int)
    pal=np.array([(0,0,0,0)]+[hx(c)+((al[i] if al else 255),) for i,c in enumerate(cols)],np.uint8); return pal[k]
def save(a,n,q=64):
    i=a if isinstance(a,Image.Image) else Image.fromarray(a.astype(np.uint8),'RGBA'); i.quantize(q,method=Image.Quantize.FASTOCTREE,dither=Image.Dither.NONE).save(O+n,optimize=True); return i
# --- estrellas (mosaico que cubre toda la ventana) y nebulosa que se apaga antes de llegar a su borde
st=np.zeros((256,256,4),np.uint8)
for k in range(150):
    x,y=rng.integers(3,253,2); c=[hx('5a6fa8'),hx('8fb6e8'),hx('d8ecff'),hx('ffe2b0'),hx('a98be0')][rng.choice(5,p=[.45,.25,.12,.08,.10])]; st[y,x]=c+(255,)
    if k<7:
        for a,b in ((0,1),(1,0),(0,-1),(-1,0)): st[y+a,x+b]=tuple(v//2 for v in c)+(255,)
star=save(st,'stars.png',16)
nw,nh=960,440; y,x=np.mgrid[0:nh,0:nw]; e=np.clip(1-np.hypot((x-nw/2)/(nw/2),(y-nh/2+20)/(nh/2)),0,1)
f=fbm(nh,nw,150,11); g=fbm(nh,nw,90,23)
a=ramp(np.clip((f-.42)*2.6,0,1)*np.clip(e*2.2,0,1)*.95,['0d0b26','17103a','24154f','361c62']); b=ramp(np.clip((g-.5)*2.6,0,1)*np.clip(e*2.2,0,1)*.8,['08192e','0b2a44','0f4059'])
neb=Image.fromarray(a,'RGBA'); neb.alpha_composite(Image.fromarray(b,'RGBA')); save(neb,'nebula.png',16)
# --- eclipse: corona con rayos, disco negro con borde encendido y destello
def corona(seed,gain):
    s=360; y,x=np.mgrid[0:s,0:s]-s/2+.5; r=np.hypot(x,y); t=(np.arctan2(y,x)/(2*np.pi))%1
    def per(n,sd): q=np.random.default_rng(sd).random(n); p=t*n; i=p.astype(int)%n; u=p-np.floor(p); u=u*u*(3-2*u); return q[i]*(1-u)+q[(i+1)%n]*u
    ray=.45*per(9,seed)+.33*per(23,seed+1)+.22*per(61,seed+2); d=np.clip((r-R)/ (s/2-R-6),0,1)
    v=np.exp(-d*(9.5-7.2*ray))*gain*(1-d)**.6; v[r<R-1]=0
    return ramp(v,['2a1446','4a1d5e','7c2a63','b8434f','e8763a','ffb34a','ffe08a','fff8dc'],[150,190,220,255,255,255,255,255])
c1=save(corona(3,1.0),'cor1.png',32); c2=save(corona(40,1.1),'cor2.png',32)
s=2*R+8; y,x=np.mgrid[0:s,0:s]-s/2+.5; r=np.hypot(x,y); di=np.zeros((s,s,4),np.uint8); di[r<=R]=hx('05040c')+(255,)
cr=fbm(s,s,26,5); m=(r<R-2); q=ramp(np.where(m,np.clip((cr-.45)*1.5,0,1)*.7,0),['0a0916','100e20','161430']); di=np.where((q[...,3:]>0),q,di)
an=np.arctan2(-y,x); w=1.6+2.4*np.clip(np.cos(an-.9),0,1); di[(r<=R)&(r>R-w)]=hx('ffb34a')+(255,); di[(r<=R)&(r>R-w*.55)]=hx('fff4cf')+(255,); disc=save(di,'disc.png',24)
fl=np.zeros((81,81)); y,x=np.mgrid[0:81,0:81]-40; rr=np.hypot(x,y); fl=np.clip(1.25-rr/11,0,1)**1.4+np.clip(1-np.abs(x)/40,0,1)**2*(np.abs(y)<1.5-np.abs(x)/40)+np.clip(1-np.abs(y)/40,0,1)**2*(np.abs(x)<1.5-np.abs(y)/40)
flare=save(ramp(fl,['e8763a','ffb34a','ffe08a','fffbe8']),'flare.png',16)
# --- isla flotante con ruinas: silueta irregular entera, sin bordes cortados
iw,ih=330,92; top=22; isl=Image.new('RGBA',(iw,ih)); p=isl.load(); n1=np.random.default_rng(4).random(iw); 
lo=np.zeros(iw); hi=np.zeros(iw)
for i in range(iw):
    u=abs(i-iw/2)/(iw/2-3)
    if u>=1: lo[i]=-1; continue
    k=(1-u**1.7); sp=sum(max(0,1-abs(i-c)/w)*h for c,w,h in ((60,16,14),(105,20,24),(150,24,38),(188,22,30),(232,20,20),(276,14,10)))
    hi[i]=top+int(2.2*np.sin(i*.07)+1.5*np.sin(i*.21))*(u>.3)+int(6*u**5); lo[i]=hi[i]+3+k*16+sp*k+n1[i//3]*4
rock=fbm(ih,iw,22,31)
for i in range(iw):
    if lo[i]<0: continue
    for j in range(int(hi[i]),min(ih-1,int(lo[i]))):
        d=j-hi[i]; v=rock[j,i]+.14*np.sin((i+j*.6)*.35); dt=B[j%4,i%4]*.12; q=abs(i-iw/2); sf=15*max(0,1-(q/(iw/2-6))**2)**.6+1.5*np.sin(i*.33)*(q<140)   # sf = fondo de la superficie vista desde arriba
        c='100d20' if v+dt<.46 else '1a1633' if v+dt<.60 else '28214a'
        if d<1: c='ffc46a' if q<80 else 'c06a48' if q<125 else '5a3560'
        elif d<sf:   # suelo: la luz del eclipse se apaga hacia delante y hacia los lados
            l=1-.62*d/15-.55*(q/150)**1.5+(rock[(j*3)%ih,i]-.5)*.9+(B[j%4,i%4]-.5)*.35; c='b5624a' if l>.95 else '7f4552' if l>.66 else '553454' if l>.38 else '37284d'
        elif d<sf+1.2: c='6a4a7a' if q<150 else '3b2a5c'
        elif int(lo[i])-j<=1 and rock[j,i]>.5: c='3b2a5c'
        p[i,j]=hx(c)+(255,)
dr=ImageDraw.Draw(isl)
def pil(x,w,h,br):   # pilar en ruinas con la cara que mira al eclipse encendida
    y0=int(hi[x+w//2])+1; f=1 if x<iw/2 else -1
    for i in range(w):
        t=y0-h+int(br*abs(np.sin(i*2.1+x)))
        for j in range(max(0,t),y0+1):
            e=i if f<0 else w-1-i; c='ff9d52' if e==0 else '8a4458' if e==1 else '241c3e' if (j-y0)%7 else '110e22'
            p[x+i,j]=hx(c)+(255,)
    dr.rectangle([x-1,y0-2,x+w,y0],fill=hx('1a1530')+(255,)); 
for a_ in ((36,6,13,4),(52,8,20,5),(84,5,8,3),(250,5,9,3),(270,8,19,6),(292,6,12,4)): pil(*a_)
for i,h in ((70,4),(96,3),(112,2),(228,2),(240,4),(262,3)):   # cristales de icor
    for k in range(h): p[i,int(hi[i])-k]=hx('7dffb0' if k==h-1 else '2fc078')+(255,)
for x0,x1,y0,y1 in ((148,174,23,29),(190,207,26,33)):   # sombra de cada bota, hacia delante
    for i in range(x0,x1):
        for j in range(y0,y1):
            if ((i-(x0+x1)/2)/((x1-x0)/2))**2+((j-y0)/(y1-y0))**2<1 and p[i,j][3]: p[i,j]=tuple(int(v*.45) for v in p[i,j][:3])+(255,)
save(isl,'isle.png',32)
# --- héroe (guadaña, de espaldas): 5 fotogramas de su reposo
src=Image.open('assets/characters/Eclipse/Spritesheets/Idle/scythe_combat_idle.png').convert('RGBA'); fr=[src.crop((224*k,224*5,224*k+224,224*6)) for k in range(10)]
bb=[f.getbbox() for f in fr]; bx=(min(b[0] for b in bb)-1,min(b[1] for b in bb)-1,max(b[2] for b in bb)+1,max(b[3] for b in bb)+1); hw,hh=bx[2]-bx[0],bx[3]-bx[1]
he=Image.new('RGBA',(hw*10,hh)); [he.paste(f.crop(bx),(k*hw,0)) for k,f in enumerate(fr)]
A=np.array(he).astype(float); al=A[...,3]>0; up=al&~np.roll(al,1,0); sd=al&(~np.roll(al,1,1)|~np.roll(al,-1,1)); A[...,:3]*=.80; A[up,:3]=A[up,:3]*.35+np.array(hx('ffd28a'))*.65; A[sd&~up,:3]=A[sd&~up,:3]*.6+np.array(hx('ff9d52'))*.4
hero=save(np.clip(A,0,255),'hero.png',96); print('héroe',hw,hh,'pies x', [ (b[0]+b[2])//2-bx[0] for b in bb][:1])
# --- los seis planetas
for k,(n,w,h,d,t) in enumerate((('ocean',85,85,28,(.72,1.25,.62)),('rock',65,65,28,(1.1,.95,1.25)),('desert',81,81,28,(1,1,1)),('frost',73,73,28,(1,1,1)),('lava',77,77,28,(1.35,1.15,1.05)),('aether',161,89,50,(1,1,1)))):
    i=Image.open(f'assets/ship/space/planet_{n}.png').convert('RGBA').crop((0,0,w,h)); i=i.resize((d,round(h*d/w)),Image.Resampling.BOX); a_=np.array(i).astype(float); a_[...,:3]*=t; a_[...,3]=(a_[...,3]>120)*255; save(np.clip(a_,0,255),f'pl{k}.png',24)
# --- título: letras propias en una rejilla de píxeles
SS=1
def glyph(ch,h,t,c):
    """h alto, t grosor, c chaflán → máscara"""
    w={'I':t,'J':int(h*.62),'L':int(h*.66)}.get(ch,int(h*.74)); m=Image.new('1',(w,h)); d=ImageDraw.Draw(m); mid=(h-t)//2
    def bar(x0,y0,x1,y1): d.rectangle([x0,y0,x1-1,y1-1],fill=1)
    def cut(x,y,sx,sy,c=c):   # chaflán exterior
        for k in range(c): d.line([x,y+sy*k,x+sx*(c-1-k),y+sy*k],fill=0)
    if ch=='I': bar(0,0,t,h)
    if ch in 'ELPRC': bar(0,0,t,h)
    if ch in 'EPRSCJT' : bar(0 if ch!='J' else w//3,0,w,t)
    if ch in 'ELSCJ': bar(0,h-t,w,h)
    if ch=='E': bar(0,mid,w-t//2-1,mid+t)
    if ch in 'PR': bar(0,mid+t//3,w,mid+t+t//3); bar(w-t,0,w,mid+t+t//3)
    if ch=='S': bar(0,mid,w,mid+t); bar(0,0,t,mid+t); bar(w-t,mid,w,h)
    if ch=='J': bar(w-t,0,w,h); bar(0,h-t-t,t,h)
    if ch=='O': bar(0,0,w,t); bar(0,h-t,w,h); bar(0,0,t,h); bar(w-t,0,w,h)
    if ch=='T': bar((w-t)//2,0,(w-t)//2+t,h)
    if ch=='R': d.polygon([(t,mid+t),(t+t+1,mid+t),(w-1,h-1),(w-t-1,h-1)],fill=1)
    if ch in 'ECSO': cut(0,0,1,1)
    if ch in 'ECLO': cut(0,h-1,1,-1)
    if ch in 'PROS': cut(w-1,0,-1,1)
    if ch in 'PR': cut(w-1,mid+t+t//3-1,-1,-1)
    if ch in 'SOJ': cut(w-1,h-1,-1,-1)
    if ch=='S': cut(0,mid+t-1,1,-1); cut(w-1,mid,-1,1)
    if ch in 'EL': cut(w-1,h-1,-1,-1,max(2,c//2))
    if ch in 'ET': cut(w-1,0,-1,1,max(2,c//2))
    return np.array(m)
def word(s,h,t,c,gap):
    g=[glyph(q,h,t,c) for q in s]; w=sum(q.shape[1] for q in g)+gap*(len(g)-1); m=np.zeros((h,w),bool); x=0; xs=[]
    for q in g: m[:,x:x+q.shape[1]]|=q; xs.append(x); x+=q.shape[1]+gap
    return m,xs
def dil(m,k):
    for _ in range(k): m=m|np.roll(m,1,0)|np.roll(m,-1,0)|np.roll(m,1,1)|np.roll(m,-1,1)
    return m
def paint(m,cols,pad,line='04030c',hl=None):
    m=np.pad(m,pad); h,w=m.shape; o=np.zeros((h,w,4),np.uint8); o[dil(m,3)]=hx(line)+(255,); ys=np.arange(h)[:,None]-pad; v=np.clip(ys/(h-2*pad-1),0,1)*(len(cols)-1)
    k=np.clip(np.floor(v+np.tile(B,(h//4+1,w//4+1))[:h,:w]),0,len(cols)-1).astype(int); pal=np.array([hx(c)+(255,) for c in cols],np.uint8); o[m]=pal[k][m]
    o[m&~np.roll(m,1,0)]=hx(hl or 'ffffff')+(255,); o[m&~np.roll(m,-1,0)]=hx(cols[-1])+(255,); return o,m
E_,xs=word('ECLIPSE',44,10,7,9); cw=glyph('C',44,10,7).shape[1]
t,mk=paint(E_,['f4fdff','c9f4ff','8fe3f7','4fc3e6','2a8fc4','1f5f9a'],8)
save(t,'title.png',24); TW,TH=t.shape[1],t.shape[0]
g=np.zeros((TH+16,TW+16),float); mm=np.pad(mk,8); 
for k in range(9): g=np.maximum(g,dil(mm,k)*(1-k/9)**1.6)
g[mm]=1; save(ramp(g*.9,['12508a','2390c8','7fe0ff'],[70,120,170]),'glow.png',8)
P,_=word('PROJECT',14,3,3,13); t2,_=paint(P,['fff1c4','ffd27a','f0a04a'],5); save(t2,'proj.png',16); print('título',TW,TH,'proj',t2.shape)
# --- letra del juego recortada a lo que usa la página
subprocess.run([sys.executable,'-m','fontTools.subset','assets/fonts/ChakraPetch-Medium.ttf','--unicodes=U+0020-007E,U+00A1-00FF,U+2026,U+00B7','--flavor=woff2','--layout-features=kern',f'--output-file={O}chakra.woff2'],check=True)
# --- composición fija para el arranque de escritorio
im=Image.new('RGBA',(W,H),hx('05050f')+(255,)); [im.alpha_composite(star,(x,y)) for x in range(0,W,256) for y in range(0,H,256)] if 0 else None
full=Image.new('RGBA',(W+256,H+256)); [full.alpha_composite(star,(x,y)) for x in range(0,W,256) for y in range(0,H,256)]; im.alpha_composite(full.crop((0,0,W,H)))
im.alpha_composite(neb.crop((160,40,800,400)))
def at(n,x,y): im.alpha_composite(Image.open(O+n).convert('RGBA'),(int(x),int(y)))
at('cor1.png',CX-180,0) if CY>=180 else im.alpha_composite(c1.crop((0,180-CY,360,360)),(CX-180,0)); im.alpha_composite(disc,(CX-R-4,CY-R-4)); at('flare.png',CX+46-40,CY-58-40)
import math
for k,a_ in enumerate((172,146,118,62,34,8)):
    i=Image.open(O+f'pl{k}.png').convert('RGBA'); im.alpha_composite(i,(round(CX+240*math.cos(math.radians(a_))-i.width/2),round(190-165*math.sin(math.radians(a_))-i.height/2)))
at('isle.png',CX-iw//2,184); im.alpha_composite(hero.crop((0,0,hw,hh)),(CX-round(hw*.62),210-hh+4)); at('proj.png',CX-t2.shape[1]//2,233); at('title.png',CX-TW//2,250)
im.convert('RGB').resize((1280,720),Image.Resampling.NEAREST).quantize(128,dither=Image.Dither.NONE).save('assets/boot.png',optimize=True)
im.convert('RGB').crop((0,0,640,336)).resize((1280,672),Image.Resampling.NEAREST).save(O+'thumb.png',optimize=True)   # portada del enlace
for f in sorted(os.listdir(O)): print(f,Image.open(O+f).size if f.endswith('png') else '',os.path.getsize(O+f))
