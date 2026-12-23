class_name Mods
extends RefCounted
## Sistema de mods: DATOS + reglas (el menú está en ui/hub/mods_term.gd). Cada arma y el traje tienen 8 huecos y una CAPACIDAD que crece con el nivel;
## cada mod ocupa coste base + rango. Se suben de rango con polvo de éter y créditos; los repetidos se desmontan en polvo.
## El catalizador (jefes finales / forja) aumenta para siempre la capacidad de un arma o del traje.
## fx = efecto POR RANGO (rango 0 = 1×). cat: traje | arma. req: "" (todas) | melee | gun. src: lugares donde cae ([] = en cualquiera).
const SLOTS := 8
const RAR := ["COMÚN", "POCO COMÚN", "RARO", "LEGENDARIO"]
const RCOL := [Color(0.75, 0.85, 0.9), Color(0.4, 0.9, 1.0), Color(1, 0.8, 0.35), Color(1, 0.45, 0.9)]
const DEF := {
	# ---- traje
	"vitalidad": {"name": "Vitalidad", "cat": "traje", "ic": "hp", "rar": 0, "cost": 2, "max": 5, "fx": {"hp": 0.08}, "d": "+%d %% de vida máxima", "src": []},
	"fibra": {"name": "Fibra Reforzada", "cat": "traje", "ic": "shield", "rar": 0, "cost": 3, "max": 5, "fx": {"dr": 0.025}, "d": "−%d %% de daño recibido", "src": []},
	"celeridad": {"name": "Celeridad", "cat": "traje", "ic": "speed", "rar": 1, "cost": 3, "max": 4, "fx": {"spd": 0.03}, "d": "+%d %% de velocidad", "src": []},
	"nanorreparacion": {"name": "Nanorreparación", "cat": "traje", "ic": "regen", "rar": 1, "cost": 4, "max": 4, "fx": {"regen": 0.4}, "d": "regenera %.1f PV por segundo", "src": []},
	"recolector": {"name": "Recolector", "cat": "traje", "ic": "loot", "rar": 1, "cost": 3, "max": 4, "fx": {"loot": 0.08}, "d": "+%d %% de probabilidad de botín", "src": []},
	"iman": {"name": "Imán de Botín", "cat": "traje", "ic": "magnet", "rar": 0, "cost": 1, "max": 3, "fx": {"mag": 1.5}, "d": "+%.1f m de radio de recogida", "src": []},
	"reflejos": {"name": "Reflejos", "cat": "traje", "ic": "dodge", "rar": 1, "cost": 3, "max": 4, "fx": {"dodge": 0.10}, "d": "−%d %% de espera entre esquivas", "src": []},
	"condensador": {"name": "Condensador", "cat": "traje", "ic": "ult", "rar": 1, "cost": 4, "max": 4, "fx": {"ultc": 0.12}, "d": "la ultimate se carga un %d %% más rápido", "src": []},
	"cosecha": {"name": "Cosecha Vital", "cat": "traje", "ic": "leech", "rar": 1, "cost": 4, "max": 4, "fx": {"okill": 2.0}, "d": "cada baja cura %d PV", "src": []},
	"espinas": {"name": "Coraza de Espinas", "cat": "traje", "ic": "thorn", "rar": 2, "cost": 4, "max": 4, "fx": {"thorn": 0.25}, "d": "devuelve el %d %% del daño cuerpo a cuerpo", "src": ["d6", "z3", "d11"]},
	"furia": {"name": "Último Recurso", "cat": "traje", "ic": "fury", "rar": 2, "cost": 5, "max": 4, "fx": {"fury": 0.08}, "d": "+%d %% de daño por debajo del 40 %% de vida", "src": ["d4", "d1", "d9", "z5", "d16"]},
	"segundo_aliento": {"name": "Segundo Aliento", "cat": "traje", "ic": "revive", "rar": 3, "cost": 7, "max": 3, "fx": {"revive": 0.15}, "d": "una vez por despliegue, revives con el %d %% de la vida", "src": ["d5", "z1", "z2", "d8", "z4", "d13"]},
	"canalizador": {"name": "Canalizador", "cat": "traje", "ic": "skcd", "rar": 1, "cost": 4, "max": 4, "fx": {"skcd": 0.05}, "d": "la habilidad se recarga un %d %% antes", "src": []},
	"maestria_hab": {"name": "Eco de Habilidad", "cat": "traje", "ic": "skill", "rar": 2, "cost": 5, "max": 4, "fx": {"skd": 0.12}, "d": "+%d %% de daño de la habilidad; la habilidad deja un eco que golpea", "src": ["d1", "d3", "z1", "z2", "z4", "d14"]},
	"fase": {"name": "Paso de Fase", "cat": "traje", "ic": "dodge", "rar": 2, "cost": 4, "max": 3, "fx": {"phase": 0.05}, "d": "la esquiva te hace intocable %.2f s más", "src": ["d2", "d6", "d10", "z6", "d12", "d18"]},
	"nucleo_dron": {"name": "Núcleo de Dron", "cat": "traje", "ic": "drone", "rar": 2, "cost": 4, "max": 4, "fx": {"dron": 0.12}, "d": "+%d %% de eficacia del compañero", "src": ["d3", "d4", "d9", "z5", "d13"]},
	"corazon_aguja": {"name": "Corazón de la Aguja", "cat": "traje", "ic": "shield", "rar": 3, "cost": 6, "max": 4, "fx": {"dr": 0.045}, "d": "−%d %% de daño recibido", "src": ["aguja"]},
	# ---- arma
	"filo": {"name": "Filo Calibrado", "cat": "arma", "ic": "dmg", "rar": 0, "cost": 3, "max": 5, "fx": {"dmg": 0.08}, "d": "+%d %% de daño", "src": []},
	"precision": {"name": "Precisión", "cat": "arma", "ic": "crit", "rar": 0, "cost": 3, "max": 4, "fx": {"crit": 0.03}, "d": "+%d %% de probabilidad de crítico", "src": []},
	"letalidad": {"name": "Letalidad", "cat": "arma", "ic": "critd", "rar": 1, "cost": 4, "max": 4, "fx": {"cdmg": 0.14}, "d": "+%d %% de daño crítico; el crítico salpica a los cercanos", "src": []},
	"cadencia": {"name": "Cadencia", "cat": "arma", "ic": "rate", "rar": 1, "cost": 4, "max": 4, "fx": {"aspd": 0.05}, "d": "+%d %% de velocidad de ataque", "src": []},
	"impulso": {"name": "Impulso Cinético", "cat": "arma", "ic": "kb", "rar": 0, "cost": 2, "max": 3, "fx": {"kb": 0.15}, "d": "+%d %% de empuje y aturdimiento; los remates sueltan una onda de choque", "src": []},
	"alcance": {"name": "Alcance Extendido", "cat": "arma", "ic": "range", "req": "melee", "rar": 1, "cost": 4, "max": 4, "fx": {"reach": 0.05}, "d": "+%d %% de alcance cuerpo a cuerpo; alarga la estela del arma", "src": []},
	"multidisparo": {"name": "Multidisparo", "cat": "arma", "ic": "multi", "req": "gun", "rar": 2, "cost": 5, "max": 4, "fx": {"multi": 0.12}, "d": "%d %% de probabilidad de un proyectil extra", "src": ["d3", "z1", "z2", "z3", "d16"]},
	"antialien": {"name": "Azote de la Colmena", "cat": "arma", "ic": "alien", "rar": 0, "cost": 3, "max": 4, "fx": {"v_alien": 0.09}, "d": "+%d %% de daño a acechadores", "src": []},
	"antimech": {"name": "Cortocircuito", "cat": "arma", "ic": "mech", "rar": 0, "cost": 3, "max": 4, "fx": {"v_mech": 0.09}, "d": "+%d %% de daño a centinelas", "src": []},
	"antigolem": {"name": "Rompecorazas", "cat": "arma", "ic": "golem", "rar": 1, "cost": 3, "max": 4, "fx": {"v_golem": 0.09}, "d": "+%d %% de daño a gólems", "src": []},
	"cazajefes": {"name": "Cazajefes", "cat": "arma", "ic": "boss", "rar": 2, "cost": 5, "max": 4, "fx": {"v_boss": 0.08}, "d": "+%d %% de daño a jefes y élites", "src": ["d2", "z1", "z2", "d7", "z3", "d13"]},
	"ejecucion": {"name": "Ejecución", "cat": "arma", "ic": "exec", "rar": 2, "cost": 4, "max": 4, "fx": {"exec": 0.12}, "d": "+%d %% de daño a enemigos por debajo del 30 %% de vida", "src": ["d2", "d7", "d11"]},
	"sobrecarga": {"name": "Sobrecarga", "cat": "arma", "ic": "ult", "rar": 2, "cost": 4, "max": 4, "fx": {"ultd": 0.10}, "d": "+%d %% de daño de la ultimate; la ultimate acaba con una onda extra", "src": ["d3", "d4", "d9", "z5", "d16"]},
	"carga_ignea": {"name": "Carga Ígnea", "cat": "arma", "ic": "fire", "rar": 2, "cost": 4, "max": 4, "fx": {"burn": 2.0}, "d": "quema %d PV por segundo durante 3 s; quien muere ardiendo prende a los demás", "src": ["d4", "d9", "z5", "d15"]},
	"criogenia": {"name": "Criogenia", "cat": "arma", "ic": "frost", "rar": 2, "cost": 4, "max": 4, "fx": {"slow": 0.08}, "d": "ralentiza un %d %% durante 2,5 s; el helado estalla en esquirlas al morir", "src": ["d5", "d8", "z4", "d14"]},
	"arco": {"name": "Arco Voltaico", "cat": "arma", "ic": "shock", "rar": 2, "cost": 5, "max": 4, "fx": {"chain": 0.10}, "d": "descarga el %d %% del daño a 2 enemigos cercanos", "src": ["d3", "d10"]},
	"corrosion": {"name": "Corrosión", "cat": "arma", "ic": "acid", "rar": 2, "cost": 4, "max": 4, "fx": {"corr": 0.05}, "d": "el objetivo recibe +%d %% de daño durante 4 s; los remates dejan un charco de ácido", "src": ["d6", "d8", "d15", "d17"]},
	"vampirismo": {"name": "Vampirismo", "cat": "arma", "ic": "leech", "rar": 2, "cost": 5, "max": 4, "fx": {"leech": 0.012}, "d": "roba el %.1f %% del daño como vida", "src": ["d1", "d10", "d12", "d17"]},
	"filo_igneo": {"name": "Filo Ígneo", "cat": "arma", "ic": "fire", "rar": 1, "cost": 4, "max": 4, "fx": {"e_fuego": 0.06}, "d": "añade un %d %% de daño de fuego; los remates lanzan una lengua de fuego que quema el suelo", "src": ["d4", "z1", "d9", "z3", "d11"]},
	"cortocircuito_estatico": {"name": "Carga Estática", "cat": "arma", "ic": "shock", "rar": 1, "cost": 4, "max": 4, "fx": {"e_rayo": 0.06}, "d": "añade un %d %% de daño de rayo; los remates sueltan un rayo que salta entre enemigos", "src": ["d3", "z2", "d18"]},
	"filo_glacial": {"name": "Filo Glacial", "cat": "arma", "ic": "frost", "rar": 1, "cost": 4, "max": 4, "fx": {"e_hielo": 0.06}, "d": "añade un %d %% de daño de hielo; los remates levantan púas de hielo", "src": ["d5", "z2", "d8", "z4", "d14"]},
	"onda_arcana": {"name": "Onda Arcana", "cat": "arma", "ic": "arc", "rar": 1, "cost": 4, "max": 4, "fx": {"e_arcano": 0.06}, "d": "añade un %d %% de daño arcano; los remates sueltan estrellas que buscan enemigos", "src": ["d2", "d6", "d10", "z6", "d17"]},
	"velo_sombrio": {"name": "Velo Sombrío", "cat": "arma", "ic": "dark", "rar": 1, "cost": 4, "max": 4, "fx": {"e_sombra": 0.06}, "d": "añade un %d %% de daño de sombra; una sombra repite tus remates", "src": ["d2", "z1", "d7", "d15"]},
	"explotador": {"name": "Explotar Debilidad", "cat": "arma", "ic": "weak", "rar": 2, "cost": 4, "max": 4, "fx": {"weak": 0.15}, "d": "las debilidades elementales pegan un %d %% más", "src": ["d1", "d5", "d7", "z6", "d18"]},
	"eco_aguja": {"name": "Eco de la Aguja", "cat": "arma", "ic": "skill", "rar": 3, "cost": 6, "max": 4, "fx": {"skd": 0.2}, "d": "+%d %% de daño de la habilidad; la habilidad deja un eco que golpea", "src": ["aguja"]},
	"foco_elemental": {"name": "Foco Elemental", "cat": "arma", "ic": "arc", "rar": 3, "cost": 6, "max": 4, "fx": {"el": 0.12}, "d": "+%d %% a todo el daño elemental añadido", "src": ["d6", "z1", "z2", "d10", "z6", "d18"]},
}
## Nombre de cada estadística en los menús y su grupo: [nombre, grupo]
const STAT := {"hp": ["Vida máxima", "Defensivas"], "dr": ["Reducción de daño", "Defensivas"], "regen": ["Regeneración (PV/s)", "Defensivas"], "thorn": ["Daño devuelto", "Defensivas"], "revive": ["Resurrección", "Defensivas"], "okill": ["Vida por baja", "Defensivas"], "leech": ["Robo de vida", "Defensivas"],
	"spd": ["Velocidad", "Movilidad"], "dodge": ["Recarga de esquiva", "Movilidad"], "phase": ["Fase de esquiva (s)", "Movilidad"], "loot": ["Botín", "Especiales"], "mag": ["Radio de recogida (m)", "Especiales"], "dron": ["Eficacia del dron", "Especiales"], "cap": ["Capacidad de mods", "Especiales"],
	"ultc": ["Carga de ultimate", "Habilidad"], "ultd": ["Daño de ultimate", "Habilidad"], "skcd": ["Recarga de habilidad", "Habilidad"], "skd": ["Daño de habilidad", "Habilidad"],
	"dmg": ["Daño", "Ofensivas"], "crit": ["Prob. de crítico", "Ofensivas"], "cdmg": ["Daño crítico", "Ofensivas"], "aspd": ["Velocidad de ataque", "Ofensivas"], "kb": ["Empuje", "Ofensivas"], "reach": ["Alcance", "Ofensivas"], "multi": ["Multidisparo", "Ofensivas"], "fury": ["Daño con poca vida", "Ofensivas"], "exec": ["Ejecución", "Ofensivas"],
	"v_alien": ["Daño a acechadores", "Ofensivas"], "v_mech": ["Daño a centinelas", "Ofensivas"], "v_golem": ["Daño a gólems", "Ofensivas"], "v_boss": ["Daño a jefes y élites", "Ofensivas"], "burn": ["Quemadura (PV/s)", "Elementales"], "slow": ["Ralentización", "Elementales"], "chain": ["Descarga en cadena", "Elementales"], "corr": ["Corrosión", "Elementales"],
	"e_fuego": ["Daño de fuego", "Elementales"], "e_rayo": ["Daño de rayo", "Elementales"], "e_hielo": ["Daño de hielo", "Elementales"], "e_arcano": ["Daño arcano", "Elementales"], "e_sombra": ["Daño de sombra", "Elementales"], "el": ["Potencia elemental", "Elementales"], "weak": ["Aprovechar debilidad", "Elementales"]}
const GROUPS := ["Ofensivas", "Defensivas", "Movilidad", "Habilidad", "Elementales", "Especiales"]
static func group(id: String) -> String: return STAT[DEF[id]["fx"].keys()[0]][1]
## Texto de una estadística con su valor («+12 % Daño»).
static func fx_text(k: String, v: float) -> String:
	var q := v * (100.0 if k in PCT else 1.0); var t := String.num(absf(q), 0 if absf(q) >= 10.0 or is_equal_approx(q, roundf(q)) else (2 if absf(q) < 1.0 else 1)).replace(".", ",")
	return "%s%s%s %s" % ["−" if q < 0.0 else "+", t, " %" if k in PCT else "", STAT[k][0] if STAT.has(k) else k]
const PCT := ["hp", "dr", "spd", "loot", "dodge", "ultc", "thorn", "fury", "revive", "dmg", "crit", "cdmg", "aspd", "kb", "reach", "multi", "v_alien", "v_mech", "v_golem", "v_boss", "exec", "ultd", "slow", "chain", "corr", "leech", "skcd", "skd", "dron", "el", "weak", "e_fuego", "e_rayo", "e_hielo", "e_arcano", "e_sombra"]

static func _d() -> Dictionary: Profile.load_p(); return Profile.d
static func owned(id: String) -> bool: return _d()["mods"].has(id)
static func rank(id: String) -> int: return int(_d()["mods"][id]["r"]) if owned(id) else 0
static func copies(id: String) -> int: return int(_d()["mods"][id]["n"]) if owned(id) else 0
static func add(id: String) -> void:
	if not DEF.has(id): return
	if owned(id): _d()["mods"][id]["n"] = copies(id) + 1
	else: _d()["mods"][id] = {"r": 0, "n": 1}
## Los contenedores son "traje" o el id de un arma. Solo admiten mods de su categoría (y tipo: cuerpo a cuerpo / a distancia).
static func fits(id: String, box: String) -> bool:
	var m: Dictionary = DEF[id]
	if box == "traje": return m["cat"] == "traje"
	if m["cat"] != "arma": return false
	var q: String = m.get("req", ""); var gun := WeaponDefs.cls_of(box) == "pistol"
	return q == "" or (q == "gun") == gun
static func loadout(box: String) -> Array:
	if box == "": return []
	if not _d()["loadout"].has(box): _d()["loadout"][box] = []
	return _d()["loadout"][box]
static func cost(id: String) -> int: return int(DEF[id]["cost"]) + rank(id)
static func used(box: String) -> int:
	var n := 0
	for id in loadout(box): n += cost(id)
	return n
static func has_cat(box: String) -> bool: return bool(_d()["cat"].get(box, false))
static func capacity(box: String) -> int: return int((10 + 2 * Profile.level() + Arsenal.mastery() + int(Research.fx().get("cap", 0))) * (1.5 if has_cat(box) else 1.0))
static func can_equip(id: String, box: String) -> bool:
	var l := loadout(box); return owned(id) and fits(id, box) and not id in l and l.size() < SLOTS and used(box) + cost(id) <= capacity(box)
static func equip(id: String, box: String) -> bool:
	if not can_equip(id, box): return false
	loadout(box).append(id); Profile.save(); return true
static func unequip(id: String, box: String) -> void: loadout(box).erase(id); Profile.save()
static func up_cost(id: String) -> Array:   # [polvo, créditos] del siguiente rango
	var k := (int(DEF[id]["rar"]) + 1) * int(pow(2, rank(id))); return [10 * k, 40 * k]
static func can_up(id: String) -> bool:
	if not owned(id) or rank(id) >= int(DEF[id]["max"]): return false
	var c := up_cost(id)
	if int(_d()["dust"]) < c[0] or int(_d()["cr"]) < c[1]: return false
	for b in _d()["loadout"]: if id in _d()["loadout"][b] and used(b) + 1 > capacity(b): return false   # no puede dejar un equipo por encima de su capacidad
	return true
static func any_up() -> bool: return _d()["mods"].keys().any(func(m): return DEF.has(m) and can_up(m))
static func up(id: String) -> bool:
	if not can_up(id): return false
	var c := up_cost(id); _d()["dust"] = int(_d()["dust"]) - c[0]; _d()["cr"] = int(_d()["cr"]) - c[1]; _d()["mods"][id]["r"] = rank(id) + 1; Track.add("mod_up"); Profile.save(); return true
static func scrap_value(id: String) -> int: return 15 * (int(DEF[id]["rar"]) + 1)
## Desmonta las copias repetidas (siempre se conserva una).
static func scrap(id: String) -> int:
	var n := copies(id) - 1
	if n <= 0: return 0
	_d()["mods"][id]["n"] = 1; _d()["dust"] = int(_d()["dust"]) + n * scrap_value(id); Profile.save(); return n * scrap_value(id)
static func use_cat(box: String) -> bool:
	if has_cat(box) or int(_d()["items"].get("catalizador", 0)) <= 0: return false
	_d()["items"]["catalizador"] = int(_d()["items"]["catalizador"]) - 1; _d()["cat"][box] = true; Profile.save(); return true

static func text(id: String, r := -1) -> String:
	var m: Dictionary = DEF[id]; var k: String = m["fx"].keys()[0]; var v: float = float(m["fx"][k]) * ((rank(id) if r < 0 else r) + 1) * (100.0 if k in PCT else 1.0)
	return String(m["d"]) % (v if "%." in String(m["d"]) else roundi(v))
static func where(id: String) -> String:
	var s: Array = DEF[id]["src"]
	return "cualquier enemigo, élite o cofre" if s.is_empty() else ", ".join(s.map(func(q): return Mats.SRC[q]["name"] if Mats.SRC.has(q) else "La Aguja (piso %d)" % (10 if id == "eco_aguja" else 20)))
## Suma de efectos del traje + el arma `wid`.
static func stats(wid: String) -> Dictionary:
	var o := {}
	for box in ["traje", wid]:
		for id in loadout(box):
			if not owned(id) or not DEF.has(id): continue
			for k in DEF[id]["fx"]: o[k] = float(o.get(k, 0.0)) + float(DEF[id]["fx"][k]) * (rank(id) + 1)
	return o
## Configuraciones de mods guardadas por contenedor (3 por arma y traje).
static func presets(box: String) -> Array:
	if not _d()["mpre"].has(box): _d()["mpre"][box] = [[], [], []]
	return _d()["mpre"][box]
static func save_preset(box: String, i: int) -> void: presets(box)[i] = loadout(box).duplicate(); Profile.save()
static func load_preset(box: String, i: int) -> bool:
	if presets(box)[i].is_empty(): return false
	loadout(box).clear()
	for id in presets(box)[i]: if can_equip(id, box): loadout(box).append(id)
	Profile.save(); return true
## Mod al azar del lugar actual: los exclusivos de ese lugar pesan más; `boss` descarta los comunes.
static func roll(src: String, boss := false) -> String:
	var tot := 0.0; var w := {}
	for id in DEF:
		var m: Dictionary = DEF[id]; var loc: bool = src in m["src"]
		if (not m["src"].is_empty() and not loc) or (boss and int(m["rar"]) == 0): continue
		var q: float = [10.0, 6.0, 1.6, 0.5][int(m["rar"])] * (2.5 if loc else 1.0) * (2.5 if boss and int(m["rar"]) >= 2 else 1.0)
		if not owned(id): q *= 1.8   # favorece los que aún no tienes
		w[id] = q; tot += q
	var r := randf() * tot
	for id in w:
		r -= w[id]
		if r <= 0.0: return id
	return "filo"
