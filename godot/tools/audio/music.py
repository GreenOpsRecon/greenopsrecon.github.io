#!/usr/bin/env python3
"""Banda sonora original de PROJECT ECLIPSE. Uso: python3 tools/audio/music.py [tema…]  -> assets/music/<tema>.mp3 (capa base) y <tema>_c.mp3 (capa de combate, mismo compás y longitud).
Todos los temas comparten un motivo (EC) transformado según la escala de cada mundo. El audio lleva PAD segundos de más por cada lado (continuación periódica) para encadenar sin corte: bucle = [PAD, PAD+largo]."""
import os, sys, json, subprocess, numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import synth as S
from synth import Mix
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','music'); PAD=.2
SC={'dor':[0,2,3,5,7,9,10],'min':[0,2,3,5,7,8,10],'phr':[0,1,3,5,7,8,10],'phd':[0,1,4,5,7,8,10],'har':[0,2,3,5,7,8,11],'lyd':[0,2,4,6,7,9,11],'loc':[0,1,3,5,6,8,10]}
EC='1:2 5:1 6:1 5:1.5 3:.5 2:2 1:2 3:1 4:1 2:4'   # motivo del Eclipse: subida a la quinta y caída que no resuelve
def deg(root,sc,d): d-=1; return root+SC[sc][d%7]+12*(d//7)
def notes(txt):
    """"grado[#|b][+|-]:pulsos" separados por espacios; '.' = silencio; + y - cambian de octava."""
    t=0.0; o=[]
    for w in txt.split():
        a,_,l=w.partition(':'); l=float(l or 1)
        if a!='.':
            k=12*(a.count('+')-a.count('-'))+a.count('#')-a.count('b'); o.append((t,int(a.strip('+-#b')),k,l))
        t+=l
    return o,t
class Song:
    def __init__(s,bpm,bars,root,sc,meter=4): s.B=Mix(bpm,bars*meter); s.C=Mix(bpm,bars*meter); s.root=root; s.sc=sc; s.m=meter; s.bars=bars; s.b=60/bpm; s.R=np.random.default_rng(bpm*100+root)
    def mel(s,mx,ins,txt,bar,oct=0,v=.8,pan=0.,rev=.35,eco=.0,leg=.95,sc=None,**k):
        for t,d,q,l in notes(txt)[0]: mx.put(ins(deg(s.root,sc or s.sc,d)+q+12*oct,l*s.b*leg,v*s.R.uniform(.88,1.06),**k),bar*s.m+t,pan,rev,eco)
    def chord(s,mx,ins,ds,bar,beats,oct=0,v=.6,rev=.4,spread=.0,**k):
        for i,d in enumerate(ds): mx.put(ins(deg(s.root,s.sc,d)+12*oct,beats*s.b,v,**k),bar*s.m+i*spread,(i/(max(1,len(ds)-1))-.5)*.8,rev)
    def drum(s,mx,fn,pat,bar,bars,v=1.,pan=0.,rev=.08,step=.25,hum=.05,**k):
        """Patrón por pasos: x golpe, o suave, X acento, ? a veces."""
        L=len(pat.replace(' ',''))
        P=pat.replace(' ',''); n=int(round(bars*s.m/step))
        for i in range(n):
            c=P[i%L]
            if c=='-' or (c=='?' and s.R.random()<.55): continue
            g={'x':.8,'o':.4,'X':1.05,'?':.45}[c]*v*s.R.uniform(.9,1.06); mx.put(fn(g,**k),bar*s.m+i*step+s.R.uniform(0,hum*.1),pan+s.R.uniform(-.06,.06),rev)
    def arp(s,mx,ins,ds,bar,bars,step=.5,oct=0,v=.5,rev=.35,eco=0.,acc=None,wid=.5,**k):
        for i in range(int(round(bars*s.m/step))):
            d=ds[i%len(ds)]
            if d is None: continue
            mx.put(ins(deg(s.root,s.sc,d)+12*oct,step*s.b*.95,v*(1.25 if acc and i%acc==0 else s.R.uniform(.7,.95)),**k),bar*s.m+i*step,np.sin(i*1.7)*wid,rev,eco)
# ---- temas -------------------------------------------------------------------------------------------------------------------------------------------------
def ship():   # nave: calma en órbita. Re dórico, 74 ppm
    s=Song(74,24,50,'dor'); B=s.B; P=[[1,3,5,9],[4,6,8,12],[7,9,11,13],[1,5,7,10],[6,8,10,12],[4,8,10,13],[2,4,6,9],[5,7,9,11]]
    for i in range(12): c=P[i%8]; s.chord(B,S.pad,c,i*2,8,0,.42,.5,bright=.24+.1*(i%4)/3); B.put(S.sub(deg(38,'dor',c[0])if c[0]<6 else deg(26,'dor',c[0]),7.4*s.b,.55),i*8,0,.05)
    for i in range(24):
        if 4<=i: c=P[(i//2)%8]; s.arp(B,S.mallet,[c[0],c[2],c[1]+7,c[3],c[2],c[1]+7,None,c[3]],i,1,.5,1,.20 if i<12 or i>19 else .27,.55,.45)
    for b,o in ((4,2),(12,1)): s.mel(B,S.bell if o==2 else S.flute,EC,b,o,.6,.15,.6,.4)
    s.mel(B,S.bell,'9:3 8:1 7:2 5:2 6:3 5:1 4:4',16,1,.34,-.25,.6,.5); s.mel(B,S.flute,'5:2 7:1 8:1 9:3 7:1 8:4 . . . .',20,1,.52,.2,.55,.3)
    for i in range(0,24,4): B.put(S.swell(4*s.b,.18),i*4+12,(-1)**(i//4)*.4,.6)
    s.drum(B,S.kick,'x--- ---- ---- ----',8,14,.32,f0=44,click=.05); s.drum(B,S.shaker,'--o- --x-',8,14,.45,.35,.2); return s
def z1():     # Plaza del Eclipse: corrupción, pulso orgánico. Do# locrio/frigio, 88 ppm
    s=Song(88,24,49,'phr'); B,C=s.B,s.C
    for i in range(6): c=[[1,5,8],[1,5,9],[1,6,8],[2,5,9],[1,5,8],[7-7,3,9]][i]; c=[q if q>0 else 7 for q in c]; s.chord(B,S.pad,c,i*4,16,-1,.5,.45,bright=.2,det=.014); s.chord(B,S.choir,[c[1],c[2]],i*4+2,8,0,.26,.7,vow='o',a=1.4,r=2.)
    s.drum(B,S.kick,'x-o- ---- ---- ---- ---- --?- ---- ----',0,24,.5,f0=40,click=.03,dec=.42)
    s.arp(B,S.pluck,[1,None,None,2,None,8,None,None,1,None,5,None,None,None,9,None],2,22,.25,1,.26,.5,.55,bright=.2,wid=.7)
    s.mel(B,S.bell,EC,8,1,.36,-.2,.7,.5,sc='loc',ratio=2.41,ix=4.2); s.mel(B,S.flute,'8:3 9:1 8:2 6:2 5:3 6:1 5:4',16,0,.34,.25,.6,.35)
    for i in range(0,24,2): B.put(S.swell(2*s.b,.16,200,3000),i*4+6+s.R.integers(0,2),s.R.uniform(-.8,.8),.7)
    for i in (5,11,15,21): B.put(S.bell(37+s.R.integers(0,6),1,.35,1.41,6.,2.2),i*4+2.5,s.R.uniform(-.6,.6),.8,.5)
    s.arp(C,S.bass,[1,1,None,1,2,None,1,None,1,1,None,1,5,None,3,2],0,24,.25,-1,.62,.04,bright=.5,drive=1.6,acc=4)
    s.drum(C,S.kick,'X--- --x- x--- --o-',0,24,.85); s.drum(C,S.snare,'---- X--- ---- X--o',0,24,.62,0,.18); s.drum(C,S.hat,'x-ox x-ox',0,24,.55,.3); s.drum(C,S.tom,'---- ---- ---- --xX ---- ---x --x- -x-x',4,20,.5,-.3,.2,f=78)
    for b in (4,12,20): s.mel(C,S.strings,'1:.5 1:.5 2:.5 1:.5 5:.5 5:.5 6:.5 5:.5 '*2,b,1,.3,-.3,.3,leg=.6); s.mel(C,S.strings,'8:.5 8:.5 9:.5 8:.5 6:.5 6:.5 5:.5 3:.5 '*2,b+2,1,.3,.3,.3,leg=.6)
    for b in (0,8,16): C.put(S.cym(.6),b*4,0,.3); s.mel(C,S.brass,'1:3 2:1 1:4 5:3 6:1 5:4',b,-1,.55,.1,.3)
    return s
def z2():     # Bosque de las Ruinas: madera, cuerdas pulsadas y flauta. Mi dórico, 96 ppm
    s=Song(96,28,52,'dor'); B,C=s.B,s.C; P=[[1,5,8,10],[7,9,11,14],[4,8,11,13],[1,5,9,10],[6,8,10,13],[3,7,10,12],[4,6,8,11]]
    for i in range(14): c=P[i%7]; s.chord(B,S.pad,c[:3],i*2,8,0,.3,.45,bright=.2); B.put(S.sub(deg(28,'dor',c[0]),7*s.b,.5),i*8,0,.05); s.arp(B,S.pluck,[c[0],c[1],c[2],c[1],c[3],c[2],c[1],c[2]],i*2,2,.5,0,.42,.35,.15,bright=.35,wid=.45,acc=8)
    s.arp(B,S.mallet,[8,None,10,None,12,None,None,9,None,11,None,8],4,24,.5,1,.17,.5,.4,wid=.8)
    s.mel(B,S.flute,EC,4,1,.55,.12,.5,.25); s.mel(B,S.flute,'5:1.5 6:.5 8:2 9:1 8:1 6:2 5:1.5 4:.5 3:1 4:1 2:4',8,1,.52,.12,.5,.25)
    s.mel(B,S.pluck,'8:.5 9:.5 10:1 12:2 10:1 9:1 8:2 6:.5 8:.5 9:1 8:2 5:4',14,1,.4,-.25,.45,.4,bright=.6); s.mel(B,S.flute,'10:1.5 9:.5 8:1 6:1 8:3 5:1 6:1.5 5:.5 4:1 2:1 1:4',20,1,.5,.1,.5,.3)
    s.drum(B,S.shaker,'o-x- o-xo',2,26,.45,.4,.15); s.drum(B,S.tom,'x--- ---- --o- ---- ---- ---- o--- ----',4,24,.32,-.25,.3,f=110)
    s.drum(C,S.taiko,'X--x --x- X-x- x--x',0,28,.62,-.1,.22); s.drum(C,S.tek,'--x- -x-x --x- xx-x',0,28,.4,.35,.15); s.drum(C,S.kick,'X--- ---- X--- ----',0,28,.6); s.drum(C,S.shaker,'xoxo xoxX',0,28,.5,-.4)
    for i in range(14): c=P[i%7]; s.arp(C,S.strings,[c[0],c[0],c[1],c[0],c[2],c[0],c[1],c[0]],i*2,2,.25,0,.27,.25,wid=.3,acc=4,r=.08); s.arp(C,S.bass,[c[0],None,c[0],None,None,c[0],None,c[0]],i*2,2,.5,-2 if c[0]>4 else -1,.5,.04,bright=.3)
    for b in (0,14): C.put(S.cym(.5),b*4,0,.3); s.mel(C,S.brass,'5:2 6:1 5:1 3:4 4:2 3:1 2:1 1:4',b+4,0,.42,.15,.35)
    return s
def z3():     # Sahir: laúd, darbuka y viento. Re frigio dominante, 104 ppm
    s=Song(104,28,50,'phd'); B,C=s.B,s.C
    for i in range(7): s.chord(B,S.pad,[1,5,8] if i%3!=2 else [2,6,9],i*4,16,-1,.4,.4,bright=.16)
    O=lambda m,d,v,**k:S.pluck(m,d,v,.7,.990)
    s.mel(B,O,'1:.5 1:.25 2:.25 3:1 . 2:.5 1:.5 . 3:.5 4:.5 5:1 4:.25 3:.25 2:.5 3:2 . 5:.5 6:.5 5:.5 4:.5 3:1 4:.5 3:.25 2:.25 1:2 . . .',2,1,.6,-.12,.35,.2)
    s.mel(B,O,EC,8,1,.6,.1,.35,.25); s.mel(B,O,'8:.75 9:.25 8:.5 7:.5 6:1 5:1 6:.5 5:.5 4:.5 3:.5 4:1 . 5:.5 4:.25 3:.25 2:1 3:.5 2:.5 1:3 . . .',12,1,.58,-.1,.35,.2)
    s.mel(B,S.flute,'5:3 6:.5 5:.5 4:1 3:3 2:1 3:.5 2:.5 1:6 . .',18,1,.42,.25,.6,.35); s.mel(B,O,'1:.5 3:.5 5:.5 8:.5 9:1 8:1 7:.5 8:.25 7:.25 6:1 5:2 4:.5 5:.25 4:.25 3:1 2:1 1:1 . . . .',23,1,.55,0,.35,.25)
    s.drum(B,S.dum,'x--- --x- x--- ----',2,26,.42,0,.12); s.drum(B,S.tek,'---o x--o --o- x-o?',2,26,.34,.3,.15)
    for i in range(0,28,4): B.put(S.swell(5*s.b,.3,250,5200),i*4+8,(-1)**(i//4)*.6,.5)
    s.drum(C,S.dum,'X--x --X- X-x- --x-',0,28,.8,0,.1); s.drum(C,S.tek,'--xx X-x- --xx X-xx',0,28,.55,.3,.12); s.drum(C,S.taiko,'X--- ---- ---- x---',0,28,.6,0,.25); s.drum(C,S.shaker,'xxXx xxXx',0,28,.42,-.35); s.drum(C,S.clap,'---- x--- ---- x---',4,24,.5,0,.2)
    s.arp(C,S.bass,[1,None,1,1,None,2,1,None,1,None,3,None,2,None,1,None],0,28,.25,-1,.55,.03,bright=.45,drive=1.4,acc=8)
    for b in (4,12,20): s.mel(C,S.strings,'8:.5 9:.25 8:.25 7:.5 8:.5 6:.5 7:.25 6:.25 5:.5 6:.5 4:.5 5:.25 4:.25 3:.5 4:.5 2:.5 3:.5 1:1 ',b,1,.4,-.2,.3,leg=.8); s.mel(C,S.brass,'1:2 2:2 3:3 2:1 1:4',b+2,0,.42,.2,.3)
    for b in (0,8,16,24): C.put(S.cym(.5),b*4,0,.3)
    return s
def z4():     # Nivara: hielo, campanas de cristal, espacio. Si menor/lidio, 80 ppm
    s=Song(80,22,47,'min'); B,C=s.B,s.C; P=[[1,5,9,10],[6,10,12,14],[3,7,9,12],[7,9,11,14],[4,8,10,13],[6,8,12,13],[5,7,9,12],[1,5,8,10],[6,8,10,14],[4,6,8,11],[1,5,9,12]]
    for i in range(11): c=P[i]; s.chord(B,S.pad,c[1:],i*2,8,1,.26,.65,bright=.42,a=1.6,r=2.2); s.chord(B,S.choir,c[1:3],i*2,7,1,.13,.8,vow='u',a=1.5,r=2.); B.put(S.sub(deg(23,'min',c[0]) if c[0]>3 else deg(35,'min',c[0]),7.4*s.b,.5),i*8,0,.05); s.arp(B,S.bell,[c[0]+7,None,c[2],None,None,c[3],None,c[1],None,None,c[2]+7,None],i*2,2,.5,1,.17,.7,.5,wid=.8,ratio=3.98,ix=1.4,dec=1.1)
    s.mel(B,S.bell,EC,4,2,.36,.1,.7,.45,ratio=2.0,ix=1.2,dec=2.2); s.mel(B,S.flute,'5:3 4:1 3:2 2:2 3:3 5:1 1:4',12,1,.36,-.15,.7,.4); s.mel(B,S.bell,'10:2 9:1 7:1 8:4 9:2 7:1 5:1 6:4',16,1,.36,.2,.7,.5,ratio=2.0,ix=1.2,dec=2.2)
    for i in range(0,22,3): B.put(S.swell(6*s.b,.34,500,9000),i*4+2,s.R.uniform(-.8,.8),.6)
    s.drum(C,S.kick,'X--- ---- --x- ----',0,22,.85,f0=45); s.drum(C,S.snare,'---- ---- X--- ----',0,22,.7,0,.4); s.drum(C,S.hat,'x-x- x-xx x-x- xxx-',0,22,.42,.35,.15); s.drum(C,S.tom,'---- ---- ---- ---- ---- ---- --x- xxX-',2,20,.5,-.3,.35,f=70)
    for i in range(11): c=P[i]; s.arp(C,S.bass,[c[0],c[0],c[0]+7,c[0]],i*2,2,.25,-2 if c[0]>3 else -1,.44,.05,.1,bright=.42,acc=4); s.arp(C,S.strings,[c[1],c[2],c[3],c[2]],i*2,2,.5,1,.24,.4,wid=.5,r=.15)
    for b in (4,12): s.mel(C,S.lead,EC,b,1,.38,-.1,.4,.3,bright=.4)
    for b in (0,8,16): C.put(S.cym(.5,2.4),b*4,0,.5)
    return s
def z5():     # Pyraxis: forja, yunques y metales graves. Do menor, 112 ppm
    s=Song(112,32,48,'min'); B,C=s.B,s.C; P=[1,1,6,5,1,1,4,2]
    for i in range(8): d=P[i]; s.chord(B,S.pad,[d,d+4,d+7],i*4,16,-1,.44,.35,bright=.18,det=.01); s.mel(B,S.brass,'%d-:3 %d-:1 %d-:4'%(d,d+1,d),i*4,0,.42,-.15,.4,a=.12); s.arp(B,S.bass,[d,None,None,d,None,None,d,None],i*4,4,.5,-1 if d<5 else -2,.4,.05,bright=.15)
    s.drum(B,S.anvil,'---- x--- ---- --o-',0,32,.36,.35,.45); s.drum(B,S.anvil,'---- ---- --o- ---- ---- ---- ---- x---',4,28,.28,-.5,.5,f=1130); s.drum(B,S.kick,'x--- ---- x--- ----',0,32,.5,f0=44,click=.05); s.drum(B,S.taiko,'---- ---- ---- ---- ---- --o- --x- x-x-',0,32,.4,-.1,.35)
    s.mel(B,S.strings,EC,8,1,.66,.1,.4,.1,a=.2); s.mel(B,S.brass,'5:2 6:1 5:1 3:2 4:2 2:3 3:1 1:4',16,1,.7,.1,.4,a=.1); s.mel(B,S.strings,'8:3 7:1 6:2 5:2 6:3 5:1 4:4 3:2 5:2 4:2 2:2 1:8',22,1,.6,-.1,.4,a=.2)
    for i in range(0,32,4): B.put(S.swell(3*s.b,.3,120,2400),i*4+13,s.R.uniform(-.5,.5),.4)
    s.drum(C,S.kick,'X-x- x-x- X-x- x-xx',0,32,.78,f0=50); s.drum(C,S.snare,'---- X--- ---- X---',0,32,.75,0,.2); s.drum(C,S.hat,'x-x- x-x-',0,32,.55,.3); s.drum(C,S.anvil,'---- X--- ---- X--x',0,32,.34,-.35,.3,f=980)
    for i in range(8): d=P[i]; s.arp(C,S.grit,[d,d,None,d,d,None,d,d+1],i*4,4,.5,-1 if d<5 else -2,.5,.08,wid=0,acc=4)
    for b in (8,24): s.mel(C,S.brass,EC,b,0,.6,0,.35); s.mel(C,S.lead,'5+:1 4+:.5 3+:.5 2+:1 3+:1 1+:2 7:1 1+:1 6:2 5:2 5:4',b+4,0,.34,.2,.35,.2)
    for b in range(0,32,8): C.put(S.cym(.6),b*4,0,.3)
    return s
def z6():     # Aetheris: arpa, coro y celesta sobre el vacío. Sol lidio, 90 ppm
    s=Song(90,24,55,'lyd'); B,C=s.B,s.C; P=[[1,5,9,10],[2,6,9,11],[7,9,12,14],[3,7,10,12],[6,10,12,15],[2,6,8,11],[4,8,11,13],[5,9,11,14],[1,5,7,10],[2,4,8,11],[6,8,12,14],[5,9,12,13]]
    for i in range(12): c=P[i]; s.chord(B,S.choir,c[:3],i*2,7.6,0,.22,.7,vow='a' if i%4>1 else 'o',a=.9,r=1.6); s.chord(B,S.pad,c[1:],i*2,8,0,.24,.5,bright=.4); B.put(S.sub(deg(31,'lyd',c[0]) if c[0]<5 else deg(19,'lyd',c[0]),7.4*s.b,.5),i*8,0,.05); H=[c[0],c[1],c[2],c[3],c[1]+7,c[2]+7,c[3]+7,c[2]+7,c[1]+7,c[3],c[2],c[1]]; s.arp(B,S.pluck,H+H[2:6],i*2,2,.25,0,.27,.5,.2,bright=.6,wid=.6,acc=8)
    s.mel(B,S.bell,EC,4,1,.4,.1,.65,.4,ratio=4.0,ix=1.1); s.mel(B,S.flute,'5:2 7:1 8:1 9:3 8:1 7:2 5:1 6:1 4:4',10,1,.4,-.1,.6,.3); s.mel(B,S.bell,'12:1 11:1 9:2 10:1 9:1 7:2 8:2 6:1 5:1 2:4',16,1,.36,.15,.65,.45,ratio=4.0,ix=1.1); s.mel(B,S.flute,'9:3 8:1 7:2 5:2 6:2 4#:2 5:4',20,1,.36,.1,.6,.3)
    s.drum(C,S.kick,'X--- ---- --X- ----',0,24,.8); s.drum(C,S.snare,'---- X--o -o-- X---',0,24,.62,0,.22); s.drum(C,S.hat,'xoxo xoxo xoxo xxox',0,24,.45,.35); s.drum(C,S.clap,'---- x--- ---- x---',8,16,.4,0,.3)
    for i in range(12): c=P[i]; r=c[0]; s.arp(C,S.bass,[r,None,r,r,None,r,None,r],i*2,2,.5,-1 if r<5 else -2,.52,.04,bright=.4); s.arp(C,S.strings,[c[1],c[2],c[3],c[2],c[1],c[3],c[2],c[3]],i*2,2,.25,1,.2,.35,wid=.4,r=.08,acc=4)
    for b in (4,14): s.mel(C,S.lead,EC,b,1,.36,0,.4,.3,bright=.5)
    for b in (0,8,16): C.put(S.cym(.45),b*4,0,.4); s.chord(C,S.choir,[1,5,8,10],b,4,0,.4,.5)
    return s
def dun():    # mazmorras: eco, goteo y coro grave. Fa# menor, 68 ppm
    s=Song(68,20,42,'har'); B,C=s.B,s.C; P=[[1,5,8],[1,6,8],[4,8,11],[5,7,9],[1,5,8]]
    for i in range(5): c=P[i]; s.chord(B,S.choir,c,i*4,14,0,.3,.8,vow='u' if i%2 else 'o',a=2.,r=3.); s.chord(B,S.pad,c,i*4,16,0,.34,.5,bright=.12); B.put(S.sub(deg(30,'har',c[0]),15*s.b,.6),i*16,0,.05)
    for i in range(38): B.put(S.mallet(deg(78,'har',int(s.R.integers(1,9))),1,s.R.uniform(.08,.22)),s.R.uniform(0,80),s.R.uniform(-.9,.9),.9,.6)
    s.drum(B,S.taiko,'x--- ---- ---- ---- ---- ---- --o- ----',0,20,.5,0,.6,f=48); s.mel(B,S.bell,EC,4,2,.3,.2,.8,.5,ratio=1.41,ix=2.4,dec=2.4); s.mel(B,S.flute,'5:3 6:1 5:2 4:2 3:3 2:1 1:4',12,2,.3,-.2,.8,.4)
    for i in range(0,20,4): B.put(S.swell(6*s.b,.3,120,2200),i*4+9,s.R.uniform(-.7,.7),.7)
    s.drum(C,S.taiko,'X-xx --x- X--x -xx-',0,20,.62,0,.35); s.drum(C,S.tek,'---- x--- --x- x-xx',0,20,.45,.3,.3); s.drum(C,S.kick,'X--- ---- X--- --x-',0,20,.65); s.arp(C,S.strings,[1,1,3,1,2,1,5,4],0,20,.25,1,.26,.35,wid=.3,acc=4,r=.08); s.arp(C,S.bass,[1,None,None,1,None,1,None,None],0,20,.5,0,.5,.05,bright=.3)
    for b in (0,8,16): C.put(S.cym(.45,2.2),b*4,0,.5); s.mel(C,S.brass,'1:2 6-:2 7-:2 5-:2 1:4 2:2 7-:2',b if b<16 else 16,1,.5,0,.4)
    return s
def boss():   # jefes: todo el motivo a coro y metales; la 2.ª capa entra cuando el jefe se enfurece. Re menor armónico, 144 ppm
    s=Song(144,40,50,'har'); B,C=s.B,s.C; P=[1,1,6,7,1,4,5,5,1,3]
    for i in range(10):
        d=P[i]; s.arp(B,S.strings,[d,d+2,d+4,d+2,d+7,d+4,d+2,d+4],i*4,4,.5,1 if d<4 else 0,.34,.25,wid=.25,acc=4,r=.1); s.arp(B,S.bass,[d,d,d,d+7],i*4,4,.5,-1 if d<4 else -2,.55,.03,bright=.45,drive=1.4,acc=4); s.chord(B,S.choir,[d,d+2,d+4],i*4,15,0,.3,.55,vow='a',a=.12); 
        for q in (0,1.5,3): s.chord(B,S.brass,[d,d+4],i*4,.8,0,.42,.35) if q==0 else s.chord(B,S.brass,[d,d+2],i*4+q/4+1,.5,0,.34,.35)
    s.drum(B,S.kick,'X--- --x- X--- x---',0,40,.85); s.drum(B,S.snare,'---- X--- ---- X---',0,40,.68,0,.2); s.drum(B,S.taiko,'X--x --x- x-x- xxxx',0,40,.42,-.2,.25); s.drum(B,S.hat,'x-x- x-x-',8,32,.45,.3)
    for b,o in ((8,1),(16,0),(32,1)): s.mel(B,S.brass,EC.replace(':2',':4').replace(':1.5',':3').replace(':1 ',':2 ').replace(':.5',':1').replace('2:4','2:8') if o==0 else EC,b,o,.85,.05,.4); 
    s.mel(B,S.choir,'5:4 6:4 5:4 3:4 4:4 3:4 2:8',24,1,.5,0,.6,a=.15)
    for b in range(0,40,8): B.put(S.cym(.65),b*4,0,.35)
    s.drum(C,S.kick,'x-x- x-x- x-x- xxxx',0,40,.6,f0=52); s.drum(C,S.clap,'---- X--- ---- X-x-',0,40,.5,0,.25)
    for i in range(10): d=P[i]; s.arp(C,S.grit,[d,d,d,None,d,d,d+1,d],i*4,4,.5,-1 if d<4 else -2,.44,.06,wid=0,acc=8)
    s.mel(C,S.lead,'8:.5 9:.5 10:.5 9:.5 8:1 5:1 6:.5 7:.5 8:.5 7:.5 6:1 5:1 4:.5 5:.5 6:.5 5:.5 4:1 3:1 2:1 3:1 5:2 ',4,1,.36,.1,.35,.25); s.mel(C,S.lead,'12:1 11:.5 10:.5 9:1 10:1 8:2 7:2 8:.5 9:.5 10:.5 12:.5 11:1 9:1 8:4 ',12,1,.36,-.1,.35,.25); s.mel(C,S.lead,EC,20,2,.34,.1,.35,.25); s.mel(C,S.lead,'8:.5 9:.5 10:.5 9:.5 8:1 5:1 6:.5 7:.5 8:.5 7:.5 6:1 5:1 4:.5 5:.5 6:.5 5:.5 4:1 3:1 2:1 3:1 5:2 ',28,1,.36,.1,.35,.25); s.mel(C,S.lead,'12:3 11:1 10:2 9:2 8:2 7:2 8:4',34,1,.36,0,.35,.25)
    return s
def win(): s=Song(100,2,50,'lyd'); s.mel(s.B,S.brass,'1:.5 3:.5 5:.5 8:2',0,0,.6,0,.5); s.mel(s.B,S.bell,'8:.5 10:.5 12:.5 15:2',0,1,.4,.2,.6,.3); s.chord(s.B,S.choir,[1,5,8,10],0,3.5,0,.4,.6,a=.1); s.B.put(S.cym(.5),1.5,0,.4); return s
T=dict(ship=ship,z1=z1,z2=z2,z3=z3,z4=z4,z5=z5,z6=z6,dun=dun,boss=boss)
def save(y,n,br):
    p=int(PAD*S.SR); x=np.concatenate([y[-p:],y,y[:p]]); f=os.path.join(OUT,n+'.mp3')
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(S.SR),'-ac','2','-i','-','-codec:a','libmp3lame','-b:a',br,'-ar','44100','-joint_stereo','1',f],input=x.astype(np.float32).tobytes(),check=True); return os.path.getsize(f)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    for k in sys.argv[1:] or T:
        s=T[k](); b=S.master(s.B.out(3.4 if k in('dun','z4','ship') else 2.4),{'ship':.10,'dun':.10,'boss':.15}.get(k,.12)); z=save(b,k,'96k'); L=[len(b)/S.SR]
        if np.abs(s.C.dry).max()>0: c=S.master(s.C.out(1.8),.13 if k!='boss' else .11); z+=save(c,k+'_c','80k')
        json.dump({'len':len(b)/S.SR,'pad':PAD,'bpm':60/s.b,'comb':np.abs(s.C.dry).max()>0} if False else {'len':round(len(b)/S.SR,5),'pad':PAD},open(os.path.join(OUT,k+'.json'),'w'))
        f=np.abs(np.fft.rfft(b.mean(1)))**2; fr=np.fft.rfftfreq(len(b),1/S.SR); e=lambda a,q:f[(fr>=a)&(fr<q)].sum()/f.sum()*100
        print(k,'%.0f s'%L[0],'%.2f MB'%(z/1e6),'pico %.2f'%np.abs(b).max(),'graves %.0f%% medios %.0f%% agudos %.1f%%'%(e(0,200),e(200,2500),e(2500,20000)),'salto en el bucle %.4f'%np.abs(b[0]-b[-1]).max(),flush=True)
