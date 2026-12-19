# Nave 2.5D (proyecto independiente)
Mapa isométrico de la nave sobre fondo espacial, cámara ortográfica, colisión horneada y personaje simple. Sin relación con Eclipse ni con GREEN OPS.
- Probar: `cd nave && python3 -m http.server 8766` → http://localhost:8766/index.html
- Código: `ship.js`. Datos: `assets/` (`ship.jpg` mapa, `ship25.bin` colisión/altura, `ship25.json` paredes y puertas).
- Regenerar colisión: `cd nave/tools && python3 bake.py` (opencv-python-headless, numpy); `python3 dbg.py salida.jpg` la superpone al mapa.
