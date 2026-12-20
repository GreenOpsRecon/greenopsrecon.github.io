# Etapa ANIM: crea las acciones de animación (biblioteca de eclipse/tools/rig + extras) sobre el rig en A-pose. uso: python anim.py -- rigged.blend profile.json out.blend
import bpy, sys, os, json, math
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
sys.path.insert(0,os.path.abspath(os.path.join(HERE,'..','..','..','..','eclipse','tools','rig')))
import anim_lib, clips, extra_clips, weapon_clips
from mathutils import Euler, Quaternion
a=sys.argv[sys.argv.index('--')+1:]; SRC,PROF,OUT=a[:3]; ONLY=a[3].split(',') if len(a)>3 else None
P=json.load(open(PROF)); AA=math.radians(P['a_pose_arm_deg']); AL=math.radians(P['a_pose_leg_deg'])
bpy.ops.wm.open_mainfile(filepath=SRC)
sc=bpy.context.scene; sc.render.fps=30; sc.render.fps_base=1
arm=bpy.data.objects['Rig']
ARMCH=('forearm','hand','index','middle','ring','pinky','thumb'); LEGCH=('calf','foot','toes')
def comp(v,ang,mode):
    """El esqueleto está en A-pose: las animaciones (pensadas con brazos/piernas colgando) se re-expresan.
    hueso raíz de la cadena: D·R ; descendientes: R^-1·D·R  (R = aducción en eje Y)"""
    D=Euler([math.radians(x) for x in v],'XYZ').to_quaternion(); R=Quaternion((0,1,0),ang)
    q=D@R if mode=='top' else R.inverted()@D@R
    return tuple(math.degrees(x) for x in q.to_euler('XYZ'))
def fix(Pz):
    Pz=dict(Pz)
    for s,g in (('L',1),('R',-1)):
        for n in list(Pz):
            if n.endswith('_'+s):
                b=n[:-2]
                if b=='upperarm': Pz[n]=comp(Pz[n],g*AA,'top')
                elif b.startswith(ARMCH) or b.rsplit('_',1)[0] in ARMCH: Pz[n]=comp(Pz[n],g*AA,'child')
                elif b=='thigh': Pz[n]=comp(Pz[n],g*AL,'top')
                elif b in LEGCH: Pz[n]=comp(Pz[n],g*AL,'child')
        for b,mode,ang in (('upperarm','top',AA),('thigh','top',AL)):
            if b+'_'+s not in Pz: Pz[b+'_'+s]=comp((0,0,0),g*ang,mode)
    return Pz
R=anim_lib.Rig(arm); done=[]
for n,(f,loop) in clips.CLIPS.items():
    if ONLY and n not in ONLY: continue
    fn,frames=f(); R.clip(n,frames,(lambda fn_: (lambda ff,nn: fix(fn_(ff,nn))))(fn),loop=loop); done.append(n)
print('CLIPS',len(done),done)
bpy.ops.wm.save_as_mainfile(filepath=OUT)
