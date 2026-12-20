# Etapa SHEETS + QA: frames pixel -> spritesheets (filas = 8 direcciones, columnas = frames), metadatos JSON, sombra y verificación.
# uso: python3 sheets.py PIXELDIR CHARDIR NAME [--variant unarmed] [--info render_info.json]
import sys, os, json, glob, shutil, hashlib
import numpy as np
from PIL import Image
DIRS=['S','SE','E','NE','N','NW','W','SW']
GROUPS={'Idle':['combat_idle','relaxed_idle'],'Walk':['walk_forward','walk_backward','strafe_left','strafe_right','start_move','stop_move','turn_left','turn_right'],
 'Run':['run','sprint','slide','slide_to_stand'],'Jump':['jump_start','jump_loop','jump_land','double_jump','landing_heavy'],'Dodge':['forward_roll','air_dodge','get_up'],
 'Combat':['melee_attack_1','melee_attack_2','melee_attack_3','melee_combo','heavy_attack','charged_attack','run_attack','air_attack','ranged_aim','ranged_fire','reload','block','hit_reaction','stagger','knockdown','knockback','defeat','victory'],
 'Abilities':['skill_prepare','skill_cast','skill_execute','skill_recover']}
HIT={'melee_attack_1':.43,'melee_attack_2':.41,'melee_attack_3':.43,'heavy_attack':.41,'charged_attack':.55,'run_attack':.40,'air_attack':.48,'skill_execute':.33,'ranged_fire':.12,'melee_combo':.45}
def group_of(a):
    for g,l in GROUPS.items():
        if a in l: return g
    return 'Combat'
def opt(a,k,d): return a[a.index(k)+1] if k in a else d
def run(PIX,CH,NAME,VAR,INFO):
    FR=CH.replace(os.sep+'assets'+os.sep+'characters',os.sep+'characters_src')+'/Frames'   # frames sueltos fuera de res:// (gdignore): no entran en el .pck
    info=json.load(open(INFO)); size=info['size']; piv=info['pivot']; rep=[]; meta={}
    for ad in sorted(glob.glob(PIX+'/*/')):
        an=os.path.basename(ad.rstrip('/')); ai=info['anims'].get(an)
        if ai is None: continue
        n=ai['frames']; dirs=[d for d in DIRS if os.path.isdir(f'{ad}/{d}')]
        fr={d:sorted(glob.glob(f'{ad}/{d}/*.png')) for d in dirs}
        if ai['loop'] and all(len(v)==n for v in fr.values()):   # clip cíclico: quitar fotogramas idénticos consecutivos (evita tartamudeo); la duración se reduce en proporción
            h0=[hashlib.md5(Image.open(f).tobytes()).hexdigest() for f in fr[dirs[0]]]; keep=[i for i in range(n) if i==0 or h0[i]!=h0[i-1]]
            if len(keep)<n: fr={d:[v[i] for i in keep] for d,v in fr.items()}; ai=dict(ai,duration=round(ai['duration']*len(keep)/n,3)); n=len(keep)
        ok=all(len(v)==n for v in fr.values()); rep.append((ok,f'{VAR}/{an}: {n} frames x {len(dirs)} dirs'+('' if ok else ' INCOMPLETO')))
        g=group_of(an); pre='' if VAR=='unarmed' else VAR+'_'
        sheet=Image.new('RGBA',(size*n,size*len(dirs)))
        for r,d in enumerate(dirs):
            for c,f in enumerate(fr[d]):
                im=Image.open(f).convert('RGBA'); sheet.paste(im,(c*size,r*size))
                # QA por frame
                a=np.asarray(im)[...,3]
                if a.max()==0: rep.append((False,f'{VAR}/{an}/{d}/{c}: frame vacío'))
                if a[0].any() or a[-1].any() or a[:,0].any() or a[:,-1].any(): rep.append((False,f'{VAR}/{an}/{d}/{c}: contenido recortado en el borde'))
                if set(np.unique(a))-{0,255}: rep.append((False,f'{VAR}/{an}/{d}/{c}: alfa no binario'))
            # frames individuales
            fd=f'{FR}/{VAR}/{an}/{d}'; os.makedirs(fd,exist_ok=True)
            for c,f in enumerate(fr[d]): shutil.copy(f,f'{fd}/{c:03d}.png')
        sd=f'{CH}/Spritesheets/{g}'; os.makedirs(sd,exist_ok=True); sheet.save(f'{sd}/{pre}{an}.png',optimize=True)
        # duplicados consecutivos (salvo poses mantenidas)
        hs=[hashlib.md5(Image.open(f).tobytes()).hexdigest() for f in fr[dirs[0]]]
        dup=sum(1 for i in range(1,len(hs)) if hs[i]==hs[i-1])
        if dup>0:   # no cíclico = pose mantenida (clave fija en la animación): válido; cíclico = tartamudeo: fallo
            rep.append((not ai['loop'],f'{VAR}/{an}: {dup} frames idénticos consecutivos '+('(pose mantenida, clip no cíclico)' if not ai['loop'] else '(clip cíclico: tartamudeo)')))
        ev=[]
        if an in HIT: ev.append({'frame':int(round(HIT[an]*(n-1))),'name':'hit' if an!='ranged_fire' else 'fire'})
        if an in ('walk_forward','walk_backward','run','sprint','strafe_left','strafe_right'): ev+= [{'frame':0,'name':'step'},{'frame':n//2,'name':'step'}]
        if an in ('jump_land','landing_heavy'): ev.append({'frame':max(0,int(n*0.2)),'name':'land'})
        meta[pre+an]={'group':g,'sheet':f'Spritesheets/{g}/{pre}{an}.png','frames':n,'fps':round(ai['fps'],2),'loop':ai['loop'],'duration':ai['duration'],'frame_size':[size,size],'pivot':piv,**({'pivots':ai['pivots']} if ai.get('pivots') else {}),**({'zoom':ai['zoom']} if ai.get('zoom',1)!=1 else {}),'directions':dirs,'row_order':dirs,'events':ev,'variant':VAR}
    return meta,rep
if __name__=='__main__':
    a=sys.argv[1:]; PIX,CH,NAME=a[:3]; VAR=opt(a,'--variant','unarmed'); INFO=opt(a,'--info',os.path.join(PIX,'..','render_info.json'))
    meta,rep=run(PIX,CH,NAME,VAR,INFO); os.makedirs(CH+'/Metadata',exist_ok=True)
    out=f'{CH}/Metadata/anims_{VAR}.json'; json.dump(meta,open(out,'w'),indent=1)
    open(f'{CH}/Metadata/qa_{VAR}.txt','w').write('\n'.join(('PASS ' if ok else 'FAIL ')+m for ok,m in rep)+'\n')
    bad=[m for ok,m in rep if not ok]; print('SHEETS',len(meta),'anims, QA fallos:',len(bad)); [print(' -',b) for b in bad[:20]]
