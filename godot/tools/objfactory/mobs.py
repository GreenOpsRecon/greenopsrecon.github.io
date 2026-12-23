# Criaturas propias de las zonas 2-6 (bpy procedural), 3 por zona: cuerpo a cuerpo (rol alien), tirador (rol mech) y pesado (rol golem).
#   2 bosque: mantis, mush, boar · 3 Sahir: worm, anub, scarab · 4 Nivara: wolf, wisp, yeti · 5 Pyraxis: salam, boiler, tort · 6 Aetheris: manta, eye, astro
# Guardianes de mazmorra: fund (d4), ent (d6), rey (d12), campa (d14), molde (d16), reloj (d18).
# Cada función monta el modelo en la pose `p` (ver pose()); los clips de derribo (air, land, rise) y la muerte giran el cuerpo entero alrededor de su centro (LAY).
# Se renderizan 5 direcciones (S SE E NE N); el juego refleja las otras 3 (meta "mirror").
# uso: python3 mobs.py ID[,ID] RAWDIR [--part i/n] [--only clip,...] [--dirs S,E] [--frames 0,4]   luego: python3 ../enemyfactory/pack.py ID RAWDIR/ID --mirror
from kit import *
from kit import _new
import json
import numpy as np
BASE={'idle':(6,7,1),'walk':(8,10,1),'alert':(8,9,0),'hit':(3,10,0),'death':(10,10,0),'air':(6,12,0),'land':(5,12,0),'rise':(8,12,0)}
ROLE={'alien':{'claw':(9,14,0),'claw2':(9,15,0),'pounce':(12,13,0)},'mech':{'shoot':(12,12,0),'punch':(9,13,0)},'golem':{'swipe':(11,12,0),'smash':(13,12,0),'cannon':(12,11,0)},'guard':{'swipe':(12,13,0),'smash':(14,13,0),'cannon':(12,11,0)}}
SIZE=int(os.environ.get("MOB_SIZE",320)); PPM=62.0; PIVY=228+(SIZE-320)//2   # MOB_SIZE=400 para los que levantan armas largas
def ease(a,b,t): t=max(0,min(1,(t-a)/(b-a))); return t*t*(3-2*t)
def bump(t,a,b,c): return ease(a,b,t)*(1-ease(b,c,t))
class Pose: pass
def pose(c,f):
    """w fase, br respiración, stp andar, a golpe 1 (-1 preparado .. 1 golpe), b golpe 2, op amenaza, gl carga, rc retroceso de disparo, cr agachado, sx estirado en el salto, fl pataleo, dead apagado"""
    p=Pose(); p.c=c; p.f=f; p.w=2*pi*f; p.br=sin(p.w) if c in('idle','walk') else 0; p.stp=c=='walk'; p.a=p.b=p.op=p.gl=p.rc=p.cr=p.sx=p.fl=p.dead=0.0; p.pitch=0.0; p.lay=0.0
    s=lambda h:-bump(f,0,h*.62,h-.03)+bump(f,h*.70,h+.01,1)
    if c=='alert': p.op=bump(f,0,.45,1)
    if c in('claw','punch'): p.a=s(.5); p.pitch=.16*max(p.a,0)-.08*max(-p.a,0)
    if c=='claw2': p.b=s(.5); p.pitch=.16*max(p.b,0)-.08*max(-p.b,0)
    if c=='swipe': p.a=s(.52)
    if c=='smash': p.b=-bump(f,0,.42,.56)+bump(f,.47,.59,1); p.cr=.5*bump(f,.5,.62,1); p.op=bump(f,.05,.4,.6)
    if c=='pounce': p.cr=bump(f,0,.22,.32)+.8*bump(f,.68,.76,1); p.sx=bump(f,.26,.45,.74); p.b=p.a=-bump(f,.05,.45,.66)+bump(f,.6,.73,1); p.pitch=-.30*bump(f,.24,.36,.52)+.30*bump(f,.48,.66,.80)
    if c=='shoot': p.gl=bump(f,0,.33,.9); p.rc=sum(bump(f,t-.045,t+.02,t+.12) for t in(.36,.5,.64)); p.op=.5*p.gl
    if c=='cannon': p.gl=bump(f,0,.46,.85); p.rc=bump(f,.47,.54,.9); p.op=.6*p.gl; p.cr=.35*bump(f,.1,.45,.7)
    if c=='hit': p.fl=.5*sin(pi*f); p.pitch=-.24*sin(pi*f)
    if c=='air': p.fl=1; p.w=2*pi*f*1.5; p.lay=.22+.70*ease(0,1,f)
    if c=='land': p.lay=1; p.fl=.8*(1-f); p.w=5*f
    if c=='rise': p.lay=1-ease(.12,.68,f); p.fl=.6*bump(f,0,.3,.6); p.cr=.75*bump(f,.25,.62,1); p.w=6*f
    if c=='death': p.lay=.94*ease(.18,.66,f); p.dead=ease(.35,.95,f); p.fl=bump(f,.05,.4,.75); p.cr=.4*bump(f,0,.2,.5); p.w=5*f
    p.u=max(-p.a,0); p.d=max(p.a,0); p.bu=max(-p.b,0); p.bd=max(p.b,0); return p
def V(*a): return Vector(a)
def step(p,ph,L,H): return (L*sin(p.w+ph)*p.stp+.5*L*sin(p.w*2+ph*2.3)*p.fl, max(0,cos(p.w+ph))*H*p.stp+abs(sin(p.w+ph*1.7))*H*1.3*p.fl)
def leg(h,k,f,r,m,mj=None): tube([h,k,f],r,m,7); (sph(k,r[1]*1.12,mj,sub=2) if mj else 0)
def web(pts,m): bm=bmesh.new(); bm.faces.new([bm.verts.new(q) for q in pts]); return _new(bm,m)
def fang(a,d,r,m,s=5): a=V(*a); d=V(*d); return tube([a,a+d*.55,a+d],[r,r*.7,.006],m,s)
# ---------------------------------------------------------------- ZONA 2 · BOSQUE
def mantis(p):
    LF=M((.34,.62,.24)); LF2=M((.58,.80,.30)); BK=M((.40,.28,.18)); AM=M((1,.72,.2),2.4*(1-p.dead)); TH=M((.82,.76,.55)); H=.78+.03*p.br-.34*p.cr+.06*p.sx
    for s in(-1,1):
        for k in range(2):
            st,up=step(p,k*pi+(pi if s>0 else 0),.20,.18); y=-.02+.38*k; fx=s*(.62+.10*k); leg(V(s*.10,y,H-.04),V(s*.42,y+st*.4+(k-.4)*.12,H+.34),V(fx,y+st+(k-.4)*.38,.03+up),[.065,.05,.018],BK,LF)
    for k in range(5): r=[.17,.22,.23,.17,.08][k]; sph((0,.18+.22*k,H+.02+.05*k*(1+p.op*.6)+.03*sin(p.w+k*.7)),r,LF if k%2 else LF2,(1,.85,.72),2)   # abdomen
    for s in(-1,1):   # élitros de hoja
        o=.10+.55*p.op+.45*p.sx+.35*p.fl; b=V(s*.08,.10,H+.17); t=b+V(s*(.18+.62*o),.92,.10+.42*o); m1=b+V(s*(.30+.45*o),.42,.16+.36*o); web([b,m1,t,b+V(s*.04,.55,.06)],LF2); tube([b,m1.lerp(t,.45),t],[.03,.025,.008],BK,5)
    ch=V(0,-.34-.10*p.d,H+.52-.10*p.d+.10*p.op); tube([V(0,.10,H),V(0,-.12,H+.20),ch],[.15,.13,.12],LF,9); [fang((0,-.02-.12*k,H+.20+.13*k),(0,.16,.12),.04,TH) for k in range(3)]
    hd=ch+V(0,-.12,.18); sph(hd,.155,LF2,(1.25,.8,.8),2); fang(hd+V(0,-.06,-.04),(0,-.10,-.16),.07,BK)
    for s in(-1,1): sph(hd+V(s*.15,-.04,.04),.085,AM,(.9,1,1.25),2); tube([hd+V(s*.05,-.02,.10),hd+V(s*.16,-.18,.42),hd+V(s*(.30+.08*sin(p.w)),-.02,.62)],[.022,.016,.006],BK,4)
    for s,u,d in((-1,p.u,p.d),(1,p.bu,p.bd)):   # guadañas-hoja
        u=max(u,.7*p.op); sh=ch+V(s*.12,0,-.02); el=sh+V(s*(.26+.10*u-.14*d),-.12-.34*d+.05*u,-.10+.46*u+.12*d); wr=el+V(-s*(.02+.30*d-.12*u),-.28-.34*d,.26+.16*u-.26*d); leg(sh,el,wr,[.075,.07,.06],LF,LF2)
        v=V(-s*.30*d,-.42-.42*d,-.66+.55*u+.30*d).normalized(); tube([wr,wr+v*.28+V(0,-.05,.07),wr+v*.62+V(0,-.02,.05),wr+v*.86],[.06,.085,.055,.005],LF2,6); [fang(wr+v*(.16+.17*k),V(s*-.02,.10,-.10),.03,TH,4) for k in range(3)]
def mush(p):
    CP=M((.82,.26,.24)); CP2=M((.95,.48,.36)); ST=M((.90,.84,.70)); DK=M((.34,.22,.24)); GL=M((.65,1,.45),(1.6+1.6*p.gl)*(1-p.dead)); BK=M((.42,.30,.22)); H=.42+.03*p.br-.18*p.cr
    for k in range(5):
        a=2*pi*k/5+.3; st,up=step(p,k*2.5,.14,.14); f=V(.42*cos(a),.36*sin(a)+st,.04+up); tube([V(.16*cos(a),.14*sin(a),H),V(.36*cos(a),.31*sin(a)+st*.5,H*.62+up),f,f+V(.14*cos(a),.12*sin(a),-.01)],[.11,.09,.06,.015],BK,6)
    ln=-.22*p.d+.10*p.u-.05*p.gl+.10*p.rc; T=lambda x,y,z:V(x,y+ln*z*1.6,H+z*(1+.10*p.gl-.10*p.rc))
    tube([T(0,0,-.10),T(0,0,.12),T(0,-.01,.38),T(0,0,.62)],[.27,.33,.29,.24],ST,12); torus(T(0,0,.50),.30,.05,CP2,(0,0,0),20,6)
    r=.62*(1+.06*p.gl-.05*p.rc); c=T(0,0,.66); sph(c,r,CP,(1.08,1.04,.62),3); torus(c+V(0,0,-.05),r*.96,.075,CP2,(0,0,0),28,7,(1.08,1.04,1)); sph(c+V(0,0,-.10),r*.86,DK,(1.05,1,.25),2)
    for k in range(9): a=k*2.4; q=.30+.16*(k%4); z=max(0,1-q*q)**.5; sph(c+V(r*1.06*q*cos(a),r*1.02*q*sin(a),r*.62*z),.085+.03*(k%3==0)+.02*p.gl,GL if k%2 else ST,(1,1,.6),2)
    e=T(0,-.30,.30); sph(e+V(0,.02,-.02),.13+.05*p.gl-.03*p.rc,DK,(1,.6,1),2); sph(e+V(0,-.02,-.02),.08+.05*p.gl,GL,(1,.6,1),2)
    for s in(-1,1):
        sph(T(s*.17,-.25,.42),.05,GL,(1,.7,1.2),2); g=.6*p.op+.8*p.u; h=T(s*.28,-.02,.28); tube([h,h+V(s*(.26-.10*p.d),-.06-.30*p.d,-.04+.40*g),h+V(s*(.36-.24*p.d),-.18-.56*p.d,-.18+.80*g+.10*p.d)],[.07,.06,.075],BK,6); sph(h+V(s*(.36-.24*p.d),-.18-.56*p.d,-.18+.80*g+.10*p.d),.10,CP2,sub=2)
    for k,(x,y,q) in enumerate(((.42,.26,.16),(-.40,.30,.13),(.30,-.36,.11))): b=T(x*.72,y*.72,.02); tube([b,b+V(0,0,.12)],[.03,.03],ST,5); sph(b+V(0,0,.14),q*.8,CP,(1,1,.6),2)
def boar(p):
    FU=M((.38,.30,.24)); FU2=M((.50,.40,.30)); MS=M((.40,.62,.28)); ST=M((.52,.55,.58)); BN=M((.94,.90,.78)); GL=M((.55,1,.40),(2+1.5*p.gl)*(1-p.dead)); DK=M((.20,.16,.16)); H=.98+.03*p.br-.26*p.cr+.05*p.rc; re=.55*p.bu; P=lambda x,y,z:V(x,y+re*.25*z,H+z+re*(-y)*1.0)
    for s in(-1,1):
        for k in range(2):
            y=-.62+1.22*k; st,up=step(p,k*pi+(0 if s>0 else pi),.30,.24); up+=re*.62*(k==0); fy=y+st-re*.30*(k==0); leg(P(s*.40,y,-.05),V(s*.56,(y+fy)/2-.12+.22*k,H*.46+up*.8),V(s*.52,fy,.12+up),[.25,.17,.15],FU,None); cyl((s*.52,fy-.03,.07+up),.17,.14,DK,.15,8)
    sph(P(0,.42,.02),.62,FU,(.98,1.18,.92),3,.05,1); sph(P(0,-.34,.16),.74,FU2,(1.02,1.0,.98),3,.05,2); sph(P(0,.06,.44),.60,MS,(.92,1.35,.52),3,.08,3)
    for k in range(6): rock(P((-1)**k*.26*(k%3>0),-.62+.27*k,.72-.05*abs(k-2)),.25-.02*k,ST,k+4)
    for k in range(5): shard(P((-1)**k*.18,-.46+.26*k,.82),.075+.02*p.gl,.36+.18*p.gl-.10*p.rc,GL,((-1)**k*.2,.35),k,5)
    hx=.62*(p.d-p.u); hz=.10*p.op-.18*p.cr+.35*p.u*0; hd=P(hx*.55,-1.08-.12*p.d,.02+hz); yaw=hx*.8; Q=lambda x,y,z:hd+V(x*cos(yaw)-y*sin(yaw)*-1*0+(-y)*sin(yaw),y*cos(yaw)+x*sin(yaw)*0,z)
    tube([P(0,-.60,.14),hd+V(0,.10,.04),Q(0,-.42,-.12),Q(0,-.66,-.16)],[.56,.44,.27,.21],FU2,11); cyl(Q(0,-.72,-.16),.20,.08,DK,seg=10,rot=(pi/2,0,yaw))
    for s in(-1,1):
        sph(Q(s*.25,-.30,.16),.062,GL,(1,.8,.9),2); tube([Q(s*.20,-.46,-.24),Q(s*.46,-.62,-.24),Q(s*.56,-.80,.02),Q(s*.48,-.96,.30)],[.10,.10,.075,.008],BN,7); tube([Q(s*.16,-.60,-.28),Q(s*.28,-.74,-.18),Q(s*.30,-.80,.02)],[.06,.05,.006],BN,6)
        fang(Q(s*.28,.02,.30),(s*.22,.06,.24),.11,FU,5); [fang(P(s*.62,-.40+.34*k,.18),(s*.26,.10,.14),.05,MS,5) for k in range(3)]
    tube([P(0,1.10,.10),P(.10*sin(p.w),1.32,.22),P(.2*sin(p.w),1.42,.02)],[.06,.04,.05],FU,6)
# ---------------------------------------------------------------- ZONA 3 · SAHIR
def worm(p):
    SK=M((.86,.62,.36)); SK2=M((.68,.42,.24)); PL=M((.96,.82,.55)); MO=M((.66,.16,.18)); BN=M((.98,.93,.80)); GL=M((1,.62,.15),2.2*(1-p.dead)); e=max(p.u,p.bu,.6*p.op); d=max(p.d,p.bd); sd=(p.d-p.u)*.45-(p.bd-p.bu)*.45
    am=.20 if not p.stp else .30; hz=1.18+.04*p.br+.28*e-.55*d-.50*p.cr-.55*p.sx*0; fy=-.10-.70*d-.45*p.sx+.18*e; A=[]
    for k in range(7): q=k/6; A.append(V(am*sin(q*4.6-p.w*(1 if p.stp else .5)-p.fl*3)*(1-.35*q),1.25-1.20*q+.30*p.sx*(1-q),.13+.20*sin(q*pi/2)))
    A+= [V(sd*.25,-.02+fy*.15,.62*(1-.3*p.cr)),V(sd*.70,.02+fy*.45,.45+hz*.55),V(sd,-.12+fy,hz+.08)]; R=[.05,.12,.17,.21,.25,.28,.30,.31,.29,.27]; fn=[]; rr=[]
    for k in range(len(A)-1):
        a,b,c,g=A[max(k-1,0)],A[k],A[k+1],A[min(k+2,len(A)-1)]
        for j in range(3): t=j/3; fn.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-g)*t*t+(3*b-a-3*c+g)*t**3)); rr.append(R[k]*(1-t)+R[k+1]*t)
    fn.append(A[-1]); rr.append(R[-1])
    for q,r in zip(fn,rr): q.z=max(q.z,r*.9)
    tube(fn,rr,SK2,11)
    for k in range(1,len(fn)-1):
        dr=(fn[k+1]-fn[k-1]).normalized(); up=V(0,0,1)-dr*dr.z; up=up.normalized() if up.length>.4 else V(0,1,0); sph(fn[k]+up*rr[k]*.24,rr[k]*.92,SK if k%2 else PL,(1,1,1),2); (sph(fn[k]+up*rr[k]*1.08,.05,GL,sub=1) if k%4==0 else 0)
    h=A[-1]; dr=V(sd*.4,-1,-.12-.35*d+.25*e).normalized(); up=V(0,0,1); up=(up-dr*dr.z).normalized(); sx=dr.cross(up); Q=lambda x,y,z:h+sx*x+dr*y+up*z; op=.32+.85*max(e,p.sx,.5*p.fl)-.25*d
    sph(h,.33,SK,(1,1,1),3); sph(Q(0,.18,0),.23,MO,(1,1,1),2); sph(Q(0,.26,0),.10,GL,sub=2)
    for k in range(4): a=pi/4+k*pi/2; c,s=cos(a),sin(a); tube([Q(.20*c,.10,.20*s),Q((.30+.24*op)*c,.38,(.30+.24*op)*s),Q((.10+.36*op)*c,.74,(.10+.36*op)*s)],[.15,.11,.012],PL,7); [fang(Q((.24+.20*op)*c,.34+.15*j,(.24+.20*op)*s),(-sx*c-up*s)*.13,.035,BN,4) for j in range(2)]
    for k in range(8): a=k*pi/4; fang(Q(.17*cos(a),.24,.17*sin(a)),dr*.12-(sx*cos(a)+up*sin(a))*.05,.028,BN,4)
def human(p,H,m,mj,hip=.17,leg_r=(.12,.09,.08),stride=.26):
    """piernas de bípedo; devuelve T(x,y,z) del torso (z sobre la cadera)"""
    ln=.20*p.d-.12*p.u-.05*p.rc-.10*p.op
    for s in(-1,1): st,up=step(p,0 if s>0 else pi,stride,.18); fx=s*(hip+.05); leg(V(s*hip,0,H),V(fx+s*.03,-.10+st*.45,H*.52+up*.7),V(fx,st+.02,.07+up),leg_r,m,mj); box((fx,st-.07,.05+up),(.17,.32,.10),mj,bev=.02)
    return lambda x,y,z:V(x,y-ln*z,H+z)
def anub(p):
    ST=M((.36,.34,.40)); ST2=M((.52,.48,.50)); GD=M((1,.76,.28)); TQ=M((.2,.95,.85),(1.6+2*p.gl)*(1-p.dead)); CL=M((.92,.86,.74)); BL=M((.16,.50,.62)); H=.78+.02*p.br-.20*p.cr; T=human(p,H,ST,GD)
    poly([(-.24,-.17),(.24,-.17),(.28,.17),(-.28,.17)],-.40,CL,c=T(0,0,.06)); box(T(0,-.20,-.16),(.14,.04,.52),BL,bev=.01); box(T(0,-.22,.03),(.46,.08,.09),GD)
    tube([T(0,0,.02),T(0,0,.28),T(0,0,.56),T(0,0,.66)],[.20,.20,.30,.14],ST,10); torus(T(0,-.01,.58),.25,.075,GD,(.15,0,0),22,7); torus(T(0,-.02,.53),.31,.04,BL,(.18,0,0),22,6); sph(T(0,-.27,.40),.07,TQ,(1,.6,1),2)
    hd=T(0,-.06,.86+.02*p.br); sph(hd,.17,ST,(.9,1.05,1),2); tube([hd+V(0,-.10,-.01),hd+V(0,-.28,-.05),hd+V(0,-.46,-.07)],[.13,.09,.05],ST,8); sph(hd+V(0,-.46,-.05),.045,GD,sub=1); web([hd+V(-.16,.02,.10),hd+V(-.24,.10,-.26),hd+V(.24,.10,-.26),hd+V(.16,.02,.10)],BL)
    for s in(-1,1): sph(hd+V(s*.09,-.14,.05),.035,TQ,sub=1); tube([hd+V(s*.09,.02,.10),hd+V(s*.13,.03,.32),hd+V(s*.10,-.02,.52)],[.065,.055,.008],ST,6); tube([hd+V(s*.09,-.02,.14),hd+V(s*.125,-.02,.34)],[.03,.02],GD,5); tube([hd+V(s*.17,-.02,.02),hd+V(s*.20,-.06,-.32)],[.07,.05],GD,6)
    sr=T(.33,0,.52); el=sr+V(.10-.05*p.d,-.10-.18*max(p.gl,p.d)+.20*p.u,-.22+.10*p.gl+.22*p.u); ha=el+V(-.02,-.24-.10*p.gl-.22*p.d+.05*p.rc,.04+.10*p.gl+.12*p.u); leg(sr,el,ha,[.095,.08,.07],ST,GD); torus(ha.lerp(el,.4),.085,.025,GD,(pi/2,0,0),12,5)
    v=V(.04,-.15-.62*p.gl-1.1*p.d+.5*p.u,1-.35*p.gl-.35*p.d).normalized(); a=ha-v*.62; b=ha+v*.72; tube([a,b],.035,GD,6); torus(b+v*.16,.15,.035,GD,(pi/2,0,0),18,6); sph(b+v*.16,.10+.05*p.gl-.03*p.rc,TQ,sub=2); [fang(b+v*.05+V(s*.10,0,0),V(s*.16,0,.16),.04,GD) for s in(-1,1)]
    sl=T(-.33,0,.52); el=sl+V(-.14,-.02-.10*p.gl,-.20+.22*p.op); ha=el+V(.04,-.22-.12*p.gl,.02+.24*p.op); leg(sl,el,ha,[.095,.08,.07],ST,GD); sph(ha,.08,ST2,sub=2)
def scarab(p):
    SH=M((.14,.52,.62)); SH2=M((.20,.72,.74)); GD=M((1,.74,.24)); DK=M((.22,.18,.26)); GL=M((1,.80,.25),(1.8+2*p.gl)*(1-p.dead)); H=.74+.03*p.br-.24*p.cr; re=.45*p.bu; P=lambda x,y,z:V(x,y+re*.2*z,H+z+re*(-y)*.95)
    for s in(-1,1):
        for k in range(3): st,up=step(p,k*2.1+(pi if s>0 else 0),.24,.22); y=-.52+.52*k; up+=re*.6*(k==0); leg(P(s*.55,y,-.06),V(s*1.02,y+(k-1)*.20+st*.5,H+.18+up),V(s*1.22,y+(k-1)*.42+st,.04+up),[.15,.12,.04],DK,GD); fang(V(s*1.05,y+(k-1)*.22+st*.5,H+.18+up),(s*.20,0,.16),.05,GD)
    sph(P(0,.22,-.10),.80,DK,(1,1.12,.45),2); o=.10*p.op+.28*p.gl+.22*p.fl
    for s in(-1,1): sph(P(s*(.10+.30*o),.32,.06+.18*o),.84,SH,(.86,1.12,.80),3,rot=(0,s*o*.55,0)); [torus(P(s*(.12+.30*o),.30+.02*j,.08+.18*o),.80-.18*j,.032,GD if j else SH2,(0,s*(pi/2-.35-.25*j),0),26,5,(.86,1.12,1)) for j in range(2)]
    tube([P(0,-.40,.66),P(0,.40,.76),P(0,1.10,.30)],[.05,.06,.03],GD,6); sph(P(0,.25,.72+.32*p.gl),.17+.08*p.gl-.05*p.rc,GL,sub=2)
    if p.gl>.05: torus(P(0,.25,.72+.32*p.gl),.34,.03,GD,(.5,0,0),24,5)
    sph(P(0,-.62,.10),.50,SH2,(1.25,.72,.80),3); torus(P(0,-.60,.10),.52,.05,GD,(pi/2,0,0),24,6,(1.2,1,.8)); hx=.50*(p.d-p.u); hd=P(hx*.5,-1.02-.10*p.d,.02+.10*p.op); sph(hd,.32,DK,(1.15,.95,.8),2)
    lf=.55*p.u*0+.25*p.op; tube([hd+V(0,-.10,.12),hd+V(hx*.4,-.46,.34+lf),hd+V(hx*.9,-.80,.86+lf*1.2)],[.16,.12,.05],GD,8); e=hd+V(hx*.9,-.80,.86+lf*1.2); [tube([e,e+V(s*.18,-.10,.10),e+V(s*.24,-.06,.30)],[.06,.05,.008],GD,6) for s in(-1,1)]
    for s in(-1,1): sph(hd+V(s*.24,-.16,.08),.07,GL,sub=2); a=.18+.5*max(p.op,p.u)-.12*p.d; tube([hd+V(s*.18,-.20,-.08),hd+V(s*(.36+.2*a),-.44,-.10),hd+V(s*(.06+.4*a),-.70,-.10)],[.09,.08,.01],SH2,7)
# ---------------------------------------------------------------- ZONA 4 · NIVARA
def quad(p,H,y0,y1,x,r,m,mj,L=.30,Hh=.22,sx=0.0,re=0.0):
    for s in(-1,1):
        for k in range(2):
            y=(y0,y1)[k]; st,up=step(p,k*pi+(0 if s>0 else pi)*.9,L,Hh); st+=(-1 if k==0 else 1)*.55*p.sx*(.5+sx); up+=.28*p.sx+re*(k==0); leg(V(s*x*.72,y,H),V(s*x*1.05,y+st*.5+(.12 if k else -.10),H*.50+up*.8),V(s*x,y+st-.03,.05+up),r,m,mj); sph((s*x,y+st-.08,.06+up),r[2]*1.35,mj,(1,1.35,.65),2)
def wolf(p):
    FU=M((.70,.80,.92)); FU2=M((.90,.95,1)); DK=M((.26,.36,.54)); IC=M((.45,.90,1),(1.3+p.op)*(1-p.dead)); BN=M((.97,.97,1)); H=.66+.02*p.br-.24*p.cr; pt=.16*p.sx; P=lambda x,y,z:V(x,y*(1+.12*p.sx),H+z-pt*y*0); d=max(p.d,p.bd); u=max(p.u,p.bu); sd=(p.d-p.u)*.30-(p.bd-p.bu)*.30
    quad(p,H,-.40,.46,.24,[.13,.085,.07],FU,DK,.26,.18)
    sph(P(0,.36,.04),.27,FU,(.95,1.3,1),2,.05,1); sph(P(0,-.22,.10),.34,FU2,(1,1.15,1.05),3,.07,2); tube([P(0,-.20,.04),P(0,.46,.04)],[.27,.24],FU,10)
    for k in range(6): shard(P((-1)**k*.07,-.40+.19*k,.34-.03*k),.065,.34-.025*k+.10*p.op,IC,(-.55,(-1)**k*.18),k,5)
    hd=P(sd,-.68-.22*d-.10*p.sx+.05*u,.30+.12*p.op+.06*u-.16*d); tube([P(0,-.32,.14),P(sd*.5,-.52,.26),hd],[.26,.23,.17],FU2,10); sph(hd,.20,FU,(1,1,.92),2); jaw=.05+.22*max(u,.8*p.sx,p.op*.7,p.fl*.5)*(1-.6*d)
    tube([hd+V(0,-.10,.0),hd+V(sd*.2,-.28,-.02),hd+V(sd*.3,-.44,-.04)],[.14,.10,.06],FU2,8); tube([hd+V(0,-.10,-.08),hd+V(sd*.2,-.26,-.10-jaw*.5),hd+V(sd*.3,-.38,-.10-jaw)],[.09,.07,.04],DK,7); sph(hd+V(sd*.3,-.46,-.02),.04,DK,sub=1)
    for s in(-1,1): sph(hd+V(s*.10,-.15,.07),.035,IC,sub=1); fang(hd+V(s*.12,.03,.13),(s*.05,.05,.24),.075,DK); fang(hd+V(s*.05+sd*.25,-.38,-.06),(0,0,-.13),.026,BN,4); fang(hd+V(s*.17,.02,-.02),(s*.16,.14,-.02),.08,FU2)
    tw=.22*sin(p.w)+.4*p.fl*sin(p.w*2); tl=[P(0,.72,.10),P(tw*.5,.98,.24+.1*p.op),P(tw,1.22,.42+.15*p.op)]; tube(tl,[.10,.15,.06],FU,8); sph(tl[2],.10,FU2,(1,1,1),2,.1,1); shard(tl[2],.05,.26,IC,(-.8,0),0,5)
def wisp(p):
    IC=M((.62,.88,1)); IC2=M((.88,.97,1)); DB=M((.24,.40,.72)); GL=M((.40,1,.86),(2+2*p.gl)*(1-p.dead)); VI=M((.70,.55,1),1.6*(1-p.dead)); z=1.02+.07*sin(p.w)*(p.c in('idle','walk'))-.2*p.cr; ty=.16*p.stp; c=V(0,-.30*p.d+.16*p.u+.10*p.rc,z)
    shard(c+V(0,0,-.62),.24,.62,IC,(0,0),0,6).rotation_euler=(0,0,0); tube([c+V(0,ty,-.66),c+V(0,ty*.4,-.30),c,c+V(0,0,.30),c+V(0,0,.52)],[.01,.17,.30,.22,.02],IC,6); torus(c+V(0,0,.02),.33,.045,DB,(0,0,0),6,5); sph(c+V(0,-.18,.10),.13+.06*p.gl-.03*p.rc,GL,(1,.8,1.1),2)
    box(c+V(0,-.27,.14),(.30,.07,.36),IC2,(-.1,0,0),.05); [box(c+V(s*.075,-.32,.17),(.07,.03,.035),GL,(0,s*.3,0),.008) for s in(-1,1)]; fang(c+V(0,-.28,0),(0,-.05,-.22),.09,IC2)
    for k in range(3): a=(k-1)*.7; fang(c+V(.16*sin(a),0,.34),V(.30*sin(a),.06,.42-.10*abs(k-1)),.075,DB if k!=1 else IC2,5)
    for k in range(6):   # esquirlas en órbita: se adelantan al disparar y al golpear
        a=p.w*(1 if p.c in('idle','walk') else .4)*(1/6 if p.c=='idle' else 1/3)+2*pi*k/6+p.fl*2; r=.56+.12*p.op-.10*p.gl+.35*p.fl; q=c+V(r*cos(a),r*.9*sin(a)-.34*p.gl+.12*p.rc-.40*p.d,.06*sin(p.w+k*2)-.05+.22*p.u); v=V(cos(a)*.25*(1-p.gl),-(.9*max(p.gl,p.d))+.1,-.5+.4*p.gl).normalized(); tube([q-v*.17,q,q+v*.26],[.01,.075,.005],GL if k%2 else IC2,5)
    for s in(-1,1): b=c+V(s*.16,.12,-.10); g=[b+V(s*(.12*j+.05*sin(p.w+j)),.14*j+ty*j*.6,-.13*j+.03*sin(p.w*1+j*1.3)) for j in range(5)]; tube(g,[.07,.065,.05,.035,.006],VI if s>0 else GL,5)
def yeti(p):
    FU=M((.88,.93,1)); FU2=M((.70,.80,.94)); SK=M((.34,.46,.70)); IC=M((.45,.85,1),(.9+1.6*p.gl)*(1-p.dead)); BN=M((.80,.84,.92)); EY=M((1,.85,.3),2.4*(1-p.dead)); H=.86+.03*p.br-.22*p.cr; ln=.25+.28*p.bd-.26*p.bu+.10*p.d-.15*p.op-.10*p.gl; tw=.30*(p.d-p.u); T=lambda x,y,z:V(x*cos(tw)+(y-.2)*sin(tw)*-.5,y-ln*z-x*sin(tw),H+z)
    for s in(-1,1): st,up=step(p,0 if s>0 else pi,.28,.22); leg(V(s*.30,.08,H),V(s*.46,-.08+st*.5,H*.50+up*.7),V(s*.44,st+.06,.13+up),[.27,.22,.18],FU2,None); sph((s*.44,st-.02,.10+up),.20,SK,(1,1.35,.55),2)
    sph(T(0,.06,.18),.50,FU2,(1.05,.92,.95),3,.07,1); sph(T(0,.04,.70),.66,FU,(1.22,.88,.86),3,.08,2); sph(T(0,-.36,.60),.36,SK,(1.15,.45,.80),2)
    for k in range(5): shard(T((k-2)*.27,.34,.98-.06*abs(k-2)),.12,.52-.07*abs(k-2)+.16*p.gl,IC,(-.65,(k-2)*.28),k,6)
    hd=T(0,-.52-.08*p.gl,1.02); sph(hd,.30,FU,(1.05,1,1),2,.07,5); sph(hd+V(0,-.17,-.03),.21,SK,(1.05,.75,.95),2); box(hd+V(0,-.33,.06),(.34,.10,.08),FU2,(.1,0,0),.02); mo=.08+.16*max(p.op,p.gl)-.05*p.rc; sph(hd+V(0,-.30,-.15),.10+mo*.5,M((.14,.12,.24)),(1.2,.6,.4+mo*3),2); (sph(hd+V(0,-.36,-.15),.09+.08*p.gl,IC,sub=2) if p.gl>.1 else 0)
    for s in(-1,1): sph(hd+V(s*.10,-.36,.0),.04,EY,sub=1); fang(hd+V(s*.10,-.33,-.21),(0,-.02,.15),.03,FU,4); tube([hd+V(s*.24,0,.14),hd+V(s*.50,-.04,.22),hd+V(s*.56,-.22,.42)],[.10,.08,.008],BN,7)
    for s in(-1,1):
        u=max(p.bu,p.u if s>0 else 0,.55*p.op); d=max(p.bd,p.d if s>0 else 0); st,_=step(p,pi if s>0 else 0,.26,0); sh=T(s*.72,-.04,.86); sph(sh,.32,FU,(1,1,1),2,.09,3); el=sh+V(s*(.30-.22*d),-.12-.30*d+.12*u+st*.5,-.36+.62*u+.10*d); ha=el+V(s*(-.02-.16*d+.05*u),-.16-.34*d+.05*u+st*.4,-.40+.84*u-.10*d); ha.z=max(.20,ha.z); tube([sh,el,ha],[.25,.23,.22],FU2 if s<0 else FU,9); sph(ha,.27,SK,(1,1.05,.9),2)
        for k in range(4): a=(k-1.5)*.5; fang(ha+V(a*.30,-.10,.06),V(a*.35,-.26,.10+.10*u),.10,IC,5)
# ---------------------------------------------------------------- ZONA 5 · PYRAXIS
def flame(b,h,r,p,ph,m1,m2): s=sin(p.w*2+ph)*.10; tube([b,b+V(s*.4,.04,h*.45),b+V(s*1.4,.10,h)],[r,r*.75,.008],m1,6); tube([b,b+V(s*.3,.02,h*.35),b+V(s,.05,h*.68)],[r*.6,r*.45,.006],m2,5)
def salam(p):
    BK=M((.24,.18,.20)); BK2=M((.40,.24,.22)); LV=M((1,.42,.10),2.4*(1-p.dead)); YL=M((1,.80,.25),2.8*(1-p.dead)); BN=M((.95,.88,.76)); H=.29+.02*p.br-.09*p.cr+.10*p.sx; d=max(p.d,p.bd); u=max(p.u,p.bu); sd=(p.d-p.u)*.34-(p.bd-p.bu)*.34; sw=lambda y:.16*sin(p.w*(1 if p.stp else 0)+y*3.0)*(p.stp or p.fl>0)+sd*max(0,-y)*.6; P=lambda x,y,z:V(x+sw(y),y*(1+.14*p.sx),H+z+.18*p.op*max(0,-y))
    for s in(-1,1):
        for k in range(2): y=(-.36,.40)[k]; st,up=step(p,k*pi+(0 if s>0 else pi),.22,.14); st+=(-1,1)[k]*.40*p.sx; leg(P(s*.18,y,-.02),P(s*.46,y+st*.4,.02+up),V(P(s*.56,y+st,0).x,y+st-.06,.04+up),[.12,.10,.07],BK,BK2); [fang(V(P(s*.56,y+st,0).x,y+st-.06,.04+up),V(s*.05+(j-1)*.09,-.16,-.02),.035,BN,4) for j in range(3)]
    B=[P(0,1.42,.02+.12*sin(p.w)),P(0,1.12,-.02),P(0,.80,.0),P(0,.44,.04),P(0,.06,.06),P(0,-.34,.08),P(0,-.62-.14*d,.14+.08*u)]; tube(B,[.02,.08,.14,.23,.27,.25,.19],BK,11)
    for k in range(9): y=1.0-.20*k; r=[.10,.13,.17,.22,.25,.27,.27,.25,.22][k]; sph(P(0,y,.04+r*.45),r*.62,BK2 if k%2 else BK,(1.15,.75,.8),2); (flame(P(0,y,.10+r*.8),.26+.07*(k%3)+.18*p.op+.10*p.sx,.085,p,k*1.7,LV,YL) if k>0 and p.dead<.6 else 0); [sph(P(s*r*.92,y,.04),.05,LV,(1,1.5,.8),1) for s in(-1,1)]
    hd=P(0,-.78-.20*d+.06*u,.18+.14*u-.04*d); jaw=.06+.26*max(u,p.op,.9*p.sx,.5*p.fl)*(1-.7*d); sph(hd,.21,BK2,(1.1,1.05,.72),2); tube([hd,hd+V(0,-.24,.0),hd+V(0,-.42,-.02)],[.19,.15,.08],BK2,8); tube([hd+V(0,.02,-.08),hd+V(0,-.22,-.10-jaw*.6),hd+V(0,-.38,-.10-jaw)],[.15,.12,.06],BK,8); sph(hd+V(0,-.20,-.06-jaw*.3),.09,YL,(1.1,1.5,.5+jaw),2)
    for s in(-1,1): sph(hd+V(s*.13,-.10,.12),.05,YL,sub=2); [fang(hd+V(s*.09,-.22-.10*j,-.06),(0,0,-.09),.025,BN,4) for j in range(2)]; [fang(hd+V(s*.17,.02+.06*j,.02+.07*j),(s*.20,.18,.06+.06*j),.05,LV,5) for j in range(2)]
    if p.dead<.6: flame(B[0],.30,.08,p,1,LV,YL)
def boiler(p):
    IR=M((.34,.32,.38)); IR2=M((.52,.48,.52)); CU=M((.86,.50,.26)); LV=M((1,.50,.12),(2+1.6*p.gl)*(1-p.dead)); YL=M((1,.85,.35),(2.4+2*p.gl)*(1-p.dead)); H=.86+.03*p.br-.22*p.cr-.04*p.rc; pt=.16*p.d-.10*p.u-.12*p.rc+.08*p.gl; T=lambda x,y,z:V(x,y-pt*z+.10*p.rc-.22*p.d+.10*p.u,H+z+pt*y*-.8)
    for k in range(3): a=pi/2+2*pi*k/3; st,up=step(p,k*2.1,.18,.18); h=T(.34*cos(a),.30*sin(a),-.20); f=V(.62*cos(a),.56*sin(a)+st,.05+up); leg(h,V(.68*cos(a),.60*sin(a)+st*.4,H*.72+up),f,[.09,.10,.06],IR2,CU); cyl(f,.13,.08,IR,.10,8)
    r=.50; c=T(0,0,.12); sph(c,r,IR,(1,.98,.94),3); [torus(c+V(0,0,z),r*(1-z*z/r/r)**.5+.01,.045,CU,(0,0,0),26,6) for z in(-.16,.24)]; [sph(c+V(.50*cos(k*pi/6),.49*sin(k*pi/6),.24*0+.02),.035,IR2,sub=1) for k in range(12) if k not in(8,9,10)]
    m=c+V(0,-.40,-.0); cyl(m+V(0,-.05,0),.25+.03*p.gl,.12,CU,seg=14,rot=(pi/2,0,0)); cyl(m+V(0,-.09,0),.19+.03*p.gl,.10,YL if p.gl>.4 else LV,seg=14,rot=(pi/2,0,0)); [box(m+V(x,-.15,0),(.035,.03,.34),IR,bev=.008) for x in(-.10,0,.10)]
    [sph(c+V(s*.22,-.36,.27),.06,YL,(1,.7,.8),2) for s in(-1,1)]; [box(c+V(s*.22,-.39,.35),(.18,.06,.05),CU,(0,s*.35,0),.01) for s in(-1,1)]
    for k,(x,y,h) in enumerate(((.20,.16,.42),(-.22,.18,.30))): b=T(x,y,.50); tube([b,b+V(0,.02,h)],[.10,.11],IR2,9); torus(b+V(0,.02,h),.11,.03,CU,seg=14,sides=5); (flame(b+V(0,.02,h),.22+.30*p.gl+.12*p.rc,.09,p,k*2,LV,YL) if p.dead<.6 else 0)
    for s in(-1,1): sh=T(s*.50,0,.14); u=max(p.u,.7*p.op); el=sh+V(s*(.20-.10*p.d),-.10-.24*p.d+.10*u,-.16+.42*u); ha=el+V(s*(.02-.14*p.d),-.22-.28*p.d,-.06+.30*u); leg(sh,el,ha,[.08,.07,.07],IR2,CU); [tube([ha+V(s*o,-.02,0),ha+V(s*o*2.2,-.16,.02),ha+V(s*o*1.1,-.28,.0)],[.06,.05,.01],CU,6) for o in(-.07,.07)]
def tort(p):
    RK=M((.22,.19,.24)); RK2=M((.36,.30,.34)); SK=M((.52,.30,.22)); LV=M((1,.40,.10),(2+1.4*p.gl)*(1-p.dead)); YL=M((1,.80,.28),(2.6+1.6*p.gl)*(1-p.dead)); BN=M((.90,.82,.70)); H=.66+.03*p.br-.24*p.cr-.05*p.rc; re=.50*p.bu; P=lambda x,y,z:V(x,y+re*.2*z,H+z+re*(-y)*.95)
    for s in(-1,1):
        for k in range(2): y=(-.62,.62)[k]; st,up=step(p,k*pi+(0 if s>0 else pi),.22,.18); up+=re*.62*(k==0); f=V(s*.86,y+st*1+(-.12,.08)[k],.12+up); tube([P(s*.50,y*.8,-.04),V(s*.84,y+st*.5,H*.62+up),f],[.26,.24,.21],SK,9); [fang(f+V((j-1)*.12,-.12,-.03),V((j-1)*.04,-.15,-.04),.05,BN,4) for j in range(3)]
    sph(P(0,0,-.04),.92,SK,(1,1.10,.34),2); sph(P(0,.05,.10),.98,RK,(1,1.10,.68),3,.05,4); torus(P(0,.03,.06),.98,.075,RK2,(0,0,0),30,6,(1,1.10,1))
    for k in range(6): a=2*pi*k/6+.5; q=P(.60*cos(a),.05+.66*sin(a),.52); rock(q,.24,RK2,k+2,(1,1,.7)); a2=a+.52; tube([P(.36*cos(a2),.05+.40*sin(a2),.72),P(.68*cos(a2),.05+.74*sin(a2),.50),P(.90*cos(a2),.05+.98*sin(a2),.20)],[.05,.055,.02],LV,5)
    cr=P(0,.08,.92); tube([P(0,.08,.56),cr],[.52,.27],RK,10); torus(cr,.25,.07,RK2,seg=14,sides=6); sph(cr+V(0,0,-.02),.21,YL if p.gl>.3 else LV,(1,1,.5),2); [tube([cr+V(.24*cos(a),.24*sin(a),0),cr+V(.36*cos(a),.36*sin(a),-.18),cr+V(.46*cos(a),.46*sin(a),-.36)],[.05,.045,.015],LV,5) for a in(.8,2.9,4.6)]
    if p.gl>.05 or p.rc>.05: flame(cr,.30+.75*p.gl+.5*p.rc,.17,p,0,LV,YL)
    else: sph(cr+V(.05*sin(p.w),0,.30+.05*sin(p.w)),.08,RK2,sub=1)
    hx=.60*(p.d-p.u); hd=P(hx*.8,-1.28-.18*p.d+.14*p.cr,.06+.16*p.op+.10*p.u); tube([P(0,-.72,-.02),P(hx*.4,-1.02,.0),hd],[.30,.25,.23],SK,10); sph(hd,.29,RK2,(1,1.12,.80),2); jw=.05+.16*max(p.op,p.u,p.gl); fang(hd+V(0,-.22,.06),(hx*.15,-.24,-.20),.18,BN,7); tube([hd+V(0,-.05,-.12),hd+V(0,-.28,-.14-jw)],[.18,.10],SK,8); sph(hd+V(0,-.18,-.10),.11,LV,(1,1.2,.6),2)
    for s in(-1,1): sph(hd+V(s*.19,-.16,.10),.055,YL,sub=2); fang(hd+V(s*.18,.02,.16),(s*.18,.14,.22),.09,RK,5)
    tube([P(0,.95,-.05),P(.12*sin(p.w),1.28,-.14),P(.2*sin(p.w),1.52,-.22)],[.16,.10,.015],SK,7)
# ---------------------------------------------------------------- ZONA 6 · AETHERIS
def manta(p):
    VO=M((.22,.18,.46)); VO2=M((.44,.36,.80)); MB=M((.90,.90,1)); LT=M((.45,.95,1),2.3*(1-p.dead)); PK=M((1,.60,.90),2*(1-p.dead)); fl=sin(p.w) if p.c in('idle','walk') else sin(p.w*2)*p.fl; d=max(p.d,p.bd); u=max(p.u,p.bu,p.op); z=.92+.06*sin(p.w+1)*(p.c in('idle','walk'))-.25*p.cr; bk=(p.d-p.u)*.35-(p.bd-p.bu)*.35; P=lambda x,y,zz:V(x,y-.22*d,z+zz+bk*x)
    tube([P(0,.62,0),P(0,.30,.03),P(0,-.10,.05),P(0,-.42,.03),P(0,-.62,0)],[.05,.17,.24,.21,.10],VO,10); sph(P(0,-.12,.12),.20,VO2,(.8,1.7,.7),2); [sph(P(0,-.34+.20*k,.25-.02*k),.045,LT,(1,1.5,.6),1) for k in range(5)]
    for s in(-1,1):
        a=.42*fl+.75*u-.55*d-.35*p.sx+.05; L=1.22*(1-.12*u-.25*p.sx); f=lambda q,y:P(s*L*q,y+.16*q+.30*p.sx*q,.05+sin(a)*L*q*(.6+.5*q)); top=[f(0,-.40),f(.35,-.46),f(.72,-.26),f(1.0,.12),f(.70,.24),f(.38,.40),f(.05,.50)]
        for k in range(1,6): web([top[0].lerp(top[6],.5),top[k],top[k+1]],VO if k%2 else VO2)
        web([top[0],top[1],top[0].lerp(top[6],.5)],VO2); tube([top[0],top[1],top[2],top[3]],[.075,.075,.05,.01],MB,6); tube([top[6],top[5],top[4],top[3]],[.03,.03,.022,.006],LT,5); [tube([f(.10,-.05),f(q,.10*q)],[.03,.008],PK,4) for q in(.45,.75)]
        tube([P(s*.14,-.52,.02),P(s*(.20+.08*u),-.76,-.02),P(s*(.10+.16*u),-.92-.10*d,-.10)],[.07,.055,.01],MB,6); sph(P(s*.17,-.46,.10),.05,PK,sub=2)
    t=[P(.0,.60,0)]+[P((.10*k)*sin(p.w*1+k*.8)*.8+bk*-.6*k*.2,.60+.24*k,.02*k+.22*u*k*.5-.10*d*k*.3) for k in range(1,5)]; tube(t,[.06,.045,.035,.03,.02],VO2,6); e=t[-1]; tube([e,e+V(0,.14,.06),e+V(0,.38,.02)],[.03,.075,.005],LT,5)
def eye(p):
    MB=M((.92,.92,.98)); GD=M((1,.80,.38)); VO=M((.30,.22,.58)); IR=M((.65,.40,1),(1.5+1.5*p.gl)*(1-p.dead)); LT=M((.45,.95,1),(2.2+2*p.gl)*(1-p.dead)); DK=M((.08,.06,.16)); z=1.10+.07*sin(p.w)*(p.c in('idle','walk'))-.2*p.cr; c=V(0,.14*p.rc-.34*p.d+.16*p.u,z); r=.36
    sph(c,r,MB,(1,1,1),3); sph(c+V(0,-.10,0),r*.86,IR,(.78,.95,.78),3); sph(c+V(0,-.21,0),r*.62,DK,(.42+.30*p.op-.16*p.gl,.92,.66),2); sph(c+V(0,-.36-.06*p.gl,0),.06+.10*p.gl-.04*p.rc,LT,sub=2)
    lid=.18+.5*p.dead-.10*p.op-.10*p.gl; sph(c+V(0,.05,r*(.62-.5*lid)),r*1.04,VO,(1.02,1.0,.62),3); (sph(c+V(0,.02,-r*.4),r*1.05,VO,(1.02,1,.7),3) if p.dead>.4 else 0); [fang(c+V((k-2)*.13,-.18+.05*abs(k-2),r*.86),V((k-2)*.08,-.10,.22),.045,GD,5) for k in range(5)]
    spd=1/3 if p.c in('idle','walk') else .5; R=.58+.10*p.op+.10*p.gl+.10*p.fl
    for j,(m,m2,tl) in enumerate(((GD,LT,(.35,.25+p.w*0,0)),(MB,IR,(1.15-.9*p.gl,-.4,0)))):
        rt=(tl[0]+.4*p.u-.6*p.d,tl[1]+.12*sin(p.w)+p.fl*sin(p.w),0); torus(c,R+.14*j,.035,m,rt,34,6); E=Euler(rt).to_matrix()
        for k in range(4 if j==0 else 6): a=p.w*spd*(1 if j else -1)*(.75 if j==0 else .5)*2+2*pi*k/(4 if j==0 else 6); q=c+E@V((R+.14*j)*cos(a),(R+.14*j)*sin(a),0); sph(q,.075 if j==0 else .055,m2,sub=2)
    for k in range(5): a=pi*(k+.5)/5-pi/2; b=c+V(.22*sin(a),.10,-r*.80); L=.55+.12*(k%2); g=[b+V(.10*j*sin(a)+.05*sin(p.w+j*.9+k),.06*j+.10*p.stp*j,-L*j/3.0) for j in range(4)]; tube(g,[.055,.045,.03,.006],VO if k%2 else GD,5)
def astro(p):
    MB=M((.86,.86,.95)); MB2=M((.66,.66,.82)); GD=M((1,.80,.36)); VO=M((.28,.22,.55)); LT=M((.50,.95,1),(2+2*p.gl)*(1-p.dead)); PK=M((1,.62,.92),1.8*(1-p.dead)); H=1.02+.05*sin(p.w)*(p.c in('idle','walk'))-.28*p.cr; ln=.22*p.bd-.18*p.bu-.10*p.op+.08*p.rc*-1; tw=.40*(p.d-p.u); sc=.35*p.fl+.55*p.dead; T=lambda x,y,z:V(x*cos(tw),y-ln*z-x*sin(tw)*.8,H+z)
    for s in(-1,1): st,up=step(p,0 if s>0 else pi,.26,.20); hv=.04*sin(p.w+s); box((s*(.34+sc*.3),st*.6,H*.52+up*.8+hv),(.28,.32,.34),MB2,(st*.4,0,s*.1),.06); box((s*(.40+sc*.4),st-.04,.15+up),(.36,.50,.26),MB,(0,0,s*.1),.07); box((s*(.40+sc*.4),st-.20,.27+up),(.22,.20,.05),GD,bev=.01); sph((s*(.36+sc*.3),st*.8,.36+up*.9),.06,LT,sub=1)
    c=T(0,-.02,.62); sph(c,.23+.10*p.gl-.05*p.rc,LT,sub=2); k5=[(cos(a),sin(a)) for a in(2*pi*k/6+.52 for k in range(6))]
    for k,(x,y) in enumerate(k5): o=.40+sc*.35+.12*p.gl; b=T(x*o*1.10,y*o*.72,.62+(.20 if k%2 else -.16)); box(b,(.40,.26,.52),MB if k%2 else MB2,(0,0,math.atan2(y,x)+pi/2),.07); (box(T(x*(o+.14)*1.1,y*(o+.14)*.72,.62+(.20 if k%2 else -.16)),(.22,.05,.10),GD,(0,0,math.atan2(y,x)+pi/2),.01) if k%2 else 0)
    box(T(0,0,.08),(.50,.40,.24),VO,bev=.07); box(T(0,.02,1.08),(.98,.46,.24),MB,(0,0,-tw),.08); torus(T(0,.04,1.04),.56,.035,GD,(.12,0,0),26,5)
    hd=T(0,-.16,1.40+.03*sin(p.w)+sc*.3); box(hd,(.34,.34,.36),MB,(.05,0,-tw),.08); box(hd+V(0,-.17,.02),(.25,.05,.07),LT,(0,0,-tw),.01); fang(hd+V(0,0,.16),(0,.04,.40),.09,GD,5); torus(hd+V(0,.20,.10),.36+.05*p.op,.03,PK,(pi/2,0,0),26,5)
    for s in(-1,1):   # brazos separados del cuerpo, unidos por luz
        u=max(p.bu,p.u if s>0 else 0,.5*p.op); d=max(p.bd,p.d if s>0 else 0); g=p.gl if s>0 else 0; st,_=step(p,pi if s>0 else 0,.20,0); sh=T(s*(.76+sc*.2),0,1.02); box(sh,(.38,.42,.36),MB2,(0,s*.25,-tw),.09); box(sh+V(0,0,.20),(.26,.30,.06),GD,(0,s*.25,-tw),.02)
        ha=sh+V(s*(.18-.42*d-.05*u),-.20-.72*d-.80*g+.15*p.rc+.10*u+st,-.66+1.30*u+.20*d+.55*g); ha.z=max(.30,ha.z); m=sh.lerp(ha,.55)+V(s*.10,0,0); box(m,(.24,.24,.28),MB,(.4*u,0,0),.06); sph(sh.lerp(m,.5),.075,LT,sub=2); sph(m.lerp(ha,.45),.075,LT,sub=2); box(ha,(.46,.50,.44),MB,(-.6*g,0,0),.10); box(ha+V(0,-.24,.02),(.34,.08,.12),GD,bev=.02); (sph(ha+V(0,-.34,0),.13+.10*g,PK,sub=2) if g>.1 else sph(ha+V(0,-.27,.12),.05,PK,sub=1))
    for k in range(4): a=p.w*(.25 if p.c=='idle' else .5)+k*pi/2; rock(T(.98*cos(a),.80*sin(a),.40+.18*sin(p.w+k)),.09,VO if k%2 else MB2,k)
# ---------------------------------------------------------------- GUARDIANES de la última mazmorra de cada planeta (rol 'guard': jefes, sin clips de derribo)
def arms(p,s,both=True):
    """(subido, abajo, balanceo) del brazo s: el derecho hace el barrido (a), los dos el mazazo (b)"""
    return max(p.bu,p.u if s>0 or both else 0,.45*p.op),max(p.bd,p.d if s>0 or both else 0),step(p,pi if s>0 else 0,.24,0)[0]
def tors(p,H,k=.30):
    ln=k*p.bd-.26*p.bu+.12*p.d-.14*p.op-.06*p.gl+.06*p.rc; tw=.42*(p.d-p.u); return lambda x,y,z:V(x*cos(tw)-y*sin(tw),y*cos(tw)+x*sin(tw)-ln*z,H+z)
def fund(p):   # d4 Fundidor Ígneo: alto horno con patas, martillo pilón y cucharón de colada
    IR=M((.24,.21,.25)); IR2=M((.38,.34,.38)); BR=M((.80,.50,.24)); HT=M((1,.52,.12),(2.2+2.2*p.gl)*(1-p.dead)); YL=M((1,.85,.35),(2.4+2*p.gl)*(1-p.dead)); CH=M((.46,.26,.44)); H=.92+.03*p.br-.24*p.cr; T=tors(p,H)
    for s in(-1,1): st,up=step(p,0 if s>0 else pi,.26,.20); leg(V(s*.34,.06,H),V(s*.62,-.10+st*.5,H*.62+up*.6),V(s*.56,st,.16+up),[.22,.18,.20],CH,BR); box((s*.56,st-.08,.10+up),(.42,.58,.20),IR,(0,0,s*.08),.05); [fang(V(s*.56+j*.13,st-.34,.10+up),(j*.04,-.16,-.04),.05,BR,5) for j in(-1,0,1)]
    cyl(T(0,.02,.16),.52,.34,IR2,r2=.66,seg=14); cyl(T(0,.02,.62),.70,.62,IR,r2=.60,seg=14,bev=.04); [torus(T(0,.02,z),r,.05,BR,seg=20,sides=6) for z,r in((.34,.69),(.92,.62))]; cyl(T(0,.02,1.08),.58,.24,IR2,r2=.40,seg=14)
    [sph(T(.70*cos(a),.02+.70*sin(a),.62),.05,BR,sub=1) for a in(2*pi*k/10 for k in range(10))]; box(T(0,-.63,.58),(.62,.14,.50),IR2,bev=.05); sph(T(0,-.68,.58),.25+.05*p.gl,HT,(1,.35,.80+.2*p.op),2); [box(T((k-1.5)*.13,-.77,.58),(.035,.05,.44),IR,bev=0) for k in range(4)]
    for s in(-1,1): cyl(T(s*.30,.34,1.36),.13,.72,IR,r2=.11,seg=10); torus(T(s*.30,.34,1.70),.13,.035,BR,seg=14,sides=5); sph(T(s*.30,.34,1.78+.05*sin(p.w*2+s)),.10+.08*max(p.gl,p.op),HT,(1,1,1.5+p.gl),2)
    hd=T(0,-.36,1.18); sph(hd,.25,IR2,(1.05,1,.85),2); box(hd+V(0,-.20,-.09),(.32,.14,.16),IR,bev=.03); [sph(hd+V(s*.10,-.23,.05),.05,YL,(1.4,.6,.8),1) for s in(-1,1)]; [box(hd+V((k-1)*.09,-.28,-.09),(.03,.03,.10),HT,bev=0) for k in range(3)]; [tube([hd+V(s*.20,0,.08),hd+V(s*.42,-.02,.20),hd+V(s*.44,-.16,.40)],[.08,.06,.008],CH,6) for s in(-1,1)]
    for s in(-1,1):
        u,d,st=arms(p,s,False); g=p.gl if s<0 else 0; sh=T(s*.82,0,.86); sph(sh,.27,IR2,sub=2); torus(sh,.25,.04,BR,(0,pi/2,0),16,5); el=sh+V(s*(.26-.30*d),-.16-.34*d-.12*g+st*.4,-.34+.62*u+.12*d+.10*g); ha=el+V(s*(-.04-.26*d),-.28-.40*d-.30*g+.05*u,-.26+.72*u-.16*d+.24*g); ha.z=max(.36,ha.z); leg(sh,el,ha,[.17,.15,.14],CH,BR)
        if s>0:   # martillo pilón
            v=V(-.10-.5*p.d,-.45-.55*d+.2*u,.25+.95*u-.75*d).normalized(); a=ha-v*.30; b=ha+v*.78; b.z=max(.30,b.z); tube([a,b],.055,BR,7); w=v.cross(V(1,0,0)).normalized(); rx=math.atan2(-v.y,v.z); box(b,(.40,.72,.42),IR,(rx,0,0),.06); [box(b+Matrix.Rotation(rx,3,'X')@V(0,y,0),(.44,.08,.46),HT if y<0 else BR,(rx,0,0),.03) for y in(-.38,.30)]
        else:   # cucharón de colada
            sph(ha,.16,IR2,sub=2); c=ha+V(-.02,-.20-.16*g,-.02+.10*g); cyl(c,.17,.26,IR,r2=.25,seg=12); torus(c+V(0,0,.13),.24,.035,BR,seg=16,sides=5); sph(c+V(0,0,.12),.21,YL if p.gl>.3 else HT,(1,1,.35+.9*p.gl),2); (sph(c+V(0,-.12-.35*p.gl,.30+.25*p.gl),.10+.08*p.gl,YL,sub=2) if p.gl>.2 else 0)
def ent(p):   # d6 Ent Profanado: tronco hueco, copa violácea y raíces que andan
    BK=M((.34,.24,.20)); BK2=M((.48,.35,.26)); IN=M((.62,1,.36),(1.9+2.4*p.gl)*(1-p.dead)); LV=M((.30,.46,.22)); LV2=M((.52,.30,.60)); LV3=M((.70,.44,.76)); FU=M((.90,.78,.42)); H=.80+.03*p.br-.22*p.cr; T=tors(p,H,.26)
    for k in range(6): a=2*pi*k/6+.3; st,up=step(p,k*2.1,.20,.16); x,y=cos(a),sin(a); tube([V(x*.20,y*.20,H+.10),V(x*.50,y*.46+st*.5,H*.70+up*.6),V(x*.72,y*.66+st,.20+up),V(x*1.02,y*.92+st,.05+up*.5)],[.24,.18,.12,.02],BK if k%2 else BK2,7)
    tube([T(0,.03,-.10),T(.03,.03,.34),T(-.03,.02,.80),T(.02,.04,1.24),T(0,.06,1.50)],[.42,.36,.42,.36,.20],BK,11); [tube([T(.36*cos(a),.36*sin(a),-.12),T(.36*cos(a+.35),.35*sin(a+.35),.45),T(.37*cos(a+.8),.36*sin(a+.8),1.05),T(.22*cos(a+1.1),.22*sin(a+1.1),1.45)],[.09,.07,.08,.03],BK2,6) for a in(2*pi*k/7 for k in range(7))]
    mo=.10+.20*max(p.op,p.gl)-.06*p.rc; [sph(T(s*.16,-.34,1.10),.085,IN,(1.3,.6,.7+.3*p.op),2) for s in(-1,1)]; sph(T(0,-.35,.82),.13+mo*.4,IN,(1.1,.5,.45+mo*3.2),2); sph(T(0,-.33,.40),.09,IN,(.8,.5,1.8),2); [fang(T((k-1.5)*.10,-.44,.80+(.10+mo*.4)*(1 if k%2 else -1)),(0,-.02,-.11 if k%2 else .11),.035,BK2,4) for k in range(4)]; tube([T(-.30,-.34,1.26),T(0,-.44,1.16),T(.30,-.34,1.28)],[.05,.09,.05],BK2,6)
    [sph(T(s*.40,.02-.1*k,.55+.28*k),.13-.02*k,FU,(1.4,1,.35),2) for s,k in((1,0),(1,1),(-1,1))]
    L=random.Random(4)
    for k in range(17): a=2*pi*k/17*2.6; r=.18+.50*(k/17); z=1.98-.55*(k/17)+.03*sin(p.w+k); c=T(r*cos(a),r*sin(a)+.06,z); sph(c,L.uniform(.24,.33),(LV,LV2,LV,LV3)[k%4],(1,1,.80),2,.16,k,smooth=False)
    [tube([T(.50*cos(a),.50*sin(a),1.50),T(.56*cos(a),.56*sin(a)+.03*sin(p.w+k),1.22),T(.55*cos(a),.55*sin(a)+.05*sin(p.w+k),1.0-.1*(k%2))],[.035,.04,.006],LV3,5) for k,a in enumerate(2*pi*k/7+.4 for k in range(7))]
    for s in(-1,1):
        u,d,st=arms(p,s); g=p.gl; sh=T(s*.40,0,1.12); el=sh+V(s*(.46-.34*d-.10*u),-.14-.40*d+st*.5-.10*g,-.18+.66*u+.05*d+.22*g); ha=el+V(s*(.12-.40*d+.06*u),-.26-.46*d+.06*u-.08*g,-.48+1.06*u-.10*d+.50*g); ha.z=max(.28,ha.z); tube([sh,sh.lerp(el,.5)+V(0,.05,.05),el,ha],[.20,.15,.17,.16],BK,8); sph(el,.18,LV2 if s<0 else LV,(1,1,.9),2,.16,3,smooth=False); n=(ha-el).normalized()
        for k in range(4): a=(k-1.5)*.55; q=ha+V(a*.30,-.04,0)+n*.05; tube([q,q+n*.22+V(a*.26,-.05,0),q+n*.46+V(a*.18,-.14,0)],[.07,.055,.006],BK2,5)
        (sph(ha+n*.34,.10+.10*g,IN,sub=2) if g>.25 else 0)
def rey(p):   # d12 Señor de las Aguas: rey ahogado, manto líquido, máscara de oro y tridente
    GD=M((1,.78,.32)); TQ=M((.16,.62,.66)); TQ2=M((.30,.86,.84),.25); WA=M((.45,.95,1),(1.4+2.2*p.gl)*(1-p.dead)); DK=M((.10,.22,.32)); SK=M((.46,.66,.62)); ST=M((.86,.80,.66)); h=.06*sin(p.w)*(p.c in('idle','walk')); H=1.02+h-.30*p.cr; T=tors(p,H,.24)
    for r in range(3): R0=.36+.20*r; z=.10-.28*r; n=12; [tube([T(R0*cos(a)*.92,.04+R0*sin(a)*.80,z+.20),T((R0+.13)*cos(a),.06+(R0+.11)*sin(a)*.85+.04*p.stp,z-.08),V((R0+.22)*cos(a),.10+(R0+.17)*sin(a)*.9+.10*p.stp+.05*sin(p.w+k),max(.04,H+z-.34+.04*sin(p.w+k*1.3)))],[.15,.16,.02],(TQ,TQ2,DK)[(k+r)%3],6) for k,a in((k,2*pi*k/n+.25*r) for k in range(n))]
    [sph(V(.86*cos(a),.12+.80*sin(a),.10+.05*sin(p.w*2+k)),.10,WA,(1.2,1.2,.6),2) for k,a in enumerate(2*pi*k/9+p.w*.111 for k in range(9))]
    tube([T(0,.02,.02),T(0,.02,.36),T(0,.02,.70),T(0,.02,.86)],[.34,.32,.44,.18],SK,11); poly([(-.40,-.10),(.40,-.10),(.30,.42),(0,.56),(-.30,.42)],.10,GD,rot=(pi/2,0,0),c=T(0,-.30,.26),bev=.03); sph(T(0,-.42,.52),.12+.04*p.gl,WA,(1,.5,1.2),2); torus(T(0,.02,.06),.36,.065,GD,seg=22,sides=6)
    for s in(-1,1): cyl(T(s*.56,.02,.80),.12,.34,ST,r2=.24,seg=10,rot=(0,s*.55,0)); torus(T(s*.64,.02,.95),.24,.035,GD,(0,s*.55,0),16,5); sph(T(s*.65,.02,.96),.19,WA,(1,1,.5),2); tube([T(s*.72,.02,.92),T(s*.84,-.04,.62),T(s*.82,-.02,.34+.05*sin(p.w))],[.06,.05,.02],WA,6)
    hd=T(0,-.10,1.12+.02*sin(p.w)); sph(hd,.25,DK,(.95,1,1.1),2); poly([(-.19,-.20),(0,-.30),(.19,-.20),(.21,.12),(0,.20),(-.21,.12)],.09,GD,rot=(pi/2,0,0),c=hd+V(0,-.17,0),bev=.03); [sph(hd+V(s*.09,-.28,.02),.04,WA,(1.6,.6,.8),1) for s in(-1,1)]
    torus(hd+V(0,.0,.18),.24,.05,GD,seg=20,sides=6); [shard(hd+V(.24*cos(a),.24*sin(a),.18),.055,.30+.14*(k%2),GD if k%2 else TQ2,(0,0),a,5) for k,a in enumerate(2*pi*k/8-pi/2 for k in range(8))]
    for k in range(7): x=(k-3)*.075; tube([hd+V(x,-.22,-.22),hd+V(x*1.4,-.32,-.44),hd+V(x*1.7+.04*sin(p.w+k),-.28,-.66-.06*(k%2)),hd+V(x*1.6+.09*sin(p.w+k*1.4),-.36,-.86+.05*abs(k-3))],[.06,.055,.045,.008],TQ2 if k%2 else TQ,6)
    for s in(-1,1):
        u,d,st=arms(p,s,False); g=p.gl; sh=T(s*.50,0,.66); el=sh+V(s*(.24-.28*d),-.14-.34*d+st*.3-.12*g,-.26+.55*u+.10*d+.16*g*(s<0)); ha=el+V(s*(0-.22*d),-.26-.42*d-.10*g,-.18+.70*u-.05*d+.60*g*(s<0)); ha.z=max(.42,ha.z); leg(sh,el,ha,[.12,.10,.09],SK,GD); torus(ha.lerp(el,.35),.115,.04,GD,(pi/2,0,0),14,6)
        if s>0:   # tridente
            v=V(-.06-.4*p.d,-.12-1.1*d+.35*u,1.0+.1*u-.80*d).normalized(); a=ha-v*(.95-.35*d); b=ha+v*.80; a.z=max(.05,a.z); tube([a,b],.042,GD,7); x=v.cross(V(0,0,1)); x=(x if x.length>.2 else V(1,0,0)).normalized() if d>.3 else V(1,0,0); tube([b-x*.24+v*.10,b-x*.16,b,b+x*.16,b+x*.24+v*.10],.045,GD,6); [tube([b+x*q,b+x*q*1.05+v*.26,b+x*q+v*(.50 if q==0 else .40)],[.045,.065,.006],WA if q==0 else GD,6) for q in(-.24,0,.24)]
        else: sph(ha,.09,SK,sub=2); (sph(ha+V(0,0,.26),.12+.22*g,WA,(1,1,1+.12*sin(p.w)),3) if g>.05 or p.op>.2 else 0); (torus(ha+V(0,0,.26),.26+.14*g,.03,TQ2,(.5,.3,0),18,5) if g>.2 else 0)
def campa(p):   # d14 Campanero de Hielo: monje gigante con una campana por cuerpo y un badajo por maza
    IC=M((.62,.90,1),.35); IC2=M((.80,.97,1),.8); BZ=M((.34,.52,.56)); BZ2=M((.52,.74,.74)); GD=M((.92,.82,.52)); CL=M((.24,.30,.48)); CL2=M((.36,.44,.64)); EY=M((.45,1,.85),2.6*(1-p.dead)); AU=M((.45,1,.75),(1.2+2*p.gl)*(1-p.dead)); H=.70+.03*p.br-.20*p.cr; T=tors(p,H,.24); sw=.10*sin(p.w)*(p.c in('idle','walk'))+.30*p.gl*sin(p.f*26)+.25*(p.d-p.u)
    for s in(-1,1): st,up=step(p,0 if s>0 else pi,.26,.18); leg(V(s*.24,.04,H+.1),V(s*.30,-.10+st*.5,H*.6+up*.6),V(s*.30,st,.12+up),[.20,.17,.16],CL,None); box((s*.30,st-.08,.08+up),(.32,.48,.16),BZ,bev=.05)
    pr=[(.0,.78),(.08,.80),(.20,.68),(.50,.56),(.80,.50),(1.00,.38),(1.08,.12)]; bm=bmesh.new(); rg=[[bm.verts.new(T(r*cos(2*pi*k/20)+sw*(1-z)*.35,r*sin(2*pi*k/20),z-.04)) for k in range(20)] for z,r in pr]
    for a,b in zip(rg[:-1],rg[1:]): [bm.faces.new((a[k],a[(k+1)%20],b[(k+1)%20],b[k])) for k in range(20)]
    bm.faces.new(rg[-1]); _new(bm,BZ,True); [torus(T(sw*(1-z)*.35,0,z-.04),r+.01,w,m,seg=26,sides=6) for z,r,w,m in((.04,.80,.05,GD),(.30,.64,.03,BZ2),(.62,.54,.03,BZ2),(.92,.44,.04,GD))]; [box(T(.60*cos(a)+sw*.2,.60*sin(a),.44),(.10,.03,.20),AU,(0,0,a+pi/2),0) for a in(2*pi*k/8+.39 for k in range(8))]; sph(T(sw*1.4,0,-.10),.17,GD,sub=2)
    for k in range(9): a=2*pi*k/9; q=T(.80*cos(a),.80*sin(a),.0); fang(q,(.02,0,-.20-.10*(k%2)),.05,IC2,5)
    sph(T(0,.06,1.12),.46,CL,(1.15,.85,.60),3); hd=T(0,-.16,1.34); sph(hd+V(0,.06,.04),.32,CL2,(1,1,1.15),3); torus(hd+V(0,-.14,.0),.24,.06,CL,(pi/2-.1,0,0),20,6,(.9,1,1.15)); sph(hd+V(0,-.16,-.01),.20,M((.05,.07,.12)),(1,.5,1.1),2); [sph(hd+V(s*.075,-.26,.02),.034,EY,(1.3,.6,.8),1) for s in(-1,1)]; [fang(hd+V((k-1.5)*.07,-.22,-.16),(0,-.02,-.26-.08*(k%2)),.045,IC2,5) for k in range(4)]; fang(hd+V(0,.14,.30),(0,.22,.18),.12,CL2,7)
    for s in(-1,1): [shard(T(s*(.50+.10*k),.10-.08*k,1.14),.09,.52-.12*k+.10*p.gl,IC if k%2 else IC2,(0,s*(.35+.35*k)),k,6) for k in range(3)]
    for s in(-1,1):
        u,d,st=arms(p,s,False); g=p.gl; sh=T(s*.54,-.02,1.04); el=sh+V(s*(.36-.36*d),-.14-.30*d+st*.4,-.30+.66*u+.06*d+.30*g); ha=el+V(s*(-.02-.28*d),-.26-.40*d,-.24+.74*u-.12*d+.44*g); ha.z=max(.36,ha.z); tube([sh,el,ha],[.20,.20,.15],CL2 if s>0 else CL,9); sph(ha,.12,IC,sub=2)
        if s>0:   # maza-badajo
            v=V(-.08-.6*p.d,-.35-.7*d+.3*u+.1*g,.35+.9*u-.75*d+.5*g).normalized(); a=ha-v*.26; b=ha+v*.86; b.z=max(.30,b.z); tube([a,b],.05,GD,7); sph(b,.27,BZ2,sub=3); torus(b,.27,.045,GD,(math.atan2(-v.y,v.z),0,0),20,6); [shard(b,.08,.44,IC2,(t,r),0,5) for t,r in((1.57,0),(-1.57,0),(0,1.57),(0,-1.57),(0,0))]
        elif g>.15: [torus(ha+V(0,-.05,.12),.18+.16*k*g,.025,AU,(.9,.2,0),20,5) for k in(1,2)]
    for k in range(7): a=pi*(k+.5)/7; o=.06*sin(p.w+k)+.18*g; tube([T(.44*cos(a),.40,.90),T(.70*cos(a),.56+o*.3,1.22+.10*sin(a)),T(.92*cos(a),.66+o,1.52+.42*sin(a)+.3*g)],[.05,.10,.008],AU if k%2 else IC,5)   # corona de aurora
def molde(p):   # d16 Molde 0003: colada viva a medio salir de su molde de hierro, con una espada sin terminar
    IR=M((.22,.21,.27)); IR2=M((.36,.35,.43)); HT=M((1,.46,.12),(1.5+1.6*p.gl)*(1-.85*p.dead)); YL=M((1,.84,.36),(2.4+1.8*p.gl)*(1-p.dead)); BR=M((.74,.52,.30)); SL=M((.46,.16,.12)); H=1.00+.03*p.br-.28*p.cr; T=tors(p,H,.30); ex=.10*p.op+.12*p.gl
    for s in(-1,1): st,up=step(p,0 if s>0 else pi,.34,.24); k_=V(s*.27,-.12+st*.5,H*.54+up*.7); f=V(s*.28,st,.10+up); leg(V(s*.19,.02,H),k_,f,[.17,.14,.11],HT,YL); box(k_.lerp(f,.45)+V(s*.06,-.05,0),(.24,.24,.40),IR,(st*.5,0,0),.05); box(V(s*.28,st-.08,.08+up),(.28,.46,.16),IR2,bev=.05); box(V(s*.27,-.08+st*.25,H*.80+up*.3),(.26,.26,.24),IR if s>0 else SL,(st*.4,0,0),.05)
    tube([T(0,.02,-.04),T(0,.02,.24),T(0,.01,.56),T(0,.02,.80),T(0,.02,.90)],[.25,.21,.36,.32,.12],HT,11); [tube([T((k-1.5)*.12,-.32,.62-.05*k),T((k-1.5)*.15,-.30,.36),T((k-1.5)*.13,-.24,.10-.05*(k%2))],[.02,.045,.02],YL,5) for k in range(4)]
    for s in(-1,1):   # las dos mitades del molde, abiertas a la espalda como un ataúd
        pts=[(0,-.70),(.40,-.62),(.46,.10),(.56,.42),(.50,.86),(.26,1.02),(.24,1.44),(0,1.52)]; o=poly([(s*x*.98,y) for x,y in pts][::s],.17,IR if s>0 else IR2,rot=(pi/2,0,s*(-.62-1.2*ex)),c=T(s*.06,.46+.10*ex,.10),bev=.04)
        for z in(-.40,.20,.72): R=Matrix.Rotation(s*(-.62-1.2*ex),3,'Z'); box(T(s*.06,.46+.10*ex,.10+z)+R@V(s*.44,-.09,0),(.12,.26,.10),BR,(0,0,s*(-.62-1.2*ex)),.02)
        tube([T(s*.10,.30,.10),T(s*.13,.30,.60),T(s*.09,.30,1.10)],[.05,.07,.03],YL,6)
    box(T(-.18,-.24,.58),(.36,.20,.40),IR,(.1,0,.18),.05); box(T(.03,-.02,-.02),(.50,.42,.18),IR2,bev=.05); [cyl(T(-.18+.10*x,-.355,.60+.10*y),.02,.03,YL,seg=6,rot=(pi/2,0,0)) for x,y in((-1,1),(1,1),(0,-1))]
    hd=T(0,-.06,1.10); sph(hd,.21,HT,(.92,1,1.15),3); box(hd+V(-.10,-.05,.06),(.22,.36,.30),IR,(0,.06,0),.06); sph(hd+V(.09,-.19,.03),.045,YL,(1.5,.6,.7),1); box(hd+V(-.10,-.235,.03),(.12,.02,.03),YL,bev=0); tube([hd+V(.02,-.20,-.10),hd+V(.07,-.21,-.14-.07*p.op),hd+V(.13,-.17,-.10)],.018,YL,5); [sph(hd+V(.10*sin(k*2.1),.02,.22+.10*k+.04*sin(p.w+k)),.07-.018*k,YL,sub=1) for k in range(3)]
    for s in(-1,1):
        u,d,st=arms(p,s,False); g=p.gl; sh=T(s*.44,0,.76); sph(sh,.19,HT,sub=2); (box(sh+V(s*.05,0,.08),(.40,.42,.26),IR,(0,s*.3,0),.07) if s>0 else 0); el=sh+V(s*(.28-.30*d),-.12-.34*d+st*.4-.06*g,-.26+.60*u+.08*d+.10*g); ha=el+V(s*(.02-.30*d),-.22-.44*d-.24*g,-.24+.74*u-.10*d+.36*g); ha.z=max(.34,ha.z); leg(sh,el,ha,[.13,.11,.11],HT,SL if s>0 else YL)
        if s>0:   # espada a medio colar: mitad hierro, mitad fuego
            v=V(.10-.9*p.d+.5*p.u,-.35-.9*d+.35*u,.55+.75*u-.85*d+.2*g).normalized(); a=ha-v*.22; tube([a,ha+v*.16],.05,BR,6); b=ha+v*.18; w=v.cross(V(0,1,.2)).normalized(); n=v.cross(w).normalized(); L_=1.30
            for q,(m,x0,x1) in enumerate(((IR2,-.15,.02),(HT,.0,.13))): bm=bmesh.new(); P=[b+w*x0,b+w*x1,b+w*x1*.95+v*L_*(.82 if q else .74),b+w*x0*.25+v*L_*(1 if q else .86),b+w*x0+v*L_*.62]; A=[bm.verts.new(z+n*.05) for z in P]; B=[bm.verts.new(z-n*.05) for z in P]; bm.faces.new(A); bm.faces.new(B[::-1]); [bm.faces.new((A[i],B[i],B[(i+1)%5],A[(i+1)%5])) for i in range(5)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); _new(bm,m)
            tube([b-w*.26,b+w*.26],.05,BR,6)
        else: sph(ha,.12+.06*g,YL if g>.2 else HT,sub=2); [tube([ha+V((k-1)*.06,-.04,0),ha+V((k-1)*.10,-.10,-.14),ha+V((k-1)*.09,-.06,-.26)],[.045,.035,.006],HT,5) for k in range(3)]; (sph(ha+V(0,-.18,.10),.10+.16*g,YL,sub=2) if g>.2 else 0)
def reloj(p):   # d18 Relojero Ciego: esfera de reloj con venda, péndulo por cuerpo y cuatro brazos con manecillas
    GD=M((1,.80,.38)); BZ=M((.62,.44,.28)); IV=M((.95,.92,.86)); VO=M((.30,.24,.52)); VO2=M((.44,.36,.70)); LT=M((.62,.72,1),(1.8+2.4*p.gl)*(1-p.dead)); PK=M((1,.55,.85),(1.8+2*p.gl)*(1-p.dead)); h=.07*sin(p.w)*(p.c in('idle','walk')); H=1.18+h-.34*p.cr-.0*p.op; T=tors(p,H,.26); sw=.34*sin(p.w)*(1 if p.c in('idle','walk') else 0)+.5*(p.d-p.u)+.35*p.gl*sin(p.f*24)
    tube([T(0,0,0),T(0,0,.0)+V(sw*.35,.02,-.45),T(0,0,0)+V(sw*.75,.02,-.82)],.045,GD,7); q=T(0,0,0)+V(sw*.80,.02,-.90); q.z=max(.24,q.z); cyl(q,.24,.09,GD,seg=22,rot=(pi/2,0,0),bev=.02); cyl(q+V(0,-.05,0),.15,.03,PK,seg=18,rot=(pi/2,0,0))
    def gear(c,r,m,n,rot,a0,t=.07):
        E=Euler(rot).to_matrix(); torus(c,r,.05,m,rot,24,6); [box(c+E@V((r+.06)*cos(a),(r+.06)*sin(a),0),(.10,.09,t),m,(rot[0],rot[1],rot[2]) if 0 else tuple((E@Matrix.Rotation(a,3,'Z')).to_euler()),.01) for a in(a0+2*pi*k/n for k in range(n))]
    k0=p.w*(1/6 if p.c in('idle','walk') else .5); gear(T(0,.26,.62),.86+.06*p.op+.06*p.gl,GD,12,(pi/2,0,0),k0*1.0,.08); gear(T(-.52,.36,1.16),.24,BZ,8,(pi/2,0,0),-k0*1.5); gear(T(.56,.36,.20),.28,BZ,8,(pi/2,0,0),k0*1.5)
    [poly([(-.30+.07*j,-.05),(.30-.07*j,-.05),(.36,.5),(-.36,.5)],.05,VO if j else VO2,rot=(pi/2+.16*(1-2*j),0,0),c=T(0,.18-.34*j,-.42),bev=.02) for j in(0,1)]
    sph(T(0,0,.60),.52,VO,(1,.72,1),3); cyl(T(0,-.30,.60),.46,.12,GD,seg=28,rot=(pi/2,0,0),bev=.03); cyl(T(0,-.35,.60),.40,.06,IV,seg=28,rot=(pi/2,0,0)); [box(T(.33*cos(a),-.385,.60+.33*sin(a)),(.07 if k%3==0 else .04,.02,.025),VO,(0,-a,0),0) for k,a in enumerate(2*pi*k/12 for k in range(12))]
    for a,l,m in((p.w/3 if p.c in('idle','walk') else p.f*14,.28,PK),(-p.w/12+1 if p.c in('idle','walk') else -p.f*5,.18,VO)): tube([T(0,-.40,.60),T(l*sin(a),-.40,.60+l*cos(a))],[.028,.010],m,5)
    sph(T(0,-.40,.60),.045,GD,sub=1); torus(T(0,.02,1.04),.26,.07,VO2,(.1,0,0),20,6)
    hd=T(0,-.10,1.26+.02*sin(p.w)); sph(hd,.22,IV,(.88,1,1.15),3); torus(hd+V(0,.0,.05),.215,.065,VO,(.06,0,0),20,6,(.9,1.02,1)); [web([hd+V(s*.05,.20,.05),hd+V(s*.02,.20,-.04),hd+V(s*.28,.46+.05*sin(p.w),-.22),hd+V(s*.34,.44+.05*sin(p.w),-.10)],VO2) for s in(-1,1)]; tube([hd+V(-.06,-.21,-.12),hd+V(0,-.225,-.13-.05*p.op),hd+V(.06,-.21,-.12)],.013,VO,5); cyl(hd+V(0,.02,.32),.17,.26,VO,r2=.19,seg=14); cyl(hd+V(0,.02,.20),.30,.035,VO2,seg=18); torus(hd+V(0,.02,.245),.18,.025,GD,seg=18,sides=5); box(hd+V(0,.02,.50),(.05,.05,.12),GD); torus(hd+V(0,.02,.60),.08,.025,GD,(pi/2,0,.0),14,5)
    for s in(-1,1):
        for j in(0,1):   # brazo de arriba (minutero) y de abajo (segundero)
            u,d,st=arms(p,s,j==1); g=p.gl; sh=T(s*(.44-.04*j),.04,.88-.40*j); el=sh+V(s*(.42-.30*d-.04*j),-.10-.26*d+st*.2,(.10-.34*j)+.42*u-.05*d+.20*g); ha=el+V(s*(.10-.34*d+.10*g),-.26-.34*d,-.10-.10*j+.56*u-.18*d+.24*g); ha.z=max(.30,ha.z); leg(sh,el,ha,[.07,.055,.05],BZ,GD); L=.92 if j==0 else .62
            v=V(s*(.25-.6*d+.4*g),-.55-.8*d+.6*u+.2*g,.30+.85*u-.70*d+.5*g-.35*j*(1-u)).normalized(); w=v.cross(V(0,1,.1)); w=(w if w.length>.1 else V(1,0,0)).normalized(); a=ha-v*.12; tube([a,ha+v*.16],.04,GD,6); torus(ha+v*.22,.075,.022,GD,tuple(v.to_track_quat('X','Z').to_euler()),12,5); m=LT if j==0 else PK; bm=bmesh.new(); n=v.cross(w); P=[ha+v*.28,ha+v*(.28+L*.30)+w*.095,ha+v*(.28+L),ha+v*(.28+L*.30)-w*.095]; A=[bm.verts.new(z+n*.022) for z in P]; B=[bm.verts.new(z-n*.022) for z in P]; bm.faces.new(A); bm.faces.new(B[::-1]); [bm.faces.new((A[i],B[i],B[(i+1)%4],A[(i+1)%4])) for i in range(4)]; bmesh.ops.recalc_face_normals(bm,faces=bm.faces); _new(bm,m)
# id: (función, rol, eje de volteo [x = de espaldas, y = panza arriba], ángulo, altura del centro en pie, altura del centro tendido)
MOBS={'mantis':(mantis,'alien','y',1.75,.75,.36),'mush':(mush,'mech','x',-1.5,.70,.42),'boar':(boar,'golem','y',1.62,.95,.72),'worm':(worm,'alien','y',1.7,.45,.42),'anub':(anub,'mech','x',-1.52,.95,.26),'scarab':(scarab,'golem','y',2.8,.75,.80),
 'wolf':(wolf,'alien','y',1.62,.62,.32),'wisp':(wisp,'mech','x',-1.2,1.0,.42),'yeti':(yeti,'golem','x',-1.45,1.05,.62),'salam':(salam,'alien','y',2.75,.36,.36),'boiler':(boiler,'mech','x',-1.5,.95,.52),'tort':(tort,'golem','y',2.75,.70,.88),
 'manta':(manta,'alien','y',2.7,.92,.22),'eye':(eye,'mech','x',-.9,1.10,.42),'astro':(astro,'golem','x',-1.45,1.0,.42),
 'fund':(fund,'guard','x',-1.35,1.1,.72),'ent':(ent,'guard','y',1.45,1.2,.62),'rey':(rey,'guard','x',-1.4,1.1,.50),'campa':(campa,'guard','x',-1.4,1.0,.80),'molde':(molde,'guard','x',-1.42,1.1,.50),'reloj':(reloj,'guard','y',1.4,1.2,.50)}
DIRS=['S','SE','E','NE','N']
def clips(i): r=MOBS[i][1]; return {**{c:v for c,v in BASE.items() if r!='guard' or c not in('air','land','rise')},**ROLE[r]}
def place(i,p):
    """giro del cuerpo entero (derribo, muerte e inclinación del ataque) alrededor de su centro"""
    _,_,ax,an,hc,hl=MOBS[i]; R=Matrix.Rotation(an*p.lay,4,'X' if ax=='x' else 'Y')@Matrix.Rotation(p.pitch,4,'X'); return Matrix.Translation((0,0,hc+(hl-hc)*p.lay))@R@Matrix.Translation((0,0,-hc))
def main():
    arg=lambda n,d:sys.argv[sys.argv.index(n)+1].split(',') if n in sys.argv else d
    ids=sys.argv[1].split(',') if sys.argv[1]!='all' else list(MOBS); OUT=sys.argv[2]; part=[int(v) for v in arg('--part',['0/1'])[0].split('/')]; dirs=arg('--dirs',DIRS); frs=[int(v) for v in arg('--frames',[])]; q=0
    for i in ids:
        CL=clips(i); os.makedirs(f'{OUT}/{i}',exist_ok=True)
        for c in arg('--only',list(CL)):
            if c not in CL: continue
            n=CL[c][0]
            for k in range(n):
                q+=1
                if q%part[1]!=part[0] or (frs and k not in frs): continue
                if not frs and all(os.path.exists(f'{OUT}/{i}/{c}/{d}/{k:03d}.png') for d in dirs): continue   # reanudable (borra la carpeta del clip para rehacerlo)
                sc=scene(8,sun=2.5,amb=.85); sc.cycles.denoising_quality='FAST'; sc.render.use_persistent_data=True; sc.render.threads_mode='FIXED'; sc.render.threads=1; p=pose(c,k/n if CL[c][2] else (k+.5)/n); MOBS[i][0](p); T0=bpy.data.objects.new('p',None); sc.collection.objects.link(T0); pm=place(i,p)
                for o in list(sc.objects):
                    if o is not T0: o.parent=T0
                pts=np.concatenate([np.array([(o.matrix_basis@v.co)[:] for v in o.data.vertices]) for o in sc.objects if o.type=='MESH'])   # para renderizar solo el recuadro ocupado
                cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=SIZE/PPM; cam.data.clip_end=100
                up=Vector((0,sin(EL),cos(EL))); fwd=Vector((0,-cos(EL),sin(EL))); cam.location=up*((PIVY-SIZE/2)/PPM)+fwd*40; cam.rotation_euler=Euler((pi/2-EL,0,0)); sc.render.resolution_x=sc.render.resolution_y=SIZE*2
                l=bpy.data.lights.new('s','SUN'); l.energy=2.5; l.color=(1,.95,.86); l.angle=.15; lo=bpy.data.objects.new('s',l); sc.collection.objects.link(lo); lo.rotation_euler=Vector((-.28,-.62,1)).to_track_quat('Z','Y').to_euler()   # luz casi centrada: el reflejo de las direcciones oeste no la delata
                for j,d in enumerate(DIRS):
                    if d not in dirs: continue
                    os.makedirs(f'{OUT}/{i}/{c}/{d}',exist_ok=True); R=Matrix.Rotation(j*pi/4,4,'Z')@pm; T0.matrix_world=R; q3=pts@np.array(R.to_3x3()).T+np.array(R.translation); hx=q3[:,0]/SIZE*PPM+.5; hy=(q3@np.array(up)-(PIVY-SIZE/2)/PPM)/SIZE*PPM+.5; r=sc.render; r.use_border=True; r.use_crop_to_border=False; r.border_min_x,r.border_max_x,r.border_min_y,r.border_max_y=max(0,hx.min()-.012),min(1,hx.max()+.012),max(0,hy.min()-.012),min(1,hy.max()+.012); shot(sc,f'{OUT}/{i}/{c}/{d}/{k:03d}.png')
        EV={'claw':.5,'claw2':.5,'punch':.5,'swipe':.52,'smash':.58}
        json.dump({'size':SIZE,'pivot':[SIZE/2,PIVY],'px_per_m':PPM,'anims':{c:{'frames':v[0],'fps':v[1],'loop':bool(v[2]),**({'hit':EV[c]} if c in EV else {})} for c,v in CL.items()}},open(f'{OUT}/{i}/render_info.json','w'))
if __name__=='__main__': main()
