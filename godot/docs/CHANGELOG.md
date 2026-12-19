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
