"""Empaqueta la salida de render_moves.py: atlas indexados (cuerpo de la clase + arma de cada aspecto), metadatos y hoja `<aspecto>_combat_idle` para los menús.
uso: python3 pack_moves.py RENDERDIR [clase ...]
Moves/<clase>/{body,<aspecto>}_<n>.bin = PNG de 8 bits con índices de paleta (el juego lo carga como textura L8: 1 byte por píxel en la memoria gráfica) · Moves/<clase>.json = tiempos, golpes, avance, trayectoria de la hoja (cm) y recortes del cuerpo · Moves/<aspecto>.json = recortes del arma.
Recorte = [página,x,y,ancho,alto,dx,dy] (dx,dy respecto a los pies); orden: fotograma*8 + dirección (S,SE,E,NE,N,NW,W,SW)."""
import sys, os, json, glob, fcntl
import numpy as np
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(H+'/../../../assets/characters/Eclipse'); P=2048
R=sys.argv[1]; CS=sys.argv[2:] or ['sword','dagger','scythe','spear','whip','pistol']
def palette(ims,n=255):
    """paleta común (0 = transparente): los n colores más frecuentes; el resto (contornos sueltos) va al más cercano. Devuelve (colores, función RGBA -> índices)"""
    code=lambda im:(im[...,0].astype(np.uint32)<<16)|(im[...,1].astype(np.uint32)<<8)|im[...,2]; u,cnt=np.unique(np.concatenate([code(im)[im[...,3]>0] for im in ims]),return_counts=True); top=np.sort(np.argsort(-cnt)[:n]); rgb=lambda v:np.stack([v>>16&255,v>>8&255,v&255],1).astype(int); T,A=rgb(u[top]),rgb(u)
    m=np.concatenate([((q[:,None]-T[None])**2).sum(2).argmin(1) for q in np.array_split(A,max(1,len(A)//2000))])
    def f(im): a=im[...,3]>0; o=np.zeros(a.shape,np.uint8); o[a]=m[np.searchsorted(u,code(im)[a])]+1; return o
    return T,f
def indexed(im):
    T,f=palette([im]); p=Image.fromarray(f(im),'P'); p.putpalette([0,0,0]+T.flatten().tolist()+[0]*(765-3*len(T))); return p
def pack(frames,out):
    """frames = [(clip,i,x,y,img)] -> coloca por estantes respetando el orden de clips (cada página agrupa clips enteros en lo posible); une los repetidos"""
    [os.remove(f) for f in glob.glob(out+'_[0-9]*.bin')]; T,idx=palette([f[4] for f in frames])
    pages=[]; rect={}; seen={}; cy=ch=0; cx=P; byclip={}
    for f in frames: byclip.setdefault(f[0],[]).append(f)
    def page(): pages.append(np.zeros((P,P),np.uint8))
    page(); cx=cy=ch=0
    for c in byclip:
        for (_,i,x,y,im) in sorted(byclip[c],key=lambda f:-f[4].shape[0]):
            h,w=im.shape[:2]; k=(h,w,im.tobytes())
            if k in seen: g,px,py=seen[k]
            else:
                if cx+w+1>P: cx=0; cy+=ch+1; ch=0
                if cy+h+1>P: page(); cx=cy=ch=0
                g,px,py=len(pages)-1,cx,cy; pages[g][py:py+h,px:px+w]=idx(im); cx+=w+1; ch=max(ch,h); seen[k]=(g,px,py)
            rect[(c,i)]=[g,px,py,w,h,x,y]
    for g,pg in enumerate(pages):
        hh=int(np.nonzero(pg.any(1))[0].max())+1 if pg.any() else 4; Image.fromarray(pg[:hh],'L').save(f'{out}_{g}.bin',format='PNG',compress_level=9)
    return rect,len(pages),''.join('%02x%02x%02x'%tuple(c) for c in T)
MF=ROOT+'/Metadata/character.json'; meta=json.load(open(MF)); upd={}; os.makedirs(ROOT+'/Moves',exist_ok=True); tot=0
for c in CS:
    clips=sorted(os.path.basename(f)[:-5] for f in glob.glob(f'{R}/{c}/*.json')); info={k:json.load(open(f'{R}/{c}/{k}.json')) for k in clips}; os.makedirs(f'{ROOT}/Moves/{c}',exist_ok=True)
    pv=[round(v) for v in info[clips[0]]['pivot']]; skins=sorted({os.path.basename(f).split('.')[1] for f in glob.glob(f'{R}/{c}/*.npz')}-{'body'},key=len); keep={}
    for layer in ['body']+skins:
        fr=[]
        for k in clips:
            z=np.load(f'{R}/{c}/{k}.{layer}.npz'); r=z['r']
            for j in range(len(r)): im=z[f'f{j}']; fr.append((k,j,int(r[j][0])-pv[0],int(r[j][1])-pv[1],im))
            if k=='idle': keep[layer]=[f for f in fr if f[0]=='idle']
        rect,n,pal=pack(fr,f'{ROOT}/Moves/{c}/{layer}'); f={k:[rect[(k,j)] for j in range(len(info[k]['t'])*8)] for k in clips}
        if layer=='body': d={'pal':pal,'clips':{k:{'d':v['d'],'loop':v['loop'],'t':v['t'],'hits':v['hits'],'cancel':v['cancel'],'marks':v['marks'],'mv':v['mv'],'speed':v['speed'],'trail':[[round(q*100) for q in row] for row in v['trail']],'f':f[k]} for k,v in info.items()},'pages':n}
        else: d={'pal':pal,'pages':n,'f':f}
        json.dump(d,open(f'{ROOT}/Moves/{c if layer=="body" else ("w_"+layer)}.json','w'),separators=(',',':'))
        sz=sum(os.path.getsize(q) for q in glob.glob(f'{ROOT}/Moves/{c}/{layer}_[0-9]*.bin')); tot+=sz; print(c,layer,len(fr),'fotogramas',n,'páginas',round(sz/1e6,2),'MB',flush=True)
    F=meta['frame_size']; px,py=[round(v) for v in meta['pivot']]; n=len(info['idle']['t'])
    for s in skins:   # hoja de reposo compuesta para los menús (formato antiguo: filas = direcciones, columnas = fotogramas)
        sh=np.zeros((8*F,n*F,4),np.uint8)
        for L in ('body',s):
            for (_,j,x,y,im) in keep[L]:
                r,co=j%8,j//8; X,Y=px+x,py+y; y0,x0=max(0,-Y),max(0,-X); h,w=min(im.shape[0],F-Y),min(im.shape[1],F-X); q=im[y0:h,x0:w]; t=sh[r*F+Y+y0:r*F+Y+h,co*F+X+x0:co*F+X+w]; t[q[...,3]>0]=q[q[...,3]>0]
        a=meta['animations'][s+'_combat_idle']; a.update(frames=n,duration=info['idle']['d'],fps=n/info['idle']['d'],loop=True); a.pop('pivots',None); a.pop('zoom',None); upd[s+'_combat_idle']=a; indexed(sh).save(f'{ROOT}/{a["sheet"]}',optimize=True,transparency=0)
with open(MF,'r+') as f:   # varias clases pueden empaquetarse a la vez
    fcntl.flock(f,fcntl.LOCK_EX); meta=json.load(f); meta['animations'].update(upd); f.seek(0); f.truncate(); json.dump(meta,f,separators=(',',':'))
print('TOTAL MB',round(tot/1e6,1))
