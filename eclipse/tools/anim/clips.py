# Datos de los clips: ver engine.py para el significado de los campos. t = fracción del golpe (el impacto cae en 'hit' de classes.js).
def K(t,e='io',**p): return (t,p,e)
# ---------- GUADAÑA: arma pesada a dos manos, arcos amplios con giro de cadera y paso adelante ----------
SC_READY=dict(hy=-12,hr=0,sy=-8,sp=6,sr=0,d=.07,px=0,py=0,R=(.18,.30,.16),bl=(.3,.5,.8),L=.5,fL=(.06,.30,0),fR=(-.06,-.22,0),hd=0,tf=1)
def reap(sd,hit):   # sd=+1: de derecha a izquierda · sd=-1: revés
    return [K(0,**SC_READY),
     K(hit*.78,'out',hy=-38*sd,sy=-75*sd,sp=8,sr=4*sd,d=.16,px=-.04*sd,R=(.3*sd+.05,.22,.26),bl=(.55*sd,-.1,.8),L=.5,fL=(.10,.40,0),fR=(-.12,-.30,0),hd=40*sd),
     K(hit,'in',hy=22*sd,sy=48*sd,sp=16,sr=-3*sd,d=.2,py=.1,R=(-.05*sd,.46,.2),bl=(-.9*sd,.45,.15),L=.5,fL=(.1,.48,0),fR=(-.1,-.2,0),hd=-20*sd),
     K(hit+(1-hit)*.3,'out',hy=45*sd,sy=88*sd,sp=12,sr=-6*sd,d=.18,py=.12,R=(-.25*sd,.38,.24),bl=(-.8*sd,-.25,.35),fL=(.1,.5,0),fR=(-.06,-.16,0),hd=-35*sd),
     K(1,'io',**{**SC_READY})]
def cleave(hit):
    return [K(0,**SC_READY),
     K(hit*.8,'out',hy=-6,sy=-10,sp=-18,d=.04,py=-.06,R=(.14,.08,.9),bl=(.05,-.45,.9),L=.4,fL=(.06,.34,0),fR=(-.08,-.3,0),hp=-10),
     K(hit,'in',hy=4,sy=6,sp=34,d=.26,py=.1,R=(.14,.5,.12),bl=(.0,.9,-.45),L=.4,fL=(.06,.52,0),fR=(-.08,-.22,0),hp=10),
     K(hit+(1-hit)*.3,'out',sp=44,d=.3,py=.12,R=(.15,.44,-.02),bl=(0,.55,-.8),L=.4,hp=14),
     K(1,'io',**{**SC_READY})]
def rise(hit):
    return [K(0,**SC_READY),
     K(hit*.78,'out',hy=-30,sy=-50,sp=14,sr=-10,d=.22,px=-.03,R=(.3,.2,.06),bl=(.5,.4,-.55),L=.5,fL=(.08,.42,0),fR=(-.12,-.28,0)),
     K(hit,'in',hy=14,sy=30,sp=-6,sr=6,d=.18,py=.1,R=(-.08,.42,.62),bl=(-.4,.35,.85),L=.5,fL=(.1,.5,0),fR=(-.1,-.18,0),hp=-8),
     K(hit+(1-hit)*.3,'out',hy=24,sy=45,sp=-12,sr=8,d=.14,R=(-.2,.22,.82),bl=(-.35,-.2,1),hp=-12),
     K(1,'io',**{**SC_READY})]
def spin(hit):
    return [K(0,**SC_READY),
     K(hit*.45,'out',hy=-40,sy=-100,sp=10,d=.22,px=-.04,R=(.34,.1,.26),bl=(.7,-.4,.5),L=.5,fL=(.12,.3,0),fR=(-.14,-.25,0),hd=45),
     K(hit,'lin',hy=-10,sy=60,sp=14,d=.24,R=(.4,.3,.2),bl=(.9,.2,.2),L=.5,fL=(.12,.36,0),fR=(-.14,-.22,0)),
     K(hit+(1-hit)*.55,'out',hy=30,sy=340,sp=10,d=.2,R=(.38,.3,.22),bl=(.9,.25,.25),fL=(.1,.32,0),fR=(-.1,-.2,0),hd=-30),
     K(1,'io',**{**SC_READY,'sy':360})]
# ---------- ESPADA: una mano, rápida; mano libre en guardia, cortes diagonales y zancadas ----------
SW_READY=dict(hy=-14,hr=0,sy=-10,sp=5,sr=0,d=.08,px=0,py=0,R=(.2,.32,.3),bl=(.1,.8,.55),L=(-.2,.22,.18),fL=(.04,.30,0),fR=(-.06,-.25,0),hd=0,hp=0,tf=1)
def cutd(sd,hit,big=1):   # corte diagonal de arriba a abajo (sd=+1 desde la derecha, -1 desde la izquierda)
    return [K(0,**SW_READY),
     K(hit*.8,'out',hy=-22*sd,sy=-38*sd*big,sp=-4,d=.12,R=(.32*sd+.05,.08,.66),bl=(.4*sd,-.2,.9),L=(-.25,.1,.3),fL=(.06,.36,0),fR=(-.1,-.28,0),hd=15*sd),
     K(hit,'in',hy=16*sd,sy=34*sd*big,sp=16,d=.2,py=.1,R=(-.02*sd,.45,.3),bl=(-.4*sd,.8,-.4),L=(-.3,.1,.1),fL=(.06,.46,0),fR=(-.08,-.2,0),hd=-12*sd),
     K(hit+(1-hit)*.3,'out',hy=28*sd,sy=52*sd*big,sp=14,d=.18,py=.12,R=(-.22*sd,.36,.12),bl=(-.65*sd,.4,-.6),L=(-.2,.05,.08),fL=(.06,.5,0),fR=(-.06,-.16,0)),
     K(1,'io',**SW_READY)]
def slunge(hit,reach=1):
    return [K(0,**SW_READY),
     K(hit*.75,'out',hy=-30,sy=-38,sp=-6,d=.16,py=-.08,R=(.25,-.02,.3),bl=(.05,.95,.3),L=(-.3,.15,.25),fL=(.04,.34,0),fR=(-.1,-.36,0)),
     K(hit,'in',hy=10,sy=6,sp=22,d=.32,py=.38*reach,R=(.2,.56,.36),bl=(0,.98,.12),L=(-.3,.05,.2),fL=(.04,.78,0),fR=(-.1,-.3,0)),
     K(hit+(1-hit)*.3,'out',sy=8,sp=24,d=.34,py=.4*reach,R=(.2,.55,.34),bl=(0,.98,.1)),
     K(1,'io',**SW_READY)]
def srise(hit):
    return [K(0,**SW_READY),
     K(hit*.8,'out',hy=24,sy=36,sp=12,d=.22,R=(-.1,.3,.05),bl=(-.4,.5,-.5),L=(-.25,.2,.2),fL=(.1,.4,0),fR=(-.12,-.3,0)),
     K(hit,'in',hy=-14,sy=-26,sp=-4,d=.2,py=.12,R=(.2,.4,.55),bl=(.4,.4,.8),L=(-.3,.15,.3),fL=(.1,.5,0),fR=(-.1,-.2,0),hp=-6),
     K(hit+(1-hit)*.3,'out',hy=-24,sy=-40,sp=-8,d=.14,R=(.33,.2,.78),bl=(.45,-.1,.95)),
     K(1,'io',**SW_READY)]
def sspin(hit):
    return [K(0,**SW_READY),
     K(hit*.4,'out',hy=-40,sy=-100,sp=10,d=.24,R=(.34,.1,.26),bl=(.7,-.4,.4),L=(-.3,.2,.2),fL=(.12,.3,0),fR=(-.14,-.25,0),hd=40),
     K(hit,'lin',hy=-6,sy=70,sp=12,d=.26,R=(.4,.3,.22),bl=(.9,.2,.2),fL=(.12,.36,0),fR=(-.14,-.22,0)),
     K(hit+(1-hit)*.55,'out',hy=28,sy=345,sp=10,d=.2,R=(.38,.3,.24),bl=(.9,.25,.25),fL=(.1,.32,0),fR=(-.1,-.2,0),hd=-30),
     K(1,'io',**{**SW_READY,'sy':360})]
def tajo_cruzado():   # habilidad: dos cortes en X seguidos con paso adelante
    return [K(0,**SW_READY),
     K(.12,'out',hy=-24,sy=-40,sp=-4,d=.12,R=(.36,.08,.68),bl=(.4,-.2,.9),L=(-.25,.1,.3),fL=(.06,.36,0),fR=(-.1,-.28,0)),
     K(.3,'in',hy=18,sy=34,sp=18,d=.24,py=.22,R=(-.02,.46,.3),bl=(-.4,.8,-.4),fL=(.06,.6,0),fR=(-.08,-.22,0)),
     K(.5,'out',hy=24,sy=48,sp=6,d=.18,py=.2,R=(-.28,.2,.66),bl=(-.45,-.1,.9),fL=(.06,.6,0)),
     K(.68,'in',hy=-18,sy=-36,sp=20,d=.26,py=.3,R=(.3,.46,.28),bl=(.45,.8,-.35),fL=(.06,.64,0)),
     K(.85,'out',hy=-30,sy=-52,sp=12,d=.2,py=.3,R=(.4,.3,.12),bl=(.7,.4,-.5)),
     K(1,'io',**SW_READY)]
def danza():   # habilidad: tres tajos encadenados con zancada baja
    def cut(t,sd,y): return [K(t-.14,'out',hy=-30*sd,sy=-50*sd,sp=8,d=.28,py=.1*y,R=(.3*sd+.05,.12,.4),bl=(.7*sd,-.1,.5),fL=(.08,.36,0),fR=(-.12,-.3,0)),
                              K(t,'in',hy=26*sd,sy=60*sd,sp=18,d=.32,py=.22*y,R=(-.1*sd,.5,.22),bl=(-.9*sd,.4,-.1),fL=(.08,.6,0),fR=(-.1,-.24,0))]
    return [K(0,**SW_READY)]+cut(.25,1,1)+cut(.52,-1,2)+cut(.78,1,3)+[K(1,'io',**SW_READY)]
# ---------- LANZA: dos manos, mano trasera junto a la cadera, estocadas largas y barridos bajos ----------
SP_READY=dict(hy=-16,hr=0,sy=-14,sp=4,sr=0,d=.1,px=0,py=0,R=(.2,.0,.24),bl=(.05,.95,.28),L=-.5,fL=(.06,.32,0),fR=(-.08,-.26,0),hd=0,hp=0,tf=1)
def sstab(sd,hit):
    return [K(0,**SP_READY),
     K(hit*.7,'out',hy=-28*sd,sy=-34*sd,sp=-3,d=.14,py=-.08,R=(.2,-.12,.26),bl=(.05*sd,.95,.2),L=-.5,fL=(.06,.34,0),fR=(-.1,-.38,0)),
     K(hit,'in',hy=14*sd,sy=18*sd,sp=14,d=.24,py=.28,R=(.2,.5,.3),bl=(0,1,.08),L=-.5,fL=(.06,.62,0),fR=(-.1,-.3,0)),
     K(hit+(1-hit)*.3,'out',sy=10*sd,sp=16,d=.26,py=.3,R=(.2,.48,.3),bl=(0,1,.08)),
     K(1,'io',**SP_READY)]
def ssweep(hit):
    return [K(0,**SP_READY),
     K(hit*.75,'out',hy=-34,sy=-80,sp=12,d=.3,px=-.05,R=(.4,.14,.14),bl=(.85,.5,-.05),L=-.5,fL=(.12,.4,0),fR=(-.14,-.34,0),hd=40),
     K(hit,'in',hy=14,sy=40,sp=16,d=.32,py=.1,R=(-.08,.44,.1),bl=(-.9,.45,-.1),L=-.5,fL=(.12,.5,0),fR=(-.12,-.24,0),hd=-20),
     K(hit+(1-hit)*.3,'out',hy=26,sy=82,sp=12,d=.3,py=.12,R=(-.3,.3,.14),bl=(-.85,-.3,0),hd=-35),
     K(1,'io',**SP_READY)]
def sfinal(hit,reach=1,slow=1):
    return [K(0,**SP_READY),
     K(hit*.72,'out',hy=-40,sy=-56,sp=-12,d=.24,py=-.12,R=(.3,-.14,.3),bl=(.15,.9,.32),L=-.5,fL=(.06,.36,0),fR=(-.12,-.46,0)),
     K(hit,'in',hy=14,sy=10,sp=28,d=.44,py=.55*reach,R=(.2,.5,.36),bl=(0,1,.14),L=-.5,fL=(.06,.98,0),fR=(-.1,-.34,0)),
     K(hit+(1-hit)*.35,'out',sp=30,d=.46,py=.58*reach,R=(.2,.5,.34),bl=(0,1,.1)),
     K(1,'io',**SP_READY)]
CLIPS=[dict(name='c_melee_0',dur=.44,keys=reap(1,.42)),dict(name='c_melee_1',dur=.44,keys=reap(-1,.42)),dict(name='c_melee_2',dur=.56,keys=cleave(.5)),
       dict(name='c_melee_3',dur=.5,keys=rise(.44)),dict(name='c_melee_4',dur=.8,keys=spin(.5)),
       dict(name='c_sword_0',dur=.21,keys=cutd(1,.4)),dict(name='c_sword_1',dur=.21,keys=cutd(-1,.4)),dict(name='c_sword_2',dur=.26,keys=slunge(.42)),dict(name='c_sword_3',dur=.26,keys=srise(.4)),
       dict(name='c_sword_4',dur=.21,keys=cutd(1,.4,.8)),dict(name='c_sword_5',dur=.52,keys=sspin(.46)),
       dict(name='c_spear_0',dur=.3,keys=sstab(1,.45)),dict(name='c_spear_1',dur=.3,keys=sstab(-1,.45)),dict(name='c_spear_2',dur=.46,keys=ssweep(.46)),dict(name='c_spear_3',dur=.58,keys=sfinal(.5)),
       dict(name='s_melee0',dur=.55,keys=reap(1,.45)),dict(name='s_melee1',dur=.8,keys=spin(.35)),dict(name='s_sword0',dur=.5,keys=tajo_cruzado()),dict(name='s_sword1',dur=.95,keys=danza()),dict(name='s_spear1',dur=.6,keys=sfinal(.3,1.25))]
