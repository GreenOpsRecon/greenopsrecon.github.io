# Nave modular (0.66): diseño
Copia de seguridad de la nave anterior: commit 6ce5099.

## Auditoría
- Antes: `assets/ship/{floor,atlas}.png` = render único de 9 salas fijas en 3 niveles; colisión horneada (`ship25.bin`) y muebles en `pieces.json`. No editable.
- Se reutiliza: terminales (`Term`), `ShipLight`, fondo espacial, forja animada (`assets/anim`), `StationMarker`, `HoloTable`, `Guide`, `Profile`, modelos 3D de jefes y trofeos (`tools/objfactory`).
- Se sustituye: el mapa. Ahora se compone en tiempo real desde `Profile.d["ship"]`.

## Rejilla
- Proyección propia de la nave: S=50.9117, T=0.5 → 1 m = (36,18) px; píxel de arte = 2 px. Un nivel.
- Losa = 2 m; casco de 24×24 losas. Muebles a pasos de 0,5 m, 4 giros.
- Sala = rectángulo de losas con tipo, estilo de suelo/muro y luz. Sus objetos guardan la posición relativa a la sala (al mover la sala van con ella).
- Dos salas contiguas comparten muro y se abre una puerta automática en el centro; se puede cambiar de sitio, quitar o añadir.
- Validación por inundación desde la sala de operaciones: toda sala y toda estación deben ser alcanzables.

## Capas
| Archivo | Papel |
|---|---|
| `scripts/ship/ship_cat.gd` | Catálogo (datos): salas, objetos, estilos, costes, requisitos |
| `scripts/ship/ship.gd` | Estado y reglas, sin interfaz: colocar, mover, girar, quitar, comprar, validar, niveles, bonos, trofeos, distribuciones |
| `scripts/world/ship_deck.gd` | Dibuja la nave desde el estado (muros que se recortan, puertas, animaciones, colisión) |
| `scripts/ship/ship_edit.gd` | Editor (ratón, teclado, táctil, mando) |
| `scripts/ship/ship_life.gd` | Tripulación, robots y partículas de ambiente |
| `scripts/ship/ship_use.gd`, `ship_train.gd`, `ship_dummy.gd` | Lo que hace cada objeto y el entrenamiento |
| `scripts/ui/hub/{col,exp,anc,rea}_term.gd` | Colección, expediciones, artefacto y reactor |
| `scripts/ship/ship_demo.gd` | Nave de muestra (ranura 1 del modo prueba) |
| `tools/shipfactory/kit_*.py` | Arte: modelos → `assets/ship/kit.png` |

## Guardado `Profile.d["ship"]`
`lay` {rooms, obj, door, off} · `own` {objeto: total en propiedad} · `rown` {sala: total} · `slots` (3 distribuciones) · `tro` {jefe: fecha} · `rel` {reliquia: fecha} · `bp` planos de nave.
Lo guardado en el almacén = propiedad − colocado: por construcción no se puede duplicar nada.
