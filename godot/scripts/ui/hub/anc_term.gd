class_name AncTerm
extends Term
## Artefacto de la Cripta: seis tecnologías ancestrales, una por mundo. Cada una exige tener expuesta en la nave la reliquia de ese mundo (reglas en Ship.anc_*).
var sel := "a1"; var _g: Container; var _inf: VBoxContainer
func _build() -> void: var p := panel(body, "SEIS PREGUNTAS SIN HACER"); lab(p, "El artefacto responde a las reliquias que tienes cerca. Expón una en la nave y pregúntale por ella.", 13, DIM); _g = scroll(p, true); _inf = panel(body, "", 390.0)
func pick(a: String) -> void: sel = a; refresh()
func refresh() -> void:
	wipe(_g); wipe(_inf); var dn: Array = Ship.d()["anc"]
	for a in Ship.ANC:
		var q: Dictionary = Ship.ANC[a]; var on: bool = a in dn; var id := "re_z%d" % (int(q["z"]) + 1); var here := Ship.placed(Ship.lay(), id) > 0; var c: Color = GOLD if on else (C if here else DIM)
		var t := tile(_g, " ", pick.bind(a), Vector2(196, 176), {"nm": q["n"], "sel": a == sel, "c": c, "ok": on, "foot": "ACTIVA" if on else ("RESPONDE" if here else "FALTA SU RELIQUIA"), "footc": c}); var th := ShipThumb.make(id, Vector2(180, 118)); th.position = Vector2(8, 6); th.modulate = Color.WHITE if here or on else Color(0.10, 0.08, 0.18); t.add_child(th)
	var q: Dictionary = Ship.ANC[sel]; var v := scroll(_inf); lab(v, q["n"], 21, C, true); lab(v, "«" + ShipCat.RELT[int(q["z"])] + "»", 14, DIM); head(v, "MEJORA PERMANENTE"); lab(v, "◇ " + q["ft"], 16, GOOD, true); var on: bool = sel in dn; var e := Ship.anc_why(sel)
	if not on: head(v, "RELIQUIA"); var re: String = ShipCat.ZOBJ[int(q["z"])][1]; var ok := Ship.placed(Ship.lay(), "re_z%d" % (int(q["z"]) + 1)) > 0; rich(v, "%s %s" % [col("✔" if ok else "✖", GOOD if ok else BAD), re + (" expuesta" if ok else ": se gana con 7 operaciones en su mundo y se coloca desde CONSTRUIR")]); head(v, "COSTE"); costs(v, ShipCat.cost(q["cost"]), q["cr"])
	var b := btn(_inf, "✔ TECNOLOGÍA ACTIVA" if on else "PREGUNTAR AL ARTEFACTO", Vector2(0, 54), ask, 1, GOOD if on else C); b.disabled = on or e != ""
	if not on and e != "": lab(_inf, e, 13, BAD)
func ask() -> void:
	var e := Ship.anc_do(sel)
	if e != "": toast(e, BAD); return
	if g: g.apply_gear()
	_sfx("sello"); done("%s: %s" % [Ship.ANC[sel]["n"], Ship.ANC[sel]["ft"]])
