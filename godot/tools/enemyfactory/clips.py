"""Animaciones por claves de los 3 enemigos. Clave = {hueso: (rx,ry,rz) grados relativos al padre | ('aim',hijo,(dx,dy,dz))}, 'move': (x,y,z) m del pelvis, 'kick': {hueso: m a lo largo del hueso}.
Ejes (modelo mira a -Y, derecha del personaje = -X): rx<0 balancea un miembro colgante hacia DELANTE, rx>0 hacia atrás; ry>0 abre un brazo/pierna hacia la derecha del personaje (-X);
rz>0 gira hacia la izquierda (+X). En el torso rx>0 inclina hacia delante. Codo: el antebrazo flexiona con rx<0; rodilla: la espinilla flexiona con rx>0."""
import math
def ss(t): return t*t*(3-2*t)
def sample(keys,u,mix,ease=None):
    """keys = [(t, clave), ...] ordenado; interpola con suavizado entre claves; ease = lista opcional ('in'|'out'|'lin') por tramo"""
    if u<=keys[0][0]: return mix(keys[0][1],keys[0][1],0)
    for i in range(len(keys)-1):
        t0,k0=keys[i]; t1,k1=keys[i+1]
        if u<=t1:
            f=(u-t0)/(t1-t0); e=(ease[i] if ease else 'sm')
            f=f*f if e=='in' else (1-(1-f)**2 if e=='out' else (f if e=='lin' else ss(f)))
            return mix(k0,k1,f)
    return mix(keys[-1][1],keys[-1][1],0)
def K(**kw): return kw
def fin(p):
    """pie compensado automáticamente (apoyado) si el clip no lo fija"""
    p=dict(p)
    for s in 'RL':
        if 'ft'+s not in p: p['ft'+s]=(-(p.get('th'+s,(0,))[0]+p.get('sh'+s,(0,))[0])*.9,0,0)
    return p
def merge(base,**kw):
    d=dict(base); d.update(kw); return d
def mk(base,pairs,n,loop,ease=None,**extra):
    """pairs = [(t, overrides...)]; cada clave = base + overrides"""
    return dict(n=n,loop=loop,keys=[(t,fin(merge(base,**o))) for t,o in pairs],ease=ease,**extra)
def cyc(base,fn,n,**extra):
    """ciclo de n fotogramas: fn(fase 0..1) -> overrides; claves exactas en cada fotograma, interpolación lineal"""
    return mk(base,[(i/n,fn(i/n)) for i in range(n+1)],n,True,['lin']*n,**extra)
def gait(amp,knee,arm,elbow,twist,bounce,sway=0,lean=0,**extra):
    def f(ph):
        out={}
        for s,o in (('R',0),('L',math.pi)):
            p=2*math.pi*ph+o; sn=math.sin(p)
            out['th'+s]=(-amp*sn+extra.get('th0',0),0,0); out['sh'+s]=(knee*max(0,math.cos(p))+extra.get('sh0',0),0,0)
            out['a'+s+'u']=((arm*sn if s=='R' else -arm*math.sin(2*math.pi*ph))+extra.get('au0',0),extra.get('aout',0)*(1 if s=='R' else -1),0)
            out['a'+s+'f']=(-elbow,0,0)
        p=2*math.pi*ph
        out['spine']=(lean+extra.get('sp0',0),0,-twist*math.sin(p)); out['chest']=(extra.get('ch0',0),0,-twist*.6*math.sin(p)); out['head']=(extra.get('hd0',0),0,twist*.9*math.sin(p))
        out['move']=(sway*math.sin(p),0,-bounce*(1-math.cos(2*p))/2+extra.get('mz',0))
        return out
    return f
def breathe(amp,sway=1.0,**x):
    def f(ph):
        p=2*math.pi*ph; s=math.sin(p); out={'spine':(x.get('sp',0)+amp*s,0,sway*math.sin(p+1)),'chest':(x.get('ch',0)+amp*1.4*s,0,0),'head':(x.get('hd',0)-amp*s,0,sway*2*math.sin(p+2)),
            'move':(0,0,x.get('mz',0)-amp*.004*(s+1))}
        for side,sg in (('R',1),('L',-1)): out['a'+side+'u']=(x.get('au',0)+amp*.8*math.sin(p+.5),x.get('aout',0)*sg+amp*.5*s,0)
        return out
    return f
def death(base,fall=-88,drop=-.72,back=.35,twist=18):
    return [(0,{}),(.22,dict(spine=(-10,0,6),head=(-20,0,0),move=(0,.12,-.05))),(.5,dict(hips=(fall*.55,0,twist*.5),move=(0,.2,drop*.5),thR=(-50,0,0),shR=(90,0,0),thL=(-20,0,0),shL=(70,0,0),aRu=(20,40,0),aLu=(20,-40,0))),
            (.8,dict(hips=(fall,0,twist),move=(0,back,drop),thR=(-35,10,0),shR=(30,0,0),thL=(-10,-20,0),shL=(20,0,0),aRu=(30,60,0),aLu=(30,-60,0),head=(-10,0,0))),(1,dict(hips=(fall,0,twist),move=(0,back,drop),thR=(-30,10,0),shR=(20,0,0),thL=(-8,-20,0),shL=(15,0,0),aRu=(35,70,0),aLu=(35,-70,0),head=(-5,0,0)))]
def hurt(sp=-16,mv=.14,bk=0):
    return [(0,{}),(.3,dict(spine=(sp,0,10),chest=(sp*.6,0,-6),head=(-22,0,-8),move=(0,mv,-.05),aRu=(18,24,0),aLu=(18,-24,0))),(.65,dict(spine=(sp*.5,0,4),head=(-10,0,-3),move=(0,mv*.5,-.02))),(1,{})]
CLIPS={'mech':{},'alien':{},'golem':{}}

# ------------------------------------------------------------------ ALIEN (acechador, encorvado, brazo-cuchilla derecho)
AB=dict(spine=(14,0,0),chest=(10,0,0),neck=(-8,0,0),head=(-14,0,0),thR=(-14,0,0),shR=(22,0,0),thL=(-12,0,0),shL=(20,0,0),aRu=(-14,6,0),aRf=(-25,0,0),aLu=(-14,-6,0),aLf=(-30,0,0),move=(0,0,-.1))
A=CLIPS['alien']
A['idle']=cyc(AB,breathe(2.2,1.5,sp=14,ch=10,hd=-14,mz=-.1,au=-14,aout=6),8,fps=7)
A['walk']=cyc(AB,gait(30,38,26,25,10,.05,sway=.02,lean=14,th0=-12,sh0=14,au0=-14,aout=6,ch0=10,hd0=-14,mz=-.1),8,fps=12)
A['run']=cyc(AB,gait(46,70,46,55,16,.09,lean=28,th0=-14,sh0=20,au0=-35,aout=4,ch0=10,hd0=-20,mz=-.16),8,fps=15)
A['alert']=mk(AB,[(0,{}),(.25,dict(spine=(32,0,0),head=(-30,0,0),move=(0,.1,-.28),aRu=(25,20,0),aLu=(25,-20,0),thR=(-45,0,0),shR=(80,0,0),thL=(-40,0,0),shL=(75,0,0))),
  (.55,dict(spine=(-20,0,0),chest=(-8,0,0),head=(-48,0,0),move=(0,.12,.0),aRu=(-35,75,0),aLu=(-35,-75,0),aRf=(-15,0,0),aLf=(-15,0,0))),(.75,dict(spine=(-18,0,2),head=(-50,0,3),move=(0,.12,0),aRu=(-30,80,0),aLu=(-30,-80,0))),(1,{})],12,False,['out','sm','sm','sm'],fps=12)
A['claw']=mk(AB,[(0,{}),(.3,dict(spine=(-8,0,-30),chest=(0,0,-10),head=(-6,0,12),move=(0,.12,-.14),aRu=(-155,28,0),aRf=(-35,0,0),aLu=(-30,-20,0),thR=(-26,0,0),shR=(40,0,0))),
  (.5,dict(spine=(34,0,36),chest=(8,0,12),head=(-14,0,-18),move=(0,-.45,-.16),aRu=(-58,-34,0),aRf=(-8,0,0),aLu=(10,-30,0),thR=(-45,0,0),shR=(34,0,0),thL=(22,0,0),shL=(30,0,0))),
  (.64,dict(spine=(30,0,32),chest=(6,0,10),move=(0,-.5,-.17),aRu=(-40,-40,0),aRf=(-6,0,0),thR=(-42,0,0),shR=(32,0,0),thL=(20,0,0),shL=(28,0,0))),(1,{})],14,False,['sm','in','out','sm'],fps=15,hit=.5)
A['claw2']=mk(AB,[(0,{}),(.3,dict(spine=(10,0,34),chest=(4,0,12),head=(-8,0,-14),move=(0,.1,-.14),aLu=(-84,0,78),aLf=(-18,0,0),aRu=(-30,30,0),thL=(-28,0,0),shL=(40,0,0))),
  (.5,dict(spine=(26,0,-38),chest=(6,0,-14),head=(-12,0,18),move=(0,-.4,-.14),aLu=(-84,0,-62),aLf=(-10,0,0),aRu=(10,30,0),thL=(-42,0,0),shL=(34,0,0),thR=(20,0,0),shR=(30,0,0))),
  (.66,dict(spine=(22,0,-34),move=(0,-.44,-.15),aLu=(-84,0,-70),thL=(-40,0,0),shL=(32,0,0),thR=(18,0,0),shR=(28,0,0))),(1,{})],12,False,['sm','in','out','sm'],fps=15,hit=.5)
A['pounce']=mk(AB,[(0,{}),(.26,dict(spine=(38,0,0),chest=(12,0,0),head=(-28,0,0),move=(0,.1,-.34),thR=(-70,0,0),shR=(105,0,0),thL=(-66,0,0),shL=(102,0,0),aRu=(30,24,0),aLu=(30,-24,0))),
  (.42,dict(spine=(32,0,0),head=(-20,0,0),move=(0,-.2,.0),thR=(28,0,0),shR=(26,0,0),thL=(22,0,0),shL=(22,0,0),aRu=(-130,22,0),aLu=(-130,-22,0),aRf=(-8,0,0),aLf=(-8,0,0))),
  (.62,dict(spine=(42,0,0),head=(-22,0,0),move=(0,-.35,.05),thR=(10,0,0),shR=(50,0,0),thL=(4,0,0),shL=(46,0,0),aRu=(-120,18,0),aLu=(-120,-18,0))),
  (.76,dict(spine=(36,0,0),head=(-24,0,0),move=(0,-.4,-.3),thR=(-55,0,0),shR=(90,0,0),thL=(-50,0,0),shL=(85,0,0),aRu=(-95,26,0),aLu=(-95,-26,0))),(1,{})],16,False,['out','sm','sm','out','sm'],fps=15,hit=.72)
A['hit']=mk(AB,hurt(-18,.16),5,False,fps=12)
A['death']=mk(AB,death(AB,-84,-.66),12,False,['sm','sm','out','sm'],fps=10)

# ------------------------------------------------------------------ MECH (centinela: dispara con el brazo derecho, puñetazo)
MB=dict(thR=(-4,0,0),shR=(8,0,0),thL=(-4,0,0),shL=(8,0,0),aRu=(-4,6,0),aRf=(-14,0,0),aLu=(-4,-6,0),aLf=(-14,0,0),spine=(2,0,0))
M=CLIPS['mech']
M['idle']=cyc(MB,breathe(1.4,.8,sp=2,au=-4,aout=6),8,fps=7)
M['walk']=cyc(MB,gait(26,32,22,18,7,.03,sway=.015,lean=4,th0=-4,sh0=6,au0=-4,aout=5),8,fps=12)
M['run']=cyc(MB,gait(42,62,42,70,12,.08,lean=14,th0=-6,sh0=10,au0=-10,aout=3,ch0=4),8,fps=15)
M['alert']=mk(MB,[(0,{}),(.3,dict(head=(-10,22,0),chest=(0,0,16),spine=(0,0,10),aRu=(-70,10,0),aRf=(-50,0,0))),(.6,dict(head=(-6,-20,0),chest=(0,0,-16),spine=(0,0,-10),aRu=(-80,10,0),aRf=(-60,0,0),aLu=(-30,-20,0))),(1,{})],12,False,fps=12)
def _shot(dz,kick):
    return dict(aRu=('aim','aRf',(0,-1,dz)),aRf=(-4,0,0),aLu=(-62,-14,0),aLf=(-66,0,0),spine=(4-kick*5,0,-8),chest=(-kick*4,0,-6),head=(-kick*5,0,8),thR=(6,0,0),shR=(10,0,0),thL=(-14,0,0),shL=(14,0,0),move=(0,kick*.05,-.04),kick={'aRf':-kick*.06})
M['shoot']=mk(MB,[(0,{}),(.2,_shot(.12,0)),(.3,_shot(.04,0)),(.36,_shot(.3,1)),(.43,_shot(.06,0)),(.5,_shot(.3,1)),(.57,_shot(.06,0)),(.64,_shot(.3,1)),(.74,_shot(.04,0)),(.88,dict(aRu=(-30,8,0),aRf=(-30,0,0))),(1,{})],16,False,['out','sm','in','out','in','out','in','out','sm','sm'],fps=14,hit=.36,fire=[.36,.5,.64])
M['punch']=mk(MB,[(0,{}),(.3,dict(spine=(6,0,-34),chest=(0,0,-10),head=(0,0,22),aRu=(38,24,0),aRf=(-105,0,0),aLu=(-50,-6,0),aLf=(-95,0,0),thR=(14,0,0),shR=(14,0,0),thL=(-20,0,0),shL=(22,0,0),move=(0,.12,-.08))),
  (.5,dict(spine=(14,0,38),chest=(0,0,12),head=(0,0,-22),aRu=('aim','aRf',(0,-1,.05)),aRf=(-4,0,0),aLu=(10,-34,0),aLf=(-60,0,0),thL=(-34,0,0),shL=(32,0,0),thR=(14,0,0),shR=(10,0,0),move=(0,-.42,-.08))),
  (.64,dict(spine=(12,0,34),aRu=('aim','aRf',(0,-1,.0)),aRf=(-2,0,0),thL=(-32,0,0),shL=(30,0,0),move=(0,-.46,-.08))),(1,{})],14,False,['sm','in','out','sm'],fps=15,hit=.5)
M['hit']=mk(MB,hurt(-14,.12),5,False,fps=12)
M['death']=mk(MB,death(MB,-86,-.68),12,False,['sm','sm','out','sm'],fps=10)

# ------------------------------------------------------------------ GOLEM (4 brazos: garra izquierda, cañón derecho, 2 brazos menores)
GB=dict(spine=(6,0,0),chest=(2,0,0),head=(-6,0,0),thR=(-6,0,0),shR=(10,0,0),thL=(-6,0,0),shL=(10,0,0),aRu=(-6,8,0),aLu=(-8,6,0),aLf=(-12,0,0),sRu=(-10,10,0),sRf=(-30,0,0),sLu=(-10,-10,0),sLf=(-30,0,0),move=(0,0,-.03))
G=CLIPS['golem']
def _gidle(ph):
    o=breathe(1.6,.8,sp=6,ch=2,hd=-6,mz=-.03,au=-7,aout=7)(ph); p=2*math.pi*ph
    o['sRu']=(-10+6*math.sin(p+1),10,0); o['sLu']=(-10+6*math.sin(p+2),-10,0); o['sRf']=(-30+10*math.sin(p),0,0); o['sLf']=(-30+10*math.sin(p+1),0,0); return o
G['idle']=cyc(GB,_gidle,8,fps=6)
def _gwalk(ph):
    o=gait(20,24,14,10,6,.05,sway=.05,lean=6,th0=-6,sh0=10,au0=-8,aout=6,ch0=2,hd0=-6,mz=-.03)(ph); p=2*math.pi*ph
    o['aRu']=(-6+4*math.sin(p),8,0); o['sRu']=(-10+16*math.sin(p),10,0); o['sLu']=(-10-16*math.sin(p),-10,0); o['sRf']=(-30,0,0); o['sLf']=(-30,0,0); return o
G['walk']=cyc(GB,_gwalk,8,fps=9)
G['alert']=mk(GB,[(0,{}),(.3,dict(spine=(16,0,0),head=(-18,0,0),move=(0,.05,-.12),aLu=(10,10,0),sRu=(20,20,0),sLu=(20,-20,0))),
  (.6,dict(spine=(-14,0,0),chest=(-8,0,0),head=(-42,0,0),aLu=(-30,-56,0),aLf=(-20,0,0),aRu=('aim','aRf',(-.2,-1,.6)),sRu=(-30,66,0),sLu=(-30,-66,0),move=(0,.1,0))),
  (.8,dict(spine=(-12,0,2),head=(-44,0,3),aLu=(-30,-60,0),aRu=('aim','aRf',(-.2,-1,.65)),sRu=(-30,70,0),sLu=(-30,-70,0),move=(0,.1,0))),(1,{})],14,False,['out','sm','sm','sm'],fps=12)
G['swipe']=mk(GB,[(0,{}),(.32,dict(spine=(2,0,38),chest=(0,0,12),head=(-4,0,-16),aLu=(-86,0,86),aLf=(-14,0,0),sLu=(-40,-14,0),sRu=(-40,14,0),thL=(-20,0,0),shL=(24,0,0),move=(0,.12,-.1))),
  (.52,dict(spine=(14,0,-42),chest=(0,0,-14),head=(-6,0,20),aLu=(-86,0,-70),aLf=(-6,0,0),sLu=(-80,-10,0),sRu=(-80,10,0),sLf=(-10,0,0),sRf=(-10,0,0),thL=(-38,0,0),shL=(30,0,0),thR=(16,0,0),shR=(22,0,0),move=(0,-.38,-.1))),
  (.68,dict(spine=(12,0,-38),aLu=(-86,0,-78),sLu=(-70,-8,0),sRu=(-70,8,0),thL=(-36,0,0),shL=(28,0,0),move=(0,-.42,-.1))),(1,{})],16,False,['sm','in','out','sm'],fps=14,hit=.52)
G['smash']=mk(GB,[(0,{}),(.38,dict(spine=(-16,0,0),chest=(-8,0,0),head=(-14,0,0),aLu=(-165,-12,0),aLf=(-26,0,0),aRu=(-140,10,0),sRu=(-150,10,0),sLu=(-150,-10,0),thR=(8,0,0),shR=(14,0,0),thL=(8,0,0),shL=(14,0,0),move=(0,.15,.06))),
  (.58,dict(spine=(40,0,0),chest=(14,0,0),head=(14,0,0),aLu=(-34,-6,0),aLf=(-8,0,0),aRu=(-30,8,0),sRu=(-50,10,0),sLu=(-50,-10,0),thR=(-30,0,0),shR=(30,0,0),thL=(-30,0,0),shL=(30,0,0),move=(0,-.34,-.18))),
  (.76,dict(spine=(36,0,0),chest=(12,0,0),aLu=(-30,-6,0),aRu=(-28,8,0),sRu=(-46,10,0),sLu=(-46,-10,0),thR=(-28,0,0),shR=(28,0,0),thL=(-28,0,0),shL=(28,0,0),move=(0,-.34,-.2))),(1,{})],18,False,['sm','in','out','sm'],fps=14,hit=.58)
def _gaim(dz,kick,sp=0,tw=0):
    return dict(aRu=('aim','aRf',(0,-1,dz)),spine=(6-kick*8+sp,0,tw),chest=(-kick*6,0,0),head=(-6-kick*6,0,-tw*.5),aLu=(-40,-24,0),aLf=(-40,0,0),sRu=(-60,16,0),sLu=(-60,-16,0),thR=(0,0,0),thL=(-10,0,0),shL=(14,0,0),move=(0,kick*.1,-.03),kick={'aRf':-kick*.12})
G['cannon']=mk(GB,[(0,{}),(.25,_gaim(.2,0)),(.42,_gaim(.04,0,tw=-4)),(.5,_gaim(.04,1.0,tw=-4)),(.58,_gaim(.12,.35)),(.8,_gaim(.12,.05)),(1,{})],18,False,['out','sm','in','out','sm','sm'],fps=14,hit=.5,fire=[.5])
G['combo']=mk(GB,[(0,{}),(.12,dict(spine=(2,0,36),chest=(0,0,10),aLu=(-86,0,84),aLf=(-12,0,0),aRu=('aim','aRf',(0,-1,.25)),sLu=(-40,-14,0),sRu=(-40,14,0),move=(0,.1,-.08))),
  (.28,dict(spine=(12,0,-42),chest=(0,0,-12),aLu=(-86,0,-72),aLf=(-6,0,0),aRu=('aim','aRf',(0,-1,.2)),sLu=(-76,-10,0),sRu=(-76,10,0),thL=(-36,0,0),shL=(28,0,0),move=(0,-.36,-.1))),
  (.42,dict(spine=(8,0,-30),aLu=(-86,0,-76),aRu=('aim','aRf',(0,-1,.1)),move=(0,-.38,-.1))),
  (.58,_gaim(.04,0,tw=6)),(.7,_gaim(.04,1.0,tw=6)),(.78,_gaim(.12,.3)),(.92,_gaim(.1,.0)),(1,{})],22,False,['out','in','out','sm','sm','in','out','sm'],fps=15,hit=.28,fire=[.7])
G['hit']=mk(GB,hurt(-10,.1),5,False,fps=11)
G['death']=mk(GB,death(GB,-82,-.72,.3,12),14,False,['sm','sm','out','sm'],fps=9)

# ------------------------------------------------------------------ DERRIBO (los tres): air = sale despedido hacia atrás, flip = además da una vuelta completa, land = choca con el suelo y queda tendido, rise = se levanta.
# La altura y el desplazamiento los pone el juego; el último fotograma de air/flip, el primero de land, el último de land y el primero de rise encajan entre sí.
def arms(rx,out,el=-15,**k):
    """los dos brazos (y los menores del gólem) con el mismo gesto"""
    return dict(aRu=(rx,out,0),aLu=(rx,-out,0),aRf=(el,0,0),aLf=(el,0,0),sRu=(rx*.8,out,0),sLu=(rx*.8,-out,0),sRf=(el*2,0,0),sLf=(el*2,0,0),**k)
def legs(tr,sr,tl,sl,sp=8): return dict(thR=(tr,sp,0),shR=(sr,0,0),thL=(tl,-sp,0),shL=(sl,0,0))
def knock(drop,tw=10,lying=-86):
    fly=lambda h,z,ar,o,l: dict(hips=(h,0,tw*min(1,abs(h)/86)),move=(0,.1,z),spine=(-16,0,6),chest=(-8,0,0),head=(-24,0,0),**arms(ar,o),**l)
    hit0=dict(hips=(lying,0,tw),move=(0,.3,drop),spine=(24,0,0),chest=(8,0,0),head=(26,0,0),**arms(-75,30,-30),**legs(-62,46,-48,52))
    slam=dict(hips=(lying,0,tw),move=(0,.32,drop),spine=(-6,0,0),chest=(0,0,0),head=(-14,0,0),**arms(24,74,-8),**legs(-6,8,4,6,14))
    rest=dict(hips=(lying,0,tw),move=(0,.35,drop),spine=(0,0,0),chest=(0,0,0),head=(-5,0,14),**arms(34,66,-22),**legs(-34,52,-8,16,12))
    A0=dict(hips=(-14,0,2),move=(0,.1,0),spine=(-26,0,8),chest=(-10,0,0),head=(-34,0,0),**arms(-52,34),**legs(-34,26,-16,34))
    air=[(0,A0),(.32,fly(-44,-.06,-98,26,legs(-58,22,-38,36))),(.68,fly(-72,drop*.35,-88,40,legs(-44,40,-24,48))),(1,hit0)]
    tuck=lambda h,z: dict(hips=(h,0,0),move=(0,.05,z),spine=(26,0,0),chest=(10,0,0),head=(18,0,0),**arms(-58,24,-60),**legs(-92,104,-78,96,4))
    flip=[(0,A0),(.16,fly(-60,0,-100,30,legs(-50,30,-30,40))),(.32,tuck(-140,.0)),(.48,tuck(-220,.0)),(.62,tuck(-300,-.05)),(.78,fly(-372,-.1,-60,56,legs(-30,30,-14,36))),(1,merge(hit0,hips=(lying-360,0,tw)))]
    land=[(0,hit0),(.3,slam),(.55,merge(slam,spine=(10,0,0),head=(8,0,0),**legs(-26,30,-14,26,10))),(1,rest)]
    rise=[(0,rest),(.16,merge(rest,head=(24,0,0),spine=(14,0,0))),(.36,dict(hips=(-42,0,8),move=(0,.26,drop*.92),spine=(38,0,0),chest=(10,0,0),head=(6,0,-10),**arms(42,28,-6),**legs(-86,112,-62,96))),
          (.58,dict(hips=(14,0,0),move=(0,.08,-.44),spine=(36,0,6),chest=(8,0,0),head=(4,0,16),**arms(-34,14,-10),**legs(-112,122,-84,116))),
          (.78,dict(hips=(6,0,0),move=(0,.02,-.2),spine=(26,0,-4),chest=(6,0,0),head=(8,0,-18),**arms(-20,16,-24),**legs(-58,72,-46,62))),(1,{})]
    return air,flip,land,rise
for e,b,drop,tw,k in (('alien',AB,-.66,12,1.0),('mech',MB,-.68,-10,1.0),('golem',GB,-.72,8,.8)):
    ai,fl,la,ri=knock(drop,tw)
    CLIPS[e].update(air=mk(b,ai,9,False,['out','sm','in'],fps=15),flip=mk(b,fl,14,False,['lin']*6,fps=18),land=mk(b,la,8,False,['out','sm','sm'],fps=15*k),rise=mk(b,ri,14,False,['sm','out','sm','sm','sm'],fps=15*k))

