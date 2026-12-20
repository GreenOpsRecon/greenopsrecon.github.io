# Etapa EXPORT (bpy): GLB/FBX del personaje riggeado con todas las animaciones + character.json + sombra independiente. uso: python export.py -- OUT_ROOT SRC_ROOT NAME profile size
import bpy, sys, os, json, glob, math
a=sys.argv[sys.argv.index('--')+1:]; OUT,SRC,NAME,PROF,SIZE=a[0],a[1],a[2],a[3],int(a[4])
bpy.ops.wm.open_mainfile(filepath=os.path.join(SRC,'Animations3D','animated.blend'))
arm=bpy.data.objects['Rig']; body=bpy.data.objects['Body']
for o in bpy.data.objects: o.select_set(False)
arm.select_set(True); body.select_set(True); bpy.context.view_layer.objects.active=arm
os.makedirs(os.path.join(SRC,'Exports'),exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(SRC,'Exports',NAME+'.glb'),use_selection=True,export_format='GLB',export_yup=True,export_animation_mode='ACTIONS',export_force_sampling=True,export_optimize_animation_size=True)
print('EXPORT glb OK')
# sombra independiente (elipse pixelada translúcida, un único sprite que el motor mantiene en el suelo)
from PIL import Image, ImageDraw
os.makedirs(os.path.join(OUT,'Shadows'),exist_ok=True)
S=SIZE//2; im=Image.new('RGBA',(S,S//2),(0,0,0,0)); d=ImageDraw.Draw(im)
for k,(al,sc) in enumerate(((60,1.0),(60,0.7))):
    w=int(S*0.62*sc); h=int(S*0.62*sc*0.5); d.ellipse((S//2-w//2,S//4-h//2,S//2+w//2,S//4+h//2),fill=(8,6,18,al))
im.save(os.path.join(OUT,'Shadows','shadow.png'))
meta={f:json.load(open(f)) for f in glob.glob(os.path.join(OUT,'Metadata','anims_*.json'))}
P=json.load(open(PROF)); ri=json.load(open(glob.glob(os.path.join(SRC,'work','raw','unarmed','render_info.json'))[0]))
J={'name':NAME,'frame_size':SIZE,'pivot':ri['pivot'],'px_per_m':ri['px_per_m'],'camera_elevation':ri['elev'],'directions':['S','SE','E','NE','N','NW','W','SW'],
   'shadow':'Shadows/shadow.png','variants':{os.path.basename(f)[6:-5]:list(m.keys()) for f,m in meta.items()},
   'height_m':P['height'],'animations':{k:v for m in meta.values() for k,v in m.items()}}
json.dump(J,open(os.path.join(OUT,'Metadata','character.json'),'w'),indent=1); print('EXPORT character.json',len(J['animations']),'animaciones')
