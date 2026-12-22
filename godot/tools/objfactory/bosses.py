# Jefes finales con modelo y animaciones PROPIAS (bpy procedural): queen = Reina de la Colmena (zona 1), root = Coloso de Raíz (zona 2).
# uso: python3 bosses.py queen|root RAWDIR [--part i/n] [--only clip,...]   luego: python3 ../enemyfactory/pack.py <id> RAWDIR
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
DIRS=['S','SE','E','NE','N','NW','W','SW']
def main():
    bid,OUT=sys.argv[1:3]; part=[int(v) for v in sys.argv[sys.argv.index('--part')+1].split('/')] if '--part' in sys.argv else (0,1); only=sys.argv[sys.argv.index('--only')+1].split(',') if '--only' in sys.argv else CL; dirs=sys.argv[sys.argv.index('--dirs')+1].split(',') if '--dirs' in sys.argv else DIRS
    fn={'queen':queen,'root':root}[bid]; q=0
    for c in CL:
        n=CL[c][0]
        for k in range(n):
            q+=1
            if c not in only or q%part[1]!=part[0]: continue
            sc=scene(14,sun=2.5,amb=.85); fn(c,k/n if CL[c][2] else (k+.5)/n); T0=bpy.data.objects.new('p',None); sc.collection.objects.link(T0)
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
