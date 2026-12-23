# Decorados PROPIOS de los planetas 3-6 (modelos bpy originales) -> sprites isométricos sin pixelar (los empaqueta tools/zonefactory/planet_pack.py).
# 3 = Sahir (dunas y cañones), 4 = Nivara (luna helada), 5 = Pyraxis (mundo forja volcánico), 6 = Aetheris (islas flotantes).
# uso: python3 planets.py ZONA OUTDIR [--only a,b] [--part i/n]
import json
from kit import *
from kit import _new
R=random.Random
def MT(cols,scale=1.2,bump=.5,strata=0,top=None,tk=.55,crack=None,cs=1.4,cw=.05,rough=.92,metal=0):
    """material de roca/madera: ruido entre 2-3 colores + estratos horizontales + capa superior (nieve, musgo, arena) + grietas luminosas"""
    key=('mt',tuple(cols),scale,bump,strata,top,tk,crack,cs,cw)
    if key in _MT: return _MT[key]
    m=bpy.data.materials.new('mt'); m.use_nodes=True; t=m.node_tree; N=t.nodes; L=t.links; b=N['Principled BSDF']; b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    tc=N.new('ShaderNodeTexCoord'); n=N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=scale; n.inputs['Detail'].default_value=6; n.inputs['Roughness'].default_value=.62; L.new(tc.outputs['Object'],n.inputs['Vector']); src=n.outputs['Fac']
    if strata:
        sx=N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'],sx.inputs[0]); a=N.new('ShaderNodeMath'); a.operation='MULTIPLY_ADD'; L.new(sx.outputs['Z'],a.inputs[0]); a.inputs[1].default_value=strata
        k=N.new('ShaderNodeMath'); k.operation='MULTIPLY'; L.new(src,k.inputs[0]); k.inputs[1].default_value=2.2; L.new(k.outputs[0],a.inputs[2]); s=N.new('ShaderNodeMath'); s.operation='SINE'; L.new(a.outputs[0],s.inputs[0])
        q=N.new('ShaderNodeMath'); q.operation='MULTIPLY_ADD'; L.new(s.outputs[0],q.inputs[0]); q.inputs[1].default_value=.17; q.inputs[2].default_value=0; w=N.new('ShaderNodeMath'); w.operation='ADD'; L.new(q.outputs[0],w.inputs[0]); L.new(src,w.inputs[1]); src=w.outputs[0]
    r=N.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; p=[.34,.66] if len(cols)==2 else [.30,.50,.68]
    while len(e)<len(cols): e.new(.5)
    for i,c in enumerate(cols): e[i].position=p[i]; e[i].color=(*lin(c),1)
    L.new(src,r.inputs[0]); col=r.outputs[0]
    if top:
        g=N.new('ShaderNodeNewGeometry'); sz=N.new('ShaderNodeSeparateXYZ'); L.new(g.outputs['Normal'],sz.inputs[0]); a=N.new('ShaderNodeMath'); a.operation='MULTIPLY_ADD'; L.new(n.outputs['Fac'],a.inputs[0]); a.inputs[1].default_value=.7; a.inputs[2].default_value=-.35; b2=N.new('ShaderNodeMath'); b2.operation='ADD'; L.new(sz.outputs['Z'],b2.inputs[0]); L.new(a.outputs[0],b2.inputs[1])
        mr=N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value=tk-.06; mr.inputs['From Max'].default_value=tk+.06; L.new(b2.outputs[0],mr.inputs['Value']); mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; L.new(mr.outputs[0],mx.inputs[0]); L.new(col,mx.inputs[6]); mx.inputs[7].default_value=(*lin(top),1); col=mx.outputs[2]
    L.new(col,b.inputs['Base Color'])
    if crack:
        v=N.new('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=cs; ad=N.new('ShaderNodeVectorMath'); ad.operation='MULTIPLY_ADD'; L.new(n.outputs['Color'],ad.inputs[0]); ad.inputs[1].default_value=(.5,.5,.5); L.new(tc.outputs['Object'],ad.inputs[2]); L.new(ad.outputs[0],v.inputs['Vector'])
        c2=N.new('ShaderNodeMapRange'); c2.inputs['From Min'].default_value=cw; c2.inputs['From Max'].default_value=cw*.3; L.new(v.outputs[0],c2.inputs['Value']); b.inputs['Emission Color'].default_value=(*lin(crack),1); ms=N.new('ShaderNodeMapRange'); ms.inputs['From Min'].default_value=.47; ms.inputs['From Max'].default_value=.56; L.new(n.outputs['Fac'],ms.inputs['Value']); mu=N.new('ShaderNodeMath'); mu.operation='MULTIPLY'; L.new(c2.outputs[0],mu.inputs[0]); L.new(ms.outputs[0],mu.inputs[1]); L.new(mu.outputs[0],b.inputs['Emission Strength'])
    if bump:
        n2=N.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=scale*3.2; n2.inputs['Detail'].default_value=4; L.new(tc.outputs['Object'],n2.inputs['Vector']); bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.16; L.new(n2.outputs['Fac'],bp.inputs['Height']); L.new(bp.outputs[0],b.inputs['Normal'])
    _MT[key]=m; return m
_MT={}
def form(prof,mat,seed,sq=(1,1),n=30,jag=.16,lob=3,c=(0,0),top=True,smooth=False,tw=0,lean=(0,0)):
    """sólido de revolución irregular: perfil [(z,radio)], ruido angular (mesas, picos, conos, troncos)"""
    r=R(seed); ph=[r.uniform(0,6.3) for _ in range(5)]; bm=bmesh.new(); rings=[]
    for i,(z,q) in enumerate(prof):
        ring=[]
        for k in range(n):
            a=2*pi*k/n+tw*z; w=1+jag*(.6*sin(lob*a+ph[0])+.45*sin((lob*2+1)*a+ph[1])+.35*sin((lob*4+1)*a+ph[2]+z*.8)+.22*r.uniform(-1,1)); ring.append(bm.verts.new((c[0]+q*w*cos(a)*sq[0]+lean[0]*z,c[1]+q*w*sin(a)*sq[1]+lean[1]*z,z+r.uniform(-.05,.05)*(0 if i==0 else 1))))
        rings.append(ring)
    for a,b in zip(rings[:-1],rings[1:]):
        for k in range(n): bm.faces.new((a[k],a[(k+1)%n],b[(k+1)%n],b[k]))
    if top: bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return _new(bm,mat,smooth)
def mesaprof(h,w,tiers,r):
    z=0; q=w; o=[]
    for t in range(tiers): o+=[(z,q),(z+h/tiers*.82,q*.92)]; z+=h/tiers; q*=r; o.append((z-.02,q*1.04))
    return o+[(z,q*.98)]
def crag(w,h,mat,seed,n=5):
    """macizo de bloques angulosos"""
    r=R(seed); sph((0,0,h*.22),w*.5,mat,(1,1,h*.55/w*1.6),3,.20,seed,smooth=False)
    for k in range(n): a=2*pi*k/n+r.uniform(-.4,.4); q=w*r.uniform(.18,.34); s=w*r.uniform(.15,.27); sph((q*cos(a),q*sin(a),h*r.uniform(.12,.50)),s,mat,(1,1,h/w*r.uniform(1.2,2.2)),2,.26,seed+k+1,smooth=False,rot=(0,0,a))
def leaf(b,d,L,w,mat,droop=.6,seg=6):
    """hoja/fronda: cinta con nervio que cae por su peso"""
    d=Vector(d).normalized(); s=d.cross(Vector((0,0,1))); s=s.normalized() if s.length>.05 else Vector((1,0,0)); bm=bmesh.new(); pr=None
    for i in range(seg+1):
        t=i/seg; p=Vector(b)+d*L*t+Vector((0,0,-droop*L*t*t)); q=w*(sin(pi*min(1,t*.92+.08))**.7)+.004; v=[bm.verts.new(p-s*q+Vector((0,0,q*.35))),bm.verts.new(p-Vector((0,0,.0))),bm.verts.new(p+s*q+Vector((0,0,q*.35)))]
        if pr: bm.faces.new((pr[0],pr[1],v[1],v[0])); bm.faces.new((pr[1],pr[2],v[2],v[1]))
        pr=v
    return _new(bm,mat)
def crvp(h,b,seed,n=8): r=R(seed); a=r.uniform(0,6.3); return [Vector((cos(a)*b*(t/(n-1))**1.8,sin(a)*b*(t/(n-1))**1.8,h*t/(n-1))) for t in range(n)]
def wallseg(ax,L,h,t,mat,cap,seed,broken=0,blocks=4,rows=4):
    """muro de sillares de 4 m a lo largo de X o Z; broken 0-1 = fracción que falta"""
    r=R(seed); bw=L/blocks; bh=h/rows
    for j in range(rows):
        for i in range(blocks+1):
            x=-L/2+(i-(.5 if j%2 else 0))*bw+bw/2; x0=max(-L/2,x-bw/2); x1=min(L/2,x+bw/2)
            if x1-x0<.15: continue
            if broken and j+.5>rows*(1-broken*(.62+.38*sin((x0+x1)*.62+seed*1.7))): continue   # perfil roto continuo: ningún sillar queda en el aire
            q=((x0+x1)/2,r.uniform(-.03,.03),bh*(j+.5)); s=(x1-x0-.03,t+r.uniform(-.04,.04),bh-.03); box(q if ax=='x' else (q[1],q[0],q[2]),s if ax=='x' else (s[1],s[0],s[2]),mat,(0,0,r.uniform(-.02,.02)),.05)
    if cap and not broken: box((0,0,h+.10),(L,t+.22,.2) if ax=='x' else (t+.22,L,.2),cap,bev=.05)
def bridge(ax,deck,rail,glow=None,rope=False,base=None,stone=False):
    """puente de 13,2 x 3,3 m (igual que el paso transitable): arco bajo el tablero, estribos de piedra en las dos orillas y losas de entrada a ras de suelo"""
    L=13.2; X=lambda u,v,z:(u,v,z) if ax=='x' else (v,u,z); r=R(7); base=base or rail; ze=lambda u:-.26-.62*(abs(u)/4.4)**2.2   # intradós del arco
    for k in range(22):   # arco (dovelas) sólo sobre el hueco; los extremos apoyan en tierra
        u=-4.4+8.8*(k+.5)/22; d=ze(u); box(X(u,0,d/2),X(8.8/22-.02,3.25+r.uniform(-.03,.03),-d),base,bev=.02)
    if stone:
        n=17
        for k in range(n):
            u=-L/2+L*(k+.5)/n; c=r.uniform(-.35,.35); a=-1.55; 
            for b in (c,1.55): box(X(u,(a+b)/2,.05),X(L/n-.035,b-a-.035,.14+r.uniform(-.015,.015)),deck,(0,0,r.uniform(-.008,.008)),.025); a=b
    else:
        n=30
        for k in range(n): u=-L/2+L*(k+.5)/n; box(X(u,0,.05),X(L/n-.04,3.1,.14),deck,(0,0,(-1)**k*.008),.025)
    for s in (-1,1):
        if stone:   # pretil de sillares
            for k in range(12): u=-L/2+.75+(L-1.5)*(k+.5)/12; box(X(u,s*1.62,.22),X((L-1.5)/12-.03,.28,.44+r.uniform(-.03,.03)),base,bev=.04)
            box(X(0,s*1.62,.49),X(L-1.4,.36,.10),rail,bev=.03)
        else:
            box(X(0,s*1.62,.09),X(L,.20,.26),rail,bev=.04)
            for k in range(1,5): u=-L/2+.4+(L-.8)*k/5; box(X(u,s*1.62,.38),X(.24,.25,.62),rail,bev=.04)
            for k in range(5): a=-L/2+.4+(L-.8)*k/5; b=a+(L-.8)/5; tube([X(a+(b-a)*t/5,s*1.62,.64-(.12*sin(pi*t/5) if rope else 0)) for t in range(6)],.045,rail,5)
        for e in (-1,1):   # pilares de los estribos, con lámpara
            u=e*(L/2-.4); box(X(u,s*1.70,.30),X(.72,.62,.62),base,bev=.06); box(X(u,s*1.70,.66),X(.84,.74,.12),rail,bev=.04)
            if glow: sph(X(u,s*1.70,.86),.16,glow,sub=2)
    for e in (-1,1):   # umbral y losas sueltas que lo unen al camino
        box(X(e*(L/2+.22),0,.03),X(.55,3.3,.08),base,bev=.03)
        for k in range(9): u=e*(L/2+.78+.46*(k//3)+r.uniform(-.04,.04)); v=(k%3-1)*1.05+r.uniform(-.1,.1); q=.56-.12*(k//3); box(X(u,v,.004*k),X(q*.62,q*r.uniform(1.0,1.35),.05),rail if stone else base,(0,0,r.uniform(-.2,.2)),.03)
def ringstone(z,R0,r,mat,glow=None): torus((0,0,z),R0,r,mat,(pi/2,0,pi/4),24,8); (torus((0,-.0,z),R0*.86,r*.25,glow,(pi/2,0,pi/4),24,6) if glow else 0)
def crystals(c,seed,n,sz,g=1.0,base=None):
    r=R(seed); (rock((0,0,.06),.85*sz,base,seed,(1,1,.35)) if base else 0)
    for k in range(n): a=r.uniform(0,6.3); d=r.uniform(.05,.6)*sz; shard((d*cos(a),d*sin(a),.05),r.uniform(.14,.28)*sz,r.uniform(.9,2.3)*sz,M(tuple(min(1,v*r.uniform(.85,1.15)) for v in c),g),(-.5*d*sin(a),.5*d*cos(a)),a)
def column(h,r0,mat,cap,gold=None,broken=None,seed=1,flut=True):
    box((0,0,.16),(r0*2.7,r0*2.7,.32),cap,bev=.05); H=h if not broken else h*broken; z=.32; k=0; q=R(seed)
    while z<H-.05: s=min(.75,H-z); cyl((q.uniform(-.02,.02),q.uniform(-.02,.02),z+s/2),r0*(1-.03*k),s-.03,mat,seg=12,bev=.03); z+=s; k+=1
    if gold: torus((0,0,.45),r0*1.04,.06,gold)
    if not broken: cyl((0,0,h+.10),r0*1.02,.24,cap,r0*1.4,12); box((0,0,h+.32),(r0*2.9,r0*2.9,.22),cap,bev=.05); (torus((0,0,h-.05),r0*1.02,.05,gold) if gold else 0)
    else: rock((r0*.1,0,H),r0*.75,mat,seed,(1,1,.4)); rock((r0*2,-r0*1.4,.15),r0*.5,mat,seed+1); rock((-r0*1.6,-r0*1.9,.12),r0*.35,mat,seed+2)
def arch(ax,w,h,t,mat,cap,gold=None):
    X=lambda u,v,z:(u,v,z) if ax=='x' else (v,u,z); hw=w/2-.55
    for s in (-1,1): 
        for k in range(4): box(X(s*hw,0,h*.62*(k+.5)/4),X(1.0,t,h*.62/4-.03),mat,bev=.06)
        box(X(s*hw,0,h*.62+.08),X(1.25,t+.25,.2),cap,bev=.05)
    bm=bmesh.new(); n=18; rg=[]   # rosca del arco: banda continua de sección rectangular
    for k in range(n+1):
        a=pi*k/n; rg.append([bm.verts.new(X(-(hw+e*.42)*cos(a),s*t/2,h*.64+.12+(hw*.80+e*.36)*sin(a))) for e,s in ((-1,-1),(1,-1),(1,1),(-1,1))])
    for a,b in zip(rg[:-1],rg[1:]): [bm.faces.new((a[q],a[(q+1)%4],b[(q+1)%4],b[q])) for q in range(4)]
    bm.faces.new(rg[0]); bm.faces.new(rg[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); _new(bm,mat); box(X(0,0,h*.64+.14+hw*.80),X(.75,t+.16,.95),cap,bev=.06)
    if gold: sph(X(0,-t*.0,h*.64+hw*.8+.45),.16,gold,sub=2)
def grassy(cols,seed,n,h,w=.05,sp=.45,emit=0,drop=.35):
    r=R(seed)
    for k in range(n): a=r.uniform(0,6.3); d=r.uniform(0,sp); leaf((d*cos(a),d*sin(a),0),(cos(a)*.45,sin(a)*.45,1),h*r.uniform(.6,1.1),w,M(cols[k%len(cols)],emit),drop,5)
def debris(mat,seed,n=7,s=.22,sp=.9):
    r=R(seed)
    for k in range(n): a=r.uniform(0,6.3); d=r.uniform(0,sp); q=s*r.uniform(.5,1.2); box((d*cos(a),d*sin(a),q*.4),(q*1.4,q,q*.8),mat,(r.uniform(-.3,.3),r.uniform(-.3,.3),r.uniform(0,3)),.04)
P={3:{},4:{},5:{},6:{}}
def add(z,id,cat,col,fn): P[z][id]=(cat,col,fn)
# ================================================= 3 · SAHIR: arenisca estratificada, cristal de ámbar, huesos colosales, pecios
SST=lambda:MT(((.62,.30,.19),(.80,.46,.27),(.93,.66,.41)),.55,.55,5.0,(.93,.74,.48),.80); SST2=lambda:MT(((.70,.42,.27),(.86,.62,.40),(.95,.78,.54)),.9,.45,0,(.94,.78,.52),.86); SCAP=lambda:MT(((.56,.30,.20),(.72,.44,.29)),1.2,.4); TEAL=lambda e=1.2:M((.20,.86,.82),e); BONE=lambda:MT(((.72,.62,.48),(.90,.83,.69),(.96,.92,.82)),1.6,.3); BRZ=lambda:M((.72,.50,.24),0,.6,.4)
for i,(w,h,t) in enumerate([(7,7.5,3),(9,6.0,2),(6,10,4)]): add(3,f'mount{i}','cliff',None,lambda w=w,h=h,t=t,i=i:(form(mesaprof(h,w,t,.80),SST(),20+i,(1,.92),40,.10,3),form([(0,w*1.25),(.5,w*1.16),(1.1,w*.9)],MT(((.80,.55,.33),(.92,.70,.44)),.4,.3),30+i,(1,.95),32,.08,2)))
for i,(w,h,t) in enumerate([(3.0,2.2,2),(3.8,4.0,2),(4.2,5.4,3)]): add(3,f'cliff{i}','cliff',None,lambda w=w,h=h,t=t,i=i:form(mesaprof(h,w,t,.86),SST(),40+i,(1,.85),30,.13,2))
for i,(w,h) in enumerate([(6.5,2.6),(7.5,4.2),(9,5.6)]): add(3,f'cliffm{i}','cliff',None,lambda w=w,h=h,i=i:[form(mesaprof(h*q,w*.26*q,2,.84),SST(),50+i*5+k,(1,.9),22,.12,3,(x*w,y*w)) for k,(x,y,q) in enumerate([(-.22,.05,.8),(.12,.16,1.0),(.20,-.18,.6),(-.05,-.2,.45)])])
for i,w in enumerate([2.4,3.2,1.7]): add(3,f'rock{i}','rock',(w*.36,),lambda w=w,i=i:crag(w,w*.55,SST2(),60+i,4))
for i,w in enumerate([4.2,3.2]): add(3,f'boulder{i}','rock',(w*.36,),lambda w=w,i=i:(form(mesaprof(w*.55,w*.42,2,.8),SST(),70+i,(1,.85),24,.16,3),rock((w*.4,-w*.3,.2),w*.14,SST2(),i)))
for i,w in enumerate([.5,.7,.4]): add(3,f'pebble{i}','small',None,lambda w=w,i=i:[rock((x*w,y*w,.06),w*q,SST2(),80+i+k,(1,1,.6)) for k,(x,y,q) in enumerate([(0,0,.42),(.7,.3,.25),(-.5,.5,.2)])])
def palm(h,seed,n=11):
    p=crvp(h,h*.18,seed); tk=MT(((.40,.26,.18),(.60,.42,.28)),2.5,.5,14); tube(p,[.26-.14*k/7 for k in range(8)],tk,8); t=p[-1]; r=R(seed)
    for k in range(n): a=2*pi*k/n+r.uniform(-.15,.15); leaf(t,(cos(a),sin(a),.55+.35*(k%3)),h*r.uniform(.36,.46),.30,M([(.32,.50,.30),(.44,.60,.32),(.24,.42,.32)][k%3]),.75,7)
    for k in range(4): a=k*1.6; sph(t+Vector((.2*cos(a),.2*sin(a),-.18)),.13,M((.95,.62,.20)),sub=2)
for i,h in enumerate([6.0,7.2,5.0]): add(3,f'tree_a{i}','tree',(.4,),lambda h=h,i=i:palm(h,90+i))
def cactus(h,seed,arms):
    g=MT(((.24,.42,.33),(.36,.56,.40)),3,.3); r=R(seed); f=lambda p,q:(tube(p,q,g,9),[tube([Vector(v)+Vector((q[0]*.95*cos(a),q[0]*.95*sin(a),0)) for v in p[:-1]],.03,M((.90,.86,.60)),4) for a in (-.9,0,.9,2.4)])
    f([(0,0,h*k/5) for k in range(6)],[.34,.36,.36,.34,.30,.12])
    for k in range(arms): a=k*2.3+seed; z=h*r.uniform(.3,.5); L=r.uniform(.6,.9); f([(.2*cos(a),.2*sin(a),z),(L*cos(a),L*sin(a),z+.08),(L*1.15*cos(a),L*1.15*sin(a),z+.5),(L*1.15*cos(a),L*1.15*sin(a),z+h*.33),(L*1.1*cos(a),L*1.1*sin(a),z+h*.40)],[.20,.22,.22,.20,.08])
    sph((0,0,h+.08),.2,M((1,.42,.52)),(1,1,.6),2)
for i,(h,a) in enumerate([(3.6,3),(2.8,2),(4.4,4)]): add(3,f'tree_b{i}','tree',(.45,),lambda h=h,a=a,i=i:cactus(h,3+i,a))
def acacia(h,seed):
    r=R(seed); tk=MT(((.30,.20,.16),(.48,.34,.25)),3,.5); p=crvp(h*.55,.5,seed,5); tube(p,[.26,.22,.2,.17,.15],tk,8)
    for k in range(5): a=2*pi*k/5; e=p[-1]+Vector((cos(a)*h*.34,sin(a)*h*.34,h*.33)); tube([p[-1],p[-1].lerp(e,.5)+Vector((0,0,.12)),e],[.12,.08,.04],tk,6); sph(e+Vector((0,0,.1)),h*.21,MT(((.50,.48,.22),(.68,.62,.30)),2.5,.8),(1.25,1.25,.30),3,.14,seed+k,smooth=False)
for i,h in enumerate([5.5,6.6]): add(3,f'tree_c{i}','tree',(.4,),lambda h=h,i=i:acacia(h,120+i))
def agave(s,seed): r=R(seed); [leaf((0,0,.05),(cos(a),sin(a),.6+.5*r.random()),s*r.uniform(.8,1.1),s*.12,M([(.40,.60,.50),(.52,.68,.52),(.34,.52,.48)][k%3]),.25,5) for k,a in enumerate([2*pi*q/13 for q in range(13)])]
for i,s in enumerate([1.0,1.3,.8]): add(3,f'bush{i}','bush',(.4,),lambda s=s,i=i:agave(s,i))
for i in range(4): add(3,f'tuft{i}','small',None,lambda i=i:grassy([(.80,.62,.30),(.90,.74,.42),(.66,.48,.24)],i,12+2*i,.7,.03,.3))
for i in range(2): add(3,f'flower{i}','small',None,lambda i=i:(grassy([(.44,.56,.32)],i,7,.4,.04,.25),[sph((.22*cos(k*2.1),.22*sin(k*2.1),.36),.07,M([(1,.45,.50),(1,.75,.25)][i]),(1,1,.6),2) for k in range(3)]))
def ribs(n,s,seed):
    for k in range(n):
        x=(k-(n-1)/2)*1.35*s; q=s*(1-.10*abs(k-(n-1)/2))
        for e in (-1,1): tube([(x,e*.25*q,-.1),(x+.05,e*1.7*q,.7*q),(x+.15,e*1.95*q,1.9*q),(x+.25,e*1.45*q,3.0*q),(x+.32,e*.55*q,3.55*q)],[.20*s,.24*s,.20*s,.14*s,.05*s],BONE(),8)
    [sph(((k-n/2)*.7*s,0,.12),.34*s,BONE(),(1,1.1,.8),2,.1,k,smooth=False) for k in range(n*2-1)]
add(3,'ribs0','ruin',(2.6,1.0),lambda:ribs(4,1.15,1)); add(3,'ribs1','ruin',(1.6,.9),lambda:ribs(3,.85,2))
def skull(s): 
    b=BONE(); d=M((.20,.12,.10)); sph((0,0,1.0*s),1.0*s,b,(1.15,1,.9),3,.05,3); sph((.95*s,-.95*s,.55*s),.62*s,b,(1.1,1.1,.7),3,.05,4)
    for e in (-1,1): c=Vector((.62*s,-.62*s,1.12*s))+Vector((.5*s*e*.8,.5*s*e*.8,0)); sph(c,.27*s,d,sub=2); tube([Vector((e*.5*s,e*.5*s,1.4*s)),Vector((e*1.3*s-.3*s,e*1.3*s+.3*s,2.0*s)),Vector((e*1.5*s+.2*s,e*1.5*s-.2*s,2.9*s))],[.25*s,.17*s,.03*s],b,8)
    for k in range(6): t=(k-2.5)*.22*s; cyl((1.30*s+t*.7,-1.30*s+t*.7,.24*s),.07*s,.42*s,b,.02,6)
add(3,'skull0','ruin',(1.6,),lambda:skull(1.25)); add(3,'skull1','prop',(.9,),lambda:skull(.7))
for i,(n,s,c) in enumerate([(6,1.0,(1,.66,.22)),(5,1.2,(.25,.90,.84)),(4,.7,(1,.72,.30)),(3,.55,(.30,.92,.86))]): add(3,f'crystal{i}','crystal',(.6*s,),lambda n=n,s=s,c=c,i=i:crystals(c,i,n,s,1.1,SST2()))
add(3,'col0','ruin',(.75,),lambda:column(4.8,.62,SST2(),SCAP(),TEAL(.8))); add(3,'col1','ruin',(.75,),lambda:column(6.0,.68,SST2(),SCAP(),BRZ(),seed=4))
for i,q in enumerate([.55,.75,.32]): add(3,f'colb{i}','ruin',(.75,),lambda q=q,i=i:column(5.0,.62,SST2(),SCAP(),None,q,i+7))
for ax in 'xz':
    add(3,f'wall_{ax}','ruin',('wall',ax),lambda ax=ax:wallseg(ax,4.0,2.8,.8,SST2(),SCAP(),2))
    for i,b in enumerate([.5,.7,.35]): add(3,f'wallb_{ax}{i}','ruin',('wall',ax),lambda ax=ax,b=b,i=i:wallseg(ax,4.0,3.0,.8,SST2(),None,5+i,b))
add(3,'arch0','ruin',('arch',),lambda:arch('x',5.6,4.6,1.1,SST2(),SCAP(),TEAL(2))); add(3,'arch1','ruin',('arch',),lambda:arch('z',5.6,4.6,1.1,SST2(),SCAP(),TEAL(2)))
def sobelisk(h,s): cyl((0,0,.25),s*1.4,.5,SCAP(),s*1.25,4,(0,0,0),.05); cyl((0,0,h/2+.4),s,h,SST2(),s*.55,4); cyl((0,0,h+.4+s*.4),s*.56,s*.8,BRZ(),.02,4); [box((.10+s*.40*(1-.45*z/h),-.10-s*.40*(1-.45*z/h),z+.6),(.10,.10,.34),TEAL(1.8),(0,0,pi/4),0) for z in [h*k/6 for k in range(1,6)]]
add(3,'obelisk0','ruin',(.8,),lambda:sobelisk(5.0,.7)); add(3,'obelisk1','ruin',(1.0,),lambda:sobelisk(7.6,.95))
def colossus():   # guardián sedente de arenisca, medio enterrado
    m=SST2(); c=SCAP(); g=BRZ(); box((0,0,.5),(2.6,2.6,1.0),c,(0,0,pi/4),.1); box((0,0,1.9),(1.5,1.2,2.0),m,(0,0,pi/4),.15); box((.45,-.45,1.25),(1.5,1.1,.7),m,(0,0,pi/4),.12)
    for e in (-1,1): o=Vector((.55*e,.55*e,0)); box(o+Vector((0,0,1.9)),(.5,.6,1.6),m,(0,0,pi/4),.1); box(o*.8+Vector((.75,-.75,.75)),(.55,.5,1.3),m,(0,0,pi/4),.08); box(o*.95+Vector((.35,-.35,1.55)),(.4,1.3,.35),m,(0,0,pi/4),.08)
    sph((.1,-.1,3.35),.55,m,(1,1,1.1),3); [box((.1-.0+e*.42,-.1+e*.42,3.2),(.25,.7,1.1),c,(0,0,pi/4),.08) for e in (-1,1)]; torus((.1,-.1,3.6),.56,.08,g); cyl((.1,-.1,4.1),.34,.8,c,.18,8); sph((.52,-.52,3.42),.10,TEAL(3),sub=2)
add(3,'statue0','ruin',(1.5,),colossus)
def jar(m): form([(0,.22),(.3,.42),(.7,.40),(.95,.20),(1.1,.26)],m,3,n=16,jag=.02,smooth=True); torus((0,0,.62),.42,.035,TEAL(.8))
add(3,'urn','prop',(.4,),lambda:jar(MT(((.62,.32,.20),(.80,.46,.28)),2,.3))); add(3,'debris0','small',None,lambda:debris(SST2(),1)); add(3,'debris1','small',None,lambda:debris(SST2(),2,5,.18,.6))
def wreck(k):   # pecio de nave clavado en la arena
    h=MT(((.52,.50,.50),(.70,.68,.66),(.82,.80,.76)),1.5,.3,0,(.90,.72,.46),.80); o=M((.85,.42,.16)); d=M(DARK)
    if k==0:
        for i in range(5): a=.5+i*.55; torus((-2.4+i*1.1,.3*i-.6,.1),1.9-.13*i,.13,h,(pi/2,0,pi/2+.25),26,6)
        form([(0,2.0),(1.2,1.85),(2.6,1.5),(4.6,.9),(5.6,.12)],h,4,(1,1),18,.03,3,smooth=True).rotation_euler=(0,1.25,.35); box((2.6,.2,1.7),(1.6,.05,.6),o,(0,.35,.35)); [cyl((-2.4,.2+q,.9),.42,1.0,d,.55,12,(0,pi/2,0)) for q in (-.9,.6)]
    else: poly([(-1.8,0),(1.6,0),(1.0,3.4),(-.6,3.0)],.35,h,c=(0,0,0),rot=(pi/2-.25,0,.5)); box((.1,-.3,1.2),(2.0,.08,.3),o,(-.25,0,.5)); debris(h,3,6,.35,1.6)
add(3,'wreck0','ruin',(2.6,1.6),lambda:wreck(0)); add(3,'wreck1','ruin',(1.4,.7),lambda:wreck(1))
def awning():   # toldo nómada
    w=M((.38,.25,.17)); [tube([(x,y,0),(x*.96,y*.96,2.6-.4*(y<0))],.07,w,6) for x in (-1.7,1.7) for y in (-1.4,1.4)]
    bm=bmesh.new(); n=8; V=[[bm.verts.new((-2.0+4*i/n,-1.7+3.4*j/n,(2.25+.4*j/n)-.34*sin(pi*i/n)*sin(pi*j/n))) for i in range(n+1)] for j in range(n+1)]
    for j in range(n):
        for i in range(n): bm.faces.new((V[j][i],V[j][i+1],V[j+1][i+1],V[j+1][i]))
    o=_new(bm,M((.80,.30,.24))); o.data.materials.append(M((.95,.78,.50))); 
    for q,f in enumerate(o.data.polygons): f.material_index=(q%n)//2%2
    box((-.6,.3,.25),(.9,.7,.5),M((.52,.34,.22)),(0,0,.2)); jar(M((.62,.34,.22))); cyl((.8,.4,.12),.55,.2,M((.30,.62,.62)),seg=12)
add(3,'awning0','prop',(1.6,),awning)
def vane():   # captador de viento
    tube([(0,0,0),(0,0,4.6)],[.14,.08],M(STEEL),8); cyl((0,0,.15),.6,.3,SCAP(),seg=8); 
    for k in range(3): a=2*pi*k/3; leaf((0,0,3.0),(cos(a),sin(a),.1),1.5,.42,M((.92,.88,.80)),-.25,6); leaf((0,0,4.2),(cos(a+1),sin(a+1),.1),1.1,.32,M((.82,.34,.24)),-.25,6)
    sph((0,0,4.7),.14,TEAL(3),sub=2)
add(3,'vane0','prop',(.5,),vane); add(3,'lantern','prop',(.25,),lambda:(tube([(0,0,0),(0,0,1.7),(.2,-.2,2.0)],.05,BRZ(),6),sph((.25,-.25,1.7),.2,M((1,.72,.28),3),(1,1,1.2),2)))
add(3,'reeds0','small',None,lambda:grassy([(.36,.58,.34),(.50,.68,.38)],1,16,1.5,.05,.5)); add(3,'reeds1','small',None,lambda:grassy([(.42,.62,.36),(.60,.72,.40)],2,12,1.8,.05,.45))
add(3,'bridge_x','bridge',('bridge','x'),lambda:bridge('x',SST2(),SCAP(),TEAL(2.5),base=SST2())); add(3,'bridge_z','bridge',('bridge','z'),lambda:bridge('z',SST2(),SCAP(),TEAL(2.5),base=SST2()))
# ================================================= 4 · NIVARA: roca nevada, hielo azul, abetos, estación polar y monolitos con aurora
SN=(.80,.87,.96); SRK=lambda:MT(((.22,.27,.38),(.36,.43,.55),(.50,.58,.70)),.7,.8,0,SN,.62); ICE=lambda:MT(((.34,.62,.84),(.55,.80,.94),(.80,.95,1.0)),.6,.25,0,SN,.78,rough=.3); ICED=lambda:MT(((.20,.44,.68),(.38,.68,.88)),.9,.3,0,(.80,.95,1),.86,rough=.3); AUR=lambda e=2:M((.30,1,.78),e); PNK=lambda e=2:M((.95,.45,1),e); PW=lambda:M(WHITE); 
def peak(w,h,seed): [form([(0,w*q),(h*.28*q,w*.70*q),(h*.55*q,w*.42*q),(h*.8*q,w*.18*q),(h*q,w*.03*q)],SRK(),seed+k,(1,.9),26,.17,3,(x*w,y*w)) for k,(x,y,q) in enumerate([(0,.1,1),(.62,.0,.62),(-.55,-.12,.55),(.15,-.5,.42)])]
for i,(w,h) in enumerate([(6.5,9),(8,8),(7,11.5)]): add(4,f'mount{i}','cliff',None,lambda w=w,h=h,i=i:peak(w,h,200+i*7))
def serac(w,h,seed,n):   # bloques de hielo prismáticos con nieve encima
    r=R(seed)
    for k in range(n): a=2*pi*k/n+r.uniform(-.3,.3); q=0 if k==0 else w*.30; s=w*r.uniform(.17,.26); form([(0,s*1.12),(h*.5*r.uniform(.8,1),s),(h*r.uniform(.6,1),s*.86)],ICE() if k%3 else ICED(),seed+k,(1,r.uniform(.7,1)),7,.12,2,(q*cos(a),q*sin(a)),lean=(r.uniform(-.1,.1),r.uniform(-.1,.1)))
for i,(w,h,n) in enumerate([(6,2.2,5),(7,4.0,6),(8,5.6,7)]): add(4,f'cliff{i}','cliff',None,lambda w=w,h=h,n=n,i=i:serac(w,h,220+i*9,n))
for i,(w,h) in enumerate([(6.5,2.6),(8,4.2),(9,5.4)]): add(4,f'cliffm{i}','cliff',None,lambda w=w,h=h,i=i:crag(w,h,SRK(),250+i,6))
for i,w in enumerate([2.4,3.2,1.7]): add(4,f'rock{i}','rock',(w*.36,),lambda w=w,i=i:crag(w,w*.5,SRK(),260+i,4))
for i,w in enumerate([4.0,3.0]): add(4,f'boulder{i}','rock',(w*.36,),lambda w=w,i=i:serac(w,w*.6,270+i,5))
for i,w in enumerate([.5,.7,.4]): add(4,f'pebble{i}','small',None,lambda w=w,i=i:[rock((x*w,y*w,.06),w*q,ICE() if k else SRK(),280+i+k,(1,1,.6)) for k,(x,y,q) in enumerate([(0,0,.42),(.7,.3,.25),(-.5,.5,.2)])])
def fir(h,seed,snow=True):
    r=R(seed); tube([(0,0,0),(0,0,h*.9)],[.24,.06],MT(((.24,.18,.20),(.38,.30,.30)),3,.5),7); n=6
    for k in range(n):
        z=h*(.16+.80*k/n); q=h*.27*(1-k/n)**.85+.12; m=MT(((.12,.28,.34),(.20,.40,.42)),2.5,.9,0,SN,.30 if snow else .9); j=9
        bm=bmesh.new(); tip=bm.verts.new((0,0,z+h*.26)); V=[bm.verts.new(((q*(1 if i%2 else .62)*r.uniform(.9,1.1))*cos(pi*i/j),(q*(1 if i%2 else .62)*r.uniform(.9,1.1))*sin(pi*i/j),z-(.14*q if i%2 else -.1*q))) for i in range(2*j)]; c=bm.verts.new((0,0,z+.05))
        for i in range(2*j): bm.faces.new((V[i],V[(i+1)%(2*j)],tip)); bm.faces.new((V[(i+1)%(2*j)],V[i],c))
        _new(bm,m)
for i,h in enumerate([6.5,8.0,5.2,7.2]): add(4,f'tree_a{i}','tree',(.45,),lambda h=h,i=i:fir(h,300+i))
def frosttree(h,seed):
    r=R(seed); m=MT(((.36,.44,.58),(.62,.72,.84)),3,.4,0,SN,.35); p=crvp(h*.55,.3,seed,5); tube(p,[.24,.2,.17,.14,.12],m,7)
    for k in range(6): a=k*1.05; b=p[2+k%3]; e=b+Vector((cos(a)*h*.28,sin(a)*h*.28,h*.32)); q=b.lerp(e,.55); tube([b,q,e],[.10,.07,.02],m,5); [tube([q,q+Vector((cos(a+d)*h*.14,sin(a+d)*h*.14,h*.14))],[.05,.012],m,4) for d in (-.9,.9)]; [shard(b.lerp(e,t)+Vector((0,0,-.02)),.04,.34,M((.75,.94,1),.4),(pi,0),seg=4) for t in (.4,.7)]
for i,h in enumerate([4.6,5.6]): add(4,f'tree_b{i}','tree',(.35,),lambda h=h,i=i:frosttree(h,320+i))
for i,s in enumerate([1.0,1.4,.75]): add(4,f'bush{i}','bush',(.5,),lambda s=s,i=i:(sph((0,0,.12*s),.75*s,M(SN),(1.2,1,.42),3,.12,i,smooth=True),[leaf((.2*cos(a),.2*sin(a),.25*s),(cos(a),sin(a),1.1),.7*s,.05,M((.38,.58,.66)),.1,4) for a in (0,1.2,2.5,3.9,5.1)]))
for i in range(4): add(4,f'tuft{i}','small',None,lambda i=i:grassy([(.66,.82,.92),(.84,.94,1),(.50,.68,.82)],i+5,11+2*i,.55,.03,.28))
for i in range(2): add(4,f'flower{i}','small',None,lambda i=i:(grassy([(.44,.62,.72)],i,6,.35,.04,.2),[sph((.2*cos(k*2.1),.2*sin(k*2.1),.34),.07,AUR(1.2) if i else PNK(1.2),(1,1,.6),2) for k in range(3)]))
for i,(n,s,c) in enumerate([(6,1.1,(.40,.82,1)),(5,1.3,(.42,1,.86)),(4,.8,(.50,.85,1)),(3,.6,(.80,.62,1))]): add(4,f'crystal{i}','crystal',(.6*s,),lambda n=n,s=s,c=c,i=i:crystals(c,i+4,n,s,.8,SRK()))
for i,h in enumerate([3.2,4.6,2.2]): add(4,f'spike{i}','crystal',(.7,),lambda h=h,i=i:[form([(0,.55*q),(h*.4*q,.34*q),(h*q,.03)],ICE(),330+i*4+k,(1,1),8,.12,2,(x,y),lean=(x*.12,y*.12)) for k,(x,y,q) in enumerate([(0,0,1),(.7,.2,.6),(-.5,-.5,.5),(.1,-.7,.36)])])
add(4,'icearch0','ruin',('arch',),lambda:tube([(3.1*cos(a),0,3.9*sin(a)-.1) for a in [pi*k/12 for k in range(13)]],[.95-.42*sin(pi*k/12) for k in range(13)],ICE(),8,False)); add(4,'icearch1','ruin',('arch',),lambda:tube([(0,3.1*cos(a),3.9*sin(a)-.1) for a in [pi*k/12 for k in range(13)]],[.95-.42*sin(pi*k/12) for k in range(13)],ICE(),8,False))
NST=lambda:MT(((.40,.46,.58),(.58,.65,.77)),1.0,.4,0,SN,.80); NCP=lambda:MT(((.28,.33,.45),(.42,.49,.62)),1.2,.4,0,SN,.70)
add(4,'col0','ruin',(.75,),lambda:column(4.8,.60,NST(),NCP(),AUR(1.4))); add(4,'col1','ruin',(.75,),lambda:column(5.8,.66,NST(),NCP(),AUR(1.4),seed=3))
for i,q in enumerate([.55,.75,.32]): add(4,f'colb{i}','ruin',(.75,),lambda q=q,i=i:column(5.0,.60,NST(),NCP(),None,q,i+3))
for ax in 'xz':
    add(4,f'wall_{ax}','ruin',('wall',ax),lambda ax=ax:wallseg(ax,4.0,2.6,.8,NST(),NCP(),2))
    for i,b in enumerate([.5,.7,.35]): add(4,f'wallb_{ax}{i}','ruin',('wall',ax),lambda ax=ax,b=b,i=i:wallseg(ax,4.0,2.9,.8,NST(),None,5+i,b))
add(4,'arch0','ruin',('arch',),lambda:arch('x',5.6,4.6,1.1,NST(),NCP(),AUR(3))); add(4,'arch1','ruin',('arch',),lambda:arch('z',5.6,4.6,1.1,NST(),NCP(),AUR(3)))
def monolith(h,s): form([(0,s*1.1),(h*.5,s),(h*.92,s*.8),(h,s*.45)],NCP(),5,(1,.8),6,.06,2); [box((s*.62-.02*k,-s*.62+.02*k,h*.18+k*h*.13),(.30-.03*(k%3),.06,.09+.10*(k%2)),AUR(3),(0,.0,pi/4),0) for k in range(6)]; [rock((s*1.4*cos(a),s*1.4*sin(a),.1),.3,SRK(),int(a*9)) for a in (0,2.2,4.1)]
add(4,'obelisk0','ruin',(.8,),lambda:monolith(4.6,.8)); add(4,'obelisk1','ruin',(1.0,),lambda:monolith(7.0,1.1))
def dome(s):   # módulo de estación polar
    m=PW(); o=M(ORANGE); d=M(DARK); form([(0,2.3*s),(.5*s,2.3*s),(1.3*s,2.0*s),(2.0*s,1.35*s),(2.4*s,.5*s)],m,1,n=20,jag=0,smooth=True); sph((0,0,1.9*s),1.55*s,M(SN),(1,1,.40),3,.06,2); torus((0,0,.55*s),2.33*s,.10*s,o,seg=32)
    box((1.55*s,-1.55*s,.75*s),(1.3*s,.9*s,1.5*s),m,(0,0,pi/4),.1); box((1.90*s,-1.90*s,.68*s),(.8*s,.1,1.15*s),d,(0,0,pi/4)); box((1.94*s,-1.94*s,1.32*s),(.7*s,.08,.10),AUR(3),(0,0,pi/4),0)
    for a in (-.05,-1.52): p=Vector((cos(a),sin(a),0))*2.18*s; cyl(p+Vector((0,0,1.0*s)),.30*s,.16,M(CYAN,1.6),seg=12,rot=(0,pi/2-.2,a))
add(4,'dome0','ruin',(2.5,),lambda:dome(1.0)); add(4,'dome1','ruin',(1.8,),lambda:dome(.7))
def fmech():   # titán mecánico congelado de rodillas
    h=MT(((.40,.46,.56),(.60,.67,.76)),1.5,.3,0,SN,.62); i=ICE(); d=M(DARK); box((0,0,2.4),(2.0,1.5,1.9),h,(.25,0,pi/4),.2); box((.35,-.35,3.7),(.9,.8,.8),h,(.3,0,pi/4),.12); box((.70,-.70,3.72),(.6,.08,.14),M((1,.45,.25),1.2),(.3,0,pi/4),0)
    for e in (-1,1): o=Vector((e*.95,e*.95,0)); box(o+Vector((0,0,2.7)),(.9,1.0,.9),h,(0,0,pi/4),.15); tube([o+Vector((.1,-.1,2.4)),o+Vector((.6,-.6,1.4)),o+Vector((.9,-.9,.2))],[.32,.30,.26],d,8); box(o*.6+Vector((.35,-.35,.6)),(.7,1.5,.8),h,(0,0,pi/4),.12)
    serac(4.4,1.6,7,7)
add(4,'fmech0','ruin',(2.0,),fmech)
def beacon4(): cyl((0,0,.15),.55,.3,M(DARK),seg=8); tube([(0,0,.2),(0,0,3.4)],[.12,.07],M(STEEL),8); [box((0,0,z),(.9-.2*k,.06,.06),M(STEEL),(0,0,pi/4),0) for k,z in enumerate((1.6,2.3,3.0))]; sph((0,0,3.6),.22,AUR(4),sub=2); [torus((0,0,3.6),.42+.16*k,.025,AUR(2.5),(.5*k,.4,0)) for k in range(2)]
add(4,'beacon0','prop',(.5,),beacon4); add(4,'lantern','prop',(.25,),lambda:(tube([(0,0,0),(0,0,1.7)],.07,M(DARK),6),shard((0,0,1.5),.17,.6,M((.55,.95,1),3))))
def totem(): [box((0,0,.45+k*.85),(.95-.08*k,.85-.08*k,.80),NST() if k%2 else NCP(),(0,0,pi/4+.12*(-1)**k),.1) for k in range(4)]; [box((.33-.02*k,-.33+.02*k,.52+k*.85),(.42,.10,.16),PNK(2) if k%2 else AUR(2),(0,0,pi/4+.12*(-1)**k),0) for k in range(4)]; [tube([(e*.3,e*.3,3.6),(e*.8,e*.8,4.0),(e*.75,e*.75,4.7)],[.14,.10,.02],BONE(),6) for e in (-1,1)]
add(4,'statue0','ruin',(.8,),totem); add(4,'urn','prop',(.45,),lambda:(cyl((0,0,.45),.42,.9,PW(),seg=12,bev=.06),torus((0,0,.45),.43,.05,M(ORANGE)),cyl((0,0,.94),.3,.08,AUR(1.5),seg=12))); add(4,'debris0','small',None,lambda:debris(NST(),1)); add(4,'debris1','small',None,lambda:debris(ICE(),2,6,.2,.7))
add(4,'floe0','small',None,lambda:form([(0,.9),(.14,.86)],ICE(),3,(1,.7),7,.12)); add(4,'reeds0','small',None,lambda:[shard((.4*cos(k*2),.4*sin(k*2),0),.09,.8,M((.70,.93,1),.3),(.2*sin(k),.2*cos(k)),seg=5) for k in range(5)]); add(4,'reeds1','small',None,lambda:form([(0,.7),(.12,.66)],ICE(),5,(1,.8),6,.14))
add(4,'bridge_x','bridge',('bridge','x'),lambda:bridge('x',NST(),NCP(),AUR(3),base=NCP())); add(4,'bridge_z','bridge',('bridge','z'),lambda:bridge('z',NST(),NCP(),AUR(3),base=NCP()))
# ================================================= 5 · PYRAXIS: basalto, lava, ceniza y maquinaria de fundición
LV=(1.0,.42,.08); BAS=lambda:MT(((.13,.12,.16),(.23,.21,.26),(.34,.31,.36)),1.0,.5); BAST=lambda:MT(((.16,.14,.18),(.26,.23,.28)),1.0,.5,0,(.42,.37,.38),.80); BLV=lambda:MT(((.11,.09,.12),(.21,.17,.20),(.30,.25,.27)),.9,.5,crack=LV,cs=.9,cw=.06); IRN=lambda:MT(((.28,.26,.30),(.42,.38,.40),(.56,.40,.32)),1.6,.25); BRS=lambda:M((.80,.56,.26),0,.5,.45); RUST=lambda:MT(((.42,.20,.13),(.62,.33,.19)),2,.3); EMB=lambda e=3:M((1,.48,.12),e)
def volcano(w,h,seed): form([(0,w),(h*.35,w*.66),(h*.75,w*.36),(h*.97,w*.26),(h,w*.20)],BLV(),seed,(1,.95),34,.10,3,top=False); cyl((0,0,h*.9),w*.24,.1,EMB(4),seg=20); [tube([(w*.24*cos(a),w*.24*sin(a),h*.97),(w*.42*cos(a+.1),w*.42*sin(a+.1),h*.66),(w*.72*cos(a-.05),w*.72*sin(a-.05),h*.30),(w*.98*cos(a),w*.98*sin(a),.1)],[.16,.22,.28,.4],EMB(3),6) for a in (-.9,-.1,-1.8)]
for i,(w,h) in enumerate([(7.5,7.5),(9,6.5)]): add(5,f'mount{i}','cliff',None,lambda w=w,h=h,i=i:volcano(w,h,400+i))
def basalt(w,h,seed,rr=.55):   # calzada de columnas hexagonales
    r=R(seed); m=[BAS(),BAST(),MT(((.18,.16,.20),(.30,.27,.32)),1,.4)]; n=int(w/rr/1.7)
    for i in range(-n,n+1):
        for j in range(-n,n+1):
            x=(i+.5*(j%2))*rr*1.78; y=j*rr*1.54; d=math.hypot(x,y)/(w*.5)
            if d<1.0: q=h*(1.05-d**1.6)*r.uniform(.72,1.12)+.15; cyl((x,y,q/2),rr*.99,q,m[r.randrange(3)],seg=6,rot=(0,0,pi/6),bev=.05)
add(5,'mount2','cliff',None,lambda:basalt(13,9.5,3,.8))
for i,(w,h) in enumerate([(5.5,2.0),(6.5,3.8),(7.5,5.4)]): add(5,f'cliff{i}','cliff',None,lambda w=w,h=h,i=i:basalt(w,h,410+i))
for i,(w,h) in enumerate([(6.5,2.4),(8,3.8),(9,5.0)]): add(5,f'cliffm{i}','cliff',None,lambda w=w,h=h,i=i:crag(w,h,BLV(),420+i,6))
for i,w in enumerate([2.4,3.2,1.7]): add(5,f'rock{i}','rock',(w*.36,),lambda w=w,i=i:crag(w,w*.52,BLV() if i==1 else BAST(),430+i,4))
for i,w in enumerate([3.6,2.8]): add(5,f'boulder{i}','rock',(w*.38,),lambda w=w,i=i:basalt(w,w*.55,440+i,.38))
for i,w in enumerate([.5,.7,.4]): add(5,f'pebble{i}','small',None,lambda w=w,i=i:[rock((x*w,y*w,.06),w*q,BAST(),450+i+k,(1,1,.6)) for k,(x,y,q) in enumerate([(0,0,.42),(.7,.3,.25),(-.5,.5,.2)])])
def charred(h,seed):
    r=R(seed); m=MT(((.09,.07,.09),(.20,.15,.16)),2.5,.6,crack=LV,cs=2.4,cw=.05); p=crvp(h*.6,.5,seed,6); tube(p,[.32,.27,.23,.19,.15,.10],m,7); [tube([(0,0,.1),(.6*cos(a),.6*sin(a),-.02)],[.2,.04],m,5) for a in (0,1.6,3.1,4.6)]
    for k in range(6): a=k*1.15+seed; b=p[2+k%4]; e=b+Vector((cos(a)*h*.24,sin(a)*h*.24,h*r.uniform(.18,.34))); q=b.lerp(e,.5)+Vector((0,0,-.08)); tube([b,q,e],[.12,.08,.015],m,5); sph(e,.07,EMB(4),sub=1); tube([q,q+Vector((cos(a+1)*.5,sin(a+1)*.5,.6))],[.05,.01],m,4)
for i,h in enumerate([5.2,6.4,4.4]): add(5,f'tree_a{i}','tree',(.4,),lambda h=h,i=i:charred(h,460+i))
def vent(h,seed): form([(0,.95),(h*.3,.62),(h*.75,.44),(h,.50)],BLV(),seed,(1,1),14,.12,3,top=False); cyl((0,0,h*.92),.40,.05,EMB(4),seg=12); form([(0,.55),(h*.30,.34),(h*.5,.3)],BLV(),seed+1,(1,1),12,.12,3,(1.0,-.3),top=False); cyl((1.0,-.3,h*.47),.26,.05,EMB(4),seg=10)
for i,h in enumerate([2.6,3.8,1.8]): add(5,f'vent{i}','rock',(1.0,),lambda h=h,i=i:vent(h,470+i))
def fcoral(s,seed): r=R(seed); [tube([(0,0,0),(.25*s*cos(a),.25*s*sin(a),.5*s),(.55*s*cos(a),.55*s*sin(a),1.15*s*r.uniform(.8,1.1))],[.11*s,.08*s,.05*s],M([(.62,.16,.12),(.80,.28,.14),(.46,.12,.14)][k%3]),6) and sph((.55*s*cos(a),.55*s*sin(a),1.1*s),.09*s,EMB(2.5),sub=2) for k,a in enumerate([2*pi*q/7 for q in range(7)])]
for i,s in enumerate([1.0,1.3,.75]): add(5,f'bush{i}','bush',(.4,),lambda s=s,i=i:fcoral(s,i))
for i in range(4): add(5,f'tuft{i}','small',None,lambda i=i:grassy([(.36,.22,.20),(.55,.28,.18),(.24,.18,.20)],i+9,10+2*i,.5,.03,.28))
for i in range(2): add(5,f'flower{i}','small',None,lambda i=i:(grassy([(.30,.18,.18)],i,6,.32,.04,.2),[sph((.2*cos(k*2.1),.2*sin(k*2.1),.3),.08,EMB(2.5) if i else M((1,.8,.25),2),(1,1,.7),2) for k in range(3)]))
for i,(n,s,c) in enumerate([(6,1.0,(1,.46,.16)),(5,1.3,(.30,.24,.42)),(4,.8,(1,.62,.20)),(3,.6,(.42,.30,.55))]): add(5,f'crystal{i}','crystal',(.6*s,),lambda n=n,s=s,c=c,i=i:crystals(c,i+11,n,s,1.3 if i%2==0 else .15,BAST()))
def pylon5(h,seed,cut=1): b=IRN(); box((0,0,.3),(1.6,1.6,.6),BAST(),bev=.1); box((0,0,.6+h*cut/2),(1.0,1.0,h*cut),b,bev=.1); [box((x,y,.6+h*cut/2),(.14,.14,h*cut),BRS(),bev=.02) for x in (-.5,.5) for y in (-.5,.5)]; box((.51,0,.6+h*.45*cut),(.04,.34,h*.55*cut),EMB(3),bev=0); box((0,-.51,.6+h*.45*cut),(.34,.04,h*.55*cut),EMB(3),bev=0); (box((0,0,h+.75),(1.4,1.4,.3),BRS(),bev=.08) if cut==1 else debris(b,seed,6,.4,1.2))
add(5,'col0','ruin',(.8,),lambda:pylon5(4.0,1)); add(5,'col1','ruin',(.8,),lambda:pylon5(5.4,2))
for i,q in enumerate([.5,.7,.3]): add(5,f'colb{i}','ruin',(.8,),lambda q=q,i=i:pylon5(4.6,i,q))
def iwall(ax,b,seed):
    X=lambda u,v,z:(u,v,z) if ax=='x' else (v,u,z); r=R(seed)
    for k in range(4):
        h=2.7*(1-b*r.random()); box(X(-1.5+k,0,h/2),X(.96,.34,h),IRN() if k%2 else RUST(),bev=.05); [sph(X(-1.5+k+e*.36,s*.2,z),.05,BRS(),sub=1) for e in (-1,1) for s in (-1,1) for z in (.35,h-.3)]
    box(X(0,0,.25),X(4.0,.6,.5),BAST(),bev=.06); 
    if not b: box(X(0,0,2.75),X(4.05,.5,.2),BRS(),bev=.05); box(X(0,-.2 if ax=='x' else .2,1.5),X(3.4,.06,.12),EMB(3),bev=0)
for ax in 'xz':
    add(5,f'wall_{ax}','ruin',('wall',ax),lambda ax=ax:iwall(ax,0,1))
    for i,b in enumerate([.45,.7,.3]): add(5,f'wallb_{ax}{i}','ruin',('wall',ax),lambda ax=ax,b=b,i=i:iwall(ax,b,3+i))
def gate5(ax):
    X=lambda u,v,z:(u,v,z) if ax=='x' else (v,u,z)
    for s in (-1,1): box(X(s*2.25,0,1.9),X(1.0,1.2,3.8),IRN(),bev=.12); box(X(s*2.25,0,.35),X(1.4,1.6,.7),BAST(),bev=.1); box(X(s*1.72,0,2.0),X(.06,.4,2.4),EMB(3),bev=0)
    box(X(0,0,4.1),X(5.8,1.3,.8),IRN(),bev=.12); box(X(0,0,4.6),X(6.1,1.0,.25),BRS(),bev=.08); torus((.0,0,4.15),.55,.14,BRS(),(pi/2,0,pi/4),18)
add(5,'arch0','ruin',('arch',),lambda:gate5('x')); add(5,'arch1','ruin',('arch',),lambda:gate5('z'))
def gear(r0,t=.45,n=14):
    m=BRS(); pts=[]
    for k in range(n*4): a=2*pi*k/(n*4); q=r0*(1.0 if k%4 in (0,1) else .84); pts.append((q*cos(a),q*sin(a)))
    poly(pts,t,m,rot=(1.15,0,.7),c=(0,0,r0*.55),bev=0); cyl((.10,-.22,r0*.55+.2),r0*.34,t+.25,M(DARK),seg=16,rot=(1.15,0,.7)); rock((r0*.6,-.4,.1),r0*.3,BAST(),2)
add(5,'gear0','ruin',(1.6,),lambda:gear(2.0)); add(5,'gear1','prop',(1.0,),lambda:gear(1.2,.3,10))
def smelter():   # alto horno con colada
    form([(0,2.1),(.7,2.0),(1.4,1.5),(3.6,1.15),(5.0,.85),(5.6,.95)],IRN(),2,n=18,jag=0,top=False,smooth=False); [torus((0,0,z),q,.12,BRS()) for z,q in ((.7,2.03),(2.2,1.44),(3.6,1.18),(5.55,.98))]; cyl((0,0,5.4),.82,.05,EMB(4),seg=18)
    box((1.15,-1.15,.75),(1.1,.6,1.1),BAST(),(0,0,pi/4),.1); box((1.38,-1.38,.72),(.62,.1,.6),EMB(5),(0,0,pi/4),0); tube([(1.4,-1.4,.42),(2.2,-2.0,.20),(2.8,-2.8,.08)],[.18,.22,.30],EMB(4),6); tube([(-1.0,-1.2,1.0),(-1.9,-1.9,1.2),(-2.0,-2.0,3.2),(-.8,-.8,3.8)],.24,RUST(),8); tube([(1.1,1.1,2.6),(1.9,1.9,2.6),(2.0,2.0,0)],.24,RUST(),8)
add(5,'smelter0','ruin',(2.5,),smelter)
def chimney(h): cyl((0,0,.4),1.3,.8,BAST(),seg=8,bev=.1); cyl((0,0,h/2+.5),.80,h,RUST(),.58,14); [torus((0,0,.8+h*k/4),.80-.05*k,.08,BRS()) for k in range(5)]; cyl((0,0,h+.55),.70,.3,M(DARK),.72,14); cyl((0,0,h+.7),.5,.05,EMB(4),seg=12); box((.62,-.62,1.5),(.5,.06,.7),EMB(3),(0,0,pi/4),0)
add(5,'chimney0','ruin',(1.2,),lambda:chimney(6.5)); add(5,'chimney1','ruin',(1.2,),lambda:chimney(4.6))
def pipes(ax): X=lambda u,v,z:(u,v,z) if ax=='x' else (v,u,z); [tube([X(-2.2,s,z),X(2.2,s,z)],.24,RUST() if s<0 else IRN(),10) for s,z in ((-.3,.9),(.3,.55))]; [box(X(u,0,.45),X(.28,1.3,.9),M(DARK),bev=.05) for u in (-1.6,1.6)]; [torus(X(u,-.3,.9),.26,.06,BRS(),(0,pi/2,0) if ax=='x' else (pi/2,0,0),14) for u in (-.8,.8)]
add(5,'pipes_x','prop',('wall','x'),lambda:pipes('x')); add(5,'pipes_z','prop',('wall','z'),lambda:pipes('z'))
def titan5(): m=BAST(); g=EMB(3); box((0,0,.5),(2.4,2.4,1),BAS(),(0,0,pi/4),.12); box((0,0,2.3),(1.6,1.1,1.7),m,(0,0,pi/4),.2); box((.1,-.1,3.6),(.8,.8,.8),m,(0,0,pi/4),.12); box((.42,-.42,3.66),(.5,.06,.12),g,(0,0,pi/4),0); [(tube([Vector((e*.85,e*.85,2.9)),Vector((e*.95+.2,e*.95-.2,2.0)),Vector((.55+e*.12,-.55+e*.12,1.7))],[.34,.28,.26],m,8),tube([Vector((e*.4,e*.4,1.6)),Vector((e*.42,e*.42,1.0))],.36,m,8)) for e in (-1,1)]; tube([(.62,-.62,1.0),(.62,-.62,3.0)],.10,BRS(),8); box((.62,-.62,1.1),(1.2,.6,.6),IRN(),(0,0,pi/4),.08); box((.39,-.39,2.35),(.5,.06,.5),g,(0,0,pi/4),0)
add(5,'statue0','ruin',(1.5,),titan5); add(5,'obelisk0','ruin',(.8,),lambda:[shard((x,y,0),r0,h,MT(((.10,.08,.14),(.24,.18,.32)),1.2,.1,crack=LV,cs=1.2,cw=.03,rough=.15),(y*.12,-x*.12),seg=5) for x,y,r0,h in ((0,0,.75,5),(.8,.2,.42,2.8),(-.6,-.5,.36,2.2))]); add(5,'obelisk1','ruin',(1.0,),lambda:[shard((x,y,0),r0,h,MT(((.10,.08,.14),(.24,.18,.32)),1.2,.1,crack=LV,cs=1.0,cw=.03,rough=.15),(y*.12,-x*.12),seg=5) for x,y,r0,h in ((0,0,1.0,7.5),(1.1,.2,.55,4.2),(-.8,-.7,.5,3.2))])
add(5,'urn','prop',(.6,),lambda:[box(((k%2-.5)*.62*(1-.0),(k//2-.5)*.4,.16+.28*(k//4)),(.56,.30,.24),BRS() if k%3 else EMB(1.5),(0,0,.1),.04) for k in range(8)]); add(5,'debris0','small',None,lambda:debris(IRN(),1)); add(5,'debris1','small',None,lambda:debris(RUST(),2,6,.2,.7))
add(5,'lantern','prop',(.3,),lambda:(cyl((0,0,.12),.36,.24,BAST(),seg=8),tube([(0,0,0),(0,0,1.8)],.08,M(DARK),6),cyl((0,0,1.95),.34,.3,M(DARK),.42,8),cyl((0,0,2.1),.34,.08,EMB(5),seg=8),sph((0,0,2.25),.24,EMB(4),(1,1,1.4),2)))
add(5,'reeds0','small',None,lambda:rock((0,0,.05),.5,BLV(),1,(1,.8,.4))); add(5,'reeds1','small',None,lambda:rock((0,0,.05),.65,BLV(),2,(1,.8,.35)))
add(5,'bridge_x','bridge',('bridge','x'),lambda:bridge('x',IRN(),RUST(),EMB(3))); add(5,'bridge_z','bridge',('bridge','z'),lambda:bridge('z',IRN(),RUST(),EMB(3)))
# ================================================= 6 · AETHERIS: islas flotantes, setas gigantes, árboles en flor, mármol y oro
ARK=lambda:MT(((.34,.28,.50),(.50,.42,.66),(.68,.60,.80)),.7,.5,0,(.30,.62,.57),.88); MRB=lambda:MT(((.74,.72,.84),(.88,.87,.94),(.97,.96,1)),.8,.2); MRC=lambda:MT(((.62,.58,.76),(.78,.75,.88)),1,.2); GLD=lambda:M((1,.78,.34),0,.5,.35); LUM=lambda e=2:M((.36,.95,1),e); VIO=lambda e=2:M((.78,.50,1),e)
def isle(w,h,seed,tree=True): form([(-h,w*.06),(-h*.72,w*.24),(-h*.4,w*.55),(-h*.12,w*.92),(0,w),(.25,w*.94)],ARK(),seed,(1,.9),26,.13,3); form([(.1,w*.96),(.42,w*.90)],MT(((.20,.52,.50),(.32,.68,.58)),1.5,.5),seed,(1,.9),26,.13,3); (blossom(w*.9,seed,(.96,.56,.78)) if tree else crystals((.4,.95,1),seed,5,w*.3,1.5))
def blossom(h,seed,c):
    r=R(seed); tk=MT(((.40,.34,.50),(.60,.52,.68)),3,.4); p=crvp(h*.5,h*.08,seed,5); tube(p,[h*.05,h*.042,h*.036,h*.032,h*.028],tk,8); c2=tuple(min(1,v*1.18+.06) for v in c); c3=tuple(v*.76 for v in c)
    for k in range(6): a=2*pi*k/6+seed; e=p[-1]+Vector((cos(a)*h*.24,sin(a)*h*.24,h*(.14+.10*(k%2)))); tube([p[-1],p[-1].lerp(e,.5),e],[h*.022,h*.016,h*.008],tk,5); sph(e+Vector((0,0,h*.05)),h*.165,MT((c3,c,c2),2.6,1.0),(1.1,1.1,.80),3,.16,seed+k,smooth=False)
    sph(p[-1]+Vector((0,0,h*.32)),h*.20,MT((c3,c,c2),2.6,1.0),(1.1,1.1,.85),3,.16,seed+9,smooth=False)
for i,(w,h) in enumerate([(4.5,5.5),(6,7.5),(3.4,4.2)]): add(6,f'mount{i}','cliff',None,lambda w=w,h=h,i=i:isle(w,h,500+i,i!=2))
for i,(w,h) in enumerate([(4.5,1.8),(5.5,3.0),(6.5,4.2)]): add(6,f'cliff{i}','cliff',None,lambda w=w,h=h,i=i:crag(w,h,ARK(),510+i,5))
for i,(w,h) in enumerate([(5.5,2.2),(6.5,3.2),(7.5,4.4)]): add(6,f'cliffm{i}','cliff',None,lambda w=w,h=h,i=i:(crag(w,h,ARK(),520+i,5),crystals((.45,.9,1),i,3,1.2,1.4)))
for i,w in enumerate([2.4,3.2,1.7]): add(6,f'rock{i}','rock',(w*.36,),lambda w=w,i=i:crag(w,w*.5,ARK(),530+i,4))
for i,w in enumerate([3.6,2.8]): add(6,f'boulder{i}','rock',(w*.36,),lambda w=w,i=i:(crag(w,w*.6,ARK(),540+i,4),crystals((.75,.55,1),i,3,.8,1.4)))
for i,w in enumerate([.5,.7,.4]): add(6,f'pebble{i}','small',None,lambda w=w,i=i:[rock((x*w,y*w,.06),w*q,MRC(),550+i+k,(1,1,.6)) for k,(x,y,q) in enumerate([(0,0,.42),(.7,.3,.25),(-.5,.5,.2)])])
for i,(w,h) in enumerate([(2.6,4.2),(3.4,5.6),(2.0,3.4),(2.9,4.8)]): add(6,f'edge{i}','edge',None,lambda w=w,h=h,i=i:form([(-h,w*.05),(-h*.8,w*.20),(-h*.5,w*.46),(-h*.2,w*.80),(0,w*.98),(.05,w*.9)],ARK(),560+i,(1,1),18,.15,3))
def shroom(h,seed,c,g):
    st=MT(((.78,.74,.88),(.92,.90,.98)),2,.2); p=crvp(h*.82,h*.07,seed,6); tube(p,[h*.075,h*.06,h*.052,h*.05,h*.05,h*.055],st,10); t=p[-1]; r0=h*.36; cap=MT((tuple(v*.62 for v in c),c,tuple(min(1,v*1.2+.05) for v in c)),1.4,.3)
    bm=bmesh.new(); prof=[(0,1.0),(.10,1.02),(.30,.90),(.48,.62),(.58,.28)]; n=26; rs=[[bm.verts.new((t.x+r0*q*cos(2*pi*k/n),t.y+r0*q*sin(2*pi*k/n),t.z-h*.08+r0*z)) for k in range(n)] for z,q in prof]; top=bm.verts.new((t.x,t.y,t.z-h*.08+r0*.62)); und=bm.verts.new((t.x,t.y,t.z-h*.02))
    for a,b in zip(rs[:-1],rs[1:]): [bm.faces.new((a[k],a[(k+1)%n],b[(k+1)%n],b[k])) for k in range(n)]
    [bm.faces.new((rs[-1][k],rs[-1][(k+1)%n],top)) for k in range(n)]; [bm.faces.new((rs[0][(k+1)%n],rs[0][k],und)) for k in range(n)]; _new(bm,cap,True); torus((t.x,t.y,t.z-h*.08),r0*.96,h*.012,M(g,2.5)); r=R(seed)
    for k in range(11): a=r.uniform(0,6.3); q=r.uniform(.25,.85); z=.60*(1-q**2.4)+.05; sph((t.x+r0*q*cos(a),t.y+r0*q*sin(a),t.z-h*.08+r0*z),h*r.uniform(.016,.034),M(g,2.0),(1,1,.5),2)
    for k in range(7): a=k*.9; tube([(t.x+r0*.7*cos(a),t.y+r0*.7*sin(a),t.z-h*.07),(t.x+r0*.72*cos(a),t.y+r0*.72*sin(a),t.z-h*(.14+.05*(k%3)))],.02,M(g,2),4)
for i,(h,c,g) in enumerate([(6.5,(.46,.34,.86),(.45,.95,1)),(8.0,(.24,.58,.80),(.80,1,.75)),(5.2,(.80,.36,.70),(1,.80,.95)),(7.2,(.36,.40,.86),(.50,1,.95))]): add(6,f'tree_a{i}','tree',(.55,),lambda h=h,c=c,g=g,i=i:shroom(h,570+i,c,g))
for i,(h,c) in enumerate([(6.0,(.94,.54,.76)),(7.2,(.52,.80,.92)),(5.4,(.98,.74,.52))]): add(6,f'tree_b{i}','tree',(.45,),lambda h=h,c=c,i=i:blossom(h,580+i,c))
def bulbs(s,seed): r=R(seed); [leaf((0,0,0),(cos(a),sin(a),.7),.9*s,.10*s,M([(.22,.58,.56),(.32,.70,.62)][k%2]),.4,5) for k,a in enumerate([2*pi*q/8 for q in range(8)])]; [tube([(0,0,0),(.3*s*cos(a),.3*s*sin(a),.8*s)],.03,M((.30,.62,.58)),5) and sph((.3*s*cos(a),.3*s*sin(a),.9*s),.16*s,LUM(1.8) if k%2 else VIO(1.8),(1,1,1.25),2) for k,a in enumerate((.4,2.4,4.5))]
for i,s in enumerate([1.0,1.3,.75]): add(6,f'bush{i}','bush',(.4,),lambda s=s,i=i:bulbs(s,i))
for i in range(4): add(6,f'tuft{i}','small',None,lambda i=i:grassy([(.24,.62,.58),(.40,.78,.66),(.44,.46,.80)],i+3,13+2*i,.65,.035,.3))
for i in range(3): add(6,f'flower{i}','small',None,lambda i=i:(grassy([(.26,.60,.56)],i,7,.4,.04,.22),[sph((.22*cos(k*1.6),.22*sin(k*1.6),.4),.07,M([(1,.62,.86),(.62,.80,1),(1,.88,.50)][i],.8),(1,1,.6),2) for k in range(4)]))
for i,(n,s,c) in enumerate([(6,1.0,(.40,.92,1)),(5,1.2,(.80,.52,1)),(4,.8,(1,.62,.88)),(3,.6,(.50,1,.86))]): add(6,f'crystal{i}','crystal',(.6*s,),lambda n=n,s=s,c=c,i=i:crystals(c,i+21,n,s,1.4,ARK()))
add(6,'col0','ruin',(.75,),lambda:column(5.0,.55,MRB(),MRC(),GLD())); add(6,'col1','ruin',(.75,),lambda:column(6.4,.62,MRB(),MRC(),GLD(),seed=5))
for i,q in enumerate([.55,.75,.32]): add(6,f'colb{i}','ruin',(.75,),lambda q=q,i=i:column(5.4,.55,MRB(),MRC(),GLD(),q,i+2))
for ax in 'xz':
    add(6,f'wall_{ax}','ruin',('wall',ax),lambda ax=ax:wallseg(ax,4.0,2.4,.6,MRB(),GLD(),2,rows=3))
    for i,b in enumerate([.5,.7,.35]): add(6,f'wallb_{ax}{i}','ruin',('wall',ax),lambda ax=ax,b=b,i=i:wallseg(ax,4.0,2.8,.6,MRB(),None,5+i,b))
add(6,'arch0','ruin',('arch',),lambda:arch('x',5.6,4.8,.9,MRB(),MRC(),GLD())); add(6,'arch1','ruin',('arch',),lambda:arch('z',5.6,4.8,.9,MRB(),MRC(),GLD()))
def seraph(): m=MRB(); g=GLD(); cyl((0,0,.35),1.1,.7,MRC(),seg=8,bev=.08); form([(.7,.75),(1.6,.55),(2.6,.42),(3.2,.5),(3.6,.2)],m,2,n=14,jag=.05,smooth=True); sph((.05,-.05,3.95),.32,m,(1,1,1.2),3); torus((-.1,.1,4.4),.5,.05,g,(.5,.5,0)); [leaf((e*.3-.1,e*.3+.1,3.2+.1*k),(e*.9-.25,e*.9+.25,1.0-.38*k),2.6-.35*k,.32,m,.18,6) for e in (-1,1) for k in range(4)]; [tube([(e*.4,e*.4,3.2),(e*.45+.4,e*.45-.4,2.6),(.55,-.55,2.9)],[.14,.12,.09],m,7) for e in (-1,1)]; sph((.62,-.62,3.05),.22,LUM(3),sub=2)
add(6,'statue0','ruin',(1.2,),seraph)
def orbit(h): cyl((0,0,.3),.9,.6,MRC(),seg=8,bev=.08); shard((0,0,1.2),.5,h-1.6,LUM(1.4)); [torus((0,0,h*.55),1.1+.35*k,.07,GLD(),(.5+.7*k,.4-.5*k,0)) for k in range(2)]
add(6,'obelisk0','ruin',(.9,),lambda:orbit(5.0)); add(6,'obelisk1','ruin',(1.1,),lambda:orbit(7.2))
def rotunda(): [cyl((0,0,.15+.25*k),2.9-.3*k,.3,MRC(),seg=16,bev=.05) for k in range(2)]; [cyl((2.1*cos(a),2.1*sin(a),2.2),.24,3.4,MRB(),seg=10) for a in [2*pi*(k+.5)/8 for k in range(8)] if abs(a-5.5)>.5]; torus((0,0,4.0),2.1,.30,MRB(),seg=28); sph((0,0,4.05),2.0,GLD(),(1,1,.62),3); sph((0,0,1.4),.5,LUM(3),sub=3); tube([(0,0,5.2),(0,0,6.2)],[.1,.02],GLD(),6)
add(6,'rotunda0','ruin',(3.0,),rotunda); add(6,'urn','prop',(.5,),lambda:(form([(0,.24),(.15,.18),(.5,.44),(.85,.36),(1.0,.44)],MRB(),1,n=16,jag=.0,smooth=True),bulbs(.5,2),[setattr(o,'location',(0,0,.0)) for o in ()])); add(6,'debris0','small',None,lambda:debris(MRB(),1)); add(6,'debris1','small',None,lambda:debris(MRB(),2,5,.18,.6))
add(6,'lantern','prop',(.25,),lambda:(cyl((0,0,.1),.32,.2,MRC(),seg=8),tube([(0,0,0),(0,0,1.8),(.25,-.25,2.2)],.06,GLD(),6),sph((.3,-.3,1.85),.22,LUM(3.5),(1,1,1.2),2)))
add(6,'reeds0','small',None,lambda:grassy([(.30,.72,.74),(.50,.86,.82)],1,14,1.3,.05,.45,.3)); add(6,'reeds1','small',None,lambda:(cyl((0,0,.03),.5,.05,M((.30,.70,.64)),seg=14),sph((0,0,.14),.16,M((1,.70,.90),1),(1,1,.8),2)))
add(6,'bridge_x','bridge',('bridge','x'),lambda:bridge('x',MRB(),GLD(),LUM(3),base=MRC())); add(6,'bridge_z','bridge',('bridge','z'),lambda:bridge('z',MRB(),GLD(),LUM(3),base=MRC()))
# ================================================= render con encuadre automático (el origen queda siempre centrado en horizontal)
def frame(sc):
    bpy.context.view_layer.update(); up=Vector((-.70711*sin(EL),.70711*sin(EL),cos(EL))); rt=Vector((.70711,.70711,0)); r=u0=u1=0
    for o in sc.objects:
        if o.type!='MESH': continue
        for v in o.data.vertices: w=o.matrix_world@v.co; r=max(r,abs(w.dot(rt))); q=w.dot(up); u0=min(u0,q); u1=max(u1,q)
    return 2*r+.3,(u1-u0)+.3,-u0+.15
def main():
    z,OUT=int(sys.argv[1]),sys.argv[2]; os.makedirs(OUT,exist_ok=True); only=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else None; pt=[int(v) for v in sys.argv[sys.argv.index('--part')+1].split('/')] if '--part' in sys.argv else (0,1); meta={}
    for q,(id,(cat,col,fn)) in enumerate(P[z].items()):
        if (only and id not in only) or q%pt[1]!=pt[0]: continue
        _MT.clear(); big=cat=='cliff'; sc=scene(16 if big else 14,sun={4:2.25,6:2.4}.get(z,2.7),amb={4:.70,6:.72}.get(z,.80)); fn(); w,h,dn=frame(sc); lights(sc); ax,ay=iso_cam(sc,w,h,dn,1 if big else 2); shot(sc,f'{OUT}/{id}.png'); meta[id]={'anchor':[ax,ay],'cat':cat,'col':col,'ss':1 if big else 2}; print(z,id,'%.1fx%.1f m'%(w,h),flush=True)
    json.dump(meta,open(f'{OUT}/meta_{pt[0]}.json','w'))
# zonas 1 y 2: sólo sus puentes (el resto de su arte sale de props_manifest.py); los empaqueta tools/zonefactory/bridge_patch.py
def B1(ax): bridge(ax,MT(((.24,.20,.29),(.36,.31,.42),(.47,.42,.53)),1.3,.5),MT(((.34,.29,.40),(.50,.45,.57)),1.2,.4),M((.45,1,.25),2.5),base=MT(((.20,.16,.25),(.31,.26,.37),(.42,.37,.48)),1.1,.5,0,(.25,.36,.16),1.02),stone=True)
def B2(ax): bridge(ax,MT(((.33,.33,.27),(.46,.45,.37),(.58,.56,.46)),1.3,.5,0,(.30,.40,.18),1.07),MT(((.44,.43,.36),(.60,.58,.49)),1.2,.4,0,(.30,.42,.18),1.03),M((.45,.95,1),2.2),base=MT(((.27,.28,.24),(.40,.40,.34),(.52,.51,.43)),1.1,.5,0,(.26,.38,.15),.99),stone=True)
for _z,_f in ((1,B1),(2,B2)): P.setdefault(_z,{}); add(_z,'bridge_x','bridge',('bridge','x'),lambda f=_f:f('x')); add(_z,'bridge_z','bridge',('bridge','z'),lambda f=_f:f('z'))
if __name__=='__main__': main()
