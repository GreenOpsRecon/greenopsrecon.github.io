# Retratos de los personajes que hablan por radio (busto 3D procedural -> pixel art 96x96). uso: python3 faces.py RAWDIR [id,id]  -> assets/icons/faces/<id>.png
from kit import *
import numpy as np
from PIL import Image
RAW=sys.argv[1]; ROOT=os.path.abspath(os.path.join(HERE,'..','..')); OUT=f'{ROOT}/assets/icons/faces'; os.makedirs(RAW,exist_ok=True); os.makedirs(OUT,exist_ok=True)
INK=M((.07,.06,.10)); WHT=M((.97,.97,1),.25)
def eyes(c,brow,h=.13,ang=.12,z=.06):
    for s in(-1,1):
        sph((s*.17,-.43,z),.105,WHT,(1,.35,h/.115),2); sph((s*.165,-.468,z-.005),.068,M(c,.5),(1,.3,1.25),2); sph((s*.165,-.487,z-.005),.034,INK,(1,.3,1.3),2); sph((s*.165+.025,-.497,z+.035),.018,WHT,(1,.3,1),1)
        tube([(s*.06,-.485,z+h*.85),(s*.17,-.485,z+h*1.12),(s*.29,-.43,z+h*.72)],[.014,.024,.012],INK,6); tube([(s*.06,-.49,z+.20-ang*.35),(s*.18,-.485,z+.225),(s*.30,-.42,z+.19+ang*.25)],[.022,.026,.010],M(brow),6)
def head(sk,mouth=(.62,.25,.24),beard=None):
    m=M(sk); sph((0,0,.10),.50,m,(.92,.95,1.0),4); sph((0,-.10,-.20),.36,m,(.95,.95,1.0),4); sph((0,-.14,-.46),.13,m,(1.1,.9,.75),3); cyl((0,.05,-.62),.17,.5,M(tuple(v*.82 for v in sk)),seg=18,smooth=True)
    tube([(0,-.50,.02),(0,-.545,-.10)],[.022,.036],M(tuple(v*.88 for v in sk)),8); tube([(-.075,-.462,-.275),(0,-.478,-.285),(.075,-.462,-.270)],[.010,.017,.010],M(mouth),6); [sph((s*.47,.02,-.02),.10,m,(.5,.8,1.2),2) for s in(-1,1)]
def lock(pts,r,m): tube(pts,[r*k for k in([.55,1,.8,.12] if len(pts)==4 else [.7,1,.1])],m,7)
def torso(c1,c2,w=1.0,col=None):
    m=M(c1); sph((0,.08,-1.18),.62,m,(1.25*w,.72,.75),3); [sph((s*.62*w,.08,-1.05),.27,M(c2),(1,1,.85),3) for s in(-1,1)]
    if col: torus((0,.03,-.74),.25,.075,M(col),(.12,0,0),24,8)
def iria():   # comandante: melena corta cobriza, cicatriz, armadura blanca y naranja
    head((.80,.55,.42)); eyes((.95,.58,.15),(.42,.15,.08),.11,.30); H=M((.72,.26,.12)); H2=M((.86,.36,.15)); sph((0,.12,.22),.53,H,(1.0,.95,.95),3)
    for k in range(7): a=-.95+k*.32; lock([(a*.30,-.18,.66),(a*.42,-.44,.50),(a*.50+.05,-.50,.28+.05*abs(k-3))],.10,H2 if k%2 else H)
    for s in(-1,1): lock([(s*.42,.0,.45),(s*.55,-.10,.12),(s*.55,-.12,-.18),(s*.42,-.22,-.42)],.13,H); lock([(s*.40,.18,.30),(s*.58,.12,-.05),(s*.62,.10,-.40),(s*.55,.02,-.62)],.14,H2)
    tube([(.10,-.505,.24),(.21,-.50,.06),(.24,-.455,-.12)],[.008,.013,.006],M((.98,.78,.68)),5); torso((.88,.90,.94),(.93,.50,.14),1.05,(.20,.24,.34)); [box((s*.22,-.36,-1.02),(.10,.10,.34),M((.93,.50,.14)),(0,0,0),.03) for s in(-1,1)]; sph((0,-.40,-1.0),.09,M((1,.75,.3),1.6),sub=2)
def nenu():   # archivista: capucha violeta, gafas redondas, trenza plateada
    head((.94,.80,.72)); eyes((.55,.30,.95),(.70,.68,.80),.13,-.10); H=M((.86,.86,.95)); C=M((.34,.20,.52)); C2=M((.95,.80,.38))
    sph((0,.16,.16),.66,C,(.98,.86,1.08),4); torus((0,-.13,.10),.56,.07,C,(pi/2-.12,0,0),32,8,(.93,1,1.12)); torus((0,-.17,.10),.54,.022,C2,(pi/2-.12,0,0),32,6,(.93,1,1.12))
    for k,x in enumerate((-.30,-.16,.0,.14,.28)): lock([(x*.8,-.14,.56),(x*1.05,-.36,.46),(x*1.2+.03,-.42,.27+.05*(k%2))],.085,H)
    for s in(-1,1): torus((s*.17,-.50,.05),.135,.016,C2,(pi/2,0,0),24,6)
    tube([(-.05,-.51,.06),(.05,-.51,.06)],.012,C2,6); [sph((.40-.02*k,-.26-.03*k,-.30-.13*k),.095,H,(1,1,.8),2) for k in range(6)]; torso((.34,.20,.52),(.42,.26,.62),1.0,(.95,.80,.38)); shard((0,-.40,-1.05),.08,.26,M((.75,.5,1),1.8))
def zahra():   # chatarrera de Sahir: turbante, gafas de soldador en la frente, sonrisa ladeada
    head((.52,.34,.22),(.85,.80,.76)); eyes((.20,.85,.75),(.12,.08,.07),.12,.02); T=M((.90,.62,.22)); T2=M((.78,.36,.16)); H=M((.10,.07,.08))
    for k in range(5): torus((0,.06,.30+.085*k),.50-.055*k,.095,T if k%2==0 else T2,(-.22+.10*(k%2),.10*(k%3-1),0),30,8)
    sph((0,.10,.55),.34,T,(1,1,.8),3); [lock([(s*.40,-.12,.22),(s*.50,-.20,.02),(s*.46,-.24,-.24)],.07,H) for s in(-1,1)]; box((0,-.36,.36),(.74,.06,.07),M((.22,.18,.18)),(.25,0,0),.02)
    for s in(-1,1): cyl((s*.19,-.46,.37),.135,.13,M((.62,.46,.26),metal=.3),seg=18,rot=(pi/2+.25,0,0),bev=.02); cyl((s*.19,-.535,.355),.095,.02,M((.30,.95,.85),1.2),seg=18,rot=(pi/2+.25,0,0))
    tube([(.02,-.482,-.285),(.10,-.468,-.262),(.15,-.44,-.225)],[.012,.016,.006],M((.30,.12,.10)),6); torso((.62,.46,.30),(.45,.33,.24),.95); [torus((0,.0,-.70-.09*k),.32+.05*k,.10,T2 if k%2 else T,(.16,.05*k,0),26,8) for k in range(3)]
def brim():   # doctora de la Boreal: parka con pelo blanco, pelo negro azulado, escarcha en las pestañas
    head((.88,.74,.68)); eyes((.35,.75,1),(.12,.16,.28),.105,-.28); H=M((.12,.17,.30)); F=M((.92,.95,1)); P=M((.20,.44,.66)); sph((0,.14,.22),.54,H,(1,.95,.98),3); sph((0,.26,.10),.70,P,(1,.80,1.05),3)
    for k in range(18): a=2*pi*k/18; sph((.60*sin(a),-.06-.04*(k%2),.10+.68*cos(a)),.145,F,(1,1,1),2,.18,k,smooth=False)
    for k,x in enumerate((-.34,-.20,-.04,.14,.32)): lock([(x*.5,-.22,.62),(x*1.0,-.45,.42),(x*1.35,-.44,.14+.10*abs(k-2)*-.4+.06)],.105,H)
    [tube([(s*.10+.05*s*k,-.50,.13+.01*k),(s*.10+.06*s*k,-.53,.17)],[.008,.003],F,4) for s in(-1,1) for k in range(4)]; torso((.20,.44,.66),(.26,.52,.74),1.12); [sph((.36*sin(a),-.12-.26*cos(a),-.72),.15,F,(1,1,.9),2,.18,k,smooth=False) for k,a in enumerate([-1.6,-1.0,-.4,.2,.8,1.4])]; box((.30,-.46,-1.08),(.20,.05,.12),M((1,.62,.2),.6),bev=.01)
def bruno():   # maestro forjador: barba trenzada roja, calva con runas, ojo mecánico
    head((.86,.60,.46)); eyes((.45,.30,.16),(.62,.24,.10),.10,.35); B=M((.74,.30,.12)); B2=M((.88,.42,.16)); G=M((.85,.65,.30),metal=.3)
    for r in range(3):
        for k in range(7): a=-1.15+k*.383; x=.40*sin(a); y=-.12-.32*cos(a); lock([(x*1.0,y,-.20-.08*r),(x*1.12,y-.06,-.38-.10*r),(x*.8,y-.10,-.58-.12*r+.05*abs(k-3))],.12,B2 if (k+r)%2 else B)
    [lock([(0,-.50,-.17),(s*.13,-.53,-.21),(s*.28,-.48,-.30)],.075,B2) for s in(-1,1)]; [sph((s*.13,-.52,-.80-.12*k),.09-.008*k,B if k%2 else B2,sub=2) for s in(-1,1) for k in range(4)]; [torus((s*.13,-.52,-.90),.085,.025,G) for s in(-1,1)]
    cyl((.175,-.49,.055),.15,.10,G,seg=16,rot=(pi/2,0,0),bev=.02); cyl((.175,-.55,.055),.10,.03,M((.12,.10,.12)),seg=16,rot=(pi/2,0,0)); sph((.175,-.565,.055),.055,M((1,.45,.12),2.6),(1,.4,1),2)
    [box((-.18+.12*k,-.40+.03*k,.42),(.03,.03,.12),M((1,.6,.2),1.8),(-.6,.3*(k-1),0),0) for k in range(3)]; torso((.36,.24,.18),(.52,.52,.58),1.35,(.30,.20,.15)); [box((s*.62,-.18,-.92),(.34,.34,.10),G,(0,s*.4,0),.03) for s in(-1,1)]
def sexta():   # jardinera autómata de Aetheris: porcelana, grietas de oro, flor en la sien, tres pares de ojos
    P=M((.93,.92,.98),rough=.3); G=M((1,.80,.36),.3); L=M((.55,.95,1),2.2); V_=M((.36,.28,.62)); sph((0,0,.12),.50,P,(.88,.9,1.08),4); sph((0,-.10,-.20),.34,P,(.90,.92,1.1),4); cyl((0,.05,-.62),.11,.5,V_,seg=14); [torus((0,.05,-.56-.10*k),.135,.028,G) for k in range(3)]
    for s in(-1,1):
        for k,(x,z,r) in enumerate(((.17,.02,.072),(.20,.18,.052),(.18,.31,.036))): sph((s*x,-.455+.03*k,z),r,L,(1.25,.35,.75),2)
        tube([(s*.44,-.02,.30),(s*.70,.02,.55),(s*.74,.04,.92)],[.05,.035,.006],G,7); lock([(s*.40,.12,.36),(s*.56,.12,.05),(s*.58,.10,-.32),(s*.46,.02,-.66)],.13,V_)
    sph((0,.16,.26),.51,V_,(.98,.92,1.0),3); torus((0,.30,.30),.78,.03,G,(pi/2,0,0),40,6); torus((0,.30,.30),.66,.015,L,(pi/2,0,0),40,5); [tube(q,[.010,.014,.004],G,5) for q in([(-.05,-.48,.40),(.02,-.50,.20),(-.04,-.49,.06)],[(-.30,-.36,-.05),(-.20,-.43,-.18),(-.22,-.40,-.30)])]
    tube([(-.06,-.442,-.27),(0,-.452,-.28),(.06,-.442,-.27)],.010,V_,5); [sph((.40+.12*cos(a),-.30-.05,.34+.12*sin(a)),.085,M((1,.62,.86)),(1,.5,1),2) for a in[2*pi*k/5 for k in range(5)]]; sph((.40,-.40,.34),.055,G,sub=2); torso((.93,.92,.98),(.36,.28,.62),.86,(1,.80,.36)); sph((0,-.40,-1.0),.10,L,sub=2)
def oraculo():   # holograma de la nave: un eclipse con párpados de luz
    C=M((.30,.95,1),2.0); C2=M((.20,.55,.85),.9); D=M((.03,.06,.12)); G=M((1,.80,.35),2.2); sph((0,0,-.10),.46,D,sub=4); torus((0,-.02,-.10),.50,.05,G,(pi/2,0,0),48,8); torus((0,.05,-.10),.70,.022,C,(pi/2,.0,0),48,6); torus((0,.05,-.10),.84,.012,C2,(pi/2,0,0),48,5)
    sph((0,-.42,-.10),.12,C,(1.9,.4,.75),3); sph((0,-.47,-.10),.05,D,(1,.4,1.3),2)
    for k in range(12): a=2*pi*k/12; box((.84*cos(a),.05,-.10+.84*sin(a)),(.10,.02,.03),C if k%3==0 else C2,(0,-a,0),0)
    for k in range(5): box((0,.02,-1.02-.09*k),(1.1-.22*k,.02,.03),C2,bev=0)
F={'iria':iria,'nenu':nenu,'zahra':zahra,'brim':brim,'bruno':bruno,'sexta':sexta,'oraculo':oraculo}
BG={'iria':((.30,.16,.08),(.08,.07,.13)),'nenu':((.24,.14,.38),(.06,.05,.12)),'zahra':((.42,.28,.12),(.12,.07,.08)),'brim':((.16,.36,.52),(.05,.08,.16)),'bruno':((.42,.14,.06),(.10,.04,.06)),'sexta':((.30,.26,.52),(.08,.07,.18)),'oraculo':((.05,.20,.28),(.02,.04,.09))}
for i in (sys.argv[2].split(',') if len(sys.argv)>2 else F):
    sc=scene(32,2.4,.75); INK=M((.07,.06,.10)); WHT=M((.97,.97,1),.25); F[i](); cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=1.95; d=Vector((-.42 if i!='oraculo' else 0,-1,.10)).normalized(); cam.location=d*10+Vector((0,0,-.20)); cam.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    for e,c,v in((2.9,(1,.94,.86),(-.55,-1,.32)),(1.8,BG[i][0] if i!='oraculo' else (.3,.8,1),(.9,.5,.3))): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=.9; o=bpy.data.objects.new("s",l); sc.collection.objects.link(o); o.rotation_euler=Vector(v).to_track_quat('Z','Y').to_euler()
    sc.render.resolution_x=sc.render.resolution_y=384; sc.render.resolution_percentage=100; shot(sc,f'{RAW}/{i}.png'); n=96
    im=Image.open(f'{RAW}/{i}.png').convert('RGBa').resize((n,n),Image.BOX).convert('RGBA'); a=np.asarray(im).astype(float); m=a[...,3]>110; f=a[...,:3].copy(); f=(f-f.mean(2,keepdims=True))*1.15+f.mean(2,keepdims=True); f[~m]=f[m].mean(0)
    q=np.asarray(Image.fromarray(np.clip(f,0,255).astype(np.uint8)).quantize(36,Image.Quantize.MEDIANCUT,dither=Image.Dither.NONE).convert('RGB')); p=np.pad(m,1); nb=p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]
    t=(np.arange(n)//8*8/n)[:,None,None]; c0,c1=(np.array(c)*255 for c in BG[i]); o=np.broadcast_to(c0*(1-t)+c1*t,(n,n,3)).copy(); o[nb&~m]=(12,12,22); o[m]=q[m]; Image.fromarray(o.astype(np.uint8)).save(f'{OUT}/{i}.png'); print(i)
