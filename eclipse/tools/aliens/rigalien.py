# Uso: python rigalien.py -- <entrada.glb> <salida.glb> <nombre> [ratio_decimado]
# Malla estática (humanoide en pose T/A, +Z = frente, altura -1..1) -> decimado -> armadura con huesos por hitos -> pesos de piel por distancia a segmentos -> GLB con skin (sin animaciones: se animan por código en alien.js).
import bpy,bmesh,numpy as np,sys,os
from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; SRC,DST,NAME=a[0],a[1],a[2]; RATIO=float(a[3]) if len(a)>3 else .5
def v3(p): return (p[0],-p[2],p[1])   # glTF -> Blender
# ---------- hitos por modelo (x,y) en espacio glTF (el lado + es el «L» del personaje); z se ajusta a la malla ----------
def humanoid(P):  # P: dict de hitos -> lista de (nombre,padre,cabeza,cola,radio,lado)
    B=[]; add=lambda n,p,h,t,r,s=0: B.append((n,p,h,t,r,s))
    add('hips',None,P['pel'],P['sp1'],P['rt']); add('spine',  'hips',P['sp1'],P['chest'],P['rt']); add('chest','spine',P['chest'],P['neck'],P['rt'])
    add('neck','chest',P['neck'],P['head'],P['rn']); add('head','neck',P['head'],P['top'],P['rh'])
    for s,sn in ((1,'L'),(-1,'R')):
        m=lambda q:(q[0]*s,q[1])
        add('up_'+sn,'chest',m(P['sho']),m(P['elb']),P['ra'],s); add('fo_'+sn,'up_'+sn,m(P['elb']),m(P['wri']),P['ra']*.9,s); add('hand_'+sn,'fo_'+sn,m(P['wri']),m(P['tip']),P['ra']*.7,s)
        add('thigh_'+sn,'hips',m(P['hip']),m(P['knee']),P['rl'],s); add('shin_'+sn,'thigh_'+sn,m(P['knee']),m(P['ank']),P['rl']*.8,s); add('foot_'+sn,'shin_'+sn,m(P['ank']),m(P['toe']),P['rl']*.5,s)
    return B
def chain(B,pref,parent,pts,r,s=0):
    for i in range(len(pts)-1): B.append((f'{pref}{i+1}',parent if i==0 else f'{pref}{i}',pts[i],pts[i+1],r,s))
M={
'creature':dict(P=dict(pel=(0,-.05),sp1=(0,.12),chest=(0,.38),neck=(0,.6),head=(0,.76),top=(0,1.0),sho=(.42,.55),elb=(.57,.2),wri=(.62,-.05),tip=(.66,-.3),hip=(.16,-.1),knee=(.2,-.5),ank=(.23,-.85),toe=(.25,-.97),rt=.28,rn=.12,rh=.2,ra=.14,rl=.15)),
'humanoid':dict(P=dict(pel=(0,0),sp1=(0,.2),chest=(0,.42),neck=(0,.62),head=(0,.82),top=(0,1.0),sho=(.27,.55),elb=(.5,.27),wri=(.6,.05),tip=(.66,-.2),hip=(.12,-.05),knee=(.2,-.48),ank=(.25,-.88),toe=(.27,-.97),rt=.18,rn=.07,rh=.13,ra=.07,rl=.09),
   tail=[(0,.08,-.05),(-.02,0,-.2),(-.06,-.25,-.18),(-.12,-.38,-.31),(-.2,-.31,-.44),(-.26,-.1,-.47),(-.28,.08,-.39)]),
'winged':dict(P=dict(pel=(0,0),sp1=(0,.2),chest=(0,.42),neck=(0,.62),head=(0,.8),top=(0,1.0),sho=(.2,.55),elb=(.55,.5),wri=(.8,.45),tip=(.97,.4),hip=(.1,-.05),knee=(.13,-.45),ank=(.15,-.85),toe=(.15,-.97),rt=.14,rn=.06,rh=.12,ra=.06,rl=.08),
   wings=[[(.1,.45),(.28,.25),(.45,-.05),(.6,-.4),(.65,-.7)],[(.3,.5),(.6,.3),(.85,.12),(.95,-.07)],[(.4,.15),(.55,-.2),(.56,-.5),(.5,-.65)]],wr=[.13,.05,.05]),
'deity':dict(P=dict(pel=(0,-.05),sp1=(0,.15),chest=(0,.35),neck=(0,.55),head=(0,.72),top=(0,1.0),sho=(.22,.47),elb=(.5,.43),wri=(.75,.42),tip=(.97,.42),hip=(.1,-.08),knee=(.14,-.5),ank=(.16,-.88),toe=(.17,-.97),rt=.18,rn=.07,rh=.13,ra=.07,rl=.09),
   capes=[[(0,.4),(0,0),(0,-.3),(0,-.6)],[(.2,.42),(.35,.1),(.45,-.25),(.5,-.6)],[(.3,.4),(.6,.2),(.8,-.1),(.85,-.45)],[(.12,.4),(.22,0),(.25,-.4),(.28,-.6)]],cr=[.1,.1,.08,.08]),
'entity':dict(P=dict(pel=(0,-.05),sp1=(0,.15),chest=(0,.36),neck=(0,.55),head=(0,.7),top=(0,1.0),sho=(.28,.47),elb=(.6,.43),wri=(.85,.4),tip=(1.0,.4),hip=(.11,-.08),knee=(.2,-.5),ank=(.25,-.85),toe=(.26,-.95),rt=.2,rn=.09,rh=.14,ra=.09,rl=.11),
   capes=[[(0,.42),(0,.1),(0,-.3),(0,-.65)],[(.33,.42),(.38,0),(.45,-.4),(.55,-.68)]],cr=[.12,.1]),
}
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC)
ob=[o for o in bpy.data.objects if o.type=='MESH'][0]; ob.parent=None; bpy.context.view_layer.objects.active=ob; ob.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
if RATIO<1:
    m=ob.modifiers.new('d','DECIMATE'); m.ratio=RATIO; m.use_collapse_triangulate=True; bpy.ops.object.modifier_apply(modifier='d')
bm=bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(ob.data); bm.free()  # vértices sueltos tras decimar
me=ob.data; n=len(me.vertices); co=np.empty(n*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); G=np.stack([co[:,0],co[:,2],-co[:,1]],1)  # a espacio glTF
print(NAME,'tris',len(me.polygons),'verts',n)
D=M[NAME]; B=humanoid(D['P'])
if 'tail' in D: chain(B,'tail','hips',D['tail'],.07)
for s,sn in ((1,'L'),(-1,'R')):
    for k,ch in enumerate(D.get('wings',[])): chain(B,f'wing{k}{sn}','chest',[(p[0]*s,p[1]) for p in ch],D['wr'][k],s)
for k,ch in enumerate(D.get('capes',[])):
    for s,sn in ((1,'L'),(-1,'R')) if k else ((0,'C'),): chain(B,f'cape{k}{sn}','chest',[(p[0]*s,p[1]) for p in ch],D['cr'][k],s)
# z de cada punto 2D = mediana de la malla cercana en XY
def zof(p):
    d=(np.abs(G[:,0]-p[0])<.06)&(np.abs(G[:,1]-p[1])<.05); return float(np.median(G[d,2])) if d.sum()>5 else 0.
def P3(p): return np.array([p[0],p[1],p[2] if len(p)>2 else zof(p)])
bones=[]; 
for (nm,par,h,t,r,s) in B:
    bones.append(dict(n=nm,p=par,h=P3(h),t=P3(t),r=r,s=s))
# la cola/capas usan coordenadas 3D completas; el resto: z snap y la columna centrada en el cuerpo
byn={b['n']:b for b in bones}
for b in bones:
    if b['n'] in('hips','spine','chest','neck','head'): b['h'][2]=zof(b['h'][:2]) if b['n']!='head' else b['h'][2]; 
for b in bones:  # cada cola = la cabeza de un hueso es la cola del anterior
    if b['p'] and b['n'][-1].isdigit() and b['p'][:-1]==b['n'][:-1]: b['h']=byn[b['p']]['t'].copy()
for b in bones:
    if not b['n'] in('hips','spine','chest','neck','head') and not b['n'].startswith('tail'): pass
for b in bones:
    if b['p'] in byn and b['n'] in('spine','chest','neck','head'): b['h']=byn[b['p']]['t'].copy()
for b in bones:
    if b['n']=='head': b['t'][2]=b['h'][2]+.02
for b in bones: print(b['n'],b['h'].round(2),b['t'].round(2))
# ---------- pesos ----------
nb=len(bones); Dm=np.zeros((n,nb))
for i,b in enumerate(bones):
    ab=b['t']-b['h']; L2=max(1e-6,ab@ab); t=np.clip(((G-b['h'])@ab)/L2,0,1); d=np.linalg.norm(G-(b['h']+t[:,None]*ab),axis=1)
    w=1/((d/b['r'])**3+.02)
    if b['s']: w=w*np.clip((G[:,0]*b['s']+.04)/.08,0,1)   # lado
    if b['n'].startswith('tail'): w=w*np.clip((-G[:,2]+.02)/.1,0,1)
    Dm[:,i]=w
idx=np.argsort(-Dm,1)[:,:4]; W=np.take_along_axis(Dm,idx,1); W=W/np.maximum(W.sum(1,keepdims=True),1e-9)
# ---------- armadura ----------
arm=bpy.data.armatures.new('Arm'); ao=bpy.data.objects.new('Armature',arm); bpy.context.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
eb={}
for b in bones:
    e=arm.edit_bones.new(b['n']); e.head=Vector(v3(b['h'])); e.tail=Vector(v3(b['t'])); 
    if (e.tail-e.head).length<.02: e.tail=e.head+Vector((0,0,.03))
    eb[b['n']]=e
for b in bones:
    if b['p']: eb[b['n']].parent=eb[b['p']]; 
bpy.ops.object.mode_set(mode='OBJECT')
for i,b in enumerate(bones): ob.vertex_groups.new(name=b['n'])
for v in range(n):
    for k in range(4):
        if W[v,k]>1e-4: ob.vertex_groups[int(idx[v,k])].add([v],float(W[v,k]),'REPLACE')
ob.parent=ao; mod=ob.modifiers.new('Armature','ARMATURE'); mod.object=ao
bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); ao.select_set(True)
os.makedirs(os.path.dirname(DST),exist_ok=True)
bpy.ops.export_scene.gltf(filepath=DST,export_format='GLB',use_selection=True,export_skins=True,export_animations=False,export_image_format='JPEG',export_jpeg_quality=88,export_yup=True)
print('OK',DST)
