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
