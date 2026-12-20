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
