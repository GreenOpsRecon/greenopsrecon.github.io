class_name KeyHelp
## Ayuda de teclas (ordenador y mando): mandos, habilidad y ultimate del arma que llevas, combos y movimientos sin botón propio. Se abre con C o en Ajustes → TECLAS Y HABILIDADES.
const GOLD := Color(1, 0.85, 0.4)
const SK := {"sword": "Ráfaga de tajos delante de ti que termina lanzando una onda.", "dagger": "Cortes a tu alrededor que terminan lanzando una onda corta.", "scythe": "Giros amplios a tu alrededor y una media luna que sale hacia delante.",
	"spear": "Lluvia de estocadas en línea recta y una onda al final.", "whip": "Remolino que golpea a todo lo que te rodea.", "pistol": "Disparos en todas las direcciones a la vez."}
const UL := {"sword": "Un tajo y una gran explosión a tu alrededor.", "dagger": "Torbellino de cortes a tu alrededor con un remate final.", "scythe": "Cuatro siegas en círculo y un golpe final enorme.",
	"spear": "Te elevas y caes atravesando una línea larga.", "whip": "Espiral de latigazos en círculo con remate final.", "pistol": "Andanadas de disparos en un círculo muy amplio."}

static func cap(p: Node, t: String, c := UiKit.CY) -> void:
	var q := PanelContainer.new(); q.size_flags_vertical = Control.SIZE_SHRINK_CENTER; q.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.05, 0.16, 0.22), c, 1, 5, 7)); p.add_child(q)
	(q.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_top = 1.0; (q.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 1.0
	var l := UiKit.label(q, t, 14, Color.WHITE); l.autowrap_mode = TextServer.AUTOWRAP_OFF; l.custom_minimum_size.x = 14; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
static func head(p: Node, t: String) -> void: UiKit.label(p, t, 16, GOLD).add_theme_font_override("font", Term.font(true))
static func col(p: Node, w: float) -> VBoxContainer: var v := VBoxContainer.new(); v.custom_minimum_size.x = w; v.add_theme_constant_override("separation", 6); p.add_child(v); return v
## Fila «teclas → qué hace». Las palabras en minúscula van como texto entre teclas («mantén», «al recibir el golpe»).
static func row(p: Node, keys: Array, t: String, w := 270.0, raw := false) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); p.add_child(h); var k := HBoxContainer.new(); k.custom_minimum_size.x = w; k.add_theme_constant_override("separation", 4); h.add_child(k)
	for q: String in keys:
		if q[0] != q[0].to_upper(): UiKit.label(k, q, 14, Color(0.7, 0.85, 0.9)).autowrap_mode = TextServer.AUTOWRAP_OFF
		else: cap(k, q.to_upper() if raw else Pad.k(q).to_upper())
	var l := UiKit.label(h, t, 15); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
## Habilidad o ultimate con su icono.
static func skill(p: Node, id: String, key: String, nm: String, d: String, c: Color) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); p.add_child(h)
	var i := TextureRect.new(); i.texture = ItemIcon.item_tex(id); i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; i.custom_minimum_size = Vector2(46, 46); i.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(i); cap(h, Pad.k(key), c)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); h.add_child(v); UiKit.label(v, nm, 17, c); UiKit.label(v, d, 14)

static func build(v: VBoxContainer, g: Node) -> void:
	var big := float(Opt.v("text")) > 1.05; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26)
	if big: var s := ScrollContainer.new(); s.custom_minimum_size = Vector2(0, 540); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s); s.add_child(h)   # letra grande: con desplazamiento
	else: v.add_child(h)
	var a := col(h, 400); var b := col(h, 730)
	head(a, "MANDOS")
	for k in SettingsMenu.KEYS: row(a, Array((String(k[2]) if Pad.on else String(k[1])).split(" / ")).map(func(q): return Items.cap(q)), k[0], 230.0, true)
	var c: String = g.cur_class
	if c == "": head(b, "HABILIDADES"); UiKit.label(b, "Elige un arma en el Arsenal y aquí verás su habilidad, su ultimate y sus combos."); return
	var gun := c == "pistol"; var sw := HeroSprites.skin_of(g.cur_wid); var sty := Styles.has(sw); if not sty: sw = ""
	var sk := CombatData.atk(c, "p360" if gun and not sty else "skill", sw); var ul := CombatData.atk(c, "u_" + c, sw); var D: Dictionary = Styles.DEF.get(sw, {}); var cd: float = g.player.cmb.skill_max() if g.player and g.player.cmb.cls == c else float(sk.get("cd", 6.0))
	head(b, "CON %s" % String(Items.info(g.cur_wid)["name"]).to_upper())
	skill(b, "s_" + c, "R", sk["name"], "%s Se recarga en %s s." % [SK[c] if not sty else D["sk"][2], String.num(cd, 1).replace(".", ",").trim_suffix(",0")], UiKit.CY)
	skill(b, "u_" + c, "G", String(ul["name"]) + " · ultimate", "%s Se carga al pegar; lánzala al llegar al 100 %%." % (UL[c] if not sty else D["u"][1]), GOLD)
	if sty: head(b, "MECÁNICA · " + String(D["pas"][0]).to_upper()); UiKit.label(b, D["pas"][1], 15, Color(0.85, 1, 0.95))
	head(b, "COMBOS")
	if sty:
		var n := Styles.combo(sw); var js: Array = range(n).map(func(_i): return "J")
		row(b, js, "Combo propio de %d golpes; el último es el remate." % n); row(b, ["J", "K"], "Golpe pesado: su efecto más fuerte."); row(b, js + ["K"], "Remate del combo.")
	elif gun: row(b, ["J", "J", "J", "J", "J"], "Cinco disparos; el último es una descarga con salto atrás."); row(b, ["K"], "Disparo cargado corto, en cualquier momento del combo.")
	else:
		row(b, ["J", "J", "J", "J", "J"], "Combo de cinco golpes; el último lanza por los aires."); row(b, ["J", "K"], "Estocada de largo alcance."); row(b, ["J", "J", "J", "K"], "Golpe desde arriba que levanta al enemigo."); row(b, ["J", "J", "J", "J", "J", "K"], "Remate cargado sin tener que cargar.")
	head(b, "MOVIMIENTOS QUE NO TIENEN BOTÓN")
	row(b, ["mantén", "K", "y suelta"], "Golpe cargado propio de esta arma. Suelta al brillar." if sty else "Megadisparo que atraviesa todo. Suelta al brillar." if gun else "Remate cargado en círculo. Suelta al brillar.")
	row(b, ["Espacio", "J"], "Voltereta y ataque a la carrera."); row(b, ["F", "J"], "En el aire: lluvia de disparos." if gun else "En el aire: golpe en picado con onda.")
	row(b, ["B", "justo antes del golpe"], "Parada: no recibes daño y contraatacas."); row(b, ["Espacio", "justo antes del golpe", "J"], "Esquiva perfecta: cámara lenta y contraataque.")
	row(b, ["Espacio", "sin moverte"], "Mortal hacia atrás para salir del peligro.")
	if not SupportBot.L.is_empty(): row(b, ["N"], "Tus robots: al ataque o pegados a ti."); row(b, ["V"], "Tus robots usan ya su habilidad.")
	var tl: Array = Talents.active(c).keys().map(func(k): return Talents.step(c, k)[1])
	if not tl.is_empty(): UiKit.label(b, "Talentos activos: " + ", ".join(tl) + ".", 14, Color(0.7, 1, 0.85))
