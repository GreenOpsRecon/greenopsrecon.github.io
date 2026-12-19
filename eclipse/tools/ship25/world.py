# Rasteriza las máscaras de suelo (píxeles) a una rejilla en metros (mundo). Devuelve walk[nivel], altura.
import cv2,numpy as np,sys; sys.path.insert(0,'.')
from iso import *; import floors
CELL=0.1; X0,X1,Z0,Z1=-50.0,25.0,-15.0,65.0
NX,NZ=int((X1-X0)/CELL),int((Z1-Z0)/CELL)
gx=(np.arange(NX)+.5)*CELL+X0; gz=(np.arange(NZ)+.5)*CELL+Z0
GX,GZ=np.meshgrid(gx,gz)         # [NZ,NX]
def sample(mask,Y):
    px=OX+(GX-GZ)*C*S; py=OY+(GX+GZ)*C*T*S-Y*CP*S
    ix=np.round(px).astype(int); iy=np.round(py).astype(int)
    ok=(ix>=0)&(iy>=0)&(ix<mask.shape[1])&(iy<mask.shape[0])
    out=np.zeros(GX.shape,np.uint8); out[ok]=mask[iy[ok],ix[ok]]; return out
def build():
    W={k:sample(floors.mask(k),LV[k]) for k in 'DUT'}
    return W
