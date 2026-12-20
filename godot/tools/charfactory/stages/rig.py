# Etapa RIG: malla preparada (.blend) + perfil -> armature humanoide + pesos automáticos geodésicos. uso: python rig.py -- in.blend profile.json out.blend
import bpy, sys, os, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rigdef
from mathutils import Vector
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
a=sys.argv[sys.argv.index('--')+1:]; SRC,PROF,OUT=a[:3]
P=json.load(open(PROF)); W_=P['weights']
bpy.ops.wm.open_mainfile(filepath=SRC)
mesh=[o for o in bpy.data.objects if o.type=='MESH'][0]; mesh.name='Body'
for o in bpy.data.objects: o.select_set(False)
bpy.context.view_layer.objects.active=mesh; mesh.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
ad=bpy.data.armatures.new('Armature'); arm=bpy.data.objects.new('Rig',ad); bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
eb={}
for n,p,h,t,d in rigdef.build(P):
    b=ad.edit_bones.new(n); b.head=Vector(h); b.tail=Vector(t); b.use_deform=d; eb[n]=b
    if p: b.parent=eb[p]
    if p and (eb[p].tail-b.head).length<1e-5: b.use_connect=True
    b.roll=0
bpy.ops.object.mode_set(mode='OBJECT')
def skin_weights(mesh,arm,iters,zones,maxinf=4):
    deform=[b for b in arm.data.bones if b.use_deform and not b.name.startswith('socket') and b.name!='root']; names=[b.name for b in deform]
    V=np.array([v.co[:] for v in mesh.data.vertices],dtype=np.float64); n=len(V)
    D=np.full((n,len(deform)),1e9)
    for j,b in enumerate(deform):
        h=np.array(b.head_local[:]); t=np.array(b.tail_local[:]); d=t-h; L=d@d
        u=np.clip(((V-h)@d)/L,0,1); D[:,j]=np.linalg.norm(V-(h+u[:,None]*d),axis=1)
    bx=W_['arm_band_x']; band=(np.abs(V[:,0])>bx)&(V[:,2]>W_['arm_band_zmin'])&(V[:,2]<W_['arm_band_zmax'])
    reg=np.zeros(n,int); reg[band]=np.sign(V[band,0]).astype(int)
    E0=np.array([e.vertices[:] for e in mesh.data.edges]); zc=0.40
    E0=E0[(reg[E0[:,0]]==reg[E0[:,1]])|((V[E0[:,0],2]>=zc)&(V[E0[:,1],2]>=zc))]
    ARMB=('clavicle','upperarm','forearm','hand','index','middle','ring','pinky','thumb')
    isarm=np.array([b.name.startswith(ARMB) for b in deform]); sideof=np.array([(1 if b.name.endswith('_L') else -1) for b in deform])
    forbid=np.zeros((n,len(deform)),bool)
    for j in range(len(deform)):
        if deform[j].name.startswith('clavicle'): continue
        if isarm[j]: forbid[:,j]=(reg!=sideof[j])&(V[:,2]<zc)
        else: forbid[:,j]=(reg!=0)
    el=np.linalg.norm(V[E0[:,0]]-V[E0[:,1]],axis=1)
    G=coo_matrix((np.r_[el,el],(np.r_[E0[:,0],E0[:,1]],np.r_[E0[:,1],E0[:,0]])),shape=(n,n)).tocsr()
    RAD=[('thumb',.022),('index',.02),('middle',.02),('ring',.02),('pinky',.018),('toes',.045),('foot',.075),('calf',.065),('thigh',.095),('pelvis',.17),('spine',.2),('neck',.065),('head',.2),('clavicle',.085),('upperarm',.085),('forearm',.07),('hand',.06)]
    rad=lambda nm: next(r for k,r in RAD if nm.startswith(k))
    GD=np.full((n,len(deform)),np.inf)
    for j,b in enumerate(deform):
        seeds=np.nonzero(D[:,j]<=rad(b.name))[0]
        if len(seeds)==0: seeds=np.array([D[:,j].argmin()])
        GD[:,j]=dijkstra(G,indices=seeds,min_only=True); GD[seeds,j]=D[seeds,j]*0.5
    GD[~np.isfinite(GD)]=1e9; GD[forbid]=1e12
    W=np.zeros_like(D); W[np.arange(n),(GD+0.5*D).argmin(1)]=1
    I=np.concatenate([E0[:,0],E0[:,1]]); J=np.concatenate([E0[:,1],E0[:,0]])
    deg=np.bincount(I,minlength=n).astype(np.float64); deg[deg==0]=1
    cnt=np.full(n,iters)
    for c,r,ex in zones: cnt[np.linalg.norm(V-np.array(c),axis=1)<r]+=ex
    for it in range(cnt.max()):
        acc=np.zeros_like(W); np.add.at(acc,I,W[J]); acc/=deg[:,None]
        W=np.where((it<cnt)[:,None],.5*W+.5*acc,W); W[forbid]=0
    idx=np.argsort(-W,axis=1)[:,:maxinf]; out=np.zeros_like(W); r=np.arange(n)[:,None]; out[r,idx]=W[r,idx]
    out/=np.maximum(out.sum(1,keepdims=True),1e-9); out[out<.01]=0; out/=np.maximum(out.sum(1,keepdims=True),1e-9)
    return names,out
for o in bpy.data.objects: o.select_set(False)
mesh.parent=arm; mesh.parent_type='OBJECT'; mesh.matrix_parent_inverse=arm.matrix_world.inverted()
mod=mesh.modifiers.new('Armature','ARMATURE'); mod.object=arm
names,W=skin_weights(mesh,arm,W_['iterations'],W_['zones'])
for nm in names: mesh.vertex_groups.new(name=nm)
for j,nm in enumerate(names):
    g=mesh.vertex_groups[nm]
    for vi in np.nonzero(W[:,j])[0]: g.add([int(vi)],float(W[vi,j]),'REPLACE')
for b in arm.data.bones:
    if b.name.startswith(('socket','root')): b.use_deform=True
print('RIG bones',len(arm.data.bones),'groups',len(mesh.vertex_groups),'max infl',int((W>0).sum(1).max()))
bpy.ops.wm.save_as_mainfile(filepath=OUT)
