"""Constantes compartidas de la fábrica de zonas (coinciden con scripts/core/iso.gd y player.gd)."""
import math
S=44.0                      # px de pantalla por metro de eje isométrico (Zone.ZONES[..].iso.S)
T=0.5106251612405703        # sin(elevación): ship25.json
EL=math.asin(T)             # elevación de la cámara (rad)
CP=math.sqrt(1-T*T)
C=math.sqrt(.5)
HERO_PPM=224/3.4            # px/m con que se renderiza el héroe
HERO_SC=2.2*CP*S/(HERO_PPM*math.cos(math.radians(30))*2.0)   # escala del sprite del héroe en pantalla (player.gd)
ART_SC=HERO_SC              # escala con que se dibuja TODO el arte de la zona -> el píxel del entorno = píxel del héroe
ART_PPM=S/ART_SC            # px de arte por metro (horizontal de pantalla por eje)
CELL=2.0                    # lado de baldosa en metros
TILE_W=172                              # ancho del rombo en px de arte (par; la baldosa 2x2 m)
TILE_H=88
if __name__=='__main__': print(dict(EL=math.degrees(EL),HERO_SC=HERO_SC,ART_PPM=ART_PPM,TILE_W=TILE_W,TILE_H=TILE_H))
