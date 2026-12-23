#!/usr/bin/env python3
"""Paleta común para todas las hojas de un enemigo (menos descarga, mismo aspecto).   uso: python3 palette.py N ID [ID…]"""
import sys, os, glob
import numpy as np
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','enemies')); N=int(sys.argv[1])
code=lambda a:(a[...,0].astype(np.uint32)<<16)|(a[...,1].astype(np.uint32)<<8)|a[...,2]
for i in sys.argv[2:]:
    fs=sorted(glob.glob(f'{R}/{i}/*.png')); A=[np.asarray(Image.open(f).convert('RGBA')) for f in fs]; c=np.concatenate([code(a)[a[...,3]>0] for a in A]); u,n=np.unique(c,return_counts=True)
    if len(u)<=N: print(i,'ya'); continue
    rgb=np.stack([u>>16&255,u>>8&255,u&255],1).astype(float); w=np.sqrt(n); C=rgb[[int(np.argmax(w))]]
    for _ in range(N-1): d=((rgb[:,None]-C[None])**2).sum(2).min(1); C=np.vstack([C,rgb[int(np.argmax(d*w))]])   # semillas lejanas y frecuentes
    for _ in range(12):
        l=((rgb[:,None]-C[None])**2).sum(2).argmin(1)
        for k in range(N): m=l==k; C[k]=np.average(rgb[m],axis=0,weights=w[m]) if m.any() else C[k]
    P=np.round(C).astype(np.uint8); err=np.sqrt((((rgb-P[l])**2).sum(1)*n).sum()/n.sum()); s0=s1=0
    for f,a in zip(fs,A):
        o=a.copy(); m=a[...,3]>0; o[m,:3]=P[l[np.searchsorted(u,code(a)[m])]]; o[~m]=0; s0+=os.path.getsize(f); Image.fromarray(o).save(f,optimize=True); s1+=os.path.getsize(f)
    print(i,len(u),'colores → %d · error medio %.1f · %.1f → %.1f MiB'%(N,err,s0/2**20,s1/2**20))
