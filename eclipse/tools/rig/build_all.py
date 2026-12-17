# Etapa 2: crea todas las animaciones sobre stage1.blend y exporta GLB / FBX / BLEND.   uso: python build_all.py -- stage1.blend OUT_DIR [solo_clips]
import bpy, sys, os, math
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import anim_lib, clips
args=sys.argv[sys.argv.index('--')+1:]; SRC,OUT=args[0],args[1]; ONLY=args[2].split(',') if len(args)>2 else None
bpy.ops.wm.open_mainfile(filepath=SRC)
sc=bpy.context.scene; sc.render.fps=30; sc.render.fps_base=1
arm=bpy.data.objects['ECLIPSE_Rig']
# --- controles IK/FK (solo en el .blend; el export de juego lleva únicamente los huesos de deformación + sockets) ---
from mathutils import Vector
bpy.context.view_layer.objects.active=arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); E=arm.data.edit_bones
def eb(n,h,t,par='root'):
    b=E.new(n); b.head=Vector(h); b.tail=Vector(t); b.use_deform=False; b.parent=E[par]; return b
for s_,g in (('L',1),('R',-1)):
    w=E['forearm_'+s_].tail; el=E['forearm_'+s_].head; an=E['calf_'+s_].tail; kn=E['calf_'+s_].head
    eb(f'ctrl_hand_IK_{s_}',w,(w.x,w.y-.08,w.z)); eb(f'ctrl_elbow_pole_{s_}',(el.x+g*.12,el.y+.45,el.z),(el.x+g*.12,el.y+.55,el.z))
    eb(f'ctrl_foot_IK_{s_}',an,E['toes_'+s_].tail); eb(f'ctrl_knee_pole_{s_}',(kn.x,kn.y-.5,kn.z),(kn.x,kn.y-.6,kn.z))
for n in ('root','pelvis') : pass
eb('ctrl_root_motion',(0,-0.03,-0.999),(0,-0.25,-0.999),'root')
bpy.ops.object.mode_set(mode='POSE')
arm['IK_FK_help']='Propiedades ik_arm_L/R e ik_leg_L/R: 0 = FK (por defecto, usado por las animaciones), 1 = IK (mover ctrl_hand_IK_* / ctrl_foot_IK_* y los polos)'
for s_ in 'LR':
    for kind,bn,tgt,pole,cnt,prop in (('arm','forearm','ctrl_hand_IK','ctrl_elbow_pole',2,'ik_arm_'),('leg','calf','ctrl_foot_IK','ctrl_knee_pole',2,'ik_leg_')):
        pb=arm.pose.bones[f'{bn}_{s_}']; c=pb.constraints.new('IK'); c.target=arm; c.subtarget=f'{tgt}_{s_}'; c.pole_target=arm; c.pole_subtarget=f'{pole}_{s_}'; c.chain_count=cnt; c.pole_angle=math.radians(-90 if kind=='arm' else -90); c.influence=0
        arm[prop+s_]=0.0; d=c.driver_add('influence').driver; d.type='AVERAGE'; v=d.variables.new(); v.name='v'; v.type='SINGLE_PROP'; v.targets[0].id=arm; v.targets[0].data_path=f'["{prop+s_}"]'
bpy.ops.object.mode_set(mode='OBJECT')
for b in arm.data.bones:
    if b.name.startswith(('socket','root')): b.use_deform=True        # sockets/raíz viajan en el glTF/FBX (sin pesos)
R=anim_lib.Rig(arm)
for n,(f,loop) in clips.CLIPS.items():
    if ONLY and n not in ONLY: continue
    fn,frames=f(); R.clip(n,frames,fn,loop=loop)
print('CLIPS',[a.name for a in bpy.data.actions])
os.makedirs(OUT,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'anim.blend'))
