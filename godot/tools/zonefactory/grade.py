"""Corrección de color común (look «bosque misterioso»): sombras frías violeta-azuladas, luces cálidas, saturación por categoría."""
import numpy as np
SHADOW=np.array([.10,.11,.24]); WARM=np.array([.05,.035,.0])
CAT={ # sat, contraste, brillo, tinte multiplicativo
 'tree':(1.25,1.12,.96,(.93,1.02,.98)), 'bush':(1.25,1.1,.95,(.92,1.03,.97)), 'small':(1.3,1.1,.92,(.9,1.05,.92)),
 'rock':(.85,1.1,1.45,(.92,.98,1.1)), 'cliff':(.85,1.1,1.4,(.9,.97,1.12)), 'ruin':(.85,1.1,1.25,(.97,1.0,1.04)), 'prop':(.9,1.1,1.0,(1,1,1.0)),
 'bridge':(.8,1.1,1.0,(.98,1.0,1.02)), 'crystal':(1.2,1.0,1.1,(1,1,1)), 'cave':(.85,1.1,1.3,(.9,.95,1.1)),
 'grass':(1.35,1.18,1.0,(.9,1.04,.9)), 'dirt':(1.0,1.15,1.0,(1.02,.98,.92)), 'sand':(.95,1.05,1.0,(1.02,1.0,.92)), 'forest':(1.2,1.15,.82,(.88,1.0,.92)),
 'stone':(.8,1.12,1.0,(.97,1.0,1.04)), 'moss':(1.3,1.12,.9,(.9,1.04,.9)), 'rockg':(.75,1.15,.78,(.88,.96,1.12)), 'water':(1.0,1.0,1.0,(1,1,1))}
def grade(rgb,cat):
    """rgb float 0-1 (...,3)"""
    s,c,b,t=CAT[cat]; x=np.clip(rgb,0,1)*np.array(t)*b
    lum=(x@np.array([.3,.59,.11]))[...,None]
    x=lum+(x-lum)*s; x=.5+(x-.5)*c
    lum=np.clip((x@np.array([.3,.59,.11]))[...,None],0,1)
    x=x*(1-.34*(1-lum)**1.6)+SHADOW*.34*(1-lum)**1.6+WARM*lum**3
    return np.clip(x,0,1)
