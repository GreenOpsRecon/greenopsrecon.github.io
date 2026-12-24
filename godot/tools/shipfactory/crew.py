# Tripulación y robots de la nave: cuerpos con la cabeza exacta de los retratos de radio (objfactory/faces.py) sobre las piernas y la cámara de mobs.py. Clips: idle, walk, work (teclear), talk (gesticular).
# uso: python3 crew.py ID[,ID]|all RAWDIR [--part i/n] [--only clip] [--dirs S] [--frames 0]   luego: PACK_OUT=assets/ship/crew python3 ../enemyfactory/pack.py ID RAWDIR/ID --mirror
import sys, os
HERE=os.path.dirname(os.path.abspath(__file__)); OF=os.path.join(HERE,'..','objfactory'); sys.path.insert(0,OF)
import mobs
from mobs import *
from kit import *
F={}; exec(open(OF+'/faces.py').read().split("F={'iria'")[0].replace('RAW=sys.argv[1]','RAW=HERE').replace('os.makedirs(RAW,exist_ok=True); os.makedirs(OUT,exist_ok=True)',''),F); F['torso']=lambda *a,**k:None
def mm(c,**k): return M(c,**k)
def face(i,at,k,yaw=0.0,pitch=0.0):
    """la cabeza del retrato, a escala k y centrada en `at`"""
    F['INK']=M((.07,.06,.10)); F['WHT']=M((.97,.97,1),.25); b4=set(bpy.context.scene.objects); F[i](); X=Matrix.Translation(at)@Matrix.Rotation(yaw,4,'Z')@Matrix.Rotation(pitch,4,'X')@Matrix.Scale(k,4)
    for o in bpy.context.scene.objects:
        if o not in b4 and o.type=='MESH': o.data.transform(X@o.matrix_basis); o.matrix_basis=Matrix.Identity(4)
def swing(p,s): return .5*sin(p.w+(0 if s<0 else pi))*p.stp
def body(p,i,H,w,suit,suit2,pants,boots,skin,glove=None,k=.36,chest=.52,arm=(.075,.062,.055),r=(.17,.16,.21,.10)):
    """cuerpo común; devuelve (T, manos)"""
    t=2*pi*p.f; H+=.012*p.br; T0=human(p,H,pants,boots,.115*w,(.105,.082,.075),.24); T=lambda x,y,z:T0(x,y,z)
    tube([T(0,0,-.06),T(0,0,.12),T(0,.0,chest-.14),T(0,.01,chest+.02)],[r[0]*w,r[1]*w,r[2]*w,r[3]],suit,14); hs=[]
    for s in(-1,1):
        sh=T(s*.235*w,.01,chest-.08); a=swing(p,s)
        if p.c=='work': e=sh+V(s*.05,-.10,-.20); h=e+V(-s*.07,-.24,.03+.035*max(0,sin(t*2+(0 if s>0 else pi))))
        elif p.c=='talk' and s>0: q=.5+.5*sin(t); e=sh+V(.10,-.09,-.19); h=e+V(.05+.06*q,-.17,.14+.10*q)
        elif p.c=='talk': e=sh+V(-.12,.04,-.20); h=T(-.17*w,-.12,.06)
        else: e=sh+V(s*.055,.02+a*.16,-.24); h=e+V(-s*.015,-.05+a*.24,-.21+abs(a)*.06)
        leg(sh,e,h,arm,suit2,None); sph(sh,arm[0]*1.25,suit2,(1,1,1),2); sph(h,arm[2]*1.12,glove or M(skin),(1,1,1),2); hs.append(h)
    face(i,T(0,-.015,chest+.29*(k/.36)),k,.0,.05*sin(t) if p.c=='talk' else (-.10 if p.c=='work' else 0)); return T,hs
def skirt(T,r0,r1,z1,m,n=16,sw=0.0): return tube([T(0,0,.10),T(0,.01+sw*.3,z1*.5),T(0,.03+sw,z1)],[r0,(r0+r1)*.5,r1],m,n)
def iria(p):
    A=mm((.88,.90,.94)); O_=mm((.93,.50,.14)); D_=mm((.20,.24,.34)); T,h=body(p,'iria',.86,1.0,A,D_,D_,A,(.80,.55,.42),D_); torus(T(0,0,.04),.165,.035,O_,seg=18,sides=6); box(T(0,-.17,.04),(.09,.05,.08),M((1,.75,.3),1.6),bev=.01)
    for s in(-1,1): sph(T(s*.25,.01,.47),.115,O_,(1,1,.75),3); box(T(s*.19,.0,-.05),(.10,.22,.20),A,(0,s*.18,0),.03)
    web([T(-.24,.12,.50),T(.24,.12,.50),T(.30,.24+.05*p.stp,.05),T(.27,.34+.12*sin(p.w)*p.stp+.08*p.stp,-.42),T(-.05,.36+.10*p.stp,-.46),T(-.10,.25,.05)],O_)
def nenu(p):
    C=mm((.34,.20,.52)); C2=mm((.46,.29,.66)); G=mm((.95,.80,.38)); T,h=body(p,'nenu',.80,.86,C,C2,C,mm((.24,.15,.36)),(.94,.80,.72)); skirt(T,.19,.345,-.66,C,16,.04*sin(p.w)*p.stp); torus(T(0,.03,-.63),.33,.022,G,seg=24,sides=5); torus(T(0,0,.07),.155,.028,G,seg=18,sides=6); box(T(0,-.20,-.20),(.11,.03,.50),G,(-.16,0,0),.01); shard(T(0,-.17,.32),.035,.11,M((.75,.5,1),1.8))
    if p.c in('idle','walk'): b=h[0]+V(.03,-.05,.05); box(b,(.05,.17,.22),mm((.60,.24,.26)),(.2,0,0),.01); box(b+V(.004,-.012,0),(.036,.165,.20),mm((.95,.90,.78)),(.2,0,0),0)
def zahra(p):
    J=mm((.62,.46,.30)); T2=mm((.78,.36,.16)); P=mm((.80,.66,.42)); D_=mm((.30,.22,.18)); T,h=body(p,'zahra',.84,.92,J,mm((.52,.34,.22)),P,D_,(.52,.34,.22),D_); torus(T(0,0,.03),.165,.04,D_,seg=18,sides=6)
    [box(T(s*.15,-.09+.05*(s>0),-.03),(.09,.09,.13),T2,bev=.02) for s in(-1,1)]; tube([T(-.18,.17,.0),T(.16,.20,.56)],.028,mm((.55,.58,.62),metal=.3),7); torus(T(.19,.205,.62),.06,.022,mm((.55,.58,.62),metal=.3),(pi/2,0,0),14,6); [sph(T(s*.20,0,.45),.10,T2,(1,1,.8),2) for s in(-1,)]
def brim(p):
    P=mm((.20,.44,.66)); P2=mm((.26,.52,.74)); FU=mm((.92,.95,1)); T,h=body(p,'brim',.84,1.08,P,P2,mm((.16,.20,.32)),FU,(.88,.74,.68),FU,arm=(.095,.085,.08)); skirt(T,.19,.25,-.26,P,16)
    [sph(T(.25*cos(a),.02+.25*sin(a),-.27),.062,FU,(1,1,.9),1) for a in[2*pi*k/14 for k in range(14)]]; box(T(0,-.215,.14),(.035,.02,.52),M((1,.62,.2),.8),bev=0); box(T(.12,-.20,.28),(.09,.03,.06),M((1,.62,.2),.6),bev=.01); [torus(h[j]+V(0,.02,.07),.075,.035,FU,(.3,0,0),12,6) for j in(0,1)]
def bruno(p):
    L=mm((.36,.24,.18)); L2=mm((.52,.34,.22)); I=mm((.52,.52,.58),metal=.25); G=mm((.85,.65,.30),metal=.3); T,h=body(p,'bruno',.66,1.42,mm((.44,.30,.24)),mm((.86,.60,.46)),mm((.24,.20,.24)),L,(.86,.60,.46),L,.40,.54,(.115,.10,.09)); box(T(0,-.26,.0),(.36,.05,.62),L2,(-.08,0,0),.03); box(T(0,-.285,-.02),(.20,.03,.14),L,bev=.01); torus(T(0,0,.03),.255,.045,L,seg=20,sides=6)
    [box(T(s*.34,0,.52),(.24,.28,.11),I,(0,s*.45,0),.04) for s in(-1,1)]; tube([T(-.26,.27,-.12),T(.20,.29,.62)],.032,L2,7); box(T(.24,.29,.70),(.30,.17,.17),I,(0,-.56,0),.03); box(T(.24,.29,.70),(.06,.185,.185),M((1,.5,.15),1.4),(0,-.56,0),.01)
def sexta(p):
    P=mm((.93,.92,.98),rough=.3); G=mm((1,.80,.36)); V_=mm((.36,.28,.62)); V2=mm((.56,.46,.82)); T,h=body(p,'sexta',.90,.80,P,P,V_,P,(.93,.92,.98),P,.34,.54,(.055,.045,.042)); L=M((.55,.95,1),2.2)
    [tube([T(.10*cos(a),.10*sin(a),.10),T(.24*cos(a),.03+.24*sin(a),-.14),T(.29*cos(a),.05+.29*sin(a),-.44)],[.06,.10,.02],V_ if k%2 else V2,7) for k,a in enumerate([2*pi*q/9 for q in range(9)])]; torus(T(0,0,.12),.135,.024,G,seg=18,sides=6); sph(T(0,-.16,.34),.045,L,sub=2)
    for q in h: torus(q+V(0,.02,.09),.06,.016,G,(.2,0,0),12,5)
    if p.c in('idle','walk'): q=h[1]+V(0,-.03,.02); cyl(q+V(0,-.02,-.04),.075,.13,G,seg=12,bev=.01); tube([q+V(0,-.08,-.06),q+V(0,-.17,.0),q+V(0,-.24,.06)],[.02,.016,.026],G,6); torus(q+V(0,-.01,.05),.05,.012,G,(0,pi/2,0),12,5)
def limpia(p):   # disco fregador con cepillos y un ojo curioso
    W_=mm((.86,.89,.94)); O_=mm(ORANGE); D_=mm((.14,.17,.24)); t=2*pi*p.f; z=.05+.008*sin(t); cyl((0,0,z+.02),.33,.07,D_,seg=26,bev=.02); cyl((0,0,z+.10),.31,.10,W_,.25,26); torus((0,0,z+.08),.315,.022,M((.32,.93,1),1.7),seg=28,sides=6); cyl((0,.03,z+.17),.15,.06,O_,.12,18); y=.10*sin(t)*(p.c!='walk')
    sph((y,-.20,z+.16),.075,D_,(1,.8,1),2); sph((y*1.2,-.255,z+.165),.042,M((.32,.93,1),2.2),(1,.5,1),2); tube([(-.12,.10,z+.2),(-.14,.13,z+.42)],.012,D_,5); sph((-.14,.13,z+.44),.026,M((1,.45,.2),2),sub=1)
    for s in(-1,1): [tube([(s*.27,-.16,z+.02),(s*.27+.15*cos(a),-.16+.15*sin(a),.012)],[.02,.010],mm((.95,.72,.28)),4) for a in[t*(1 if s>0 else -1)/3+2*pi*q/6 for q in range(6)]]
def carga(p):   # porteador de almacén: dos patas, ojo-pantalla y una caja entre los brazos
    W_=mm((.86,.89,.94)); O_=mm(ORANGE); D_=mm((.14,.17,.24)); S_=mm((.47,.53,.62),metal=.2); H=.42+.012*p.br+.02*abs(sin(p.w))*p.stp; T=human(p,H,D_,S_,.13,(.07,.055,.055),.17); box(T(0,.04,.26),(.50,.40,.46),W_,bev=.08); box(T(0,.05,.08),(.52,.42,.09),O_,bev=.03); box(T(0,-.17,.34),(.36,.03,.20),D_,bev=.02)
    e=.05*sin(2*pi*p.f)*(p.c!='walk'); [box(T(s*.08+e,-.19,.35),(.055,.02,.085 if p.f<.8 or p.c!='idle' else .02),M((.32,.93,1),2.2),bev=0) for s in(-1,1)]; tube([T(.17,.12,.48),T(.20,.14,.70)],.014,D_,5); sph(T(.20,.14,.72),.03,M((1,.45,.2),2),sub=1); [box(T(s*.27,.04,.30),(.05,.16,.16),O_,bev=.02) for s in(-1,1)]
    for s in(-1,1): leg(T(s*.27,0,.26),T(s*.33,-.18,.10),T(s*.22,-.36,.12),(.05,.045,.045),S_,None)
    box(T(0,-.40,.17),(.38,.28,.26),mm((.36,.46,.60)),bev=.02); box(T(0,-.40,.17),(.07,.295,.27),O_,bev=.01); box(T(0,-.545,.20),(.12,.01,.06),M((1,.8,.35),1.2),bev=0)
C_={'idle':(8,6,1),'walk':(8,10,1),'work':(6,8,1),'talk':(8,8,1)}
fns=dict(iria=iria,nenu=nenu,zahra=zahra,brim=brim,bruno=bruno,sexta=sexta,limpia=limpia,carga=carga); mobs.MOBS.clear(); mobs.MOBS.update({k:(f,'bot' if k in('limpia','carga') else 'crew','x',0,.9,.5) for k,f in fns.items()})
mobs.clips=lambda i:{c:v for c,v in C_.items() if mobs.MOBS[i][1]=='crew' or c in('idle','walk')}
if __name__=='__main__': mobs.main()
