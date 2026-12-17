import bpy,bmesh,numpy as np,sys
from mathutils import Matrix
OUT='/home/user/greenopsrecon.github.io/eclipse/assets/weapons/'
import os; os.makedirs(OUT,exist_ok=True)
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))  # glTF -> Blender
def basis(f,u,g,s):
    f=np.array(f,float);u=np.array(u,float);f/=np.linalg.norm(f);u/=np.linalg.norm(u);x=np.cross(f,u)
    R=np.array([x,f,u])*s; G=np.eye(4); G[:3,:3]=R; G[:3,3]=-R@np.array(g,float); return Matrix(G.tolist())
def load(n):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'/tmp/claude-0/s/102223932630/scratchpad/opt/w/{n}.glb')
    return [o for o in bpy.data.objects if o.type=='MESH'][0]
def apply(o,G):
    o.parent=None; B=C@G@C.inverted(); o.matrix_world=B@o.matrix_world
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
def export(o,name):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; o.name=name
    bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb',export_format='GLB',use_selection=True,export_image_format='JPEG',export_jpeg_quality=88,export_apply=True)
    v=np.empty(len(o.data.vertices)*3); o.data.vertices.foreach_get('co',v); v=v.reshape(-1,3); print(name,len(o.data.polygons),'bl bbox',v.min(0).round(2),v.max(0).round(2))
specs={'lance':((-1,0,0),(0,1,0),(.1,0,0),1.05),'sword':((1,0,0),(0,1,0),(-.35,0,0),.6),'scythe':((1,0,0),(0,1,0),(-.05,0,0),.9)}
which=sys.argv[sys.argv.index('--')+1:] 
for n in [w for w in which if w in specs]:
    o=load(n); apply(o,basis(*specs[n])); export(o,n)
if 'pistols' in which:
    for nm,sx in (('pistolR',1),('pistolL',-1)):
        o=load('pistols'); bm=bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table()
        # half selection por signo de X (glTF x = Blender x)
        bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x*sx<0],context='VERTS'); bm.to_mesh(o.data); bm.free()
        P=np.empty(len(o.data.vertices)*3); o.data.vertices.foreach_get('co',P); P=P.reshape(-1,3); gl=np.stack([P[:,0],P[:,2],-P[:,1]],1)  # a glTF
        xz=gl[:,[0,2]]; c=xz.mean(0); w,V=np.linalg.eigh(np.cov((xz-c).T)); d=V[:,1]; 
        if d[0]*sx<0: d=-d
        t=(xz-c)@d; rear,front=t.min(),t.max(); L=front-rear; ymin,ymax=gl[:,1].min(),gl[:,1].max()
        g2=c+d*(rear+.3*L); grip=(g2[0],ymin+.4*(ymax-ymin),g2[1]); f=(d[0],0,d[1]); print(nm,'L',L,'d',d)
        apply(o,basis(f,(0,1,0),grip,.34/L)); export(o,nm)
