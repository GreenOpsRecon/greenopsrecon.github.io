# Iconos pixel art: 19 armas REALES (mismos modelos que lleva el héroe: charfactory/stages/weapons.py), materiales, equipo, consumibles y glifos de mods.
# uso: python3 icons.py RAWDIR   -> assets/icons/{weapons,items}.png + icons.json
from kit import *
import json, importlib.util
import numpy as np
from PIL import Image, ImageDraw
RAW=sys.argv[1]; os.makedirs(RAW,exist_ok=True); ROOT=os.path.abspath(os.path.join(HERE,'..','..')); OUT=f'{ROOT}/assets/icons'; os.makedirs(OUT,exist_ok=True)
sp=importlib.util.spec_from_file_location('weapons',os.path.join(HERE,'..','charfactory','stages','weapons.py')); W=importlib.util.module_from_spec(sp)
GLOW={'cyan','flame','violet','lime','pink','yellow','ice','orange'}
def wmat(k):
    c=W.PAL[k]
    if k not in W._M:
        m=bpy.data.materials.new('w_'+k); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=.45
        if k in GLOW-{'orange','ice'}: b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=.75
        W._M[k]=m
    return W._M[k]
def cam_icon(sc,objs,px):
    """cámara ortográfica frontal-superior que encuadra los objetos"""
    bpy.context.view_layer.update(); d=Vector((0,-.55,1)).normalized(); q=d.to_track_quat('Z','Y'); m=q.to_matrix(); r,u=m.col[0],m.col[1]; P=[o.matrix_world@v.co for o in objs for v in o.data.vertices]
    xs=[p.dot(r) for p in P]; ys=[p.dot(u) for p in P]; cx,cy=(min(xs)+max(xs))/2,(min(ys)+max(ys))/2; s=max(max(xs)-min(xs),max(ys)-min(ys))*1.10
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=s; cam.location=r*cx+u*cy+d*40; cam.rotation_euler=q.to_euler(); cam.data.clip_end=200
    l=bpy.data.lights.new('s','SUN'); l.energy=sc.get('icon_sun',2.7); l.angle=.1; o=bpy.data.objects.new('s',l); sc.collection.objects.link(o); o.rotation_euler=Vector((-.6,.3,1)).to_track_quat('Z','Y').to_euler(); sc.render.resolution_x=sc.render.resolution_y=px*4
def weapon(wid):
    W._M.clear(); W.mat=wmat; cls,fn=W.DESIGN[wid] if wid in W.DESIGN else (wid,{'sword':W.sword,'pistol':W.pistol,'scythe':W.scythe,'spear':W.spear,'whip':W.whip_handle,'dagger':W.dagger}[wid])
    o=fn(); R0=lambda a,t=(0,0,0),roll=0:Matrix.Translation(t)@Matrix.Rotation(math.radians(a),4,'Z')@Matrix.Rotation(math.radians(roll),4,'Y'); obs=[o]
    if cls=='pistol': o.matrix_world=R0(-62,(-.10,.13,0),-82); b=o.copy(); b.data=o.data.copy(); bpy.context.collection.objects.link(b); b.matrix_world=R0(-62,(.06,-.17,.1),-82); obs.append(b)
    elif cls=='dagger': o.matrix_world=R0(-38,(-.16,-.05,0),18); b=o.copy(); b.data=o.data.copy(); bpy.context.collection.objects.link(b); b.matrix_world=R0(38,(.16,-.05,.05),-18); obs.append(b)
    elif cls=='whip':
        c1,c2=[wmat(k) for k in W.CORD.get(wid,('cyan','white'))]; o.matrix_world=R0(-45,(-.22,-.22,0),20); o.scale=(1.5,1.5,1.5); bpy.context.view_layer.update(); p0=Vector((-.22,-.22,0))+Vector((.707,.707,0))*.42
        pts=[p0+Vector((.02,.02,0))*k for k in range(3)]+[Vector((.10+(.34-.055*t)*cos(2.4-t*1.9),.12+(.34-.055*t)*sin(2.4-t*1.9),.012*t)) for t in [i/8 for i in range(0,42)]]
        n=len(pts); obs+= [tube(pts[:n-8],[.030-.012*i/n for i in range(n-8)],c1,8),tube(pts[n-9:],[.020-.0015*i for i in range(9)],c2,8)]
    else: k=1.8 if cls=='spear' else 1.35 if cls=='scythe' else 1.0; o.matrix_world=R0(-45,(0,0,0),22)@Matrix.Diagonal((k,1,k,1))   # astas más gruesas: se leen a tamaño de icono
    return obs
def items():
    I={}; cr=lambda c,e=1.0:M(c,e); C=lambda n:{'quitina':(.55,.38,.80),'icor':(.50,1,.25),'resina':(1,.70,.22),'fragmento':(.40,.98,.92),'eter':(.78,.48,1),'ambar':(1,.55,.10),'obsidiana':(.38,.24,.62),'cuarzo':(.38,.74,1),'hierro':(1,.40,.12),'escarcha':(.80,.96,1),'savia':(.35,1,.58)}[n]
    def quit():
        for k in range(4): sph((0,.32-k*.24,.1*k),.42-.05*k,M(tuple(v*(.75+.1*k) for v in C('quitina'))),(1.15,.62,.5),3,.05,k); shard((-.36+.03*k,.32-k*.24,.1*k),.07,.4,M((.85,.75,.95)),(0,-1.2),0,5); shard((.36-.03*k,.32-k*.24,.1*k),.07,.4,M((.85,.75,.95)),(0,1.2),0,5)
    def cluster(c,seed,n=6,org=False):
        def f():
            L=random.Random(seed); 
            for k in range(n):
                a=2*pi*k/n; h=L.uniform(.6,1.0) if k else 1.35; d=0 if k==0 else .22; m=M(c if k%2 else tuple(min(1,v*.65+.35) for v in c),.9)
                if org: sph((d*1.4*cos(a),d*1.4*sin(a)-.1,.2+.1*k),L.uniform(.2,.32),m,(1,1.25,1),2,.08,k)
                else: shard((d*cos(a),d*sin(a)-.45,0),.17 if k else .22,h,m,(-1.35 if k==0 else -1.35+.12*sin(a),0),(-cos(a)*.75 if k else 0))
        return f
    def ingot(c):
        def f():
            for x,y,z in ((-.33,-.15,0),(.33,-.15,0),(0,.05,.28)): poly([(-.28,-.35),(.28,-.35),(.22,.35),(-.22,.35)],.24,M((.34,.28,.30),metal=.2),z,c=(x,y,0),bev=.05); box((x,y,z+.25),(.34,.10,.03),M(c,1.4),bev=0); box((x,y+.18,z+.25),(.24,.05,.03),M(c,1.4),bev=0)
        return f
    def drop(c): return lambda:(sph((0,-.12,0),.46,M(c,.55),(1,1,.8),4),tube([(0,.15,0),(0,.42,0),(.03,.70,0)],[.36,.17,.02],M(c,.55),20),sph((-.16,.02,.32),.10,M((1,1,.9),1.5),(1,1.5,.5)),sph((.14,-.26,.28),.08,M((.35,.2,.1))))
    def comp(): box((0,0,0),(1.0,1.0,.14),M((.16,.34,.30)),bev=.03); box((0,0,.12),(.5,.5,.14),M(DARK),bev=.03); box((0,0,.21),(.28,.28,.04),M(CYAN,1.6),bev=0); [box((s*.56,-.36+k*.24,0),(.16,.10,.10),M(GOLD,metal=.4),bev=0) for s in (-1,1) for k in range(4)]; [box((-.36+k*.24,s*.56,0),(.10,.16,.10),M(GOLD,metal=.4),bev=0) for s in (-1,1) for k in range(4)]; cyl((.32,.32,.12),.08,.12,M(ORANGE)); cyl((-.32,-.32,.12),.08,.12,M(ORANGE))
    def nbio(): sph((0,0,0),.38,M((1,.35,.25),1.4),noise=.06); [tube([(.18*cos(a),.18*sin(a),-.3),(.52*cos(a),.52*sin(a),-.1),(.60*cos(a+.3),.60*sin(a+.3),.2),(.30*cos(a+.6),.30*sin(a+.6),.42)],[.10,.12,.09,.02],M((.36,.24,.40)),8) for a in [2*pi*k/5 for k in range(5)]]
    def datos(): box((0,0,0),(.9,1.1,.16),M((.20,.30,.46)),bev=.06); box((0,.12,.10),(.66,.56,.04),M((.10,.14,.24)),bev=.0); [box((-.20+.05*(k%2),.28-k*.13,.13),([.34,.5,.24,.44][k],.05,.02),M((.45,.78,1),1.6),bev=0) for k in range(4)]; box((0,-.38,.10),(.5,.14,.05),M(ORANGE),bev=.02); box((.36,.48,.02),(.2,.2,.18),M(GOLD),bev=0)
    def espec(): cyl((0,0,0),.36,.9,M((.45,1,.6),.35),seg=20,rot=(pi/2,0,0)); [cyl((0,s*.50,0),.42,.18,M(WHITE),seg=12,rot=(pi/2,0,0),bev=.03) for s in (-1,1)]; [box((s*.36,0,.18),(.07,.95,.07),M(ORANGE),bev=0) for s in (-1,1)]; sph((0,.08,.30),.17,M((.55,.30,.60)),(1,1.2,.8)); sph((-.06,.14,.44),.04,M((1,1,.4),3)); sph((.06,.14,.44),.04,M((1,1,.4),3)); [tube([(s*.05,-.05,.3),(s*.14,-.18,.36),(s*.06,-.30,.34)],[.05,.04,.01],M((.55,.30,.60)),6) for s in (-1,1)]
    def corona():
        torus((0,-.15,0),.48,.10,M((.70,.18,.55)),sq=(1,.55,1.4)); 
        for k in range(7): a=pi*(k+.5)/7+pi*0; x=-.48*cos(a); shard((x,-.15+.10*sin(a),.05),.10,.62+.42*sin(a),M((1,.35,.85) if k%2 else (.62,.20,.55),.8 if k%2 else 0),(-1.35,0),x*-.7,5)
        for k in range(3): sph((-.28+.28*k,-.38,.12),.09,M((.6,1,.4),1.8))
    def cora(): sph((-.18,.12,0),.34,M((.50,.78,.25),.35),(1,1.1,.8),noise=.06); sph((.18,.12,0),.34,M((.44,.70,.22),.35),(1,1.1,.8),noise=.06,seed=2); cyl((0,-.18,0),.40,.62,M((.46,.74,.24),.3),r2=.03,seg=18,rot=(pi/2,0,0),smooth=True); [tube([(s*.05,.35,.1),(s*.22,.62,.1),(s*.16,.85,.05)],[.11,.08,.03],M((.42,.30,.20)),7) for s in (-1,1)]; [tube([(-.35+.23*k,.35,.24),(-.22+.14*k,.0,.34),(-.05+.03*k,-.36,.2)],.035,M((.42,.30,.20)),6) for k in range(4)]; sph((0,.05,.34),.10,M((.9,1,.5),2.2))
    I.update(quitina=quit,icor=cluster(C('icor'),1,7,True),resina=drop(C('resina')),fragmento=cluster(C('fragmento'),3),eter=cluster(C('eter'),4),ambar=cluster(C('ambar'),5,6,True),obsidiana=cluster(C('obsidiana'),6),cuarzo=cluster(C('cuarzo'),7),hierro=ingot(C('hierro')),escarcha=cluster(C('escarcha'),8),savia=drop(C('savia')),componente=comp,nucleobio=nbio,datos=datos,especimen=espec,corona=corona,corazon=cora)
    def plano(): box((0,0,0),(1.0,.78,.05),M((.10,.38,.70),.5),bev=0); [cyl((s*.52,0,.05),.09,.90,M((.62,.84,1)),seg=12,rot=(pi/2,0,0)) for s in (-1,1)]; [box((0,-.28+k*.14,.04),(.92,.012,.02),M((.45,.8,1),1),bev=0) for k in range(5)]; tube([(-.28,-.2,.06),(.22,.24,.06)],.035,M((1,1,1),2)); tube([(-.24,-.02,.06),(-.08,-.18,.06)],.03,M((1,1,1),2)); torus((.22,-.14,.06),.10,.018,M((1,.8,.35),2))
    def mod(): poly([(-.38,-.55),(.38,-.55),(.5,-.38),(.5,.42),(.34,.58),(-.34,.58),(-.5,.42),(-.5,-.38)],.10,M((.16,.24,.36)),bev=.03); poly([(-.30,-.42),(.30,-.42),(.38,-.30),(.38,.32),(.26,.44),(-.26,.44),(-.38,.32),(-.38,-.30)],.05,M((.30,.85,1),.8),.10,bev=0); shard((0,-.26,.2),.17,.56,M((1,.8,.3),1.4),(-pi/2,0),0,4); [box((-.24+k*.16,-.52,.08),(.08,.10,.06),M(GOLD),bev=0) for k in range(4)]
    def polvo(): L=random.Random(3); sph((0,-.25,0),.52,M((.55,.38,.85),.5),(1,.55,.5),3,.12,2); [shard((L.uniform(-.4,.4),L.uniform(-.25,.45),.25),.05,.18,M((.88,.72,1),1.8),(-1.4,L.uniform(-.6,.6)),0,4) for _ in range(14)]
    def cred(): [cyl((dx,dy,dz),.40,.14,M((1,.74,.22),metal=.25),seg=8,bev=.04) for dx,dy,dz in ((-.2,-.12,0),(.22,-.05,.14),(0,.18,.30))]; poly([(-.12,-.16),(.06,-.16),(.16,0),(.06,.16),(-.12,.16),(-.02,0)],.04,M((.45,.95,1),1.2),.37,c=(0,.18,0),bev=0)
    def vida(): box((0,0,0),(.34,1.0,.22),M((.35,1,.5),.9),bev=.05); box((0,0,0),(1.0,.34,.22),M((.35,1,.5),.9),bev=.05)
    def iny(): cyl((0,-.05,0),.22,.80,M((.4,1,.55),.7),seg=14,rot=(pi/2,0,0)); [cyl((0,y,0),.27,.12,M(WHITE),seg=14,rot=(pi/2,0,0)) for y in (-.45,.36)]; cyl((0,.55,0),.10,.28,M(STEEL),seg=10,rot=(pi/2,0,0)); box((0,.72,0),(.46,.10,.16),M(ORANGE)); cyl((0,-.66,0),.03,.34,M(STEEL),seg=6,rot=(pi/2,0,0)); box((0,0,.23),(.08,.26,.03),M(WHITE,1)); box((0,0,.23),(.26,.08,.03),M(WHITE,1))
    def esti(): cyl((0,-.12,0),.38,.62,M((.70,.42,1),.8),r2=.30,seg=14,rot=(pi/2,0,0)); cyl((0,.30,0),.18,.30,M(WHITE),seg=12,rot=(pi/2,0,0)); cyl((0,.50,0),.24,.12,M(ORANGE),seg=12,rot=(pi/2,0,0)); poly([(.10,.24),(-.18,-.08),(-.01,-.08),(-.10,-.34),(.20,.04),(.02,.04)],.05,M((1,.95,.35),1.8),.36,c=(0,-.06,0),bev=0)
    def cata(): shard((0,-.55,0),.26,1.1,M((1,.82,.35),1.3),(-pi/2,0)); torus((0,0,0),.50,.05,M(WHITE),(.5,.3,0)); torus((0,0,0),.62,.035,M(CYAN,1.5),(-.5,.5,0)); [sph((.56*cos(a),.56*sin(a),.1),.07,M((1,.5,.9),1.8)) for a in (0.3,2.4,4.5)]
    def hoja(): poly([(-.10,-.1),(.12,-.1),(.26,.35),(.16,.72),(-.02,.95),(.02,.55),(-.12,.3)],.12,M((.45,.85,.35),.35)); box((0,-.18,.06),(.46,.12,.16),M((.36,.24,.40)),bev=.04); cyl((0,-.45,.06),.08,.44,M((.36,.24,.40)),seg=8,rot=(pi/2,0,0)); [shard((.18-.02*k,.1+.2*k,.06),.05,.22,M((.7,1,.5),1),(0,1.4),0,4) for k in range(3)]
    def canon(): cyl((0,.1,0),.24,1.0,M((.42,.28,.44)),r2=.30,seg=12,rot=(pi/2,0,0)); cyl((0,.62,0),.34,.14,M(WHITE),seg=12,rot=(pi/2,0,0)); cyl((0,.70,0),.20,.05,M((1,.55,.2),2.4),seg=12,rot=(pi/2,0,0)); sph((0,-.4,0),.36,M((.52,.32,.52)),(1,1,.9)); [sph((-.12+.12*k,.0+.2*k,.24),.07,M((1,.6,.25),2)) for k in range(3)]; box((0,-.42,.32),(.3,.3,.1),M(ORANGE))
    def coraza(): poly([(-.34,.55),(-.16,.42),(.16,.42),(.34,.55),(.58,.36),(.46,.0),(.40,-.55),(-.40,-.55),(-.46,0),(-.58,.36)],.26,M((.50,.38,.26)),bev=.05); [box((s*.2,.05-k*.2,.28),(.30,.12,.06),M((.62,.48,.32)),(0,0,s*.25),.02) for s in (-1,1) for k in range(3)]; sph((0,.14,.30),.13,M((.5,1,.5),1.6)); tube([(-.4,-.3,.28),(-.1,-.1,.34),(.1,-.35,.32),(.36,-.15,.28)],.035,M((.36,.65,.28)),6)
    def blind(): poly([(-.5,.55),(0,.68),(.5,.55),(.46,-.05),(0,-.66),(-.46,-.05)],.18,M(WHITE),bev=.05); poly([(-.34,.40),(0,.49),(.34,.40),(.31,-.02),(0,-.44),(-.31,-.02)],.08,M((.30,.48,.62)),.18,bev=.02); box((0,.05,.28),(.12,.62,.05),M(ORANGE)); box((0,.15,.28),(.48,.12,.05),M(CYAN,1.4))
    def nuc(): [torus((0,0,0),.52,.06,M(WHITE),r) for r in ((0,0,0),(1.1,0,0),(1.1,0,1.2))]; sph((0,0,0),.28,M((1,.35,.3),1.8)); [box((.52*cos(a),.52*sin(a),0),(.16,.16,.2),M(ORANGE),(0,0,a)) for a in (.5,2.1,3.6,5.2)]
    def jaula(): [box((0,s*.52,0),(.92,.18,.6),M(WHITE),bev=.05) for s in (-1,1)]; [cyl((-.34+.17*k,0,.22),.035,.95,M(CYAN,1.6),seg=6,rot=(pi/2,0,0)) for k in range(5)]; box((0,.0,-.2),(.8,.9,.06),M(DARK)); box((0,-.52,.32),(.26,.14,.04),M(ORANGE),bev=0)
    def estab(): cyl((0,0,0),.44,.20,M(WHITE),seg=8,bev=.04); torus((0,0,.12),.36,.05,M((.78,.48,1),1.8)); shard((0,-.25,.22),.14,.5,M((.85,.6,1),1.5),(-pi/2,0),0,4); [box((.56*cos(a),.56*sin(a),0),(.24,.14,.16),M(ORANGE),(0,0,a),.02) for a in [pi/4+k*pi/2 for k in range(4)]]
    I.update(plano=plano,mod=mod,polvo=polvo,credito=cred,vida=vida,inyector=iny,estim=esti,catalizador=cata,hoja=hoja,canon=canon,coraza=coraza,blindaje=blind,nucleo=nuc,jaula=jaula,estabil=estab); return I
# ------------------------------ pixelado: reducción 4×, paleta por icono, contorno oscuro
def pix(path,n,cols=22):
    im=Image.open(path).convert('RGBa').resize((n,n),Image.BOX).convert('RGBA'); a=np.asarray(im).copy(); m=a[...,3]>110; rgb=Image.fromarray(a[...,:3]); 
    fl=np.asarray(rgb).copy(); fl[~m]=fl[m].mean(0) if m.any() else 0; hs=(fl.astype(float)-fl.mean(2,keepdims=True))*1.12+fl.mean(2,keepdims=True); q=np.asarray(Image.fromarray(np.clip(hs,0,255).astype(np.uint8)).quantize(cols,dither=0).convert('RGB')).copy()
    p=np.pad(m,1); out=np.zeros((n,n,4),np.uint8); nb=p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]; out[m]=np.dstack([q,np.full((n,n),255,np.uint8)])[m]; out[nb&~m]=(12,14,26,255); return Image.fromarray(out,'RGBA')
# ------------------------------ glifos de mods (vectoriales a 6× y reducidos)
def glyph(k):
    n=48; s=6; im=Image.new('RGBA',(n*s,n*s),(0,0,0,0)); d=ImageDraw.Draw(im); u=n*s/100; P=lambda *a:[(a[i]*u,a[i+1]*u) for i in range(0,len(a),2)]
    col={'hp':(255,90,110),'shield':(120,200,255),'speed':(140,255,220),'regen':(110,255,140),'loot':(255,205,90),'magnet':(255,110,110),'dodge':(150,220,255),'ult':(255,215,80),'leech':(255,80,110),'thorn':(150,230,110),'fury':(255,120,60),'revive':(255,130,230),'dmg':(230,240,255),'crit':(255,220,90),'critd':(255,150,70),'rate':(120,240,255),'kb':(255,200,130),'range':(170,220,255),'multi':(130,230,255),'alien':(190,140,255),'mech':(150,200,220),'golem':(230,180,130),'boss':(255,190,70),'exec':(255,90,90),'fire':(255,140,50),'frost':(190,240,255),'shock':(255,240,110),'acid':(160,255,90)}[k]; dk=tuple(int(v*.55) for v in col); w=int(8*u)
    pl=lambda *a,c=col:d.polygon(P(*a),fill=c); ln=lambda *a,c=col,ww=w:d.line(P(*a),fill=c,width=ww,joint='curve'); el=lambda x,y,r,c=col:d.ellipse(P(x-r,y-r,x+r,y+r),fill=c); arc=lambda x,y,r,a,b,c=col,ww=w:d.arc([v for q in P(x-r,y-r,x+r,y+r) for v in q],a,b,fill=c,width=ww)
    if k=='hp': el(35,38,17);el(65,38,17);pl(19,45,81,45,50,82);ln(28,52,42,52,47,40,55,64,60,52,72,52,c=(60,10,25),ww=w//2)
    elif k=='shield': pl(50,12,82,24,78,58,50,88,22,58,18,24);pl(50,24,70,32,67,54,50,74,c=dk)
    elif k=='speed': [pl(16+q*24,20,36+q*24,20,58+q*24,50,36+q*24,80,16+q*24,80,38+q*24,50) for q in (0,1)]
    elif k=='regen': pl(40,16,60,16,60,40,84,40,84,60,60,60,60,84,40,84,40,60,16,60,16,40,40,40);arc(50,50,44,200,320,c=dk,ww=w//2);arc(50,50,44,20,140,c=dk,ww=w//2)
    elif k=='loot': pl(18,40,82,40,78,84,22,84,c=dk);pl(18,40,50,54,82,40,50,28);el(50,22,10);pl(45,56,55,56,55,84,45,84)
    elif k=='magnet': arc(50,48,34,0,360,ww=int(16*u));d.rectangle(P(10,50,90,96),fill=(0,0,0,0));pl(16,48,34,48,34,76,16,76);pl(66,48,84,48,84,76,66,76);pl(16,76,34,76,34,88,16,88,c=(240,240,240));pl(66,76,84,76,84,88,66,88,c=(240,240,240))
    elif k=='dodge': el(62,22,10);ln(60,34,48,56,62,70,54,88);ln(56,40,76,50);ln(50,54,30,66);[ln(10,30+q*18,32-q*4,30+q*18,c=dk,ww=w//2) for q in range(3)]
    elif k=='ult': [pl(50+44*cos(a),50+44*sin(a),50+15*cos(a+.5),50+15*sin(a+.5),50+15*cos(a-.5),50+15*sin(a-.5)) for a in [q*pi/4 for q in range(8)]];el(50,50,17);el(50,50,9,c=(255,255,235))
    elif k=='leech': pl(50,10,74,50,70,70,50,84,30,70,26,50);pl(42,44,50,40,46,66,38,62,c=(255,190,200));ln(76,76,90,90,ww=w//2)
    elif k=='thorn': el(50,50,22);[pl(50+46*cos(a),50+46*sin(a),50+20*cos(a+.32),50+20*sin(a+.32),50+20*cos(a-.32),50+20*sin(a-.32)) for a in [q*pi/4+.4 for q in range(8)]];el(50,50,11,c=dk)
    elif k=='fury': pl(50,8,66,34,80,30,82,60,66,88,34,88,18,60,24,38,38,46);pl(50,46,62,62,56,82,42,82,36,66,c=(255,225,120))
    elif k=='revive': pl(50,18,60,40,92,26,76,58,58,60,50,86,42,60,24,58,8,26,40,40);el(50,22,9,c=(255,235,250))
    elif k=='dmg': pl(74,10,86,14,88,28,46,68,34,56);ln(24,52,50,78,c=(255,170,70));ln(32,70,16,86,c=dk)
    elif k=='crit': arc(50,50,32,0,360);[ln(*q) for q in ((50,6,50,30),(50,70,50,94),(6,50,30,50),(70,50,94,50))];el(50,50,8,c=(255,90,70))
    elif k=='critd': [pl(50+(44 if q%2==0 else 20)*cos(q*pi/6),50+(44 if q%2==0 else 20)*sin(q*pi/6),50+(20 if q%2==0 else 44)*cos((q+1)*pi/6),50+(20 if q%2==0 else 44)*sin((q+1)*pi/6),50,50) for q in range(12)];el(50,50,13,c=(255,250,210))
    elif k=='rate': [ln(18,28+q*22,70,28+q*22) for q in range(3)];[pl(66,16+q*22,88,28+q*22,66,40+q*22) for q in range(3)]
    elif k=='kb': pl(14,34,46,34,46,18,80,50,46,82,46,66,14,66);[arc(62,50,30+q*0,-40,40,ww=w//2) for q in (0,)];ln(92,24,92,76)
    elif k=='range': ln(16,84,70,30);pl(60,14,88,12,86,40);[ln(20+q*16,62-q*16,32+q*16,74-q*16,c=dk,ww=w//2) for q in range(3)]
    elif k=='multi': [ln(16,50,80,50+q*30) for q in (-1,0,1)];[el(82,50+q*30,8,c=(255,255,255)) for q in (-1,0,1)]
    elif k=='alien': pl(50,88,24,58,20,34,36,16,64,16,80,34,76,58);pl(28,40,46,52,42,62,30,54,c=(40,10,60));pl(72,40,54,52,58,62,70,54,c=(40,10,60))
    elif k=='mech': pl(24,24,76,24,82,36,82,70,68,82,32,82,18,70,18,36);pl(28,44,72,44,72,58,28,58,c=(255,140,60));ln(50,24,50,10);el(50,10,6,c=(255,140,60));ln(38,72,62,72,c=(30,45,60),ww=w//2)
    elif k=='golem': pl(30,14,70,14,78,34,92,46,86,80,64,88,36,88,14,80,8,46,22,34);el(50,58,13,c=(110,255,200));pl(34,28,46,32,34,36,c=(60,30,20));pl(66,28,54,32,66,36,c=(60,30,20))
    elif k=='boss': pl(14,76,10,28,32,48,50,16,68,48,90,28,86,76);pl(14,80,86,80,86,90,14,90,c=dk);[el(q,64,6,c=(255,90,110)) for q in (30,50,70)]
    elif k=='exec': el(50,40,30);pl(32,56,68,56,64,84,36,84);el(38,42,9,c=(50,8,12));el(62,42,9,c=(50,8,12));pl(50,50,56,60,44,60,c=(50,8,12));[ln(q,72,q,84,c=(50,8,12),ww=w//3) for q in (43,50,57)]
    elif k=='fire': pl(54,6,60,30,76,42,82,64,68,88,32,88,18,66,24,44,36,52,38,28);pl(50,50,64,68,58,88,40,88,36,70,c=(255,235,120))
    elif k=='frost': [ln(50-40*cos(a),50-40*sin(a),50+40*cos(a),50+40*sin(a),ww=int(6*u)) for a in (pi/2,pi/2+pi/3,pi/2-pi/3)];[ln(50+26*cos(a)+12*cos(a+q),50+26*sin(a)+12*sin(a+q),50+24*cos(a),50+24*sin(a),ww=int(5*u)) for a in [pi/2+j*pi/3 for j in range(6)] for q in (.9,-.9)]
    elif k=='shock': pl(60,6,24,54,46,54,36,94,78,40,54,40)
    elif k=='acid': pl(50,12,72,50,68,70,50,80,32,70,28,50);el(26,80,9);el(74,82,7);el(44,56,7,c=(230,255,200))
    im=im.resize((n,n),Image.BOX); a=np.asarray(im).copy(); m=a[...,3]>110; p=np.pad(m,1); nb=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m; a[...,3]=np.where(m,255,0); a[nb]=(12,14,26,255); return Image.fromarray(a,'RGBA')
# ------------------------------ segunda tanda: componentes, trofeos de guardián, armaduras, acoples, accesorios, trajes, drones, consumibles y emblemas de facción
def items2():
    pi2=pi/2; I={}; W_=lambda:M(WHITE); S_=lambda:M(STEEL,metal=.3); D_=lambda:M(DARK); O_=lambda:M(ORANGE); G_=lambda e=0:M(GOLD,e,metal=.3); C_=lambda e=1.5:M(CYAN,e); V_=lambda e=1.4:M((.68,.42,1),e)
    rc=lambda c,r,h,m,**k:cyl(c,r,h,m,rot=(pi2,0,0),**k)       # cilindro vertical en el icono
    ring=lambda n,r,f,o=0:[f(r*cos(o+2*pi*k/n),r*sin(o+2*pi*k/n),o+2*pi*k/n) for k in range(n)]
    hexa=lambda r,k=6,o=0:[(r*cos(o+2*pi*i/k),r*sin(o+2*pi*i/k)) for i in range(k)]
    def aleacion():
        for x,y,z in ((-.30,-.22,0),(.30,-.22,0),(0,.10,.22)): poly([(-.30,-.20),(.30,-.20),(.24,.20),(-.24,.20)],.20,M((.72,.80,.92),metal=.45),z,c=(x,y,0),bev=.04); box((x,y,z+.21),(.30,.06,.03),C_(1.6),bev=0); box((x,y+.11,z+.21),(.16,.04,.03),O_(),bev=0)
    def nucleotec(): poly(hexa(.62,6,pi/6),.16,M((.18,.26,.40)),bev=.04); poly(hexa(.46,6,pi/6),.08,W_(),.16,bev=.02); sph((0,0,.28),.24,M((.35,.85,1),1.8)); ring(6,.52,lambda x,y,a:box((x,y,.18),(.14,.10,.14),O_(),(0,0,a),.02))
    def hojaen(): poly([(-.13,-.55),(.13,-.55),(.20,.10),(0,.95),(-.20,.10)],.08,M((.75,.95,1)),bev=.02); poly([(-.05,-.50),(.05,-.50),(.08,.08),(0,.72),(-.08,.08)],.06,C_(2),.07,bev=0); box((0,-.62,.04),(.44,.14,.18),D_()); [box((s*.17,-.62,.14),(.07,.10,.06),O_(),bev=0) for s in (-1,1)]
    def matriz(): torus((0,0,0),.52,.10,S_()); torus((0,0,.10),.36,.05,O_()); cyl((0,0,0),.34,.10,M((.55,.80,1),1.1),seg=24); ring(3,.52,lambda x,y,a:box((x,y,.05),(.26,.18,.22),W_(),(0,0,a),.03),.5); sph((-.10,.12,.10),.07,M((1,1,1),2))
    def fibra(): [tube([(-.55+.0*k,-.42+.21*k,.05*(k%2)),(-.2,-.34+.21*k,.18),(.2,-.46+.21*k,0),(.55,-.38+.21*k,.14)],.085,M((.34,.22,.56) if k%2 else (.50,.34,.78)),8) for k in range(5)]; [box((s*.58,0,.06),(.12,1.05,.24),D_(),bev=.03) for s in (-1,1)]; [box((s*.58,-.3+.3*k,.20),(.06,.10,.04),V_(),bev=0) for s in (-1,1) for k in range(3)]
    def celula(): rc((0,0,0),.30,.80,M((.72,.50,1),1.1),seg=16); [rc((0,s*.48,0),.37,.20,W_(),seg=12,bev=.03) for s in (-1,1)]; [rc((0,s*.62,0),.18,.12,O_(),seg=10) for s in (-1,1)]; [box((.33*cos(a),0,.33*sin(a)),(.06,.86,.06),S_(),bev=0) for a in (.3,pi/2,pi-.3)]
    def bioservo(): torus((0,0,0),.40,.15,M((.42,.28,.46)),seg=20); ring(8,.56,lambda x,y,a:box((x,y,0),(.16,.14,.24),S_(),(0,0,a),.02)); sph((0,0,.04),.20,M((1,.40,.28),1.8)); [tube([(.12*cos(a),.12*sin(a),.16),(.34*cos(a+.3),.34*sin(a+.3),.24),(.46*cos(a+.5),.46*sin(a+.5),.10)],[.05,.05,.03],M((.85,.30,.30)),6) for a in (0,2.1,4.2)]
    def placacrio(): poly([(-.55,.30),(-.30,.55),(.30,.55),(.55,.30),(.55,-.30),(.30,-.55),(-.30,-.55),(-.55,-.30)],.14,M((.70,.86,.96)),bev=.04); poly([(-.36,.20),(-.18,.37),(.18,.37),(.36,.20),(.36,-.20),(.18,-.37),(-.18,-.37),(-.36,-.20)],.08,M((.45,.80,1),1.0),.13,bev=0); [shard((x,y,.18),.08,h,M((.90,1,1),1.3),(-1.1,0),z,5) for x,y,h,z in ((-.2,-.1,.4,.4),(.1,.0,.5,-.3),(.25,-.25,.32,-.8))]
    # trofeos exclusivos de cada guardián de mazmorra
    def glandula(): sph((0,-.05,0),.46,M((1,.58,.15),.8),(1,1.15,.9),4,.10,3); [tube([(.20*cos(a),.25+.1*sin(a),.1),(.34*cos(a),.55,.1),(.28*cos(a),.80,0)],[.09,.06,.02],M((.46,.26,.40)),7) for a in (.3,1.3,2.8)]; [sph((-.2+.2*k,-.12+.12*(k%2),.40),.08,M((1,.95,.5),2)) for k in range(3)]
    def sello(): poly(hexa(.62,8,pi/8),.14,M((.30,.20,.50),metal=.2),bev=.04); torus((0,0,.15),.44,.05,G_()); poly([(0,.34),(.10,.06),(.34,0),(.10,-.06),(0,-.34),(-.10,-.06),(-.34,0),(-.10,.06)],.08,V_(1.8),.14,bev=0); sph((0,0,.24),.09,M((1,.9,1),2))
    def prisma(): shard((0,-.65,0),.34,1.40,M((.40,.80,1),1.0),(-pi2,0),0,3); [shard((s*.40,-.55,.05),.13,.60,M((.65,.95,1),1.2),(-1.4,0),s*-.35,4) for s in (-1,1)]; torus((0,-.05,.05),.56,.035,M((1,1,1),1.4),(1.0,.25,0))
    def cfundido(): sph((0,0,0),.46,M((.24,.16,.18)),(1,1,.9),3,.10,5,smooth=False); [tube([(.44*cos(a),.44*sin(a),.12),(.25*cos(a+.3),.25*sin(a+.3),.36),(.06*cos(a),.06*sin(a),.44)],[.05,.07,.06],M((1,.45,.12),2.4),6) for a in (0,1.25,2.5,3.8,5.0)]; sph((0,0,.36),.15,M((1,.85,.35),2.6)); [shard((.42*cos(a),.42*sin(a),0),.08,.34,M((1,.50,.15),1.6),(0,1.2),a,4) for a in (.7,2.2,4.4)]
    def esquirla(): shard((-.05,-.75,0),.26,1.55,M((.72,.95,1),.9),(-pi2,0),.12,5); shard((.24,-.55,.06),.15,.85,M((.90,1,1),1.1),(-1.45,0),-.45,5); shard((-.30,-.55,.06),.13,.70,M((.55,.85,1),1.0),(-1.45,0),.55,5); [sph((x,y,.2),.05,M((1,1,1),2)) for x,y in ((.36,.40),(-.42,.25),(.02,.05))]
    def semilla(): sph((0,-.10,0),.42,M((.38,.26,.16)),(.85,1.15,.85),4,.06,2); [tube([(0,-.55,.2),(s*.30,-.15,.36),(s*.16,.30,.25),(0,.46,.05)],[.03,.05,.04,.02],M((.50,1,.45),1.8),7) for s in (-1,0,1)]; [poly([(0,0),(.16,.16),(.10,.42),(-.06,.22)],.05,M((.36,.80,.30),.3),c=(s*.02,.34,0),rot=(0,0,s*-.6),bev=0) for s in (-1,1)]
    # armaduras
    chest=lambda m,h=.24:poly([(-.36,.58),(-.17,.44),(.17,.44),(.36,.58),(.62,.40),(.48,.02),(.40,-.56),(0,-.66),(-.40,-.56),(-.48,.02),(-.62,.40)],h,m,bev=.05)
    def manto(): poly([(-.30,.60),(.30,.60),(.72,-.62),(.36,-.50),(.18,-.72),(0,-.52),(-.18,-.72),(-.36,-.50),(-.72,-.62)],.08,M((.26,.16,.42)),bev=.03); chest(M((.40,.30,.60)),.22); [box((s*.52,.46,.18),(.32,.20,.22),D_(),(0,0,s*-.4),.04) for s in (-1,1)]; shard((0,-.02,.24),.11,.34,V_(2),(-pi2,0),0,4); [tube([(s*.12,.36,.25),(s*.30,.08,.25),(s*.22,-.36,.25)],.022,V_(1.6),6) for s in (-1,1)]
    def egida(): chest(M((.78,.90,.98)),.30); [sph((s*.56,.40,.12),.25,M((.70,.86,.97)),(1.1,.8,1)) for s in (-1,1)]; [shard((s*.60,.44,.22),.09,.42,M((.75,1,1),1.2),(-.9,s*.5),0,5) for s in (-1,1)]; poly([(0,.28),(.20,.10),(0,-.34),(-.20,.10)],.07,M((.35,.85,1),1.7),.30,bev=0); [box((s*.24,-.36,.30),(.22,.10,.06),O_(),(0,0,s*.3),0) for s in (-1,1)]
    def armazon(): chest(M((.42,.16,.36)),.26); [shard((s*(.30+.13*k),.46-.05*k,.14),.08,.55-.10*k,M((1,.40,.85),.7),(-1.3,0),s*-(.35+.4*k),5) for s in (-1,1) for k in range(3)]; [tube([(0,.30-.2*k,.28),(s*.22,.22-.2*k,.30),(s*.42,.32-.2*k,.18)],[.05,.05,.03],M((.70,.28,.56)),7) for s in (-1,1) for k in range(4)]; sph((0,.10,.30),.13,M((.65,1,.40),2))
    # acoples de arma
    def reactor(): rc((0,0,0),.30,.76,D_(),seg=10); [rc((0,-.26+.26*k,0),.36,.10,M((1,.45,.15),2),seg=10) for k in range(3)]; rc((0,.50,0),.24,.26,S_(),r2=.12,seg=10); box((0,-.52,0),(.54,.18,.34),O_(),bev=.04); box((0,-.02,.34),(.14,.60,.10),W_(),bev=.02)
    def bobina(): rc((0,-.05,0),.15,1.0,S_(),seg=10); [torus((0,-.40+.17*k,0),.30,.06,M((1,.72,.25),metal=.4),(pi2,0,0),20,6) for k in range(5)]; sph((0,.60,0),.17,M((1,.95,.40),2)); [tube([(0,.60,.05),(s*.18,.74,.1),(s*.26,.58,.1),(s*.46,.70,.1)],.028,M((1,1,.6),2.4),5) for s in (-1,1)]; box((0,-.60,0),(.50,.16,.34),D_())
    def prismaarc(): poly([(0,.62),(.50,-.34),(-.50,-.34)],.14,M((.82,.50,1),1.0),bev=.03); torus((0,0,.05),.66,.05,G_(),(0,0,0),28,6); sph((0,-.04,.20),.13,M((1,.85,1),2.2)); ring(3,.66,lambda x,y,a:sph((x,y,.08),.10,M((1,.65,.95),1.8)),pi/2)
    def runa(): poly([(-.36,-.62),(.36,-.62),(.42,.30),(.20,.66),(-.20,.66),(-.42,.30)],.18,M((.20,.16,.28)),bev=.04); [tube(p,.045,V_(2),6) for p in ([(0,-.46,.20),(0,.46,.20)],[(-.22,.36,.20),(0,.12,.20),(.22,.36,.20)],[(-.22,-.08,.20),(0,-.30,.20),(.22,-.08,.20)])]; [sph((s*.24,.06,.18),.05,V_(2.4)) for s in (-1,1)]
    # accesorios
    def insignia(): poly([(0,.10),(.62,.50),(.44,.06),(.52,-.14),(.24,-.12),(0,-.62),(-.24,-.12),(-.52,-.14),(-.44,.06),(-.62,.50)],.12,G_(),bev=.03); poly(hexa(.24,6),.10,M((.80,.20,.24)),.12,bev=.02); [sph((s*.09,.04,.24),.045,M((1,1,.8),2)) for s in (-1,1)]; poly([(-.05,-.06),(.05,-.06),(0,-.16)],.04,M((1,1,.8),2),.22,bev=0)
    def lente(): torus((0,.08,0),.42,.09,G_(),seg=28); cyl((0,.08,0),.38,.06,M((.60,1,.95),.9),seg=28); [box(c,s_,D_(),bev=0) for c,s_ in (((0,.08,.06),(.70,.03,.03)),((0,.08,.06),(.03,.70,.03)))]; sph((0,.08,.10),.05,M((1,.30,.30),2.4)); rc((0,-.62,0),.09,.44,M(BROWN),seg=10)
    def colector(): poly(hexa(.40,4,pi/4),.34,W_(),bev=.05); sph((0,0,.38),.17,M((1,.80,.35),1.8)); [box((s*.62,0,.14),(.50,.34,.05),M((.20,.42,.80)),bev=.01) for s in (-1,1)]; [box((s*(.50+.14*k),0,.18),(.02,.34,.03),M((.6,.9,1)),bev=0) for s in (-1,1) for k in range(3)]; tube([(0,.30,.2),(0,.56,.2)],.03,S_(),6); torus((0,.62,.2),.09,.03,O_())
    def resonador(): [tube([(s*.06,-.30,0),(s*.28,-.10,0),(s*.28,.62,0)],.08,M((.76,.84,.94),metal=.4),10) for s in (-1,1)]; rc((0,-.50,0),.09,.44,D_(),seg=8); sph((0,.22,0),.13,C_(2.2)); [torus((0,.22,0),.20+.13*k,.02,C_(1.4),(0,pi2*0,0),24,5) for k in range(3)]
    # trajes: casco de frente
    def helm(base,vis,trim,f=None):
        sph((0,.05,0),.50,base,(.92,1.10,.90),4); poly([(-.34,.10),(-.10,-.02),(.10,-.02),(.34,.10),(.30,-.10),(.08,-.18),(-.08,-.18),(-.30,-.10)],.10,vis,.40,bev=0); poly([(-.20,-.26),(.20,-.26),(.12,-.58),(-.12,-.58)],.16,trim,.26,bev=.03); [box((s*.46,-.06,.10),(.14,.42,.30),trim,(0,0,s*-.08),.03) for s in (-1,1)]
        if f: f()
    def traje_eclipse(): helm(M((.90,.90,.94)),C_(2.2),O_(),lambda:[poly([(-.07,.22),(.07,.22),(0,.74)],.12,O_(),.32,bev=.02)])
    def traje_bastion(): helm(M((.36,.44,.56)),M((1,.62,.20),2.4),G_(),lambda:[box((0,.44,.24),(.66,.18,.40),M((.24,.30,.40)),bev=.04)]+[box((s*.60,.06,.0),(.18,.62,.46),M((.24,.30,.40)),bev=.04) for s in (-1,1)])
    def traje_espectro(): helm(M((.20,.18,.30)),V_(2.6),M((.38,.28,.58)),lambda:[poly([(0,0),(.20,.10),(.30,.62),(.06,.30)] if s>0 else [(0,0),(-.20,.10),(-.30,.62),(-.06,.30)],.08,M((.38,.28,.58)),.10,c=(s*.24,.34,0),bev=.01) for s in (-1,1)])
    def traje_arcanista(): helm(M((.92,.82,.60)),M((1,.45,.85),2.4),M((.56,.20,.50)),lambda:[torus((0,.30,-.05),.62,.045,M((1,.80,.40),1.2),(0,0,0)),shard((0,.46,.30),.10,.40,M((1,.55,.90),2),(-pi2,0),0,4)]+[sph((.62*cos(a),.30+.62*sin(a),0),.07,M((1,.55,.90),2)) for a in (.4,pi/2,pi-.4)])
    # drones de apoyo
    def dron(c,eye,f): sph((0,0,0),.36,c,(1.1,.85,.9)); cyl((0,0,.32),.17,.10,D_(),seg=16); sph((0,0,.36),.12,eye); [(box((s*.50,.12,0),(.34,.10,.12),S_(),(0,0,s*.25),.02),torus((s*.70,.20,0),.16,.045,W_(),(0,0,0),18,6)) for s in (-1,1)]; f()
    def dron_ataque(): dron(M((.86,.88,.94)),M((1,.40,.25),2.6),lambda:[(rc((s*.17,-.36,.16),.06,.36,D_(),seg=8),sph((s*.17,-.56,.16),.06,M((1,.55,.2),2.4))) for s in (-1,1)])
    def dron_medico(): dron(M((.90,.96,.92)),M((.40,1,.55),2.6),lambda:[box((0,.34,.22),(.10,.26,.08),M((.40,1,.55),1.6),bev=0),box((0,.34,.22),(.26,.10,.08),M((.40,1,.55),1.6),bev=0)])
    def dron_sonda(): dron(M((.96,.80,.42)),M((.45,.85,1),2.6),lambda:[tube([(0,.26,.1),(.05,.52,.1)],.03,S_(),6),sph((.05,.58,.1),.07,M((.45,.85,1),2)),torus((0,-.40,.05),.20,.04,M((.45,.85,1),1.6),(.9,0,0),20,6)])
    def barrera(): poly(hexa(.62,6,pi/6),.05,M((.35,.75,1),.9),bev=0); [torus((0,0,.05),r,.035,M((.65,.95,1),1.6),(0,0,pi/6),6,6) for r in (.60,.38)]; rc((0,-.10,.16),.13,.40,W_(),seg=10); rc((0,.16,.16),.08,.14,O_(),seg=8)
    def carga(): sph((0,-.06,0),.44,M((.26,.30,.38)),(1,1,1),3); torus((0,-.06,0),.45,.05,O_(),(pi2,0,0)); torus((0,-.06,0),.45,.05,O_(),(0,0,0)); sph((0,-.06,.40),.13,M((1,.35,.25),2.6)); rc((0,.44,0),.13,.18,S_(),seg=8); tube([(.02,.52,0),(.18,.66,0),(.34,.58,0)],.035,G_(),6)
    def pintura(): rc((0,-.12,0),.32,.74,W_(),seg=14); rc((0,.30,0),.32,.12,S_(),r2=.18,seg=14); rc((0,.44,0),.12,.18,D_(),seg=10); [box((-.16+.16*k,-.14,.30),(.13,.40,.06),M(c,.5),bev=0) for k,c in enumerate(((1,.4,.5),(1,.85,.35),(.4,.85,1)))]; [sph((.20+.12*k,.52+.06*(k%2),.05),.05,M(c,1)) for k,c in enumerate(((1,.4,.5),(1,.85,.35),(.4,.85,1)))]
    def fac_alba(): poly([(0,.70),(.58,.44),(.50,-.24),(0,-.70),(-.50,-.24),(-.58,.44)],.12,M((.90,.46,.16)),bev=.04); [poly([(-.05,0),(.05,0),(0,.36)],.08,M((1,.92,.70),1.2),.12,c=(0,-.10,0),rot=(0,0,a),bev=0) for a in (-1.2,-.6,0,.6,1.2)]; poly([(-.36,-.18),(.36,-.18),(.30,-.30),(-.30,-.30)],.10,W_(),.12,bev=0); cyl((0,-.10,.16),.15,.12,M((1,.92,.70),1.4),seg=18)
    def fac_archivo(): torus((0,0,.05),.60,.07,M((.62,.40,.95),metal=.2)); poly([(-.52,0),(0,.32),(.52,0),(0,-.32)],.10,M((.86,.80,1)),bev=.03); cyl((0,0,.12),.19,.08,M((.50,.25,.90),1.2),seg=20); cyl((0,0,.18),.09,.06,M((.06,.04,.12)),seg=16); [box((x,y,.10),(.10,.10,.14),V_(1.8),(0,0,pi/4),0) for x,y in ((0,.60),(0,-.60),(.60,0),(-.60,0))]
    def fac_ferrum(): cyl((0,0,0),.46,.16,M((.28,.52,.52),metal=.2),seg=24); ring(8,.54,lambda x,y,a:box((x,y,0),(.24,.18,.16),M((.28,.52,.52),metal=.2),(0,0,a),.02)); cyl((0,0,.08),.30,.12,D_(),seg=20); poly([(.06,.30),(-.18,-.04),(-.02,-.04),(-.06,-.30),(.18,.04),(.02,.04)],.08,M((1,.88,.30),2),.12,bev=0)
    loc=locals(); return {k:loc[k] for k in ITEMS2}
ITEMS2=['aleacion','nucleotec','hojaen','matriz','fibra','celula','bioservo','placacrio','glandula','sello','prisma','cfundido','esquirla','semilla','manto','egida','armazon','reactor','bobina','prismaarc','runa','insignia','lente','colector','resonador',
    'traje_eclipse','traje_bastion','traje_espectro','traje_arcanista','dron_ataque','dron_medico','dron_sonda','barrera','carga','pintura','fac_alba','fac_archivo','fac_ferrum']
# ------------------------------ glifos nuevos: elementos, habilidades, apoyo y terminales de la nave (prefijo t_)
def glyph2(k):
    n=48; s=6; im=Image.new('RGBA',(n*s,n*s),(0,0,0,0)); d=ImageDraw.Draw(im); u=n*s/100; P=lambda *a:[(a[i]*u,a[i+1]*u) for i in range(0,len(a),2)]
    CY=(110,235,255); W8=(235,248,255); col={'arc':(235,120,255),'dark':(150,110,235),'skill':(120,235,255),'skcd':(150,220,255),'drone':(255,205,110),'weak':(170,120,255),'cap':(200,160,255)}.get(k,CY); dk=tuple(int(v*.42) for v in col); w=int(8*u)
    pl=lambda *a,c=col:d.polygon(P(*a),fill=c); ln=lambda *a,c=col,ww=w:d.line(P(*a),fill=c,width=ww,joint='curve'); el=lambda x,y,r,c=col:d.ellipse(P(x-r,y-r,x+r,y+r),fill=c); arc=lambda x,y,r,a,b,c=col,ww=w:d.arc([v for q in P(x-r,y-r,x+r,y+r) for v in q],a,b,fill=c,width=ww); bx=lambda x0,y0,x1,y1,c=col:d.rectangle(P(x0,y0,x1,y1),fill=c)
    star=lambda x,y,r,q,c=col,ph=0:[pl(x+r*cos(a),y+r*sin(a),x+r*.3*cos(a+pi/q),y+r*.3*sin(a+pi/q),x+r*.3*cos(a-pi/q),y+r*.3*sin(a-pi/q),c=c) for a in [ph+2*pi*j/q for j in range(q)]]
    if k=='arc': arc(50,50,38,0,360,ww=w//2); star(50,50,42,4,ph=pi/2); star(50,50,26,4,(255,225,255),pi/4); el(50,50,8,(255,255,255))
    elif k=='dark': el(50,50,38); el(64,42,30,(0,0,0,0)); d.ellipse(P(34,12,94,72),fill=(0,0,0,0)); star(70,40,18,4,(225,205,255),pi/2)
    elif k=='skill': star(50,46,42,5,ph=-pi/2); el(50,46,13,W8); ln(24,88,76,88)
    elif k=='skcd': arc(50,50,36,-60,230); pl(66,4,94,20,66,36); ln(50,30,50,52,66,60,c=W8,ww=int(6*u))
    elif k=='drone': pl(30,40,70,40,80,54,66,74,34,74,20,54); el(50,56,10,(255,110,80)); ln(28,42,12,28); ln(72,42,88,28); ln(4,26,24,26,ww=w//2); ln(76,26,96,26,ww=w//2)
    elif k=='weak': pl(50,8,84,24,78,62,50,92,22,62,16,24); pl(56,14,40,44,56,50,42,86,68,48,52,42,c=(30,14,60))
    elif k=='cap': pl(50,8,86,29,86,71,50,92,14,71,14,29); pl(50,24,72,37,72,63,50,76,28,63,28,37,c=dk); el(50,50,11,W8)
    elif k=='t_nav': arc(50,50,30,0,360,ww=int(6*u)); el(50,50,16); d.ellipse(P(4,36,96,64),outline=W8,width=int(5*u)); el(50,50,12); el(88,40,7,(255,200,90))
    elif k=='t_ars': [ln(*q,ww=int(9*u)) for q in ((20,18,70,72),(80,18,30,72))]; ln(58,80,80,60,c=W8); ln(42,80,20,60,c=W8); ln(72,74,84,88,c=(255,180,80)); ln(28,74,16,88,c=(255,180,80))
    elif k=='t_fun': pl(12,30,66,30,66,42,88,42,74,58,58,60,58,72,72,84,28,84,42,72,42,60,26,52,12,40); star(78,20,16,4,(255,190,80),pi/2)
    elif k=='t_inv': pl(50,8,88,28,88,72,50,92,12,72,12,28); pl(50,20,74,32,50,44,26,32,c=W8); pl(20,40,45,53,45,80,20,67,c=dk); pl(80,40,55,53,55,80,80,67,c=dk)
    elif k=='t_mod': bx(14,14,46,46); bx(54,54,86,86); bx(14,54,46,86,dk); bx(54,14,86,46,dk); el(30,30,8,W8); el(70,70,8,W8); star(70,30,14,4,(255,200,90),pi/2)
    elif k=='t_cod': pl(50,24,14,14,14,78,50,88); pl(50,24,86,14,86,78,50,88,c=dk); [ln(22,30+q*14,42,35+q*14,c=W8,ww=int(4*u)) for q in range(3)]; [ln(78,30+q*14,58,35+q*14,c=col,ww=int(4*u)) for q in range(3)]
    elif k=='t_mer': pl(12,22,26,22,32,36,90,36,80,66,36,66); el(42,80,8,W8); el(74,80,8,W8); [ln(46+q*14,40,46+q*13,62,c=dk,ww=int(4*u)) for q in range(3)]
    elif k=='t_fac': ln(24,8,24,94,c=W8); pl(28,12,88,12,72,32,88,54,28,54); star(50,33,16,5,(255,200,90),-pi/2)
    elif k=='t_lab': pl(40,8,60,8,60,38,86,82,76,92,24,92,14,82,40,38); pl(33,62,67,62,78,82,72,86,28,86,22,82,c=(110,255,170)); el(44,74,5,W8); el(58,68,4,W8); ln(34,10,66,10,c=W8)
    elif k=='t_ret': arc(50,50,38,0,360); arc(50,50,22,0,360,c=W8,ww=int(6*u)); el(50,50,8,(255,190,80)); ln(50,50,88,12,c=(255,190,80),ww=int(5*u)); pl(78,6,94,6,94,22)
    elif k=='t_test': pl(50,8,94,86,6,86); pl(50,26,78,78,22,78,c=(60,40,10)); bx(46,42,54,62,(255,200,90)); el(50,70,4,(255,200,90))
    im=im.resize((n,n),Image.BOX); a=np.asarray(im).copy(); m=a[...,3]>110; p=np.pad(m,1); nb=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m; a[...,3]=np.where(m,255,0); a[nb]=(12,14,26,255); return Image.fromarray(a,'RGBA')
G2=['arc','dark','skill','skcd','drone','weak','cap']; T2=['t_nav','t_ars','t_fun','t_inv','t_mod','t_cod','t_mer','t_fac','t_lab','t_ret','t_test']
def atlas(ims,n,cols,path):
    o=Image.new('RGBA',(cols*n,((len(ims)+cols-1)//cols)*n)); 
    for i,im in enumerate(ims): o.paste(im,((i%cols)*n+(n-im.width)//2,(i//cols)*n+(n-im.height)//2))
    o.save(path,optimize=True)
if __name__=='__main__':
    sp.loader.exec_module(W); WIDS=['sword','sword_solar','sword_umbra','sword_nebula','pistol','pistol_arc','pistol_inc','scythe','scythe_blood','scythe_void','spear','spear_storm','spear_thorn','whip','whip_venom','whip_aurora','dagger','dagger_umbra','dagger_ember','dagger_frost']
    IT=items(); IT.update(items2()); redo='--pack' not in sys.argv; only=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else None   # --only a,b: vuelve a renderizar solo esos (el resto sale de RAWDIR)
    if redo:
        for w in WIDS:
            if only and w not in only: continue
            sc=scene(32,amb=.72); sc['icon_sun']=2.0; obs=weapon(w); cam_icon(sc,obs,96); shot(sc,f'{RAW}/w_{w}.png')
        for k,f in IT.items():
            if only and k not in only: continue
            sc=scene(32,amb=1.0); f(); cam_icon(sc,[o for o in sc.objects if o.type=='MESH'],64); shot(sc,f'{RAW}/i_{k}.png')
    atlas([pix(f'{RAW}/w_{w}.png',94) for w in WIDS],96,5,f'{OUT}/weapons.png')
    G=['hp','shield','speed','regen','loot','magnet','dodge','ult','leech','thorn','fury','revive','dmg','crit','critd','rate','kb','range','multi','alien','mech','golem','boss','exec','fire','frost','shock','acid']
    atlas([pix(f'{RAW}/i_{k}.png',62) for k in IT]+[glyph(k) for k in G]+[glyph2(k) for k in G2+T2],64,10,f'{OUT}/items.png')
    json.dump({'weapons':{'n':96,'cols':5,'ids':WIDS},'items':{'n':64,'cols':10,'ids':list(IT)+['m_'+k for k in G+G2]+T2}},open(f'{OUT}/icons.json','w')); print('iconos',len(WIDS),len(IT)+len(G+G2+T2))
