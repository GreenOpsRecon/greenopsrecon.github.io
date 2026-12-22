# Arte de la Zona 01 «Plaza del Eclipse · corrupción alienígena»: reutiliza el arte pixelado de la Zona 02 (mismos modelos y escala)
# recoloreado por categoría (vegetación marchita violeta, piedra fría, suelo de ceniza, biomasa magenta, charcas de icor tóxico)
# y añade un 3er atlas con los props propios renderizados por render_props.py + alien_models.py.
# uso: python3 corrupt_z1.py ZONA2_DIR RAW_ALIEN_DIR(render_meta.json) ZONA1_DIR
import sys, os, json, shutil, math
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
Z2,RAW,Z1=sys.argv[1:4]
for d in ('Tilesets','Environment','VFX','Materials','Terrain','Scene','Documentation','Navigation'): os.makedirs(f'{Z1}/{d}',exist_ok=True)
def rgb2hsv(c):
    r,g,b=c[...,0],c[...,1],c[...,2]; mx=c.max(-1); mn=c.min(-1); d=mx-mn+1e-9
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))*60; s=np.where(mx>0,(mx-mn)/(mx+1e-9),0); return np.stack([h%360,s,mx],-1)
def hsv2rgb(x):
    h,s,v=x[...,0]/60,np.clip(x[...,1],0,1),np.clip(x[...,2],0,1); i=np.floor(h)%6; f=h-np.floor(h); p=v*(1-s); q=v*(1-s*f); t=v*(1-s*(1-f))
    sel=[i==k for k in range(6)]
    r=np.select(sel,[v,q,p,p,t,v]); g=np.select(sel,[t,v,v,q,p,p]); b=np.select(sel,[p,p,t,v,v,q]); return np.stack([r,g,b],-1)
def hue_to(h,tgt,k=1.0):   # mueve el tono hacia tgt (k=1: igual a tgt)
    d=((tgt-h+180)%360)-180; return (h+d*k)%360
def veg(x):     # hojas verdes -> violeta/magenta marchito; madera -> gris violáceo
    h,s,v=x[...,0],x[...,1],x[...,2]; leaf=(h>38)&(h<180)&(s>.12); wood=~leaf&(s>.08)&((h<38)|(h>330))
    o=x.copy()
    o[...,0]=np.where(leaf,(288+(h-100)*.45)%360,np.where(wood,272,hue_to(h,280,.6)))
    o[...,1]=np.where(leaf,np.clip(s*.75,0,.7),np.where(wood,s*.2,s*.5)); o[...,2]=np.where(leaf,v*.74,np.where(wood,v*.62,v*.8)); return o
def stone(x):   # piedra/roca/ruinas: fría, desaturada hacia violeta; el fuego (cálido y brillante) se conserva
    h,s,v=x[...,0],x[...,1],x[...,2]; fire=(s>.45)&(v>.6)&(h>15)&(h<60); o=x.copy()
    o[...,0]=np.where(fire,h,hue_to(h,262,.8)); o[...,1]=np.where(fire,s,s*.42+.04); o[...,2]=np.where(fire,v,v*.86); return o
def crystal(x): o=x.copy(); o[...,0]=hue_to(x[...,0],108,.9); o[...,1]=np.clip(x[...,1]*1.1,0,1); return o
REC={'tree':veg,'bush':veg,'small':veg,'rock':stone,'cliff':stone,'mount':stone,'ruin':stone,'prop':stone,'bridge':stone,'cave':stone,'crystal':crystal}
def apply(a,fn):
    rgb=a[...,:3].astype(np.float32)/255; m=a[...,3]>0; o=a.copy()
    if m.any(): o[...,:3][m]=(np.clip(hsv2rgb(fn(rgb2hsv(rgb[m]))),0,1)*255).astype(np.uint8)
    return o
# ---------------- props (atlas 1 y 2 de la zona 2) ----------------
info=json.load(open(f'{Z2}/Environment/props_atlas.json')); S=info['sprites']
AT=[np.asarray(Image.open(f'{Z2}/Environment/props_atlas{"" if n==0 else n+1}.png').convert('RGBA')).copy() for n in range(2)]
for k,d in S.items():
    if d['cat']=='shadow' or d['cat'] not in REC: continue
    A=AT[d['a']]; y,x,w,h=d['y'],d['x'],d['w'],d['h']
    A[y:y+h,x:x+w]=apply(A[y:y+h,x:x+w],REC[d['cat']] if not k.startswith(('flower','lily')) else (lambda q:q))
for n in range(2): Image.fromarray(AT[n],'RGBA').save(f'{Z1}/Environment/props_atlas{"" if n==0 else n+1}.png',optimize=True)
# ---------------- terreno y agua ----------------
TL=["dirt","sand","forest","stone","moss","rockg"]; TH=88
def tset(h,s,v,k=1.0):
    def f(x):
        o=x.copy(); o[...,0]=hue_to(x[...,0],h,k); o[...,1]=np.clip(x[...,1]*s[0]+s[1],0,1); o[...,2]=np.clip(x[...,2]*v[0]+v[1],0,1); return o
    return f
TF={'base':tset(270,(.2,.03),(.58,.0)),'forest':tset(292,(.45,.1),(.5,.0)),'moss':tset(316,(.9,.15),(.9,.05)),'dirt':tset(275,(.25,.03),(.72,0)),
    'sand':tset(78,(.55,.2),(.82,0)),'stone':tset(252,(.2,.02),(.88,0)),'rockg':tset(268,(.3,.03),(.6,0))}
T=np.asarray(Image.open(f'{Z2}/Tilesets/terrain_atlas.png').convert('RGBA')).copy()
T[:4*TH]=apply(T[:4*TH],TF['base'])
for li,ln in enumerate(TL): T[(4+li*4)*TH:(8+li*4)*TH]=apply(T[(4+li*4)*TH:(8+li*4)*TH],TF[ln])
Image.fromarray(T,'RGBA').save(f'{Z1}/Tilesets/terrain_atlas.png',optimize=True)
def ichor(x):   # icor tóxico luminoso
    o=x.copy(); o[...,0]=hue_to(x[...,0],104,1.0); o[...,1]=np.clip(x[...,1]*.9+.35,0,1); o[...,2]=np.clip(x[...,2]*1.05+.12,0,1); return o
W=np.asarray(Image.open(f'{Z2}/Tilesets/water_atlas.png').convert('RGBA')).copy(); Image.fromarray(apply(W,ichor),'RGBA').save(f'{Z1}/Tilesets/water_atlas.png',optimize=True)
shutil.copy(f'{Z2}/Tilesets/terrain_atlas.json',f'{Z1}/Tilesets/terrain_atlas.json')
# ---------------- props propios (atlas 3) ----------------
import alien_jobs
MAN={j['id']:j for j in alien_jobs.J}; META=json.load(open(f'{RAW}/render_meta.json'))
pal=np.unique(np.concatenate([a[a[...,3]>200][:,:3] for a in AT]),axis=0)
FIX=np.array([[255,90,230],[255,150,245],[200,60,200],[150,255,80],[210,255,150],[90,200,60],[120,240,240],[240,240,255],[250,140,50],[255,200,120],[30,18,40],[60,36,80]],np.uint8)
pal=np.concatenate([pal,FIX]).astype(np.float32); tree=cKDTree(pal*np.array([.9,1.15,.7],np.float32))
def quant(rgb01): sh=rgb01.shape[:-1]; _,ix=tree.query((np.clip(rgb01,0,1).reshape(-1,3)*255).astype(np.float32)*np.array([.9,1.15,.7],np.float32)); return pal[ix].reshape(*sh,3).astype(np.uint8)
def outline(q8,m):
    p=np.pad(m,1); border=m&~(p[:-2,1:-1]&p[2:,1:-1]&p[1:-1,:-2]&p[1:-1,2:]); o=q8.copy()
    if border.any(): o[border]=quant(q8[border].astype(np.float32)/255*np.array([.42,.42,.6]))
    return o
def shadow(al,anchor,k=.5,m=.28):
    H,W_=al.shape; ax,ay=anchor; hmax=max(1,ay-np.where(al.any(1))[0].min()); nw=int(W_+hmax*k*1.2)+4; nh=int(hmax*m)+6
    ys,xs=np.mgrid[0:nh,0:nw]; hh=(ys-3)/m; sy=ay-hh; sx=xs-k*hh; ok=(sy>=0)&(sy<H)&(sx>=0)&(sx<W_)&(hh>=-3)
    sh=np.zeros((nh,nw),bool); sh[ok]=al[sy[ok].astype(int),sx[ok].astype(int)]; return sh,(ax,3)
spr={}
for i,j in MAN.items():
    im=Image.open(f'{RAW}/{i}.png').convert('RGBa').reduce(META[i]['ss']).convert('RGBA'); a=np.asarray(im).astype(np.float32)/255
    m=a[...,3]>=.5; rgb=a[...,:3]; lum=(rgb@np.array([.3,.59,.11]))[...,None]; rgb=np.clip(lum+(rgb-lum)*1.15,0,1)
    q8=outline(quant(rgb),m); spr[i]={'img':np.dstack([q8,(m*255).astype(np.uint8)]),'anchor':META[i]['anchor'],'cat':j['cat'],'col':j['col']}
    if j['cat']!='small':
        sh,anc=shadow(m,META[i]['anchor']); c=np.zeros((*sh.shape,4),np.uint8); c[sh]=[14,10,30,255]; spr[i+'_sh']={'img':c,'anchor':list(anc),'cat':'shadow','alpha':.42}
items=sorted(spr,key=lambda k:-spr[k]['img'].shape[0]); AW=2048; x=y=rh=0; place={}
for k in items:
    h,w=spr[k]['img'].shape[:2]
    if x+w+2>AW: x=0; y+=rh+2; rh=0
    place[k]=(x,y); x+=w+2; rh=max(rh,h)
AH=int(math.ceil((y+rh+2)/16)*16); atl=np.zeros((AH,AW,4),np.uint8)
for k,v in spr.items():
    px,py=place[k]; h,w=v['img'].shape[:2]; atl[py:py+h,px:px+w]=v['img']
    S[k]={'a':2,'x':px,'y':py,'w':w,'h':h,'ax':round(float(v['anchor'][0]),2),'ay':round(float(v['anchor'][1]),2),'cat':v['cat']}
    if k.endswith('_sh'): S[k]['alpha']=v['alpha']
    else: S[k]['col']=list(v['col']) if v['col'] else None
Image.fromarray(atl,'RGBA').save(f'{Z1}/Environment/props_atlas3.png',optimize=True)
info['atlas'].append([AW,AH]); json.dump(info,open(f'{Z1}/Environment/props_atlas.json','w'))
# ---------------- VFX y materiales ----------------
for f in os.listdir(f'{Z2}/VFX'):
    if f.endswith('.png'): shutil.copy(f'{Z2}/VFX/{f}',f'{Z1}/VFX/{f}')
for f in ('leaf0','leaf1','leaf2'):   # hojas -> esporas/ceniza violeta
    a=np.asarray(Image.open(f'{Z1}/VFX/{f}.png').convert('RGBA')).copy(); Image.fromarray(apply(a,tset(300,(.6,.1),(.9,.05))),'RGBA').save(f'{Z1}/VFX/{f}.png')
for f in ('rune_big','rune_small','glow_cyan'):   # runas y brillos fríos -> magenta de la colmena
    a=np.asarray(Image.open(f'{Z1}/VFX/{f}.png').convert('RGBA')).copy(); Image.fromarray(apply(a,tset(305,(1.0,.1),(1.0,0))),'RGBA').save(f'{Z1}/VFX/{f}.png')
for f in os.listdir(f'{Z2}/Materials'):
    if f.endswith('.gdshader'): shutil.copy(f'{Z2}/Materials/{f}',f'{Z1}/Materials/{f}')
print('ok', len(spr), 'sprites propios · atlas3', AW, AH)
