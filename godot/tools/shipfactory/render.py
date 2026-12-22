# Nave nodriza (hub) como mapa CONSTRUIDO: a partir de layout.py monta la nave en Blender (bpy, Cycles CPU) con la misma
# proyección isométrica del juego y renderiza por capas para el empaquetado (pack.py):
#   floor.png   suelos, losas, escaleras (muros invisibles a cámara pero proyectan sombra)
#   walls.png   muros, parapetos, barandillas y marcos de puerta (los suelos recortan lo que tapan)
#   ids.png     Workbench plano: color = id de cada módulo (para cortar sprites con orden por Y)
#   door_<i>_<f>.png  hojas correderas de cada puerta, 8 fotogramas de cerrada a abierta (recorte de la puerta)
#   scene.json  geometría de cada módulo + encuadre
# Uso: python3 render.py <salida> [muestras]
import bpy, bmesh, sys, os, json, math
import numpy as np
from mathutils import Vector
from mathutils.geometry import tessellate_polygon
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
import cv2
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import layout
OUT=sys.argv[1]; SAMPLES=int(sys.argv[2]) if len(sys.argv)>2 else 48
os.makedirs(OUT,exist_ok=True)
S=52.0; T=0.5106251612405703; C=2**-.5; CP=(1-T*T)**.5; EPS=math.asin(T); OX,OY=2000.0,480.0
PIX=3; SS=2                                   # px de juego por píxel de arte; supermuestreo del render
BOX=(120,90,2460,1530)                         # encuadre en px de juego (múltiplos de PIX)
WR,HR=(BOX[2]-BOX[0])//PIX*SS,(BOX[3]-BOX[1])//PIX*SS
WX0,WZ0,WM,TPM=-22.0,-2.0,46.0,32              # textura del suelo: rectángulo de mundo y px/m
D=layout.build(); G=D['grid']
rng=np.random.RandomState(7)
# ------------------------------------------------------------------ texturas (PIL/numpy)
STY=['hall']+[r[0] for r in layout.ROOMS]
def tex_floor():
    N=int(WM*TPM); jj,ii=np.mgrid[0:N,0:N]; X=WX0+(ii+.5)/TPM; Z=WZ0+(jj+.5)/TPM
    gi=np.clip(((X-G['x0'])/G['c']).astype(int),0,D['floor'].shape[1]-1); gj=np.clip(((Z-G['z0'])/G['c']).astype(int),0,D['floor'].shape[0]-1)
    st=D['lab'][gj,gi]; fl=D['floor'][gj,gi]
    alb=np.zeros((N,N,3),np.float32); em=np.zeros((N,N,3),np.float32)
    tx=np.floor(X).astype(int); tz=np.floor(Z).astype(int); fx=X-tx; fz=Z-tz
    jit=(np.sin(tx*12.9898+tz*78.233)*43758.5453)%1.0
    def tiles(m,base,grout,size=1.0,bev=True):
        u=(X/size)%1; v=(Z/size)%1; k=(np.floor(X/size)*7+np.floor(Z/size)*13)%5
        c=np.array(base,np.float32)[None]*(1+(k[m,None]-2)*.012)
        g=(u[m]<1.5/TPM/size)|(v[m]<1.5/TPM/size)
        if bev:
            c[(u[m]<3/TPM/size)&~g]*=1.07; c[(v[m]>1-3/TPM/size)]*=.9
        c[g]=grout; alb[m]=c
    def grate(m):
        u=(X*8)%1; v=(Z*8)%1; c=np.full((m.sum(),3),(84,90,102),np.float32)
        c[(u[m]<.22)|(v[m]<.22)]=(62,66,78); alb[m]=c
    def line_ring(m,cx,cz,r,w,col,glow=1.0):
        d=np.abs(np.hypot(X-cx,Z-cz)-r)<w; mm=m&d; alb[mm]=np.array(col)*.9; em[mm]=np.array(col)/255*glow
    hall=fl&(st==0); grate(hall)
    for k,name in enumerate(STY[1:],1):
        m=fl&(st==k)
        if name=='bridge':
            tiles(m,(162,170,182),(108,114,126)); mm=m&((tx%2==0)&(fx<.06)|(tz%2==0)&(fz<.06))
            alb[mm]=(120,200,215); em[mm]=(.15,.55,.65)
            line_ring(m,-11.14,8.57,1.9,.06,(110,230,255),.9); line_ring(m,-11.14,8.57,2.4,.04,(110,230,255),.6)
        elif name=='cryo': tiles(m,(160,174,190),(104,116,132)); mm=m&(fz<.05)&(tz%3==0); alb[mm]=(140,220,240); em[mm]=(.1,.5,.6)
        elif name=='lab':
            tiles(m,(140,146,156),(92,98,110)); mm=m&(np.abs(fx-.5)<.05)&(tx%3==1); alb[mm]=(46,50,60)
            for o,col in ((-.02,(200,80,60)),(.02,(70,160,220))): alb[mm&(np.abs(fx-.5-o)<.012)]=col
        elif name=='armory':
            tiles(m,(150,156,166),(98,104,116)); line_ring(m,-4.217,15.147,1.55,.06,(100,230,255),1.0); line_ring(m,-4.217,15.147,2.1,.03,(100,230,255),.5)
            vent=m&(np.abs(np.hypot(X+4.217,Z-15.147)-2.9)<.35)&((X*10)%1<.4); alb[vent]*=.6
        elif name=='forge':
            tiles(m,(130,122,112),(88,82,76))
            for (cx,cz,w,d) in ((4.4,4.3,2.1,4.6),(4.4,1.2,3.6,3.2),(2.4,4.3,1.8,1.8)):
                band=m&(np.abs(X-cx)<w/2+.25)&(np.abs(Z-cz)<d/2+.25)&~((np.abs(X-cx)<w/2)&(np.abs(Z-cz)<d/2))
                s=((X+Z)*3)%1<.5; alb[band&s]=(220,176,40); alb[band&~s]=(40,38,36)
            stain=m&(np.sin(X*1.7)*np.sin(Z*2.3)>.86); alb[stain]*=.82
        elif name=='reactor':
            tiles(m,(112,118,134),(78,82,96))
            for r in (1.2,2.0,2.8): line_ring(m,6.5,25.6,r,.05,(110,220,255),.8 if r<2 else .45)
        elif name=='lounge':
            tiles(m,(126,96,70),(96,72,52),size=.5,bev=False); u=(Z*4)%1; alb[m&(u<.08)]=(98,74,54)
            rug=m&(np.abs(X-17.6)<2.6)&(np.abs(Z-14.0)<2.4); alb[rug]=(150,124,104)
            bd=rug&((np.abs(X-17.6)>2.35)|(np.abs(Z-14.0)>2.15)); alb[bd]=(186,150,96)
        elif name=='cargo':
            tiles(m,(118,122,130),(84,88,96),size=2.0); riv=m&((X*2)%1<.06)&((Z*2)%1<.06); alb[riv]=(150,156,164)
            for x0 in (16.2,19.4): lane=m&(np.abs(X-x0)<.07); alb[lane]=(220,180,40)
            lane=m&(np.abs(Z-30.2)<.07); alb[lane]=(220,180,40)
        elif name=='biolab':
            tiles(m,(124,116,120),(86,80,84))
        else: tiles(m,(148,155,166),(96,102,114))
    # corrupción orgánica del biolab: manchas y venas rojas que se salen por la puerta
    nz=np.zeros((N,N),np.float32)
    for s_,a in ((.35,1),(.8,.5),(1.7,.25)): nz+=a*np.sin(X*s_*2.1+1.3)*np.sin(Z*s_*1.7+.4)*np.sin((X+Z)*s_*.9)
    bio=fl&(np.hypot(X+2.8,Z-37.5)<6.5+2.5*nz); core=bio&(nz>-.15)
    alb[core]=alb[core]*.35+np.array([110,26,38])*.65
    vein=bio&(np.abs(np.sin(X*3.1+np.sin(Z*2.2)*1.6))<.07); alb[vein]=(190,58,72); em[vein]=(.35,.04,.08)
    # filo luminoso cian a lo largo del borde de cada sala
    rm=D['room'][gj,gi]; edge=rm&~ndi.binary_erosion(rm,iterations=4); inner=rm&~ndi.binary_erosion(rm,iterations=7)&~ndi.binary_erosion(rm,iterations=-1)
    lit=edge&~ndi.binary_erosion(rm,iterations=3); alb[lit]=(70,76,88)
    ring=rm&ndi.binary_erosion(rm,iterations=5)&~ndi.binary_erosion(rm,iterations=6)
    gl=ring&(st!=STY.index('biolab')); alb[gl]=(110,210,230); em[gl]=(.1,.45,.55)
    alb[~fl]=(30,30,40)
    Image.fromarray(alb.clip(0,255).astype(np.uint8)).save(f'{OUT}/t_floor.png'); Image.fromarray((em*255).clip(0,255).astype(np.uint8)).save(f'{OUT}/t_floor_e.png')
WALLSTY={'hall':((172,178,188),'std'),'bridge':((176,184,196),'win'),'cryo':((172,184,198),'std'),'lab':((168,174,184),'std'),
         'armory':((170,176,186),'std'),'forge':((170,150,128),'forge'),'reactor':((140,146,162),'std'),'lounge':((186,172,150),'win'),
         'cargo':((156,150,140),'cargo'),'biolab':((150,126,130),'bio')}
def tex_wall(name):
    """2 m x 3 m a 32 px/m: RGBA (alfa 0 = cristal) + emisión"""
    base,kind=WALLSTY[name]; W,H=64,96; a=np.zeros((H,W,4),np.float32); e=np.zeros((H,W,3),np.float32)
    a[...,:3]=base; a[...,3]=255; y=lambda m:H-1-int(m*32)        # fila de una altura en metros
    a[y(.15):,:,:3]=np.array(base)*.55                                # zócalo
    a[y(1.1):y(.95),:,:3]=np.array(base)*.82; a[y(1.1),:,:3]=np.array(base)*1.08
    a[:y(2.75),:,:3]=np.array(base)*.72                               # cornisa
    for u in (0,32): a[:,u:u+2,:3]=np.array(base)*.6; a[:,u+2,:3]=np.minimum(np.array(base)*1.15,255)
    if kind in('std','win','cargo','forge'):
        a[y(2.5):y(.35),15:17,:3]=(120,235,255); e[y(2.5):y(.35),15:17]=(.25,.75,.9)
    if kind=='win':                                                     # ventanal: cristal al espacio
        a[y(2.6):y(1.0),5:30,3]=40; a[y(2.6):y(1.0),37:62,3]=40
        a[y(2.6):y(1.0),5:30,:3]=(120,190,230); a[y(2.6):y(1.0),37:62,:3]=(120,190,230)
        a[y(2.6):y(1.0),5:30][:, :, :3][::7]=(150,210,240)
        a[y(1.8),:,:3]=np.array(base)*.7; a[y(1.8),:,3]=255
    if kind=='forge':
        a[y(2.3):y(2.15),:,:3]=(184,110,60); a[y(2.3),:,:3]=(220,150,90); a[y(2.3):y(1.3),46:50,:3]=(170,100,56)
    if kind=='cargo': a[y(1.35):y(1.2),:,:3]=(230,140,40)
    if kind=='bio':
        jj,ii=np.mgrid[0:H,0:W]; s=np.sin(ii/5.1+jj/9.0)*np.sin(jj/6.3-ii/13.)+np.sin(ii/2.7)*.3
        m=(s>.35)&(jj>H*.35); a[m,:3]=(120,30,44); e[m&(s>.62)]=(.4,.05,.1)
    Image.fromarray(a.clip(0,255).astype(np.uint8),'RGBA').save(f'{OUT}/t_wall_{name}.png'); Image.fromarray((e*255).astype(np.uint8)).save(f'{OUT}/t_wall_{name}_e.png')
def tex_slab():
    W,H=64,32; a=np.zeros((H,W,3),np.float32); a[:]=(62,68,80); a[:3]=(112,118,130); a[3:5]=(44,48,58)
    for u in range(0,W,16): a[5:,u]=(48,52,62)
    a[14:17,30:34]=(120,235,255); e=np.zeros_like(a); e[14:17,30:34]=(.3,.8,.95)
    Image.fromarray(a.astype(np.uint8)).save(f'{OUT}/t_slab.png'); Image.fromarray((e*255).astype(np.uint8)).save(f'{OUT}/t_slab_e.png')
def tex_door():
    W,H=32,74; a=np.zeros((H,W,3),np.float32); a[:]=(168,174,186); a[:, :2]=(96,102,116); a[:, -2:]=(96,102,116)
    a[:3]=(110,116,130); a[-4:]=(96,102,116); e=np.zeros_like(a)
    for k in range(6):
        r=30+k*3; a[r:r+2,4:28]=(226,180,48) if k%2==0 else (40,40,46)
    a[8:24,12:20]=(84,92,108); a[10:22,14:18]=(110,230,255); e[10:22,14:18]=(.3,.8,1)
    Image.fromarray(a.astype(np.uint8)).save(f'{OUT}/t_door.png'); Image.fromarray((e*255).astype(np.uint8)).save(f'{OUT}/t_door_e.png')
tex_floor(); tex_slab(); tex_door()
for n in WALLSTY: tex_wall(n)
# ------------------------------------------------------------------ escena
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=SAMPLES; sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'
sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; sc.cycles.max_bounces=4
wd=bpy.data.worlds.new('w'); wd.use_nodes=True; bg=wd.node_tree.nodes['Background']; bg.inputs[0].default_value=(.55,.6,.72,1); bg.inputs[1].default_value=.75; sc.world=wd
def light(kind,loc,energy,col=(1,1,1),size=.4,rot=None):
    l=bpy.data.lights.new(kind,kind); l.energy=energy; l.color=col
    if kind=='POINT': l.shadow_soft_size=size
    if kind=='SUN': l.angle=.2
    o=bpy.data.objects.new(kind,l); sc.collection.objects.link(o); o.location=loc
    if rot is not None: o.rotation_euler=rot
    return o
sun_dir=Vector((-.55,.35,-1)).normalized()            # luz de arriba-izquierda (desde +X, -Z del juego)
light('SUN',(0,0,30),2.6,(1,.97,.92),rot=sun_dir.to_track_quat('-Z','Y').to_euler())
W3=lambda X,Z,Y=0.0:(X,-Z,Y)                          # mundo del juego -> Blender
for (X,Z,Y,e,c) in [(-11.14,8.57,5.0,260,(.5,.9,1)),(-15,16.5,3.8,160,(.6,.9,1)),(-16,26,2.4,150,(.85,.9,1)),(-4.2,15.1,2.6,220,(.5,.9,1)),
                    (4.4,1.2,2.2,320,(1,.55,.25)),(7.5,8,2.4,140,(1,.85,.7)),(6.5,25.6,2.4,220,(.5,.85,1)),(17.6,14,2.4,180,(1,.8,.6)),
                    (18,26,2.6,200,(1,.95,.85)),(-2.8,37.5,2.4,260,(1,.25,.3)),(-5,23,2.6,120,(.8,.9,1)),(-3.5,8,4.2,80,(.8,.9,1))]:
    light('POINT',W3(X,Z,Y),e,c,.6)
def img(path,cs='sRGB'):
    im=bpy.data.images.load(path); im.colorspace_settings.name=cs; return im
def mat(name,albedo,emis,alpha=False,rough=.75,metal=0.0):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; N=nt.nodes; L=nt.links
    b=N['Principled BSDF']; t=N.new('ShaderNodeTexImage'); t.image=img(albedo); t.interpolation='Closest'
    L.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if alpha: L.new(t.outputs[1],b.inputs['Alpha'])
    if emis:
        te=N.new('ShaderNodeTexImage'); te.image=img(emis); te.interpolation='Closest'; L.new(te.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=6.0
    return m
def flat(name,col,em=None,es=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=.7
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=es
    return m
M_FLOOR=mat('floor',f'{OUT}/t_floor.png',f'{OUT}/t_floor_e.png',rough=.6); M_SLAB=mat('slab',f'{OUT}/t_slab.png',f'{OUT}/t_slab_e.png')
M_WALL={n:mat('w_'+n,f'{OUT}/t_wall_{n}.png',f'{OUT}/t_wall_{n}_e.png',alpha=True) for n in WALLSTY}
M_CAP=flat('cap',(.34,.36,.41)); M_RAIL=flat('rail',(.3,.33,.38)); M_RAILT=flat('railt',(.45,.48,.54)); M_GLOW=flat('glow',(.4,.9,1),(.4,.9,1),5)
M_FRAME=flat('frame',(.14,.16,.2)); M_DOOR=mat('door',f'{OUT}/t_door.png',f'{OUT}/t_door_e.png',rough=.5)
def mesh_obj(name,verts,faces,mats,fmat,uvs=None):
    me=bpy.data.meshes.new(name); me.from_pydata(verts,[],faces); me.update()
    for m in mats: me.materials.append(m)
    me.polygons.foreach_set('material_index',fmat)
    if uvs is not None:
        ul=me.uv_layers.new(); ul.data.foreach_set('uv',np.array(uvs,np.float32).ravel())
    ob=bpy.data.objects.new(name,me); sc.collection.objects.link(ob); return ob
# --- suelos: regiones por nivel/peldaño -> tapa triangulada (UV de mundo) + costados hasta la base de la losa
SLAB=.45
def contours(mask):
    cs,hi=cv2.findContours(mask.astype(np.uint8),cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE)
    out=[]
    if hi is None: return out
    for i,c in enumerate(cs):
        if hi[0][i][3]!=-1 or len(c)<4: continue
        loops=[cv2.approxPolyDP(c,.9,True)[:,0,:]]
        ch=hi[0][i][2]
        while ch!=-1:
            if len(cs[ch])>=4: loops.append(cv2.approxPolyDP(cs[ch],.9,True)[:,0,:])
            ch=hi[0][ch][0]
        out.append([[(G['x0']+(p[0]+.5)*G['c'],G['z0']+(p[1]+.5)*G['c']) for p in l] for l in loops if len(l)>=3])
    return out
floors=[]; hq=D['hf']; fl=D['floor']
hv=np.where(fl,np.round(hq/.175).astype(int),-99)
for hk in sorted(set(hv[fl].ravel().tolist())):
    m=ndi.binary_dilation(hv==hk,iterations=1)&(fl|ndi.binary_dilation(fl,iterations=1))
    Y=hk*.175
    for k,loops in enumerate(contours(m)):
        V=[];F=[];FM=[];UV=[]
        tri=tessellate_polygon([[Vector((x,z,0)) for x,z in l] for l in loops]); flatp=[p for l in loops for p in l]
        for (x,z) in flatp: V.append(W3(x,z,Y))
        for t_ in tri:
            F.append((t_[2],t_[1],t_[0])); FM.append(0)
            for vi in (t_[2],t_[1],t_[0]): x,z=flatp[vi]; UV.append(((x-WX0)/WM,1-(z-WZ0)/WM))
        for l in loops:
            n=len(l)
            for i in range(n):
                (x0,z0),(x1,z1)=l[i],l[(i+1)%n]; b=len(V); L=math.hypot(x1-x0,z1-z0)
                V+= [W3(x0,z0,Y),W3(x1,z1,Y),W3(x1,z1,-SLAB),W3(x0,z0,-SLAB)]; F.append((b,b+1,b+2,b+3)); FM.append(1)
                h=Y+SLAB; UV+=[(0,h/1.0),(L/2,h/1.0),(L/2,0),(0,0)]
        floors.append(mesh_obj(f'floor{hk}_{k}',V,F,[M_FLOOR,M_SLAB],FM,UV))
# --- muros, parapetos, barandillas, marcos de puerta: un objeto por módulo (id de sprite)
mods=[]
def box(name,a,b,n,y0,y1,th,matv,mcap,ext=0.0,uoff=None,e=(True,True)):
    a=np.array(a,float); b=np.array(b,float); n=np.array(n,float); t=(b-a)/max(np.linalg.norm(b-a),1e-6); a=a-t*ext*e[0]; b=b+t*ext*e[1]
    P=[a,b,b+n*th,a+n*th]; FM=[0,1,0,1]
    ar=sum(W3(*P[i])[0]*W3(*P[(i+1)%4])[1]-W3(*P[(i+1)%4])[0]*W3(*P[i])[1] for i in range(4))
    if ar<0: P=P[::-1]; FM=[0,1,0,1][::-1][1:]+[0,1,0,1][::-1][:1]          # antihorario visto desde arriba -> normales hacia fuera
    V=[W3(p[0],p[1],y0) for p in P]+[W3(p[0],p[1],y1) for p in P]
    F=[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)]+[(4,5,6,7)]; FM=FM+[1]; UV=[]
    ua=float(np.dot(a,t)) if uoff is None else uoff
    for f in F:
        for vi in f:
            p=P[vi%4]; yy=(y0 if vi<4 else y1)-y0; u=ua+float(np.dot(p-a,t)); UV.append((u/2.0,yy/3.0))
    return mesh_obj(name,V,F,[matv,mcap],FM,UV)
for i,w in enumerate(D['walls']):
    hgt=layout.WALL_H if w['k']=='wall' else .6
    ob=box(f'w{i}',w['a'],w['b'],w['n'],w['h'],w['h']+hgt,layout.WALL_T,M_WALL[w['st']],M_CAP,ext=layout.WALL_T/2,e=w['e'])
    mods.append(dict(ob=ob,kind=w['k'],a=w['a'],b=w['b'],h=w['h'],n=w['n']))
for i,r in enumerate(D['rails']):
    a=np.array(r['a']); b=np.array(r['b']); n=np.array(r['n']); a2=a-n*.08; b2=b-n*.08; parts=[]
    parts.append(box(f'rt{i}',a2,b2,n,r['h']+.92,r['h']+1.0,.07,M_RAILT,M_RAILT,ext=.03,e=r['e']))
    parts.append(box(f'rm{i}',a2,b2,n,r['h']+.48,r['h']+.53,.04,M_RAIL,M_RAIL))
    parts.append(box(f'rg{i}',a2,b2,n,r['h']+.88,r['h']+.9,.05,M_GLOW,M_GLOW))
    t=(b2-a2)/np.linalg.norm(b2-a2); parts.append(box(f'rp{i}',a2,a2+t*.07,n,r['h'],r['h']+.92,.07,M_RAIL,M_RAIL))
    for p in parts[1:]: p.parent=parts[0]
    mods.append(dict(ob=parts[0],parts=parts,kind='rail',a=r['a'],b=r['b'],h=r['h'],n=r['n']))
panels=[]
for i,d in enumerate(D['doors']):
    c=np.array(d['c']); t=np.array(d['t']); n=np.array(d['n']); w=d['w']; Y=d['h']; th=layout.WALL_T+.08; parts=[]
    sty=d['st'] if d['st'] in WALLSTY else 'hall'
    for s_ in (-1,1):                                             # jambas
        p0=c+t*s_*w/2; p1=c+t*s_*(w/2+.32)
        parts.append(box(f'dj{i}{s_}',p0-n*th/2,p1-n*th/2,n,Y,Y+layout.WALL_H,th,M_FRAME,M_CAP))
        parts.append(box(f'dl{i}{s_}',p0-n*(th/2+.01)+t*s_*.02,p0-n*(th/2+.01)+t*s_*.07,n,Y+.1,Y+2.25,th+.02,M_GLOW,M_GLOW))
        parts.append(box(f'dc{i}{s_}',p0-n*th/2,p0-n*th/2-t*s_*.22,n,Y+2.08,Y+2.3,th,M_FRAME,M_CAP))   # chaflán superior
    parts.append(box(f'dt{i}',c-t*(w/2+.32)-n*th/2,c+t*(w/2+.32)-n*th/2,n,Y+2.3,Y+layout.WALL_H,th,M_WALL[sty],M_CAP))
    parts.append(box(f'dg{i}',c-t*.25-n*(th/2+.01),c+t*.25-n*(th/2+.01),n,Y+2.36,Y+2.44,th+.02,M_GLOW,M_GLOW))
    for p in parts[1:]: p.parent=parts[0]
    mods.append(dict(ob=parts[0],parts=parts,kind='door',a=list(c-t*(w/2+.32)),b=list(c+t*(w/2+.32)),h=Y,n=list(n),door=i))
    hs=[]
    for s_ in (-1,1):                                             # hojas correderas (se mueven en render_doors)
        hs.append(box(f'dp{i}{s_}',c-n*.03,c+t*s_*w/2-n*.03,n,Y,Y+2.3,.06,M_DOOR,M_FRAME,uoff=0.0))
    panels.append(dict(c=c,t=t,w=w,obs=hs))
# --- mobiliario propio (misma huella de colisión que assets/pieces.json)
import furniture
for d in json.load(open(os.path.join(layout.ROOT,'assets/pieces.json'))):
    obs=furniture.build(d)
    mods.append(dict(ob=obs[0],parts=obs,kind='prop',a=[d['X'],d['Z']],b=[d['X'],d['Z']],h=d['h'],n=[0.0,0.0],name=d['n']))
# ------------------------------------------------------------------ cámara (misma proyección que el juego)
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cd=cam.data; cd.type='ORTHO'; cd.sensor_fit='HORIZONTAL'; cd.ortho_scale=(BOX[2]-BOX[0])/S; cd.clip_end=400
cx=(BOX[0]+BOX[2])/2; cy=(BOX[1]+BOX[3])/2; xm=(cx-OX)/(C*S); xp=(cy-OY)/(C*T*S); X=(xm+xp)/2; Z=(xp-xm)/2
tgt=Vector(W3(X,Z,0)); dd=120; cam.location=tgt+Vector((math.cos(EPS)*C*dd,-math.cos(EPS)*C*dd,math.sin(EPS)*dd))
cam.rotation_euler=(tgt-cam.location).to_track_quat('-Z','Y').to_euler()
sc.render.resolution_x=WR; sc.render.resolution_y=HR; sc.render.resolution_percentage=100
def render(path):
    sc.render.filepath=path; bpy.ops.render.render(write_still=True)
def objs(kind):
    out=[]
    for m in mods:
        if m['kind'] in kind: out+=m.get('parts',[m['ob']])
    return out
ALLW=objs(('wall','low','rail','door','prop')); PAN=[o for p in panels for o in p['obs']]
def setvis(cam_vis,hold=(),shadow_only=()):
    for o in sc.objects:
        if o.type!='MESH': continue
        o.is_holdout=o in hold; o.visible_camera=o in cam_vis or o in hold; o.visible_shadow=True
TIME={}
import time
t0=time.time(); setvis(floors,shadow_only=ALLW+PAN); render(f'{OUT}/floor.png'); TIME['floor']=time.time()-t0
# sin las hojas: van aparte (si no, la puerta cerrada se veria debajo de la abierta)
t0=time.time(); setvis(ALLW,hold=floors); render(f'{OUT}/walls.png'); TIME['walls']=time.time()-t0
# hojas de puerta: 8 fotogramas por puerta, recorte de la zona de la puerta
def to_px(x,z,y=0): return (OX+(x-z)*C*S, OY+(x+z)*C*T*S-y*CP*S)
doors_meta=[]
for i,p in enumerate(panels):
    d=D['doors'][i]; c=p['c']; t=p['t']; w=p['w']
    pts=[to_px(*(c+t*s_*(w/2+.4)),yy) for s_ in (-1,1) for yy in (d['h']-.1,d['h']+2.6)]
    xs=[q[0] for q in pts]; ys=[q[1] for q in pts]
    bx0=int((min(xs)-BOX[0]-12)//PIX*PIX); bx1=int((max(xs)-BOX[0]+12)//PIX*PIX+PIX); by0=int((min(ys)-BOX[1]-12)//PIX*PIX); by1=int((max(ys)-BOX[1]+12)//PIX*PIX+PIX)
    W_=BOX[2]-BOX[0]; H_=BOX[3]-BOX[1]
    sc.render.use_border=True; sc.render.use_crop_to_border=True
    sc.render.border_min_x=bx0/W_; sc.render.border_max_x=bx1/W_; sc.render.border_min_y=1-by1/H_; sc.render.border_max_y=1-by0/H_
    setvis(p['obs'],hold=floors+ALLW)
    base=[(o,o.location.copy()) for o in p['obs']]
    for f in range(8):
        k=f/7; k=k*k*(3-2*k)
        for s_,(o,l0) in zip((-1,1),base):
            dv=t*s_*k*(w/2-.04); o.location=l0+Vector(W3(dv[0],dv[1],0))
        render(f'{OUT}/door_{i}_{f}.png')
    for o,l0 in base: o.location=l0
    doors_meta.append(dict(box=[bx0,by0,bx1,by1]))
sc.render.use_border=False
# ids: Workbench plano, color de objeto = id (suelos negros: tapan)
sc.render.engine='BLENDER_WORKBENCH'; sh=sc.display.shading; sh.light='FLAT'; sh.color_type='OBJECT'; sc.display.render_aa='OFF'
sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
def idcol(i): return ((i%16)*16+8, ((i//16)%16)*16+8, (i//256)*16+8)
for o in sc.objects:
    if o.type=='MESH': o.is_holdout=False; o.visible_camera=True; o.color=(0,0,0,1)
for o in PAN: o.visible_camera=False
for i,m in enumerate(mods):
    c_=idcol(i+1)
    for o in m.get('parts',[m['ob']]): o.color=(*[(v/255)**2.2 for v in c_],1)
sc.render.resolution_x=WR//SS; sc.render.resolution_y=HR//SS
render(f'{OUT}/ids.png')
# máscara de animación: solo los materiales animables de los muebles (tipo*40 en rojo); el resto tapa en negro
PROPS={o for m in mods if m['kind']=='prop' for o in m['parts']}
for o in sc.objects:
    if o.type=='MESH':
        t_=furniture.FXT.get(o.active_material.name,0) if o in PROPS and o.active_material else 0; o.color=(((t_*40)/255)**2.2,0,0,1)
render(f'{OUT}/fx.png')
json.dump(dict(box=BOX,pix=PIX,ss=SS,time=TIME,holos=furniture.HOLOS,doors=[dict(D['doors'][i],**doors_meta[i]) for i in range(len(panels))],
               mods=[dict(kind=m['kind'],a=[float(v) for v in m['a']],b=[float(v) for v in m['b']],h=m['h'],n=[float(v) for v in m['n']],door=m.get('door',-1)) for m in mods]),
          open(f'{OUT}/scene.json','w'),indent=0)
print('OK',TIME)
