import cv2,numpy as np,sys; sys.path.insert(0,'.')
from iso import *; from seg import labels
SRC='../../assets/ship25/ship.jpg'
im,lb=labels(SRC)
SEEDS={'D':{'right':(2100,620),'red':(500,1050),'oct':(1300,1050),'cream':(2100,1050),'yel':(1600,1340),'left':(300,600),'walk':(1000,830),'ct':(1290,700),'walk2':(1700,880)},
       'U':{'U':(860,430),'strip':(1600,470)},'T':{'dome':(1300,300)}}
KILL=[[(1640,648),(1905,788),(1908,942),(1640,800)],[(195,520),(462,392),(462,548),(205,670)]]   # cara de la pared frontal con puerta
def mask(level):
    m=np.zeros(lb.shape,np.uint8)
    for k,(x,y) in SEEDS[level].items():
        l=lb[y,x]; assert l>0,(k,x,y); print(level,k,l,int((lb==l).sum())); m|=(lb==l).astype(np.uint8)
    m=cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(5,5)))
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(25,25)))
    for pl in KILL: cv2.fillPoly(m,[np.array(pl,np.int32)],0)
    return m
