"""Animaciones adicionales (movimiento, aire, habilidades) que completan la biblioteca de eclipse/tools/rig/clips.py. Se registran en clips.CLIPS."""
import math
from clips import *
from clips import _cs
@clip('run',True)
def _(): return (lambda f,n:gait(f/n,amp=1.05,lean=11,arm=1.0,stride=36,knee=80,bob=.04,sprint=True)),24
@clip('start_move')
def _():
    k=[(0,stand(),'sm'),(.12,spec(**stand(lean=-2,h=(0,-.01,-.03))),'out'),(.3,gait(.0,amp=.9,lean=9,stride=24,knee=40,bob=.02),'sm'),(.42,gait(.25,amp=.8,lean=5,stride=26,knee=45,bob=.02),'sm')]
    k[0]=(0,spec(**stand()),'sm'); return keyed(k),dur_frames(k)
@clip('stop_move')
def _():
    k=[(0,gait(.25,amp=.8,lean=4,stride=26,knee=45,bob=.022),'sm'),(.14,gait(.5,amp=.5,lean=-6,stride=16,knee=25,bob=.01),'out'),(.32,spec(**stand(lean=-3,h=(0,0,-.05))),'sm'),(.5,spec(**stand()),'sm')]
    return keyed(k),dur_frames(k)
@clip('run_attack')
def _():
    A=gait(.10,amp=1.0,lean=14,stride=34,knee=75,bob=.03,sprint=True)
    W=spec(**_cs(0,twist=-34,lean=16,h=(0,0.0,-.12),head=(-5,-16,0),armR=dict(sh=(80,62,-30),el=60,**HOLD),armL=dict(sh=(-30,20,0),el=60,curl=40),legL=dict(th=(40,3,0),kn=50),legR=dict(th=(-34,8,0),kn=70,ft=14),pyaw=-12))
    H=spec(**_cs(0,twist=44,lean=22,h=(0,0.14,-.16),head=(-4,24,0),armR=dict(sh=(40,-8,40),el=20,**HOLD),armL=dict(sh=(-40,32,0),el=70,curl=30),legL=dict(th=(-30,3,0),kn=70,ft=14),legR=dict(th=(52,8,0),kn=36),pyaw=20))
    k=[(0,A,'sm'),(.12,W,'out'),(.2,H,'snap'),(.3,H,'lin'),(.5,gait(.6,amp=1.0,lean=12,stride=34,knee=75,bob=.03,sprint=True),'sm')]
    return keyed(k),dur_frames(k)
@clip('air_attack')
def _():
    AIR=dict(legL=dict(th=(34,6,0),kn=70,ft=18,flat=0),legR=dict(th=(18,8,0),kn=84,ft=18,flat=0))
    W=spec(**_cs(0,lean=-6,h=(0,0,.12),twist=-30,head=(-4,-14,0),armR=dict(sh=(160,40,-20),el=50,**HOLD),armL=dict(sh=(60,50,0),el=60,curl=40),pyaw=-12,**AIR))
    H=spec(**_cs(0,lean=34,h=(0,.12,.0),twist=22,head=(-12,10,0),armR=dict(sh=(40,6,0),el=10,wr=(-10,0,0),**HOLD),armL=dict(sh=(10,40,0),el=40,curl=30),pyaw=14,legL=dict(th=(60,6,0),kn=80,ft=18,flat=0),legR=dict(th=(30,6,0),kn=90,ft=18,flat=0)))
    k=[(0,spec(**_cs(0,**AIR)),'sm'),(.14,W,'out'),(.24,H,'snap'),(.36,H,'lin'),(.5,spec(**_cs(0,**AIR)),'sm')]
    return keyed(k),dur_frames(k)
@clip('skill_prepare')
def _():
    S0=combat_stance(0)
    P=spec(**_cs(0,lean=-4,h=(0,-.02,-.09),head=(4,0,0),armR=dict(sh=(150,30,0),el=60,**HOLD),armL=dict(sh=(150,-30,0),el=60,curl=40),legL=dict(th=(14,8,0),kn=22),legR=dict(th=(-12,8,0),kn=22)))
    k=[(0,S0,'sm'),(.4,P,'out')]; return keyed(k),dur_frames(k)
@clip('skill_cast',True)
def _():
    def fn(f,n):
        b=S(f/n*2*math.pi*2)
        return spec(**_cs(0,lean=-4,h=(0.004*b,-.02,-.09+.01*b),head=(4,0,0),armR=dict(sh=(152+b*4,30,0),el=60,**HOLD),armL=dict(sh=(152-b*4,-30,0),el=60,curl=40),legL=dict(th=(14,8,0),kn=22),legR=dict(th=(-12,8,0),kn=22)))
    return fn,18
@clip('skill_execute')
def _():
    P=spec(**_cs(0,lean=-4,h=(0,-.02,-.09),head=(4,0,0),armR=dict(sh=(150,30,0),el=60,**HOLD),armL=dict(sh=(150,-30,0),el=60,curl=40),legL=dict(th=(14,8,0),kn=22),legR=dict(th=(-12,8,0),kn=22)))
    H=spec(**_cs(0,lean=30,h=(0,.16,-.2),head=(-10,0,0),armR=dict(sh=(92,6,0),el=6,**HOLD),armL=dict(sh=(92,-6,0),el=6,curl=40),legL=dict(th=(52,3,0),kn=56),legR=dict(th=(-34,6,0),kn=8,ft=12)))
    k=[(0,P,'sm'),(.1,H,'snap'),(.3,H,'lin')]; return keyed(k),dur_frames(k)
@clip('skill_recover')
def _():
    H=spec(**_cs(0,lean=30,h=(0,.16,-.2),head=(-10,0,0),armR=dict(sh=(92,6,0),el=6,**HOLD),armL=dict(sh=(92,-6,0),el=6,curl=40),legL=dict(th=(52,3,0),kn=56),legR=dict(th=(-34,6,0),kn=8,ft=12)))
    k=[(0,H,'sm'),(.5,combat_stance(0),'sm')]; return keyed(k),dur_frames(k)
@clip('knockback')
def _():
    A=spec(**_cs(0,lean=-26,h=(0,-.22,.04),head=(8,0,0),armR=dict(sh=(-20,50,0),el=40,curl=20),armL=dict(sh=(-10,60,0),el=40,curl=20),legL=dict(th=(30,6,0),kn=50,ft=20,flat=0),legR=dict(th=(-8,6,0),kn=36,flat=0)))
    k=[(0,combat_stance(0),'sm'),(.1,A,'snap'),(.4,A,'lin'),(.7,combat_stance(0),'sm')]; return keyed(k),dur_frames(k)
