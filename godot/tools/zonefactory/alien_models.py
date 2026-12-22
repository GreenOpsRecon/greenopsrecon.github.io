# Modelos PROPIOS de la Zona 01 (corrupción alienígena), generados con bpy/bmesh: agujas de colmena, huevos, zarcillos, nodos, montículos,
# hongos, cápsula estrellada, barricadas, antena y boca del nido. Los usa render_props.py (trabajos {"proc": <tipo>}).
import math
import bpy, bmesh
from mathutils import Vector, Matrix
CH=(.16,.08,.22); CH2=(.30,.14,.36); FLESH=(.55,.25,.52); GLOW=(1.0,.30,.85); TOX=(.55,1.0,.25); BONE=(.82,.74,.70); METAL=(.62,.66,.72); ORANGE=(.95,.45,.12); DARK=(.05,.03,.08)
def _mat(name,rgb):
    m=bpy.data.materials.new(name); m.diffuse_color=(*rgb,1); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*rgb,1); return m
def _obj(bm,rgb,name='a'):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o)
    o.data.materials.append(_mat(name,rgb))
    for p in o.data.polygons: p.use_smooth=True
    return o
def tube(pts,radii,rgb,sides=8,rnd=None,jit=0.0,cap=True):
    """tubo por una polilínea 3D con radio por punto (zarcillos, agujas, venas)"""
    bm=bmesh.new(); rings=[]; n=len(pts)
    for i,p in enumerate(pts):
        p=Vector(p); t=(Vector(pts[min(i+1,n-1)])-Vector(pts[max(i-1,0)])).normalized()
        a=t.cross(Vector((0,0,1)) if abs(t.z)<.95 else Vector((1,0,0))).normalized(); b=t.cross(a)
        ring=[]
        for k in range(sides):
            ang=2*math.pi*k/sides; r=radii[i]*(1+(rnd.uniform(-jit,jit) if rnd else 0))
            ring.append(bm.verts.new(p+(a*math.cos(ang)+b*math.sin(ang))*r))
        rings.append(ring)
    for i in range(n-1):
        for k in range(sides): bm.faces.new((rings[i][k],rings[i][(k+1)%sides],rings[i+1][(k+1)%sides],rings[i+1][k]))
    if cap:
        tip=bm.verts.new(Vector(pts[-1])+(Vector(pts[-1])-Vector(pts[-2])).normalized()*radii[-1]*1.5)
        for k in range(sides): bm.faces.new((rings[-1][k],rings[-1][(k+1)%sides],tip))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return _obj(bm,rgb,'t')
def blob(c,r,rgb,rnd,sq=(1,1,1),noise=.18,sub=3):
    """esfera deformada (huevos, montículos, corazones)"""
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1.0)
    ph=[rnd.uniform(0,6.3) for _ in range(6)]
    for v in bm.verts:
        d=v.co.normalized(); k=1+noise*(math.sin(d.x*3.1+ph[0])*math.cos(d.y*2.7+ph[1])+.5*math.sin(d.z*5.3+ph[2]+d.x*4))
        v.co=Vector((d.x*r*sq[0]*k+c[0],d.y*r*sq[1]*k+c[1],d.z*r*sq[2]*k+c[2]))
    return _obj(bm,rgb,'b')
def curve(p0,h,bend,rnd,n=9,wob=.25):
    a=rnd.uniform(0,6.28); dx,dy=math.cos(a),math.sin(a); out=[]
    for i in range(n):
        t=i/(n-1); out.append((p0[0]+dx*bend*t*t+math.sin(t*5+a)*wob*t,p0[1]+dy*bend*t*t+math.cos(t*4+a)*wob*t,p0[2]+h*t))
    return out
def build(k,j,rnd):
    s=j.get('sz',1.0); out=[]
    if k=='spire':   # aguja de colmena: quitina oscura curvada con anillos luminosos
        h=rnd.uniform(4.5,6.5)*s; p=curve((0,0,0),h,rnd.uniform(.6,1.4)*s,rnd,12,.15)
        out.append(tube(p,[(.75-.68*(i/11)**.8)*s for i in range(12)],CH,10,rnd,.12))
        for i in (3,5,7):
            q=p[i]; r=(.75-.68*(i/11)**.8)*s*1.12
            out.append(tube([(q[0],q[1],q[2]-.06*s),(q[0],q[1],q[2]+.06*s)],[r,r],GLOW,10,cap=False))
        for _ in range(3):   # espinas laterales
            i=rnd.randint(2,8); q=Vector(p[i]); a=rnd.uniform(0,6.28); d=Vector((math.cos(a),math.sin(a),.6)).normalized()
            out.append(tube([q,q+d*1.1*s],[.16*s,.03*s],CH2,6))
        out.append(blob((0,0,0),1.2*s,CH2,rnd,(1,1,.35),.25))
    elif k=='pods':  # nidada de huevos con ápice luminoso
        out.append(blob((0,0,0),1.1*s,CH2,rnd,(1,1,.3),.3))
        for i in range(j.get('n',5)):
            a=rnd.uniform(0,6.28); d=rnd.uniform(0,.7)*s; r=rnd.uniform(.28,.42)*s; c=(math.cos(a)*d,math.sin(a)*d,r*1.3)
            out.append(blob(c,r,FLESH,rnd,(1,1,1.45),.08,2)); out.append(blob((c[0],c[1],c[2]+r*1.2),r*.35,TOX,rnd,(1,1,.7),.05,2))
    elif k=='tendril':   # zarcillos que brotan del suelo y se enroscan
        out.append(blob((0,0,0),1.0*s,CH,rnd,(1,1,.3),.3))
        for i in range(j.get('n',4)):
            a=rnd.uniform(0,6.28); d=rnd.uniform(0,.5)*s; h=rnd.uniform(1.8,3.2)*s
            p=curve((math.cos(a)*d,math.sin(a)*d,0),h,rnd.uniform(.5,1.2)*s,rnd,10,.4)
            out.append(tube(p,[(.24-.2*(t/9))*s for t in range(10)],FLESH if i%2 else CH2,7,rnd,.1))
    elif k=='node':  # nodo de la colmena: corazón luminoso abrazado por venas
        out.append(blob((0,0,0),1.6*s,CH,rnd,(1,1,.3),.3))
        out.append(blob((0,0,1.3*s),.85*s,GLOW,rnd,(1,1,1.2),.1))
        for i in range(6):
            a=2*math.pi*i/6+rnd.uniform(-.2,.2); pts=[]
            for t in range(9):
                u=t/8; ang=a+u*.9; r=(1.4-0.5*math.sin(u*math.pi))*s; pts.append((math.cos(ang)*r*(1-u*.3),math.sin(ang)*r*(1-u*.3),(.1+2.4*u)*s))
            out.append(tube(pts,[(.2-.12*(t/8))*s for t in range(9)],CH2,7,rnd,.1))
    elif k=='mound':  # montículo de corrupción con pústulas
        out.append(blob((0,0,0),2.0*s,CH2,rnd,(1.1,1,.32),.32))
        for _ in range(5):
            a=rnd.uniform(0,6.28); d=rnd.uniform(.3,1.4)*s; out.append(blob((math.cos(a)*d,math.sin(a)*d,.45*s*(1-d/2.4/s)+.1),rnd.uniform(.15,.3)*s,TOX if rnd.random()<.5 else GLOW,rnd,(1,1,.8),.05,2))
    elif k=='fungus':  # hongos alienígenas de sombrero luminoso
        for i in range(j.get('n',3)):
            a=rnd.uniform(0,6.28); d=rnd.uniform(0,.5)*s; h=rnd.uniform(.6,1.6)*s; x,y=math.cos(a)*d,math.sin(a)*d
            out.append(tube(curve((x,y,0),h,.2*s,rnd,5,.1),[.09*s]*5,BONE,6,cap=False)); q=curve((x,y,0),h,.2*s,rnd,5,.1)[-1]
            out.append(blob(q,rnd.uniform(.3,.5)*s,TOX if i%2==0 else (.35,.95,.95),rnd,(1,1,.4),.1,2))
    elif k=='crashpod':  # cápsula de escape humana estrellada (blanca con franja naranja)
        R=Matrix.Rotation(math.radians(24),4,'Y')@Matrix.Rotation(math.radians(rnd.uniform(0,360)),4,'Z')
        bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.9*s,depth=3.0*s,location=(0,0,0)); c=bpy.context.object; c.matrix_world=Matrix.Translation((0,0,.55*s))@R@Matrix.Rotation(math.pi/2,4,'X'); c.data.materials.append(_mat('w',METAL)); out.append(c)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.9*s,location=(0,0,0)); e=bpy.context.object; e.matrix_world=Matrix.Translation((0,0,.55*s))@R@Matrix.Translation((0,1.5*s,0)); e.data.materials.append(_mat('w2',METAL)); out.append(e)
        bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.93*s,depth=.35*s); b=bpy.context.object; b.matrix_world=Matrix.Translation((0,0,.55*s))@R@Matrix.Rotation(math.pi/2,4,'X'); b.data.materials.append(_mat('o',ORANGE)); out.append(b)
        out.append(blob((0,-.6*s,0),1.6*s,CH2,rnd,(1.2,1,.25),.3))   # cráter con corrupción
        for _ in range(3):
            p=curve(((rnd.uniform(-1,1))*s,rnd.uniform(-1,1)*s,0),1.6*s,.6*s,rnd,7,.3); out.append(tube(p,[(.16-.12*t/6)*s for t in range(7)],FLESH,6))
    elif k=='barricade':  # barricada del puesto humano: cajas y sacos
        for i in range(j.get('n',3)):
            x=(i-(j.get('n',3)-1)/2)*1.05*s
            bpy.ops.mesh.primitive_cube_add(size=1,location=(x,0,.45*s)); c=bpy.context.object; c.scale=(.95*s,.8*s,.9*s); c.rotation_euler=(0,0,rnd.uniform(-.15,.15)); c.data.materials.append(_mat('c',(.42,.45,.5) if i%2 else (.55,.42,.28))); out.append(c)
            bpy.ops.mesh.primitive_cube_add(size=1,location=(x,0,.91*s)); st=bpy.context.object; st.scale=(.96*s,.82*s,.08*s); st.data.materials.append(_mat('s',ORANGE)); out.append(st)
        p=curve((-.8*s,.6*s,0),1.0*s,.8*s,rnd,6,.2); out.append(tube(p,[.12*s]*6,CH2,6))
    elif k=='antenna':  # mástil de comunicaciones con plato
        out.append(tube([(0,0,0),(0,0,5.0*s)],[.12*s,.08*s],METAL,8,cap=False))
        for z in (1.5,3.0,4.3): out.append(tube([(-.5*s,0,z*s),(.5*s,0,z*s)],[.05*s,.05*s],METAL,6,cap=False))
        bpy.ops.mesh.primitive_cone_add(vertices=16,radius1=.9*s,radius2=.15*s,depth=.4*s,location=(.3*s,0,4.6*s),rotation=(0,math.radians(-60),0)); d=bpy.context.object; d.data.materials.append(_mat('d',(.8,.82,.86))); out.append(d)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=.14*s,location=(0,0,5.1*s)); l=bpy.context.object; l.data.materials.append(_mat('l',(1,.3,.2))); out.append(l)
        bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,.25*s)); bb=bpy.context.object; bb.scale=(1.0*s,1.0*s,.5*s); bb.data.materials.append(_mat('bb',(.4,.42,.46))); out.append(bb)
        for _ in range(2): out.append(tube(curve((rnd.uniform(-.5,.5)*s,rnd.uniform(-.5,.5)*s,0),2.4*s,.3*s,rnd,7,.25),[(.13-.1*t/6)*s for t in range(7)],FLESH,6))
    elif k=='hivegate':  # boca del nido: arco orgánico enorme con interior oscuro
        W=3.2*s
        pts=[(math.cos(math.pi*t/11)*W,0,math.sin(math.pi*t/11)*W*1.25+.2) for t in range(12)]
        out.append(tube(pts,[(1.0-.25*math.sin(math.pi*t/11))*s for t in range(12)],CH,10,rnd,.15,cap=False))
        for i in range(7):   # costillas
            u=(i+.5)/7; ang=math.pi*u; c=Vector((math.cos(ang)*W,0,math.sin(ang)*W*1.25+.2)); d=Vector((math.cos(ang),0,math.sin(ang)))
            out.append(tube([c,c+d*1.4*s+Vector((0,-.6*s,0))],[.35*s,.06*s],CH2,7))
        bpy.ops.mesh.primitive_cube_add(size=1,location=(0,.4*s,W*.55)); dk=bpy.context.object; dk.scale=(W*1.7,.3*s,W*1.1); dk.data.materials.append(_mat('dk',DARK)); out.append(dk)
        out.append(blob((0,1.4*s,0),W*1.3,CH,rnd,(1.2,.7,.35),.3))
        for x in (-W*.9,W*.9): out.append(blob((x,-.8*s,.3*s),.45*s,GLOW,rnd,(1,1,1.3),.08,2))
    return out
