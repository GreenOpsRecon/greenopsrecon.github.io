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
- Daño: `atk*mult*crit*resist[elemento]*100/(100+def)`; al jugador: `dmg*100/(100+armor)`, esquiva = iframes, Égida −50%.
- Controles: WASD, ratón, clic/J ataque (combo×3; mantener = giro cargado), Espacio esquivar, 1-4 habilidades, Q definitiva.
- Móvil: `setupTouch` en input.js (joystick flotante izq., arrastre der. = cámara, botón ⚔ + slots táctiles); se activa con pointer:coarse. Probado con emulación táctil de Playwright.

## Estado
**FASE 1 (base jugable): completada y probada headless.** Hecho: tercera persona, movimiento, combo/cargado/esquiva, 4 habilidades + definitiva, energía, XP/niveles (máx 20), 3 tipos de enemigo con IA (persecución, rodeo, cuerpo a cuerpo, distancia, aturdimiento, alerta de grupo), 4 campamentos, orbes de vida/energía, jefe 3 fases (cleave, slam, carga, barrage, anillo, invocaciones, meteoros), HUD, muerte/reintento.
Pendiente conocido: sin soporte táctil/mando; sin audio; modelos placeholder; sin guardado; balance solo estimado (ajustar con playtest humano).

## Fases siguientes
2 Clases/árboles/elementos · 4 Planos y fabricación (datos persistentes) · 5 Mundo/mazmorras/farmeo (activar planos/materiales de regiones 2-7) · 6 UI final/pulido.

Anti-caché: todos los imports llevan `?v=N` (ahora 4); al publicar cambios subir N con `sed -i 's/v=4/v=5/g' eclipse/src/*.js eclipse/index.html`.
