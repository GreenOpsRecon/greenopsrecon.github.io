# Tripulación y robots de la nave: cuerpos con la cabeza exacta de los retratos de radio (objfactory/faces.py) sobre las piernas y la cámara de mobs.py. Clips: idle, walk, work (teclear), talk (gesticular).
# uso: python3 crew.py ID[,ID]|all RAWDIR [--part i/n] [--only clip] [--dirs S] [--frames 0]   luego: PACK_OUT=assets/ship/crew python3 ../enemyfactory/pack.py ID RAWDIR/ID --mirror
import sys, os
HERE=os.path.dirname(os.path.abspath(__file__)); OF=os.path.join(HERE,'..','objfactory'); sys.path.insert(0,OF)
import mobs
from mobs import *
from kit import *
from kit import _new
F={}; exec(open(OF+'/faces.py').read().split("F={'iria'")[0].replace('RAW=sys.argv[1]','RAW=HERE').replace('os.makedirs(RAW,exist_ok=True); os.makedirs(OUT,exist_ok=True)',''),F); F['torso']=lambda *a,**k:None
_M0=M
def M(rgb,emit=0.0,metal=0.0,rough=.6,alpha=1.0): return _M0(rgb if emit else tuple(v*.80 for v in rgb),emit,metal,rough,alpha)   # claros sin quemar: la luz a bordo es más fuerte que la del retrato
F['M']=M; fuse=F['fuse']; bz=F['bz']; dk=F['dk']
def mm(c,**k): return M(c,**k)
def face(i,at,k,yaw=0.0,pitch=0.0):
    """la cabeza del retrato, a escala k y centrada en `at`"""
    F['INK']=M((.07,.06,.10)); F['WHT']=M((.97,.97,1),.25); b4=set(bpy.context.scene.objects); F[i](); X=Matrix.Translation(at)@Matrix.Rotation(yaw,4,'Z')@Matrix.Rotation(pitch,4,'X')@Matrix.Scale(k,4)
    for o in bpy.context.scene.objects:
        if o not in b4 and o.type=='MESH': o.data.transform(X@o.matrix_basis); o.matrix_basis=Matrix.Identity(4)
def swing(p,s): return .5*sin(p.w+(0 if s<0 else pi))*p.stp
def tone(m,k=.72):
    """el mismo material, más oscuro (costuras, suelas, vueltas)"""
    c=m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value; q=_M0((0,0,0),0,.001*(hash((m.name,k))%997+1)); q.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*[v*k*k for v in c[:3]],1); return q
def legs(p,H,m,mj,hip,r,stride,knee=None):
    """piernas con muslo, gemelo, rodillera y bota; devuelve T(x,y,z) del torso"""
    S_=tone(mj,.55)
    for s in(-1,1):
        st,up=step(p,0 if s>0 else pi,stride,.18); fx=s*(hip+.045); h=V(s*hip*.92,0,H+.02); k=V(fx+s*.02,-.085+st*.45,H*.52+up*.7); f=V(fx,st+.03,.09+up); tilt=-.9*max(0,st)*p.stp*(1 if up<.05 else .3)
        tube([h,h.lerp(k,.35),h.lerp(k,.75),k,k.lerp(f,.28)+V(0,.018,0),k.lerp(f,.65)+V(0,.008,0),f],[r[0]*1.02,r[0],r[1]*1.02,r[1]*.95,r[1]*1.04,r[2]*.92,r[2]*.85],m,14)
        tube([k.lerp(f,.42)+V(0,.012,0),k.lerp(f,.72),f],[r[2]*1.32,r[2]*1.12,r[2]*1.10],mj,14); torus(k.lerp(f,.42)+V(0,.012,0),r[2]*1.28,.016,S_,seg=18,sides=6)   # caña y vuelta de la bota
        fuse([sph(f+V(0,.005,-.02),.082,mj,(1,1.05,.80),3),sph(f+V(0,-.10,-.035),.080,mj,(1,1.45,.62),3),box(f+V(0,-.05,-.055),(.135,.25,.05),mj,bev=.02)],mj,.016,4); box(f+V(0,-.055,-.080),(.150,.285,.026),S_,bev=.012)
        if knee: sph(k+V(0,-.035,.01),r[1]*1.02,knee,(1,.72,1.05),3)
    return lambda x,y,z:V(x,y,H+z)
def hand(h,d,m,s,r=.062):
    """mano: palma, dedos juntos y pulgar"""
    d=Vector(d).normalized(); fuse([sph(h,r*.80,m,(.72,.95,1.05),2),tube([h,h+d*r*.9,h+d*r*1.65],[r*.72,r*.70,r*.42],m,9),tube([h+V(-s*.01,-r*.5,0),h+V(-s*.018,-r*.95,0)+d*r*.6],[r*.34,r*.24],m,7)],m,.012,3)
def body(p,i,H,w,suit,suit2,pants,boots,skin,glove=None,k=.36,chest=.52,arm=(.075,.062,.055),r=(.17,.16,.21,.10),knee=None,cuff=None,stride=.24):
    """cuerpo común; devuelve (T, manos)"""
    t=2*pi*p.f; H+=.012*p.br; T0=legs(p,H,pants,boots,.115*w,(.105,.082,.075),stride,knee); T=lambda x,y,z:T0(x,y,z); hs=[]; ar=[]
    fuse([sph(T(0,.01,0),r[0]*w*1.02,suit,(1,.80,.72),3),tube([T(0,0,-.04),T(0,0,.12),T(0,.0,chest-.20),T(0,.01,chest-.04),T(0,.01,chest+.05)],[r[0]*w*.95,r[1]*w*.94,r[2]*w*.96,r[2]*w*.80,r[3]*.92],suit,18),sph(T(0,-.015,chest-.19),r[2]*w*.98,suit,(1.02,.80,.86),3),*[sph(T(s*.175*w,.01,chest-.085),.085*w,suit,(1.1,1,.9),3) for s in(-1,1)]],suit,.018,5)
    tube([T(0,.0,chest-.02),T(0,-.01,chest+.12)],[.072,.064],M(dk(skin,.86)),12); torus(T(0,0,.035),r[1]*w*.98,.012,tone(suit,.62),seg=26,sides=6)
    for s in(-1,1):
        sh=T(s*.235*w,.01,chest-.08); a=swing(p,s)
        if p.c=='work': e=sh+V(s*.05,-.10,-.20); h=e+V(-s*.07,-.24,.03+.035*max(0,sin(t*2+(0 if s>0 else pi))))
        elif p.c=='talk' and s>0: q=.5+.5*sin(t); e=sh+V(.10,-.09,-.19); h=e+V(.05+.06*q,-.17,.14+.10*q)
        elif p.c=='talk': e=sh+V(-.12,.04,-.20); h=T(-.17*w,-.12,.06)
        else: e=sh+V(s*.055,.02+a*.16,-.24); h=e+V(-s*.015,-.05+a*.24,-.21+abs(a)*.06)
        d=(h-e).normalized(); tube([sh+V(-s*.02,0,.015),sh.lerp(e,.30),sh.lerp(e,.75),e,e.lerp(h,.30),e.lerp(h,.75),h],[arm[0]*1.05,arm[0]*1.08,arm[1]*1.02,arm[1]*.98,arm[1]*1.05,arm[2]*.90,arm[2]*.86],suit2,14); sph(sh,arm[0]*1.16,suit2,(1,1,1),3); torus(h-d*.035,arm[2]*.96,.015,cuff or tone(suit2,.66),d.to_track_quat('Z','Y').to_euler(),18,6); hand(h+d*.030,d,glove or M(skin),s,arm[2]*1.12); hs.append(h)
    face(i,T(0,-.015,chest+.29*(k/.36)),k,.0,.05*sin(t) if p.c=='talk' else (-.10 if p.c=='work' else 0)); return T,hs
def plates(c,s,r,m,rim,n=3):
    """hombrera de láminas con canto, como la del retrato"""
    for k in range(n): q=c+V(s*.012*k,0,-.034*k); sph(q,r*(1-.06*k),m if k%2==0 else tone(m,.88),(1,1,.66),3); torus(q+V(0,0,-.012),r*(1-.06*k)*.985,.009,rim,seg=24,sides=6)
def skirt(T,r0,r1,z1,m,n=16,sw=0.0,amp=.016,fold=9,fw=0.0):
    """falda con pliegues"""
    bm=bmesh.new(); R=[]; N=54
    for i in range(9):
        e=i/8; c=T(0,.03*e+sw*e*e,.10+(z1-.10)*e); q=r0+(r1-r0)*e**.85; R.append([bm.verts.new(c+V((q+amp*e*sin(a*fold))*cos(a),(q*.90+amp*e*sin(a*fold))*sin(a)-fw*e*max(0,-sin(a)),0)) for a in[2*pi*j/N for j in range(N)]])
    for i in range(8):
        for j in range(N): bm.faces.new((R[i][j],R[i+1][j],R[i+1][(j+1)%N],R[i][(j+1)%N]))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces); return _new(bm,m,True)
def iria(p):
    A=mm((.88,.90,.94)); O_=mm((.93,.50,.14)); D_=mm((.20,.24,.34)); T,h=body(p,'iria',.86,1.0,A,D_,D_,A,(.80,.55,.42),D_,knee=A,cuff=O_); torus(T(0,0,.04),.168,.030,O_,seg=26,sides=8); box(T(0,-.17,.04),(.09,.05,.08),M((1,.75,.3),1.6),bev=.01)
    YL=mm((1,.78,.42)); torus(T(0,-.175,.36),.045,.012,YL,(pi/2-.1,0,0),20,6); sph(T(0,-.172,.36),.036,M((1,.75,.3),1.6),(1,.6,1),2); torus(T(0,-.005,.535),.092,.030,D_,seg=22,sides=8)
    for s in(-1,1): plates(T(s*.26,.01,.475),s,.118,O_,YL); box(T(s*.175,-.02,-.06),(.085,.23,.20),A,(0,s*.20,0),.03); box(T(s*.175,-.02,-.150),(.088,.235,.022),O_,(0,s*.20,0),.005); tube([T(s*.085,-.172,.47),T(s*.085,-.185,.36),T(s*.080,-.165,.20)],.014,O_,7)
    bm=bmesh.new(); G=[]   # media capa con pliegues
    for i in range(9):
        e=i/8; x0=-.24+.16*e; x1=.24+.05*e; G.append([bm.verts.new(T(x0+(x1-x0)*j/16,.192+.16*e**.8+.024*sin(j*1.25)*e**.7+(.08*e*e+.07*e*sin(p.w-2*e))*p.stp,.50-.95*e)) for j in range(17)])
    for i in range(8):
        for j in range(16): bm.faces.new((G[i][j],G[i+1][j],G[i+1][j+1],G[i][j+1]))
    _new(bm,O_,True)
def nenu(p):
    C=mm((.34,.20,.52)); C2=mm((.46,.29,.66)); G=mm((.95,.80,.38)); T,h=body(p,'nenu',.80,.86,C,C2,C,mm((.24,.15,.36)),(.94,.80,.72),stride=.13); skirt(T,.19,.345,-.66,C,16,.03*sin(p.w)*p.stp,fw=.10*p.stp); torus(T(0,.03+(.03*sin(p.w)-.05)*p.stp,-.645),.338,.020,G,seg=40,sides=8,sq=(1,.92+.15*p.stp,1)); torus(T(0,.0,.53),.095,.030,G,seg=22,sides=8); torus(T(0,0,.07),.158,.024,G,seg=26,sides=8); fy=(.03*sin(p.w)-.10)*p.stp; [tube([T(s*.045,-.165,.09),T(s*.055,-.240+fy*.45,-.25),T(s*.065,-.290+fy,-.62)],.012,G,6) for s in(-1,1)]; [tube([T(s*.075,-.06,.50),T(s*.075,-.165,.38),T(s*.045,-.165,.10)],.011,G,6) for s in(-1,1)]; shard(T(0,-.175,.28),.030,.10,M((.75,.5,1),1.8))
    if p.c in('idle','walk'): b=h[0]+V(.03,-.05,.05); box(b,(.05,.17,.22),mm((.60,.24,.26)),(.2,0,0),.01); box(b+V(.004,-.012,0),(.036,.165,.20),mm((.95,.90,.78)),(.2,0,0),0)
def zahra(p):
    J=mm((.62,.46,.30)); T2=mm((.78,.36,.16)); P=mm((.80,.66,.42)); D_=mm((.30,.22,.18)); T,h=body(p,'zahra',.84,.92,J,mm((.52,.34,.22)),P,D_,(.52,.34,.22),D_,knee=D_); torus(T(0,0,.03),.168,.032,D_,seg=26,sides=8); box(T(0,-.168,.03),(.07,.03,.06),mm((.78,.60,.34),metal=.3),bev=.01); [tube([T(s*.09,-.10,.50),T(s*.075,-.178,.36),T(s*.030,-.172,.08)],[.030,.034,.030],mm((.45,.33,.24)),8) for s in(-1,1)]; [torus(T(0,-.005,.505+.045*k),.118-.022*k,.036,(T2,mm((.90,.62,.22)))[k%2],(.12,.05,0),24,8) for k in range(3)]
    [(box(T(s*.155,-.09+.05*(s>0),-.03),(.09,.09,.13),T2,bev=.02),box(T(s*.158,-.095+.05*(s>0),.015),(.096,.096,.045),tone(T2,.78),bev=.012)) for s in(-1,1)]; tube([T(-.18,.17,.0),T(.16,.20,.56)],.032,mm((.66,.69,.74),metal=.2),9); [tube([T(.155,.205,.545),T(.19+q*.055,.205,.60+q*.02),T(.215+q*.045,.205,.69-q*.01)],[.030,.030,.016],mm((.66,.69,.74),metal=.2),8) for q in(-1,1)]; plates(T(-.225,0,.465),-1,.105,T2,mm((.78,.60,.34),metal=.3),2)
def brim(p):
    P=mm((.20,.44,.66)); P2=mm((.26,.52,.74)); FU=mm((.92,.95,1)); T,h=body(p,'brim',.84,1.08,P,P2,mm((.16,.20,.32)),FU,(.88,.74,.68),FU,arm=(.095,.085,.08),stride=.17); skirt(T,.19,.25,-.26,P,16,0,.006,8,.07*p.stp); PD=tone(P,.74); [torus(T(0,-.002,z),.200+.012*(z>.2)-.012*(z<.12),.008,PD,seg=30,sides=6,sq=(1,.90,1)) for z in(.10,.24,.37)]
    FD=mm((.80,.86,.95)); [sph(T(.25*cos(a),.02+.235*sin(a)-.07*p.stp*max(0,-sin(a)),-.27-.012*(k%2)),.050,FU if k%3 else FD,(1,1,1.05),2,.16,k) for k,a in enumerate([2*pi*k/20 for k in range(20)])]; tube([T(0,-.170,.44),T(0,-.200,.30),T(0,-.200,.05),T(0,-.235,-.22)],.014,M((1,.62,.2),.6),7); box(T(.12,-.178,.33),(.085,.03,.085),mm((.94,.96,1)),(-.1,0,.2),.01); box(T(.122,-.198,.33),(.055,.012,.018),M((1,.62,.2),.6),(-.1,0,.2),0); box(T(.122,-.198,.33),(.018,.012,.055),M((1,.62,.2),.6),(-.1,0,.2),0); [torus(h[j]+V(0,.02,.07),.075,.035,FU,(.3,0,0),12,6) for j in(0,1)]
def bruno(p):
    L=mm((.36,.24,.18)); L2=mm((.52,.34,.22)); I=mm((.52,.52,.58),metal=.25); G=mm((.85,.65,.30),metal=.3); T,h=body(p,'bruno',.66,1.42,mm((.44,.30,.24)),mm((.86,.60,.46)),mm((.24,.20,.24)),L,(.86,.60,.46),L,.40,.54,(.115,.10,.09),cuff=I); LD=tone(L2,.70); box(T(0,-.26,.0),(.37,.05,.64),LD,(-.08,0,0),.03); box(T(0,-.268,.0),(.335,.05,.605),L2,(-.08,0,0),.03); box(T(0,-.295,-.06),(.20,.03,.13),LD,(-.08,0,0),.015); box(T(0,-.298,-.005),(.205,.032,.025),L,(-.08,0,0),.008); torus(T(0,0,.03),.258,.036,L,seg=30,sides=8); torus(T(0,-.300,.07),.045,.014,G,(pi/2,0,0),20,6); [tube([T(s*.15,-.255,.28),T(s*.17,-.20,.44),T(s*.16,-.05,.53)],.026,L,8) for s in(-1,1)]; [cyl(T(s*.14,-.285,.27),.018,.02,G,seg=10,rot=(pi/2,0,0)) for s in(-1,1)]
    [plates(T(s*.345,0,.495),s,.150,I,G) for s in(-1,1)]; tube([T(-.26,.27,-.12),T(.20,.29,.62)],.032,L2,7); box(T(.24,.29,.70),(.30,.17,.17),I,(0,-.56,0),.03); [box(T(.24+q*.085,.29,.70+q*.053),(.028,.182,.182),M((1,.5,.15),1.4),(0,-.56,0),.008) for q in(-1,1)]
def sexta(p):
    P=mm((.93,.92,.98),rough=.3); G=mm((1,.80,.36)); V_=mm((.36,.28,.62)); V2=mm((.56,.46,.82)); T,h=body(p,'sexta',.90,.80,P,P,V_,P,(.93,.92,.98),P,.34,.54,(.055,.045,.042),cuff=G,stride=.15); L=M((.55,.95,1),2.2)
    [tube(bz(T(.09*cos(a),.09*sin(a),.12),T(.24*cos(a),.02+.24*sin(a),.04),T(.29*cos(a),.03+.29*sin(a)-.05*p.stp*max(0,-sin(a)),-.24),T(.33*cos(a),.04+.33*sin(a)+(.03*sin(p.w)-.08*max(0,-sin(a)))*p.stp,-.47),n=9),[.045,.068,.086,.098,.102,.098,.086,.066,.040,.008],V_ if k%2 else V2,10) for k,a in enumerate([2*pi*q/11 for q in range(11)])]; [torus(T(s*.185,.01,.47),.070,.012,G,(0,s*.6,0),20,6) for s in(-1,1)]; torus(T(0,0,.12),.135,.024,G,seg=18,sides=6); sph(T(0,-.16,.34),.045,L,sub=2)
    for q in h: torus(q+V(0,.02,.09),.06,.016,G,(.2,0,0),12,5)
    if p.c in('idle','walk'): q=h[1]+V(0,-.03,.02); cyl(q+V(0,-.02,-.05),.076,.13,G,r2=.066,seg=22,bev=.01); torus(q+V(0,-.02,-.005),.072,.010,M((1,.62,.86)),seg=22,sides=6); tube([q+V(0,-.08,-.07),q+V(0,-.17,-.01),q+V(0,-.23,.045)],[.02,.015,.013],G,8); cyl(q+V(0,-.245,.060),.016,.03,G,r2=.036,seg=14,rot=(.9,0,0)); torus(q+V(0,-.01,.05),.05,.012,G,(0,pi/2,0),12,5)
def limpia(p):   # disco fregador con cepillos y un ojo curioso
    W_=mm((.86,.89,.94)); O_=mm(ORANGE); D_=mm((.14,.17,.24)); t=2*pi*p.f; z=.05+.008*sin(t); cyl((0,0,z+.02),.33,.07,D_,seg=26,bev=.02); cyl((0,0,z+.10),.31,.10,W_,.25,26); torus((0,0,z+.08),.315,.020,M((.32,.93,1),1.7),seg=40,sides=8); torus((0,0,z+.150),.255,.010,D_,seg=36,sides=6); [box((.215*cos(a),.215*sin(a),z+.158),(.09,.012,.008),D_,(0,.0,a),0) for a in[2*pi*q/8+.39 for q in range(8)]]; cyl((0,.03,z+.17),.15,.06,O_,.12,18); y=.10*sin(t)*(p.c!='walk')
    sph((y,-.20,z+.16),.075,D_,(1,.8,1),2); sph((y*1.2,-.255,z+.165),.042,M((.32,.93,1),2.2),(1,.5,1),2); tube([(-.12,.10,z+.2),(-.14,.13,z+.42)],.012,D_,5); sph((-.14,.13,z+.44),.026,M((1,.45,.2),2),sub=1)
    for s in(-1,1): [tube([(s*.27,-.16,z+.02),(s*.27+.15*cos(a),-.16+.15*sin(a),.012)],[.02,.010],mm((.95,.72,.28)),4) for a in[t*(1 if s>0 else -1)/3+2*pi*q/6 for q in range(6)]]
def carga(p):   # porteador de almacén: dos patas, ojo-pantalla y una caja entre los brazos
    W_=mm((.86,.89,.94)); O_=mm(ORANGE); D_=mm((.14,.17,.24)); S_=mm((.47,.53,.62),metal=.2); H=.42+.012*p.br+.02*abs(sin(p.w))*p.stp; T=human(p,H,D_,S_,.13,(.07,.055,.055),.17); box(T(0,.04,.26),(.50,.40,.46),W_,bev=.08); box(T(0,.05,.08),(.52,.42,.09),O_,bev=.03); box(T(0,.04,.445),(.44,.34,.05),tone(W_,.84),bev=.02); [box(T(s*.253,.05,.30+.05*q),(.010,.20,.014),D_,bev=0) for s in(-1,1) for q in(-3,)]; box(T(0,-.17,.34),(.36,.03,.20),D_,bev=.02)
    e=.05*sin(2*pi*p.f)*(p.c!='walk'); [box(T(s*.08+e,-.19,.35),(.055,.02,.085 if p.f<.8 or p.c!='idle' else .02),M((.32,.93,1),2.2),bev=0) for s in(-1,1)]; tube([T(.17,.12,.48),T(.20,.14,.70)],.014,D_,5); sph(T(.20,.14,.72),.03,M((1,.45,.2),2),sub=1); [box(T(s*.27,.04,.30),(.05,.16,.16),O_,bev=.02) for s in(-1,1)]
    for s in(-1,1): leg(T(s*.27,0,.26),T(s*.33,-.18,.10),T(s*.22,-.36,.12),(.05,.045,.045),S_,None)
    box(T(0,-.40,.17),(.38,.28,.26),mm((.36,.46,.60)),bev=.02); [box(T(s*.175,-.40,.17+q*.115),(.035,.290,.035),mm((.52,.60,.70)),bev=.006) for s in(-1,1) for q in(-1,1)]; box(T(0,-.40,.17),(.07,.295,.27),O_,bev=.01); box(T(0,-.545,.20),(.12,.01,.06),M((1,.8,.35),1.2),bev=0)
C_={'idle':(8,6,1),'walk':(8,10,1),'work':(6,8,1),'talk':(8,8,1)}
fns=dict(iria=iria,nenu=nenu,zahra=zahra,brim=brim,bruno=bruno,sexta=sexta,limpia=limpia,carga=carga); mobs.MOBS.clear(); mobs.MOBS.update({k:(f,'bot' if k in('limpia','carga') else 'crew','x',0,.9,.5) for k,f in fns.items()})
mobs.clips=lambda i:{c:v for c,v in C_.items() if mobs.MOBS[i][1]=='crew' or c in('idle','walk')}
if __name__=='__main__': mobs.main()
