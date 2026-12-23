# Utilidades comunes de los generadores de mapa (mapgen.py = bosque, cavegen.py = cueva).
import math, struct
import numpy as np
from scipy import ndimage as ndi
def fbm(V,scale,seed,oct=3):
    """ruido fractal normalizado (V x V)"""
    r=np.random.RandomState(seed); out=np.zeros((V,V)); amp=1; tot=0
    for o in range(oct):
        n=max(2,int(V/scale*(2**o))+2); g=r.rand(n,n); z=ndi.zoom(g,(V+2)/n,order=3)[:V,:V]; out+=z*amp; tot+=amp; amp*=.5
    o=out/tot; return (o-o.min())/(o.max()-o.min())
def dist_poly(X,Z,pts):
    d=np.full(X.shape,1e9)
    for (x0,z0),(x1,z1) in zip(pts[:-1],pts[1:]):
        dx,dz=x1-x0,z1-z0; L2=dx*dx+dz*dz or 1; t=np.clip(((X-x0)*dx+(Z-z0)*dz)/L2,0,1); d=np.minimum(d,np.hypot(X-(x0+t*dx),Z-(z0+t*dz)))
    return d
def smooth(pts,n=14,jit=0.0,seed=0):
    P=np.array(pts,float); r=np.random.RandomState(seed); out=[]
    P=np.vstack([P[0]*2-P[1],P,P[-1]*2-P[-2]])
    for k in range(1,len(P)-2):
        p0,p1,p2,p3=P[k-1],P[k],P[k+1],P[k+2]
        for t in np.linspace(0,1,n,endpoint=False):
            out.append(.5*((2*p1)+(-p0+p2)*t+(2*p0-5*p1+4*p2-p3)*t*t+(-p0+3*p1-3*p2+p3)*t**3)+r.randn(2)*jit)
    out.append(P[-2]); return [tuple(p) for p in out]
def cellmask(Vb):
    """máscara de 4 bits por celda a partir de un campo booleano por vértice ([j,i]: 1=(i,j) 2=(i+1,j) 4=(i+1,j+1) 8=(i,j+1))"""
    return Vb[:-1,:-1].astype(int)|(Vb[:-1,1:].astype(int)<<1)|(Vb[1:,1:].astype(int)<<2)|(Vb[1:,:-1].astype(int)<<3)
hexs=lambda m:''.join('%x'%v for v in m.reshape(-1))
def verts(h,N):
    """inversa de hexs(cellmask()): campo booleano por vértice"""
    m=np.array([int(c,16) for c in h]).reshape(N,N); V=np.zeros((N+1,N+1),bool); V[:-1,:-1]|=(m&1)>0; V[:-1,1:]|=(m&2)>0; V[1:,1:]|=(m&4)>0; V[1:,:-1]|=(m&8)>0; return V
def bridge_banks(L,cell=2.0):
    """orillas firmes en los dos extremos de cada puente (tierra desde 4,5 m del centro, camino hasta la entrada) y tablero sin decorados sueltos. L = layout JSON; se puede repetir"""
    br=[(p[1],p[2],p[0][-1]) for p in L['props'] if p[0] in('bridge_x','bridge_z')]
    if not br: return 0
    M=L['meta']; N=M['N']; W=verts(L['water'],N); Y={k:verts(v,N) for k,v in L['layers'].items()}; G=np.arange(N+1)*cell; VX,VZ=np.meshgrid(G,G); void=bool(M.get('void')); n0=len(L['props'])
    for x,z,o in br:
        u,v=(VX-x,VZ-z) if o=='x' else (VZ-z,VX-x); a=np.abs(u); b=np.abs(v); land=(a>=4.5)&(a<=9.0)&(b<=3.1); W&=~land
        for k in Y:
            if k=='rockg': Y[k]=(Y[k]|land) if void else (Y[k]&~land)
            elif k=='dirt': Y[k]|=land&(b<=2.1)&(a>=5.9)
        keep=lambda p:p[0].startswith('bridge') or not p[0].startswith(('pebble','tuft','flower','fern','dry','debris')) or max(abs((p[1]-x) if o=='x' else (p[2]-z))-8.2,abs((p[2]-z) if o=='x' else (p[1]-x))-2.0)>0
        L['props']=[p for p in L['props'] if keep(p)]
    L['water']=hexs(cellmask(W)); L['layers']={k:hexs(cellmask(v)) for k,v in Y.items()}; return n0-len(L['props'])
def rle(grid):
    out=bytearray(); flat=grid.reshape(-1); i=0
    while i<len(flat):
        v=int(flat[i]); n=1
        while i+n<len(flat) and flat[i+n]==v and n<65535: n+=1
        out+=bytes([v])+n.to_bytes(2,'little'); i+=n
    return out
def write_collision(path,walk,cg):
    """rejilla ShipGrid (x0,z0,cell,nx,nz + RLE): 1 = transitable, 0 = bloqueado"""
    open(path,'wb').write(struct.pack('<5f',0.0,0.0,cg,float(walk.shape[1]),float(walk.shape[0]))+bytes(rle(np.where(walk,1,0).astype(np.uint8))))
class Props:
    """props colocados + colisiones + tabla hash espacial (muestreo con separación)"""
    def __init__(s,MAN): s.MAN=MAN; s.props=[]; s.blockers=[]; s.hashg={}
    def free_pt(s,x,z,r):
        gi,gj=int(x//6),int(z//6)
        for a in range(gi-2,gi+3):
            for b in range(gj-2,gj+3):
                for (px,pz,pr) in s.hashg.get((a,b),()):
                    if math.hypot(px-x,pz-z)<pr+r: return False
        return True
    def reserve(s,x,z,r): s.hashg.setdefault((int(x//6),int(z//6)),[]).append((x,z,r))
    def collider(s,pid,x,z):
        c=s.MAN[pid].get('col') if pid in s.MAN else None
        if not c: return
        B=s.blockers
        if c[0]=='wall':
            hx,hz=(2.0,.42) if c[1]=='x' else (.42,2.0); B.append(('box',x,z,hx,hz))
        elif c[0]=='arch':
            yaw=s.MAN[pid].get('yaw',0); hw=s.MAN[pid]['w']/2-.55
            if (yaw//90)%2==0: B.append(('circ',x-hw,z,.55)); B.append(('circ',x+hw,z,.55))
            else: B.append(('circ',x,z-hw,.55)); B.append(('circ',x,z+hw,.55))
        elif c[0]=='box': B.append(('box',x,z,c[1],c[2]))
        elif c[0] in ('stairs','bridge','cave'): pass
        elif len(c)==1: B.append(('circ',x,z,c[0]))
        else: B.append(('ell',x,z,c[0],c[1]))
    def put(s,pid,x,z,reserve_r=None,col=True):
        s.props.append([pid,round(x,2),round(z,2)])
        if col: s.collider(pid,x,z)
        if reserve_r: s.reserve(x,z,reserve_r)
    def carve(s,walk,FX,FZ):
        """quita de la rejilla transitable las huellas de los props"""
        for b in s.blockers:
            if b[0]=='circ': _,x,z,r=b; walk[(FX-x)**2+(FZ-z)**2<r*r]=False
            elif b[0]=='box': _,x,z,hx,hz=b; walk[(np.abs(FX-x)<hx)&(np.abs(FZ-z)<hz)]=False
            else: _,x,z,rx,rz=b; walk[((FX-x)/rx)**2+((FZ-z)/rz)**2<1]=False
def bridge_walk(walk,br,cg):
    """colisión de los puentes: tablero de 13,6 x 3 m, pilares de los estribos macizos y entrada ancha en las dos orillas"""
    X,Z=np.meshgrid((np.arange(walk.shape[1])+.5)*cg,(np.arange(walk.shape[0])+.5)*cg)
    for x,z,o in br:
        a,b=(np.abs(X-x),np.abs(Z-z)) if o=='x' else (np.abs(Z-z),np.abs(X-x)); walk|=(a<6.9)&(b<1.5); walk|=(a>=6.8)&(a<8.5)&(b<2.4); walk&=~((a>5.75)&(a<6.75)&(b>=1.5)&(b<2.2))
def read_collision(path):
    b=open(path,'rb').read(); x0,z0,cg,nx,nz=struct.unpack('<5f',b[:20]); out=[]; i=20
    while i<len(b): out.append(np.full(b[i+1]|(b[i+2]<<8),b[i],np.uint8)); i+=3
    return np.concatenate(out).reshape(int(nz),int(nx))>0,cg
