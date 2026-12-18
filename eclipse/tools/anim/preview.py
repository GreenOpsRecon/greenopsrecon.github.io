# Vista previa (sin GPU): vuelca las posiciones de las articulaciones y las dibuja como figura de palos con PIL (python3 del sistema).
# Uso: /tmp/eclipse_bv/bin/python preview.py -- <clip> <frames> <etiqueta>   (genera /tmp/fo/anim/<etiqueta>.json)  y luego  python3 preview.py draw <etiqueta>
import sys,os,json
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
HERO='/home/user/greenopsrecon.github.io/eclipse/assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb'
CH=[['pelvis','spine_01','spine_02','spine_03','neck','head'],['spine_03','clavicle_R','upperarm_R','forearm_R','hand_R'],['spine_03','clavicle_L','upperarm_L','forearm_L','hand_L'],['pelvis','thigh_R','calf_R','foot_R'],['pelvis','thigh_L','calf_L','foot_L']]
if sys.argv[1]=='draw':
    from PIL import Image,ImageDraw
    tag=sys.argv[2]; D=json.load(open(f'/tmp/fo/anim/{tag}.json')); n=len(D); W=300; im=Image.new('RGB',(W*n,W*2),(30,34,44)); dr=ImageDraw.Draw(im)
    for i,f in enumerate(D):
        for v,(ax,ay) in enumerate(((0,2),(1,2))):   # vista lateral (y,z) y frontal (x,z)
            for ci,ch in enumerate(CH):
                pts=[(i*W+W/2+(-f['p'][b][0] if v==1 else -f['p'][b][1])*130, v*W+W*.62-f['p'][b][2]*130) for b in ch]; dr.line(pts,fill=(255,200,80) if ci==1 else (120,200,255) if ci==2 else (200,200,200),width=3)
            h=f['p']['hand_R']; bl=f['bl']; L=1.5; a=((-h[0] if v==1 else -h[1]),h[2]); b=((-(h[0]+bl[0]*L) if v==1 else -(h[1]+bl[1]*L)),h[2]+bl[2]*L)
            dr.line([(i*W+W/2+a[0]*130,v*W+W*.62-a[1]*130),(i*W+W/2+b[0]*130,v*W+W*.62-b[1]*130)],fill=(255,90,120),width=3)
            dr.text((i*W+6,v*W+4),f"{f['n']} f{f['fr']} {'lado' if v==0 else 'frente'}",fill=(255,255,255))
    im.save(f'/tmp/fo/anim/{tag}.png'); sys.exit()
import engine, clips as C
a=sys.argv[sys.argv.index('--')+1:]; name=a[0]; frames=[int(x) for x in a[1].split(',')]; tag=a[2]; out=[]
def cb(nm,fr,n,A):
    P=A.pose.bones; out.append({'n':nm,'fr':fr,'p':{b:list(P[b].head) for ch in CH for b in ch},'bl':list(P['hand_R'].matrix.to_3x3().normalized()@__import__('mathutils').Vector((0,1,0)))})
os.makedirs('/tmp/fo/anim',exist_ok=True)
engine.build(HERO,[c for c in C.CLIPS if c['name']==name],None,preview={'setup':lambda A:None,'cb':cb,name:frames})
json.dump(out,open(f'/tmp/fo/anim/{tag}.json','w'))
