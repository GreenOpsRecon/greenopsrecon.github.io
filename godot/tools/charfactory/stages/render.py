# Etapa RENDER: 8 cámaras (el personaje gira sobre su eje, cámara/luz fijas = escala, encuadre e iluminación idénticos).
# uso: python render.py -- anim.blend OUTDIR [--size 192] [--ss 3] [--fps 15] [--anims a,b] [--variant unarmed|sword|pistol] [--elev 30] [--ortho 2.9] [--dirs S,SE,..]
import bpy, sys, os, json, math
from mathutils import Vector, Euler
a=sys.argv[sys.argv.index('--')+1:]; SRC,OUT=a[0],a[1]
def opt(k,d):
    return a[a.index(k)+1] if k in a else d
SIZE=int(opt('--size',224)); SS=int(opt('--ss',2)); FPS=int(opt('--fps',15)); ELEV=math.radians(float(opt('--elev',30))); ORTHO=float(opt('--ortho',3.4))
ONLY=opt('--anims','').split(',') if opt('--anims','') else None; VAR=opt('--variant','unarmed')
SHIFTS=json.load(open(opt('--shifts','')) ) if opt('--shifts','') else {}   # {anim:{dir:[dx,dy]}} px de contenido (derecha, abajo) por clip y dirección: reencuadre sin cambiar la escala
DIRS=opt('--dirs','S,SE,E,NE,N,NW,W,SW').split(',')
YAW={'S':0,'SE':45,'E':90,'NE':135,'N':180,'NW':225,'W':270,'SW':315}   # personaje mirando a -Y (hacia cámara); giro antihorario
bpy.ops.wm.open_mainfile(filepath=SRC)
sc=bpy.context.scene; arm=bpy.data.objects['Rig']; body=bpy.data.objects['Body']
sc.render.engine='BLENDER_WORKBENCH'; sc.render.film_transparent=True
sc.render.resolution_x=sc.render.resolution_y=SIZE*SS; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.image_settings.compression=0; sc.render.threads_mode='FIXED'; sc.render.threads=int(opt('--threads',1))
sc.display.render_aa='8'; sh=sc.display.shading
sh.light='STUDIO'; sh.studio_light='rim.sl' if False else 'studio.sl'; sh.color_type='TEXTURE'; sh.show_cavity=True; sh.cavity_type='BOTH'; sh.cavity_ridge_factor=.8; sh.cavity_valley_factor=1.2
sh.show_specular_highlight=False; sh.show_shadows=False; sh.show_object_outline=False
sc.view_settings.view_transform='Standard'
# --- armas (variantes) ---
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import weapons as W   # diseños de las armas en stages/weapons.py
weapons=[]
make_sword=W.sword; make_pistol=W.pistol
def parent_bone(o,bone,rot=(0,0,0),off=(0,0,0)):
    """cuelga el objeto del hueso (socket_*): su eje +Y = dirección del hueso (hacia delante al empuñar)"""
    for x in bpy.data.objects: x.select_set(False)
    o.parent=arm; o.parent_type='BONE'; o.parent_bone=bone
    o.matrix_parent_inverse=Euler((0,0,0)).to_matrix().to_4x4()
    o.location=(off[0],off[1]-0.08,off[2]); o.rotation_euler=Euler([math.radians(v) for v in rot])
if VAR=='sword':
    w=make_sword(); parent_bone(w,'socket_hand_R',rot=json.loads(opt('--wrot','[0,0,0]')),off=(0,0,0)); weapons.append(w)
elif VAR=='pistol':
    for sd in 'RL':
        w=make_pistol(); parent_bone(w,'socket_hand_'+sd,rot=json.loads(opt('--wrot','[0,0,0]'))); weapons.append(w)
# --- cámara ---
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=ORTHO; cam.data.clip_start=0.1; cam.data.clip_end=60
T=Vector((0,0,float(opt('--tz',0.5)))); R=20.0
cam.location=T+Vector((0,-math.cos(ELEV)*R,math.sin(ELEV)*R)); cam.rotation_euler=(math.pi/2-ELEV,0,0)
# pivote en píxeles: proyección ortográfica del suelo bajo el personaje (0,cy,floor)
P=json.load(open(opt('--profile',os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','profiles','humanoid_apose.json'))))
def project(p):
    v=Vector(p)-cam.location; rot=cam.rotation_euler.to_matrix().inverted(); l=rot@v
    return (SIZE/2+l.x/ORTHO*SIZE, SIZE/2-l.y/ORTHO*SIZE)
pivot=project((0,0,P['floor']))
os.makedirs(OUT,exist_ok=True)
acts=sorted(bpy.data.actions,key=lambda x:x.name); info={}
arm.animation_data_create()
for act in acts:
    if ONLY and act.name not in ONLY: continue
    f0,f1=[int(round(v)) for v in act.frame_range]; step=(6 if (bool(act.get('loop',0)) and f1-f0>45) else 3) if bool(act.get('loop',0)) else max(1,int(round(30/FPS)))
    idx=list(range(f0,f1+1,step)); loop=bool(act.get('loop',0))
    if loop and idx and idx[-1]>=f1: idx=idx[:-1]
    if not idx: idx=[f0]
    arm.animation_data.action=act
    SH=SHIFTS.get(act.name,{})
    info[act.name]={'frames':len(idx),'fps':30/step,'loop':loop,'duration':round(len(idx)*step/30,3),'pivots':{d:[round(pivot[0]+SH.get(d,[0,0])[0],2),round(pivot[1]+SH.get(d,[0,0])[1],2)] for d in DIRS} if SH else None}
    for d in DIRS:
        arm.rotation_euler=(0,0,math.radians(YAW[d])); dx,dy=SH.get(d,[0,0]); cam.data.shift_x=-dx/SIZE; cam.data.shift_y=dy/SIZE
        dd=os.path.join(OUT,act.name,d); os.makedirs(dd,exist_ok=True)
        for k,fr in enumerate(idx):
            sc.frame_set(fr); sc.render.filepath=os.path.join(dd,f'{k:03d}.png'); bpy.ops.render.render(write_still=True)
    print('RENDER',act.name,len(idx),'x',len(DIRS),flush=True)
IF=os.path.join(OUT,'render_info.json'); old=json.load(open(IF))['anims'] if os.path.exists(IF) and ONLY else {}   # render parcial: conserva los clips anteriores
old.update(info); info=old
json.dump({'size':SIZE,'ss':SS,'pivot':[round(pivot[0],2),round(pivot[1],2)],'elev':math.degrees(ELEV),'ortho':ORTHO,'tz':float(opt('--tz',0.5)),'px_per_m':SIZE/ORTHO,'variant':VAR,'anims':info},open(os.path.join(OUT,'render_info.json'),'w'),indent=1)
