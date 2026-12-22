# Arquitectura
- `scripts/core`: `Iso` (proyección mundo↔píxel, 8 vistas), `ShipGrid` (colisión/altura), `game.gd` (arranque, cámara).
- `scripts/world`: `ShipMap` (fondo + paredes oclusoras).
- `scripts/characters`: `Player`.
- `scripts/ui`: `TouchJoystick`.
- `assets/`: `ship.jpg`, `ship25.{bin,json}` (generados por `../nave/tools/bake.py`), `hero/<DIR>_<idle|walk1|walk2>.png`.
Mundo en metros (X,Z,altura); pantalla = `Iso.to_px`. Datos fuera de la lógica (JSON/BIN).
- `scripts/hub` (datos y reglas) + `scripts/ui/hub` (terminales): centro de operaciones de la nave, ver `NAVE_AUDITORIA.md`.
