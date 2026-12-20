# Etapa ANÁLISIS (bpy): geometría, materiales, texturas, orientación, rig existente, humanoide, topología. uso: python analyze.py -- model out.json
import bpy, bmesh, sys, os, json
import numpy as np
a=sys.argv[sys.argv.index('--')+1:]; SRC,OUT=a[:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
ext=os.path.splitext(SRC)[1].lower()
{'.fbx':lambda:bpy.ops.import_scene.fbx(filepath=SRC),'.glb':lambda:bpy.ops.import_scene.gltf(filepath=SRC),'.gltf':lambda:bpy.ops.import_scene.gltf(filepath=SRC),
 '.obj':lambda:bpy.ops.wm.obj_import(filepath=SRC),'.blend':lambda:bpy.ops.wm.open_mainfile(filepath=SRC)}[ext]()
R={'file':os.path.basename(SRC),'size_mb':round(os.path.getsize(SRC)/1e6,2),'meshes':[],'armatures':[],'actions':len(bpy.data.actions),'problems':[],'notes':[]}
for o in bpy.data.objects:
    if o.type=='ARMATURE': R['armatures'].append({'name':o.name,'bones':len(o.data.bones),'names':[b.name for b in o.data.bones][:80]})
for o in bpy.data.objects:
    if o.type!='MESH': continue
    me=o.data; M=np.array(o.matrix_world); V=np.array([(M@np.array([*v.co,1]))[:3] for v in me.vertices])
    bm=bmesh.new(); bm.from_mesh(me)
    tris=sum(len(p.vertices)-2 for p in me.polygons); nm=sum(1 for e in bm.edges if not e.is_manifold)
    d={'name':o.name,'verts':len(me.vertices),'tris':tris,'uv_layers':[u.name for u in me.uv_layers],'vertex_groups':len(o.vertex_groups),'non_manifold_edges':nm,
       'quads':sum(1 for f in bm.faces if len(f.verts)==4),'bbox_min':V.min(0).round(3).tolist(),'bbox_max':V.max(0).round(3).tolist(),'dimensions':(V.max(0)-V.min(0)).round(3).tolist(),
       'materials':[],'object_rotation_deg':[round(x*57.2958,1) for x in o.rotation_euler]}
    for m in me.materials:
        if not m: continue
        imgs=[]
        if m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type=='TEX_IMAGE' and n.image: imgs.append({'name':n.image.name,'size':list(n.image.size),'colorspace':n.image.colorspace_settings.name})
        d['materials'].append({'name':m.name,'textures':imgs})
    dim=V.max(0)-V.min(0); R['meshes'].append(d)
    # orientación / pose: eje vertical = el de mayor extensión; anchura/altura => T/A-pose
    up=int(dim.argmax()); R['up_axis']='XYZ'[up]; R['height_m']=round(float(dim[up]),3)
    w=float(max(dim[i] for i in range(3) if i!=up)); R['width_over_height']=round(w/float(dim[up]),2)
    R['pose_guess']='T/A-pose' if w/float(dim[up])>0.45 else 'brazos abajo'
    # humanoide: ratio y simetría
    xs=V[:,0]; R['symmetry_x']=round(float(1-abs(xs.mean())/max(1e-6,np.ptp(xs))),3)
    R['humanoid']=bool(0.15<w/float(dim[up])<1.0 and R['symmetry_x']>0.9)
    if tris>120000: R['problems'].append(f'{tris} tris: requiere retopología/decimación (objetivo ≤60k para skinning)')
    if nm>0.05*len(me.edges): R['problems'].append(f'{nm} aristas no-manifold ({100*nm/len(me.edges):.0f}%): geometría suelta/duplicada → soldar vértices')
    if not me.uv_layers: R['problems'].append('sin UV')
    if not d['materials']: R['problems'].append('sin materiales')
R['has_rig']=bool(R['armatures']); R['has_weights']=any(m['vertex_groups'] for m in R['meshes']); R['has_animations']=R['actions']>0
R['recommended']={'retopo':'decimate-collapse (UV conservada)' if any(m['tris']>120000 for m in R['meshes']) else 'no necesaria',
 'rig':('reutilizar rig existente' if R['has_rig'] and R['has_weights'] else 'rig humanoide automático + pesos geodésicos')}
json.dump(R,open(OUT,'w'),indent=1); print('ANALYSIS',json.dumps({k:R[k] for k in ('height_m','pose_guess','humanoid','has_rig','problems','recommended')}))
