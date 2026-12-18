import bpy,sys,os,mathutils
# uso: conv.py in.fbx outbase tris[,tris2,...] texpx
fbx,out,tl,tp=sys.argv[-4],sys.argv[-3],[int(x) for x in sys.argv[-2].split(',')],int(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=fbx)
sc=bpy.context.scene; o=[x for x in sc.objects if x.type=='MESH'][0]
for x in list(sc.objects):
    if x is not o: bpy.data.objects.remove(x)
o.parent=None; bpy.context.view_layer.objects.active=o
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bb=[mathutils.Vector(v) for v in o.bound_box]; mnz=min(v.z for v in bb); H=max(v.z for v in bb)-mnz
cx=(min(v.x for v in bb)+max(v.x for v in bb))/2; cy=(min(v.y for v in bb)+max(v.y for v in bb))/2
for v in o.data.vertices: v.co=((v.co.x-cx)/H,(v.co.y-cy)/H,(v.co.z-mnz)/H)
# material limpio con albedo
d=os.path.dirname(fbx)+'/texture/albedo.jpg'
img=bpy.data.images.load(d); img.scale(tp,tp); img.filepath_raw=f'/tmp/pr/{os.path.basename(out)}_alb.jpg'; img.file_format='JPEG'; img.save()
m=bpy.data.materials.new('m'); m.use_nodes=True; nt=m.node_tree
for n in list(nt.nodes):
    if n.type!='OUTPUT_MATERIAL' and n.type!='BSDF_PRINCIPLED': nt.nodes.remove(n)
tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=img; b=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0]; nt.links.new(tx.outputs[0],b.inputs['Base Color'])
o.data.materials.clear(); o.data.materials.append(m)
src=o.data.copy()
for i,t in enumerate(tl):
    o.data=src.copy(); n0=len(o.data.polygons)
    md=o.modifiers.new('d','DECIMATE'); md.ratio=min(1,t/n0); md.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier='d')
    # vértices sueltos fuera
    bpy.ops.object.shade_smooth()
    sfx='' if i==0 else f'_l{i}'
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    print('LOD',i,len(o.data.polygons))
    bpy.ops.export_scene.gltf(filepath=f'{out}{sfx}.glb',export_format='GLB',use_selection=True,export_yup=True,export_image_format='JPEG',export_jpeg_quality=85,export_apply=False,export_normals=True,export_materials='EXPORT')
