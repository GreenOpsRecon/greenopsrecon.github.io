# Copia los fotogramas renderizados a assets/anim y escribe anim.json (colision en metros + fps).
# Uso: python3 pack.py <salida_render> ; despues: godot --headless --import
import json, shutil, sys, glob, os
R=sys.argv[1]; D='../../assets/anim/'; os.makedirs(D,exist_ok=True)
for f in glob.glob(D+'*.png'): os.remove(f)
m=json.load(open(R+'/anim.json')); COL={'furnace':(2.9,2.6,8),'conveyor_belt':(1.3,3.8,10),'robot_arm':(1.1,1.1,12)}
out=[]
for n,d in m.items():
    wx,wz,fps=COL[n]
    for i in range(d['n']): shutil.copy(f'{R}/{n}_{i}.png',f'{D}{n}_{i}.png')
    out.append(dict(n=n,frames=d['n'],ax=d['ax'],ay=d['ay'],X=d['X'],Z=d['Z'],wx=wx,wz=wz,fps=fps,h=0.0))
json.dump(out,open(D+'anim.json','w'),separators=(',',':'))
