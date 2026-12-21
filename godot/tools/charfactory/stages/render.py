# Etapa RENDER: 8 cámaras (el personaje gira sobre su eje, cámara/luz fijas = escala, encuadre e iluminación idénticos).
# uso: python render.py -- anim.blend OUTDIR [--size 192] [--ss 3] [--fps 15] [--anims a,b] [--variant unarmed|sword|pistol] [--elev 30] [--ortho 2.9] [--dirs S,SE,..]
import bpy, sys, os, json, math
from mathutils import Vector, Euler, Matrix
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
BASE=W.DESIGN[VAR][0] if VAR in W.DESIGN else VAR   # variante de arma (p. ej. sword_solar): mismo montaje que su clase base, diseño propio
make_sword=W.DESIGN[VAR][1] if VAR in W.DESIGN else W.sword; make_pistol=W.DESIGN[VAR][1] if VAR in W.DESIGN else (W.dagger if VAR=='dagger' else W.pistol)
def parent_bone(o,bone,rot=(0,0,0),off=(0,0,0)):
    """cuelga el objeto del hueso (socket_*): su eje +Y = dirección del hueso (hacia delante al empuñar)"""
    for x in bpy.data.objects: x.select_set(False)
    o.parent=arm; o.parent_type='BONE'; o.parent_bone=bone
    o.matrix_parent_inverse=Euler((0,0,0)).to_matrix().to_4x4()
    o.location=(off[0],off[1]-0.08,off[2]); o.rotation_euler=Euler([math.radians(v) for v in rot])
if BASE=='sword':
    w=make_sword(); parent_bone(w,'socket_hand_R',rot=json.loads(opt('--wrot','[0,0,0]')),off=(0,0,0)); weapons.append(w)
elif BASE in ('pistol','dagger'):
    for sd in 'RL':
        w=make_pistol()
        if BASE=='dagger': W._scale(w,1.3)   # dagas algo mayores para que se lean en el sprite
        w.data.transform(Matrix.Translation((0,-float(opt('--grip',0)),0))); parent_bone(w,'socket_hand_'+sd,rot=json.loads(opt('--wrot','[-100,0,0]' if BASE=='pistol' else '[0,0,0]'))); weapons.append(w)
ROT={'scythe':[-30,0,0],'spear':[-30,0,0],'whip':[0,0,0]}     # orientación del arma en la mano (grados); --wrot la sustituye
GRIP={'scythe':0.4,'spear':0.45}                               # punto del asta (y del arma) que empuña la mano derecha
HAFT={'scythe':.47,'spear':.47}                               # y (en el arma) donde apoya la mano izquierda (IK) en las armas a dos manos
cord=None
STOW={'forward_roll','air_dodge'}                              # clips con volteretas: las armas se guardan (no caben en el encuadre al girar)
def two_hand_ik(w,hy):
    """mano izquierda agarra el asta: IK de 2 huesos (antebrazo+brazo) hacia un empty pegado al arma"""
    e=bpy.data.objects.new('haftL',None); bpy.context.collection.objects.link(e); e.parent=w; e.location=(0,hy,0)
    c=arm.pose.bones['forearm_L'].constraints.new('IK'); c.target=e; c.chain_count=2; c.use_tail=True; global IKC; IKC=c
if BASE in ('scythe','spear'):
    w=(W.DESIGN[VAR][1] if VAR in W.DESIGN else (W.scythe if BASE=='scythe' else W.spear))(); w.data.transform(Matrix.Translation((0,-float(opt('--grip',GRIP[BASE])),0)))   # la mano agarra el asta en y=GRIP (arma de una mano)
    parent_bone(w,'socket_hand_R',rot=json.loads(opt('--wrot',json.dumps(ROT[BASE])))); weapons.append(w)
    if '--twohand' in a: two_hand_ik(w,HAFT[BASE])
elif BASE=='whip':
    w=(W.DESIGN[VAR][1] if VAR in W.DESIGN else W.whip_handle)(); parent_bone(w,'socket_hand_R',rot=json.loads(opt('--wrot',json.dumps(ROT[BASE])))); weapons.append(w); cord=W.WhipCord(arm,cols=W.CORD.get(VAR,('cyan','white')))
# --- cámara ---
cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
cam.data.type='ORTHO'; cam.data.ortho_scale=ORTHO; cam.data.clip_start=0.1; cam.data.clip_end=60
T=Vector((0,0,float(opt('--tz',0.5)))); R=20.0
cam.location=T+Vector((0,-math.cos(ELEV)*R,math.sin(ELEV)*R)); cam.rotation_euler=(math.pi/2-ELEV,0,0)
# pivote en píxeles: proyección ortográfica del suelo bajo el personaje (0,cy,floor)
P=json.load(open(opt('--profile',os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','profiles','humanoid_apose.json'))))
def project(p,o=None):
    o=o or ORTHO; v=Vector(p)-cam.location; rot=cam.rotation_euler.to_matrix().inverted(); l=rot@v
    return (SIZE/2+l.x/o*SIZE, SIZE/2-l.y/o*SIZE)
pivot=project((0,0,P['floor']))
os.makedirs(OUT,exist_ok=True)
def pick(n):   # clip propio de la variante (p. ej. scythe_melee_attack_1) o el genérico
    return bpy.data.actions.get(BASE+'_'+n) or bpy.data.actions.get(n)
if ONLY: acts=[(n,pick(n)) for n in ONLY if pick(n) is not None]
else: acts=[(x.name,x) for x in sorted(bpy.data.actions,key=lambda x:x.name) if not x.name.startswith(('scythe_','spear_','whip_','dagger_'))]
info={}
def cord_step():
    bpy.context.view_layer.update(); inv=arm.matrix_world.inverted(); mw=weapons[0].matrix_world
    tip=inv@(mw@Vector((0,.30,0))); d=(inv.to_3x3()@mw.to_3x3()@Vector((0,1,0))).normalized(); cord.step(tip,d)
arm.animation_data_create()
for oname,act in acts:
    f0,f1=[int(round(v)) for v in act.frame_range]; step=(6 if (bool(act.get('loop',0)) and f1-f0>45) else 3) if bool(act.get('loop',0)) else max(1,int(round(30/FPS)))
    idx=list(range(f0,f1+1,step)); loop=bool(act.get('loop',0))
    if loop and idx and idx[-1]>=f1: idx=idx[:-1]
    if not idx: idx=[f0]
    if '--one' in a: idx=idx[:1]
    arm.animation_data.action=act
    if BASE in ('scythe','spear','whip'):
        st=oname in STOW; w0=weapons[0]   # volteretas: las armas a dos manos se guardan (invisibles) y la cuerda del látigo se oculta; no caben en el encuadre al girar
        if BASE!='whip':
            w0.hide_render=st
            if '--twohand' in a: IKC.influence=0.0 if st else 1.0
        if cord: cord.o.hide_render=st
    SH=SHIFTS.get(oname,{}); Z=float(SH.get('_z',1.0)); cam.data.ortho_scale=ORTHO*Z; pv0=project((0,0,P['floor']),ORTHO*Z)   # _z>1 = alejar la cámara (golpes por encima de la cabeza)
    info[oname]={'frames':len(idx),'fps':30/step,'loop':loop,'duration':round(len(idx)*step/30,3),'zoom':Z,'pivots':{d:[round(pv0[0]+SH.get(d,[0,0])[0],2),round(pv0[1]+SH.get(d,[0,0])[1],2)] for d in DIRS} if SH else None}
    for d in DIRS:
        arm.rotation_euler=(0,0,math.radians(YAW[d])); dx,dy=SH.get(d,[0,0]); cam.data.shift_x=-dx/SIZE; cam.data.shift_y=dy/SIZE
        dd=os.path.join(OUT,oname,d); os.makedirs(dd,exist_ok=True)
        if cord:   # látigo: la cuerda se simula fotograma a fotograma desde un calentamiento previo (idéntica en las 8 direcciones)
            sc.frame_set(f0); bpy.context.view_layer.update(); cord.x=None
            for _ in range(24): cord_step()
            seq=list(range(f0,f1+1))
        else: seq=idx
        for fr in seq:
            sc.frame_set(fr)
            if cord:
                cord_step()
                if fr not in idx: continue
            k=idx.index(fr); sc.render.filepath=os.path.join(dd,f'{k:03d}.png'); bpy.ops.render.render(write_still=True)
    print('RENDER',oname,len(idx),'x',len(DIRS),flush=True)
IF=os.path.join(OUT,'render_info.json'); old=json.load(open(IF))['anims'] if os.path.exists(IF) and ONLY else {}   # render parcial: conserva los clips anteriores
old.update(info); info=old
json.dump({'size':SIZE,'ss':SS,'pivot':[round(pivot[0],2),round(pivot[1],2)],'elev':math.degrees(ELEV),'ortho':ORTHO,'tz':float(opt('--tz',0.5)),'px_per_m':SIZE/ORTHO,'variant':VAR,'anims':info},open(os.path.join(OUT,'render_info.json'),'w'),indent=1)
