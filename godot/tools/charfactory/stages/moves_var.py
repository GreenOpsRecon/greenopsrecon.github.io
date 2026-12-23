"""Coreografía PROPIA de cada variante de arma (las 6 básicas usan moves_<clase>.py): postura, combo, pesado (h) y habilidad (sk).
Cada clip se compone con piezas (tajo, estocada, hendidura, molinete, mortal, lanzamiento...) y empieza en la pose final del anterior. El juego monta con ellos el resto (carrera, cargado, contraataque y ultimate: styles.gd).
Ángulos y canales: motion.py. Tajo = cut(desde, hasta, altura inicial, altura final) en azimut (− derecha, + izquierda)."""
from moveset import *
VAR={}
def cl(x,a,b): return max(a,min(b,x))
def hold(az,el,d=.56): return dict(R=(cl(az*(.70 if abs(az)>90 else .48),-124,76),cl(el*.55-9,-58,80),d),B=(az,el))
def lhold(az,el,d=.56): h=hold(-az,el,d); return dict(L=(-h['R'][0],h['R'][1],d),BL=(az,el))
class Sq:
    """secuencia de claves con estado: k = ritmo (1 = normal, >1 más lento)"""
    def __init__(s,V,start=None,k=1.0):
        s.V=V; s.G=V['G']; s.k=k*V.get('k',1.0); s.t=0.0; p=dict(start or s.G); 
        for c in ('yw','fl','rl'): p[c]=0
        p.update(mv=0,air=0,hide=0,tA=0,tC=0); s.p=p; s.K=[(0,dict(p))]; s.hits=[]; s.marks={}; s.gr=V['grip']
    def key(s,dt,ez='io',**c): s.t+=dt*s.k; s.p.update(c); s.K.append((round(s.t,3),dict(c),ez)); return s
    def hit(s,back=.03): s.hits.append(round(s.t-back*s.k,3)); return s
    def mark(s,n,back=0): s.marks[n]=round(s.t-back,3); return s
    def _l(s,bs):   # mano izquierda de equilibrio en armas de una mano
        return dict(L=(112,-16,.48) if bs>0 else (58,-26,.50)) if s.gr=='1' else {}
    def cut(s,a,b,ea=20,eb=-10,w=.11,f=.08,fo=.09,step=.42,low=0,spin=0,mv=.6,lean=20,hand='R',up=0,mark=None):
        """tajo de a -> b; spin = vueltas completas del cuerpo; up = salto (m) durante el giro"""
        sg=1 if b>a else -1; bs=sg if hand!='L' else -sg; z=s.G['z']; m0=s.p['mv']; y0=s.p['yw']
        H=lambda x,e,d:(hold(x,e,d) if hand=='R' else lhold(x,e,d) if hand=='L' else dict(hold(x,e,d),**lhold(-x if hand=='X' else cl(x+36,-120,120),e,d)))
        s.key(w,'io',hy=-44*bs,sy=-46*bs,sp=4,z=z-.07-low,py=-.06,A=(0,.20,0),C=(-.05,-.30,0),air=0,tA=0,tC=0,yw=y0-(18*bs if spin else 0),sr=0,hn=0,**H(a,ea,.50),**s._l(-bs))
        if spin:
            n=max(2,int(round(spin*2.4))); T=360*spin*bs; sd=-82*bs
            for i in range(1,n+1):
                u=i/n; e=ea+(eb-ea)*u; s.key(.085*max(1,2/n+.4),'c',yw=y0+T*(u-.10 if i<n else u),hy=0,sy=0,sp=lean*.6,z=z-.10-low+up*math.sin(math.pi*u),air=min(1,up*4)*(1 if 0<u<1 else 0),mv=m0+mv*u,A=(0,.10,0),C=(-.09,-.06,.12 if u<1 else 0),**H(sd if i<n else b*.6,e,.62))
                if i<n or spin<=1: s.hit(.03)
            if spin<=1: s.hits=s.hits[:-1]
        x=a+(b-a)*.78; e=ea+(eb-ea)*.85
        s.key(f,'snap',hy=26*bs,sy=40*bs,sp=lean,z=z-.12-low,py=.13,A=(0,step,0),C=(-.04,-.28,0),air=0,yw=y0+360*spin*bs,mv=m0+mv,**H(x,e,.62),**s._l(bs)).hit(f*.55)
        if mark: s.mark(mark)
        s.key(fo,'out',hy=32*bs,sy=52*bs,mv=m0+mv*1.1,**H(b,eb,.54)); return s
    def stab(s,el=0,mv=1.4,w=.11,f=.07,fo=.09,low=0,hand='R',step=.62,az=0):
        z=s.G['z']; m0=s.p['mv']; bs=1 if hand!='L' else -1; g=s.gr
        W=dict(R=(-116,-26+el*.3,.44),B=(4,4+el)) if hand!='L' else dict(L=(116,-26+el*.3,.44),BL=(-4,4+el)); E=dict(R=(4+az*.6,el*.8-6,.72),B=(1+az,el)) if hand!='L' else dict(L=(-4+az*.6,el*.8-6,.72),BL=(-1+az,el))
        if hand=='X': W.update(L=(116,-26,.44),BL=(-4,4+el)); E.update(L=(-4,el*.8-6,.72),BL=(-1,el))
        s.key(w,'io',hy=-52*bs,sy=-40*bs,sp=2,z=z-.10-low,py=-.12,A=(0,.14,0),C=(-.06,-.34,0),air=0,tA=0,tC=0,sr=0,hn=0,**W,**({'L':(6,-4,.56)} if g=='1' else {}))
        s.key(f,'snap',hy=30*bs,sy=32*bs,sp=24-el*.25,z=z-.22-low,py=.26,A=(0,step,0),C=(-.04,-.46,0),tC=30,mv=m0+mv,**E,**({'L':(150,-12,.56)} if g=='1' else {})).hit(.02)
        s.key(fo,'lin',mv=m0+mv*1.1); return s
    def over(s,w=.15,f=.09,fo=.12,mv=.8,up=0,fl=0,low=0,az=0,e1=-20,hand='R',mark='ground'):
        """hendidura vertical; up = altura del salto; fl = vueltas de mortal (+ adelante)"""
        z=s.G['z']; m0=s.p['mv']; f0=s.p['fl']; two=dict(gl=1) if s.gr in 'A2' else {}
        H=lambda x,e,d:(hold(x,e,d) if hand!='X' else dict(hold(x-8,e,d),**lhold(x+8,e,d)))
        if up:
            s.key(.08,'io',z=z-.22,sp=26,hy=0,sy=0,air=0,A=(0,.16,0),C=(-.02,-.18,0),py=0,sr=0,hn=0,**H(-20,-40,.5))
            s.key(w,'out',z=z+up,sp=-18,fl=f0,mv=m0+mv*.4,**TUCK,**dict(H(0,130,.6),R=(-10,72,.60)),**two); s.p['air']=1; s.K[-1][1]['air']=1
            for i in range(int(abs(fl)*3)): s.key(.07,'c',fl=f0+360*fl*(i+1)/(abs(fl)*3+.6)/1,z=z+up*1.05,mv=m0+mv*(.4+.4*(i+1)/(abs(fl)*3)))
        else: s.key(w,'io',z=z-.02,py=-.08,hy=-10,sy=-16,sp=-16,air=0,A=(0,.12,0),C=(-.04,-.26,0),sr=0,hn=12,tA=0,tC=0,**dict(H(az-4,146,.6),R=(-10,74,.58)),**({'L':(12,60,.5)} if s.gr=='1' else {}),**two)
        s.key(f,'in',z=z-.28-low,py=.10,hy=0,sy=6,sp=48,air=0,fl=f0+360*fl,tA=0,tC=20,A=(0,.46,0),C=(-.05,-.34,0),hn=-24,mv=m0+mv,**dict(H(az,e1,.64),R=(-3,-38,.64)),**({'L':(16,-46,.56)} if s.gr=='1' else {})).hit(.01)
        if mark: s.mark(mark)
        s.key(fo,'lin',z=z-.30-low); return s
    def rise(s,w=.12,f=.09,fo=.10,mv=.4,hop=.0,az=-20,hand='R',back=0):
        """tajo ascendente desde el suelo; back = mortal atrás (vueltas)"""
        z=s.G['z']; m0=s.p['mv']; f0=s.p['fl']; H=lambda x,e,d:(hold(x,e,d) if hand!='X' else dict(hold(x,e,d),**lhold(-x,e,d)))
        s.key(w,'io',z=z-.28,sp=30,hy=-24,sy=-30,py=-.04,air=0,A=(0,.24,0),C=(-.05,-.28,0),sr=0,hn=-10,tA=0,tC=0,**H(az-70,-48,.52))
        s.key(f,'snap',z=z+.06+hop,sp=-16,hy=14,sy=24,py=.06,air=1 if hop else 0,A=(0,.14,.10 if hop else 0),C=(-.04,-.20,.14 if hop else 0),tC=30,hn=12,mv=m0+mv,**dict(H(2,96,.62),R=(-6,56,.64))).hit(.03)
        if back:
            s.key(.10,'c',fl=f0-150*back,z=z+.45,mv=m0+mv-.5,**TUCK); s.key(.10,'c',fl=f0-290*back,z=z+.30,mv=m0+mv-1.0); s.key(.08,'out',fl=f0-360*back,air=0,z=z-.20,sp=20,A=(0,.24,0),C=(-.03,-.24,0),tA=0,tC=0,hn=0,mv=m0+mv-1.2)
        else: s.key(fo,'out',B=(6,128),z=z+hop*.7,sp=-18)
        return s
    def whirl(s,n=2,el=0,mv=.8,up=0,T=.20,low=0,hand='R',arm=.64,two=False,sg=1,every=1):
        """gira sobre sí mismo n vueltas con el arma extendida; un impacto cada media vuelta (every=1) o vuelta (2)"""
        z=s.G['z']; m0=s.p['mv']; y0=s.p['yw']; N=int(n*3); sd=-84*sg
        for i in range(1,N+1):
            u=i/N; q=dict(hold(sd,el,arm)); q['R']=(cl(sd*.9,-90,60),el*.6-4,arm)
            if hand in 'XB': q.update(L=(84*sg,el*.6-4,arm),BL=(84*sg,el))
            elif s.gr=='1': q['L']=(84,6,.56)
            s.key(T/3*(1.25 if i==1 else 1),'c',yw=y0+360*n*u*sg,hy=0,sy=0,sp=8,sr=0,z=z-.12-low+up*math.sin(math.pi*u),air=min(1,up*4) if 0<u<1 else 0,A=(0,.08,0),C=(-.10,-.05,.14 if u<1 else 0),tA=0,tC=0,hn=0,mv=m0+mv*u,**q)
            if i%(3*every)==(2 if every==1 else 0) or (every==1 and i%3==0 and n<=1): s.hit(.02)
        return s
    def flip(s,mv=1.4,up=.55,el=10,hand='R',side=0):
        """mortal adelante (side=0) o rueda lateral (±1) con el arma abierta"""
        z=s.G['z']; m0=s.p['mv']; ch='rl' if side else 'fl'; v0=s.p[ch]; d=side or 1; q=hold(-70,el,.6)
        if hand=='X': q.update(lhold(70,el,.6))
        s.key(.07,'io',z=z-.24,sp=24,hy=0,sy=0,air=0,A=(0,.14,0),C=(0,-.18,0),sr=0)
        s.key(.09,'out',z=z+up*.8,air=1,sp=10,mv=m0+mv*.3,**{ch:v0+80*d},**TUCK,**q); s.key(.09,'c',z=z+up,mv=m0+mv*.65,**{ch:v0+210*d}).hit(.0); s.key(.09,'c',z=z+up*.4,mv=m0+mv*.9,**{ch:v0+320*d})
        s.key(.07,'out',z=z-.24,air=0,sp=24,A=(0,.32,0),C=(-.04,-.28,0),tA=0,tC=0,mv=m0+mv,**{ch:v0+360*d}); return s
    def dash(s,mv=3.0,a=-120,b=110,low=.18,f=.12,hand='R'):
        """cruza corriendo bajo y corta al pasar"""
        z=s.G['z']; m0=s.p['mv']; H=lambda x,e,d:(hold(x,e,d) if hand!='X' else dict(hold(x,e,d),**lhold(-x,e,d)))
        s.key(.10,'io',z=z-.26,sp=32,hy=-40,sy=-40,py=-.10,air=0,A=(0,.22,0),C=(-.06,-.40,0),sr=0,hn=-8,**H(a,-8,.50)); s.key(f*.5,'in',mv=m0+mv*.45,A=(0,.60,0),C=(-.02,-.46,0),tC=40)
        s.key(f*.6,'snap',hy=30,sy=48,sp=28,z=z-low-.08,mv=m0+mv*.9,**H(b*.8,-4,.62)).hit(.03); s.key(.10,'out',sy=58,mv=m0+mv,**H(b,2,.56)); return s
    def throw(s,w=.13,mv=.2,hide=True,over=True,hand='R'):
        """lanza el arma (desaparece de la mano hasta recogerla)"""
        z=s.G['z']; m0=s.p['mv']; bs=1 if hand!='L' else -1
        A_=dict(hold(-130,40 if over else 0,.54)) if hand!='L' else lhold(130,40 if over else 0,.54); E=dict(hold(12,4,.72)) if hand!='L' else lhold(-12,4,.72)
        if hand=='X': A_.update(lhold(130,40,.54)); E.update(lhold(-12,4,.72))
        s.key(w,'io',hy=-46*bs,sy=-50*bs,sp=-8,z=z-.06,py=-.10,A=(0,.24,0),C=(-.05,-.32,0),air=0,sr=0,hn=0,gl=0,**A_)
        s.key(.07,'snap',hy=30*bs,sy=44*bs,sp=30,z=z-.20,py=.16,A=(0,.50,0),C=(-.04,-.34,0),tC=30,mv=m0+mv,**E).hit(.01)
        s.key(.01,'lin',hide=1 if hide else 0); s.key(.12,'out',sy=50*bs); return s
    def catch(s,d=.12): z=s.G['z']; s.key(d,'io',sy=-10,sp=0,R=(-30,30,.62),B=(-20,80),z=z-.04,py=0); s.key(.01,'lin',hide=0); s.key(.08,'out',R=(-60,0,.54),B=(-80,30)); return s
    def plant(s,w=.16,up=.0,mark='ground',two=True):
        """clava el arma en el suelo de rodillas"""
        z=s.G['z']; s.key(w,'io',z=z+.04+up,sp=-14,hy=0,sy=0,py=0,air=1 if up else 0,sr=0,hn=12,tA=0,tC=0,A=(0,.10,.1 if up else 0),C=(-.03,-.14,.1 if up else 0),R=(-4,52,.56),B=(0,-84),**(dict(L=(10,56,.52)) if s.gr=='1' else {}))
        s.key(.08,'in',z=z-.40,sp=38,air=0,A=(.03,.28,0),C=(-.08,-.36,0),tC=40,hn=-22,R=(-2,-34,.48),B=(0,-86),**(dict(L=(12,-34,.46)) if s.gr=='1' else {})).hit(.0).mark(mark); s.key(.16,'lin',z=z-.42); return s
    def sky(s,w=.16,hold_=.12,hop=0,both=True):
        """alza el arma al cielo"""
        z=s.G['z']; s.key(w,'out',z=z+.06+hop,sp=-14,hy=0,sy=0,py=0,air=1 if hop else 0,A=(0,.14,.06*bool(hop)),C=(-.03,-.16,.12*bool(hop)),tA=20*bool(hop),tC=40*bool(hop),hn=20,sr=0,R=(-8,78,.64),B=(-4,88),**(dict(L=(30,40,.56)) if both and s.gr=='1' else {})).hit(.0); s.key(hold_,'lin',z=z+.08+hop); return s
    def palm(s,mv=.3,w=.08,el=4):
        """conjuro con la mano libre"""
        z=s.G['z']; m0=s.p['mv']; s.key(w,'io',hy=36,sy=40,sp=0,z=z-.06,gl=0,L=(40,-10,.36),A=(0,.16,0),C=(-.04,-.24,0),air=0,sr=0,**hold(-110,0,.5)); s.key(.07,'snap',hy=-24,sy=-34,sp=16,z=z-.12,py=.12,A=(0,.36,0),L=(-2,el,.70),mv=m0+mv).hit(.02); s.key(.09,'lin'); return s
    def kick(s,mv=.5,hop=.12,sg=1):
        """patada giratoria"""
        z=s.G['z']; m0=s.p['mv']; y0=s.p['yw']; s.key(.08,'io',z=z-.16,yw=y0-30*sg,sp=16,hy=0,sy=0,sr=0,air=0); s.key(.10,'c',yw=y0+150*sg,z=z+hop,sp=-10,sr=16,air=1,A=(0,0,.26),C=(-.02,.56,.60),tA=40,tC=20,mv=m0+mv*.5); s.key(.09,'c',yw=y0+330*sg,z=z+hop,C=(-.08,.60,.62),mv=m0+mv).hit(.04)
        s.key(.08,'out',yw=y0+360*sg,z=z-.16,air=0,sr=0,sp=18,A=(0,.30,0),C=(-.04,-.26,0),tA=0,tC=0); return s
    def mill(s,n=2,T=.16,mv=.5,az=88,sg=1,hits=True):
        """molino: el arma gira en vertical delante del cuerpo"""
        e0=20; m0=s.p['mv']; N=n*3
        for i in range(1,N+1):
            s.key(T/3,'lin' if i>1 else 'io',hy=0,sy=10*math.sin(i),sp=10,z=s.G['z']-.10,py=.04,air=0,A=(0,.26,0),C=(-.04,-.28,0),sr=0,gl=0,R=(-14,-6,.60),B=(az,e0+360*sg*i/3),L=(40,-20,.42),mv=m0+mv*i/N)
            if hits and i%3==2: s.hit(.0)
        s.key(.01,'lin',B=(az,e0)); s.K[-1][1]['B']=(az,e0+360*sg*n); s.p['B']=(az,e0+360*sg*n); return s
    def pole(s,mv=1.8,up=.9):
        """salto con pértiga: apoya el arma y pasa por encima"""
        z=s.G['z']; m0=s.p['mv']; s.key(.10,'io',z=z-.10,sp=30,hy=0,sy=0,R=(-6,10,.60),B=(0,-60),gl=1,A=(0,.30,0),C=(-.03,-.30,0),air=0,sr=0); s.key(.14,'out',z=z+up,air=1,sp=6,fl=60,R=(-4,-30,.60),B=(0,-84),A=(0,.10,.20),C=(0,-.10,.30),tA=40,tC=40,mv=m0+mv*.5).mark('jump')
        s.key(.10,'c',z=z+up*.95,fl=30,R=(-10,60,.56),B=(-4,120),mv=m0+mv*.8,**TUCK); return s
    # --- pistolas
    def fire(s,h='R',tw=14,z=0,w=.05,step=.30,el=0,rc=16,mv=0,az=0,sr=0,rest=.07):
        """disparo: apunta, retrocede y vuelve a línea"""
        zz=s.G['z']-.08-z; m0=s.p['mv']; bs=1 if h=='R' else -1 if h=='L' else 0; q={}
        if h in 'RB': q.update(R=(2-(4 if h=='B' else 0)+az*.9,2+el,.74),B=(az,el))
        else: q.update(R=(-38,-16,.42),B=(-8,24))
        if h in 'LB': q.update(L=(-2+(4 if h=='B' else 0)+az*.9,2+el,.74),BL=(az,el))
        else: q.update(L=(36,-18,.42),BL=(10,22))
        s.key(w,'out',hy=tw*1.3*bs,sy=tw*bs,sp=10,sr=sr,z=zz,py=.02,air=0,A=(-.04,step,0),C=(-.06,-.30,0),hn=0,tA=0,tC=0,mv=m0+mv,**q); s.key(.025,'lin').hit(.0); k={}
        if h in 'RB': k.update(R=(-6+az*.9,2+el+rc,.62),B=(az-2,el+rc*2))
        if h in 'LB': k.update(L=(6+az*.9,2+el+rc,.62),BL=(az+2,el+rc*2))
        s.key(.045,'snap',sp=10-rc*.6,py=-.02-rc*.003,**k); s.key(rest,'io',sp=8,py=0,**q); return s
    def spray(s,a=-50,b=50,n=4,T=.34,z=.06,el=-4,mv=.4,h='B'):
        """barrido de disparos de a -> b"""
        zz=s.G['z']-.08-z; m0=s.p['mv']; s.key(.09,'io',hy=a*.5,sy=a*.5,sp=14,z=zz,air=0,A=(-.03,.34,0),C=(-.06,-.32,0),sr=0,**self_aim(a*.55,el,h))
        for i in range(n): u=(i+.5)/n; x=a+(b-a)*u; s.key(T/n,'lin',hy=x*.5,sy=x*.5,mv=m0+mv*u,**self_aim(x*.5,el+(2 if i%2 else -2),h)).hit(.0)
        s.key(.08,'out',hy=b*.5,sy=b*.5); return s
    def roll(s,mv=1.4,sg=1,shot=1):
        """rueda lateral con disparos"""
        z=s.G['z']; m0=s.p['mv']; s.key(.07,'io',z=z-.26,sp=20,sr=10*sg,air=0); s.key(.09,'c',z=z-.10,rl=100*sg,air=1,mv=m0+mv*.4,sp=16,**TUCK,**self_aim(0,0,'B')); s.key(.09,'c',rl=240*sg,mv=m0+mv*.8); s.key(.08,'out',rl=360*sg,air=0,z=z-.30,sp=12,sr=0,A=(-.03,.34,0),C=(-.05,-.34,0),tA=0,tC=30,mv=m0+mv,**self_aim(0,0,'B'))
        for i in range(shot): s.key(.05,'lin',R=(-4,4+4*(i%2),.72)).hit(.0)
        return s
    def end(s,rec=.22,cancel=.07): 
        s.cancel=round((s.hits[-1] if s.hits else s.t)+cancel*s.k,3); s.F=dict(s.p); s.key(rec,'io',**{k:v for k,v in s.G.items() if k not in ('yw','fl','rl','mv')}); return s
def self_aim(az,el,h):
    q={}
    if h in 'RB': q.update(R=(-4+az*.95,2+el,.72),B=(az,el))
    if h in 'LB': q.update(L=(4+az*.95,2+el,.72),BL=(az,el))
    return q
GRIP={'sword':'1','scythe':'A','spear':'A','whip':'W','dagger':'D','pistol':'P'}
def W(wid,cls,G,combo,h,sk,k=1.0,grip=None,idle=None):
    """registra un arma. combo/h/sk = funciones que reciben la secuencia (Sq) y encadenan piezas"""
    g=guard(cls); g.update(G); V=VAR[wid]=dict(cls=cls,G=g,k=k,grip=grip or GRIP[cls],clips={}); C=V['clips']; st=None
    i0=dict(g,z=g['z']-.022,sp=g['sp']+2.5,R=(g['R'][0],g['R'][1]-3,g['R'][2]),B=(g['B'][0]-4,g['B'][1]-5),hd=3); i0.update(idle or {}); C['idle']=dict(keys=[(0,g),(.8,i0,'io'),(1.6,g,'io')],loop=True,fps=3.2)
    def add(n,f,start,rec): s=Sq(V,start); f(s); s.end(rec); C[n]=dict(keys=s.K,hits=s.hits,cancel=s.cancel,marks=s.marks); return s.F
    for i,f in enumerate(combo): st=add('l%d'%(i+1),f,st,.20)
    add('h',h,None,.24); add('sk',sk,None,.24)
L=lambda s:s
# =============================== ESPADAS ===============================
W('sword_solar','sword',dict(R=(-30,30,.52),B=(-30,120),L=(46,-10,.50),z=-.07),   # bailarina del sol: guardia alta, giros amplios
  [lambda s:s.cut(-120,110,70,-20),lambda s:s.cut(120,-110,-20,30,spin=1,mv=.9),lambda s:s.over(up=.35,mv=.7),lambda s:s.whirl(2,8,mv=1.0).cut(-90,120,0,10,w=.03)],
  lambda s:s.cut(-150,130,40,-10,w=.2,mv=1.2,spin=1),lambda s:s.sky(.18,.10).plant(.10))
W('sword_umbra','sword',dict(R=(-64,-34,.44),B=(-160,-14),L=(30,0,.50),z=-.20,sp=18),k=.82,   # duelista de sombra: empuñadura inversa, bajo y rápido
  combo=[lambda s:s.cut(-160,80,-10,20,low=.06),lambda s:s.dash(1.8,120,-120,f=.10),lambda s:s.cut(-150,110,-30,30,w=.07).cut(110,-130,30,-20,w=.05)],
  h=lambda s:s.stab(0,2.6,w=.16,low=.1),sk=lambda s:s.dash(3.4).cut(120,-120,20,-10,w=.05).cut(-130,120,-20,40,w=.05).rise(w=.06))
W('sword_nebula','sword',dict(R=(-20,64,.50),B=(-10,100),L=(14,2,.58),z=-.03,sp=2),   # espada maga: la mano libre conjura
  combo=[lambda s:s.palm(),lambda s:s.cut(-110,90,40,0),lambda s:s.palm(.2,el=20),lambda s:s.cut(110,-120,-10,60,spin=1,up=.25)],
  h=lambda s:s.sky(.20,.06).over(w=.05,mark=None),sk=lambda s:s.sky(.16,.05,hop=.35).whirl(1,30,mv=0,up=.2).palm(.3,el=10))
W('sword_dune','sword',dict(R=(-72,6,.50),B=(-120,60),L=(60,6,.56),z=-.12,sp=6),k=.74,   # derviche: seis cortes sin parar de girar
  combo=[lambda s:s.cut(-120,100,10,-10,mv=.5),lambda s:s.cut(110,-110,-10,20,mv=.5),lambda s:s.whirl(1,-6,mv=.6),lambda s:s.cut(-110,110,40,-30,mv=.4,low=.08),lambda s:s.flip(1.2,.4),lambda s:s.whirl(2,14,mv=1.0,up=.15)],
  h=lambda s:s.whirl(1,-10,mv=.6,low=.12).cut(-100,130,-20,30,w=.04,mv=1.0),sk=lambda s:s.dash(2.6).whirl(3,4,mv=1.2,T=.17))
W('sword_boreal','sword',dict(R=(-28,20,.36),B=(-150,60),g=-.14,gl=1,z=-.08,hy=-24,sy=-16),k=1.28,grip='2',   # mandoble al hombro: tres golpes enormes
  combo=[lambda s:s.cut(-150,120,30,-20,mv=.9,step=.5),lambda s:s.cut(140,-130,-10,20,mv=.8,w=.13),lambda s:s.over(w=.18,mv=1.0,low=.06)],
  h=lambda s:s.whirl(1,-4,mv=.8,T=.30).over(w=.12,mv=.8),sk=lambda s:s.over(w=.16,up=.7,mv=1.6,low=.08))
W('sword_forge','sword',dict(R=(-58,-52,.52),B=(-150,-34),L=(44,-24,.44),z=-.16,sp=16,hy=-26),k=1.08,   # arrastra la hoja al rojo: todo sube desde el suelo
  combo=[lambda s:s.rise(mv=.6),lambda s:s.cut(60,-120,60,-40,w=.08,low=.08),lambda s:s.rise(az=-50,hop=.22,mv=.6),lambda s:s.over(w=.08,mv=.8)],
  h=lambda s:s.rise(w=.2,mv=1.0,hop=.3),sk=lambda s:s.dash(3.2,-150,60,f=.2).rise(w=.06,mv=.8,hop=.4))
W('sword_seraph','sword',dict(R=(-50,-10,.56),B=(-70,-30),L=(50,-10,.56),z=.0,sp=-2,hn=6),   # serafín: ligero, siempre a un palmo del suelo
  combo=[lambda s:s.stab(4,1.2),lambda s:s.rise(hop=.35,mv=.4),lambda s:s.whirl(1,-8,mv=.5,up=.3),lambda s:s.over(up=.6,fl=1,mv=1.0)],
  h=lambda s:s.cut(-140,120,60,-20,w=.18,spin=1,up=.4,mv=1.2),sk=lambda s:s.sky(.18,.16,hop=.7).over(w=.05,mark='ground'))
W('sword_katana','sword',dict(R=(58,-46,.34),B=(152,-16),L=(48,-50,.32),z=-.16,hy=20,sy=26,sp=14),   # iaido: la mano en la vaina, un corte cada vez
  combo=[lambda s:s.key(.05,'io',hy=36,sy=44).cut(150,-120,-14,10,w=.04,f=.06,mv=1.1),lambda s:s.cut(-130,130,20,-6,w=.10,f=.06,mv=.8),lambda s:s.cut(150,-130,-20,50,w=.14,f=.05,mv=1.4,low=.08)],
  h=lambda s:s.key(.18,'io',z=-.30,sp=26,hy=34,sy=48,R=(60,-40,.32),B=(158,-10)).cut(150,-140,-6,-4,w=.05,f=.05,mv=2.2,low=.10),
  sk=lambda s:s.key(.26,'io',z=-.36,sp=32,hy=36,sy=50,R=(62,-40,.32),B=(160,-8),hn=-12).cut(155,-140,-4,0,w=.02,f=.05,mv=4.2,low=.14).key(.20,'lin').key(.16,'io',R=(58,-40,.34),B=(152,-14),sy=30))
def saw(n,mv): return lambda s:[s.key(.05,'lin',mv=s.p['mv']+mv/n,py=.20+.03*(i%2),R=(2+3*(i%2),-10,.66)).hit(0) for i in range(n)]
W('sword_saw','sword',dict(R=(-24,-40,.44),B=(16,18),g=-.16,gl=1,z=-.16,sp=18),k=1.12,grip='2',   # motosierra: clava y muele
  combo=[lambda s:(s.cut(-120,60,40,-10,mv=.6),saw(2,.1)(s)),lambda s:(s.stab(0,.9),saw(3,.3)(s)),lambda s:(s.over(mv=.6),saw(3,.1)(s))],
  h=lambda s:(s.over(w=.2,mv=1.0,e1=0,mark=None),saw(4,.4)(s)),sk=lambda s:(s.stab(-2,.8,w=.18),saw(7,2.6)(s),s.rise(w=.04)))
# =============================== PISTOLAS ===============================
W('pistol_arc','pistol',dict(R=(-2,6,.62),B=(0,6),L=(70,-20,.44),BL=(40,30),hy=-40,sy=-30),k=.86,   # duelo de perfil: descargas a un brazo
  combo=[lambda s:s.fire('R',30),lambda s:s.fire('R',34,w=.04),lambda s:s.fire('L',30,mv=.2),lambda s:s.spray(-30,30,3,T=.24)],
  h=lambda s:s.key(.14,'io',R=(-20,60,.5),B=(0,80),L=(20,60,.5),BL=(0,80),z=-.02,sp=-10).fire('B',0,rc=24),sk=lambda s:s.sky(.12,.04,hop=.3).key(.08,'in',L=(10,-20,.7),BL=(0,-40),R=(-10,-20,.7),B=(0,-40),air=0,z=-.3,sp=30).hit(0))
W('pistol_inc','pistol',dict(R=(-30,-44,.44),B=(0,0),L=(30,-44,.44),BL=(0,0),z=-.18,sp=16),   # lanzallamas: a la cadera y barriendo
  combo=[lambda s:s.spray(-50,40,3,T=.30),lambda s:s.spray(50,-40,3,T=.30),lambda s:s.key(.08,'io',sp=-6).spray(-20,20,4,T=.34,el=-12,mv=.8)],
  h=lambda s:s.key(.16,'io',sp=-12,z=-.05,R=(-20,20,.4),L=(20,20,.4)).fire('B',0,rc=8,mv=.6).fire('B',0,rc=8,w=.03),sk=lambda s:s.spray(-90,90,7,T=.62,mv=.6))
W('pistol_king','pistol',dict(R=(-30,-54,.50),B=(-10,-50),L=(86,-34,.34),BL=(100,20),z=-.03,sp=-2),k=1.12,   # rey: un disparo, un veredicto
  combo=[lambda s:s.fire('R',40,step=.2,rc=26,w=.10),lambda s:s.fire('R',40,step=.2,rc=26,w=.08,el=6),lambda s:s.key(.14,'c',R=(-30,10,.5),B=(-10,370)).fire('B',0,rc=30)],
  h=lambda s:s.key(.18,'io',z=-.38,sp=10,A=(0,.40,0),C=(-.06,-.30,0),tC=40,R=(-10,4,.5),L=(6,4,.5)).fire('B',0,z=.26,rc=34),sk=lambda s:s.key(.12,'io',R=(-20,40,.5),B=(0,90)).spray(-60,60,6,T=.66,mv=0,h='R'))
W('pistol_titan','pistol',dict(R=(-24,-36,.40),B=(0,8),L=(24,-36,.40),BL=(0,8),z=-.22,sp=12),k=1.35,   # artillería de muñeca: retroceso brutal
  combo=[lambda s:s.fire('R',20,rc=34,mv=-.2),lambda s:s.fire('L',20,rc=34,mv=-.2),lambda s:s.key(.10,'io',sp=26,z=-.34).fire('B',0,rc=44,mv=-.5)],
  h=lambda s:s.key(.18,'io',z=-.40,sp=20,R=(-20,-20,.36),L=(20,-20,.36)).fire('B',0,z=.2,el=30,rc=30,mv=-.4),sk=lambda s:s.key(.14,'io',z=-.40,sp=-4,A=(0,.42,0),C=(-.05,-.3,0)).fire('B',0,z=.2,el=62,rc=12).fire('B',0,z=.2,el=62,rc=12,w=.03).fire('B',0,z=.2,el=62,rc=12,w=.03))
W('pistol_magma','pistol',dict(R=(-46,-30,.44),B=(-20,-20),L=(46,-30,.44),BL=(20,-20),z=-.16,sp=20),k=1.12,   # puños del coloso: golpea con los cañones y revienta
  combo=[lambda s:s.fire('R',40,mv=.9,step=.5,rc=12,w=.09),lambda s:s.fire('L',40,mv=.9,step=.5,rc=12,w=.08),lambda s:s.key(.12,'out',R=(-10,76,.6),B=(0,120),L=(10,76,.6),BL=(0,120),sp=-16,z=.02).key(.08,'in',R=(-6,-30,.62),B=(0,-30),L=(6,-30,.62),BL=(0,-30),sp=44,z=-.40,A=(0,.42,0)).hit(0).mark('ground').key(.10,'lin')],
  h=lambda s:s.fire('B',0,mv=1.4,step=.6,w=.18,rc=20),sk=lambda s:s.key(.14,'out',R=(-8,80,.62),B=(0,90),L=(8,80,.62),BL=(0,90),sp=-14,z=.40,air=1,**TUCK).key(.10,'in',air=0,R=(-10,-40,.6),B=(0,-80),L=(10,-40,.6),BL=(0,-80),sp=44,z=-.46,A=(.03,.3,0),C=(-.06,-.34,0),tA=0,tC=30).hit(0).mark('ground').key(.20,'lin'))
W('pistol_prism','pistol',dict(R=(-60,30,.48),B=(-20,70),L=(60,30,.48),BL=(20,70),z=.0,sp=-2),k=.95,   # prisma: haces cruzados bailando
  combo=[lambda s:s.key(.06,'io',R=(40,0,.4),B=(60,0),L=(-40,0,.4),BL=(-60,0)).fire('B',0,rc=8),lambda s:s.key(.16,'c',yw=360,z=-.1).fire('B',0,rc=8,w=.03),lambda s:s.fire('R',30,az=-14,rc=8).fire('L',30,az=14,rc=8,w=.03),lambda s:s.sky(.10,.03,hop=.3).fire('B',0,rc=14,w=.06)],
  h=lambda s:s.key(.18,'io',R=(-8,30,.44),B=(0,40),L=(8,30,.44),BL=(0,40),sp=-8).fire('B',0,rc=6,w=.06,rest=.16),sk=lambda s:s.whirl(2,0,mv=0,up=.35,T=.30,hand='X',arm=.72,every=1))
W('pistol_shot','pistol',dict(R=(-34,-30,.36),B=(6,30),L=(10,-26,.50),BL=(6,30),z=-.14,hy=-26,sp=12),k=1.16,   # recortadas: encima del enemigo y salir volando
  combo=[lambda s:s.fire('R',26,mv=.7,rc=40,step=.46),lambda s:s.fire('L',26,mv=.7,rc=40,step=.46),lambda s:s.kick(.6).fire('B',0,rc=30,w=.04)],
  h=lambda s:s.key(.10,'io',sp=26,z=-.34,mv=.4).fire('B',0,mv=1.0,rc=50,step=.5),sk=lambda s:s.fire('B',0,w=.10,mv=.6,rc=44,rest=.03).key(.10,'c',air=1,z=.42,fl=-150,mv=-.4,**TUCK).key(.10,'c',fl=-300,z=.3,mv=-1.2).key(.08,'out',fl=-360,air=0,z=-.3,mv=-1.6,A=(0,.3,0),C=(-.05,-.3,0),tA=0,tC=0).fire('B',0,w=.04,rc=36))
# =============================== GUADAÑAS ===============================
W('scythe_blood','scythe',dict(R=(-60,-10,.46),B=(-120,70),z=-.12,sp=14),k=.86,   # carnicera: giros continuos y muy juntos
  combo=[lambda s:s.cut(-150,120,10,-10,mv=.6),lambda s:s.whirl(1,-6,mv=.6,T=.24),lambda s:s.cut(-110,130,-30,20,w=.05,mv=.5),lambda s:s.whirl(2,4,mv=.9,T=.22)],
  h=lambda s:s.cut(130,-140,0,20,w=.18,mv=1.0,spin=1),sk=lambda s:s.key(.16,'io',sp=-10,R=(-30,50,.5),B=(-60,90)).whirl(3,-8,mv=.4,T=.21,low=.08))
W('scythe_void','scythe',dict(R=(-10,-20,.44),B=(20,82),z=-.02,sp=2,hn=-6),k=1.12,   # segador del vacío: erguido, atrae y corta
  combo=[lambda s:s.key(.10,'io',R=(10,0,.66),B=(10,30)).cut(120,-120,0,0,w=.08,mv=.4),lambda s:s.cut(-140,120,20,-20,mv=.6),lambda s:s.over(w=.18,mv=.7,az=10)],
  h=lambda s:s.key(.12,'out',R=(4,6,.70),B=(0,20),mv=.6,sp=24).cut(-100,140,10,0,w=.12,mv=-.3),sk=lambda s:s.key(.14,'io',sp=-8,z=.0,R=(-20,50,.5),B=(-30,110)).palm(.2,w=.06).key(.16,'lin').cut(-140,130,20,-10,w=.10))
W('scythe_root','scythe',dict(R=(-26,-46,.46),B=(-20,70),z=-.20,sp=18),   # druida: clava, remueve la tierra y siega bajo
  combo=[lambda s:s.cut(-140,110,-24,-20,low=.12,mv=.5),lambda s:s.plant(.12),lambda s:s.rise(w=.06,mv=.3),lambda s:s.cut(120,-130,-20,30,mv=.6)],
  h=lambda s:s.plant(.22,up=.2),sk=lambda s:s.key(.14,'io',sp=-12,R=(-8,60,.54),B=(0,96)).plant(.05).key(.24,'lin',z=-.50))
W('scythe_tomb','scythe',dict(R=(-8,10,.40),B=(-8,140),z=.0,sp=-2,hy=-10,sy=-8),k=1.38,   # verdugo: lento, vertical, sin prisa
  combo=[lambda s:s.over(w=.18,mv=.7),lambda s:s.cut(-150,100,60,-30,w=.14,mv=.6),lambda s:s.over(w=.16,up=.3,mv=.9)],
  h=lambda s:s.key(.20,'io',R=(-8,76,.58),B=(-4,160),sp=-20).over(w=.04,mv=1.0,low=.08),sk=lambda s:s.sky(.18,.18).over(w=.06,mv=.4))
W('scythe_abyss','scythe',dict(R=(-50,-30,.48),B=(-100,-6),z=-.18,sp=12),k=1.05,   # marea: vaivén de lado a lado
  combo=[lambda s:s.cut(-130,130,-10,-10,mv=.7,step=.5),lambda s:s.cut(140,-130,-10,-10,mv=.7,step=.5),lambda s:s.cut(-150,130,-30,40,mv=.9,spin=1)],
  h=lambda s:s.cut(-160,120,-20,10,w=.22,mv=1.6),sk=lambda s:s.whirl(1,-16,mv=.3,low=.12,T=.30).rise(w=.08,mv=.8))
W('scythe_anvil','scythe',dict(R=(-10,30,.46),B=(-20,130),z=-.10,sp=0),k=1.22,   # martillo pilón: solo golpes al suelo
  combo=[lambda s:s.over(w=.16,mv=.6),lambda s:s.over(w=.14,mv=.6,az=20),lambda s:s.over(w=.12,up=.5,mv=.9)],
  h=lambda s:s.mill(1,T=.24,mv=.3,hits=False).over(w=.06,mv=1.0,low=.08),sk=lambda s:s.over(w=.14,mv=.5).over(w=.10,mv=.6).over(w=.10,up=.7,mv=1.0))
W('scythe_halo','scythe',dict(R=(-80,20,.52),B=(-120,100),L=(40,-20,.44),gl=0,z=-.03,sp=2),   # halo: lanza la guadaña y la recoge girando
  combo=[lambda s:s.cut(-140,110,30,0,mv=.5),lambda s:s.throw().catch(),lambda s:s.whirl(2,20,mv=.6,up=.25)],
  h=lambda s:s.throw(w=.20,mv=.5).catch(.16),sk=lambda s:s.mill(2,T=.20,mv=.2).throw(w=.08).key(.10,'lin').catch())
W('scythe_axe','scythe',dict(R=(-20,-6,.40),B=(-140,70),z=-.12,sp=12,g=-.36),k=1.25,   # hacha: tala, salta y arrolla
  combo=[lambda s:s.cut(-140,70,60,-30,mv=.8,step=.5),lambda s:s.cut(80,-130,-20,10,mv=.6,w=.14),lambda s:s.over(w=.14,up=.6,mv=1.4)],
  h=lambda s:s.whirl(2,-2,mv=1.6,T=.30),sk=lambda s:s.over(w=.18,up=1.0,fl=1,mv=3.0,low=.08))
# =============================== LANZAS ===============================
W('spear_storm','spear',dict(R=(-40,40,.54),B=(-6,4),L=(20,20,.56),gl=0,z=-.06),k=.76,   # jabalina: ráfagas desde el hombro
  combo=[lambda s:s.stab(0,.7,w=.07),lambda s:s.stab(8,.4,w=.05,fo=.05),lambda s:s.stab(-10,.5,w=.05,fo=.05).stab(6,.5,w=.05,fo=.05),lambda s:s.rise(w=.08,hop=.3),lambda s:s.throw(w=.10,mv=.6).key(.08,'lin').catch(.08)],
  h=lambda s:s.throw(w=.22,mv=.8).key(.10,'lin').catch(),sk=lambda s:s.sky(.16,.10,hop=.5).throw(w=.05,mv=.4,over=True).key(.12,'lin',air=0,z=-.2).catch())
W('spear_thorn','spear',dict(R=(-50,-20,.40),B=(70,30),g=.40,z=-.18,sp=12),   # bastón de zarza: barridos de lado a lado y a los pies
  combo=[lambda s:s.cut(-110,100,-10,-10,mv=.5),lambda s:s.cut(110,-110,-30,-30,low=.16,mv=.4),lambda s:s.plant(.10),lambda s:s.cut(-120,120,0,30,spin=1,mv=.7)],
  h=lambda s:s.plant(.22,up=.35),sk=lambda s:s.mill(1,T=.20,mv=.2).plant(.08).key(.12,'lin').rise(w=.06))
W('spear_topaz','spear',dict(R=(-90,-34,.42),B=(0,0),z=-.24,sp=16,hy=-50,sy=-30),k=1.12,   # aguijón solar: pocas estocadas, larguísimas
  combo=[lambda s:s.stab(0,1.6,w=.13),lambda s:s.stab(0,1.4,w=.14,low=.08),lambda s:s.mill(1,T=.18,mv=.2).stab(0,2.0,w=.06)],
  h=lambda s:s.stab(0,3.2,w=.24,low=.12,fo=.14),sk=lambda s:s.key(.22,'io',z=-.36,hy=-56,sy=-44,sp=10,R=(-120,-20,.44),B=(2,2),A=(0,.2,0),C=(-.06,-.42,0)).stab(0,.4,w=.04,fo=.26))
W('spear_levi','spear',dict(R=(-70,0,.48),B=(-10,-20),z=-.20,sp=20,hy=-30),k=1.06,   # arponero: clava y arrastra
  combo=[lambda s:s.stab(-8,1.2).key(.08,'out',R=(-90,-30,.44),py=-.12,sp=0,sy=-30),lambda s:s.cut(-120,110,20,-20,mv=.6),lambda s:s.throw(w=.12,mv=.3,hide=True).key(.06,'lin').catch(.10)],
  h=lambda s:s.over(w=.2,mv=1.2,e1=-40),sk=lambda s:s.throw(w=.18,mv=.4).key(.10,'lin').catch(.10).cut(-130,120,0,-10,w=.07,mv=.4))
W('spear_slag','spear',dict(R=(-20,-10,.44),B=(10,-60),g=-.30,z=-.12,sp=14),k=1.08,   # rompevolcanes: pértiga y golpes de punta al suelo
  combo=[lambda s:s.stab(-24,.8),lambda s:s.rise(mv=.4),lambda s:(s.pole(1.6,.7),s.plant(.03))],
  h=lambda s:s.plant(.20,up=.4),sk=lambda s:(s.pole(2.4,1.1),s.plant(.03),s.key(.14,'lin')))
W('spear_wing','spear',dict(R=(-60,40,.52),B=(-20,-30),L=(60,30,.52),gl=0,z=.02,sp=-2),k=.88,   # alada: casi no toca el suelo
  combo=[lambda s:s.rise(hop=.45,mv=.5,w=.08),lambda s:s.stab(-26,1.0,w=.07),lambda s:s.flip(1.4,.6,side=1),lambda s:(s.key(.10,'out',z=.6,air=1,sp=0,R=(-10,60,.56),B=(0,-60),**TUCK),s.plant(.03,up=.4))],
  h=lambda s:(s.pole(1.8,.9),s.over(w=.03,mv=.8)),sk=lambda s:(s.key(.14,'out',z=.8,air=1,sp=-6,R=(-10,70,.58),B=(0,-50),**TUCK),s.key(.08,'lin',z=.85),s.plant(.03,up=.7),s.rise(w=.05,hop=.5)))
W('spear_glaive','spear',dict(R=(-40,-30,.44),B=(-120,30),g=-.44,z=-.14,sp=10),k=1.0,   # guja: círculos enormes como una luna
  combo=[lambda s:s.cut(-150,130,10,-10,mv=.6),lambda s:s.mill(1,T=.22,mv=.5),lambda s:s.cut(130,-150,20,-20,mv=.6,spin=1),lambda s:s.whirl(2,0,mv=1.2,T=.24)],
  h=lambda s:s.cut(-160,150,60,-20,w=.18,spin=1,up=.3,mv=1.2),sk=lambda s:s.mill(1,T=.18,mv=.4).whirl(3,0,mv=2.4,T=.22))
W('spear_staff','spear',dict(R=(-24,-6,.52),B=(0,86),L=(36,-16,.46),gl=0,z=.0,sp=-2),k=1.0,   # báculo: conjuros a distancia
  combo=[lambda s:s.key(.08,'io',R=(-50,20,.5),B=(-60,70)).key(.07,'snap',R=(6,8,.70),B=(4,50),sp=16,hy=16,sy=20,A=(0,.3,0)).hit(0).key(.08,'lin'),lambda s:s.palm(.1),lambda s:s.mill(1,T=.20,mv=0),lambda s:s.sky(.12,.08)],
  h=lambda s:s.sky(.16,.02).plant(.06),sk=lambda s:s.mill(1,T=.18,mv=0,hits=False).sky(.10,.34,hop=.45))
# =============================== LÁTIGOS ===============================
def wk(a,b,ea=30,eb=0,**k): return lambda s:(s.cut(a,b,ea,eb,**k),[s.K[i][1].update(wl=x) for i,x in ((-3,1.9),(-2,3.0),(-1,2.6))])
def crack(el=0,mv=.3,w=.12): return lambda s:(s.key(w,'io',hy=-40,sy=-44,sp=-10,z=s.G['z'],air=0,wl=2.0,R=(-60,70,.58),B=(-60,140),A=(0,.16,0),C=(-.04,-.28,0)),s.key(.08,'snap',hy=20,sy=28,sp=24,z=s.G['z']-.12,wl=3.2,R=(2,2+el*.5,.72),B=(0,el),A=(0,.42,0),mv=s.p['mv']+mv).hit(-.02),s.key(.10,'out',R=(6,-10,.68),B=(4,el-14)))
W('whip_venom','whip',dict(R=(-60,-50,.50),B=(-30,-50),z=-.20,sp=18),k=.84,   # serpiente: latigazos cortos y bajos
  combo=[crack(-6,w=.08),wk(-110,70,-10,-10,low=.1,w=.07),wk(80,-110,-14,-6,low=.1,w=.06),lambda s:(crack(-4,w=.06)(s),crack(6,w=.06)(s))],
  h=wk(-150,110,-20,-10,w=.18,mv=.9),sk=lambda s:(s.key(.10,'io',wl=2.0),s.whirl(2,-20,mv=.2,low=.16,T=.24),crack(10,w=.06)(s)))
W('whip_aurora','whip',dict(R=(-50,40,.54),B=(-40,70),L=(50,40,.54),z=.0,sp=-4),k=.92,   # cinta de gimnasta: espirales en el aire
  combo=[wk(-120,60,60,20),lambda s:(s.key(.02,'lin',wl=2.6),s.whirl(1,30,mv=.3,up=.2)),wk(110,-100,40,50,mv=.3),lambda s:(s.key(.02,'lin',wl=2.6),s.flip(.8,.5,side=-1),crack(20,w=.05)(s))],
  h=lambda s:(s.key(.10,'io',wl=2.2),s.cut(-150,130,60,20,spin=1,up=.35,mv=.6)),sk=lambda s:(s.key(.12,'out',wl=2.8,R=(-20,80,.62),B=(-90,20),sp=-8),s.whirl(3,36,mv=0,T=.20)))
W('whip_scorp','whip',dict(R=(-24,66,.50),B=(-10,150),z=-.18,sp=22,wl=1.9),k=1.0,   # escorpión: el aguijón cae por encima
  combo=[crack(-14,w=.10),crack(-14,w=.07),lambda s:(crack(-20,w=.07)(s),s.key(.08,'out',R=(-40,50,.5),B=(-20,130),wl=2.0))],
  h=lambda s:(s.key(.16,'io',z=-.36,sp=30),crack(-30,mv=1.2,w=.08)(s)),sk=lambda s:(crack(-20,w=.12)(s),crack(-20,w=.05)(s),crack(-20,w=.05)(s),s.flip(1.0,.5),crack(-34,w=.05)(s)))
W('whip_frost','whip',dict(R=(-90,-10,.54),B=(-100,-30),z=-.10,sp=4),k=1.14,   # glaciar: chasquidos secos y largos
  combo=[wk(-150,30,10,-4,w=.13),wk(120,-30,10,-4,w=.13),lambda s:(s.key(.02,'lin',wl=2.6),s.over(w=.16,mv=.4,e1=-6))],
  h=lambda s:(s.key(.02,'lin',wl=2.8),s.over(w=.22,mv=.8,e1=-10)),sk=lambda s:(s.key(.10,'io',wl=2.8),s.cut(-150,140,-10,-10,w=.12,low=.1),s.over(w=.10,up=.4,mv=.4)))
W('whip_lava','whip',dict(R=(-40,-56,.52),B=(10,-60),z=-.18,sp=16),k=1.2,   # río de lava: olas a ras de suelo
  combo=[wk(-130,120,-30,-24,low=.12,w=.13),wk(130,-120,-24,-30,low=.12,w=.13),lambda s:(s.key(.02,'lin',wl=2.6),s.rise(mv=.3),s.over(w=.05,mv=.3))],
  h=lambda s:(s.key(.02,'lin',wl=2.8),s.whirl(1,40,mv=.2,T=.32),s.over(w=.05,mv=.8)),sk=lambda s:(s.key(.02,'lin',wl=3.0),s.whirl(2,-24,mv=.4,low=.14,T=.32),s.over(w=.08,mv=.6)))
W('whip_spore','whip',dict(R=(-20,0,.46),B=(20,50),L=(24,6,.50),z=-.08,sp=6),k=.98,   # micelio: siembra y recoge
  combo=[lambda s:s.palm(.1),wk(-120,90,0,-10),wk(100,-110,-10,20,mv=.4),lambda s:(s.key(.02,'lin',wl=2.4),s.whirl(1,0,mv=.4),s.palm(.2))],
  h=lambda s:(s.key(.02,'lin',wl=2.6),s.plant(.18)),sk=lambda s:(s.sky(.14,.06),s.key(.02,'lin',wl=2.8),s.whirl(2,6,mv=.2,T=.24)))
W('whip_meteor','whip',dict(R=(-30,60,.56),B=(-80,30),L=(40,-20,.44),wl=1.3,z=-.12,sp=10),k=1.22,   # lucero: la bola coge vuelo y aplasta
  combo=[lambda s:(s.key(.02,'lin',wl=2.0),s.whirl(1,10,mv=.4,T=.30)),wk(-130,120,10,-20,mv=.6,w=.10),lambda s:(s.key(.02,'lin',wl=2.4),s.over(w=.16,mv=.7,e1=-30))],
  h=lambda s:(s.key(.02,'lin',wl=2.2),s.mill(1,T=.26,mv=.2,az=-88,hits=False),s.over(w=.05,mv=1.0,e1=-34)),sk=lambda s:(s.key(.02,'lin',wl=2.6),s.whirl(3,16,mv=1.2,T=.24),s.over(w=.07,up=.6,mv=1.2,e1=-34)),idle=dict(B=(-120,20)))
# =============================== DAGAS ===============================
W('dagger_umbra','dagger',dict(R=(-60,-40,.44),B=(-150,10),L=(60,-40,.44),BL=(150,10),z=-.26,sp=30),k=.84,   # acechador: agazapado, por la espalda
  combo=[lambda s:s.dash(1.4,-140,110,f=.09),lambda s:s.cut(130,-100,20,-10,hand='L',w=.05,mv=.4),lambda s:s.stab(6,.8,w=.07,hand='X')],
  h=lambda s:s.over(w=.14,up=.6,mv=1.6,hand='X',mark=None),sk=lambda s:s.dash(2.6,hand='X').cut(-130,120,0,0,w=.05,hand='X').dash(2.0,hand='X'))
W('dagger_ember','dagger',dict(R=(-50,34,.50),B=(-60,80),L=(50,34,.50),BL=(60,80),z=-.10,sp=6),k=.86,   # fragua viva: lanza brasas en abanico
  combo=[lambda s:s.throw(w=.07,mv=.2,hide=False),lambda s:s.throw(w=.06,mv=.2,hide=False,hand='L'),lambda s:s.cut(-120,110,20,-10,hand='X',mv=.7),lambda s:s.whirl(1,10,mv=.3,up=.3,hand='X').throw(w=.03,hide=False,hand='X')],
  h=lambda s:s.throw(w=.18,mv=.4,hide=False,hand='X'),sk=lambda s:s.sky(.10,.02,hop=.5).whirl(2,0,mv=0,up=.3,hand='X').throw(w=.04,hide=False,hand='X'))
W('dagger_frost','dagger',dict(R=(-10,0,.60),B=(0,10),L=(70,-20,.40),BL=(-20,60),z=-.12,sp=4,hy=-34,sy=-26),k=.80,   # esgrima de hielo: una daga marca, la otra remata
  combo=[lambda s:s.stab(4,.6,w=.06),lambda s:s.stab(-6,.5,w=.05),lambda s:s.stab(10,.6,w=.05,hand='L'),lambda s:s.cut(-120,110,10,0,spin=1,mv=.6),lambda s:s.stab(0,1.6,w=.09,hand='X')],
  h=lambda s:s.stab(0,2.4,w=.16,low=.1),sk=lambda s:s.rise(w=.08,hand='X',back=1).throw(w=.06,hide=False,hand='X'))
W('dagger_queen','dagger',dict(R=(-50,-50,.56),B=(-20,-40),L=(50,-50,.56),BL=(20,-40),z=-.32,sp=44),k=.92,   # depredadora: a cuatro patas, zarpazos y saltos
  combo=[lambda s:s.cut(-130,90,40,-30,mv=.6,low=.06),lambda s:s.cut(130,-90,40,-30,hand='L',mv=.6,low=.06),lambda s:s.over(w=.10,up=.5,mv=1.6,hand='X',mark=None)],
  h=lambda s:s.over(w=.14,up=.7,mv=2.4,hand='X'),sk=lambda s:s.over(w=.10,up=.6,mv=2.2,hand='X').cut(-120,100,20,-20,w=.04,mv=.2).cut(120,-100,20,-20,w=.04,mv=.2,hand='L').rise(w=.05,hand='X'))
W('dagger_nomad','dagger',dict(R=(-80,-30,.48),B=(-100,-10),L=(30,-6,.48),BL=(-60,20),z=-.16,sp=14),k=.78,   # guía de caravanas: ataca rodando, nunca quieto
  combo=[lambda s:s.flip(1.4,.25,hand='X'),lambda s:s.dash(1.8,120,-110,f=.09),lambda s:s.flip(1.2,.35,side=1,hand='X'),lambda s:s.dash(1.8,-120,110,f=.09)],
  h=lambda s:s.flip(2.0,.5,hand='X').cut(-120,120,0,0,w=.03,hand='X'),sk=lambda s:s.dash(2.2,-120,110,f=.09).dash(2.2,120,-110,f=.09).flip(1.6,.4,hand='X'))
W('dagger_bell','dagger',dict(R=(-20,20,.46),B=(20,60),L=(20,20,.46),BL=(-20,60),z=-.04,sp=0),k=1.05,   # campanero: cruza las hojas y las hace sonar
  combo=[lambda s:s.cut(-110,80,20,0,mv=.4),lambda s:s.cut(110,-80,20,0,hand='L',mv=.4),lambda s:s.key(.12,'io',R=(-80,20,.6),B=(-90,20),L=(80,20,.6),BL=(90,20),sp=-10).key(.06,'snap',R=(-6,10,.5),B=(26,50),L=(6,10,.5),BL=(-26,50),sp=16,z=-.16).hit(0).key(.14,'lin')],
  h=lambda s:s.key(.20,'io',R=(-70,60,.62),B=(-60,80),L=(70,60,.62),BL=(60,80),sp=-16,z=.04).key(.07,'snap',R=(-4,0,.5),B=(30,40),L=(4,0,.5),BL=(-30,40),sp=24,z=-.26).hit(0).mark('ground').key(.14,'lin'),
  sk=lambda s:[s.key(.10 if i else .14,'io',R=(-80,30,.6),B=(-90,30),L=(80,30,.6),BL=(90,30),sp=-10,z=0).key(.06,'snap',R=(-6,20,.5),B=(26,60),L=(6,20,.5),BL=(-26,60),sp=14,z=-.14).hit(0) for i in range(3)] and s.key(.18,'lin'))
def jab(n): return lambda s:[s.key(.045,'snap',sy=(20 if i%2 else -20),sp=20,z=-.22,A=(0,.36,0),R=(0,-4,.70) if i%2 else (-60,-20,.42),B=(0,0),L=(-60*-1,-20,.42) if i%2 else (0,-4,.70),BL=(0,0),mv=s.p['mv']+.10).hit(0) for i in range(n)]
W('dagger_mold','dagger',dict(R=(-40,-20,.40),B=(0,4),L=(40,-20,.40),BL=(0,4),z=-.18,sp=18),k=1.0,   # máquina de troquelar: pistones
  combo=[jab(3),lambda s:s.stab(0,.8,hand='X',w=.10),jab(4),lambda s:s.over(w=.10,mv=.6,hand='X')],
  h=lambda s:(s.key(.14,'io',sp=0,z=-.10),jab(5)(s)),sk=lambda s:(s.key(.12,'io',sp=0,z=-.10),jab(9)(s),s.stab(0,1.2,w=.08,hand='X')))
W('dagger_chrono','dagger',dict(R=(-14,70,.52),B=(0,90),L=(30,-40,.50),BL=(20,-80),z=.0,sp=0),k=.82,   # relojero: una hoja marca la hora, la otra el minuto
  combo=[lambda s:s.cut(-60,90,80,-30,w=.06,mv=.4),lambda s:s.cut(60,-90,-60,60,w=.06,mv=.4,hand='L'),lambda s:s.whirl(1,0,mv=.4,T=.18,hand='X'),lambda s:s.whirl(1,0,mv=-.4,T=.18,hand='X',sg=-1),lambda s:s.stab(0,1.2,w=.08,hand='X')],
  h=lambda s:s.key(.22,'io',R=(-8,76,.6),B=(0,90),L=(8,76,.6),BL=(0,90),sp=-10).key(.05,'snap',R=(-86,0,.64),B=(-90,0),L=(86,0,.64),BL=(90,0),sp=20,z=-.2,A=(0,.4,0)).hit(0).key(.10,'lin'),sk=lambda s:s.sky(.10,.03,both=False).whirl(2,0,mv=.6,T=.17,hand='X').cut(-120,120,0,0,w=.04,hand='X'))
W('dagger_claw','dagger',dict(R=(-34,-10,.50),B=(10,40),L=(34,-10,.50),BL=(-10,40),z=-.20,sp=26),k=.88,   # garras: desgarra en X y trepa por el enemigo
  combo=[lambda s:s.cut(-110,100,50,-30,hand='X',mv=.6),lambda s:s.rise(w=.07,hand='X',hop=.25,mv=.4),lambda s:s.kick(.5),lambda s:s.over(w=.08,up=.4,fl=1,mv=1.0,hand='X')],
  h=lambda s:s.rise(w=.18,hand='X',hop=.5,mv=.8),sk=lambda s:s.dash(2.0,hand='X').rise(w=.05,hand='X',hop=.4).cut(-120,120,30,-30,hand='X',w=.05).rise(w=.05,hand='X',back=1))
W('dagger_ring','dagger',dict(R=(-90,10,.56),B=(-90,30),L=(90,10,.56),BL=(90,30),z=-.08,sp=4),k=.95,   # chakrams: los lanza y vuelven
  combo=[lambda s:s.throw(w=.08,hide=False,over=False),lambda s:s.throw(w=.08,hide=False,over=False,hand='L'),lambda s:s.whirl(1,4,mv=.5,hand='X'),lambda s:s.throw(w=.10,hide=True,over=False,hand='X').catch(.10)],
  h=lambda s:s.key(.14,'io',yw=-40).whirl(1,0,mv=.2,T=.24,hand='X').throw(w=.03,hide=True,hand='X').catch(),sk=lambda s:s.sky(.10,.02,hop=.4,both=False).whirl(2,0,mv=0,up=.2,hand='X').throw(w=.03,hide=True,hand='X').key(.12,'lin').catch())
