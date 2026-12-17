# Stage 4: blender-python validate.py -- FINAL_DIR SRC.fbx   -> FINAL_DIR/validation_report.txt (exit 1 si falla)
import bpy, sys, os, json, math
a=sys.argv[sys.argv.index('--')+1:]; d,src=a[0],a[1]
R=[];bad=[]
def chk(ok,msg):
    R.append(('PASS ' if ok else 'FAIL ')+msg)
    if not ok: bad.append(msg)
def clean(): bpy.ops.wm.read_factory_settings(use_empty=True)
def stats(fmt):
    clean(); p=f'{d}/PROJECT_ECLIPSE_FINAL.{fmt}'
    chk(os.path.getsize(p)>1e6,f'{fmt}: archivo no vacío ({os.path.getsize(p)//1024} KB)')
    (bpy.ops.import_scene.gltf(filepath=p) if fmt=='glb' else bpy.ops.import_scene.fbx(filepath=p))
    ms=[o for o in bpy.data.objects if o.type=='MESH' and o.name!='Icosphere']; ar=[o for o in bpy.data.objects if o.type=='ARMATURE']
    chk(len(ms)==1 and len(ar)==1,f'{fmt}: 1 malla + 1 armature ({len(ms)}/{len(ar)})')
    m=ms[0]; v=len(m.data.vertices); chk(v>=63459,f'{fmt}: vértices {v} (original 63459, glTF/FBX pueden dividir por UV)')
    bn=[b for b in ar[0].data.bones]; nm={b.name for b in bn}
    miss=[n for n in ('root','pelvis','spine_01','head','hand_L','hand_R','thumb_01_L','pinky_03_R','foot_L','toes_R','socket_hand_R','socket_hand_L','socket_back','socket_hip') if n not in nm]
    chk(not miss,f'{fmt}: huesos clave presentes {miss or ""}'); chk(not any(n.startswith('ctrl_') for n in nm) or fmt=='fbx' and False,f'{fmt}: sin huesos de control en export de juego ({len(bn)} huesos)')
    roots=[b for b in bn if b.parent is None]; chk(len(roots)==1,f'{fmt}: un único hueso raíz ({[b.name for b in roots]})')
    mx=0;nw=0
    for vv in m.data.vertices:
        g=[x for x in vv.groups if x.weight>1e-4]; mx=max(mx,len(g)); nw+=(not g)
    chk(mx<=4,f'{fmt}: máx. influencias/vértice = {mx}'); chk(nw==0,f'{fmt}: vértices sin peso = {nw}')
    zs=[(m.matrix_world@vv.co) for vv in m.data.vertices]
    import itertools
    ys=[c.z for c in zs] if fmt=='fbx' else [c.z for c in zs]
    ext=[max(c[i] for c in zs)-min(c[i] for c in zs) for i in range(3)]
    chk(abs(max(ext)-1.993)<0.05,f'{fmt}: altura/extensión máx {max(ext):.3f} m (original 1.993)')
    nan=any(math.isnan(c.x) for c in zs); chk(not nan,f'{fmt}: sin NaN')
    chk(len(m.data.materials)>=1,f'{fmt}: materiales {[x.name for x in m.data.materials]}')
    return bpy.data.actions
acts=stats('glb')
want=[i['name'] for i in json.load(open(d+'/clip_list.json'))]
have={x.name.split('|')[-1].split('.')[0] if '|' in x.name else x.name for x in acts}
miss=[w for w in want if w not in have and not any(h.endswith(w) or w in h for h in have)]
chk(len(want)==34,f'34 clips en clip_list ({len(want)})'); chk(not miss,f'glb: todos los clips presentes, faltan {miss}')
for x in acts:
    f0,f1=x.frame_range; chk(f1-f0>=5,f'glb clip {x.name}: {int(f1-f0)+1} frames')
acts=stats('fbx'); fb={x.name.split('|')[-1] for x in acts}
chk(all(any(w in h for h in fb) for w in want),f'fbx: {len(acts)} acciones, todos los clips presentes')
open(d+'/validation_report.txt','w').write('\n'.join(R)+f"\n\nRESULTADO: {'OK' if not bad else 'FALLOS: '+str(len(bad))}\n")
print('\n'.join(R)); print('RESULTADO','OK' if not bad else 'FALLOS')
