class_name Arsenal
extends RefCounted
## Equipamiento del jugador (Profile.d["eq"]) y cálculo ÚNICO de estadísticas finales (compute): lo usan el combate (game.apply_gear) y el menú (comparaciones).
## Ranuras: prim (cualquier arma), sec, mel (se cambian en plena misión), coraza, arma (acople), acc ×3, traje, dron y look (apariencia).
const SEC := ["pistol", "whip", "dagger"]; const MEL := ["sword", "scythe", "spear", "whip", "dagger"]
const WSLOTS := ["prim", "sec", "mel"]
const SLOT_NAME := {"prim": "Arma principal", "sec": "Arma secundaria", "mel": "Cuerpo a cuerpo", "traje": "Traje", "coraza": "Armadura", "arma": "Acople de arma", "acc": "Accesorio", "dron": "Compañero", "look": "Colores del traje", "estela": "Estela", "aura": "Aura"}
const MAX_RANK := 10
## Trajes = clases del protagonista: pasivas propias que crecen con su rango (×1,25 a rango 5 y ×1,5 a rango 10).
const SUITS := {
	"traje_eclipse": {"name": "Eclipse", "role": "EQUILIBRIO", "look": "base", "fx": {"ultc": 0.15, "skcd": 0.05}, "d": "El traje original. Canaliza la energía del eclipse: la ultimate se carga antes."},
	"traje_bastion": {"name": "Bastión", "role": "TANQUE", "look": "bastion", "fx": {"hp": 0.25, "dr": 0.10, "kb": 0.20, "spd": -0.05}, "d": "Armazón de asedio de la Guardia del Alba. Resiste en primera línea a costa de algo de velocidad."},
	"traje_espectro": {"name": "Espectro", "role": "ASESINO", "look": "espectro", "fx": {"spd": 0.08, "crit": 0.08, "dodge": 0.15, "hp": -0.10}, "d": "Tejido de sombra hallado en la Cripta. Rápido y letal, pero frágil."},
	"traje_arcanista": {"name": "Arcanista", "role": "ELEMENTAL", "look": "arcanista", "fx": {"el": 0.35, "skcd": 0.20, "hp": -0.05}, "d": "Vestidura ritual del Archivo Velado. Potencia todo el daño elemental y las habilidades."}}
## Apariencias: color de la tela (suit) y su brillo (k), de los ribetes (trim) y de las luces (glow). Solo cambian el aspecto (HeroLook).
const LOOKS := {
	"base": {"name": "Original", "suit": Color(0.85, 0.85, 0.9), "arm": Color(1, 1, 1), "trim": Color(1, 0.72, 0.14), "glow": Color(0.27, 0.92, 0.93)},
	"bastion": {"name": "Acero del Alba", "suit": Color(0.72, 0.82, 0.95), "arm": Color(0.62, 0.74, 0.92), "trim": Color(1, 0.55, 0.15), "glow": Color(1, 0.7, 0.3)},
	"espectro": {"name": "Noche Umbral", "suit": Color(0.62, 0.45, 1), "arm": Color(0.36, 0.32, 0.46), "trim": Color(0.75, 0.35, 1), "glow": Color(0.9, 0.35, 1)},
	"arcanista": {"name": "Oro Ritual", "suit": Color(1, 0.93, 0.8), "arm": Color(1, 0.97, 0.9), "trim": Color(1, 0.78, 0.25), "glow": Color(0.85, 0.5, 1)},
	"carmesi": {"name": "Carmesí", "suit": Color(1, 0.28, 0.3), "arm": Color(0.3, 0.27, 0.3), "trim": Color(1, 0.8, 0.4), "glow": Color(1, 0.45, 0.35)},
	"esmeralda": {"name": "Esmeralda", "suit": Color(0.25, 0.95, 0.6), "arm": Color(0.9, 0.98, 0.86), "trim": Color(0.9, 1, 0.5), "glow": Color(0.4, 1, 0.5)},
	"medianoche": {"name": "Medianoche", "suit": Color(0.3, 0.45, 1), "arm": Color(0.5, 0.62, 0.86), "trim": Color(0.6, 0.85, 1), "glow": Color(0.35, 0.7, 1)},
	"marfil": {"name": "Marfil", "suit": Color(1, 0.98, 0.94), "arm": Color(1, 1, 1), "trim": Color(0.4, 0.9, 0.85), "glow": Color(0.3, 1, 0.85)},
	"dorado": {"name": "Leyenda Dorada", "suit": Color(1, 0.72, 0.25), "arm": Color(1, 0.84, 0.42), "trim": Color(1, 0.95, 0.7), "glow": Color(1, 0.9, 0.45)},
	"nebular": {"name": "Nebular", "suit": Color(0.75, 0.35, 0.95), "arm": Color(0.62, 0.5, 0.8), "trim": Color(0.5, 0.95, 1), "glow": Color(1, 0.5, 0.9)},
	"vigia": {"name": "Vigía de la Aguja", "suit": Color(0.5, 0.9, 0.85), "arm": Color(0.86, 0.93, 0.92), "trim": Color(1, 0.6, 0.35), "glow": Color(1, 0.45, 0.3)},
	"fractura": {"name": "Fractura", "suit": Color(0.32, 0.3, 0.38), "arm": Color(0.34, 0.35, 0.42), "trim": Color(1, 0.35, 0.6), "glow": Color(0.35, 1, 0.95)},
	"infinito": {"name": "Sin fin", "suit": Color(0.95, 0.9, 1), "arm": Color(0.92, 0.9, 1), "trim": Color(0.65, 0.45, 1), "glow": Color(0.75, 1, 0.55)},
	"capitan": {"name": "Capitán del Alba", "suit": Color(1, 0.5, 0.2), "arm": Color(1, 0.97, 0.92), "trim": Color(1, 0.96, 0.88), "glow": Color(1, 0.86, 0.4)},
	"archivera": {"name": "Archivo", "suit": Color(0.55, 0.42, 0.85), "arm": Color(0.86, 0.84, 0.98), "trim": Color(0.9, 0.9, 1), "glow": Color(0.85, 0.6, 1)},
	"caravana": {"name": "Velas de Sahir", "suit": Color(0.95, 0.72, 0.36), "arm": Color(1, 0.93, 0.8), "trim": Color(0.25, 0.85, 0.8), "glow": Color(0.4, 1, 0.9)},
	"boreal": {"name": "Abrigo Boreal", "suit": Color(0.32, 0.62, 1), "arm": Color(0.93, 0.98, 1), "trim": Color(0.96, 0.99, 1), "glow": Color(1, 0.7, 0.3)},
	"maestro": {"name": "Mandil de maestro", "suit": Color(0.72, 0.4, 0.24), "arm": Color(0.62, 0.6, 0.62), "trim": Color(0.8, 0.82, 0.88), "glow": Color(1, 0.55, 0.15)},
	"jardinera": {"name": "Pétalo eterno", "suit": Color(1, 0.72, 0.88), "arm": Color(1, 0.95, 0.98), "trim": Color(1, 0.84, 0.4), "glow": Color(0.45, 0.9, 1)},
	"septimo": {"name": "El séptimo", "suit": Color(0.96, 0.95, 1), "arm": Color(1, 0.9, 0.62), "trim": Color(1, 0.78, 0.2), "glow": Color(1, 0.85, 0.35)},
	"lunar": {"name": "Dieciocho lunas", "suit": Color(0.6, 0.66, 0.78), "arm": Color(0.74, 0.8, 0.92), "trim": Color(0.9, 0.96, 1), "glow": Color(0.65, 0.85, 1)},
	"impecable": {"name": "Impecable", "suit": Color(0.16, 0.15, 0.2), "arm": Color(0.26, 0.25, 0.3), "trim": Color(1, 0.2, 0.32), "glow": Color(1, 0.95, 0.95)}}
const LOOK_SRC := {"carmesi": "Guardia del Alba · rango 3", "medianoche": "Archivo Velado · rango 3", "marfil": "Gremio Ferrum · rango 3", "esmeralda": "Mercado", "nebular": "Mercado", "dorado": "Logro «Maestro de armas»", "vigia": "La Aguja · piso 5", "fractura": "La Aguja · piso 15", "infinito": "La Aguja · piso 30"}

static func eq() -> Dictionary: Profile.load_p(); return Profile.d["eq"]
static func fresh() -> Dictionary: return {"prim": "", "sec": "", "mel": "", "coraza": "", "arma": "", "acc": ["", "", ""], "traje": "traje_eclipse", "dron": "", "look": "", "estela": "", "aura": ""}
static func has(wid: String) -> bool: return bool(Profile.d["weapons"].get(wid, false))
## Arma utilizable: fabricada, o cualquiera en modo pruebas (sin tocar el inventario).
static func usable(wid: String) -> bool: Profile.load_p(); return has(wid) or Profile.test()
static func has_gear(id: String) -> bool: return id == "traje_eclipse" or bool(Profile.d["gear"].get(id, false)) or (Profile.test() and SUITS.has(id))
static func fits(wid: String, slot: String) -> bool: return slot == "prim" or WeaponDefs.cls_of(wid) in (SEC if slot == "sec" else MEL)
static func has_look(id: String) -> bool: return (Cosm.LOOK_NEED.has(id) and Cosm.met(Cosm.LOOK_NEED[id])) or id in ["", "base"] or id in Profile.d["cos"] or Profile.test() or (LOOKS.has(id) and SUITS.has("traje_" + id) and has_gear("traje_" + id))
static func look(e := {}) -> String:
	var q: Dictionary = e if not e.is_empty() else eq(); return q["look"] if q["look"] != "" else String(SUITS[q["traje"]]["look"])

## Equipa `id` en una ranura ("" = quitar). Un arma no puede ocupar dos ranuras: si ya estaba en otra, la libera. Devuelve si se pudo.
static func equip(slot: String, id: String, i := 0, e := {}) -> bool:
	var q: Dictionary = e if not e.is_empty() else eq(); var real := e.is_empty()
	match slot:
		"prim", "sec", "mel":
			if id == "" and slot == "prim": return false
			if id != "" and (not usable(id) or not fits(id, slot)): return false
			if slot != "prim" and id != "" and q["prim"] == id and q[slot] == "": return false   # la principal no puede quedarse vacía
			for s in WSLOTS: if s != slot and q[s] == id and id != "": q[s] = q[slot] if q[slot] != "" and fits(q[slot], s) else ""
			q[slot] = id
		"acc":
			if id != "" and (not has_gear(id) or not id in Crafting.of_slot("acc")): return false
			for k in 3: if q["acc"][k] == id: q["acc"][k] = ""
			q["acc"][clampi(i, 0, 2)] = id
		"traje": if not SUITS.has(id) or not has_gear(id): return false
		"look": if not has_look(id): return false
		"estela": if id != "" and not (Cosm.TRAIL.has(id) and Cosm.has(id)): return false
		"aura": if id != "" and not (Cosm.AURA.has(id) and Cosm.has(id)): return false
		_: if id != "" and (not has_gear(id) or not id in Crafting.of_slot(slot)): return false
	if not slot in WSLOTS and slot != "acc": q[slot] = id
	if real: Profile.save()
	return true
## Deja en las ranuras solo lo que se puede usar (partidas antiguas, fin del modo pruebas).
static func sanitize() -> void:
	var q := eq()
	for s in WSLOTS: if q[s] != "" and not usable(q[s]): q[s] = ""
	if q["prim"] == "" and not Profile.d["weapons"].is_empty():
		q["prim"] = Profile.d["weapons"].keys()[0]
		for s in ["sec", "mel"]: if q[s] == q["prim"]: q[s] = ""
	if not has_gear(q["traje"]): q["traje"] = "traje_eclipse"
	if not has_look(q["look"]): q["look"] = ""
	for s in ["estela", "aura"]: if q[s] != "" and (Cosm.def(q[s]).is_empty() or not Cosm.has(q[s])): q[s] = ""
## Al fabricar una pieza se coloca sola si mejora lo que llevas o hay hueco.
static func auto(r: Dictionary) -> void:
	var s: String = r.get("slot", ""); var q := eq()
	if s == "acc":
		var k: int = q["acc"].find(""); if k >= 0 and not r["id"] in q["acc"]: q["acc"][k] = r["id"]
	elif s in ["coraza", "arma", "dron"]:
		if q[s] == "" or int(r.get("tier", 1)) > int(Crafting.get_r(q[s]).get("tier", 0)): q[s] = r["id"]

# ---------------------------------------------------------------- experiencia y maestría
static func xp(id: String) -> int: Profile.load_p(); return int(Profile.d["wxp"].get(id, 0))
static func rank(id: String) -> int: return mini(MAX_RANK, int(sqrt(xp(id) / 60.0)))
static func span(id: String) -> Array: var r := rank(id); var a := 60 * r * r; return [xp(id) - a, 60 * (r + 1) * (r + 1) - a] if r < MAX_RANK else [1, 1]
static func gain(wid: String, n: int) -> void:
	var cl := WeaponDefs.cls_of(wid); var p0 := Talents.points(cl)
	for id in [wid, eq()["traje"]]:
		var r0 := rank(id); Profile.d["wxp"][id] = xp(id) + n
		if rank(id) > r0 and Pickup.feed.is_valid(): Pickup.feed.call("%s · rango %d" % [name_of(id), rank(id)], Color(1, 0.9, 0.45), id)
	if Talents.points(cl) > p0 and Pickup.feed.is_valid(): Pickup.feed.call("Punto de talento · %s" % Talents.NAME[cl], Color(0.8, 0.7, 1), "t_tal")
	Profile.touch()
static func name_of(id: String) -> String: return "Traje " + String(SUITS[id]["name"]) if SUITS.has(id) else String(Crafting.get_r(id).get("name", id))
## Nivel de maestría: un nivel por cada 4 rangos sumados entre armas y trajes. Da +1 de capacidad de mods y abre recetas avanzadas.
static func ranks() -> int: Profile.load_p(); return Profile.d["wxp"].keys().reduce(func(a, id): return a + rank(id), 0)
static func mastery() -> int: return mini(30, ranks() / 4)

# ---------------------------------------------------------------- estadísticas
static func suit_k(id: String) -> float: var r := rank(id); return 1.5 if r >= 10 else (1.25 if r >= 5 else 1.0)
## Efectos de todas las piezas equipadas (sin mods ni investigación).
static func gear_fx(e := {}) -> Dictionary:
	var q: Dictionary = e if not e.is_empty() else eq(); var b := {"dmg": 0.0, "hp": 0.0, "dr": 0.0, "spd": 0.0, "regen": 0.0, "ultc": 0.0}
	for id in [q["coraza"], q["arma"], q["dron"]] + q["acc"]: if id != "": for k in Crafting.get_r(id).get("fx", {}): b[k] = float(b.get(k, 0.0)) + float(Crafting.get_r(id)["fx"][k])
	return b
## Estadísticas finales con el arma `wid` y el equipo `e`: {hp, dmg, spd, dr, regen, crit, el, rank, ms}. ms = todo lo que leen el combate y los mods.
static func compute(wid: String, e := {}) -> Dictionary:
	var q: Dictionary = e if not e.is_empty() else eq(); var ms := Mods.stats(wid); var su: String = q["traje"]; var add := func(f: Dictionary, k: float) -> void:
		for x in f: ms[x] = float(ms.get(x, 0.0)) + float(f[x]) * (k if float(f[x]) > 0.0 else 1.0)
	var drm := 1.0 - float(ms.get("dr", 0.0)); ms.erase("dr")   # las reducciones de daño se multiplican, no se suman
	for f in [gear_fx(q), SUITS[su]["fx"], Research.fx(), Bond.fx(), WeaponDefs.def(wid).get("fx", {}), Rules.ms()]:
		drm *= 1.0 - float(f.get("dr", 0.0)); add.call(f, suit_k(su) if f == SUITS[su]["fx"] else 1.0); ms.erase("dr")
	var wv := WeaponDefs.def(wid); var o := {"ms": ms, "wv": wv, "rank": rank(wid) if wid != "" else 0, "el": String(wv.get("el", "fisico"))}
	o["hp"] = 100.0 * Profile.hp_mul() * (1.0 + float(ms.get("hp", 0.0)) + 0.01 * rank(su)); o["dr"] = minf(0.6, 1.0 - drm); o["regen"] = float(ms.get("regen", 0.0)); o["spd"] = 1.0 + float(ms.get("spd", 0.0))
	o["dmg"] = Profile.power() * (1.0 + float(ms.get("dmg", 0.0))) * float(wv.get("dmg", 1.0)) * (1.0 + 0.015 * int(o["rank"])); o["crit"] = float(wv.get("crit", 0.0)) + float(ms.get("crit", 0.0))
	if Rules.cls != "" and wid != "" and Rules.cls == WeaponDefs.cls_of(wid): o["dmg"] *= 1.35
	for k in ms.keys(): if absf(float(ms[k])) < 0.0001: ms.erase(k)
	return o
## Daño por segundo aproximado del combo ligero contra una familia (con críticos y elementos).
static func dps(wid: String, c: Dictionary, fam := "") -> float:
	var cls := WeaponDefs.cls_of(wid); var dmg := 0.0; var dur := 0.0
	var sk := HeroSprites.skin_of(wid); if not Styles.has(sk): sk = ""
	var n := Styles.combo(sk) if sk != "" else 5
	for i in n: var k := ("p%d" if cls == "pistol" and sk == "" else "l%d") % (i + 1); dmg += CombatData.total(cls, k, sk); dur += float(CombatData.atk(cls, k, sk)["can"])
	var ms: Dictionary = c["ms"]; var cr := clampf(CombatData.CRIT_CHANCE + float(c["crit"]), 0.0, 1.0)
	return dmg / dur * Styles.shown(sk) * (1.0 + float(ms.get("aspd", 0.0))) * float(c["dmg"]) * (1.0 + cr * (CombatData.CRIT_MULT + float(ms.get("cdmg", 0.0)) - 1.0)) * (El.mult(fam, c["el"], ms) + float(ms.get("v_" + fam, 0.0)))

# ---------------------------------------------------------------- configuraciones guardadas (equipo + mods del traje y de sus armas)
static func presets() -> Array: Profile.load_p(); return Profile.d["presets"]
static func save_preset(i: int, nm := "") -> void:
	while presets().size() <= i: presets().append({})
	var q := eq(); var l := {"traje": Mods.loadout("traje").duplicate()}
	for s in WSLOTS: if q[s] != "": l[q[s]] = Mods.loadout(q[s]).duplicate()
	presets()[i] = {"name": nm if nm != "" else "Configuración %d" % (i + 1), "eq": q.duplicate(true), "mods": l}; Profile.save()
static func load_preset(i: int) -> bool:
	if i >= presets().size() or presets()[i].is_empty(): return false
	var p: Dictionary = presets()[i]; var q: Dictionary = fresh(); q.merge(p["eq"].duplicate(true), true)
	for s in WSLOTS: if q[s] != "" and not usable(q[s]): q[s] = eq()[s]
	for s in ["coraza", "arma", "traje", "dron"]: if q[s] != "" and not has_gear(q[s]): q[s] = eq()[s]
	for k in 3: if q["acc"][k] != "" and not has_gear(q["acc"][k]): q["acc"][k] = ""
	Profile.d["eq"] = q
	for box in p["mods"]:
		Profile.d["loadout"][box] = []
		for m in p["mods"][box]: if Mods.can_equip(m, box): Mods.loadout(box).append(m)
	Profile.save(); return true
