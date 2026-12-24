class_name Items
extends RefCounted
## Catálogo único de todo lo que se puede poseer: nombre, categoría, rareza, descripción, cantidad y procedencia. Lo usan inventario, mercado, fundición y recompensas.
## Claves: id de arma o equipo, nombre de material, "item:<id>", "bp:<plano>", "mod:<id>", "cos:<id>".
const CATS := ["Armas", "Armaduras", "Planos", "Materiales", "Recursos raros", "Componentes", "Consumibles", "Modificaciones", "Especiales"]
## "LA REINA DE LA COLMENA" -> "La Reina de la Colmena"
static func nice(t: String) -> String:
	var o: Array = []
	for w in t.to_lower().split(" "): o.append(w if not o.is_empty() and w in ["de", "del", "la", "las", "el", "los", "y", "en", "a", "al"] else cap(w))
	return " ".join(o)
static func cap(t: String) -> String: return t.left(1).to_upper() + t.substr(1)
static var _all: Array = []
static func all() -> Array:
	if not _all.is_empty(): return _all
	for w in WeaponDefs.ordered():
		var r := Crafting.get_r(w); var v := WeaponDefs.def(w); _all.append({"k": w, "cat": "Armas", "name": r["name"], "ic": w, "rar": int(r["rar"]), "d": (String(v["desc"]) + " " + String(v["perk"]) + Talents.res_short(w)) if not v.is_empty() else String(r["desc"]).trim_prefix("Desbloquea el arma en la Armería: ")})
	for r in Crafting.RECIPES:
		if r["kind"] == "gear": _all.append({"k": r["id"], "cat": "Especiales" if r["slot"] == "dron" else "Armaduras", "name": r["name"], "ic": r["id"], "rar": int(r["rar"]), "d": Arsenal.SUITS[r["id"]]["d"] if Arsenal.SUITS.has(r["id"]) else r["desc"]})
		elif r["kind"] == "item": _all.append({"k": "item:" + r["id"], "cat": "Especiales" if r["id"] == "catalizador" else "Consumibles", "name": r["name"], "ic": r["id"], "rar": int(r["rar"]), "d": r["desc"]})
	for m in Mats.COL: _all.append({"k": m, "cat": "Componentes" if m in Mats.COMPS + Mats.BOTC else ("Recursos raros" if Mats.rar(m) >= 2 else "Materiales"), "name": m, "ic": m, "rar": Mats.rar(m), "d": Mats.DESC[m]})
	for r in Crafting.RECIPES: if r["bp"] != "": _all.append({"k": "bp:" + r["bp"], "cat": "Planos", "name": String(r["bp"]).trim_prefix("Plano: "), "ic": "bp:" + r["id"], "rar": int(r["rar"]), "d": "Permite fabricar: %s." % r["name"]})
	for m in Mods.DEF: _all.append({"k": "mod:" + m, "cat": "Modificaciones", "name": Mods.DEF[m]["name"], "ic": "m_" + String(Mods.DEF[m]["ic"]), "rar": int(Mods.DEF[m]["rar"]), "d": ""})
	for c in Arsenal.LOOKS: if not c in ["base", "bastion", "espectro", "arcanista"]: _all.append({"k": "cos:" + c, "cat": "Especiales", "name": "Apariencia: " + String(Arsenal.LOOKS[c]["name"]), "ic": "pintura", "rar": 2, "d": "Cambia los colores del traje en el Arsenal."})
	return _all
static var _ix := {}
static func info(k: String) -> Dictionary:
	if _ix.is_empty(): for e in all(): _ix[e["k"]] = e
	return _ix.get(k, _ix.get("item:" + k, {"k": k, "cat": "", "name": k, "ic": k, "rar": 0, "d": ""}))
static func desc(e: Dictionary) -> String: return Items.cap(Mods.text(String(e["k"]).substr(4))) + "." if String(e["k"]).begins_with("mod:") else String(e["d"])
static func count(k: String) -> int:
	Profile.load_p(); var id := k.substr(k.find(":") + 1)
	if k.begins_with("bp:"): return 1 if id in Profile.d["bps"] else 0
	if k.begins_with("mod:"): return Mods.copies(id)
	if k.begins_with("item:"): return int(Profile.d["items"].get(id, 0))
	if k.begins_with("cos:"): return 1 if id in Profile.d["cos"] else 0
	if Mats.COL.has(k): return int(Profile.d["mats"].get(k, 0))
	return 1 if Arsenal.has(k) or bool(Profile.d["gear"].get(k, false)) else 0
## De dónde sale: lista de textos. tag() resume si es comprable, fabricable o exclusivo de misión.
static func sources(k: String) -> Array:
	var id := k.substr(k.find(":") + 1); var o: Array = []
	if k.begins_with("bp:"): return Crafting.sources(id).map(func(t): return Items.cap(t))
	if k.begins_with("cos:"): return [Arsenal.LOOK_SRC[id]]
	if k.begins_with("mod:"):
		o.append(Items.cap(Mods.where(id))); for i in Loot.ops_with(k): o.append("Premio raro de «%s»" % Items.nice(String(MissionDefs.get_op(i)["name"])))
	elif Mats.COL.has(k):
		o.append(Items.cap(Mats.where(k))); k = "mat:" + k
	else: o.append("Fundición")
	if k == "item:catalizador": o.append("Jefes finales (20 %)")
	for q in Market.FIXED: if q[0] == k: o.append("Mercado (nivel %d)" % q[4])
	if Market.POOL.any(func(q): return q[0] == k) or k.begins_with("mod:"): o.append("Mercado (oferta rotatoria)")
	for f in Factions.L: for q in Factions.L[f]["shop"]: if q[0] == k: o.append("%s (rango %d)" % [Factions.L[f]["name"], q[4]])
	return o
static func tags(k: String) -> Array:
	var s := sources(k); var id := k.substr(k.find(":") + 1); var o: Array = []
	if s.any(func(t): return t.begins_with("Mercado")): o.append("COMPRABLE")
	if Factions.L.keys().any(func(f): return s.any(func(t): return t.begins_with(Factions.L[f]["name"]))): o.append("FACCIÓN")
	if Crafting.RECIPES.any(func(r): return r["id"] == id or (r["kind"] == "comp" and r["name"] == k)): o.append("FABRICABLE")
	if o.is_empty(): o.append("EXCLUSIVO DE MISIÓN")
	return o
