#!/usr/bin/env python3
"""Efectos de sonido originales de PROJECT ECLIPSE -> assets/sfx/<id>.wav (mono, 32 kHz). Uso: python3 tools/audio/sfx.py. Los ids se usan en scripts/core/sfx.gd (Sfx.play)."""
import os, sys, wave, numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import synth as S
from synth import SR, TAU, filt, saw
from scipy.signal import resample_poly
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','sfx'); R=np.random.default_rng(3)
T=lambda d:np.arange(int(d*SR))/SR
N=lambda d:R.normal(0,1,int(d*SR))
bp=lambda x,a,b,o=1:filt(x,np.array([a,b]),'bandpass',o)
dec=lambda t,k:np.exp(-t*k)
def add(*L):
    n=max(int(o*SR)+len(x) for o,x in L); y=np.zeros(n)
    for o,x in L: i=int(o*SR); y[i:i+len(x)]+=x
    return y
def chirp(d,f0,f1,k=1.0,wav=np.sin): t=T(d); f=f0*(f1/f0)**((t/d)**k); return wav(TAU*np.cumsum(f)/SR)
def sweep(d,f0,f1,q=.5,peak=.4):
    """Silbido: ruido por un filtro que barre de f0 a f1."""
    x=N(d); n=len(x); y=np.zeros(n); B=512; w=np.hanning(2*B); t=np.arange(n)/n
    x=np.append(x,np.zeros(2*B)); y=np.zeros(n+2*B)
    for i in range(0,n,B): c=f0*(f1/f0)**(i/n); F=np.fft.rfft(x[i:i+2*B]*w); f=np.fft.rfftfreq(2*B,1/SR); y[i:i+2*B]+=np.fft.irfft(F*np.exp(-(np.log(np.maximum(f,20)/c)/q)**2))
    y=y[:n]; return y/np.abs(y).max()*np.where(t<peak,(t/peak)**1.6,((1-t)/(1-peak))**1.4)
def ring(d,fs,k=9,det=.002): t=T(d); return sum((np.sin(TAU*f*t)+.6*np.sin(TAU*f*(1+det)*t))*dec(t,k*(1+i*.45))/(1+i*.5) for i,f in enumerate(fs))
def thump(d,f=70,p=120,k=11): t=T(d); return np.sin(TAU*(f*t+p*(1-np.exp(-t*30))/30))*dec(t,k)
def crack(d,a,b,k): return bp(N(d),a,b)*dec(T(d),k)*2.2
def growl(d,f0,f1,rough=38,form=(420,1100),br=.4,shape=.35):
    t=T(d); f=f0*(f1/f0)**(t/d)*(1+.04*np.sin(TAU*7*t)); x=saw(f,t,0,.8)*(1+.7*np.sin(TAU*rough*t+2*np.sin(TAU*11*t)))+br*N(d); e=np.sin(np.pi*np.clip(t/d,0,1)**shape)**.8; return np.tanh((bp(x,form[0]*.7,form[0]*1.4)*1.6+bp(x,form[1]*.75,form[1]*1.3)+filt(x,240)*.8)*1.6)*e
def chitter(d,f,n,k=70): return add(*[(i*d/n*R.uniform(.85,1.1),bp(N(.03),f*R.uniform(.8,1.3),f*1.9)*dec(T(.03),k*2)*R.uniform(.5,1)*3+.4*chirp(.03,f*1.2,f*.7)*dec(T(.03),k)) for i in range(n)])
def servo(d,f0,f1): t=T(d); f=f0+(f1-f0)*t/d; return np.tanh(saw(f,t,0,.6)*1.5+.5*np.sign(np.sin(TAU*np.cumsum(f*2.01)/SR)))*.5*np.sin(np.pi*t/d)**.5
def swish(d,a,b,body=0,met=None,peak=.38):
    y=sweep(d,a,b,.55,peak)
    if body: y=add((0,y),(0,sweep(d,a*.35,b*.3,.5,peak)*body))
    if met: y=add((0,y),(d*.22,ring(d*1.4,met,14)*.10))
    return y
K={}
# -- armas
K['swing_sword']=swish(.24,900,3200,.4,(2100,3370)); K['swing_dagger']=swish(.15,1800,5600,.15,(3900,5200)); K['swing_spear']=swish(.22,1300,2600,.5); K['swing_scythe']=swish(.36,420,2000,.9,(1300,2050)); K['swing_whip']=add((0,swish(.2,700,4200,.3)),(.19,crack(.07,2500,12000,70)*1.4)); K['swing']=swish(.22,700,2400,.4)
K['shot']=add((0,chirp(.16,1900,240,.45)*dec(T(.16),18)*.8),(0,crack(.09,1800,9000,45)),(0,thump(.14,90,160,24)*.8)); K['shot_big']=add((0,chirp(.5,900,70,.5)*dec(T(.5),7)),(0,crack(.3,500,6000,12)),(0,thump(.55,46,150,6)*1.2))
K['hit']=add((0,thump(.16,95,150,26)),(0,crack(.12,900,5200,42)*.8)); K['hit_blade']=add((0,crack(.1,2200,9000,50)),(0,thump(.15,110,170,28)*.8),(.004,ring(.16,(2600,4150),26)*.14)); K['hit_blunt']=add((0,thump(.24,62,170,15)*1.1),(0,crack(.14,400,2600,32)))
K['crit']=add((0,thump(.32,58,200,11)),(0,crack(.16,1500,9500,26)),(.01,ring(.4,(1760,2640,3520),9)*.22),(.0,chirp(.12,3200,900)*dec(T(.12),24)*.25)); K['heavy']=add((0,thump(.42,44,170,8)*1.1),(0,crack(.24,250,3200,16)),(.03,swish(.24,300,900)*.4))
K['parry']=add((0,ring(.6,(1870,2810,4230,5600),7)*.34),(0,crack(.05,3000,11000,80))); K['draw']=add((0,swish(.26,1200,4800,.2,(2900,4300),.6)),(.1,ring(.35,(2350,3530),11)*.14)); K['sheath']=add((0,swish(.2,3800,1000)),(.17,crack(.05,1200,5200,80)*.7),(.17,thump(.08,180,60,45)*.5))
K['ready']=add((0,chirp(.3,520,1560,.6)*dec(T(.3),8)*.4),(.12,ring(.5,(1568,2349),8)*.24)); K['charge']=chirp(.5,130,420,.8,lambda p:np.tanh(np.sin(p)+.5*np.sin(2.01*p)))*np.sin(np.pi*T(.5)/.5)**.7*.5
K['skill']=add((0,sweep(.5,300,4200,.6,.25)),(0,thump(.5,55,160,7)*.8),(.03,ring(.7,(880,1320,1980),6)*.2)); K['ult']=add((0,sweep(.9,200,5200,.7,.75)*.8),(0,chirp(.95,90,520,1.3,lambda p:np.tanh(1.5*np.sin(p)+np.sin(1.5*p)))*(T(.95)/.95)**1.5*.5),(.82,ring(.9,(1175,1760,2640),5)*.3)); K['ultboom']=add((0,thump(1.3,36,200,3.2)*1.3),(0,crack(1.1,120,3400,4.5)),(0,crack(.2,2500,11000,18)*.8),(.05,ring(1.2,(587,880,1175),4)*.18))
# -- protagonista
K['dodge']=add((0,swish(.26,400,1700,.6)),(.13,crack(.09,300,1400,40)*.4)); K['jump']=swish(.18,350,1200,.3); K['land']=add((0,thump(.2,72,110,20)),(0,crack(.12,250,1900,34)*.7)); K['slam']=add((0,thump(.7,38,190,5)*1.2),(0,crack(.5,160,2600,8)),(.05,crack(.4,900,5000,9)*.3)); K['hurt']=add((0,thump(.2,120,120,18)),(0,crack(.13,500,3400,30)*.7),(.01,growl(.2,190,120,60,(600,1500),.2)*.4)); K['shield']=add((0,ring(.5,(990,1485,1980),7)*.3),(0,crack(.08,2500,8000,45)*.4)); K['heal']=add(*[(i*.07,ring(.6,(f,f*2),6)*.22) for i,f in enumerate((660,880,1100,1320))]); K['low']=add((0,thump(.2,55,60,14)),(.22,thump(.2,50,50,16)*.7))
for n,(a,b,k,g) in {'metal':(1400,5200,60,.5),'grass':(900,3800,34,.55),'sand':(500,2400,30,.6),'snow':(1100,2600,26,.7),'stone':(700,3000,55,.6)}.items(): K['step_'+n]=add((0,bp(N(.11),a,b)*dec(T(.11),k)*np.clip(T(.11)/.006,0,1)*g),(0,thump(.07,95 if n!='metal' else 180,40,52)*.5),*([(.0,ring(.12,(740,1210),34)*.12)] if n=='metal' else [(.028,bp(N(.07),a*1.3,b*1.2)*dec(T(.07),48)*g*.6)] if n in('snow','grass','sand') else []))
# -- criaturas: <voz>_{a: alerta, g: golpe, m: muerte}
K['insecto_a']=add((0,chitter(.42,2400,13)),(.05,growl(.4,170,260,55,(1500,2900),.5)*.5)); K['insecto_g']=add((0,chitter(.16,2900,5)),(0,swish(.2,1100,3600)*.8)); K['insecto_m']=add((0,growl(.55,420,90,44,(1300,2700),.6)),(.1,chitter(.6,1700,11)*.8))
K['bestia_a']=growl(.7,78,120,32,(420,1000),.35); K['bestia_g']=growl(.3,130,82,42,(560,1300),.4,.5); K['bestia_m']=growl(.85,140,46,30,(400,900),.35,.3)
K['maquina_a']=add((0,servo(.18,300,620)),(.2,servo(.22,620,840)),(.02,ring(.3,(1480,),10)*.2)); K['maquina_g']=add((0,servo(.2,700,240)),(.06,crack(.1,1200,6000,40)*.6)); K['maquina_m']=add((0,servo(.7,640,70)*1.2),(.1,crack(.12,1500,8000,26)),(.32,crack(.3,300,4000,12)),(.32,thump(.5,55,140,8)))
K['piedra_a']=add((0,growl(.8,48,66,18,(230,600),.8)),(.1,crack(.5,150,900,6)*.5)); K['piedra_g']=add((0,growl(.35,70,44,22,(260,640),.8,.5)),(.1,thump(.3,50,80,12)*.6)); K['piedra_m']=add((0,growl(.7,64,34,16,(230,560),.9)),*[(R.uniform(.1,.8),crack(.18,220,2200,22)*R.uniform(.5,1)) for _ in range(8)],(.5,thump(.6,42,90,6)))
t=T(.7); K['espiritu_a']=(np.sin(TAU*np.cumsum(620+160*np.sin(TAU*3.1*t)+80*t)/SR)+.5*np.sin(TAU*np.cumsum(931+200*np.sin(TAU*2.3*t))/SR))*np.sin(np.pi*t/.7)*.35+sweep(.7,700,2600,.4,.5)*.3; K['espiritu_g']=add((0,chirp(.3,1500,420)*dec(T(.3),8)*.4),(0,sweep(.3,2600,700,.5,.2)*.7)); K['espiritu_m']=add((0,chirp(.9,980,130,1.2)*np.sin(np.pi*T(.9)/.9)**.6*.45),(0,sweep(.9,3200,300,.6,.3)*.6),(.05,ring(.9,(784,1175),5)*.15))
K['hongo_a']=add((0,growl(.4,95,170,14,(500,900),.7)*.7),(.1,crack(.35,800,3000,9)*.4)); K['hongo_g']=add((0,thump(.2,150,-60,18)),(.02,sweep(.32,900,2600,.6,.2)*.8)); K['hongo_m']=add((0,thump(.4,120,-70,8)),(.05,crack(.6,600,3400,6)*.7),(.12,growl(.4,150,60,12,(420,800),.8)*.6))
K['rugido']=add((0,growl(1.7,62,96,27,(360,950),.45,.4)*1.1),(0,growl(1.7,41,60,19,(210,620),.6,.4)),(.1,crack(1.4,150,1800,2.2)*.35)); K['jefe_m']=add((0,growl(1.6,110,34,24,(330,860),.5,.3)),(.9,thump(1.5,34,170,2.8)*1.3),(.9,crack(1.3,120,3000,3.2)))
K['disparo_e']=add((0,chirp(.24,760,260,.6,lambda p:np.sin(p)+.4*np.sin(1.5*p))*dec(T(.24),11)*.6),(0,crack(.12,700,3600,30)*.5)); K['aviso']=add((0,ring(.16,(880,1320),16)*.3),(.11,ring(.2,(1175,1760),13)*.3)); K['estalla']=add((0,thump(.6,46,170,6.5)*1.1),(0,crack(.5,200,4200,8)))
# -- mundo
K['puerta']=add((0,sweep(.36,500,1900,.5,.3)*.7),(0,servo(.32,190,330)*.35),(.3,crack(.06,400,2200,60)*.6),(.3,thump(.12,85,60,30)*.7)); K['puerta_c']=add((0,sweep(.3,1700,450,.5,.6)*.6),(0,servo(.26,320,180)*.3),(.25,thump(.18,70,90,22)),(.25,crack(.07,300,2600,50)*.7)); K['cofre']=add((0,crack(.06,900,4200,60)),(.05,sweep(.4,600,2600,.5,.5)*.5),(.22,ring(.8,(1047,1568,2093),6)*.24)); K['veta']=add((0,crack(.09,1500,8000,45)),(0,ring(.3,(2210,3340,4870),14)*.25),(0,thump(.12,140,80,30)*.6)); K['sello']=add((0,ring(.9,(330,495,742),4)*.3),(0,crack(.7,250,3600,5)*.8),(0,thump(.8,48,140,5)))
K['portal']=add((0,sweep(1.1,250,3600,.6,.7)*.7),(0,chirp(1.1,110,440,1.2,lambda p:np.sin(p)+.5*np.sin(1.503*p))*np.sin(np.pi*T(1.1)/1.1)*.35)); K['alarma']=add(*[(i*.32,chirp(.26,620,930,.7,lambda p:np.tanh(2*np.sin(p)))*np.sin(np.pi*T(.26)/.26)**.4*.4) for i in range(3)]); K['coge']=add((0,ring(.2,(1568,),16)*.3),(.05,ring(.26,(2349,),13)*.3)); K['coge2']=add(*[(i*.06,ring(.5,(f,f*1.5),8)*.24) for i,f in enumerate((1047,1319,1568,2093))])
# -- interfaz
K['ui']=ring(.07,(1250,1875),55)*.3; K['ui_ok']=add((0,ring(.12,(880,),26)*.3),(.055,ring(.2,(1320,1980),18)*.3)); K['ui_no']=add((0,ring(.12,(330,495),22)*.35),(.09,ring(.2,(247,370),16)*.35)); K['ui_abre']=add((0,sweep(.22,700,3000,.5,.6)*.4),(.08,ring(.3,(660,990),13)*.22)); K['ui_cierra']=add((0,sweep(.2,2600,600,.5,.3)*.4),(.02,ring(.18,(740,),18)*.2)); K['ui_equipa']=add((0,crack(.05,1500,7000,70)),(.03,ring(.3,(1397,2093),13)*.22),(0,thump(.1,130,70,36)*.7)); K['ui_forja']=add((0,crack(.08,1800,9000,45)),(0,ring(.9,(930,2567,4980),7)*.32),(.0,thump(.2,85,90,20)),(.34,crack(.06,1800,9000,50)*.6),(.34,ring(.8,(990,2730),7)*.24)); K['ui_compra']=add((0,ring(.18,(1976,2960),20)*.25),(.07,ring(.4,(2637,3950),11)*.25)); K['radio']=add((0,crack(.05,1500,4000,60)*.6),(.03,ring(.1,(1046,),24)*.25),(.1,ring(.14,(1396,),22)*.25)); K['voz']=ring(.045,(520,780),60)*.3
K['nivel']=add(*[(i*.09,ring(.9,(f,f*2,f*3),5)*.24) for i,f in enumerate((523,659,784,1047))]); K['gana']=add(*[(o,S.brass(m,d,.9)[:int((d+.25)*SR)]) for o,m,d in ((0,62,.16),(.18,66,.16),(.36,69,.16),(.54,74,1.0),(.54,69,1.0),(.54,66,1.0))],(.54,S.cym(.5)[:,0]*.5),(.54,ring(1.2,(1175,1760),4)*.12)); K['pierde']=add(*[(o,S.strings(m,d,1.0,a=.05)[:,0]) for o,m,d in ((0,62,.45),(.45,61,.45),(.9,57,1.2),(.9,50,1.2))])
t=T(1.6); K['piano']=sum(np.sin(TAU*330*n*(1+.0004*n*n)*t)*np.exp(-t*(2.2+1.5*n))/n**1.4 for n in range(1,9))*np.minimum(1,t/.004)*.5   # una nota (Mi4): el juego cambia el tono
os.makedirs(OUT,exist_ok=True); tot=0
for k,x in K.items():
    x=resample_poly(x,320,441); e=np.abs(x); x=x/e.max()*.9; w=np.sqrt(np.convolve(x**2,np.ones(1600)/1600,'same').max()); x*=min(1.0,.30/w)   # sonoridad pareja: ninguno tapa a los demás
    n=len(x); f=int(.006*32000); x[-f:]*=np.linspace(1,0,f); assert np.isfinite(x).all(),k
    with wave.open(os.path.join(OUT,k+'.wav'),'wb') as h: h.setnchannels(1); h.setsampwidth(2); h.setframerate(32000); h.writeframes((x*32000).astype('<i2').tobytes())
    tot+=n*2
print(len(K),'efectos',round(tot/1e6,2),'MB')
