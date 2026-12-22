# Planta de la nave a partir de la rejilla de colisión/altura (assets/ship25.bin) y de los muros con puerta de assets/ship25.json:
# suelo por nivel (0 / 1,4 / 2,8 m), escaleras, salas vs pasarelas, muros, parapetos, barandillas y puertas.
# Mismas coordenadas que el juego (metros X,Z; altura Y). Lo importa render.py (Blender).
# Uso directo: python3 layout.py [debug.png]  -> dibuja la planta clasificada
import os, sys, struct, json
import numpy as np, cv2
from scipy import ndimage as ndi
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.join(HERE,'..','..')
LEVELS=[0.0,1.4,2.8]; WALL_H=3.0; WALL_T=.3
# salas: nombre, nivel, caja (x0,z0,x1,z1) en metros. Sala = mayor componente del suelo de ese nivel dentro de la caja; el resto son pasarelas.
ROOMS=[('bridge',2,(-17,3,-8,12.6)),('cryo',1,(-19.5,12.8,-11,20.2)),('lab',0,(-19.5,22.4,-12.4,29.6)),('armory',0,(-8.2,11.2,-1.2,18.5)),
       ('forge',0,(-0.2,-0.5,10.5,13.3)),('reactor',0,(2.5,21.9,10.6,30)),('lounge',0,(14.4,10,21,17.8)),('cargo',0,(14.4,21.4,21.5,32.5)),('biolab',0,(-8.5,33.1,2.6,41))]
# huecos de puerta de los muros originales: [desplazamiento, ancho] (mismo dato que DOORFIX del ship_map.gd antiguo)
DOORFIX={"ct_d0":[0.14,1.65],"ct_i0":[0.0,1.6],"lw0":[0.65,2.3],"lw1":[1.96,1.8],"oct_d0":[0.0,1.75],"oct_i0":[-0.3,1.7],
         "pared_frontal0":[0.35,2.0],"roja_d0":[-0.95,1.9],"sala_der_O0":[0.95,1.75]}
DROP={'ct_i0','ct_d0'}                 # puertas de la armería retiradas: muro continuo
def style_at(x,z):
    for n,_,(a,b,c,d) in ROOMS:
        if a<=x<=c and b<=z<=d: return n
    return 'hall'
# pasarelas que unen puertas que daban al vacío: polilínea (x,z) en metros, ancho, altura. Se suman a la rejilla (idempotente).
LINKS=[([(-1.6,14.65),(15.6,14.65)],1.75,0.0),                              # pasarela armería-forja-salón, recta de punta a punta (lw1)
       ([(7.49,15.0),(7.49,21.7)],1.6,0.0),                                    # ramal recto de la pasarela -> puerta norte de la sala del trono (oct_d0)
       ([(-4.2,26.58),(2.7,26.58)],1.7,0.0),                                   # cruce central -> puerta oeste de la sala del trono (oct_i0)
       ([(-4.6,17.8),(-4.6,33.4)],1.5,0.0),                                    # armería -> biolaboratorio (roja_d0), recto
       ([(9.6,26.5),(14.7,26.5)],1.6,0.0),                                     # sala del trono -> bodega (lw0), recto
       ([(18.5,17.2),(18.5,22.4)],1.5,0.0),                                    # salón -> bodega, recta (sustituye a la diagonal original)
       ([(15.0,22.3),(21.0,22.3)],.6,0.0)]                                     # borde norte de la bodega recto (antes en zigzag)
CLEAR=[(13.0,15.6,14.4,17.9),                       # x0,z0,x1,z1: rellano de la antigua puerta del salón (fuera del muro)
       (17.0,17.6,20.6,21.9),                        # pasarela diagonal original salón-bodega
       (3.8,15.6,6.0,19.6),                          # entrante de la pasarela (sustituido por el ramal recto a la sala del trono)
       (-3.84,22.0,2.35,26.3),                       # diagonal cruce central -> sala del trono
       (-3.84,28.9,-2.4,33.5),                       # quiebro antes de la puerta del biolaboratorio
       (10.5,25.3,14.35,28.7),                       # tramo desplazado sala del trono -> bodega
       (0.0,12.9,3.7,13.74),(0.0,15.56,9.8,16.4),     # salientes de la pasarela armería-forja
       (-6.3,25.85,-5.36,28.0)]                      # resto del ensanche del cruce central
def add_links(g,X0,Z0,C):
    jj,ii=np.mgrid[0:g.shape[0],0:g.shape[1]]; xx=X0+(ii+.5)*C; zz=Z0+(jj+.5)*C
    for x0,z0,x1,z1 in CLEAR: g[(xx>=x0)&(xx<=x1)&(zz>=z0)&(zz<=z1)]=0
    for pts,w,h in LINKS:
        for (x0,z0),(x1,z1) in zip(pts,pts[1:]):
            d=np.array([x1-x0,z1-z0]); L=np.hypot(*d); t=d/L
            s_=np.clip((xx-x0)*t[0]+(zz-z0)*t[1],0,L); m=np.hypot(xx-(x0+t[0]*s_),zz-(z0+t[1]*s_))<=w/2
            g[m&(g==0)]=int(round(h/.02))+1
    return g
def load_grid():
    b=open(os.path.join(ROOT,'assets/ship25.bin'),'rb').read(); x0,z0,c,nx,nz=struct.unpack('<5f',b[:20]); nx,nz=int(nx),int(nz)
    g=np.zeros(nx*nz,np.uint8); o=20; p=0
    while o+2<len(b):
        v=b[o]; n=b[o+1]|(b[o+2]<<8); g[p:p+n]=v; p+=n; o+=3
    return add_links(g.reshape(nz,nx),x0,z0,c),x0,z0,c
def save_grid():
    """escribe assets/ship25.bin con las pasarelas de LINKS (mismo RLE: valor, longitud u16)"""
    g,x0,z0,c=load_grid(); f=g.ravel(); out=bytearray(struct.pack('<5f',x0,z0,c,g.shape[1],g.shape[0])); i=0
    while i<len(f):
        j=i
        while j<len(f) and f[j]==f[i] and j-i<65535: j+=1
        out+=bytes([int(f[i]),(j-i)&255,(j-i)>>8]); i=j
    open(os.path.join(ROOT,'assets/ship25.bin'),'wb').write(out)
def disk(r): y,x=np.ogrid[-r:r+1,-r:r+1]; return x*x+y*y<=r*r
def orig_walls():
    j=json.load(open(os.path.join(ROOT,'assets/ship25.json'))); W=[]
    for w in j['walls']:
        a=np.array(w['a'],float); b=np.array(w['b'],float)
        for k in (0,1):                                   # muro casi alineado con un eje (<4°): recto, en su coordenada media
            if abs(b[k]-a[k])<.07*np.linalg.norm(b-a): a[k]=b[k]=(a[k]+b[k])/2
        L=np.linalg.norm(b-a); t=(b-a)/L; n=np.array([-t[1],t[0]])
        if n.sum()<0: n=-n                                    # normal hacia la cámara (+X+Z)
        ds=[]
        for i,d in enumerate(w['doors']):
            if f"{w['n']}{i}" in DROP: continue
            fx=DOORFIX.get(f"{w['n']}{i}",[0,1.3]); ds.append(dict(name=f"{w['n']}{i}",c=a+t*(d+fx[0]),t=t,n=n,w=fx[1]))
        W.append(dict(a=a,b=b,t=t,L=L,doors=ds))
    return W
def build():
    g,X0,Z0,C=load_grid(); walk=g>0; h=np.where(walk,(g.astype(float)-1)*.02,np.nan)
    floor=ndi.binary_closing(ndi.binary_dilation(walk,disk(2)),disk(3))
    hl,nh=ndi.label(ndi.binary_fill_holes(floor)&~floor); sz=np.bincount(hl.ravel())
    floor|=(hl>0)&(sz[hl]<500)                                        # rellena huecos de muebles (<5 m²), no patios
    floor=ndi.binary_opening(floor,disk(2))
    # los muros originales (con sus huecos de puerta) cortan el suelo: separan salas de pasillos
    jj,ii=np.mgrid[0:floor.shape[0],0:floor.shape[1]]; xx=X0+(ii+.5)*C; zz=Z0+(jj+.5)*C
    OW=orig_walls(); cut=np.zeros_like(floor)
    for w in OW:
        a,t,L=w['a'],w['t'],w['L']
        s=np.clip((xx-a[0])*t[0]+(zz-a[1])*t[1],-.2,L+.2); d=np.hypot(xx-(a[0]+t[0]*s),zz-(a[1]+t[1]*s))
        m=d<WALL_T/2+.02
        for D in w['doors']:
            u=(xx-D['c'][0])*t[0]+(zz-D['c'][1])*t[1]; m&=~(np.abs(u)<D['w']/2)
        cut|=m
    floor&=~cut
    fl,nf=ndi.label(floor); fs=np.bincount(fl.ravel()); floor&=fs[fl]>=300          # fuera trozos sueltos (< 3 m²) tras los cortes
    _,idx=ndi.distance_transform_edt(~walk,return_indices=True)
    hf=np.where(floor,h[idx[0],idx[1]],np.nan)                       # altura = la del punto transitable más cercano
    lev=np.full(hf.shape,-1,np.int8)
    for i,L in enumerate(LEVELS): lev[floor&(np.abs(hf-L)<.06)]=i
    ramp=floor&(lev<0)
    hq=np.where(ramp,np.round(np.nan_to_num(hf)/.175)*.175,np.array(LEVELS)[np.maximum(lev,0)])   # escalones de 0,175 m
    room=np.zeros_like(floor); lab_=np.zeros(floor.shape,np.int32)
    for k,(n,li,(a,b_,c_,d_)) in enumerate(ROOMS):
        m=(lev==li)&(xx>=a)&(xx<=c_)&(zz>=b_)&(zz<=d_); cl,nc=ndi.label(m)
        if nc>1: m=cl==(np.bincount(cl.ravel())[1:].argmax()+1)
        room|=m; lab_[m]=k+1
    def world(pt): return (X0+pt[0]*C,Z0+pt[1]*C)
    def samp(M,x,z):
        i=int((x-X0)/C); j_=int((z-Z0)/C)
        return bool(M[j_,i]) if 0<=i<M.shape[1] and 0<=j_<M.shape[0] else False
    def hat(x,z):
        i=int((x-X0)/C); j_=int((z-Z0)/C)
        return float(hq[j_,i]) if 0<=i<floor.shape[1] and 0<=j_<floor.shape[0] and floor[j_,i] else None
    def polys(mask,eps):
        cs,_=cv2.findContours(mask.astype(np.uint8),cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE)
        return [cv2.approxPolyDP(c,eps,True)[:,0,:] for c in cs if len(c)>20]
    def pieces(P,mask):
        """contorno -> tramos de ~0,25 m con tangente y normal exterior"""
        pts=[np.array(world(p)) for p in P]; out=[]
        for k in range(len(pts)):
            a,b=pts[k],pts[(k+1)%len(pts)]; d=b-a; Ln=np.linalg.norm(d)
            if Ln<.05: continue
            t=d/Ln; n=np.array([t[1],-t[0]]); m=(a+b)/2
            if samp(mask,*(m+n*.12)): n=-n
            ns=max(1,int(round(Ln/.25)))
            for s_ in range(ns): out.append((a+t*Ln*s_/ns,a+t*Ln*(s_+1)/ns,t,n))
        return out
    def runs(pcs,cls):
        R=[]
        for pc in pcs:
            c=cls(pc)
            if R and R[-1][0]==c and np.linalg.norm(R[-1][1][-1][1]-pc[0])<.05 and np.dot(R[-1][1][-1][2],pc[2])>.95: R[-1][1].append(pc)
            else: R.append([c,[pc]])
        if len(R)>1 and R[0][0]==R[-1][0] and np.dot(R[0][1][0][2],R[-1][1][-1][2])>.95: R[0][1]=R[-1][1]+R[0][1]; R.pop()
        return R
    def beyond(m,n,L,own):
        """al otro lado del borde: J paso abierto (suelo contiguo), B muro original y suelo detrás, V vacío / nivel inferior"""
        wall=False
        for k in range(1,17):
            p=m+n*k*.05
            ho=hat(*p)
            if ho is None: wall=wall or k>=3; continue
            if ho is not None and not samp(own,*p) and ho>L-1.0: return 'B' if wall else 'J'
        return 'V'
    walls=[]; rails=[]
    def emit(lst,L,st,kind,n):
        a=lst[0][0]; b=lst[-1][1]; Ln=np.linalg.norm(b-a)
        if Ln<.2: return
        ns=max(1,int(round(Ln/0.5)))
        for k in range(ns):
            p0=a+(b-a)*k/ns; p1=a+(b-a)*(k+1)/ns
            (rails if kind=='rail' else walls).append(dict(a=[round(float(p0[0]),3),round(float(p0[1]),3)],b=[round(float(p1[0]),3),round(float(p1[1]),3)],
                h=L,n=[round(float(n[0]),3),round(float(n[1]),3)],st=st,k=kind,e=[k==0,k==ns-1]))
    back=lambda n: n[0]+n[1]<-.15 or (abs(n[0]+n[1])<=.15 and n[0]<0)
    for r in range(1,len(ROOMS)+1):                      # salas: muro detrás, parapeto delante
        rm=lab_==r; name,li,_=ROOMS[r-1]; L=LEVELS[li]
        for P in polys(rm,2.0):
            for c,lst in runs(pieces(P,rm),lambda pc:beyond((pc[0]+pc[1])/2,pc[3],L,rm)):
                n=lst[0][3]
                if c=='J': continue
                if back(n): emit(lst,L,name,'wall',n)
                elif c=='V': emit(lst,L,name,'low',n)
    hall=floor&~room                                     # pasarelas y escaleras: barandilla al vacío; muro si detrás hay un muro original
    for P in polys(hall,2.0):
        def cls(pc):
            m=(pc[0]+pc[1])/2; L=hat(*(m-pc[3]*.15)) or 0.0
            return beyond(m,pc[3],L,hall)
        for c,lst in runs(pieces(P,hall),cls):
            m=(lst[0][0]+lst[-1][1])/2; n=lst[0][3]; L=hat(*(m-n*.15)) or 0.0
            if c=='V': emit(lst,L,'hall','rail',n)
            elif c=='B' and back(n): emit(lst,L,'hall','wall',n)
    doors=[]
    for w in OW:
        for D in w['doors']:
            c=D['c']; L=hat(*(c+D['n']*.6)) or hat(*(c-D['n']*.6)) or 0.0
            doors.append(dict(name=D['name'],c=[round(float(c[0]),3),round(float(c[1]),3)],w=D['w'],h=L,t=[round(float(D['t'][0]),3),round(float(D['t'][1]),3)],
                              n=[round(float(D['n'][0]),3),round(float(D['n'][1]),3)],st=style_at(*(c-D['n']*.8))))
    def in_door(s):                                      # tramos que pisan una puerta: fuera (la puerta trae marco y dintel)
        m=(np.array(s['a'])+np.array(s['b']))/2
        for d in doors:
            v=m-np.array(d['c'])
            if abs(np.dot(v,d['t']))<d['w']/2+.3 and abs(np.dot(v,d['n']))<.5: return True
        return False
    walls=[w for w in walls if not in_door(w)]; rails=[w for w in rails if not in_door(w)]
    return dict(grid=dict(x0=X0,z0=Z0,c=C),hf=hq,floor=floor,lev=lev,room=room,lab=lab_,walls=walls,rails=rails,doors=doors)
# posiciones (y tamaños) a mano: punto de partida de fit_pieces, que igualmente las comprueba
FIX={'armero2':(-7.6,15.25,.45,1.15),'armero1':(-7.6,16.45,.45,1.15),                                   # armería: armeros en el muro oeste
     'cabina1':(-4.9,12.05,1.1,.7),'cabina2':(-3.7,12.05,1.1,.7),'cabina3':(-2.5,12.05,1.1,.7),          # vitrinas en el muro norte
     'consola_izq':(-14.73,9.3),'silla_izq':(-13.75,9.3),'silla_der':(-9.8,5.67),'consola_der':(-9.8,4.69),                       # puente: silla frente a su consola
     'rack1':(-18.23,23.67),'rack2':(-17.15,23.67),'rack3':(-16.07,23.67),                               # laboratorio
     'mesa_b':(-18.33,25.3),'silla_b':(-17.35,25.3),'mesa_a':(-18.33,27.45),'silla_a':(-17.35,27.45),
     'mesa_mods':(-14.95,16.85),                                                                         # mesa de mods, en el centro de la sala de fabricación
     'quiosco1':(9.5,12.0)}                                                                              # estaba en mitad de la pasarela
KEEP={'holograma','pedestal'}                       # muebles fijos (puntos de interacción del juego: TABLE, ARMORY)
def fit_pieces(D,fix={}):
    """recoloca cada mueble de assets/pieces.json con el menor desplazamiento que lo deja entero dentro del suelo de su nivel
    (0,17 m de holgura para el muro), sin pisar otros muebles, los props animados ni el paso de las puertas"""
    path=os.path.join(ROOT,'assets/pieces.json'); P=json.load(open(path)); g=D['grid']; hq=D['hf']; fl=D['floor']
    occ=[(r[0],r[1],r[2],r[3]) for a in json.load(open(os.path.join(ROOT,'assets/anim/anim.json'))) for r in a['rects']]
    def ok(p,x,z,others):
        m=.17
        for u in np.linspace(-.5,.5,9):
            for v in np.linspace(-.5,.5,9):
                X=x+u*(p['wx']+2*m); Z=z+v*(p['wz']+2*m); i=int((X-g['x0'])/g['c']); j=int((Z-g['z0'])/g['c'])
                if not(0<=i<fl.shape[1] and 0<=j<fl.shape[0] and fl[j,i] and abs(hq[j,i]-p['h'])<.05): return False
        for (X,Z,wx,wz) in others:
            if abs(x-X)<(p['wx']+wx)/2+.08 and abs(z-Z)<(p['wz']+wz)/2+.08: return False
        for pts,lw,_ in LINKS:                            # ni en la boca de una pasarela añadida
            for (x0,z0),(x1,z1) in zip(pts,pts[1:]):
                a_=np.array([x0,z0]); dd=np.array([x1-x0,z1-z0]); L_=np.linalg.norm(dd); t_=dd/L_
                for u in (-.5,0,.5):
                    for v in (-.5,0,.5):
                        q=np.array([x+u*p['wx'],z+v*p['wz']])-a_; s_=np.clip(q@t_,0,L_)
                        if np.linalg.norm(q-t_*s_)<lw/2+.35: return False
        for d in D['doors']:
            c=np.array(d['c']); t=np.array(d['t']); n=np.array(d['n']); hx,hz=p['wx']/2,p['wz']/2
            q=np.array([np.clip(c[0],x-hx,x+hx),np.clip(c[1],z-hz,z+hz)])-c         # punto del mueble más cercano a la puerta
            if abs(q@t)<d['w']/2+.3 and abs(q@n)<1.3: return False
        return True
    for p in P:
        if p['n'] in fix: f=fix[p['n']]; p['X'],p['Z']=f[0],f[1]; p['wx'],p['wz']=(f[2],f[3]) if len(f)>2 else (p['wx'],p['wz'])
    placed=list(occ); todo=[p for p in P if p['n'] in fix]
    for p in P:
        if p['n'] in fix: continue
        if p['n'] in KEEP or ok(p,p['X'],p['Z'],placed+[(q['X'],q['Z'],q['wx'],q['wz']) for q in todo]): placed.append((p['X'],p['Z'],p['wx'],p['wz']))
        else: todo.append(p)
    cand=sorted(((dx,dz) for dx in np.arange(-3,3.01,.05) for dz in np.arange(-3,3.01,.05)),key=lambda o:o[0]**2+o[1]**2)
    for p in todo:
        for dx,dz in cand:
            if ok(p,p['X']+dx,p['Z']+dz,placed):
                print(f"{p['n']:14s} movido {dx:+.2f},{dz:+.2f}"); p['X']=round(float(p['X']+dx),3); p['Z']=round(float(p['Z']+dz),3); break
        else: print(p['n'],'SIN SITIO')
        placed.append((p['X'],p['Z'],p['wx'],p['wz']))
    json.dump(P,open(path,'w'),ensure_ascii=False,indent=1)
if __name__=='__main__':
    if '--bin' in sys.argv: save_grid(); sys.argv.remove('--bin'); print('ship25.bin actualizado')
    D=build()
    if '--fit' in sys.argv: fit_pieces(D,FIX); sys.argv.remove('--fit')
    print('muros',sum(w['k']=='wall' for w in D['walls']),'parapetos',sum(w['k']=='low' for w in D['walls']),'barandillas',len(D['rails']),'puertas',len(D['doors']))
    if len(sys.argv)>1:
        from PIL import Image, ImageDraw
        K=25; X0,Z0=-21,-1; g=D['grid']; f=D['floor']; im=np.zeros((1100,1100,3),np.uint8)
        jj,ii=np.mgrid[0:1100,0:1100]; x=X0+(ii+.5)/K; z=Z0+(jj+.5)/K; gi=((x-g['x0'])/g['c']).astype(int); gj=((z-g['z0'])/g['c']).astype(int)
        ff=f[gj,gi]; lv=D['lev'][gj,gi]; rm=D['room'][gj,gi]
        im[ff]=[70,70,70]; im[ff&(lv<0)]=[200,160,40]; im[ff&rm]=[90,90,120]; im[ff&(lv==1)&rm]=[60,130,60]; im[ff&(lv==2)]=[60,60,170]
        I=Image.fromarray(im); d=ImageDraw.Draw(I); P=lambda p:((p[0]-X0)*K,(p[1]-Z0)*K)
        for w in D['walls']: d.line([P(w['a']),P(w['b'])],fill=(0,255,255) if w['k']=='wall' else (0,120,255),width=4)
        for w in D['rails']: d.line([P(w['a']),P(w['b'])],fill=(255,120,0),width=2)
        for dd in D['doors']:
            c=np.array(dd['c']); t=np.array(dd['t']); d.line([P(c-t*dd['w']/2),P(c+t*dd['w']/2)],fill=(255,0,255),width=6)
        I.save(sys.argv[1])
