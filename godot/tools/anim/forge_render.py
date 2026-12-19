# Renderiza forja / cinta / brazo (FBX 3D) como hojas de sprites animadas con la MISMA proyeccion iso del mapa.
# bpy (Blender como modulo, Cycles CPU).  Uso: python forge_render.py -- <carpeta_modelos> <salida> [frames_brazo]
# Salida: <salida>/<nombre>_<i>.png (RGBA, ya pixelado x3) + anim.json
import bpy, sys, math, json, os, numpy as np
from mathutils import Vector, Matrix
from PIL import Image, ImageFilter
argv=sys.argv[sys.argv.index('--')+1:]; MD,OUT=argv[0],argv[1]; NF_ARM=int(argv[2]) if len(argv)>2 else 48
os.makedirs(OUT,exist_ok=True)
S=52.0; T=0.5106; EPS=math.asin(T); PIX=3            # px/m del mapa real; tamano de "pixel de arte"
C=2**-.5; CP=(1-T*T)**.5
# colocacion (X,Z de juego, escala, giro Z en grados, ancho x alto de la ventana en px reales)
PL={'furnace':dict(X=4.4,Z=1.2,s=2.4,yaw=0),'conveyor_belt':dict(X=4.4,Z=4.3,s=1.9,yaw=90),'robot_arm':dict(X=2.4,Z=4.3,s=2.0,yaw=180)}
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.device='CPU'
    sc.view_settings.view_transform='Standard'; sc.render.film_transparent=True
    w=bpy.data.worlds.new('w'); w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.75,.8,.9,1); w.node_tree.nodes['Background'].inputs[1].default_value=.55; sc.world=w
    sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); sun.data.energy=2.4; sun.data.angle=.15
    sun.rotation_euler=(math.radians(28),0,math.radians(-120)); sc.collection.objects.link(sun)
    return sc
def load(name):
    before=set(bpy.context.scene.objects)
    bpy.ops.import_scene.fbx(filepath=f'{MD}/{name}/{name}.fbx')
    ob=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in before][0]
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=ob; ob.select_set(True)
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    # color estable: sin metal (el reflejo del entorno cambiaba el tono del brazo segun la pose) y brillo bajo
    for mt in ob.data.materials:
        for nd in mt.node_tree.nodes:
            if nd.type=='BSDF_PRINCIPLED':
                for l in list(nd.inputs['Metallic'].links): mt.node_tree.links.remove(l)
                nd.inputs['Metallic'].default_value=0.0; nd.inputs['Roughness'].default_value=.85
                for l in list(nd.inputs['Roughness'].links): mt.node_tree.links.remove(l)
                nd.inputs['Roughness'].default_value=.85
    return ob
def place(ob,p):
    me=ob.data; n=len(me.vertices); co=np.empty(n*3,np.float32); me.vertices.foreach_get('co',co); co=co.reshape(-1,3)
    zmin=co[:,2].min(); co[:,2]-=zmin; co[:,:2]-= (co[:,:2].max(0)+co[:,:2].min(0))/2 if p.get('center',1) else 0
    a=math.radians(p['yaw']); R=np.array([[math.cos(a),-math.sin(a)],[math.sin(a),math.cos(a)]])
    co[:,:2]=co[:,:2]@R.T; co*=p['s']; co[:,0]+=p['X']; co[:,1]+=-p['Z']
    me.vertices.foreach_set('co',co.ravel()); me.update(); return co.copy()
def camera(sc,X,Z,wpx,hpx):
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
    cd=cam.data; cd.type='ORTHO'; cd.sensor_fit='HORIZONTAL'; cd.ortho_scale=wpx/S; cd.clip_end=200
    tgt=Vector((X,-Z,0)); d=40; cam.location=tgt+Vector((math.cos(EPS)*C*d,-math.cos(EPS)*C*d,math.sin(EPS)*d))
    cam.rotation_euler=(tgt-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.resolution_x=wpx; sc.render.resolution_y=hpx; sc.render.resolution_percentage=100
def shadow_plane(sc,X,Z,r=6):
    bpy.ops.mesh.primitive_plane_add(size=2*r,location=(X,-Z,0)); pl=bpy.context.object; pl.is_shadow_catcher=True
def render(path):
    bpy.context.scene.render.filepath=path; bpy.ops.render.render(write_still=True); return Image.open(path).convert('RGBA')
def mat_of(ob): return ob.data.materials[0]
def image_node(mat):
    for n in mat.node_tree.nodes:
        if n.type=='TEX_IMAGE': return n
def rodrigues(ax,ang):  # rotacion alrededor del eje Y del modelo (plano XZ del brazo)
    c,s=math.cos(ang),math.sin(ang); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
# ---------------------------------------------------------------- brazo
J1=np.array([.07,-.40]); J2=np.array([.42,.33]); J3=np.array([-.18,.95]); W=np.array([-.42,.58]); TP=np.array([-.60,.42])
def seg_d(P,A,B):
    AB=B-A; t=np.clip(((P-A)@AB)/(AB@AB),0,1); return np.linalg.norm(P-(A+t[:,None]*AB),axis=1)
def arm_groups(xz):
    """distancia ponderada a cada grupo: 0 base, 1 torreta, 2 brazo inferior, 3 brazo superior, 4 antebrazo, 5 pinza"""
    base=np.where(xz[:,1]<-.55,-1.0,9.0)
    d=[base,
       seg_d(xz,np.array([.07,-.55]),J1)-.20,
       np.minimum(seg_d(xz,J1,J2)-.07,np.linalg.norm(xz-J2,axis=1)-.17),
       np.minimum(seg_d(xz,J2,J3)-.07,np.linalg.norm(xz-J3,axis=1)-.15),
       seg_d(xz,J3,W)-.07,
       seg_d(xz,W,TP)-.10]
    return np.stack(d,1)
def _rot(v,b): c,s_=math.cos(b),math.sin(b); return np.array([c*v[0]+s_*v[1],-s_*v[0]+c*v[1]])
def _al(v): return math.atan2(v[1],v[0])
L1=np.linalg.norm(J2-J1); L2=np.linalg.norm(J3-J2); VT=TP-J3
# estaciones de soldadura a lo largo de la cinta: (t, dz_en_cinta_m, altura_punta_sobre_cinta_m, destello)
KEYS=[(0,-1.2,1.1),(.10,-1.2,.9),(.18,-1.2,.0),(.22,-1.2,.0),(.70,1.2,.0),(.76,1.2,.0),(.82,1.2,.9),(.92,0,1.1),(1.0,-1.2,1.1)]
def _lerp_keys(t):
    for i in range(len(KEYS)-1):
        t0,t1=KEYS[i][0],KEYS[i+1][0]
        if t0<=t<=t1:
            f=(t-t0)/(t1-t0); f=f*f*(3-2*f); return [KEYS[i][j]+(KEYS[i+1][j]-KEYS[i][j])*f for j in (1,2)]
    return [KEYS[-1][1],KEYS[-1][2]]
BELT_DX=2.0; BELT_TOP=.9   # m: distancia horizontal base->eje de la cinta y altura de su cara superior
def arm_pose(t,s=1.9):
    dz,h=_lerp_keys(t); weld=1 if h<.2 else 0
    yaw=math.atan2(dz,BELT_DX); r=BELT_DX/math.cos(yaw)
    tip=np.array([J1[0]-r/s, (BELT_TOP+h)/s-.998])       # punta objetivo (plano del brazo, coords del modelo)
    b3=-(math.radians(-100)-_al(VT)); J3n=tip-_rot(VT,b3)
    u=J3n-J1; d=np.linalg.norm(u); d=min(d,L1+L2-.02); u=u/np.linalg.norm(u)
    al=(L1*L1-L2*L2+d*d)/(2*d); hh=math.sqrt(max(L1*L1-al*al,1e-6)); perp=np.array([u[1],-u[0]])
    if perp[0]<0: perp=-perp
    J2n=J1+u*al+perp*hh; J3n=J1+u*d
    be1=-(_al(J2n-J1)-_al(J2-J1)); be2=-(_al(J3n-J2n)-_al(J3-J2))
    a1=be1; a2=be2-be1; a3=b3-be2
    fl=weld*(0.75+0.25*math.sin(t*2*math.pi*37))
    return -yaw,a1,a2,a3,0.0,fl
def get_co(me):
    n=len(me.vertices); co=np.empty(n*3,np.float32); me.vertices.foreach_get('co',co); return co.reshape(-1,3).copy()
def setup_arm():
    ob=load('robot_arm'); me=ob.data; L=get_co(me)
    xz=L[:,[0,2]]; D=arm_groups(xz); sg=.035
    w=np.exp(-(D-D.min(1,keepdims=True))/sg); w/=w.sum(1,keepdims=True)
    return ob,L,w
def pose_arm(ob,L,w,t,P):
    yaw,a1,a2,a3,a4,fl=arm_pose(t,P['s'])
    # cadena: (pivote, angulo) acumulada por grupo
    piv=[None,None,np.array([J1[0],0,J1[1]]),np.array([J2[0],0,J2[1]]),np.array([J3[0],0,J3[1]]),np.array([W[0],0,W[1]])]
    ang=[0,0,a1,a2,a3,a4]
    outs=[]
    for g in range(6):
        # transformacion acumulada del grupo g: rotaciones de la cadena hasta g (en plano XZ)
        P_=L.copy()
        for k in range(g,1,-1):          # aplica del grupo mas profundo al mas cercano a la base
            R=rodrigues(0,ang[k]); P_=(P_-piv[k])@R.T+piv[k]
        outs.append(P_)
    # torreta/giro: todo lo que no es base gira (yaw) alrededor del eje vertical x=.07,y=0
    pos=np.zeros_like(L)
    for g in range(6): pos+=w[:,g:g+1]*outs[g]
    c,s_=math.cos(yaw),math.sin(yaw); R=np.array([[c,-s_,0],[s_,c,0],[0,0,1]]); piv0=np.array([.07,0,0])
    mv=1-w[:,0:1]; pos=pos*(1-mv)+mv*((pos-piv0)@R.T+piv0)
    # a coordenadas de mundo
    p=P; a=math.radians(p['yaw']); Rz=np.array([[math.cos(a),-math.sin(a)],[math.sin(a),math.cos(a)]])
    q=pos.copy(); q[:,2]-=L[:,2].min(); q[:,:2]-=np.array([.07,0]); q[:,:2]=q[:,:2]@Rz.T; q*=p['s']; q[:,0]+=p['X']; q[:,1]+=-p['Z']
    ob.data.vertices.foreach_set('co',q.ravel()); ob.data.update()
    # posicion de la punta (mundo) para chispas
    tip=np.array([TP[0],0,TP[1]]); 
    for k in range(5,1,-1): R2=rodrigues(0,ang[k]); tip=(tip-piv[k])@R2.T+piv[k]
    tip=(tip-piv0)@R.T+piv0; tip[2]-=L[:,2].min(); tip[:2]-=np.array([.07,0]); tip[:2]=Rz@tip[:2]; tip*=p['s']; tip[0]+=p['X']; tip[1]+=-p['Z']
    return tip,fl
# ---------------------------------------------------------------- cinta
def belt_setup(P):
    ob=load('conveyor_belt'); me=ob.data; uv=me.uv_layers.active
    n=len(me.loops); u=np.empty(n*2,np.float32); uv.data.foreach_get('uv',u); u=u.reshape(-1,2).copy()
    co=get_co(me); top=[]
    for p in me.polygons:
        if p.normal.z>.9 and p.center.z>.19 and abs(p.center.y)<.27: top.append(p.index)
    lp=np.concatenate([np.array(list(me.polygons[i].loop_indices)) for i in top])
    vi=np.empty(n,np.int32); me.loops.foreach_get('vertex_index',vi)
    return ob,u,lp,co[vi[lp]]
def belt_frame(ob,u,lp,pos,k,nf,P):
    # mapeado plano de la cara superior sobre la isla de listones; el desplazamiento va envuelto (periodico)
    U0,U1,V0,V1=.103,.200,.457,.793; pitch=(V1-V0)/10
    x=pos[:,0]; y=pos[:,1]; xn=(x-x.min())/(x.max()-x.min()); yn=(y-y.min())/(y.max()-y.min())
    v=V0+np.mod(xn*(V1-V0)+k/nf*pitch,(V1-V0)); uu=U0+yn*(U1-U0)
    u2=u.copy(); u2[lp,0]=uu; u2[lp,1]=v
    ob.data.uv_layers.active.data.foreach_set('uv',u2.ravel())
# ---------------------------------------------------------------- horno: llama
def furnace_setup():
    ob=load('furnace'); mat=mat_of(ob); nt=mat.node_tree; nodes=nt.nodes; L=nt.links
    bsdf=[n for n in nodes if n.type=='BSDF_PRINCIPLED'][0]; img=image_node(mat)
    # mascara de fuego = naranja muy saturado y brillante en el albedo
    sep=nodes.new('ShaderNodeSeparateColor'); L.new(img.outputs[0],sep.inputs[0])
    m1=nodes.new('ShaderNodeMath'); m1.operation='SUBTRACT'; L.new(sep.outputs[0],m1.inputs[0]); L.new(sep.outputs[2],m1.inputs[1])
    m2=nodes.new('ShaderNodeMapRange'); m2.inputs[1].default_value=.55; m2.inputs[2].default_value=.8; L.new(m1.outputs[0],m2.inputs[0])
    m3=nodes.new('ShaderNodeMath'); m3.operation='MULTIPLY'; L.new(m2.outputs[0],m3.inputs[0]); L.new(sep.outputs[1],m3.inputs[1])
    # ruido animado -> intensidad y desplazamiento del color
    tc=nodes.new('ShaderNodeTexCoord'); nz=nodes.new('ShaderNodeTexNoise'); nz.noise_dimensions='4D'; nz.inputs['Scale'].default_value=28; nz.inputs['Detail'].default_value=3
    L.new(tc.outputs['UV'],nz.inputs['Vector'])
    mx=nodes.new('ShaderNodeMath'); mx.operation='MULTIPLY'; mx.inputs[1].default_value=5.5; L.new(nz.outputs['Fac'],mx.inputs[0])
    em=nodes.new('ShaderNodeMath'); em.operation='MULTIPLY'; L.new(m3.outputs[0],em.inputs[0]); L.new(mx.outputs[0],em.inputs[1])
    # color de llama: del albedo hacia amarillo claro segun ruido
    mix=nodes.new('ShaderNodeMix'); mix.data_type='RGBA'; L.new(nz.outputs['Fac'],mix.inputs[0]); L.new(img.outputs[0],mix.inputs[6]); mix.inputs[7].default_value=(1,.85,.25,1)
    L.new(mix.outputs[2],bsdf.inputs['Emission Color']); L.new(em.outputs[0],bsdf.inputs['Emission Strength'])
    return ob,nz,bsdf
# ---------------------------------------------------------------- post (pixel art)
def pixelate(frames,palette_n=28):
    """frames: lista de RGBA completos. recorte comun, reduccion x PIX, outline, paleta comun, reescala x PIX"""
    al=np.max([np.asarray(f)[...,3] for f in frames],0); ys,xs=np.nonzero(al>8)
    x0,x1,y0,y1=xs.min()-6,xs.max()+7,ys.min()-6,ys.max()+7
    x0-=x0%PIX; y0-=y0%PIX; x1+=(-(x1-x0))%PIX; y1+=(-(y1-y0))%PIX
    box=(x0,y0,x1,y1); small=[]
    for f in frames:
        c=f.crop(box); w,h=c.size; a=np.asarray(c).astype(np.float32); pm=a[...,:3]*a[...,3:4]/255
        pm=pm.reshape(h//PIX,PIX,w//PIX,PIX,3).mean((1,3)); aa=a[...,3].reshape(h//PIX,PIX,w//PIX,PIX).mean((1,3))
        rgb=np.where(aa[...,None]>1,pm/np.maximum(aa[...,None]/255,1e-3),0).clip(0,255)
        dark=rgb.mean(2)<45; solid=(aa>=245)|((aa>=140)&~dark); shadow=(~solid)&(aa>20)&dark
        out=np.zeros(rgb.shape[:2]+(4,),np.uint8); out[...,:3]=rgb.astype(np.uint8); out[solid,3]=255; out[shadow]=(0,0,0,0); 
        out[shadow,3]=70
        small.append(out)
    # outline oscuro de 1 px alrededor de la silueta solida
    for o in small:
        s=o[...,3]==255; d=np.zeros_like(s)
        for dy,dx in((1,0),(-1,0),(0,1),(0,-1)): d|=np.roll(np.roll(s,dy,0),dx,1)
        edge=s&~(np.roll(s,1,0)&np.roll(s,-1,0)&np.roll(s,1,1)&np.roll(s,-1,1))
        o[edge,:3]=(o[edge,:3]*.35).astype(np.uint8)
    # paleta comun
    cat=np.concatenate([o[o[...,3]==255][:,:3] for o in small]); samp=cat[np.random.RandomState(1).choice(len(cat),min(len(cat),60000),False)]
    pal=Image.fromarray(samp.reshape(-1,1,3)).quantize(palette_n,method=Image.MEDIANCUT)
    res=[]
    for o in small:
        im=Image.fromarray(o[...,:3]).quantize(palette=pal,dither=Image.NONE).convert('RGB'); a=np.asarray(im).copy()
        full=np.dstack([a,o[...,3]]); full[o[...,3]==0]=0; sh=(o[...,3]>0)&(o[...,3]<255); full[sh,:3]=0
        res.append(Image.fromarray(full,'RGBA').resize((full.shape[1]*PIX,full.shape[0]*PIX),Image.NEAREST))
    return res,box
def to_px(X,Z,Y=0,OX=2000,OY=480): return (OX+(X-Z)*C*S, OY+(X+Z)*C*T*S-Y*CP*S)
def spark_px(img,tip,fl,rs):
    """chispas y destello directamente en el sprite final (bloques de PIX px)"""
    if fl<=.05: return
    a=np.asarray(img).copy(); H,W=a.shape[:2]
    def blk(x,y,col):
        x=int(x//PIX*PIX); y=int(y//PIX*PIX)
        if 0<=x<W-PIX and 0<=y<H-PIX: a[y:y+PIX,x:x+PIX]=col
    cx,cy=tip
    for dx in range(-3,4):
        for dy in range(-3,4):
            if dx*dx+dy*dy<=8: blk(cx+dx*PIX,cy+dy*PIX,(255,250,210,255) if dx*dx+dy*dy<=1 else (255,190,80,255))
    for i in range(int(16*fl)):
        ang=rs.uniform(-math.pi*1.1,0.1); sp=rs.uniform(10,70)*fl; g=rs.uniform(0,40)
        for q in np.linspace(.2,1,int(3+sp/6)):
            [blk(cx+math.cos(ang)*sp*q+ox,cy+math.sin(ang)*sp*q+g*q*q,(255,rs.randint(190,235),rs.randint(60,120),255)) for ox in (0,PIX)]
    img.paste(Image.fromarray(a,'RGBA'))
def glow_px(img,pos,amp,rs,r=66):
    a=np.asarray(img).astype(np.float32).copy(); H,W=a.shape[:2]; cx,cy=pos
    ys,xs=np.mgrid[0:H,0:W]; d=np.hypot(xs-cx,(ys-cy)*1.1)/r; g=np.clip(1-d,0,1)**1.6*amp
    m=a[...,3]>0
    for c,v in enumerate((255,150,40)): a[...,c]=np.where(m,a[...,c]+(v-a[...,c])*g*.55,a[...,c])
    a=a.clip(0,255).astype(np.uint8)
    def blk(x,y,col):
        x=int(x//PIX*PIX); y=int(y//PIX*PIX)
        if 0<=x<W-PIX and 0<=y<H-PIX: a[y:y+PIX,x:x+PIX]=col
    for i in range(int(3+4*amp)):
        blk(cx+rs.uniform(-40,40),cy-rs.uniform(10,95)*(.4+amp),(255,rs.randint(150,210),50,255))
    img.paste(Image.fromarray(a,'RGBA'))
def sparks_old(img,tip,frame,fl,box,cam_c,rs):
    """chispas de soldadura 2D (en px reales del recorte) y destello"""
    from PIL import ImageDraw
    d=ImageDraw.Draw(img,'RGBA')
    if fl<=.05: return
    cx,cy=tip
    d.ellipse((cx-9,cy-9,cx+9,cy+9),fill=(255,250,200,int(200*fl)))
    d.ellipse((cx-18,cy-18,cx+18,cy+18),fill=(255,170,60,int(70*fl)))
    for i in range(int(18*fl)):
        a=rs.uniform(-math.pi*1.05,0.05); sp=rs.uniform(14,60)*fl; g=rs.uniform(0,35)
        ex=cx+math.cos(a)*sp; ey=cy+math.sin(a)*sp+g*.6
        d.line((cx,cy,ex,ey),fill=(255,rs.randint(190,245),rs.randint(60,140),230),width=3)
# ---------------------------------------------------------------- main
if __name__=='__main__':
    meta={}; W_,H_=(700,640)
    only=os.environ.get('ONLY','furnace,conveyor_belt,robot_arm').split(',')
    def finish(name,frames,P,extra=None,tips=None):
        res,box=pixelate(frames)
        if tips and name=='furnace':
            rs=np.random.RandomState(9)
            for im,(tp,fl) in zip(res,tips): glow_px(im,(tp[0]-box[0],tp[1]-box[1]),fl,rs)
        elif tips:
            rs=np.random.RandomState(7)
            for im,(tp,fl) in zip(res,tips): spark_px(im,(tp[0]-box[0],tp[1]-box[1]),fl,rs)
        for i,im in enumerate(res): im.save(f'{OUT}/{name}_{i}.png')
        # ancla = proyeccion de (X,Z,0) = centro de la imagen de render
        ax,ay=W_/2-box[0],H_/2-box[1]
        meta[name]=dict(n=len(res),w=res[0].width,h=res[0].height,ax=ax,ay=ay,X=P['X'],Z=P['Z'],**(extra or {}))
    if 'furnace' in only:
        sc=clear(); P=PL['furnace']; ob,nz,bsdf=furnace_setup(); place(ob,P); camera(sc,P['X'],P['Z'],W_,H_); shadow_plane(sc,P['X'],P['Z'])
        lt=bpy.data.objects.new('fire',bpy.data.lights.new('fire','POINT')); lt.data.energy=900; lt.data.color=(1,.5,.15); lt.location=(P['X'],-P['Z']+2.2,1.2); sc.collection.objects.link(lt)
        fr=[]; NF=12
        for k in range(NF):
            nz.inputs['W'].default_value=k/NF*4.0*math.pi*0 + math.sin(k/NF*2*math.pi)*1.5   # bucle exacto
            nz.inputs['W'].default_value=0
            nz.inputs['W'].keyframe_insert('default_value',frame=1) if False else None
            lt.data.energy=900*(.8+.25*math.sin(k/NF*2*math.pi*2)+.1*math.sin(k*2.1))
            nz.inputs['W'].default_value=math.cos(k/NF*2*math.pi)*3.0; nz.inputs[1].default_value=math.sin(k/NF*2*math.pi)*1.2 if False else nz.inputs[1].default_value
            fr.append(render(f'{OUT}/_r.png'))
        sx,sy=to_px(P['X'],P['Z']+1.3,1.5,0,0); sx0,sy0=to_px(P['X'],P['Z'],0,0,0); pp=(W_/2+sx-sx0,H_/2+sy-sy0)
        finish('furnace',fr,P,tips=[(pp,.55+.35*math.sin(k/NF*2*math.pi*2)+.1*math.sin(k*2.3)) for k in range(NF)])
    if 'forge_line' in only:
        sc=clear(); PB=PL['conveyor_belt']; PA=PL['robot_arm']
        ob_b,u,lp,_=belt_setup(PB); place(ob_b,PB)
        co=get_co(ob_b.data); n=len(ob_b.data.loops); vi=np.empty(n,np.int32); ob_b.data.loops.foreach_get('vertex_index',vi); pos2=co[vi[lp]][:,[1,0,2]]
        ob_a,L,w=setup_arm(); AX,AZ=3.4,4.3; PAN=dict(X=AX,Z=AZ)
        camera(sc,AX,AZ,900,700); shadow_plane(sc,AX,AZ); fr=[]; tips=[]; rs=np.random.RandomState(4)
        W2,H2=900,700
        for k in range(NF_ARM):
            belt_frame(ob_b,u,lp,pos2,k%12,12,PB); tip,fl=pose_arm(ob_a,L,w,k/NF_ARM,PA); im=render(f'{OUT}/_r.png')
            bx,by,bz=tip; sx,sy=to_px(bx,-by,bz,0,0); sx0,sy0=to_px(AX,AZ,0,0,0); fr.append(im); tips.append(((W2/2+sx-sx0,H2/2+sy-sy0),fl))
        W_,H_=W2,H2; finish('forge_line',fr,PAN,tips=tips)
    if 'conveyor_belt' in only:
        sc=clear(); P=PL['conveyor_belt']; ob,u,lp,pos0=belt_setup(P); place(ob,P)
        # posiciones de mundo de las caras superiores para el mapeado planar
        co=get_co(ob.data); n=len(ob.data.loops); vi=np.empty(n,np.int32); ob.data.loops.foreach_get('vertex_index',vi); pos=co[vi[lp]]
        # en el eje largo (mundo Y por el giro de 90 deg)
        pos2=pos[:,[1,0,2]]
        camera(sc,P['X'],P['Z'],W_,H_); shadow_plane(sc,P['X'],P['Z']); fr=[]; NF=12
        for k in range(NF):
            belt_frame(ob,u,lp,pos2,k,NF,P); fr.append(render(f'{OUT}/_r.png'))
        finish('conveyor_belt',fr,P)
    if 'robot_arm' in only:
        sc=clear(); P=PL['robot_arm']; ob,L,w=setup_arm(); camera(sc,P['X'],P['Z'],W_,H_); shadow_plane(sc,P['X'],P['Z'])
        fr=[]; tips=[]; fls=[]; rs=np.random.RandomState(4)
        for k in range(NF_ARM):
            tip,fl=pose_arm(ob,L,w,k/NF_ARM,P); im=render(f'{OUT}/_r.png')
            # punta de mundo (blender) -> px de la ventana
            bx,by,bz=tip; X=bx; Z=-by; sx,sy=to_px(X,Z,bz,0,0); sx0,sy0=to_px(P['X'],P['Z'],0,0,0)
            tp=(W_/2+(sx-sx0),H_/2+(sy-sy0)); fr.append(im); tips.append((tp,fl))
        finish('robot_arm',fr,P,tips=tips)
    old=json.load(open(f'{OUT}/anim.json')) if os.path.exists(f'{OUT}/anim.json') else {}; old.update(meta); json.dump(old,open(f'{OUT}/anim.json','w'),indent=1); print(meta)
