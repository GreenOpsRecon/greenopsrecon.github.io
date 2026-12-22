# Vista previa isométrica (para el menú de despliegue): una losa por celda con el color de su capa dominante, props como puntos.
# uso: python3 make_preview.py layout.json salida.png [corrupt]
import sys, json, math
from PIL import Image, ImageDraw
L=json.load(open(sys.argv[1])); N=L['meta']['N']; W=1280; HH=int(W*0.5106251612*1.0); PX=W/(2*N); PY=PX*0.5106251612*1.0
COL={'base':(70,120,58),'forest':(46,86,52),'moss':(60,104,70),'sand':(190,172,120),'dirt':(128,98,64),'rockg':(96,100,112),'stone':(138,140,150),'water':(46,110,150)}
if len(sys.argv)>3 and sys.argv[3]=='corrupt': COL={'base':(70,52,84),'forest':(52,30,66),'moss':(120,52,120),'sand':(150,160,90),'dirt':(92,84,98),'rockg':(78,74,96),'stone':(118,114,132),'water':(110,220,70)}   # Zona 01
ORDER=['forest','moss','sand','dirt','rockg','stone']
im=Image.new('RGB',(W,int(2*N*PY)+40),(8,12,16)); d=ImageDraw.Draw(im)
def tile(i,j,c):
    cx=W/2+(i-j)*PX; cy=20+(i+j+1)*PY
    d.polygon([(cx,cy-PY),(cx+PX,cy),(cx,cy+PY),(cx-PX,cy)],fill=c)
for j in range(N):
    for i in range(N):
        k=j*N+i; c=COL['base']
        for n in ORDER:
            m=int(L['layers'][n][k],16)
            if m>=7: c=COL[n]
        if int(L['water'][k],16)>=7: c=COL['water']
        tile(i,j,c)
def P(x,z,r,c):
    cx=W/2+(x-z)/2*PX; cy=20+(x+z)/2*PY; d.ellipse([cx-r,cy-r*.6,cx+r,cy+r*.6],fill=c)
for pid,x,z in L['props']:
    if pid.startswith('tree'): P(x,z,4,(24,60,34) if len(sys.argv)<4 else (40,22,50))
    elif pid.startswith(('spire','node','pods','hivegate')): P(x,z,4,(230,80,220))
    elif pid.startswith(('col','arch','wall','obel','stat','cave')): P(x,z,5,(200,190,170))
for k,(x,z) in L['meta']['pois'].items(): P(x,z,6,(255,200,60))
im.convert('RGB').save(sys.argv[2],quality=88) if sys.argv[2].endswith('.jpg') else im.save(sys.argv[2])
