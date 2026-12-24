# Retratos de los personajes que hablan por radio (busto 3D procedural -> pixel art 96x96). Hoja 4x4: filas = gesto (neutro, alegre, serio, preocupado), columnas = normal, boca entreabierta, boca abierta, ojos cerrados.
# uso: python3 faces.py RAWDIR [id,id] [gestos 0123]  (dibuja)  ·  python3 faces.py RAWDIR ids pack  -> assets/icons/faces/<id>.png
from kit import *
from kit import _new
import numpy as np
from PIL import Image
RAW=sys.argv[1]; ROOT=os.path.abspath(os.path.join(HERE,'..','..')); OUT=f'{ROOT}/assets/icons/faces'; os.makedirs(RAW,exist_ok=True); os.makedirs(OUT,exist_ok=True)
def lab(c):
    c=np.asarray(c,float)/255; c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4); x=c@np.array([[.4124,.2126,.0193],[.3576,.7152,.1192],[.1805,.0722,.9505]])/[.9505,1,1.089]; f=np.where(x>.008856,np.cbrt(x),7.787*x+16/116); return np.stack([116*f[...,1]-16,500*(f[...,0]-f[...,1]),200*(f[...,1]-f[...,2])],-1)
def palette(px,k,it=24,seed=0):
    """k colores repartidos por tono, no solo por superficie (los detalles pequeños conservan el suyo)"""
    q=(px//10).astype(int); _,ix,cn=np.unique(q,axis=0,return_index=True,return_counts=True); P=px[ix]; w=cn**.55; X=lab(P); R=np.random.default_rng(seed); C=[X[np.argmax(w)]]
    for _ in range(k-1): d=np.min([((X-c)**2).sum(1) for c in C],0)*w; C.append(X[np.argmax(d)])
    C=np.array(C)
    for _ in range(it):
        g=((X[:,None]-C[None])**2).sum(2).argmin(1)
        for j in range(k):
            m=g==j
            if m.any(): C[j]=np.average(X[m],axis=0,weights=w[m])
    out=[]
    for j in range(k):
        m=g==j
        if m.any(): out.append(np.average(P[m],axis=0,weights=w[m]))
    return np.array(out).round()
def snap(c,pal): X=lab(c.reshape(-1,3)); L=lab(pal); return ((X[:,None]-L[None])**2).sum(2).argmin(1).reshape(c.shape[:2])
INK=M((.07,.06,.10)); WHT=M((.97,.97,1),.25)
def dk(c,k): return tuple(max(0,min(1,v*k)) for v in c)
def fuse(objs,m,vox=.022,it=7):
    """une varias formas en una sola piel continua (sin costuras entre esferas)"""
    bm=bmesh.new()
    for o in objs: me=o.data.copy(); me.transform(o.matrix_basis); bm.from_mesh(me); bpy.data.objects.remove(o)
    o=_new(bm,m,True); r=o.modifiers.new('r','REMESH'); r.mode='VOXEL'; r.voxel_size=vox; r=o.modifiers.new('s','SMOOTH'); r.factor=.5; r.iterations=it
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data=me; [setattr(q,'use_smooth',True) for q in me.polygons]; return o
GEST=[dict(),dict(sm=.9,br=.022,sq=.88),dict(an=.36,br=-.030,sm=-.8,sq=.92),dict(an=-.60,br=.016,sm=-.6)]; E=dict(an=0,br=0,sm=0,sq=1,o=0,b=0)   # gesto y fotograma que se dibuja: cejas, boca y párpados
def gape(w,y,z,c):
    """boca abierta: hueco oscuro, dientes y labio inferior"""
    d=.10*E['o']; sph((0,y,z-d*.55),w,M((.20,.05,.07)),(1,.10,(.014+d*.55)/w),3); sph((0,y-.008,z-.012),w*.72,WHT,(1,.08,.17),2); tube([(-w,y+.01,z-.004),(-w*.6,y-.012,z-d*.80),(0,y-.018,z-.018-d),(w*.6,y-.012,z-d*.80),(w,y+.01,z-.004)],[.006,.014,.018,.014,.006],M(tuple(min(1,v*1.18+.03) for v in c)),7)
def eyes(c,brow,h=.13,ang=.12,z=.06,sk=None):
    h*=E['sq']; ang+=E['an']; zb=z+E['br']-.012*E['b']
    for s in(-1,1):
        if E['b']: sph((s*.17,-.425,z),.116,M(sk or (.8,.7,.6)),(1.02,.36,h/.112),3); tube([(s*.055,-.468,z-h*.10),(s*.11,-.484,z-h*.42),(s*.18,-.484,z-h*.55),(s*.26,-.450,z-h*.38),(s*.305,-.412,z-h*.08)],[.008,.014,.018,.016,.006],INK,7)
        else: sph((s*.17,-.425,z),.112,WHT,(1,.35,h/.112),3); sph((s*.165,-.460,z-.004),.070,M(dk(c,.42),.2),(1,.3,1.22),3); sph((s*.165,-.468,z-.012),.056,M(c,.55),(1,.3,1.18),3); sph((s*.165,-.473,z-.038),.036,M(tuple(min(1,v*1.25+.12) for v in c),.9),(1,.3,.62),2); sph((s*.165,-.484,z-.002),.030,INK,(1,.3,1.35),2); sph((s*.165+.026,-.494,z+.036),.019,WHT,(1,.3,1),1)
        if not E['b']: tube([(s*.055,-.470,z+h*.55),(s*.10,-.487,z+h*.93),(s*.18,-.485,z+h*1.08),(s*.26,-.450,z+h*.82),(s*.305,-.412,z+h*.62)],[.010,.018,.024,.022,.006],INK,7)   # pestaña con rabillo
        if sk: tube([(s*.09,-.468,z-h*.80),(s*.18,-.468,z-h*.98),(s*.26,-.430,z-h*.72)],[.005,.010,.005],M(dk(sk,.66)),6); tube([(s*.08,-.470,z+h*1.28),(s*.18,-.468,z+h*1.46),(s*.27,-.425,z+h*1.16)],[.004,.009,.004],M(dk(sk,.72)),6)   # párpado
        tube([(s*.065,-.485,zb+.205-ang*.30),(s*.13,-.492,zb+.232-ang*.12),(s*.20,-.478,zb+.240+ang*.06),(s*.305,-.415,zb+.200+ang*.16)],[.018,.027,.022,.007],M(brow),7)
def head(sk,mouth=(.62,.25,.24),smile=0.0):
    smile+=E['sm']
    m=M(sk); D=M(dk(sk,.70)); fuse([sph((0,0,.10),.50,m,(.92,.95,1.0),4),sph((0,-.10,-.18),.36,m,(.95,.95,1.0),4),sph((0,-.17,-.445),.115,m,(1.1,.95,.80),3),*[sph((s*.21,-.315,-.12),.105,m,(1,.70,.72),3) for s in(-1,1)],tube([(-.26,-.405,.185),(0,-.455,.170),(.26,-.405,.185)],[.045,.052,.045],m,8),tube([(0,-.44,.12),(0,-.495,.00),(0,-.535,-.085)],[.030,.034,.046],m,10),*[sph((s*.040,-.485,-.105),.034,m,(1,1,.8),2) for s in(-1,1)],sph((0,-.440,-.27),.085,m,(1.2,.55,.75),3)],m)
    cyl((0,.05,-.62),.165,.5,M(dk(sk,.82)),r2=.150,seg=22,smooth=True)
    for s in(-1,1):
        sph((s*.47,.03,-.01),.105,m,(.42,.75,1.25),3); sph((s*.495,.005,.0),.062,D,(.35,.62,1.25),2); sph((s*.032,-.518,-.135),.013,D,(1.2,1,.7),1)
    w=.092; L=M(mouth); tube([(-w,-.462,-.268+(.010*smile if E['sm']==0 else .052*smile)),(-.040,-.496,-.262),(0,-.500,-.270),(.040,-.496,-.262),(w,-.462,-.268+.046*smile)],[.006,.017,.015,.017,.006],L,7)
    if E['o']: gape(w*.88,-.502,-.272,mouth); return
    tube([(-w*.72,-.474,-.290+.008*smile),(0,-.500,-.306),(w*.72,-.474,-.290+.030*smile)],[.007,.021,.007],M(tuple(min(1,v*1.18+.03) for v in mouth)),7); tube([(-w*1.02,-.470,-.279+(.012*smile if E['sm']==0 else .058*smile)),(0,-.508,-.287),(w*1.02,-.470,-.279+.046*smile)],[.005,.008,.005],M(dk(mouth,.40)),6)
def lock(pts,r,m): tube(pts,[r*k for k in([.55,1,.8,.12] if len(pts)==4 else [.7,1,.1])],m,8)
def bz(*q,n=8):
    """curva suave por 3 o 4 puntos de control"""
    q=[Vector(v) for v in q]; o=[]
    for i in range(n+1):
        w=q
        while len(w)>1: w=[a.lerp(b,i/n) for a,b in zip(w,w[1:])]
        o.append(w[0])
    return o
def strand(r,m,*q,n=8,tip=.10): tube(bz(*q,n=n),[r*(.65+.35*min(1,4*i/n))*(1-(1-tip)*max(0,(i/n-.35)/.65)**1.6) for i in range(n+1)],m,8)
def braid3(q,r,ms,turns=4,seg=34):
    """trenza de tres cabos por la polilínea q"""
    P=bz(*q,n=seg)
    for c in range(3): tube([P[i]+Vector((sin(2*pi*(turns*i/seg+c/3))*r*.75*(1-.35*i/seg),cos(4*pi*(turns*i/seg+c/3))*r*.30,0)) for i in range(seg+1)],[r*.62*(1-.40*i/seg) for i in range(seg+1)],ms[c%len(ms)],8)
def torso(c1,c2,w=1.0,col=None):
    m=M(c1); fuse([sph((0,.08,-1.18),.60,m,(1.22*w,.70,.75),4),*[sph((s*.60*w,.08,-1.06),.24,m,(1,1,.85),3) for s in(-1,1)],tube([(-.52*w,.07,-.93),(0,.06,-.78),(.52*w,.07,-.93)],[.12,.17,.12],m,12)],m,.03,8); [sph((s*.64*w,.07,-1.06),.255,M(c2),(1,1,.90),4) for s in(-1,1)]
    if col: torus((0,.03,-.745),.25,.070,M(col),(.12,0,0),30,10); torus((0,.02,-.695),.235,.016,M(dk(col,.70)),(.12,0,0),30,6)
def pad(x,w,c,rim,n=3,r=.285):
    """hombrera de láminas solapadas con canto"""
    for k in range(n): z=-1.00-.085*k; q=r*(1-.07*k); sph((x*(1+.045*k),.05,z),q,M(c if k%2==0 else dk(c,.86)),(1,1,.62),4); torus((x*(1+.045*k),.05,z-.030),q*.985,.017,M(rim),(0,0,0),34,6)
def iria():   # comandante: melena corta cobriza, cicatriz, armadura blanca y naranja
    SK=(.80,.55,.42); head(SK,(.66,.28,.24)); eyes((.95,.58,.15),(.42,.15,.08),.112,.20,sk=SK); T=[M(c) for c in((.72,.26,.12),(.86,.36,.15),(.60,.19,.09),(.94,.46,.20))]; sph((0,.13,.21),.535,T[2],(1.0,.95,.97),4); sph((0,.10,.40),.44,T[0],(1.0,1,.98),4); [strand(.10,T[k%4],(.02,.05,.80),(-.20+.08*k,.10,.94),(-.40+.16*k,.16,.86),(-.60+.24*k,.20,.50)) for k in range(6)]
    for k in range(9): a=-1.15+k*.30; j=abs(k-4); strand(.112,T[(1,0,3,0)[k%4]],(a*.22,-.10,.72),(a*.40,-.50,.68),(a*.46,-.56,.45),(a*.48+.06,-.480,.300-.022*j*j+.045*(k%2)))   # flequillo de puntas
    for s in(-1,1):
        for k in range(4): u=k/3; strand(.125,T[(k+(s>0))%3],(s*.22,-.14+.50*u,.64),(s*.57,-.18+.56*u,.52),(s*(.50+.03*k),-.14+.52*u,.04),(s*(.52+.05*(k%2)),-.18+.48*u,-.30-.13*(k%2)-.04*k))
        strand(.085,T[3],(s*.36,-.26,.44),(s*.52,-.34,.22),(s*.47,-.27,-.06),(s*.56,-.29,-.24)); strand(.070,T[1],(s*.40,-.22,.34),(s*.51,-.30,.12),(s*.45,-.29,-.12),(s*.43,-.32,-.30))
    for k in range(6): x=-.35+.14*k; strand(.13,T[k%3],(x*.45,.14,.72),(x*1.3,.80,.62),(x*1.3,.60,-.20),(x*1.35,.42,-.58))
    tube(bz((.105,-.500,.245),(.19,-.530,.10),(.245,-.440,-.13)),[.004,.008,.011,.012,.012,.012,.011,.008,.004],M((.98,.78,.68)),6); torso((.88,.90,.94),(.88,.90,.94),1.05,(.20,.24,.34)); O=(.93,.50,.14); [pad(s*.66,1,O,(1,.78,.42)) for s in(-1,1)]
    [box((s*.21,-.365,-1.04),(.085,.10,.36),M(O),(-.10,0,0),.03) for s in(-1,1)]; tube(bz((-.40,-.27,-.86),(0,-.56,-.96),(.40,-.27,-.86)),.012,M((.60,.64,.72)),6); torus((0,-.405,-1.0),.098,.020,M((1,.78,.42)),(pi/2-.10,0,0),24,8); sph((0,-.40,-1.0),.080,M((1,.75,.3),1.6),(1,.6,1),3)
def nenu():   # archivista: capucha violeta, gafas redondas, trenza plateada
    SK=(.94,.80,.72); head(SK,(.70,.34,.42),.4); eyes((.55,.30,.95),(.70,.68,.80),.128,-.10,sk=SK); H=[M(c) for c in((.86,.86,.95),(.74,.74,.86),(.95,.95,1))]; C=M((.34,.20,.52)); Cd=M((.22,.12,.37)); C2=M((.95,.80,.38))
    sph((0,.16,.16),.66,C,(.98,.86,1.08),5); sph((0,.02,.12),.60,Cd,(.95,.70,1.05),4); torus((0,-.13,.10),.56,.075,C,(pi/2-.12,0,0),44,12,(.93,1,1.12)); torus((0,-.195,.105),.545,.022,C2,(pi/2-.12,0,0),44,8,(.93,1,1.12)); [tube(bz((x*.5,.0,.88+.02*(x==0)),(x*1.3,.45,.86),(x*1.6,.70,.30),(x*1.2,.66,-.20)),.012,Cd,6) for x in(-.30,0,.30)]
    for k in range(8): x=-.30+.085*k; strand(.066,H[(0,1,2)[k%3]],(x*.55+.02,-.12,.66),(x*.95,-.40,.62),(x*1.08,-.49,.42),(x*1.14+.035,-.462,.275-.012*abs(k-3)+.035*(k%2)))
    for s in(-1,1): torus((s*.17,-.505,.05),.138,.0135,C2,(pi/2,0,s*-.10),32,8); tube([(s*.300,-.475,.075),(s*.42,-.28,.09)],.011,C2,6); strand(.046,H[0],(s*.38,-.24,.36),(s*.45,-.34,.20),(s*.44,-.32,.02),(s*.41,-.30,-.12))
    tube(bz((-.045,-.505,.06),(0,-.545,.10),(.045,-.505,.06)),.012,C2,6); braid3([(.40,-.24,-.16),(.46,-.36,-.42),(.36,-.44,-.72),(.33,-.44,-1.12)],.125,[H[0],H[1],H[0]],1.9); torus((.335,-.435,-1.02),.075,.024,C2,(.1,0,0),20,8)
    torso((.34,.20,.52),(.42,.26,.62),1.0,(.95,.80,.38)); [tube(bz((s*.10,-.24,-.78),(s*.20,-.46,-.95),(s*.13,-.48,-1.25)),.022,C2,7) for s in(-1,1)]; tube(bz((-.13,-.26,-.80),(0,-.46,-.92),(.13,-.26,-.80)),.012,C2,6); torus((0,-.415,-.905),.030,.010,C2,(pi/2,0,0),14,6); shard((0,-.47,-1.14),.075,.23,M((.75,.5,1),1.8))
def zahra():   # chatarrera de Sahir: turbante, gafas de soldador en la frente, sonrisa ladeada
    SK=(.52,.34,.22); head(SK,(.44,.19,.17),1.0); eyes((.20,.85,.75),(.12,.08,.07),.122,.05,sk=SK); T=M((.90,.62,.22)); T2=M((.78,.36,.16)); T3=M((.97,.74,.34)); H=[M((.10,.07,.08)),M((.17,.12,.11))]; G=M((.62,.46,.26),metal=.3)
    for k in range(5):
        q=(-.22+.10*(k%2),.10*(k%3-1),0); torus((0,.06,.30+.085*k),.50-.055*k,.098,T if k%2==0 else T2,q,48,12); torus((0,.058,.325+.085*k),.505-.055*k,.082,T3 if k%2==0 else M((.86,.44,.20)),q,48,10)
    sph((0,.10,.55),.34,T,(1,1,.8),4); strand(.070,T3,(-.10,-.24,.72),(.06,-.34,.70),(.18,-.20,.72),(.24,-.02,.70)); [strand(.080,c,(-.40,.10,.34),(-.60,.20,.28),(-.66,.18,.04),(-.60+.10*k,.16,-.18-.10*k)) for k,c in enumerate((T,T2))]
    for s in(-1,1): [strand(.044,H[k%2],(s*.40,-.16+.10*k,.24),(s*.54,-.22+.10*k,.14),(s*.53,-.24+.10*k,-.08),(s*(.47+.02*k),-.26+.11*k,-.27-.05*k)) for k in range(4)]; torus((s*.49,-.03,-.20),.055,.013,M((1,.80,.36),.2),(pi/2,0,.9),20,8)
    tube(bz((-.52,-.05,.345),(0,-.80,.375),(.52,-.05,.345),n=14),.036,M((.22,.18,.18)),8)
    for s in(-1,1): cyl((s*.175,-.485,.365),.125,.13,G,seg=26,rot=(pi/2+.25,0,-s*.12),bev=.02); torus((s*.175,-.555,.348),.108,.020,M((.78,.60,.34),metal=.3),(pi/2+.25,0,-s*.12),28,8); cyl((s*.175,-.556,.347),.092,.02,M((.30,.95,.85),1.2),seg=26,rot=(pi/2+.25,0,-s*.12)); sph((s*.175+.032,-.572,.382),.020,WHT,(1.4,.4,.8),1)
    box((0,-.52,.36),(.09,.05,.05),G,(.25,0,0),.015); torso((.62,.46,.30),(.50,.36,.25),.95); [torus((0,.0,-.70-.075*k),.31+.045*k,.078,(T,T2,T3,T)[k],(.16,.06*(k%2),0),36,10) for k in range(4)]; J=M((.45,.33,.24))
    for s in(-1,1): tube(bz((s*.40,-.18,-.92),(s*.26,-.44,-1.00),(s*.12,-.46,-1.30)),[.06,.07,.08,.085,.085,.08,.08,.08,.08],J,9); torus((s*.63,.07,-1.10),.250,.018,M((.78,.60,.40)),(0,s*.5,0),30,6)
def brim():   # doctora de la Boreal: parka con pelo blanco, pelo negro azulado, escarcha en las pestañas
    SK=(.88,.74,.68); head(SK,(.72,.38,.40),.3); eyes((.35,.75,1),(.12,.16,.28),.112,-.12,sk=SK); H=[M(c) for c in((.12,.17,.30),(.18,.25,.42),(.08,.12,.22))]; F=[M((.92,.95,1)),M((.80,.86,.95))]; P=M((.20,.44,.66)); Pd=M((.14,.32,.50)); sph((0,.14,.22),.54,H[2],(1,.95,.98),4); sph((0,.26,.10),.70,P,(1,.80,1.05),5); R=random.Random(4)
    def tuft(c,o,r):   # mechón de pelo de abrigo: núcleo y puntas
        c=Vector(c); o=Vector(o).normalized(); sph(c,r*.80,F[1],sub=2)
        for q in range(9): d=(o+Vector((R.uniform(-1,1),R.uniform(-1,.5),R.uniform(-1,1)))*.95).normalized(); tube([c,c+d*r*.85,c+d*r*1.35],[r*.42,r*.30,.006],F[0] if q%4 else F[1],6)
    for k in range(26): a=2*pi*k/26; tuft((.60*sin(a),-.05-.03*(k%2),.10+.68*cos(a)),(sin(a)*.8,-.55,cos(a)*.8),.135)
    for k,(x,z) in enumerate(((-.40,.02),(-.31,.19),(-.22,.13),(-.13,.25),(-.05,.20),(.04,.27),(.13,.19),(.22,.24),(.31,.12),(.38,.02))): strand(.094,H[(0,1,0,2)[k%4]],(x*.35+.03,-.16,.70),(x*.95,-.48,.66),(x*1.08,-.58,.42),(x*1.12+.05*(1 if k%2 else -.6),-.478+.10*(abs(x)>.35),z))
    for s in(-1,1): strand(.075,H[0],(s*.36,-.20,.46),(s*.52,-.28,.26),(s*.48,-.26,.0),(s*.43,-.26,-.20)); [tube([(s*(.255+.022*k),-.445+.02*k,.145-.016*k),(s*(.285+.026*k),-.475+.03*k,.185-.012*k)],[.008,.003],F[0],4) for k in range(3)]
    torso((.20,.44,.66),(.26,.52,.74),1.12)
    for k in range(13): a=-1.75+k*.292; tuft((.37*sin(a),-.10-.25*cos(a),-.73-.02*(k%2)),(sin(a),-cos(a),.15),.125)
    O=M((1,.62,.2),.6); tube(bz((.0,-.36,-.86),(.0,-.47,-1.0),(.0,-.47,-1.3)),.020,O,7); [tube(bz((s*.05,-.36,-.88),(s*.42,-.42,-.99-.02*k),(s*.78,-.06,-1.02-.15*k)),.012,Pd,6) for s in(-1,1) for k in(1,)]; box((.30,-.445,-1.06),(.19,.05,.17),M((.94,.96,1)),(-.12,0,.12),.02); box((.303,-.478,-1.06),(.105,.02,.034),O,(-.12,0,.12),0); box((.303,-.478,-1.06),(.034,.02,.105),O,(-.12,0,.12),0)
def bruno():   # maestro forjador: barba trenzada roja, calva con runas, ojo mecánico
    SK=(.86,.60,.46); head(SK,(.62,.30,.26)); eyes((.45,.30,.16),(.62,.24,.10),.100,.24,sk=SK); T=[M(c) for c in((.74,.30,.12),(.88,.42,.16),(.62,.22,.09),(.95,.52,.22))]; B2=T[1]; G=M((.85,.65,.30),metal=.3); Gd=M((.62,.45,.20),metal=.3)
    [tube(bz((s*.065,-.500,.225),(s*.17,-.545,.275),(s*.315,-.420,.265)),[.026,.036,.040,.040,.038,.034,.028,.018,.006],T[2],8) for s in(-1,1)]; sph((0,-.525,-.085),.062,M(SK),(1.25,.8,.85),3)   # cejas pobladas y nariz ancha
    for r in range(3):
        for k in range(13): a=-1.55+k*.258; x=.44*sin(a); y=-.08-.35*cos(a); strand(.066,T[(k*3+r)%4],(x*1.02,y,-.10-.09*r+.10*abs(sin(a))**3),(x*1.22,y-.10,-.32-.08*r),(x*1.05,y-.14,-.52-.08*r),(x*.55,y-.10,-.68-.10*r+.10*abs(sin(a))))
    for s in(-1,1): [strand(.050,T[(k+(s>0))%4],(s*.01,-.520,-.185-.012*k),(s*.12,-.590,-.180-.02*k),(s*.25,-.545,-.250-.03*k),(s*(.36-.03*k),-.42,-.40-.04*k)) for k in range(4)]; braid3([(s*.13,-.50,-.66),(s*.15,-.56,-.86),(s*.14,-.54,-1.02),(s*.13,-.52,-1.20)],.080,T,2.4,28); torus((s*.140,-.535,-.93),.082,.026,G,(0,0,0),22,8); [strand(.034,T[1],(s*.44,-.02+.04*k,.02),(s*.50,-.06+.04*k,-.06),(s*.49,-.08,-.16),(s*.45,-.12,-.26)) for k in range(2)]
    cyl((.175,-.485,.055),.150,.10,G,seg=28,rot=(pi/2,0,0),bev=.02); torus((.175,-.535,.055),.112,.020,Gd,(pi/2,0,0),28,8); cyl((.175,-.545,.055),.098,.03,M((.12,.10,.12)),seg=26,rot=(pi/2,0,0)); torus((.175,-.560,.055),.066,.010,M((1,.45,.12),1.2),(pi/2,0,0),22,6); sph((.175,-.562,.055),.042,M((1,.55,.16),2.6),(1,.4,1),2); [sph((.175+.128*cos(a),-.540,.055+.128*sin(a)),.014,Gd,sub=1) for a in(.8,2.35,3.93,5.5)]; tube(bz((.31,-.42,.08),(.46,-.30,.12),(.50,-.02,.08)),.022,Gd,7)
    for x,z,q in((-.20,.40,((0,.07),(0,-.07))),(-.20,.40,((0,.03),(.05,.07))),(-.03,.44,((0,.08),(0,-.07))),(-.03,.44,((-.05,.02),(0,-.03),(.05,.02))),(.14,.42,((0,.07),(0,-.07))),(.14,.42,((0,-.02),(.05,-.06)))):   # runas
        tube([((x+a),-.95*(max(.02,.250-(x+a)**2*1.18-(z+b-.10)**2))**.5-.004,z+b) for a,b in q],.0125,M((1,.6,.2),1.8),5)
    if E['o']: gape(.085,-.625,-.295,(.62,.30,.26))
    torso((.36,.24,.18),(.44,.30,.24),1.35,(.30,.20,.15)); [pad(s*.70,1,(.52,.52,.58),(.85,.65,.30),2,.30) for s in(-1,1)]; [tube(bz((s*.34,-.10,-.80),(s*.36,-.44,-.92),(s*.30,-.46,-1.3)),.040,M((.24,.16,.12)),8) for s in(-1,1)]; box((0,-.44,-1.22),(.66,.06,.30),M((.52,.34,.22)),(-.05,0,0),.03); [cyl((s*.30,-.475,-1.12),.030,.03,G,seg=14,rot=(pi/2,0,0)) for s in(-1,1)]
def sexta():   # jardinera autómata de Aetheris: porcelana, grietas de oro, flor en la sien, tres pares de ojos
    P=M((.93,.92,.98),rough=.3); G=M((1,.80,.36),.3); L=M((.55,.95,1),2.2); L2=M((.20,.62,.85),1.0); V=[M(c) for c in((.36,.28,.62),(.46,.37,.74),(.27,.20,.50))]; Ln=M((.62,.58,.76))
    fuse([sph((0,0,.12),.50,P,(.88,.9,1.08),4),sph((0,-.10,-.19),.34,P,(.90,.92,1.1),4),sph((0,-.17,-.46),.10,P,(1.1,.9,.8),3),*[sph((s*.21,-.29,-.14),.12,P,(1,.72,.8),3) for s in(-1,1)],tube([(0,-.43,.12),(0,-.475,.0),(0,-.505,-.085)],[.024,.026,.036],P,10)],P); cyl((0,.05,-.62),.11,.5,V[2],seg=18); [torus((0,.05,-.54-.075*k),.135,.026,G,(0,0,0),26,8) for k in range(4)]
    for s in(-1,1):
        for k,(x,z,r) in enumerate(((.17,.025,.078),(.205,.185,.054),(.18,.315,.038))):
            y=-.455+.03*k; tl=s*x
            if E['b']: sph((tl,y,z),r*1.22,P,(1.3,.30,.80),3); tube([(s*(x-r*1.3),y-.022,z+r*.10),(tl,y-.045,z-r*.38),(s*(x+r*1.4),y+.005,z+r*.10)],[.006,.013,.006],V[2],6); continue
            sph((s*x,y,z),r*1.22,L2,(1.3,.30,.80),3); sph((s*x,y-.012,z),r*.98,L,(1.25,.35,.72*E['sq']**2),3); sph((s*x,y-.040,z),r*.34,M((.08,.22,.36)),(1,.3,1.3),2); tube(bz((s*(x-r*1.4),y+.005,z+r*(.45-E['an']*1.6)),(s*x,y-.045,z+r*1.75*E['sq']),(s*(x+r*1.55),y+.035,z+r*(.45+E['an']*1.2))),[.004,.009,.012,.013,.013,.013,.012,.009,.004],V[2],6)
        sph((s*.235,-.350,-.150),.080,M((1,.62,.80),0,0,.8,.45),(1,.42,.60),2); tube(bz((s*.135,-.425,-.20),(s*.150,-.43,-.32),(s*.125,-.36,-.44)),.007,Ln,5)
        tube([(s*.44,-.02,.30),(s*.70,.02,.55),(s*.74,.04,.92)],[.05,.035,.006],G,8); torus((s*.56,.0,.42),.052,.013,G,(0,s*.8,0),16,6)
        for k in range(5): strand(.078,V[(k+(s>0))%3],(s*.22,-.16+.14*k,.66),(s*.60,-.20+.15*k,.56),(s*.62,-.18+.14*k,-.10),(s*(.47+.04*(k%2)),-.14+.12*k,-.70+.06*(k%3)))
    sph((0,.16,.26),.51,V[2],(.98,.92,1.0),4)
    for s in(-1,1): [strand(.075,V[k],(s*.04,-.10+.10*k,.74),(s*.30,-.34+.10*k,.72),(s*.46,-.30+.10*k,.48),(s*.47,-.20+.08*k,.20)) for k in range(2)]
    torus((0,.30,.30),.78,.03,G,(pi/2,0,0),60,8); torus((0,.30,.30),.66,.015,L,(pi/2,0,0),60,6); [box((.80*cos(a),.30,.30+.80*sin(a)),(.13,.03,.035),G,(0,-a,0),.01) for a in[pi*q/8 for q in range(9)]]
    [tube(q,[.012,.015,.012,.004][:len(q)],G,6) for q in([(-.05,-.470,.42),(.015,-.485,.30),(-.02,-.480,.20),(-.045,-.475,.10)],[(-.02,-.480,.20),(-.075,-.470,.15),(-.09,-.462,.12)],[(-.32,-.33,-.03),(-.235,-.412,-.12),(-.255,-.405,-.21),(-.20,-.400,-.30)],[(-.235,-.412,-.12),(-.18,-.435,-.14),(-.15,-.44,-.17)])]
    e=E['sm']; tube([(-.062,-.462,-.272+.045*e),(-.022,-.482,-.262),(0,-.480,-.268),(.022,-.482,-.262),(.062,-.462,-.272+.045*e)],[.005,.013,.011,.013,.005],M((.74,.42,.62)),7)
    if E['o']: gape(.060,-.488,-.274,(.74,.42,.62))
    else: tube([(-.045,-.468,-.290),(0,-.482,-.300),(.045,-.468,-.290)],[.005,.015,.005],M((.86,.54,.72)),7)
    FL=M((1,.62,.86)); FD=M((.92,.44,.72)); c=Vector((.40,-.38,.34))
    for k in range(5): a=2*pi*k/5+.3; sph(c+Vector((.105*cos(a),.0,.105*sin(a))),.080,FL,(1,.42,1),3); tube([c+Vector((.03*cos(a),-.035,.03*sin(a))),c+Vector((.13*cos(a),-.040,.13*sin(a)))],[.016,.004],FD,5)
    sph(c+Vector((0,-.045,0)),.045,G,sub=2); [sph((.50+.07*k,-.28+.03*k,.18-.11*k),.040,FL,(1,.5,1),2) for k in range(2)]
    torso((.93,.92,.98),(.36,.28,.62),.86,(1,.80,.36)); [torus((s*.55,.07,-1.02),.225,.020,G,(0,s*.5,0),30,6) for s in(-1,1)]; [tube(bz((s*.08,-.24,-.80),(s*.24,-.42,-.95),(s*.10,-.44,-1.28)),.014,G,6) for s in(-1,1)]; torus((0,-.385,-1.0),.105,.018,G,(pi/2-.1,0,0),24,8); sph((0,-.385,-1.0),.088,L,(1,.6,1),3)
def oraculo():   # holograma de la nave: un eclipse con párpados de luz
    cc=(.30,.95,1) if E['an']==0 and E['sm']==0 else ((.45,1,.72) if E['sm']>0 else ((1,.52,.28) if E['an']>0 else (.66,.60,1))); q=(.16 if E['b'] else E['sq']**2)*(1+.10*E['o']); w=1+.16*E['o']; C=M(cc,2.0+.8*E['o']); C2=M(dk(cc,.62) if cc!=(.30,.95,1) else (.20,.55,.85),.9); D=M((.03,.06,.12)); G=M((1,.80,.35),2.2); sph((0,0,-.10),.46,D,sub=4); torus((0,-.02,-.10),.50,.05,G,(pi/2,0,0),48,8); torus((0,.05,-.10),.70,.022,C,(pi/2,.0,0),48,6); torus((0,.05,-.10),.84,.012,C2,(pi/2,0,0),48,5)
    sph((0,-.42,-.10),.13,C2,(2.0,.4,.86*q),3); sph((0,-.445,-.10),.098,C,(1.95,.4,.80*q),3)
    if not E['b']: sph((0,-.485,-.10),.062*w,M((.85,1,1),2.4),(1,.4,1.15),3); sph((0,-.510,-.10),.028*w,D,(1,.4,1.5),2)
    [tube(bz((-.30,-.36,-.10+E['an']*.12),(0,-.52,-.10+s*.30*q),(.30,-.36,-.10+E['an']*.12)),[.004,.010,.014,.016,.016,.016,.014,.010,.004],C,6) for s in(-1,1)]; [tube([(.50*cos(a),0,-.10+.50*sin(a)),(.50*cos(a+.05)*(1.10+.07*(k%3)),0,-.10+.50*sin(a+.05)*(1.10+.07*(k%3)))],[.026,.004],G,5) for k,a in enumerate([2*pi*q/22 for q in range(22)])]
    for k in range(12): a=2*pi*k/12; box((.84*cos(a),.05,-.10+.84*sin(a)),(.10,.02,.03),C if k%3==0 else C2,(0,-a,0),0)
    for k in range(5): box((0,.02,-1.02-.09*k),(1.1-.22*k,.02,.03),C2,bev=0)
F={'iria':iria,'nenu':nenu,'zahra':zahra,'brim':brim,'bruno':bruno,'sexta':sexta,'oraculo':oraculo}
BG={'iria':((.30,.16,.08),(.08,.07,.13)),'nenu':((.24,.14,.38),(.06,.05,.12)),'zahra':((.42,.28,.12),(.12,.07,.08)),'brim':((.16,.36,.52),(.05,.08,.16)),'bruno':((.42,.14,.06),(.10,.04,.06)),'sexta':((.30,.26,.52),(.08,.07,.18)),'oraculo':((.05,.20,.28),(.02,.04,.09))}
IDS=sys.argv[2].split(',') if len(sys.argv)>2 else list(F); ARG=sys.argv[3] if len(sys.argv)>3 else '0123'; FR=(dict(),dict(o=.45),dict(o=1),dict(b=1)); n=96
for i,g,k in [(i,int(g),k) for i in IDS for g in ARG for k in range(4)] if ARG!='pack' else []:
    E.update(dict(an=0,br=0,sm=0,sq=1,o=0,b=0)|GEST[g]|FR[k])
    sc=scene(32,2.4,.75); INK=M((.07,.06,.10)); WHT=M((.97,.97,1),.25); F[i](); cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=1.95; d=Vector((-.42 if i!='oraculo' else 0,-1,.10)).normalized(); cam.location=d*10+Vector((0,0,-.20)); cam.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    for e,c,v in((2.9,(1,.94,.86),(-.55,-1,.32)),(1.8,BG[i][0] if i!='oraculo' else (.3,.8,1),(.9,.5,.3))): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=.9; o=bpy.data.objects.new("s",l); sc.collection.objects.link(o); o.rotation_euler=Vector(v).to_track_quat('Z','Y').to_euler()
    sc.render.resolution_x=sc.render.resolution_y=384; sc.render.resolution_percentage=100; shot(sc,f'{RAW}/{i}_{g}{k}.png')
def read(f):
    a=np.asarray(Image.open(f).convert('RGBa').resize((n,n),Image.BOX).convert('RGBA')).astype(float); m=a[...,3]>110; f=a[...,:3].copy(); f=(f-f.mean(2,keepdims=True))*1.15+f.mean(2,keepdims=True); f[~m]=f[m].mean(0); return np.clip(f,0,255),m
for i in IDS if ARG=='pack' else []:
    L=[read(f'{RAW}/{i}_{g}{k}.png') for g in range(4) for k in range(4)]; f0,m0=L[0]; pal=palette(f0[m0],40); d=[(np.abs(f-f0).max(2)>14)&m for f,m in L]; nu=np.concatenate([f[x] for (f,m),x in zip(L,d)]); pal=np.concatenate([pal,palette(nu,12)]); base=snap(f0,pal[:40]); S=Image.new('RGB',(4*n,4*n))
    t=(np.arange(n)//8*8/n)[:,None,None]; c0,c1=(np.array(c)*255 for c in BG[i]); B=np.broadcast_to(c0*(1-t)+c1*t,(n,n,3))
    for j,((f,m),x) in enumerate(zip(L,d)):   # lo que no cambia conserva el píxel del retrato base: nada tiembla al hablar
        q=pal[np.where(x|~m0,snap(f,pal),base)]; p=np.pad(m,1); nb=p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]; o=B.copy(); o[nb&~m]=(12,12,22); o[m]=q[m]; S.paste(Image.fromarray(o.astype(np.uint8)),(j%4*n,j//4*n))
    S.quantize(256,dither=0).save(f'{OUT}/{i}.png',optimize=True); print(i)
