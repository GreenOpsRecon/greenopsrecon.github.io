"""Definición del esqueleto humanoide a partir de un perfil JSON (lado izquierdo +X; el derecho se espeja)."""
import numpy as np
def mirror(p): return (-p[0], p[1], p[2])
def build(P):
    """-> [(nombre, padre, cabeza, cola, deforma)]"""
    B=[]; tails={}
    def add(n,par,h,t,d=True):
        if h is None: h=tails[par]
        B.append((n,par,tuple(h),tuple(t),d)); tails[n]=tuple(t)
    f=P['floor']; cy=P['cy']; s=P['spine']
    add('root',None,(0,cy,f),(0,cy,f+0.1),False)
    add('pelvis','root',s['pelvis'][0],s['pelvis'][1])
    for n,p in (('spine_01','pelvis'),('spine_02','spine_01'),('spine_03','spine_02'),('neck','spine_03'),('head','neck')): add(n,p,None,s[n])
    for sd,sg in (('L',1),('R',-1)):
        m=(lambda q:q) if sg==1 else mirror
        a=P['arm']; c=a['clavicle']
        add('clavicle_'+sd,'spine_03',m(c[0]),m(c[1]))
        add('upperarm_'+sd,'clavicle_'+sd,None,m(a['upperarm'])); add('forearm_'+sd,'upperarm_'+sd,None,m(a['forearm'])); add('hand_'+sd,'forearm_'+sd,None,m(a['hand']))
        h0=np.array(a['forearm']); d=np.array(a['hand'])-h0; d/=np.linalg.norm(d)
        for n,yo,L in (('index',-0.035,[0.045,0.032,0.026]),('middle',-0.012,[0.048,0.034,0.027]),('ring',0.01,[0.045,0.032,0.026]),('pinky',0.03,[0.036,0.026,0.022])):
            pos=h0+d*0.085+np.array([0,yo,0]); prev='hand_'+sd
            for i,l in enumerate(L,1):
                nm=f'{n}_0{i}_{sd}'; t=pos+d*l; add(nm,prev,m(tuple(pos)),m(tuple(t))); prev=nm; pos=t
        pos=h0+d*0.04+np.array([0.0,-0.05,0.0]); prev='hand_'+sd
        for i,l in enumerate((0.035,0.03,0.028),1):
            nm=f'thumb_0{i}_{sd}'; t=pos+d*l+np.array([0,-0.012,0]); add(nm,prev,m(tuple(pos)),m(tuple(t))); prev=nm; pos=t
        lg=P['leg']; th=lg['thigh']
        add('thigh_'+sd,'pelvis',m(th[0]),m(th[1])); add('calf_'+sd,'thigh_'+sd,None,m(lg['calf'])); add('foot_'+sd,'calf_'+sd,None,m(lg['foot'])); add('toes_'+sd,'foot_'+sd,None,m(lg['toes']))
    sk=P['sockets']
    for sd,sg in (('R',-1),('L',1)):
        h=np.array(P['arm']['forearm']); hd=np.array(P['arm']['hand']); c=(h+hd)/2; c[0]*=sg
        add('socket_hand_'+sd,'hand_'+sd,tuple(c),(c[0],c[1]-0.08,c[2]),False)
    add('socket_back','spine_03',tuple(sk['socket_back']),(sk['socket_back'][0],sk['socket_back'][1],sk['socket_back'][2]+0.1),False)
    add('socket_hip','pelvis',tuple(sk['socket_hip']),(sk['socket_hip'][0],sk['socket_hip'][1],sk['socket_hip'][2]+0.1),False)
    return B
