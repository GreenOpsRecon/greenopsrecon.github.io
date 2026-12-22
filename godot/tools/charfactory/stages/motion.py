"""Motor de animación de combate: poses por claves -> esqueleto (FK/IK propio en mathutils, sin depender del grafo de Blender).
Marco del personaje: r = derecha, f = delante, u = arriba (metros). Ángulos en grados. Dirección (az,el): az 0 = delante, + = izquierda; el + = arriba (el > 90 = por encima de la cabeza hacia atrás).
Canales de una pose (lo que no se indica se hereda de la clave anterior):
  z,px,py      altura (+ sube), desplazamiento lateral y adelante de la pelvis
  yw,fl,rl     giro completo del cuerpo (+ izquierda), voltereta adelante (+) y rueda lateral hacia la derecha (+), alrededor de la pelvis
  hy,hp,hr     cadera respecto al cuerpo: giro, cabeceo adelante, ladeo a la derecha    sy,sp,sr   torso respecto a la cadera (se reparte en 3 vértebras)
  hd,hn        cabeza: giro y cabeceo extra; `look` 1 = mira siempre al frente (compensa el torso)
  R            mano derecha (az,el,distancia) desde el pecho en el marco del cuerpo      B   dirección del arma (az,el)
  L            mano izquierda (az,el,distancia); g,gl = agarra el asta a `g` m de la derecha con peso `gl`      BL  dirección del arma izquierda
  A,C          pie izquierdo / derecho (r,f,u) respecto a su reposo; tA,tC = punta abajo      air  0 = pies en el suelo, 1 = piernas solidarias con el cuerpo
  mv           avance acumulado (m): lo aplica el juego, no se dibuja       wl  longitud de la cuerda del látigo      hide 1 = arma guardada
Cada clave = (segundos, {canales}, suavizado hacia esta clave)."""
import math
from mathutils import Vector, Matrix, Quaternion, Euler
SCAL=dict(z=-.04,px=0,py=0,yw=0,fl=0,rl=0,hy=0,hp=0,hr=0,sy=0,sp=4,sr=0,hd=0,hn=0,look=1,g=-.35,gl=0,tA=0,tC=0,air=0,mv=0,wl=1.6,hide=0,curl=1)
VEC=dict(R=(-20,-25,.42),B=(20,50),L=(35,-35,.38),BL=(-20,50),A=(0,.14,0),C=(0,-.16,0))
LAG=dict(R=.012,L=.012,B=.028,BL=.028,sy=.006,sp=.006,hd=.0,wl=.02)     # retraso por canal (s): cadera -> torso -> brazo -> arma = inercia
def _io(u): return u*u*(3-2*u)
EASE={'lin':lambda u:u,'io':_io,'in':lambda u:u**2.4,'in3':lambda u:u**3.2,'out':lambda u:1-(1-u)**2.6,'snap':lambda u:1-(1-u)**4.2,
      'back':lambda u:1+2.2*(u-1)**3+1.2*(u-1)**2,'ant':lambda u:u*u*(2.4*u-1.4),'hold':lambda u:0.0 if u<1 else 1.0}
def _l(a,b,u): return tuple(x+(y-x)*u for x,y in zip(a,b)) if isinstance(a,tuple) else a+(b-a)*u
class Track:
    """claves -> valor de cada canal en t. Suavizado 'c' = curva Catmull-Rom (movimiento continuo que no se frena en la clave)."""
    def __init__(s,keys,base,loop=False):
        s.loop=loop; st=dict(SCAL); st.update(VEC); st.update(base); s.k=[]
        for k in keys:
            st=dict(st); st.update({a:(tuple(b) if isinstance(b,(list,tuple)) else b) for a,b in k[1].items()}); s.k.append((float(k[0]),dict(st),k[2] if len(k)>2 else 'io'))
        s.dur=s.k[-1][0]
    def at(s,ch,t):
        K=s.k
        if t<=K[0][0]: return K[0][1][ch]
        if t>=K[-1][0]: return K[-1][1][ch]
        i=1
        while K[i][0]<t: i+=1
        a,b=K[i-1],K[i]; h=b[0]-a[0]; u=(t-a[0])/h; e=b[2]
        if e!='c': return _l(a[1][ch],b[1][ch],EASE[e](u))
        p0=K[i-2] if i>1 else ((K[-2][0]-s.dur,K[-2][1]) if s.loop else a); p3=K[i+1] if i+1<len(K) else ((K[1][0]+s.dur,K[1][1]) if s.loop else b); va,vb=a[1][ch],b[1][ch]; v0,v3=p0[1][ch],p3[1][ch]
        def H(x0,x1,x2,x3):
            m1=(x2-x0)/max(b[0]-p0[0],1e-5)*h if p0 is not a else (x2-x1); m2=(x3-x1)/max(p3[0]-a[0],1e-5)*h if p3 is not b else (x2-x1)
            u2=u*u; u3=u2*u; return (2*u3-3*u2+1)*x1+(u3-2*u2+u)*m1+(-2*u3+3*u2)*x2+(u3-u2)*m2
        return tuple(H(*q) for q in zip(v0,va,vb,v3)) if isinstance(va,tuple) else H(v0,va,vb,v3)
    def pose(s,t,loop=False):
        """promedia 5 muestras alrededor de t (σ≈8 ms): redondea los cambios bruscos de velocidad sin perder el chasquido del golpe"""
        o={}
        for ch in list(SCAL)+list(VEC):
            c=t-LAG.get(ch,0); acc=None
            for d,w in ((-.014,.1),(-.007,.24),(0,.32),(.007,.24),(.014,.1)):
                q=c+d; q=q%s.dur if loop else q; v=s.at(ch,q); v=tuple(x*w for x in v) if isinstance(v,tuple) else v*w
                acc=v if acc is None else (tuple(x+y for x,y in zip(acc,v)) if isinstance(v,tuple) else acc+v)
            o[ch]=acc
        return o
I3=Matrix.Identity(3); UP=Vector((0,0,1)); RT=Vector((-1,0,0)); FW=Vector((0,-1,0))
def cf(r,f,u): return Vector((-r,-f,u))
def rot(ax,d): return Matrix.Rotation(math.radians(d),3,ax)
def dirv(az,el): a,e=math.radians(az),math.radians(el); return cf(-math.sin(a)*math.cos(e),math.cos(a)*math.cos(e),math.sin(e))
def frame(y,x):
    """base ortonormal con Y=y exacto y X lo más parecido posible a x"""
    y=y.normalized(); x=x-y*x.dot(y); x=x.normalized() if x.length>1e-5 else y.orthogonal().normalized(); return Matrix((x,y,x.cross(y))).transposed()
class Body:
    def __init__(s,arm,aa=30,al=9,floor=-.999):
        s.arm=arm; B=arm.data.bones; s.names=[b.name for b in B]; s.par={b.name:(b.parent.name if b.parent else None) for b in B}
        s.h={b.name:b.head_local.copy() for b in B}; s.t={b.name:b.tail_local.copy() for b in B}; s.rq={b.name:b.matrix_local.to_quaternion() for b in B}; s.floor=floor
        s.G={}   # dedos: puño cerrado (1) y mano relajada (0)
        for sd,g in (('L',1),('R',-1)):
            R=Quaternion((0,1,0),math.radians(g*aa))
            for k,(cu,th) in ((1,(66,38)),(0,(24,12))):
                for n,w in (('index',1.0),('middle',1.1),('ring',1.1),('pinky',1.0)):
                    for i,q in enumerate((.9,1.1,.8),1): s.G[(k,f'{n}_0{i}_{sd}')]=R.inverted()@Euler((0,math.radians(g*cu*w*q),0)).to_quaternion()@R
                for i,q in enumerate((.6,.9,.9),1): s.G[(k,f'thumb_0{i}_{sd}')]=R.inverted()@Euler((0,math.radians(g*th*q),0)).to_quaternion()@R
        for b in arm.pose.bones: b.rotation_mode='QUATERNION'
        s.order=[];
        def walk(b): s.order.append(b.name); [walk(c) for c in b.children]
        [walk(b) for b in B if not b.parent]
    def solve(s,P,edge=None,edgeL=None):
        """pose -> {hueso: rotación en el mundo (delta sobre el reposo)}, posiciones, armas. No toca Blender."""
        h,t=s.h,s.t; D={}; X={}
        yaw=rot(UP,P['yw']); pel0=h['pelvis']; hip_h=pel0.z-s.floor
        Bm=yaw@rot(FW,P['rl'])@rot(RT,-P['fl']); air=min(1,max(0,P['air']))
        Dh=Bm@rot(UP,P['hy'])@rot(RT,-P['hp'])@rot(FW,P['hr'])
        off=yaw@cf(P['px'],P['py'],0)+Vector((0,0,P['z']))
        legs={}
        for sd,ch,tp in (('L','A','tA'),('R','C','tC')):
            f0=h['foot_'+sd]; o=P[ch]; o=(o[0],max(-.43,min(.64,o[1])),o[2]+.10*math.sin(math.radians(max(0,P[tp])))*(1-air)); g=Vector((pel0.x,pel0.y,0)); g0=Vector((f0.x*.72,f0.y,f0.z))
            wg=g+yaw@(g0-g+cf(*o)); wa=None; legs[sd]=(wg,g0-pel0+cf(*o),P[tp])
        drop=0.0
        for it in range(5):
            pel=pel0+off-Vector((0,0,drop)); D['pelvis']=Dh; X['pelvis']=pel; worst=0; tg={}
            for sd in 'LR':
                T=legs[sd][0]*(1-air)+(pel+Bm@legs[sd][1])*air; S=pel+Dh@(h['thigh_'+sd]-pel0); l1=(h['calf_'+sd]-h['thigh_'+sd]).length; l2=(h['foot_'+sd]-h['calf_'+sd]).length
                T.z=max(T.z,s.floor+.028+.07*air); tg[sd]=(S,T,l1,l2); worst=max(worst,(T-S).length-(l1+l2)*.985)
            if worst<=.002 or air>.5: break
            drop+=worst*1.15
        for sd,sg in (('L',1),('R',-1)):
            S,T,l1,l2=tg[sd]; d=T-S; L=min(d.length,(l1+l2)*.997); L=max(L,.16); dn=d.normalized() if d.length>1e-5 else -UP
            pole=(Dh@Vector((sg*.16,-1,.10))); pole=pole-dn*pole.dot(dn); pole=pole.normalized() if pole.length>1e-4 else FW
            a=(l1*l1-l2*l2+L*L)/(2*L); hh=math.sqrt(max(0,l1*l1-a*a)); K=S+dn*a+pole*hh; F=S+dn*L
            hinge=dn.cross(pole); r1=h['calf_'+sd]-h['thigh_'+sd]; r2=h['foot_'+sd]-h['calf_'+sd]; h0=r1.normalized().cross(Vector((0,-1,0)))
            D['thigh_'+sd]=frame(K-S,hinge)@frame(r1,h0).transposed(); D['calf_'+sd]=frame(F-K,hinge)@frame(r2,h0).transposed(); X['thigh_'+sd]=S; X['calf_'+sd]=K; X['foot_'+sd]=F
            lift=max(0,min(1,(F.z-s.floor-.05)/.35)); base=yaw@rot(UP,sg*9); fr=base@rot(RT,-(P['tA' if sd=='L' else 'tC']))   # pie plano en el suelo; en el aire sigue la espinilla
            free=D['calf_'+sd]@rot(RT,-28); w=max(air,lift*.85); D['foot_'+sd]=fr.to_quaternion().slerp(free.to_quaternion(),w).to_matrix(); D['toes_'+sd]=D['foot_'+sd]
        p=pel0; prev='pelvis'
        for n,w in (('spine_01',.3),('spine_02',.66),('spine_03',1.0)):
            X[n]=X[prev]+D[prev]@(h[n]-h[prev]); D[n]=Dh@rot(UP,P['sy']*w)@rot(RT,-P['sp']*w)@rot(FW,P['sr']*w); prev=n
        Ds=D['spine_03']; X['neck']=X['spine_03']+Ds@(h['neck']-h['spine_03'])
        face=yaw@rot(FW,P['rl'])@rot(RT,-P['fl']); dq=Ds.to_quaternion(); tq=face.to_quaternion(); k=P['look']
        q=dq.slerp(tq,.92*k); ang=2*math.acos(min(1,abs(dq.dot(q)))); lim=math.radians(82)
        if ang>lim: q=dq.slerp(q,lim/ang)
        Hd=q.to_matrix()@rot(UP,P['hd'])@rot(RT,-P['hn']); D['neck']=dq.slerp(Hd.to_quaternion(),.45).to_matrix(); X['head']=X['neck']+D['neck']@(h['head']-h['neck']); D['head']=Hd
        chest=X['spine_03']+Ds@(Vector((0,.0,.50))-h['spine_03']); W={}
        rb=Bm@dirv(*P['B']); lb=Bm@dirv(*P['BL'])
        def arm(sd,tgt,bl,grip):
            cl='clavicle_'+sd; ua='upperarm_'+sd; fa='forearm_'+sd; ha='hand_'+sd; sg=1 if sd=='L' else -1
            X[cl]=X['spine_03']+Ds@(h[cl]-h['spine_03']); S0=X[cl]+Ds@(h[ua]-h[cl]); dv=tgt-S0
            c0=(S0-X[cl]).normalized(); shr=min(.42,max(0,dv.length-.42)*1.1); c1=(c0+dv.normalized()*shr).normalized(); D[cl]=c0.rotation_difference(c1).to_matrix()@Ds   # el hombro acompaña al alcance
            S=X[cl]+D[cl]@(h[ua]-h[cl]); X[ua]=S; r1=h[fa]-h[ua]; r2=h[ha]-h[fa]; l1,l2=r1.length,r2.length; so=h['socket_hand_'+sd]-h[ha]; hd0=(t[ha]-h[ha]).normalized()
            wr=tgt; fd=dv.normalized()
            for it in range(3):
                d=wr-S; L=max(.14,min(d.length,(l1+l2)*.995)); dn=d.normalized()
                pole=Ds@Vector((sg*.75,.35,-.62)); pole=pole-dn*pole.dot(dn); pole=pole.normalized() if pole.length>1e-4 else -UP
                a=(l1*l1-l2*l2+L*L)/(2*L); hh=math.sqrt(max(0,l1*l1-a*a)); E=S+dn*a+pole*hh; F=S+dn*L; fd=(F-E).normalized()
                if grip and bl is not None:
                    hv=fd-bl*fd.dot(bl)
                    if hv.length<.25: hv=hv+(pole-bl*pole.dot(bl))*-.6
                    Dhn=frame(bl,hv)@frame(Vector((0,-1,0)),hd0).transposed()
                else: Dhn=None
                hinge=dn.cross(-pole); h0=r1.normalized().cross(r2.normalized()); h0=h0 if h0.length>.05 else Vector((sg,0,0))
                fm=frame(fd,hinge)@frame(r2,h0).transposed(); Dhn=Dhn or fm; wr=tgt-Dhn@so
            D[ua]=frame(E-S,hinge)@frame(r1,h0).transposed(); D[fa]=fm; D[ha]=Dhn; X[fa]=E; X[ha]=F; return F+Dhn@so
        RP=arm('R',chest+Bm@(dirv(P['R'][0],P['R'][1])*P['R'][2]),rb,True); lt=chest+Bm@(dirv(P['L'][0],P['L'][1])*P['L'][2]); gl=min(1,max(0,P['gl']))
        if gl>0: lt=lt.lerp(RP+rb*P['g'],gl)
        LP=arm('L',lt,(rb if P['g']>0 else rb) if gl>.5 else lb,P['curl']>.5)
        low=min(X[k].z-(.12 if k=='head' else .05) for k in ('foot_L','foot_R','head','hand_L','hand_R','calf_L','calf_R','pelvis','spine_03')); up=max(0,s.floor+.0-low)   # nada atraviesa el suelo
        if air>.3 and up>0:
            for k in X: X[k]=X[k]+Vector((0,0,up))
            RP=RP+Vector((0,0,up)); LP=LP+Vector((0,0,up))
        W['R']=(RP,rb); W['L']=(LP,lb if gl<=.5 else rb); W['bm']=Bm; W['fore']=D['forearm_R']@(t['forearm_R']-h['forearm_R']).normalized(); return D,X,W
    def apply(s,D,X,P):
        """escribe la pose en los huesos de Blender"""
        pb=s.arm.pose.bones; Dq={'root':Quaternion()}; cu=P['curl']>.5
        for n in s.order:
            p=s.par[n]; b=pb[n]; dp=Dq.get(p,Quaternion()) if p else Quaternion()
            if n in D: dw=D[n].to_quaternion()
            elif (1,n) in s.G: dw=dp@s.G[(1 if (n.endswith('_R') or cu) else 0,n)]
            else: dw=dp
            Dq[n]=dw; r=s.rq[n]; b.rotation_quaternion=r.inverted()@(dp.inverted()@dw)@r
            b.location=r.inverted()@(X['pelvis']-s.h['pelvis']) if n=='pelvis' else (0,0,0)
def edges(tr,body,loop,hz=120,ln=1.0,side='R'):
    """dirección de corte (perpendicular a la hoja) según la velocidad de la punta, suavizada: el filo siempre va por delante"""
    n=max(2,int(tr.dur*hz)); W=[]
    for i in range(n+1): p=tr.pose(i/hz,loop); D,X,w=body.solve(p); W.append((w[side][0]+w[side][1]*ln,w[side][1],w['fore']))
    V=[]
    for i in range(n+1):
        a,b=W[max(0,i-1)],W[min(n,i+1)]; v=(b[0]-a[0])*(hz/2); d=W[i][1]; V.append(v-d*v.dot(d))
    out=[]; k=int(.05*hz)
    for i in range(n+1):
        d=W[i][1]; e=W[i][2]; e=(e-d*e.dot(d))*1.2
        for j in range(-k,k+1):
            q=min(n,max(0,i+j)); w=math.exp(-(j/(k*.5))**2); v=V[q]; e=e+v*w*min(1,v.length/6)/3
        e=e-d*e.dot(d); out.append(e.normalized() if e.length>1e-4 else d.orthogonal().normalized())
    for i in range(1,n+1):   # sin giros bruscos de muñeca
        a=out[i-1]; b=out[i]; ang=a.angle(b,0); m=math.radians(30)
        if ang>m: ax=a.cross(b); ax=ax if ax.length>1e-4 else W[i][1]; b=Matrix.Rotation(m,3,ax.normalized())@a; d=W[i][1]; b=b-d*b.dot(d); out[i]=b.normalized() if b.length>1e-4 else a
    return lambda t:out[min(n,max(0,int(round((t%tr.dur if loop else t)*hz))))],[v.length for v in V],W
def sample_times(tr,speed,loop,hits=(),hz=120,fast=1/30,slow=1/12,cancel=9):
    """reparto de fotogramas: a 30 fps donde el arma o el cuerpo van rápido y a 12-15 fps en preparaciones y poses mantenidas"""
    if loop: n=max(4,int(round(tr.dur*slow**-1))); return [tr.dur*i/n for i in range(n)]
    t=0.0; out=[0.0]; H=sorted(hits)
    while True:
        i=min(len(speed)-1,int(t*hz)); v=max(speed[i:min(len(speed),i+5)]); step=slow+(fast-slow)*min(1,max(0,(v-3)/9.0)); nt=t+(max(step,1/15) if t>cancel+.04 else step)   # la recuperación no necesita 30 fps
        for x in H:
            if t+.012<x<=nt+.02: nt=x
        t=nt
        if t>=tr.dur-.02: break
        out.append(t)
    return out
