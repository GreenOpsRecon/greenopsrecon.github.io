#!/usr/bin/env python3
"""Arte propio de las variantes de arma (stages/weapons.py: DESIGN). Para cada variante: render (mismo montaje y clips que su clase base) -> pixel
(paleta global + tonos de las variantes: Metadata/palette_var.json; la paleta del héroe no se toca) -> fit -> hojas `<variante>_<clip>.png`.
uso: python3 variants.py [id,id,...] [--stages render,pixel,fit,sheets] [--jobs 4]"""
import os, sys, json, subprocess, time
H=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.dirname(os.path.dirname(H)); ST=H+'/stages'; PY=sys.executable
OUT=ROOT+'/assets/characters/Eclipse'; SRC=ROOT+'/characters_src/Eclipse'; WORK=SRC+'/work'; BL=SRC+'/Animations3D/animated.blend'; PROF=H+'/profiles/humanoid_apose.json'
sys.path.insert(0,ST)
SWORD='combat_idle,walk_forward,walk_backward,strafe_left,strafe_right,run,sprint,melee_attack_1,melee_attack_2,melee_attack_3,heavy_attack,charged_attack,run_attack,air_attack,block,forward_roll,skill_prepare,skill_cast,skill_execute,skill_recover,hit_reaction'
PISTOL='combat_idle,walk_forward,walk_backward,strafe_left,strafe_right,run,sprint,ranged_aim,ranged_fire,reload,air_attack,block,forward_roll,skill_prepare,skill_cast,skill_execute,skill_recover,hit_reaction'
CLIPS={'pistol':PISTOL}
a=sys.argv[1:]; ids=[x for x in (a[0].split(',') if a and not a[0].startswith('--') else []) if x]
import re; src=open(ST+'/weapons.py').read(); allids=re.findall(r"'(\w+)':\('(\w+)',",src.split('DESIGN=')[1].split('CORD=')[0])
ids=ids or [i for i,_ in allids]; base=dict(allids)
stages=(a[a.index('--stages')+1] if '--stages' in a else 'render,pixel,fit,sheets').split(','); jobs=int(a[a.index('--jobs')+1]) if '--jobs' in a else 4
def sh(cmd,log):
    r=subprocess.run(cmd,stdout=open(log,'w'),stderr=subprocess.STDOUT)
    if r.returncode: sys.exit('FALLO '+' '.join(cmd[:3])+' (ver '+log+')')
os.makedirs(WORK+'/logs',exist_ok=True); L=WORK+'/logs'
PALV=OUT+'/Metadata/palette_var.json'
if not os.path.exists(PALV):   # paleta global + tres tonos (sombra/base/luz) de cada color de las variantes
    pal=json.load(open(OUT+'/Metadata/palette.json'))['colors']
    for k,v in __import__('weapons').PAL.items():
        if k in ('white','steel','dark','orange','brown','cyan'): continue
        for f in (.45,.75,1.0): pal.append([min(255,int(c*255*f)) for c in v[:3]])
    json.dump({'colors':pal},open(PALV,'w')); print('paleta',len(pal))
if 'render' in stages:
    ps=[]
    for v in ids:
        cmd=[PY,ST+'/render.py','--',BL,f'{WORK}/raw/{v}','--size','224','--variant',v,'--profile',PROF,'--anims',CLIPS.get(base[v],SWORD)]
        ps.append(subprocess.Popen(cmd,stdout=open(f'{L}/render_{v}.log','w'),stderr=subprocess.STDOUT))
        while sum(p.poll() is None for p in ps)>=jobs: time.sleep(2)
    for p in ps:
        if p.wait(): sys.exit('FALLO render')
if 'pixel' in stages:
    ps=[subprocess.Popen([PY,ST+'/pixel.py',f'{WORK}/raw/{v}',f'{WORK}/pixel/{v}','--size','224','--palette',PALV],stdout=open(f'{L}/pixel_{v}.log','w'),stderr=subprocess.STDOUT) for v in ids]
    for p in ps:
        if p.wait(): sys.exit('FALLO pixel')
if 'fit' in stages: sh([PY,ST+'/fit.py',WORK,BL,'224',PALV,PROF,','.join(ids)],f'{L}/fit_var.log')
if 'sheets' in stages:
    for v in ids: sh([PY,ST+'/sheets.py',f'{WORK}/pixel/{v}',OUT,'Eclipse','--variant',v,'--info',f'{WORK}/raw/{v}/render_info.json'],f'{L}/sheets_{v}.log')
if 'merge' in stages or 'sheets' in stages:   # añade las animaciones de las variantes a Metadata/character.json (el resto queda intacto)
    cj=OUT+'/Metadata/character.json'; m=json.load(open(cj))
    for v in ids: m['animations'].update(json.load(open(f'{OUT}/Metadata/anims_{v}.json')))
    json.dump(m,open(cj,'w'),indent=1)
print('OK',ids)
