class_name Track
extends RefCounted
## Registro central de lo que hace el jugador: contadores en Profile.d["st"] (clave -> total). De aquí leen desafíos, contratos de facción, logros y códice.
## Claves: kill, kill:<familia>, kill:elite, kill:boss, kill:<tipo>, kill:w:<clase>, kill:e:<elemento>, op, op:<etapa>, op:tier<n>, op:S, dun, dun:<id>, craft, craft:<tipo>, vein, chest, research, buy, mod_up, event, free_boss, mat:<nombre>
static func add(k: String, n := 1) -> void:
	Profile.load_p(); var s: Dictionary = Profile.d["st"]; s[k] = int(s.get(k, 0)) + n; Profile.touch()
static func n(k: String) -> int: Profile.load_p(); return int(Profile.d["st"].get(k, 0))

## Baja de un enemigo: contadores + experiencia de equipo (arma en uso y traje).
static func kill(e: Node, wid: String, el := "fisico") -> void:
	add("kill"); add("kill:" + e.fam()); add("kill:e:" + el)
	if e.kind != e.fam(): add("kill:" + e.kind)
	if e.boss: add("kill:boss")
	elif e.elite: add("kill:elite")
	if wid != "": add("kill:w:" + WeaponDefs.cls_of(wid)); Arsenal.gain(wid, 60 if e.boss else (15 if e.elite or e.fam() == "golem" else 5))

## Operación o mazmorra superada.
static func op_done(op: Dictionary, tier: int, rank: String, secs: float) -> void:
	add("op"); for t in range(0, tier + 1): add("op:tier%d" % t)
	if rank == "S": add("op:S")
	if op.get("dun", false): add("dun"); add("dun:" + String(op["id"]))
	if op.has("rules"): add("tower" if op.has("tower") else "daily")
	elif op.get("rnd", false): add("contract")
	var seen := {}
	for s in op["stages"]: if not seen.has(s["k"]) and s["k"] != "extract": seen[s["k"]] = true; add("op:" + String(s["k"]))
	if secs < float(op.get("par", 0)): add("op:fast")
