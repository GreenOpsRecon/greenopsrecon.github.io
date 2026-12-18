# Retargeting de las animaciones del héroe (34 clips) a un personaje con esqueleto Mixamo (VRM CC0) + decimado + textura 1024 -> GLB.
# Uso: python retarget.py -- modelo.vrm salida.glb Prefijo [triángulos=14000]
import bpy,sys,shutil,math
from mathutils import Matrix,Vector
a=sys.argv[sys.argv.index('--')+1:]; SRC,OUT,PRE=a[0],a[1],a[2]; TRIS=int(a[3]) if len(a)>3 else 14000
HERO='/home/user/greenopsrecon.github.io/eclipse/assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb'
CLIPS={'combat_idle':'idle','walk_forward':'walk','sprint':'run','melee_attack_1':'attack','heavy_attack':'attack2','hit_reaction':'hit','defeat':'death'}
M={'pelvis':'Hips','spine_01':'Spine','spine_02':'Spine1','spine_03':'Spine2','neck':'Neck','head':'Head'}
for s,t in (('L','Left'),('R','Right')):
    M.update({f'clavicle_{s}':f'{t}Shoulder',f'upperarm_{s}':f'{t}Arm',f'forearm_{s}':f'{t}ForeArm',f'hand_{s}':f'{t}Hand',f'thigh_{s}':f'{t}UpLeg',f'calf_{s}':f'{t}Leg',f'foot_{s}':f'{t}Foot',f'toes_{s}':f'{t}ToeBase'})
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=HERO); S=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; sobjs=set(bpy.data.objects)
shutil.copy(SRC,'/tmp/_t.glb'); bpy.ops.import_scene.gltf(filepath='/tmp/_t.glb'); new=[o for o in bpy.data.objects if o not in sobjs]
T=[o for o in new if o.type=='ARMATURE'][0]; meshes=[o for o in new if o.type=='MESH']
pre=lambda n:'mixamorig:'+n if ('mixamorig:'+n) in T.data.bones else n
tb={s:pre(t) for s,t in M.items() if pre(t) in T.data.bones}
Sw=S.matrix_world.to_3x3().normalized(); Tw=T.matrix_world.to_3x3().normalized()
rest=lambda arm,b:arm.data.bones[b].matrix_local.to_3x3().normalized()
order=[]; 
def walk(b):
    if b.name in tb.values(): order.append(b.name)
    for c in b.children: walk(c)
for r in T.data.bones:
    if r.parent is None: walk(r)
inv={t:s for s,t in tb.items()}
hs=S.data.bones['pelvis']; ht=T.data.bones[tb['pelvis']]
kz=((T.matrix_world@ht.head_local).z-min((T.matrix_world@b.head_local).z for b in T.data.bones))/max(1e-4,(S.matrix_world@hs.head_local).z-(S.matrix_world@S.data.bones['root'].head_local).z)
for pb in T.pose.bones: pb.rotation_mode='QUATERNION'
AL={}
for tn in order:   # alinea la dirección de reposo de cada hueso con la del héroe (T-pose Mixamo vs A-pose del héroe)
    sn=inv[tn]; ds=(Sw@rest(S,sn))@Vector((0,1,0)); dt=(Tw@rest(T,tn))@Vector((0,1,0)); AL[tn]=(dt.rotation_difference(ds).to_matrix() if ('Arm' in tn or 'Hand' in tn) else Matrix.Identity(3))
sc=bpy.context.scene; sc.render.fps=24
for src,dst in CLIPS.items():
    act=bpy.data.actions.get(src)
    if not act: print('NO CLIP',src); continue
    S.animation_data_create(); S.animation_data.action=act; f0,f1=int(act.frame_range[0]),int(act.frame_range[1])
    T.animation_data_create(); na=bpy.data.actions.new(f'{PRE}_{dst}'); na.use_fake_user=True; T.animation_data.action=na
    for f in range(f0,f1+1):
        sc.frame_set(f); pose_a={}
        for tn in order:
            sn=inv[tn]; sp=S.pose.bones[sn]
            Rs=Sw@sp.matrix.to_3x3().normalized()@rest(S,sn).inverted()@Sw.inverted()
            Rw=Rs@AL[tn]@Tw@rest(T,tn); Ra=Tw.inverted()@Rw; pose_a[tn]=Ra
            tbn=T.data.bones[tn]; par=tbn.parent
            base=(pose_a[par.name]@rest(T,par.name).inverted()@rest(T,tn)) if par is not None and par.name in pose_a else rest(T,tn)
            q=(base.inverted()@Ra).to_quaternion(); pb=T.pose.bones[tn]; pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=f-f0)
            if tn==tb['pelvis']:
                dz=((S.matrix_world@sp.head)-(S.matrix_world@hs.head_local)).z*kz
                d_arm=Tw.inverted()@Vector((0,0,dz)); pb.location=rest(T,tn).inverted()@d_arm; pb.keyframe_insert('location',frame=f-f0)
    print('CLIP',dst,f1-f0+1,'frames')
# limpiar: fuera héroe
bpy.ops.object.select_all(action='DESELECT')
for o in list(bpy.data.objects):
    if o in sobjs: bpy.data.objects.remove(o,do_unlink=True)
# decimar + textura 1024
tot=sum(len(m.data.polygons) for m in meshes)
for m in meshes:
    n=len(m.data.polygons); r=min(1.0,TRIS/max(1,tot))
    if r<1:
        bpy.context.view_layer.objects.active=m; md=m.modifiers.new('d','DECIMATE'); md.ratio=r; bpy.ops.object.modifier_apply(modifier=md.name)
for im in bpy.data.images:
    if im.size[0]>1024: im.scale(1024,1024)
    im.file_format='JPEG'
T.animation_data.action=None
for x in list(bpy.data.actions):
    if not x.name.startswith(PRE+'_'): bpy.data.actions.remove(x)
bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_image_format='JPEG',export_jpeg_quality=85,export_apply=False)
print('DONE',OUT,sum(len(m.data.polygons) for m in meshes),'tris')
