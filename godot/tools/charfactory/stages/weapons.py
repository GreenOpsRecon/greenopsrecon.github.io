# Armas del protagonista «Eclipse» (estilo del cyborg: armadura blanca, líneas cian luminosas, tela naranja/marrón). Mallas procedurales de bpy.
# Convención: origen = empuñadura (mano), +Y = hacia donde apunta el arma (hoja/cañón), +Z = parte superior. Medidas en metros.
import bpy, math
from mathutils import Vector
PAL={'white':(.88,.90,.93,1),'steel':(.52,.57,.66,1),'dark':(.09,.10,.14,1),'orange':(.85,.42,.10,1),'brown':(.34,.19,.10,1),'cyan':(.20,.95,1.0,1)}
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
    def __init__(s,arm,length=2.1,floor=-0.999):
        s.arm=arm; s.L=length; s.seg=length/(s.N-1); s.floor=floor
        s.x=None; s.px=None
        v=[(0,0,0)]*(s.N*s.SIDES); f=[]; mi=[]
        for i in range(s.N-1):
            for j in range(s.SIDES):
                a=i*s.SIDES+j; b=i*s.SIDES+(j+1)%s.SIDES; f.append([a,b,b+s.SIDES,a+s.SIDES]); mi.append(1 if i>=s.N-4 else 0)
        me=bpy.data.meshes.new('cord'); me.from_pydata(v,[],f); me.materials.append(mat('cyan')); me.materials.append(mat('white'))
        for p,m in zip(me.polygons,mi): p.material_index=m
        s.o=bpy.data.objects.new('Weapon_whipcord',me); bpy.context.collection.objects.link(s.o); s.o.parent=arm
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
