"""Utilidades de modelado y render (bpy, Cycles CPU) comunes a objetos de misión, mazmorras, iconos y jefes.
Ejes: x = X del juego, y = -Z del juego, z = altura (metros). Cámara isométrica idéntica a la de zonefactory (guiñada 45°, elevación asin(T))."""
import sys, os, math, random
import bpy, bmesh
from mathutils import Vector, Matrix, Euler
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','zonefactory'))
from common import *
pi=math.pi; sin=math.sin; cos=math.cos
_mats={}
def lin(c): return tuple((v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4) for v in c)
def M(rgb,emit=0.0,metal=0.0,rough=.6,alpha=1.0):
    """material por color sRGB (0-1); emit>0 = luminoso"""
    k=(tuple(rgb),emit,metal,rough,alpha)
    if k in _mats: return _mats[k]
    m=bpy.data.materials.new('m%d'%len(_mats)); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; c=(*lin(rgb),1)
    b.inputs['Base Color'].default_value=c; b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough
    if emit:   # luminoso sin quemar el tono: la emisión se comprime (0,6..1,25) y la base se oscurece
        b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=.55+.7*emit/(emit+1.6); b.inputs['Base Color'].default_value=(*[v*.35 for v in c[:3]],1)
    if alpha<1: b.inputs['Alpha'].default_value=alpha
    _mats[k]=m; return m
# paleta de la nave / Eclipse
WHITE=(.86,.89,.93); STEEL=(.50,.56,.64); DARK=(.13,.16,.22); ORANGE=(.93,.50,.14); CYAN=(.30,.95,1.0); GOLD=(1.0,.75,.25); BROWN=(.36,.24,.16); STONE=(.50,.52,.56); STONED=(.32,.34,.40)
def _new(bm,mat,smooth=False,name='o'):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); me.materials.append(mat)
    if smooth:
        for p in me.polygons: p.use_smooth=True
    return o
def _xf(bm,loc,rot=(0,0,0),sc=(1,1,1)): bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*sc,1)),verts=bm.verts)
def box(c,s,mat,rot=(0,0,0),bev=.03):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.scale(bm,vec=s,verts=bm.verts)
    if bev: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(bev,min(s)*.3),segments=1,affect='EDGES')
    _xf(bm,c,rot); return _new(bm,mat)
def cyl(c,r,h,mat,r2=None,seg=16,rot=(0,0,0),bev=0,smooth=False):
    """cilindro/tronco de cono centrado en c"""
    bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=r if r2 is None else r2,depth=h)
    if bev: bmesh.ops.bevel(bm,geom=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z)<1e-5],offset=bev,segments=1,affect='EDGES')
    _xf(bm,c,rot); return _new(bm,mat,smooth)
def sph(c,r,mat,sq=(1,1,1),sub=3,noise=0,seed=0,rot=(0,0,0),smooth=True):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r)
    if noise:
        R=random.Random(seed); ph=[R.uniform(0,6.3) for _ in range(4)]
        for v in bm.verts: d=v.co.normalized(); v.co*=1+noise*(sin(d.x*3.3+ph[0])*cos(d.y*2.9+ph[1])+.6*sin(d.z*5+ph[2]+d.x*4+d.y*3))
    _xf(bm,c,rot,sq); return _new(bm,mat,smooth)
def torus(c,R,r,mat,rot=(0,0,0),seg=28,sides=8,sq=(1,1,1)):
    bm=bmesh.new(); rings=[]
    for i in range(seg):
        a=2*pi*i/seg; rings.append([bm.verts.new(((R+r*cos(2*pi*k/sides))*cos(a),(R+r*cos(2*pi*k/sides))*sin(a),r*sin(2*pi*k/sides))) for k in range(sides)])
    for i in range(seg):
        for k in range(sides): bm.faces.new((rings[i][k],rings[(i+1)%seg][k],rings[(i+1)%seg][(k+1)%sides],rings[i][(k+1)%sides]))
    _xf(bm,c,rot,sq); return _new(bm,mat,True)
def tube(pts,rad,mat,sides=8,smooth=True):
    """tubo por una polilínea con radio por punto (o constante)"""
    n=len(pts); rad=[rad]*n if not hasattr(rad,'__len__') else rad; bm=bmesh.new(); rings=[]
    for i,p in enumerate(pts):
        p=Vector(p); t=(Vector(pts[min(i+1,n-1)])-Vector(pts[max(i-1,0)])).normalized(); a=t.cross(Vector((0,0,1)) if abs(t.z)<.95 else Vector((1,0,0))).normalized(); b=t.cross(a)
        rings.append([bm.verts.new(p+(a*cos(2*pi*k/sides)+b*sin(2*pi*k/sides))*max(rad[i],.004)) for k in range(sides)])
    for i in range(n-1):
        for k in range(sides): bm.faces.new((rings[i][k],rings[i][(k+1)%sides],rings[i+1][(k+1)%sides],rings[i+1][k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return _new(bm,mat,smooth)
def poly(pts,h,mat,z=0,rot=(0,0,0),c=(0,0,0),bev=.02):
    """polígono (x,y) extruido en z"""
    bm=bmesh.new(); f=bm.faces.new([bm.verts.new((x,y,z)) for x,y in pts]); r=bmesh.ops.extrude_face_region(bm,geom=[f]); bmesh.ops.translate(bm,vec=(0,0,h),verts=[v for v in r['geom'] if isinstance(v,bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    if bev: bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bev,segments=1,affect='EDGES')
    _xf(bm,c,rot); return _new(bm,mat)
def shard(c,r,h,mat,tilt=(0,0),yaw=0,seg=6):
    """cristal hexagonal con punta"""
    bm=bmesh.new(); prof=[(0,.75),(h*.12,1.0),(h*.68,.86),(h,0.0)]; rings=[]
    for z,k in prof[:-1]: rings.append([bm.verts.new((r*k*cos(2*pi*i/seg),r*k*sin(2*pi*i/seg),z)) for i in range(seg)])
    tip=bm.verts.new((r*.12,0,h)); bm.faces.new(rings[0][::-1])
    for a,b in zip(rings[:-1],rings[1:]):
        for i in range(seg): bm.faces.new((a[i],a[(i+1)%seg],b[(i+1)%seg],b[i]))
    for i in range(seg): bm.faces.new((rings[-1][i],rings[-1][(i+1)%seg],tip))
    _xf(bm,c,(tilt[0],tilt[1],yaw)); return _new(bm,mat)
def rock(c,r,mat,seed,sq=(1,1,.8)): return sph(c,r,mat,sq,2,.16,seed,smooth=False)
def reset():
    for o in list(bpy.context.scene.objects): bpy.data.objects.remove(o)
    for me in list(bpy.data.meshes): bpy.data.meshes.remove(me)
def scene(samples=24,sun=2.5,amb=.8):
    bpy.ops.wm.read_factory_settings(use_empty=True); _mats.clear(); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=samples; sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'
    sc.cycles.max_bounces=4; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.use_persistent_data=False
    w=bpy.data.worlds.new('w'); w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(.60,.68,.86,1); b.inputs[1].default_value=amb; sc.world=w; sc['sun']=sun; return sc
def lights(sc,front=(0,0,1)):
    l=bpy.data.lights.new('s','SUN'); l.energy=sc['sun']; l.color=(1,.95,.86); l.angle=.15; o=bpy.data.objects.new('s',l); sc.collection.objects.link(o)
    o.rotation_euler=Vector((-.15,-.75,1.0)).to_track_quat('Z','Y').to_euler()      # luz desde arriba-izquierda de la pantalla
def iso_cam(sc,w,h,down=.6,ss=2,ppm=ART_PPM):
    """encuadre fijo: w×h metros de pantalla; el origen queda a `down` m del borde inferior. Devuelve el ancla (px)"""
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
    W=int(math.ceil(w*ppm/2)*2); H=int(math.ceil(h*ppm/2)*2); cam.data.type='ORTHO'; cam.data.ortho_scale=max(W,H)/ppm; cam.data.clip_end=200
    up=Vector((-.70711*sin(EL),.70711*sin(EL),cos(EL))); fwd=Vector((.70711*cos(EL),-.70711*cos(EL),sin(EL)))
    cam.location=up*(h/2-down)+fwd*60; cam.rotation_euler=Euler((pi/2-EL,0,pi/4)); sc.render.resolution_x=W*ss; sc.render.resolution_y=H*ss; sc.render.resolution_percentage=100; return W/2.0,H-down*ppm
def shot(sc,path): sc.render.filepath=path; bpy.ops.render.render(write_still=True)
