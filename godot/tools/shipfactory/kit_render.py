# Renderiza el kit de la nave (objetos, muros, puertas, trofeos, piezas de cada zona) con la proyección propia de la nave: 1 m = (36,18) px de juego, 1 px de arte = 2 px.
# uso: python3 kit_render.py RAW [--part i/n] [--only id,...]    luego: python3 kit_pack.py RAW
import sys, os, json, math
RAW=sys.argv[1]; os.makedirs(RAW,exist_ok=True); PART=[int(v) for v in sys.argv[sys.argv.index('--part')+1].split('/')] if '--part' in sys.argv else (0,1); ONLY=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else None
sys.argv=[sys.argv[0],RAW+'/_ico']
import kit_objs as KO, kit_walls as KW
from kit_objs import *
import bosses, mobs, planets, objs, icons
SG=36/2*2**.5; PPM=SG; SSS=4; ELV=math.radians(30)   # px de arte por metro de pantalla
def fit(before,h,w=None):
    """escala lo creado desde `before` para que mida h m de alto y w de ancho como mucho, centrado y apoyado en z=0"""
    bpy.context.view_layer.update(); ob=[o for o in bpy.context.scene.objects if o not in before]; P=[o.matrix_world@v.co for o in ob if o.type=='MESH' for v in o.data.vertices]; lo=[min(p[i] for p in P) for i in range(3)]; hi=[max(p[i] for p in P) for i in range(3)]; k=h/(hi[2]-lo[2])
    if w: k=min(k,w/max(hi[0]-lo[0],hi[1]-lo[1]))
    e=bpy.data.objects.new('fit',None); bpy.context.collection.objects.link(e); c0=((lo[0]+hi[0])/2,(lo[1]+hi[1])/2)
    for o in ob: o.parent=o.parent or e
    e.scale=(k,k,k); e.location=(-c0[0]*k,-c0[1]*k,-lo[2]*k); return e
def place(fn,h,w=None,z=0.0,stand=False,y=0.0):
    before=set(bpy.context.scene.objects); fn()
    if stand:   # los iconos miran hacia +z: se ponen de pie mirando a -y
        t=bpy.data.objects.new('st',None); bpy.context.collection.objects.link(t); t.rotation_euler=(pi/2,0,0)
        for o in list(bpy.context.scene.objects):
            if o not in before and o is not t: o.parent=t
        bpy.context.view_layer.update(); b2=before
        ob=[o for o in bpy.context.scene.objects if o not in before and o.type=='MESH']; P=[o.matrix_world@v.co for o in ob for v in o.data.vertices]; lo=[min(p[i] for p in P) for i in range(3)]; hi=[max(p[i] for p in P) for i in range(3)]; k=min(h/(hi[2]-lo[2]),(w or 9)/max(hi[0]-lo[0],.01)); t.scale=(k,k,k); t.location=(-(lo[0]+hi[0])/2*k,-(lo[1]+hi[1])/2*k+y,z-lo[2]*k); return t
    e=fit(before,h,w); e.location.z+=z; e.location.y+=y; return e
ITEMS={}
def item(k):
    if not ITEMS: [ITEMS.update(f() or {}) for f in (icons.items,icons.items2,icons.items3)]
    return ITEMS[k]
def trophy(k,gold):
    def fn(f):
        c(0,0,0,.44,.12,D(),seg=8); c(0,0,.12,.34,.46,W() if not gold else M((.30,.26,.36)),.30,8); c(0,0,.58,.40,.08,G(),seg=8); torus((0,0,.13),.41,.022,LC() if not gold else E((1,.8,.35),1.8,3),seg=20,sides=5); b(0,-.325,.28,.24,.03,.14,G(),0); place(item(k),.62,.70,.72,True); c(0,0,.66,.38,.82,E((.65,.90,1),.12,3,.16),seg=18,bev=0); torus((0,0,1.48),.38,.02,G(),seg=22,sides=5)
    return fn
def ore(k): return lambda f:(c(0,0,0,.22,.08,D(),seg=6),c(0,0,.08,.17,.34,M((.40,.36,.33)),.14,6),c(0,0,.42,.21,.05,S(),seg=6),torus((0,0,.45),.18,.016,LO(),seg=18,sides=5),place(item(k),.42,.44,.48,True))
def statue(fn_,h,w): return lambda f:(plinth(.92,.34,8,E((1,.8,.35),1.7,3),M((.36,.32,.42))),b(0,-.86,.10,.60,.05,.16,G(),0),place(fn_,h,w,.34))
def mob(i):
    def fn(): p=mobs.pose('idle',0.0); mobs.MOBS[i][0](p)
    return fn
Z=lambda z,i:planets.P[z][i][2]; clear_mt=lambda:planets._MT.clear()
ORES=dict(d1='ambar',d2='obsidiana',d3='cuarzo',d4='hierro',d5='escarcha',d6='savia',z1='icor',z2='fragmento',z3='vidrio',z4='zafiro',z5='rubi',z6='perla',d7='oro',d8='cobalto',d9='acero',d10='lagrima',d11='topacio',d12='turquesa',d13='titanio',d14='aurora',d15='azufre',d16='iridio',d17='espora',d18='cronita')
TROPH=dict(z1='corona',z2='corazon',z3='aguijon',z4='colmillo',z5='magma',z6='halo',d1='glandula',d2='sello',d3='prisma',d4='cfundido',d5='esquirla',d6='semilla',d7='mascara',d8='ojo',d9='yunque',d10='sigilo',d11='garra',d12='caliz',d13='nucleotit',d14='campana',d15='brasa',d16='engranaje',d17='micelio',d18='pendulo')
for k,v in TROPH.items(): add('tr_'+k,1,1,1.6,trophy(v,k[0]=='z'),1,2)
for k,v in ORES.items(): add('or_'+k,.5,.5,.95,ore(v),1,2)
for i,(fn_,h,w) in dict(queen=(lambda:bosses.queen('idle',0),1.75,1.9),root=(lambda:bosses.root('idle',0),1.8,1.8),scorp=(lambda:bosses.scorp('idle',0),1.5,1.9),levi=(lambda:bosses.levi('idle',0),1.7,1.9),magma=(lambda:bosses.magma('idle',0),1.8,1.8),seraph=(lambda:bosses.seraph('idle',0),1.9,1.9)).items(): add('st_'+i,2,2,2.3,statue(fn_,h,w),1,4)
for i in ('fund','ent','rey','campa','molde','reloj'): add('st_'+i,1.5,1.5,2.0,(lambda i:lambda f:(plinth(.70,.28,8,E((1,.8,.35),1.7,3),M((.30,.34,.44))),place(mob(i),1.55,1.45,.28)))(i),1,4)
R3=lambda fn_,h,w,r=.62,z=.16:lambda f:(clear_mt(),plinth(r,z,8,LO(),M((.40,.44,.54))),place(fn_,h,w,z))
import kit as KT
def hongo():
    v=E((.62,1,.30),1.7,3); m=M((.46,.24,.52)); [ (tube([(x,y,0),(x*1.2,y*1.2,h*.5),(x*1.35,y*1.35,h)],[.10,.08,.06],M((.62,.45,.62)),8),sph((x*1.35,y*1.35,h),r_,m,(1,1,.62),3,.06),[sph((x*1.35+r_*.6*cos(a),y*1.35+r_*.6*sin(a),h+r_*.36),.045,v,sub=1) for a in (.2,1.7,3.2,4.7)]) for x,y,h,r_ in ((0,0,.95,.34),(-.26,-.12,.55,.22),(.24,-.18,.42,.18))]
def capullo(): sph((0,0,.62),.42,M((.40,.24,.48)),(1,1,1.45),3,.05); [tube([(.44*cos(a),.44*sin(a),0),(.40*cos(a+.3),.40*sin(a+.3),.6),(.10*cos(a+.6),.10*sin(a+.6),1.3)],[.07,.05,.02],M((.62,.30,.58)),6) for a in [2*pi*k/6 for k in range(6)]]; sph((0,-.30,.66),.20,E((.62,1,.30),1.7,3),(1,.6,1.4),3)
def arco_ruina(): m=M((.52,.54,.47)); m2=M((.40,.43,.37)); [[b(s*.62,0,.36*k,.36,.40,.34,m if k%2 else m2,.03) for k in range(4)] for s in (-1,1)]; [box((.74*cos(a),0,1.36+.56*sin(a)),(.34,.38,.30),m if k%2 else m2,(0,-a,0),.03) for k,a in enumerate([pi*(q+.5)/7 for q in range(7)])]; [sph((x,-.12,z),.11,LF(k),(1.3,.7,.6),2,.15,k) for k,(x,z) in enumerate(((-.7,1.6),(.2,1.98),(.66,.6),(-.55,.2)))]; torus((0,.0,1.0),.44,.035,E((.45,.95,1),1.8,3),(pi/2,0,0),28,6); sph((0,0,1.0),.40,E((.45,.95,1),.6,2,.4),(1,.08,1),3)
def flor_cristal(): leafs(.05,9,.40,.45,3,[M((.16,.44,.40)),M((.22,.56,.46))],.22); [shard((.12*cos(a),.12*sin(a),.25),.07,.62+.12*(k%2),E((.40,.98,.92),1.2,3),(.30*sin(a),-.30*cos(a)),0,6) for k,a in enumerate([2*pi*q/5 for q in range(5)])]
def lampz(col,m): return lambda f:(c(0,0,0,.22,.08,M(tuple(v*.6 for v in m)),seg=8),tube([(0,0,.05),(0,0,1.25)],[.05,.035],M(m),8),c(0,0,1.20,.16,.05,M(m),seg=8),sph((0,0,1.44),.17,E(col,1.9,3),(1,1,1.2),3),ring(3,.17,lambda x,y,a:tube([(x,y,1.24),(x*1.2,y*1.2,1.45),(x*.4,y*.4,1.72)],.018,M(m),5)))
for z,(pl,ph,pw,pf,re,rh,rw,col,m,ban) in {
 'z1':(hongo,1.2,.95,1,capullo,1.55,1.3,(.62,1,.30),(.55,.32,.60),((.34,.18,.40),(.62,1,.30))),
 'z2':(flor_cristal,1.15,.95,1,arco_ruina,1.95,1.45,(.45,.95,1),(.50,.52,.44),((.20,.36,.24),(.45,.95,1))),
 'z3':(lambda:planets.cactus(1.6,3,2),1.45,.95,1,planets.colossus,1.75,1.4,(1,.72,.28),(.72,.50,.24),((.72,.44,.26),(.20,.86,.82))),
 'z4':(lambda:planets.frosttree(2.4,3),1.7,1.0,1,lambda:planets.monolith(4,.8),1.8,1.3,(.55,.95,1),(.52,.62,.78),((.26,.42,.62),(.86,.97,1))),
 'z5':(lambda:planets.fcoral(1.0,3),1.2,.95,1,planets.titan5,1.75,1.4,(1,.45,.15),(.34,.30,.34),((.24,.18,.22),(1,.48,.16))),
 'z6':(lambda:planets.blossom(2.6,4,(.95,.62,.85)),1.75,1.05,1,planets.rotunda,1.6,1.4,(1,.86,.55),(.90,.76,.42),((.48,.40,.66),(1,.82,.44)))}.items():
    add('pl_'+z,1,1,ph+.4,(lambda pl,ph,pw,z:lambda f:(clear_mt(),pot(.34,.30,[W(),M((.52,.54,.47)),M((.78,.45,.30)),W2(),M((.30,.27,.31)),M((.92,.90,.96))][int(z[1])-1]),place(pl,ph,pw,.26)))(pl,ph,pw,z),1,2)
    add('re_'+z,1.5,1.5,rh+.3,R3(re,rh,rw),1,4); add('la_'+z,.5,.5,1.8,lampz(col,m),1,1); add('ba_'+z,1,0,2.2,w_bandera(*ban),1,2,'wall')
def meta(): return {i:dict(w=K[i][0],d=K[i][1],h=K[i][2],fr=K[i][4],rots=K[i][5],mt=K[i][6]) for i in K}
def jobs():
    J=[(i,'%s_%d_%d'%(i,r,f),r,(lambda i,f:lambda:K[i][3](f/K[i][4]))(i,f),None) for i in K for r in range(K[i][5]) for f in range(K[i][4])]
    for st in KW.STY:
        for v in ('a','b','v','p'):
            for cut in (False,True):
                if cut and v in 'bv' or st=='casco' and not cut: continue
                for r in (0,1): J.append(('W_'+st,'W_%s_%s%s_%d'%(st,v,'c' if cut else '',r),r,(lambda st,v,cut:lambda:KW.wall(st,v,cut))(st,v,cut),None))
        for cut in (False,True): J.append(('W_'+st,'P_%s%s'%(st,'_c' if cut else ''),0,(lambda st,cut:lambda:KW.post(st,cut))(st,cut),None))
    for k in (0,1):
        for r in (0,1):
            for f in range(7): J.append(('door%d'%k,'D_%d_%d_%d'%(k,r,f),r,(lambda k,f:lambda:KW.leaf(k,f/6))(k,f),lambda:KW.wall('metal','p')))
    for r in (0,1): J.append(('slab','S_%d'%r,r,KW.slab,None))
    return J
def main():
    out={}
    for q,(own,name,r,fn,hold) in enumerate(jobs()):
        if (ONLY and own not in ONLY) or q%PART[1]!=PART[0]: continue
        sc=scene(14,sun=2.7,amb=.80); sc.cycles.denoising_quality='FAST'; sc.render.threads_mode='FIXED'; sc.render.threads=1; KO.clear(); random.seed(5); hs=set()
        if hold: hold(); hs=set(sc.objects)
        fn(); T0=bpy.data.objects.new('p',None); sc.collection.objects.link(T0)
        for o in list(sc.objects):
            if o is not T0 and o.parent is None: o.parent=T0
        T0.rotation_euler=(0,0,r*pi/2); bpy.context.view_layer.update()
        rt=Vector((.70711,.70711,0)); up=Vector((-.70711*sin(ELV),.70711*sin(ELV),cos(ELV))); fwd=Vector((.70711*cos(ELV),-.70711*cos(ELV),sin(ELV)))
        P=[o.matrix_world@v.co for o in sc.objects if o.type=='MESH' and (o not in hs) for v in o.data.vertices]; us=[p.dot(rt)*PPM for p in P]; vs=[p.dot(up)*PPM for p in P]
        x0,x1,y0,y1=math.floor(min(us))-1,math.ceil(max(us))+1,math.floor(min(vs))-1,math.ceil(max(vs))+1; w,h=x1-x0,y1-y0
        cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=max(w,h)/PPM; cam.data.clip_end=200; cam.location=rt*((x0+x1)/2/PPM)+up*((y0+y1)/2/PPM)+fwd*60; cam.rotation_euler=Euler((pi/2-ELV,0,pi/4)); sc.render.resolution_x=w*SSS; sc.render.resolution_y=h*SSS
        lights(sc)
        for o in hs: o.is_holdout=True
        shot(sc,f'{RAW}/{name}.png')
        if any(m.name in FXM for o in sc.objects if o.type=='MESH' for m in o.data.materials):
            sc.render.engine='BLENDER_WORKBENCH'; sh=sc.display.shading; sh.light='FLAT'; sh.color_type='OBJECT'; sc.display.render_aa='OFF'
            for o in sc.objects:
                if o.type=='MESH': t=FXM.get(o.data.materials[0].name,0) if o.data.materials else 0; o.color=((t*32/255)**2.2,0,0,1); o.is_holdout=False
            sc.render.resolution_x=w; sc.render.resolution_y=h; shot(sc,f'{RAW}/{name}.fx.png')
        out[name]=[x0,y1,own]; print(name,w,h,flush=True)
    json.dump(out,open(f'{RAW}/m_{PART[0]}{"o" if ONLY else ""}.json','w')); json.dump(meta(),open(f'{RAW}/objs.json','w'))
main()
