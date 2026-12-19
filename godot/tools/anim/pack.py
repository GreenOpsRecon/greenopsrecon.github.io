# Copia los fotogramas renderizados a assets/anim y escribe anim.json (colision en metros + fps).
# Uso: python3 pack.py <salida_render> ; despues: godot --headless --import
import json, shutil, sys, glob, os
R=sys.argv[1]; D='../../assets/anim/'; os.makedirs(D,exist_ok=True)
for f in glob.glob(D+'*.png'): os.remove(f)
m=json.load(open(R+'/anim.json')); COL={'furnace':([[4.4,1.2,2.9,2.6]],8),'forge_line':([[4.4,4.3,1.3,3.8],[2.4,4.3,1.1,1.1]],12)}   # rectangulos de colision (X,Z,ancho,fondo) y fps
out=[]
for n,d in m.items():
    if n not in COL: continue
    rects,fps=COL[n]
    for i in range(d['n']): shutil.copy(f'{R}/{n}_{i}.png',f'{D}{n}_{i}.png')
    out.append(dict(n=n,frames=d['n'],ax=d['ax'],ay=d['ay'],X=d['X'],Z=d['Z'],rects=rects,fps=fps))
json.dump(out,open(D+'anim.json','w'),separators=(',',':'))
