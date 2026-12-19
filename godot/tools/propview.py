# Visor de huellas: python3 propview.py out.jpg x0 y0 x1 y1  (coordenadas 2000 px)
import sys, json, numpy as np, cv2, struct
from PIL import Image
import importlib; P=importlib.import_module('props_def')
A='../assets/'; K=2576/2000
F=cv2.cvtColor(np.array(Image.open(A+'ship_full.jpg').convert('RGB')),cv2.COLOR_RGB2BGR)
J=json.load(open(A+'ship25.json')); S,OX,OY,T=J['S'],J['OX'],J['OY'],J['T']; CP=(1-T*T)**.5; C=2**-.5
def to_px(X,Z,Y): return (OX+(X-Z)*C*S, OY+(X+Z)*C*T*S-Y*CP*S)
def to_w(px,py,h): 
    u=(px-OX)/(C*S); v=(py-OY+h*CP*S)/(C*T*S); return ((u+v)/2,(v-u)/2)
if __name__=='__main__':
    out=sys.argv[1]; x0,y0,x1,y1=[int(float(v)*K) for v in sys.argv[2:6]]
    im=F.copy()
    for n,fx,fy,wx,wz,ht,sol in P.PROPS:
        for h in (0,1.4,2.8):
            pass
        h=float(globals().get('LV',{}).get(n,0))
        X,Z=to_w(fx*K,fy*K,0)
        c=[(X+a*wx/2,Z+b*wz/2) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]
        base=np.array([to_px(x,z,0) for x,z in c],np.int32)
        top=np.array([to_px(x,z,ht) for x,z in c],np.int32)
        cv2.polylines(im,[base],True,(0,0,255),2); cv2.polylines(im,[top],True,(0,255,255),1)
        for a,b in zip(base,top): cv2.line(im,tuple(a),tuple(b),(0,255,255),1)
        cv2.putText(im,n,(int(fx*K),int(fy*K)),cv2.FONT_HERSHEY_SIMPLEX,.6,(255,255,0),2)
    cr=im[y0:y1,x0:x1]; cr=cv2.resize(cr,None,fx=1.5,fy=1.5,interpolation=cv2.INTER_CUBIC)
    cv2.imwrite(out,cr)
