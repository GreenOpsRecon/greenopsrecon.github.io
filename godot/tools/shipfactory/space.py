# Fondo espacial en arte pixel para la nave (assets/ship/space/), todo procedural (numpy/PIL):
#   stars_far.png / stars_near.png  campos de estrellas repetibles (512 px de arte)
#   nebula.png                      nebulosa repetible (ruido periódico por FFT, posterizada con tramado Bayer)
#   planet_<n>.png                  hoja de fotogramas de un planeta girando (columnas de 8) + space.json
# Uso: python3 space.py [destino=../../assets/ship/space]
import sys, os, json, math
import numpy as np
from PIL import Image
DST=sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/ship/space')
os.makedirs(DST,exist_ok=True); R=np.random.RandomState(11); N=512
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0
def pnoise(n,beta,seed):
    """ruido periódico (se repite sin costuras) con espectro 1/f^beta, normalizado a 0..1"""
    r=np.random.RandomState(seed); f=np.fft.fftfreq(n); k=np.hypot(*np.meshgrid(f,f)); k[0,0]=1
    a=np.fft.ifft2(np.fft.fft2(r.randn(n,n))/k**beta).real; return (a-a.min())/(a.max()-a.min())
def stars(count,bright,big,seed):
    r=np.random.RandomState(seed); a=np.zeros((N,N,4),np.uint8)
    cols=np.array([(255,255,255),(200,220,255),(255,236,200),(170,200,255),(255,210,230)])
    for _ in range(count):
        x,y=r.randint(0,N,2); c=cols[r.randint(len(cols))]; v=r.uniform(*bright)
        a[y,x,:3]=(c*v).astype(np.uint8); a[y,x,3]=255
    for _ in range(big):                                          # estrellas en cruz con halo
        x,y=r.randint(4,N-4,2); c=cols[r.randint(len(cols))]
        a[y,x]=(*c,255)
        for dx,dy,v in ((1,0,.7),(-1,0,.7),(0,1,.7),(0,-1,.7),(2,0,.35),(-2,0,.35),(0,2,.35),(0,-2,.35)):
            a[y+dy,x+dx]=(*(c*v).astype(np.uint8),int(255*v))
    Image.fromarray(a,'RGBA')
    return a
Image.fromarray(stars(1400,(.25,.7),0,1),'RGBA').save(f'{DST}/stars_far.png')
Image.fromarray(stars(260,(.6,1.0),14,2),'RGBA').save(f'{DST}/stars_near.png')
# nebulosa: dos capas de color (violeta y azul verdoso) con densidad posterizada a 5 niveles y tramado
d1=pnoise(N,1.35,3); d2=pnoise(N,1.5,4); det=pnoise(N,.9,5)
den=np.clip((d1-.45)*2.2+(det-.5)*.35,0,1); den2=np.clip((d2-.55)*2.4+(det-.5)*.3,0,1)
lv=lambda d:np.floor(np.clip(d*5+BAYER[np.arange(N)[:,None]%4,np.arange(N)[None]%4]-.5,0,4.99))/4.0
q1=lv(den); q2=lv(den2)
c1=np.array([96,40,150]); c1b=np.array([190,90,200]); c2=np.array([30,110,150]); c2b=np.array([90,200,220])
rgb=(q1[...,None]*(c1+(c1b-c1)*q1[...,None]**2))+(q2[...,None]*(c2+(c2b-c2)*q2[...,None]**2))
al=np.clip(q1*.55+q2*.5,0,.8)
Image.fromarray(np.dstack([rgb.clip(0,255),al*255]).astype(np.uint8),'RGBA').save(f'{DST}/nebula.png')
# ---------------------------------------------------------------- planetas
def sphere_frames(name,Rad,F,surf,ring=None,light=(-.6,-.45,.66),pal=None,atm=None):
    Rr=Rad*(2.3 if ring else 1.0); W=int(2*Rr+4)|1; H=int(2*Rad+4+(Rad*.5 if ring else 0))|1; cx,cy=W//2,H//2
    yy,xx=np.mgrid[0:H,0:W]; X=(xx-cx+.5)/Rad; Y=(yy-cy+.5)/Rad; rr=X*X+Y*Y; ins=rr<1
    Zs=np.sqrt(np.clip(1-rr,0,1)); L=np.array(light)/np.linalg.norm(light)
    tilt=.35; Yt=Y*math.cos(tilt)-Zs*math.sin(tilt); Zt=Y*math.sin(tilt)+Zs*math.cos(tilt)
    lat=np.arcsin(np.clip(-Yt,-1,1)); lon0=np.arctan2(X,Zt)
    sh=np.clip(X*L[0]+Y*L[1]+Zs*L[2],0,1); band=np.floor(np.clip(sh*4+BAYER[yy%4,xx%4]*.9-.2,0,3.99))/3.0
    frames=[]
    for f in range(F):
        lon=(lon0+2*math.pi*f/F)%(2*math.pi); c=surf(lon,lat)
        col=c*(.18+.82*band[...,None]); col=np.where(ins[...,None],col,0)
        a=np.where(ins,255,0).astype(np.float32)
        if atm is not None:                                             # borde atmosférico
            rim=ins&(rr>.8); col[rim]=col[rim]*.55+np.array(atm)*.45*(.4+.6*band[rim,None])
            halo=(rr>=1)&(rr<1.12); col[halo]=np.array(atm)*.7; a[halo]=110
        if ring:
            rx=X/2.2; ry=Y/(2.2*.28); rd=np.sqrt(rx*rx+ry*ry); rm=(rd>.55)&(rd<1.0)&~((rd>.72)&(rd<.76))
            front=rm&((Y>0)|~ins); rc=np.array(ring)*(.75+.25*np.sin(rd*40))[...,None]
            rc=rc*np.where(ins&(Y<0),.5,1)[...,None]*np.where((~ins)&(Y<0)&(rr<1.2),1,1)[...,None]
            sh_r=rm&(~ins)&(np.abs(X)<1)&(Y<0)&(Y>-.35)                    # sombra del planeta sobre el anillo
            col[front]=rc[front]; a[front]=255; col[sh_r]=col[sh_r]*.35
        im=np.dstack([col.clip(0,255),a]).astype(np.uint8)
        # contorno oscuro de 1 px
        s=im[...,3]>200; p=np.pad(s,1); e=s&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); im[e,:3]=(im[e,:3]*.5).astype(np.uint8)
        frames.append(im)
    cols=8; rows=math.ceil(F/cols); sheet=np.zeros((rows*H,cols*W,4),np.uint8)
    for i,im in enumerate(frames): r_,c_=divmod(i,cols); sheet[r_*H:(r_+1)*H,c_*W:(c_+1)*W]=im
    Image.fromarray(sheet,'RGBA').quantize(48,method=Image.FASTOCTREE).convert('RGBA').save(f'{DST}/planet_{name}.png')
    return dict(n=name,w=W,h=H,frames=F,cols=cols)
def lonlat_noise(seed,scale):
    r=np.random.RandomState(seed); P=r.randn(6,3)
    def f(lon,lat):
        x=np.cos(lat)*np.cos(lon); y=np.cos(lat)*np.sin(lon); z=np.sin(lat); v=0
        for i,(a,b,c) in enumerate(P): v=v+np.sin((x*a+y*b+z*c)*scale*(1+i*.7)+i)/(1+i*.6)
        return v
    return f
ng=lonlat_noise(1,3.0)
def gas(lon,lat):
    t=lat*7+ng(lon,lat)*.35; b=(np.sin(t)+np.sin(t*2.3+1)*.5)
    c1=np.array([232,190,140]); c2=np.array([190,110,70]); c3=np.array([250,230,200])
    k=np.clip(b*.5+.5,0,1)[...,None]; col=c2+(c1-c2)*k; col=np.where((np.abs(b)<.15)[...,None],c3,col)
    spot=((lon-2.0)**2/.09+(lat+.35)**2/.012)<1; col[spot]=(200,80,60); return col
nr=lonlat_noise(2,4.0); nc=lonlat_noise(3,6.0)
def rocky(lon,lat):
    v=nr(lon,lat); col=np.where((v>.4)[...,None],np.array([150,70,120]),np.array([110,50,100]))
    col=np.where((v<-.6)[...,None],np.array([70,30,70]),col); cr=nc(lon,lat)>1.35; col[cr]=(180,110,150); return col.astype(np.float32)
ni=lonlat_noise(4,3.5); nl=lonlat_noise(5,5)
def ocean(lon,lat):
    v=ni(lon,lat); col=np.where((v>.5)[...,None],np.array([80,170,120]),np.array([40,90,170]))
    cl=nl(lon,lat)>.8; col=np.where(cl[...,None],np.array([235,245,255]),col)
    ice=np.abs(lat)>1.15; col[ice]=(230,240,250); return col.astype(np.float32)
nm=lonlat_noise(6,5)
def moon(lon,lat):
    v=nm(lon,lat); col=np.where((v>.3)[...,None],np.array([170,170,180]),np.array([130,130,145])); return col.astype(np.float32)
# planetas de las zonas 3-6
nd=lonlat_noise(7,3.2); nd2=lonlat_noise(8,7); C=lambda *c:np.array(c)
def desert(lon,lat):
    v=nd(lon,lat); du=np.sin(lat*16+v*2.2); col=np.where((du>.25)[...,None],C(244,200,120),C(222,160,84)); col=np.where((v>.95)[...,None],C(176,104,58),col); col=np.where((v<-1.15)[...,None],C(250,226,170),col)
    oa=nd2(lon,lat)>1.9; col[oa]=(60,190,170); st=((lon-3.4)**2/.10+(lat-.25)**2/.05); col[(st<1)&(st>.45)]=(252,232,190); return col.astype(np.float32)
nf=lonlat_noise(9,3.6); nf2=lonlat_noise(10,6)
def frost(lon,lat):
    v=nf(lon,lat); w=nf2(lon,lat); col=np.where((v>.1)[...,None],C(228,242,255),C(150,196,236)); col=np.where((v<-.8)[...,None],C(70,120,190),col); col[np.abs(w-.2)<.10]=(60,110,190); col[np.abs(v+.8)<.10]=(120,240,230); return col.astype(np.float32)
nv=lonlat_noise(11,3.8); nv2=lonlat_noise(12,6.5)
def lava(lon,lat):
    v=nv(lon,lat); w=nv2(lon,lat); col=np.where((v>.2)[...,None],C(74,58,70),C(50,40,52)); cr=np.abs(v)<.17; col[cr]=(255,120,30); col[np.abs(v)<.07]=(255,220,90); col[w>1.7]=(255,90,30); return col.astype(np.float32)
na=lonlat_noise(13,2.6); na2=lonlat_noise(14,7)
def aether(lon,lat):
    v=na(lon,lat)+np.sin(lat*5)*.5; col=np.where((v>.3)[...,None],C(196,170,255),C(130,100,214)); col=np.where((v>1.2)[...,None],C(250,214,255),col); col=np.where((v<-.9)[...,None],C(60,46,130),col); col[na2(lon,lat)>1.8]=(110,250,240); return col.astype(np.float32)
meta=[sphere_frames('gas',58,64,gas,ring=(200,180,150),atm=(255,220,170)),
      sphere_frames('rock',30,48,rocky,atm=(220,120,200)),
      sphere_frames('ocean',40,56,ocean,atm=(140,210,255)),
      sphere_frames('moon',14,32,moon),
      sphere_frames('desert',38,48,desert,atm=(255,214,140)), sphere_frames('frost',34,48,frost,atm=(190,230,255)), sphere_frames('lava',36,48,lava,atm=(255,110,60)), sphere_frames('aether',34,48,aether,ring=(255,220,150),atm=(210,170,255))]
json.dump(meta,open(f'{DST}/space.json','w'))
print(meta)
