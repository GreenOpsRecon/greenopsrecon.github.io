# PROJECT ECLIPSE (Godot 4.3) — estado
## Hecho (Fase 1: base + movimiento)
- Proyecto Godot 4.3 (GL Compatibility, apto PC y Android), escena principal `scenes/main.tscn`.
- Mapa isométrico de la nave (imagen) con fondo espacial incluido, proyección exacta (`Iso`).
- Colisión y alturas (suelo, escaleras, rampas) horneadas en `assets/ship25.bin` (rejilla 0,1 m).
- Oclusión: cada pared se redibuja sobre el personaje cuando está detrás, con huecos de puerta en arco.
- Protagonista de 8 direcciones (idle + 2 pasos), dirección según el movimiento en pantalla.
- Teclado (WASD/flechas, Shift correr, rueda zoom) y joystick táctil flotante (Android).
## No hecho
- Combate, animación híbrida (rig 2D), salas modulares/TileMap, enemigos, UI, exportación Android (requiere SDK).
- Muebles: 63 piezas sueltas con huella rectangular (ajustada a ojo sobre la imagen; las formas redondas usan su caja). Cables, tentáculos y paneles de pared quedan en el fondo sin colisión.
- Huecos en algunos sprites de espalda (recorte automático).
- Pasillos de las puertas laterales son aproximados.
## Probar
`godot --path godot` (4.3). Test sin ventana: `xvfb-run godot --path godot --rendering-driver opengl3 -s tests/shot.gd -- salida.png`.
