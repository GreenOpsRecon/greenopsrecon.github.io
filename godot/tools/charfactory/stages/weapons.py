# Armas del protagonista «Eclipse» (estilo del cyborg: armadura blanca, líneas cian luminosas, tela naranja/marrón). Mallas procedurales de bpy.
# Convención: origen = empuñadura (mano), +Y = hacia donde apunta el arma (hoja/cañón), +Z = parte superior. Medidas en metros.
import bpy, math
from mathutils import Vector
PAL={'white':(.88,.90,.93,1),'steel':(.52,.57,.66,1),'dark':(.09,.10,.14,1),'orange':(.85,.42,.10,1),'brown':(.34,.19,.10,1),'cyan':(.20,.95,1.0,1),
     'gold':(1.0,.72,.14,1),'flame':(1.0,.32,.06,1),'crimson':(.72,.05,.10,1),'purple':(.50,.20,.85,1),'violet':(.78,.45,1.0,1),'green':(.35,.95,.30,1),'lime':(.80,1.0,.25,1),'pink':(1.0,.45,.78,1),'ice':(.70,.95,1.0,1),'yellow':(1.0,.95,.25,1),'bone':(.80,.74,.60,1),'black':(.04,.03,.07,1),
     'amber':(1.0,.58,.08,1),'chitin':(.42,.16,.40,1),'sand':(.86,.62,.32,1),'teal':(.10,.80,.72,1),'navy':(.10,.18,.42,1),'magma':(1.0,.45,.10,1),'rock':(.26,.19,.20,1)}
_M={}
def mat(k):
    if k not in _M:
        m=bpy.data.materials.new('w_'+k); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=PAL[k]; m.diffuse_color=PAL[k]; _M[k]=m
    return _M[k]
def _fin(o,k,bevel=0.0):
    o.data.materials.clear(); o.data.materials.append(mat(k))
    if bevel:
        bpy.context.view_layer.objects.active=o; md=o.modifiers.new('b','BEVEL'); md.width=bevel; md.segments=1; md.limit_method='ANGLE'; bpy.ops.object.modifier_apply(modifier='b')
    return o
def prism(pts,t,k,z=0.0,bevel=0.004):
    """polígono 2D (x,y) extruido en Z (espesor t, centrado en z)"""
    n=len(pts); v=[(x,y,z-t/2) for x,y in pts]+[(x,y,z+t/2) for x,y in pts]
    f=[list(range(n))[::-1],list(range(n,2*n))]+[[i,(i+1)%n,n+(i+1)%n,n+i] for i in range(n)]
    me=bpy.data.meshes.new('p'); me.from_pydata(v,[],f); me.update(); o=bpy.data.objects.new('p',me); bpy.context.collection.objects.link(o); return _fin(o,k,bevel)
def box(sx,sy,sz,loc,k,rot=(0,0,0),bevel=0.004):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc,rotation=rot); o=bpy.context.object; o.scale=(sx,sy,sz); bpy.ops.object.transform_apply(scale=True); return _fin(o,k,bevel)
def cyl(r,l,loc,k,rot=(-math.pi/2,0,0),seg=10):
    """cilindro con eje Y"""
    bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=l,vertices=seg,location=loc,rotation=rot); return _fin(bpy.context.object,k,0)
def sph(r,loc,k):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r,segments=10,ring_count=6,location=loc); return _fin(bpy.context.object,k,0)
def _scale(o,k):
    o.scale=(k,k,k); bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(scale=True); return o
def _join(parts,name):
    for x in bpy.data.objects: x.select_set(False)
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.join(); o=bpy.context.object
    bpy.context.scene.cursor.location=(0,0,0); bpy.ops.object.origin_set(type='ORIGIN_CURSOR'); o.name=name; return o
def sword():
    """Hoja del Eclipse: hoja blanca afilada con núcleo cian, guarda alada blanca con centro naranja, empuñadura marrón con aros naranjas y gema cian"""
    P=[]
    P.append(prism([(-.045,.14),(.045,.14),(.050,.62),(.0,1.02),(-.050,.62)],.022,'white'))                 # hoja (punta en +Y)
    P.append(prism([(-.016,.16),(.016,.16),(.019,.60),(.0,.94),(-.019,.60)],.036,'cyan',bevel=0.002))      # núcleo de energía (sobresale por ambas caras)
    P.append(prism([(-.17,.085),(-.045,.12),(.045,.12),(.17,.085),(.13,.165),(.045,.145),(-.045,.145),(-.13,.165)],.04,'white'))   # guarda alada
    P.append(box(.07,.05,.055,(0,.12,0),'orange'))                                                           # centro de la guarda
    P.append(box(.026,.03,.05,(-.15,.115,0),'cyan',bevel=0.002)); P.append(box(.026,.03,.05,(.15,.115,0),'cyan',bevel=0.002))
    P.append(cyl(.019,.21,(0,0,0),'brown'))                                                                  # empuñadura
    for y in (-.06,.0,.06): P.append(cyl(.023,.012,(0,y,0),'orange'))
    P.append(box(.05,.045,.05,(0,-.12,0),'white')); P.append(sph(.024,(0,-.15,0),'cyan'))                    # pomo + gema
    return _join(P,'Weapon_sword')
def pistol():
    """Pistola de pulsos: carcasa blanca, corredera oscura, franja y emisor cian, empuñadura marrón con detalle naranja"""
    P=[]
    P.append(box(.085,.30,.095,(0,.13,.02),'white',bevel=0.008))                                             # carcasa
    P.append(box(.060,.26,.040,(0,.15,.085),'dark',bevel=0.005))                                             # corredera
    P.append(box(.092,.20,.022,(0,.15,.025),'cyan',bevel=0.002))                                             # franja luminosa lateral
    P.append(cyl(.027,.15,(0,.34,.03),'steel')); P.append(cyl(.033,.025,(0,.415,.03),'cyan'))                # cañón + emisor
    P.append(box(.07,.06,.06,(0,-.03,.065),'orange'))                                                        # aleta trasera
    P.append(box(.062,.075,.17,(0,-.035,-.075),'brown',rot=(math.radians(-14),0,0),bevel=0.006))             # empuñadura
    P.append(box(.066,.02,.04,(0,-.035,-.165),'orange',rot=(math.radians(-14),0,0)))                         # contera
    P.append(box(.012,.09,.012,(0,.07,-.045),'dark'))                                                        # guardamonte
    return _join(P,'Weapon_pistol')
def scythe():
    """Guadaña del Eclipse (2 manos): asta oscura con aros naranjas, cabezal blanco con cristal cian y hoja creciente con filo de energía. Hoja hacia +X."""
    P=[]
    P.append(cyl(.024,1.9,(0,.45,0),'dark',seg=8))                                                      # asta (de y=-0.5 a 1.4)
    for y in (-.38,-.30,.0,.08,.16): P.append(cyl(.03,.035,(0,y,0),'orange',seg=8))                     # agarres
    P.append(box(.07,.16,.07,(0,1.40,0),'white'))                                                       # collar blanco
    P.append(sph(.034,(0,1.50,0),'cyan')); P.append(cyl(.012,.12,(0,-.55,0),'cyan',seg=6))              # cristal superior y contera luminosa
    outer=[(0,1.47),(.30,1.55),(.64,1.50),(.92,1.34),(1.12,1.10),(1.20,.92)]; inner=[(1.02,1.18),(.80,1.34),(.55,1.40),(.28,1.42),(0,1.35)]
    P.append(prism(outer+inner,.03,'white',bevel=0.003))                                                # hoja creciente
    edge_o=[(1.18,.95),(1.00,1.16),(.78,1.32),(.54,1.38),(.28,1.40),(0,1.33)]; edge_i=[(.0,1.31),(.28,1.38),(.54,1.36),(.78,1.30),(.98,1.14),(1.14,.94)]
    P.append(prism(edge_o+edge_i,.038,'cyan',bevel=0.002))                                              # filo de energía
    P.append(prism([(0,1.36),(.16,1.48),(.16,1.40),(0,1.30)],.045,'orange'))                            # unión hoja-asta
    return _scale(_join(P,'Weapon_scythe'),.75)
def spear():
    """Lanza del Eclipse (2 manos): asta blanca y gris con aros naranjas, punta en hoja con núcleo cian, guarda con alas y banderín naranja."""
    P=[]
    P.append(cyl(.021,2.0,(0,.45,0),'steel',seg=8))
    for y in (-.30,-.22,.05,.13): P.append(cyl(.027,.035,(0,y,0),'orange',seg=8))
    P.append(cyl(.025,.30,(0,.85,0),'white',seg=8))                                                      # tramo blanco bajo la punta
    P.append(cyl(.013,.10,(0,-.55,0),'cyan',seg=6))
    P.append(prism([(0,1.48),(.065,1.60),(.04,1.90),(0,2.12),(-.04,1.90),(-.065,1.60)],.022,'white'))   # hoja
    P.append(prism([(0,1.52),(.018,1.62),(.014,1.88),(0,2.04),(-.014,1.88),(-.018,1.62)],.034,'cyan',bevel=0.002))   # núcleo
    P.append(prism([(-.13,1.44),(-.03,1.50),(.03,1.50),(.13,1.44),(.09,1.54),(0,1.52),(-.09,1.54)],.04,'white'))     # guarda alada
    P.append(box(.06,.05,.05,(0,1.46,0),'orange'))
    P.append(prism([(.02,1.40),(.22,1.30),(.20,1.18),(.02,1.28)],.01,'orange',bevel=0))                 # banderín
    return _scale(_join(P,'Weapon_spear'),.78)
def whip_handle():
    """Empuñadura del látigo de plasma: cuerpo de acero con envoltura marrón/naranja y emisor cian en la punta (y=0.30)."""
    P=[cyl(.022,.26,(0,.05,0),'brown',seg=8)]
    for y in (-.04,.04,.12): P.append(cyl(.027,.014,(0,y,0),'orange',seg=8))
    P.append(cyl(.03,.05,(0,.20,0),'steel',seg=8)); P.append(cyl(.036,.03,(0,.25,0),'cyan',seg=8)); P.append(box(.06,.05,.06,(0,-.10,0),'white'))
    return _join(P,'Weapon_whip')
class WhipCord:
    """Cuerda de plasma simulada (Verlet) en el espacio local del armature: se arrastra tras la mano. Malla de tubo cian con la punta blanca."""
    N=16; SIDES=5
    def __init__(s,arm,length=2.1,floor=-0.999,cols=('cyan','white')):
        s.arm=arm; s.tail=cols[2] if len(cols)>2 else '';   # tail: cola segmentada con aguijón (en vez de cuerda lisa)
        s.L=length; s.seg=length/(s.N-1); s.floor=floor
        s.x=None; s.px=None
        v=[(0,0,0)]*(s.N*s.SIDES); f=[]; mi=[]
        for i in range(s.N-1):
            for j in range(s.SIDES):
                a=i*s.SIDES+j; b=i*s.SIDES+(j+1)%s.SIDES; f.append([a,b,b+s.SIDES,a+s.SIDES]); mi.append(1 if i>=s.N-4 else 0)
        me=bpy.data.meshes.new('cord'); me.from_pydata(v,[],f); me.materials.append(mat(cols[0])); me.materials.append(mat(cols[1]))
        for p,m in zip(me.polygons,mi): p.material_index=m
        s.o=bpy.data.objects.new('Weapon_whipcord',me); bpy.context.collection.objects.link(s.o); pass
        s.me=me
    def reset(s,tip,d):
        s.x=[tip+d*s.seg*i for i in range(s.N)]; s.px=[Vector(p) for p in s.x]
    def step(s,tip,d,dt=1/30):
        """tip = punta de la empuñadura (local armature), d = dirección de la empuñadura (unitaria)"""
        if s.x is None: s.reset(tip,d)
        g=Vector((0,0,-9.8)); sub=4; h=dt/sub
        for _ in range(sub):
            for i in range(2,s.N):
                v=(s.x[i]-s.px[i])*0.992; s.px[i]=Vector(s.x[i]); s.x[i]=s.x[i]+v+g*h*h*0.55
            s.x[0]=Vector(tip); s.x[1]=tip+d*s.seg
            for _k in range(8):
                for i in range(1,s.N-1):
                    a,b=s.x[i],s.x[i+1]; dd=b-a; l=dd.length or 1e-6; diff=(l-s.seg)/l
                    if i==1: s.x[i+1]=b-dd*diff
                    else: s.x[i]=a+dd*diff*.5; s.x[i+1]=b-dd*diff*.5
                for i in range(2,s.N):
                    if s.x[i].z<s.floor+.03: s.x[i].z=s.floor+.03
                s.x[0]=Vector(tip); s.x[1]=tip+d*s.seg
        # rigidez de flexión suave: mantiene la cuerda algo tensa
        for i in range(2,s.N): s.x[i]=s.x[i]+(s.x[i-1]+(s.x[i-1]-s.x[i-2])-s.x[i])*0.025
        for _ in range(2):   # suavizado: evita quiebros bruscos
            for i in range(3,s.N-1): s.x[i]=s.x[i]*.7+(s.x[i-1]+s.x[i+1])*.15
        s._mesh()
    def _mesh(s):
        co=[]
        for i,p in enumerate(s.x):
            t=(s.x[min(i+1,s.N-1)]-s.x[max(i-1,0)]); t=t.normalized() if t.length>1e-6 else Vector((0,1,0))
            r0=Vector((0,0,1)) if abs(t.z)<.9 else Vector((1,0,0)); u=t.cross(r0).normalized(); w=t.cross(u).normalized()
            rad=.038*(1-.55*i/(s.N-1))
            if s.tail=='bola': rad=(.030 if i%2 else .017) if i<s.N-4 else (.06,.135,.135,.05)[i-s.N+4]
            elif s.tail: rad=(.062 if i%2 else .034)*(1-.35*i/(s.N-1)) if i<s.N-3 else (.070,.050,.004)[i-s.N+3]
            for j in range(s.SIDES):
                a=2*math.pi*j/s.SIDES; q=p+u*math.cos(a)*rad+w*math.sin(a)*rad; co+= [q.x,q.y,q.z]
        s.me.vertices.foreach_set('co',co); s.me.update()

# ---------------- VARIANTES: diseños propios (misma convención y medidas que su arma base) ----------------
def sword_solar():
    """Espada Solar: hoja ancha dorada con filo ondulado de llama, núcleo naranja y guarda en disco solar."""
    P=[]
    P.append(prism([(-.06,.14),(.06,.14),(.075,.38),(.05,.50),(.08,.66),(.03,.86),(0,1.08),(-.03,.86),(-.08,.66),(-.05,.50),(-.075,.38)],.024,'gold'))
    P.append(prism([(-.02,.16),(.02,.16),(.026,.60),(0,.96),(-.026,.60)],.040,'flame',bevel=0.002))
    P.append(cyl(.115,.03,(0,.12,0),'orange',rot=(-math.pi/2,0,0),seg=14)); P.append(cyl(.075,.045,(0,.12,0),'gold',seg=14))
    for a in range(8):
        t=a*math.pi/4; P.append(box(.03,.05,.03,(math.cos(t)*.14,.12,math.sin(t)*.14),'flame',rot=(0,0,0),bevel=0))
    P.append(cyl(.019,.21,(0,0,0),'brown'))
    for y in (-.06,.0,.06): P.append(cyl(.023,.012,(0,y,0),'gold'))
    P.append(sph(.04,(0,-.14,0),'flame'))
    return _join(P,'Weapon_sword_solar')
def sword_umbra():
    """Filo Umbral: hoja negra delgada y dentada con núcleo violeta, guarda en creciente y cristal violeta."""
    P=[]
    P.append(prism([(-.035,.14),(.035,.14),(.045,.40),(.075,.46),(.04,.56),(.07,.66),(.03,.80),(0,1.12),(-.03,.80),(-.05,.60),(-.04,.40)],.020,'black'))
    P.append(prism([(-.010,.16),(.010,.16),(.014,.62),(0,1.02),(-.014,.62)],.034,'violet',bevel=0.002))
    P.append(prism([(-.20,.16),(-.12,.075),(-.04,.10),(0,.075),(.04,.10),(.12,.075),(.20,.16),(.10,.13),(0,.15),(-.10,.13)],.04,'purple'))
    P.append(cyl(.019,.21,(0,0,0),'dark'))
    for y in (-.05,.02): P.append(cyl(.023,.012,(0,y,0),'violet'))
    P.append(prism([(0,-.10),(.035,-.17),(0,-.26),(-.035,-.17)],.04,'violet',bevel=0.002))
    return _join(P,'Weapon_sword_umbra')
def sword_nebula():
    """Espada Nebular: mandoble de cristal estelar; hoja ancha azul noche con filo de hielo, núcleo rosa, dos esquirlas flotantes y guarda en estrella."""
    P=[]
    P.append(prism([(-.050,.14),(.050,.14),(.082,.30),(.060,.44),(.088,.72),(.050,.92),(0,1.16),(-.050,.92),(-.088,.72),(-.060,.44),(-.082,.30)],.022,'ice'))
    P.append(prism([(-.030,.15),(.030,.15),(.054,.31),(.036,.45),(.060,.72),(.030,.90),(0,1.06),(-.030,.90),(-.060,.72),(-.036,.45),(-.054,.31)],.036,'purple',bevel=0.002))
    P.append(prism([(-.010,.16),(.010,.16),(.020,.50),(.012,.80),(0,.98),(-.012,.80),(-.020,.50)],.050,'pink',bevel=0.002))
    for sx in (-1,1):
        P.append(prism([(sx*.125,.24),(sx*.155,.36),(sx*.130,.54),(sx*.108,.38)],.026,'violet',bevel=0.002))
        P.append(prism([(0,.095),(sx*.10,.075),(sx*.215,.135),(sx*.11,.135),(0,.150)],.042,'gold'))
    P.append(prism([(0,.060),(.045,.12),(0,.185),(-.045,.12)],.062,'cyan',bevel=0.002))
    P.append(cyl(.020,.22,(0,0,0),'dark'))
    for y in (-.06,0,.05): P.append(cyl(.024,.012,(0,y,0),'gold'))
    P.append(prism([(0,-.10),(.032,-.155),(0,-.225),(-.032,-.155)],.042,'pink',bevel=0.002))
    return _join(P,'Weapon_sword_nebula')
def pistol_arc():
    """Pistolas de Arco: cuerpo esbelto blanco con bobinas amarillas y dos púas de arco eléctrico en la boca."""
    P=[]
    P.append(box(.07,.30,.085,(0,.13,.02),'white',bevel=0.008)); P.append(box(.05,.24,.035,(0,.15,.075),'steel',bevel=0.005))
    for y in (.20,.27,.34): P.append(cyl(.045,.018,(0,y,.03),'yellow',seg=10))
    P.append(cyl(.02,.30,(0,.40,.03),'steel',seg=8))
    P.append(box(.014,.16,.014,(-.05,.48,.03),'ice')); P.append(box(.014,.16,.014,(.05,.48,.03),'ice')); P.append(sph(.022,(0,.50,.03),'yellow'))
    P.append(box(.06,.07,.17,(0,-.035,-.075),'dark',rot=(math.radians(-14),0,0),bevel=0.006)); P.append(box(.07,.03,.05,(0,-.02,.07),'yellow'))
    return _join(P,'Weapon_pistol_arc')
def pistol_inc():
    """Pistolas Incendiarias: cuerpo grueso rojo oscuro, depósito de combustible naranja y boca ancha de llama."""
    P=[]
    P.append(box(.11,.28,.11,(0,.12,.02),'crimson',bevel=0.012)); P.append(box(.07,.22,.05,(0,.14,.10),'dark',bevel=0.006))
    P.append(cyl(.05,.16,(0,.12,.115),'flame',seg=10)); P.append(cyl(.052,.02,(0,.07,.115),'gold',seg=10)); P.append(cyl(.052,.02,(0,.17,.115),'gold',seg=10))
    P.append(cyl(.048,.16,(0,.33,.03),'dark',seg=8)); P.append(cyl(.062,.05,(0,.43,.03),'flame',seg=8)); P.append(cyl(.035,.06,(0,.45,.03),'yellow',seg=8))
    P.append(box(.075,.065,.17,(0,-.035,-.075),'brown',rot=(math.radians(-14),0,0),bevel=0.006)); P.append(box(.08,.02,.05,(0,-.035,-.165),'flame',rot=(math.radians(-14),0,0)))
    return _join(P,'Weapon_pistol_inc')
def scythe_blood():
    """Guadaña Sanguina: asta de hueso/negro, cabezal con calavera pequeña, hoja carmesí con dientes y gema roja."""
    P=[]
    P.append(cyl(.024,1.9,(0,.45,0),'black',seg=8))
    for y in (-.38,-.30,.0,.08,.16): P.append(cyl(.03,.035,(0,y,0),'crimson',seg=8))
    P.append(box(.08,.16,.08,(0,1.40,0),'bone')); P.append(sph(.045,(0,1.51,0),'crimson')); P.append(cyl(.012,.12,(0,-.55,0),'crimson',seg=6))
    outer=[(0,1.47),(.30,1.57),(.64,1.54),(.92,1.40),(1.12,1.14),(1.24,.88),(1.18,.80)]; inner=[(1.02,1.18),(.92,1.12),(.86,1.28),(.74,1.24),(.66,1.38),(.50,1.32),(.40,1.43),(.22,1.40),(0,1.35)]
    P.append(prism(outer+inner,.03,'crimson',bevel=0.003))
    P.append(prism([(0,1.45),(.30,1.55),(.64,1.52),(.90,1.38),(1.10,1.13),(1.20,.90),(1.12,1.10),(.90,1.33),(.64,1.46),(.30,1.47)],.04,'flame',bevel=0.002))
    P.append(prism([(0,1.36),(.16,1.48),(.16,1.40),(0,1.30)],.045,'dark'))
    return _scale(_join(P,'Weapon_scythe_blood'),.75)
def scythe_void():
    """Guadaña del Vacío: hoja violeta enorme y fina, anillo orbital con orbe oscuro y asta morada."""
    P=[]
    P.append(cyl(.022,1.9,(0,.45,0),'purple',seg=8))
    for y in (-.36,-.28,.02,.10): P.append(cyl(.028,.03,(0,y,0),'violet',seg=8))
    P.append(cyl(.075,.014,(0,1.46,0),'violet',rot=(0,0,0),seg=18)); P.append(sph(.05,(0,1.46,0),'black')); P.append(cyl(.012,.12,(0,-.55,0),'violet',seg=6))
    outer=[(0,1.50),(.34,1.66),(.72,1.66),(1.06,1.50),(1.30,1.24),(1.44,.90),(1.46,.62)]; inner=[(1.26,1.04),(1.04,1.30),(.74,1.46),(.40,1.50),(0,1.40)]
    P.append(prism(outer+inner,.026,'purple',bevel=0.003))
    P.append(prism([(.06,1.44),(.40,1.52),(.74,1.50),(1.02,1.34),(1.24,1.08),(1.40,.78),(1.28,1.04),(1.02,1.28),(.74,1.43),(.40,1.46)],.036,'violet',bevel=0.002))
    P.append(prism([(0,1.36),(.16,1.48),(.16,1.40),(0,1.30)],.045,'black'))
    return _scale(_join(P,'Weapon_scythe_void'),.75)
def spear_storm():
    """Lanza Tormenta: punta en zigzag de rayo amarillo-cian con dos púas laterales y asta azul acero."""
    P=[]
    P.append(cyl(.021,2.0,(0,.45,0),'steel',seg=8))
    for y in (-.30,-.22,.05,.13): P.append(cyl(.027,.035,(0,y,0),'yellow',seg=8))
    P.append(cyl(.025,.30,(0,.85,0),'ice',seg=8)); P.append(cyl(.013,.10,(0,-.55,0),'yellow',seg=6))
    P.append(prism([(0,1.48),(.07,1.62),(.02,1.70),(.09,1.84),(.03,1.92),(.05,2.16),(-.02,1.98),(-.06,1.90),(-.03,1.76),(-.08,1.64)],.024,'yellow'))
    P.append(prism([(0,1.52),(.025,1.64),(0,1.76),(.02,1.90),(0,2.06),(-.02,1.9),(0,1.74),(-.025,1.64)],.040,'cyan',bevel=0.002))
    P.append(prism([(-.16,1.42),(-.12,1.62),(-.03,1.50),(.03,1.50),(.12,1.62),(.16,1.42),(.06,1.46),(-.06,1.46)],.04,'ice'))
    P.append(box(.06,.05,.05,(0,1.46,0),'yellow'))
    return _scale(_join(P,'Weapon_spear_storm'),.78)
def spear_thorn():
    """Lanza de Espinas: asta de madera con espinas, punta de hoja verde con púas curvas y banderín de hojas."""
    P=[]
    P.append(cyl(.024,2.0,(0,.45,0),'brown',seg=8))
    for y in (-.30,-.10,.12,.30,.55,.80,1.05): P.append(box(.02,.02,.09,(0,y,0),'green',rot=(0,0,math.radians(30*(1 if int(y*10)%2 else -1)))))
    for y in (-.30,-.22,.05,.13): P.append(cyl(.029,.035,(0,y,0),'lime',seg=8))
    P.append(cyl(.013,.10,(0,-.55,0),'green',seg=6))
    P.append(prism([(0,1.48),(.09,1.62),(.05,1.84),(0,2.14),(-.05,1.84),(-.09,1.62)],.022,'green'))
    P.append(prism([(0,1.52),(.02,1.64),(.014,1.86),(0,2.04),(-.014,1.86),(-.02,1.64)],.034,'lime',bevel=0.002))
    P.append(prism([(.06,1.60),(.20,1.74),(.12,1.66),(.07,1.52)],.02,'green')); P.append(prism([(-.06,1.60),(-.20,1.74),(-.12,1.66),(-.07,1.52)],.02,'green'))
    P.append(prism([(-.12,1.44),(-.03,1.50),(.03,1.50),(.12,1.44),(.09,1.54),(0,1.52),(-.09,1.54)],.04,'brown'))
    P.append(prism([(.02,1.40),(.24,1.26),(.20,1.40),(.02,1.28)],.01,'green',bevel=0))
    return _scale(_join(P,'Weapon_spear_thorn'),.78)
def whip_venom():
    """Mango del Látigo Venenoso: empuñadura verde oscura con colmillos y emisor lima (cuerda verde)."""
    P=[cyl(.022,.26,(0,.05,0),'dark',seg=8)]
    for y in (-.04,.04,.12): P.append(cyl(.027,.014,(0,y,0),'green',seg=8))
    P.append(cyl(.03,.05,(0,.20,0),'steel',seg=8)); P.append(cyl(.036,.03,(0,.25,0),'lime',seg=8)); P.append(box(.06,.05,.06,(0,-.10,0),'green'))
    P.append(prism([(-.035,.25),(-.02,.36),(-.005,.25)],.012,'bone')); P.append(prism([(.035,.25),(.02,.36),(.005,.25)],.012,'bone'))
    return _join(P,'Weapon_whip_venom')
def whip_aurora():
    """Mango del Látigo Aurora: empuñadura blanca con anillo rosa y gema violeta (cuerda rosa-violeta)."""
    P=[cyl(.022,.26,(0,.05,0),'white',seg=8)]
    for y in (-.04,.04,.12): P.append(cyl(.027,.014,(0,y,0),'pink',seg=8))
    P.append(cyl(.03,.05,(0,.20,0),'ice',seg=8)); P.append(cyl(.04,.02,(0,.24,0),'violet',seg=8)); P.append(sph(.04,(0,.29,0),'pink')); P.append(box(.06,.05,.06,(0,-.10,0),'violet'))
    return _join(P,'Weapon_whip_aurora')
def dagger():
    """Daga del Eclipse: hoja corta curva blanca con núcleo cian, guarda alada naranja, empuñadura marrón (se usa un par)"""
    P=[]
    P.append(prism([(-.032,.10),(.032,.10),(.036,.30),(.012,.50),(-.006,.54),(-.020,.30)],.016,'white'))        # hoja curva (punta en +Y)
    P.append(prism([(-.010,.12),(.010,.12),(.012,.30),(.004,.46),(-.004,.30)],.026,'cyan',bevel=0.002))        # núcleo de energía
    P.append(prism([(-.075,.075),(-.03,.10),(.03,.10),(.075,.075),(.05,.125),(-.05,.125)],.03,'orange'))       # guarda
    P.append(cyl(.016,.15,(0,.0,0),'brown',seg=8)); P.append(sph(.022,(0,-.085,0),'cyan'))                      # empuñadura + pomo
    return _join(P,'Weapon_dagger')
def dagger_umbra():
    """Colmillos Umbra: hoja negra serrada con filo violeta y guarda en garra."""
    P=[]
    P.append(prism([(-.03,.09),(.03,.09),(.04,.26),(.025,.36),(.04,.40),(.0,.56),(-.03,.40),(-.02,.26)],.018,'dark'))
    P.append(prism([(-.006,.11),(.006,.11),(.01,.40),(.0,.52),(-.01,.40)],.026,'violet',bevel=0.002))
    P.append(prism([(-.09,.06),(-.04,.12),(.04,.12),(.09,.06),(.06,.16),(.0,.13),(-.06,.16)],.03,'purple'))
    P.append(cyl(.016,.15,(0,.0,0),'dark',seg=8)); P.append(sph(.024,(0,-.085,0),'violet'))
    return _join(P,'Weapon_dagger_umbra')
def dagger_ember():
    """Dagas Ígneas: hoja ancha tipo cuchillo, rojo carbón con vetas de llama y empuñadura dorada."""
    P=[]
    P.append(prism([(-.04,.09),(.04,.09),(.05,.28),(.0,.52),(-.05,.28)],.02,'crimson'))
    P.append(prism([(-.014,.12),(.014,.12),(.016,.28),(.0,.44),(-.016,.28)],.03,'flame',bevel=0.002))
    P.append(prism([(-.07,.07),(-.03,.10),(.03,.10),(.07,.07),(.04,.13),(-.04,.13)],.034,'gold'))
    P.append(cyl(.018,.15,(0,.0,0),'brown',seg=8)); P.append(cyl(.022,.012,(0,.04,0),'gold',seg=8)); P.append(sph(.024,(0,-.085,0),'yellow'))
    return _join(P,'Weapon_dagger_ember')
def dagger_frost():
    """Dagas de Escarcha: hoja de cristal de hielo larga y fina con guarda plateada."""
    P=[]
    P.append(prism([(-.024,.09),(.024,.09),(.03,.34),(.0,.62),(-.03,.34)],.014,'ice'))
    P.append(prism([(-.008,.12),(.008,.12),(.01,.34),(.0,.54),(-.01,.34)],.024,'white',bevel=0.002))
    P.append(prism([(-.06,.07),(-.02,.10),(.02,.10),(.06,.07),(.03,.12),(-.03,.12)],.03,'steel'))
    P.append(cyl(.015,.15,(0,.0,0),'steel',seg=8)); P.append(sph(.02,(0,-.085,0),'ice'))
    return _join(P,'Weapon_dagger_frost')
# --- armas de jefe (zonas 1-6): geometría propia, una por clase ---
def dagger_queen():
    """Colmillos de la Reina: colmillo curvo de hueso con vena de icor, guarda de quitina con púas y ojo rosa."""
    P=[]
    P.append(prism([(-.045,.09),(.040,.09),(.062,.24),(.050,.40),(.0,.58),(-.055,.66),(-.02,.52),(-.004,.38),(-.022,.24)],.022,'bone'))
    P.append(prism([(-.012,.12),(.020,.12),(.036,.25),(.028,.39),(-.014,.55),(.010,.38),(.004,.25)],.034,'pink',bevel=0.002))
    P.append(prism([(-.12,.02),(-.06,.10),(0,.08),(.06,.10),(.12,.02),(.10,.13),(.04,.15),(-.04,.15),(-.10,.13)],.036,'chitin')); P.append(sph(.028,(0,.11,.012),'lime'))
    P.append(cyl(.018,.15,(0,.0,0),'chitin',seg=8)); P.append(cyl(.023,.012,(0,-.03,0),'pink',seg=8)); P.append(prism([(-.02,-.07),(.02,-.07),(.03,-.12),(-.01,-.17)],.03,'bone'))
    return _join(P,'Weapon_dagger_queen')
def scythe_root():
    """Segadora de Raíz: asta de raíces trenzadas, hoja de madera viva con filo de savia, brotes y flor en el cabezal."""
    P=[]
    P.append(cyl(.026,1.9,(0,.45,0),'brown',seg=7))
    for i in range(15): y=-.42+i*.125; P.append(box(.018,.15,.018,(.026*math.cos(i*1.1),y,.026*math.sin(i*1.1)),'green' if i%3 else 'lime',rot=(0,0,.35 if i%2 else -.35),bevel=0))
    P.append(cyl(.013,.12,(0,-.55,0),'lime',seg=6)); P.append(sph(.085,(0,1.42,0),'brown')); P.append(sph(.045,(0,1.42,.05),'lime'))
    outer=[(0,1.52),(.22,1.70),(.36,1.60),(.60,1.72),(.78,1.56),(1.02,1.54),(1.16,1.28),(1.34,1.10),(1.32,.80),(1.40,.58)]; inner=[(1.20,.86),(1.08,1.10),(.84,1.30),(.54,1.40),(.26,1.40),(0,1.34)]
    P.append(prism(outer+inner,.034,'brown',bevel=0.003))
    P.append(prism([(.04,1.36),(.28,1.46),(.56,1.47),(.88,1.37),(1.13,1.15),(1.26,.90),(1.38,.60),(1.20,.86),(1.08,1.10),(.84,1.30),(.54,1.40),(.26,1.40)],.046,'lime',bevel=0.002))
    for x,y,a in ((.22,1.70,.5),(.60,1.72,.1),(1.02,1.54,-.5)): c,q=math.cos(a),math.sin(a); P.append(prism([(x+c*u-q*v,y+q*u+c*v) for u,v in ((-.05,0),(.02,.03),(.05,.16),(-.03,.10))],.02,'green'))
    for a in range(6): t=a*math.pi/3; P.append(box(.05,.09,.02,(-.08+math.cos(t)*.05,1.50+math.sin(t)*.05,.05),'pink',rot=(0,0,t-math.pi/2),bevel=0))
    P.append(sph(.028,(-.08,1.50,.06),'yellow'))
    return _scale(_join(P,'Weapon_scythe_root'),.75)
def whip_scorp():
    """Cola de la Emperatriz: mango de quitina ámbar con dos pinzas; la cuerda es una cola segmentada con aguijón."""
    P=[cyl(.024,.26,(0,.05,0),'rock',seg=8)]
    for y in (-.05,.02,.09): P.append(cyl(.032,.03,(0,y,0),'sand',seg=8))
    P.append(cyl(.045,.07,(0,.20,0),'amber',seg=8)); P.append(sph(.05,(0,.27,0),'sand'))
    for q in (-1,1): P.append(prism([(q*.03,.17),(q*.13,.22),(q*.14,.33),(q*.07,.42),(q*.09,.32),(q*.05,.26)],.03,'crimson')); P.append(sph(.016,(q*.05,.19,.035),'teal'))
    P.append(prism([(-.035,-.08),(.035,-.08),(.0,-.18)],.05,'amber'))
    return _join(P,'Weapon_whip_scorp')
def spear_levi():
    """Arpón del Leviatán: colmillo barbado de hielo sobre vértebras, aletas azules y asta de cobalto."""
    P=[]
    P.append(cyl(.022,2.0,(0,.45,0),'navy',seg=8)); P.append(cyl(.014,.12,(0,-.56,0),'ice',seg=6))
    for y in (-.30,-.22,.05,.13): P.append(cyl(.029,.035,(0,y,0),'teal',seg=8))
    for i in range(5): y=.72+i*.14; P.append(box(.085,.055,.075,(0,y,0),'bone',bevel=.012)); P.append(prism([(-.04,y+.02),(-.11,y-.05),(-.04,y-.03)],.02,'bone')); P.append(prism([(.04,y+.02),(.11,y-.05),(.04,y-.03)],.02,'bone'))
    P.append(prism([(-.05,1.40),(.05,1.40),(.10,1.62),(.055,1.90),(0,2.26),(-.055,1.90),(-.10,1.62)],.026,'white'))
    P.append(prism([(-.012,1.44),(.012,1.44),(.034,1.64),(.018,1.92),(0,2.14),(-.018,1.92),(-.034,1.64)],.042,'cyan',bevel=0.002))
    for q in (-1,1):
        P.append(prism([(q*.05,1.62),(q*.20,1.46),(q*.13,1.70),(q*.05,1.76)],.022,'ice')); P.append(prism([(q*.04,1.86),(q*.14,1.74),(q*.09,1.94),(q*.02,1.98)],.022,'ice'))
        P.append(prism([(q*.03,1.34),(q*.24,1.20),(q*.22,1.32),(q*.28,1.38),(q*.18,1.44),(q*.04,1.46)],.014,'navy',bevel=0)); P.append(prism([(q*.05,1.37),(q*.20,1.27),(q*.18,1.34),(q*.05,1.42)],.022,'teal',bevel=0))
    return _scale(_join(P,'Weapon_spear_levi'),.78)
def pistol_magma():
    """Cañones del Coloso: bloque de roca volcánica agrietada con lava dentro, boca triple y cuerno de obsidiana."""
    P=[]
    P.append(box(.13,.27,.13,(0,.11,.02),'rock',bevel=0.022)); P.append(box(.138,.030,.138,(0,.05,.02),'magma',rot=(0,0,.22),bevel=0)); P.append(box(.138,.024,.138,(0,.16,.02),'yellow',rot=(0,0,-.30),bevel=0))
    P.append(box(.10,.10,.07,(0,.02,.105),'rock',rot=(.25,0,0),bevel=0.015)); P.append(prism([(-.02,.0),(.02,.0),(.012,-.14),(-.012,-.14)],.03,'black',z=.13)); P.append(sph(.035,(0,.13,.10),'magma'))
    for a in range(3): t=math.pi/2+a*2*math.pi/3; x,z=.040*math.cos(t),.03+.040*math.sin(t); P.append(cyl(.030,.20,(x,.34,z),'black',seg=7)); P.append(cyl(.024,.03,(x,.445,z),'magma',seg=7))
    P.append(cyl(.085,.04,(0,.30,.03),'gold',seg=8))
    P.append(box(.075,.07,.17,(0,-.035,-.075),'rock',rot=(math.radians(-14),0,0),bevel=0.012)); P.append(box(.080,.022,.05,(0,-.035,-.13),'magma',rot=(math.radians(-14),0,0)))
    return _join(P,'Weapon_pistol_magma')
def sword_seraph():
    """Juicio del Serafín: hoja de luz abierta en dos con núcleo violeta, seis plumas por guarda y halo roto tras la cruz."""
    P=[]
    for q in (-1,1): P.append(prism([(q*.022,.16),(q*.070,.20),(q*.088,.46),(q*.062,.80),(q*.012,1.20),(q*.022,.78)],.024,'white'))
    P.append(prism([(-.014,.16),(.014,.16),(.020,.70),(0,1.08),(-.020,.70)],.034,'violet',bevel=0.002))
    for a in range(9):
        t=math.radians(-60+a*37.5)
        if a in (4,5): continue
        P.append(box(.022,.078,.022,(math.cos(t)*.125,.20+math.sin(t)*.125,-.0),'gold',rot=(0,0,t),bevel=0))
    for q in (-1,1):
        for i,(l,an) in enumerate(((.30,.10),(.25,.42),(.19,.76))): c,z=math.cos(an),math.sin(an); f=lambda u,v:(q*(.03+c*u-z*v),.10+z*u+c*v); P.append(prism([f(0,-.02),f(l*.6,-.032),f(l,.012),f(l*.55,.030),f(0,.02)],.020+.006*i,'white' if i%2==0 else 'ice'))
    P.append(prism([(0,.05),(.04,.115),(0,.18),(-.04,.115)],.062,'pink',bevel=0.002)); P.append(cyl(.019,.22,(0,-.01,0),'navy'))
    for y in (-.07,-.01,.05): P.append(cyl(.024,.012,(0,y,0),'gold'))
    P.append(prism([(0,-.10),(.035,-.15),(0,-.235),(-.035,-.15)],.04,'gold',bevel=0.002))
    return _join(P,'Weapon_sword_seraph')
# --- armas de mazmorra de los planetas 3-6: geometría propia ---
def spear_topaz():
    """Lanza de Topacio: la punta creció sola en el hormiguero: racimo de cristales hexagonales sobre un asta de vidrio con celdas y un sol abierto en la base."""
    P=[cyl(.021,1.95,(0,.43,0),'brown',seg=6)]
    for i,y in enumerate((-.42,-.34,-.26,.02,.10,.18)): P.append(cyl(.030,.045,(0,y,0),'amber' if i%2 else 'sand',seg=6))
    for i in range(5): y=.62+i*.13; q=1 if i%2 else -1; P.append(cyl(.038+.006*i,.06,(q*.012,y,0),'sand',seg=6)); P.append(cyl(.022+.006*i,.068,(q*.012,y,0),'amber',seg=6))
    P.append(prism([(-.07,1.24),(.07,1.24),(.115,1.50),(.075,1.92),(0,2.20),(-.075,1.92),(-.115,1.50)],.060,'amber',bevel=.018)); P.append(prism([(-.022,1.28),(.022,1.28),(.040,1.54),(.020,1.90),(0,2.08),(-.020,1.90),(-.040,1.54)],.078,'yellow',bevel=.004))
    for q in (-1,1):
        P.append(prism([(q*.05,1.26),(q*.11,1.24),(q*.24,1.56),(q*.27,1.74),(q*.17,1.62)],.045,'gold',bevel=.010)); P.append(prism([(q*.06,1.20),(q*.10,1.14),(q*.26,1.32),(q*.33,1.45),(q*.20,1.38)],.040,'amber',bevel=.008)); P.append(prism([(q*.05,1.14),(q*.09,1.06),(q*.22,1.10),(q*.31,1.18),(q*.18,1.18)],.032,'orange',bevel=.006))
        P.append(prism([(q*.012,1.30),(q*.05,1.30),(q*.055,1.62),(q*.02,1.78)],.10,'gold',bevel=.012))
    for a in range(8): t=a*math.pi/4; P.append(prism([(math.cos(t-.22)*.055,1.18+math.sin(t-.22)*.055),(math.cos(t)*(.17 if a%2 else .13),1.18+math.sin(t)*(.17 if a%2 else .13)),(math.cos(t+.22)*.055,1.18+math.sin(t+.22)*.055)],.018,'yellow',bevel=0,z=.05))
    P.append(sph(.06,(0,1.18,.04),'orange')); P.append(prism([(-.03,-.54),(.03,-.54),(0,-.74)],.04,'amber'))
    return _scale(_join(P,'Weapon_spear_topaz'),.78)
def pistol_king():
    """Pistolas Reales: ánfora de turquesa con boca de corona dorada, asas curvas, cobra por punto de mira y empuñadura de lapislázuli."""
    P=[cyl(.050,.10,(0,.02,.02),'gold',seg=12)]
    for y,r,k in ((.08,.066,'teal'),(.13,.076,'teal'),(.18,.070,'teal'),(.23,.054,'teal'),(.105,.074,'gold'),(.205,.066,'gold')): P.append(cyl(r,.05 if k=='teal' else .014,(0,y,.02),k,seg=12))
    P.append(cyl(.038,.18,(0,.33,.02),'gold',seg=10)); P.append(cyl(.050,.03,(0,.30,.02),'teal',seg=10)); P.append(cyl(.058,.035,(0,.425,.02),'gold',seg=12)); P.append(cyl(.036,.045,(0,.43,.02),'cyan',seg=10))
    for a in range(6): t=a*math.pi/3+.26; P.append(box(.022,.075,.022,(math.cos(t)*.056,.465,.02+math.sin(t)*.056),'gold',bevel=0)); P.append(sph(.013,(math.cos(t)*.056,.508,.02+math.sin(t)*.056),'cyan' if a%2 else 'crimson'))
    for q in (-1,1): P.append(prism([(q*.045,.23),(q*.12,.25),(q*.14,.18),(q*.12,.08),(q*.06,.06),(q*.06,.085),(q*.10,.10),(q*.115,.18),(q*.10,.225),(q*.05,.21)],.020,'gold',z=.02))
    P.append(box(.024,.10,.05,(0,.20,.105),'gold',rot=(.35,0,0))); P.append(sph(.028,(0,.255,.135),'teal')); P.append(prism([(-.045,.19),(.045,.19),(.03,.24),(-.03,.24)],.02,'gold',z=.13)); P.append(sph(.010,(.014,.278,.142),'crimson')); P.append(sph(.010,(-.014,.278,.142),'crimson'))
    P.append(box(.052,.068,.17,(0,-.035,-.075),'navy',rot=(math.radians(-16),0,0),bevel=.012)); [P.append(box(.057,.072,.014,(0,-.030-.012*k,-.03-.045*k),'gold',rot=(math.radians(-16),0,0),bevel=0)) for k in range(3)]; P.append(sph(.036,(0,-.065,-.165),'gold')); P.append(sph(.020,(0,-.082,-.180),'cyan'))
    return _join(P,'Weapon_pistol_king')
def dagger_bell():
    """Dagas del Campanero: esquirla del badajo como hoja, campanilla de bronce por guarda y carámbanos en el borde."""
    P=[prism([(-.030,.17),(.034,.17),(.052,.30),(.036,.44),(.062,.52),(.0,.74),(-.040,.54),(-.022,.42),(-.048,.30)],.022,'ice'),prism([(-.008,.18),(.012,.18),(.020,.32),(.008,.44),(.016,.54),(0,.66),(-.014,.52),(-.004,.42),(-.016,.30)],.034,'teal',bevel=.002)]
    for y,r,k in ((.075,.082,'gold'),(.095,.074,'steel'),(.118,.060,'steel'),(.142,.046,'steel'),(.165,.032,'gold')): P.append(cyl(r,.026,(0,y,0),k,seg=14))
    for a in range(6): t=a*math.pi/3; P.append(prism([(math.cos(t)*.072-.010,.066),(math.cos(t)*.072+.010,.066),(math.cos(t)*.072,.022)],.014,'ice',z=math.sin(t)*.072,bevel=0))
    P.append(sph(.020,(0,.055,0),'gold')); P.append(cyl(.015,.15,(0,-.02,0),'navy',seg=8)); [P.append(cyl(.019,.012,(0,y,0),'teal',seg=8)) for y in (-.055,-.015,.02)]
    for a in range(8): t=a*math.pi/4; P.append(box(.016,.030,.016,(math.cos(t)*.034,-.13+math.sin(t)*.034,0),'gold',rot=(0,0,t),bevel=0))
    return _join(P,'Weapon_dagger_bell')
def scythe_halo():
    """Guadaña del Halo: la hoja es medio halo de luz con rayos por fuera; asta de mármol, alas en el cabezal y perla del vacío."""
    P=[cyl(.022,1.9,(0,.45,0),'white',seg=8)]
    for y in (-.38,-.30,.0,.08,.16,.80,.88): P.append(cyl(.029,.030,(0,y,0),'gold',seg=8))
    cx,cy=.56,1.06; A=[math.radians(172-9.5*i) for i in range(20)]; f=lambda t,r:(cx+r*1.12*math.cos(t),cy+r*math.sin(t)); n=len(A); w=lambda i:.20*math.sin(math.pi*min(1,(i+3)/(n+2)))**.6
    P.append(prism([f(t,.62+w(i)*.55) for i,t in enumerate(A)]+[f(t,.62-w(i)*.75) for i,t in list(enumerate(A))[::-1]],.026,'gold',bevel=.003)); P.append(prism([f(t,.60+w(i)*.10) for i,t in enumerate(A)]+[f(t,.60-w(i)*.70) for i,t in list(enumerate(A))[::-1]],.036,'yellow',bevel=0))
    for i in range(1,17,2): t=A[i]; l=.20+.10*(i%4==1); P.append(prism([f(t-.055,.68),f(t,.68+l),f(t+.055,.68)],.018,'white' if i%4==1 else 'gold',bevel=0))
    for i in range(20): t=2*math.pi*i/20; P.append(box(.018,.062,.018,(.17*math.cos(t),1.42+.17*math.sin(t),0),'violet',rot=(0,0,t),bevel=0))
    P.append(sph(.075,(0,1.42,0),'violet')); P.append(sph(.045,(0,1.42,.05),'pink'))
    for k,(l,a) in enumerate(((.40,2.55),(.33,2.95),(.25,3.35))): c,z=math.cos(a),math.sin(a); g=lambda u,v:(c*u-z*v,1.40+z*u+c*v); P.append(prism([g(.05,-.025),g(l*.6,-.045),g(l,.015),g(l*.5,.035),g(.05,.025)],.020+.006*k,'white',bevel=.002))
    P.append(prism([(-.03,-.50),(.03,-.50),(.045,-.58),(0,-.70),(-.045,-.58)],.04,'violet'))
    return _scale(_join(P,'Weapon_scythe_halo'),.75)
def whip_lava():
    """Látigo de Lava: volcán en miniatura por mango, con grietas y cráter encendido; la cuerda son eslabones de roca al rojo."""
    P=[cyl(.026,.24,(0,.03,0),'rock',seg=7)]
    for i,y in enumerate((-.06,.0,.06)): P.append(cyl(.034,.022,(0,y,0),'black' if i%2 else 'crimson',seg=7))
    for y,r,k in ((.13,.092,'rock'),(.165,.080,'rock'),(.20,.068,'black'),(.235,.056,'rock'),(.262,.044,'magma')): P.append(cyl(r,.040,(0,y,0),k,seg=7))
    for a in range(5): t=a*2*math.pi/5+.3; P.append(box(.016,.14,.016,(math.cos(t)*.074,.185,math.sin(t)*.074),'magma' if a%2 else 'yellow',rot=(-.22*math.sin(t),0,.22*math.cos(t)),bevel=0))
    for a in range(5): t=a*2*math.pi/5+.9; x,z=math.cos(t),math.sin(t); P.append(prism([(x*.085-.018,.13),(x*.085+.018,.13),(x*.14,.05)],.03,'black',z=z*.085))
    P.append(sph(.030,(0,.285,0),'yellow')); P.append(prism([(-.045,-.08),(.045,-.08),(.03,-.14),(0,-.19),(-.03,-.14)],.05,'magma')); P.append(box(.07,.03,.07,(0,-.085,0),'black'))
    return _join(P,'Weapon_whip_lava')
def dagger_chrono():
    """Dagas del Relojero: manecillas de reloj por hoja, esfera con números en la guarda, corona dentada y cuerda en el pomo."""
    P=[prism([(-.016,.16),(.016,.16),(.013,.36),(-.013,.36)],.020,'gold'),prism([(0,.34),(.058,.42),(.050,.48),(.012,.54),(0,.78),(-.012,.54),(-.050,.48),(-.058,.42)],.020,'ice'),prism([(0,.38),(.026,.43),(.022,.47),(0,.64),(-.022,.47),(-.026,.43)],.032,'violet',bevel=.002)]
    for q in (-1,1): P.append(prism([(q*.014,.24),(q*.052,.27),(q*.060,.31),(q*.040,.34),(q*.044,.30),(q*.014,.28)],.018,'gold',bevel=0))
    P.append(cyl(.086,.030,(0,.10,0),'gold',rot=(0,0,0),seg=20)); P.append(cyl(.070,.040,(0,.10,0),'white',rot=(0,0,0),seg=20))
    for a in range(12): t=a*math.pi/6; P.append(box(.022,.022,.028,(math.cos(t)*.092,.10+math.sin(t)*.092,0),'gold',rot=(0,0,t),bevel=0)); (P.append(box(.016,.007,.046,(math.cos(t)*.055,.10+math.sin(t)*.055,0),'navy',rot=(0,0,t),bevel=0)) if a%3==0 else None)
    P.append(box(.010,.055,.050,(.0,.124,0),'pink',bevel=0)); P.append(box(.036,.010,.050,(.016,.10,0),'navy',bevel=0)); P.append(cyl(.015,.14,(0,-.045,0),'navy',seg=8)); [P.append(cyl(.020,.010,(0,y,0),'gold',seg=8)) for y in (-.09,-.05,-.01)]
    for q in (-1,1): P.append(prism([(0,-.125),(q*.045,-.115),(q*.055,-.145),(q*.040,-.170),(0,-.155)],.018,'gold',bevel=.002))
    return _join(P,'Weapon_dagger_chrono')
def sword_katana():
    """Filo del Silencio: hoja larga, estrecha y curva de acero azulado, línea de temple luminosa, guarda redonda y empuñadura trenzada."""
    c=lambda y,o:(.10*((y-.10)/1.05)**2+o,y); ys=[.12+.98*i/8 for i in range(9)]
    P=[prism([c(y,-.026) for y in ys]+[(.135,1.20)]+[c(y,.026) for y in ys[::-1]],.020,'steel'),prism([c(y,-.030) for y in ys]+[(.120,1.16)]+[c(y,-.010) for y in ys[::-1]],.030,'ice',bevel=.002)]
    P.append(cyl(.062,.022,(0,.10,0),'gold',seg=14)); P.append(cyl(.040,.030,(0,.10,0),'black',seg=10)); P.append(cyl(.019,.30,(0,-.06,0),'navy',seg=8))
    for y in (-.17,-.11,-.05,.01,.06): P.append(box(.034,.022,.044,(0,y,0),'crimson',rot=(0,0,.5 if int(y*100)%2 else -.5),bevel=0))
    P.append(cyl(.024,.025,(0,-.215,0),'gold',seg=8)); P.append(prism([(.01,-.21),(.05,-.27),(.03,-.36),(0,-.28)],.012,'crimson',bevel=0)); return _join(P,'Weapon_sword_katana')
def sword_saw():
    """Devoradora: motosierra de asalto con cadena dentada, motor con refrigeración, escape y dientes al rojo."""
    P=[box(.10,.86,.045,(0,.66,0),'steel',bevel=.01),box(.045,.78,.060,(0,.66,0),'dark',bevel=.004),box(.018,.70,.070,(0,.66,0),'flame',bevel=0),cyl(.062,.050,(0,1.09,0),'dark',rot=(0,0,0),seg=12)]
    for q in (-1,1):
        for i in range(8): y=.30+i*.105; P.append(prism([(q*.048,y-.036),(q*.112,y+.020*q),(q*.048,y+.036)],.030,'white' if i%2 else 'yellow',bevel=0))
    for a in range(5): t=math.pi*(a+.0)/4; P.append(prism([(math.cos(t+.2)*.055,1.09+math.sin(t+.2)*.055),(math.cos(t)*.13,1.09+math.sin(t)*.13),(math.cos(t-.2)*.055,1.09+math.sin(t-.2)*.055)],.030,'yellow',bevel=0))
    P+=[box(.20,.17,.13,(0,.15,0),'crimson',bevel=.012),box(.22,.05,.09,(0,.20,0),'dark'),cyl(.026,.16,(.12,.11,.03),'steel',seg=8),cyl(.030,.03,(.12,.02,.03),'flame',seg=8),cyl(.021,.24,(0,-.06,0),'dark',seg=8),box(.05,.04,.06,(0,-.19,0),'crimson')]
    for y in (.10,.14,.18): P.append(box(.215,.010,.14,(0,y,0),'steel',bevel=0))
    return _join(P,'Weapon_sword_saw')
def pistol_shot():
    """Recortadas del Umbral: doble cañón ancho recortado, culata de madera oscura, cartuchera lateral."""
    P=[]
    for q in (-1,1): P.append(cyl(.036,.36,(q*.036,.22,.035),'steel',seg=10)); P.append(cyl(.042,.030,(q*.036,.40,.035),'gold',seg=10)); P.append(cyl(.026,.02,(q*.036,.412,.035),'violet',seg=8))
    P+=[box(.15,.05,.09,(0,.10,.03),'purple'),box(.13,.13,.10,(0,.02,.02),'dark',bevel=.01),box(.11,.18,.050,(0,.20,-.022),'brown',bevel=.008),box(.062,.085,.19,(0,-.05,-.07),'brown',rot=(-.35,0,0),bevel=.008),box(.066,.03,.03,(0,-.085,-.165),'gold',rot=(-.35,0,0))]
    for i in range(4): P.append(cyl(.012,.045,(.074,.03+i*.036,.045),'crimson',rot=(0,0,0),seg=6))
    return _join(P,'Weapon_pistol_shot')
def scythe_axe():
    """Hacha del Titán: asta gruesa, hoja doble asimétrica de glaciar con filo luminoso y contrapeso de colmillo."""
    P=[cyl(.030,1.75,(0,.42,0),'navy',seg=8)]
    for y in (-.36,-.26,.02,.10,.18): P.append(cyl(.037,.04,(0,y,0),'sand',seg=8))
    A=[(.02,1.02),(.16,1.10),(.40,.84),(.62,.92),(.70,1.18),(.64,1.46),(.44,1.60),(.16,1.36),(.02,1.42)]; P.append(prism(A,.055,'steel')); P.append(prism([(.40,.80),(.66,.90),(.755,1.18),(.68,1.50),(.42,1.65),(.58,1.44),(.63,1.18),(.56,.96)],.030,'ice',bevel=.002))
    P.append(prism([(-.02,1.08),(-.20,1.02),(-.34,1.16),(-.36,1.36),(-.20,1.36),(-.02,1.38)],.050,'steel')); P.append(prism([(-.32,.98),(-.42,1.20),(-.40,1.44),(-.33,1.34),(-.34,1.16)],.026,'ice',bevel=.002))
    P+=[box(.12,.34,.12,(0,1.22,0),'white',bevel=.012),sph(.060,(0,1.22,.05),'cyan'),sph(.060,(0,1.22,-.05),'cyan'),prism([(-.05,1.40),(.05,1.40),(0,1.66)],.05,'ice'),prism([(-.05,-.44),(.05,-.44),(.0,-.66)],.05,'white')]
    return _scale(_join(P,'Weapon_scythe_axe'),.78)
def spear_glaive():
    """Guja Lunar: asta lacada con hoja curva de media luna, disco de luna en la unión y borla roja."""
    P=[cyl(.022,1.95,(0,.42,0),'navy',seg=8)]
    for y in (-.40,-.32,.04,.12,.98): P.append(cyl(.029,.03,(0,y,0),'gold',seg=8))
    O=[(-.03,1.36),(.03,1.44),(.10,1.60),(.13,1.80),(.10,2.02),(.0,2.24)]; I=[(-.02,2.06),(-.01,1.86),(-.05,1.66),(-.09,1.50)]; P.append(prism(O+I,.028,'white')); P.append(prism([(.045,1.44),(.115,1.60),(.150,1.80),(.120,2.02),(.0,2.26),(.085,2.0),(.105,1.80),(.075,1.62)],.036,'teal',bevel=.002))
    P+=[cyl(.092,.030,(0,1.34,0),'gold',rot=(0,0,0),seg=18),cyl(.066,.042,(.012,1.34,0),'ice',rot=(0,0,0),seg=16),prism([(-.04,1.40),(-.16,1.52),(-.20,1.42),(-.08,1.34)],.024,'gold'),prism([(-.02,1.26),(-.10,1.14),(-.07,1.00),(-.02,1.10),(.02,.98),(.02,1.24)],.030,'crimson',bevel=0),prism([(-.03,-.54),(.03,-.54),(0,-.68)],.04,'teal')]
    return _scale(_join(P,'Weapon_spear_glaive'),.78)
def spear_staff():
    """Báculo Astral: vara blanca que se abre en dos cuernos con una estrella suspendida y anillos orbitales."""
    P=[cyl(.021,1.75,(0,.36,0),'white',seg=8)]
    for y in (-.38,-.30,.04,.12,.80,1.0): P.append(cyl(.029,.03,(0,y,0),'gold',seg=8))
    for q in (-1,1): P.append(prism([(0,1.20),(q*.10,1.28),(q*.19,1.44),(q*.20,1.62),(q*.10,1.80),(q*.13,1.62),(q*.11,1.46),(q*.03,1.34)],.040,'white')); P.append(prism([(q*.12,1.34),(q*.225,1.44),(q*.235,1.62),(q*.17,1.70),(q*.19,1.58),(q*.17,1.46)],.026,'gold',bevel=.002))
    P+=[sph(.075,(0,1.58,0),'violet'),sph(.050,(0,1.58,.045),'white'),sph(.050,(0,1.58,-.045),'white')]
    for a in range(4): t=a*math.pi/2; P.append(prism([(math.cos(t)*.05-math.sin(t)*.022,1.58+math.sin(t)*.05+math.cos(t)*.022),(math.cos(t)*.135,1.58+math.sin(t)*.135),(math.cos(t)*.05+math.sin(t)*.022,1.58+math.sin(t)*.05-math.cos(t)*.022)],.030,'pink',bevel=0))
    for a in range(14): t=a*math.pi/7; P.append(box(.030,.012,.012,(math.cos(t)*.165,1.58+math.sin(t)*.05,math.sin(t)*.150),'ice',bevel=0))
    P.append(prism([(-.03,-.50),(.03,-.50),(0,-.62)],.04,'violet')); return _scale(_join(P,'Weapon_spear_staff'),.80)
def whip_meteor():
    """Lucero del Ancla: puño de forja con cadena y una bola de escoria con púas incandescentes en la punta (WhipCord)."""
    P=[cyl(.026,.34,(0,.03,0),'dark',seg=8)]
    for y in (-.08,-.02,.04,.10): P.append(cyl(.032,.016,(0,y,0),'crimson',seg=8))
    P+=[cyl(.044,.06,(0,.21,0),'steel',seg=8),cyl(.034,.05,(0,.27,0),'flame',seg=8),box(.09,.05,.09,(0,-.15,0),'steel'),prism([(-.05,-.17),(.05,-.17),(0,-.26)],.05,'flame')]
    return _join(P,'Weapon_whip_meteor')
def dagger_claw():
    """Garras Astrales: guantelete con tres hojas curvas de cristal violeta."""
    P=[box(.15,.10,.075,(0,.05,.0),'dark',bevel=.012),box(.17,.035,.085,(0,.09,0),'gold'),box(.10,.16,.05,(0,-.06,.02),'purple',bevel=.012),sph(.030,(0,.05,.045),'pink')]
    for q in (-1,0,1): x=q*.058; P.append(prism([(x-.017,.10),(x+.017,.10),(x+.030+q*.010,.34),(x+.020+q*.03,.52),(x-.022+q*.05,.70),(x-.012+q*.02,.48),(x-.006,.32)],.020,'violet')); P.append(prism([(x+.004,.12),(x+.017,.12),(x+.030+q*.010,.34),(x-.010+q*.05,.66),(x+.012+q*.01,.34)],.028,'ice',bevel=.001))
    return _join(P,'Weapon_dagger_claw')
def dagger_ring():
    """Chakrams Gemelos: aro de filo solar con cuatro aletas y asidero interior."""
    P=[]; n=20; r0,r1=.165,.245; cy=.12
    for a in range(n): t0,t1=a*2*math.pi/n,(a+1)*2*math.pi/n; q=[(math.cos(t)*r,cy+math.sin(t)*r) for r,t in ((r0,t0),(r1,t0),(r1,t1),(r0,t1))]; P.append(prism(q,.026,'gold' if a%5 else 'sand',bevel=0)); q=[(math.cos(t)*r,cy+math.sin(t)*r) for r,t in ((r1-.012,t0),(r1+.022,t0),(r1+.022,t1),(r1-.012,t1))]; P.append(prism(q,.014,'teal',bevel=0))
    for a in range(4): t=a*math.pi/2+.4; P.append(prism([(math.cos(t)*.24,cy+math.sin(t)*.24),(math.cos(t+.10)*.36,cy+math.sin(t+.10)*.36),(math.cos(t+.42)*.25,cy+math.sin(t+.42)*.25)],.022,'orange',bevel=0))
    P+=[cyl(.018,.30,(0,.0,0),'brown',rot=(0,math.pi/2,0),seg=8),box(.05,.035,.035,(-.13,.0,0),'gold'),box(.05,.035,.035,(.13,.0,0),'gold')]
    return _join(P,'Weapon_dagger_ring')
# id -> (clase base, constructor, colores de la cuerda si es látigo)
DESIGN={'dagger_queen':('dagger',dagger_queen),'scythe_root':('scythe',scythe_root),'whip_scorp':('whip',whip_scorp),'spear_levi':('spear',spear_levi),'pistol_magma':('pistol',pistol_magma),'sword_seraph':('sword',sword_seraph),
        'dagger_umbra':('dagger',dagger_umbra),'dagger_ember':('dagger',dagger_ember),'dagger_frost':('dagger',dagger_frost),'sword_solar':('sword',sword_solar),'sword_umbra':('sword',sword_umbra),'sword_nebula':('sword',sword_nebula),'pistol_arc':('pistol',pistol_arc),'pistol_inc':('pistol',pistol_inc),
        'scythe_blood':('scythe',scythe_blood),'scythe_void':('scythe',scythe_void),'spear_storm':('spear',spear_storm),'spear_thorn':('spear',spear_thorn),
        'whip_venom':('whip',whip_venom),'whip_aurora':('whip',whip_aurora),
        'spear_topaz':('spear',spear_topaz),'pistol_king':('pistol',pistol_king),'dagger_bell':('dagger',dagger_bell),'scythe_halo':('scythe',scythe_halo),'whip_lava':('whip',whip_lava),'dagger_chrono':('dagger',dagger_chrono),
        'sword_katana':('sword',sword_katana),'sword_saw':('sword',sword_saw),'pistol_shot':('pistol',pistol_shot),'scythe_axe':('scythe',scythe_axe),'spear_glaive':('spear',spear_glaive),'spear_staff':('spear',spear_staff),'whip_meteor':('whip',whip_meteor),'dagger_claw':('dagger',dagger_claw),'dagger_ring':('dagger',dagger_ring)}
CORD={'whip_scorp':('sand','crimson','cola'),'whip_venom':('green','lime'),'whip_aurora':('pink','violet'),'whip_lava':('magma','yellow','cola'),'whip_meteor':('steel','flame','bola')}
# ---------------- FAMILIAS DE PLANETA: misma geometría que otra arma con aleaciones propias (recolor.py cambia la paleta; no ocupan atlas nuevos) ----------------
# id -> (aspecto de origen, {material: color nuevo})
RECOLOR={
 # Sahir: vidrio ámbar, oro funerario y turquesa
 'sword_dune':('sword_solar',{'gold':'ffb454','flame':'19c8b4','orange':'c9853c','brown':'5a3524'}),
 'dagger_nomad':('dagger_ember',{'crimson':'d8a860','flame':'f4f0dc','gold':'3f7f86','brown':'6a4630','yellow':'ff9030'}),
 'scythe_tomb':('scythe_blood',{'crimson':'e0b040','black':'1c2a4a','bone':'f0e4c4','flame':'2ee0c8','dark':'16203c'}),
 # Nivara: hielo azul, titanio y aurora verde
 'sword_boreal':('sword_nebula',{'ice':'e8fbff','purple':'2a62c8','pink':'5cf0d0','violet':'3c8cf0','gold':'a8bcd4','cyan':'5cf0d0','dark':'1c2c50'}),
 'whip_frost':('whip_aurora',{'pink':'8ee8ff','violet':'4a86ff','ice':'ffffff','white':'c8dcf0'}),
 'scythe_abyss':('scythe_void',{'purple':'1c4fa0','violet':'4fe8ff','black':'0c1630'}),
 'pistol_titan':('pistol_arc',{'white':'98a8bc','yellow':'36e0ff','ice':'e4f4ff','steel':'56667e','dark':'202c40'}),
 # Pyraxis: obsidiana, rubí y metal al rojo
 'sword_forge':('sword_umbra',{'black':'3a3034','violet':'ff6a18','purple':'a83020','dark':'2a2024'}),
 'spear_slag':('spear_storm',{'yellow':'ff5a1c','cyan':'ffd84a','ice':'5a4a50','steel':'342a30'}),
 'scythe_anvil':('scythe',{'white':'6a5e64','cyan':'ff8420','orange':'c03018','dark':'241c20'}),
 'dagger_mold':('dagger',{'white':'e49ac0','cyan':'ff4a5c','orange':'8a3c5c','brown':'30242c'}),
 # Aetheris: mármol blanco, oro de halo y vacío violeta
 'spear_wing':('spear_thorn',{'brown':'e8e4f4','green':'b890ff','lime':'ffe27a'}),
 'pistol_prism':('pistol',{'white':'f6f0ff','dark':'5a3c9c','cyan':'ff8ae0','steel':'c0b4e0','orange':'ffd45a','brown':'6a5490'}),
 'whip_spore':('whip_venom',{'green':'4affc0','lime':'d8a0ff','dark':'38406a','steel':'9aa0c8','bone':'fff0ff'}),
}
