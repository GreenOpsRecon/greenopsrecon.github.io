# Stage 3: blender-python export_final.py -- anim.blend FINAL_DIR   (exporta GLB/FBX/BLEND + clips sueltos + lista de clips)
import bpy, sys, os, json
a=sys.argv[sys.argv.index('--')+1:]; src,out=a[0],a[1]
bpy.ops.wm.open_mainfile(filepath=src); os.makedirs(out+'/clips',exist_ok=True)
arm=bpy.data.objects['ECLIPSE_Rig']; fps=bpy.context.scene.render.fps
acts=sorted(bpy.data.actions,key=lambda x:x.name)
info=[]
for x in acts:
    f0,f1=x.frame_range; info.append({'name':x.name,'frames':int(f1-f0)+1,'fps':fps,'duration_s':round((f1-f0)/fps,3),'loop':bool(x.get('loop',0))})
json.dump(info,open(out+'/clip_list.json','w'),indent=1)
open(out+'/clip_list.txt','w').write('\n'.join(f"{i['name']:20s} {i['duration_s']:6.2f}s {i['frames']:4d}f {'loop' if i['loop'] else ''}" for i in info)+'\n')
def sel():
    bpy.ops.object.select_all(action='DESELECT')
    for o in (arm,bpy.data.objects['ECLIPSE_Body']): o.select_set(True)
    bpy.context.view_layer.objects.active=arm
def glb(path,acts_mode,only=None):
    sel(); arm.animation_data_create()
    kw=dict(filepath=path,export_format='GLB',use_selection=True,export_yup=True,export_def_bones=True,export_animation_mode=acts_mode,export_force_sampling=True,export_optimize_animation_size=True,export_anim_single_armature=True,export_apply=False)
    bpy.ops.export_scene.gltf(**kw)
glb(out+'/PROJECT_ECLIPSE_FINAL.glb','ACTIONS')
sel(); bpy.ops.export_scene.fbx(filepath=out+'/PROJECT_ECLIPSE_FINAL.fbx',use_selection=True,add_leaf_bones=False,bake_anim=True,bake_anim_use_all_actions=True,bake_anim_use_nla_strips=False,bake_anim_force_startend_keying=True,path_mode='COPY',embed_textures=True,axis_forward='-Z',axis_up='Y',object_types={'ARMATURE','MESH'},use_armature_deform_only=True)
# clips individuales (GLB por animación)
for x in acts:
    arm.animation_data.action=x
    for y in acts:
        pass
    sel(); bpy.ops.export_scene.gltf(filepath=f'{out}/clips/{x.name}.glb',use_selection=True,export_format='GLB',export_yup=True,export_def_bones=True,export_animation_mode='ACTIVE_ACTIONS',export_force_sampling=True,export_optimize_animation_size=True)
bpy.ops.wm.save_as_mainfile(filepath=out+'/PROJECT_ECLIPSE_FINAL.blend')
print('EXPORT OK')
