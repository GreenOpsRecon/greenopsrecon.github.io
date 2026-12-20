class_name DirectionController
extends RefCounted
## Direccion de mirada del protagonista: 8 direcciones de sprite (`dir`), vector de mirada en el mundo (`face`),
## bloqueo durante ataques (`lock`) y aplastamiento al cambiar de direccion o aterrizar (`squash`).
var dir := 0
var face := Vector2(0, 1)
var lock := false
var squash := 0.0

## Orienta hacia el movimiento m (mundo) salvo que la mirada este bloqueada.
func steer(m: Vector2) -> void:
	if lock: return
	var nd := Iso.dir8(m.x, m.y)
	if nd != dir: squash = 0.5
	dir = nd; face = m
