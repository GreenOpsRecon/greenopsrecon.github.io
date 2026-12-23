class_name Pad
extends Node
## Mando: traduce botones a las teclas del juego (así todo lo que responde al teclado responde al mando) y la palanca izquierda a Player.joy.
## En los menús, la cruceta, la palanca y A funcionan como en cualquier interfaz (acciones ui_* de Godot); aquí solo se cuida de que siempre haya algo seleccionado.
const MAP := {JOY_BUTTON_B: KEY_SPACE, JOY_BUTTON_X: KEY_J, JOY_BUTTON_Y: KEY_K, JOY_BUTTON_LEFT_SHOULDER: KEY_B, JOY_BUTTON_RIGHT_SHOULDER: KEY_R, JOY_BUTTON_LEFT_STICK: KEY_Q,
	JOY_BUTTON_DPAD_UP: KEY_H, JOY_BUTTON_DPAD_LEFT: KEY_T, JOY_BUTTON_DPAD_RIGHT: KEY_Y, JOY_BUTTON_DPAD_DOWN: KEY_U, JOY_BUTTON_BACK: KEY_TAB, JOY_BUTTON_START: KEY_ESCAPE}
const MENU := {JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_START: KEY_ESCAPE, JOY_BUTTON_LEFT_SHOULDER: -KEY_TAB, JOY_BUTTON_RIGHT_SHOULDER: KEY_TAB}
const TRIG := {JOY_AXIS_TRIGGER_LEFT: KEY_X, JOY_AXIS_TRIGGER_RIGHT: KEY_G}
const NAME := {"E": "A", "G": "RT", "R": "RB", "J": "X", "K": "Y", "Espacio": "B", "F": "A", "B": "LB", "X": "LT", "Q": "L3", "Tab": "Vista", "Esc": "Start", "WASD": "la palanca izquierda", "Shift": "la palanca a fondo"}
const HINT := {"ship": "Palanca: mover · A: interactuar · Vista: terminales · Start: ajustes", "zone": "Palanca: mover (a fondo: correr) · X: combo · Y: pesado/carga · B: esquivar · A: saltar/interactuar · LB: bloquear · RB: habilidad · RT: ultimate · LT: cambiar arma · cruceta: consumibles"}
static var on := false      # lo último que se ha usado es un mando
var g: Node; var _down := {}; var _joy := false; var _foc := Vector2(640, 360)

## Nombre de la tecla para los textos según con qué se juegue: k("E") -> "E", "A" o "el botón"; tag("E") -> "[E] ", "[A] " o "" (táctil).
static func k(t: String) -> String: return NAME.get(t, t) if on else ("el botón" if DisplayServer.is_touchscreen_available() else t)
static func tag(t: String) -> String: return "" if not on and DisplayServer.is_touchscreen_available() else "[%s] " % k(t)

func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS
func _key(id: Variant, code: int, press: bool) -> void:
	var e := InputEventKey.new(); e.keycode = absi(code) as Key; e.physical_keycode = e.keycode; e.shift_pressed = code < 0; e.pressed = press; e.set_meta("pad", true)
	if press: _down[id] = code
	else: _down.erase(id)
	Input.parse_input_event(e)
func _up(id: Variant) -> void: if _down.has(id): _key(id, _down[id], false)
func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventMouseButton:
		if e.pressed and not e.has_meta("pad"): on = false
		return
	if e is InputEventJoypadButton:
		on = true
		if not e.pressed: _up(e.button_index); return
		if _menu() != null:
			if MENU.has(e.button_index): _key(e.button_index, MENU[e.button_index], true); get_viewport().set_input_as_handled()
			elif _focus(): get_viewport().set_input_as_handled()
			return
		if e.button_index == JOY_BUTTON_A: _key(e.button_index, KEY_E if _near() else KEY_F, true)
		elif MAP.has(e.button_index): _key(e.button_index, MAP[e.button_index], true)
		get_viewport().set_input_as_handled()
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.5: on = true
		if TRIG.has(e.axis):
			if e.axis_value > 0.5 and not _down.has("t%d" % e.axis) and _menu() == null: _key("t%d" % e.axis, TRIG[e.axis], true)
			elif e.axis_value < 0.3: _up("t%d" % e.axis)
		elif absf(e.axis_value) > 0.5 and _menu() != null and _focus(): get_viewport().set_input_as_handled()
func _menu() -> Control:
	if is_instance_valid(g.res_ui): return g.res_ui
	return g.menu if is_instance_valid(g.menu) else null
func _near() -> bool: return g.prompt.visible or g.int_btn.visible or (g.events and g.events.btn.visible) or (is_instance_valid(g.mission) and g.mission.act_btn.visible)
## Si nada tiene el foco, selecciona el botón más cercano al último sitio donde estaba. Devuelve true si ha tenido que hacerlo.
func _focus() -> bool:
	var o := get_viewport().gui_get_focus_owner(); var m := _menu()
	if o and m.is_ancestor_of(o): return false
	var best: Control = null; var bd := 1.0e9
	for b: Control in m.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.disabled or b.focus_mode == Control.FOCUS_NONE: continue
		var d := b.get_global_rect().get_center().distance_to(_foc)
		if d < bd: bd = d; best = b
	if best: best.grab_focus()
	return best != null
func _process(_dt: float) -> void:
	var o := get_viewport().gui_get_focus_owner()
	if o: _foc = o.get_global_rect().get_center()
	if g.player == null or Input.get_connected_joypads().is_empty(): return
	var d: int = Input.get_connected_joypads()[0]; var v := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), -Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)); var l := v.length()
	if l > 0.22 and _menu() == null: _joy = true; g.player.joy = v / l * minf(1.0, (l - 0.22) / 0.7)
	elif _joy: _joy = false; g.player.joy = Vector2.ZERO
