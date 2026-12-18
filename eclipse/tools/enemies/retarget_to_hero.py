# Retarget de una animación CC0 de Quaternius (esqueleto «Male_Casual», p. ej. Man_SwordSlash) al héroe de Eclipse -> GLB solo armadura + 1 acción.
# Uso: python retarget_to_hero.py -- Male_Casual.fbx salida.glb Man_SwordSlash q_sword_slash
import bpy,sys
from mathutils import Matrix,Vector
a=sys.argv[sys.argv.index('--')+1:]; SRC,OUT,ACT,NAME=a[:4]
HERO='/home/user/greenopsrecon.github.io/eclipse/assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb'
M={'pelvis':'Hips','spine_01':'Abdomen','spine_02':'Torso','neck':'Neck','head':'Head'}   # spine_03 sin equivalente: queda en reposo
for s in 'LR':
    M.update({f'clavicle_{s}':f'Shoulder.{s}',f'upperarm_{s}':f'UpperArm.{s}',f'forearm_{s}':f'LowerArm.{s}',f'hand_{s}':f'Palm.{s}',f'thigh_{s}':f'UpperLeg.{s}',f'calf_{s}':f'LowerLeg.{s}'})
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=SRC); S=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; so=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=HERO); T=[o for o in bpy.data.objects if o.type=='ARMATURE' and o not in so][0]
act=[x for x in bpy.data.actions if x.name.endswith(ACT)][0]
Sw=S.matrix_world.to_3x3().normalized(); Tw=T.matrix_world.to_3x3().normalized(); rest=lambda arm,b:arm.data.bones[b].matrix_local.to_3x3().normalized()
order=[]
def walk(b): order.append(b.name); [walk(c) for c in b.children]
[walk(r) for r in T.data.bones if r.parent is None]
for pb in T.pose.bones: pb.rotation_mode='QUATERNION'
AL={}   # alineación de reposo (T-pose Quaternius vs A-pose del héroe): solo brazos/manos; el resto identidad
for tn in order:
    if tn in M and M[tn] in S.data.bones:
        ds=(Sw@rest(S,M[tn]))@Vector((0,1,0)); dt=(Tw@rest(T,tn))@Vector((0,1,0)); AL[tn]=dt.rotation_difference(ds).to_matrix() if ('arm' in tn or 'hand' in tn) else Matrix.Identity(3)
hz=lambda arm,b:(arm.matrix_world@arm.data.bones[b].head_local).z
fl=lambda arm:min((arm.matrix_world@b.head_local).z for b in arm.data.bones)
kz=(hz(T,'pelvis')-hz(T,'root'))/max(1e-4,hz(S,'Hips')-fl(S))
sc=bpy.context.scene; sc.render.fps=24; f0,f1=int(act.frame_range[0]),int(act.frame_range[1])
S.animation_data_create(); S.animation_data.action=act
T.animation_data_create(); na=bpy.data.actions.new(NAME); na.use_fake_user=True; T.animation_data.action=na
h0=(S.matrix_world@S.data.bones['Hips'].head_local)
for f in range(f0,f1+1):
    sc.frame_set(f); P={}
    for tn in order:
        tb=T.data.bones[tn]; par=tb.parent
        base=(P[par.name]@rest(T,par.name).inverted()@rest(T,tn)) if par is not None else rest(T,tn)
        if tn in AL:
            sp=S.pose.bones[M[tn]]; Rs=Sw@sp.matrix.to_3x3().normalized()@rest(S,M[tn]).inverted()@Sw.inverted()
            Rw=Rs@AL[tn]@Tw@rest(T,tn)
            Ra=Tw.inverted()@Rw
        else: Ra=base
        P[tn]=Ra; pb=T.pose.bones[tn]; pb.rotation_quaternion=(base.inverted()@Ra).to_quaternion(); pb.keyframe_insert('rotation_quaternion',frame=f-f0)
        if tn=='pelvis':
            d=((S.matrix_world@S.pose.bones['Hips'].head)-h0).z*kz; pb.location=rest(T,tn).inverted()@(Tw.inverted()@Vector((0,0,d))); pb.keyframe_insert('location',frame=f-f0)
import math
for f in (f0,(f0+f1)//2,f1-3):   # control: ángulo entre la dirección del antebrazo en el origen y en el héroe (mundo)
    sc.frame_set(f); u=lambda A,x,y:((A.matrix_world@A.pose.bones[y].head)-(A.matrix_world@A.pose.bones[x].head)).normalized()
    print('CHK',f,[round(math.degrees(u(S,a_,b_).angle(u(T,c_,d_))),1) for a_,b_,c_,d_ in (('UpperArm.R','LowerArm.R','upperarm_R','forearm_R'),('LowerArm.R','Palm.R','forearm_R','hand_R'),('UpperLeg.L','LowerLeg.L','thigh_L','calf_L'))])
print('CLIP',NAME,f1-f0+1)
for o in list(bpy.data.objects):
    if o.type=='MESH' or o in so: bpy.data.objects.remove(o,do_unlink=True)
for x in list(bpy.data.actions):
    if x is not na: bpy.data.actions.remove(x)
T.animation_data.action=na
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_animations=True,export_skins=False,use_selection=False,export_apply=False)
