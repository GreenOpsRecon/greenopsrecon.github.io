# Etapa PREP: copia de trabajo (el original no se toca): soldar vértices + decimación colapso conservando UV. uso: python prep.py -- model out.blend [target_tris] [texture_dir]
import bpy, bmesh, sys, os
a=sys.argv[sys.argv.index('--')+1:]; SRC,OUT=a[:2]; TARGET=int(a[2]) if len(a)>2 else 50000; TEX=a[3] if len(a)>3 else None
bpy.ops.wm.read_factory_settings(use_empty=True)
ext=os.path.splitext(SRC)[1].lower()
{'.fbx':lambda:bpy.ops.import_scene.fbx(filepath=SRC),'.glb':lambda:bpy.ops.import_scene.gltf(filepath=SRC),'.gltf':lambda:bpy.ops.import_scene.gltf(filepath=SRC),'.obj':lambda:bpy.ops.wm.obj_import(filepath=SRC)}[ext]()
o=[x for x in bpy.data.objects if x.type=='MESH'][0]; bpy.context.view_layer.objects.active=o
bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bm.to_mesh(o.data); bm.free()
tris=sum(len(p.vertices)-2 for p in o.data.polygons)
if tris>TARGET:
    m=o.modifiers.new('d','DECIMATE'); m.ratio=TARGET/tris; m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
print('PREP tris',tris,'->',sum(len(p.vertices)-2 for p in o.data.polygons))
# texturas externas (junto al modelo): se empaquetan en el .blend
for m in o.data.materials:
    for n in (m.node_tree.nodes if m and m.use_nodes else []):
        if n.type=='TEX_IMAGE' and n.image and not n.image.has_data and TEX:
            f=os.path.join(TEX,os.path.basename(n.image.filepath))
            if os.path.exists(f): n.image.filepath=f; n.image.reload()
for im in bpy.data.images:
    if im.has_data and not im.packed_file and im.size[0]>0:
        try: im.pack()
        except Exception as e: print('pack',e)
bpy.ops.wm.save_as_mainfile(filepath=OUT)
