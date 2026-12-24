class_name ExpTerm
extends Term
## Expediciones: drones que viajan solos a los mundos que ya conoces y vuelven con sus materiales. Tiempo real: siguen con el juego cerrado (reglas en Ship.x*).
var z := 0; var k := 0; var _q: VBoxContainer; var _w: Container; var _inf: VBoxContainer; var _bars: Array = []
func _build() -> void:
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); body.add_child(v)
	_q = panel(v); (_q.get_parent() as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN; _w = scroll(panel(v, "MUNDOS CONOCIDOS"), true); _inf = panel(body, "", 380.0); while z < 5 and not Ship.xmap(z): z += 1
	if not Ship.xmap(z): z = 0
func pick(i: int) -> void: z = i; refresh()
func dur(i: int) -> void: k = i; refresh()
const WN := ["Plaza del Eclipse", "Bosque de las Ruinas", "Sahir", "Nivara", "Pyraxis", "Aetheris"]
static func pic(i: int, sz: float) -> TextureRect:   # el planeta, con su tinte del mapa galáctico
	var q := NavTerm.space(NavTerm.PL[i]["n"]); var a := AtlasTexture.new(); a.atlas = q["tex"]; a.region = Rect2(0, 0, q["w"], q["h"]); var t := TextureRect.new(); t.texture = a; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(sz, sz); t.size = Vector2(sz, sz); t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.self_modulate = NavTerm.PL[i]["tint"]; return t
func refresh() -> void:
	wipe(_q); wipe(_w); wipe(_inf); _bars = []; var xp: Array = Ship.d()["xp"]; var n := Ship.xslots(); head(_q, "DRONES · %d / %d EN VUELO" % [xp.size(), n])
	for i in n:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); _q.add_child(h); h.add_child(_icon("t_exp", 34.0))
		if i >= xp.size(): lab(h, "Dron libre · elige un mundo y envíalo", 14, DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER; continue
		var j: Dictionary = xp[i]; var x := VBoxContainer.new(); x.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(x); var tl := lab(x, "", 14, Color.WHITE, true); var b := bar(x, 0, 1, C); var bt := btn(h, "", Vector2(150, 42), claim.bind(i), 1, GOOD); _bars.append([j, tl, b, bt])
	lab(_q, "Más drones: Centro de expediciones equipado y dos bases de dron.", 12, DIM)
	for i in 6:
		var on := Ship.xmap(i); var t := tile(_w, " ", pick.bind(i), Vector2(150, 142), {"nm": WN[i] if on else "???", "lockd": not on, "sel": i == z, "c": Term.COL["exp"] if on else DIM}); t.disabled = not on; t.tooltip_text = "" if on else "Completa una operación en ese mundo"
		var im := pic(i, 100.0); im.position = Vector2(25, 6); im.modulate = Color.WHITE if on else Color(0.08, 0.1, 0.14); t.add_child(im)
	if Ship.xmap(z):
		var m: Dictionary = Mats.SRC["z%d" % (z + 1)]; head(_inf, WN[z].to_upper()); lab(_inf, "Traerán:", 13, DIM); var f := HFlowContainer.new(); _inf.add_child(f)
		for a in [m["alien"], m["ore"], "credito"]: tile(f, a, func(): toast(Items.cap(Mats.where(a)) if Mats.COL.has(a) else "Créditos", C), Vector2(100, 100), {"nm": "Créditos" if a == "credito" else a})
		lab(_inf, "Y a veces cristales de éter o componentes.", 12, DIM); head(_inf, "TIPO DE VUELO")
		for i in 3: var q: Array = Ship.XT[i]; row(_inf, "", q[0], "%s · botín ×%s" % [Foundry.fmt(Foundry.scaled(q[1])), str(q[2]).replace(".", ",")], dur.bind(i), {"sel": i == k, "h": 50.0})
		var full := xp.size() >= n; var b := btn(_inf, "✖ NO QUEDAN DRONES LIBRES" if full else "ENVIAR DRON", Vector2(0, 54), send, 1); b.disabled = full
	else: lab(_inf, "Completa tu primera operación en un mundo para poder enviar drones.", 14, DIM)
	tick()
func send() -> void:
	var e := Ship.xgo(z, k)
	if e != "": toast(e, BAD); return
	done("El dron sale hacia " + WN[z])
func claim(i: int) -> void:
	var j: Dictionary = Ship.d()["xp"][i]; var r := Ship.xclaim(i); if r.is_empty(): return
	var l: Array = []; for m in r["mats"]: if int(r["mats"][m]) > 0: l.append("%d × %s" % [r["mats"][m], m])
	l.append("%d créditos" % r["cr"]); done("%s: %s" % [WN[int(j["z"])], ", ".join(l)])
func tick() -> void:
	for q in _bars:
		var j: Dictionary = q[0]; var l := Foundry.remain(j); q[1].text = "%s · %s · %s" % [WN[int(j["z"])], Ship.XT[int(j["k"])][0], "¡de vuelta!" if l <= 0.0 else "quedan " + Foundry.fmt(l)]; q[2].value = 1.0 - l / maxf(1.0, float(j["dur"])); q[3].disabled = l > 0.0; q[3].text = "RECOGER" if l <= 0.0 else "EN VUELO"
