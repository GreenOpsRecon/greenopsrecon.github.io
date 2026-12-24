# Pixela los renders de kit_render.py y los empaqueta: assets/ship/kit.png (atlas), kit_fx.png (máscara de animación: tipo*32), kit.json
#   s: {nombre: [x, y, w, h, ox, oy]} en px de arte (ox, oy = esquina respecto al origen del objeto en pantalla)
#   o: {objeto: {w, d, h, fr, rots, mt, l: [[u, v, r, g, b, radio, fuerza]] por giro}}   (u, v = px de juego desde el origen)
# uso: python3 kit_pack.py RAW [--sheet salida.png [ids]]
import sys, os, json, glob, math
import numpy as np
from PIL import Image
RAW=sys.argv[1]; HERE=os.path.dirname(os.path.abspath(__file__)); DST=os.path.join(HERE,'..','..','assets','ship'); SSS=4; PIX=2
man={}
for f in sorted(glob.glob(RAW+'/m_*.json'),key=os.path.getmtime): man.update(json.load(open(f)))
OBJ=json.load(open(RAW+'/objs.json'))
def down(p):
    a=np.asarray(Image.open(p).convert('RGBA')).astype(np.float32); h,w=a.shape[0]//SSS,a.shape[1]//SSS; al=a[...,3:4]/255
    pm=(a[...,:3]*al).reshape(h,SSS,w,SSS,3).mean((1,3)); am=al.reshape(h,SSS,w,SSS).mean((1,3)); rgb=np.where(am[...,None]>1e-3,pm/np.maximum(am[...,None],1e-3),0)
    g=rgb.mean(2,keepdims=True); rgb=np.clip(g+(rgb-g)*1.14,0,255); rgb=np.clip((rgb-128)*1.05+128,0,255)
    A=np.where(am>.80,255,np.where(am>.50,190,np.where(am>.22,110,0))).astype(np.uint8); return rgb.astype(np.uint8),A
def group(names,cols):
    im={n:down(f'{RAW}/{n}.png') for n in names}; s=np.concatenate([r[a>0] for r,a in im.values()]); s=s[np.random.RandomState(1).choice(len(s),min(len(s),50000),False)]
    pal=Image.fromarray(s.reshape(-1,1,3)).quantize(cols,method=Image.MEDIANCUT,kmeans=1); out={}
    for n,(r,a) in im.items():
        q=np.asarray(Image.fromarray(r).quantize(palette=pal,dither=0).convert('RGB')).copy(); fx=np.zeros(a.shape,np.uint8)
        if os.path.exists(f'{RAW}/{n}.fx.png'): fx=(np.rint(np.asarray(Image.open(f'{RAW}/{n}.fx.png').convert('RGBA'))[...,0]/32.)*32).astype(np.uint8); fx[a==0]=0
        own=man[n][2]
        if own[:2] not in ('W_','sl','do') and OBJ.get(own,{}).get('mt')!='flat':   # contorno: borde interior oscuro (no en luces)
            m=a>150; p=np.pad(m,1); e=m&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:])&(fx==0); q[e]=(q[e]*.42).astype(np.uint8)
        out[n]=(np.dstack([q,a]),fx)
    return out
def lamps(im,fx,o):
    a=im.astype(float); mx=a[...,:3].max(-1); m=(im[...,3]>90)&(fx>0)&(fx!=128)&(mx>150)&((mx-a[...,:3].min(-1)>45)|(fx==192)); n=int(m.sum())
    if n<10: return None
    yy,xx=np.nonzero(m); c=a[m][:,:3].mean(0); c=(c/c.max())**1.5; f6=(fx[m]==192).mean()>.5
    return [round((o[0]+xx.mean())*PIX),round((o[1]+yy.mean())*PIX)]+[round(float(v),2) for v in c]+[round(min(6.0,2.6+n*.010),1),round(min(1.0,.34+n*.0030),2),int(f6)]
def main():
    from multiprocessing import Pool
    G={}
    for n,(x,y,own) in man.items(): G.setdefault('walls_'+own if own[:2]=='W_' else own,[]).append(n)
    jobs=[(v,48 if k[:5]=='walls' else 40 if k[:3] in('st_','re_') else 32) for k,v in G.items()]; S={}
    with Pool(4) as p:
        for r in p.starmap(group,jobs,4): S.update(r)
    if '--sheet' in sys.argv: return sheet(S)
    import importlib.util; sys.path.insert(0,HERE); import kit_walls as KW
    F={}
    for st in KW.STY:
        if st=='casco': continue
        for v in range(4):   # losa de 2 m = rombo de 72×36
            t,e=KW.floor_tex(st,v); W_,H_=72,36; k=4; yy,xx=np.mgrid[0:H_*k,0:W_*k]; u=((xx+.5)/k-36)/18; w=((yy+.5)/k)/9; X=(u+w)/2; Z=(w-u)/2; ins=(X>=0)&(X<2)&(Z>=0)&(Z<2); i=np.clip((X*48).astype(int),0,95); j=np.clip((Z*48).astype(int),0,95); c=t[j,i]; g=e[j,i]
            c=c.reshape(H_,k,W_,k,3); I=ins.reshape(H_,k,W_,k); s=I.sum((1,3)); c=(c*I[...,None]).sum((1,3))/np.maximum(s,1)[...,None]; g=(g.reshape(H_,k,W_,k)*I).sum((1,3))/np.maximum(s,1); ce=I[:,2,:,2]
            F[f'F_{st}_{v}']=(c,g,ce)
    cat=np.concatenate([c[m] for c,g,m in F.values()]).astype(np.uint8); pal=Image.fromarray(cat[np.random.RandomState(2).choice(len(cat),60000,False)].reshape(-1,1,3)).quantize(200,method=Image.MEDIANCUT,kmeans=1)
    for n,(c,g,m) in F.items():
        q=np.asarray(Image.fromarray(np.clip(c,0,255).astype(np.uint8)).quantize(palette=pal,dither=0).convert('RGB')).copy(); q[~m]=0; S[n]=(np.dstack([q,m*np.uint8(255)]),np.where(m&(g>.35),96,0).astype(np.uint8)); man[n]=[-36,0,'F']
    uniq={}; items=[]; R={}
    for n,(im,fx) in S.items():   # recorte y duplicados
        ys,xs=np.nonzero(im[...,3]); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1; im=im[y0:y1,x0:x1]; fx=fx[y0:y1,x0:x1]; k=im.tobytes(); o=man[n]; oy=o[1] if n[0]=='F' else -o[1]; off=[int(o[0]+x0),int(oy+y0)]
        if k not in uniq: uniq[k]=len(items); items.append((im,fx))
        R[n]=(uniq[k],off)
    order=sorted(range(len(items)),key=lambda i:-items[i][0].shape[0]); AW=2048; x=y=sh=0; pos={}
    for i in order:
        h,w=items[i][0].shape[:2]
        if x+w>AW: x=0; y+=sh+1; sh=0
        pos[i]=(x,y,w,h); x+=w+1; sh=max(sh,h)
    A=np.zeros((y+sh,AW,4),np.uint8); X=np.zeros((y+sh,AW),np.uint8)
    for i,(x,y,w,h) in pos.items(): A[y:y+h,x:x+w]=items[i][0]; X[y:y+h,x:x+w]=items[i][1]
    Image.fromarray(A).save(DST+'/kit.png',optimize=True); Image.fromarray(X).save(DST+'/kit_fx.png',optimize=True)
    for i,o in OBJ.items():
        L=[]
        for r in range(o['rots']): n=f'{i}_{r}_0'; L.append(lamps(S[n][0],S[n][1],(man[n][0],-man[n][1])))
        o['l']=L
    json.dump(dict(pix=PIX,s={n:[int(v) for v in pos[k]]+o for n,(k,o) in R.items()},o=OBJ),open(DST+'/kit.json','w'),separators=(',',':')); print('atlas',A.shape,'piezas',len(R),'objetos',len(OBJ),os.path.getsize(DST+'/kit.png')//1024,'KB')
def sheet(S):
    out=sys.argv[sys.argv.index('--sheet')+1]; ns=sorted(S); k=2; x=y=sh=0; W_=1500; P=[]
    for n in ns:
        h,w=S[n][0].shape[:2]
        if x+w>W_//k: x=0; y+=sh+3; sh=0
        P.append((n,x,y)); x+=w+3; sh=max(sh,h)
    im=Image.new('RGBA',(W_//k,y+sh),(58,64,80,255))
    for n,x,y in P: q=Image.fromarray(S[n][0]); im.alpha_composite(q,(x,y))
    im.resize((im.width*k,im.height*k),0).convert('RGB').save(out)
if __name__=='__main__': main()
