class_name MissionGen
extends RefCounted
## Generador de operaciones ALEATORIAS ("contratos"): combina 2-3 etapas compatibles + extraccion. Determinista por semilla (id "r<semilla>").
const SPOTS := ["rest1", "arena", "bridge", "ruins", "glade", "rest2", "nw_ruin"]
const FIRST := ["kill", "hack", "sabotage", "gather", "interrupt", "rescue", "capture", "zone", "expedition"]
const SECOND := ["terms", "survive", "defend", "anomaly", "evac", "zone", "capture", "interrupt", "hack", "gather", "kill"]
const NAMES := {"kill": "Aniquilar", "hack": "Hackear", "sabotage": "Sabotear", "gather": "Recursos", "interrupt": "Interrumpir", "rescue": "Rescatar", "capture": "Capturar", "zone": "Territorio", "expedition": "Expedición", "terms": "Terminales", "survive": "Supervivencia", "defend": "Defensa de núcleo", "anomaly": "Anomalías", "evac": "Evacuación", "boss": "Caza de jefe"}
const PHRASE := {"kill": "elimina a las patrullas", "hack": "hackea terminales", "sabotage": "destruye emisores", "gather": "extrae cristales de éter", "interrupt": "neutraliza generadores", "rescue": "rescata y defiende a los rehenes", "capture": "captura un espécimen", "zone": "controla una zona", "expedition": "recorre los puntos de reconocimiento", "terms": "defiende los terminales", "survive": "sobrevive a las hordas", "defend": "protege el núcleo", "anomaly": "estabiliza anomalías", "evac": "escolta el convoy", "boss": "abate al Guardián"}
const RW := {"kill": [70, 160], "hack": [110, 240], "sabotage": [130, 280], "gather": [100, 220], "interrupt": [130, 280], "rescue": [130, 260], "capture": [170, 330], "zone": [110, 230], "expedition": [140, 280], "terms": [150, 300], "survive": [160, 330], "defend": [150, 320], "anomaly": [170, 350], "evac": [150, 300], "boss": [260, 550]}
const PAR := {"kill": 200, "hack": 240, "sabotage": 300, "gather": 240, "interrupt": 300, "rescue": 220, "capture": 240, "zone": 120, "expedition": 360, "terms": 120, "survive": 120, "defend": 300, "anomaly": 300, "evac": 260, "boss": 300}
const MAT := {"kill": "Quitina Abisal", "hack": "Datos del Nido", "sabotage": "Componente Tecnológico", "gather": "Cristal de Éter", "interrupt": "Componente Tecnológico", "rescue": "Resina Antigua", "capture": "Núcleo Biomecánico", "zone": "Fragmento de Cristal", "expedition": "Fragmento de Cristal", "terms": "Componente Tecnológico", "survive": "Resina Antigua", "defend": "Componente Tecnológico", "anomaly": "Cristal de Éter", "evac": "Datos del Nido", "boss": "Núcleo Biomecánico"}
const WORDS := ["HALCÓN", "ÉBANO", "VÉRTIGO", "CENIZA", "ZAFIRO", "OBSIDIANA", "ALBA", "TORMENTA", "ESPECTRO", "ÁMBAR", "ARPÓN", "LUCIÉRNAGA"]

static func _pick(r: RandomNumberGenerator, n: int) -> Array:
	var a := SPOTS.duplicate(); var o: Array = []
	for i in n: var k := r.randi() % a.size(); o.append(a[k]); a.remove_at(k)
	return o
static func stage(k: String, r: RandomNumberGenerator) -> Dictionary:
	var b: String = SPOTS[r.randi() % SPOTS.size()]
	match k:
		"kill": return {"k": k, "n": r.randi_range(10, 18), "at": b, "r": 22, "cap": 6}
		"hack": return {"k": k, "at": _pick(r, 3), "t": 4.0, "guards": 2, "alarm": true}
		"sabotage": return {"k": k, "at": _pick(r, 3), "t": 5.0, "guards": 2}
		"gather": return {"k": k, "at": _pick(r, 3), "t": 7.0, "guards": 1}
		"interrupt": return {"k": k, "at": _pick(r, 3), "t": 6.0, "guards": 1}
		"rescue": return {"k": k, "at": [b + ":-4,0", b + ":4,3"], "t": 5.0, "guards": 2, "secs": 25, "hp": 260}
		"terms": return {"k": k, "at": [b + ":-7,0", b + ":7,0", b + ":0,7"], "secs": 60, "hp": 380}
		"capture": return {"k": k, "at": b}
		"zone": return {"k": k, "at": b, "r": 9.0, "secs": 45}
		"evac": return {"k": k, "at": b, "to": "entry", "hp": 520, "guards": 2}
		"expedition": return {"k": k, "route": _pick(r, 4), "r": 4.0}
		"anomaly": var q := _pick(r, 3); return {"k": k, "at": [q[0] + ":3,3", q[1] + ":-3,3", q[2] + ":3,-3"], "t": 14.0}
		"survive": return {"k": k, "at": "rest1", "secs": r.randi_range(90, 130)}
		"defend": return {"k": k, "at": "arena", "waves": 3, "hp": 600}
		"boss": return {"k": k, "at": "secret_east", "escort": 3, "hp": 5.0}
	return {}

static func build(seed: int, zone := 1) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var kinds: Array = [FIRST[r.randi() % FIRST.size()]]
	var n := 2 + (1 if r.randf() < 0.5 else 0)
	while kinds.size() < n:
		var k: String = "boss" if (kinds.size() == 2 and r.randf() < 0.3) else SECOND[r.randi() % SECOND.size()]
		if not k in kinds: kinds.append(k)
	var st: Array = []; var xp := 0; var cr := 0; var par := 120; var mats := {}; var ph: Array = []; var nm: Array = []
	for k in kinds:
		st.append(stage(k, r)); xp += int(RW[k][0]); cr += int(RW[k][1]); par += int(PAR[k]); ph.append(PHRASE[k]); nm.append(NAMES[k])
		var mt: String = MAT[k]
		if mt in ["Quitina Abisal", "Resina Antigua"]: mt = Mats.SRC["z%d" % (zone + 1)]["alien"]   # material propio de la zona
		elif mt == "Fragmento de Cristal": mt = Mats.SRC["z%d" % (zone + 1)]["ore"]
		mats[mt] = int(mats.get(mt, 0)) + r.randi_range(2, 3 if k != "boss" else 2)
	st.append({"k": "extract", "at": "entry"})
	var opt: Array = [{"t": "time", "text": "Completa en menos de %d:%02d" % [par / 60, par % 60]}]
	opt.append({"t": "stealth", "text": "Sin activar la alarma"} if "hack" in kinds else {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"})
	var rec: int = r.randi_range(2, 5) + [0, 3, 6, 9, 11, 13][zone] + (1 if "boss" in kinds else 0)
	var rw: float = [1.0, 1.0, 1.4, 1.6, 1.8, 2.0][zone]   # los planetas lejanos pagan mejor
	var lead: String = ph[0]; var tail := ""
	for i in range(1, ph.size()): tail += (", después " if i == 1 else " y por último ") + ph[i]
	return {"id": "r%d" % seed, "rnd": true, "name": "OPERACIÓN %s-%02d" % [WORDS[r.randi() % WORDS.size()], seed % 97], "mode": " + ".join(nm).to_upper(), "rec": rec, "par": par, "req": [], "spots": [],
		"desc": "Contrato aleatorio en un mapa que no se repetirá: " + lead + tail + ", y extrae. Bonificación de contrato +25 % XP y créditos.", "lore": "Contrato completado. No afecta a la campaña, pero los materiales y planos que consigas son reales.",
		"zone": zone, "stages": st, "opt": opt, "reward": {"xp": int(xp * 1.25 * rw), "cr": int(cr * 1.25 * rw), "mats": mats}}
