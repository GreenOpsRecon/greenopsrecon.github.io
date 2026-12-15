# CLAUDE.md

## Reglas de trabajo (prioritarias)
- Eficiencia: leer solo lo necesario (grep/rangos), editar con cambios mínimos, sin reescrituras ni archivos nuevos innecesarios, sin duplicar código.
- Tareas pequeñas: identificar archivos → solución más simple → probar solo el sistema afectado → informar en breve.
- No avanzar de fase hasta que la anterior funcione y esté probada. No cambiar de tecnología sin razón técnica.
- Final de sesión: informar de (1) hecho, (2) archivos tocados, (3) qué funciona, (4) errores pendientes, (5) siguiente tarea.

## Repositorio
- Raíz = **GREEN OPS: RECON** (juego existente publicado en GitHub Pages: index.html, jugar.html, juego.html, privacidad.html, assets). **No tocar.**
- `/eclipse/` = **PROJECT ECLIPSE** (Action RPG anime fantasy, Three.js r170 vendorizado, ES modules, sin build). URL: `/eclipse/index.html`.

## Ejecutar / probar Eclipse
- `cd eclipse && python3 -m http.server 8765` → http://localhost:8765/index.html (clic = captura ratón; `?test` desactiva pausa/pointer-lock).
- Pruebas headless: Playwright (`/opt/node-tools/node_modules/playwright`, args `--use-gl=swiftshader --enable-unsafe-swiftshader --no-sandbox`). Con `?test`: `window.__E` (estado `g`), `__step(dt)`; poner `g.paused=true` y avanzar con `__step(1/60)`; simular teclas con `g.input.pressed.add('KeyJ')`/`keys`.

## Arquitectura (`eclipse/src`)
- `data.js` constantes: elementos, enemigos, campamentos, escalado, utilidades. **Datos aquí, lógica fuera.**
- `input.js` teclado/ratón/cámara orbital · `world.js` terreno H(x,z), props, colisiones, luces/cielo · `actors.js` modelos PLACEHOLDER procedurales (toon+contorno) y animación procedural (interfaz `{root,rig,mats}` para sustituir por glTF) · `fx.js` partículas/anillos/tajos/rayos/sacudida · `combat.js` daño (crítico, resistencias, defensa, reacciones, poise/aturdimiento), `Zones` (telegrafías rojas circle/cone/line), `Projectiles` · `player.js` jugador + `SKILLS` · `enemies.js` IA (fichas de ataque melee, arqueros que mantienen distancia, bruto con super armadura) + jefe de 3 fases · `ui.js` HUD DOM · `main.js` bucle, campamentos (respawn 35 s), orbes, muerte/respawn.
- Daño: `atk*mult*crit*resist[elemento]*100/(100+def)`; al jugador: `dmg*K/(K+armor)` con K=60+10·nivel, esquiva = iframes, Égida −50%.
- Controles: WASD, ratón, clic/J ataque (combo×3; mantener = giro cargado), Espacio esquivar, 1-4 habilidades, Q definitiva.
- Móvil: `setupTouch` en input.js (joystick flotante izq., arrastre der. = cámara, botón ⚔ + slots táctiles); se activa con pointer:coarse. Probado con emulación táctil de Playwright.

## Estado
**FASES 1-5 completadas y probadas headless.** F5 (mundo y actividades): 7 regiones (`regions.js`: paletas, enemigos exclusivos generados, jefe con kit/elemento propio, materiales, nodos, planos regionales; `REGIONS_DEF`, `DIFF`), desbloqueo progresivo (jefe de la región anterior), `g.loadWorld/travel/startActivity/endActivity` (libera mundo/estación/enemigos), `world.js` por paleta + modo `instance` (arena plana r=44), 10 actividades (`activities.js`: supervivencia, exterminio, defensa, cronometrado, portal, mazmorra 5 salas, mazmorra élite, caza de jefe, infiltración, recolección) con recompensas rotativas A-D (`rewardFor`) y Extraer/Continuar (muerte = 50 %), cofres (6 min), emboscadas, misiones (`quests.js`, principal + secundarias, `P.save.q`), Mapa (M / 🗺, `worldui.js`) con dificultad Normal-Pesadilla (`P.save.diff`), nivel máx 30.
- Ganchos de actividad: `g.activity.{targetFor,zoneFired,projHit,onAggro,onKill,onGather,points}`; enemigos usan `def.kind/el/kit/minion/region`.
- Datos persistentes añadidos: `save.bossKills`, `save.q`, `save.diff`, `save.chestT`.
Pendiente conocido: sin audio/mando; modelos placeholder; balance solo estimado (set épico de 4 pzas ~duplica armadura; nivel 30/jefes por playtest); viajar a la región actual reinicia el mundo (jefe incluido).

**FASE 6 (pulido) hecha:** `audio.js` (SFX procedurales WebAudio + ambiente, sin archivos), panel ⚙ Ajustes (volumen/silencio, sensibilidad, calidad gráfica, sombras; `g.cfg` en localStorage `eclipse_cfg`), menú ☰ en móvil, balance: daño de enemigos +.13/nivel y mitigación del jugador `K=60+10·nivel`.
Pendiente: balance real solo con playtest humano (tabla de simulación: con equipo completo el jugador sigue siendo bastante resistente), mando, modelos glTF definitivos, música.

**FASE 7 (modelos/animación procedurales):** `actors.js` añade cinturón, manos, botas, idle con respiración y `deco` por región (cornamenta, púas+cola, cristales, orbes, alas, halo; animados vía `rig.dec`). Nigromante con diseño de referencia «Revenant» (`look:'revenant'` en classes.js → `revenant()` en actors.js: armadura de hueso, media calavera, tabardo, capa espectral, calavera orbitante, guadaña con hoja turquesa). Sigue siendo placeholder; para glTF mantener la interfaz `{root,rig,mats}`.
**Nigromante glTF** (`assets/necromancer.glb` = personaje IA texturizado de 68 k triángulos, 3,3 MB; `src/glbmodel.js`, `src/autorig.js`): el GLB es una malla única SIN huesos → `autoSkin` calcula pesos de piel al cargar (cápsulas del cuerpo por hueso, tela suelta = cadenas de huesos de capa por altura, pelo detectado por color de textura → coleta y mechones) y `buildNecro()` monta SkinnedMesh + 33 huesos (spine=`torso`, armL/R, legL/R, cadenas cB*/cL*/cR*/h*, `wp`=mano con guadaña procedural). `loadNecro()` (await en main.js) lo carga con parser propio (admite KHR_mesh_quantization, sin Draco); `classes.js` marca `glb:1` (si falla → modelo procedural Revenant). `rig.pose2` (`poseNecro`) va tras `pose()`: rodillas/codos/capa/pelo, 'cast' (mano libre + guadaña apunta), 'slam' (siega), esquiva (`anim.dodge`), carga (`anim.charging`), brillo. El equipo no se dibuja sobre el GLB. Pesos: la capa/solapas se detectan por separación del cuerpo y por profundidad (z<-.1); el faldón baja con los muslos; arms/legs con cápsulas anchas (mangas/pantalón). `pose()` NO reinicia head.x ni armL.z: `poseNecro` los fija cada fotograma (nunca `+=`); el reposo usa reloj propio `a._it`. Render: ratio de píxel [1, 2.5, 3] (+nitidez unsharp en post, contraluz frío en world.js, sombras ±26) según calidad (antes ≤1.75 → pixelado en móvil); cámara 7.8 en táctil. Sin salto (el juego no tiene). Para otro personaje: `tools/optimize-glb.mjs` y ajustar `BONES/CAPS` en glbmodel.js.
**Filtro anime** (`src/post.js`, ajuste ⚙ «Filtro anime», `cfg.anime`, solo con calidad ≥ Media): escena→RT HalfFloat MSAA+profundidad→pasada con tinta (2ª derivada de profundidad), gradación, resplandor, viñeta; se desactiva solo sin EXT_color_buffer_*. Materiales del GLB: toon de 4 bandas + luz de contorno (`animeMat`).
Pruebas: `g.camO={p,l}` (solo test) fija la cámara; `pose(anim,0)` tras fijar `anim.walk/phase/atk` para ver poses con `g.paused=true`.

Rendimiento móvil: resolución dinámica (`dynRes` en main.js: baja el ratio hasta 55 % si >24 ms), MSAA 2 y sombras 1024 con pointer:coarse, bloom de 4 taps. Capa: se aparta de las piernas (`lb`/`lf` en poseNecro).
Anti-caché: todos los imports llevan `?v=N` (ahora 18); al publicar cambios subir N con `sed -i 's/v=18/v=18/g' eclipse/src/*.js eclipse/index.html`.

**ZONAS + ASCENSIÓN (v18):** 4 mapas GLB (Draco, 24 MB c/u) horneados con `eclipse/tools/{bake,bake2,optmap,pack}.mjs` → `assets/zones/<key>.{glb,bin,_map.jpg}` (glb 140k tris/2048 JPEG; bin = cabecera 32 B [N,X0,X1,Z0,Z1,y0,y1,0] + uint16 T(superficie) + uint16 O(suelo) + uint8 F(1=agua,2=vacío)). `src/zones.js`: `ZONES` (island=spawn/zona 1, lake, land, sky), `Field` (h/top/walk/nearest/carve, escala ZSC=150), `makeLayout` auto-genera spawn/forja/baliza/arena/puerta/portal mazmorra/campamentos/cofres/nodos, `loadZone(i)` async con caché. `src/glbread.js` lector GLB compartido. Escalera de 10 peldaños L: 0-3 zonas GLB (región 0), 4-9 regiones 1-6. `save.asc` = Ascensiones superadas; L desbloqueado si asc>=L; requiere jefe de la zona muerto (`g.bossDown`). Actividad oculta `ascension`: arena con `ENEMIES.doppel` (tu clon maligno vía `P.evilModel()`), victoria → asc+1; derrota sin penalización. `g.gateUse()` abre la puerta violeta. Tests: la página tarda ~6 s en arrancar (esperar 6000 ms).
Pendiente: rendimiento real en móvil de zonas (140k tris), usar `_map.jpg` como minimapa, más estilo Warframe (movilidad, nodos de misión).
