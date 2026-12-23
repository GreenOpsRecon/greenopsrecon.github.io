#!/usr/bin/env python3
"""Hojas de enemigos -> .bin: ancho, alto y n.º de colores (u32 LE), paleta RGB y brotli de 1 byte por píxel (0 = transparente). Ocupa un 30 % menos que el PNG importado y 4 veces menos memoria gráfica.
uso: python3 bins.py [especie,...]   (después de pack.py / mirror.py; convierte y quita los .png que haya)      read(especie, clip) -> PIL.Image para otras herramientas"""
import brotli,glob,os,struct,sys,numpy as np
from PIL import Image
D=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','enemies'))
def read(k,c):
    b=open(f'{D}/{k}/{c}.bin','rb').read(); w,h,n=struct.unpack('<III',b[:12]); p=np.zeros((256,4),'u1'); p[1:n+1,:3]=np.frombuffer(b[12:12+n*3],'u1').reshape(-1,3); p[1:n+1,3]=255
    return Image.fromarray(p[np.frombuffer(brotli.decompress(b[12+n*3:]),'u1').reshape(h,w)],'RGBA')
def write(f):
    a=np.asarray(Image.open(f).convert('RGBA')); on=a[...,3]>127; px=a[on][:,:3]; u,i=np.unique(px,axis=0,return_inverse=True)
    if len(u)>255:
        q=Image.fromarray(px[None]).quantize(255,method=Image.Quantize.MEDIANCUT,kmeans=2,dither=Image.Dither.NONE); u=np.array(q.getpalette()[:765],'u1').reshape(-1,3); i=np.asarray(q)[0]
    o=np.zeros(on.shape,'u1'); o[on]=i.reshape(-1).astype('u1')+1; e=float(np.abs(u[i.reshape(-1)].astype(int)-px).mean())
    open(f[:-4]+'.bin','wb').write(struct.pack('<III',on.shape[1],on.shape[0],len(u))+u.astype('u1').tobytes()+brotli.compress(o.tobytes(),quality=11,lgwin=24))
    k,c=f.split('/')[-2:]; r=read(k,c[:-4]); assert r.size==(on.shape[1],on.shape[0]) and (np.asarray(r)[...,3]>0).sum()==on.sum()
    for x in (f,f+'.import'):
        if os.path.exists(x): os.remove(x)
    return k,e
if __name__=='__main__':
    from multiprocessing import Pool
    L=[f for f in sorted(glob.glob(D+'/*/*.png'),key=os.path.getsize,reverse=True) if len(sys.argv)<2 or f.split('/')[-2] in sys.argv[1].split(',')]; E={}
    with Pool(4) as p:
        for k,e in p.imap_unordered(write,L): E.setdefault(k,[]).append(e)
    print('LISTO',len(L),'hojas · error medio por canal (0-255):',{k:round(max(v),2) for k,v in E.items() if max(v)>0})
