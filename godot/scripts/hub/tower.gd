class_name Tower
extends RefCounted
## La Aguja: torre sin fin que se abre al vencer al último jefe. Cada piso es un mapa generado con un solo encargo corto (y un suceso inesperado); cada 5, un guardián, y cada 10, un jefe final.
## Tras cada piso se elige una de tres mejoras (Rules) que duran lo que dure la subida. El botín de cada piso se cobra al momento. Al caer, la subida termina.
## Guardado en Profile.d["tow"]: {best, got (hitos cobrados), run: {n, sd, boons, hp, pend}} — se puede dejar y seguir otro día.
const NEED := "a8"
const KINDS := ["kill", "survive", "zone", "interrupt", "anomaly", "capture", "gather", "delve"]
const FINALS := [["scorp", 2, "EMPERATRIZ ESCORPIÓN"], ["levi", 3, "LEVIATÁN GLACIAL"], ["magma", 4, "COLOSO DE MAGMA"], ["seraph", 5, "SERAFÍN DEL VACÍO"], ["queen", 0, "REINA DE LA COLMENA"], ["root", 1, "COLOSO DE RAÍZ"]]
const WARDENS := ["d6", "d12", "d14", "d16", "d17", "d18", "d3", "d5"]
## Hitos: premios propios de la torre, una sola vez.
const GOALS := [[5, {"cos": ["vigia"], "dust": 200}], [10, {"mods": ["eco_aguja"], "items": {"catalizador": 1}}], [15, {"cos": ["fractura"], "dust": 400}], [20, {"mods": ["corazon_aguja"], "items": {"catalizador": 1}}], [30, {"cos": ["infinito"], "items": {"catalizador": 2}}]]
static func open() -> bool: return MissionDefs.test_all or Profile.done(NEED)
static func st() -> Dictionary: Profile.load_p(); return Profile.d["tow"]
static func best() -> int: return int(st().get("best", 0))
static func run() -> Dictionary: return st().get("run", {})
## Pisos desde los que se puede empezar: el 1 y el siguiente al último jefe vencido.
static func starts() -> Array:
	if Profile.SB: return [1, 10, 20, 30]   # partida de prueba: directo a los jefes
	var k := best() / 10 * 10; return [1] if k == 0 else [1, k + 1]
static func start(n: int) -> void: st()["run"] = {"n": n, "sd": randi() % 100000, "boons": [], "hp": 1.0, "pend": (n - 1) / 4}; Profile.save()
static func _rng(r: Dictionary, salt: int) -> RandomNumberGenerator: var q := RandomNumberGenerator.new(); q.seed = int(r["sd"]) * 7919 + int(r["n"]) * 131 + salt; return q
static func scale(n: int) -> Dictionary: return {"hp": pow(1.055, n - 1), "dmg": pow(1.03, n - 1), "count": minf(1.6, 1.0 + 0.025 * (n - 1)), "elite": minf(0.45, 0.015 * (n - 1)), "spd": minf(1.2, 1.0 + 0.008 * (n - 1)), "aggro": 1.3, "cd": maxf(0.6, 1.0 - 0.014 * (n - 1))}
static func op() -> Dictionary:
	var r := run(); var n := int(r["n"]); var q := _rng(r, 1); var z := q.randi() % 6; var st_: Dictionary; var sd := 800000 + (int(r["sd"]) * 37 + n * 1009) % 99000; var nm := "PISO %d" % n; var md := ""
	if n % 5 == 0:
		if n % 10 == 0: var f: Array = FINALS[(n / 10 - 1 + int(r["sd"])) % 6]; z = f[1]; st_ = {"k": "boss", "at": "secret_east", "escort": 2, "hp": 5.0, "kind": f[0], "name": f[2]}
		else: var d := MissionDefs.dungeon(WARDENS[(n / 10 + int(r["sd"])) % WARDENS.size()]); z = int(d["zone"]); st_ = {"k": "boss", "at": "secret_east", "escort": 3, "hp": 4.5, "kind": d["gk"], "name": d["boss"], "tint": d["tint"], "sid": d["id"]}
		var bs := scale(n); st_["mhp"] = (14000.0 if n % 10 == 0 else 8500.0) * float(bs["hp"]); st_["mdmg"] = (48.0 if n % 10 == 0 else 43.0) * float(bs["dmg"]); md = st_["name"]
	else:
		var k: String = KINDS[(int(r["sd"]) + n * 3) % KINDS.size()]; var a: Array = MissionGen._pick(q, 3); md = String(MissionGen.NAMES.get(k, "Asalto")).to_upper()
		match k:
			"kill": st_ = {"k": k, "n": 12 + mini(8, n / 3), "at": a[0], "r": 22, "cap": 8}
			"survive": st_ = {"k": k, "at": "rest1", "secs": 50}
			"zone": st_ = {"k": k, "at": a[0], "r": 9.0, "secs": 28}
			"interrupt": st_ = {"k": k, "at": a.slice(0, 2), "t": 5.0, "guards": 2}
			"gather": st_ = {"k": k, "at": a.slice(0, 2), "t": 5.0, "guards": 2}
			"anomaly": st_ = {"k": k, "at": [a[0]], "t": 14.0}
			"capture": st_ = {"k": k, "at": a[0]}
			"delve": st_ = {"k": k, "rooms": a.slice(0, 2), "n": 7}
	var T := scale(n); var f2 := Rules.fit(z, 5.0); T["hp"] *= f2["hp"]; T["dmg"] *= f2["dmg"]
	return {"id": "t%d" % sd, "rnd": true, "tower": n, "name": nm, "mode": md, "zone": z, "rec": 17 + n / 2, "par": 150, "req": [], "spots": [], "stages": [st_], "opt": [], "T": T, "rules": r["boons"], "desc": "", "lore": "", "reward": pay(n)}
static func pay(n: int) -> Dictionary:
	var o := {"xp": 70 + 14 * n, "cr": 120 + 30 * n, "dust": 12 + 3 * n, "mats": {}}
	if n % 5 == 0: o["mats"] = {"Célula de Éter": 1 + n / 20, "Matriz Resonante": 1 + n / 20}
	return o
static func next_goal() -> Array:
	for q in GOALS: if best() < int(q[0]): return q
	return []
## Tres mejoras a elegir; las mismas aunque se recargue la página. Una siempre es un talento prestado que el arma en mano no tenga ya.
static func offer(cls_: String) -> Array:
	var r := run(); var q := _rng(r, 50 + r["boons"].size() * 7); var own := Talents.active(cls_); var t := Rules.ANY.keys().filter(func(k): return not own.has(k) and not ("t:" + k) in r["boons"]); var b := Rules.L.keys().filter(func(k): return String(k).begins_with("b_") and r["boons"].count(k) < 4); var o: Array = []
	if not t.is_empty(): o.append("t:" + String(t[q.randi() % t.size()]))
	while o.size() < 3 and not b.is_empty():
		var i := q.randi() % b.size(); o.append(b[i]); b.remove_at(i)
	return o
static func take(k: String) -> void: var r := run(); r["boons"].append(k); r["pend"] = int(r["pend"]) - 1; Profile.save()
## Piso superado: sube la marca, cobra hitos y deja preparada la elección. hp = fracción de vida que queda. Devuelve el premio completo.
static func won(hp: float, rr: Dictionary) -> Array:
	var r := run(); var n := int(r["n"]); var o: Array = []
	if n > best(): st()["best"] = n
	var got: Array = st().get("got", []).map(func(x): return int(x))
	for q in GOALS:
		if n < int(q[0]) or int(q[0]) in got: continue
		got.append(int(q[0])); o.append(["HITO DEL PISO %d" % int(q[0]), Term.GOLD]); var g: Dictionary = q[1]; rr["cos"] = rr.get("cos", []) + g.get("cos", []); rr["mods"].append_array(g.get("mods", [])); rr["dust"] = int(rr["dust"]) + int(g.get("dust", 0))
		for x in g.get("items", {}): rr["items"][x] = int(rr["items"].get(x, 0)) + int(g["items"][x])
	st()["got"] = got; r["n"] = n + 1; r["hp"] = minf(1.0, hp + 0.35); r["pend"] = int(r["pend"]) + 1; Track.add("tower"); Profile.touch(); return o
static func lost() -> int: var n := int(run().get("n", 1)); st()["run"] = {}; Profile.touch(); return n
