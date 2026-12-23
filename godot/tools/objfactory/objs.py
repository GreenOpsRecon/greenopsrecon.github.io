# Objetos de las misiones y de las mazmorras (modelos propios, sin terceros) -> sprites isométricos animados.
# uso: python3 objs.py OUTDIR [--only a,b] [--part i/n]     (luego pack.py)
from kit import *
R=random.Random
ORE={'icor':(.55,1.0,.25),'fragmento':(.45,1.0,.95),'ambar':(1.0,.62,.12),'obsidiana':(.42,.24,.72),'cuarzo':(.35,.70,1.0),'hierro':(1.0,.40,.12),'escarcha':(.80,.97,1.0),'savia':(.35,1.0,.60),'vidrio':(1.0,.70,.22),'zafiro':(.25,.50,1.0),'rubi':(1.0,.18,.28),'perla':(.68,.40,1.0),'oro':(1.0,.80,.28),'cobalto':(.16,.36,.95),'acero':(1.0,.48,.14),'lagrima':(.60,.80,1.0),
    'topacio':(1.0,.62,.08),'turquesa':(.10,.85,.78),'titanio':(.62,.82,1.0),'aurora':(.30,1.0,.66),'azufre':(.95,.90,.10),'iridio':(1.0,.40,.68),'espora':(.20,1.0,.66),'cronita':(.72,.55,1.0)}
PORT={'d1':(1.0,.62,.15),'d2':(.62,.35,1.0),'d3':(.35,.75,1.0),'d4':(1.0,.38,.12),'d5':(.75,.96,1.0),'d6':(.35,1.0,.55),'d7':(1.0,.80,.30),'d8':(.25,.60,1.0),'d9':(1.0,.30,.10),'d10':(.85,.50,1.0),
    'd11':(1.0,.62,.12),'d12':(.10,.90,.80),'d13':(.60,.85,1.0),'d14':(.30,1.0,.65),'d15':(.95,.85,.10),'d16':(1.0,.35,.62),'d17':(.20,1.0,.70),'d18':(1.0,.80,.55)}
def bob(f,a=.05): return a*sin(2*pi*f)
def pul(f): return .5+.5*sin(2*pi*f)
def legs(r,h,mat,n=4,t=.10,a0=pi/4):
    for k in range(n): a=a0+2*pi*k/n; box((r*cos(a),r*sin(a),h/2),(t,t,h),mat,(0,0,a))
def frond(p,d,n=5):   # utilitario: punto a lo largo de una dirección
    return Vector(p)+Vector(d)*n
# ------------------------------------------------------------ objetos de misión
def terminal(f,done):
    c=CYAN if not done else (.25,.32,.36); e=(2.2+1.0*pul(f)) if not done else 0
    cyl((0,0,.08),.62,.16,M(DARK),seg=8,bev=.03); cyl((0,0,.19),.50,.06,M(ORANGE),seg=8)
    box((0,0,.62),(.46,.34,.86),M(WHITE),(0,0,pi/4),.05); box((.02,-.02,.55),(.50,.10,.60),M(STEEL),(0,0,pi/4)); box((0,0,1.08),(.86,.52,.10),M(DARK),(.35,0,pi/4),.03)
    for i in range(4):
        for k in range(2): box((( i-1.5)*.13+.05*k+.10,(i-1.5)*.13-.05*k-.10,1.13+.03*k),(.09,.07,.03),M(c if (i+k+int(f*4))%3 else ORANGE,e),(.35,0,pi/4),0)
    if not done:   # pantalla holográfica con líneas que se desplazan
        for k in range(6):
            w=[.9,.55,.75,.4,.85,.6][(k+int(f*6))%6]; z=1.42+k*.14; off=(.9-w)/2
            box((-.10-off*.707,.10-off*.707,z),(w,.02,.055),M(CYAN,2.6),(0,0,pi/4),0)
        for s in (-1,1): box((-.10+s*.50*.707,.10+s*.50*.707,1.78),(.035,.035,.95),M(CYAN,1.6),(0,0,pi/4),0)
    else: tube([(0,0,1.1),(.1,-.05,1.35),(.05,0,1.5)],.02,M(DARK)); sph((.05,0,1.5),.05,M((1,.4,.1),1.5))
def emitter(f,done):
    glow=(1.0,.42,.16)
    cyl((0,0,.10),.80,.20,M(DARK),seg=6,bev=.04); legs(.55,.9,M(STEEL),3,.14)
    if done:
        tube([(0,0,.2),(.1,-.05,.9),(.45,-.35,1.35)],[.26,.22,.10],M((.22,.18,.26)),7); 
        for k in range(6): a=k*1.1; rock((.7*cos(a),.7*sin(a),.10),.14,M((.2,.17,.24)),k)
        sph((.2,-.15,.95),.09,M((1,.45,.1),1.4)); return
    p=[(0,0,.2+i*.30) for i in range(9)]; tube([(x+.05*sin(z*3),y,z) for x,y,z in p],[.34,.30,.26,.25,.21,.18,.14,.10,.05],M((.30,.20,.40)),8)
    for i,z in enumerate((.75,1.25,1.72)): torus((0,0,z+bob(f+i*.33,.06)),.52-.08*i,.045,M(glow,2.6),(.25*sin(2*pi*f+i),.25*cos(2*pi*f+i),0))
    sph((.05*sin(8.4),0,2.75),.17+.03*pul(f),M(glow,4.0),(1,1,1.4)); 
    for k in range(3): a=2*pi*(k/3+f/3); shard((.62*cos(a),.62*sin(a),1.45+bob(f+k/3,.1)),.07,.36,M((1,.65,.25),2.5),seg=4)
def core(f,done):
    cyl((0,0,.12),1.15,.24,M(DARK),seg=8,bev=.05); cyl((0,0,.27),.92,.08,M(WHITE),seg=8,bev=.03)
    for k in range(4): a=pi/4+k*pi/2; box((.86*cos(a),.86*sin(a),.55),(.22,.30,.80),M(WHITE),(0,0,a),.05); box((.80*cos(a),.80*sin(a),1.0),(.12,.16,.16),M(ORANGE),(0,0,a)); box((.98*cos(a),.98*sin(a),.55),(.03,.10,.5),M(CYAN,2.0),(0,0,a),0)
    if done:
        for k in range(6): a=k*1.05; shard((.35*cos(a),.35*sin(a),.3),.14,.4,M((.2,.35,.32)),(.7*sin(a),-.7*cos(a)),seg=5)
        return
    g=(.20,.95,.50); z=1.72+bob(f,.07); shard((0,0,z-.12),.34,.85,M(g,1.2+pul(f)),yaw=2*pi*f/6); shard((0,0,z-.06),.34,.75,M((.12,.75,.42),1.0),(pi,0),-2*pi*f/6)
    torus((0,0,z),.72,.035,M(CYAN,2.4),(.5*cos(2*pi*f),.5*sin(2*pi*f),0)); torus((0,0,z),.88,.025,M(GOLD,1.8),(1.1,0,2*pi*f/2))
def supply(f,done):
    box((0,0,.38),(1.05,.74,.62),M(WHITE),bev=.07); box((0,0,.38),(1.09,.20,.66),M(ORANGE),bev=.03); box((0,0,.72),(1.08,.77,.10),M(STEEL),bev=.03)
    for x in (-.45,.45): box((x,0,.10),(.12,.80,.14),M(DARK))
    box((0,-.39,.42),(.24,.05,.24),M((.4,1,.6),2.5+pul(f)),bev=0); cyl((.34,.2,1.0),.03,.5,M(DARK),seg=6); sph((.34,.2,1.28),.07,M((1,.85,.3),4*pul(f)))
def node(f,done):
    rk=M((.36,.36,.46)); rock((0,0,.10),.72,rk,3,(1,1,.45)); rock((.42,.25,.12),.34,rk,5); c=(.78,.52,1.0)
    if done:
        for k in range(7): a=k*.9; shard((.45*cos(a),.45*sin(a),.18),.08,.16,M((.34,.28,.46)),(.5*sin(a),.4*cos(a)),seg=5)
        return
    L=R(4)
    for k in range(7):
        a=k*.95; d=.12+.30*(k%3)/2; h=(1.35,.95,.75,1.1,.6,.85,.5)[k]; shard((d*cos(a),d*sin(a),.12),.17-.012*k,h,M(c if k%2 else (.92,.72,1.0),1.0+.9*pul(f+k/7)),(-.45*d*sin(a)*2,.45*d*cos(a)*2),a)
    for k in range(3): a=2*pi*(k/3+f/3); sph((.7*cos(a),.7*sin(a),.9+bob(f+k/3,.15)),.04,M((1,.85,1),5),sub=1)
def spawner(f,done):
    c=(1.0,.30,.30) if not done else (.25,.22,.26); b=M((.26,.17,.28)); cyl((0,0,.10),1.05,.20,M(DARK),seg=8,bev=.04)
    for k in range(5):
        a=2*pi*k/5; tube([(.95*cos(a),.95*sin(a),.1),(1.05*cos(a+.1),1.05*sin(a+.1),.6),(.75*cos(a+.25),.75*sin(a+.25),1.15),(.40*cos(a+.4),.40*sin(a+.4),1.45)],[.17,.15,.10,.03],b,7); sph((1.0*cos(a+.05),1.0*sin(a+.05),.45),.09,M(c,2.5*pul(f+k/5) if not done else 0))
    if not done:
        for i in range(3): torus((0,0,.32+.22*i),.70-.17*i,.05,M(c,2.6),(0,0,2*pi*f/6),seg=6,sides=6)
        sph((0,0,.95),.26+.05*pul(f),M((1,.55,.45),3.2),noise=.2,seed=int(f*20))
    else: rock((0,0,.25),.5,M((.2,.17,.22)),2,(1,1,.5))
def captive(f,done):
    cyl((0,0,.12),.66,.24,M(DARK),seg=8,bev=.05); cyl((0,0,.27),.55,.07,M(ORANGE),seg=8)
    skin=(.86,.62,.46); suit=(.95,.93,.88)
    z=.35+(bob(f,.03) if not done else 0); x=0 if not done else .0
    for s in (-1,1): cyl((s*.10,s*.10,z+.28),.085,.56,M((.25,.35,.55)),seg=8)
    cyl((0,0,z+.80),.22,.52,M(suit),r2=.18,seg=10); sph((0,0,z+1.22),.17,M(skin)); sph((-.02,.03,z+1.28),.175,M((.30,.18,.12)),(1,1,.8))
    for s in (-1,1): tube([(s*.18,s*.18,z+.98),(s*.26,s*.26,z+.72),(s*.20+.08,s*.20-.08,z+.52)],.06,M(suit))
    if not done:
        for k in range(8): a=2*pi*k/8+.2; tube([(.52*cos(a),.52*sin(a),.3),(.52*cos(a),.52*sin(a),1.95)],.022,M(CYAN,1.6+.8*pul(f+k/8)),5)
        cyl((0,0,2.02),.62,.20,M(WHITE),seg=8,bev=.05); cyl((0,0,2.16),.40,.10,M(ORANGE),seg=8); torus((0,0,.5+1.3*f),.53,.02,M(CYAN,3))
    else: cyl((.62,.5,.10),.55,.16,M(WHITE),seg=8,bev=.04)
def pad(f,done):
    for k in range(8): a=2*pi*k/8; on=(k/8-f)%1<.3; box((1.75*cos(a),1.75*sin(a),.07),(.55,.26,.14),M(DARK),(0,0,a+pi/2),.03); box((1.75*cos(a),1.75*sin(a),.16),(.34,.10,.05),M((.4,1,.65),4 if on else .7),(0,0,a+pi/2),0)
    cyl((0,0,.04),1.35,.08,M(STEEL),seg=24,bev=.02); torus((0,0,.09),1.05,.05,M((.4,1,.65),1.6)); 
    for s in (-1,1): box((s*.30*.707,s*.30*.707,.10),(.10,.75,.03),M(WHITE),(0,0,pi/4),0)
    box((0,0,.10),(.55,.10,.03),M(WHITE),(0,0,pi/4),0)
def anomaly(f,done):
    c=(.80,.40,1.0) if not done else (.4,.9,.9)
    for k in range(3):
        a=2*pi*k/3+.5; x,y=1.0*cos(a),1.0*sin(a); cyl((x,y,.08),.24,.16,M(DARK),seg=6); tube([(x,y,.1),(x*1.08,y*1.08,.8),(x*.8,y*.8,1.35)],[.10,.08,.05],M(WHITE),6); sph((x*.8,y*.8,1.38),.09,M(c,3))
    z=1.0+bob(f,.06); sph((0,0,z),.36+.05*pul(f),M((.12,.04,.2) if not done else (.3,.7,.7),.3)); torus((0,0,z),.56,.04,M(c,3),(1.2,0,2*pi*f)); torus((0,0,z),.70,.03,M((1,.7,1),2.4),(.4,.9,-2*pi*f))
    if not done:
        L=R(int(f*50))
        for k in range(5): a=L.uniform(0,6.3); e=L.uniform(-.6,.9); p=Vector((cos(a),sin(a),e)).normalized(); tube([Vector((0,0,z))+p*.35,Vector((0,0,z))+p*.55+Vector((L.uniform(-.1,.1),L.uniform(-.1,.1),0)),Vector((0,0,z))+p*.85],[.035,.025,.008],M((1,.75,1),4),4)
def wp(f,done):
    c=(.45,1,.85) if not done else (.35,.42,.42); legs(.17,.62,M(STEEL),3,.07,.4); cyl((0,0,.70),.20,.24,M(WHITE),seg=8,bev=.03); cyl((0,0,1.15),.035,.8,M(DARK),seg=6)
    box((0,0,1.55),(.55,.05,.34),M(ORANGE),(0,0,pi/4+2*pi*f/2 if not done else pi/4),.02); sph((0,0,1.82),.11,M(c,(1+4*pul(f)) if not done else 0))
def chest(f,done):
    c=GOLD; box((0,0,.34),(1.10,.72,.56),M((.24,.26,.34)),bev=.05)
    for x in (-.44,0,.44): box((x,0,.34),(.10,.78,.62),M(c,metal=.3),bev=.02)
    if not done:
        cyl((0,0,.62),.36,1.12,M((.30,.32,.42)),seg=12,rot=(0,pi/2,0)); 
        for x in (-.44,0,.44): cyl((x,0,.62),.39,.10,M(c,metal=.3),seg=12,rot=(0,pi/2,0))
        box((0,-.40,.60),(.20,.08,.22),M((.8,.5,1),2+2*pul(f)),bev=.02)
    else:
        box((0,.42,.86),(1.10,.10,.62),M((.30,.32,.42)),(-.25,0,0)); sph((0,0,.60),.30,M((1,.85,.45),2.2),(1.5,.9,.45))
def altar(f,done):   # altar del jefe final: tres sellos orbitando
    cyl((0,0,.12),1.30,.24,M(STONED),seg=8,bev=.05); cyl((0,0,.32),1.0,.18,M(STONE),seg=8,bev=.04); cyl((0,0,.75),.42,.75,M(STONED),r2=.34,seg=6,bev=.03); cyl((0,0,1.17),.62,.12,M(STONE),seg=6,bev=.03)
    for k in range(6): a=2*pi*k/6; box((.82*cos(a),.82*sin(a),.42),(.20,.05,.02),M((.8,.4,1),2.5),(0,0,a),0)
    for k,c in enumerate(((1,.4,.3),(.5,1,.4),(.5,.6,1))): a=2*pi*(k/3+f/3); shard((.42*cos(a),.42*sin(a),1.62+bob(f+k/3,.06)),.10,.42,M(c,3),seg=4)
    torus((0,0,1.32),.40,.025,M((.85,.5,1),3))
def veta(rgb,seed,style):
    def b(f,done):
        L=R(seed); rk=M((.33,.34,.41) if style!='org' else (.30,.20,.26)); rock((0,0,.18),.66,rk,seed,(1.1,.95,.62)); rock((-.42,.22,.14),.36,rk,seed+1); rock((.40,-.30,.10),.30,rk,seed+2)
        if done:
            for k in range(5): a=L.uniform(0,6.3); shard((.4*cos(a),.4*sin(a),.38),.05,.12,M(tuple(v*.45 for v in rgb)),(.4,.2),seg=4)
            return
        n=8
        for k in range(n):
            a=2*pi*k/n+L.uniform(-.2,.2); d=L.uniform(.12,.50); z=.52-.35*d; g=.7+1.1*pul(f+k/n); m=M(rgb if k%3 else tuple(min(1,v*.6+.4) for v in rgb),g)
            if style=='cry': shard((d*cos(a),d*sin(a),z-.12),L.uniform(.08,.14),L.uniform(.45,.95),m,(-d*sin(a)*1.3,d*cos(a)*1.3),a)
            elif style=='org': sph((d*cos(a),d*sin(a),z),L.uniform(.12,.2),m,(1,1,1.25),2,.08,k)
            elif style=='ore': rock((d*cos(a),d*sin(a),z),L.uniform(.10,.17),m,seed+k)
    return b
def portal(rgb,kind):
    def b(f,done):
        c=M(rgb,3.2); u=Vector((.707,.707,0))   # arco de cara a la cámara (plano x+y)
        def P(a,r,z=0): return u*(r*cos(a))+Vector((0,0,z+r*sin(a)))
        st={'org':(.32,.18,.30),'stone':STONED,'metal':(.24,.22,.24),'ice':(.62,.80,.92),'wood':(.34,.25,.18)}[kind]; m=M(st)
        for k in range(13):
            a=-.25+(pi+.5)*k/12; p=P(a,1.45,1.35)
            if kind=='org': sph(p,.30,m,(1,1,1.1),2,.15,k)
            elif kind=='ice': shard(p-Vector((0,0,.2)),.22,.75,m,(0,0),k); 
            elif kind=='wood': sph(p,.26,m,(1.2,1,1),2,.25,k)
            else: box(p,(.42,.46,.46),m,(0,0,pi/4),.05)
        for s in (-1,1): box(u*(1.5*s)+Vector((0,0,.4)),(.62,.62,.8),m,(0,0,pi/4),.06); sph(u*(1.5*s)+Vector((.25,-.25,1.0)),.10,M(rgb,4))
        for i in range(4):      # espiral de energía
            r=1.15-.27*i; pts=[P(2*pi*(j/20*.8+f/1+i*.23),r*(1-.0*j),1.35)+Vector((.10,-.10,0)) for j in range(21)]; tube(pts,[.015+.05*sin(pi*j/20) for j in range(21)],c,5)
        d=cyl(Vector((0,0,1.35)),1.22,.03,M(tuple(v*.35 for v in rgb),.8),seg=28); d.data.transform(Matrix.Translation((0,0,1.35))@Matrix.Rotation(pi/4,4,'Z')@Matrix.Rotation(pi/2,4,'X')@Matrix.Translation((0,0,-1.35)))
        cyl((0,0,.04),1.9,.08,M(STONED),seg=12,bev=.02)
    return b
# ------------------------------------------------------------ cargamento móvil (oruga acorazada con cápsulas de éter): 16 direcciones × 4 fotogramas
def convoy(f,done,yaw=0.0,wreck=False):
    """frente hacia +x"""
    tr=M((.16,.17,.21)); body=M(WHITE if not wreck else (.34,.33,.35)); org=M(ORANGE if not wreck else (.40,.26,.16)); cy=lambda e:M(CYAN,e) if not wreck else M((.2,.24,.27))
    for s in (-1,1):
        y=s*.82; box((0,y,.36),(3.0,.42,.52),tr,bev=.14)
        for k in range(12): x=-1.45+((k/12+f/12)%1)*2.9; box((x,y,.63),(.13,.46,.05),M((.30,.32,.38)),bev=0); box((x,y+s*.215,.36),(.07,.02,.44),M((.27,.29,.35)),bev=0)
        for k in range(4): x=-1.05+k*.70; cyl((x,y+s*.20,.33),.21,.08,M(STEEL),seg=10,rot=(pi/2,0,0)); a=2*pi*f/4; box((x,y+s*.245,.33),(.30,.02,.06),org,(0,a+k,0),0)
        box((0,y,.70),(3.1,.50,.08),body,bev=.03); box((0,y+s*.24,.72),(2.6,.03,.05),cy(2.2),bev=0)
    box((0,0,.62),(3.0,1.30,.36),M(DARK),bev=.05); box((1.32,0,.92),(.62,1.20,.62),body,bev=.12); box((1.60,0,1.02),(.12,.95,.24),cy(1.6),bev=.02); box((1.30,0,1.28),(.40,.70,.14),org,bev=.04)
    for s in (-1,1): sph((1.68,s*.48,.72),.09,M((1,.95,.7),5) if not wreck else M((.2,.2,.2)))
    if wreck:
        for k in range(5): rock((-.9+k*.4,R(k).uniform(-.4,.4),.95),.26,M((.24,.23,.25)),k)
        sph((-.3,.1,1.05),.16,M((1,.4,.1),2.5)); return
    for k in range(3):   # cápsulas de éter
        x=.62-k*.74; cyl((x,0,1.18),.34,.80,M((.62,.35,1.0),1.1+.6*pul(f+k/3)),seg=12); cyl((x,0,.86),.40,.16,body,seg=12,bev=.03); cyl((x,0,1.62),.40,.14,body,seg=12,bev=.03); cyl((x,0,1.72),.20,.08,org,seg=10)
        for q in range(4): a=pi/4+q*pi/2; tube([(x+.37*cos(a),.37*sin(a),.9),(x+.37*cos(a),.37*sin(a),1.6)],.03,M(STEEL),5)
    for s in (-1,1): box((-.12,s*.52,1.02),(2.2,.05,.26),body,bev=.02)
    cyl((-1.38,0,1.05),.20,.5,M(STEEL),seg=8); a=2*pi*f/4; box((-1.38,0,1.38),(.62,.12,.10),org,(0,0,a),.02); cyl((-1.38,.42,1.35),.015,.9,M(DARK),seg=5); sph((-1.38,.42,1.82),.05,M((1,.3,.2),4*pul(f)))
# ------------------------------------------------------------ estructuras de los mapas de misión
def tent(f,d):
    poly([(-1.5,0),(1.5,0),(1.1,1.35),(0,1.75),(-1.1,1.35)],3.0,M((.78,.80,.80)),rot=(pi/2,0,0),c=(0,1.5,0)); poly([(-.55,0),(.55,0),(.40,1.05),(-.40,1.05)],.05,M((.12,.20,.26)),rot=(pi/2,0,0),c=(0,-1.48,0)); box((0,-1.52,1.20),(.9,.05,.12),M(ORANGE),bev=0)
    for y in (-.9,.1,1.1): poly([(-1.54,0),(-1.42,0),(-1.03,1.32),(0,1.70),(1.03,1.32),(1.42,0),(1.54,0),(1.13,1.39),(0,1.80),(-1.13,1.39)],.12,M(ORANGE),rot=(pi/2,0,0),c=(0,y,0),bev=0)
    sph((0,-1.5,1.55),.07,M(CYAN,3))
def cont(c,ax):
    def b(f,d):
        r=(0,0,0) if ax=='x' else (0,0,pi/2); m=M(c)
        def P(x,y,z): return (x,y,z) if ax=='x' else (-y,x,z)
        def B(x,y,z,sx,sy,sz,mt): box(P(x,y,z),(sx,sy,sz) if ax=='x' else (sy,sx,sz),mt,bev=.03)
        B(0,0,.95,4.0,1.7,1.7,m); B(0,0,.08,4.1,1.8,.16,M(DARK))
        for k in range(9): B(-1.8+k*.45,-.86,.95,.12,.06,1.5,M(tuple(v*.75 for v in c)))
        for k in range(4): B(-2.02,-.6+k*.4,.95,.06,.12,1.5,M(tuple(v*.75 for v in c)))
        for x in (-2,2): B(x,0,1.80,.10,1.75,.10,M(STEEL)); B(x,-.86,.95,.10,.10,1.8,M(STEEL))
        B(.7,-.90,1.25,.8,.03,.34,M(WHITE)); B(.7,-.92,1.25,.5,.02,.06,M(ORANGE))
    return b
def crates(v):
    def b(f,d):
        L=R(v); P=[(-.5,.3,0,.9),(.55,.1,0,.8),(0,-.6,0,.7)]+([(-.3,.2,.9,.7)] if v!=1 else [])
        for i,(x,y,z,s) in enumerate(P): c=(WHITE,(.42,.50,.56),ORANGE,(.55,.60,.50))[(i+v)%4]; box((x,y,z+s/2),(s,s,s),M(c),(0,0,L.uniform(-.2,.2)),.05); box((x,y,z+s/2),(s*1.03,s*.18,s*1.03),M(DARK),(0,0,0),0)
    return b
def barrier(ax):
    def b(f,d):
        S=(2.6,.34,1.0) if ax=='x' else (.34,2.6,1.0); box((0,0,.52),S,M(WHITE),bev=.08); box((0,0,.10),(S[0]+.14,S[1]+.30,.2) if ax=='x' else (S[0]+.30,S[1]+.14,.2),M(DARK),bev=.04)
        for k in range(4): t=-1.0+k*.62; box((t,-.18,.62) if ax=='x' else (-.18+.36,t,.62),(.26,.03,.44) if ax=='x' else (.03,.26,.44),M(ORANGE if k%2 else DARK),(0,.4,0) if ax=='x' else (.4,0,0),0)
        for k in (-1,1): sph((k*1.15,0,1.08) if ax=='x' else (0,k*1.15,1.08),.08,M((1,.7,.2),3))
    return b
def radar(f,d):
    legs(.75,2.6,M(STEEL),4,.12); box((0,0,1.3),(1.3,1.3,.06),M(DARK),(0,0,pi/4)); cyl((0,0,2.75),.45,.35,M(WHITE),seg=8,bev=.05); a=2*pi*f
    d1=sph((0,0,3.35),.95,M(WHITE),(1,1,.32),3); d1.data.transform(Matrix.Translation((0,0,3.35))@Matrix.Rotation(a,4,'Z')@Matrix.Rotation(1.0,4,'Y')@Matrix.Translation((0,0,-3.35))); p=Vector((.8*cos(a),.8*sin(a),.5)); tube([(0,0,3.35),Vector((0,0,3.35))+p],[.05,.03],M(ORANGE)); sph(Vector((0,0,3.35))+p,.10,M((1,.4,.2),4))
def flood(f,d):
    legs(.40,.5,M(DARK),3,.07); cyl((0,0,1.6),.05,2.6,M(STEEL),seg=6); box((.1,-.1,2.95),(.95,.22,.42),M(WHITE),(.4,0,pi/4),.04)
    for s in (-1,1): box((.18+s*.17,-.18+s*.17,2.92),(.34,.06,.30),M((1,.97,.8),4),(.4,0,pi/4),0)
def reactor(f,d):
    cyl((0,0,.2),1.5,.4,M(DARK),seg=12,bev=.06); cyl((0,0,1.5),.85,2.2,M((.35,.9,1.0),1.0+.6*pul(f)),seg=16)
    for z in (.55,1.5,2.5): cyl((0,0,z),1.0,.26,M(WHITE),seg=16,bev=.05)
    for k in range(6): a=2*pi*k/6; tube([(1.25*cos(a),1.25*sin(a),.3),(1.2*cos(a),1.2*sin(a),1.6),(.8*cos(a),.8*sin(a),2.7)],.09,M(ORANGE),6)
    cyl((0,0,2.85),.6,.4,M(STEEL),r2=.35,seg=12); sph((0,0,3.15),.18,M(CYAN,4))
def cage(f,d):
    box((0,0,.08),(1.9,1.9,.16),M(DARK)); box((0,0,2.0),(1.9,1.9,.14),M(STEEL))
    for k in range(6):
        t=-.85+k*.34
        for p in ((t,-.88),(t,.88),(-.88,t),(.88,t)): cyl((p[0],p[1],1.04),.035,1.9,M((.62,.66,.72)),seg=5)
    for x in (-.88,.88):
        for y in (-.88,.88): box((x,y,1.04),(.12,.12,1.96),M(ORANGE))
def sandbag(ax):
    def b(f,d):
        for r in range(3):
            for k in range(5-r): t=(k-(4-r)/2)*.52; sph((t,0,.15+r*.24) if ax=='x' else (0,t,.15+r*.24),.27,M((.62,.56,.42) if (k+r)%2 else (.56,.50,.38)),(1.1,.75,.55) if ax=='x' else (.75,1.1,.55),2,.05,k+r)
    return b
def genset(f,d):
    box((0,0,.55),(1.7,1.0,.9),M(ORANGE),bev=.07); box((0,0,.08),(1.8,1.1,.16),M(DARK)); box((-.3,-.52,.6),(.8,.04,.5),M(DARK)); 
    for k in range(5): box((-.3,-.55,.42+k*.09),(.7,.03,.03),M(STEEL),bev=0)
    box((.55,-.52,.7),(.34,.04,.30),M((.4,1,.6),2+pul(f)),bev=0); cyl((.5,.2,1.25),.09,.6,M(STEEL),seg=8); cyl((-.45,.1,1.06),.28,.14,M(DARK),seg=12)
def tank(f,d):
    for s in (-1,1): cyl((s*.55*.707,s*.55*.707,.95),.48,1.6,M(WHITE if s>0 else (.75,.32,.24)),seg=14,bev=.12); cyl((s*.55*.707,s*.55*.707,.95),.50,.20,M(ORANGE),seg=14)
    tube([(.39,.39,1.75),(.39,.39,2.0),(-.39,-.39,2.0),(-.39,-.39,1.75)],.06,M(STEEL)); box((0,0,.08),(2.0,1.2,.14),M(DARK),(0,0,pi/4))
def bunker(ax):
    def b(f,d):
        S=(4.0,.6,2.2) if ax=='x' else (.6,4.0,2.2); box((0,0,1.1),S,M((.46,.50,.56)),bev=.06); box((0,0,2.25),(4.1,.75,.16) if ax=='x' else (.75,4.1,.16),M(WHITE),bev=.03); box((0,0,.12),(4.1,.8,.24) if ax=='x' else (.8,4.1,.24),M(DARK),bev=.04)
        for k in range(3): t=-1.3+k*1.3; box((t,-.31,1.15) if ax=='x' else (.31,t,1.15),(1.0,.06,1.3) if ax=='x' else (.06,1.0,1.3),M((.38,.42,.48)),bev=.02); box((t,-.35,1.65) if ax=='x' else (.35,t,1.65),(.6,.03,.07) if ax=='x' else (.03,.6,.07),M(CYAN,2.4),bev=0)
    return b
def holo_sign(f,d):
    cyl((0,0,.10),.35,.20,M(DARK),seg=8,bev=.03); cyl((0,0,.8),.05,1.3,M(STEEL),seg=6); box((0,0,1.95),(1.1,.04,.75),M((.15,.55,.65),.7),(0,0,pi/4),0)
    for k in range(4): w=[.8,.5,.7,.35][(k+int(f*4))%4]; box((.03,-.03,1.72+k*.16),(w,.03,.06),M(CYAN if k else ORANGE,3),(0,0,pi/4),0)
# ------------------------------------------------------------ elementos de mazmorra (se recolorean por tema en el juego)
def stalag(s,sz):
    def b(f,d):
        L=R(s); m=M((.52,.53,.60)); m2=M((.44,.45,.53))
        for k in range(5): a=L.uniform(0,6.3); r=0 if k==0 else L.uniform(.4,.75)*sz; h=(2.6 if k==0 else L.uniform(.7,1.6))*sz; tube([(r*cos(a),r*sin(a),0),(r*cos(a)+.05,r*sin(a),h*.35),(r*cos(a)+.08*k%2,r*sin(a)+.05,h*.7),(r*cos(a)+.05,r*sin(a),h)],[.46*sz*(1 if k==0 else .6),.30*sz*(1 if k==0 else .6),.15*sz,.02],m if k%2 else m2,7,False)
        rock((0,0,.05),.85*sz,m2,s,(1,1,.3))
    return b
def icesp(s,sz):
    def b(f,d):
        L=R(s)
        for k in range(8): a=L.uniform(0,6.3); r=0 if k==0 else L.uniform(.2,.7)*sz; shard((r*cos(a),r*sin(a),-.05),L.uniform(.18,.3)*sz,(2.6 if k==0 else L.uniform(.8,1.9))*sz,M((.72,.92,1.0) if k%2 else (.55,.80,.97),.25),(-r*sin(a)*.7,r*cos(a)*.7),a)
        sph((0,0,.02),.95*sz,M((.86,.95,1.0)),(1,1,.22),2,.1,s)
    return b
def roots(s,sz):
    def b(f,d):
        L=R(s); m=M((.44,.32,.22)); m2=M((.36,.27,.20))
        for k in range(5):
            a=2*pi*k/5+L.uniform(-.3,.3); h=L.uniform(.8,1.9)*sz; r=L.uniform(1.0,1.6)*sz; pts=[(0,0,.1),(r*.25*cos(a),r*.25*sin(a),h*.8),(r*.6*cos(a+.2),r*.6*sin(a+.2),h),(r*.95*cos(a+.3),r*.95*sin(a+.3),h*.45),(r*1.1*cos(a+.35),r*1.1*sin(a+.35),-.05)]; tube(pts,[.34*sz,.26*sz,.19*sz,.12*sz,.05],m if k%2 else m2,7)
            sph((pts[2][0],pts[2][1],h+.12),.10,M((.5,1,.5),2),sub=2)
        for k in range(6): a=k*1.05; sph((.5*cos(a)*sz,.5*sin(a)*sz,.12),.18,M((.36,.60,.28)),(1.3,1.3,.5),2,.1,k)
    return b
def comb(s,sz):
    def b(f,d):
        L=R(s); w=M((.80,.52,.16)); wd=M((.52,.30,.10))
        for i in range(-2,3):
            for j in range(-1,3):
                h=L.uniform(.5,2.0)*sz*(1-.12*abs(i)); x=(i*.52+(j%2)*.26)*sz; y=j*.45*sz; cyl((x*.707+y*.5,x*.707-y*.5+0,h/2),.30*sz,h,w if (i+j)%2 else wd,seg=6); cyl((x*.707+y*.5,x*.707-y*.5,h+.01),.19*sz,.05,M((1.0,.72,.2),1.6 if (i+j)%3==0 else .1),seg=6)
    return b
def sarc(v):
    def b(f,d):
        m=M(STONE); box((0,0,.42),(2.3,1.05,.75),m,bev=.05); box((0,0,.10),(2.6,1.3,.2),M(STONED),bev=.04); box((.0 if v==0 else .25,.0 if v==0 else -.25,.88),(2.4,1.12,.18),M((.58,.60,.66)),(0,0,0 if v==0 else .22),.05)
        box((0,-.54,.45),(1.5,.03,.08),M((.7,.45,1),2.2),bev=0)
        if v==1: sph((-.4,.2,.80),.22,M((.6,.35,1),2),(1.8,1,.4))
        cyl((-.75 if v==0 else -.5,0,1.02),.24,.1,M((.7,.45,1),1.4),seg=12)
    return b
def brazier(f,d):
    legs(.32,.8,M(DARK),3,.08); cyl((0,0,.92),.30,.30,M((.36,.33,.36)),r2=.48,seg=8,bev=.03); L=R(int(f*40))
    for k in range(6): a=2*pi*k/6+f*2; h=.5+.35*pul(f+k*.37); tube([(.24*cos(a),.24*sin(a),1.0),(.18*cos(a+.4),.18*sin(a+.4),1.0+h*.5),(.05*cos(a),.05*sin(a),1.0+h)],[.14,.10,.01],M((1.0,.55+.3*pul(f+k/6),.15),3.5),6)
def fpillar(v):
    def b(f,d):
        m=M((.30,.27,.29)); box((0,0,.2),(1.3,1.3,.4),m,bev=.06); box((0,0,1.7),(.9,.9,2.7),M((.36,.32,.33)),bev=.08); box((0,0,3.1),(1.25,1.25,.35),m,bev=.06)
        for z in (.8,1.5,2.2): box((0,-.46,z),(.5,.04,.12),M((1.0,.45,.12),2.6+pul(f+z)),bev=0); box((.46,0,z),(.04,.5,.12),M((1.0,.45,.12),2.6+pul(f+z)),bev=0)
        if v: 
            for s in (-1,1): tube([(s*.55,-.2,.4),(s*.8,-.2,1.4),(s*.55,-.2,2.6)],.10,M((.62,.40,.22),metal=.4))
    return b
def anvil(f,d):
    box((0,0,.25),(1.0,.7,.5),M((.30,.27,.29)),bev=.06); box((0,0,.62),(.5,.4,.3),M(DARK),bev=.04); box((0,0,.90),(1.3,.55,.28),M(STEEL,metal=.5),bev=.04); cyl((.85,0,.92),.18,.55,M(STEEL,metal=.5),r2=.02,seg=10,rot=(0,pi/2,0)); box((-.2,0,1.07),(.6,.12,.06),M((1,.55,.15),3.2),bev=0)
def lavarock(s,sz):
    def b(f,d):
        L=R(s)
        for k in range(4): rock((L.uniform(-.6,.6)*sz,L.uniform(-.6,.6)*sz,.3*sz),L.uniform(.45,.8)*sz,M((.24,.20,.22)),s+k)
        for k in range(7): a=L.uniform(0,6.3); sph((.85*sz*cos(a),.85*sz*sin(a),L.uniform(.05,.5)*sz),.13*sz,M((1,.42,.1),2+pul(f+k/7)),(1.6,1,.6),1)
    return b
def pylon(rgb):
    def b(f,d):
        cyl((0,0,.15),.50,.3,M(DARK),seg=6,bev=.04); cyl((0,0,1.1),.20,1.7,M(WHITE),r2=.14,seg=6); 
        for z in (.7,1.2,1.7): torus((0,0,z),.26,.04,M(rgb,2.5))
        shard((0,0,2.0+bob(f)),.17,.55,M(rgb,3),yaw=f*pi/3)
    return b
# ------------------------------------------------------------ 0.63: mercader perdido, cofre maldito y puntos débiles de los jefes finales
def merc(f,d):   # comerciante ambulante: mochila enorme, sombrero ancho y farol
    b=bob(f,.025); n=(.707,-.707); r=(.707,.707); P=lambda x,y,z:(r[0]*x+n[0]*y,r[1]*x+n[1]*y,z+b); cl=(.92,.42,.14)
    for s in (-1,1): cyl((r[0]*s*.13,r[1]*s*.13,.18),.09,.36,M((.22,.20,.26)),seg=8)
    cyl(P(0,0,.66),.36,.72,M(cl),r2=.20,seg=10); torus(P(0,0,.98),.20,.07,M((.98,.80,.30)))
    sph(P(0,.02,1.20),.20,M((.20,.22,.30))); box(P(0,.17,1.20),(.26,.06,.08),M(CYAN,3.2),(0,0,pi/4),0)
    cyl(P(0,0,1.36),.46,.05,M((.52,.34,.18)),seg=14); cyl(P(0,0,1.46),.22,.20,M((.52,.34,.18)),r2=.16,seg=10); torus(P(0,0,1.40),.22,.03,M(cl))
    box(P(0,-.46,.95),(.80,.46,1.0),M((.44,.28,.16)),(0,0,pi/4),.07); box(P(0,-.46,1.52),(.70,.40,.16),M((.30,.45,.40)),(0,0,pi/4),.05)
    for z,c in ((1.70,(.85,.75,.45)),(1.90,(.35,.55,.75))): cyl(P(0,-.46,z),.12,.86,M(c),seg=10,rot=(0,pi/2,pi/4))
    for s in (-1,1): box(P(s*.46,-.44,.72),(.16,.30,.36),M((.36,.22,.13)),(0,0,pi/4),.04)
    shard(P(-.50,-.30,1.14),.07,.30,M((.55,1,.6),2.4),seg=5); shard(P(.52,-.42,1.12),.07,.26,M((1,.45,.8),2.4),seg=5)
    tube([P(.24,.06,.86),P(.44,.22,.92),P(.50,.34,1.00)],.055,M(cl)); w=.10*sin(2*pi*f); tube([P(.50,.34,1.55),P(.50,.34,.10)],.028,M((.40,.26,.15)),6); tube([P(.50,.34,1.55),P(.66,.44,1.52)],.022,M((.40,.26,.15)),6)
    cyl(P(.66+w*.3,.44,1.30),.09,.18,M((1,.80,.35),3.6+pul(f)),seg=8); cyl(P(.66+w*.3,.44,1.42),.11,.05,M(DARK),seg=8)
def cchest(f,d):
    c=(.70,.10,.16); rd=(1,.16,.22); box((0,0,.34),(1.10,.72,.56),M((.13,.10,.15)),bev=.05)
    for x in (-.44,0,.44): box((x,0,.34),(.10,.78,.62),M(c,metal=.3),bev=.02)
    for s in (-1,1):
        for k in range(3): shard((s*.56,-.28+.28*k,.30),.06,.30,M((.55,.50,.58),metal=.4),(0,s*pi/2),seg=4)
    if not d:
        cyl((0,0,.62),.36,1.12,M((.18,.13,.20)),seg=12,rot=(0,pi/2,0))
        for x in (-.44,0,.44): cyl((x,0,.62),.39,.10,M(c,metal=.3),seg=12,rot=(0,pi/2,0))
        for k in range(6): shard((-.40+.16*k,-.37,.60),.035,.16,M((.85,.82,.75)),(pi,0),seg=4)
        sph((0,-.33,.82),.13,M(rd,2.2+2.6*pul(f)),(1,.5,1)); box((0,-.40,.82),(.03,.03,.20),M((.05,.02,.04)),bev=0)
        for k in range(3): a=2*pi*(k/3+f/3); sph((.72*cos(a),.55*sin(a),.55+.35*((f+k/3)%1)),.045,M(rd,4),sub=1)
    else: box((0,.42,.86),(1.10,.10,.62),M((.18,.13,.20)),(-.25,0,0)); sph((0,0,.60),.30,M(rd,1.6),(1.5,.9,.45))
def w_huevo(f,d):
    g=(1,.35,.85); 
    for k in range(7): a=2*pi*k/7; tube([(.85*cos(a),.85*sin(a),.04),(.55*cos(a+.3),.55*sin(a+.3),.22),(.30*cos(a+.5),.30*sin(a+.5),.55)],[.05,.11,.07],M((.34,.16,.36)),6)
    if d:
        for k in range(6): a=k*1.05; shard((.42*cos(a),.42*sin(a),.28),.20,.60,M((.42,.18,.42)),(.8*sin(a),-.8*cos(a)),seg=5)
        sph((0,0,.12),.55,M((.75,1,.3),1.2),(1.2,1.2,.2)); return
    q=1+.05*sin(2*pi*f); sph((0,0,.86),.52*q,M((.46,.20,.48)),(1,1,1.42)); sph((.17,-.17,.98),.40*q,M(g,1.0+1.6*pul(f)),(1,1,1.25)); sph((-.30,-.12,1.12),.24*q,M(g,.8+1.2*pul(f+.3)),(1,1,1.3)); sph((.12,.30,1.12),.24*q,M(g,.8+1.2*pul(f+.6)),(1,1,1.3))
    for k in range(5): a=2*pi*k/5; tube([(.56*cos(a),.56*sin(a),.55),(.50*cos(a+.2),.50*sin(a+.2),1.05),(.14*cos(a+.5),.14*sin(a+.5),1.60)],[.07,.06,.03],M((.30,.12,.34)),6)
def w_nudo(f,d):
    wd=M((.34,.24,.15)); g=(.60,1,.35)
    for k in range(8): a=2*pi*k/8; r=1.0-.18*(k%2); tube([(r*cos(a),r*sin(a),.03),(.55*cos(a+.25),.55*sin(a+.25),.30),(.22*cos(a+.6),.22*sin(a+.6),.75)],[.06,.15,.13],wd,7)
    if d:
        cyl((0,0,.42),.34,.5,M((.24,.18,.13)),r2=.26,seg=9)
        for k in range(5): a=k*1.25; shard((.3*cos(a),.3*sin(a),.6),.09,.36,M((.55,.42,.25)),(.6*sin(a),-.6*cos(a)),seg=4)
        return
    sph((0,0,1.10),.42+.03*pul(f),M(g,1.2+1.8*pul(f)))
    for k in range(6): a=2*pi*k/6+.3; tube([(.30*cos(a),.30*sin(a),.55),(.52*cos(a+.25),.52*sin(a+.25),1.05),(.24*cos(a+.7),.24*sin(a+.7),1.62),(.05*cos(a),.05*sin(a),1.80)],[.11,.09,.07,.03],wd,7)
    for k in range(4): a=2*pi*(k/4)+f*pi/2; box((.75*cos(a),.75*sin(a),1.0+bob(f+k/4,.12)),(.14,.08,.02),M((.75,1,.4),2),(.4,.3,a),0)
def w_faro(f,d):
    st=M((.80,.62,.36)); g=(1,.70,.22); box((0,0,.12),(1.3,1.3,.24),st,bev=.05); box((0,0,.34),(.95,.95,.22),M((.68,.50,.28)),bev=.04)
    if d: box((.1,0,.62),(.55,.55,.5),st,(.1,.2,.3),.05); rock((.6,.35,.18),.24,st,3); rock((-.55,-.4,.16),.2,st,5); return
    cyl((0,0,1.05),.36,1.3,st,r2=.20,seg=4,rot=(0,0,pi/4))
    for z in (.7,1.05,1.4): box((.20,-.20,z),(.22,.05,.06),M(g,3),(0,0,pi/4),0)
    torus((0,0,1.86),.36,.05,M((.95,.75,.30),metal=.5),(.3*sin(2*pi*f),.3*cos(2*pi*f),0)); sph((0,0,1.92),.20,M(g,2.5+2.5*pul(f)))
    for k in range(3): a=2*pi*(k/3+f/3); shard((.62*cos(a),.62*sin(a),1.75+bob(f+k/3,.08)),.06,.24,M(g,2.6),seg=4)
def w_pilar(f,d):
    ic=(.62,.90,1.0)
    for k in range(8): a=k*.8; shard((.62*cos(a),.62*sin(a),.10),.16,.45,M((.80,.95,1),.5),(-.5*sin(a),.5*cos(a)),seg=5)
    if d: 
        for k in range(5): a=k*1.3; shard((.3*cos(a),.3*sin(a),.18),.16,.32,M(ic,.6),(.9*sin(a),.9*cos(a)),seg=5)
        return
    shard((0,0,.95),.50,1.0,M(ic,.45),yaw=.2); shard((.28,.18,.62),.28,.72,M((.45,.78,1),.6),(.15,.2),.5); shard((-.30,-.12,.55),.26,.62,M((.45,.78,1),.6),(-.1,-.25),.9)
    sph((.0,0,1.02),.20,M((.75,1,1),3+3*pul(f))); torus((0,0,1.02),.60,.03,M((.6,.95,1),2.8),(.4*cos(2*pi*f),.4*sin(2*pi*f),0))
def w_valv(f,d):
    ir=M((.34,.30,.31),metal=.5); g=(1,.50,.14); cyl((0,0,.12),.95,.24,ir,seg=8,bev=.05); cyl((0,0,.70),.42,1.0,M((.44,.36,.34),metal=.4),seg=12)
    for z in (.36,.78,1.12): torus((0,0,z),.44,.06,M((.62,.40,.22),metal=.5))
    if d: cyl((0,0,1.25),.40,.12,M(DARK),seg=12); torus((.65,.35,.20),.36,.05,M((.62,.40,.22),metal=.5),(.5,.2,0)); sph((0,0,1.36),.26,M((.8,.95,1),1.0),(1,1,.8)); return
    for k in range(4): a=2*pi*k/4+.4; box((.43*cos(a),.43*sin(a),.58),(.06,.16,.34),M(g,2+2.6*pul(f+k/4)),(0,0,a),0)
    a0=2*pi*f/6; cyl((0,0,1.34),.07,.36,ir,seg=8); torus((0,0,1.52),.46,.06,M((.92,.26,.16)))
    for k in range(3): a=a0+pi*k/3; tube([(.46*cos(a),.46*sin(a),1.52),(-.46*cos(a),-.46*sin(a),1.52)],.035,M((.92,.26,.16)),6)
    sph((0,0,1.56),.12,M(g,4))
def w_astro(f,d):
    go=M((.95,.78,.38),metal=.5); g=(.80,.60,1); cyl((0,0,.10),.60,.20,M(WHITE),seg=10,bev=.04); cyl((0,0,.24),.40,.10,go,seg=10)
    if d: torus((.2,.1,.36),.55,.05,go,(.5,.2,0)); shard((-.3,-.2,.3),.12,.3,M(g,.8),(.8,.4)); return
    z=1.35+bob(f,.06); w=2*pi*f; torus((0,0,z),.68,.045,go,(1.2,0,w/2)); torus((0,0,z),.55,.04,M((.55,.95,1),2.4),(.5*cos(w),.5*sin(w),0)); torus((0,0,z),.42,.035,go,(.4,1.1,-w/2))
    sph((0,0,z),.21,M(g,2.5+2.5*pul(f))); shard((0,0,.48),.09,.30,M(g,2.5),seg=4)
    for k in range(4): a=w/4+2*pi*k/4; sph((.84*cos(a),.84*sin(a),z+bob(f+k/4,.12)),.05,M((1,1,1),5),sub=1)
# nombre: (constructor, fotogramas, ¿estado terminado?, ancho m, alto m, margen inferior m, categoría, colisión)
J={}
def add(n,fn,fr=1,done=False,w=3.2,h=3.6,dn=1.0,cat='prop',col=None): J[n]=(fn,fr,done,w,h,dn,cat,col)
for n,fn,fr,w,h in (('terminal',terminal,6,2.4,3.7),('emitter',emitter,6,2.8,3.8),('core',core,8,3.4,3.9),('node',node,6,2.6,2.6),('spawner',spawner,6,3.4,2.8),('captive',captive,6,2.8,3.2),('anomaly',anomaly,8,3.4,3.0),('wp',wp,6,2.0,2.8),('chest',chest,6,2.4,2.8)): add(n,fn,fr,True,w,h,cat='obj')
for n,fn,fr,w,h in (('supply',supply,6,2.4,3.0),('pad',pad,8,4.8,3.0),('altar',altar,6,3.4,3.6)): add(n,fn,fr,False,w,h,1.4,'obj')
for o,st,sd in (('icor','org',1),('fragmento','cry',2),('ambar','org',3),('obsidiana','cry',4),('cuarzo','cry',5),('hierro','ore',6),('escarcha','cry',7),('savia','org',8),('vidrio','cry',9),('zafiro','cry',10),('rubi','cry',11),('perla','org',12),('oro','ore',13),('cobalto','cry',14),('acero','ore',15),('lagrima','cry',16),('topacio','cry',17),('turquesa','ore',18),('titanio','ore',19),('aurora','cry',20),('azufre','cry',21),('iridio','ore',22),('espora','org',23),('cronita','cry',24)): add('veta_'+o,veta(ORE[o],sd,st),6,True,2.4,2.4,cat='obj')
for d,k in (('d1','org'),('d2','stone'),('d3','stone'),('d4','metal'),('d5','ice'),('d6','wood'),('d7','stone'),('d8','ice'),('d9','metal'),('d10','stone'),('d11','org'),('d12','stone'),('d13','metal'),('d14','ice'),('d15','org'),('d16','metal'),('d17','wood'),('d18','metal')): add('portal_'+d,portal(PORT[d],k),8,False,4.4,4.4,1.4,'obj')
add('tent',tent,1,w=5,h=4.4,dn=1.8,col=(1.7,)); add('contx',cont((.75,.40,.18),'x'),1,w=5,h=5,dn=2.2,col=('box',2.05,.9)); add('contz',cont((.30,.45,.55),'z'),1,w=5,h=5,dn=2.2,col=('box',.9,2.05))
for v in range(3): add('crates%d'%v,crates(v),1,w=3,h=3,dn=1.2,col=(.95,))
add('barx',barrier('x'),1,w=3.4,h=3,dn=1.3,col=('box',1.35,.35)); add('barz',barrier('z'),1,w=3.4,h=3,dn=1.3,col=('box',.35,1.35))
add('radar',radar,8,w=3.4,h=5.4,col=(.95,)); add('flood',flood,1,w=2.2,h=4.2,col=(.4,)); add('reactor',reactor,6,w=4,h=5,dn=1.4,col=(1.5,)); add('cage',cage,1,w=3.4,h=4,dn=1.3,col=(1.1,))
add('sandx',sandbag('x'),1,w=3.4,h=2.4,dn=1.1,col=('box',1.35,.35)); add('sandz',sandbag('z'),1,w=3.4,h=2.4,dn=1.1,col=('box',.35,1.35)); add('genset',genset,4,w=3,h=3,dn=1.1,col=(1.0,)); add('tank',tank,1,w=2.8,h=3.4,col=(1.0,))
add('bunkx',bunker('x'),1,w=5,h=5,dn=2.0,cat='ruin',col=('box',2.05,.42)); add('bunkz',bunker('z'),1,w=5,h=5,dn=2.0,cat='ruin',col=('box',.42,2.05)); add('hsign',holo_sign,4,w=2,h=3.2,col=(.3,))
for i,(s,z) in enumerate(((1,.8),(2,1.1),(3,1.4))): add('stalag%d'%i,stalag(s,z),1,w=3.6,h=5,dn=1.2,cat='rock',col=(.6*z,)); add('icesp%d'%i,icesp(s+10,z),1,w=3.6,h=5,dn=1.2,cat='rock',col=(.7*z,)); add('roots%d'%i,roots(s+20,z*.9),1,w=5.4,h=4.6,dn=1.8,cat='rock',col=(.8*z,)); add('lavarock%d'%i,lavarock(s+30,z*.8),4,w=3.6,h=3,dn=1.3,cat='rock',col=(1.0*z*.8,))
for i in range(2): add('comb%d'%i,comb(40+i,1.0+.3*i),1,w=4.6,h=4.6,dn=1.6,cat='rock',col=(1.2+.3*i,)); add('sarc%d'%i,sarc(i),1,w=3.6,h=3,dn=1.3,cat='ruin',col=('box',1.2,.6)); add('fpillar%d'%i,fpillar(i),4,w=2.8,h=5,cat='ruin',col=(.75,))
add('brazier',brazier,6,w=1.8,h=3,col=(.35,)); add('anvil',anvil,1,w=2.8,h=2.4,col=(.75,))
for n,c in (('cy',(.35,.95,1)),('vi',(.75,.45,1)),('or',(1,.55,.2))): add('pylon_'+n,pylon(c),4,w=1.8,h=3.8,col=(.45,))
add('merc',merc,6,False,3.4,4.2,1.2,'obj'); add('cchest',cchest,6,True,2.8,2.8,cat='obj')
for n,fn in (('huevo',w_huevo),('nudo',w_nudo),('faro',w_faro),('pilar',w_pilar),('valv',w_valv),('astro',w_astro)): add('w_'+n,fn,6,True,3.2,3.9,1.1,'obj')
def main():
    OUT=sys.argv[1]; os.makedirs(OUT,exist_ok=True); only=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else None
    part=[int(v) for v in sys.argv[sys.argv.index('--part')+1].split('/')] if '--part' in sys.argv else (0,1); T=[]
    for n,(fn,fr,done,w,h,dn,cat,col) in J.items():
        for i in range(fr): T.append((n,'%s_%d'%(n,i),fn,i/fr,False,w,h,dn))
        if done: T.append((n,n+'_x',fn,0,True,w,h,dn))
    for d in range(16):
        for i in range(4): T.append(('convoy','convoy_%d_%d'%(d,i),lambda f,dd,y=2*pi*d/16:convoy(f,dd,y),i/4,('yaw',2*pi*d/16),5.0,4.4,1.7))
    T.append(('convoy','convoy_x',lambda f,dd:convoy(0,0,0,True),0,('yaw',pi/8),5.0,4.4,1.7))
    import json; anc={}
    for q,(n,fnm,fn,f,done,w,h,dn) in enumerate(T):
        if q%part[1]!=part[0] or (only and n not in only): continue
        sc=scene(); yaw=None
        if isinstance(done,tuple): yaw=done[1]; done=False
        fn(f,done)
        if yaw is not None:
            for o in bpy.context.scene.objects: o.matrix_world=Matrix.Rotation(yaw,4,'Z')@o.matrix_world
        lights(sc); a=iso_cam(sc,w,h,dn); shot(sc,f'{OUT}/{fnm}.png'); anc[fnm]=a; print(fnm,flush=True)
    json.dump(anc,open(f'{OUT}/anc_{part[0]}.json' if not only else f'{OUT}/anc_only_{part[0]}.json','w'))
if __name__=='__main__': main()
