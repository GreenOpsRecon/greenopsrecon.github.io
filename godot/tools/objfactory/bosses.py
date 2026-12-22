# Jefes finales con modelo y animaciones PROPIAS (bpy procedural): queen = Reina de la Colmena (zona 1), root = Coloso de Raíz (2), scorp = Emperatriz Escorpión (3), levi = Leviatán Glacial (4), magma = Coloso de Magma (5), seraph = Serafín del Vacío (6).
# uso: python3 bosses.py queen|root|scorp|levi|magma|seraph RAWDIR [--part i/n] [--only clip,...]   luego: python3 ../enemyfactory/pack.py <id> RAWDIR
from kit import *
from kit import _new
import json
CL={'idle':(8,7,1),'walk':(10,10,1),'alert':(10,10,0),'swipe':(12,13,0),'smash':(14,13,0),'cast':(12,11,0),'hit':(3,10,0),'death':(12,9,0)}   # fotogramas, fps, bucle
EV={'swipe':{'hit':.5},'smash':{'hit':.6},'cast':{'fire':[.5]}}
SIZE=400; PPM=54.0; PIVY=312
def ease(a,b,t): t=max(0,min(1,(t-a)/(b-a))); return t*t*(3-2*t)
def bump(t,a,b,c): return ease(a,b,t)*(1-ease(b,c,t))
def limb(p,mat,r,j=None,jr=.0,sides=8): 
    tube(p,r,mat,sides)
    if j: [sph(q,jr,j) for q in p[1:-1]]
def queen(c,f):
    """reina insectoide: abdomen luminoso con huevos, tórax erguido, corona de púas, 2 guadañas-brazo, 2 brazos menores, 6 patas y alas de membrana. Mira hacia -y"""
    CH=M((.36,.20,.50)); CH2=M((.52,.30,.66)); FL=M((.80,.34,.66)); GL=M((1,.35,.85),2.0); TX=M((.6,1,.3),2.2); BN=M((.93,.86,.90)); WG=M((.95,.55,.95),.5)
    w=2*pi*f; br=.04*sin(w) if c in('idle','walk') else 0; lean=0.0; rise=0.0; al=ar=0.0; mo=0; fall=0; spread=.35+.1*sin(w)
    if c=='alert': rise=.35*bump(f,0,.5,1); mo=bump(f,.1,.5,1); spread=.35+.8*mo; al=ar=mo
    if c=='swipe': al=-.8*bump(f,0,.3,.5)+1.7*bump(f,.36,.52,.95); ar=-.8*bump(f,.1,.38,.55)+1.7*bump(f,.42,.58,1); lean=.35*bump(f,.3,.52,1)
    if c=='smash': rise=.9*bump(f,0,.42,.62); al=ar=-1.2*bump(f,0,.42,.6)+1.5*bump(f,.5,.62,1); lean=.55*bump(f,.45,.62,1); spread=.35+.9*bump(f,0,.42,.7)
    if c=='cast': mo=bump(f,.05,.5,.95); rise=.25*mo; al=ar=-.6*mo; spread=.35+.9*mo
    if c=='hit': lean=-.25*sin(pi*f); 
    if c=='death': fall=ease(.05,.7,f); lean=.8*fall; spread=.35-.6*fall; mo=bump(f,0,.2,.5)
    H=1.15+br+rise*.5-.72*fall
    def T(x,y,z): z2=z-1.0; return Vector((x,y-lean*z2*.9,H+z2*(1-.35*fall)-abs(lean)*z2*.12))
    # abdomen (detrás, +y) segmentado y luminoso
    for k in range(6): r=[.42,.60,.70,.66,.50,.28][k]; y=.45+k*.42; z=H-.12-.06*k+.05*sin(w+k*.6)+(.10*k if c=='cast' else 0)*mo; sph((0,y,max(r*.8,z)),r,CH if k%2 else CH2,(1,.62,.85),3); torus((0,y+.20,max(r*.8,z)),r*.86,.05,GL if k in(1,3) else FL,(pi/2,0,0),20,6,(1,.95,1))
    for k in range(7): a=k*1.3; y=.9+.25*(k%4); sph((.52*cos(a),y,max(.5,H-.02)+.42*abs(sin(a))),.13,TX if (k+int(f*8))%3==0 else M((.7,.95,.45),.8),(1,1,1.2),2)
    for s in (-1,1):   # patas
        for k in range(3):
            ph=w+k*2.1+(pi if s>0 else 0); st=(.30*sin(ph) if c=='walk' else 0); up=(max(0,cos(ph))*.28 if c=='walk' else 0); y=-.1+k*.45; fx=s*(1.25+.12*k); limb([(s*.25,y*.6,H-.15),(s*.85,y+st*.5,H+.42-.5*fall+up*.6),(fx,y+st,.45*(1-fall)+.1+up),(fx*1.12,y+st*1.1,up)],CH,[.13,.10,.075,.02],CH2,.11)
    # tórax y cuello
    pts=[T(0,.1,1.0),T(0,.02,1.35),T(0,-.05,1.75),T(0,-.12,2.05)]; limb(pts,CH,[.36,.33,.38,.18]); 
    for k in range(3): p=T(0,-.27,1.25+.24*k); sph(p,.20-.02*k,FL,(1.2,.5,.7),2)
    sph(T(0,-.32,1.68),.13+.02*sin(w),GL,(1,.6,1.3),2)
    for s in (-1,1): sph(T(s*.40,-.05,1.85),.21,CH2,(1.1,1,.9)); [shard(T(s*(.45+.05*k),.05,1.95),.06,.35-.06*k,BN,(0,s*(.7+.3*k)),0,5) for k in range(3)]
    hd=T(0,-.30,2.28); sph(hd,.27,CH2,(.95,1.15,1.05)); sph(hd+Vector((0,-.14,-.12-.06*mo)),.17,FL,(1,.9,.6+.7*mo),2)
    for s in (-1,1):
        sph(hd+Vector((s*.13,-.22,.05)),.075,TX,(1,.7,1.3),2); tube([hd+Vector((s*.12,-.24,-.12)),hd+Vector((s*(.20+.08*mo),-.40,-.22)),hd+Vector((s*.06,-.46,-.34))],[.05,.045,.01],BN,6)
    for k in range(7): a=pi*(k+.5)/7; L=.55+.45*sin(a); d=Vector((-cos(a)*.9,.35,sin(a)*.9+.1)).normalized(); tube([hd+d*.20,hd+d*(.2+L*.55)+Vector((0,.05,0)),hd+d*(.2+L)+Vector((0,.16,.05))],[.075,.05,.008],GL if k%2 else BN,6)
    for s,a in ((-1,al),(1,ar)):   # guadañas
        sh=T(s*.45,-.08,1.85); el=sh+Vector((s*(.55-.25*max(a,0)),-.10-.45*max(a,0),.18+.55*max(-a,0)-.25*max(a,0))); wr=el+Vector((s*(.10-.45*max(a,0)),-.40-.35*max(a,0)+.2*max(-a,0),.10+.65*max(-a,0)-.30*max(a,0))); limb([sh,el,wr],CH2,[.12,.10,.09],CH,.13); d=Vector((-s*.25*max(a,.1),-.55-.3*max(a,0),-.75+1.2*max(-a,0))).normalized(); n=d.cross(Vector((s,0,0))).normalized()
        tube([wr,wr+d*.35+n*.10,wr+d*.75+n*.10,wr+d*1.15-n*.06],[.11,.12,.08,.006],BN,6); tube([wr+d*.1-n*.05,wr+d*.6-n*.0,wr+d*1.0-n*.08],[.03,.03,.005],GL,5)
        s2=T(s*.28,-.2,1.5); limb([s2,s2+Vector((s*.25,-.22,-.12+.3*mo)),s2+Vector((s*(.10+.25*mo),-.48,.02+.45*mo))],CH,[.06,.05,.03],CH2,.055)
        for k in range(2):   # alas
            b=T(s*.2,.18,1.8); q=spread*(1 if k==0 else .55); fl=.10*sin(2*w+k); tip=b+Vector((s*(1.0+.5*q),.75-.2*k,.35+.9*q-.8*k*.7+fl)); mid=b+Vector((s*.75,.35,.55*q+.35-.4*k+fl*.5)); low=b+Vector((s*.55,.95,-.35-.2*k)); bm=bmesh.new(); v=[bm.verts.new(x) for x in (b,mid,tip,tip.lerp(low,.45)+Vector((0,0,-.12)),low)]; bm.faces.new(v); _w=_new(bm,WG); [tube([b,x.co.copy() if hasattr(x,'co') else x],.022,CH,5) for x in (mid,tip,low)]; tube([mid,tip],.022,CH,5)
def root(c,f):
    """coloso de madera viva: tronco nudoso, corazón de savia, asta de ramas con hojas, brazos de raíz enormes y piedra con musgo en los hombros"""
    BK=M((.42,.30,.20)); BK2=M((.54,.40,.26)); DKB=M((.28,.20,.15)); LF=M((.38,.62,.26)); LF2=M((.62,.80,.32)); ST=M((.50,.53,.58)); SV=M((.55,1,.45),2.2); EY=M((1,.85,.35),3)
    w=2*pi*f; sw=.03*sin(w); al=ar=0.0; cr=0.0; lean=0.0; fall=0; gl=0; stp=0
    if c=='walk': stp=1; sw=.09*sin(w)
    if c=='alert': al=ar=-1.0*bump(f,0,.5,1); lean=-.18*bump(f,0,.5,1); gl=bump(f,0,.5,1)
    if c=='swipe': ar=-1.0*bump(f,0,.32,.5)+1.35*bump(f,.38,.52,1); al=-.3*bump(f,.2,.5,1); lean=.25*bump(f,.32,.52,1); sw=.30*bump(f,.0,.32,.5)-.35*bump(f,.4,.54,1)
    if c=='smash': al=ar=-1.7*bump(f,0,.42,.6)+1.7*bump(f,.5,.62,1); lean=-.25*bump(f,0,.42,.6)+.6*bump(f,.5,.62,1); cr=.3*bump(f,.5,.64,1)
    if c=='cast': al=ar=-1.35*bump(f,.05,.5,.95); gl=bump(f,.05,.5,.95); lean=-.15*gl
    if c=='hit': lean=-.22*sin(pi*f)
    if c=='death': fall=ease(.05,.75,f); lean=.9*fall; cr=.85*fall
    H=1.05-.62*cr
    def T(x,y,z): q=z-1.0; return Vector((x+sw*q,y-lean*q*.85,H+q*(1-.40*fall)-abs(lean)*q*.1))
    for s in (-1,1):   # piernas-raíz
        ph=w+(pi if s>0 else 0); st=.42*sin(ph)*stp; up=max(0,cos(ph))*.30*stp; fx=s*.52; tube([T(s*.30,0,1.0),(fx*1.12,-.12-st*.5,H*.55+up*.6+.08),(fx,-st,.18+up)],[.32,.27,.25],BK,9)
        for k in range(4): a=-pi/2+(k-1.5)*.75; tube([(fx,-st,.20+up),(fx+.34*cos(a),-st+.34*sin(a),.12+up),(fx+.58*cos(a),-st+.58*sin(a),.02+up)],[.15,.10,.02],BK2,6)
    tube([T(0,0,.85),T(0,.02,1.35),T(0,0,1.95),T(0,-.05,2.35)],[.48,.56,.72,.42],BK,11); 
    for k in range(7): a=2*pi*k/7+.3; tube([T(.46*cos(a),.40*sin(a),.9),T(.58*cos(a+.3),.50*sin(a+.3),1.5),T(.66*cos(a+.55),.55*sin(a+.55),2.1)],[.07,.10,.05],BK2 if k%2 else DKB,6)
    for k in range(3): r=.24-.05*k; sph(T(0,-.66-.06*k,1.72),r+.02*sin(w),SV if k else M((.35,.85,.35),1.0+gl),(1,.55,1.2),2)   # corazón de savia
    for k in range(6): a=2*pi*k/6; tube([T(.20*cos(a),-.74,1.72+.26*sin(a)),T(.44*cos(a+.2),-.64,1.72+.46*sin(a+.2))],[.035,.012],SV,5)
    for s,a in ((-1,al),(1,ar)):
        sh=T(s*.78,0,2.12); [rock(sh+Vector((s*(.02+.16*k),.05-.1*k,.18-.14*k)),.34-.06*k,ST,k+3) for k in range(3)]; sph(sh+Vector((s*.02,.0,.42)),.27,LF,(1.25,1.1,.45),2,.12,3)
        u=max(-a,0); d=max(a,0); el=sh+Vector((s*(.50-.15*d),-.10-.55*d,-.58+1.05*u+.15*d)); ha=el+Vector((s*(.02-.30*d),-.30-.55*d+.15*u,-.62+1.15*u-.28*d)); ha.z=max(.22,ha.z); tube([sh,el,ha],[.27,.25,.34],BK,9); tube([sh+Vector((s*.1,.12,0)),el+Vector((s*.16,.08,.05)),ha+Vector((s*.1,.1,.1))],[.09,.10,.06],BK2,6); sph(ha,.36,BK2,(1,1,.9),2,.12,5)
        for k in range(4): an=(k-1.5)*.55; dr=Vector((s*sin(an)*.6+(k-1.5)*.16,-.55,-.45+.9*u)).normalized(); tube([ha+dr*.18,ha+dr*.46+Vector((0,0,-.03)),ha+dr*.68],[.11,.08,.02],DKB,6)
        sph(ha+Vector((0,.05,.26)),.18,LF2,(1.3,1.2,.4),2,.1,k)
    hd=T(0,-.30,2.48); sph(hd,.36,BK2,(1,1,1.05),2,.07,2); tube([hd+Vector((0,-.30,-.16)),hd+Vector((0,-.42,-.40)),hd+Vector((.03,-.34,-.62))],[.17,.11,.02],LF,7)
    box(hd+Vector((0,-.32,.14)),(.56,.14,.10),DKB,(.2,0,0),.03)
    for s in (-1,1):
        sph(hd+Vector((s*.14,-.33,.03)),.07+.02*gl,EY,(1.3,.7,.8),2); b=hd+Vector((s*.18,.05,.22)); p1=b+Vector((s*.38,.10,.32)); p2=p1+Vector((s*.22,-.02,.48)); tube([b,p1,p2],[.13,.10,.02],BK,7)
        for q,dv in ((p1,(s*.40,-.05,.10)),(b.lerp(p1,.6),(s*.02,-.12,.45)),(p1.lerp(p2,.5),(-s*.25,.0,.28))): v=Vector(dv); tube([q,q+v],[.07,.015],BK,6); sph(q+v,.16,LF if s>0 else LF2,(1.2,1.1,.7),2,.15,int(abs(q.x)*9))
        sph(p2,.20,LF2 if s>0 else LF,(1.2,1.1,.7),2,.15,4)
    sph(T(0,.42,2.25),.42,LF,(1.3,.8,.6),2,.14,8)
def scorp(c,f):
    """emperatriz escorpión: caparazón segmentado de arenisca, 8 patas, dos pinzas enormes, cola arqueada con aguijón luminoso y corona de ámbar"""
    CH=M((.62,.36,.18)); CH2=M((.84,.60,.32)); DK=M((.34,.18,.12)); BN=M((.96,.88,.70)); AM=M((1,.66,.15),2.4); CY=M((.25,1,.88),2.4)
    w=2*pi*f; br=.03*sin(w); al=ar=0.0; tl=0.0; ts=0.0; op=.25; rise=0; fall=0; lean=0; stp=c=='walk'
    if c=='alert': rise=.30*bump(f,0,.5,1); op=.25+.7*bump(f,0,.5,1); tl=-.25*bump(f,0,.5,1); al=ar=-.7*bump(f,0,.5,1)
    if c=='swipe': ar=-1.0*bump(f,0,.32,.5)+1.3*bump(f,.38,.52,1); al=-.6*bump(f,.1,.45,.6)+1.1*bump(f,.5,.64,1); op=.25+.7*bump(f,0,.34,.52); lean=.2*bump(f,.34,.52,1)
    if c=='smash': tl=-.45*bump(f,0,.42,.58); ts=bump(f,.48,.62,1); lean=.25*ts; rise=.12*bump(f,0,.4,.6); al=ar=-.5*bump(f,0,.42,.7)
    if c=='cast': al=ar=-1.0*bump(f,.05,.5,.95); op=.25+.8*bump(f,.05,.5,.95); tl=-.30*bump(f,.05,.5,.95); rise=.2*bump(f,.05,.5,.95)
    if c=='hit': lean=-.25*sin(pi*f); al=ar=-.3*sin(pi*f)
    if c=='death': fall=ease(.05,.7,f); op=.1; tl=.5*fall
    H=.95+br+rise*.4-.55*fall; bk=.55*bump(f,.28,.54,.9)*(c=='swipe'); P=lambda x,y,z:Vector((x,y+bk,H+z+rise*(-y)*.35-lean*y*-.15))   # bk: retrocede al cerrar las pinzas (no salirse del fotograma)
    for k in range(6): r=[.50,.66,.72,.66,.54,.40][k]; y=-.55+k*.36; sph(P(0,y,0),r,CH if k%2 else CH2,(1.18,.55,.62),3); torus(P(0,y+.12,.02),r*.98,.045,DK,(pi/2,0,0),18,6,(1.15,.62,1))
    for k in range(5): shard(P(0,-.35+k*.36,.36),.10,.40-.03*k,AM if k%2==0 else BN,(-.35,0,0),k,5)
    for s in (-1,1):
        for k in range(4):   # patas
            ph=w+k*1.7+(pi if s>0 else 0); st=.26*sin(ph)*stp; up=max(0,cos(ph))*.26*stp; y=-.40+k*.42; fx=s*(1.45+.12*sin(k*1.4)); fy=y+(k-1.4)*.34+st
            limb([P(s*.55,y,-.05),(s*1.02,y+(k-1.4)*.16+st*.5,H+.55-.75*fall+up*.6),(fx,fy,.42*(1-fall)+.10+up),(fx*1.10,fy*1.06,up)],CH2 if k%2 else CH,[.13,.11,.08,.02],DK,.10)
    a=[-.10,.32,.70,1.02,1.40,1.95,2.5]; pt=P(0,1.35,.05); T=[pt]; an=.35   # cola: arco hacia delante; al golpear se estira por encima del cuerpo
    for k in range(8): an+=.40+.12*tl-.13*ts-.10*fall*(k>1); L=.46*(1+.42*ts); pt=pt+Vector((.05*sin(w+k*.5)*(c in('idle','walk')),L*cos(an),L*sin(an))); pt.z=max(.18,pt.z); T.append(pt)
    for k,q in enumerate(T[:-1]): sph(q,.31-.018*k,CH2 if k%2 else CH,(1,1,1),2); sph(q+Vector((0,0,.20)),.07,AM,(1,1,1.6),1)
    tube(T,[.22-.013*k for k in range(9)],DK,8); d=(T[-1]-T[-2]).normalized(); sph(T[-1],.30,CH2,(1,1,1.1),2); sph(T[-1]+d*.12,.19,AM,(1,1,1),2); tube([T[-1]+d*.18,T[-1]+d*.52+Vector((0,-.05,-.10)),T[-1]+d*.80+Vector((0,-.05,-.34))],[.13,.09,.01],BN,7)
    hd=P(0,-.92,.10); sph(hd,.44,CH2,(1.15,.95,.75),3)
    for s in (-1,1):
        for k in range(3): sph(hd+Vector((s*(.10+.11*k),-.36+.05*k,.12+.05*k)),.065-.008*k,CY,(1,.7,1),2)
        tube([hd+Vector((s*.14,-.34,-.14)),hd+Vector((s*.22,-.56,-.20)),hd+Vector((s*.06,-.66,-.24))],[.09,.07,.015],BN,6)
        for k in range(3): tube([hd+Vector((s*.12*(k+.5),.05,.28)),hd+Vector((s*(.20+.16*k),.10,.62-.08*k)),hd+Vector((s*(.24+.24*k),.02,.92-.16*k))],[.07,.05,.008],AM if k==1 else BN,6)
    for s,q in ((-1,al),(1,ar)):   # pinzas
        u=max(-q,0); g=max(q,0); sh=P(s*.62,-.62,.05); el=Vector((s*(1.35-.35*g),-1.05-.25*g,H+.18+.65*u-.8*fall*.5)); wr=Vector((s*(1.25-.75*g+.25*u),-1.62-.55*g+.35*u,H+.10+.95*u-.62*fall)); el.y+=bk; wr.y+=bk; wr.z=max(.30,wr.z); limb([sh,el,wr],CH,[.18,.17,.16],CH2,.22)
        d=Vector((-s*(.10+.45*g),-1,.10+.5*u)).normalized(); n=Vector((0,0,1)).cross(d).normalized(); ha=wr+d*.42; sph(ha,.42,CH2,(.95,1.25,.72),3); sph(ha+Vector((0,0,.22)),.12,AM,(1,1.5,.6),2)
        for e,m in ((1,CH),(-1,DK)): o=n*e*(.10+.34*op); tube([ha+d*.20+n*e*.20,ha+d*.55+o*1.15+n*e*.10,ha+d*.95+o*.95,ha+d*1.28+o*.25],[.21,.18,.12,.015],m if e<0 else CH2,8)
def levi(c,f):
    """leviatán glacial: serpiente de hielo con el cuello alzado, aletas de cristal, coraza de escarcha y fauces luminosas; el cuerpo se arrastra en S"""
    IC=M((.30,.52,.80)); IC2=M((.62,.84,.97)); DK=M((.14,.24,.46)); BL=M((.84,.92,1)); GL=M((.35,1,.95),2.6); VI=M((.75,.55,1),2.0)
    w=2*pi*f; nk=0.0; sd=0.0; fw=0.0; mo=.06; fall=0; am=.42 if c=='walk' else .30; ph=w if c=='walk' else .35*sin(w)
    if c in('idle','walk'): nk=.05*sin(w); sd=.10*sin(w)
    if c=='alert': nk=.30*bump(f,0,.5,1); mo=.06+.55*bump(f,.1,.5,1)
    if c=='swipe': sd=1.25*bump(f,0,.30,.5)-1.35*bump(f,.34,.52,1); fw=.75*bump(f,.32,.50,1); mo=.1+.5*bump(f,.2,.5,1); nk=-.25*bump(f,.32,.5,1)
    if c=='smash': nk=.42*bump(f,0,.42,.58)-.95*bump(f,.5,.62,1); fw=-.5*bump(f,0,.42,.58)+1.15*bump(f,.5,.62,1); mo=.06+.6*bump(f,.1,.5,1)
    if c=='cast': nk=.35*bump(f,.05,.5,.95); fw=.25*bump(f,.3,.5,.95); mo=.06+.75*bump(f,.05,.5,.95)
    if c=='hit': fw=-.45*sin(pi*f); mo=.4
    if c=='death': fall=ease(.05,.72,f); mo=.5*fall; sd=.7*fall
    HZ=(2.35+nk)*(1-.86*fall); B=[]   # curva: cola -> cuerpo en el suelo -> cuello
    for k in range(11): q=k/10; B.append(Vector((am*1.55*sin(q*5.2-ph)*(1-.55*q)*(1-.0*q)+.0,2.35-2.25*q,.20+.34*sin(q*pi/2))))
    neck=[Vector((.05*sd,-.10,.85*(1-.5*fall)+.1)),Vector((.22*sd,.10-.05*fw,HZ*.52+.12)),Vector((.60*sd,-.05-.45*fw,HZ*.80+.12)),Vector((1.0*sd,-.45-.95*fw-.5*fall,HZ+.05))]; A=B+neck; R=[.05,.13,.20,.28,.35,.41,.46,.50,.52,.53,.54,.52,.44,.37,.33]
    fine=[]; rr=[]
    for k in range(len(A)-1):
        p0,p1,p2,p3=A[max(k-1,0)],A[k],A[k+1],A[min(k+2,len(A)-1)]
        for j in range(3): t=j/3; fine.append(.5*((2*p1)+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3)); rr.append(R[k]*(1-t)+R[k+1]*t)
    fine.append(A[-1]); rr.append(R[-1])
    for q,r in zip(fine,rr): q.z=max(q.z,r*.85)
    tube(fine,rr,IC,12)
    for k in range(1,len(fine)-1):
        d=(fine[k+1]-fine[k-1]).normalized(); bk=Vector((0,0,1))-d*d.z; bk=bk.normalized() if bk.length>.35 else Vector((0,1,0)); s=Vector((1,0,0))
        if d.z>.55: bk=Vector((0,1,-.1)).normalized()
        r=rr[k]; sph(fine[k]-bk*r*.42,r*.80,IC2 if k%2 else BL,(1,1,1),2)
        if k%2==0: tube([fine[k]+bk*r*.7,fine[k]+bk*(r*1.05+.16)+d*-.06,fine[k]+bk*(r*1.25+.42)-d*.16],[.11,.075,.008],BL if k%4 else GL,5)
        if k%3==0: [sph(fine[k]+s*e*r*.86+bk*.05,.075,GL,(1,1,1),2) for e in (-1,1)]
    for e in (-1,1):   # aletas delanteras de cristal
        b=Vector((e*.45,-.05,.62*(1-.4*fall))); fl=.12*sin(w+(e>0))
        for k in range(4): a=.15+.42*k; L=1.25-.16*k; tip=b+Vector((e*L*cos(a*.8),-.45+.55*k*.8,-.42+.30*k+fl)); tip.z=max(.04,tip.z); tube([b,b.lerp(tip,.55)+Vector((0,0,.16)),tip],[.15,.11,.012],IC2 if k%2 else BL,6)
    hd=A[-1]; dr=Vector((.45*sd-.3*sd*(c=='swipe'),-1,-.10-.55*max(fw,0)+.35*nk)).normalized(); up=Vector((0,0,1)); up=(up-dr*up.dot(dr)).normalized(); sx=dr.cross(up).normalized(); Q=lambda x,y,z:hd+sx*x+dr*y+up*z
    sph(hd,.42,IC,(1,1.05,.9),3); tube([Q(0,.05,.10),Q(0,.50,.10),Q(0,.95,.04)],[.36,.29,.15],IC2,9); tube([Q(0,.02,-.16-.10*mo),Q(0,.42,-.20-.42*mo),Q(0,.80,-.18-.72*mo)],[.27,.20,.10],DK,8); sph(Q(0,.36,-.06-.20*mo),.20,GL,(.8,1.3,.5+mo),2)
    for e in (-1,1):
        sph(Q(e*.25,.34,.24),.10,GL,(1,1,1),2); tube([Q(e*.20,.10,.30),Q(e*.42,-.32,.62),Q(e*.40,-.85,.80)],[.11,.08,.01],BL,6); tube([Q(e*.32,.0,.02),Q(e*.72,-.30,.12),Q(e*.98,-.70,.02)],[.12,.09,.01],VI,5); tube([Q(e*.32,.02,-.14),Q(e*.62,-.25,-.22),Q(e*.76,-.52,-.40)],[.10,.07,.01],BL,5)
        for k in range(4): y=.35+.17*k; x=e*(.24-.035*k); tube([Q(x,y,-.02),Q(x*1.02,y+.02,-.24)],[.05,.006],BL,5); tube([Q(x*.8,y,-.20-.55*mo*(y)),Q(x*.8,y+.02,.0-.55*mo*y)],[.04,.006],BL,5)
def magma(c,f):
    """coloso de magma: horno viviente sin cuello, rostro en el pecho, placas de basalto sobre roca fundida, hombros-chimenea y puños de columnas"""
    BS=M((.24,.20,.24)); BS2=M((.40,.34,.37)); DK=M((.12,.10,.13)); LV=M((.92,.24,.04),1.7); HT=M((1,.80,.28),3.2); BR=M((.80,.54,.24))
    w=2*pi*f; al=ar=0.0; lean=.10; cr=0; fall=0; gl=.5+.2*sin(w); stp=c=='walk'; sw=.08*sin(w) if stp else 0; mo=.10
    if c=='alert': al=ar=-.9*bump(f,0,.5,1); lean=-.15*bump(f,0,.5,1); mo=.1+.6*bump(f,0,.5,1); gl=1
    if c=='swipe': ar=-1.1*bump(f,0,.32,.5)+1.4*bump(f,.38,.52,1); al=.3*bump(f,.2,.5,1); lean=.10+.25*bump(f,.32,.52,1); sw=.35*bump(f,0,.32,.5)-.45*bump(f,.4,.54,1)
    if c=='smash': al=ar=-1.7*bump(f,0,.42,.6)+1.75*bump(f,.5,.62,1); lean=-.2*bump(f,0,.42,.6)+.6*bump(f,.5,.62,1); cr=.28*bump(f,.5,.64,1); mo=.5*bump(f,.2,.55,1)
    if c=='cast': al=ar=-1.2*bump(f,.05,.5,.95); mo=.1+.9*bump(f,.05,.5,.95); gl=1.2; lean=-.22*bump(f,.05,.5,.95)
    if c=='hit': lean=-.2*sin(pi*f)
    if c=='death': fall=ease(.05,.75,f); cr=.75*fall; lean=.7*fall; gl=1-fall
    H=.95-.55*cr; T=lambda x,y,z:Vector((x+sw*(z-1),y-lean*(z-1)*.85,H+(z-1)*(1-.35*fall)))
    for s in (-1,1):
        ph=w+(pi if s>0 else 0); st=.40*sin(ph)*stp; up=max(0,cos(ph))*.28*stp; fx=s*.60; tube([T(s*.42,0,1.05),(fx,-st*.5,H*.5+up*.6+.1),(fx,-st,.2+up)],[.24,.22,.24],LV,8)
        for k in range(3): rock(Vector((fx+s*.04,-st*(.3+.35*k),(H*.85-.30*k)+up*(k/2)+.05)).lerp(Vector((fx,-st,.22+up)),k*.33),.36-.02*k,BS if k%2 else BS2,k+(5 if s>0 else 0))
        box((fx,-st-.08,.13+up),(.62,.80,.26),BS2,(0,0,0),.06); [box((fx+(q-1)*.20,-st-.50,.10+up),(.16,.24,.18),DK,(0,0,0),.03) for q in range(3)]
    sph(T(0,.05,1.75),.86,LV,(1.12,.86,1.0),3)   # cuerpo fundido y placas de basalto encima
    for k in range(9): a=2*pi*k/9+.2; z=1.25+.55*(k%3)*.9; r=.80-.10*abs(z-1.75); front=sin(a)<-.45; (None if front and k%3!=0 else rock(T(r*1.08*cos(a),.05+r*.86*sin(a),z),.40,BS if k%2 else BS2,k+3))
    for k in range(5): a=pi*(k+.5)/5; rock(T(.72*cos(a),.28+.18*sin(a),2.42+.10*sin(a)),.36,BS2 if k%2 else BS,k+20)
    for s in (-1,1): sph(T(s*.27,-.80,1.96),.12+.02*gl,HT,(1.35,.6,.62),2); box(T(s*.29,-.80,2.11),(.52,.30,.17),DK,(0,-s*.42,0),.03); rock(T(s*.62,-.55,1.72),.30,BS,41+s); rock(T(s*.50,-.62,1.28),.24,BS2,47+s)   # rostro-horno con ceño y mejillas de basalto
    [rock(T(-.36+.36*k,-.50,2.38+.05*(k%2)),.30,BS2 if k%2 else BS,51+k) for k in range(3)]; rock(T(0,-.78,1.90),.13,BS,57)
    for k in range(7): a=pi*(k+.5)/7; tube([T(.80*cos(a),-.60*abs(sin(a))-.10,1.10+.1*(k%2)),T(.55*cos(a),-.72*sin(a)-.06,.98)],[.13,.09],BS if k%2 else DK,5)
    box(T(0,-.70,1.50),(.92,.18,.20+.42*mo),HT,(.05,0,0),.04)
    for k in range(5): box(T(-.36+.18*k,-.80,1.50),(.055,.10,.36+.42*mo),BR,(.05,0,0),.015)
    box(T(0,-.76,1.72+.24*mo),(1.06,.20,.12),BR,(.05,0,0),.03); box(T(0,-.76,1.30-.24*mo),(1.06,.20,.12),BR,(.05,0,0),.03)
    for s,a in ((-1,al),(1,ar)):
        u=max(-a,0); d=max(a,0); sh=T(s*1.02,.02,2.20); el=sh+Vector((s*(.40-.12*d),-.12-.55*d,-.58+1.0*u+.12*d)); ha=el+Vector((s*(.02-.34*d),-.32-.60*d+.15*u,-.60+1.15*u-.25*d)); ha.z=max(.36,ha.z); tube([sh,el,ha],[.22,.20,.24],LV,8)
        rock(sh,.50,BS,31+s); rock(sh.lerp(el,.62),.33,BS2,33+s); rock(el.lerp(ha,.45),.38,BS,35+s); cyl_=[(-.2,-.2),(.2,-.2),(0,.05),(-.22,.22),(.22,.22),(0,-.34)]
        ax=(ha-el).normalized()
        for k,(x,y) in enumerate(cyl_): q=ax.cross(Vector((1,0,0))).normalized(); r=ax.cross(q).normalized(); o=ha+q*x+r*y; tube([o-ax*.26,o+ax*(.34+.07*(k%3))],[.21,.20],BS2 if k%2 else BS,6)
        sph(ha-ax*.05,.40,LV,(1,1,1),2); torus(ha-ax*.30,.34,.06,BR,Vector(ax).to_track_quat('Z','Y').to_euler(),16,6)
        ch=sh+Vector((s*.02,.12,.30)); tube([ch,ch+Vector((s*.10,.06,.42)),ch+Vector((s*.14,.08,.72))],[.24,.20,.23],BS2,9); torus(ch+Vector((s*.14,.08,.72)),.21,.05,BR,(0,0,0),14,6); sph(ch+Vector((s*.14,.08,.74)),.17,HT,(1,1,.6+.5*gl),2)
        for k in range(3): fz=.80+.20*k+.06*sin(w*2+k+s); sph(ch+Vector((s*.15+.05*sin(w+k*2),.10+.03*k,fz)),max(.03,.13-.035*k)*(.6+.5*gl),LV if k else HT,(1,1,1.5),2)
def seraph(c,f):
    """serafín del vacío: figura flotante de mármol con máscara dorada, manto que se deshace en cristal, seis alas de plumas-hoja, halo partido y dos filos de luz"""
    MB=M((.88,.86,.95)); MB2=M((.68,.64,.84)); GD=M((.95,.72,.30)); VO=M((.20,.12,.40)); LT=M((.45,.95,1),2.6); PK=M((.95,.55,1),2.0)
    w=2*pi*f; fl=.10*sin(w); al=ar=0.0; sp=.45+.10*sin(w); lean=0.10 if c=='walk' else 0; fall=0; rise=0; op=0
    if c=='alert': sp=.45+.75*bump(f,0,.5,1); rise=.30*bump(f,0,.5,1); al=ar=-.5*bump(f,0,.5,1)
    if c=='swipe': ar=-1.1*bump(f,0,.32,.5)+1.4*bump(f,.38,.52,1); al=-.7*bump(f,.15,.45,.6)+1.2*bump(f,.52,.66,1); lean=.35*bump(f,.32,.54,1); sp=.45+.4*bump(f,0,.32,.6)
    if c=='smash': rise=.64*bump(f,0,.42,.60)-.35*bump(f,.52,.62,1); al=ar=-1.6*bump(f,0,.42,.6)+1.6*bump(f,.5,.62,1); lean=-.15*bump(f,0,.42,.6)+.5*bump(f,.5,.62,1); sp=.45+.85*bump(f,0,.42,.62)-.25*bump(f,.5,.62,1)
    if c=='cast': op=bump(f,.05,.5,.95); rise=.35*op; sp=.45+.95*op; al=ar=-.35*op
    if c=='hit': lean=-.35*sin(pi*f)
    if c=='death': fall=ease(.05,.8,f); lean=.55*fall; sp=.45-.75*fall; rise=-.55*fall
    H=1.35+fl*(1-fall)+rise; T=lambda x,y,z:Vector((x,y-lean*(z-1)*.9,max(.08,H+(z-1)*(1-.30*fall))))
    tube([T(0,.18,-.10),T(0,.10,.35),T(0,.02,.85),T(0,0,1.15)],[.06,.36,.33,.24],VO,12)   # manto
    for k in range(10): a=2*pi*k/10; r=.40+.05*sin(w+k); tube([T(.22*cos(a),.16*sin(a),1.12),T(.40*cos(a),.05+.34*sin(a),.62),T(r*cos(a),.12+r*sin(a),.20),T(r*.7*cos(a),.22+r*.7*sin(a),-.12-.10*(k%3))],[.07,.13,.12,.01],MB if k%2 else MB2,6)
    for k in range(5): a=w+2*pi*k/5; shard(T(.50*cos(a),.15+.50*sin(a),-.05+.12*sin(w+k)),.07,.30,LT if k%2 else PK,(pi,0,0),k,5)
    tube([T(0,0,1.10),T(0,-.02,1.45),T(0,0,1.85),T(0,0,2.02)],[.22,.27,.36,.15],MB,12); box(T(0,-.24,1.62),(.34,.14,.42),GD,(.1,0,0),.05); sph(T(0,-.33,1.66),.12+.05*op,LT,(1,.6,1.3),2); torus(T(0,0,1.16),.27,.05,GD,(0,0,0),18,6)
    hd=T(0,-.05,2.28); sph(hd,.23,MB,(.9,1,1.15),3); sph(hd+Vector((0,-.11,0)),.18,GD,(.9,.75,1.2),3); box(hd+Vector((0,-.25,.03)),(.24,.04,.045),LT,(0,0,0),.01); tube([hd+Vector((0,-.20,.16)),hd+Vector((0,-.14,.46)),hd+Vector((0,.02,.70))],[.06,.05,.008],GD,5)
    for k in range(14):   # halo partido
        a=2*pi*k/14+(w/7 if c!='death' else 0)
        if k in (3,4): continue
        r=.62+.14*op; q=hd+Vector((r*cos(a),.24,.10+r*sin(a))); box(q,(.07,.07,.20),GD if k%2 else LT,(0,-a,0),.015); tube([q,q+Vector((.24*cos(a),0,.24*sin(a)))],[.03,.004],GD,4) if k%2==0 else 0
    for s,a in ((-1,al),(1,ar)):
        u=max(-a,0); d=max(a,0); sh=T(s*.42,0,1.86); sph(sh,.17,GD,(1.1,1,.9),2); el=sh+Vector((s*(.32-.10*d+.15*op),-.12-.38*d,-.34+.62*u+.10*d+.30*op)); ha=el+Vector((s*(.06-.40*d+.30*op),-.34-.34*d+.10*u,-.10+.70*u-.18*d+.15*op)); tube([sh,el,ha],[.11,.09,.07],MB2,8); torus(el,.10,.03,GD,(pi/2,0,0),12,5); sph(ha,.09,MB,(1,1,1),2)
        v=Vector((s*(.55-1.0*d+.2*op),-.80-.25*d+.3*u,-.30+1.35*u-.25*d+.35*op)).normalized(); tube([ha-v*.26,ha+v*.10,ha+v*.75,ha+v*1.42],[.035,.10,.085,.006],LT,5); tube([ha-v*.08,ha+v*.16],[.12,.05],GD,6)
        for k in range(3):   # alas: abanico de plumas
            b=T(s*.18,.20,1.86-.22*k); e=[1.0,.55,.12][k]; n=6-k
            for j in range(n):
                q=(j+.5)/n; an=(e*1.05+.15)*sp*1.25+(-.60*k*.55)-q*(.95+.45*sp)+.10*sin(w+k); L=(1.70-.28*k)*(1-.42*q)*(1-.25*fall); dr=Vector((s*cos(an),.30+.10*j*.4,sin(an))).normalized(); m=b+dr*L*.55+Vector((0,.05,.10)); tp=b+dr*L; m.z=max(.05,m.z); tp.z=max(.04,tp.z); tube([b+dr*.08,m,tp],[.05,.12,.012],(MB if j%2 else MB2) if j else GD,5)
                if j%2==0: sph(tp,.05,PK if k%2 else LT,(1,1,1),1)
DIRS=['S','SE','E','NE','N','NW','W','SW']
def main():
    bid,OUT=sys.argv[1:3]; part=[int(v) for v in sys.argv[sys.argv.index('--part')+1].split('/')] if '--part' in sys.argv else (0,1); only=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else CL; dirs=sys.argv[sys.argv.index('--dirs')+1].split(',') if '--dirs' in sys.argv else DIRS
    frs=[int(v) for v in sys.argv[sys.argv.index('--frames')+1].split(',')] if '--frames' in sys.argv else None   # pruebas
    fn={'queen':queen,'root':root,'scorp':scorp,'levi':levi,'magma':magma,'seraph':seraph}[bid]; q=0
    for c in CL:
        n=CL[c][0]
        for k in range(n):
            q+=1
            if c not in only or q%part[1]!=part[0] or (frs and k not in frs): continue
            if not frs and all(os.path.exists(g) and os.path.getmtime(g)>os.path.getmtime(__file__) for g in (f'{OUT}/{c}/{d}/{k:03d}.png' for d in dirs)): continue   # reanudable: ya renderizado con esta versión
            sc=scene(8,sun=2.5,amb=.85); sc.cycles.denoising_quality='FAST'; sc.render.use_persistent_data=True; fn(c,k/n if CL[c][2] else (k+.5)/n); T0=bpy.data.objects.new('p',None); sc.collection.objects.link(T0)
            for o in list(sc.objects):
                if o is not T0: o.parent=T0
            # cámara fija frontal elevada (misma elevación que el mapa); el modelo gira
            cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=SIZE/PPM; cam.data.clip_end=100
            up=Vector((0,sin(EL),cos(EL))); fwd=Vector((0,-cos(EL),sin(EL))); cam.location=up*((PIVY-SIZE/2)/PPM)+fwd*40; cam.rotation_euler=Euler((pi/2-EL,0,0)); sc.render.resolution_x=sc.render.resolution_y=SIZE*2
            l=bpy.data.lights.new('s','SUN'); l.energy=2.5; l.color=(1,.95,.86); l.angle=.15; lo=bpy.data.objects.new('s',l); sc.collection.objects.link(lo); lo.rotation_euler=Vector((-.6,-.55,1)).to_track_quat('Z','Y').to_euler()
            for i,d in enumerate(DIRS):
                if d not in dirs: continue
                os.makedirs(f'{OUT}/{c}/{d}',exist_ok=True); T0.rotation_euler=(0,0,i*pi/4); shot(sc,f'{OUT}/{c}/{d}/{k:03d}.png')
    json.dump({'size':SIZE,'pivot':[SIZE/2,PIVY],'px_per_m':PPM,'anims':{c:{'frames':v[0],'fps':v[1],'loop':bool(v[2]),**EV.get(c,{})} for c,v in CL.items()}},open(f'{OUT}/render_info.json','w'))
if __name__=='__main__': main()
