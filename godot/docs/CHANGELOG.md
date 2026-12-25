# Changelog
## 0.1
- Migración de la nave 2.5D de Three.js a Godot 4.3: mapa, colisión, oclusión de paredes, protagonista 8 direcciones, joystick táctil.
## 0.2
- Fondo = nave amueblada (`ship_full.jpg`). `tools/furniture.py` compara vacía/amueblada: genera `furn.png/json` (oclusión por tiras) y `ship25f.bin` (huella de muebles bloqueada, islas reconectadas).
- `assets/props_sheet.jpg`: hoja de props de referencia (para sprites sueltos más adelante).
## 0.3
- Muebles como piezas sueltas (63; 63 con colisión): cada una = sprite recortado (`assets/props/*.png`) + huella exacta en metros (`assets/pieces.json`). Se ordenan por profundidad con el jugador (`y_sort`), sin tiras.
- Fondo = `ship_bg.jpg` (nave vacía + decoración de suelo/pared no asignada). Definición de piezas en `tools/props_def.py` (centro de huella, tamaño, altura); `tools/pieces.py` las genera; `tools/propview.py` dibuja las huellas para ajustarlas.
- Colisión: círculo del jugador (r .25 m) contra rectángulos de pieza (`ShipMap.blocked`) además de la rejilla. Aparición desplazada si cae sobre una pieza.
- Pruebas: `tests/walk.gd` (paseo aleatorio de 20 000 pasos: 0 posiciones inválidas).

## 0.4
- Muros: la losa superior (grosor) también tapa al personaje; ya no se ve por encima.
- Colisión rebakeada: pasillos de puerta cortos (no cruzan vacío) y franja de grosor de muro bloqueada.
- Consola trasera de la cúpula bloqueada; animación de caminar nueva (aceleración, zancada por distancia, rebote, squash/stretch, inclinación, respiración).
- Puerta sala_der_O: camino alineado con el centro real del arco (antes salía torcido) y puerta de pared_frontal con su pasillo.
- Sin rayas de recorte: el fondo (ship_bg) ya incluye el mobiliario y las piezas se superponen sin costuras.

## 0.5
- Forja, cinta y brazo robótico (FBX del usuario) como props animados: `tools/anim/forge_render.py` (bpy/Cycles) los renderiza con la misma proyección iso, pixelados ×3 y paleta común; `tools/anim/pack.py` los copia a `assets/anim` + `anim.json`. Brazo con cinemática inversa (2 estaciones de soldadura con chispas), cinta con listones que avanzan, forja con llama parpadeante y brasas.
- `ship_map.gd::_add_anim` los carga (AnimatedSprite2D en el y-sort, colisión por rectángulo). `pieces.py` borra del fondo el brazo/horno/cinta pintados.

## 0.6
- Huecos de puerta del muro medidos sobre el arte por puerta (DOORFIX en ship_map.gd): el personaje se ve entero por el arco y solo lo tapan las jambas.
- Brazo recolocado frente a la cinta (Z=4.3): suelda sobre la cinta en dos puntos.

## 0.7
- Sprite del personaje con mipmaps generados por código (en móvil faltaban y se veía traslucido).
- Huecos de puerta con barrido de 1 m hacia atrás: el personaje se ve entero al cruzar el arco.
- Cinta y brazo se renderizan juntos (`forge_line`): el brazo suelda a lo largo de la cinta con oclusión correcta, destello y chispas sobre ella.

## 0.8
- Brazo/cinta/horno re-renderizados sin metal (color estable al acercar/alejar).
- Piezas: sombras de suelo al fondo, sin fantasmas bajo los muebles.
- Puertas: centros reales de arco, pasillos de 2,1 m, enlaces de conectividad tras la erosión (salas este/sur accesibles); hueco exacto del arco (marco y muro por encima del personaje).

## 0.9
- Mesa del puente de mando = holograma animado + prompt «[E] Mesa de despliegue» (botón táctil); menú holográfico con 7 zonas (solo Zona 1 activa), vista previa y DESPLEGAR.
- Zona 1 «Plaza del Eclipse» (`assets/zona1.jpg`, `scripts/world/zone.gd`): apareces en el centro de la plaza; suelo caminable por polígono; botón «Volver a la nave».

## 0.10
- Zona 2 «Senderos del Abismo» (`zona2.jpg` + máscara de camino `zona2_mask.png`, caminable solo por los senderos). Aparece en el menú de despliegue.
- Zona 1 ↔ Zona 2: salida en el camino suroeste de la plaza (pasarela ampliada) y en el extremo noroeste de la zona 2; marcas pulsantes, fundido a negro, ida y vuelta.

## 0.11
- Zona 3 «Árbol Ancestral» y Zona 4 «Extracción» (fin de la Zona 1). Cadena: Z1 SO ↔ Z2 NO · Z2 NE ↔ Z3 SE · Z3 SO ↔ Z4 NE. Todas con ida y vuelta (`tests/zones.gd` comprueba alcanzabilidad y puntos de aparición).
- Arcos de las plazas (Z1 y Z3): recorte de la imagen que se dibuja sobre el jugador cuando pasa por detrás (`ShipMap.add_overlay`), con el hueco libre; colisión en los dos pilares.
- Máscara de la Zona 2: tramo noroeste ensanchado (antes desconectado para la rejilla de colisión).

## 0.12
- Enemigo «Alien de la Colmena» (8 vistas, `assets/enemy/alien_<DIR>.png`, generado con `tools/enemy_sprites.py`: croma, despill, sin sombra propia) en `scripts/characters/enemy.gd`: IA (patrulla → alerta/rugido → persecución → aviso rojo en el suelo → zarpazo → recuperación), golpe recibido, muerte y reaparición a los 25 s. Animaciones procedurales por estado. 5 aliens en la Zona 1.
- Combate del jugador en zonas: combo de 3 golpes (J / K / clic / ⚔; el 3.º gira 360°), esquiva con i-frames (Espacio / L / ⇨), vida, `take_damage`, hit-stop, muerte y reaparición. HUD de vida y bajas. `scripts/core/fx.gd` (tajos y números de daño).
- Zona 4: plataforma de extracción en el centro ([E] Extraer → vuelta a la nave con resumen de bajas).
- `tests/CombatSandbox.tscn` (alien junto al jugador) y `tests/combat.gd` (IA, combo, muerte, extracción).
## 0.13
- Sistema de combate con espada (original, procedural 2D): `combat_data.gd` (datos: 5 ligeros l1-l5, 4 pesados, ataque de carrera, golpe aéreo, contraataque; árbol de combo L/H con buffer), `player_combat.gd` (máquina de estados: carga de pesado, bloqueo con parada 0,28 s, esquiva, salto, daño solo en el fotograma de impacto, críticos, hit-stop, sacudida), `sword.gd` + `assets/sword/blade.png` (espada a la espalda, desenvaina al combatir, estela), `sfx.gd` (sonidos procedurales), chispas/anillos en pool (`fx.gd`).
- Controles: J/clic ligero · K mantener = pesado cargado · B/clic dcho = bloquear/parar · Espacio/L esquivar · F saltar (+ataque = golpe aéreo). Táctil: ⚔ 🔨 🛡 ⇨ ⤒.
- Enemigo: críticos, aturdimiento al ser parado, golpes fuertes interrumpen su ataque.
- Pruebas: `tests/sword.gd` (todos los ataques, cadena l1→l5, aéreo, parada/bloqueo), `tests/sword_shots.gd` (capturas).
## 0.14
- Espada: en reposo va a la espalda (detrás del cuerpo de frente, cruzada sobre la espalda de espaldas) y al combatir pasa a la mano derecha según la dirección; más pequeña y con postura de guardia hacia arriba.
- Brazo robótico viejo: estaba pintado en `ship_full.jpg` (textura de los muros, visible al ocultarte tras ellos); sustituido en la zona de la forja por la imagen vacía. Solo queda el brazo animado.
- Sala de estar sin acceso: el aparador tapaba la entrada (huella 1,3×0,8 → 0,5×0,35); verificado con BFS (`tests/reach2.gd`, `tests/reach_img.gd`).
- Botones táctiles: ahora funcionan también en la nave (se puede practicar), usan texto (ATQ/PES/BLQ/ESQ/SALTO; los emojis salían como cuadros) y un toque ya no cuenta como clic de ratón.
## 0.15
- Brazo derecho articulado: `tools/arm_cut.py` recorta el brazo vendado de las vistas idle (7 direcciones; en W queda oculto tras el cuerpo) → `assets/hero/body_<D>.png` (cuerpo sin brazo, hueco del torso rellenado por inpainting), `arm_<D>.png` y `arm.json` (hombro y puño). Con la espada en mano el brazo gira en el hombro: en guardia cuelga con la hoja hacia delante/arriba, en el golpe se extiende siguiendo la hoja. Orden de dibujo cuerpo → espada → puño: la mano agarra la empuñadura.
- Animación del cuerpo por fotogramas: giro de torso usando las vistas vecinas (preparación hacia un lado, golpe hacia el otro), el giro de espada recorre las 8 vistas (antes rotaba el sprite), carga girada; se mantienen estocada/salto/aplastamiento. Al caminar guarda la espada.
- Forja: los props animados delante de un muro visible se dibujan encima (el muro recortaba el brazo robótico).
- Pruebas: `tests/anim_strip.gd` (capturas fotograma a fotograma por ataque y dirección).
## 0.16
- Animaciones y espada nuevas a partir de las 4 hojas del protagonista (8 direcciones × 3 poses): `tools/sheet_cut.py` las corta (fondo, rombo y rejilla eliminados) → `assets/hero/fx/<pose>_<DIR>.png` + `fx.json` (originales en `tools/sheets/`).
- Poses: ataque 1/2/3 (corte, revés, remate), giro 360 (preparación, anillo, remate), esquiva (impulso, voltereta, rodada), guardia, parada y contraataque.
- `CombatData.ANIM`: secuencia de fotogramas por ataque con fundido corto entre poses (l1-l5, pesados, ataque de carrera, contraataque, esquiva, golpe aéreo); el cuerpo ya no se rota como pieza rígida, se desplaza/aplasta ligeramente en el impacto. Tiempos de ataque −16 %, cancelación al 50 % y ventana de combo 0,7 s (más ágil).
- Espada nueva (`tools/sword_sprite.py`): hoja cian luminosa, guarda de madera, empuñadura vendada; en reposo y al caminar sigue usando el brazo articulado de 0.15.
- Pruebas: `tests/fx_states.gd`, `tests/anim_strip.gd`.
## 0.17
- Hojas nuevas cortadas (`tools/sheet_cut.py`): salto/caída/impacto, carga/liberación/onda, invocación/manifestación/equipar; hoja de VFX (`tools/vfx_cut.py` → `assets/fx/vfx_*`, mezcla aditiva, `Fx.vfx`).
- La espada empieza GUARDADA (no se dibuja en reposo): botón ESPADA (táctil) / Q invoca o guarda con su animación; atacar sin espada la invoca. Armada y quieta usa la pose «equipar».
- Salto con pose de salto y caída; ATQ en el aire = golpe de suelo con pose de impacto y onda. Carga (PES) con pose de carga y liberación 360 con onda.
- VFX en tajos, anillo 360, impactos, parada y esquiva.
- Botones táctiles en arco para el pulgar derecho, redondos y más grandes (ATQ 124 px).
- Empuñadura de la espada dentro del puño (0.16b).
- Tamaño: tras `--import`, poner `compress/mode=1` (lossy 0.85) en los `.import` de `assets/hero/fx` y `assets/fx` antes de exportar (`sed -i 's/^compress\/mode=0/compress\/mode=1/' assets/hero/fx/*.import assets/fx/*.import`); los `.import` no se versionan. Paquete: 34 MB → 25,5 MB.
## 0.18
- La espada se guarda sola tras 10 s sin combate (ataque, bloqueo, carga, esquiva o daño recibido reinician el contador).
- Botones táctiles multitoque (`game.gd::_input`, un botón por dedo): se pueden pulsar con el joystick activo.
## 0.19
- Bloqueo y carga ya no fijan la mirada: el personaje se mueve (lento) y gira hacia donde apuntas el joystick/teclas, con rebote de paso al ritmo de la zancada.
- Los golpes se pueden reorientar hacia donde apuntas hasta poco antes del impacto.
## 0.20
- Hoja «caminar apuntando / guardia caminando» (`aw1`, `aw2`, `gw`): con la espada invocada, al moverte alterna los dos pasos con la espada en mano (ya no va a la espalda); al bloquear caminando usa la guardia en marcha.
## 0.21
- Armería (pedestal holográfico de la nave, junto a los armeros): «[E] Armería · Clase» abre el menú holográfico de selección de clase (`scripts/ui/class_menu.gd`): lista de clases, vista previa giratoria en 8 direcciones y estadísticas calculadas desde `CombatData`. De momento solo «Espada de Plasma».
## 0.22 · Clases: Espada y Pistolas
- El personaje empieza sin clase (sin armas, solo salto y esquiva). En la armería se elige y equipa «Espada de Plasma» o «Pistolas de Plasma» (se guarda en `user://eclipse.cfg`).
- Pistolas (`CombatData.GUN`): disparo → doble → ráfaga final (proyectiles `Bolt` con ayuda de apuntado), mantener = carga y megadisparo (rayo), botón 360 (R) ráfaga radial con enfriamiento 3 s, escudo con parada y contraataque en abanico, disparo en el aire. Poses de las 7 hojas nuevas (`g1…pgw`) y VFX de pistolas (`vfx_pbolt/pdouble/p360/pmega/pshield`).
- Botones táctiles por clase (`TBTN` en game.gd): DISPARO/MEGA/ESCUDO/360/PISTOLAS o ATQ/PES/BLQ/ESPADA.
- Tamaño: los fotogramas se guardan al 60 % (`K` en sheet_cut.py, `FXK` en player.gd) y se cargan bajo demanda (textura compartida entre escenas).
## 0.23
- El arma se guarda tras 10 s sin combate (antes 2 s).
- Corregido: al equipar una clase se arrancaba cargando el ataque (el toque sobre EQUIPAR pulsaba un botón de combate debajo del menú). Con un menú abierto los botones de combate ignoran toques y al cambiar de clase se sueltan.
- Botones táctiles agrupados en el borde derecho de la pantalla.
## 0.24 · sensación de combate
- Eliminadas las balas sueltas que traía dibujadas el sprite de disparo (`drop_detached` en sheet_cut.py); ahora solo se ven las balas reales.
- Partículas pixel-art (`scripts/core/pix.gd`, pool único por escena): chispas de boca de cañón, estela de balas, impactos (más fuertes en crítico/pesado), arco de chispas en cada espadazo, anillos en giro/360/golpe de suelo, polvo al esquivar/aterrizar/correr, partículas que convergen al cargar.
- Fotogramas de impacto: destello de pantalla (blanco en golpes fuertes, cian en parada, rojo al recibir daño), golpe de zoom de cámara, retroceso del sprite al disparar/golpear, hit-stop existente.
- Estelas (imágenes residuales aditivas) en esquiva, ataques con impulso y golpe aéreo.
- Pistolas: se puede disparar caminando (55 % de velocidad) con rebote de paso; el disparo ya no frena al personaje.

## 0.25
- Enemigos: torso y piernas separados con paso alterno (zancada, elevación, balanceo), 3 ataques con aviso propio: zarpazo, combo de 2 golpes (revés) y salto con aterrizaje en área.
- Mapas: zonas enlazadas como antes; en la Zona 2 se invierten entrada (derecha) y salida (izquierda). Enemigos en las 4 zonas.

## 0.27
- Zona 2: máscara de suelo ensanchada (todos los caminos conectados, sin tramos cortados). Zona 4: el puente a la salida ya conecta con la plataforma (antes estaba aislado) y la plataforma es algo más ancha.
- El héroe ya no se vuelve semitransparente al esquivar.
- Menú de despliegue: una sola «Zona 1» formada por los 4 mapas conectados; zonas 2-7 bloqueadas.
## 0.28 (+ correcciones de encuadre)
- **Nuevo protagonista** = `cyborg_warrior.fbx` del usuario (Triverse AI), sin cambiar su diseño. Original conservado en `characters_src/Eclipse/SourceModel/`.
- **Fábrica de personajes** `tools/charfactory/` (`factory.py modelo --name N --profile humanoid_apose`): analyze → prep (soldar vértices + decimar a ~50 k tris conservando UV) → rig (57 huesos, pesos geodésicos, sockets de mano) → anim (44 clips; reutiliza `eclipse/tools/rig` con compensación de pose A) → render (Workbench, 8 direcciones, cámara ortográfica fija 30°) → pixel (paleta global 62 colores, contorno 1 px, alfa binario) → sheets (+QA) → export (GLB, sombra, `character.json`). Ver `tools/charfactory/README.md`.
- Salida: `assets/characters/Eclipse/{Spritesheets,Shadows,Metadata}`; variantes sin arma / espada / pistolas (224 px, filas = S,SE,E,NE,N,NW,W,SW).
- Godot: `scripts/characters/hero_sprites.gd` (SpriteFrames perezosos por clip y dirección); `player.gd` elige clip según estado; menú de clases usa el nuevo héroe. Héroe antiguo movido a `legacy_hero/` (fuera de res://).
- Tamaño: tras `--import` poner `compress/mode=1` en `assets/fx/*.import`, `assets/*.jpg.import` (0.8) y `assets/characters/**/*.png.import` (0.9). Paquete 29,9 MiB.
- Corregidos los recortes: etapa `fit` (reencuadre por clip y dirección con `shift_x/shift_y` de cámara, misma escala; pivotes en `pivots`). QA = 0 fallos (los fotogramas repetidos de clips no cíclicos son poses mantenidas; en cíclicos se eliminan). Sombra: `Shadows/shadow.png` (Sprite2D). Test `tests/hero_fit.gd`.
## 0.30
- `player.gd` delega en dos controladores (`RefCounted`): `DirectionController` (`direction_controller.gd`: `dir`, `face`, bloqueo, aplastamiento, `steer`) y `AnimationController` (`animation_controller.gd`: elección de clip/fotograma por estado, pivote por clip, muerte). `Player` mantiene `dir/face/lock_face/squash/_hk` como propiedades que leen/escriben en el controlador, así que `player_combat.gd` y los tests no cambian. Sin tipo en `pl` para evitar dependencia circular de clases.
## 0.31
- **Armas con el estilo del protagonista** (`tools/charfactory/stages/weapons.py`, paleta blanco armadura / cian luminoso / naranja y marrón de la ropa): Hoja del Eclipse (hoja blanca afilada con núcleo cian, guarda alada con centro naranja y luces cian, empuñadura marrón con aros naranjas y gema en el pomo) y Pistolas de Pulsos (carcasa blanca, corredera oscura, franja y emisor cian, cañón de acero, empuñadura marrón con contera naranja). Renderizadas de nuevo las variantes sword y pistol (40 clips); QA 0 fallos.
## 0.32
- Tres armas nuevas con el estilo del protagonista y animaciones propias (92 clips en total): Guadaña, Lanza (a dos manos, mano izquierda por IK en el asta) y Látigo de Plasma (cuerda simulada con Verlet). Cada una tiene idle, 6 locomociones, 3 golpes, pesado, cargado, carrera, aéreo, bloqueo y habilidad (`tools/charfactory/stages/weapon_clips.py`, `weapons.py`).
- Datos de combate por arma (`CombatData.WMOD`: alcance, arco, daño, empuje, impulso; la lanza usa líneas en vez de conos) y selección en el menú de clase / botones táctiles.
- `fit.py`: si un clip no cabe ni desplazando la cámara, se aleja la cámara solo en ese clip (`zoom` en metadatos) y el juego escala el sprite (`AnimationController.show`). QA: 0 fallos en las 3 armas.
- Paquetes de arma externos (`w_<arma>.pck`, ≈7 MiB) cargados al inicio (`HeroSprites.load_packs`; `index.html` los precarga) para no superar 32 MiB por archivo; `tools/build_web.py` automatiza la compresión y la exportación. Probado en navegador (Chromium): los 3 paquetes se montan.
- Pruebas: `tests/weapons_new.gd`.
## 0.33
- **ZONA 2 · Bosque de las Ruinas** (160×160 m, misma cámara/escala): `scripts/world/forest.gd` + `zones/Zone_02_Forest/` (Scene, Terrain, Tilesets, Environment, VFX, Materials, Navigation, Audio, Documentation). Terreno con 8 `TileMapLayer` (hierba + 6 capas de transición + río animado), ~2300 props en atlas (árboles ×13 variantes, arbustos, rocas, ruinas modulares, puente, cristales, cueva), Y-sort, árboles translúcidos al quedar el jugador detrás, viento, sombras proyectadas, brillos, llamas, luciérnagas, hojas, polvo y niebla; colisión horneada en rejilla de 0,25 m; 6 puntos interactivos, arena con 4 enemigos y 12 enemigos en total.
- Cadena de producción reproducible en `tools/zonefactory/` (Blender/bpy → PNG ortográfico → paleta común/contorno/sombras → atlas; baldosas periódicas sin costuras; `mapgen.py` con comprobación de conectividad).
- Conexión: la zona 2 solo se alcanza desde la Mesa de despliegue (sin salidas entre zonas; la salida será la misión de extracción, pendiente). `game.gd`: tamaño de mapa por zona, aviso/tecla E de interacción, color de fondo por zona.
- `tools/build_web.py` crea `z_forest.pck` (imágenes de la zona) además de los paquetes de armas; `HeroSprites.load_packs` lo carga.
- Pruebas: `tests/forest.gd` (carga, capas, colisión, BFS a todos los POI y recorrido real del jugador, interacción, transiciones) y `tests/forest_shot.gd` (capturas).
## 0.34
- **Interior de la cueva** (96×96 m, `tools/zonefactory/cavegen.py`, `tests/cave.gd`): 6 cámaras con túneles, lago subterráneo, sala de ruinas, arena rúnica, altar y nicho; ambiente oscuro configurable por `meta.mood`. Se entra con [E] en la entrada de la cueva del bosque y [E] «Salir de la cueva» vuelve a ella.
- Eliminada la salida del bosque al mapa 4: no hay conexiones entre zonas (acceso solo desde la mesa; la salida será la extracción). `go_zone` admite punto de aparición alternativo; `mapcommon.py` comparte utilidades entre generadores.

## 0.35 — Armas en la mano
- Guadaña y lanza se usan a una mano (`render.py`: `GRIP` por arma, `ROT` [-30,0,0], el IK de la mano izquierda solo con `--twohand`); pistolas con cañón al frente (`--wrot` por defecto [-100,0,0]). Opciones de prueba `--grip`, `--wrot`, `--one`.
- Sheets de pistol/scythe/spear regenerados.

## 0.36 — Enemigos nuevos (Centinela, Acechador, Golem)
- Eliminado el alien antiguo (`assets/enemy`, `tools/enemy_sprites.py`). Nuevos enemigos a partir de los modelos 3D del usuario (`characters_src/Enemies/`): `tools/enemyfactory/` los riguea (cápsulas), los anima por claves y los renderiza a pixel art en 8 direcciones (`assets/enemies/<tipo>/<clip>.png`).
- **Acechador Abisal** (`alien`): rápido; zarpazo con brazo-cuchilla, revés y salto con aterrizaje en área. **Centinela Mecánico** (`mech`): mantiene la distancia y dispara ráfagas de 3, puñetazo si se le acercan. **Golem Biomecánico** (`golem`, 4 brazos): garras + brazos menores cuerpo a cuerpo (barrido, golpe en área, combo barrido + disparo) y brazo-cañón que dispara proyectiles (`EBolt`); super armadura ante golpes ligeros.
- `Enemy` se reescribe dirigido por datos (`DEF`): cada ataque es un clip con eventos (golpe/disparo/impacto) y aviso rojo (círculo o línea). Paquetes web `e_<tipo>.pck`.

## 0.37 · Operaciones conectadas (Zona 2)
- **Campaña de 7 operaciones** en el Bosque de las Ruinas, encadenadas por requisitos (`req`) y por secretos revelados (`reveals`): Perímetro (aniquilación) → Estación de campo (infiltración) → Emisores del nido (sabotaje, **revela** el claro secreto) / Baliza (defensa de núcleo) → Tormenta de esporas (supervivencia) → Guardián del claro (caza de jefe secreto, oculta hasta el sabotaje) → Corazón de la colmena (operación de élite combinada: hackeo → defensa → jefe → extracción).
- Arquitectura modular en `scripts/missions/`: `mission_defs.gd` (DATOS: operaciones = lista de etapas `kill|hack|sabotage|defend|survive|boss|extract`, 5 dificultades, opcionales, recompensas), `mission.gd` (gestor/máquina de estados, spawns con tope 12 PC / 8 táctil, alarma, oleadas, eventos, fases del jefe, extracción con cuenta atrás, rango C-S, recompensas y fracaso = 25 %), `mission_objs.gd` (terminales, emisores, núcleo, cápsulas, esporas, pista), `profile.gd` (perfil persistente `user://eclipse_profile.json`: XP/nivel [+6 % vida, +4 % daño por nivel], créditos, materiales, planos, estado por operación).
- 5 dificultades (Normal, Difícil, Experto, Élite, Pesadilla): vida, daño, velocidad, detección, cadencia, cantidad, % élites y recompensa; se desbloquean ganando la anterior.
- UI: `ops_menu.gd` (selector con estado, detalle, fases, opcionales, recompensas, dificultad y mapa de sector), HUD de misión, barra de jefe, flecha/distancia al objetivo, `results_screen.gd`. Acceso: Mesa de despliegue → Zona 2 → «◈ OPERACIONES».
- `enemy.gd`: `unit`, `hunt` (ataca núcleos), `aggro_k`, `cd_k`, `elite`, `boss`, `apply_diff`, `Enemy.targets/alarm_k/on_death`.
- Pruebas: `tests/missions.gd` (cadena completa, desbloqueos, secreto, fracaso, persistencia; 0 fallos), `missions_shot.gd`/`missions_obj.gd` (capturas).
- **Pendiente** (de las 16 modalidades del plan): captura, rescate, defensa de terminales, extracción de recursos, control territorial, interrupción, evacuación, expedición y anomalías. Materiales/planos se guardan pero aún no hay crafteo que los consuma.

## 0.38 · 9 modalidades nuevas (16 en total con las de 0.37 + variantes)
- Nuevas etapas en `mission.gd`: `gather` (extracción de recursos, con emboscadas), `rescue` (liberar rehenes + resistir; los enemigos atacan a los rescatados), `terms` (defensa de terminales), `capture` (debilitar <30 % + inmovilizar con E), `zone` (control territorial, disputada si hay >2 enemigos dentro), `interrupt` (generadores que engendran enemigos), `evac` (convoy que te sigue hasta el destino), `expedition` (ruta de puntos con emboscadas), `anomaly` (estabilizar anomalías esquivando pulsos).
- 9 operaciones nuevas (f8-f16) enlazadas a la campaña (p. ej. f1→f8→f15 expedición; f2→f9→f14 convoy; f4→f10; f3→f12/f13; f5→f16). `MissionDefs.pos` admite `"poi:dx,dz"`.
- Menú con lista desplazable; objetos nuevos (`node`, `spawner`, `captive`, `convoy`, `zone`, `wp`, `anomaly`). `tests/missions.gd` juega las 16 operaciones y el fracaso por perder un terminal (0 fallos).

## 0.39 · Forja, planos, botín y contratos aleatorios
- **Forja** en la fundición de la nave (brazo robótico, `[E] Forja · Fabricar`): `ui/craft_menu.gd` + `missions/crafting.gd` (datos de 8 recetas). Consumen materiales de la zona 2 (Quitina Abisal, Componente Tecnológico, Núcleo Biomecánico, Resina Antigua, Fragmento de Cristal, Datos del Nido, Cristal de Éter, Espécimen Vivo) y casi todas requieren un plano.
- **Efectos reales**: equipo (arma +10/+22 % daño, coraza +15/+28 % vida y −8/−14 % daño recibido, módulos de regeneración y +10 % velocidad) aplicado al jugador al desplegar (`Game.apply_gear`), y consumibles en misión: Inyector [H] (cura 60 %) y Estimulante [K] (+35 % daño, +15 % velocidad, 30 s); botones en pantalla para táctil.
- **Botín**: `Crafting.roll` por enemigo (materiales según tipo; planos: jefes 100 %, élites 12 %, normales 2 %, sin repetir). También en el bosque fuera de operación (`Game._free_drop`, al 60 %) y en misiones (se guardan aunque fracases).
- **Contratos aleatorios** (`missions/mission_gen.gd`): 3 por perfil, 2-3 etapas combinadas de 15 tipos + extracción, determinista por semilla, recompensa +25 %, se renuevan al completarlos o con «↻ Renovar»; no alteran la campaña; dificultad hasta 1 nivel sobre tu mejor.
- Pruebas: `tests/crafting.gd` (recetas, consumo, equipo, consumibles, botín, 300 contratos válidos) y `tests/missions.gd` (+8 contratos jugados de principio a fin).

## 0.44 · Combo de espada acrobático y 5 ultimates

- **Espada:** los 5 golpes del combo normal usan animaciones nuevas (referencia: vídeo de combo con espada): giro de barrido bajo, estocada-tajo en carrera, salto con tajo, giro de 360° cargado y tajo cenital con impacto en el suelo. Tiempos propios de la clase (`CombatData.SWORD_OV`); las demás clases no cambian.
- **Ultimates, una por clase** (tecla **G** o botón **ULT** en táctil; barra dorada bajo la vida; se carga golpeando, 100 %): Espada «Cascada del Eclipse» (carrera con tajo, voltereta completa y picado cenital), Pistolas «Lluvia Orbital» (voltereta atrás y giro aéreo disparando en 360°), Guadaña «Cosecha Eterna» (hélice de guadaña y tajo cenital), Lanza «Rompecielos» (agachado, salto enorme y lanzazo en picado en línea, según el vídeo de referencia), Látigo «Espiral Aurora» (voltereta lateral, espiral con la cuerda y restallido). Invulnerables mientras duran. Datos en `CombatData.ULT`.
- Clips `<clase>_ultimate` y combo de espada en `tools/charfactory/stages/weapon_clips.py`; render de las 10 variantes + 5 bases con `tools/charfactory/variants.py`. Tests: `tests/ultimate.gd`, capturas `tests/ult_shot.gd`.
- Límites: sin estelas de energía propias (usa los FX de siempre); poses a mano; balance sin playtest.

## 0.43 · Combo de lanza estilo anime

- Referencia: vídeo «Anime-Style Spear Combo Animation» (solo como guía visual de las poses; no se copió ninguna animación). Nuevos clips en `tools/charfactory/stages/weapon_clips.py`: 1 estocada larga a una mano con zancada profunda, 2 barrido ascendente desde agachado, 3 voltereta lateral con patada y barrido, 4 pirueta a una pierna con giro de 360° (ataque cargado), 5 tajo cenital con aterrizaje en zancada. La muñeca (`wr`) orienta el asta (antes apuntaba siempre hacia arriba).
- Re-renderizadas las 5 hojas de ataque de `spear`, `spear_storm` y `spear_thorn` (`variants.py <ids> --anims ...` ahora admite armas base y lista de clips). Sin cambios de código en el juego.
- Límites: sin estela de energía cian (el juego usa su FX de tajo genérico); animación creada a mano por poses, no captura de movimiento.

## 0.42 · Arte propio para las variantes de arma

- 10 diseños 3D nuevos (`tools/charfactory/stages/weapons.py`, `DESIGN`): Espada Solar (hoja dorada de llama y disco solar), Filo Umbral (hoja negra dentada, núcleo violeta), Pistolas de Arco (bobinas y púas eléctricas), Incendiarias (depósito y boca de llama), Guadaña Sanguina (hoja carmesí dentada), del Vacío (hoja violeta con orbe), Lanza Tormenta (punta de rayo), de Espinas (punta verde con púas), Látigos Venenoso (cuerda verde, colmillos) y Aurora (cuerda rosa-violeta).
- `tools/charfactory/variants.py`: render → pixel (paleta global + tonos nuevos `Metadata/palette_var.json`; la del héroe no cambia) → fit → hojas `<variante>_<clip>.png` con los mismos clips/animaciones que su clase (21 + 18 en pistolas); 351 animaciones en `character.json`.
- Juego: `PlayerCombat.skin` (aspecto de hojas), `HeroSprites.skin_of`; vista previa de armería/mesa con el arma propia; iconos vectoriales con silueta propia (`ItemIcon._variant`).
- Web: un paquete `w_<variante>.pck` por variante (~5-7 MB; +65 MB de descarga total). `tests/variants_chk.gd`.
- Límites: las animaciones de cuerpo son las de la clase (solo cambia el arma, su color y la cuerda del látigo); las armas base conservan su arte original.

## 0.41 · Mesa de fabricación holográfica y 10 variantes de arma

- **Mesa de fabricación** en el panel de consola junto a los tubos de éxtasis (`FABTABLE`, prompt «[E] Mesa de fabricación · Armas»). Menú holográfico cian (scanlines, esquinas, vista previa con shader holograma) con pestañas **ARMAS** y **PLANOS** (contenido de cada plano: encontrado/pendiente, dónde se consigue y qué desbloquea). La forja conserva equipo y consumibles.
- **10 variantes de arma** (2 por clase: espada, pistolas, guadaña, lanza, látigo; `missions/weapons.gd`) con daño, crítico, robo de vida o quemadura propios. Requieren tener el arma base; sus planos caen de élites y jefes. Armería: 15 armas.
- Ganchos nuevos: `Player.weapon_hit`, `Enemy.burn` (daño por tiempo).
- Limitación: las variantes reutilizan sprites y animaciones de su clase base (solo cambian color de impacto/proyectil e icono); sin arte nuevo. Balance sin playtest.

## 0.40 · Armas bloqueadas, iconos y vista previa en la forja
- **Un arma al inicio**: hasta elegir el arma inicial en la Armería (con confirmación, irreversible) no se puede abrir la mesa de despliegue ni las operaciones. Las otras 4 quedan bloqueadas (✖) y solo se desbloquean fabricándolas en la forja. Partidas anteriores: su arma equipada cuenta como la inicial (`Profile.d["weapons"]`).
- **Recetas de arma** (5, kind `weapon`) con plano + materiales de la zona 2; planos de arma en botín (élites: pistolas, látigo, lanza; jefes: guadaña, espada) y como recompensa de operaciones (f6 espada, f7 guadaña, f12 pistolas, f9 látigo, f13 lanza). El plano de un arma ya desbloqueada no vuelve a caer.
- **Forja**: iconos vectoriales (`ui/item_icon.gd`) en lista y vista grande animada; vista previa del personaje con el arma (armas) y estadísticas antes → después (equipo).
- Pendiente anunciado: mesa de fabricación específica para armas/contenido de planos.

## 0.45 · Clase de dagas gemelas
- **Nueva clase `dagger`** (Dagas Gemelas, melé): dos hojas (una por mano, montaje como las pistolas) con 3 variantes de arte propio: Colmillos Umbra (crítico + robo de vida), Dagas Ígneas (quemadura), Dagas de Escarcha (+15 % daño, +6 % crítico). Receta/planos en la forja y botín (`crafting.gd`), icono vectorial, entrada en el menú de armas, botón táctil «DAGAS».
- **Combate**: usa el árbol de combos de la espada con tiempos/daños propios (`CombatData.DAGGER_OV`, `WMOD["dagger"]`: rápida, alcance corto, mucho impulso).
- **Animaciones propias** (`stages/weapon_clips.py`, ref. vídeo «dagas»): combo 1 giro de media luna, 2 tajo bajo agachado, 3 salto con V ascendente, 4 torbellino cargado 360°, 5 estocada doble en zancada; carrera con tajo cruzado, giro plano en el aire, guardia en X, idle y locomoción con las hojas en guardia.
- **Ultimate «Torbellino Eclipse»** (G / ULT): hojas cruzadas → salto → turbina plana de 1440° con 7 golpes → picado y cruz final X (140 de daño), invulnerable durante la animación.
- Paquetes web `w_dagger*` (4). Limitación: poses hechas a mano, sin estelas de energía; balance sin playtest.

## 0.46 · Estelas de energía
- `core/ribbon.gd`: cinta de energía que se desvanece. `PlayerCombat._trail` dibuja el barrido de cada golpe de melé (arco a0→a1, estocada recta en ataques en línea, dos cintas simétricas en las dagas) con el color del arma/variante, también en ultimates; las balas de las pistolas (`Bolt`) dejan su propia estela. Limitación: la estela sigue el arco de los datos de combate, no la punta real del sprite.
## 0.47 · Zona 1 rehecha: Plaza del Eclipse con corrupción alienígena + campaña propia
- La zona 1 deja de ser 4 imágenes fijas: ahora es un mapa de baldosas de 160×160 m como la zona 2 (`zones/Zone_01_Corruption/`, mismo motor `Forest`; `Zone.ZONES[0]` con `"dir"`). Los mapas de imagen 1-3 quedan sin acceso.
- Arte (`tools/zonefactory/corrupt_z1.py`): el arte pixelado de la zona 2 recoloreado por categoría (vegetación marchita violeta, piedra fría, suelo de ceniza, biomasa magenta, charcas de icor tóxico verde) + 3er atlas con 25 props PROPIOS modelados en Blender (`alien_models.py`, trabajos en `alien_jobs.py`): agujas de la Colmena, nidadas de huevos, zarcillos, nodos con corazón luminoso, montículos, hongos, cápsula de escape estrellada, barricadas, antena y la boca del nido.
- Mapa (`mapgen_z1.py`): zona de aterrizaje con la cápsula, puesto avanzado humano, Plaza del Eclipse, campamento científico, templo hundido, campo de agujas, cráter de impacto, charcas de icor, río/lago de icor con un puente y la boca del nido. Mismos nombres de puntos de interés que la zona 2. Ambiente violeta (niebla, esporas, brillos).
- `Forest.build` admite la carpeta de arte por zona (`dir`) y un 3er atlas de props.
- Misiones: `MissionDefs.POIS` por zona y `zone_ops(z)`; 14 operaciones de la zona 1 (`c1`-`c14`, `"zone": 0`) que cubren los 16 tipos de etapa (aniquilación, infiltración, recursos, sabotaje que revela al jefe secreto, rescate, control territorial, defensa, interrupción, caza de la Abominación de la Colmena, supervivencia, captura, expedición, anomalías y la operación final «La Reina de la Colmena»). Contratos aleatorios por zona. La mesa de despliegue abre OPERACIONES de la zona elegida; las operaciones despliegan en su zona. En la zona 1 la horda es mayoritariamente alienígena y los jefes tienen nombre y tinte propios.
- Pruebas: `tests/missions.gd` juega toda la campaña de la zona 1 y un contrato; `tests/forest.gd -- z1` (recorrido real hasta cada punto, colisión, atlas).
## 0.48 · Fuera los mapas de imagen + modo pruebas con todas las zonas
- Borrados los 4 mapas de imagen de la antigua zona 1 (`assets/zona1-4.jpg`, `zona2_mask.png`) y su código (polígonos, arcos recortados `ShipMap.add_overlay`, salidas y plataforma de extracción de `Zone`). Zonas renumeradas: 0 = zona 1, 1 = zona 2 (bosque), 2 = cueva; `Zone.build` delega siempre en `Forest`. Borradas las pruebas de diagnóstico de esos mapas (`zones`, `zones4`, `reach_zones`).
- Modo pruebas (`game.gd TEST_UNLOCK_ALL` → `MissionDefs.test_all`): todas las operaciones de ambas zonas (también las secretas) y todas las dificultades abiertas; la mesa de despliegue ofrece además la cueva.
- `tests/crafting.gd` borra el arma equipada de pruebas anteriores (antes fallaba si quedaba una variante equipada).
## 0.49 · Nave nodriza construida (ya no es una imagen caminable)
- La nave deja de ser `ship_bg/ship_full.jpg` con recortes: es un mapa CONSTRUIDO por piezas en arte pixel (píxel de arte = 3 px, como la forja) con la misma planta, salas y colisión (`ship25.bin`): puente con ventanales, criogenia, laboratorio, armería octogonal, fundición (conserva el brazo robótico, la cinta y el horno animados), sala del trono, salón con ventanales, bodega con líneas de carga y el biolaboratorio corrompido. Las referencias antiguas quedan en `tools/shipfactory/ref/`.
- Pipeline `tools/shipfactory/`: `layout.py` (planta desde la rejilla: suelos por nivel, escalones de 0,175 m, salas/pasarelas, muros traseros, parapetos delanteros, barandillas al vacío y las 9 puertas originales), `render.py` (texturas pintadas por sala + escena Blender/Cycles con la proyección del juego, render por capas: suelo, muros, ids de módulo, hojas de puerta en 8 fotogramas), `pack.py` (paleta común de 96 colores, contorno, sprites de 0,5 m con punto de orden Y y atlas → `assets/ship/`), `space.py` (fondo procedural → `assets/ship/space/`).
- `ShipMap.build()`: capa de suelo + muros/barandillas/marcos ordenados por Y con el jugador y los muebles; **puertas correderas** que se abren al acercarse (<2,3 m) y se cierran al alejarse; los muros que tapan al jugador se vuelven translúcidos; **espacio al fondo con paralaje**: nebulosa, estrellas lejanas y cercanas que titilan (shader), gigante gaseoso con anillos, planeta oceánico con su luna en órbita, planeta rocoso (todos girando y desplazándose) y estrellas fugaces.
- `tests/walk.gd` y `tests/reach.gd` usan `player.map` (antes `get_child(0)`, roto); `reach` mide las puertas de `assets/ship/ship.json`. Borrado `tests/reach_img.gd` (pintaba sobre la imagen antigua).

## 0.50
- Nave: muebles rediseñados (60 piezas modeladas en `tools/shipfactory/furniture.py`: consolas, sillas, mesa holográfica, cápsulas criogénicas, servidores, mesas de laboratorio, armeros, vitrinas de armadura, pedestal, recreativa, taquilla, motor, banco, cajas, bidones, contenedores, quioscos, trono, generador, máquina, acuario, sofás, mesitas, plantas, sacos orgánicos y biomasa), renderizados con la escena de la nave (misma luz, sombras, paleta y contorno) y recortados por ID; se borran los recortes de imagen `assets/props/`. La colisión sigue en `pieces.json`.
- Armería sin puertas (ct_i0, ct_d0 → muro).
- Puertas opacas: solo se abren al acercarse; los muros no se vuelven translúcidos al cruzar una puerta.

## 0.51
- Nave: pasarelas nuevas (`LINKS` en `tools/shipfactory/layout.py`, guardadas en `ship25.bin` con `layout.py --bin`): la pasarela armería-forja llega a la puerta oeste del salón y su ramal a la puerta norte de la sala del trono (antes daban al vacío); se quitan los trozos de suelo sueltos.
- Muebles recolocados dentro de su sala (`layout.py --fit`: menor desplazamiento que los deja enteros en el suelo, con holgura de muro, sin solaparse ni tapar puertas); armería, laboratorio y sillas del puente colocados a mano (`FIX`): armeros en el muro oeste y vitrinas en el norte, ya no se salen del mapa.

## 0.52
- Nave: pantallas y hologramas de los muebles animados. `render.py` renderiza una máscara por material (`furniture.FXT`) → `assets/ship/atlas_fx.png` (misma disposición que el atlas); shader `SCREENS` en `ship_map.gd` (material compartido de los muebles): pantallas con barrido, filas de datos y parpadeo, hologramas y cristales con bandas, luces y cristales de energía con pulso, pilotos que se encienden/apagan, reflejos en el acuario; fase distinta por mueble.
- Proyecciones holográficas (`HoloTable` con `style`): arma girando sobre el pedestal de la armería y hélice de ADN en las mesas del laboratorio (posiciones exportadas por `furniture.py` en `ship.json.holos`).

## 0.53
- Nave: los muros originales casi alineados con un eje (<4°) se enderezan (`orig_walls` en `layout.py`): todas las puertas quedan rectas. La puerta oeste del salón baja a la altura de la pasarela (z 14,65) y el pasillo que llega a ella es un único tramo recto (`LINKS`); se borra el rellano de la antigua puerta (`CLEAR`).
- Pasarela salón-bodega recta (x 18,5, sustituye a la diagonal original vía `CLEAR`+`LINKS`) y borde norte de la bodega recto; los muebles no se colocan en la boca de las pasarelas añadidas.
- Resto de pasillos rectos (`LINKS`/`CLEAR`): pasarela armería-forja-salón de punta a punta, ramal recto a la puerta norte de la sala del trono, cruce central -> puerta oeste de la sala del trono, armería -> biolaboratorio en x −4,6 (puerta `roja_d0` alineada) y sala del trono -> bodega en z 26,5 (puerta `lw0` alineada); se quitan salientes de la rejilla original.

## 0.54
- **Mapas** (`zones/ops`, `tools/zonefactory/opgen.py` + `opspecs.py`): 39 mapas de baldosas deterministas. Zonas 1 y 2 rehechas y ampliadas a 208×208 m (dos puentes, campamentos, tres portales, tres sellos y guarida del jefe); un mapa propio para cada operación (`c1`–`c14`, `f1`–`f17`) con tema de color, agua y puntos de interés; seis mazmorras (`d1`–`d6`, 136×136 m, cámaras de 11-15 m de radio, rocas solo en las paredes). Los árboles no tapan caminos, puentes ni puntos de interés. Se retiran los mapas antiguos (`Terrain/`), la cueva suelta y sus generadores.
- **Mazmorras**: Nido Profundo, Cripta del Eclipse, Forja Magmática (zona 1), Caverna Resonante, Glaciar Enterrado, Raíces Ancestrales (zona 2). Cada una con mineral, objetos, enemigos, planos, mods y guardián propios; en cada expedición cambian vetas, cofres y una anomalía. Se entra desde la mesa de despliegue o por su portal en la zona.
- **Jefes finales**: Reina de la Colmena (zona 1) y Coloso de Raíz (zona 2), modelos propios (`tools/objfactory/bosses.py`), 3 fases, onda de proyectiles y lluvia con aviso. En la zona abierta se invocan rompiendo los tres sellos; en campaña cierran `c12` y la nueva `f17`.
- **Cargamento móvil** animado (16 direcciones): sigue la ruta del mapa si lo acompañas a menos de 8 m, se para si lo rodean y sufre dos emboscadas. Sprites animados para terminales, emisores, núcleos, incubadoras, cápsulas, vetas, cofres, portales, sellos y altar (`tools/objfactory/objs.py`).
- **Materiales** (`mats.gd`): 17; cada zona y cada mazmorra tiene los suyos y las armas mejoradas exigen varios lugares. El botín (materiales, planos, mods, polvo, créditos, vida, catalizador) cae al suelo y se recoge al acercarse (`pickup.gd`, `loot_feed.gd`).
- **Mods** (`mods.gd`, `mod_menu.gd`): 30 mods para traje y armas, 8 huecos por equipo, capacidad según nivel, rangos con polvo de éter y créditos, desmontar repetidos y catalizador (+50 % de capacidad). Nueva mesa de mods en la sala de fabricación.
- **Nave**: marcador flotante con icono y nombre sobre cada objeto que abre un menú, con aviso rojo si hay algo que fabricar o mejorar (`station_marker.gd`; lista única `stations` en `game.gd`).
- **Menús**: despliegue, operaciones (mapa real con objetivos numerados), resultados, forja, planos y armería muestran el arte real de cada arma, objeto y material (`tools/objfactory/icons.py`, `item_icon.gd`). Minimapa en las zonas.
- Corregido: error de polígono en los golpes de 360°. Paquetes web nuevos `e_queen` y `e_root`. Pruebas: `tests/maps.gd` (sustituye a `forest.gd` y `cave.gd`), `missions.gd` por partes, `crafting.gd` ampliada, `menu_shots.gd`, `zone_shot.gd`.
- El jugador rodea solo los obstáculos pequeños al chocar de frente (`_corner` en `player.gd`) y los enemigos ya no se quedan pegados a ellos (`_move` en `enemy.gd`).
- Símbolos de la interfaz (▶ ◈ ✔ flechas…) visibles en la web: fuente de respaldo `assets/fonts/simbolos.ttf`.
## 0.55
- **Animaciones de combate nuevas para todas las armas** (`tools/charfactory/stages/{motion,moveset,moves_*,render_moves,pack_moves}.py`): 148 clips propios (23-25 por clase) hechos con un motor de poses clave, arcos de arma, inercia e IK. Cada clase tiene su combo de 5 golpes, golpes pesados, cargado, ataque en carrera, aéreo, contraataque, habilidad, ultimate, voltereta, mortal atrás, salto, bloqueo, golpe recibido, desenvainar, reposo, andar y correr. Cuerpo y arma son capas separadas: las 19 armas usan su propio modelo.
- **Atlas** (`assets/characters/Eclipse/Moves`, `hero_moves.gd`): páginas de 8 bits con paleta (1 byte por píxel en la gráfica), cargadas de una en una. Se retiran 391 hojas antiguas y `sword.gd`; solo queda la de reposo de cada arma para los menús.
- **Combate** (`player_combat.gd`, `combat_data.gd`): tiempos, impactos, avance y estela salen del clip. Ataque inmediato desde envainado, voltereta en la dirección pulsada o mortal atrás sin dirección, cancelar en esquiva o en el siguiente golpe, esquiva perfecta (cámara lenta y contraataque), zancada que se ajusta a la distancia del enemigo, picado aéreo, pistolas cabeza abajo en el aire y habilidad [R] para todas las clases con su barra y botón táctil HAB.
- **Efectos en pixel art** (`tools/fxfactory/make_fx.py`, `assets/fx2`, `fx2.gd`, `ribbon.gd`): 17 animaciones (ondas de choque, grietas, impactos, críticos, tajos, parada, fogonazos, proyectiles, rayo, medias lunas, rayo orbital, pilares, vórtice, aura, estelas y polvo) teñidas con el color de cada arma. También los usan los golpes de suelo y disparos enemigos. Se retira `assets/fx`.
- El estimulante pasa de la tecla K a la **T** (K también es el golpe pesado). La pausa de impacto dura lo previsto aunque el tiempo esté ralentizado.
- Pruebas: `tests/moves.gd` (datos de cada fotograma, todos los ataques, combo, esquivas, aire, habilidad, ultimate, bloqueo) y `moves_shot.gd` (láminas); se retiran las de las animaciones antiguas.
## 0.56
- **Derribo de enemigos** (`enemy.gd`: estados `AIR`, `DOWN`, `RISE`; `CombatData.UP`): los remates, golpes pesados, cargados, contraataques, habilidades, golpe aéreo, disparos cargados y ultimates los lanzan por los aires; los más fuertes les hacen dar una vuelta. Rebotan contra el suelo (onda, polvo y sonido) y contra las paredes, quedan tendidos y se levantan. En el aire se les puede seguir golpeando (cada golpe levanta menos), tendidos solo reciben daño y al levantarse aguantan 0,8 s sin volver a volar. El gólem solo despega con los golpes más fuertes; los jefes no vuelan. También mueren volando.
- Clips nuevos `air`, `flip`, `land`, `rise` de Acechador, Centinela y Gólem (`tools/enemyfactory`: `knock()` en `clips.py`, `build.py --foot`, `pack.py --add` = añade clips con recorte propio sin tocar los existentes).
- **Mesa de despliegue**: mazmorras en un desplegable dentro de su zona (`deploy_menu.gd`).
- **Pantallas anchas** (`UiKit.pin`): menús centrados, botones táctiles, minimapa y «Volver a la nave» en el borde derecho, avisos y barras de jefe al centro; los botones de combate se ocultan con un menú abierto.
- Corregido: los combos ya no atraviesan al enemigo que tienen delante (el remate de la lanza se pasaba de largo).
- Pruebas: `tests/knock.gd`, `tests/deploy_menu.gd`.
## 0.57
- **Centro de operaciones de la nave** (`scripts/hub`, `scripts/ui/hub`, detalle en `docs/NAVE_AUDITORIA.md`): diez terminales con interfaz propia (Navegación, Arsenal, Fundición, Investigación, Modificaciones, Inventario, Mercado, Facciones, Desafíos, Códice), cada uno en su sala y también con [Tab]. Ratón, teclado y táctil.
- Fabricación por planos, componentes, investigación y cola en tiempo real; arma nueva **Espada Nebular**. Trajes, acoples, accesorios, compañeros dron, consumibles y apariencias que cambian el color del héroe.
- Daño elemental con debilidades por enemigo, afinidad por arma y traje, premio raro propio de cada operación con protección, eventos cada 6 h, tres facciones con rango y comerciante, retos diarios y semanales, encargos y logros.
- Perfil v2: migra las partidas anteriores y guarda copia; si el archivo se corrompe recupera la copia. El modo pruebas ya no escribe armas en el perfil y se puede apagar.
- Pantalla de resultados nueva; barras y avisos de misión sin solapes. Retirados `class_menu`, `craft_menu`, `mod_menu`, `deploy_menu` y sus pruebas.
- Pruebas: `tests/hub.gd` (nueva), `crafting.gd`, `missions.gd` y `menu_shots.gd` adaptadas.
## 0.58
- **Cuatro planetas nuevos** con arte propio (`tools/objfactory/planets.py`, `tools/zonefactory/planet_{pack,kits,specs}.py`): **Sahir** (desierto), **Nivara** (luna helada), **Pyraxis** (islas en un mar de lava) y **Aetheris** (islas flotantes sobre el vacío). Cada uno: zona abierta de 208 m, 8 operaciones con mapa propio (`planet_ops.gd`), una mazmorra (d7-d10), jefe final, 5 materiales, vetas, equipo, códice y un peligro propio. 79 mapas a mano en total; `map_check.py` mide que ninguno se parezca a otro.
- **Contratos con mapa irrepetible** (`scripts/world/map_gen.gd`): el mapa se genera en el momento a partir de la semilla (10 formas, ríos, charcas, lagos helados, puentes, islas, 45 ambientes, 116 decorados de lugar). `zones/ops/kits.json` sale de `planet_kits.py`.
- **Jefes** Emperatriz Escorpión, Leviatán Glacial, Coloso de Magma y Serafín del Vacío (`bosses.py`), con ataques descritos por datos en `enemy.gd` (abanico, espiral, rayos, charcos que perduran, excavar, teletransporte) y 3 fases.
- **Rasgos por planeta** (`PlanetOps.BIOME`): los enemigos se entierran en Sahir, congelan en Nivara (−35 % de velocidad), queman y estallan al morir en Pyraxis y se teletransportan en Aetheris; más vida y daño cuanto más lejos.
- **Mapa galáctico** de seis mundos giratorios; cada zona se abre al vencer al jefe de la anterior (en modo pruebas están todas abiertas). Se ven también desde las ventanas de la nave.
- **Web**: los planetas 3-6 van en `p_z3…p_z6.pck` y se descargan la primera vez que se despliega en ellos (`scripts/core/packs.gd`, `window.eclPack` en `index.html`).
- Pruebas: `tests/contracts_map.gd` (nueva), `maps.gd` (79 mapas), `missions.gd` (partes p2-p5 y bz0-bz2).
- Texturas base de los suelos y rocas de los planetas: Poly Haven (CC0), en `zone_src/planets/textures`.
- El ejecutable y el paquete principal se publican en gzip (`index.wasm.gz.txt`, `index.pck.gz.txt`) y `index.html` los descomprime al cargar: la publicación no puede pasar de 256 MiB en total (`build_web.py` lo comprueba; ahora 253). Requiere un navegador con `DecompressionStream` (iOS 16.4 o posterior).
## 0.59
- **24 operaciones y 8 mazmorras más** en los planetas 3-6 (`planet_ops.gd`, `planet_specs.py`): cada planeta tiene ya 14 operaciones y 3 mazmorras, como las zonas 1 y 2. 111 mapas a mano, todos distintos (`map_check.py`). 16 materiales y 8 piezas de equipo nuevas.
- **15 criaturas propias** para las zonas 2-6, una cuerpo a cuerpo, una a distancia y una pesada por zona (`scripts/characters/mobs.gd`; modelos y clips en `tools/objfactory/mobs.py`: reposo, andar, amenaza, golpe, muerte, vuelo, caída, levantarse y 2-3 ataques): Mantis de Zarza, Escupesporas y Jabalí de Espino (bosque); Gusano de Duna, Centinela Funerario y Escarabajo Solar (Sahir); Lobo de Escarcha, Vigía Boreal y Yeti Glacial (Nivara); Salamandra de Brasa, Caldera Andante y Tortuga Volcán (Pyraxis); Manta del Vacío, Ojo Prismático y Coloso Celeste (Aetheris). Las misiones siguen pidiendo un ROL (`alien`, `mech`, `golem`) y `Mobs.pick` pone la especie de la zona.
- **Guardianes por mazmorra** (`gk` en `mission_defs.gd`) con ataques de jefe añadidos (`Mobs.GUARD`) y jefes propios en s14, n14, p14 y a14. 10 materiales nuevos que solo suelta la fauna.
- **26 armas nuevas (46 en total)**, clasificadas por zona y fuente (`z` y `g` en `weapons.gd`): de misión < de misión secundaria < de mazmorra < de jefe, y cada planeta supera al anterior. Se fabrican con mineral de su zona, material de su fauna y el trofeo del guardián o jefe. Efectos nuevos por arma (`fx`, mismas claves que los mods).
  - 6 armas de jefe con modelo propio (`tools/charfactory/stages/weapons.py`): Colmillos de la Reina, Segadora de Raíz, Cola de la Emperatriz, Arpón del Leviatán, Cañones del Coloso y Juicio del Serafín.
  - 20 armas de planeta con aleación propia (`RECOLOR` + `tools/charfactory/recolor.py`): comparten atlas con otra arma y cambian la paleta (`Moves/recolor.json`), así que casi no ocupan.
- **Atlas de armas limpios** (`pack_moves.py --limpiar`): la capa del arma arrastraba píxeles sueltos del cuerpo; sin ellos se ve igual y ocupa 60 MB menos (y la mitad de memoria gráfica).
- **Puertas de la nave**: al abrirse quedaba dibujada la hoja cerrada en el muro; ahora el muro se renderiza sin hojas.
- **Charcos de los jefes**: las zonas que quedan ardiendo volvían a explotar en cada fotograma y no se apagaban nunca (también en el Coloso de Magma); ahora golpean una vez y luego solo queman.
- La ficha de cada zona en Navegación lista sus armas y dónde sale el plano. `pixel.py` trabaja solo en el recuadro ocupado (empaquetar una criatura: ~15 s).
## 0.60
- **Carga inicial ligera**: el primer paquete trae la nave y la zona 1; armas (`w_*`, `i_*`), especies (`e_*`), zonas y música (`mus_*`) se descargan cuando hacen falta (`scripts/core/packs.gd`, `tools/build_web.py`).
- **Música original y sonidos propios** (`scripts/core/sfx.gd`, `music.gd`): un tema por mundo, combate y jefe; pisadas por suelo, armas, voces de criaturas e interfaz.
- **Ajustes** (⚙, `scripts/ui/settings_menu.gd`, `scripts/core/opt.gd`): volumen, tamaño de texto, sacudida, destellos, calidad y teclas. **Mando** (`pad.gd`).
- **Primera misión guiada** (`scripts/missions/tutorial.gd`, 8 pasos, se puede saltar y repetir) y **terminales que se abren poco a poco** (`Term.OPEN`). Los diez terminales pasan a **ocho**: Mercado + Facciones y Retos + Códice.
- **Historia** (`scripts/missions/radio.gd`): un personaje por planeta habla por radio según lo que ocurre (retratos de `tools/objfactory/faces.py`) y cada jefe final y guardián tiene su presentación; la segunda vez solo sale el nombre.
- **Seis guardianes con cuerpo, clips y ataques propios** (`Mobs.GK`, rol `guard` en `mobs.py`): Fundidor Ígneo (d4), Ent Profanado (d6), Señor de las Aguas (d12), Campanero de Hielo (d14), Molde 0003 (d16) y Relojero Ciego (d18).
- **Seis armas de mazmorra con forma propia** (antes recoloreadas): Lanza de Topacio, Pistolas Reales, Dagas del Campanero, Látigo de Lava, Guadaña del Halo y Dagas del Relojero.
- **Equilibrio con simulador**: `tests/balance.gd` (un bot que ve venir la mitad de los golpes, con el equipo que se tiene al llegar) mostró que el juego se volvía más fácil al avanzar: el jefe del planeta 6 caía en 12 s. Vida y daño nuevos en `PlanetOps.BIOME` (`boss` = jefes, `obj` = daño a objetos de misión, que no cambia). Pistolas +25 %.
- **Curva de nivel** (`tests/economy.gd`): se llegaba al tope de 30 a mitad de partida; ahora se llega a cada planeta un par de niveles por encima de lo que pide y se acaba en 21. Las partidas guardadas conservan su nivel (formato 3). La Coraza de Corteza ya se puede fabricar en la zona 1.
- **Modo pruebas**: al desplegar se pelea como mínimo con el nivel de la misión (+4), para poder probar cualquier planeta.
- Hojas de los jefes finales con 5 direcciones y reflejo (`tools/enemyfactory/mirror.py`): 40 % menos.
- Paleta común de 96 colores en las hojas de los jefes finales (`tools/enemyfactory/palette.py`): 7 MiB menos de descarga.
## 0.61
- **Defensas justas** (`Mission.GUARD`, `_arrived`): en las fases de terminales, núcleo y cargamento, el cronómetro, las oleadas y el daño al objetivo no empiezan hasta que el jugador llega a 14 m. Prueba: `missions.gd` partes `ll0`…`ll3`.
- **Arsenal**: la figura con cada arma es ahora un paquete propio (`i_<arma>`, ~0,3 MB en vez de 2,5) y se descarga sin esperar a la cola (`Packs.now`); mientras llega, el héroe sale desarmado con el aviso «CARGANDO ARMA…» en lugar de seguir con la anterior. La figura cabe entera en su recuadro (espadas y guadañas salían cortadas por arriba) y empieza siempre de tres cuartos.
## 0.62
- **Partida nueva y sin modo prueba**: el botón PRUEBA desaparece. Las partidas de versiones anteriores se guardan aparte (`eclipse….v3`) y se empieza de cero. Ajustes → PARTIDA NUEVA (dos toques, sólo en la nave). Para las pruebas automáticas, la variable de entorno `ECL_QA=1` activa el antiguo modo (`Profile.QA`).
- **Arma inicial a elegir**: una de las seis básicas en el Arsenal; las otras cinco (y todas las variantes) se fabrican con planos y materiales. Los planos de las básicas salen de la historia: pistolas (c2), látigo (c8), dagas (c12), lanza (f3), espada (f6) y guadaña (f7).
- **Guía de la nave** (`scripts/hub/guide.gd`): moverse → arma → primera misión → cada terminal nuevo, con ficha arriba y una línea en el suelo que recorre de verdad la nave (Dijkstra sobre la colisión, prefiriendo el centro de las salas). Se puede saltar.
- **Modo historia** (`scripts/missions/story.gd`): prólogo, seis capítulos y 20 escenas (llegada, mitad y final de cada planeta) sobre el planeta en órbita (`Radio.tale`). Botón de objetivo en la nave, fila HISTORIA en Navegación y escenas repetibles en el Códice.
- **Progresión**: un planeta se abre al derrotar al jefe final del anterior; niveles recomendados de las seis zonas ajustados a `tests/economy.gd … historia` (seguir sólo la historia basta).
- **Iluminación dinámica** (`scripts/world/lighting.gd`): hora del día por zona, luces de antorchas, cristales, lava, hechizos y golpes.
- **Líquidos en movimiento** (`scripts/world/liquid.gdshader`, `liquid.gd`): corriente según el cauce en agua, icor, oasis, lava y estanque astral; las vetas de lava e icor laten.
- **Puentes nuevos** en las seis zonas (`planets.py:bridge`, `tools/zonefactory/bridge_patch.py`): arco, estribos con lámpara, losas de entrada y sombra sobre el líquido. La orilla llega siempre bajo los dos extremos (`mapcommon.bridge_banks`, también en `map_gen.gd`) y la colisión sigue al dibujo. Prueba: `tests/bridges.gd`.
## 0.63
- **Botones táctiles con icono** (`scripts/ui/touch_btn.gd`, arte de `tools/objfactory/acts.py`): cada ataque, arma, esquiva y habilidad tiene su dibujo por clase, con la recarga como barrido más segundos y destello al volver. En la nave se ocultan los de combate. Prueba: `tests/touch.gd`.
- **Talentos por arma** (`scripts/hub/talents.gd` = datos, `scripts/characters/talent_fx.gd` = lógica, `scripts/ui/hub/tal_term.gd` = menú): tres caminos por clase que cambian cómo se juega (ondas, venenos, campos, contraataques…), con puntos al subir de nivel y reinicio gratis. Prueba: `tests/talents.gd`.
- **Sucesos inesperados** (`scripts/world/surprises.gd`): emboscada, mercader perdido, ladrón que huye con el botín y cofre maldito, en misiones, mazmorras y mundo abierto. Nunca en la primera misión ni contra jefes. `Surprises.auto = false` los apaga en las pruebas. Prueba: `tests/surprises.gd`.
- **Jefes** (`scripts/characters/boss_fight.gd`): entrada propia, puntos débiles que hay que romper (mientras quedan, daño ×0,75; al romperlos queda expuesto 6 s, ×1,8), escenario que cambia en las fases 2 y 3 y cerco de energía para que el combate no se aleje de la arena. Los guardianes de mazmorra usan una versión más corta. Prueba: `tests/bosses.gd`.
- Equilibrio comprobado con `tests/balance.gd`: los jefes duran 44-66 s de media con equipo recomendado (espada y pistolas).
## 0.71
- **Guardado en la nube** (versión web): la partida se sube sola a la cuenta de Claude del jugador (espacio privado `data/users/<id>`, un documento por partida: `partida` y `prueba`) y se recupera al abrir el juego en otro móvil u ordenador. Decide `scripts/core/cloud.gd`; la red va en `eclCloud` (`tools/web/index.html`).
- Si solo ha avanzado un lado, gana ese; si han avanzado los dos, pregunta con cuál seguir. La sustituida queda en PARTIDA ANTERIOR o en `<partida>_prev`. Nunca sube encima de un cambio que no haya visto (lee antes de escribir).
- Sube como mucho cada 20 s y al ocultar la página; sin red queda pendiente y reintenta. Sin cuenta o sin permiso de escritura (visitantes del enlace) el juego sigue guardando en el navegador y lo dice.
- Ajustes → ☁ NUBE (estado, guardar ahora, copia anterior) y punto de color en el botón de ajustes.
- La página declara `db`, `user` y `ui`; al volver a subirla no hay que quitarlas.

## 0.70
- **Pantalla de carga propia** (sustituye al logo del motor): eclipse, protagonista con la guadaña sobre una isla en ruinas y título PROJECT ECLIPSE. Los seis planetas de la historia se encienden según la descarga; textos de ORÁCULO y un consejo al azar. PC, móvil apaisado y vertical.
- La barra de carga avanza de verdad (el motor no encontraba el tamaño de `index.pck.txt`) y la pantalla se funde cuando la nave ya está dibujada (`Game._tell_ready` → `eclReady`). Errores de carga en español.
- Al terminar espera un toque, clic, tecla o botón del mando («TOCA PARA EMPEZAR»): el juego queda congelado hasta entonces y la música suena desde el primer momento.
- Portada del enlace (`thumb.png`).
- Dibujos: `tools/web/load/gen.py` (incrustados en `index.html` por `build_web.py`); `assets/boot.png` es el arranque de escritorio.

## 0.69
- **Retratos vivos** (`scripts/ui/face.gd`): los personajes parpadean, mueven la boca al hablar y cambian de gesto (sereno, enfado, alegría, preocupación). Hojas de 4 × 4 en `assets/icons/faces`; el gesto va en el tercer campo de cada frase.
- **Tripulación** (`scripts/ship/bond.gd`, terminal Tripulación junto a Navegación, `tri_term.gd`): confianza de cinco niveles que sube hablando tras cada misión, con regalos y con misiones en su planeta; cuatro conversaciones y una misión personal por persona (`Bond.OPS`, b1–b6) y un bono propio que crece.
- **Decisiones** (`Story.ASK`, `radio.gd`): siete elecciones, dos o tres opciones cada una, que dan recompensa, reputación o confianza y deciden quién te ayuda en ese planeta (`scripts/missions/aid.gd`, doce ayudas) y uno de tres finales.
- **Aspecto** (`cosm.gd`, `cosm_fx.gd`, `hero_look.gd`): los trajes de color recolorean tela, armadura, ribetes y luces por separado (antes solo el contorno); 9 trajes, 10 estelas y 8 auras que se ganan jugando, con progreso y botón para ir a conseguirlos.
- **Materiales**: de 88 a 57. Un mineral para las tres lunas de cada planeta, un material de fauna por zona, 4 componentes y 3 piezas de robot; los 24 trofeos de jefe siguen. `Mats.OLD` convierte las partidas guardadas y los códigos sin perder nada.
- **¿Dónde lo consigo?** (`scripts/hub/find.gd`, `Term.find`): botón en cada receta, robot, plano, regalo y ficha de inventario; lista los sitios, primero los accesibles, y lleva a la misión o al terminal.
- Pruebas: `tests/crew.gd -- datos | juego | misiones | aspecto`, `tests/find.gd -- datos | fotos PREFIJO`.

## 0.68
- **Personajes mejor hechos**, con el mismo diseño, colores y pixel art: retratos de radio y escenas (`tools/objfactory/faces.py`: cabeza de una sola piel, párpados, pestañas, labios, mechones con volumen, ropa con costuras y placas; paleta de 40 colores repartida por tono) y cuerpos a bordo (`tools/shipfactory/crew.py`: torso, brazos, manos y botas con forma, hombreras, faldas y capa con pliegues, sin blancos quemados). También los robots de limpieza y carga.
- El retrato de la radio se ve a su tamaño exacto (96 px); antes se encogía a 52 y perdía detalle.
## 0.67
- **18 lunas**: las mazmorras salen de las zonas y pasan a ser lunas de los seis planetas, cada una con superficie e interior propios (arte lunar, gravedad baja y un peligro distinto). `zones/Zone_07_Moons`, `scripts/world/moon.gd`, `tools/zonefactory`.
- **Nueva luna avistada**: la primera luna de un planeta aparece con 2 operaciones; la segunda, con más operaciones, y la tercera pide además conquistar la primera (`MissionDefs.sighted`). Al volver a la nave se abre el mapa de despliegue con la animación (`nav_term.gd`).
- **Biofábrica** (`scripts/ship/bots.gd`, `scripts/ui/hub/bot_term.gd`): llega sola a la nave al conquistar la primera luna y fabrica robots de apoyo, con cinco niveles cada uno. VIGÍA (fusil), FILO (espada), BASTIÓN (tanque) y ALIVIO (sanador).
- **Robots en combate** (`scripts/characters/support_bot.gd`, `scripts/ui/bot_hud.gd`): te siguen, pelean por su cuenta, usan su habilidad y, si caen, se reparan (antes si estás a su lado). Los enemigos también van a por ellos. N = al ataque / a tu lado; V = habilidad; en táctil, tocando su ficha.
- **Materiales**: Regolito Plateado, Helio-3 y Núcleo Cognitivo (solo en las lunas) y siete piezas que se montan en la propia Biofábrica o en Fundición. Sala nueva «Bahía de robots» (3 lunas): segundo robot a la vez.
- Pruebas: `tests/moons.gd`, `tests/bots.gd`.
## 0.66
- **La nave se construye**: ya no es un mapa fijo. `Profile.d["ship"]` guarda salas, muebles, puertas, estilos y luces, y `ship_deck.gd` la compone en tiempo real (muros que se apartan, puertas automáticas, pantallas animadas, luz por sala). Reglas sin interfaz en `ship.gd`, catálogo en `ship_cat.gd`: 22 salas, 213 objetos en 4 giros, 16 estilos.
- **Editor** (`ship_edit.gd`, tecla B o CONSTRUIR): colocar, mover, girar, guardar, comprar, ampliar y mover salas, puertas, muros, suelos y luz de cada sala, deshacer/rehacer, tres distribuciones guardadas. Ratón, teclado, táctil y mando. Todo lo quitado vuelve al almacén: almacén = comprado − colocado, así que nada se duplica ni se pierde.
- **Progresión**: cuatro niveles de nave (casco, losas y objetos), requisitos por operaciones, mundos, jefes y mazmorras, planos de nave en las mazmorras y salas con bonificación al equiparlas.
- **Trofeos, reliquias y muestras** de los 6 mundos, 18 mazmorras y sus jefes: se entregan una vez, con fecha, y se colocan. Registro en el terminal Colección.
- **Salas con función**: entrenamiento con maniquíes y prueba de 10 s (`ship_train.gd`), expediciones de drones en tiempo real, artefacto ancestral (6 mejoras permanentes), reactor de 3 fases que cambia de aspecto, comedor, gramola, telescopio, piano… (`ship_use.gd`).
- **Vida a bordo** (`ship_life.gd`): los contactos de la historia viven en la nave (uno por plaza de cama), pasean, trabajan en sus muebles, charlan y hablan contigo; robots de limpieza y carga; partículas propias de reactor, reliquias, jardín y trofeos.
- **Rendimiento**: sombras de contacto y abanicos de luz en una sola malla cada uno; la nave más cargada (21 salas, 309 objetos) pasa de 1101 a 150 llamadas de dibujo. La mejora de luces vale para todas las zonas.
- Retirado: la nave dibujada de una pieza (`assets/ship/atlas*`, `floor`, `ship.json`) y `tests/reach.gd`.
- Pruebas: `tests/ship.gd` (reglas), `tests/ship_life.gd` (vida y uso), `tests/edit.gd` (editor con entrada real; necesita ventana). Capturas: `ship_shot.gd`, `edit_shot.gd`, `menu_shots.gd -- carpeta 30`.

## 0.65
- **Cada variante de arma se juega distinta** (`scripts/characters/styles.gd` = datos, `style_fx.gd` = lógica): las 49 variantes tienen postura, combo, pesado, mecánica, habilidad y ultimate propios. Las seis armas iniciales conservan los suyos. Se explica en Arsenal («Estilo propio») y en la ayuda de teclas. Prueba: `tests/styles.gd`.
- **Animaciones propias por variante** (`tools/charfactory/stages`, `pack_moves.py --propias` → `assets/characters/Eclipse/Moves/own`), con las páginas en índices de 8 bits y brotli.
- **Nueve armas nuevas**: Filo del Silencio, Devoradora, Recortadas del Umbral, Guja Lunar, Báculo Astral, Chakrams Gemelos, Garras Astrales, Hacha del Titán y Lucero del Ancla, con modelo, icono, receta y plano.
- **Lo equipado se ve y actúa** (`scripts/characters/gear_fx.gd`): fuego, rayo, hielo, arcano y sombra encienden el arma y sus balas, y los remates sueltan su efecto (lengua de fuego, rayo en cadena, púas de hielo, estrellas, eco). También se ven corrosión, espinas, robo de vida, ejecución, regeneración, velocidad, escudos… Prueba: `tests/gear.gd`.
- **Luces dinámicas en la nave** (`scripts/world/ship_light.gd`, lámparas de `tools/shipfactory/lights.py`): consolas, hologramas, tiras del suelo, horno, soldaduras, puertas que dejan pasar la luz y el resplandor de cada planeta al cruzar.
- **Enemigos en `.bin`** de paleta y brotli (`tools/enemyfactory/bins.py`): un 30 % menos de descarga y 4 veces menos memoria gráfica.
- Equilibrio de armas con el simulador (`tests/balance.gd ZONA =arma,…`; ajuste en `Styles.BAL`).

## 0.64.2
- **Teclas a la vista en ordenador** (`scripts/ui/action_bar.gd`): la barra de misión enseña combo, pesado, voltereta, bloqueo y salto junto a las armas, la habilidad, la ultimate y los consumibles, cada uno con su tecla encima y su nombre debajo. Con mando salen los botones del mando. En táctil no cambia.
- **Ventana «Teclas y habilidades»** (`scripts/ui/key_help.gd`; C, el botón «[C] Teclas» o Ajustes): mandos, habilidad y ultimate del arma que llevas, combos, movimientos sin botón propio y talentos activos. Prueba: `tests/keys.gd` pulsa cada combinación anunciada con las seis clases.

## 0.64.1
- **Modo prueba** (encendido de serie mientras se testea, `Opt.DEF.demo`): zonas, misiones, dificultades, mazmorras, La Aguja (pisos 1, 10, 20 y 30), armas, equipo, planos y modificaciones desbloqueados, con materiales de sobra. Es una partida aparte (`Profile.SB`, `eclipse_profile_prueba.json`): la normal no se toca y se vuelve a ella en Ajustes → MODO PRUEBA. El nivel de combate es el propio de cada misión (`Profile.plvl`). Prueba: `tests/demo.gd` con `ECL_QA` vacío.
- Para la versión final: `demo: false` en `scripts/core/opt.gd`.

## 0.64
- **Copia de la partida**: Ajustes → GUARDAR COPIA saca un código de texto con todo el progreso; con RECUPERAR se abre en otro dispositivo tras enseñar qué contiene. La partida que se sustituye queda en PARTIDA ANTERIOR. `Profile.code/peek/restore`; en la web, ventana propia (`tools/web/index.html`, `eclSave`).
- **Menos texto en combate**: el objetivo ocupa una línea y se abre entero al tocarlo; vida, jefe y sellos más compactos. Prueba: `tests/hud.gd`.
- **Taller**: Fundición, Modificaciones e Investigación son un solo terminal con tres páginas; la nave queda en seis.
- **Resonancia** (`Talents.RES`): doce armas raras traen puesto un talento y, si además lo aprendes, lo transforman (ejército de filos que dispara, señuelo que pelea, tercer salto…). Se explica en Arsenal, Fundición y Talentos.
- **Simulación del día** (`scripts/hub/daily.gd`): una misión al día igual para todos (mapa, fases, una regla a favor, otra en contra y arma destacada), ajustada a tu nivel. Marca con medallas de bronce, plata y oro, mejor marca del día, récord e historial. Se abre con tres operaciones.
- **La Aguja** (`scripts/hub/tower.gd`): torre sin fin al vencer al último jefe. Pisos con mapa generado, un encargo corto y un suceso; guardián cada 5 y jefe final cada 10. Una mejora a elegir de tres por piso, vida que se conserva entre pisos, subida guardada, y hitos con tres apariencias y dos mods que solo salen aquí.
- **Reglas** (`scripts/hub/rules.gd`): 17 reglas y 13 mejoras más 25 talentos prestados, comunes a los dos modos.
- **Equilibrio contra jefes** (`CombatData.BOSS_K`): las seis clases tardan de media 46-50 s por jefe final (antes 32-65: dagas muy rápidas, pistolas y lanza lentas). Medido con `tests/balance.gd`, tres combates por clase y jefe.
- Pruebas: `tests/missions.gd -- dia | reg | torre | tw0…tw3`, `tests/talents.gd -- res`, `tests/hud.gd`.
