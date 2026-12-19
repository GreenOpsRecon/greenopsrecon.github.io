# Proyección isométrica de ship.jpg (2576x1449). Mundo en metros: X,Z suelo, Y arriba. Cámara mira hacia -X-Z.
import math
T=math.tan(math.radians(27.05)); CP=math.sqrt(1-T*T); C=math.sqrt(.5)
S=52.0; OX,OY=2000.0,480.0
LV={'D':0.0,'U':1.4,'T':2.8}
def P(X,Z,Y=0.0): return (OX+(X-Z)*C*S, OY+(X+Z)*C*T*S-Y*CP*S)
def inv(px,py,Y=0.0):
    a=(px-OX)/(C*S); b=(py-OY+Y*CP*S)/(C*T*S); return ((a+b)/2,(b-a)/2)
