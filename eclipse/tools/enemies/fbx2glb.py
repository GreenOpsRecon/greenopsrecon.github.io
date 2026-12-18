# Convierte FBX (Quaternius CC0) -> GLB con animaciones. Uso: python fbx2glb.py -- in.fbx out.glb
import bpy,sys
a=sys.argv[sys.argv.index('--')+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=a[0])
acts=[x.name for x in bpy.data.actions]
tris=sum(len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH')
arm=[o.name for o in bpy.data.objects if o.type=='ARMATURE']
print('INFO',a[0].split('/')[-1],'tris~',tris,'arm',arm,'bones',[len(bpy.data.objects[n].data.bones) for n in arm],'actions',acts)
bpy.ops.export_scene.gltf(filepath=a[1],export_format='GLB',export_animations=True,export_animation_mode='ACTIONS',export_apply=False,export_yup=True)
