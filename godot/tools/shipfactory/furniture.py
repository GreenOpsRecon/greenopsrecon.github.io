# Mobiliario de la nave modelado a mano con primitivas (bpy/bmesh), diseñado para la nave construida (render.py).
# Cada pieza de assets/pieces.json (huella X,Z,wx,wz,h en metros; la colisión no cambia) se construye según su nombre
# y su orientación (FRONT: hacia dónde mira el frente). build(d) -> lista de objetos (el primero es el padre).
import bpy, bmesh, math
from mathutils import Vector, Matrix
W3=lambda X,Z,Y=0.0:(X,-Z,Y)
_M={}
FXT={'f_violet':3,'f_screen':1,'f_screen2':1,'f_holo':2,'f_glow':3,'f_crystal':3,'f_fleshl':3,'f_redl':4,'f_amber':4,'f_water':5}   # máscara de animación (pack.py/ship_map.gd)
HOLOS=[]                                     # proyecciones holográficas animadas: {k,x,z,y} (las dibuja HoloTable en el juego)
def mat(name,col,em=None,es=0.0,alpha=1.0,rough=.6,metal=0.0):
    if name in _M: return _M[name]
    m=bpy.data.materials.new('f_'+name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    lin=lambda c:tuple(v**2.2 for v in c); col=lin(col); em=lin(em) if em else None             # colores dados en sRGB
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=es
    if alpha<1: b.inputs['Alpha'].default_value=alpha
    _M[name]=m; return m
def M(): return dict(
    steel=mat('steel',(.36,.39,.45)), dark=mat('dark',(.1,.11,.14)), panel=mat('panel',(.6,.63,.69)), white=mat('white',(.82,.84,.87)),
    orange=mat('orange',(.85,.4,.1)), yellow=mat('yellow',(.85,.66,.1)), red=mat('red',(.7,.12,.12)),
    screen=mat('screen',(.1,.5,.6),(.3,.85,1),2.2), screen2=mat('screen2',(.1,.5,.2),(.3,1,.5),2), redl=mat('redl',(.6,.1,.1),(1,.2,.25),2.5),
    amber=mat('amber',(.6,.4,.1),(1,.65,.2),2.5), glow=mat('glow',(.3,.8,1),(.35,.85,1),3), violet=mat('violet',(.6,.3,.9),(.75,.4,1),3),
    holo=mat('holo',(.2,.7,.9),(.35,.9,1),1.2,alpha=.22), glass=mat('glass',(.6,.85,1),(.2,.5,.7),.3,alpha=.3,rough=.1),
    water=mat('water',(.1,.45,.8),(.1,.35,.6),1.2,alpha=.55,rough=.1),
    wood=mat('wood',(.42,.26,.13)), wood2=mat('wood2',(.55,.36,.18)), fabric=mat('fabric',(.3,.36,.5),rough=.9), cushion=mat('cushion',(.55,.6,.72),rough=.9),
    leaf=mat('leaf',(.15,.45,.2),rough=.8), pot=mat('pot',(.78,.74,.68)), teal=mat('teal',(.15,.45,.5)), olive=mat('olive',(.35,.4,.25)),
    flesh=mat('flesh',(.45,.06,.1),rough=.4), fleshl=mat('fleshl',(.7,.15,.22),(1,.2,.3),.8,rough=.3), bone=mat('bone',(.78,.72,.6)),
    gold=mat('gold',(.8,.6,.2),metal=.6,rough=.4), crystal=mat('crystal',(.3,.9,1),(.3,.9,1),2.5,alpha=.75,rough=.1))
FRONT={'consola_izq':(1,0),'silla_izq':(-1,0),'silla_mando':(0,1),'consola_der':(0,1),'silla_der':(0,-1),'capsula1':(1,0),'capsula2':(1,0),
       'terminal_inc':(0,1),'rack1':(0,1),'rack2':(0,1),'rack3':(0,1),'mesa_a':(1,0),'mesa_b':(1,0),'silla_a':(-1,0),'silla_b':(-1,0),
       'mesa_c':(0,1),'mesa_d':(0,1),'armero1':(1,0),'armero2':(1,0),'cabina1':(0,1),'cabina2':(0,1),'cabina3':(0,1),'arcade':(1,0),
       'armario_f':(1,0),'motor':(0,1),'bandeja':(0,1),'quiosco1':(0,1),'quiosco2':(0,1),'trono':(1,1),'maquina':(0,-1),
       'acuario':(0,1),'sofa1':(0,1),'sofa2':(-1,0),'aparador':(0,-1),'terminal_s':(0,1),'mesa_mods':(0,1),'silla_helm':(1,0)}
class P:
    """constructor de una pieza: coordenadas locales u (derecha), v (frente), y (altura) sobre el centro de la huella"""
    def __init__(s,d,name):
        s.c=Vector((d['X'],d['Z'])); s.y0=float(d['h']); f=FRONT.get(d['n'],(0,1)); fv=Vector(f).normalized()
        s.f=fv; s.r=Vector((fv.y,-fv.x)); s.obs=[]; s.name=name
        s.wx,s.wz=d['wx'],d['wz']
        # ancho/fondo de la huella en ejes locales
        s.W=abs(s.r.x)*s.wx+abs(s.r.y)*s.wz; s.D=abs(s.f.x)*s.wx+abs(s.f.y)*s.wz
        s.rot=math.atan2(-s.f.y,s.f.x)                          # en Blender (y = -Z)
    def at(s,u,v): p=s.c+s.r*u+s.f*v; return p
    def holo(s,k,u,v,y): p=s.at(u,v); HOLOS.append(dict(k=k,x=round(p.x,3),z=round(p.y,3),y=round(s.y0+y,3)))
    def _add(s,bm,m,loc,rot=0.0):
        me=bpy.data.meshes.new(s.name); bm.to_mesh(me); bm.free(); me.materials.append(m)
        o=bpy.data.objects.new(f'{s.name}_{len(s.obs)}',me); bpy.context.scene.collection.objects.link(o)
        o.location=loc; o.rotation_euler=(0,0,rot); s.obs.append(o)
        return o
    def box(s,u,v,y,su,sv,h,m,rz=0.0):
        """caja centrada en (u,v), base a la altura y"""
        bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=(sv,su,h),verts=bm.verts)
        bmesh.ops.translate(bm,vec=(0,0,h/2),verts=bm.verts)
        p=s.at(u,v); return s._add(bm,m,Vector(W3(p.x,p.y,s.y0+y)),s.rot+rz)
    def slant(s,u,v,y,su,sv,h,m,tilt):
        """caja inclinada hacia el frente (pantallas, respaldos)"""
        o=s.box(u,v,y,su,sv,h,m); o.rotation_euler=(0,-tilt,s.rot); return o
    def cyl(s,u,v,y,r,h,m,seg=12,r2=None):
        bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=r if r2 is None else r2,depth=h)
        bmesh.ops.translate(bm,vec=(0,0,h/2),verts=bm.verts); p=s.at(u,v); return s._add(bm,m,Vector(W3(p.x,p.y,s.y0+y)))
    def ball(s,u,v,y,r,m,sz=1.0,seg=10):
        bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=max(6,seg//2+1),radius=r)
        bmesh.ops.scale(bm,vec=(1,1,sz),verts=bm.verts); p=s.at(u,v); return s._add(bm,m,Vector(W3(p.x,p.y,s.y0+y)))
# ------------------------------------------------------------------ diseños
def console(p,m,long=True):
    W,D=p.W,p.D
    p.box(0,-D*.15,0,W*.95,D*.55,.85,m['panel']); p.box(0,-D*.15,.85,W*.95,D*.6,.06,m['dark'])
    p.box(0,D*.18,0,W*.95,D*.1,.5,m['steel']); p.box(0,D*.24,.12,W*.8,.02,.04,m['glow'])
    p.slant(0,-D*.05,.9,W*.85,.05,.28,m['screen'],.5)
    n=max(1,int(W/0.9))
    for i in range(n): p.slant(-W*.42+W*.84*(i+.5)/n,-D*.32,.92,W*.84/n-.08,.04,.42,m['screen'] if i%2==0 else m['screen2'],-.25)
def chair(p,m,big=False):
    k=1.3 if big else 1.0
    p.cyl(0,0,0,.22*k,.05,m['dark']); p.cyl(0,0,.05,.05,.38,m['steel'])
    p.box(0,0,.42,.5*k,.5*k,.1,m['fabric']); p.box(0,-.22*k,.5,.48*k,.08,.55*k,m['fabric'])
    p.box(-.27*k,0,.5,.06,.4*k,.2,m['steel']); p.box(.27*k,0,.5,.06,.4*k,.2,m['steel'])
    if big: p.box(0,-.24*k,1.05,.4,.1,.2,m['fabric']); p.box(-.45,.15,.3,.25,.5,.45,m['panel']); p.box(.45,.15,.3,.25,.5,.45,m['panel']); p.box(-.45,.15,.75,.22,.3,.03,m['screen']); p.box(.45,.15,.75,.22,.3,.03,m['screen'])
def holotable(p,m):
    p.cyl(0,0,0,1.15,.25,m['dark'],seg=8); p.cyl(0,0,.25,1.0,.5,m['panel'],seg=8); p.cyl(0,0,.75,.95,.05,m['glow'],seg=8)
    p.cyl(0,0,.8,.85,.04,m['dark'],seg=8)
    for i in range(8):
        a=i*math.pi/4; p.box(math.cos(a)*1.02,math.sin(a)*1.02,.28,.2,.08,.4,m['screen'],rz=a)
def capsule(p,m):
    p.cyl(0,0,0,.68,.25,m['steel'],seg=12); p.cyl(0,0,.25,.6,.06,m['glow'],seg=12)
    p.cyl(0,0,.31,.52,1.55,m['glass'],seg=12); p.cyl(0,0,1.86,.62,.3,m['steel'],seg=12,r2=.45)
    p.box(0,0,.5,.32,.18,1.0,m['teal']); p.ball(0,0,1.55,.13,m['teal'])                 # silueta dormida dentro
    for a in (.8,2.4,4.0,5.6): p.box(math.cos(a)*.58,math.sin(a)*.58,.25,.08,.08,1.7,m['dark'],rz=a)
    p.box(0,.66,.4,.3,.06,.25,m['screen'])
def modbench(p,m):
    """mesa de mods: banco angular con ranuras luminosas para 8 cartas, núcleo de éter y pantalla lateral"""
    W,D=p.W*.96,p.D*.94
    p.box(0,0,0,W,D,.1,m['dark']); p.box(0,0,.1,W*.84,D*.7,.5,m['steel']); p.box(0,0,.6,W,D,.09,m['panel']); p.box(0,0,.69,W*.94,D*.86,.03,m['dark'])
    for s in (-1,1): p.box(s*W*.45,0,.08,.1,D*.9,.52,m['orange']); p.box(s*W*.25,D*.36,.18,.3,.03,.24,m['violet'])
    for i in range(8): p.box((i%4-1.5)*.26,(i//4-.5)*.34,.72,.19,.27,.025,m['violet'] if i in(0,2,5,7) else m['screen'])
    p.cyl(W*.4,-.18,.72,.15,.1,m['steel'],seg=8); p.cyl(W*.4,-.18,.82,.11,.3,m['violet'],seg=6,r2=.03)
    p.box(-W*.42,-.2,.72,.07,.3,.34,m['dark']); p.slant(-W*.4,-.2,.8,.32,.05,.3,m['screen'],.3)
    p.holo('mods',0,0,.75)
def terminal(p,m,h=1.15):
    p.box(0,-.05,0,.5,.4,.12,m['dark']); p.box(0,-.05,.12,.16,.12,h-.4,m['steel'])
    p.slant(0,0,h-.3,.6,.08,.42,m['panel'],.35); p.slant(0,.03,h-.27,.5,.04,.34,m['screen'],.35)
def crystal(p,m):
    p.cyl(0,0,0,.42,.35,m['panel'],seg=8); p.cyl(0,0,.35,.36,.05,m['glow'],seg=8)
    p.cyl(0,0,.5,0.0,.45,m['crystal'],seg=6,r2=.18); p.cyl(0,0,.95,.18,.5,m['crystal'],seg=6,r2=0.0)
def rack(p,m):
    p.box(0,0,0,p.W*.85,p.D*.7,1.9,m['dark']); p.box(0,p.D*.36,.05,p.W*.8,.02,1.8,m['steel'])
    for i in range(7):
        p.box(0,p.D*.37,.2+i*.24,p.W*.7,.02,.14,m['panel'])
        p.box(-p.W*.25,p.D*.38,.25+i*.24,.06,.02,.04,m['screen2'] if i%3 else m['amber'])
        p.box(-p.W*.1,p.D*.38,.25+i*.24,.06,.02,.04,m['screen'])
def desk(p,m,screens=2):
    W,D=p.W,p.D
    p.box(0,0,.72,W*.95,D*.9,.06,m['panel']); p.box(-W*.42,0,0,.06,D*.8,.72,m['steel']); p.box(W*.42,0,0,.06,D*.8,.72,m['steel'])
    p.box(0,-D*.35,.1,W*.8,.05,.55,m['steel'])
    for i in range(screens):
        u=-W*.25+W*.5*i/(max(1,screens-1)) if screens>1 else 0
        p.box(u,-D*.25,.78,.06,.06,.18,m['dark']); p.slant(u,-D*.25,.95,.55,.04,.36,m['screen'] if i==0 else m['screen2'],-.15)
    p.box(0,D*.1,.78,.5,.18,.03,m['dark'])
def labbench(p,m):
    W,D=p.W,p.D
    p.box(0,0,0,W*.95,D*.85,.85,m['white']); p.box(0,0,.85,W,D*.9,.05,m['dark']); p.box(0,D*.43,.1,W*.85,.02,.6,m['panel'])
    p.cyl(-W*.3,0,.9,.1,.22,m['glass']); p.cyl(-W*.3,0,.9,.08,.12,m['fleshl']); p.cyl(-W*.12,.1,.9,.07,.18,m['glass']); p.cyl(-W*.12,.1,.9,.055,.08,m['screen2'])
    p.box(W*.2,-.05,.9,.4,.35,.12,m['steel']); p.cyl(W*.2,-.05,1.02,.12,.03,m['holo']); p.cyl(W*.2,-.05,1.05,.1,.35,m['holo'],r2=.02); p.holo('mini',W*.2,-.05,1.05)
def weaponrack(p,m):
    W,D=p.W,p.D
    p.box(0,-D*.1,0,W,D*.5,2.1,m['dark']); p.box(0,D*.15,.1,W*.9,.03,1.9,m['steel'])
    cols=[m['orange'],m['panel'],m['red'],m['steel']]
    for i in range(4):
        u=-W*.36+W*.72*i/3
        p.box(u,D*.22,.45,.07,.08,1.25,cols[i]); p.box(u,D*.22,1.45,.14,.09,.18,m['dark']); p.box(u,D*.27,.9,.05,.03,.3,m['glow'])
    p.box(0,D*.2,1.95,W*.9,.06,.05,m['glow'])
def armorcab(p,m,col):
    W,D=p.W,p.D
    p.box(0,-D*.38,0,W*.9,D*.14,2.2,m['steel']); p.box(-W*.43,-D*.1,0,.08,D*.6,2.2,m['steel']); p.box(W*.43,-D*.1,0,.08,D*.6,2.2,m['steel']); p.box(0,-D*.1,0,W*.9,D*.6,.15,m['dark']); p.box(0,-D*.1,2.05,W*.9,D*.6,.15,m['steel']); p.box(0,D*.21,0,W*.9,.06,.15,m['dark']); p.box(0,D*.21,2.05,W*.9,.06,.15,m['dark'])
    p.box(-W*.43,D*.21,.15,.08,.06,1.9,m['dark']); p.box(W*.43,D*.21,.15,.08,.06,1.9,m['dark']); p.box(0,D*.15,.18,W*.75,.02,1.85,m['holo'])
    p.box(0,D*.24,2.1,W*.5,.02,.04,m['glow'])
    # armadura
    p.box(-.1,0,.15,.12,.14,.75,col); p.box(.1,0,.15,.12,.14,.75,col); p.box(0,0,.9,.42,.24,.6,col); p.box(0,.05,1.05,.25,.04,.2,m['glow'])
    p.box(-.27,0,.9,.1,.14,.55,col); p.box(.27,0,.9,.1,.14,.55,col); p.box(0,0,1.52,.2,.2,.24,col); p.box(0,.1,1.6,.15,.02,.05,m['glow'])
def pedestal(p,m):
    p.cyl(0,0,0,1.25,.18,m['dark'],seg=8); p.cyl(0,0,.18,1.05,.12,m['panel'],seg=8); p.cyl(0,0,.3,.9,.04,m['glow'],seg=8)
    p.cyl(0,0,.34,.75,.12,m['steel'],seg=8)
    for i in range(4): a=i*math.pi/2+math.pi/4; p.box(math.cos(a)*.98,math.sin(a)*.98,.15,.35,.12,.06,m['screen'],rz=a)
    p.cyl(0,0,.46,.65,1.1,m['holo'],seg=8,r2=.75)
    p.holo('ped',0,0,.46)
def arcade(p,m):
    p.box(0,-.05,0,.7,.6,1.6,m['dark']); p.box(0,-.05,1.6,.72,.62,.1,m['orange']); p.slant(0,.2,.95,.55,.05,.5,m['screen'],.25)
    p.box(0,.28,.85,.6,.2,.08,m['panel']); p.box(-.1,.32,.93,.05,.05,.06,m['red']); p.box(.12,.33,.93,.06,.05,.03,m['yellow'])
    p.box(0,.27,1.5,.6,.03,.1,m['amber'])
def locker(p,m):
    p.box(0,0,0,.8,.6,1.9,m['teal']); p.box(0,.3,.05,.02,.02,1.8,m['dark']); p.box(-.2,.31,1.0,.04,.02,.15,m['panel']); p.box(.2,.31,1.0,.04,.02,.15,m['panel'])
    for k in range(3): p.box(-.2,.31,1.5+k*.08,.25,.02,.03,m['dark']); p.box(.2,.31,1.5+k*.08,.25,.02,.03,m['dark'])
def motor(p,m):
    p.box(0,0,0,1.1,1.0,.25,m['dark']); p.cyl(0,0,.25,.42,.7,m['steel'],seg=10); p.cyl(0,0,.95,.3,.25,m['orange'],seg=10)
    for k in range(4): p.cyl(0,0,.35+k*.15,.46,.04,m['dark'],seg=10)
    p.box(.45,.0,.25,.15,.5,.5,m['panel']); p.box(.53,.0,.45,.02,.3,.12,m['amber']); p.cyl(-.45,.3,.25,.08,.9,m['orange'])
def workbench(p,m):
    W,D=p.W,p.D
    p.box(0,0,.8,W*.95,D*.85,.07,m['wood']); p.box(0,0,0,W*.9,D*.75,.08,m['dark'])
    for su in (-1,1):
        for sv in (-1,1): p.box(su*W*.42,sv*D*.35,0,.06,.06,.8,m['steel'])
    p.box(-W*.2,0,.87,.35,.25,.15,m['orange']); p.box(W*.15,.1,.87,.28,.18,.06,m['steel']); p.box(W*.25,-.15,.87,.05,.35,.04,m['panel'])
    p.box(0,-D*.4,.87,W*.9,.04,.45,m['steel'])
def crates(p,m,n=3):
    W,D=p.W,p.D; s=min(W,D)
    if n==1:
        crate(p,m,0,0,0,s*.85); return
    crate(p,m,-W*.22,-D*.2,0,s*.5); crate(p,m,W*.2,-D*.18,0,s*.5); crate(p,m,0,D*.22,0,s*.48)
    if n>3: crate(p,m,-W*.05,-D*.15,s*.5,s*.45)
def crate(p,m,u,v,y,s,wood=False):
    mm=m['wood2'] if wood else m['olive']
    p.box(u,v,y,s,s,s,mm); p.box(u,v,y+s*.45,s*1.02,s*1.02,s*.1,m['dark'] if not wood else m['wood'])
    p.box(u,v,y,s*1.02,s*1.02,s*.08,m['dark'] if not wood else m['wood']); p.box(u,v,y+s-.02,s*.6,s*.6,.03,m['yellow'] if not wood else m['wood'])
def drum(p,m,col):
    r=min(p.W,p.D)*.38; p.cyl(0,0,0,r,.95,col,seg=12)
    for k in (.1,.5,.85): p.cyl(0,0,k,r+.015,.05,m['dark'],seg=12)
    p.cyl(0,0,.95,r*.9,.03,m['steel'],seg=12); p.box(0,r*.98,.4,r*.6,.02,.2,m['yellow'])
def kiosk(p,m):
    p.cyl(0,0,0,.25,.06,m['dark'],seg=8); p.box(0,0,.06,.12,.12,.9,m['steel']); p.slant(0,.02,.95,.45,.06,.32,m['panel'],.4); p.slant(0,.05,.97,.38,.02,.26,m['screen'],.4)
def throne(p,m):
    p.cyl(0,0,0,1.05,.15,m['dark'],seg=10); p.cyl(0,0,.15,.95,.04,m['glow'],seg=10)
    p.box(0,0,.15,.8,.7,.4,m['panel']); p.box(0,-.2,.55,.75,.5,.12,m['fabric']); p.slant(0,-.45,.6,.75,.15,1.3,m['panel'],.25)
    p.box(0,-.52,1.75,.5,.15,.35,m['steel']); p.box(0,-.45,1.9,.35,.02,.08,m['glow'])
    p.box(-.45,-.15,.55,.12,.55,.35,m['steel']); p.box(.45,-.15,.55,.12,.55,.35,m['steel']); p.box(-.45,0,.9,.1,.2,.02,m['screen']); p.box(.45,0,.9,.1,.2,.02,m['screen'])
    for a in (0,2.1,4.2): p.box(math.cos(a)*.95,math.sin(a)*.95,.15,.08,.08,1.6,m['steel'],rz=a); p.ball(math.cos(a)*.95,math.sin(a)*.95,1.8,.08,m['glow'])
def generator(p,m):
    p.box(0,0,0,.75,.75,.15,m['dark']); p.cyl(0,0,.15,.3,1.0,m['steel'],seg=10); p.cyl(0,0,.3,.24,.7,m['glow'],seg=10)
    for k in range(4): p.cyl(0,0,.3+k*.2,.33,.04,m['dark'],seg=10)
    p.cyl(0,0,1.15,.36,.12,m['dark'],seg=10)
def machine(p,m):
    W,D=p.W,p.D
    p.box(0,0,0,W*.9,D*.8,1.3,m['panel']); p.box(0,D*.41,.75,W*.6,.02,.35,m['screen']); p.box(0,D*.41,.3,W*.7,.02,.25,m['dark'])
    for k in range(3): p.box(-W*.25+k*W*.25,D*.42,.38,.06,.02,.06,[m['redl'],m['amber'],m['screen2']][k])
    p.cyl(W*.25,-D*.1,1.3,.1,.3,m['steel']); p.box(0,0,1.3,W*.7,D*.5,.06,m['dark'])
def smallbox(p,m):
    s=min(p.W,p.D)*.8; p.box(0,0,0,s,s,s*.8,m['panel']); p.box(0,0,s*.8,s*.9,s*.9,.04,m['glow']); p.box(0,s*.5,s*.3,s*.4,.02,s*.2,m['screen'])
def aquarium(p,m):
    W,D=p.W,p.D
    p.box(0,0,0,W*.95,D*.85,.75,m['dark']); p.box(0,0,.75,W*.95,D*.85,.9,m['water']); p.box(0,0,1.65,W*.97,D*.87,.1,m['dark'])
    for (u,v,c) in ((-.4,.1,'orange'),(.2,-.1,'yellow'),(.45,.15,'red')): p.box(u,v,1.15,.12,.04,.07,m[c])
    for u in (-.55,-.1,.35): p.cyl(u,0,.75,.05,.35,m['leaf'],seg=6,r2=.01)
    p.box(0,0,.75,W*.9,D*.8,.08,m['bone']); p.box(0,D*.43,1.67,W*.8,.02,.04,m['glow'])
def sidetable(p,m):
    s=min(p.W,p.D)*.85; p.cyl(0,0,0,s*.2,.05,m['dark']); p.cyl(0,0,.05,.04,.45,m['steel']); p.cyl(0,0,.5,s*.5,.05,m['wood2'],seg=10)
    p.cyl(.05,0,.55,.06,.12,m['white']); p.cyl(-.1,.05,.55,.05,.02,m['dark'])
def sofa(p,m):
    W,D=p.W,p.D
    p.box(0,0,0,W*.95,D*.85,.25,m['dark']); p.box(0,.05,.25,W*.9,D*.7,.2,m['cushion']); p.box(0,-D*.35,.25,W*.95,D*.2,.6,m['fabric'])
    p.box(-W*.45,0,.25,.15,D*.8,.38,m['fabric']); p.box(W*.45,0,.25,.15,D*.8,.38,m['fabric'])
    n=max(2,int(W/.7))
    for i in range(n): p.box(-W*.38+W*.76*(i+.5)/n,-D*.15,.45,W*.76/n-.06,.15,.32,m['cushion'])
def coffeetable(p,m):
    W,D=p.W,p.D; p.box(0,0,0,W*.85,D*.75,.1,m['dark']); p.box(0,0,.1,W*.7,D*.6,.25,m['steel']); p.box(0,0,.35,W*.95,D*.85,.05,m['glass'])
    p.box(-W*.2,0,.4,.2,.14,.03,m['screen']); p.cyl(W*.2,.05,.4,.05,.1,m['white'])
def plant(p,m):
    p.cyl(0,0,0,.24,.42,m['pot'],seg=10,r2=.3); p.cyl(0,0,.4,.27,.04,m['dark'],seg=10)
    for i in range(7):
        a=i*2.4; r=.12+.05*(i%2); o=p.ball(math.cos(a)*r,math.sin(a)*r,.55+.08*(i%3),.2,m['leaf'],sz=.6,seg=8)
    p.ball(0,0,.85,.18,m['leaf'],sz=.8,seg=8)
def sideboard(p,m):
    p.box(0,0,0,p.W*.95,p.D*.85,.8,m['wood']); p.box(0,p.D*.43,.3,p.W*.7,.02,.04,m['dark']); p.cyl(0,0,.8,.05,.25,m['glow'],seg=6)
def container(p,m,col):
    W,D=p.W,p.D
    p.box(0,0,0,W*.95,D*.9,1.0,col)
    for k in range(5): p.box(-W*.4+W*.8*k/4,D*.46,.05,.04,.02,.9,m['dark'])
    p.box(0,0,1.0,W*.97,D*.92,.06,m['dark']); p.box(0,D*.47,.6,W*.3,.02,.18,m['yellow']); p.box(-W*.3,D*.47,.75,.08,.02,.06,m['screen2'])
def helmchair(p,m):
    p.box(0,0,0,.8,.7,.3,m['dark']); p.box(0,0,.3,.6,.65,.15,m['steel']); p.box(0,.05,.45,.55,.6,.1,m['bone'])
    p.slant(0,-.35,.45,.55,.12,1.0,m['steel'],.3); p.ball(0,-.45,1.45,.24,m['steel'],sz=.8); p.ball(0,-.38,1.38,.2,m['dark'],sz=.7)
    p.cyl(0,-.55,1.55,.03,.5,m['fleshl'],seg=6); p.box(-.38,0,.45,.08,.5,.25,m['steel']); p.box(.38,0,.45,.08,.5,.25,m['steel'])
    p.box(.38,.1,.72,.06,.2,.02,m['redl'])
def sac(p,m,k=0):
    s=min(p.W,p.D)
    p.ball(0,0,0,s*.5,m['flesh'],sz=.5,seg=12)
    for i in range(3+k%2):
        a=i*2.1+k; r=s*.2; p.ball(math.cos(a)*r,math.sin(a)*r,s*.2,s*.2,m['fleshl'],sz=1.6,seg=10)
    p.ball(0,0,s*.3,s*.24,m['fleshl'],sz=2.0,seg=10)
    for i in range(4):
        a=i*1.6+k*.7; o=p.cyl(math.cos(a)*s*.35,math.sin(a)*s*.35,0,.04,s*.5,m['flesh'],seg=6,r2=.01); o.rotation_euler=(math.cos(a)*.7,math.sin(a)*.7,0)
def biomass(p,m):
    W,D=p.W,p.D
    p.ball(0,0,0,min(W,D)*.5,m['flesh'],sz=.5,seg=12); p.ball(-W*.2,.1,.15,.3,m['flesh'],sz=.9,seg=10); p.ball(W*.15,-.1,.2,.25,m['fleshl'],seg=10)
    for i in range(6):
        a=i*1.05; o=p.cyl(math.cos(a)*W*.3,math.sin(a)*D*.3,0,.07,1.0+.3*(i%3),m['flesh'],seg=6,r2=.015)
        o.rotation_euler=(math.sin(a)*.5,-math.cos(a)*.5,0)
        p.ball(math.cos(a)*W*.3,math.sin(a)*D*.3,.05,.08,m['fleshl'],seg=8)
def build(d):
    n=d['n']; p=P(d,n); m=M()
    if n.startswith('consola'): console(p,m)
    elif n=='silla_mando': chair(p,m,big=True)
    elif n.startswith('silla') and n!='silla_helm': chair(p,m)
    elif n=='holograma': holotable(p,m)
    elif n.startswith('capsula'): capsule(p,m)
    elif n in('terminal_inc','terminal_s'): terminal(p,m)
    elif n=='cristal': crystal(p,m)
    elif n.startswith('rack'): rack(p,m)
    elif n in('mesa_a','mesa_b'): desk(p,m)
    elif n in('mesa_c','mesa_d'): labbench(p,m)
    elif n.startswith('armero'): weaponrack(p,m)
    elif n.startswith('cabina'): armorcab(p,m,{'cabina1':m['gold'],'cabina2':m['orange'],'cabina3':m['panel']}[n])
    elif n=='mesa_mods': modbench(p,m)
    elif n=='pedestal': pedestal(p,m)
    elif n=='arcade': arcade(p,m)
    elif n=='armario_f': locker(p,m)
    elif n=='motor': motor(p,m)
    elif n=='bandeja': workbench(p,m)
    elif n=='cajas_der': crates(p,m,4)
    elif n in('caja_m','caja_s','caja_f','caja_g'): crates(p,m,1)
    elif n=='caja_madera': crate(p,m,0,0,0,min(p.W,p.D)*.85,wood=True)
    elif n in('cont_a','cont_c'): drum(p,m,m['orange'] if n=='cont_a' else m['teal'])
    elif n=='cont_b': drum(p,m,m['yellow'])
    elif n.startswith('quiosco'): kiosk(p,m)
    elif n=='trono': throne(p,m)
    elif n=='generador': generator(p,m)
    elif n=='maquina': machine(p,m)
    elif n=='caja_somatica': smallbox(p,m)
    elif n=='acuario': aquarium(p,m)
    elif n=='mesilla': sidetable(p,m)
    elif n.startswith('sofa'): sofa(p,m)
    elif n=='mesa_centro': coffeetable(p,m)
    elif n.startswith('planta'): plant(p,m)
    elif n=='aparador': sideboard(p,m)
    elif n in('cont_d','cont_e'): container(p,m,m['orange'] if n=='cont_d' else m['teal'])
    elif n=='silla_helm': helmchair(p,m)
    elif n.startswith('saco'): sac(p,m,{'saco_i':0,'saco_c':1,'saco_d':2}[n])
    elif n=='biomasa': biomass(p,m)
    else: p.box(0,0,0,p.W*.8,p.D*.8,.8,m['steel'])
    return p.obs
