# Etapa 1: importa el FBX, crea el esqueleto real, calcula pesos (calor de Blender + limpieza) y guarda stage1.blend
import bpy, sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig_def
from mathutils import Vector
HERE=os.path.dirname(os.path.abspath(__file__)); SRC=sys.argv[sys.argv.index('--')+1]; OUT=sys.argv[sys.argv.index('--')+2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=SRC)
mesh=[o for o in bpy.data.objects if o.type=='MESH'][0]; mesh.name='ECLIPSE_Body'
# texturas: si existe texture/ junto al FBX (output_remesh_{diffuse,metallic,roughness}.jpg) se enlazan y se empaquetan en el .blend/GLB/FBX
TD=os.path.join(os.path.dirname(os.path.abspath(SRC)),'texture'); ntex=0
for m in mesh.data.materials:
    for n in (m.node_tree.nodes if m and m.use_nodes else []):
        if n.type=='TEX_IMAGE':
            for k in ('diffuse','metallic','roughness'):
                f=next((p for p in (os.path.join(TD,'output_remesh_'+k+'.jpg'),os.path.join(TD,('albedo' if k=='diffuse' else k)+'.jpg')) if os.path.exists(p)),'')
                nm=(n.image.name if n.image else n.name).lower()
                if (k in nm or (k=='diffuse' and 'albedo' in nm)) and os.path.exists(f):
                    n.image=bpy.data.images.load(f); n.image.pack(); ntex+=1
                    if k!='diffuse': n.image.colorspace_settings.name='Non-Color'
print('TEXTURAS enlazadas:',ntex,'(carpeta',TD,')')
# modelo de otra altura: MSCALE reescala a ~1,99 m (el esqueleto está definido en esas medidas; el juego normaliza la altura al cargar) y MDZ/MDY recolocan el suelo en z=-0,999
if os.environ.get('MSCALE'): mesh.scale=(float(os.environ['MSCALE']),)*3; mesh.location=(0,float(os.environ.get('MDY',0)),float(os.environ.get('MDZ',0)))
bpy.context.view_layer.objects.active=mesh; mesh.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)   # la rotación 90° del FBX se hornea: Z arriba, -Y delante
# --- armature ---
ad=bpy.data.armatures.new('ECLIPSE_Armature'); arm=bpy.data.objects.new('ECLIPSE_Rig',ad); bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
eb={}
for n,p,h,t,d in rig_def.build():
    b=ad.edit_bones.new(n); b.head=Vector(h); b.tail=Vector(t); b.use_deform=d; eb[n]=b
    if p: b.parent=eb[p]
    if p and (eb[p].tail-b.head).length<1e-5: b.use_connect=True
# orientación del roll: el eje Z local apunta hacia delante (-Y) en huesos verticales
for n,b in eb.items(): b.roll=0
bpy.ops.object.mode_set(mode='OBJECT')
# --- piel: etiqueta por cápsula más cercana + suavizado sobre la topología de la malla (no sangra entre partes no conectadas) ---
def skin_weights(mesh,arm,iters=24,zones=(),maxinf=4):
    """zones: [(centro, radio, iteraciones extra)] -> transiciones más anchas (cadera, hombros)."""
    deform=[b for b in arm.data.bones if b.use_deform and not b.name.startswith('socket') and b.name!='root']; names=[b.name for b in deform]
    V=np.array([v.co[:] for v in mesh.data.vertices],dtype=np.float64); n=len(V)
    D=np.full((n,len(deform)),1e9)
    for j,b in enumerate(deform):
        h=np.array(b.head_local[:]); t=np.array(b.tail_local[:]); d=t-h; L=d@d
        u=np.clip(((V-h)@d)/L,0,1); P=h+u[:,None]*d; D[:,j]=np.linalg.norm(V-P,axis=1)
    # etiquetado geodésico: cada hueso siembra los vértices a menos de su radio y la distancia se propaga por la superficie
    # (así la mano no «agarra» el pantalón que tiene al lado, aunque esté más cerca en línea recta)
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    # regiones: en reposo los brazos cuelgan junto al cuerpo y las manos tocan el pantalón (la malla está fusionada ahí);
    # se separa por posición (|x| > borde del tronco) y se cortan las aristas entre regiones por debajo del hombro.
    xb=np.interp(V[:,2],[-.36,-.25,-.15,-.05,.05,.15,.25,.30],[.29,.285,.27,.225,.215,.2,.2,.2]); reg=np.zeros(n,int); band=(V[:,2]<0.12)&(V[:,2]>-0.36)&(np.abs(V[:,0])>xb); reg[band]=np.sign(V[band,0]).astype(int)
    E0=np.array([e.vertices[:] for e in mesh.data.edges]); E0=E0[(reg[E0[:,0]]==reg[E0[:,1]])|((V[E0[:,0],2]>=.12)&(V[E0[:,1],2]>=.12))]
    ARMB=('clavicle','upperarm','forearm','hand','index','middle','ring','pinky','thumb')
    isarm=np.array([b.name.startswith(ARMB) for b in deform]); sideof=np.array([(1 if b.name.endswith('_L') else -1) for b in deform])
    forbid=np.zeros((n,len(deform)),bool)
    for j in range(len(deform)):
        if deform[j].name.startswith('clavicle'): continue
        if isarm[j]: forbid[:,j]=(reg!=sideof[j])&(V[:,2]<.12)      # brazo: solo su región lateral (por encima del hombro vale cualquiera)
        else: forbid[:,j]=(reg!=0)                                    # resto del cuerpo: nunca en la región de los brazos
    el=np.linalg.norm(V[E0[:,0]]-V[E0[:,1]],axis=1)
    G=coo_matrix((np.r_[el,el],(np.r_[E0[:,0],E0[:,1]],np.r_[E0[:,1],E0[:,0]])),shape=(n,n)).tocsr()
    RAD=[('thumb',.022),('index',.02),('middle',.02),('ring',.02),('pinky',.018),('toes',.045),('foot',.075),('calf',.065),('thigh',.095),('pelvis',.17),('spine',.2),('neck',.065),('head',.2),('clavicle',.085),('upperarm',.05),('forearm',.042),('hand',.05)]
    rad=lambda nm: next(r for k,r in RAD if nm.startswith(k))
    GD=np.full((n,len(deform)),np.inf)
    for j,b in enumerate(deform):
        seeds=np.nonzero(D[:,j]<=rad(b.name))[0]
        if len(seeds)==0: seeds=np.array([D[:,j].argmin()])
        # distancia de salida = distancia euclídea al hueso (los vértices sembrados compiten por cercanía)
        d0=np.full(n,np.inf); 
        GD[:,j]=dijkstra(G,indices=seeds,min_only=True)+0  # distancia superficial al conjunto de semillas
        GD[seeds,j]=D[seeds,j]*0.5
    GD[~np.isfinite(GD)]=1e9; GD[forbid]=1e12
    W=np.zeros_like(D); W[np.arange(n),(GD+0.5*D).argmin(1)]=1
    I=np.concatenate([E0[:,0],E0[:,1]]); J=np.concatenate([E0[:,1],E0[:,0]])
    deg=np.bincount(I,minlength=n).astype(np.float64); deg[deg==0]=1
    cnt=np.full(n,iters)
    for c,r,ex in zones: cnt[np.linalg.norm(V-np.array(c),axis=1)<r]+=ex
    for it in range(cnt.max()):
        acc=np.zeros_like(W); np.add.at(acc,I,W[J]); acc/=deg[:,None]
        act=(it<cnt)[:,None]; W=np.where(act,.5*W+.5*acc,W); W[forbid]=0
    idx=np.argsort(-W,axis=1)[:,:maxinf]; out=np.zeros_like(W); r=np.arange(n)[:,None]; out[r,idx]=W[r,idx]
    out/=np.maximum(out.sum(1,keepdims=True),1e-9); out[out<.01]=0; out/=np.maximum(out.sum(1,keepdims=True),1e-9)
    return names,out
for o in bpy.data.objects: o.select_set(False)
mesh.parent=arm; mesh.parent_type='OBJECT'; mesh.matrix_parent_inverse=arm.matrix_world.inverted()
mod=mesh.modifiers.new('Armature','ARMATURE'); mod.object=arm
names,W=skin_weights(mesh,arm,zones=[((0,rig_def.CY,-0.15),0.22,70),((0.17,0.02,0.40),0.13,25),((-0.17,0.02,0.40),0.13,25),((0,CYN:=rig_def.CY,0.45),0.10,20)])
for nm in names: mesh.vertex_groups.new(name=nm)
for j,nm in enumerate(names):
    g=mesh.vertex_groups[nm]
    for vi in np.nonzero(W[:,j])[0]: g.add([int(vi)],float(W[vi,j]),'REPLACE')
print('GROUPS',len(mesh.vertex_groups),'infl/vertex max',int((W>0).sum(1).max()))
bpy.ops.wm.save_as_mainfile(filepath=OUT)
