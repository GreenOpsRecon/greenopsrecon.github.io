class_name Tutorial
extends RefCounted
## Adiestramiento de la primera misión (etapa "tut" que game.start_mission antepone a c1): un paso cada vez, con las teclas del dispositivo que se esté usando.
## Los enemigos pegan poco y no puedes caer. Se puede saltar. Al acabar, Profile.d["tut"] = true y la misión sigue con sus etapas normales.
const STEPS := [
	["move", "MUÉVETE", "Usa WASD o las flechas. Con Shift corres.", "Mueve la palanca izquierda. A fondo, corres.", "Arrastra el dedo en la mitad izquierda. Cuanto más lejos, más corres."],
	["dodge", "ESQUIVA", "Pulsa Espacio dos veces mientras te mueves: durante la voltereta nada te hace daño.", "Pulsa B dos veces mientras te mueves: durante la voltereta nada te hace daño.", "Toca el botón iluminado (figura corriendo) dos veces mientras te mueves: durante la voltereta nada te hace daño."],
	["combo", "ENCADENA UN COMBO", "Pulsa J (o clic) tres veces seguidas contra el enemigo.", "Pulsa X tres veces seguidas contra el enemigo.", "Toca el botón grande de tu arma tres veces seguidas contra el enemigo."],
	["heavy", "GOLPE CARGADO", "Mantén K hasta que brilles y suéltalo.", "Mantén Y hasta que brilles y suéltalo.", "Mantén el botón iluminado hasta que brilles y suéltalo."],
	["block", "BLOQUEA", "Mantén B. Si la pulsas justo antes de que te den, haces una PARADA y lo dejas aturdido.", "Mantén LB. Si lo pulsas justo antes de que te den, haces una PARADA y lo dejas aturdido.", "Mantén el escudo iluminado. Si lo tocas justo antes de que te den, haces una PARADA."],
	["skill", "HABILIDAD DEL ARMA", "Pulsa R. Se recarga sola y cada arma tiene la suya.", "Pulsa RB. Se recarga sola y cada arma tiene la suya.", "Toca el botón iluminado. Cuando la sombra se va, está recargada y cada arma tiene la suya."],
	["ult", "ULTIMATE", "Tienes la barra dorada llena: pulsa G en medio del grupo.", "Tienes la barra dorada llena: pulsa RT en medio del grupo.", "Tienes la barra dorada llena: toca el botón dorado en medio del grupo."],
	["clean", "REMÁTALOS", "Acaba con los que queden.", "Acaba con los que queden.", "Acaba con los que queden."]]
const BTN := {"dodge": "want_dodge", "combo": "want_attack", "heavy": "heavy_held", "block": "block_held", "skill": "want_skill", "ult": "want_ult"}   # botón táctil que se ilumina en cada paso
var m: Mission; var i := -1; var n := 0.0; var need := 1.0; var card: PanelContainer; var _h: Label; var _x: Label; var _b: ProgressBar; var _last := Vector2.ZERO; var _was := ""; var _dg := false; var _w := 0.0; var skip := false

func _init(mission: Mission) -> void:
	m = mission; card = PanelContainer.new(); card.position = Vector2(370, 92); card.custom_minimum_size = Vector2(540, 0); card.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.02, 0.08, 0.12, 0.92), Color(1, 0.85, 0.4), 2, 14, 12)); card.theme = Term.theme_()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); card.add_child(h); var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	_h = Term.lab(v, "", 20, Color(1, 0.85, 0.42), true); _x = Term.lab(v, "", 16, Color.WHITE); _b = ProgressBar.new(); _b.show_percentage = false; _b.max_value = 1.0; _b.custom_minimum_size = Vector2(0, 6); v.add_child(_b)
	var s := UiKit.button(h, Pad.tag("Tab") + "SALTAR", Vector2(96, 44), func(): skip = true); s.focus_mode = Control.FOCUS_NONE; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.g.ui.add_child(card); UiKit.pin(card, 0.5); _last = m.player.world; _go()
func _go() -> void:
	i += 1; n = 0.0; _w = 0.0; need = {"move": 9.0, "dodge": 2.0, "combo": 3.0, "block": 0.7}.get(STEPS[i][0], 1.0)
	if i > 0: Sfx.play(m.player, "nivel", -8.0)
	if STEPS[i][0] == "ult": m.player.cmb.ult = 100.0; _foes(4)
func _foes(k: int) -> void:
	while m._alive() < k: var e := m._spawn("alien", m._ring(m.player.world, 4.0, 6.5), {"chase": true, "aggro": 2.0}); e.dmg *= 0.25; e.speed *= 0.7
## Devuelve true cuando ha terminado (o se ha saltado).
func update(dt: float) -> bool:
	var p := m.player; var c := p.cmb; var id: String = STEPS[i][0]; p.hp = maxf(p.hp, p.maxhp * 0.45); card.visible = m.g.menu == null
	if skip or (Input.is_physical_key_pressed(KEY_TAB) and i >= 0): return true
	if id in ["combo", "heavy", "block", "skill"]: _foes(1)
	var new := c.cur != _was and c.cur != ""
	match id:
		"move": n += minf(1.0, p.world.distance_to(_last))
		"dodge": if p.dodge_t >= 0.0 and not _dg: n += 1.0
		"combo":
			if c.cur == "" and c.combo_t <= 0.0: n = 0.0
			elif new: n += 1.0
		"heavy": if new and c.cur in ["h_charged", "pmega"]: n = 1.0
		"block": n = n + dt if c.blocking else maxf(0.0, n - dt * 0.5)
		"skill": if new and c.cur in ["skill", "p360"]: n = 1.0
		"ult": if new and c.cur.begins_with("u_"): n = 1.0
		"clean": if m._alive() == 0 and c.cur == "": n = 1.0
	_last = p.world; _was = c.cur; _dg = p.dodge_t >= 0.0
	_h.text = "%d / %d · %s" % [i + 1, STEPS.size(), STEPS[i][1]]; _x.text = STEPS[i][3 if Pad.on else (4 if DisplayServer.is_touchscreen_available() else 2)]; _b.value = n / need
	for b in m.g.tbtns: b.hint = b.prop == BTN.get(id, "")
	if n < need: return false
	_w += dt
	if _w < 0.45: return false   # deja ver la barra llena
	if i + 1 < STEPS.size(): _go(); return false
	return true
func end() -> void:
	for b in m.g.tbtns: b.hint = false
	if is_instance_valid(card): card.queue_free()
	Profile.d["tut"] = true; Profile.save()
