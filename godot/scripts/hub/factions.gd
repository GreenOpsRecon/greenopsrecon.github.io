class_name Factions
extends RefCounted
## Facciones aliadas: cada operación da reputación a la facción que la encarga (según sus etapas). El rango abre su comerciante, planos exclusivos, apariencias y encargos.
const RANKS := ["Desconocido", "Aliado", "Veterano", "Élite", "Adalid", "Leyenda"]
const REP := [0, 150, 500, 1200, 2600, 5000]
const L := {
	"alba": {"name": "Guardia del Alba", "ic": "fac_alba", "col": Color(1, 0.62, 0.25), "lead": "Comandante Iria Sol", "motto": "«Que nadie más caiga en la oscuridad».", "d": "Los últimos soldados de la flota. Encargan combate directo: limpiar, defender y rescatar.", "k": ["kill", "defend", "survive", "rescue", "boss"],
		"jobs": [["kill:alien", 40, "Elimina 40 acechadores"], ["kill:elite", 6, "Derrota 6 unidades de élite"], ["op:defend", 1, "Completa una defensa de núcleo"], ["kill", 90, "Elimina 90 enemigos"], ["op:survive", 1, "Completa una supervivencia"], ["op:rescue", 1, "Completa un rescate"]],
		"shop": [["item:barrera", 2, 120, 0, 1], ["bp:Plano: Insignia del Alba", 1, 900, 0, 1], ["bp:Plano: Traje Bastión", 1, 2200, 120, 2], ["mod:cazajefes", 1, 1500, 80, 2], ["cos:carmesi", 1, 2500, 150, 3], ["mod:segundo_aliento", 1, 4000, 300, 4], ["item:catalizador", 1, 6000, 400, 5]]},
	"archivo": {"name": "Archivo Velado", "ic": "fac_archivo", "col": Color(0.72, 0.5, 1), "lead": "Archivista Nenúfar", "motto": "«Todo secreto quiere ser leído».", "d": "Estudiosos del éter y de las ruinas. Encargan infiltración, anomalías, exploración y capturas.", "k": ["hack", "anomaly", "expedition", "capture", "delve"],
		"jobs": [["op:hack", 1, "Completa una infiltración"], ["op:anomaly", 1, "Sella anomalías en una operación"], ["chest", 5, "Abre 5 cofres"], ["dun", 1, "Completa una mazmorra"], ["kill:golem", 8, "Derriba 8 gólems"], ["op:expedition", 1, "Completa una expedición"]],
		"shop": [["mat:Cristal de Éter", 3, 350, 0, 1], ["mod:onda_arcana", 1, 1100, 60, 1], ["bp:Plano: Traje Arcanista", 1, 2200, 160, 2], ["bp:Plano: Prisma Arcano", 1, 1800, 100, 2], ["cos:medianoche", 1, 2500, 150, 3], ["mod:foco_elemental", 1, 3200, 260, 4], ["item:catalizador", 1, 6000, 400, 5]]},
	"ferrum": {"name": "Gremio Ferrum", "ic": "fac_ferrum", "col": Color(0.4, 0.95, 0.85), "lead": "Maestro Forjador Bruno Tungsteno", "motto": "«Si se puede romper, se puede mejorar».", "d": "Ingenieros y mineros. Encargan recursos, sabotaje, escolta y control de zonas.", "k": ["gather", "sabotage", "evac", "zone", "interrupt", "terms"],
		"jobs": [["vein", 10, "Extrae 10 vetas"], ["op:sabotage", 1, "Completa un sabotaje"], ["kill:mech", 25, "Desguaza 25 centinelas"], ["craft", 3, "Fabrica 3 objetos"], ["op:gather", 1, "Completa una extracción de recursos"], ["op:zone", 1, "Toma una zona"]],
		"shop": [["mat:Aleación Estelar", 1, 400, 0, 1], ["bp:Plano: Dron Centinela", 1, 1000, 40, 1], ["bp:Plano: Dron Sonda", 1, 1800, 100, 2], ["bp:Plano: Colector Solar", 1, 1700, 90, 2], ["cos:marfil", 1, 2500, 150, 3], ["mod:nucleo_dron", 1, 3000, 220, 4], ["item:catalizador", 1, 6000, 400, 5]]}}
static func rep(f: String) -> int: Profile.load_p(); return int(Profile.d["rep"].get(f, 0))
static func rank(f: String) -> int:
	var r := 0
	for i in REP.size(): if rep(f) >= REP[i]: r = i
	return r
static func span(f: String) -> Array: var r := rank(f); return [rep(f) - REP[r], REP[r + 1] - REP[r]] if r + 1 < REP.size() else [1, 1]
## Reputación de una operación: se reparte según qué facción encarga cada etapa.
static func of_op(op: Dictionary, tier: int, k := 1.0) -> Dictionary:
	var o := {}; var st: Array = op["stages"].filter(func(s): return s["k"] != "extract"); var tot := (24.0 + 8.0 * int(op.get("rec", 1))) * float(MissionDefs.TIERS[tier]["rew"]) * k * float(Events.fx(int(op.get("zone", 1))).get("rep", 1.0))
	for s in st: for f in L: if s["k"] in L[f]["k"]: o[f] = int(o.get(f, 0)) + int(ceil(tot / st.size()))
	return o
static func add(f: String, n: int) -> void:
	var r0 := rank(f); Profile.d["rep"][f] = rep(f) + n
	if rank(f) > r0: Track.add("rep_rank"); Profile.d["news"].append("%s: ahora eres %s" % [L[f]["name"], RANKS[rank(f)]])
## Tienda: [clave, cantidad, créditos, polvo, rango]
static func buy(f: String, i: int) -> bool:
	var s: Array = L[f]["shop"][i]; return rank(f) >= int(s[4]) and Market.pay_give(s[0], int(s[1]), int(s[2]), int(s[3]))
