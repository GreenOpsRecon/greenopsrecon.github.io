# Zona 2 · Bosque de las Ruinas — documentación de producción

Mapa jugable de 160×160 m (80×80 baldosas de 2 m), misma cámara/proyección isométrica que el resto del juego (`Iso`, S = 44 px/m, escala de arte = escala del héroe 0,729).
Se genera de forma **determinista** (semilla fija) con `godot/tools/zonefactory/` y se carga con `scripts/world/forest.gd` (`Forest.build`). Acceso: solo desde la Mesa de despliegue (ZONA 2). **No hay conexiones entre zonas**: ni el mapa 4 ni el bosque tienen salidas a otras zonas; la salida de la zona será la misión de extracción (pendiente, hay un gancho `extract` en `Zone.build`/`game.gd`).

## Estructura
| Carpeta | Contenido |
|---|---|
| `Scene/` | `Zone_02_Forest.tscn` (inspección en el editor) |
| `Terrain/` | `layout.json` (máscaras de capa, props, luces, FX, interactivos, enemigos), `collision.bin` (rejilla 0,25 m, formato `ShipGrid`), `preview.jpg` |
| `Tilesets/` | `terrain_atlas.png` (16×28 baldosas 172×88: hierba ×4 paridades + 6 capas de transición × 16 máscaras × 4), `water_atlas.png` (agua animada, 8 fotogramas), `palette.*` (paleta común de 78 colores) |
| `Environment/` | `props_atlas.png`, `props_atlas2.png` (≤4096 px), `props_atlas.json`; `Trees/ Rocks/ Ruins/ Water/ Props/index.json` = catálogo por categoría |
| `VFX/` | runas, brillos, haces de luz, niebla, luciérnagas, llamas, hojas, polvo |
| `Materials/` | `forest_sprite.gdshader` (viento + transparencia al quedar el jugador detrás), `fog.gdshader` |
| `Navigation/` | `nav_report.json` (conectividad calculada al generar). La navegación de enemigos usa la rejilla de colisión (persecución directa, como en las demás zonas), por eso no hay `NavigationRegion2D` |
| `Audio/` | vacía: no se incluyeron sonidos porque no hay ningún recurso de audio adecuado verificado; no se inventó ninguno |

## Capas del mapa (nodos de `ForestMap`)
Ground (TileMapLayer: Base, Forest, Moss, Rockg, Sand, Dirt, Stone) · Water (TileMapLayer «River», baldosas animadas) · GroundDecoration (sombras proyectadas, runas, puente, escaleras, hierba/helechos/guijarros) · **Objects** (Node2D con Y-sort: árboles, arbustos, rocas, ruinas, cristales, héroe y enemigos) · Interaction (anillos de los puntos interactivos) · Effects (brillos aditivos, llamas, luciérnagas, niebla baja) · Foreground (haces de luz, hojas y polvo que siguen a la cámara) · Collision (depuración, oculto; `Forest.debug_collision = true`).
Los objetos altos (árboles, ruinas) usan el shader `forest_sprite`: se vuelven translúcidos cuando el jugador queda detrás; la copa se balancea con el viento (parámetro por tipo).

## Zonas del diseño
A entrada con ruinas pequeñas y antorchas (sur) · B bosque principal denso con claros, caminos secundarios, hongos, troncos, nicho secreto al este (ofrenda) · C río con puente de piedra (≈ 8 m), orillas de arena, juncos y nenúfares, estanque del claro secreto · D plaza de ruinas (columnas, arcos, muros rotos, escaleras, monolito con runas interactivo, estatuas) + templo caído NO · E cordillera/acantilados como límite (bloques de roca grandes también fuera del mapa para ocultar el vacío) · F entrada de cueva con arco de piedra y brillo azul: **[E] entra al interior de la cueva** (mapa propio, ver abajo). Además: arena de combate con círculo rúnico (4 enemigos), 2 puntos de descanso (curan al interactuar), claro de cristales.

## Interior de la cueva (zona 5 en `Zone.ZONES`, no está en el menú de despliegue)
96×96 m generados por `tools/zonefactory/cavegen.py` (`cave_layout.json`, `cave_collision.bin`), mismo formato y mismo código (`Forest.build` + `ForestMap`) con `meta.mood` (ambiente oscuro, niebla fría, sin hojas, fondo casi negro) y `meta.order` de capas. 6 cámaras unidas por túneles: entrada con antorchas y arco de salida, cámara de cristales con altar que cura, lago subterráneo (agua animada, juncos, nenúfares), sala de ruinas con monolito, arena rúnica y nicho secreto con reliquia (texto; recompensa pendiente). Paredes = bloques de roca y macizos en Y-sort; 14 enemigos; cristales incrustados con brillo. Se entra desde la entrada del bosque y [E] «Salir de la cueva» devuelve a la entrada del bosque (es la misma zona, no una conexión entre zonas). Pruebas: `tests/cave.gd`.

## Producción de arte (híbrido 3D → pixel art)
1. `stage_sources.py` reúne modelos CC0. 2. `render_props.py` (Blender/bpy, motor Workbench, cámara ortográfica con la elevación exacta del juego, supermuestreo ×3) renderiza cada modelo a PNG con alfa; los árboles/arbustos del proyecto se reusan, las ruinas se rompen con booleanas procedurales; cristales, juncos, nenúfares, runas y efectos están hechos en código; la cueva se compone de dos renders. 3. `terrain_tiles.py` genera baldosas periódicas (sin costuras) en numpy. 4. `build_art.py`: corrección de color por categoría → **paleta común** (mediana + 20 colores fijos) → contorno oscuro de 1 px → sombras proyectadas → atlas. 5. `mapgen.py` crea el relieve de capas, caminos, río, props (muestreo Poisson con tabla hash espacial), colisiones y comprueba la conectividad. 6. `install.py` copia a esta estructura.

## Recursos y licencias
- Modelos 3D: **Quaternius** (Modular Dungeon, Textured Fantasy Nature) — CC0 1.0; **Kenney** (Graveyard Kit, Castle Kit) — CC0; **Poly Haven** (rocas y texturas) — CC0; vegetación y rocas ya presentes en el proyecto (`eclipse/assets/forest/props`, procesadas de Poly Haven CC0 + modelos propios del proyecto). Procedencia por paquete en `zone_src/.../LICENSES.json` (no versionado; se regenera con `stage_sources.py`).
- Herramientas usadas: **Blender** (`bpy`, GPL; solo herramienta, los resultados son PNG), **Godot 4.3** (MIT, verificado), Python/numpy/Pillow/scipy.
- Herramientas **evaluadas por su licencia, no usadas**: Pixelorama (MIT, verificado en su repositorio). Material Maker y LibreSprite: **no se pudo verificar su licencia desde este entorno**, no se usaron. No se instaló ningún repositorio desconocido; los repositorios de assets se leyeron antes de copiar sus modelos (solo geometría/texturas CC0).
- Todo el contenido de esta zona es CC0 o propio: no hay recursos con atribución obligatoria ni de pago.

## Pruebas (`tests/forest.gd`, `tests/forest_shot.gd`)
`godot --headless --path . -s tests/forest.gd` — comprueba: carga (<4 s), 8 TileMapLayers, agua animada (8 fotogramas), capas nombradas, Y-sort, que los 351 troncos bloquean el paso, que el río bloquea y el puente no, spawn y salida transitables, **BFS desde la entrada hasta los 10 puntos de interés, 6 interactivos y 12 enemigos**, que el **jugador real camina** (joystick simulado, colisión del juego) hasta puente, ruinas, cueva, claro y nicho secreto sin atascos, límites de cámara, aviso/texto de interacción, y las dos transiciones mapa 4 ↔ bosque. `tests/cave.gd` (cueva) y `forest_shot.gd` (con `xvfb-run` y `--rendering-driver opengl3`) guarda capturas por zona.
Conectividad calculada al generar: 70.1 % del mapa transitable alcanzable desde la entrada (70.1 % transitable; el resto es agua, roca y obstáculos).

## Rendimiento (PC y Android)
~3300 nodos (≈2300 sprites de un atlas en 2 texturas de ≤4096²; Godot descarta los que están fuera de pantalla), 8 TileMapLayers (solo se dibujan los cuadrantes visibles), 1 sombra por prop alto en un contenedor sin Y-sort, flora baja sin Y-sort, 23 brillos sprite (sin `Light2D`), partículas CPU limitadas (≈100 en total), niebla = 1 `ColorRect` con shader. Las imágenes de la zona (≈8,7 MB) viajan en `z_forest.pck` (ver `tools/build_web.py`) para no pasar de 32 MiB en el paquete principal. **No se midió en un móvil real**; en el entorno de pruebas (render por software) solo se verifica que no hay errores.

## Limitaciones conocidas
- La cueva solo tiene entrada (no hay zona subterránea). Sin audio. Sin cofres/botín ni misiones: la «ofrenda» y los cristales muestran texto.
- Los árboles son grandes (≈10 m) y densos: al ser translúcidos delante del jugador se ve, pero en zonas muy arboladas la visibilidad lejana es baja.
- Las ruinas son módulos CC0 retexturizados y rotos proceduralmente (bloques algo «cúbicos»); las estatuas/obelisco son modelos CC0 sin retocar a mano.
- Modelos y resultados intermedios (`zone_src/`, renders `rawprops`) no se versionan; se regeneran con los scripts de `tools/zonefactory/`.
