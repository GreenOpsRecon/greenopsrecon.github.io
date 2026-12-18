# Motor de animación por poses para el héroe de Eclipse (Blender/bpy, sin addons).
# Cada clip = lista de claves (fracción 0-1, pose, suavizado). Pose en «marco del personaje»: x=derecha, y=adelante, z=arriba (metros / grados).
#  hy,hr: giro/inclinación de cadera · sy,sp,sr: torso (giro izq+, inclinación adelante+, lado der+) · hd,hp: cabeza
#  d: bajada extra de pelvis · px,py: desplazamiento de pelvis · R: mano derecha (posición respecto a la pelvis) · bl: dirección del arma (eje Y de la mano)
#  L: mano izquierda (posición) o número g = agarra el arma a g metros del puño derecho hacia atrás · fL,fR: pie (dx,dy,dz) respecto a su reposo
import bpy,math,sys
from mathutils import Vector,Matrix
def build(hero,clips,out,fps=60,preview=None):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=hero)
    A=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
    if preview: preview['setup'](A)
    if not preview:
        for o in list(bpy.data.objects):
            if o.type=='MESH': bpy.data.objects.remove(o,do_unlink=True)
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    PB=A.pose.bones; DB=A.data.bones
    for p in PB: p.rotation_mode='QUATERNION'
    R_=Vector((-1,0,0)); F_=Vector((0,-1,0)); U_=Vector((0,0,1)); I3=Matrix.Identity(3)
    cf=lambda x,y,z:R_*x+F_*y+U_*z
    rest=lambda n:DB[n].matrix_local.to_3x3().normalized(); head0=lambda n:DB[n].head_local.copy()
    upd=bpy.context.view_layer.update
    def cur(n): return PB[n].matrix.to_3x3().normalized()
    def prot(n): p=DB[n].parent; return cur(p.name) if p else I3
    def setw(n,Rw,loc=None):
        p=DB[n].parent; Rl=(rest(p.name).inverted()@rest(n)) if p else rest(n); Pw=prot(n)
        PB[n].rotation_quaternion=(Rl.inverted()@Pw.inverted()@Rw).to_quaternion()
        if loc is not None: PB[n].location=Rl.inverted()@Pw.inverted()@loc
        upd()
    def aim(n,d):
        Rc=cur(n); y=Rc@Vector((0,1,0)); d=d.normalized(); setw(n,y.rotation_difference(d).to_matrix()@Rc)
    def rot(ax,deg): return Matrix.Rotation(math.radians(deg),3,ax)
    L=lambda a,b:(head0(a)-head0(b)).length
    LEN={s:(L('forearm_'+s,'upperarm_'+s),L('hand_'+s,'forearm_'+s)) for s in 'LR'}; LEG={s:(L('calf_'+s,'thigh_'+s),L('foot_'+s,'calf_'+s)) for s in 'LR'}
    def ik(top,mid,tgt,l1,l2,pole):
        S=PB[top].head.copy(); d=tgt-S; dist=max(.12,min(d.length,(l1+l2)*.997)); dn=d.normalized(); a=(l1*l1-l2*l2+dist*dist)/(2*dist); h=math.sqrt(max(0,l1*l1-a*a))
        pp=pole-dn*pole.dot(dn); pp=pp.normalized() if pp.length>1e-4 else Vector((0,0,1)); E=S+dn*a+pp*h
        aim(top,E-S); aim(mid,tgt-PB[mid].head)
    ORG=head0('pelvis'); foot0={s:head0('foot_'+s) for s in 'LR'}
    SIDE={'R':1,'L':-1}   # el lado derecho del personaje es +x del marco (−X de la armadura)
    def pose(P,extra_drop=0):
        for p in PB: p.rotation_quaternion=(1,0,0,0); p.location=(0,0,0)
        upd()
        hy,hr=P['hy'],P['hr']; Dh=rot(U_,hy)@rot(F_,hr); drop=P['d']+extra_drop
        setw('pelvis',Dh@rest('pelvis'),cf(P['px'],P['py'],-drop))
        sy,sp,sr=P['sy'],P['sp'],P['sr']; Ds=None
        for n,w in (('spine_01',.3),('spine_02',.65),('spine_03',1.0)):
            Ds=Dh@rot(U_,sy*w)@rot(R_,-sp*w)@rot(F_,sr*w); setw(n,Ds@rest(n))
        for s in 'LR': setw('clavicle_'+s,Ds@rest('clavicle_'+s))
        Dn=Ds@rot(U_,P['hd']*.4)@rot(R_,-P['hp']*.4); setw('neck',Dn@rest('neck')); setw('head',Ds@rot(U_,P['hd'])@rot(R_,-P['hp'])@rest('head'))
        bp=PB['pelvis'].head.copy(); Dt=Dh.to_quaternion().slerp(Ds.to_quaternion(),P['tf']).to_matrix(); body=lambda v:bp+Dt@cf(*v)
        bl=(Dt@Vector(cf(*P['bl']))).normalized()
        tR=body(P['R']); l1,l2=LEN['R']; ik('upperarm_R','forearm_R',tR,l1,l2,cf(.7,-.25,-1)); aim('hand_R',bl)
        Lp=P['L']
        if isinstance(Lp,(int,float)): tL=PB['hand_R'].head-bl*Lp
        elif Lp is None: tL=body((-.26,.02,.1))
        else: tL=body(Lp)
        l1,l2=LEN['L']; ik('upperarm_L','forearm_L',tL,l1,l2,cf(-.7,-.25,-1)); aim('hand_L',bl if isinstance(Lp,(int,float)) else Dt@cf(0,1,-.4))
        worst=0
        for s in 'LR':
            fx,fy,fz=P['f'+s]; T=foot0[s]+Dh@Vector((0,0,0))*0+cf(fx,fy,fz); l1,l2=LEG[s]; S=PB['thigh_'+s].head.copy(); worst=max(worst,(T-S).length-(l1+l2)*.99)
            ik('thigh_'+s,'calf_'+s,T,l1,l2,cf(.12*SIDE[s],1,.15)); setw('foot_'+s,Dh@rest('foot_'+s))
        return worst
    EASE={'lin':lambda u:u,'io':lambda u:u*u*(3-2*u),'out':lambda u:1-(1-u)**3,'in':lambda u:u**3,'back':lambda u:1+2.4*(u-1)**3+1.4*(u-1)**2,'snap':lambda u:1-(1-u)**5}
    DEF=dict(hy=0,hr=0,sy=0,sp=0,sr=0,hd=0,hp=0,tf=1,d=0,px=0,py=0,R=(.22,.2,.12),bl=(0,1,.4),L=None,fL=(0,0,0),fR=(0,0,0))
    def lerp(a,b,u):
        if isinstance(a,(tuple,list)): return tuple(x+(y-x)*u for x,y in zip(a,b))
        if a is None or b is None or isinstance(a,str): return b if u>.5 else a
        return a+(b-a)*u
    acts=[]
    for c in clips:
        keys=[]; st=dict(DEF)
        for k in c['keys']:
            t,P=k[0],k[1]; e=k[2] if len(k)>2 else 'io'; st=dict(st); st.update(P); keys.append((t,dict(st),e))
        n=max(2,int(round(c['dur']*fps))+1); act=bpy.data.actions.new(c['name']); act.use_fake_user=True; A.animation_data_create(); A.animation_data.action=act
        for fr in range(n):
            t=fr/(n-1); i=max(j for j in range(len(keys)) if keys[j][0]<=t) if t>=keys[0][0] else 0; j=min(i+1,len(keys)-1)
            u=0 if j==i else (t-keys[i][0])/(keys[j][0]-keys[i][0]); u=EASE[keys[j][2]](max(0,min(1,u))) if j!=i else 0
            P={k:lerp(keys[i][1][k],keys[j][1][k],u) for k in DEF}
            w=pose(P); 
            if w>0: pose(P,w)
            for p in PB:
                p.keyframe_insert('rotation_quaternion',frame=fr+1)
                if p.name=='pelvis': p.keyframe_insert('location',frame=fr+1)
            if preview and c['name'] in preview and fr in preview[c['name']]:
                preview['cb'](c['name'],fr,n,A)
        print('CLIP',c['name'],n)
    if preview: return A
    for p in PB: p.rotation_quaternion=(1,0,0,0); p.location=(0,0,0)
    A.animation_data.action=None
    bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_skins=False,export_apply=False,export_force_sampling=True,export_frame_step=1)
