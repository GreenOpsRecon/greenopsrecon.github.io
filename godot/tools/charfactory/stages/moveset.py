"""Repertorio de combate por arma (datos). Canales y suavizados: ver motion.py. Tiempos en segundos; `hits` = instantes de impacto; `cancel` = desde aquí se puede encadenar.
Cada golpe de un combo empieza en la pose final del anterior: la cadena fluye sin volver a la guardia. Los ficheros moves_<arma>.py registran los clips de cada clase."""
import math
BASE={ # guardia de cada arma
 'sword':dict(z=-.09,A=(0,.20,0),C=(-.02,-.20,0),hy=-18,sy=-12,sp=8,R=(-38,-34,.46),B=(14,52),L=(38,-42,.36)),
 'dagger':dict(z=-.15,A=(0,.20,0),C=(-.03,-.20,0),hy=-12,sy=-8,sp=16,R=(-26,-30,.42),B=(28,34),L=(28,-16,.46),BL=(-34,30)),
 'scythe':dict(z=-.10,A=(0,.20,0),C=(-.04,-.24,0),hy=-24,sy=-18,sp=10,R=(-18,-38,.38),B=(-32,58),L=(30,-50,.4),g=-.42,gl=1),
 'spear':dict(z=-.13,A=(0,.24,0),C=(-.04,-.26,0),hy=-34,sy=-22,sp=8,R=(-62,-52,.40),B=(8,14),L=(20,-20,.4),g=.42,gl=1),
 'whip':dict(z=-.08,A=(0,.18,0),C=(-.02,-.20,0),hy=-16,sy=-12,sp=6,R=(-46,-36,.46),B=(-10,20),L=(40,-30,.38),wl=1.7),
 'pistol':dict(z=-.09,A=(-.02,.16,0),C=(-.05,-.18,0),hy=-10,sy=-4,sp=8,R=(-14,-26,.46),B=(4,22),L=(20,-24,.46),BL=(-4,22)),
}
REST=dict(px=0,py=0,yw=0,fl=0,rl=0,hp=0,hr=0,sr=0,hd=0,hn=0,look=1,tA=0,tC=0,air=0,hide=0)
def guard(c): return dict(REST,**BASE[c])
CLIPS={k:{} for k in BASE}
def clip(cls,name,keys,**kw): CLIPS[cls][name]=dict(keys=keys,**kw)
TUCK=dict(A=(0,.26,.50),C=(0,.20,.44),tA=40,tC=40); SPLIT=dict(A=(0,.42,.24),C=(0,-.34,.30),tA=40,tC=50)
def gait(cls,name,dur,step,lift,z,lean,arm,sw,carry,bob=.03):
    """ciclo de marcha/carrera: 8 claves; pies con apoyo que retrocede y vuelo que adelanta, cadera y torso en contrafase; `carry` = cómo se lleva el arma"""
    G=guard(cls); K=[]; n=8
    for i in range(n+1):
        ph=i/n; p=2*math.pi*ph
        def foot(o):
            q=(ph+o)%1.0
            if q<.5: return (0,step*(1-4*q),0.0)                       # apoyo: de delante a atrás
            u=(q-.5)*2; return (0,-step+2*step*(u*u*(3-2*u)),lift*math.sin(math.pi*u)*(1.25-.5*u))
        s=math.sin(p+math.pi/4); f1,f2=foot(0),foot(.5); d=dict(G,z=z+bob*abs(math.sin(p+.6)),hy=-sw*.5*math.cos(p),sy=sw*math.cos(p),sp=lean,sr=0,A=f1,C=f2,tA=max(0,22*(1 if f1[2]>.02 and f1[1]<0 else 0)),tC=max(0,22*(1 if f2[2]>.02 and f2[1]<0 else 0)))
        c=carry(math.cos(p),p); d.update(c); K.append((dur*ph,d,'c'))
    clip(cls,name,K,loop=True)
def common(cls,carryw,carryr,slow=1.0,flip='front'):
    """movimientos compartidos (reposo, marcha, carrera, salto con mortal, voltereta, mortal atrás, golpe recibido) con el porte de cada arma"""
    G=guard(cls); R,B,L=G['R'],G['B'],G['L']
    up=lambda v,d:(v[0],v[1]+d,v[2])
    clip(cls,'idle',[(0,G),(.8,dict(G,z=G['z']-.022,sp=G['sp']+2.5,R=up(R,-3),B=(B[0]-4,B[1]-5),L=up(L,-3),hd=2),'io'),(1.6,G,'io')],loop=True,fps=6)
    gait(cls,'walk',.72,.26,.13,-.07,7,1,9,carryw)
    gait(cls,'sprint',.50,.50,.34,-.13,24,1,16,carryr,bob=.06)
    clip(cls,'hurt',[(0,dict(G,sp=-6,sy=10,hn=-10)),(.06,dict(z=-.12,py=-.12,sp=-22,sy=26,hy=8,hn=-22,R=(-70,-10,.5),B=(-60,30),L=(70,-5,.5),A=(0,.24,.05),C=(-.04,-.34,0),gl=0),'snap'),(.30,dict(G),'io')])
    air=dict(TUCK,air=1)
    # salto: impulso, mortal adelante agrupado y apertura para caer (0,66 s en el aire)
    clip(cls,'jump',[(0,dict(G,z=-.20,sp=18,air=0)),(.07,dict(z=.02,sp=-6,air=1,A=(0,.05,.02),C=(0,-.10,.05),tA=50,tC=50,L=(60,40,.5),gl=0),'out'),
        (.20,dict(air,fl=70,sp=34,z=.10,hn=18,L=(30,-20,.4),gl=G.get('gl',0)),'c'),(.34,dict(air,fl=250,sp=40,z=.12),'c'),(.46,dict(fl=350,sp=12,A=(0,.22,.16),C=(0,-.18,.12),z=.04,hn=0,L=(80,20,.5),gl=0),'c'),(.66,dict(fl=360,sp=10,A=(0,.12,.05),C=(0,-.10,.04),z=0),'io')])
    clip(cls,'land',[(0,dict(G,z=-.10,sp=16)),(.06,dict(z=-.42,sp=34,A=(.02,.26,0),C=(-.06,-.24,0),hn=-8,L=(80,-10,.5),gl=0),'out'),(.28,G,'io')])
    # voltereta: zambullida, rodada sobre el hombro y salida corriendo
    clip(cls,'roll',[(0,dict(G,z=-.22,sp=24,fl=0)),(.05,dict(z=-.30,fl=50,sp=44,air=1,**dict(TUCK,A=(0,-.05,.20),C=(0,-.25,.22)),hn=30,L=(20,-10,.5),gl=0),'c'),
        (.14,dict(TUCK,z=-.52,fl=150,sp=56,hn=42,R=(-30,-40,.30),L=(25,-40,.30)),'c'),(.24,dict(TUCK,z=-.52,fl=265,sp=54),'c'),(.33,dict(z=-.40,fl=345,sp=30,hn=8,air=.4,A=(0,.24,.02),C=(-.02,-.22,.04)),'c'),(.42,dict(G,fl=360,z=-.20,sp=20),'out')])
    # mortal atrás: se impulsa, patea hacia arriba y cae en guardia
    clip(cls,'back',[(0,dict(G,z=-.26,sp=22)),(.06,dict(z=.10,sp=-20,air=1,A=(0,.20,.12),C=(0,.05,.05),tA=50,tC=50,L=(30,70,.5),hn=-20,gl=0),'out'),
        (.17,dict(z=.52,fl=-130,sp=-16,**dict(TUCK,A=(0,.12,.34),C=(0,.05,.30))),'c'),(.27,dict(z=.42,fl=-265,sp=10,**dict(TUCK)),'c'),(.36,dict(z=.0,fl=-350,sp=20,air=.5,A=(0,.24,.02),C=(-.02,-.22,.02),tA=0,tC=0,hn=0),'c'),(.46,dict(G,fl=-360,z=-.26,sp=22),'out')])
import moves_sword, moves_dagger, moves_scythe, moves_spear, moves_whip, moves_pistol
