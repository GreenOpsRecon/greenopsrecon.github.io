# Textura teselable (256x256) para la corriente de los líquidos: R ruido, G distancia al borde de placas (Voronoi), B valor de cada placa, A ruido fino.
# -> assets/fx2/liquid.png      uso: python3 liquid_tex.py
import numpy as np, os
from PIL import Image
N=256; R=np.random.RandomState(11); y,x=np.mgrid[0:N,0:N]/N
def noise(b,seed,o=4):
    r=np.random.RandomState(seed); v=0
    for k in range(o):
        n=b*2**k; g=r.rand(n,n); u=x*n; w=y*n; i=u.astype(int); j=w.astype(int); f=u-i; h=w-j; f=f*f*(3-2*f); h=h*h*(3-2*h); G=lambda a,c:g[(j+c)%n,(i+a)%n]
        v=v+((G(0,0)*(1-f)+G(1,0)*f)*(1-h)+(G(0,1)*(1-f)+G(1,1)*f)*h)*.5**k
    return (v-v.min())/(v.max()-v.min())
n=7; P=R.rand(n,n,3); u=x*n+(noise(4,5,2)-.5)*.5; v=y*n+(noise(4,6,2)-.5)*.5; i0=np.floor(u).astype(int); j0=np.floor(v).astype(int); f1=np.full(x.shape,9.); f2=f1.copy(); c=np.zeros(x.shape)
for a in(-1,0,1):
    for b in(-1,0,1):
        p=P[(j0+b)%n,(i0+a)%n]; d=np.hypot(i0+a+.15+.7*p[...,0]-u,j0+b+.15+.7*p[...,1]-v); m=d<f1; f2=np.where(m,f1,np.minimum(f2,d)); c=np.where(m,p[...,2],c); f1=np.where(m,d,f1)
A=np.stack([noise(4,1),np.clip((f2-f1)/.8,0,1),c,noise(16,2,3)],-1)
Image.fromarray((A*255).astype(np.uint8),'RGBA').save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/fx2/liquid.png'),optimize=True)
