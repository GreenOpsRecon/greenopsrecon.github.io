# Armas del protagonista «Eclipse» (estilo del cyborg: armadura blanca, líneas cian luminosas, tela naranja/marrón). Mallas procedurales de bpy.
# Convención: origen = empuñadura (mano), +Y = hacia donde apunta el arma (hoja/cañón), +Z = parte superior. Medidas en metros.
import bpy, math
from mathutils import Vector
PAL={'white':(.88,.90,.93,1),'steel':(.52,.57,.66,1),'dark':(.09,.10,.14,1),'orange':(.85,.42,.10,1),'brown':(.34,.19,.10,1),'cyan':(.20,.95,1.0,1),
     'gold':(1.0,.72,.14,1),'flame':(1.0,.32,.06,1),'crimson':(.72,.05,.10,1),'purple':(.50,.20,.85,1),'violet':(.78,.45,1.0,1),'green':(.35,.95,.30,1),'lime':(.80,1.0,.25,1),'pink':(1.0,.45,.78,1),'ice':(.70,.95,1.0,1),'yellow':(1.0,.95,.25,1),'bone':(.80,.74,.60,1),'black':(.04,.03,.07,1)}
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
        s.arm=arm; s.L=length; s.seg=length/(s.N-1); s.floor=floor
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
# id -> (clase base, constructor, colores de la cuerda si es látigo)
DESIGN={'dagger_umbra':('dagger',dagger_umbra),'dagger_ember':('dagger',dagger_ember),'dagger_frost':('dagger',dagger_frost),'sword_solar':('sword',sword_solar),'sword_umbra':('sword',sword_umbra),'sword_nebula':('sword',sword_nebula),'pistol_arc':('pistol',pistol_arc),'pistol_inc':('pistol',pistol_inc),
        'scythe_blood':('scythe',scythe_blood),'scythe_void':('scythe',scythe_void),'spear_storm':('spear',spear_storm),'spear_thorn':('spear',spear_thorn),
        'whip_venom':('whip',whip_venom),'whip_aurora':('whip',whip_aurora)}
CORD={'whip_venom':('green','lime'),'whip_aurora':('pink','violet')}
