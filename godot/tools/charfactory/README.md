# Fábrica de personajes · PROJECT ECLIPSE

Modelo 3D → rig humanoide automático → 44 animaciones → 8 direcciones → pixel art híbrido anime → spritesheets + metadatos → Godot.

```
pip install bpy numpy scipy pillow          # Blender como módulo Python (gratis); en Linux sin GPU: apt install libegl1 libgl1 libgl1-mesa-dri
python3 tools/charfactory/factory.py RUTA/modelo.fbx --name NombrePersonaje [--tex carpeta_texturas] [--size 192] [--variants unarmed,sword,pistol]
```
Etapas (`--stages analyze,prep,rig,anim,render,pixel,fit,sheets,export`, se pueden relanzar por separado): `analyze` (geometría, materiales, orientación, rig previo, humanoide) → `prep` (copia de trabajo: soldar + decimar conservando UV; **el original nunca se modifica**, queda en `characters_src/<Nombre>/SourceModel/original`) → `rig` (esqueleto de 57 huesos desde `profiles/humanoid_apose.json` + pesos geodésicos) → `anim` (biblioteca de `eclipse/tools/rig/clips.py` + `stages/extra_clips.py`, compensando la A-pose) → `render` (Workbench, cámara ortográfica fija a 30°, el personaje gira: escala/encuadre/luz idénticos, fondo transparente) → `pixel` (reducción por área, paleta global de 48-62 colores sin dithering, contorno selectivo de 1 px, alfa binario) → `fit` (si un clip toca el borde: lo mide con lienzo doble y lo reencuadra por dirección sin cambiar la escala; pivote propio en `pivots`) → `sheets` (hoja por animación: filas = 8 direcciones, columnas = frames; JSON con fps, bucle, pivote, eventos; QA) → `export` (GLB riggeado, `character.json`, sombra).

Salida: `assets/characters/<Nombre>/{Spritesheets,Shadows,Metadata}` (entra en el .pck) y `characters_src/<Nombre>/{SourceModel,Rig,Animations3D,Frames,Exports,work}` (con `.gdignore`, fuera del juego).

**Otro personaje**: si no es la misma proporción, crea `profiles/<perfil>.json` (coordenadas de articulaciones del lado izquierdo medidas con `stages/analyze.py`; ver `humanoid_apose.json`) y pásalo con `--profile`. Si el modelo ya trae esqueleto, `analyze` lo detecta (`has_rig`); el reaprovechamiento de rigs ajenos requiere mapear los nombres de hueso al perfil (pendiente).
Godot: `scripts/characters/hero_sprites.gd` carga `Metadata/character.json` y las hojas bajo demanda.

## Armas y animaciones por arma
- Diseños en `stages/weapons.py` (espada, pistolas, guadaña, lanza, látigo): origen = empuñadura, +Y = hacia donde apunta, paleta del personaje.
- Clips propios en `stages/weapon_clips.py`, registrados como `<arma>_<clip>` (p. ej. `scythe_melee_attack_1`). `render.py --variant <arma>` usa `<arma>_<clip>` si existe y el genérico si no; la hoja sale con el nombre sin prefijo (`scythe_melee_attack_1` → `scythe_` + `melee_attack_1`), así el juego elige la animación por clase sin cambios.
- Armas a dos manos (guadaña, lanza): la mano izquierda se coloca con IK en el asta. Látigo: cuerda de plasma simulada (Verlet) fotograma a fotograma, igual en las 8 direcciones.
- En `forward_roll`/`air_dodge` las armas a dos manos se guardan (no caben en el encuadre al girar) y la cuerda del látigo se oculta.
- Las hojas de guadaña/lanza/látigo van en paquetes aparte (`tools/build_web.py` genera `w_<arma>.pck`).
