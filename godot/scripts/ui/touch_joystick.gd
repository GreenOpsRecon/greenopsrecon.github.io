class_name TouchJoystick
extends Control
## Joystick flotante para Android: aparece donde se toca la mitad izquierda.
var player: Player
var _id := -1; var _o := Vector2.ZERO; var _p := Vector2.ZERO
const R := 90.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _id == -1 and e.position.x < get_viewport_rect().size.x * 0.55:
			_id = e.index; _o = e.position; _p = e.position
		elif not e.pressed and e.index == _id:
			_id = -1; player.joy = Vector2.ZERO
		queue_redraw()
	elif e is InputEventScreenDrag and e.index == _id:
		_p = e.position
		var d := (_p - _o) / R
		player.joy = Vector2(d.x, -d.y).limit_length(1.3)
		queue_redraw()

func _draw() -> void:
	if _id == -1: return
	draw_arc(_o, R, 0, TAU, 40, Color(1, 1, 1, 0.35), 3.0)
	draw_circle(_o + (_p - _o).limit_length(R), 34.0, Color(1, 1, 1, 0.35))
