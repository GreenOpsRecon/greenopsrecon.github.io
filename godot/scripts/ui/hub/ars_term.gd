class_name ArsTerm
extends Term
## Arsenal: ranuras de equipo a la izquierda, héroe con su aspecto real en el centro, candidatos debajo y a la derecha estadísticas finales con comparación.
const SL := [["prim", 0], ["sec", 0], ["mel", 0], ["traje", 0], ["look", 0], ["estela", 0], ["aura", 0], ["coraza", 0], ["arma", 0], ["acc", 0], ["acc", 1], ["acc", 2], ["dron", 0]]
const CS := ["look", "estela", "aura"]   # solo aspecto
const ROWS := [["Vida", "hp", "%d", 1.0], ["Reducción de daño", "dr", "%d %%", 100.0], ["Regeneración", "regen", "%.1f PV/s", 1.0], ["Velocidad", "spd", "%d %%", 100.0], ["Prob. de crítico", "crit", "%d %%", 100.0]]
var slot := "prim"; var ai := 0; var sel := ""; var conf := false; var pset := 0
var _sl: VBoxContainer; var _pv: TextureRect; var _gl: Control; var _cand: Container; var _chead: Label; var _inf: VBoxContainer; var _pre: HBoxContainer; var _hs: HeroSprites; var _d := 1; var _spin := true; var _ld: Label; var _key := ""; var _t0 := 0.0
func _build() -> void:
	_sl = panel(body, "", 250.0); var m := panel(body)
	var top := Control.new(); top.custom_minimum_size = Vector2(0, 270); top.clip_contents = true; m.add_child(top)
	_gl = Control.new(); _gl.set_anchors_preset(Control.PRESET_FULL_RECT); _gl.mouse_filter = Control.MOUSE_FILTER_IGNORE; _gl.draw.connect(_draw_pad); top.add_child(_gl)
	_pv = TextureRect.new(); _pv.set_anchors_preset(Control.PRESET_FULL_RECT); _pv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _pv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; _pv.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; _pv.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(_pv)
	_ld = lab(top, "CARGANDO ARMA…", 14, C, true); _ld.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); _ld.offset_top = 8.0; _ld.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _ld.visible = false
	var bl := btn(top, "↻", Vector2(44, 40), func(): _spin = false; _d = (_d + 1) % 8, 2); bl.position = Vector2(4, 4); bl.tooltip_text = "Girar"
	_chead = head(m, ""); _cand = scroll(m, true); _pre = HBoxContainer.new(); _pre.add_theme_constant_override("separation", 6); m.add_child(_pre); _inf = panel(body, "", 388.0)
	_open("prim")
	if arg == "aspecto": _open("look")
	elif arg is String and arg != "": var r := Crafting.get_r(arg); _open("traje" if r.is_empty() else ("prim" if r["kind"] == "weapon" else String(r["slot"]))); sel = arg
func first() -> bool: return Profile.d["weapons"].is_empty()
func cur(s := slot, i := ai) -> String: var q := Arsenal.eq(); return q["acc"][i] if s == "acc" else String(q[s])
func _open(s: String, i := 0) -> void: slot = s; ai = i; sel = cur(); conf = false; if sel == "" and s in Arsenal.WSLOTS and first(): sel = "sword"
func open(s: String, i := 0) -> void: _open(s, i); refresh()
func pick(k: String) -> void: sel = k; conf = false; refresh()
func cands() -> Array:
	if first() and slot in Arsenal.WSLOTS: return WeaponDefs.BASE   # partida nueva: solo las seis básicas
	match slot:
		"prim", "sec", "mel": return WeaponDefs.ordered().filter(func(w): return Arsenal.fits(w, slot))
		"traje": return Arsenal.SUITS.keys()
		"look": return [""] + Arsenal.LOOKS.keys()
		"estela": return [""] + Cosm.TRAIL.keys()
		"aura": return [""] + Cosm.AURA.keys()
	return Crafting.of_slot(slot)
func avail(k: String) -> bool:
	if slot in Arsenal.WSLOTS: return Arsenal.usable(k) or (first() and not WeaponDefs.is_variant(k))
	return Arsenal.has_look(k) if slot == "look" else (Cosm.has(k) if slot in CS else Arsenal.has_gear(k))
func _nm(k: String) -> String:
	if slot == "look": return "La del traje" if k == "" else String(Arsenal.LOOKS[k]["name"])
	if slot in CS: return "Sin " + slot if k == "" else String(Cosm.def(k)["name"])
	return Arsenal.name_of(k)
func _col(k: String) -> Color:
	if slot in ["estela", "aura"]: return DIM if k == "" else (Cosm.color(k, 0.6) if slot == "estela" else Cosm.AURA[k]["c"])
	return Arsenal.LOOKS[k if k != "" else Arsenal.SUITS[Arsenal.eq()["traje"]]["look"]]["trim"] if slot == "look" else (C if k == "traje_eclipse" else Mods.RCOL[int(Crafting.get_r(k).get("rar", 0))])
func _ic(k: String) -> String: return "" if k == "" and slot != "look" else (" " if slot in CS else k)
## Equipo resultante de poner `sel` en la ranura abierta (sin tocar el real).
func trial() -> Dictionary:
	var q: Dictionary = Arsenal.eq().duplicate(true)
	if slot in CS: q[slot] = sel   # el aspecto se puede ver puesto aunque aún no sea tuyo
	elif sel != "" and avail(sel): Arsenal.equip(slot, sel, ai, q)
	return q
func _wid(q: Dictionary) -> String: return q[slot] if slot in Arsenal.WSLOTS and q[slot] != "" else String(q["prim"])

func refresh() -> void:
	wipe(_sl); wipe(_cand); wipe(_inf); wipe(_pre); var q := Arsenal.eq()
	var sc := scroll(_sl)
	for x in SL:
		var s: String = x[0]; var k := cur(s, x[1]); var nm: String = "— vacío —"
		if s == "look": nm = "La del traje" if k == "" else String(Arsenal.LOOKS[k]["name"])
		elif s in CS: nm = "Sin " + s if k == "" else String(Cosm.def(k)["name"])
		elif k != "": nm = Arsenal.name_of(k)
		row(sc, {"look": "pintura", "estela": "m_speed", "aura": "m_arc"}.get(s, k), nm, String(Arsenal.SLOT_NAME[s]) + (" %d" % (int(x[1]) + 1) if s == "acc" else ""), open.bind(s, x[1]), {"h": 46.0, "sel": s == slot and x[1] == ai, "dim": k == "" and not s in CS, "c": {"prim": C, "sec": C, "mel": C}.get(s, Color(0.65, 0.8, 0.9)), "note": "R%d" % Arsenal.rank(k) if k != "" and (s in Arsenal.WSLOTS or s == "traje") else ""})
	_chead.text = "ELIGE TU ARMA INICIAL · LAS DEMÁS SE FABRICAN EN LA FUNDICIÓN" if first() else String(Arsenal.SLOT_NAME[slot]).to_upper() + {"prim": " · CUALQUIER ARMA", "sec": " · PISTOLAS, LÁTIGOS Y DAGAS", "mel": " · ESPADAS, GUADAÑAS, LANZAS, LÁTIGOS Y DAGAS"}.get(slot, "")
	for k in cands():
		var o := {"nm": _nm(k).trim_prefix("Traje "), "sel": k == sel, "lockd": not avail(k), "ok": k == cur() and (k != "" or slot in CS), "c": _col(k)}
		if slot in Arsenal.WSLOTS and k in [q["prim"], q["sec"], q["mel"]] and k != cur(): o["tag"] = {q["mel"]: "C.C.", q["sec"]: "SEC", q["prim"]: "PRI"}[k]
		var tl := tile(_cand, _ic(k), pick.bind(k), Vector2(98, 98), o); tl.tooltip_text = _nm(k)
		if slot in ["estela", "aura"] and k != "": var cf := CosmFx.new(); cf.demo = true; tl.add_child(cf); cf.position = Vector2(49, 70); cf.scale = Vector2(0.42, 0.42); cf.put(k if slot == "estela" else "", k if slot == "aura" else ""); cf.modulate.a = 1.0 if avail(k) else 0.5
		if slot == "look":   # el propio héroe con esos colores
			if _hs == null: _hs = HeroSprites.new()
			if _hs.ensure("relaxed_idle"): var fi := _hs.frame_at("relaxed_idle", 1, 0); var at := AtlasTexture.new(); var bt := _hs.frames.get_frame_texture(fi[0], fi[1]) as AtlasTexture; at.atlas = bt.atlas; at.region = Rect2(bt.region.position + Vector2(76, 90), Vector2(72, 72)); var th := TextureRect.new(); th.texture = at; th.material = HeroLook.material(k if k != "" else String(Arsenal.SUITS[Arsenal.eq()["traje"]]["look"])); th.position = Vector2(13, 5); th.size = Vector2(72, 72); th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; th.mouse_filter = Control.MOUSE_FILTER_IGNORE; th.show_behind_parent = false; th.modulate.a = 1.0 if avail(k) else 0.45; tl.add_child(th); tl.move_child(th, 0)
	lab(_pre, "CONFIG.", 12, DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 3: var has: bool = i < Arsenal.presets().size() and not Arsenal.presets()[i].is_empty(); var b := btn(_pre, String(Arsenal.presets()[i]["name"]) if has else "Vacía %d" % (i + 1), Vector2(76, 38), func(): pset = i; refresh(), 0 if i == pset else 2); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; UiKit.fsz(b, 12)
	btn(_pre, "GUARDAR", Vector2(86, 38), func(): Arsenal.save_preset(pset); done("Configuración %d guardada (equipo y mods)" % (pset + 1)), 0, GOOD)
	var ld := btn(_pre, "CARGAR", Vector2(80, 38), func(): if Arsenal.load_preset(pset): _open(slot, ai); done("Configuración %d equipada" % (pset + 1))); ld.disabled = pset >= Arsenal.presets().size() or Arsenal.presets()[pset].is_empty()
	_info(q); _show()

func _info(q: Dictionary) -> void:
	var v := scroll(_inf); var k := sel; var tq := trial(); var a := Arsenal.compute(_wid(q), q); var b := Arsenal.compute(_wid(tq), tq); var cmp := JSON.stringify(q) != JSON.stringify(tq)
	if k == "" and not slot in CS: lab(v, "RANURA VACÍA", 20, C, true); lab(v, "Elige una pieza de la lista. Las bloqueadas se fabrican en la Fundición.", 14, DIM)
	else:
		lab(v, _nm(k), 20, _col(k).lightened(0.2), true); var r := Crafting.get_r(k)
		if slot in Arsenal.WSLOTS:
			var wd := WeaponDefs.def(k); var el := String(wd.get("el", "fisico")); var cls := WeaponDefs.cls_of(k); rich(v, "%s · elemento %s\n%s" % [col(Mods.RAR[int(r["rar"])], _col(k)), col(El.NAME[el], El.COL[el]), col(WeaponDefs.rank_text(k), DIM.lightened(0.2))])
			lab(v, (String(wd["perk"]) if Talents.RES.has(k) else String(wd["desc"]) + "\n" + String(wd["perk"])) if not wd.is_empty() else Items.cap(String(r["desc"]).trim_prefix("Desbloquea el arma en la Armería: ")), 13); if Talents.RES.has(k): lab(v, Talents.res_txt(k), 13, Color(1, 0.78, 0.4))
			_aff(v, k, "+1,5 % de daño por rango")
			var sty := Styles.has(k)
			if sty: var D: Dictionary = Styles.DEF[k]; head(v, "ESTILO PROPIO"); for z in [["Mecánica", D["pas"][0], D["pas"][1]], ["Habilidad", D["sk"][0], D["sk"][2]], ["Ultimate", D["u"][0], D["u"][1]]]: rich(v, "%s %s\n%s" % [col(String(z[0]).to_upper() + " ·", DIM), col(z[1], _col(k).lightened(0.25)), z[2]])
			var cb := Arsenal.compute(k, tq); head(v, "RENDIMIENTO"); var gun := cls == "pistol"; var dm := float(cb["dmg"])
			for z in [["Daño por segundo", Arsenal.dps(k, cb), 320.0], ["Remate cargado", CombatData.total(cls, "pmega" if gun and not sty else "h_charged", k if sty else "") * dm * Styles.shown(k), 260.0], ["Habilidad [R]", CombatData.total(cls, "p360" if gun and not sty else "skill", k if sty else "") * dm * Styles.shown(k) * (1.0 + float(cb["ms"].get("skd", 0.0))), 420.0], ["Alcance (m)", 14.0 if gun else (float(CombatData.atk(cls, "l1", k)["r"]) if sty else float(CombatData.atk(cls, "l5")["r"])) * (1.0 + float(cb["ms"].get("reach", 0.0))), 14.0]]: _meter(v, z[0], z[1], z[2])
			rich(v, "Contra " + " · ".join(El.FAM.keys().map(func(f): var d := Arsenal.dps(k, cb, f); return "%s %s" % [El.FAM[f].to_lower(), col("%d" % d, GOOD if d > Arsenal.dps(k, cb) * 1.03 else (BAD if d < Arsenal.dps(k, cb) * 0.97 else TXT))])))
		elif slot == "traje": var s: Dictionary = Arsenal.SUITS[k]; rich(v, col("CLASE · " + String(s["role"]), GOLD)); lab(v, s["d"], 13); _fx(v, s["fx"], Arsenal.suit_k(k)); _aff(v, k, "+1 % de vida por rango; pasivas ×1,25 (R5) y ×1,5 (R10)")
		elif slot in CS:
			if k != "" and slot != "look": lab(v, "«%s»" % Cosm.def(k)["d"], 14)
			lab(v, "Solo cambia el aspecto; no da ventaja.", 13, DIM)
			if k != "" and k != "base":
				head(v, "CÓMO SE CONSIGUE", GOOD if avail(k) else GOLD); lab(v, ("✔ " if avail(k) else "") + (Cosm.src(k) if not Cosm.need(k).is_empty() else String(Arsenal.LOOK_SRC.get(k, "Fabrica el traje " + String(Arsenal.SUITS.get("traje_" + k, {}).get("name", "")) + " en la Fundición"))) + ".", 14, GOOD if avail(k) else TXT)
				if not Cosm.need(k).is_empty(): var pr := Cosm.prog(Cosm.need(k)); if int(pr[1]) > 1: bar(v, minf(pr[0], pr[1]), pr[1], GOLD)
			var got := cands().filter(func(x): return x != "" and Arsenal.has_look(x) if slot == "look" else x != "" and Cosm.has(x)).size(); lab(v, "Tienes %d de %d." % [got, cands().size() - 1], 13, DIM)
		else: rich(v, col(Mods.RAR[int(r["rar"])], _col(k)) + (" · nivel de pieza %d" % int(r["tier"]) if r.has("tier") else "")); lab(v, String(r["desc"]), 13); _fx(v, r.get("fx", {}))
	if not slot in CS:
		head(v, "ESTADÍSTICAS FINALES" + (" · COMPARACIÓN" if cmp else ""))
		_stat(v, "Daño", float(a["dmg"]) * 100.0, float(b["dmg"]) * 100.0, "%d %%"); _stat(v, "Daño por segundo", Arsenal.dps(_wid(q), a) if _wid(q) != "" else 0.0, Arsenal.dps(_wid(tq), b) if _wid(tq) != "" else 0.0, "%d")
		for z in ROWS: _stat(v, z[0], float(a[z[1]]) * z[3], float(b[z[1]]) * z[3], z[2])
		var ks := {}; for s in [a["ms"], b["ms"]]: for x in s: ks[x] = true
		for x in Mods.STAT: if ks.has(x) and not x in ["hp", "dr", "regen", "spd", "crit", "dmg", "slot", "ftime"]: var pc: bool = x in Mods.PCT; _stat(v, Mods.STAT[x][0], float(a["ms"].get(x, 0.0)) * (100.0 if pc else 1.0), float(b["ms"].get(x, 0.0)) * (100.0 if pc else 1.0), "%d %%" if pc else "%.1f")
	var bb := HBoxContainer.new(); _inf.add_child(bb); var on: bool = k == cur() and (k != "" or slot in CS); var bt: Button
	if not avail(k) and slot in CS: var gt: Array = Cosm.goto(k) if not Cosm.need(k).is_empty() else _look_goto(k); bt = btn(bb, "▶ IR A CONSEGUIRLA", Vector2(0, 52), func(): go.emit(gt[0], gt[1]), 1, GOLD)
	elif not avail(k): bt = btn(bb, "⚒ VER EN LA FUNDICIÓN", Vector2(0, 52), func(): go.emit("fun", k), 1, COL["fun"])
	elif first(): bt = btn(bb, "¿SEGURO? TOCA OTRA VEZ" if conf else "ELEGIR COMO ARMA INICIAL", Vector2(0, 52), equip, 1, GOLD if conf else C)
	elif on and slot in ["prim", "traje"] + CS: bt = btn(bb, "✔ EN USO", Vector2(0, 52), func(): pass, 1); bt.disabled = true
	elif on: bt = btn(bb, "QUITAR", Vector2(0, 52), func(): Arsenal.equip(slot, "", ai); g.apply_gear(); sel = ""; done("Ranura libre"), 0)
	else: bt = btn(bb, "EQUIPAR", Vector2(0, 52), equip, 1); bt.disabled = k == "" and not slot in CS
	bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if slot in Arsenal.WSLOTS + ["traje"] and k != "" and avail(k) and not first(): btn(bb, "MODS", Vector2(92, 52), func(): go.emit("mod", "traje" if slot == "traje" else k), 0, COL["mod"])
func _look_goto(k: String) -> Array: return {"carmesi": ["fac", "alba"], "medianoche": ["fac", "archivo"], "marfil": ["fac", "ferrum"], "esmeralda": ["mer", "cat"], "nebular": ["mer", "cat"], "dorado": ["ret", "ach"], "vigia": ["nav", "tower"], "fractura": ["nav", "tower"], "infinito": ["nav", "tower"]}.get(k, ["fun", "traje_" + k])
func equip() -> void:
	if first():
		if WeaponDefs.is_variant(sel): return
		if not conf: conf = true; refresh(); return
		Profile.d["weapons"][sel] = true
	if not avail(sel): return
	if not Arsenal.equip(slot, sel, ai): toast("Esa arma es tu principal: elige otra principal antes", BAD); return
	if g.cur_wid != Arsenal.eq()["prim"]: g.set_class(Arsenal.eq()["prim"], true)
	g.apply_gear(); conf = false; done("%s equipado" % _nm(sel))
func _aff(v: Node, k: String, t: String) -> void:
	var s := Arsenal.span(k); var r := Arsenal.rank(k); head(v, "AFINIDAD · RANGO %d / %d" % [r, Arsenal.MAX_RANK], GOLD); bar(v, s[0], s[1], GOLD, Vector2(0, 8)); lab(v, ("Rango máximo" if r >= Arsenal.MAX_RANK else "%d / %d de experiencia" % [s[0], s[1]]) + " · " + t, 12, DIM)
func _fx(v: Node, f: Dictionary, k := 1.0) -> void: for x in f: lab(v, "◇ " + Mods.fx_text(x, float(f[x]) * (k if float(f[x]) > 0.0 else 1.0)), 13, GOOD if float(f[x]) > 0.0 else BAD)
func _meter(v: Node, n: String, x: float, mx: float) -> void:
	var h := HBoxContainer.new(); v.add_child(h); lab(h, n, 13).custom_minimum_size.x = 140; var b := bar(h, x, mx, C, Vector2(0, 9)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var l := lab(h, "%.1f" % x if mx < 20.0 else str(int(x)), 14, Color.WHITE, true); l.custom_minimum_size.x = 52; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
func _stat(v: Node, n: String, a: float, b: float, f: String) -> void:
	var h := HBoxContainer.new(); v.add_child(h); lab(h, n, 13, DIM.lightened(0.25)).size_flags_horizontal = Control.SIZE_EXPAND_FILL; var d := b - a; var ch := absf(d) > 0.049
	var l := lab(h, (f % b) + ("  %s %s" % ["▲" if d > 0.0 else "▼", f % absf(d)] if ch else ""), 13, (GOOD if d > 0.0 else BAD) if ch else TXT, ch); l.autowrap_mode = TextServer.AUTOWRAP_OFF
func _draw_pad() -> void:
	var s := _gl.size; var c := Vector2(s.x / 2.0, s.y - 26.0)
	for i in 3: _gl.draw_set_transform(c, 0.0, Vector2(1, 0.32)); _gl.draw_arc(Vector2.ZERO, 74.0 + 24.0 * i, _tt * (0.5 - 0.3 * i), _tt * (0.5 - 0.3 * i) + TAU * 0.78, 48, Color(C, 0.5 - 0.13 * i), 3.0)
	_gl.draw_circle(Vector2.ZERO, 70.0, Color(C, 0.08)); _gl.draw_set_transform(Vector2.ZERO)
	_gl.draw_colored_polygon(PackedVector2Array([c + Vector2(-70, 0), c + Vector2(70, 0), c + Vector2(118, -230), c + Vector2(-118, -230)]), Color(C, 0.035 + 0.01 * sin(_tt * 3.0)))
## El héroe con el arma y el aspecto que se están probando.
func _show() -> void:
	var q := trial(); _pv.material = HeroLook.material(Arsenal.look(q))
	if _cx == null: _cx = CosmFx.new(); _cx.demo = true; _cb = Control.new(); _cb.mouse_filter = Control.MOUSE_FILTER_IGNORE; _gl.add_child(_cb); _cx.remove_child(_cx._back); _cb.add_child(_cx._back); _pv.get_parent().add_child(_cx); _pv.get_parent().move_child(_cx, _pv.get_index() + 1)
	_cx.put(q["estela"], q["aura"])
var _cx: CosmFx; var _cb: Control
const TOP := {"sword": 24, "scythe": 32, "dagger": 51, "spear": 64}   # fila más alta que ocupa el arma en su hoja (224 px, pies en la 213): el tamaño se ajusta para que quepa entera
func _process(dt: float) -> void:
	super(dt); _gl.queue_redraw(); if _cx: var kz := (_gl.size.y + 5.0) / 145.0; for n in [_cx, _cx._back]: n.position = Vector2(_gl.size.x / 2.0, _gl.size.y - 26.0); n.scale = Vector2(kz, kz)
	if _hs == null: _hs = HeroSprites.new()
	var w := sel if slot in Arsenal.WSLOTS and sel != "" else _wid(Arsenal.eq()); var sk := HeroSprites.skin_of(w) if w != "" else ""; var rdy := w == "" or Packs.now("i_" + sk)
	var key := sk + "_combat_idle" if w != "" and rdy else "relaxed_idle"; _ld.visible = not rdy   # mientras llega su figura, desarmado (nunca con otra arma)
	if not _hs.ensure(key) or _gl.size.y < 50.0: return
	if key != _key:   # cada arma empieza de tres cuartos, que es donde mejor se ve
		_key = key; _t0 = _tt; var k := minf(1.9, (_gl.size.y - 10.0) / (213.0 - float(TOP.get(WeaponDefs.cls_of(w) if w != "" else "", 72))))
		_pv.offset_bottom = 11.0 * k - 5.0; _pv.offset_top = _gl.size.y + _pv.offset_bottom - 224.0 * k
	var fi := _hs.frame_at(key, (int((_tt - _t0) / 1.2) + 1) % 8 if _spin else _d, int(_tt * float(_hs.info(key)["fps"]))); _pv.texture = _hs.frames.get_frame_texture(fi[0], fi[1])
