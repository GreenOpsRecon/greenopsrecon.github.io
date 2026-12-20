#!/usr/bin/env python3
"""PROJECT ECLIPSE · fábrica de personajes: modelo 3D -> rig -> animaciones -> 8 direcciones -> pixel art -> spritesheets -> Godot.
uso:  python3 factory.py MODELO.fbx --name Eclipse [--profile profiles/humanoid_apose.json] [--size 192] [--variants unarmed,sword,pistol] [--stages analyze,prep,rig,anim,render,pixel,fit,sheets,export] [--tex DIR]
Requisitos: pip install bpy numpy scipy pillow   (Blender como módulo Python, gratuito)."""
import argparse, os, sys, json, shutil, subprocess, glob
HERE=os.path.dirname(os.path.abspath(__file__)); ST=os.path.join(HERE,'stages')
GODOT=os.path.abspath(os.path.join(HERE,'..','..'))
ap=argparse.ArgumentParser(); ap.add_argument('model'); ap.add_argument('--name',default='Character'); ap.add_argument('--profile',default=os.path.join(HERE,'profiles','humanoid_apose.json'))
ap.add_argument('--size',type=int,default=224); ap.add_argument('--variants',default='unarmed,sword,pistol,scythe,spear,whip'); ap.add_argument('--stages',default='analyze,prep,rig,anim,render,pixel,fit,sheets,export')
ap.add_argument('--tex',default=None); ap.add_argument('--tris',type=int,default=50000); ap.add_argument('--colors',type=int,default=48); ap.add_argument('--work',default=None); ap.add_argument('--jobs',type=int,default=3)
ap.add_argument('--anims',default=None,help='solo estas animaciones (pruebas)')
A=ap.parse_args()
SRC_ROOT=os.path.join(GODOT,'characters_src',A.name)       # fuentes pesadas (gdignore): original, rig, animaciones 3D, renders brutos
OUT_ROOT=os.path.join(GODOT,'assets','characters',A.name)   # recursos del juego: spritesheets, frames, sombras, metadatos
WORK=A.work or os.path.join(SRC_ROOT,'work'); stages=A.stages.split(',')
for d in ('SourceModel','Rig','Animations3D','RenderedFrames','Exports'): os.makedirs(os.path.join(SRC_ROOT,d),exist_ok=True)
for d in ('Spritesheets','Shadows','VFX','Metadata'): os.makedirs(os.path.join(OUT_ROOT,d),exist_ok=True)
open(os.path.join(SRC_ROOT,'.gdignore'),'w').close()
def sh(cmd,log):
    print('>>',' '.join(cmd)[:160],flush=True); r=subprocess.run(cmd,capture_output=True,text=True); open(log,'w').write(r.stdout+r.stderr)
    if r.returncode: print(r.stdout[-1500:],r.stderr[-1500:]); sys.exit('FALLO en '+log)
    return r.stdout
PY=sys.executable; model=os.path.abspath(A.model); P=json.load(open(A.profile)); tex=A.tex or os.path.join(os.path.dirname(model),'texture')
orig=os.path.join(SRC_ROOT,'SourceModel','original'); 
if 'analyze' in stages or not os.path.isdir(orig):
    if not os.path.isdir(orig):   # copia de seguridad del modelo original (nunca se modifica)
        os.makedirs(orig); shutil.copy2(model,orig)
        if os.path.isdir(tex): shutil.copytree(tex,os.path.join(orig,'texture'))
LOG=os.path.join(SRC_ROOT,'work','logs'); os.makedirs(LOG,exist_ok=True)
prep=os.path.join(SRC_ROOT,'SourceModel','prepared.blend'); rigged=os.path.join(SRC_ROOT,'Rig','rigged.blend'); animb=os.path.join(SRC_ROOT,'Animations3D','animated.blend')
if 'analyze' in stages: print(sh([PY,f'{ST}/analyze.py','--',model,os.path.join(OUT_ROOT,'Metadata','analysis.json')],f'{LOG}/analyze.log').split('ANALYSIS')[-1][:600])
if 'prep' in stages: sh([PY,f'{ST}/prep.py','--',model,prep,str(A.tris),tex],f'{LOG}/prep.log')
if 'rig' in stages: sh([PY,f'{ST}/rig.py','--',prep,A.profile,rigged],f'{LOG}/rig.log')
if 'anim' in stages: sh([PY,f'{ST}/anim.py','--',rigged,A.profile,animb]+([A.anims] if A.anims else []),f'{LOG}/anim.log')
SWORD='combat_idle,walk_forward,walk_backward,strafe_left,strafe_right,run,sprint,melee_attack_1,melee_attack_2,melee_attack_3,melee_combo,heavy_attack,charged_attack,run_attack,air_attack,block,forward_roll,skill_prepare,skill_cast,skill_execute,skill_recover,hit_reaction'
PISTOL='combat_idle,walk_forward,walk_backward,strafe_left,strafe_right,run,sprint,ranged_aim,ranged_fire,reload,air_attack,block,forward_roll,skill_prepare,skill_cast,skill_execute,skill_recover,hit_reaction'
HEAVY='combat_idle,walk_forward,walk_backward,strafe_left,strafe_right,run,sprint,melee_attack_1,melee_attack_2,melee_attack_3,heavy_attack,charged_attack,run_attack,air_attack,block,forward_roll,skill_prepare,skill_cast,skill_execute,skill_recover,hit_reaction'   # armas nuevas: clips propios (weapon_clips.py) + genéricos
var_anims={'unarmed':A.anims,'sword':A.anims or SWORD,'pistol':A.anims or PISTOL,'scythe':A.anims or HEAVY,'spear':A.anims or HEAVY,'whip':A.anims or HEAVY}
variants=A.variants.split(',')
if 'render' in stages:
    procs=[]
    for v in variants:
        out=os.path.join(WORK,'raw',v); cmd=[PY,f'{ST}/render.py','--',animb,out,'--size',str(A.size),'--variant',v,'--profile',A.profile]+(['--anims',var_anims[v]] if var_anims[v] else [])
        print('>> render',v,flush=True); procs.append((v,subprocess.Popen(cmd,stdout=open(f'{LOG}/render_{v}.log','w'),stderr=subprocess.STDOUT)))
        while sum(p.poll() is None for _,p in procs)>=A.jobs: __import__('time').sleep(2)
    for v,p in procs:
        if p.wait(): sys.exit('FALLO render '+v)
if 'pixel' in stages:
    pal=os.path.join(OUT_ROOT,'Metadata','palette.json')
    if os.path.exists(pal): os.remove(pal)
    sh([PY,f'{ST}/pixel.py',os.path.join(WORK,'raw','unarmed'),os.path.join(WORK,'pixel','unarmed'),'--size',str(A.size),'--colors',str(A.colors),'--palette',pal,'--palette-only'],f'{LOG}/palette.log')   # paleta global compartida
    ps=[subprocess.Popen([PY,f'{ST}/pixel.py',os.path.join(WORK,'raw',v),os.path.join(WORK,'pixel',v),'--size',str(A.size),'--palette',pal],stdout=open(f'{LOG}/pixel_{v}.log','w'),stderr=subprocess.STDOUT) for v in variants]
    for p_ in ps:
        if p_.wait(): sys.exit('FALLO pixel')
if 'fit' in stages: print(sh([PY,f'{ST}/fit.py',WORK,animb,str(A.size),os.path.join(OUT_ROOT,'Metadata','palette.json'),A.profile,A.variants],f'{LOG}/fit.log').strip())
if 'sheets' in stages:
    for v in variants:
        print(sh([PY,f'{ST}/sheets.py',os.path.join(WORK,'pixel',v),OUT_ROOT,A.name,'--variant',v,'--info',os.path.join(WORK,'raw',v,'render_info.json')],f'{LOG}/sheets_{v}.log').strip())
if 'export' in stages:
    sh([PY,f'{ST}/export.py','--',OUT_ROOT,SRC_ROOT,A.name,A.profile,str(A.size)],f'{LOG}/export.log')
print('FACTORY OK',A.name)
