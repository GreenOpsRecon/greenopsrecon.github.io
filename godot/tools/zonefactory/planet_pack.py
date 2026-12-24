# Arte de los planetas 3-6: baldosas isométricas (texturas CC0 de Poly Haven llevadas a rampas de color propias + grietas/ondas procedurales),
# líquido animado (oasis, agua helada, lava, estanque astral) y atlas de decorados (tools/objfactory/planets.py) con una paleta común por planeta.
# Mismo formato que la zona 2 -> zones/Zone_0N_*/{Tilesets,Environment}.   uso: python3 planet_pack.py N RAWDIR
import sys, os, json, math, glob
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
HERE=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(f'{HERE}/../..'); Z,RAW=int(sys.argv[1]),sys.argv[2]; sys.argv=sys.argv[:1]; sys.path.insert(0,HERE)
import terrain_tiles as TT
from terrain_tiles import W,H,PER,CELL,coords,noise,samp,field,marks
TX=f'{ROOT}/zone_src/planets/textures'; DIRS={3:'Zone_03_Sahir',4:'Zone_04_Nivara',5:'Zone_05_Pyraxis',6:'Zone_06_Aetheris',7:'Zone_07_Moons'}; OUT=f'{ROOT}/zones/{DIRS[Z]}'; PAR=[(0,0),(1,0),(0,1),(1,1)]
LAY=['dirt','sand','forest','stone','moss','rockg']; H8=lambda s:np.array([int(s[i:i+2],16)/255 for i in (0,2,4)],np.float32); G=lambda *a:[H8(x) for x in a]; _t={}
def tex(n):
    if n not in _t: a=np.asarray(Image.open(f'{TX}/{n}.jpg').convert('L')).astype(np.float32)/255; _t[n]=((a-a.mean())/(a.std()+1e-5))[...,None]
    return _t[n]
def ramp(t,st): t=np.clip(t,0,1)*(len(st)-1); i=np.minimum(t.astype(int),len(st)-2); f=(t-i)[...,None]; S=np.stack(st); return S[i]*(1-f)+S[i+1]*f
def voro(x,z,n,seed):
    """Voronoi periódico en PER m: (distancia al borde aproximada, valor aleatorio de la celda)"""
    P=np.random.RandomState(seed).rand(n,n,3); u=x/PER*n; v=z/PER*n; i0=np.floor(u).astype(int); j0=np.floor(v).astype(int); f1=np.full(x.shape,9.); f2=np.full(x.shape,9.); idv=np.zeros(x.shape)
    for a in (-1,0,1):
        for b in (-1,0,1):
            p=P[(j0+b)%n,(i0+a)%n]; d=np.hypot(i0+a+.15+.7*p[...,0]-u,j0+b+.15+.7*p[...,1]-v); m=d<f1; f2=np.where(m,f1,np.minimum(f2,d)); idv=np.where(m,p[...,2],idv); f1=np.where(m,d,f1)
    return f2-f1,idv
def ground(sp,par,ss=3):
    """sp: tx textura, rep repeticiones, st rampa de color, k contraste del detalle, n peso del ruido grande, fx efecto"""
    a,b,_=coords(ss); X=a+CELL*par[0]; Y=b+CELL*par[1]; d=samp(tex(sp['tx']),X/PER*sp.get('rep',2),Y/PER*sp.get('rep',2))[...,0]
    t=.5+d*sp.get('k',.13)+(noise(X,Y,sp['seed'])-.5)*sp.get('n',.55); fx=sp.get('fx','')
    if fx=='ripple': t=t+.13*np.sin((X*1.0+Y*3.0)*2*math.pi/PER*2+noise(X,Y,sp['seed']+1)*5.0)
    c=ramp(t,sp['st'])
    if fx in('ice','lava','clay','tile'):
        e,q=voro(X,Y,{'ice':3,'lava':4,'clay':6,'tile':6}[fx],sp['seed']+5); w={'ice':.045,'lava':.10,'clay':.10,'tile':.09}[fx]
        if fx=='ice': c=c*(.90+.2*q)[...,None]; e2,_=voro(X,Y,7,sp['seed']+9); lk=noise(X,Y,sp['seed']+3)>.46; c[(e2<.02)&lk]=c[(e2<.02)&lk]*.75+H8('d8f4ff')*.25; m=(e<w*.8)&lk; c[m]=c[m]*.45+H8('e4f8ff')*.55; m=(e>=w*.8)&(e<w*1.8)&lk; c[m]=c[m]*.84
        elif fx=='lava': g=np.clip(1-e/w,0,1)[...,None]*(noise(X,Y,sp['seed']+3)>.44)[...,None]; c=c*(1-g)+ramp(g[...,0],G('c22a10','ff6a18','ffd25a'))*g
        else: c=c*(.90+.2*q)[...,None]; c[e<w]=c[e<w]*.66
    if fx=='crater':   # microcráteres: borde claro y fondo en sombra
        for cx,cy,q in np.random.RandomState(sp['seed']+21).rand(7,3)*np.array([PER,PER,1]):
            dx=(X-cx+PER/2)%PER-PER/2; dy=(Y-cy+PER/2)%PER-PER/2; rr=np.hypot(dx,dy)/(.12+.30*q*q); m=rr<.80; c[m]=c[m]*(.80+.12*(dx+dy)[m]/(.12+.30*q*q))[...,None]; m=(rr>=.80)&(rr<1.12); c[m]=c[m]*(1.10-.16*(dx+dy)[m]/(.12+.30*q*q))[...,None]
    if fx=='plate':   # planchas remachadas de 1 m
        u=X%1.0; v=Y%1.0; q=((np.floor(X)+np.floor(Y))%2); c=c*(.93+.1*q)[...,None]; m=(u<.05)|(v<.05); c[m]=c[m]*.55; m=((np.abs(u-.14)<.035)|(np.abs(u-.90)<.035))&((np.abs(v-.14)<.035)|(np.abs(v-.90)<.035)); c[m]=c[m]*1.45
    if fx=='slab':   # losas de 1x1 m a tresbolillo con junta clara/dorada
        v=Y%1.0; u=(X+.5*(np.floor(Y)%2))%1.0; m=(u<.045)|(v<.045); c[m]=H8(sp['joint'])
    c=c.reshape(H,ss,W,ss,3).mean((1,3)); 
    for (n,l,dk,sh,sd) in sp.get('mk',[]): c=marks(c,par,sd,n,H8(l),H8(dk),shape=sh)
    return np.clip(c,0,1)
B='blade'; Q='pebble'
SP={
3:{'base':dict(tx='sand_01',st=G('b9793f','dba25c','f2c887'),k=.07,n=.35,seed=3,fx='ripple',mk=[(16,'fbe0a8','a86a38',Q,5)]),
   'dirt':dict(tx='dry_ground_01',st=G('9a5f38','c08a55','dcb079'),seed=11,wob=.30,mk=[(24,'eacb98','7c4a2c',Q,14)]),'sand':dict(tx='damp_sand',st=G('7e6a3c','a48f52','c4b272'),seed=23,wob=.32,mk=[(30,'8fae56','4c6a3a',B,26)]),
   'forest':dict(tx='red_sand',st=G('97502f','bd6c40','d98f5a'),k=.08,n=.4,seed=31,wob=.42,fx='ripple',mk=[(14,'e8a56c','7c3c24',Q,34)]),'stone':dict(tx='red_sandstone_pavement',rep=1,st=G('87543a','b9835a','e0b486'),k=.17,n=.25,seed=41,wob=.10),
   'moss':dict(tx='mud_cracked_dry_03',st=G('a07a52','c9a578','e6cba0'),k=.10,seed=53,wob=.40,fx='clay'),'rockg':dict(tx='sandstone_cracks',rep=1,st=G('6d3a26','91553a','b0744e'),seed=61,wob=.30)},
4:{'base':dict(tx='snow_02',st=G('a9c0dc','cbdcee','e6f0f8'),k=.08,n=.45,seed=3,mk=[(18,'f4faff','93afd0',Q,5)]),
   'dirt':dict(tx='snow_05',st=G('7f93ae','a3b5cb','c3d1e0'),seed=11,wob=.30,mk=[(24,'d9e4ef','66799a',Q,14)]),'sand':dict(tx='snow_04',st=G('78b4d0','a2d2e4','cdecf4'),k=.09,seed=23,wob=.32,mk=[(10,'effbff','6aa4c4',Q,26)]),
   'forest':dict(tx='gray_rocks',st=G('5d6f8c','8396b2','b6c6da'),seed=31,wob=.42,mk=[(26,'d6e6f4','4d6284',B,34)]),'stone':dict(tx='granite_tile',st=G('4c5b74','6c7e99','93a5bd'),k=.10,n=.3,seed=41,wob=.08,fx='plate'),
   'moss':dict(tx='marble_tiles',st=G('4a92bf','6fb6da','a2dcf0'),k=.05,n=.6,seed=53,wob=.40,fx='ice'),'rockg':dict(tx='dark_rock',rep=1,st=G('2c3850','465672','66789a'),seed=61,wob=.30)},
5:{'base':dict(tx='dark_rock_02',st=G('2c272e','433b42','5e5258'),seed=3,mk=[(20,'7c6c6e','211c22',Q,5)]),
   'dirt':dict(tx='sandy_gravel',st=G('5a4540','7d625a','a08478'),seed=11,wob=.30,mk=[(26,'bca094','40302e',Q,14)]),'sand':dict(tx='dark_rock',st=G('201a1e','382c30','55403e'),seed=23,wob=.30,fx='lava'),
   'forest':dict(tx='gravel_stones',st=G('4d2a26','70403a','93594c'),seed=31,wob=.42,mk=[(20,'c4603a','301a1a',B,34)]),'stone':dict(tx='metal_plate',st=G('4a4448','6c6264','948478'),k=.10,n=.35,seed=41,wob=.06,fx='plate'),
   'moss':dict(tx='rock_pitted_mossy',st=G('262028','3c333c','585058'),seed=53,wob=.40,fx='tile'),'rockg':dict(tx='volcanic_rock_tiles',st=G('17141a','28232a','3c343c'),seed=61,wob=.30)},
6:{'base':dict(tx='leafy_grass',st=G('1f6a72','35978c','6cc49e'),k=.10,seed=3,mk=[(60,'8fe0b0','175560',B,5),(14,'c8f4d0','1f6a6c',B,9)]),
   'dirt':dict(tx='coast_sand_01',st=G('9688b4','bcb0d2','e0d8ec'),seed=11,wob=.30,mk=[(24,'f4f0fa','7a6c9c',Q,14)]),'sand':dict(tx='forest_leaves_02',st=G('c0628e','e08fb4','f8c4d8'),k=.12,seed=23,wob=.42,mk=[(22,'ffe2ec','a04c7c',Q,26)]),
   'forest':dict(tx='aerial_grass_rock',st=G('45408c','6a62b8','9a94dc'),k=.10,seed=31,wob=.42,mk=[(50,'b8b4f4','36327a',B,34)]),'stone':dict(tx='marble_tiles',st=G('b4aecb','d6d2e4','f2f0f8'),k=.05,n=.4,seed=41,wob=.08,fx='slab',joint='d8a850'),
   'moss':dict(tx='leafy_grass',st=G('1c7f92','35b4b4','86ead0'),seed=53,wob=.40,mk=[(44,'c4fff0','14687c',B,56)]),'rockg':dict(tx='leafy_grass',st=G('1f6a72','35978c','6cc49e'),k=.10,seed=3,wob=.26,mk=[(60,'8fe0b0','175560',B,5),(14,'c8f4d0','1f6a6c',B,9)])},
# lunas: gris neutro (cada mapa lo tiñe con su tema)
7:{'base':dict(tx='dark_rock_02',st=G('5c5c62','82828a','a6a6ae'),k=.09,n=.5,seed=3,fx='crater',mk=[(26,'c6c6ce','4c4c54',Q,5)]),
   'dirt':dict(tx='sandy_gravel',st=G('74747a','9a9aa2','bebec6'),k=.10,n=.35,seed=11,wob=.30,mk=[(22,'d6d6de','5c5c64',Q,14)]),'sand':dict(tx='dark_rock',st=G('3a3a42','54545c','72727a'),seed=23,wob=.32,mk=[(14,'8c8c94','2a2a30',Q,26)]),
   'forest':dict(tx='gravel_stones',st=G('4a4a52','6a6a72','8e8e96'),seed=31,wob=.42,fx='crater',mk=[(24,'b0b0b8','3a3a42',Q,34)]),'stone':dict(tx='metal_plate',st=G('56565e','7a7a84','a4a4ae'),k=.10,n=.3,seed=41,wob=.06,fx='plate'),
   'moss':dict(tx='marble_tiles',st=G('6a6a74','94949e','c6c6d0'),k=.05,n=.5,seed=53,wob=.40,fx='tile'),'rockg':dict(tx='dark_rock_02',st=G('50505a','74747e','989aa2'),k=.10,n=.5,seed=3,wob=.26,fx='crater',mk=[(20,'b8b8c0','40404a',Q,5)])}}[Z]
LQ={3:(G('0c5a6a','1c8c96','5cd0c0'),'f0fff4'),4:(G('0a1e36','15385a','3c7c9e'),'e8f8ff'),5:None,6:(G('28307c','3e6cc4','6cdcf0'),'ffe9ff'),7:(G('3c3c44','70707a','aeaeb8'),'f4f4fa')}[Z]
def liquid(m,par,fr):
    g,ins=field(m,par,71,ss=1,wob=.36); a,b,_=coords(1); X=a+CELL*par[0]; Y=b+CELL*par[1]; ph=2*math.pi*fr/8; n1=noise(X,Y,72); tp=2*math.pi/PER; al=(g>0)&ins
    if Z==5:   # lava: placas de costra oscura sobre roca fundida que late
        e,q=voro(X+.10*np.sin(ph+Y*tp),Y+.10*np.cos(ph+X*tp),4,75); hot=np.clip(1-e*(2.3+.5*np.sin(ph+q*6.28)),0,1); c=ramp(hot*.92+.10*n1+.05*np.sin(ph+q*9),G('5a1410','a82a12','f0601a','ff9a2c','ffe07a')); m2=(g>0)&(g<.06); c[m2]=H8('ffd06a'); return c,al
    st,foam=LQ; dep=np.clip(g*3.0,0,1); c=ramp(1-dep*.85+.16*np.sin((X+Y)*tp*3+n1*2)*.5,st); s=np.sin((X+Y)*tp*5+ph+n1*3); env=np.sin((X-Y)*tp*2+n1*6)*.5+.5
    hl=(s>.95)&(env>.55)&(dep>.12); c[hl]=c[hl]*.4+H8(foam)*.6; dk=(s<-.93)&(env>.5); c[dk]=c[dk]*.8
    if Z==6: e,q=voro(X,Y,9,77); tw=(e>.55)&(np.sin(ph+q*6.28)>.3)&(q>.45); c[tw]=H8('ffffff')
    w=.11 if Z==4 else .045; f=(g>0)&(g<w); c[f]=c[f]*.25+H8(foam)*.75; return c,al
# ---------------------------------------------------------------- decorados
META={}; [META.update(json.load(open(f))) for f in glob.glob(f'{RAW}/meta_*.json')]
def load_prop(i):
    v=META[i]; im=Image.open(f'{RAW}/{i}.png').convert('RGBA'); ss=v['ss']; pm=(im.convert('RGBa').reduce(ss) if ss>1 else im.convert('RGBa')).convert('RGBA'); a=np.asarray(pm).astype(np.float32)/255; al=a[...,3]>=.5
    ys,xs=np.where(al); x0,x1,y0,y1=max(0,xs.min()-1),xs.max()+2,max(0,ys.min()-1),ys.max()+2; rgb=np.clip(.5+(a[...,:3]-.5)*1.10,0,1); return rgb[y0:y1,x0:x1],al[y0:y1,x0:x1],[v['anchor'][0]-x0,v['anchor'][1]-y0],v
PR={i:load_prop(i) for i in META}
TL={'base':[ground(SP['base'],p) for p in PAR],**{l:[ground(SP[l],p) for p in PAR] for l in LAY}}
rng=np.random.RandomState(1); smp=[]
for rgb,al,_,v in PR.values(): q=rgb[al]; smp.append(q[rng.choice(len(q),min(len(q),1500),replace=False)])
for l in TL.values(): smp+=[c.reshape(-1,3)[::4] for c in l]
smp+=[liquid(15,p,0)[0].reshape(-1,3)[::5] for p in PAR]
S8=(np.clip(np.concatenate(smp),0,1)*255).astype(np.uint8); q=Image.fromarray(S8.reshape(1,-1,3)).quantize(colors=84 if Z<7 else 180,method=Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE); pal=np.array(q.getpalette()[:252 if Z<7 else 540],np.uint8).reshape(-1,3)
FIX={3:['20140f','fff3d0','40e0d4','ffb040','ff6a80','2c5a48'],4:['0c1424','ffffff','4cffc8','f070ff','ff9030','30e8ff'],5:['0c0a0e','ffe890','ff7018','ffb040','c89050','401410'],7:['0a0a10','ffffff','40f0ff','ff8a28','ffc850','c070ff','58ff9a','ff5a8a','2f56b4','60aaff','ff5040','30d8c0'],6:['140f2c','ffffff','60f4ff','c880ff','ffc850','ff90c8']}[Z]
pal=np.concatenate([pal,(np.stack([H8(x) for x in FIX])*255).astype(np.uint8)]); K=np.array([.9,1.15,.7],np.float32); tree=cKDTree(pal.astype(np.float32)*K)
def quant(x): sh=x.shape[:-1]; _,i=tree.query((np.clip(x,0,1).reshape(-1,3)*255).astype(np.float32)*K); return pal[i].reshape(*sh,3)
def outline(q8,a): p=np.pad(a,1); bd=a&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); o=q8.copy(); o[bd]=quant(q8.astype(np.float32)/255*np.array([.40,.42,.55]))[bd]; return o
def shadow(al,anc,k,m):   # sombra proyectada (misma convención que build_art.py)
    h,w=al.shape; ax,ay=anc; hm=max(1,int(ay-np.where(al.any(1))[0].min())); nw=int(w+hm*k*1.2)+4; nh=int(hm*m)+6; ys,xs=np.mgrid[0:nh,0:nw]; hh=(ys-3)/m; sy=ay-hh; sx=xs-k*hh; ok=(sy>=0)&(sy<h)&(sx>=0)&(sx<w)&(hh>=-3); s=np.zeros((nh,nw),bool); s[ok]=al[sy[ok].astype(int),sx[ok].astype(int)]; return s,(ax,3)
SHC={'tree','bush','rock','ruin','prop','cliff','crystal'}; SPR={}
for i,(rgb,al,anc,v) in PR.items():
    q8=quant(rgb); q8=q8 if v['cat']=='small' else outline(q8,al); SPR[i]=(np.dstack([q8,(al*255).astype(np.uint8)]),anc,v['cat'])
    if v['cat'] in SHC: s,a2=shadow(al,anc,*((.5,.28) if v['cat']!='tree' else (.55,.30))); c=np.zeros((*s.shape,4),np.uint8); c[s]=[14,18,44,255]; SPR[i+'_sh']=(c,a2,'shadow')
os.makedirs(f'{OUT}/Environment',exist_ok=True); os.makedirs(f'{OUT}/Tilesets',exist_ok=True); info={}; AWH=[]
big=lambda k:META[k[:-3] if k.endswith('_sh') else k]['cat'] in ('cliff','edge')
for n,grp in enumerate(([k for k in SPR if not big(k)],[k for k in SPR if big(k)])):
    x=y=rh=0; pl={}
    for k in sorted(grp,key=lambda k:-SPR[k][0].shape[0]):
        h,w=SPR[k][0].shape[:2]
        if x+w+2>4096: x=0; y+=rh+2; rh=0
        pl[k]=(x,y); x+=w+2; rh=max(rh,h)
    AH=int(math.ceil((y+rh+2)/16)*16); assert AH<=4096,(n,AH); A=np.zeros((AH,4096,4),np.uint8)
    for k,(x,y) in pl.items():
        im,anc,cat=SPR[k]; h,w=im.shape[:2]; A[y:y+h,x:x+w]=im; info[k]={'a':n,'x':x,'y':y,'w':w,'h':h,'ax':round(float(anc[0]),2),'ay':round(float(anc[1]),2),'cat':cat,**({'alpha':.40} if k.endswith('_sh') else {'col':META[k]['col']})}
    Image.fromarray(A,'RGBA').save(f'{OUT}/Environment/props_atlas{"" if n==0 else 2}.png',optimize=True); AWH.append([4096,AH])
json.dump({'atlas':AWH,'sprites':info},open(f'{OUT}/Environment/props_atlas.json','w'),separators=(',',':'))
# ---------------------------------------------------------------- baldosas
T=np.zeros((28*H,16*W,4),np.uint8); ins=coords(1)[2]; put=lambda A,r,c,col,al:A.__setitem__((slice(r*H,(r+1)*H),slice(c*W,(c+1)*W)),np.dstack([quant(col),(al*255).astype(np.uint8)]))
for k,p in enumerate(PAR):
    put(T,k,0,TL['base'][k],ins)
    for li,l in enumerate(LAY):
        for m in range(1,16):
            g,_=field(m,p,SP[l]['seed']+13,ss=1,wob=SP[l]['wob']); c=TL[l][k].copy(); rim=(g>0)&(g<.075)
            if l!='stone': c[rim]=c[rim]*(.62 if Z!=4 else .80)
            if Z==6 and l=='rockg': r2=(g>=.03)&(g<.09); c[r2]=c[r2]*.5+H8('b8f8c8')*.5; r3=(g>0)&(g<.03); c[r3]=H8('2c2458')
            put(T,4+li*4+k,m,c,(g>0)&ins)
Image.fromarray(T,'RGBA').save(f'{OUT}/Tilesets/terrain_atlas.png',optimize=True); Wt=np.zeros((30*H,16*W,4),np.uint8)
for k,p in enumerate(PAR):
    for m in range(1,16):
        for f in range(8): put(Wt,(k//2)*15+m-1,(k%2)*8+f,*liquid(m,p,f))
Image.fromarray(Wt,'RGBA').save(f'{OUT}/Tilesets/water_atlas.png',optimize=True)
print('planeta',Z,'sprites',len(info),AWH,'MB %.1f'%(sum(os.path.getsize(f) for f in glob.glob(f'{OUT}/**/*.png',recursive=True))/1e6))
