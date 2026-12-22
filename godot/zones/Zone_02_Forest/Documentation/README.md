# Zona 2 · Bosque de las Ruinas — documentación de producción

Arte y recursos de la zona 2 (baldosas, props, VFX). Los **mapas** ya no están aquí: la zona abierta (`z2`, 208×208 m), el mapa propio de cada operación (`f1`–`f17`) y las mazmorras (`d3`, `d5`, `d6`) están en `zones/ops/`,
generados de forma determinista por `tools/zonefactory/opgen.py` a partir de `opspecs.py`, y se cargan con `Zone.build(id)` → `Forest.build`. Misma proyección isométrica que el resto del juego (`Iso`, S = 44 px/m, escala de arte 0,729).

## Estructura
| Carpeta | Contenido |
|---|---|
| `Scene/` | `Zone_02_Forest.tscn` (inspección en el editor) |
| `Tilesets/` | `terrain_atlas.png` (16×28 baldosas 172×88: hierba ×4 paridades + 6 capas de transición × 16 máscaras × 4), `water_atlas.png` (agua animada, 8 fotogramas), `palette.*` (paleta común de 78 colores) |
| `Environment/` | `props_atlas.png`, `props_atlas2.png` (≤4096 px), `props_atlas.json`; `Trees/ Rocks/ Ruins/ Water/ Props/index.json` = catálogo por categoría |
| `VFX/` | runas, brillos, haces de luz, niebla, luciérnagas, llamas, hojas, polvo |
| `Materials/` | (el shader de props es común: `scripts/world/world_sprite.gdshader`, viento + transparencia + tema de color) `fog.gdshader` |
| `Audio/` | vacía: no se incluyeron sonidos porque no hay ningún recurso de audio adecuado verificado; no se inventó ninguno |

## Capas del mapa (nodos de `ForestMap`)
Ground (TileMapLayer: Base, Forest, Moss, Rockg, Sand, Dirt, Stone) · Water (TileMapLayer «River», baldosas animadas) · GroundDecoration (sombras proyectadas, runas, puente, escaleras, hierba/helechos/guijarros) · **Objects** (Node2D con Y-sort: árboles, arbustos, rocas, ruinas, cristales, héroe y enemigos) · Interaction (anillos de los puntos interactivos) · Effects (brillos aditivos, llamas, luciérnagas, niebla baja) · Foreground (haces de luz, hojas y polvo que siguen a la cámara) · Collision (depuración, oculto; `Forest.debug_collision = true`).
Los objetos altos (árboles, ruinas) usan el shader `world_sprite`: se vuelven translúcidos cuando el jugador queda detrás; la copa se balancea con el viento (parámetro por tipo).

## Producción de arte (híbrido 3D → pixel art)
1. `stage_sources.py` reúne modelos CC0. 2. `render_props.py` (Blender/bpy, motor Workbench, cámara ortográfica con la elevación exacta del juego, supermuestreo ×3) renderiza cada modelo a PNG con alfa; los árboles/arbustos del proyecto se reusan, las ruinas se rompen con booleanas procedurales; cristales, juncos, nenúfares, runas y efectos están hechos en código; la cueva se compone de dos renders. 3. `terrain_tiles.py` genera baldosas periódicas (sin costuras) en numpy. 4. `build_art.py`: corrección de color por categoría → **paleta común** (mediana + 20 colores fijos) → contorno oscuro de 1 px → sombras proyectadas → atlas. 5. `mapgen.py` crea el relieve de capas, caminos, río, props (muestreo Poisson con tabla hash espacial), colisiones y comprueba la conectividad. 6. `install.py` copia a esta estructura.

## Recursos y licencias
- Modelos 3D: **Quaternius** (Modular Dungeon, Textured Fantasy Nature) — CC0 1.0; **Kenney** (Graveyard Kit, Castle Kit) — CC0; **Poly Haven** (rocas y texturas) — CC0; vegetación y rocas ya presentes en el proyecto (`eclipse/assets/forest/props`, procesadas de Poly Haven CC0 + modelos propios del proyecto). Procedencia por paquete en `zone_src/.../LICENSES.json` (no versionado; se regenera con `stage_sources.py`).
- Herramientas usadas: **Blender** (`bpy`, GPL; solo herramienta, los resultados son PNG), **Godot 4.3** (MIT, verificado), Python/numpy/Pillow/scipy.
- Herramientas **evaluadas por su licencia, no usadas**: Pixelorama (MIT, verificado en su repositorio). Material Maker y LibreSprite: **no se pudo verificar su licencia desde este entorno**, no se usaron. No se instaló ningún repositorio desconocido; los repositorios de assets se leyeron antes de copiar sus modelos (solo geometría/texturas CC0).
- Todo el contenido de esta zona es CC0 o propio: no hay recursos con atribución obligatoria ni de pago.

## Pruebas (`tests/maps.gd`, `tests/zone_shot.gd`)
`godot --headless --fixed-fps 60 --path . -s tests/maps.gd -- <parte> <partes>` comprueba los 39 mapas: carga, troncos sólidos, recorrido hasta cada punto, veta, cofre, portal y objetivo, y un paseo real del jugador.

## Rendimiento (PC y Android)
~3300 nodos (≈2300 sprites de un atlas en 2 texturas de ≤4096²; Godot descarta los que están fuera de pantalla), 8 TileMapLayers (solo se dibujan los cuadrantes visibles), 1 sombra por prop alto en un contenedor sin Y-sort, flora baja sin Y-sort, 23 brillos sprite (sin `Light2D`), partículas CPU limitadas (≈100 en total), niebla = 1 `ColorRect` con shader. Las imágenes de la zona (≈8,7 MB) viajan en `z_forest.pck` (ver `tools/build_web.py`) para no pasar de 32 MiB en el paquete principal. **No se midió en un móvil real**; en el entorno de pruebas (render por software) solo se verifica que no hay errores.

## Limitaciones conocidas
- Sin audio.
- Los árboles son grandes (≈10 m) y densos: al ser translúcidos delante del jugador se ve, pero en zonas muy arboladas la visibilidad lejana es baja.
- Las ruinas son módulos CC0 retexturizados y rotos proceduralmente (bloques algo «cúbicos»); las estatuas/obelisco son modelos CC0 sin retocar a mano.
- Modelos y resultados intermedios (`zone_src/`, renders `rawprops`) no se versionan; se regeneran con los scripts de `tools/zonefactory/`.
