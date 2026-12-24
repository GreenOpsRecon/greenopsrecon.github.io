class_name Term
extends Control
## Base de los terminales de la nave: fondo holográfico, barra lateral con los 6 terminales (Arsenal incluye Talentos; Taller = Fundición, Modificaciones e Investigación; Mercado incluye Facciones y Desafíos el Códice), cabecera (nivel, créditos, polvo), pie con ayudas y piezas de
## interfaz comunes (paneles, botones, fichas de objeto, barras, pestañas). Cada terminal hereda y rellena `body` en _build(); refresh() lo redibuja tras una acción.
signal closed
signal go(id: String, arg: Variant)
const ORDER := ["nav", "ars", "fun", "inv", "mer", "ret"]
const PAIR := {"nav": ["nav", "exp", "tri"], "ars": ["ars", "tal"], "fun": ["fun", "mod", "lab", "bot"], "mer": ["mer", "fac"], "ret": ["ret", "cod", "col"]}   # terminales con varias páginas
const TAB := {"fun": "FUNDIR", "mod": "MODS", "lab": "INVESTIGAR", "bot": "ROBOTS"}   # rótulo corto de la página
const OPEN := {"tri": 1, "col": 1, "exp": 9, "fun": 1, "inv": 1, "mod": 2, "lab": 3, "mer": 4, "ret": 5}   # operaciones completadas que hacen falta para abrir cada uno
static func main(i: String) -> String: return {"fac": "mer", "exp": "nav", "tri": "nav", "col": "ret", "anc": "fun", "rea": "fun", "cod": "ret", "tal": "ars", "mod": "fun", "lab": "fun", "bot": "fun"}.get(i, i)
static func ops_done() -> int: return Profile.d["ops"].values().filter(func(o): return bool(o.get("done", false))).size()
## Operaciones que faltan para abrir un terminal (0 = abierto).
static func locked(i: String) -> int:
	if i == "bot": return 0 if Bots.open() else 1
	return 0 if Profile.test() else maxi(0, int(OPEN.get(i, OPEN.get(main(i), 0))) - ops_done())
static func lock_txt(i: String) -> String:
	if i == "bot": return "La Biofábrica llega a tu nave cuando conquistes tu primera luna"
	var n := locked(i); return "%s se abre cuando completes %d operaci%s más" % [NAME[i if OPEN.has(i) else main(i)], n, "ón" if n == 1 else "ones"]
const NAME := {"nav": "Navegación", "ars": "Arsenal", "tal": "Talentos", "fun": "Fundición", "lab": "Investigación", "mod": "Modificaciones", "inv": "Inventario", "mer": "Mercado", "fac": "Facciones", "ret": "Desafíos", "cod": "Códice", "col": "Colección", "exp": "Expediciones", "tri": "Tripulación", "bot": "Biofábrica", "anc": "Artefacto ancestral", "rea": "Reactor"}
const SHORT := {"nav": "NAVE", "ars": "ARSENAL", "tal": "TALENTOS", "fun": "TALLER", "lab": "INVEST.", "mod": "MODS", "inv": "ALMACÉN", "mer": "MERCADO", "fac": "FACCIÓN", "ret": "RETOS", "cod": "CÓDICE", "col": "COLECCIÓN", "exp": "DRONES", "tri": "EQUIPO", "bot": "ROBOTS", "anc": "ANCESTRAL", "rea": "REACTOR"}
const SUB := {"tri": "Confianza, regalos y misiones personales", "bot": "Robots de apoyo que luchan a tu lado", "nav": "Mapa galáctico y operaciones", "ars": "Armas, trajes y configuraciones", "tal": "Cómo peleas con cada arma", "fun": "Planos, componentes y fabricación", "lab": "Proyectos y mejoras permanentes", "mod": "Mejora armas y traje", "inv": "Todo lo que has reunido", "mer": "Ofertas diarias y catálogo", "fac": "Reputación, encargos y comerciantes", "ret": "Diarios, semanales y logros", "cod": "Archivo de lo descubierto", "col": "Todo lo que has ganado para la nave", "exp": "Drones que recogen materiales por ti", "anc": "Tecnologías que nadie recuerda haber inventado", "rea": "El corazón de la nave"}
const COL := {"tri": Color(1, 0.66, 0.56), "bot": Color(0.42, 1, 0.78), "nav": Color(0.35, 0.9, 1), "ars": Color(0.45, 0.75, 1), "tal": Color(0.8, 0.7, 1), "fun": Color(1, 0.62, 0.25), "lab": Color(0.45, 1, 0.75), "mod": Color(0.8, 0.58, 1), "inv": Color(0.6, 0.85, 0.95), "mer": Color(1, 0.85, 0.35), "fac": Color(1, 0.55, 0.45), "ret": Color(0.65, 1, 0.45), "cod": Color(0.95, 0.6, 0.9), "col": Color(1, 0.8, 0.4), "exp": Color(0.5, 0.9, 0.85), "anc": Color(0.72, 0.6, 1), "rea": Color(1, 0.72, 0.35)}
const TXT := Color(0.82, 0.93, 0.97); const DIM := Color(0.52, 0.66, 0.73); const GOOD := Color(0.45, 1, 0.65); const BAD := Color(1, 0.45, 0.42); const GOLD := Color(1, 0.85, 0.42)
const BG := "shader_type canvas_item; uniform vec3 c; uniform float t; uniform vec2 sz; float hx(vec2 p){ p = abs(p); return max(p.x * .5 + p.y * .866, p.x); } void fragment(){ vec2 q = UV * sz; vec2 r = vec2(1., 1.732) * 26.; vec2 a = mod(q, r) - r * .5; vec2 b = mod(q + r * .5, r) - r * .5; vec2 g = dot(a, a) < dot(b, b) ? a : b; float e = smoothstep(12.2, 13., hx(g)); vec2 id = q - g; float tw = .5 + .5 * sin(t * .8 + id.x * .011 + id.y * .017); float v = length((UV - vec2(.55, .45)) * vec2(1.1, 1.)); vec3 base = mix(vec3(.022, .042, .066) + c * .05, vec3(.006, .010, .020), smoothstep(.1, .85, v)); base += c * e * .045 * (.4 + tw); float sc = exp(-abs(fract(UV.y - t * .05) - .5) * 60.); base += c * sc * .035; COLOR = vec4(base, .965); }"
static var _fm: Font; static var _fb: Font; static var _th: Theme
var id := "nav"; var g: Node; var arg: Variant = null; var C := Color.WHITE; var body: HBoxContainer; var touch := DisplayServer.is_touchscreen_available()
var _bg: ColorRect; var _chips: HBoxContainer; var _toast: Label; var _tt := 0.0; var _tw: Tween; var _rail := {}; var _wrap: Control; var _slow := 0.0; var _rl := false

static func create(i: String, game: Node, a: Variant = null) -> Term:
	var t: Term = {"nav": NavTerm, "ars": ArsTerm, "tal": TalTerm, "fun": FunTerm, "lab": LabTerm, "mod": ModTerm, "inv": InvTerm, "mer": MerTerm, "fac": FacTerm, "ret": RetTerm, "cod": CodTerm, "col": ColTerm, "exp": ExpTerm, "tri": TriTerm, "bot": BotTerm, "anc": AncTerm, "rea": ReaTerm}[i].new()
	t.id = i; t.g = game; t.arg = a; t.C = COL[i]; return t
## Hay algo pendiente en ese terminal (marcadores de la nave y barra lateral).
static func alert(i: String) -> bool:
	if locked(i) > 0: return false
	match i:
		"ars": return Profile.d["weapons"].is_empty() or alert("tal")
		"tal": return Talents.pending()
		"fun": return Foundry.ready() > 0
		"lab": return not Research.current().is_empty() and Research.left() <= 0.0
		"mod": return Mods.any_up()
		"exp": return Ship.xready() > 0
		"tri": return Bond.pending()
		"bot": return Bots.ready()
		"rea": return Ship.rea_why() == ""
		"nav": return alert("exp") or alert("tri") or Daily.open() and int(Daily.st()["best"]) == 0 or Tower.open() and Tower.best() == 0 and Tower.run().is_empty()
		"ret": return Challenges.pending()
		"mer": return alert("fac")
		"fac": return Factions.L.keys().any(func(f): return Factions.rank(f) > int(Profile.d["seen"].get("rank:" + f, 0)))
	return false

static func font(bold := false) -> Font:
	if _fm == null:
		var fb: Array[Font] = [ThemeDB.fallback_font, load("res://assets/fonts/simbolos.ttf")]
		_fm = load("res://assets/fonts/ChakraPetch-Medium.ttf"); _fb = load("res://assets/fonts/ChakraPetch-Bold.ttf"); _fm.fallbacks = fb; _fb.fallbacks = fb
	return _fb if bold else _fm
static func theme_() -> Theme:
	if _th == null:
		_th = Theme.new(); _th.default_font = font(); _th.default_font_size = UiKit.fs(15); _th.set_font("bold_font", "RichTextLabel", font(true)); _th.set_font("normal_font", "RichTextLabel", font()); _th.set_color("default_color", "RichTextLabel", TXT); _th.set_color("font_color", "Label", TXT)
		for sb in ["VScrollBar", "HScrollBar"]:
			var tr := UiKit.box(Color(1, 1, 1, 0.04), Color.TRANSPARENT, 0, 0); tr.content_margin_left = 5; tr.content_margin_right = 5; _th.set_stylebox("scroll", sb, tr)
			for s in ["grabber", "grabber_highlight", "grabber_pressed"]: _th.set_stylebox(s, sb, UiKit.box(Color(0.5, 0.75, 0.85, 0.35 if s == "grabber" else 0.65), Color.TRANSPARENT, 0, 0))
		_th.set_stylebox("panel", "TooltipPanel", UiKit.chamfer(Color(0.02, 0.06, 0.1, 0.97), Color(0.4, 0.7, 0.8), 1, 6, 8))
	return _th

func _ready() -> void:
	Profile.load_p(); theme = theme_(); set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg = ColorRect.new(); _bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = BG; m.set_shader_parameter("c", Vector3(C.r, C.g, C.b)); _bg.material = m; add_child(_bg); _bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_rail(); _wrap = Control.new(); add_child(_wrap); _wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hd := HBoxContainer.new(); hd.name = "hd"; hd.add_theme_constant_override("separation", 12); _wrap.add_child(hd)
	var ic := _icon("t_" + id, 44.0); hd.add_child(ic)
	var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", -5); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tv.alignment = BoxContainer.ALIGNMENT_CENTER; hd.add_child(tv)
	lab(tv, NAME[id].to_upper(), 24, C, true).autowrap_mode = TextServer.AUTOWRAP_OFF; lab(tv, SUB[id], 13, DIM).autowrap_mode = TextServer.AUTOWRAP_OFF
	if PAIR.has(main(id)):   # las páginas del terminal
		var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 6); th.alignment = BoxContainer.ALIGNMENT_CENTER; hd.add_child(th); var tm := {}
		for q: String in PAIR[main(id)]: var b := btn(th, TAB.get(q, NAME[q].to_upper()), Vector2(0, 40), func(): if q != id: go.emit(q, null), 2); b.clip_text = false; b.draw.connect(func(): if q != id and Term.alert(q): b.draw_circle(Vector2(b.size.x - 7, 7), 5.0, Color(1, 0.35, 0.3))); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; tm[q] = b
		mark(tm, id)
		for q in tm: if locked(q) > 0: tm[q].modulate.a = 0.4
	_chips = HBoxContainer.new(); _chips.add_theme_constant_override("separation", 8); hd.add_child(_chips)
	var x := btn(hd, "✖", Vector2(48, 44), close); x.tooltip_text = "Cerrar [Esc]"
	body = HBoxContainer.new(); body.add_theme_constant_override("separation", 12); _wrap.add_child(body)
	body.minimum_size_changed.connect(func(): _rl = true); var ft := lab(_wrap, "" if touch else ("[B] Cerrar    [LB / RB] Cambiar de terminal    [Cruceta + A] Moverse y elegir" if Pad.on else "[Esc] Cerrar    [Tab] Siguiente terminal    [Flechas + Intro] Moverse y elegir"), 12, DIM); ft.name = "ft"; ft.autowrap_mode = TextServer.AUTOWRAP_OFF
	_toast = lab(self, "", 17, GOOD, true); _toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _toast.modulate.a = 0.0; _toast.z_index = 50; _toast.mouse_filter = Control.MOUSE_FILTER_IGNORE; _toast.add_theme_stylebox_override("normal", UiKit.chamfer(Color(0.02, 0.07, 0.1, 0.96), C, 1, 8, 10))
	UiKit._fit(self, _layout); _chip_refresh(); _build(); refresh(); _layout()
	_wrap.modulate.a = 0.0; var y0 := _wrap.position.y; _wrap.position.y = y0 + 16.0; var tw := create_tween().set_parallel(); tw.tween_property(_wrap, "modulate:a", 1.0, 0.16); tw.tween_property(_wrap, "position:y", y0, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_sfx("ui_abre")
func _build() -> void: pass
func refresh() -> void: pass
func tick() -> void: pass     # una vez por segundo (colas y cuentas atrás)

const RAIL := 84.0; const MAXW := 1840.0
func _layout() -> void:
	var v := get_viewport_rect().size; var w := minf(v.x - RAIL - 36.0, MAXW); var x := RAIL + 18.0 + maxf(0.0, (v.x - RAIL - 36.0 - w) / 2.0)
	(_bg.material as ShaderMaterial).set_shader_parameter("sz", v)
	_wrap.position = Vector2(x, 8.0); _wrap.size = Vector2(w, v.y - 16.0); (_wrap.get_node("hd") as Control).size = Vector2(w, 48); body.position = Vector2(0, 58); var ft := _wrap.get_node("ft") as Control; var fh := 0.0 if touch else 22.0
	body.size = Vector2(w, v.y - 74.0 - fh); ft.position = Vector2(0, v.y - 36.0); ft.size = Vector2(w, 20); _toast.position = Vector2(v.x / 2.0 - 260.0, v.y - 110.0); _toast.size = Vector2(520, 40)
	var rh := (v.y - 16.0) / ORDER.size(); var i := 0
	for k in ORDER: _rail[k].position = Vector2(8, 8 + rh * i); _rail[k].size = Vector2(RAIL - 12.0, rh - 5.0); i += 1
func _build_rail() -> void:
	for k in ORDER:
		var b := Button.new(); b.tooltip_text = "Taller" if k == "fun" else NAME[k]; var on: bool = k == main(id); var c: Color = COL[k]
		for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, UiKit.chamfer(Color(c.r * 0.22, c.g * 0.22, c.b * 0.26, 0.95) if on or st != "normal" else Color(0.04, 0.08, 0.11, 0.7), Color.WHITE if st == "focus" else (c if on or st != "normal" else Color(c, 0.28)), 2 if on or st == "focus" else 1, 8, 0))
		b.pressed.connect(func(): if k != id: _sfx("ui_ok"); go.emit(k, null)); b.modulate.a = 0.35 if locked(k) > 0 else 1.0
		b.draw.connect(func():
			var s := b.size; var q := minf(s.y - 24.0, 34.0); b.draw_texture_rect(ItemIcon.item_tex("t_" + k), Rect2((s.x - q) / 2.0, 5, q, q), false, Color.WHITE if on else Color(1, 1, 1, 0.75))
			b.draw_string(font(on), Vector2(0, s.y - 6), SHORT[k], HORIZONTAL_ALIGNMENT_CENTER, s.x, 11, c.lightened(0.45) if on else Color(c, 0.8))
			if PAIR.get(k, [k]).any(Term.alert): b.draw_circle(Vector2(s.x - 9, 10), 5.0, Color(1, 0.35, 0.3)))
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(b); _rail[k] = b
func _chip_refresh() -> void:
	wipe(_chips); var xs := Profile.xp_span()
	for q in [["", "NV %d" % Profile.level(), "Nivel %d · %d / %d XP · maestría %d" % [Profile.level(), xs[0], xs[1], Arsenal.mastery()], C, float(xs[0]) / float(xs[1])], ["credito", num(Profile.d["cr"]), "Créditos", GOLD, -1.0], ["polvo", num(Profile.d["dust"]), "Polvo de éter", Color(0.75, 0.65, 1), -1.0]]:
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.03, 0.07, 0.1, 0.85), Color(q[3], 0.5), 1, 8, 6)); p.tooltip_text = q[2]; p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _chips.add_child(p)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); p.add_child(h)
		if q[0] != "": h.add_child(_icon(q[0], 24.0))
		var l := lab(h, q[1], 17, (q[3] as Color).lightened(0.25), true); l.autowrap_mode = TextServer.AUTOWRAP_OFF; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if q[4] >= 0.0: h.add_child(bar(null, q[4], 1.0, C, Vector2(64, 6)))

# ------------------------------------------------------------------ piezas
static func num(v: Variant) -> String:   # 12.345
	var s := str(int(v)); var o := ""
	for i in s.length(): o += ("." if i > 0 and (s.length() - i) % 3 == 0 else "") + s[i]
	return o
static func wipe(n: Node) -> void: for c in n.get_children(): n.remove_child(c); c.queue_free()
static func _icon(k: String, px: float, an := false) -> ItemIcon: return ItemIcon.make(k, px, an)
static func lab(par: Node, t: String, sz := 15, c := TXT, bold := false) -> Label:
	var l := UiKit.label(par, t, sz, c); if bold: l.add_theme_font_override("font", font(true))
	if par is HBoxContainer: l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l
## Panel con título: devuelve la columna interior.
func panel(par: Node, title := "", w := 0.0, c := Color.TRANSPARENT) -> VBoxContainer:
	var k := C if c.a == 0.0 else c; var p := PanelContainer.new(); p.custom_minimum_size.x = w; p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if w == 0.0: p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.025, 0.055, 0.082, 0.82), Color(k, 0.35), 1, 14, 12)); par.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	if title != "": head(v, title, k)
	return v
func head(par: Node, t: String, c := Color.TRANSPARENT) -> Label:
	var k := C if c.a == 0.0 else c; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); par.add_child(h); var r := ColorRect.new(); r.color = k; r.custom_minimum_size = Vector2(4, 16); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(r)
	var l := lab(h, t, 14, k.lightened(0.2), true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l
## Zona con desplazamiento vertical: devuelve el contenedor interior (grid = fichas que fluyen).
func scroll(par: Node, flow := false, h := 0.0) -> Container:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.custom_minimum_size.y = h; s.follow_focus = true; par.add_child(s)
	var mg := MarginContainer.new(); mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mg.add_theme_constant_override("margin_right", 8); s.add_child(mg)
	var c: Container = HFlowContainer.new() if flow else VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if flow: c.add_theme_constant_override("h_separation", 8); c.add_theme_constant_override("v_separation", 8)
	else: c.add_theme_constant_override("separation", 6)
	mg.add_child(c); return c
## kind: 0 = normal · 1 = acción principal (relleno) · 2 = discreto
func btn(par: Node, t: String, sz: Vector2, fn: Callable, kind := 0, c := Color.TRANSPARENT) -> Button:
	if sz.x > 40.0 and sz.x <= 200.0: sz.x *= float(Opt.v("text"))   # con letra grande, el botón también crece
	var k := C if c.a == 0.0 else c; var b := Button.new(); b.text = t; b.custom_minimum_size = sz; b.pressed.connect(func(): _sfx("ui")); b.pressed.connect(fn, CONNECT_DEFERRED); b.clip_text = kind != 1 and sz.x > 0.0; paint(b, k, kind); par.add_child(b); return b
func paint(b: Button, k: Color, kind := 0, left := 10) -> void:
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bg := Color(k.r * 0.13, k.g * 0.15, k.b * 0.18, 0.85) if kind != 1 else Color(k.r * 0.62, k.g * 0.62, k.b * 0.62, 0.95); var bd := Color(k, 0.55 if kind != 2 else 0.2); var w := 1
		match st:
			"hover": bg = bg.lightened(0.12); bd = k
			"pressed": bg = Color(k.r * 0.5, k.g * 0.5, k.b * 0.5); bd = Color.WHITE
			"disabled": bg = Color(0.05, 0.08, 0.1, 0.6); bd = Color(0.3, 0.4, 0.45, 0.4)
			"focus": bg = Color.TRANSPARENT; bd = Color(1, 1, 1, 0.9); w = 2
		var s := UiKit.chamfer(bg, bd, w, 9, 6); s.content_margin_left = left; b.add_theme_stylebox_override(st, s)
	if kind == 1: b.add_theme_font_override("font", font(true)); b.add_theme_color_override("font_color", Color.WHITE); UiKit.fsz(b, 17)
	else: b.add_theme_color_override("font_color", TXT)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.55, 0.6)); b.add_theme_color_override("font_hover_color", Color.WHITE)
func bar(par: Node, v: float, mx: float, c: Color, sz := Vector2(0, 10)) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = maxf(mx, 0.001); b.step = 0.0; b.value = v; b.custom_minimum_size = sz; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_stylebox_override("fill", UiKit.chamfer(c, c, 0, 3, 0)); b.add_theme_stylebox_override("background", UiKit.chamfer(Color(0, 0, 0, 0.55), Color(c, 0.35), 1, 3, 0))
	if par: par.add_child(b)
	return b
func rich(par: Node, t := "", fit := true) -> RichTextLabel:
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = fit; r.text = t; r.scroll_active = not fit; r.mouse_filter = Control.MOUSE_FILTER_PASS if fit else Control.MOUSE_FILTER_STOP; r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not fit: r.size_flags_vertical = Control.SIZE_EXPAND_FILL
	par.add_child(r); return r
static func col(t: String, c: Color) -> String: return "[color=#%s]%s[/color]" % [c.to_html(false), t]
## Pestañas: [[id, texto]…]; fn(id). Devuelve {id: botón}; marca la activa con mark().
func tabs(par: Node, l: Array, fn: Callable, h := 40.0) -> Dictionary:
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 6); f.add_theme_constant_override("v_separation", 6); par.add_child(f); var o := {}
	for q in l: var b := btn(f, q[1], Vector2(0, h), fn.bind(q[0]), 2); b.clip_text = false; UiKit.fsz(b, 14); o[q[0]] = b
	return o
func mark(d: Dictionary, on: Variant) -> void: for k in d: paint(d[k], C if k == on else Color(0.55, 0.7, 0.78), 0 if k == on else 2); d[k].modulate = Color(1.25, 1.25, 1.25) if k == on else Color(0.9, 0.9, 0.9)
## Ficha de objeto: icono, color de rareza, cantidad y estados (n = -1 oculta la cantidad).
class Tile extends Button:
	var k := ""; var n := -1; var c := Color.WHITE; var sel := false; var lockd := false; var tag := ""; var ok := false; var nm := ""; var foot := ""; var footc := Color.WHITE
	func _draw() -> void:
		var s := size; var f := Term.font(); var two := nm != "" and f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > s.x - 8.0; var ih := minf(s.x, s.y - (0.0 if nm == "" else (30.0 if two else 18.0)) - (18.0 if foot != "" else 0.0)) - 14.0
		var o := Vector2((s.x - ih) / 2.0, 7); var a := 0.32 if lockd else 1.0
		if k.begins_with("bp:"):
			draw_rect(Rect2(o, Vector2(ih, ih)), Color(0.05, 0.2, 0.42, a)); for q in range(1, 5): var z := ih * q / 5.0; draw_line(o + Vector2(z, 0), o + Vector2(z, ih), Color(0.5, 0.8, 1, 0.2)); draw_line(o + Vector2(0, z), o + Vector2(ih, z), Color(0.5, 0.8, 1, 0.2))
			draw_rect(Rect2(o, Vector2(ih, ih)), Color(0.6, 0.88, 1, a), false, 1.5)
		var t := ItemIcon.item_tex(k.trim_prefix("bp:")) if k.strip_edges() != "" else null
		if t: draw_texture_rect(t, Rect2(o, Vector2(ih, ih)), false, Color(1, 1, 1, a))
		if k == "": draw_string(f, Vector2(0, s.y / 2.0 + 8), "+", HORIZONTAL_ALIGNMENT_CENTER, s.x, 26, Color(1, 1, 1, 0.3))
		draw_rect(Rect2(8, s.y - 3, s.x - 16, 2), Color(c, 0.9 * a))
		if n >= 0: var tx := Term.num(n); draw_string_outline(f, Vector2(0, s.y - (7 if nm == "" else (34 if two else 22)) - (18 if foot != "" else 0)), tx, HORIZONTAL_ALIGNMENT_RIGHT, s.x - 7, 14, 5, Color.BLACK); draw_string(f, Vector2(0, s.y - (7 if nm == "" else (34 if two else 22)) - (18 if foot != "" else 0)), tx, HORIZONTAL_ALIGNMENT_RIGHT, s.x - 7, 14, Color.WHITE)
		var tc := Color(1, 1, 1, 0.5) if lockd else Color(0.9, 0.97, 1)
		if two: draw_multiline_string(f, Vector2(3, s.y - 20), nm, HORIZONTAL_ALIGNMENT_CENTER, s.x - 6, 11, 2, tc)
		elif nm != "": draw_string(f, Vector2(4, s.y - 8), nm, HORIZONTAL_ALIGNMENT_CENTER, s.x - 8, 12, tc)
		if foot != "": draw_string(Term.font(true), Vector2(4, s.y - (34 if two else 24)), foot, HORIZONTAL_ALIGNMENT_CENTER, s.x - 8, 13, footc)
		if tag != "": draw_string_outline(f, Vector2(6, 17), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color.BLACK); draw_string(f, Vector2(6, 17), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c.lightened(0.4))
		if ok: draw_circle(Vector2(s.x - 11, 11), 7, Color(0.1, 0.5, 0.25)); draw_string(f, Vector2(s.x - 16, 16), "✔", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
func tile(par: Node, k: String, fn: Callable, sz := Vector2(78, 78), o := {}) -> Tile:   # o = campos de Tile
	var t := Tile.new(); t.k = k; t.custom_minimum_size = sz; t.c = o.get("c", ItemIcon.col_of(k.trim_prefix("bp:")) if k != "" else DIM); for q in o: t.set(q, o[q])
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; t.pressed.connect(func(): _sfx("ui")); t.pressed.connect(fn, CONNECT_DEFERRED)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]: t.add_theme_stylebox_override(st, UiKit.chamfer(Color(t.c.r * 0.12, t.c.g * 0.13, t.c.b * 0.16, 0.9 if st != "focus" else 0.0) if st != "hover" else Color(t.c.r * 0.22, t.c.g * 0.24, t.c.b * 0.28, 0.95), Color.WHITE if t.sel or st == "focus" else Color(t.c, 0.45 if st != "hover" else 1.0), 2 if t.sel or st == "focus" else 1, 9, 0))
	par.add_child(t); return t
## Fila seleccionable con icono, dos líneas y una nota a la derecha.
func row(par: Node, ic: String, t1: String, t2: String, fn: Callable, o := {}) -> Button:   # o: c, sel, note, note_c, dim, h, pad
	var h := float(o.get("h", 52.0)); var c: Color = o.get("c", C); var b := Button.new(); b.custom_minimum_size = Vector2(0, h); b.pressed.connect(func(): _sfx("ui")); b.pressed.connect(fn, CONNECT_DEFERRED); paint(b, c, 0 if o.get("sel", false) else 2); b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if o.get("sel", false):
		for st in ["normal", "hover"]: b.add_theme_stylebox_override(st, UiKit.chamfer(Color(c.r * 0.26, c.g * 0.28, c.b * 0.32, 0.95), c, 2, 9, 6))
	b.tooltip_text = o.get("tip", "")
	b.draw.connect(func():
		var x := float(o.get("pad", 0.0)) + 8.0; var q := h - 14.0; var a := 0.45 if o.get("dim", false) else 1.0
		if ic != "":
			var tx := ItemIcon.item_tex(ic.trim_prefix("bp:"))
			if ic.begins_with("bp:"): b.draw_rect(Rect2(x, 7, q, q), Color(0.05, 0.2, 0.42, a))
			if tx: b.draw_texture_rect(tx, Rect2(x, 7, q, q), false, Color(1, 1, 1, a))
			x += q + 9.0
		var nt: String = o.get("note", ""); var nw := font().get_string_size(nt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x if nt != "" else 0.0; var w := b.size.x - x - nw - 14.0
		if t2 == "": b.draw_string(font(true), Vector2(x, h / 2.0 + 5), t1, HORIZONTAL_ALIGNMENT_LEFT, w, 14, Color(1, 1, 1, a))
		elif h >= 52.0 and font(true).get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > w and " " in t1:   # nombre largo: dos líneas
			b.draw_multiline_string(font(true), Vector2(x, h / 2.0 - 11), t1, HORIZONTAL_ALIGNMENT_LEFT, w, 12, 2, Color(1, 1, 1, a))
			b.draw_string(font(), Vector2(x, h / 2.0 + 20), t2, HORIZONTAL_ALIGNMENT_LEFT, w, 11, Color(DIM.lightened(0.15), a))
		else:
			b.draw_string(font(true), Vector2(x, h / 2.0 - 3), t1, HORIZONTAL_ALIGNMENT_LEFT, w, 14, Color(1, 1, 1, a))
			b.draw_string(font(), Vector2(x, h / 2.0 + 14), t2, HORIZONTAL_ALIGNMENT_LEFT, w, 12, Color(DIM.lightened(0.15), a))
		if nt != "": b.draw_string(font(), Vector2(b.size.x - nw - 9, h / 2.0 + 5), nt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, o.get("note_c", c)))
	par.add_child(b); return b
## Lista de costes: icono + «tienes / necesitas» en verde o rojo; al tocar uno, o el botón de lo que falta, se abre «¿Dónde lo consigo?».
func costs(par: Node, cost: Dictionary, cr := 0, dust := 0) -> void:
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 8); par.add_child(f); var l: Array = cost.keys().map(func(m): return [m, int(Profile.d["mats"].get(m, 0)), int(cost[m]), m])
	if cr > 0: l.append(["credito", int(Profile.d["cr"]), cr, "Créditos"])
	if dust > 0: l.append(["polvo", int(Profile.d["dust"]), dust, "Polvo de éter"])
	for q in l:
		var ok: bool = q[1] >= q[2]; var c := GOOD if ok else BAD; var b := Button.new(); b.custom_minimum_size = Vector2(172, 46); paint(b, c, 2, 48); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; UiKit.fsz(b, 12); b.clip_text = true; b.text = "%s\n%s / %s" % [q[3], num(q[1]), num(q[2])]; b.tooltip_text = "%s\n%s" % [q[3], "Toca para ver dónde se consigue"]
		var ic := _icon(q[0], 36.0); ic.position = Vector2(6, 5); b.add_child(ic); f.add_child(b); b.pressed.connect(find.bind([q[0]]), CONNECT_DEFERRED)
	var ms := l.filter(func(q): return q[1] < q[2]).map(func(q): return q[0])
	if not ms.is_empty(): btn(par, "◎ ¿DÓNDE LO CONSIGO?" if ms.size() == 1 else "◎ ¿DÓNDE CONSIGO LO QUE FALTA?", Vector2(0, 44), find.bind(ms), 0, GOLD)
## Ventana «¿Dónde lo consigo?» (Find): sitios de cada cosa; tocar uno lleva al terminal o a la misión.
var _fd: Control
func find(ks: Array) -> void:
	if _fd: _fd.queue_free()
	_fd = ColorRect.new(); _fd.color = Color(0, 0.02, 0.04, 0.72); _fd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _fd.z_index = 40; add_child(_fd); _sfx("ui_abre")
	_fd.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: unfind())
	var vs := get_viewport_rect().size; var w := minf(680.0, vs.x - 40.0); var nr := 0; var mx := 6 if ks.size() == 1 else 2; var ls: Array = ks.map(func(k): return Find.of(k))
	for l in ls: nr += mini(l.size(), mx) + 1
	var h := minf(vs.y - 24.0, 118.0 + 58.0 * nr); var p := PanelContainer.new(); p.position = ((vs - Vector2(w, h)) / 2.0).round(); p.size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.025, 0.055, 0.082, 0.98), Color(C, 0.8), 2, 14, 14)); _fd.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	var hd := HBoxContainer.new(); v.add_child(hd); lab(hd, "¿DÓNDE LO CONSIGO?", 21, C, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL; btn(hd, "✖", Vector2(48, 44), unfind)
	var sc := scroll(v)
	for k: String in ks:
		var l: Array = ls[ks.find(k)]; var t := HBoxContainer.new(); t.add_theme_constant_override("separation", 10); sc.add_child(t); t.add_child(_icon(k if not k.begins_with("Plano: ") else String(Crafting.by_bp(k)["id"]), 38.0)); lab(t, Find.name_of(k), 17, GOLD, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if l.is_empty(): lab(sc, "Cae en operaciones de cualquier planeta.", 13, DIM)
		for q in l.slice(0, mx): row(sc, q["ic"], q["t"], q["s"], func(): unfind(); go.emit(q["go"][0], q["go"][1]), {"c": C if q["ok"] else Color(0.6, 0.65, 0.7), "h": 54.0, "dim": not q["ok"], "note": "IR ▶" if q["ok"] else "✖", "note_c": GOOD if q["ok"] else BAD})
		if l.size() > mx and ks.size() > 1: var b := btn(sc, "Ver los %d sitios" % l.size(), Vector2(0, 36), find.bind([k]), 2); UiKit.fsz(b, 12)
	var f := _first(sc); if f and Pad.on: f.grab_focus()
func unfind() -> void: if _fd: _fd.queue_free(); _fd = null
func toast(t: String, c := GOOD, secs := 2.2) -> void:
	if c == BAD: _sfx("ui_no")
	elif c == GOOD: _sfx({"fun": "ui_forja", "mer": "ui_compra", "ars": "ui_equipa", "mod": "ui_equipa"}.get(id, "ui_ok"))
	_toast.text = t; _toast.add_theme_color_override("font_color", c.lightened(0.3)); _toast.modulate.a = 1.0; _toast.size.y = 0
	if _tw: _tw.kill()
	_tw = create_tween(); _tw.tween_interval(secs); _tw.tween_property(_toast, "modulate:a", 0.0, 0.5)
## Tras cualquier acción: redibuja contenido y cabecera y avisa.
func done(t := "", good := true) -> void:
	if t != "": toast(t, GOOD if good else BAD)
	_chip_refresh(); refresh(); for k in _rail: _rail[k].queue_redraw()
func _sfx(id: String) -> void: if is_inside_tree(): Sfx.play(self, id, -12.0)
func close() -> void: closed.emit(); queue_free()
func _process(dt: float) -> void:
	_tt += dt; (_bg.material as ShaderMaterial).set_shader_parameter("t", _tt); _slow += dt
	if _rl: _rl = false; _layout()
	if _slow >= 1.0: _slow = 0.0; tick()
func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed) or is_queued_for_deletion(): return
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if _fd: unfind()
		else: close()
	elif e.keycode == KEY_TAB and not e.echo: get_viewport().set_input_as_handled(); var l := ORDER.filter(func(q): return locked(q) == 0); go.emit(l[posmod(l.find(main(id)) + (-1 if e.shift_pressed else 1), l.size())], null)
	elif e.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT] and get_viewport().gui_get_focus_owner() == null and not typing: var b := _first(body); if b: b.grab_focus(); get_viewport().set_input_as_handled()
func _first(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and not c.disabled: return c
		var r := _first(c); if r: return r
	return null
