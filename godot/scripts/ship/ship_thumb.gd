class_name ShipThumb
extends Control
## Miniatura de una pieza de la nave con su dibujo real y sus pantallas animadas: id de objeto, "r:sala" (maqueta), "w:estilo" (muro) o "f:estilo" (suelo). La usan el editor y el registro de colección.
const BB := {"forja": Rect2(345, 189, 237, 225), "horno": Rect2(258, 114, 189, 258)}
var id := ""; var q := 0; var tint := Color.WHITE; var al := 1.0
static func make(i: String, sz: Vector2, a := 1.0) -> ShipThumb:
	var t := ShipThumb.new(); t.id = i; t.al = a; t.custom_minimum_size = sz; t.size = sz; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.material = ShipDeck.kit_mat() if not BB.has(i) else null; return t
func put(i: String, rot := 0, c := Color.WHITE) -> void: id = i; q = rot; tint = c; material = ShipDeck.kit_mat() if not BB.has(i) else null; queue_redraw()
func _draw() -> void:
	if id == "": return
	var L: Array = []; var a := id.split(":"); var col := Color(tint, al); var K: Dictionary = ShipCat.art()["s"]   # [región, posición en px de arte]
	if a.size() > 1:
		var st := ShipCat.style(a[1]); var fl := "metal"; var pc := ""
		if a[0] == "r": var R: Dictionary = ShipCat.ROOMS[a[1]]; st = ShipCat.style(R["st"]); fl = R["fl"]; pc = REP.get(a[1], "")
		elif a[0] == "f": fl = a[1]
		else: fl = ""
		var P := func(n: String, at: Vector2): var s: Array = K[n]; L.append([Rect2(s[0], s[1], s[2], s[3]), at + Vector2(s[4], s[5])])
		if fl != "": for t in ([[0, 0], [1, 0], [0, 1], [1, 1]] if a[0] == "r" else [[0, 0]]): P.call("F_%s_%d" % [fl, (t[0] + t[1] * 2) % 3], Vector2((t[0] - t[1]) * 36, (t[0] + t[1]) * 18))
		if a[0] == "r": for n in 2: P.call("W_%s_%s_1" % [st, "b" if n else "a"], Vector2(-18 - 36 * n, 9 + 18 * n)); P.call("W_%s_%s_0" % [st, "a" if n else "b"], Vector2(18 + 36 * n, 9 + 18 * n))
		if a[0] == "w": P.call("W_%s_b_0" % st, Vector2.ZERO)
		if pc != "": P.call(ShipDeck.art(pc, 0, 0), Vector2(0, 40))
	elif BB.has(id): var b: Rect2 = BB[id]; var k0 := minf(size.x / b.size.x, size.y / b.size.y); texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; draw_texture_rect_region(ShipDeck._frame(ShipDeck.FORGE[id][0], 0), Rect2((size - b.size * k0) * 0.5, b.size * k0), b, col); return
	else: var s: Array = K[ShipDeck.art(id, q, 0)]; L.append([Rect2(s[0], s[1], s[2], s[3]), Vector2(s[4], s[5])])
	var B := Rect2(L[0][1], L[0][0].size); for e in L: B = B.merge(Rect2(e[1], e[0].size))
	var k := minf(size.x / B.size.x, size.y / B.size.y); if k > 1.0: k = floorf(minf(k, 3.0))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if k >= 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR; var o := (size - B.size * k) * 0.5
	for e in L: draw_texture_rect_region(ShipDeck.kit_tex(), Rect2(o + (e[1] - B.position) * k, e[0].size * k), e[0], col)
## Mueble que resume cada sala en su maqueta.
const REP := {"bot": "biofab", "ope": "nav_mesa", "ars": "ars_pedestal", "tal": "impresora", "dor": "cama", "alm": "contenedor_a", "com": "mesa_comedor", "lab": "lab_mesa", "mod": "mod_banco", "nav": "piloto", "ent": "maniqui", "exh": "busto", "jar": "arbol", "med": "camilla", "obs": "telescopio", "exp": "exp_mesa", "tro": "st_queen", "anc": "anc_nucleo", "ene": "reactor2", "ina": "torre_datos", "rel": "re_z4"}
