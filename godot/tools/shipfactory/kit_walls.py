# Muros modulares de la nave (2 m, eje x, cara vista hacia -y) y texturas de suelo (losas de 2 m en vista cenital, numpy).
from kit_objs import *
import numpy as np
H=2.7; CUT=.42; TH=.30; DW=1.3; DH=2.15
STY={ # base, panel, zócalo, acento, luz, tipo
 'metal':((.62,.67,.75),(.74,.78,.85),(.28,.33,.42),ORANGE,CY,'std'), 'claro':((.80,.83,.88),(.90,.92,.95),(.46,.52,.62),(.35,.60,.85),CY,'std'),
 'lab':((.78,.84,.86),(.90,.95,.96),(.30,.50,.52),(.35,.80,.70),(.45,1,.80),'lab'), 'hexa':((.36,.41,.54),(.46,.52,.67),(.18,.21,.31),(.70,.48,1),(.72,.50,1),'hexa'),
 'madera':((.62,.46,.32),(.74,.56,.40),(.32,.23,.17),(.88,.74,.50),(1,.78,.45),'wood'), 'moqueta':((.34,.42,.58),(.44,.53,.70),(.20,.25,.37),G,(1,.85,.55),'pad'),
 'forja':((.46,.42,.42),(.58,.52,.50),(.24,.21,.22),(.93,.50,.14),(1,.58,.20),'forge'), 'reactor':((.30,.36,.46),(.40,.47,.59),(.15,.18,.25),(.95,.75,.20),(.35,.90,1),'pipe'),
 'jardin':((.70,.75,.70),(.82,.87,.80),(.34,.40,.36),(.36,.66,.36),(.65,1,.60),'green'), 'noche':((.15,.17,.28),(.21,.24,.38),(.09,.10,.18),(1,.76,.34),(1,.80,.40),'star'),
 'colmena':((.34,.22,.40),(.48,.30,.54),(.20,.12,.25),(.85,.35,.70),(.62,1,.30),'hive'), 'ruinas':((.50,.52,.46),(.62,.63,.55),(.34,.36,.31),(.36,.56,.30),(.45,.95,1),'stone'),
 'arena':((.80,.60,.40),(.90,.72,.50),(.56,.34,.24),(.20,.80,.76),(.25,.95,.88),'stone'), 'hielo':((.62,.76,.88),(.80,.92,.98),(.36,.48,.64),(.95,.97,1),(.55,.95,1),'ice'),
 'basalto':((.26,.23,.28),(.36,.31,.36),(.15,.13,.17),(.78,.44,.22),(1,.45,.15),'forge'), 'marmol':((.86,.84,.90),(.96,.95,.98),(.62,.56,.72),(1,.80,.40),(1,.86,.55),'temple'),
 'casco':((.44,.50,.60),(.58,.64,.74),(.20,.25,.34),ORANGE,CY,'std')}
def cc(v): return v() .copy() if callable(v) else v
def wall(st,v,cut=False):
    base,pan,soc,ac,li,k=STY[st]; B=M(base); P=M(pan); Z=M(soc); A=G() if callable(ac) else M(ac); L=lambda e=1.7:E(li,e,3); Y=-TH/2; h=CUT if cut else H
    if v=='p':   # hueco de puerta
        j=(2-DW)/2
        for s in (-1,1):
            x=s*(1-j/2); b(x,0,0,j,TH,h,B,0); b(x,0,0,j+.02,TH+.10,min(h,.22),Z,0); b(s*(DW/2+.06),0,0,.13,TH+.12,h if cut else DH+.10,D2(),0); b(s*(DW/2+.02),Y-.065,.12,.035,.02,(h-.2) if cut else DH-.2,L(),0)
            if not cut: b(x+s*.03,Y-.02,.35,j-.2,.04,1.9,P,0)
        b(0,0,h,2,TH+.02,.05,M(tuple(q*.8+.12 for q in soc)),0) if not cut else [b(s*(1-j/2),0,h,j,TH+.02,.05,M(tuple(q*.8+.12 for q in soc)),0) for s in (-1,1)]
        if not cut: b(0,0,DH,2,TH,H-DH,B,0); b(0,0,DH-.02,DW+.25,TH+.12,.12,D2(),0); b(0,Y-.07,DH+.03,.50,.02,.06,L(2),0); b(0,Y-.02,DH+.24,1.1,.05,.20,A,0)
        return
    b(0,0,0,2,TH,h,B,0); b(0,Y-.03,0,2,.07,.20,Z,0); b(0,0,h,2,TH+.02,.05,M(tuple(q*.8+.12 for q in soc)),0)
    if cut:
        b(0,Y-.015,.26,1.9,.03,.05,L(1.3),0); return
    b(0,Y-.03,H-.22,2,.08,.22,Z,0); [b(x,Y-.02,.2,.05,.05,H-.42,Z,0) for x in (-1+.025,1-.025)]
    if v=='v':   # ventanal al espacio
        b(0,Y-.05,.62,1.72,.09,1.66,M(DARK),.05); b(0,Y-.085,.72,1.52,.04,1.46,E((.03,.05,.13),.15,0),0); r=random.Random(5); [b(r.uniform(-.7,.7),Y-.11,r.uniform(.8,2.1),.03,.005,.03,E((.8,.9,1),2.2,4),0) for _ in range(20)]; cyl((.32,Y-.108,1.62),.30,.004,E((.32,.52,.80),.7,0),None,26,(pi/2,0,0)); cyl((.38,Y-.112,1.57),.24,.004,E((.10,.16,.34),.3,0),None,26,(pi/2,0,0)); b(0,Y-.10,.60,1.6,.03,.05,L(),0); b(0,Y-.10,1.45,.05,.05,1.5,M(DARK),0); return
    if k in('std','lab'):
        if v=='a': [b(s*.48,Y-.02,.32,.86,.05,.72,P,.03) for s in (-1,1)]; [b(s*.48,Y-.02,1.16,.86,.05,1.18,P,.03) for s in (-1,1)]; b(0,Y-.05,1.07,1.9,.03,.05,L(1.4),0)
        else: b(0,Y-.02,.32,1.84,.05,.60,P,.03); b(-.46,Y-.02,1.05,.80,.06,1.30,M(tuple(q*.55 for q in base)),.03); scr(-.46,Y-.08,1.72,.60,.42,li,0,1,False); [b(-.46,Y-.06,1.15+.10*q,.56,.03,.05,D(),0) for q in range(2)]; b(.48,Y-.02,1.05,.84,.05,1.30,P,.03); b(.48,Y-.05,2.05,.60,.03,.12,A,0); [b(.30+.18*q,Y-.05,1.3,.06,.04,.55,[A,Z,A][q],0) for q in range(3)]
        if k=='lab': b(0,Y-.05,.98,1.9,.03,.06,A,0)
    elif k=='hexa':
        for x,z,q in ((-.66,.62,0),(0,.62,1),(.66,.62,0),(-.33,1.18,1),(.33,1.18,0),(-.99,1.18,0),(.99,1.18,1),(-.66,1.74,1),(0,1.74,0),(.66,1.74,1),(-.33,2.24,0),(.33,2.24,1)):
            if abs(x)<.9: cyl((x,Y-.02,z),.31,.05,L(.5) if v=='b' and (x,z)==(0,1.74) else (P if q else M(tuple(w*.9 for w in base))),None,6,(pi/2,0,0))
        b(0,Y-.05,.30,1.8,.03,.04,L(),0)
    elif k=='wood':
        [b(-.80+.32*q,Y-.015,.2,.30,.04,H-.42,M(tuple(w*(1.0 if q%2 else .90) for w in pan)),0) for q in range(6)]; b(0,Y-.03,.95,2,.06,.10,A,0)
        if v=='b': b(0,Y-.05,1.25,1.10,.08,.86,M((.30,.22,.17)),.02); b(0,Y-.10,1.32,.96,.02,.72,L(.45),0); [b(-.24+.48*q,Y-.12,1.32,.03,.02,.72,M((.30,.22,.17)),0) for q in range(2)]
        else: b(0,Y-.05,2.12,1.4,.05,.05,L(1.6),0)
    elif k=='pad':
        [box((-.66+.66*(q%3),Y-.02,.62+.52*(q//3)),(.60,.10,.46),P if (q+q//3)%2 else M(tuple(w*1.08 for w in base)),(0,0,0),.05) for q in range(9)]; b(0,Y-.05,2.02,1.9,.05,.05,A,0); b(0,Y-.05,2.18,1.5,.03,.05,L(1.6),0)
    elif k=='forge':
        [b(s*.48,Y-.02,.3,.86,.05,1.0,P,.02) for s in (-1,1)]; [[c_((s*.48+t*.36,Y-.05,z)) for t in (-1,1) for z in (.40,1.20)] for s in (-1,1)]; rl(0,Y-.10,1.62,.09,2,M((.50,.34,.26))); rl(0,Y-.08,1.88,.05,2,A); [b(x,Y-.08,1.50,.09,.14,.48,M(DARK),0) for x in (-.5,.5)]
        if v=='b': b(0,Y-.05,.45,.66,.06,.62,M(DARK),.02); [b(0,Y-.09,.54+.13*q,.52,.03,.06,L(1.8),0) for q in range(4)]
        b(0,Y-.05,2.16,1.7,.04,.06,L(1.6),0)
    elif k=='pipe':
        [rl(0,Y-.08-.02*(q%2),.55+.34*q,.10-.01*q,2,[S(),A,W2(),S()][q]) for q in range(4)]; [b(x,Y-.10,.40,.12,.20,1.50,M(DARK),.02) for x in (-.62,.62)]; b(0,Y-.05,2.05,1.8,.04,.16,L(1.5),0)
        if v=='b': b(0,Y-.14,.75,.62,.16,.80,D2(),.04); scr(0,Y-.24,1.20,.46,.34,li,0,0,False); b(0,Y-.23,.84,.40,.02,.06,LO(),0)
    elif k=='green':
        [b(s*.48,Y-.02,.32,.86,.05,2.0,P,.03) for s in (-1,1)]; b(0,Y-.05,2.12,1.7,.04,.06,L(1.6),0); r=random.Random(3 if v=='a' else 4); n=14 if v=='a' else 34
        [sph((r.uniform(-.9,.9),Y-.06,r.uniform(1.2 if v=='a' else .5,2.1)),r.uniform(.08,.15),LF(q),(1,.6,1),2,.15,q) for q in range(n)]; [tube([(x,Y-.06,2.1),(x+.05,Y-.07,1.6),(x-.03,Y-.06,1.0+.3*(q%2))],.02,LF(q),5) for q,x in enumerate((-.7,-.2,.35,.8))]
    elif k=='star':
        b(0,Y-.02,.32,1.9,.04,2.0,P,.02); r=random.Random(7 if v=='a' else 9); [b(r.uniform(-.85,.85),Y-.05,r.uniform(.5,2.2),.035,.01,.035,E((.85,.92,1),1.8,4),0) for _ in range(16)]; b(0,Y-.05,.36,1.9,.04,.05,A,0); b(0,Y-.05,2.24,1.9,.04,.05,A,0)
        if v=='b': torus((0,Y-.05,1.35),.52,.03,A,(pi/2,0,0),32,6); torus((.14,Y-.06,1.43),.40,.02,L(1.5),(pi/2,0,0),28,5)
    elif k=='hive':
        r=random.Random(11); [sph((x,Y,z),q,P if (n%2) else B,(1,.35,1),2,.12,n) for n,(x,z,q) in enumerate([(-.7,.5,.34),(-.1,.45,.38),(.55,.5,.36),(-.45,1.05,.36),(.25,1.08,.40),(.82,1.1,.28),(-.80,1.55,.30),(-.2,1.62,.36),(.5,1.72,.34),(-.6,2.1,.30),(.1,2.15,.32),(.8,2.1,.28)])]; [sph((x,Y-.13,z),.10,L(1.5),(1,.5,1.1),2) for x,z in ((-.45,1.05),(.5,1.72),(-.1,.45))[:3 if v=='b' else 2]]; [tube([(x,Y-.08,.2),(x+.12,Y-.14,1.1),(x-.05,Y-.10,2.4)],[.06,.05,.03],M(tuple(q*.8 for q in ac)),6) for x in (-.88,.86)]
        if v=='b': [tube([(-.3+.3*q,Y-.1,2.4),(-.25+.3*q,Y-.16,2.0),(-.3+.3*q,Y-.14,1.7)],[.05,.03,.01],A,5) for q in range(3)]
    elif k=='stone':
        r=random.Random(13)
        for row in range(5):
            o=(row%2)*.33
            for q in range(4):
                x=-1+.33+.66*q-o
                if -1<=x<=1.0: w=.62; x0=max(-1,x-w/2); x1=min(1,x+w/2); b((x0+x1)/2,Y-.02,.22+.45*row,x1-x0-.03,.05+.02*r.random(),.42,M(tuple(w_*(.90+.18*r.random()) for w_ in pan)),.02)
        if v=='b': b(0,Y-.06,.95,.90,.06,.96,Z,.02); torus((0,Y-.10,1.43),.30,.03,L(1.6),(pi/2,0,0),6,5); b(0,Y-.10,1.15,.05,.02,.56,L(1.6),0); b(0,Y-.10,1.41,.40,.02,.05,L(1.6),0)
        else: b(0,Y-.05,2.30,1.9,.04,.05,L(1.2),0); [sph((x,Y-.04,z),.09,A,(1.4,.5,.8),2,.2,q) for q,(x,z) in enumerate(((-.8,.3),(.6,.28),(.85,1.1)))] if st=='ruinas' else 0
    elif k=='ice':
        r=random.Random(17); [box((-.75+.5*(q%4),Y-.02,.70+1.0*(q//4)),(.46,.08+.05*r.random(),.94),M(tuple(min(1,w*(.92+.14*r.random())) for w in pan),.08,rough=.2),(0,0,r.uniform(-.06,.06)),.05) for q in range(8)]; b(0,Y-.06,1.17,1.9,.03,.05,L(1.5),0); [shard((-.9+.225*q,Y-.05,2.42),.05,r.uniform(.2,.5),M((.88,.97,1),.25,rough=.2),(pi,0),0,5) for q in range(9)]
        if v=='b': [shard((-.3+.3*q,Y-.05,.2),.12,.5+.35*(q%2),L(1.1),(0,(q-1)*.25),0,6) for q in range(3)]
    elif k=='temple':
        [ (cyl((x,Y-.04,1.25),.13,2.0,P,None,12),b(x,Y-.06,2.22,.36,.18,.12,A,.02),b(x,Y-.06,.18,.36,.18,.10,A,.02)) for x in (-.72,.72)]; b(0,Y-.02,.40,1.02,.04,1.80,M(tuple(w*.97 for w in base)),.02); b(0,Y-.05,2.36,1.9,.04,.05,L(1.5),0)
        if v=='b': cyl((0,Y-.05,1.40),.40,.05,A,None,30,(pi/2,0,0)); cyl((.09,Y-.08,1.46),.33,.05,B,None,30,(pi/2,0,0)); [box((.52*cos(a),Y-.05,1.40+.52*sin(a)),(.12,.03,.04),L(1.6),(0,-a,0),0) for a in [2*pi*q/10 for q in range(10)]]
        else: b(0,Y-.05,.62,.06,.03,1.36,A,0); shard((0,Y-.09,1.15),.09,.42,L(1.4))
def c_(p): return cyl(p,.035,.03,M((.70,.66,.64)),None,8,(pi/2,0,0))
def post(st,cut=False):
    base,pan,soc,ac,li,k=STY[st]; h=CUT+.06 if cut else H+.06; b(0,0,0,.40,.40,h,M(soc),0); b(0,0,h,.42,.42,.05,M(tuple(q*.8+.16 for q in soc)),0); (b(0,-.205,.30,.10,.02,h-.7,E(li,1.4,3),0),b(.205,0,.30,.02,.10,h-.7,E(li,1.4,3),0)) if not cut else 0
def leaf(k,f):   # hojas correderas: f 0 cerrada .. 1 abierta
    m,m2,li=[(M((.70,.75,.83)),M(ORANGE),CY),(M((.88,.72,.38),metal=.2),M((.95,.93,.98)),(1,.80,.40))][k]; o=DW/2*.94*f; r=[]
    for s in (-1,1):
        x=s*(DW/4+o); r+=[b(x,0,.02,DW/2,.10,DH-.06,m,0),b(x,-.055,.30,DW/2-.12,.02,.62,m2,0),b(x+s*0,-.055,1.05,DW/2-.12,.02,.86,M(tuple(q*.80 for q in (.70,.75,.83))) if k==0 else m2,0),b(x-s*(DW/4-.04),-.056,.10,.04,.02,DH-.3,E(li,1.8,3),0),b(x,-.066,1.40,.22,.01,.30,E(li,1.3,3),0)]
    return r
def slab():   # canto del casco bajo el borde delantero
    b(0,0,-1.0,2,TH,1.0,M((.30,.35,.45)),0); b(0,-TH/2-.02,-.16,2,.06,.14,M((.52,.58,.68)),0); b(0,-TH/2-.02,-1.0,2,.06,.12,M((.17,.20,.28)),0); [b(s*.5,-TH/2-.01,-.80,.90,.04,.56,M((.38,.44,.55)),.02) for s in (-1,1)]; b(0,-TH/2-.04,-.30,.60,.03,.05,E(CY,1.6,3),0); b(-.75,-TH/2-.04,-.62,.16,.03,.10,E((1,.6,.25),1.6,4),0); [b(.35+.12*q,-TH/2-.03,-.70,.05,.03,.34,M((.17,.20,.28)),0) for q in range(4)]
# ------------------------------------------------------------------ suelos (vista cenital 2 m × 2 m, 48 px/m)
N=96
def floor_tex(st,v):
    base,pan,soc,ac,li,k=STY[st]; r=np.random.RandomState(hash(st)%9973*0+sum(map(ord,st))*7+v); jj,ii=np.mgrid[0:N,0:N]; x=(ii+.5)/48; z=(jj+.5)/48; a=np.zeros((N,N,3)); e=np.zeros((N,N)); rgb=lambda q:np.array(q)*255
    B=dict(metal=(.46,.51,.59),claro=(.70,.74,.80),lab=(.66,.74,.76),hexa=(.27,.30,.42),madera=(.55,.38,.25),moqueta=(.29,.35,.52),forja=(.40,.36,.36),reactor=(.30,.34,.44),jardin=(.30,.47,.24),noche=(.13,.15,.26),colmena=(.29,.18,.34),ruinas=(.46,.49,.42),arena=(.80,.62,.42),hielo=(.66,.81,.92),basalto=(.23,.21,.26),marmol=(.88,.87,.93))[st]; a[:]=rgb(B)
    def tiles(n,g=.62,bev=True,j=.05):
        s=2/n; u=(x/s)%1; w=(z/s)%1; q=r.uniform(-j,j,(n,n)); a[:]*=(1+q[(z/s).astype(int)%n,(x/s).astype(int)%n])[...,None]; p=48*s
        if bev: a[(u*p<3)|(w*p<3)]*=1.10; a[(u*p>p-3)|(w*p>p-3)]*=.90
        a[(u*p<1.4)|(w*p<1.4)]=rgb(B)*g
    def stones(n,g=.6):
        s=2/n; row=(z/s).astype(int); u=((x+row*.37)/ (s*1.6)); w=(z/s)%1; q=r.uniform(-.12,.12,(n,7)); a[:]*=(1+q[row%n,(u.astype(int))%7])[...,None]; uu=(u%1)*s*1.6*48; ww=w*s*48; a[(uu<2)|(ww<2)]=rgb(B)*g; a[((uu>=2)&(uu<4))|((ww>=2)&(ww<4))]*=1.10
    if st in('metal','claro','lab','forja','reactor'): tiles(2 if st!='lab' else 4)
    if st=='metal' and v==3: m=(abs(x-1)<.55)&(abs(z-1)<.55); a[m]=rgb((.24,.28,.35)); a[m&((x*8)%1<.4)]=rgb((.36,.41,.49)); a[(abs(abs(x-1)-.57)<.03)&(abs(z-1)<.6)|(abs(abs(z-1)-.57)<.03)&(abs(x-1)<.6)]=rgb((.62,.67,.75))
    if st=='metal' and v==2: m=(abs(z-1.5)<.05)&(x>.2)&(x<.8); a[m]=rgb(ORANGE)
    if st=='claro': m=(abs(x-1)<.03)|(abs(z-1)<.03); a[m]=rgb((.40,.70,.85)); e[m]=.7
    if st=='claro' and v==3: d=np.hypot(x-1,z-1); m=abs(d-.45)<.05; a[m]=rgb((.40,.75,.92)); e[m]=.9
    if st=='lab': m=(z*2).astype(int)%4==3; a[m&(abs((z*2)%1-.5)<.08)]=rgb((.35,.72,.66))
    if st=='forja':
        if v==3: m=(((x+z)*2.5)%1<.5)&(abs(z-1)<.24); a[abs(z-1)<.28]=rgb((.14,.13,.15)); a[m]=rgb((.94,.70,.18))
        n=r.rand(10,3); [a.__setitem__(np.hypot(x-q[0]*2,z-q[1]*2)<.05+.16*q[2],a[np.hypot(x-q[0]*2,z-q[1]*2)<.05+.16*q[2]]*.90) for q in n]
    if st=='reactor': m=(((x*4)%1<.16)|((z*4)%1<.16))&(v%2==0); a[m]*=.78; q=(abs(x-1)<.035); a[q]=rgb((.30,.80,.95)); e[q]=.8
    if st=='hexa':
        s=.5; q=np.stack([x/s,z/s/1.1547]); best=np.full(x.shape,9.); idx=np.zeros(x.shape)
        for i in range(-1,6):
            for j in range(-1,6):
                cx=(i+.5*(j%2))*s; cz=j*s*.8660*1.1547; dx=abs(x-cx); dz=abs(z-cz); d=np.maximum(dx,dx*.5+dz*.866); m=d<best; best[m]=d[m]; idx[m]=(i*7+j*3+v)%5
        a*=(1+(idx-2)*.05)[...,None]; m=best>.232; a[m]=rgb((.62,.42,.95)); e[m]=.45
    if st=='madera': n=8; w=(x*n/2); p=w.astype(int); off=(p*0.61)%1; a*=(1+r.uniform(-.13,.13,(n+1,4))[p,((z*.5+off)*2).astype(int)%4])[...,None]; a[(w%1)<.07]*=.62; a[((z*.5+off)*2)%1<.03]*=.62; a*=(1+.05*np.sin(z*30+np.sin(x*19)*3))[...,None]
    if st=='moqueta': a*=(1+r.uniform(-.05,.05,(N,N)))[...,None]; m=(abs((x+z)%1-.5)<.04)|(abs((x-z)%1-.5)<.04); a[m]=rgb((.42,.50,.70)); 
    if st=='jardin':
        n=np.zeros((N,N)); [n.__iadd__(np.sin(x*pi*f+p)*np.sin(z*pi*f+q)/f) for f,p,q in ((1,.0,.5),(2,1.3,.2),(4,2.1,1.7),(6,.4,2.2))]; a*=(1+.20*np.round(n*2)/2)[...,None]; q=r.rand(60,2)*2; [a.__setitem__((abs(x-u)<.02)&(abs(z-w)<.05),rgb((.46,.66,.30))) for u,w in q]; [a.__setitem__(np.hypot(x-u,z-w)<.035,rgb([(1,.88,.5),(1,.65,.85),(.85,.9,1)][i%3])) for i,(u,w) in enumerate(q[:5+v*2])]
        if v==3: [a.__setitem__(np.hypot((x-u),(z-w))<.26,rgb((.62,.64,.60))) for u,w in ((.5,.5),(1.4,.9),(.8,1.5))]
    if st=='noche': q=r.rand(26,3)*2; [(a.__setitem__(np.hypot(x-u,z-w)<.012+.012*t,rgb((.85,.9,1))),e.__setitem__(np.hypot(x-u,z-w)<.012+.012*t,.9)) for u,w,t in q]; m=(x<.03)|(z<.03); a[m]=rgb((.70,.55,.28)); 
    if st=='noche' and v==3: d=np.hypot(x-1,z-1); m=(abs(d-.5)<.03); a[m]=rgb((1,.78,.36)); e[m]=.6
    if st=='colmena':
        q=r.rand(14,2)*2; d=np.min([np.hypot((x-u+1)%2-1,(z-w+1)%2-1) for u,w in q],0); D2_=np.sort([np.hypot((x-u+1)%2-1,(z-w+1)%2-1) for u,w in q],0); edge=D2_[1]-D2_[0]; a*=(1.12-.35*(d>.22))[...,None]; a[edge<.05]=rgb((.52,.26,.52)); m=(d<.05)&(v%2==1); a[m]=rgb((.65,1,.32)); e[m]=.8
    if st=='ruinas': stones(4); n=np.sin(x*pi*2+v)+np.sin(z*pi*3+1.2*v)+r.uniform(-.7,.7,(N,N)); a[n>1.35]=rgb((.34,.50,.26))
    if st=='arena':
        stones(4,.74)
        if v==3: d=np.maximum(abs(x-1),abs(z-1)); m=(abs(d-.62)<.04)|(abs(abs(x-1)+abs(z-1)-.5)<.04); a[m]=rgb((.18,.62,.60)); m=(abs(x-1)+abs(z-1))<.16; a[m]=rgb((.25,.92,.86)); e[m]=.7
    if st=='hielo': q=r.rand(9,2)*2; D3=np.sort([np.hypot((x-u+1)%2-1,(z-w+1)%2-1) for u,w in q],0); a*=(1.06-.12*(D3[0]>.3))[...,None]; a[D3[1]-D3[0]<.025]=rgb((.92,.98,1)); 
    if st=='basalto': q=r.rand(10,2)*2; D3=np.sort([np.hypot((x-u+1)%2-1,(z-w+1)%2-1) for u,w in q],0); a*=(1.12-.25*(D3[0]>.28))[...,None]; m=D3[1]-D3[0]<(.035 if v>1 else .02); a[m]=rgb((1,.42,.12) if v>1 else (.12,.10,.13)); e[m]=.8 if v>1 else 0
    if st=='marmol': tiles(2,.80,False,.02); n=np.sin(x*pi+2.2*np.sin(z*pi+v)+v)*1; a[abs(n)<.05]=rgb((.76,.73,.86)); m=(x<.035)|(z<.035); a[m]=rgb((.95,.78,.42)); 
    if st=='marmol' and v==3: d=np.hypot(x-1,z-1); m=abs(d-.6)<.035; a[m]=rgb((.98,.80,.40)); m=d<.22; a[m]=rgb((.70,.62,.86))
    return np.clip(a,0,255),e
