# Definición del esqueleto de PROJECT ECLIPSE (coordenadas Blender: X+ = izquierda del personaje, -Y = delante, Z arriba).
# Medidas obtenidas del modelo (model_remesh.fbx, 1.993 m): suelo z=-0.999, coronilla z=0.994.
import re
FLOOR=-0.999; CY=-0.03
def mirror(p): return (-p[0],p[1],p[2])
# (nombre, padre, cabeza, cola, deform)
SPINE=[('root',None,(0,CY,FLOOR),(0,CY,-0.90),False),
 ('pelvis','root',(0,CY,-0.16),(0,CY,-0.03),True),
 ('spine_01','pelvis',None,(0,CY,0.11),True),
 ('spine_02','spine_01',None,(0,CY,0.27),True),
 ('spine_03','spine_02',None,(0,CY,0.43),True),
 ('neck','spine_03',None,(0,-0.02,0.57),True),
 ('head','neck',None,(0,-0.007,0.994),True)]
ARM=[('clavicle','spine_03',(0.03,CY,0.44),(0.17,0.02,0.41),True),
 ('upperarm','clavicle',None,(0.215,0.025,0.14),True),
 ('forearm','upperarm',None,(0.24,-0.02,-0.07),True),
 ('hand','forearm',None,(0.238,-0.03,-0.17),True)]
LEG=[('thigh','pelvis',(0.10,-0.02,-0.16),(0.105,0.0,-0.60),True),
 ('calf','thigh',None,(0.125,0.04,-0.92),True),
 ('foot','calf',None,(0.165,-0.07,-0.975),True),
 ('toes','foot',None,(0.172,-0.17,-0.99),True)]
# dedos: base y/x en la palma; 3 falanges hacia abajo
FING={'index':(0.238,-0.055),'middle':(0.24,-0.035),'ring':(0.238,-0.015),'pinky':(0.234,0.005)}
def fingers(side):
    out=[]
    for n,(x,y) in FING.items():
        z0=-0.12 if n!='pinky' else -0.115
        L=[0.045,0.032,0.026] if n!='pinky' else [0.036,0.026,0.022]
        prev='hand'; z=z0; first=True
        for i,l in enumerate(L,1):
            nm=f'{n}_0{i}'; out.append((nm,prev,(x,y,z),(x-.002*i,y-.001*i,z-l),True)); prev=nm; z-=l
    out+= [('thumb_01','hand',(0.228,-0.045,-0.1),(0.222,-0.07,-0.135),True),('thumb_02','thumb_01',None,(0.217,-0.083,-0.17),True),('thumb_03','thumb_02',None,(0.213,-0.09,-0.2),True)]
    return out
SOCK=[('socket_hand_R','hand_R',(-0.238,-0.03,-0.13),(-0.238,-0.12,-0.13),False),
      ('socket_hand_L','hand_L',(0.238,-0.03,-0.13),(0.238,-0.12,-0.13),False),
      ('socket_back','spine_03',(0.0,0.09,0.30),(0.0,0.09,0.40),False),
      ('socket_hip','pelvis',(0.17,-0.03,-0.14),(0.17,-0.03,-0.04),False)]
def build():
    B=[]; tails={}
    def add(n,par,h,t,d):
        if h is None: h=tails[par]
        B.append((n,par,h,t,d)); tails[n]=t
    for n,p,h,t,d in SPINE: add(n,p,h,t,d)
    for s,sg in (('L',1),('R',-1)):
        mp=(lambda q:q) if sg==1 else mirror
        for n,p,h,t,d in ARM+fingers('L')+LEG:
            nm=n+'_'+s; par=(p+'_'+s) if p not in ('spine_03','pelvis') else p
            hh=None if h is None else mp(h)
            add(nm,par,hh,mp(t),d) if True else None
            # dedos y raíz de mano: el padre ya lleva sufijo
    for n,p,h,t,d in SOCK: add(n,p,h,t,d)
    return B
