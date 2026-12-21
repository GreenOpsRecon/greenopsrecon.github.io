"""Animaciones propias de cada arma (guadaña, lanza, látigo de plasma). Se registran como `<arma>_<clip>` en clips.CLIPS; el render las usa en lugar del clip genérico homónimo.
Marco y convenciones: ver eclipse/tools/rig/clips.py (sh=(adelante,afuera,giro), el=flexión de codo, twist/lean/pyaw=cuerpo). En las armas a dos manos la mano izquierda se coloca por IK en el asta (render.py), así que armL solo sirve de respaldo."""
import math
from clips import *
from clips import _cs
def W2(name,loop=False):
    def deco(f): CLIPS[name]=(f,loop); return f
    return deco
def cs(**kw): return spec(**_cs(0,**kw))
def seq(keys): return keyed(keys),dur_frames(keys)
def spin(S0,CH,SP,t_wind=.45,t_spin=.4,t_rec=.35):
    """carga -> giro de 360° -> recuperación (patrón de los ataques cargados)"""
    def fn(f,n):
        t=f/30
        if t<t_wind: P=mix(S0,CH,sm(t/t_wind)); yaw=0
        elif t<t_wind+t_spin: u=(t-t_wind)/t_spin; P=mix(CH,SP,EASE['out'](u)); yaw=-360*EASE['snap'](u)
        else: P=mix(SP,S0,sm(min(1,(t-t_wind-t_spin)/t_rec))); yaw=0
        P=dict(P); P['root_yaw']=yaw; return P
    return fn,int((t_wind+t_spin+t_rec)*30)
LEG_F=dict(legL=dict(th=(30,4,0),kn=34),legR=dict(th=(-24,10,0),kn=30))          # zancada
# =============================================================== GUADAÑA (2 manos, arcos amplios y pesados)
def sc_idle(b=0): return _cs(0,h=(0,.03,-.09+.012*b),lean=12+b*1.5,twist=-14,head=(-6,6,0),armR=dict(sh=(45,12,0),el=70,**HOLD),armL=dict(sh=(40,-8,0),el=80,curl=50),legL=dict(th=(20,5,0),kn=28),legR=dict(th=(-16,9,0),kn=26,ft=6),pyaw=-6)
@W2('scythe_combat_idle',True)
def _():
    def fn(f,n): b=S(f/n*2*math.pi); return spec(**sc_idle(b))
    return fn,90
SC0=spec(**sc_idle(0))
@W2('scythe_melee_attack_1')
def _():
    Wd=spec(**_cs(0,twist=-58,lean=12,h=(0,0,-.13),head=(-4,-26,0),armR=dict(sh=(70,70,-40),el=55,**HOLD),pyaw=-22,legL=dict(th=(26,4,0),kn=38),legR=dict(th=(-24,14,0),kn=42)))
    H=spec(**_cs(0,twist=64,lean=18,h=(0,.12,-.15),head=(-5,30,0),armR=dict(sh=(60,-10,40),el=22,**HOLD),pyaw=26,legL=dict(th=(44,3,0),kn=44),legR=dict(th=(-30,10,0),kn=16,ft=12)))
    return seq([(0,SC0,'sm'),(.2,Wd,'out'),(.3,H,'snap'),(.4,H,'lin'),(.66,SC0,'sm')])
@W2('scythe_melee_attack_2')
def _():
    Wd=spec(**_cs(0,twist=60,lean=10,h=(0,0,-.13),head=(-4,28,0),armR=dict(sh=(50,-30,35),el=70,**HOLD),pyaw=24,legL=dict(th=(14,10,0),kn=26),legR=dict(th=(-10,4,0),kn=32)))
    H=spec(**_cs(0,twist=-66,lean=20,h=(0,.12,-.16),head=(-5,-30,0),armR=dict(sh=(72,76,-35),el=20,**HOLD),pyaw=-26,legL=dict(th=(-28,4,0),kn=16,ft=8),legR=dict(th=(48,4,0),kn=44)))
    return seq([(0,SC0,'sm'),(.18,Wd,'out'),(.28,H,'snap'),(.38,H,'lin'),(.62,SC0,'sm')])
@W2('scythe_melee_attack_3')
def _():
    Wd=spec(**_cs(0,twist=-12,lean=-8,h=(0,-.02,-.08),head=(4,-6,0),armR=dict(sh=(120,25,-15),el=58,**HOLD),pyaw=-6,legL=dict(th=(16,5,0),kn=22),legR=dict(th=(-14,8,0),kn=22)))
    H=spec(**_cs(0,twist=10,lean=46,h=(0,.2,-.3),head=(-16,0,0),armR=dict(sh=(34,6,0),el=18,wr=(-15,0,0),**HOLD),pyaw=8,legL=dict(th=(68,3,0),kn=78),legR=dict(th=(-28,6,0),kn=34,ft=14)))
    return seq([(0,SC0,'sm'),(.24,Wd,'out'),(.3,Wd,'lin'),(.4,H,'snap'),(.58,H,'lin'),(.86,SC0,'sm')])
@W2('scythe_heavy_attack')
def _():
    Wd=spec(**_cs(0,twist=-30,lean=-14,h=(0,-.04,-.06),head=(8,-12,0),armR=dict(sh=(122,30,-20),el=52,**HOLD),pyaw=-12,legL=dict(th=(10,5,0),kn=12),legR=dict(th=(-18,10,0),kn=14)))
    H=spec(**_cs(0,twist=12,lean=52,h=(0,.24,-.38),head=(-20,0,0),armR=dict(sh=(30,4,0),el=14,wr=(-20,0,0),**HOLD),pyaw=10,legL=dict(th=(82,4,0),kn=96),legR=dict(th=(-30,6,0),kn=40,ft=16)))
    return seq([(0,SC0,'sm'),(.3,Wd,'out'),(.42,Wd,'lin'),(.52,H,'snap'),(.8,H,'lin'),(1.12,SC0,'sm')])
@W2('scythe_charged_attack')
def _():
    CH=spec(**_cs(0,twist=-62,lean=16,h=(0,-.02,-.26),head=(-6,-30,0),armR=dict(sh=(56,78,-45),el=40,**HOLD),pyaw=-28,legL=dict(th=(38,10,0),kn=62),legR=dict(th=(-26,18,0),kn=58)))
    SP=spec(**_cs(0,twist=30,lean=22,h=(0,.02,-.2),armR=dict(sh=(78,96,-30),el=8,**HOLD),pyaw=6,legL=dict(th=(32,8,0),kn=48),legR=dict(th=(-22,14,0),kn=46)))
    return spin(SC0,CH,SP,.5,.42,.4)
@W2('scythe_run_attack')
def _():
    A=gait(.1,amp=1.0,lean=14,stride=34,knee=75,bob=.03,sprint=True)
    Wd=spec(**_cs(0,twist=-52,lean=18,h=(0,0,-.16),head=(-4,-22,0),armR=dict(sh=(64,66,-40),el=55,**HOLD),pyaw=-20,legL=dict(th=(42,3,0),kn=52),legR=dict(th=(-34,8,0),kn=70,ft=14)))
    H=spec(**_cs(0,twist=64,lean=26,h=(0,.16,-.2),head=(-5,28,0),armR=dict(sh=(58,-12,40),el=20,**HOLD),pyaw=24,legL=dict(th=(-30,3,0),kn=70,ft=14),legR=dict(th=(54,8,0),kn=38)))
    return seq([(0,A,'sm'),(.14,Wd,'out'),(.24,H,'snap'),(.36,H,'lin'),(.56,gait(.6,amp=1.0,lean=12,stride=34,knee=75,bob=.03,sprint=True),'sm')])
@W2('scythe_air_attack')
def _():
    AIR=dict(legL=dict(th=(34,6,0),kn=70,ft=18,flat=0),legR=dict(th=(18,8,0),kn=84,ft=18,flat=0))
    Wd=spec(**_cs(0,lean=-8,h=(0,0,.12),twist=-18,head=(-4,-10,0),armR=dict(sh=(116,30,-15),el=56,**HOLD),pyaw=-8,**AIR))
    H=spec(**_cs(0,lean=40,h=(0,.14,0),twist=12,head=(-14,6,0),armR=dict(sh=(30,6,0),el=12,**HOLD),pyaw=10,legL=dict(th=(62,6,0),kn=82,ft=18,flat=0),legR=dict(th=(32,6,0),kn=92,ft=18,flat=0)))
    return seq([(0,spec(**_cs(0,**AIR)),'sm'),(.16,Wd,'out'),(.26,H,'snap'),(.4,H,'lin'),(.54,spec(**_cs(0,**AIR)),'sm')])
@W2('scythe_block',True)
def _():
    def fn(f,n):
        b=S(f/n*2*math.pi); return spec(**_cs(0,twist=-24,lean=8,h=(0,0,-.14+.004*b),head=(-3,8,0),armR=dict(sh=(80,40,-60),el=70,**HOLD),pyaw=-10,legL=dict(th=(22,6,0),kn=34),legR=dict(th=(-18,10,0),kn=36)))
    return fn,40
@W2('scythe_skill_execute')
def _():
    P=spec(**_cs(0,twist=-26,lean=-8,h=(0,-.02,-.12),head=(4,-8,0),armR=dict(sh=(118,34,-20),el=54,**HOLD),pyaw=-10,legL=dict(th=(14,6,0),kn=20),legR=dict(th=(-14,8,0),kn=20)))
    H=spec(**_cs(0,twist=14,lean=48,h=(0,.22,-.34),head=(-18,0,0),armR=dict(sh=(28,4,0),el=14,**HOLD),pyaw=10,legL=dict(th=(76,4,0),kn=90),legR=dict(th=(-30,6,0),kn=38,ft=14)))
    return seq([(0,P,'sm'),(.1,H,'snap'),(.4,H,'lin')])
# =============================================================== LANZA (2 manos, estocadas rápidas y largas)
def sp_idle(b=0): return _cs(0,h=(0,.05,-.1+.01*b),lean=10+b,twist=-26,head=(-4,14,0),armR=dict(sh=(52,16,0),el=52,**HOLD),armL=dict(sh=(60,-6,0),el=40,curl=50),legL=dict(th=(30,5,0),kn=34),legR=dict(th=(-22,9,0),kn=30,ft=6),pyaw=-14)
@W2('spear_combat_idle',True)
def _():
    def fn(f,n): b=S(f/n*2*math.pi); return spec(**sp_idle(b))
    return fn,90
SP0=spec(**sp_idle(0))
def thrust(rise=0):
    Wd=spec(**_cs(0,twist=-34,lean=2,h=(0,-.04,-.12),head=(-2,-14,0),armR=dict(sh=(24,22,-10),el=100,**HOLD),pyaw=-18,legL=dict(th=(20,5,0),kn=30),legR=dict(th=(-30,12,0),kn=44)))
    H=spec(**_cs(0,twist=18,lean=22,h=(0,.26,-.16),head=(-4,8,0),armR=dict(sh=(84+rise,8,0),el=6,**HOLD),pyaw=14,legL=dict(th=(54,3,0),kn=58),legR=dict(th=(-38,6,0),kn=6,ft=12)))
    return Wd,H
# Combo estilo anime (referencia: «Anime-Style Spear Combo Animation»): 1 estocada larga a una mano, 2 barrido ascendente desde agachado,
# 3 voltereta lateral con patada y barrido, 4 pirueta a una pierna (carga), 5 tajo cenital con aterrizaje en zancada profunda.
@W2('spear_melee_attack_1')
def _():
    Wd=spec(**_cs(0,twist=-52,lean=6,h=(0,-.08,-.24),head=(-2,-20,0),armR=dict(sh=(20,24,-14),el=112,wr=(-90,0,0),**HOLD),pyaw=-26,legL=dict(th=(26,5,0),kn=40),legR=dict(th=(-30,14,0),kn=52)))
    H=spec(**_cs(0,twist=44,lean=32,h=(0,.55,-.34),head=(-6,10,0),armR=dict(sh=(92,2,0),el=0,wr=(-90,0,0),**HOLD),armL=dict(sh=(-30,50,0),el=20,curl=20),pyaw=24,legL=dict(th=(78,3,0),kn=84),legR=dict(th=(-62,8,0),kn=2,ft=22)))
    return seq([(0,SP0,'sm'),(.14,Wd,'out'),(.22,H,'snap'),(.34,H,'lin'),(.56,SP0,'sm')])
@W2('spear_melee_attack_2')
def _():
    LO=spec(**_cs(0,twist=-62,lean=28,h=(0,.02,-.38),head=(4,-24,0),armR=dict(sh=(-8,64,-34),el=74,wr=(-100,0,0),**HOLD),pyaw=-30,legL=dict(th=(40,14,0),kn=78),legR=dict(th=(-20,22,0),kn=70)))
    HI=spec(**_cs(0,twist=52,lean=-8,h=(0,.12,-.04),head=(-12,22,0),armR=dict(sh=(150,-12,38),el=20,wr=(-30,0,0),**HOLD),armL=dict(sh=(60,40,0),el=30,curl=20),pyaw=26,legL=dict(th=(28,4,0),kn=22),legR=dict(th=(-34,6,0),kn=10,ft=26)))
    return seq([(0,SP0,'sm'),(.16,LO,'out'),(.3,HI,'snap'),(.42,HI,'lin'),(.68,SP0,'sm')])
@W2('spear_melee_attack_3')
def _():
    CR=spec(**_cs(0,twist=-40,lean=26,h=(0,0,-.34),head=(-2,-16,0),armR=dict(sh=(40,50,-20),el=70,wr=(-90,0,0),**HOLD),pyaw=-20,legL=dict(th=(40,10,0),kn=74),legR=dict(th=(-24,16,0),kn=66)))
    UP=spec(**_cs(0,root=(0,.15,.5,0),proll=-52,twist=34,lean=10,h=(0,0,0),head=(-4,20,0),armR=dict(sh=(78,62,0),el=8,wr=(-90,0,0),**HOLD),armL=dict(sh=(10,80,0),el=10,curl=20),pyaw=0,legL=dict(th=(30,10,0),kn=96,flat=0,ft=10),legR=dict(th=(112,24,0),kn=16,flat=0,ft=14)))
    KI=spec(**_cs(0,root=(0,.45,.42,0),proll=-60,twist=40,lean=6,h=(0,0,0),head=(-6,24,0),armR=dict(sh=(80,70,0),el=4,wr=(-90,0,0),**HOLD),armL=dict(sh=(10,86,0),el=10,curl=20),legL=dict(th=(36,10,0),kn=100,flat=0,ft=10),legR=dict(th=(100,34,0),kn=8,flat=0,ft=14)))
    LD=spec(**_cs(0,twist=-24,lean=22,h=(0,.2,-.3),head=(-2,-10,0),armR=dict(sh=(50,40,-14),el=50,wr=(-90,0,0),**HOLD),pyaw=-14,legL=dict(th=(44,8,0),kn=64),legR=dict(th=(-30,10,0),kn=50)))
    return seq([(0,SP0,'sm'),(.14,CR,'out'),(.26,UP,'snap'),(.38,KI,'lin'),(.52,LD,'in2'),(.78,SP0,'sm')])
@W2('spear_heavy_attack')
def _():
    UP=spec(**_cs(0,twist=12,lean=-12,h=(0,-.02,.03),head=(-14,6,0),armR=dict(sh=(168,8,0),el=24,**HOLD),armL=dict(sh=(160,-10,0),el=30,curl=40),pyaw=6,legL=dict(th=(8,4,0),kn=6,ft=22),legR=dict(th=(-10,6,0),kn=8,ft=22)))
    SL=spec(**_cs(0,twist=18,lean=44,h=(0,.46,-.46),head=(-8,6,0),armR=dict(sh=(72,10,0),el=16,wr=(-140,0,0),**HOLD),armL=dict(sh=(60,-6,0),el=30,curl=40),pyaw=12,legL=dict(th=(82,3,0),kn=92),legR=dict(th=(-58,8,0),kn=6,ft=22)))
    return seq([(0,SP0,'sm'),(.3,UP,'out'),(.46,UP,'lin'),(.54,SL,'snap'),(.86,SL,'lin'),(1.2,SP0,'sm')])
@W2('spear_charged_attack')
def _():
    CH=spec(**_cs(0,twist=-54,lean=20,h=(0,-.02,-.3),head=(-4,-22,0),armR=dict(sh=(30,74,-35),el=40,wr=(-90,0,0),**HOLD),pyaw=-28,legL=dict(th=(34,10,0),kn=62),legR=dict(th=(-30,18,0),kn=60)))
    SPN=spec(**_cs(0,twist=26,lean=22,h=(0,.02,-.12),armR=dict(sh=(72,98,-25),el=8,wr=(-90,0,0),**HOLD),armL=dict(sh=(20,80,0),el=20,curl=20),pyaw=6,legL=dict(th=(10,6,0),kn=14),legR=dict(th=(62,26,0),kn=78,flat=0,ft=12)))
    return spin(SP0,CH,SPN,.5,.44,.4)
@W2('spear_run_attack')
def _():
    A=gait(.1,amp=1.0,lean=14,stride=34,knee=75,bob=.03,sprint=True)
    Wd=spec(**_cs(0,twist=-34,lean=16,h=(0,-.02,-.16),head=(-4,-14,0),armR=dict(sh=(26,24,-10),el=104,**HOLD),pyaw=-16,legL=dict(th=(44,3,0),kn=56),legR=dict(th=(-34,8,0),kn=70,ft=14)))
    H=spec(**_cs(0,twist=18,lean=32,h=(0,.3,-.2),head=(-6,8,0),armR=dict(sh=(86,6,0),el=4,**HOLD),pyaw=14,legL=dict(th=(-34,3,0),kn=60,ft=14),legR=dict(th=(60,8,0),kn=30)))
    return seq([(0,A,'sm'),(.12,Wd,'out'),(.2,H,'snap'),(.32,H,'lin'),(.52,gait(.6,amp=1.0,lean=12,stride=34,knee=75,bob=.03,sprint=True),'sm')])
@W2('spear_air_attack')
def _():
    AIR=dict(legL=dict(th=(34,6,0),kn=70,ft=18,flat=0),legR=dict(th=(18,8,0),kn=84,ft=18,flat=0))
    Wd=spec(**_cs(0,lean=-8,h=(0,0,.12),twist=-24,head=(-4,-12,0),armR=dict(sh=(118,30,-20),el=62,**HOLD),pyaw=-10,**AIR))
    H=spec(**_cs(0,lean=44,h=(0,.14,0),twist=18,head=(-14,8,0),armR=dict(sh=(60,8,0),el=8,**HOLD),pyaw=12,legL=dict(th=(64,6,0),kn=84,ft=18,flat=0),legR=dict(th=(28,6,0),kn=90,ft=18,flat=0)))
    return seq([(0,spec(**_cs(0,**AIR)),'sm'),(.14,Wd,'out'),(.24,H,'snap'),(.38,H,'lin'),(.52,spec(**_cs(0,**AIR)),'sm')])
@W2('spear_block',True)
def _():
    def fn(f,n):
        b=S(f/n*2*math.pi); return spec(**_cs(0,twist=-30,lean=6,h=(0,0,-.14+.004*b),head=(-3,10,0),armR=dict(sh=(70,30,-70),el=80,**HOLD),pyaw=-12,legL=dict(th=(24,6,0),kn=36),legR=dict(th=(-20,10,0),kn=38)))
    return fn,40
@W2('spear_skill_execute')
def _():
    Wd=spec(**_cs(0,twist=-40,lean=0,h=(0,-.06,-.2),head=(0,-16,0),armR=dict(sh=(150,26,-10),el=70,**HOLD),pyaw=-22,legL=dict(th=(18,5,0),kn=36),legR=dict(th=(-30,12,0),kn=50)))
    H=spec(**_cs(0,twist=20,lean=34,h=(0,.3,-.26),head=(-8,8,0),armR=dict(sh=(60,6,0),el=6,**HOLD),pyaw=16,legL=dict(th=(70,3,0),kn=78),legR=dict(th=(-40,6,0),kn=4,ft=14)))
    return seq([(0,Wd,'sm'),(.1,H,'snap'),(.4,H,'lin')])
# =============================================================== LÁTIGO DE PLASMA (1 mano, chasquidos largos y rápidos)
def wh_idle(b=0): return _cs(0,h=(0,.02,-.08+.01*b),lean=8+b,twist=-10,head=(-3,6,0),armR=dict(sh=(24,26,0),el=60,**HOLD),armL=dict(sh=(10,24,0),el=40,curl=24),legL=dict(th=(18,4,0),kn=24),legR=dict(th=(-14,8,0),kn=22,ft=6))
@W2('whip_combat_idle',True)
def _():
    def fn(f,n): b=S(f/n*2*math.pi); return spec(**wh_idle(b))
    return fn,90
WH0=spec(**wh_idle(0))
@W2('whip_melee_attack_1')
def _():
    Wd=spec(**_cs(0,twist=-48,lean=8,h=(0,0,-.1),head=(-3,-22,0),armR=dict(sh=(86,76,-30),el=70,**HOLD),armL=dict(sh=(30,50,0),el=50,curl=24),pyaw=-18,legL=dict(th=(22,3,0),kn=30),legR=dict(th=(-20,12,0),kn=32)))
    H=spec(**_cs(0,twist=52,lean=14,h=(0,.1,-.12),head=(-4,24,0),armR=dict(sh=(90,-10,30),el=8,**HOLD),armL=dict(sh=(0,34,0),el=60,curl=24),pyaw=20,legL=dict(th=(40,3,0),kn=36),legR=dict(th=(-26,8,0),kn=12,ft=10)))
    return seq([(0,WH0,'sm'),(.14,Wd,'out'),(.2,H,'snap'),(.3,H,'lin'),(.52,WH0,'sm')])
@W2('whip_melee_attack_2')
def _():
    Wd=spec(**_cs(0,twist=50,lean=8,h=(0,0,-.1),head=(-3,22,0),armR=dict(sh=(80,-16,34),el=64,**HOLD),armL=dict(sh=(20,50,0),el=50,curl=24),pyaw=18,legL=dict(th=(12,8,0),kn=24),legR=dict(th=(-10,4,0),kn=30)))
    H=spec(**_cs(0,twist=-54,lean=14,h=(0,.1,-.12),head=(-4,-24,0),armR=dict(sh=(86,84,-28),el=8,**HOLD),armL=dict(sh=(30,30,0),el=60,curl=24),pyaw=-20,legL=dict(th=(-24,4,0),kn=12,ft=8),legR=dict(th=(40,4,0),kn=36)))
    return seq([(0,WH0,'sm'),(.14,Wd,'out'),(.2,H,'snap'),(.3,H,'lin'),(.52,WH0,'sm')])
@W2('whip_melee_attack_3')
def _():
    Wd=spec(**_cs(0,twist=-12,lean=-6,h=(0,-.02,-.08),head=(4,-6,0),armR=dict(sh=(124,30,-20),el=60,**HOLD),armL=dict(sh=(40,40,0),el=60,curl=24),pyaw=-6,legL=dict(th=(14,5,0),kn=20),legR=dict(th=(-14,8,0),kn=20)))
    H=spec(**_cs(0,twist=10,lean=30,h=(0,.16,-.2),head=(-12,0,0),armR=dict(sh=(60,8,0),el=6,**HOLD),armL=dict(sh=(-10,36,0),el=50,curl=24),pyaw=8,legL=dict(th=(54,3,0),kn=56),legR=dict(th=(-34,6,0),kn=8,ft=12)))
    return seq([(0,WH0,'sm'),(.2,Wd,'out'),(.28,Wd,'lin'),(.36,H,'snap'),(.5,H,'lin'),(.72,WH0,'sm')])
@W2('whip_heavy_attack')
def _():
    Wd=spec(**_cs(0,twist=-30,lean=-10,h=(0,-.04,-.08),head=(6,-12,0),armR=dict(sh=(126,36,-24),el=52,**HOLD),armL=dict(sh=(40,48,0),el=60,curl=24),pyaw=-12,legL=dict(th=(12,5,0),kn=14),legR=dict(th=(-18,10,0),kn=16)))
    H=spec(**_cs(0,twist=14,lean=46,h=(0,.22,-.3),head=(-16,0,0),armR=dict(sh=(62,6,0),el=6,**HOLD),armL=dict(sh=(-24,40,0),el=50,curl=24),pyaw=10,legL=dict(th=(72,4,0),kn=84),legR=dict(th=(-30,6,0),kn=34,ft=14)))
    return seq([(0,WH0,'sm'),(.3,Wd,'out'),(.46,Wd,'lin'),(.54,H,'snap'),(.8,H,'lin'),(1.1,WH0,'sm')])
@W2('whip_charged_attack')
def _():
    CH=spec(**_cs(0,twist=-40,lean=10,h=(0,-.02,-.16),head=(-4,-18,0),armR=dict(sh=(96,92,-28),el=30,**HOLD),armL=dict(sh=(30,60,0),el=50,curl=24),pyaw=-20,legL=dict(th=(30,8,0),kn=44),legR=dict(th=(-22,14,0),kn=44)))
    SPN=spec(**_cs(0,twist=20,lean=14,h=(0,.02,-.14),armR=dict(sh=(92,100,-20),el=4,**HOLD),armL=dict(sh=(60,70,0),el=30,curl=24),pyaw=4,legL=dict(th=(28,8,0),kn=36),legR=dict(th=(-20,12,0),kn=36)))
    return spin(WH0,CH,SPN,.45,.5,.4)
@W2('whip_run_attack')
def _():
    A=gait(.1,amp=1.0,lean=14,stride=34,knee=75,bob=.03,sprint=True)
    Wd=spec(**_cs(0,twist=-46,lean=16,h=(0,0,-.14),head=(-4,-20,0),armR=dict(sh=(88,74,-30),el=64,**HOLD),pyaw=-18,legL=dict(th=(42,3,0),kn=50),legR=dict(th=(-34,8,0),kn=68,ft=14)))
    H=spec(**_cs(0,twist=52,lean=22,h=(0,.14,-.16),head=(-4,22,0),armR=dict(sh=(90,-8,30),el=8,**HOLD),pyaw=20,legL=dict(th=(-30,3,0),kn=66,ft=14),legR=dict(th=(52,8,0),kn=34)))
    return seq([(0,A,'sm'),(.12,Wd,'out'),(.2,H,'snap'),(.3,H,'lin'),(.5,gait(.6,amp=1.0,lean=12,stride=34,knee=75,bob=.03,sprint=True),'sm')])
@W2('whip_air_attack')
def _():
    AIR=dict(legL=dict(th=(34,6,0),kn=70,ft=18,flat=0),legR=dict(th=(18,8,0),kn=84,ft=18,flat=0))
    Wd=spec(**_cs(0,lean=-6,h=(0,0,.12),twist=-24,head=(-4,-12,0),armR=dict(sh=(124,36,-20),el=58,**HOLD),pyaw=-10,**AIR))
    H=spec(**_cs(0,lean=36,h=(0,.12,0),twist=16,head=(-12,8,0),armR=dict(sh=(56,6,0),el=8,**HOLD),pyaw=12,legL=dict(th=(60,6,0),kn=80,ft=18,flat=0),legR=dict(th=(30,6,0),kn=90,ft=18,flat=0)))
    return seq([(0,spec(**_cs(0,**AIR)),'sm'),(.14,Wd,'out'),(.24,H,'snap'),(.38,H,'lin'),(.52,spec(**_cs(0,**AIR)),'sm')])
@W2('whip_block',True)
def _():
    def fn(f,n):
        b=S(f/n*2*math.pi); return spec(**_cs(0,twist=-20,lean=8,h=(0,0,-.12+.004*b),head=(-3,8,0),armR=dict(sh=(88,34,-50),el=80,**HOLD),armL=dict(sh=(80,-30,40),el=80,curl=40),pyaw=-8,legL=dict(th=(22,6,0),kn=32),legR=dict(th=(-18,10,0),kn=34)))
    return fn,40
@W2('whip_skill_execute')
def _():
    P=spec(**_cs(0,twist=-34,lean=-4,h=(0,-.02,-.12),head=(2,-12,0),armR=dict(sh=(110,70,-30),el=56,**HOLD),armL=dict(sh=(30,40,0),el=50,curl=24),pyaw=-14,legL=dict(th=(16,6,0),kn=22),legR=dict(th=(-16,8,0),kn=22)))
    H=spec(**_cs(0,twist=36,lean=26,h=(0,.16,-.2),head=(-8,16,0),armR=dict(sh=(78,-6,30),el=6,**HOLD),armL=dict(sh=(-14,40,0),el=50,curl=24),pyaw=14,legL=dict(th=(50,3,0),kn=54),legR=dict(th=(-34,6,0),kn=8,ft=12)))
    return seq([(0,P,'sm'),(.1,H,'snap'),(.4,H,'lin')])

# =============================================================== LOCOMOCIÓN CON EL ARMA EN LA MANO (brazo derecho en postura de porte; el resto es la marcha genérica)
_ARM=('upperarm','forearm','hand','clavicle','index','middle','ring','pinky','thumb')
def carry(base,stance_fn):
    def mk():
        fn,n=CLIPS[base][0]()
        def f(fr,nn):
            P=dict(fn(fr,nn)); C=spec(**stance_fn(0))
            for k,v in C.items():
                if k.endswith('_R') and k.split('_')[0] in _ARM: P[k]=v
            return P
        return f,n
    return mk
for _w,_st in (('scythe',sc_idle),('spear',sp_idle),('whip',wh_idle)):
    for _b,_loop in (('walk_forward',True),('walk_backward',True),('strafe_left',True),('strafe_right',True),('run',True),('sprint',True)):
        CLIPS[f'{_w}_{_b}']=(carry(_b,_st),_loop)
