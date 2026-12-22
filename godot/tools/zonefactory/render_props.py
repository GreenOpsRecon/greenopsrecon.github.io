# Renderiza modelos 3D como sprites ortográficos con la MISMA cámara que el juego (guiñada 45°, elevación asin(T), px/m = ART_PPM).
# uso: python3 render_props.py JOBS.json OUTDIR [--only id1,id2] [--ss 3]
# cada trabajo: {id, src (relativo a sources), h|w|s (altura objetivo / anchura máxima / factor), yaw, mat:{img,scale,tint}, cut:{z,tilt,noise,seed}, keep:[nombres], flip}
import sys, os, json, math, random
import bpy, bmesh, numpy as np
from mathutils import Vector, Euler, Matrix
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from common import *
SRC=os.path.join(HERE,'..','..','zone_src','Zone_02_Forest','sources')
JOBS=json.load(open(sys.argv[1])); OUT=sys.argv[2]; os.makedirs(OUT,exist_ok=True)
def opt(n,d=None):
    return sys.argv[sys.argv.index(n)+1] if n in sys.argv else d
ONLY=opt('--only'); ONLY=ONLY.split(',') if ONLY else None; SS=int(opt('--ss',3))
def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.render.film_transparent=True
    sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'; sc.render.image_settings.compression=0
    sc.display.render_aa='8'; sh=sc.display.shading
    sh.light='STUDIO'; sh.studio_light='studio.sl'; sh.color_type='TEXTURE'; sh.show_cavity=True; sh.cavity_type='BOTH'; sh.cavity_ridge_factor=.9; sh.cavity_valley_factor=1.3
    sh.show_specular_highlight=False; sh.show_shadows=False; sh.show_object_outline=False; sc.view_settings.view_transform='Standard'
    return sc
def ascii_fbx(path):
    """FBX ASCII (Kenney): sólo geometría (vértices + polígonos); el material se sustituye siempre por 'mat'."""
    import re
    t=open(path,encoding='utf-8',errors='ignore').read(); out=[]
    for m in re.finditer(r'Geometry: \d+, "[^"]*", "Mesh" \{(.*?)\n\t\}',t,re.S):
        b=m.group(1); v=re.search(r'Vertices: \*\d+ \{\s*a: ([^}]*)\}',b); p=re.search(r'PolygonVertexIndex: \*\d+ \{\s*a: ([^}]*)\}',b)
        if not v or not p: continue
        V=[float(x) for x in v.group(1).replace('\n','').split(',') if x.strip()]; I=[int(x) for x in p.group(1).replace('\n','').split(',') if x.strip()]
        verts=[(V[i],-V[i+2],V[i+1]) for i in range(0,len(V),3)]; faces=[]; cur=[]
        for i in I:
            if i<0: cur.append(~i); faces.append(tuple(cur[::-1])); cur=[]
            else: cur.append(i)
        me=bpy.data.meshes.new('m'); me.from_pydata(verts,[],faces); o=bpy.data.objects.new('m',me); bpy.context.collection.objects.link(o); out.append(o)
    return out
def do_import(path):
    e=os.path.splitext(path)[1].lower()
    if e=='.fbx':
        if open(path,'rb').read(20).startswith(b'; FBX'): return ascii_fbx(path)
        bpy.ops.import_scene.fbx(filepath=path)
    elif e in('.glb','.gltf'): bpy.ops.import_scene.gltf(filepath=path)
    elif e=='.obj': bpy.ops.wm.obj_import(filepath=path)
    return [o for o in bpy.context.scene.objects if o.type=='MESH']
def world_verts(objs):
    dg=bpy.context.evaluated_depsgraph_get(); P=[]
    for o in objs:
        oe=o.evaluated_get(dg); m=oe.to_mesh(); M=np.array(o.matrix_world)
        v=np.empty(len(m.vertices)*3,dtype=np.float32); m.vertices.foreach_get('co',v); v=v.reshape(-1,3)
        P.append(v@M[:3,:3].T+M[:3,3]); oe.to_mesh_clear()
    return np.concatenate(P)
_imgcache={}
def retex(objs,mat):
    from PIL import Image
    p=os.path.join(SRC,'textures',mat['img']); tint=mat.get('tint')
    key=(p,tuple(tint) if tint else None)
    if key not in _imgcache:
        out=os.path.join(OUT,'_tex_'+mat['img'].replace('.jpg','')+('_%d'%abs(hash(key)%9999) if tint else '')+'.png'); im=Image.open(p).convert('RGB')
        if tint: a=np.asarray(im).astype(np.float32)/255*np.array(tint,dtype=np.float32); im=Image.fromarray((np.clip(a,0,1)*255).astype(np.uint8))
        im.save(out); _imgcache[key]=out
    img=bpy.data.images.load(_imgcache[key]); m=bpy.data.materials.new('ov'); m.use_nodes=True
    nt=m.node_tree; tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=img; nt.nodes.active=tx
    nt.links.new(tx.outputs['Color'],nt.nodes['Principled BSDF'].inputs['Base Color'])
    for o in objs:
        o.data.materials.clear(); o.data.materials.append(m)
        bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.cube_project(cube_size=mat.get('scale',2.0)); bpy.ops.object.mode_set(mode='OBJECT'); o.select_set(False)
def jagged_cut(objs,cut,top_z):
    """Rompe la pieza: resta un sólido cuya cara inferior es una superficie irregular a la altura cut.z (fracción) -> ruina."""
    rnd=random.Random(cut.get('seed',1)); z0=top_z*cut['z']; n=22; ext=max(top_z,4)*1.5; ZT=top_z*4+20
    ph=[rnd.uniform(0,6.28) for _ in range(4)]
    def hz(x,y): return z0+(math.sin(x*2.1+ph[0])*math.cos(y*1.7+ph[1])*.6+math.sin(x*5.3+y*4.1+ph[2])*.25)*cut.get('noise',.3)+cut.get('tx',0)*x+cut.get('ty',0)*y
    bot=[]; top=[]
    for j in range(n+1):
        for i in range(n+1):
            x=(i/n-.5)*2*ext; y=(j/n-.5)*2*ext; bot.append((x,y,hz(x,y))); top.append((x,y,ZT))
    V=bot+top; N=(n+1)**2; F=[]
    for j in range(n):
        for i in range(n):
            a=j*(n+1)+i; F.append((a,a+n+1,a+n+2,a+1)); F.append((N+a,N+a+1,N+a+n+2,N+a+n+1))
    for i in range(n):
        for (p,q) in [(i,i+1),(n*(n+1)+i,n*(n+1)+i+1),(i*(n+1),(i+1)*(n+1)),(i*(n+1)+n,(i+1)*(n+1)+n)]: F.append((p,q,N+q,N+p))
    me=bpy.data.meshes.new('cut'); me.from_pydata(V,[],F); me.update(); co=bpy.data.objects.new('cut',me); bpy.context.collection.objects.link(co)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    for o in objs:
        m=o.modifiers.new('b','BOOLEAN'); m.operation='DIFFERENCE'; m.object=co; m.solver='EXACT'
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(co)
def colmat(name,rgb,emit=0):
    m=bpy.data.materials.new(name); m.diffuse_color=(*rgb,1); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*rgb,1); return m
def prim(kind,**kw):
    getattr(bpy.ops.mesh,kind)(**kw); return bpy.context.active_object
def proc(j):
    """modelos propios (sin terceros): cristales, juncos, nenúfares, boca de cueva"""
    rnd=random.Random(j.get('seed',1)); k=j['proc']; out=[]
    import alien_models
    if k in ('spire','pods','tendril','node','mound','fungus','crashpod','barricade','antenna','hivegate'): return alien_models.build(k,j,rnd)
    if k=='crystal':
        base=j.get('rgb',(.25,.8,.95))
        for n in range(j.get('n',5)):
            r=rnd.uniform(.18,.34)*j.get('sz',1); h=rnd.uniform(1.0,2.4)*j.get('sz',1); a=rnd.uniform(0,6.28); d=rnd.uniform(0,.55)*j.get('sz',1)
            c=prim('primitive_cone_add',vertices=6,radius1=r,radius2=r*.8,depth=h,location=(math.cos(a)*d,math.sin(a)*d,h/2))
            t=prim('primitive_cone_add',vertices=6,radius1=r*.8,radius2=0,depth=r*2.0,location=(math.cos(a)*d,math.sin(a)*d,h+r))
            for o in (c,t):
                o.rotation_euler=(rnd.uniform(-.35,.35),rnd.uniform(-.35,.35),0); sh=rnd.uniform(.85,1.15)
                o.data.materials.append(colmat('cr',tuple(min(1,v*sh) for v in base))); out.append(o)
        # pedestal de roca pequeña
        g=prim('primitive_ico_sphere_add',subdivisions=2,radius=.9*j.get('sz',1),location=(0,0,.05)); g.scale=(1,1,.35); g.data.materials.append(colmat('rk',(.28,.3,.36))); out.append(g)
    elif k=='reeds':
        for n in range(j.get('n',9)):
            a=rnd.uniform(0,6.28); d=rnd.uniform(0,.6); h=rnd.uniform(1.2,2.0)
            c=prim('primitive_cone_add',vertices=4,radius1=.035,radius2=.012,depth=h,location=(math.cos(a)*d,math.sin(a)*d,h/2)); c.rotation_euler=(rnd.uniform(-.25,.25),rnd.uniform(-.25,.25),0)
            c.data.materials.append(colmat('re',(.42,.62,.25)))
            out.append(c)
            if rnd.random()<.5:
                t=prim('primitive_cylinder_add',vertices=6,radius=.07,depth=.35,location=(math.cos(a)*d,math.sin(a)*d,h*.9)); t.data.materials.append(colmat('ct',(.42,.25,.12))); out.append(t)
    elif k=='lily':
        for n in range(j.get('n',3)):
            a=rnd.uniform(0,6.28); d=rnd.uniform(.2,.9)
            c=prim('primitive_cylinder_add',vertices=14,radius=rnd.uniform(.28,.42),depth=.03,location=(math.cos(a)*d,math.sin(a)*d,.02)); c.data.materials.append(colmat('lp',(.22,.55,.28))); out.append(c)
            if rnd.random()<.6:
                f=prim('primitive_cone_add',vertices=7,radius1=.13,radius2=.02,depth=.18,location=(math.cos(a)*d,math.sin(a)*d,.12)); f.data.materials.append(colmat('lf',(.95,.6,.8))); out.append(f)
    elif k=='cave':
        bm=bpy.data.materials; fv=Vector((1,-1,0)).normalized(); rv=Vector((1,1,0)).normalized(); src=os.path.join(SRC,'polyhaven/boulder_01/boulder_01.gltf')
        def rock(pos,s,yaw):
            bpy.ops.import_scene.gltf(filepath=src); ms=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in out+base_objs]
            for o in ms: bpy.context.view_layer.objects.active=o
            bpy.ops.object.select_all(action='DESELECT')
            for o in ms: o.select_set(True)
            bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
            ms=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in out+base_objs]
            P=world_verts(ms); lo=P.min(0); hi=P.max(0); kk=s/max(hi[0]-lo[0],hi[1]-lo[1]); M=Matrix.Translation(pos)@Matrix.Rotation(yaw,4,'Z')@Matrix.Scale(kk,4)@Matrix.Translation((-(lo[0]+hi[0])/2,-(lo[1]+hi[1])/2,-(lo[2]+hi[2])/2))
            for o in ms: o.matrix_world=M@o.matrix_world; out.append(o)
        base_objs=[]
        W_=j.get('cw',2.0)
        for t in [i/9 for i in range(10)]:
            ang=math.pi*t; p=rv*math.cos(ang)*W_*1.15+Vector((0,0,math.sin(ang)*W_*1.3)); rock(p+Vector((0,0,.8)) if t not in (0,1) else p+Vector((0,0,.9)),rnd.uniform(1.8,2.6),rnd.uniform(0,6))
        for t in [i/6 for i in range(7)]:
            ang=math.pi*t; p=rv*math.cos(ang)*W_*1.75+Vector((0,0,math.sin(ang)*W_*2.0))-fv*1.3; rock(p+Vector((0,0,1.0)),rnd.uniform(2.6,3.8),rnd.uniform(0,6))
        for t in [i/4 for i in range(5)]: rock(rv*(t-.5)*W_*4.2-fv*2.4+Vector((0,0,W_*2.5+rnd.uniform(0,.8))),rnd.uniform(3,4),rnd.uniform(0,6))
        d=prim('primitive_cube_add',size=1,location=tuple(-fv*1.0+Vector((0,0,W_*.62)))); d.scale=(W_*1.9,W_*1.9,W_*1.3); d.rotation_euler=(0,0,math.radians(45)); d.scale=(.4,W_*2.0,W_*1.3); d.data.materials.append(colmat('dk',(.01,.015,.03))); out.append(d)
    return out
def render_job(j):
    sc=clean()
    if 'proc' in j: objs=proc(j)
    else: objs=do_import(os.path.join(SRC,j['src']))
    if 'proc' in j: objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    if 'keep' in j: objs=[o for o in objs if any(k in o.name for k in j['keep'])]
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH': bpy.data.objects.remove(o)
    # bloque raíz: unir transformaciones (FBX trae escala 100 / rotación)
    for o in objs:
        bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
    if j.get('up')=='y': pass
    P=world_verts(objs)
    lo=P.min(0); hi=P.max(0); size=hi-lo
    if j.get('upy'):   # modelos con Y arriba
        pass
    k=1.0
    if 'h' in j: k=j['h']/size[2]
    elif 'w' in j: k=j['w']/max(size[0],size[1])
    elif 's' in j: k=j['s']
    cx=(lo[0]+hi[0])/2; cy=(lo[1]+hi[1])/2; yaw=math.radians(j.get('yaw',0))
    M=Matrix.Rotation(yaw,4,'Z')@Matrix.Scale(k,4)@Matrix.Translation((-cx,-cy,-lo[2]))
    for o in objs: o.matrix_world=M@o.matrix_world
    bpy.context.view_layer.update()
    if 'mat' in j: retex(objs,j['mat'])
    if 'cut' in j:
        P=world_verts(objs); jagged_cut(objs,j['cut'],P[:,2].max())
    if 'bevel' in j: pass
    P=world_verts(objs); r=np.array([1,1,0])/math.sqrt(2); d=np.array([-1,1,0])/math.sqrt(2)
    sx=P@r; su=P[:,2]*math.cos(EL)+(P@d)*math.sin(EL)
    pad=4/ART_PPM; x0,x1=sx.min()-pad,sx.max()+pad; u0,u1=su.min()-pad,su.max()+pad
    W=int(math.ceil((x1-x0)*ART_PPM)); H=int(math.ceil((u1-u0)*ART_PPM)); W+=W%2; H+=H%2
    wm=W/ART_PPM; hm=H/ART_PPM; cxs=(x0+x1)/2; cus=(u0+u1)/2
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam
    cam.data.type='ORTHO'; cam.data.ortho_scale=max(wm,hm); cam.data.clip_start=.1; cam.data.clip_end=400; cam.data.sensor_fit='AUTO'
    fwd=Vector((-1,1,0)).normalized()*-1   # dirección desde el objetivo hacia la cámara (+x,-y) en el plano
    right=Vector((1,1,0)).normalized(); upv=Vector((0,0,1))
    # objetivo: punto del plano de pantalla con (sx=cxs, su=cus) -> posición en el mundo con z=cus/cos (sobre el eje vertical)
    tgt=right*cxs+Vector((0,0,cus/math.cos(EL)))
    camdir=Vector((math.cos(EL)*fwd.x,math.cos(EL)*fwd.y,math.sin(EL)))   # de objetivo a cámara
    cam.location=tgt+camdir*120; cam.rotation_euler=Euler((math.pi/2-EL,0,math.radians(45)))
    sc.render.resolution_x=W*SS; sc.render.resolution_y=H*SS; sc.render.resolution_percentage=100
    # el sensor es del lado largo: ajuste de proporción
    fp=os.path.join(OUT,j['id']+'.png'); sc.render.filepath=fp; bpy.ops.render.render(write_still=True)
    # ancla = proyección de (0,0,0)
    ax=(0-x0)*ART_PPM; ay=(u1-0)*ART_PPM
    return {'id':j['id'],'size':[W,H],'anchor':[round(ax,2),round(ay,2)],'ss':SS,'height_m':float(P[:,2].max()),'width_m':float((P@r).max()-(P@r).min()),'tris':int(sum(len(o.data.polygons) for o in objs))}
meta={}
mf=os.path.join(OUT,'render_meta.json')
if os.path.exists(mf): meta=json.load(open(mf))
for j in JOBS:
    if ONLY and j['id'] not in ONLY: continue
    try: meta[j['id']]=render_job(j); print('OK',j['id'],meta[j['id']]['size'],meta[j['id']]['tris'],flush=True)
    except Exception as e: import traceback; traceback.print_exc(); print('FALLO',j['id'],e,flush=True)
    json.dump(meta,open(mf,'w'),indent=1)
