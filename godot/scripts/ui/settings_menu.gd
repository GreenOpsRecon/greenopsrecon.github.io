class_name SettingsMenu
extends Control
## Pausa y ajustes: sonido, sacudida, tamaño de letra y de botones táctiles, calidad y controles. Los valores viven en Opt.
signal closed
var g: Node; var _v: VBoxContainer; var _sure := false
const ROWS := [["mus", "Música", [[0.0, "NO"], [0.25, "25"], [0.5, "50"], [0.7, "75"], [1.0, "100"]]], ["sfx", "Efectos", [[0.0, "NO"], [0.25, "25"], [0.5, "50"], [0.8, "75"], [1.0, "100"]]],
	["shake", "Sacudida de cámara", [[0.0, "NO"], [0.5, "SUAVE"], [1.0, "NORMAL"]]], ["text", "Tamaño del texto", [[1.0, "NORMAL"], [1.15, "GRANDE"], [1.3, "MUY GRANDE"]]],
	["touch", "Botones táctiles", [[0.85, "PEQUEÑOS"], [1.0, "NORMAL"], [1.15, "GRANDES"], [1.3, "ENORMES"]]], ["gfx", "Calidad gráfica", [[0, "BAJA"], [1, "MEDIA"], [2, "ALTA"]]], ["luz", "Iluminación dinámica", [[0, "NO"], [1, "SUAVE"], [2, "COMPLETA"]]]]
const KEYS := [["Mover", "WASD / flechas", "Palanca izquierda"], ["Correr", "Shift", "Palanca a fondo"], ["Combo", "J / clic", "X"], ["Pesado y carga", "K (mantener)", "Y (mantener)"], ["Esquivar", "Espacio", "B"], ["Bloquear y parar", "B / clic derecho", "LB"], ["Saltar", "F", "A"],
	["Interactuar", "E", "A"], ["Habilidad", "R", "RB"], ["Ultimate", "G", "RT"], ["Cambiar arma", "X, 1-2-3", "LT"], ["Guardar arma", "Q", "L3"], ["Consumibles", "H T Y U", "Cruceta"], ["Terminales (nave)", "Tab", "Vista"], ["Pausa", "Esc", "Start"]]

## Botón de engranaje de la esquina.
static func gear(fn: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(44, 44); b.focus_mode = Control.FOCUS_NONE; b.tooltip_text = "Pausa y ajustes [Esc]"; UiKit.style(b); b.pressed.connect(fn)
	b.draw.connect(func():
		var c := b.size / 2.0; var p := PackedVector2Array()
		for i in 32: p.append(c + Vector2.from_angle(TAU * (i + 0.5) / 32.0) * (13.0 if i % 4 < 2 else 9.5))
		b.draw_colored_polygon(p, Color(0.8, 1, 1)); b.draw_circle(c, 4.5, Color(0.03, 0.14, 0.18)))
	return b
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; _build("aj")
func _build(page: String) -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	_v = UiKit.window(self, "PAUSA" if page == "aj" else "CONTROLES", Rect2(250, 40, 780, 0))
	if page == "ct":
		var gr := GridContainer.new(); gr.columns = 3; gr.add_theme_constant_override("h_separation", 34); gr.add_theme_constant_override("v_separation", 3); _v.add_child(gr)
		for k in [["", "TECLADO Y RATÓN", "MANDO"]] + KEYS:
			for i in 3: var l := UiKit.label(gr, k[i], 15, UiKit.CY if k[0] == "" else (Color.WHITE if i else Color(0.7, 0.85, 0.9))); l.autowrap_mode = TextServer.AUTOWRAP_OFF
		UiKit.label(_v, "En táctil: arrastra en la mitad izquierda para moverte (a fondo, corres) y usa los botones de la derecha.", 14, Color(0.7, 0.85, 0.9)); _btn(_v, "VOLVER", Vector2(0, 48), _build.bind("aj")).grab_focus.call_deferred(); return
	for r in ROWS:
		if r[0] == "touch" and not DisplayServer.is_touchscreen_available(): continue
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); _v.add_child(h)
		var l := UiKit.label(h, r[1], 17); l.custom_minimum_size.x = 210; l.autowrap_mode = TextServer.AUTOWRAP_OFF
		for o in r[2]:
			var on := absf(float(Opt.v(r[0])) - float(o[0])) < 0.01
			var b := _btn(h, o[1], Vector2(0, 46), func(): Opt.put(r[0], o[0]); _build("aj"); _again(r[0], o[1]), UiKit.CY if not on else Color(1, 0.85, 0.4)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.set_meta("o", r[0] + str(o[1]))
			if on: b.add_theme_stylebox_override("normal", UiKit.chamfer(Color(0.5, 0.4, 0.12, 0.95), Color(1, 0.85, 0.4), 2)); b.add_theme_color_override("font_color", Color.WHITE)
	_v.add_child(HSeparator.new()); var f := HBoxContainer.new(); f.add_theme_constant_override("separation", 8); _v.add_child(f)
	for q in [["CONTROLES", _build.bind("ct")], ["RESTABLECER", func(): Opt.reset(); _build("aj")]] + ([["REPETIR TUTORIAL", func(): close(); Profile.d["tut"] = false; g.start_mission("c1", 0)]] if g.mode == "ship" and Profile.d["tut"] else []) + ([["¿BORRAR TODO?" if _sure else "PARTIDA NUEVA", _fresh]] if g.mode == "ship" else []) + ([["VOLVER A LA NAVE", func(): close(); g.load_ship()]] if g.mode == "zone" else []): _btn(f, q[0], Vector2(0, 48), q[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := _btn(_v, "CONTINUAR", Vector2(0, 54), close, Color(0.45, 1, 0.7)); if Pad.on: c.grab_focus.call_deferred()
## Dos toques: el primero avisa, el segundo borra el progreso y vuelve a despertar en la cápsula.
func _fresh() -> void:
	if not _sure: _sure = true; _build("aj"); return
	close(); g.new_game()
func _btn(p: Node, t: String, sz: Vector2, fn: Callable, c := UiKit.CY) -> Button:
	var b := UiKit.button(p, t, sz, func(): Sfx.play(self, "ui", -10.0); fn.call(), c); b.add_theme_stylebox_override("focus", UiKit.chamfer(Color(1, 1, 1, 0.12), Color.WHITE, 2)); return b
func _again(k: String, o: String) -> void:   # tras redibujar, el foco vuelve a la opción pulsada
	for b in find_children("*", "Button", true, false): if b.get_meta("o", "") == k + o: b.grab_focus(); return
func close() -> void: closed.emit(); queue_free()
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); close()
