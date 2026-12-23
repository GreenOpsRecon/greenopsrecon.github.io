#!/usr/bin/env python3
# Luces de la nave: busca los píxeles que brillan en el suelo, muros, muebles y pantallas ya dibujados y los agrupa en lámparas (ship.json: "lights").
# uso: python3 lights.py   (después de pack.py)   -> [px, py, x, z, tipo, r, g, b, radio m, fuerza]   tipo 0 lámpara/pantalla · 3 tira del suelo (sin sombras)
import json,os,numpy as np
from PIL import Image
D=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','ship')); J=json.load(open(D+'/ship.json')); P=J['pix']; box=J['box']
im=lambda n:np.asarray(Image.open(f'{D}/{n}.png').convert('RGBA')).astype(float)
fl,at,fx=im('floor'),im('atlas'),im('atlas_fx')
def emi(a):
    m=a[...,:3].max(-1); return (a[...,3]>120)&(m>185)&(m-a[...,:3].min(-1)>62)
def col(px):
    c=px[:,:3].mean(0); c=c/c.max(); return [round(float(x),3) for x in (c**1.6)]   # algo más saturado que el píxel
L=[]; e=emi(fl); C=40
for y in range(0,fl.shape[0],C):
    for x in range(0,fl.shape[1],C):
        q=e[y:y+C,x:x+C]; n=int(q.sum())
        if n<9: continue
        yy,xx=np.nonzero(q); L.append([round(box[0]+(x+xx.mean())*P),round(box[1]+(y+yy.mean())*P),0,0,3]+col(fl[y:y+C,x:x+C][q])+[3.6,round(min(.62,.22+n*.006),2)])
W=[]   # muros: se juntan los que caen a menos de 1,6 m
for s in J['sprites']:
    if s['k'] not in ('wall','prop','low'): continue
    x,y,w,h=s['r']; a=at[y:y+h,x:x+w]; m=emi(a)
    if s['k']=='prop': m|=(fx[y:y+h,x:x+w,0]>20)&(a[...,3]>120)
    n=int(m.sum())
    if n<(6 if s['k']!='low' else 4): continue
    yy,xx=np.nonzero(m); q=[s['tl'][0]+xx.mean()*P,s['tl'][1]+yy.mean()*P,(s['a'][0]+s['b'][0])/2,(s['a'][1]+s['b'][1])/2,n,a[m]]
    if s['k']=='prop': L.append([round(q[0]),round(q[1]),round(q[2],2),round(q[3],2),0]+col(q[5])+[round(min(6.5,3.2+n*.012),1),round(min(1.05,.5+n*.003),2)]); continue
    nx,nz=s['n']; sg=1 if nx+nz>0 else -1; q[2]+=nx*sg*.45; q[3]+=nz*sg*.45
    for g in W:
        if (g[2]-q[2])**2+(g[3]-q[3])**2<2.6: t=g[4]+n; [g.__setitem__(i,(g[i]*g[4]+q[i]*n)/t) for i in range(4)]; g[5]=np.vstack([g[5],q[5]]); g[4]=t; break
    else: W.append(q)
for g in W: L.append([round(g[0]),round(g[1]),round(g[2],2),round(g[3],2),0]+col(g[5])+[4.2,round(min(.8,.34+g[4]*.004),2)])
# donde hay muchas juntas, cada una alumbra menos (si no, la sala se quema)
N=[sum(b[9]*max(0,1-(((a[0]-b[0])**2+((a[1]-b[1])*1.6)**2)**.5)/320) for b in L) for a in L]
for l,n in zip(L,N): l[9]=round(l[9]/max(1,n*1.25),3)
J['lights']=L; json.dump(J,open(D+'/ship.json','w'),separators=(',',':')); print(len(L),'luces',{k:sum(1 for l in L if l[4]==k) for k in (0,3)})
