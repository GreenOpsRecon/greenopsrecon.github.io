# Centro de operaciones de la nave: auditoría y arquitectura (0.57)

## 1. Qué había (0.56) y qué se ha hecho
| Sistema | Estado en 0.56 | En 0.57 |
|---|---|---|
| Despliegue / operaciones | Lista funcional (`deploy_menu`, `ops_menu`) | Sustituido por **Navegación**; `OpsMenu` sigue en los terminales de las zonas y comparte mapa con `op_map.gd` |
| Armería | Selector de arma sin ranuras | **Arsenal** con 12 ranuras, comparación y 3 configuraciones |
| Forja | Fabricación instantánea | **Fundición** con planos, componentes, requisitos y cola en tiempo real |
| Mods | 30 mods, 8 huecos, rangos | Se conserva y se amplía: elementales, desmontaje, configuraciones, catalizador |
| Inventario, códice, mercado, facciones, investigación, retos | No existían | Nuevos |
| Perfil (`profile.gd`) | JSON v1 | v2 con migración, copia `.bak` y copia `.v1` del original |
| Misiones, mazmorras, combate, zonas | Funcionales | Intactos; reciben estadísticas, eventos, reputación y contadores |

Nada de lo que funcionaba se ha eliminado sin sustituto: los cuatro menús retirados están cubiertos por los terminales nuevos.

## 2. Arquitectura
Datos y reglas en `scripts/hub/` (sin interfaz, clases estáticas sobre `Profile.d`); pantallas en `scripts/ui/hub/` (heredan de `Term`).

| Terminal | Pantalla | Datos |
|---|---|---|
| Navegación | `nav_term.gd` | `mission_defs.gd`, `loot.gd`, `events.gd` |
| Arsenal | `ars_term.gd` | `arsenal.gd` (cálculo único de estadísticas), `hero_look.gd` |
| Fundición | `fun_term.gd` | `crafting.gd` (recetas), `foundry.gd` (cola) |
| Investigación | `lab_term.gd` | `research.gd` |
| Modificaciones | `mod_term.gd` | `mods.gd`, `elements.gd` |
| Inventario | `inv_term.gd` | `items.gd` (catálogo único y procedencias) |
| Mercado | `mer_term.gd` | `market.gd` |
| Facciones | `fac_term.gd` | `factions.gd` |
| Desafíos | `ret_term.gd` | `challenges.gd` |
| Códice | `cod_term.gd` | `codex.gd` |

`track.gd` es el registro central: el juego suma contadores (bajas por familia, élites, operaciones, fabricaciones…) y de ahí leen retos, contratos, logros y códice.

**Ciclo**: Navegación → misión → `Mission.finish` (botín, premio raro de `Loot`, reputación, contadores) → Inventario → Investigación / Fundición → Arsenal y Mods → `Arsenal.compute` → `game.apply_gear` → combate.

## 3. Dónde se ajusta cada cosa
- Probabilidades y protección contra la mala suerte: `Loot.RARE`, `Loot.chance`, `Loot.pity`.
- Tiempos y costes de fabricación: `Crafting.RECIPES`; ranuras de cola: `Foundry.slots`.
- Eventos (cambian cada 6 h UTC, sin servidor): `Events.L`.
- Debilidades elementales: `El` en `elements.gd`.
- Rangos y comerciantes de facción: `Factions`.

## 4. Decisiones
- No hay compras con dinero real; todas las monedas se ganan jugando.
- Modo pruebas (botón PRUEBA de la cabecera): todo desbloqueado de forma virtual, sin escribirlo en el perfil. Al apagarlo se juega con la progresión real.
- Los relojes usan la hora del dispositivo: adelantar el reloj adelanta la fundición (partida local, sin servidor).
- Único recurso externo añadido: tipografía Chakra Petch (licencia OFL, `assets/fonts/ChakraPetch-OFL.txt`).

## 5. Pruebas
`godot --headless --fixed-fps 60 -s tests/hub.gd -- datos|ui|juego` (partes independientes) · `tests/crafting.gd` · `tests/missions.gd -- z1|z2|dun|rnd` · `tests/moves.gd -- sword,…` · `tests/knock.gd` · `tests/menu_shots.gd` (capturas).
