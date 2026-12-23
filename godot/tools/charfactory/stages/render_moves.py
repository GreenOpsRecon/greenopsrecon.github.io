"""Animaciones de combate (motion.py + moveset.py) -> pixel art en dos capas (cuerpo y arma) recortadas por fotograma.
uso: python render_moves.py CLASE OUTDIR [--clips a,b] [--skins x,y] [--dirs S,SE,..] [--sheet fichero.png] (hoja de contacto para revisar: cuerpo+arma)
Salida: OUTDIR/<clase>/<clip>.<capa>.npz (fotogramas recortados) y OUTDIR/<clase>/<clip>.json (tiempos, golpes, avance y trayectoria de la hoja). pack_moves.py lo convierte en atlas."""
import bpy, sys, os, json, math
import numpy as np
from PIL import Image, ImageDraw
from mathutils import Vector, Matrix
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); ROOT=os.path.abspath(H+'/../../..')
import motion as M, moveset as MS, weapons as WP, pixel as PX
a=sys.argv[1:]; CLS,OUT=a[0],a[1]; VID=''
def opt(k,d=''): return a[a.index(k)+1] if k in a else d
if '_' in CLS:   # variante: coreografía propia (moves_var.py) con el modelo de su aspecto
    import moves_var as MV; VID=CLS; CLS=MV.VAR[VID]['cls']; MS.CLIPS[CLS]=MV.VAR[VID]['clips']; MS.BASE[CLS]=MV.VAR[VID]['G']
bpy.ops.wm.open_mainfile(filepath=ROOT+'/characters_src/Eclipse/Rig/rigged.blend')
sc=bpy.context.scene; ARM=bpy.data.objects['Rig']; B=M.Body(ARM); FL=B.floor
sc.render.engine='BLENDER_WORKBENCH'; sc.render.film_transparent=True; sc.render.threads_mode='FIXED'; sc.render.threads=1
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.image_settings.compression=0
sh=sc.display.shading; sh.light='STUDIO'; sh.studio_light='studio.sl'; sh.color_type='TEXTURE'; sh.show_cavity=True; sh.cavity_type='BOTH'; sh.cavity_ridge_factor=.8; sh.cavity_valley_factor=1.2
sh.show_specular_highlight=False; sh.show_shadows=False; sh.show_object_outline=False; sc.display.render_aa='FXAA'; sc.view_settings.view_transform='Standard'
PPM=224/3.4; N=560; SS=2; ORTHO=N/PPM; EL=math.radians(30); CZ=.5      # mismos px por metro que las hojas genéricas; lienzo lógico de 560 px (8,5 m)
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=ORTHO; cam.data.clip_end=60
cam.location=(0,-math.cos(EL)*20,CZ+math.sin(EL)*20); cam.rotation_euler=(math.pi/2-EL,0,0); DEC=26000   # triángulos del cuerpo: a 130 px de alto no se distingue del original y acelera el render
def proj(p): return (N/2+p.x*PPM, N/2-((p.z-CZ)*math.cos(EL)+p.y*math.sin(EL))*PPM)
PIV=proj(Vector((0,0,FL))); YAW={'S':0,'SE':45,'E':90,'NE':135,'N':180,'NW':225,'W':270,'SW':315}
pal=np.array(json.load(open(ROOT+'/assets/characters/Eclipse/Metadata/palette_var.json'))['colors'],np.uint8)
g=np.arange(0,256,4)+2; q=np.stack(np.meshgrid(g,g,g,indexing='ij'),-1).reshape(-1,3).astype(np.int32)
LUT=np.concatenate([((c[:,None]-pal[None].astype(np.int32))**2).sum(2).argmin(1) for c in np.array_split(q,64)]).astype(np.uint8).reshape(64,64,64)
def pixelate(im):
    """igual que pixel.py (reducción por área, gradación, paleta global, contorno de 1 px) pero vectorizado y en memoria"""
    x=im.astype(np.float32); al=x[...,3:]/255; pm=x[...,:3]*al; h,w=al.shape[0]//SS,al.shape[1]//SS
    pm=pm.reshape(h,SS,w,SS,3).mean((1,3)); al=al.reshape(h,SS,w,SS,1).mean((1,3)); rgb=PX.grade(np.clip(np.where(al>1e-3,pm/np.maximum(al,1e-3),0),0,255).astype(np.uint8)); m=al[...,0]>.5
    c=pal[LUT[rgb[...,0]>>2,rgb[...,1]>>2,rgb[...,2]>>2]]; o=np.zeros((h,w,4),np.uint8); o[m,:3]=c[m]; o[m,3]=255
    P=np.pad(m,1); C=np.pad(c.astype(np.float32)*m[...,None],((1,1),(1,1),(0,0))); n=P[:-2,1:-1].astype(int)+P[2:,1:-1]+P[1:-1,:-2]+P[1:-1,2:]; s=C[:-2,1:-1]+C[2:,1:-1]+C[1:-1,:-2]+C[1:-1,2:]; r=~m&(n>0)
    o[r,:3]=np.clip(s[r]/n[r][:,None]*.30+np.array([6,6,14]),0,255); o[r,3]=255; return o
# --- armas: una malla por aspecto y mano; se colocan con matriz propia (no cuelgan del hueso) ---
SK=[WP.RECOLOR[VID][0] if VID in WP.RECOLOR else VID] if VID else opt('--skins').split(',') if opt('--skins') else [CLS]+[k for k,v in WP.DESIGN.items() if v[0]==CLS]
MK={'sword':WP.sword,'pistol':WP.pistol,'scythe':WP.scythe,'spear':WP.spear,'whip':WP.whip_handle,'dagger':WP.dagger}
SCALE={'sword':1.22,'dagger':1.45,'scythe':1.12,'spear':1.0,'pistol':1.12,'whip':1.15}; GRIP={'scythe':.42,'spear':.45}
TIP={'sword':((0,1.2,0),(0,.42,0)),'dagger':((0,.75,0),(0,.2,0)),'scythe':((.80,.55,0),(.12,.68,0)),'spear':((0,1.2,0),(0,.62,0)),'pistol':((0,.46,.03),(0,.2,.03)),'whip':((0,.3,0),(0,0,0))}[CLS]
TWO=CLS in ('dagger','pistol'); W={}; CORD={}
for sk in SK:
    f=WP.DESIGN[sk][1] if sk in WP.DESIGN else MK[CLS]; W[sk]=[]
    for sd in ('R','L') if TWO else ('R',):
        o=f(); WP._scale(o,SCALE[CLS])
        if CLS in GRIP: o.data.transform(Matrix.Translation((0,-GRIP[CLS]*SCALE[CLS],0)))
        W[sk].append((sd,o))
    if CLS=='whip': CORD[sk]=WP.WhipCord(ARM,cols=WP.CORD.get(sk,('cyan','white')))
# --- una sola imagen por fotograma: cada celda es una instancia girada (8 direcciones x [cuerpo, cuerpo+arma...]); la luz es de cámara, así que girar el objeto equivale a girar la vista
def coll(name,objs):
    c=bpy.data.collections.new(name)
    for o in objs:
        for k in list(o.users_collection): k.objects.unlink(o)
        o.parent=None if o.name!=BODY.name else o.parent; c.objects.link(o)
    return c
BODY=bpy.data.objects['Body']; md=BODY.modifiers.new('dec','DECIMATE'); md.ratio=min(1,DEC/len(BODY.data.polygons)); bpy.context.view_layer.objects.active=BODY; BODY.modifiers.move(len(BODY.modifiers)-1,0); bpy.ops.object.modifier_apply(modifier='dec')
CB=coll('cB',[BODY]); CW={sk:coll('cW_'+sk,[o for _,o in W[sk]]+([CORD[sk].o] if sk in CORD else [])) for sk in SK}; POOL=[]
def inst(i,c,mw):
    while len(POOL)<=i: e=bpy.data.objects.new(f'i{len(POOL)}',None); e.instance_type='COLLECTION'; sc.collection.objects.link(e); POOL.append(e)
    e=POOL[i]; e.instance_collection=c; e.hide_render=False; e.matrix_world=mw
TMP=f'/dev/shm/mv_{os.getpid()}.png'; UC=Vector((0,math.sin(EL),math.cos(EL)))
def shots(cells):
    """cells = [(dirección, aspecto|None, caja)] -> imágenes pixeladas de cada caja"""
    rows={}; [rows.setdefault(c[1],[]).append(k) for k,c in enumerate(cells)]; pos={}; y=0; RX=0
    for r in rows.values():
        x=0; hh=0
        for k in r: b=cells[k][2]; pos[k]=(x,y); x+=b[2]-b[0]+2; hh=max(hh,b[3]-b[1])
        y+=hh+2; RX=max(RX,x)
    RX+=RX%2; RY=y+y%2; n=0
    for k,(d,sk,b) in enumerate(cells):
        sx=(pos[k][0]-b[0]+N/2-RX/2)/PPM; sy=-(pos[k][1]-b[1]+N/2-RY/2)/PPM; m=Matrix.Translation(Vector((sx,0,0))+UC*sy)@Matrix.Rotation(math.radians(YAW[d]),4,'Z')
        inst(n,CB,m); n+=1
        if sk: inst(n,CW[sk],m); n+=1
    for e in POOL[n:]: e.hide_render=True; e.instance_collection=None
    sc.render.resolution_x=RX*SS; sc.render.resolution_y=RY*SS; cam.data.ortho_scale=max(RX,RY)/PPM; sc.render.filepath=TMP; bpy.ops.render.render(write_still=True)
    im=np.asarray(Image.open(TMP).convert('RGBA')); return [pixelate(im[pos[k][1]*SS:(pos[k][1]+c[2][3]-c[2][1])*SS,pos[k][0]*SS:(pos[k][0]+c[2][2]-c[2][0])*SS]) for k,c in enumerate(cells)]
def trim(o,x0,y0):
    ys,xs=np.nonzero(o[...,3])
    if not len(xs): return (0,0,np.zeros((1,1,4),np.uint8))
    a0,a1,b0,b1=ys.min(),ys.max()+1,xs.min(),xs.max()+1; return (x0+int(b0),y0+int(a0),o[a0:a1,b0:b1])
CL=MS.CLIPS[CLS]; names=[n for n in opt('--clips').split(',') if n in CL] if opt('--clips') else list(CL); DIRS=opt('--dirs').split(',') if opt('--dirs') else list(YAW); od=f'{OUT}/{VID or CLS}'; os.makedirs(od,exist_ok=True); SHEET=[]
for nm in names:
    c=CL[nm]; loop=c.get('loop',False); tr=M.Track(c['keys'],MS.BASE[CLS],loop); hits=c.get('hits',[]); ln=.6 if CLS=='dagger' else 1.0
    eR,sp,WR=M.edges(tr,B,loop,ln=ln); eL,sp2,WL=M.edges(tr,B,loop,ln=ln,side='L') if TWO else (eR,sp,WR); spd=[max(x,y) for x,y in zip(sp,sp2)]
    if CLS=='pistol': spd=[x*1.6 for x in spd]
    T=M.sample_times(tr,spd,loop,hits,fast=1/24 if VID else 1/30,slow=1/c.get('fps',14 if loop else 10 if VID else 12),cancel=c.get('cancel',9))
    def weap(sd,w,e,t):
        p,d=w[sd]
        if CLS=='pistol': z=w['bm']@Vector((0,0,1)); z=z-d*z.dot(d); z=z.normalized() if z.length>.1 else e; R=Matrix((d.cross(z),d,z)).transposed()
        else: R=Matrix((e,d,e.cross(d))).transposed()
        i=min(len(spd)-1,int(t*120)); st=1+.16*min(1,max(0,(spd[i]-9)/14)) if CLS in ('sword','dagger','spear') else 1   # estirado de velocidad (smear)
        return Matrix.Translation(p)@R.to_4x4()@Matrix.Diagonal((1,st,1,1))
    # trayectoria de la hoja a 60 fps (metros, relativa al suelo bajo el personaje): [punta r,f,u, base r,f,u] + mano izquierda si lleva arma
    trail=[]; nT=int(tr.dur*60)+1
    if CLS=='whip':
        # cuerda: cada tramo repite la dirección del mango con retraso (la onda viaja hasta la punta en ~0,1 s) y cuelga cuando va despacio
        HN=16; hd={}
        def handle(t):
            q=int(round(t*240)); 
            if q not in hd: u=(q/240)%tr.dur if loop else max(0,q/240); D,X,w=B.solve(tr.pose(u,loop)); hd[q]=w['R'][1].copy()
            return hd[q]
        def cord(t):
            P=tr.pose(t,loop); D,X,w=B.solve(P); x=weap('R',w,eR(t),t)@Vector((0,.3,0)); out=[x]; L=P['wl']; sg=L/(HN-1)
            for i in range(1,HN):
                s=i/(HN-1); lag=.11*s**1.15; d=handle(t-lag); v=(d-handle(t-lag-.02)).length/.02; dr=1-min(1,v/4)
                d=d+Vector((0,0,-1))*(1.5*s*dr+.12*s); x=x+d.normalized()*sg; x.z=max(x.z,FL+.03); out.append(x)
            return out
        for k in range(nT): cp=cord(k/60); a_,b_=cp[-1],cp[9]; trail.append([-a_.x,-a_.y,a_.z-FL,-b_.x,-b_.y,b_.z-FL])
    else:
        for k in range(nT):
            t=k/60; P=tr.pose(t,loop); D,X,w=B.solve(P); row=[]
            for sd,e in ((('R',eR),('L',eL)) if TWO else (('R',eR),)):
                mw=weap(sd,w,e(t),t)
                for q_ in TIP: v=mw@Vector(q_); row+=[-v.x,-v.y,v.z-FL]
            trail.append(row)
    layers={k:[] for k in ['body']+SK}
    for t in T:
        P=tr.pose(t,loop); D,X,w=B.solve(P); ARM.matrix_world=Matrix.Identity(4); B.apply(D,X,P); hide=P['hide']>.5
        pts=[X[k] for k in X]+[X['head']+D['head']@Vector((0,0,.42))]+[X['foot_'+s]+D['foot_'+s]@Vector((0,-.16,-.03)) for s in 'LR']+[X['hand_'+s]+D['hand_'+s]@(B.t['hand_'+s]-B.h['hand_'+s]) for s in 'LR']
        WM={o.name:weap(sd,w,(eR if sd=='R' else eL)(t),t) for sk in SK for sd,o in W[sk]}; wp=[]
        if not hide:
            wp=[WM[o.name]@Vector(v) for sk in SK for sd,o in W[sk] for v in o.bound_box]
            if CLS=='whip': cp=cord(t); wp+=cp
        for c_ in CORD.values() if not hide else (): c_.x=[Vector(v) for v in cp]; c_._mesh()
        for sk in SK:
            for sd,o in W[sk]: o.matrix_world=WM[o.name]
        def box(ps,pad,Rz):
            q=[proj(Rz@v) for v in ps]; return max(0,int(min(v[0] for v in q)-pad)),max(0,int(min(v[1] for v in q)-pad)),min(N,int(max(v[0] for v in q)+pad)+1),min(N,int(max(v[1] for v in q)+pad)+1)
        cells=[]
        for d in DIRS: cells.append((d,None,box(pts,14,Matrix.Rotation(math.radians(YAW[d]),3,'Z'))))
        if not hide:
            for sk in SK:
                for d in DIRS: cells.append((d,sk,box(pts+wp,14,Matrix.Rotation(math.radians(YAW[d]),3,'Z'))))
        im=shots(cells); nd=len(DIRS)
        for i in range(nd): layers['body'].append(trim(im[i],*cells[i][2][:2]))
        for a_,sk in enumerate(SK):
            for i in range(nd):
                if hide: layers[sk].append((0,0,np.zeros((1,1,4),np.uint8))); continue
                b0=cells[i][2]; b1=cells[nd*(a_+1)+i][2]; bd=im[i]; fu=im[nd*(a_+1)+i]; ref=np.zeros_like(fu); ox,oy=b0[0]-b1[0],b0[1]-b1[1]; hh,ww=bd.shape[:2]; ref[oy:oy+hh,ox:ox+ww]=bd
                wl=fu.copy(); wl[~((np.abs(fu.astype(int)-ref.astype(int)).sum(2)>0)&(fu[...,3]>0))]=0; layers[sk].append(trim(wl,b1[0],b1[1]))
    info=dict(d=round(tr.dur,4),loop=loop,t=[round(x,4) for x in T],hits=hits,cancel=c.get('cancel',0),mv=[round(tr.pose(k/30)['mv'],3) for k in range(int(tr.dur*30)+2)],trail=[[round(x,3) for x in r] for r in trail],speed=[round(spd[min(len(spd)-1,2*k)],1) for k in range(len(trail))],marks=c.get('marks',{}),pivot=[round(v,2) for v in PIV],ppm=PPM,canvas=N)
    if opt('--sheet'): SHEET.append((nm,T,layers))
    else:
        json.dump(info,open(f'{od}/{nm}.json','w'))
        for k,v in layers.items(): np.savez_compressed(f'{od}/{nm}.{k}.npz',r=np.array([(x,y,i.shape[1],i.shape[0]) for x,y,i in v]),**{f'f{j}':i for j,(x,y,i) in enumerate(v)})
    print('CLIP',CLS,nm,len(T),'fr',round(tr.dur,2),'s max',round(max(spd),1),'m/s',flush=True)
if SHEET:   # hoja de contacto: una fila por clip y dirección, alineada al pivote
    C=[int(v) for v in opt('--crop','105,165,105,50').split(',')]; cw,ch=C[0]+C[2],C[1]+C[3]; cols=min(int(opt('--cols','12')),max(len(T) for _,T,_ in SHEET)); rows=sum(-(-len(T)//cols) for _,T,_ in SHEET)*len(DIRS)
    out=Image.new('RGBA',(cols*cw,rows*ch),(58,62,74,255)); r=0; dr=ImageDraw.Draw(out)
    for nm,T,L in SHEET:
        for di,d in enumerate(DIRS):
            for i,t in enumerate(T):
                fx,fy=(i%cols)*cw,(r+i//cols)*ch; cell=Image.new('RGBA',(cw,ch),(58,62,74,255) if i%2 else (70,74,90,255))
                for k in ('body',SK[0]): x,y,im=L[k][i*len(DIRS)+di]; im=Image.fromarray(im); cell.paste(im,(int(x-PIV[0]+C[0]),int(y-PIV[1]+C[1])),im)
                out.paste(cell,(fx,fy)); dr.text((fx+4,fy+3),f'{nm} {t:.2f}',fill=(255,255,255))
                if any(abs(t-h)<.02 for h in CL[nm].get('hits',[])): dr.rectangle((fx+1,fy+1,fx+cw-2,fy+ch-2),outline=(255,120,60))
            r+=-(-len(T)//cols)
    out.convert('RGB').save(opt('--sheet'))
if os.path.exists(TMP): os.remove(TMP)
