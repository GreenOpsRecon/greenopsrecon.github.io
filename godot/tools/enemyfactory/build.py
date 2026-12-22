# Enemigos 3D sin rig -> esqueleto + pesos automáticos (cápsulas) -> poses por claves -> 8 direcciones en bruto.
# uso: python3 build.py -- ID OUTRAW [--size 256] [--ss 2] [--clips a,b] [--dirs S,E] [--one] [--foot 44 (px bajo los pies)] [--blend out.blend]
# (ID = mech|alien|golem; modelo en characters_src/Enemies/ID/model.fbx; rigs.py = huesos; clips.py = animaciones)
import bpy, sys, os, json, math
import numpy as np
from mathutils import Vector, Quaternion, Matrix, Euler
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import rigs, clips
a=sys.argv[sys.argv.index('--')+1:]; EID,OUT=a[0],a[1]
def opt(k,d): return a[a.index(k)+1] if k in a else d
SIZE=int(opt('--size',256)); PPM=62.0; SS=int(opt('--ss',2)); ELEV=math.radians(30); ORTHO=SIZE/PPM   # ~94 % de la densidad del héroe (65,9 px/m); luego pack.py recorta al área realmente usada
DIRS=opt('--dirs','S,SE,E,NE,N,NW,W,SW').split(','); ONLY=opt('--clips','').split(',') if opt('--clips','') else None
YAW={'S':0,'SE':45,'E':90,'NE':135,'N':180,'NW':225,'W':270,'SW':315}
R=rigs.RIGS[EID]; B=R['bones']; ROOT=os.path.abspath(os.path.join(HERE,'..','..','characters_src','Enemies',EID))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=ROOT+'/model.fbx')
me=[o for o in bpy.data.objects if o.type=='MESH'][0]
for o in list(bpy.data.objects):
    if o is not me: bpy.data.objects.remove(o)
bpy.context.view_layer.objects.active=me; me.select_set(True)
me.parent=None; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
zmin=min((me.matrix_world@v.co).z for v in me.data.vertices); me.location.z-=zmin; bpy.ops.object.transform_apply(location=True)   # pies en z=0
# decimado (500k -> ~45k triángulos)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
n0=len(me.data.polygons)
if n0>R['ndec']:
    m=me.modifiers.new('d','DECIMATE'); m.ratio=R['ndec']/n0; bpy.ops.object.modifier_apply(modifier='d')
print('TRIS',n0,'->',len(me.data.polygons),flush=True)
# armadura
ZO=1.0
arm=bpy.data.objects.new('Rig',bpy.data.armatures.new('Rig')); bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
PAR={}; ORDER=[]
for n,p,h,t,r in B:
    e=arm.data.edit_bones.new(n); e.head=(h[0],h[1],h[2]+ZO); e.tail=(t[0],t[1],t[2]+ZO)
    if p: e.parent=arm.data.edit_bones[p]
    PAR[n]=p; ORDER.append(n)
bpy.ops.object.mode_set(mode='OBJECT')
# pesos de piel: cápsulas, 1/(distancia a la superficie+eps)^3, 4 influencias
V=np.array([tuple(v.co) for v in me.data.vertices],np.float64); W=np.zeros((len(V),len(B)))
for i,(n,p,h,t,r) in enumerate(B):
    h=np.array(h)+[0,0,ZO]; t=np.array(t)+[0,0,ZO]; d=t-h; s=np.clip(((V-h)@d)/(d@d),0,1); dist=np.linalg.norm(V-(h+s[:,None]*d),axis=1)-r
    W[:,i]=1.0/(np.maximum(dist,0)+0.03)**R.get('pw',2.5)
top=np.argsort(-W,axis=1)[:,:4]; M=np.zeros_like(W); np.put_along_axis(M,top,np.take_along_axis(W,top,1),1); M/=M.sum(1,keepdims=True)
for n in ORDER: me.vertex_groups.new(name=n)
for i,n in enumerate(ORDER):
    vg=me.vertex_groups[n]
    for vi in np.nonzero(M[:,i]>0.01)[0]: vg.add([int(vi)],float(M[vi,i]),'REPLACE')
me.parent=arm; mod=me.modifiers.new('Arm','ARMATURE'); mod.object=arm
# --- motor de poses ---
RB={n:arm.data.bones[n].matrix_local.to_3x3() for n in ORDER}
REST={n:(arm.data.bones[n].tail_local-arm.data.bones[n].head_local).normalized() for n in ORDER}
def rot(e): return Euler([math.radians(x) for x in e],'XYZ').to_quaternion()
def resolve(key):
    """clave {hueso: (rx,ry,rz) | ('aim',hijo,(dx,dy,dz))} -> {hueso: rotación relativa al padre (ejes de reposo)}"""
    Dw={None:Quaternion()}; out={}
    for b in ORDER:
        Dp=Dw[PAR[b]]; s=key.get(b)
        if s is None: d=Quaternion()
        elif s[0]=='aim': ch=s[1] or b; d=Dp.inverted()@REST[ch].rotation_difference(Vector(s[2]).normalized())
        else: d=rot(s)
        out[b]=d; Dw[b]=Dp@d
    return out
def mix(k0,k1,t):
    q0,q1=resolve(k0),resolve(k1); r={b:q0[b].slerp(q1[b],t) for b in ORDER}
    m0=Vector(k0.get('move',(0,0,0))); m1=Vector(k1.get('move',(0,0,0)))
    kk={b:k0.get('kick',{}).get(b,0)*(1-t)+k1.get('kick',{}).get(b,0)*t for b in set(k0.get('kick',{}))|set(k1.get('kick',{}))}
    return r,m0.lerp(m1,t),kk
def apply(state):
    r,mv,kk=state
    for b in ORDER:
        pb=arm.pose.bones[b]; pb.rotation_mode='QUATERNION'; pb.rotation_quaternion=(RB[b].inverted()@r[b].to_matrix()@RB[b]).to_quaternion()
        pb.location=(RB[b].inverted()@mv) if b=='hips' else Vector((0,0,0))
        if b in kk: pb.location=Vector((0,kk[b],0))
    bpy.context.view_layer.update()
# --- render ---
sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.render.film_transparent=True
sc.render.resolution_x=sc.render.resolution_y=SIZE*SS; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.image_settings.compression=0
sc.render.threads_mode='FIXED'; sc.render.threads=int(opt('--threads',1)); sc.display.render_aa='8'; sh=sc.display.shading
sh.light='STUDIO'; sh.studio_light='studio.sl'; sh.color_type='TEXTURE'; sh.show_cavity=True; sh.cavity_type='BOTH'; sh.cavity_ridge_factor=.8; sh.cavity_valley_factor=1.2
sh.show_specular_highlight=False; sh.show_shadows=False; sh.show_object_outline=False; sc.view_settings.view_transform='Standard'
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=ORTHO; cam.data.clip_start=.1; cam.data.clip_end=80
TZ=(SIZE/2-int(opt('--foot',44)))/(math.cos(ELEV)*PPM); RR=25.0; cam.location=Vector((0,-math.cos(ELEV)*RR,TZ+math.sin(ELEV)*RR)); cam.rotation_euler=(math.pi/2-ELEV,0,0)
def project(p):
    l=cam.rotation_euler.to_matrix().inverted()@(Vector(p)-cam.location); return (SIZE/2+l.x/ORTHO*SIZE, SIZE/2-l.y/ORTHO*SIZE)
pivot=project((0,0,0)); os.makedirs(OUT,exist_ok=True)
if '--blend' in a: bpy.ops.wm.save_as_mainfile(filepath=opt('--blend','')); 
C=clips.CLIPS[EID]; info={}
for name,spec in C.items():
    if ONLY and name not in ONLY: continue
    keys=spec['keys']; n=spec['n']; loop=spec.get('loop',False); fps=spec.get('fps',15)
    for d in DIRS: os.makedirs(f'{OUT}/{name}/{d}',exist_ok=True)
    idx=range(1 if '--one' in a else n)
    for k in idx:
        u=k/n if loop else k/(n-1)
        state=clips.sample(keys,u,mix,spec.get('ease'))
        apply(state)
        for d in DIRS:
            arm.rotation_euler=(0,0,math.radians(YAW[d])); sc.render.filepath=f'{OUT}/{name}/{d}/{k:03d}.png'; bpy.ops.render.render(write_still=True)
    info[name]={'frames':n,'fps':fps,'loop':loop,'duration':round(n/fps,3),**{x:spec[x] for x in ('hit','fire') if x in spec}}
    print('RENDER',name,n,flush=True)
IF=OUT+'/render_info.json'; old=json.load(open(IF))['anims'] if os.path.exists(IF) and ONLY else {}; old.update(info)
json.dump({'size':SIZE,'ss':SS,'pivot':[round(pivot[0],2),round(pivot[1],2)],'px_per_m':SIZE/ORTHO,'elev':30,'anims':old},open(IF,'w'),indent=1)
