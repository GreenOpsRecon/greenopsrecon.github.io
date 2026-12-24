# PROJECT ECLIPSE (Godot 4.3) — estado (0.69)
Action RPG isométrico en pixel art. Escena principal `scenes/main.tscn`; historial en `CHANGELOG.md`, nave en `NAVE_SANDBOX.md`.
## Contenido
- **Nave** que construye el jugador (salas, muebles, trofeos, tripulación; `scripts/ship`), con sus terminales (`scripts/hub`, `scripts/ui/hub`) y seis mundos: Plaza del Eclipse, Bosque de las Ruinas, Sahir, Nivara, Pyraxis y Aetheris.
- 111 mapas hechos con `tools/zonefactory/opgen.py`: 6 zonas abiertas, 87 operaciones (una por mapa) y 18 lunas (superficie + interior, `Zone_07_Moons`). Los contratos generan el suyo (`scripts/world/map_gen.gd`).
- 55 armas de 6 clases, cada variante con combate y animaciones propias (`styles.gd`), clasificadas por zona y fuente; 18 enemigos (3 por zona), guardián por mazmorra (6 con cuerpo propio) y 6 jefes finales. Radio e historia por planeta, primera misión guiada, ajustes y mando. Talentos por arma, sucesos inesperados y jefes con puntos débiles. Simulación diaria (`daily.gd`) y La Aguja, torre sin fin tras la historia (`tower.gd`).
- Tripulación con confianza, misión personal y bono (`bond.gd`), decisiones de historia (`Story.ASK`) con ayudas aliadas (`aid.gd`) y tres finales; trajes, estelas y auras ganables (`cosm.gd`).
- 57 materiales (`mats.gd`); `find.gd` sabe dónde se consigue cada cosa.
- Robots de apoyo (`bots.gd` = fichas, costes y niveles; `support_bot.gd` = combate; `bot_term.gd` = Biofábrica).
## Añadir contenido
- Robot: modelo y clips en `tools/objfactory`, ficha en `Bots.B`, golpes en `SupportBot.EV` y retrato `mob_bot_<id>`; se prueba con `tests/bots.gd`.
- Operación: datos en `mission_defs.gd` / `planet_ops.gd`, mapa en `opspecs.py` / `planet_specs.py`, `python3 opgen.py <id>` y `map_check.py` (parecido entre mapas).
- Criatura: modelo y clips en `tools/objfactory/mobs.py`, `python3 tools/enemyfactory/pack.py ID RAW --mirror`, `bins.py ID`, ficha en `mobs.gd` (rol, botín, ataques) y su material en `mats.gd`; `icons.py` saca el retrato de la hoja.
- Arma: diseño en `weapons.py` (`DESIGN` con `render_moves.py` + `pack_moves.py --solo-armas`, o `RECOLOR` con `recolor.py`), ficha en `weapons.gd` receta en `crafting.gd` y estilo en `styles.gd` (`DEF`; `BAL` tras `tests/balance.gd`). Se comprueba con `tests/styles.gd`.
- Objeto de la nave: modelo en `tools/shipfactory/kit_*.py` y una línea en `ship_cat.gd` (si abre algo, en `TERM` o `ShipUse.ACT`). Sala: una línea en `ShipCat.ROOMS`. Comprobar con `tests/ship.gd` y `tests/ship_life.gd`.
- Lugares o decorados de contratos: `planet_kits.py` → `zones/ops/kits.json`.
- Guardián: rol `guard` en `mobs.py`, ficha en `Mobs.GK`, `gk` en `DUNGEONS`, texto en `radio.gd`; se prueba con `tests/guardians.gd`.
- Talento: nodo en `talents.gd` y su efecto en `talent_fx.gd`. Suceso: `surprises.gd`. Combate de jefe: `BossFight.DEF` y su `_a_<jefe>`.
- Regla de la simulación diaria o mejora de la Aguja: una línea en `scripts/hub/rules.gd` (`L`; `PRO`, `CON` o prefijo `b_`). Resonancia de un arma: `Talents.RES` y su caso `alt()` en `talent_fx.gd`.
- Números: `PlanetOps.BIOME` y luego `tests/balance.gd -- ZONA clases escenarios` y `tests/economy.gd`.
- Apariencia: ficha en `Arsenal.LOOKS` o `Cosm.TRAIL/AURA` con su requisito. Decisión: entrada en `Story.ASK`, ayuda en `Aid.DEF`. Material retirado o renombrado: apuntarlo en `Mats.OLD`.
## Pendiente
- Probar en teléfonos reales (tamaño de texto, rendimiento) y ajustar dificultad y economía con partidas reales (los números salen de un simulador).
- Escuchar la música y los sonidos: solo se han medido.
## Probar
Las pruebas que saltan entre zonas necesitan `ECL_QA=1` (todo abierto); `newgame.gd` se pasa sin ella, como un jugador nuevo.
Pruebas sin ventana: `godot --headless --fixed-fps 60 --path . -s tests/<prueba>.gd` (cada archivo explica sus partes). Capturas: `menu_shots.gd`, `enemies_shot.gd`, `zone_shot.gd`.
