extends Node2D
## Escena de inspección en el editor: construye la zona con el mismo código que el juego (Forest.build) y una cámara libre (flechas/WASD).
func _ready() -> void:
	var d := Forest.build(Zone.ZONES[4]); var m: Node2D = d["map"]; add_child(m)
	var cam := Camera2D.new(); cam.position = Iso.to_px(d["spawn_w"].x, d["spawn_w"].y, 0.0); cam.zoom = Vector2(0.9, 0.9); add_child(cam); cam.make_current()
func _process(dt: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down"); $Camera2D.position += v * 700.0 * dt
