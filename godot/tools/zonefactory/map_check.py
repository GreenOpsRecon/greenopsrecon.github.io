# Comprueba que no hay dos mapas iguales: compara la planta transitable de todos los mapas (escalada a 48x48) en sus 8 giros/reflejos.
# uso: python3 map_check.py [umbral=0.78]   -> sale con error si dos mapas se parecen más que el umbral (IoU)
import sys, os, struct, json, itertools
import numpy as np
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','zones','ops'); T=float(sys.argv[1]) if len(sys.argv)>1 else .78
def load(i):
    b=open(f'{O}/{i}.bin','rb').read(); nx,nz=int(struct.unpack_from('<f',b,12)[0]),int(struct.unpack_from('<f',b,16)[0]); q=np.frombuffer(b[20:20+(len(b)-20)//3*3],np.uint8).reshape(-1,3)
    g=np.repeat(q[:,0]>0,q[:,1].astype(int)+256*q[:,2].astype(int))[:nx*nz].reshape(nz,nx); ys,xs=np.where(g); g=g[ys.min():ys.max()+1,xs.min():xs.max()+1]; n=48; return g[np.linspace(0,g.shape[0]-1,n).astype(int)][:,np.linspace(0,g.shape[1]-1,n).astype(int)]
ids=list(json.load(open(f'{O}/index.json'))); G={i:load(i) for i in ids}; L=[]
for a,b in itertools.combinations(ids,2):
    A=G[a]; m=0
    for k in range(4):
        for f in (0,1): B=np.rot90(G[b],k); B=B[:,::-1] if f else B; m=max(m,(A&B).sum()/(A|B).sum())
    L.append((m,a,b))
L.sort(reverse=True); print(len(ids),'mapas; pares más parecidos:',[(f'{m:.2f}',a,b) for m,a,b in L[:8]]); sys.exit(int(L[0][0]>T))
