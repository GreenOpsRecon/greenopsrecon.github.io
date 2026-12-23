"""Sintetizador en numpy: instrumentos, percusión y efectos. Todo se mezcla en un búfer CIRCULAR (lo que sobra al final vuelve al principio), así cada tema encadena sin corte."""
import numpy as np
from scipy.signal import lfilter, butter, sosfilt
SR=44100; TAU=2*np.pi
rng=np.random.default_rng(7)
def hz(m): return 440.0*2**((m-69)/12)
def tt(d): return np.arange(int(d*SR))/SR
def env(n,a,d,s,r,dur):
    """ADSR en segundos; dur = tiempo con la nota pulsada."""
    t=np.arange(n)/SR; e=np.where(t<a,t/max(a,1e-4),s+(1-s)*np.exp(-(t-a)/max(d,1e-4))); k=t>dur
    if k.any(): e0=e[np.argmax(k)]; e[k]=e0*np.exp(-(t[k]-dur)/max(r,1e-4)*4.0)
    e[-64:]*=np.linspace(1,0,min(64,n)); return e
def filt(x,f,kind='lowpass',o=2): return sosfilt(butter(o,np.clip(f,20,SR*.45)/(SR/2) if np.isscalar(f) else np.clip(f,20,SR*.45)/(SR/2),kind,output='sos'),x)
_wt={}
def saw(f,t,ph=0.0,bright=1.0):
    """Diente de sierra de banda limitada (tabla de armónicos según el tono)."""
    h=max(1,min(60,int(9000*bright/float(np.mean(f)))))
    if h not in _wt: x=np.arange(4096)/4096; _wt[h]=np.sum([np.sin(TAU*k*x)/k for k in range(1,h+1)],0)*.6
    p=(f*t+ph)%1.0 if np.isscalar(f) else (np.cumsum(f)/SR+ph)%1.0; return np.interp(p*4096,np.arange(4097),np.append(_wt[h],_wt[h][0]))
def vib(f,t,depth=.004,rate=5.2,delay=.25): return f*(1+depth*np.sin(TAU*rate*t)*np.clip((t-delay)/.3,0,1))
# --- instrumentos: (midi, duración s, intensidad) -> mono o estéreo (n,2)
def pad(m,d,v,bright=.35,a=.8,r=1.6,det=.006):
    n=int((d+r)*SR); t=np.arange(n)/SR; f=hz(m); L=np.zeros((n,2)); 
    for i,dt in enumerate((-det,-det*.4,det*.45,det)): s=saw(f*(1+dt),t,rng.random(),bright); g=(i+.5)/4; L[:,0]+=s*(1-g); L[:,1]+=s*g
    L=np.stack([filt(L[:,c],500+2600*bright) for c in (0,1)],1); return L*env(n,a,2.0,.8,r,d)[:,None]*v*.32
def choir(m,d,v,a=.35,r=.9,vow='a'):
    n=int((d+r)*SR); t=np.arange(n)/SR; x=np.zeros((n,2)); F={'a':((700,1.),(1150,.6),(2600,.25)),'o':((450,1.),(800,.5),(2500,.12)),'u':((320,1.),(700,.3),(2300,.06))}[vow]
    for i in range(5): s=saw(vib(hz(m)*(1+rng.normal(0,.0035)),t+rng.random(),.006,4.6+rng.random()),t,rng.random(),.6); g=(i+.5)/5; x[:,0]+=s*(1-g); x[:,1]+=s*g
    y=np.zeros_like(x)
    for f,g in F: y+=np.stack([filt(x[:,c],np.array([f*.82,f*1.2]),'bandpass',1) for c in (0,1)],1)*g
    return y*env(n,a,3.0,.85,r,d)[:,None]*v*.42
def strings(m,d,v,a=.06,r=.25,bright=.7):
    n=int((d+r)*SR); t=np.arange(n)/SR; x=np.zeros((n,2))
    for i in range(4): s=saw(vib(hz(m)*(1+rng.normal(0,.0025)),t,.0045,5.6+rng.random()*.6),t,rng.random(),bright); g=(i+.5)/4; x[:,0]+=s*(1-g); x[:,1]+=s*g
    x=np.stack([filt(filt(x[:,c],3800*bright+600),160,'highpass',1) for c in (0,1)],1); return x*env(n,a,.5,.75,r,d)[:,None]*v*.4
def brass(m,d,v,a=.05,r=.2):
    n=int((d+r)*SR); t=np.arange(n)/SR; f=vib(hz(m),t,.003,5.0); x=saw(f,t,0)+saw(f*1.003,t,.3)+.5*saw(f*.5,t,.1); lo=filt(x,650); hi=filt(x,2800); o=np.clip(t/(a*2.2),0,1)*np.exp(-t*.7); return np.tanh((lo*(1-.6*o)+hi*.75*o)*1.3)*env(n,a,.6,.7,r,d)*v*.38
def flute(m,d,v,a=.07,r=.18):
    n=int((d+r)*SR); t=np.arange(n)/SR; f=vib(hz(m),t,.007,5.1,.2); p=TAU*np.cumsum(f)/SR; b=filt(rng.normal(0,1,n),np.array([hz(m)*.9,min(hz(m)*2.6,15000)]),'bandpass',1)*.10; return (np.sin(p)+.28*np.sin(2*p)+.10*np.sin(3*p)+b)*env(n,a,.8,.8,r,d)*v*.42
def pluck(m,d,v,bright=.5,dec=.996):
    """Cuerda pulsada (Karplus-Strong)."""
    f=hz(m); N=SR/f-.5; L=int(N); fr=N-L; n=int(max(d,1.6)*SR); x=np.zeros(n); q=rng.uniform(-1,1,L+1); q=filt(q,900+9000*bright,'lowpass',1); x[:L+1]=q; g=dec**(220/f)*.5
    a=np.zeros(L+3); a[0]=1; a[L]-=g*(1-fr); a[L+1]-=g*(1-fr)+g*fr; a[L+2]-=g*fr; y=lfilter([1.0],a,x); return y/max(1e-6,np.abs(y).max())*env(n,.001,9,.9,.25,d+.6)*v*.55
def bell(m,d,v,ratio=3.51,ix=2.6,dec=1.4):
    n=int(dec*2.6*SR); t=np.arange(n)/SR; f=hz(m); return (np.sin(TAU*f*t+ix*np.exp(-t*5/dec)*np.sin(TAU*f*ratio*t))+.35*np.sin(TAU*f*2.0*t)*np.exp(-t*4))*np.exp(-t*2.2/dec)*np.clip(t/.003,0,1)*v*.33
def mallet(m,d,v):
    n=int(1.1*SR); t=np.arange(n)/SR; f=hz(m); return (np.sin(TAU*f*t)*np.exp(-t*5)+.45*np.sin(TAU*f*3.98*t)*np.exp(-t*16)+.2*np.sin(TAU*f*9.1*t)*np.exp(-t*40))*np.clip(t/.002,0,1)*v*.5
def bass(m,d,v,bright=.3,drive=1.0,a=.008,r=.08):
    n=int((d+r)*SR); t=np.arange(n)/SR; f=hz(m); x=saw(f,t,0)*.7+np.sin(TAU*f*t)*.8+saw(f*1.006,t,.4)*.4; e=env(n,a,.25,.65,r,d); lo=filt(x,220+260*bright); hi=filt(x,500+2600*bright); y=lo*.6+hi*np.exp(-t*7)*.8+hi*.25*bright; return np.tanh(y*e*1.2*drive)*v*.55
def sub(m,d,v):
    n=int((d+.3)*SR); t=np.arange(n)/SR; return (np.sin(TAU*hz(m)*t)+.18*np.sin(TAU*2*hz(m)*t))*env(n,.03,2,.9,.3,d)*v*.5
def lead(m,d,v,bright=.6,a=.015,r=.15):
    n=int((d+r)*SR); t=np.arange(n)/SR; f=vib(hz(m),t,.006,5.4,.18); x=saw(f*.997,t,0,bright)+saw(f*1.004,t,.3,bright)+.6*np.sign(np.sin(TAU*np.cumsum(f)/SR))*.4; return np.tanh(filt(x,900+4200*bright)*.9)*env(n,a,.7,.75,r,d)*v*.3
def grit(m,d,v,r=.06):
    """Acorde de quinta distorsionado (muro de guitarra sintético)."""
    n=int((d+r)*SR); t=np.arange(n)/SR; L=[]
    for k in (0,1): x=sum(saw(hz(m+o)*(1+rng.normal(0,.002)),t,rng.random(),.8) for o in (0,7,12)); L.append(filt(filt(np.tanh(filt(x,1700)*2.6),3400),90,'highpass'))
    return np.stack(L,1)*env(n,.004,.4,.8,r,d)[:,None]*v*.24
# --- percusión
def kick(v,f0=48,p=130,dec=.32,click=.3): n=int(.55*SR); t=np.arange(n)/SR; return (np.sin(TAU*(f0*t+p*(1-np.exp(-t*32))/32))*np.exp(-t/dec*3)+click*filt(rng.normal(0,1,n),3500,'highpass')*np.exp(-t*220))*v*.95
def snare(v,tone=190,dec=.17,br=1.0): n=int(.4*SR); t=np.arange(n)/SR; return (np.sin(TAU*tone*t*(1-.12*t))*np.exp(-t*26)*.7+filt(rng.normal(0,1,n),np.array([1300,9500]),'bandpass',1)*np.exp(-t/dec*2.6)*.75*br)*v*.65
def hat(v,dec=.045,f=7500): n=int(max(.08,dec*5)*SR); t=np.arange(n)/SR; return filt(rng.normal(0,1,n),f,'highpass')*np.exp(-t/dec)*v*.32
def shaker(v): n=int(.12*SR); t=np.arange(n)/SR; return filt(rng.normal(0,1,n),np.array([4500,11000]),'bandpass',1)*np.sin(np.pi*np.clip(t/.09,0,1))**2*v*.3
def tom(v,f=90,dec=.4): n=int((dec+.4)*SR); t=np.arange(n)/SR; return (np.sin(TAU*(f*t+f*.35*(1-np.exp(-t*18))/18))*np.exp(-t/dec*2.6)+filt(rng.normal(0,1,n),1400)*np.exp(-t*55)*.45)*v*.8
def taiko(v,f=62): return tom(v,f,.75)*1.05
def dum(v): return tom(v,98,.28)
def tek(v): n=int(.12*SR); t=np.arange(n)/SR; return (np.sin(TAU*620*t)*np.exp(-t*60)*.5+filt(rng.normal(0,1,n),np.array([1800,7000]),'bandpass',1)*np.exp(-t*65))*v*.55
def anvil(v,f=830): n=int(1.1*SR); t=np.arange(n)/SR; return sum(np.sin(TAU*f*q*t+i)*np.exp(-t*(5+i*2.4))/(1+i*.6) for i,q in enumerate((1,2.76,5.4,8.93,1.51)))*v*.26
def clap(v): n=int(.25*SR); t=np.arange(n)/SR; e=sum(np.exp(-np.clip(t-o,0,9)*(120 if o<.02 else 22))*(t>=o) for o in (0,.011,.022)); return filt(rng.normal(0,1,n),np.array([900,6000]),'bandpass',1)*e*v*.45
def cym(v,dec=1.6): n=int(dec*2*SR); t=np.arange(n)/SR; return np.stack([filt(rng.normal(0,1,n),3800,'highpass')*np.exp(-t/dec*2.2) for _ in (0,1)],1)*v*.26
def swell(d,v,f0=300,f1=6000): n=int(d*SR); t=np.arange(n)/n; x=rng.normal(0,1,n); lo=filt(x,f0*3); hi=filt(x,np.array([f1*.3,f1]),'bandpass',1); return (lo*(1-t)+hi*t)*t**2.5*v*.4
class Mix:
    """Pista circular de `beats` pulsos a `bpm`, con envíos a reverberación y eco."""
    def __init__(s,bpm,beats): s.b=60/bpm; s.n=int(round(beats*s.b*SR)); s.beats=beats; s.dry=np.zeros((s.n,2)); s.wet=np.zeros((s.n,2)); s.ech=np.zeros((s.n,2))
    def put(s,x,beat,pan=0.0,rev=.2,eco=0.0,gain=1.0):
        if x.ndim==1: x=np.stack([x*np.sqrt((1-pan)/2)*1.414,x*np.sqrt((1+pan)/2)*1.414],1)*.8
        i=int(round(beat*s.b*SR)); ix=(i+np.arange(len(x)))%s.n; x=x*gain
        np.add.at(s.dry,ix,x)
        if rev: np.add.at(s.wet,ix,x*rev)
        if eco: np.add.at(s.ech,ix,x*eco)
    def out(s,room=2.6,damp=4200,echo=.75,fb=.42,duck=None):
        F=np.fft.rfft; I=lambda q:np.fft.irfft(q,s.n)
        n=min(s.n,int(room*1.4*SR)); t=np.arange(n)/SR; w=s.wet.copy(); e=np.zeros_like(w); d=int(echo*s.b*SR); g=1.0; q=s.ech
        for k in range(1,8): g*=fb if k>1 else .6; e+=np.roll(q[:,::-1] if k%2 else q,d*k,0)*g
        w+=e*.35; r=np.zeros_like(w)
        for c in (0,1): ir=np.zeros(s.n); q=np.random.default_rng(100+c).normal(0,1,n)*np.exp(-t/room*6.0)*np.clip(t/.012,0,1); ir[:n]=filt(q,damp,'lowpass',1); ir/=np.sqrt((ir**2).sum()); r[:,c]=I(F(w[:,c])*F(ir))
        y=s.dry+r*1.15+e
        return y
def master(y,rms=.13,ceil=.89):
    """Sube al nivel pedido y limita los picos con un compresor suave (circular)."""
    f=np.fft.rfftfreq(len(y),1/SR); eq=(1-np.exp(-(f/30)**4))*(np.clip(f,45,7000)/500)**.33   # sin subsónicos y con inclinación hacia agudos: se entiende también en el altavoz de un móvil
    y=np.stack([np.fft.irfft(np.fft.rfft(y[:,c])*eq,len(y)) for c in (0,1)],1)
    y*=rms/np.sqrt((y**2).mean()); return np.tanh(y/ceil*.95)*ceil
