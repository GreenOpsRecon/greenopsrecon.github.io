# enemyfactory — enemigos 3D sin rig → pixel art animado

Modelos (FBX + texturas) en `characters_src/Enemies/<id>/` (`mech` Centinela, `alien` Acechador, `golem` Golem de 4 brazos). Son mallas sueltas sin esqueleto.

1. `build.py -- ID OUTRAW` (Blender como módulo `bpy`): decimado (~45 k tris), esqueleto por cápsulas (`rigs.py`: huesos medidos sobre las vistas del modelo), pesos de piel automáticos (1/(distancia a la cápsula)^n, 4 influencias), motor de poses por claves (`clips.py`: rotaciones relativas, apuntado `('aim',hijo,dir)` para el cañón/brazo, `kick` = retroceso) y render Workbench de 8 direcciones (256 px, ss 2, cámara isométrica 30°, ~62 px/m).
2. `pack.py ID OUTRAW`: pixel art (reutiliza `charfactory/stages/pixel.py`: paleta global, contorno selectivo, alfa duro), recorte común a la caja mínima de todos los fotogramas → `assets/enemies/ID/<clip>.png` (al final `bins.py ID` los convierte a `.bin` de paleta y brotli, lo único que lee el juego) (filas = 8 direcciones S,SE,E,NE,N,NW,W,SW; columnas = fotogramas) y `meta.json` (frame_w/h, pivote, px_per_m, clips con frames/fps/loop/hit/fire).

```
python3 tools/enemyfactory/build.py -- golem /tmp/raw/golem      # ~5 min por enemigo
python3 tools/enemyfactory/pack.py golem /tmp/raw/golem
```
Clips: todos tienen `idle walk alert hit death`; alien `run claw claw2 pounce`; mech `run shoot punch`; golem `swipe smash cannon combo`. Los eventos de daño (`hit`, `fire` = fracción del clip) se leen en `scripts/characters/enemy.gd` (tabla `DEF`, atajos de IA en `_chase`).

Derribo (`air flip land rise`, los tres enemigos): se renderizan con más margen bajo los pies y se añaden sin rehacer las demás hojas:
```
python3 tools/enemyfactory/build.py -- alien /tmp/raw/alien --size 320 --foot 96 --clips air,flip,land,rise
python3 tools/enemyfactory/pack.py alien /tmp/raw/alien --add air,flip,land,rise
```
