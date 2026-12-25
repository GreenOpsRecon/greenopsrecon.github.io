class_name SettingsMenu
extends Control
## Pausa y ajustes: sonido, sacudida, tamaño de letra y de botones táctiles, calidad, controles y copia de la partida (código para guardarla o llevarla a otro dispositivo). Los valores viven en Opt.
signal closed
var g: Node; var _v: VBoxContainer; var _sure := false; var _pk := {}; var _pg := ""; var _msg := ""; var _te: TextEdit   # copia leída a la espera de confirmar, aviso y cuadro de texto (escritorio)
const ROWS := [["mus", "Música", [[0.0, "NO"], [0.25, "25"], [0.5, "50"], [0.7, "75"], [1.0, "100"]]], ["sfx", "Efectos", [[0.0, "NO"], [0.25, "25"], [0.5, "50"], [0.8, "75"], [1.0, "100"]]],
	["shake", "Sacudida de cámara", [[0.0, "NO"], [0.5, "SUAVE"], [1.0, "NORMAL"]]], ["text", "Tamaño del texto", [[1.0, "NORMAL"], [1.15, "GRANDE"], [1.3, "MUY GRANDE"]]],
	["touch", "Botones táctiles", [[0.85, "PEQUEÑOS"], [1.0, "NORMAL"], [1.15, "GRANDES"], [1.3, "ENORMES"]]], ["gfx", "Calidad gráfica", [[0, "BAJA"], [1, "MEDIA"], [2, "ALTA"]]], ["luz", "Iluminación dinámica", [[0, "NO"], [1, "SUAVE"], [2, "COMPLETA"]]]]
const KEYS := [["Mover", "WASD / flechas", "Palanca izquierda"], ["Correr", "Shift", "Palanca a fondo"], ["Combo", "J / clic", "X"], ["Pesado y carga", "K (mantener)", "Y (mantener)"], ["Esquivar", "Espacio", "B"], ["Bloquear y parar", "B / clic derecho", "LB"], ["Saltar", "F", "A"],
	["Interactuar", "E", "A"], ["Habilidad", "R", "RB"], ["Ultimate", "G", "RT"], ["Cambiar arma", "X, 1-2-3", "LT"], ["Guardar arma", "Q", "L3"], ["Consumibles", "H T Y U", "Cruceta"], ["Robots: actitud", "N", "Vista"], ["Robots: habilidad", "V", "R3"], ["Terminales (nave)", "Tab", "Vista"], ["Ver esta ayuda", "C", "Start · Teclas"], ["Pausa", "Esc", "Start"]]

## Botón de engranaje de la esquina.
static func gear(fn: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(44, 44); b.focus_mode = Control.FOCUS_NONE; b.tooltip_text = "Pausa y ajustes [Esc]"; UiKit.style(b); b.pressed.connect(fn)
	b.draw.connect(func():
		var c := b.size / 2.0; var p := PackedVector2Array()
		for i in 32: p.append(c + Vector2.from_angle(TAU * (i + 0.5) / 32.0) * (13.0 if i % 4 < 2 else 9.5))
		b.draw_colored_polygon(p, Color(0.8, 1, 1)); b.draw_circle(c, 4.5, Color(0.03, 0.14, 0.18))
		if Cloud.on() and Cloud.info["st"] in ["ok", "err", "full"]: b.draw_circle(b.size - Vector2(8, 8), 4.0, Cloud.status()[1]))   # punto de la nube
	return b
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS; _build("aj")
func _build(page: String) -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	_v = UiKit.window(self, {"aj": "PAUSA", "ct": "CONTROLES" if DisplayServer.is_touchscreen_available() else "TECLAS Y HABILIDADES", "pa": "TU PARTIDA", "mp": "MODO PRUEBA", "nu": "GUARDADO EN LA NUBE", "cf": "¿CON QUÉ PARTIDA SIGUES?"}[page], Rect2(250, 40, 780, 0) if page != "ct" or DisplayServer.is_touchscreen_available() else Rect2(40, 20, 1190, 0))
	if page == "mp" or (page == "pa" and Profile.SB): _demo_page(); return
	if page == "pa": _save_page(); return
	if page == "nu": _cloud_page(); return
	if page == "cf": _cloud_ask(); return
	_pg = page
	if page == "ct" and not DisplayServer.is_touchscreen_available():
		KeyHelp.build(_v, g); var bs := HBoxContainer.new(); bs.add_theme_constant_override("separation", 8); _v.add_child(bs)
		_wide(bs, "AJUSTES", _build.bind("aj")); _wide(bs, "CONTINUAR [%s]" % ("Start" if Pad.on else "C"), close, Color(0.45, 1, 0.7)); if Pad.on: bs.get_child(1).grab_focus.call_deferred()
		return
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
	for q in [["CONTROLES" if DisplayServer.is_touchscreen_available() else "TECLAS [C]", _build.bind("ct")], ["RESTABLECER", func(): Opt.reset(); _build("aj")], ["GUARDAR COPIA", func(): _msg = ""; _sure = false; _build("pa")]] + ([["VOLVER A LA NAVE", func(): close(); g.load_ship()]] if g.mode == "zone" else [["MODO PRUEBA", _build.bind("mp")]]): _btn(f, q[0], Vector2(0, 48), q[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Cloud.on(): Cloud.poll(); var cs := Cloud.status(); _wide(_v, "☁ NUBE · " + cs[0], func(): _msg = ""; _pk = {}; _build("cf" if not Cloud.ask.is_empty() else "nu"), cs[1])
	var c := _btn(_v, "CONTINUAR", Vector2(0, 54), close, Color(0.45, 1, 0.7)); if Pad.on: c.grab_focus.call_deferred()
## Dos toques: el primero avisa, el segundo borra el progreso y vuelve a despertar en la cápsula.
func _fresh() -> void:
	if not _sure: _sure = true; _msg = "Se borrará todo tu progreso. Si dudas, saca antes un código."; _build("pa"); return
	close(); g.new_game()
## Partida de prueba: todo desbloqueado y guardada aparte de la normal.
func _demo_page() -> void:
	UiKit.label(_v, "Todas las zonas, misiones, dificultades, armas, trajes y modificaciones abiertas, con materiales de sobra. Se guarda aparte: tu partida normal no cambia.", 16)
	UiKit.label(_v, "Ahora estás en la PARTIDA DE PRUEBA." if Profile.SB else "Ahora estás en TU PARTIDA.", 17, Color(1, 0.85, 0.4) if Profile.SB else UiKit.CY)
	if g.mode != "ship": UiKit.label(_v, "Para cambiar de partida, vuelve antes a la nave.", 15, Color(0.7, 0.85, 0.9))
	else:
		_wide(_v, "VOLVER A MI PARTIDA" if Profile.SB else "PROBAR CON TODO DESBLOQUEADO", func(): var on := not Profile.SB; close(); g.set_demo(on), Color(0.45, 1, 0.7))
		if Profile.SB: _wide(_v, "REINICIAR LA PARTIDA DE PRUEBA", func(): close(); g.new_game())
	_wide(_v, "VOLVER", _build.bind("aj"))
## Copia de la partida: sacar el código, recuperar una (con resumen antes de cambiar nada), volver a la anterior o empezar de cero.
func _save_page() -> void:
	var ship: bool = g.mode == "ship"; var web := OS.has_feature("web"); var me := Profile.summary(Profile.d); me["at"] = 0
	UiKit.label(_v, "La partida se guarda sola en este navegador%s. Con un código puedes tener además una copia aparte." % (" y en la nube" if Cloud.on() and Cloud.info["st"] == "ok" else ""), 16)
	UiKit.label(_v, "Partida actual: " + Profile.sum_txt(me), 17, UiKit.CY)
	if _pick("Partida del código: ", "pa"): return
	if not web: _te = TextEdit.new(); _te.custom_minimum_size = Vector2(0, 120); _te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY; _te.placeholder_text = "Aquí sale tu código, o pega uno para recuperarlo"; _v.add_child(_te)
	var f := HBoxContainer.new(); f.add_theme_constant_override("separation", 8); _v.add_child(f)
	_wide(f, "SACAR CÓDIGO", _out, Color(0.45, 1, 0.7)); if ship: _wide(f, "RECUPERAR CON CÓDIGO", _ask)
	if _msg != "": UiKit.label(_v, _msg, 16, Color(1, 0.8, 0.45))
	if ship:
		_v.add_child(HSeparator.new()); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); _v.add_child(h); var old := Profile.prev()
		if Profile.d["tut"]: _wide(h, "REPETIR TUTORIAL", func(): close(); Profile.d["tut"] = false; g.start_mission("c1", 0))
		if not old.is_empty(): _wide(h, "PARTIDA ANTERIOR", func(): _pk = {"d": old}.merged(Profile.summary(old)); _build("pa"))
		_wide(h, "¿BORRAR TODO?" if _sure else "PARTIDA NUEVA", _fresh, Color(1, 0.55, 0.45))
	else: UiKit.label(_v, "Para recuperar otra partida o empezar de cero, vuelve antes a la nave.", 14, Color(0.7, 0.85, 0.9))
	_wide(_v, "VOLVER", _build.bind("aj"))
## Partida leída (de un código o de la nube) a la espera de confirmar.
func _pick(t: String, page: String) -> bool:
	if _pk.is_empty(): return false
	UiKit.label(_v, t + Profile.sum_txt(_pk), 17, Color(1, 0.85, 0.4)); UiKit.label(_v, "Sustituirá a la actual, que quedará guardada como PARTIDA ANTERIOR.", 15, Color(0.7, 0.85, 0.9))
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); _v.add_child(r)
	_wide(r, "USAR ESTA PARTIDA", func(): var j: Dictionary = _pk["d"]; close(); g.use_save(j), Color(1, 0.85, 0.4)); _wide(r, "CANCELAR", func(): _pk = {}; _msg = ""; _build(page)); return true
## Estado de la nube y copia anterior.
func _cloud_page() -> void:
	Cloud.poll(); var me := Profile.summary(Profile.d); me["at"] = 0; var cs := Cloud.status(); var st: String = Cloud.info["st"]
	UiKit.label(_v, "Tu partida se guarda sola en tu cuenta de Claude. Abre el juego en otro móvil u ordenador con la misma cuenta y seguirás donde lo dejaste.", 16)
	UiKit.label(_v, "Partida actual: " + Profile.sum_txt(me), 17, UiKit.CY)
	if _pick("Copia anterior de la nube: ", "nu"): return
	UiKit.label(_v, "☁ " + cs[0], 18, cs[1])
	if st in ["ro", "off"]: UiKit.label(_v, "Mientras tanto se guarda en este navegador. Para llevarla a otro dispositivo usa GUARDAR COPIA.", 15, Color(0.7, 0.85, 0.9))
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); _v.add_child(r)
	if st in ["ok", "err"]: _wide(r, "GUARDAR AHORA", func(): Cloud.send(true); _build("nu"); get_tree().create_timer(2.5, true).timeout.connect(func(): if is_instance_valid(self) and _v.has_meta("nu"): _build("nu")), Color(0.45, 1, 0.7))
	var old := Cloud.prev(); if not old.is_empty() and g.mode == "ship": _wide(r, "VER COPIA ANTERIOR", func(): _pk = old; _build("nu"))
	_v.set_meta("nu", true); _wide(_v, "VOLVER", func(): _pk = {}; _build("aj"))
## Han cambiado las dos partidas (se ha jugado en dos sitios sin conexión entre medias): elige el jugador.
func _cloud_ask() -> void:
	var q := Cloud.ask; if q.is_empty(): _build("aj"); return
	var me := Profile.summary(Profile.d); me["at"] = 0
	UiKit.label(_v, "Has avanzado en otro dispositivo desde la última vez que jugaste aquí." if q["new"] else "Has jugado en dos dispositivos y las partidas son distintas. La que no elijas no se borra: podrás recuperarla en Ajustes.", 16)
	for w in [["EN ESTE DISPOSITIVO", Profile.sum_txt(me), UiKit.CY], ["EN LA NUBE · %s · %s" % [String(q["dev"]).to_upper(), Cloud.ago(q["at"] * 1000.0)], Profile.sum_txt(q.merged({"at": 0}, true)), Color(1, 0.85, 0.4)]]:
		UiKit.label(_v, w[0], 15, Color(0.7, 0.85, 0.9)); UiKit.label(_v, w[1], 19, w[2])
	if g.mode == "ship": var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); _v.add_child(r); _wide(r, "SEGUIR CON LA DE LA NUBE", func(): close(); Cloud.theirs(g), Color(1, 0.85, 0.4)); _wide(r, "SEGUIR CON LA DE AQUÍ", func(): close(); Cloud.mine()); r.get_child(0).grab_focus.call_deferred()
	else: UiKit.label(_v, "Vuelve a la nave para elegir.", 15)
	_wide(_v, "DECIDIR DESPUÉS", close); q["later"] = true
func _wide(p: Node, t: String, fn: Callable, c := UiKit.CY) -> void: _btn(p, t, Vector2(0, 50), fn, c).size_flags_horizontal = Control.SIZE_EXPAND_FILL
func _out() -> void:
	var s := Profile.summary(Profile.d); s["at"] = 0; var c := Profile.code()
	if OS.has_feature("web"): JavaScriptBridge.get_interface("eclSave").show(c, Profile.sum_txt(s)); return
	DisplayServer.clipboard_set(c); _msg = "Código copiado."; _build("pa"); _te.text = c
func _ask() -> void:
	if OS.has_feature("web"): JavaScriptBridge.get_interface("eclSave").ask()
	else: _read(_te.text if _te.text.strip_edges() != "" else DisplayServer.clipboard_get())
func _read(t: String) -> void: var q := Profile.peek(t); _msg = q.get("err", ""); _pk = {} if q.has("err") else q; _build("pa")
func _process(_dt: float) -> void:   # respuesta del cuadro de texto del navegador
	if OS.has_feature("web") and Engine.get_process_frames() % 10 == 0: var t: Variant = JavaScriptBridge.get_interface("eclSave").take(); if t is String and t != "": _read(t)
func _btn(p: Node, t: String, sz: Vector2, fn: Callable, c := UiKit.CY) -> Button:
	var b := UiKit.button(p, t, sz, func(): Sfx.play(self, "ui", -10.0); fn.call(), c); b.add_theme_stylebox_override("focus", UiKit.chamfer(Color(1, 1, 1, 0.12), Color.WHITE, 2)); return b
func _again(k: String, o: String) -> void:   # tras redibujar, el foco vuelve a la opción pulsada
	for b in find_children("*", "Button", true, false): if b.get_meta("o", "") == k + o: b.grab_focus(); return
func close() -> void: closed.emit(); queue_free()
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ESCAPE or (e.keycode == KEY_C and _pg == "ct" and not e.echo)): get_viewport().set_input_as_handled(); close()
