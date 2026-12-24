# Robots de apoyo de la Biofábrica (bpy procedural, mismas convenciones que mobs.py): VIGÍA (fusil), FILO (espada), BASTIÓN (tanque), ALIVIO (sanador).
# Clips: idle walk hit down (se desploma) rise (se recompone) atk [atk2] skill. 5 direcciones + reflejo.
# uso: python3 bots.py ID[,ID]|all RAWDIR [--part i/n] ...   luego ../enemyfactory/pack.py ID RAWDIR/ID --mirror
import mobs
from mobs import *
from kit import _new
WH=lambda:M((.88,.90,.94),metal=.1,rough=.4); GR=lambda:M((.46,.51,.58),metal=.3,rough=.5); DKK=lambda:M((.13,.15,.20)); OR=lambda:M(ORANGE)
def lum(c,p,e=2.2): return M(c if not p.dead>.6 else tuple(v*.35 for v in c),max(0,e*(1-p.dead)))
_pose=mobs.pose
def pose(c,f):
    p=_pose({'atk':'claw','atk2':'claw2','down':'death'}.get(c,c),f); p.c=c; p.yaw=0.0; p.up=0.0; p.k=0.0; p.pitch=0.0
    if c=='down': p.lay=0; p.cr=ease(.10,.62,f); p.dead=ease(.30,.85,f); p.fl=.35*bump(f,.05,.3,.6)
    if c=='rise': p.lay=0; p.cr=1-ease(.25,.85,f); p.dead=1-ease(.05,.40,f); p.fl=.25*bump(f,.2,.45,.8); p.w=6*f
    if c=='skill': p.k=bump(f,0,.42,.92); p.b=-bump(f,0,.36,.50)+bump(f,.42,.52,.95)
    p.u=max(-p.a,0); p.d=max(p.a,0); p.bu=max(-p.b,0); p.bd=max(p.b,0); return p
mobs.pose=pose
def legs(p,H,hip,m,mj,foot,r=(.10,.085,.07),stride=.26,knee=-.12,toe=.30):
    sq=.50*p.cr*(p.c in('down','rise')); h=H*(1-sq)
    for s in(-1,1):
        st,up=step(p,0 if s>0 else pi,stride,.16); fx=s*(hip+.06+.12*sq); leg(V(s*hip,0,h),V(fx+s*(.04+.16*sq),knee-.16*sq+st*.45,h*.55+up*.7),V(fx,st+.03,.09+up),r,m,mj); box((fx,st-.05,.055+up),(.18,toe,.11),foot,bev=.03)
    return h
def rifleman(p):   # VIGÍA: casco con visor ancho, mochila con antena y fusil largo al hombro
    w=WH(); g=GR(); d=DKK(); o=OR(); cy=lum((.30,.95,1),p,2.2+2*p.gl); H=.80+.015*p.br; dn=p.cr*(p.c in('down','rise')); h=legs(p,H,.15,g,o,w); ln=.10*p.op+.05*p.gl-.10*p.rc+.42*dn; T=lambda x,y,z:V(x,y-ln*z,h+z*(1-.12*dn))
    box(T(0,0,.02),(.40,.28,.20),g,bev=.05); box(T(0,0,.36),(.54,.36,.48),w,(ln*.6,0,0),.09); box(T(0,-.19,.40),(.22,.05,.16),o,(ln*.6,0,0),.02); box(T(0,-.215,.40),(.12,.03,.07),cy,(ln*.6,0,0),0)
    box(T(0,.27,.42),(.40,.22,.46),d,(ln*.6,0,0),.05); tube([T(.14,.30,.62),T(.16,.34,1.18)],[.022,.012],g,5); sph(T(.16,.34,1.20),.035,lum((1,.4,.25),p,3),sub=1); [cyl(T(x,.40,.42),.06,.36,o,seg=8) for x in(-.10,.10)]
    hd=T(0,-.03,.80-.10*dn); box(hd,(.36,.36,.30),w,(ln*.5+.35*dn,0,0),.09); box(hd+V(0,-.17,.01),(.33,.08,.11),d,(ln*.5+.35*dn,0,0),.02); box(hd+V(0,-.215,.01),(.27,.02,.055),cy,(ln*.5+.35*dn,0,0),0); [cyl(hd+V(s*.20,0,0),.075,.06,o,seg=10,rot=(0,pi/2,0)) for s in(-1,1)]
    aim=max(p.gl,.55*p.op,.30 if p.c in('idle','walk') else 0,.6*p.k); rc=.10*p.rc+.16*max(0,p.b)*(p.c=='skill'); gx=V(.10,-.34+rc-.10*aim,h+.30+.20*aim-.34*dn); v=V(-.25+.25*aim-.0,-1,-.42+.42*aim+.06*rc*4-.5*dn).normalized(); q=gx
    L=.86; tube([q-v*.34,q+v*.16],[.075,.075],d,6); tube([q+v*.10,q+v*L],[.042,.036],g,7); tube([q+v*(L-.12),q+v*(L+.05)],[.062,.062],o,7); box(q+v*.06+V(0,0,.11),(.06,.24,.07),d,bev=.01); sph(q+v*.05+V(0,-.10,.12),.035,cy,sub=1); tube([q-v*.34,q-v*.52+V(0,0,-.05)],[.08,.06],w,6); box(q+v*.12+V(0,0,-.13),(.07,.10,.18),o,bev=.01)
    if p.c=='skill': sph(q+v*(L+.10),.05+.13*p.bu,lum((.45,1,1),p,3.5),sub=2)
    for s,t in((1,q-v*.10+V(.02,0,-.05)),(-1,q+v*.34+V(-.02,0,-.04))): sh=T(s*.33,-.02,.50); el=sh.lerp(t,.5)+V(s*.14,.06,-.15); leg(sh,el,t,[.075,.065,.06],g,o); sph(sh,.13,w,(1,1,.9),2); sph(t,.07,d,sub=1)
def blade(p):   # FILO: esbelto, patas de zancada, cresta, bufanda de luz y hoja de energía
    w=WH(); g=GR(); d=DKK(); r_=M((.86,.24,.28)); en=lum((1,.42,.62),p,2.6+1.4*max(p.d,p.bd)); cy=lum((1,.55,.70),p,2.4); H=.92+.02*p.br; dn=p.cr*(p.c in('down','rise')); h=legs(p,H,.12,d,w,r_,(.105,.075,.06),.34,-.16,.26)
    spn=p.c=='skill'; ln=.22*p.d+.16*p.bd*(not spn)-.10*p.u+.16+.50*dn; T=lambda x,y,z:V(x,y-ln*z,h+z*(1-.12*dn))
    tube([T(0,0,-.02),T(0,.01,.18),T(0,-.01,.44),T(0,0,.58)],[.17,.13,.23,.12],d,9); poly([(-.24,.0),(-.15,-.30),(.15,-.30),(.24,.0),(.12,.10),(-.12,.10)],.13,w,-.06,(pi/2-ln,0,0),T(0,-.15,.52),.02); sph(T(0,-.24,.36),.055,cy,(1,.6,1),2)
    hd=T(0,-.05,.76-.08*dn); tube([hd+V(0,.14,.02),hd+V(0,0,.03),hd+V(0,-.16,-.03)],[.12,.17,.07],w,8); [web([hd+V(s*.05,-.12,.14),hd+V(s*.07,.10,.27),hd+V(s*.12,.38,.22),hd+V(s*.10,.12,.06)],r_) for s in(-1,1)]; box(hd+V(0,-.15,.02),(.25,.07,.05),cy,bev=0)
    sw=sin(p.w)*(.10 if p.c in('idle','walk') else .04)
    for s in(-1,1): tube([T(s*.05,.10,.60),T(s*.10+sw*.5,.36,.52-.10*dn),T(s*.14+sw,.66+.10*p.stp,.40+.14*p.stp-.24*dn),T(s*.16+sw*1.6,.94+.16*p.stp,.30+.24*p.stp-.30*dn)],[.05,.05,.04,.006],r_,5)
    a=p.d if p.c!='atk2' else p.bd; u=p.u if p.c!='atk2' else p.bu; m=-1 if p.c=='atk2' else 1
    if spn: th=-1.1; ha=V(.62,-.10,h+.42); v=V(1,-.12,-.05).normalized()
    else:
        th=1.9*u-1.9*a; ha=T(.20+.30*sin(th*.6)*m*(u+a>0),-.40-.10*a,.34+.24*u-.10*a); v=V(sin(th)*m,-cos(th)*max(u+a,.0)-.35,.95*u+.10-.25*a+(.62 if u+a<.05 else 0)-1.2*dn).normalized()
    tube([ha-v*.14,ha+v*.08],[.03,.03],d,6); box(ha+v*.10,(.17,.07,.07),r_,bev=.01); poly_b(ha+v*.13,v,1.12*(1-.75*p.dead*(p.c in('down','rise'))),en)
    sh=T(.25,0,.48); leg(sh,sh.lerp(ha,.5)+V(.10,.08,-.10),ha,[.075,.065,.06],d,w); sph(sh,.13,w,(1,1,.85),2); sh=T(-.25,0,.48); h2=T(-.42-.10*u,-.02+.20*a-.20*u,.14+.20*u) if not spn else V(-.60,.05,h+.36); leg(sh,sh.lerp(h2,.5)+V(-.08,.06,0),h2,[.075,.065,.06],d,w); sph(sh,.13,w,(1,1,.85),2)
def poly_b(a,v,L,m):   # hoja plana de doble filo a lo largo de v
    s=v.cross(V(0,0,1)); s=s.normalized() if s.length>.1 else V(1,0,0); n=v.cross(s); bm=bmesh.new(); R_=[(0,.045),(.12,.065),(.80,.05),(1,.002)]; rg=[[bm.verts.new(a+v*L*t+s*q),bm.verts.new(a+v*L*t+n*q*.6),bm.verts.new(a+v*L*t-s*q),bm.verts.new(a+v*L*t-n*q*.6)] for t,q in R_]
    for x,y in zip(rg[:-1],rg[1:]): [bm.faces.new((x[k],x[(k+1)%4],y[(k+1)%4],y[k])) for k in range(4)]
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return _new(bm,m)
def tank(p):   # BASTIÓN: mole con orugas, cabina hundida, escudo torre y puño
    w=WH(); g=GR(); d=DKK(); o=M((.95,.70,.18)); cy=lum((.45,.80,1),p,2.2+1.6*p.k); dn=p.cr*(p.c in('down','rise')); H=.50+.015*p.br-.12*dn; ln=.16*p.d-.10*p.u+.12*p.bd+.20*dn; T=lambda x,y,z:V(x,y-ln*z,H+z*(1-.22*dn))
    for s in(-1,1):   # orugas
        box((s*.52,0,.26),(.32,1.16,.44),d,bev=.14); box((s*.52,0,.30),(.35,.72,.20),o,bev=.04); [box((s*.52,-.50+.14*((k+p.f*p.stp*4)%8),.49),(.34,.06,.05),g,bev=0) for k in range(8)]; [cyl((s*.70,y,.24),.13,.04,g,seg=10,rot=(0,pi/2,0)) for y in(-.34,0,.34)]
    box(T(0,0,.06),(.74,.80,.30),g,bev=.08); box(T(0,0,.55),(1.06,.82,.72),w,(ln*.6,0,0),.16); box(T(0,-.40,.50),(.62,.10,.34),d,(ln*.6,0,0),.04); [box(T(0,-.46,.40+.10*k),(.50,.03,.035),o,(ln*.6,0,0),0) for k in range(3)]
    hd=T(0,-.24,.96-.10*dn); box(hd,(.44,.40,.28),g,(ln+.3*dn,0,0),.08); box(hd+V(0,-.20,.02),(.34,.05,.09),cy,(ln+.3*dn,0,0),.01); [cyl(T(s*.30,.42,.80),.09,.40,d,seg=8) for s in(-1,1)]; [sph(T(s*.30,.42,1.02),.06,lum((1,.55,.2),p,2.4),sub=1) for s in(-1,1)]
    for s in(-1,1): sph(T(s*.66,0,.78),.27,w,(1,1,.95),2); torus(T(s*.66,0,.70),.25,.05,o,(0,0,0),18,6)
    # escudo (izquierda): en guardia, embiste o se clava en el suelo
    f=.62*p.d-.12*p.u+.22*p.k; sc=V(-.40+.18*p.d+.30*p.k,-.74-f,.86-.10*p.u-.24*dn-.10*p.bd); yw=-.32+.32*max(p.d,p.k); [leg(T(-.66,0,.72),T(-.80,-.26,.42),sc+V(0,.10,0),[.13,.12,.11],g,o)]
    mt=Matrix.Translation(sc)@Matrix.Rotation(yw,4,'Z')@Matrix.Rotation(-.08+.9*dn,4,'X'); old=set(bpy.context.scene.objects)
    poly([(-.42,-.70),(.42,-.70),(.50,.30),(.34,.74),(-.34,.74),(-.50,.30)],.10,w,-.05,(pi/2,0,0),(0,0,0),.03); poly([(-.30,-.54),(.30,-.54),(.36,.24),(.24,.56),(-.24,.56),(-.36,.24)],.04,o,.05,(pi/2,0,0),(0,0,0),.01); torus((0,-.11,.02),.20,.045,cy,(pi/2,0,0),20,6); box((0,-.11,.02),(.08,.03,.26),cy,bev=0)
    for q in bpy.context.scene.objects:
        if q not in old: q.matrix_basis=mt@q.matrix_basis
    ha=T(.78,-.42-.10*p.bd+.10*p.stp*sin(p.w),.36+.52*p.bu-.30*p.bd); leg(T(.66,0,.72),T(.90,-.10,.48+.3*p.bu),ha,[.13,.12,.11],g,o); box(ha+V(0,-.06,-.02),(.30,.32,.30),d,bev=.06); [box(ha+V(-.10+.10*k,-.23,.02),(.08,.08,.20),w,bev=.02) for k in range(3)]
def medic(p):   # ALIVIO: esfera flotante con aro, dos brazos finos, cruz de luz y faldón de aletas
    w=WH(); g=GR(); d=DKK(); gn=lum((.40,1,.62),p,2.2+2.2*max(p.k,p.gl)); m=M((.30,.72,.60)); dn=p.cr*(p.c in('down','rise')); fl=.06*sin(p.w) if p.c in('idle','walk') else 0; z=.98+fl+.16*p.k-.60*dn; ln=.10*p.stp-.08*p.rc+.35*dn; T=lambda x,y,q:V(x,y-ln*q-.0,z+q)
    sph(T(0,0,0),.40,w,(1,1,.96),3); torus(T(0,0,-.02),.405,.035,m,(ln,0,0),30,6); sph(T(0,-.22,.03),.25,d,(1,.80,.72),3); e=.055 if not p.dead>.6 else .012
    for s in(-1,1): box(T(s*.10,-.42,.05),(.06,.03,e*2),gn,bev=0)
    box(T(0,-.36,-.21),(.07,.10,.20),gn,(-.5,0,0),0); box(T(0,-.36,-.21),(.20,.10,.07),gn,(-.5,0,0),0)
    for k in range(5): a=pi*(.18+.16*k)+0; q=T(.27*cos(2*pi*k/5+.3),.27*sin(2*pi*k/5+.3),-.30); tube([q,q+V(q.x*.18,.10*p.stp+.04*sin(p.w+k),-.20),q+V(q.x*.05,.26*p.stp+.08*sin(p.w+k),-.42+.25*dn)],[.085,.07,.012],m if k%2 else w,6)
    cyl(T(0,.02,-.36),.15,.14,g,.22,12); (sph(T(0,.02,-.50),.12,gn,(1,1,.6),2) if dn<.5 else 0)
    rr=.34+.42*p.k; hz=.56+.10*p.k-.16*dn; torus(T(0,0,hz),rr,.032,gn,(.25*(1-p.k)+.4*dn,.1*sin(p.w),0),32,6); tube([T(0,.10,.36),T(0,.10,hz+.04)],.02,g,4)
    for s in(-1,1):
        sh=T(s*.40,0,.06); u=p.k; c=p.gl if s>0 else .3*p.gl; ha=sh+V(s*(.20+.22*u)-s*.16*c,-.18-.26*c+.10*p.rc*c-.08*u,-.20+.66*u+.22*c+.03*sin(p.w+s)-.1*dn); leg(sh,sh.lerp(ha,.5)+V(s*.10,.05,-.06),ha,[.05,.042,.04],g,m); sph(sh,.085,m,sub=2); [tube([ha,ha+V(s*.05*k,-.07,.02+.03*u),ha+V(s*.03*k,-.13,.05+.05*u)],[.03,.025,.012],w,5) for k in(-1,0,1)]
        if max(c,u)>.05: sph(ha+V(0,-.16,.10+.06*u),.04+.09*max(c,u),gn,sub=2)
BOTS={'bot_rifle':(rifleman,'rif','x',0,.9,.3),'bot_sword':(blade,'spa','x',0,.9,.3),'bot_tank':(tank,'tan','x',0,.8,.4),'bot_medic':(medic,'med','x',0,.9,.3)}
CM={'idle':(6,7,1),'walk':(8,11,1),'hit':(3,10,0),'down':(8,10,0),'rise':(8,10,0)}
RL={'rif':{'shoot':(12,13,0),'skill':(12,11,0)},'spa':{'atk':(9,16,0),'atk2':(9,16,0),'skill':(12,16,0)},'tan':{'atk':(9,13,0),'skill':(12,11,0)},'med':{'shoot':(12,13,0),'skill':(14,11,0)}}
MOBS.clear(); MOBS.update(BOTS); mobs.clips=lambda i:{**CM,**RL[MOBS[i][1]]}
_place=mobs.place
def place(i,p):   # el espadachín gira sobre sí mismo en su habilidad
    m=_place(i,p); return Matrix.Rotation(-2*pi*ease(.12,.86,p.f),4,'Z')@m if i=='bot_sword' and p.c=='skill' else m
mobs.place=place
if __name__=='__main__': mobs.main()
