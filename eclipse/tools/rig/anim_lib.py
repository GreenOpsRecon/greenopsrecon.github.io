# Biblioteca de animación procedural para el rig de PROJECT ECLIPSE (se ejecuta dentro de Blender/bpy).
# Las poses son rotaciones (grados) en el marco del armature en reposo (X = hacia la izquierda del personaje, -Y = delante, Z = arriba);
# se convierten a la rotación local de cada hueso (q_local = R_rest^-1 · D · R_rest) y se keyframean.
import bpy, math
from mathutils import Euler, Quaternion, Vector
FPS=30
class Rig:
    def __init__(s,arm):
        s.arm=arm; arm.rotation_mode='XYZ'
        s.rest={b.name:b.matrix_local.to_quaternion() for b in arm.data.bones}
        s.restm={b.name:b.matrix_local.to_3x3() for b in arm.data.bones}
        s.names=set(s.rest)
    def clip(s,name,frames,pose_fn,loop=False,length=None):
        """pose_fn(f, n) -> dict hueso->(rx,ry,rz) | 'root_t'/'pelvis_t'->(x,y,z) m | 'root_yaw'->grados. frames = nº de fotogramas (sin repetir el primero si loop)."""
        act=bpy.data.actions.new(name); act.use_fake_user=True; s.arm.animation_data_create(); s.arm.animation_data.action=act
        pb=s.arm.pose.bones
        for b in pb: b.rotation_mode='QUATERNION'
        n=frames; last=n if not loop else n   # loop: el último fotograma (n) repite el 0
        for f in range(0,last+1):
            P=pose_fn(f if not(loop and f==n) else 0,n)
            for b in pb:
                b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
            for k,v in P.items():
                if k in('root_t','pelvis_t'):
                    bn=k[:-2]; R=s.restm[bn]; b=pb[bn]; b.location=R.inverted()@Vector(v); b.keyframe_insert('location',frame=f+1); continue
                if k=='root_yaw': k='root'; v=(0,0,v)
                if k=='root' and k in P and 'root_yaw' in P: continue
                if k not in s.rest: continue
                D=Euler([math.radians(a) for a in v],'XYZ').to_quaternion()
                R=s.rest[k]; q=R.inverted()@D@R; pb[k].rotation_quaternion=q; pb[k].keyframe_insert('rotation_quaternion',frame=f+1)
            for bn in('root','pelvis'):
                if bn+'_t' not in P: pb[bn].location=(0,0,0); pb[bn].keyframe_insert('location',frame=f+1)
            # asegura clave en todos los huesos con rotación nula si no aparecen (evita herencia entre clips)
            for b in pb:
                if b.name not in P and not b.name.startswith(('socket','ctrl')):
                    b.rotation_quaternion=(1,0,0,0); b.keyframe_insert('rotation_quaternion',frame=f+1)
        act.frame_range=(1,n+1)
        for fc in fcurves(act):
            for kp in fc.keyframe_points: kp.interpolation='BEZIER'; kp.handle_left_type='AUTO_CLAMPED'; kp.handle_right_type='AUTO_CLAMPED'
        act['loop']=bool(loop); act['fps']=FPS
        s.arm.animation_data.action=None
        return act
def fcurves(act):
    for ly in act.layers:
        for st in ly.strips:
            for cb in st.channelbags:
                yield from cb.fcurves
SG={'L':1,'R':-1}
def limb(side,fwd=0,out=0,tw=0):
    g=SG[side]; return (-fwd,-g*out,g*tw)
def sides(d,L,R=None):
    """añade a d el hueso con sufijo _L/_R (R por defecto = espejo)"""
    pass
def fing(side,curl=0,thumb=0):
    g=SG[side]; o={}
    for n in ('index','middle','ring','pinky'):
        k={'index':1.0,'middle':1.1,'ring':1.1,'pinky':1.0}[n]
        for i,w in enumerate((.9,1.1,.8),1): o[f'{n}_0{i}_{side}']=(0,g*curl*k*w,0)
    for i,w in enumerate((.6,.9,.9),1): o[f'thumb_0{i}_{side}']=(0,g*thumb*w,0)
    return o
