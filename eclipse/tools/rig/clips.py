# Paquete de animaciones originales de PROJECT ECLIPSE (procedural → keyframes en Blender). 30 fps.
# Marco: X+ = izquierda del personaje, -Y = delante, Z arriba. Grados.
import math
from anim_lib import limb, fing, SG
S=math.sin; C=math.cos; D2R=math.pi/180
ZERO=(0,0,0)
def sm(t): return t*t*(3-2*t)
EASE={'lin':lambda t:t,'sm':sm,'in':lambda t:t*t*t,'out':lambda t:1-(1-t)**3,'snap':lambda t:1-(1-t)**5,'in2':lambda t:t*t}
def spec(h=(0,0,0),root=(0,0,0,0),lean=0,twist=0,bend=0,head=(0,0,0),pitch=0,pyaw=0,proll=0,
         armL=None,armR=None,legL=None,legR=None):
    """Pose de alto nivel -> dict de rotaciones crudas.
    h=(lateral,adelante,arriba) m de la pelvis; root=(lat,adel,arr,yaw°); lean=inclinación adelante del torso (+); twist=giro; bend=inclinación lateral;
    head=(cabeceo +abajo, giro, ladeo); pitch/pyaw/proll=rotación de la pelvis;
    arm*: dict(sh=(fwd,out,tw), el=flexión, wr=(flex,desv,giro), curl, thumb, up, cf)   leg*: dict(th=(fwd,out,tw), kn=flexión, ft=ajuste pie(+puntas abajo), toe, flat=1)"""
    P={}
    P['pelvis_t']=(h[0],-h[1],h[2]); P['root_t']=(root[0],-root[1],root[2]); 
    if root[3]: P['root_yaw']=root[3]
    P['pelvis']=(pitch,proll,pyaw)
    k=(.28,.34,.38); tw=(.3,.35,.35)
    for i,n in enumerate(('spine_01','spine_02','spine_03')): P[n]=(lean*k[i],bend*tw[i],twist*tw[i])
    P['neck']=(head[0]*.4,head[2]*.4,head[1]*.4); P['head']=(head[0]*.6,head[2]*.6,head[1]*.6)
    for s,a in (('L',armL),('R',armR)):
        a=a or {}; g=SG[s]
        sh=a.get('sh',(0,0,0)); P['upperarm_'+s]=limb(s,*sh)
        P['forearm_'+s]=(-a.get('el',10),0,g*a.get('ftw',0))
        w=a.get('wr',(0,0,0)); P['hand_'+s]=(-w[0],-g*w[1],g*w[2])
        P['clavicle_'+s]=(0,-g*a.get('up',0),-g*a.get('cf',0))
        P.update(fing(s,a.get('curl',18),a.get('thumb',10)))
    for s,l in (('L',legL),('R',legR)):
        l=l or {}; g=SG[s]; th=l.get('th',(0,0,0)); kn=l.get('kn',4)
        P['thigh_'+s]=limb(s,*th); P['calf_'+s]=(kn,0,0)
        flat=l.get('flat',1.0); a=th[0]
        P['foot_'+s]=((a-kn)*flat+l.get('ft',0),0,0); P['toes_'+s]=(l.get('toe',0),0,0)
    return P
def lerp(a,b,t):
    if isinstance(a,tuple): return tuple(x+(y-x)*t for x,y in zip(a,b))
    return a+(b-a)*t
def mix(A,B,t):
    out={}
    for k in set(A)|set(B):
        a=A.get(k); b=B.get(k)
        if a is None: a=(0,)*len(b)
        if b is None: b=(0,)*len(a)
        out[k]=lerp(a,b,t)
    return out
def keyed(keys):
    """keys=[(segundos,pose_dict,ease_hacia_esta)] -> pose_fn(f,n) (30 fps)"""
    ts=[k[0] for k in keys]
    def fn(f,n):
        t=f/30.0
        if t<=ts[0]: return keys[0][1]
        for i in range(1,len(keys)):
            if t<=ts[i]+1e-9:
                u=(t-ts[i-1])/max(ts[i]-ts[i-1],1e-6); return mix(keys[i-1][1],keys[i][1],EASE[keys[i][2] if len(keys[i])>2 else 'sm'](u))
        return keys[-1][1]
    return fn
def dur_frames(keys): return int(round(keys[-1][0]*30))
# ---------- poses base ----------
HOLD=dict(curl=62,thumb=35)            # mano agarrando arma
def stand(**kw):
    d=dict(h=(0,0,-0.01),lean=2,head=(-2,0,0)); d.update(kw); return d
def _cs(t=0,**kw):
    br=S(t)*0.5
    d=dict(h=(0,0.03,-0.07+0.012*br),lean=10+br*1.5,twist=-6,head=(-5,4,0),
        armR=dict(sh=(35,10,0),el=75,curl=60,thumb=35,wr=(0,0,0)),armL=dict(sh=(28,8,0),el=95,curl=40,thumb=25),
        legL=dict(th=(18,3,0),kn=24),legR=dict(th=(-14,6,0),kn=22,ft=6))
    d.update(kw); return d
def combat_stance(t=0,**kw): return spec(**_cs(t,**kw))
CLIPS={}
def clip(name,loop=False):
    def deco(f): CLIPS[name]=(f,loop); return f
    return deco
def cyc(frames,fn):  # ciclo por fase 0..1
    return lambda f,n: fn((f%n)/n)
def static_loop(pose_fn,frames): return pose_fn
# ======================= MOVIMIENTO =======================
@clip('combat_idle',True)
def _():
    def fn(f,n):
        t=f/n*2*math.pi; b=S(t); s=S(t+1)
        return spec(**_cs(0,h=(0.004*S(t*2),0.03,-0.075+0.012*b),lean=10+b*1.6,head=(-5+b*1,4+s*1.5,0),
            armR=dict(sh=(35+b*1.5,10,0),el=75+b*2,**HOLD),armL=dict(sh=(28-b,8,0),el=95,curl=40,thumb=25)))
    return fn,90
@clip('relaxed_idle',True)
def _():
    def fn(f,n):
        t=f/n*2*math.pi; b=S(t); s=S(t*2)
        return spec(h=(0.006*S(t),0,-0.01+0.006*b),lean=2+b*1.2,twist=s*1.5,head=(-3+b*1.5,S(t*.5)*6,S(t)*1),pitch=0,
            armL=dict(sh=(2+b*1.2,4,0),el=8+b*2,curl=22),armR=dict(sh=(2-b*1.2,4,0),el=8-b*2,curl=22),
            legL=dict(th=(0,2,0),kn=3),legR=dict(th=(0,2,0),kn=3))
    return fn,120
def gait(ph,amp=1.0,speed=1.0,lean=6,bob=0.025,arm=1.0,knee=55,stride=28,back=False,side=0.0,sprint=False):
    """ciclo de marcha/carrera: ph 0..1. Devuelve spec."""
    p=ph*2*math.pi; d=-1 if back else 1
    def leg(off):
        a=stride*amp*S(p+off)*d; sw=C(p+off)*d; k=4+ (knee*amp)*max(0,sw)**1.4+ (8 if sw<0 else 0)*amp
        out=side*10
        st=max(0,min(1,.5-sw*1.6)); return dict(th=(a,out,0),kn=k,ft=(1-st)*(26 if sprint else 14),toe=(1-st)*8,flat=.9*st+.1*(1-st))   # apoyo: pie plano; vuelo: pie relajado
    L=leg(0); R=leg(math.pi)
    ar=48*arm*amp*(1.2 if sprint else 1.0)
    aL=dict(sh=(-ar*S(p)*d*-1*-1,6,0),el=30+(50 if sprint else 12)*amp+10*S(p),curl=40 if sprint else 25)
    aL['sh']=(ar*S(p+math.pi)*d,6+(0),0); aR=dict(sh=(ar*S(p)*d,6,0),el=aL['el'],curl=aL['curl'])
    return spec(h=(0.012*S(p)*(1+side),0.0,-bob*(1+C(2*p))*amp-0.03*amp),lean=lean*amp,twist=-9*S(p)*amp*d,head=(-lean*.5*amp,2*S(p),0),
        pitch=1.5*S(2*p),proll=3*S(p)*amp,armL=aL,armR=aR,legL=L,legR=R)
@clip('walk_forward',True)
def _(): return (lambda f,n:gait(f/n,amp=.8,lean=4,arm=.75,stride=26,knee=45,bob=.022)),32
@clip('walk_backward',True)
def _(): return (lambda f,n:gait(f/n,amp=.7,lean=-2,arm=.5,stride=20,knee=40,back=True,bob=.018)),36
@clip('sprint',True)
def _(): return (lambda f,n:gait(f/n,amp=1.25,lean=17,arm=1.15,stride=42,knee=100,bob=.05,sprint=True)),20
def strafe(sg):
    def fn(f,n):
        p=f/n*2*math.pi
        def leg(off,lead):
            s=S(p+off); a=14*(.5*s); out=sg*(26*s) ; k=6+30*max(0,C(p+off))**1.3
            st=max(0,min(1,.5-C(p+off)*1.2)); return dict(th=(a,out,0),kn=k,flat=.9*st+.2*(1-st),ft=(1-st)*10)
        L=leg(0,1); R=leg(math.pi,0)
        return spec(**_cs(0,h=(0.012*S(p)*sg,0.0,-0.08+0.012*abs(S(p))),twist=-sg*8+S(p)*3,lean=8,
            armR=dict(sh=(35+S(p)*2,10,0),el=75,**HOLD),armL=dict(sh=(28,8,0),el=95,curl=40),legL=L,legR=R))
    return fn,28
@clip('strafe_left',True)
def _(): return strafe(1)
@clip('strafe_right',True)
def _(): return strafe(-1)
def turn(sg):
    k=[(0,combat_stance(0),'sm'),(.12,combat_stance(0,twist=-6+sg*14,head=(-5,4+sg*22,0),h=(0,0.03,-0.1),legL=dict(th=(18+sg*14,3,0),kn=26),legR=dict(th=(-14-sg*10,6,0),kn=28)),'out'),
       (.3,combat_stance(0,twist=-6+sg*40,head=(-5,sg*30,0),pyaw=sg*38,h=(0,0.03,-0.09),legL=dict(th=(22,4,0),kn=30),legR=dict(th=(-18,8,0),kn=26)),'sm'),
       (.5,combat_stance(0,twist=-6,pyaw=sg*55,head=(-5,4,0)),'sm'),(.65,combat_stance(0),'sm')]
    return keyed(k),dur_frames(k)
@clip('turn_left')
def _(): return turn(1)
@clip('turn_right')
def _(): return turn(-1)
# ======================= PARKOUR =======================
AIR=dict(h=(0,0,0),lean=8,head=(-4,0,0),armL=dict(sh=(20,50,0),el=30,curl=30),armR=dict(sh=(20,50,0),el=30,curl=30),legL=dict(th=(30,4,0),kn=50),legR=dict(th=(-5,4,0),kn=60,ft=10))
@clip('jump_start')
def _():
    k=[(0,combat_stance(0),'sm'),
       (.12,spec(h=(0,0.06,-0.22),lean=22,head=(-6,0,0),armL=dict(sh=(-35,12,0),el=25),armR=dict(sh=(-35,12,0),el=25),legL=dict(th=(52,4,0),kn=88,flat=1),legR=dict(th=(52,4,0),kn=88,flat=1)),'out'),
       (.24,spec(h=(0,0.02,0.05),lean=2,head=(-2,0,0),armL=dict(sh=(60,22,0),el=20),armR=dict(sh=(60,22,0),el=20),legL=dict(th=(0,3,0),kn=4,ft=24,toe=18),legR=dict(th=(0,3,0),kn=4,ft=24,toe=18)),'snap'),
       (.36,spec(h=(0,0.02,0.12),lean=6,head=(-4,0,0),armL=dict(sh=(50,38,0),el=34),armR=dict(sh=(50,38,0),el=34),legL=dict(th=(28,3,0),kn=44,ft=0),legR=dict(th=(-6,3,0),kn=54,ft=12)),'out')]
    return keyed(k),dur_frames(k)
@clip('jump_loop',True)
def _():
    def fn(f,n):
        b=S(f/n*2*math.pi)
        return spec(h=(0,0,.12+0.01*b),lean=6,head=(-4,0,0),armL=dict(sh=(48+b*3,40,0),el=34),armR=dict(sh=(48-b*3,40,0),el=34),legL=dict(th=(28+b*3,3,0),kn=44),legR=dict(th=(-6-b*3,3,0),kn=54,ft=12))
    return fn,36
@clip('jump_land')
def _():
    k=[(0,spec(h=(0,0,.1),lean=6,legL=dict(th=(25,3,0),kn=40),legR=dict(th=(-4,3,0),kn=50),armL=dict(sh=(45,38,0),el=34),armR=dict(sh=(45,38,0),el=34)),'sm'),
       (.07,spec(h=(0,.05,-.2),lean=20,head=(-8,0,0),legL=dict(th=(52,3,0),kn=92),legR=dict(th=(40,3,0),kn=86),armL=dict(sh=(38,20,0),el=40),armR=dict(sh=(38,20,0),el=40)),'out'),
       (.2,spec(h=(0,.04,-.13),lean=14,legL=dict(th=(40,3,0),kn=66),legR=dict(th=(28,3,0),kn=60),armL=dict(sh=(30,10,0),el=60),armR=dict(sh=(30,10,0),el=60)),'sm'),
       (.38,combat_stance(0),'sm')]
    return keyed(k),dur_frames(k)
@clip('double_jump')
def _():
    k=[(0,spec(**AIR),'sm'),
       (.08,spec(h=(0,0.03,-.04),lean=26,head=(-8,0,0),armL=dict(sh=(-25,20,0),el=60),armR=dict(sh=(-25,20,0),el=60),legL=dict(th=(70,4,0),kn=110),legR=dict(th=(70,4,0),kn=110)),'out'),
       (.2,spec(h=(0,0,.15),lean=-6,head=(4,0,0),armL=dict(sh=(80,60,0),el=12),armR=dict(sh=(80,60,0),el=12),legL=dict(th=(10,5,0),kn=8,ft=26,toe=20),legR=dict(th=(10,5,0),kn=8,ft=26,toe=20)),'snap'),
       (.34,spec(**{**AIR,'h':(0,0,.14)}),'sm'),(.5,spec(**{**AIR,'h':(0,0,.14),'legL':dict(th=(35,3,0),kn=55)}),'sm')]
    return keyed(k),dur_frames(k)
@clip('slide')
def _():
    SL=dict(h=(0,0.0,-.56),lean=-22,head=(10,0,0),twist=-10,pitch=-8,armL=dict(sh=(-40,30,0),el=20,curl=20),armR=dict(sh=(50,20,0),el=40,**HOLD),legL=dict(th=(75,3,0),kn=8,flat=.2,ft=-8),legR=dict(th=(40,4,0),kn=130,flat=.1))
    k=[(0,combat_stance(0),'sm'),(.1,spec(**{**SL,'h':(0,0,-.4)}),'out'),(.2,spec(**SL),'out'),(.6,spec(**{**SL,'h':(0,0,-.57),'lean':-24}),'lin')]
    return keyed(k),dur_frames(k)
@clip('slide_to_stand')
def _():
    SL=dict(h=(0,0.0,-.57),lean=-24,head=(10,0,0),twist=-10,pitch=-8,armL=dict(sh=(-40,30,0),el=20,curl=20),armR=dict(sh=(50,20,0),el=40,**HOLD),legL=dict(th=(75,3,0),kn=8,flat=.2,ft=-8),legR=dict(th=(40,4,0),kn=130,flat=.1))
    k=[(0,spec(**SL),'sm'),(.14,spec(h=(0,.05,-.3),lean=30,head=(-8,0,0),twist=-6,armL=dict(sh=(20,20,0),el=70),armR=dict(sh=(45,15,0),el=80,**HOLD),legL=dict(th=(70,3,0),kn=100),legR=dict(th=(52,3,0),kn=110)),'out'),
       (.3,spec(**_cs(0,h=(0,0.04,-.12))),'sm'),(.45,combat_stance(0),'sm')]
    return keyed(k),dur_frames(k)
@clip('forward_roll')
def _():
    def fn(f,n):
        u=f/n; ph=sm(min(1,u/.85))
        tuck=S(min(1,u/.85)*math.pi)
        pitch=360*ph  # volteo completo de la pelvis alrededor de X
        P=spec(h=(0,0,-.55*tuck-.05),lean=45*tuck+10*(1-tuck),head=(25*tuck,0,0),armL=dict(sh=(60*tuck,12,0),el=95*tuck),armR=dict(sh=(60*tuck,12,0),el=95*tuck),
               legL=dict(th=(120*tuck,4,0),kn=140*tuck,flat=0),legR=dict(th=(120*tuck,4,0),kn=140*tuck,flat=0))
        P['root']=(0,0,0); P['pelvis']=(pitch,0,0)
        P['pelvis_t']=(0,-0.0,-.35*tuck+.2*S(u*math.pi)*(0 if u>.85 else 1)*0)
        return P
    return fn,26
@clip('air_dodge')
def _():
    D=dict(h=(0,-.05,.0),lean=48,head=(-14,0,0),pitch=0,armL=dict(sh=(-50,25,0),el=15),armR=dict(sh=(-50,25,0),el=15),legL=dict(th=(-30,4,0),kn=20,ft=18),legR=dict(th=(-36,4,0),kn=15,ft=18))
    k=[(0,spec(**AIR),'sm'),(.07,spec(**{**D,'lean':30}),'out'),(.16,spec(**D),'snap'),(.3,spec(**{**D,'lean':44,'twist':20,'bend':10}),'sm'),(.42,spec(**AIR),'sm')]
    return keyed(k),dur_frames(k)
@clip('landing_heavy')
def _():
    k=[(0,spec(h=(0,0,.12),lean=0,armL=dict(sh=(30,60,0),el=10),armR=dict(sh=(30,60,0),el=10),legL=dict(th=(20,6,0),kn=26),legR=dict(th=(20,6,0),kn=26)),'sm'),
       (.08,spec(h=(0,.07,-.48),lean=40,head=(-16,0,0),armL=dict(sh=(10,55,0),el=40),armR=dict(sh=(-60,40,0),el=50,**HOLD),legL=dict(th=(95,12,0),kn=125),legR=dict(th=(70,10,0),kn=135)),'snap'),
       (.4,spec(h=(0,.07,-.46),lean=36,head=(-16,0,0),armL=dict(sh=(10,52,0),el=40),armR=dict(sh=(-56,40,0),el=50,**HOLD),legL=dict(th=(95,12,0),kn=125),legR=dict(th=(70,10,0),kn=135)),'lin'),
       (.7,spec(**_cs(0,h=(0,.03,-.15),lean=20)),'sm'),(.9,combat_stance(0),'sm')]
    return keyed(k),dur_frames(k)
# ======================= COMBATE =======================
def swing(kind):
    """ataque 1 mano con arma en la mano derecha. kind: 1 tajo derecha→izq, 2 tajo izq→der, 3 estocada."""
    S0=combat_stance(0)
    if kind==1:
        W=combat_stance(0,twist=-32,lean=10,h=(0,0.02,-.1),head=(-4,-18,0),armR=dict(sh=(80,62,-30),el=60,wr=(20,0,0),**HOLD),armL=dict(sh=(40,20,0),el=80,curl=40),legL=dict(th=(22,3,0),kn=30),legR=dict(th=(-20,12,0),kn=34),pyaw=-14)
        H=combat_stance(0,twist=40,lean=16,h=(0,0.1,-.12),head=(-4,22,0),armR=dict(sh=(35,-8,40),el=20,wr=(-10,0,0),**HOLD),armL=dict(sh=(-10,32,0),el=70,curl=30),legL=dict(th=(40,3,0),kn=36),legR=dict(th=(-24,8,0),kn=14,ft=10),pyaw=18)
        k=[(0,S0,'sm'),(.12,W,'out'),(.2,H,'snap'),(.28,H,'lin'),(.46,S0,'sm')]
    elif kind==2:
        W=combat_stance(0,twist=34,lean=8,h=(0,0.0,-.1),head=(-4,20,0),armR=dict(sh=(30,-20,30),el=95,wr=(10,0,0),**HOLD),armL=dict(sh=(20,50,0),el=60,curl=30),legL=dict(th=(10,10,0),kn=22),legR=dict(th=(-8,3,0),kn=26),pyaw=14)
        H=combat_stance(0,twist=-42,lean=18,h=(0,0.12,-.13),head=(-4,-24,0),armR=dict(sh=(70,70,-25),el=18,wr=(0,10,0),**HOLD),armL=dict(sh=(35,10,0),el=95,curl=40),legL=dict(th=(-20,5,0),kn=14,ft=8),legR=dict(th=(44,3,0),kn=38),pyaw=-18)
        k=[(0,S0,'sm'),(.1,W,'out'),(.18,H,'snap'),(.26,H,'lin'),(.44,S0,'sm')]
    else:
        W=combat_stance(0,twist=-16,lean=6,h=(0,-0.02,-.12),head=(-4,-8,0),armR=dict(sh=(40,25,-10),el=125,wr=(0,0,0),**HOLD),armL=dict(sh=(35,30,0),el=75,curl=30),legL=dict(th=(18,10,0),kn=28),legR=dict(th=(-26,10,0),kn=40),pyaw=-8)
        H=combat_stance(0,twist=12,lean=26,h=(0,0.22,-.16),head=(-6,10,0),armR=dict(sh=(92,6,0),el=4,wr=(0,0,0),**HOLD),armL=dict(sh=(-10,38,0),el=40,curl=25),legL=dict(th=(52,3,0),kn=56),legR=dict(th=(-36,6,0),kn=6,ft=12),pyaw=10)
        k=[(0,S0,'sm'),(.16,W,'out'),(.23,H,'snap'),(.34,H,'lin'),(.54,S0,'sm')]
    return k
@clip('melee_attack_1')
def _(): k=swing(1); return keyed(k),dur_frames(k)
@clip('melee_attack_2')
def _(): k=swing(2); return keyed(k),dur_frames(k)
@clip('melee_attack_3')
def _(): k=swing(3); return keyed(k),dur_frames(k)
@clip('melee_combo')
def _():
    a=swing(1); b=swing(2); c=swing(3); off=0; keys=[]
    for seg,sc in ((a,1),(b,1),(c,1)):
        for i,kk in enumerate(seg):
            if keys and i==0: continue
            keys.append((off+kk[0]*.8,kk[1],kk[2]))
        off=keys[-1][0]-0.08
    keys[-1]=(keys[-1][0]+0.0,keys[-1][1],keys[-1][2])
    # recorte: tras el último golpe vuelve a guardia
    return keyed(keys),dur_frames(keys)
@clip('heavy_attack')
def _():
    S0=combat_stance(0)
    W=combat_stance(0,twist=-28,lean=-6,h=(0,-0.02,-.08),head=(2,-10,0),armR=dict(sh=(165,20,-10),el=40,wr=(10,0,0),**HOLD),armL=dict(sh=(150,18,0),el=50,curl=40),legL=dict(th=(14,4,0),kn=16),legR=dict(th=(-16,8,0),kn=14),pyaw=-10)
    H=combat_stance(0,twist=8,lean=40,h=(0,0.18,-.3),head=(-14,0,0),armR=dict(sh=(52,6,0),el=14,wr=(-20,0,0),**HOLD),armL=dict(sh=(46,8,0),el=18,curl=40),legL=dict(th=(70,3,0),kn=82),legR=dict(th=(-26,6,0),kn=34,ft=14),pyaw=8)
    k=[(0,S0,'sm'),(.22,W,'out'),(.3,W,'lin'),(.4,H,'snap'),(.7,H,'lin'),(.98,S0,'sm')]
    return keyed(k),dur_frames(k)
@clip('charged_attack')
def _():
    S0=combat_stance(0)
    CH=combat_stance(0,twist=-40,lean=14,h=(0,-0.02,-.2),head=(-6,-20,0),armR=dict(sh=(60,72,-35),el=45,wr=(10,0,0),**HOLD),armL=dict(sh=(45,35,0),el=70,curl=40),legL=dict(th=(34,8,0),kn=54),legR=dict(th=(-24,16,0),kn=52),pyaw=-22)
    SP=combat_stance(0,twist=20,lean=18,h=(0,0.02,-.14),armR=dict(sh=(88,92,-25),el=6,**HOLD),armL=dict(sh=(82,-10,0),el=24,curl=30),legL=dict(th=(30,6,0),kn=40),legR=dict(th=(-20,12,0),kn=40),pyaw=0)
    def fn(f,n):
        t=f/30
        if t<.5: P=mix(S0,CH,sm(t/.5)); yaw=0
        elif t<.9:
            u=(t-.5)/.4; P=mix(CH,SP,EASE['out'](u)); yaw=-360*EASE['snap'](u)
        else: P=mix(SP,S0,sm(min(1,(t-.9)/.4))); yaw=0
        P=dict(P); P['root_yaw']=yaw; return P
    return fn,int(1.35*30)
@clip('ranged_aim',True)
def _():
    def fn(f,n):
        b=S(f/n*2*math.pi)
        return spec(h=(0,0.02,-.07+.005*b),lean=6+b*.6,twist=-30,head=(-1,26,0),pyaw=-14,
            armR=dict(sh=(78,18,-10),el=50,wr=(0,0,0),**HOLD),armL=dict(sh=(80,-4,10),el=38,wr=(0,0,0),curl=55,thumb=25),
            legL=dict(th=(14,5,0),kn=18),legR=dict(th=(-12,9,0),kn=16))
    return fn,90
@clip('ranged_fire')
def _():
    def pose(rec):
        return spec(h=(0,0.02-0.035*rec,-.07),lean=6+3*rec,twist=-30,head=(-1-4*rec,26,0),pyaw=-14,
            armR=dict(sh=(78+8*rec,18,-10),el=50+14*rec,**HOLD),armL=dict(sh=(80+6*rec,-4,10),el=38+10*rec,curl=55,thumb=25),legL=dict(th=(14,5,0),kn=18+4*rec),legR=dict(th=(-12,9,0),kn=16+5*rec))
    k=[(0,pose(0),'sm'),(.04,pose(1),'snap'),(.18,pose(.2),'out'),(.28,pose(0),'sm')]
    return keyed(k),dur_frames(k)
@clip('reload')
def _():
    A=lambda **kw: spec(h=(0,0.02,-.08),lean=8,twist=-24,head=(10,16,0),pyaw=-10,**kw)
    aim=dict(armR=dict(sh=(78,18,-10),el=50,**HOLD),armL=dict(sh=(80,-4,10),el=38,curl=55,thumb=25),legL=dict(th=(14,5,0),kn=18),legR=dict(th=(-12,9,0),kn=16))
    low=dict(armR=dict(sh=(52,14,-10),el=70,**HOLD),armL=dict(sh=(46,18,0),el=88,curl=40,thumb=25),legL=dict(th=(14,5,0),kn=20),legR=dict(th=(-12,9,0),kn=18))
    mag=dict(armR=dict(sh=(50,14,-10),el=72,**HOLD),armL=dict(sh=(16,28,8),el=105,curl=30,thumb=20,wr=(-20,0,0)),legL=dict(th=(14,5,0),kn=20),legR=dict(th=(-12,9,0),kn=18))
    ins=dict(armR=dict(sh=(54,14,-10),el=68,**HOLD),armL=dict(sh=(44,16,6),el=92,curl=30,thumb=20),legL=dict(th=(14,5,0),kn=20),legR=dict(th=(-12,9,0),kn=18))
    k=[(0,A(**aim),'sm'),(.2,A(**low),'out'),(.45,A(**mag),'sm'),(.75,A(**mag),'lin'),(1.0,A(**ins),'out'),(1.12,A(**{**ins,'armR':dict(sh=(50,14,-10),el=76,**HOLD)}),'snap'),(1.3,A(**ins),'sm'),(1.6,A(**aim),'sm')]
    return keyed(k),dur_frames(k)
@clip('block',True)
def _():
    def fn(f,n):
        b=S(f/n*2*math.pi)
        return spec(h=(0,0.0,-.12+.004*b),lean=8,twist=0,head=(-6,0,0),
            armR=dict(sh=(95,16,0),el=118,wr=(10,0,0),**HOLD),armL=dict(sh=(92,22,0),el=125,curl=45,thumb=20),
            legL=dict(th=(18,6,0),kn=28),legR=dict(th=(-14,8,0),kn=26))
    return fn,60
@clip('hit_reaction')
def _():
    S0=combat_stance(0)
    H=combat_stance(0,lean=-14,twist=16,head=(10,-14,8),h=(0,-0.08,-.08),armR=dict(sh=(10,40,0),el=60,**HOLD),armL=dict(sh=(0,45,0),el=50,curl=20),legL=dict(th=(12,5,0),kn=22),legR=dict(th=(-18,8,0),kn=20))
    k=[(0,S0,'sm'),(.06,H,'snap'),(.2,H,'lin'),(.46,S0,'sm')]
    return keyed(k),dur_frames(k)
@clip('stagger')
def _():
    S0=combat_stance(0)
    A=combat_stance(0,lean=-22,twist=24,head=(14,-18,10),h=(0,-0.12,-.1),armR=dict(sh=(0,60,0),el=45,**HOLD),armL=dict(sh=(-10,70,0),el=40,curl=15),legL=dict(th=(22,8,0),kn=30),legR=dict(th=(-30,10,0),kn=24))
    B=combat_stance(0,lean=-8,twist=-10,head=(20,8,-8),h=(0,-0.05,-.2),armR=dict(sh=(20,45,0),el=60,**HOLD),armL=dict(sh=(10,40,0),el=60,curl=20),legL=dict(th=(34,6,0),kn=52),legR=dict(th=(-14,8,0),kn=34))
    k=[(0,S0,'sm'),(.08,A,'snap'),(.3,B,'sm'),(.55,A,'sm'),(.8,B,'sm'),(1.1,S0,'sm')]
    return keyed(k),dur_frames(k)
@clip('knockdown')
def _():
    S0=combat_stance(0)
    HIT=combat_stance(0,lean=-26,twist=18,head=(12,-14,8),h=(0,-0.15,-.05),armR=dict(sh=(-30,70,0),el=30,curl=10),armL=dict(sh=(-40,75,0),el=30,curl=10),legL=dict(th=(-10,8,0),kn=12),legR=dict(th=(-24,8,0),kn=14))
    AIRB=spec(h=(0,-0.35,.28),lean=-52,head=(14,0,0),armL=dict(sh=(-80,70,0),el=22,curl=10),armR=dict(sh=(-80,70,0),el=22,curl=10),legL=dict(th=(20,6,0),kn=50),legR=dict(th=(10,6,0),kn=60),pitch=-30)
    # tumbado de espaldas: la pelvis se baja y el cuerpo gira -85° hacia atrás
    def lying(extra=0):
        P=spec(h=(0,-.15,-.86+extra),lean=0,head=(14,0,0),armL=dict(sh=(-10,35,0),el=20,curl=10),armR=dict(sh=(-10,35,0),el=20,curl=10),legL=dict(th=(10,8,0),kn=14,flat=.2),legR=dict(th=(18,10,0),kn=30,flat=.2))
        P['root']=(-88,0,0); return P
    def fixed(P,rx):
        P=dict(P); P['root']=(rx,0,0); return P
    k=[(0,S0,'sm'),(.1,HIT,'snap'),(.3,fixed(AIRB,-30),'out'),(.5,fixed(lying(.18),-70),'in2'),(.62,lying(0),'out'),(.72,lying(.05),'out'),(1.2,lying(.02),'lin')]
    return keyed(k),dur_frames(k)
@clip('get_up')
def _():
    def lying():
        P=spec(h=(0,-.15,-.86),lean=0,head=(14,0,0),armL=dict(sh=(-10,35,0),el=20,curl=10),armR=dict(sh=(-10,35,0),el=20,curl=10),legL=dict(th=(10,8,0),kn=14,flat=.2),legR=dict(th=(18,10,0),kn=30,flat=.2)); P['root']=(-88,0,0); return P
    sit=spec(h=(0,-.1,-.72),lean=-8,head=(0,0,0),armL=dict(sh=(-60,25,0),el=20),armR=dict(sh=(-60,25,0),el=20),legL=dict(th=(70,8,0),kn=90),legR=dict(th=(70,8,0),kn=90)); sit['root']=(-40,0,0)
    crouch=spec(h=(0,.15,-.55),lean=40,head=(-14,0,0),armL=dict(sh=(60,15,0),el=60),armR=dict(sh=(60,15,0),el=60),legL=dict(th=(105,6,0),kn=135),legR=dict(th=(75,6,0),kn=130))
    k=[(0,lying(),'sm'),(.25,lying(),'lin'),(.55,sit,'sm'),(.85,crouch,'out'),(1.15,combat_stance(0,h=(0,0.04,-.14)),'out'),(1.45,combat_stance(0),'sm')]
    return keyed(k),dur_frames(k)
@clip('victory')
def _():
    S0=combat_stance(0)
    UP=spec(h=(0,0,-.03),lean=-8,head=(-10,-8,0),twist=8,armR=dict(sh=(170,12,0),el=8,curl=10,thumb=5),armL=dict(sh=(10,30,0),el=40,curl=40),legL=dict(th=(10,6,0),kn=10),legR=dict(th=(-8,8,0),kn=8))
    UP2=spec(h=(0,0,-.05),lean=-10,head=(-12,8,0),twist=-6,armR=dict(sh=(176,14,-15),el=14,curl=10,thumb=5),armL=dict(sh=(12,32,0),el=40,curl=40),legL=dict(th=(10,6,0),kn=10),legR=dict(th=(-8,8,0),kn=8))
    def fn(f,n):
        t=f/30
        if t<.4: return mix(S0,UP,EASE['out'](t/.4))
        if t<1.5: return mix(UP,UP2,(S(t*5)+1)/2)
        return mix(UP2,spec(**stand()),sm(min(1,(t-1.5)/.5)))
    return fn,75
@clip('defeat')
def _():
    S0=combat_stance(0)
    HIT=combat_stance(0,lean=-18,twist=14,head=(12,-8,6),h=(0,-0.06,-.12),armR=dict(sh=(10,40,0),el=50,curl=20),armL=dict(sh=(0,45,0),el=50,curl=20))
    KN=spec(h=(0,.02,-.5),lean=18,head=(22,0,0),armL=dict(sh=(10,18,0),el=20,curl=20),armR=dict(sh=(12,18,0),el=20,curl=20),legL=dict(th=(70,6,0),kn=118,flat=.3),legR=dict(th=(-30,4,0),kn=130,flat=0,ft=30))
    KN2=spec(h=(0,.08,-.52),lean=46,head=(34,0,0),armL=dict(sh=(30,16,0),el=25,curl=20),armR=dict(sh=(34,16,0),el=25,curl=20),legL=dict(th=(70,6,0),kn=118,flat=.3),legR=dict(th=(-30,4,0),kn=130,flat=0,ft=30))
    k=[(0,S0,'sm'),(.12,HIT,'snap'),(.55,KN,'in2'),(.95,KN2,'out'),(1.6,KN2,'lin')]
    return keyed(k),dur_frames(k)
