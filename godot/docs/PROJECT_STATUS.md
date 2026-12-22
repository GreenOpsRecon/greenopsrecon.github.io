# PROJECT ECLIPSE (Godot 4.3) — estado (0.58)
Action RPG isométrico en pixel art. Escena principal `scenes/main.tscn`; historial en `CHANGELOG.md`, nave en `NAVE_AUDITORIA.md`.
## Contenido
- **Nave** con diez terminales (`scripts/hub`, `scripts/ui/hub`) y seis mundos: Plaza del Eclipse, Bosque de las Ruinas, Sahir, Nivara, Pyraxis y Aetheris.
- 79 mapas hechos con `tools/zonefactory/opgen.py`: 6 zonas abiertas, 63 operaciones (una por mapa) y 10 mazmorras. Los contratos generan el suyo (`scripts/world/map_gen.gd`).
- 6 clases de arma con variantes, 3 tipos de enemigo con rasgo por planeta y 6 jefes finales.
## Añadir contenido
- Operación: datos en `mission_defs.gd` / `planet_ops.gd`, mapa en `opspecs.py` / `planet_specs.py`, `python3 opgen.py <id>` y `map_check.py` (parecido entre mapas).
- Lugares o decorados de contratos: `planet_kits.py` → `zones/ops/kits.json`.
## Pendiente
- Probar en teléfonos reales (tamaño de texto, rendimiento) y ajustar la economía con partidas reales.
## Probar
Pruebas sin ventana: `godot --headless --fixed-fps 60 --path . -s tests/<prueba>.gd` (cada archivo explica sus partes). Capturas: `menu_shots.gd`, `enemies_shot.gd`, `zone_shot.gd`.
