class_name Research
extends RefCounted
## Investigación: árbol con tiempo real. Cada proyecto desbloquea recetas de la fundición (`lab` en Crafting.RECIPES) o da una mejora permanente (`fx`, sumada en Arsenal.compute).
const CATS := ["Materiales", "Armas", "Armaduras", "Mejoras", "Dispositivos", "Movilidad", "Apoyo"]
const L := {
	"mat1": {"name": "Síntesis de componentes", "cat": "Materiales", "ic": "hojaen", "req": [], "time": 60, "cr": 400, "cost": {"Componente Tecnológico": 4, "Quitina Abisal": 4}, "d": "Permite fabricar Hojas Energéticas y Fibra Umbral."},
	"mat2": {"name": "Cristalografía avanzada", "cat": "Materiales", "ic": "matriz", "req": ["mat1"], "time": 300, "cr": 1200, "cost": {"Cristal de Éter": 4, "Cuarzo Resonante": 2, "Datos del Nido": 2}, "d": "Permite fabricar Matrices Resonantes, Células de Éter, Servomotores y Placas Criogénicas."},
	"mat3": {"name": "Metalurgia nebular", "cat": "Materiales", "ic": "aleacion", "req": ["mat2"], "time": 900, "cr": 3000, "cost": {"Aleación Estelar": 3, "Corona de la Reina": 1, "Datos del Nido": 4}, "d": "Domina la aleación del cristal estelar: necesaria para forjar la Espada Nebular."},
	"arm1": {"name": "Acoples elementales I", "cat": "Armas", "ic": "reactor", "req": ["mat1"], "time": 240, "cr": 900, "cost": {"Hierro Ígneo": 2, "Componente Tecnológico": 5}, "d": "Permite fabricar el Reactor Ígneo y la Bobina de Tormenta."},
	"arm2": {"name": "Acoples elementales II", "cat": "Armas", "ic": "prismaarc", "req": ["arm1", "mat2"], "time": 600, "cr": 2000, "cost": {"Cristal de Éter": 6, "Obsidiana Umbral": 4}, "d": "Permite fabricar el Prisma Arcano y la Runa Umbral."},
	"arm3": {"name": "Calibrado de precisión", "cat": "Armas", "ic": "m_crit", "req": ["arm1"], "time": 480, "cr": 1500, "cost": {"Datos del Nido": 3, "Fragmento de Cristal": 6}, "fx": {"crit": 0.04}, "d": "+4 % de probabilidad de crítico permanente."},
	"cor1": {"name": "Tejidos umbrales", "cat": "Armaduras", "ic": "manto", "req": ["mat1"], "time": 300, "cr": 1000, "cost": {"Resina Antigua": 6, "Obsidiana Umbral": 2}, "d": "Permite fabricar el Manto Umbral."},
	"cor2": {"name": "Blindajes vivos", "cat": "Armaduras", "ic": "egida", "req": ["cor1", "mat2"], "time": 720, "cr": 2400, "cost": {"Escarcha Eterna": 4, "Savia Estelar": 4, "Núcleo Biomecánico": 3}, "d": "Permite fabricar la Égida Glacial y el Armazón de la Colmena."},
	"mej1": {"name": "Fundición en paralelo", "cat": "Mejoras", "ic": "t_fun", "req": [], "time": 120, "cr": 600, "cost": {"Componente Tecnológico": 5}, "fx": {"slot": 1}, "d": "+1 ranura de fabricación simultánea."},
	"mej2": {"name": "Optimización térmica", "cat": "Mejoras", "ic": "m_skcd", "req": ["mej1"], "time": 480, "cr": 1600, "cost": {"Hierro Ígneo": 3, "Núcleo Tecnológico": 2}, "fx": {"ftime": 0.25, "slot": 1}, "d": "La fundición tarda un 25 % menos y gana otra ranura."},
	"mej3": {"name": "Matriz vital", "cat": "Mejoras", "ic": "m_hp", "req": [], "time": 180, "cr": 700, "cost": {"Núcleo Biomecánico": 2, "Icor Cristalizado": 4}, "fx": {"hp": 0.08}, "d": "+8 % de vida máxima permanente."},
	"mej4": {"name": "Bus de modificaciones", "cat": "Mejoras", "ic": "m_cap", "req": ["mej3"], "time": 600, "cr": 1800, "cost": {"Datos del Nido": 4, "Cristal de Éter": 4}, "fx": {"cap": 6}, "d": "+6 de capacidad de mods en todas las armas y en el traje."},
	"dis1": {"name": "Dispositivos tácticos", "cat": "Dispositivos", "ic": "barrera", "req": [], "time": 120, "cr": 500, "cost": {"Componente Tecnológico": 3, "Fragmento de Cristal": 3}, "d": "Permite fabricar Barreras Portátiles y Cargas de Pulso."},
	"dis2": {"name": "Ópticas y resonancia", "cat": "Dispositivos", "ic": "lente", "req": ["dis1", "mat1"], "time": 420, "cr": 1300, "cost": {"Cuarzo Resonante": 4, "Datos del Nido": 2}, "d": "Permite fabricar los accesorios Insignia, Lente, Colector y Resonador."},
	"mov1": {"name": "Servos de impulso", "cat": "Movilidad", "ic": "m_speed", "req": [], "time": 180, "cr": 700, "cost": {"Componente Tecnológico": 4, "Resina Antigua": 4}, "fx": {"spd": 0.06}, "d": "+6 % de velocidad de movimiento permanente."},
	"mov2": {"name": "Esquiva de fase", "cat": "Movilidad", "ic": "m_dodge", "req": ["mov1"], "time": 540, "cr": 1700, "cost": {"Cristal de Éter": 4, "Obsidiana Umbral": 3}, "fx": {"dodge": 0.15, "phase": 0.12}, "d": "La esquiva se recarga un 15 % antes y te hace intocable 0,12 s más."},
	"apo1": {"name": "Protocolo de compañeros", "cat": "Apoyo", "ic": "dron_ataque", "req": ["dis1"], "time": 300, "cr": 1000, "cost": {"Núcleo Tecnológico": 1, "Componente Tecnológico": 5}, "d": "Permite fabricar drones de apoyo que te acompañan en las misiones."},
	"apo2": {"name": "Enlace neuronal de drones", "cat": "Apoyo", "ic": "m_drone", "req": ["apo1"], "time": 720, "cr": 2200, "cost": {"Datos del Nido": 4, "Espécimen Vivo": 1}, "fx": {"dron": 0.4}, "d": "Los drones son un 40 % más eficaces."},
	"apo3": {"name": "Cartografía de recursos", "cat": "Apoyo", "ic": "m_loot", "req": [], "time": 240, "cr": 800, "cost": {"Datos del Nido": 1, "Quitina Abisal": 6}, "fx": {"loot": 0.10}, "d": "+10 % de probabilidad de botín permanente."}}
static func _r() -> Dictionary: Profile.load_p(); return Profile.d["research"]
static func done(id: String) -> bool: return id == "" or id in _r()["done"]
static func current() -> Dictionary: return _r().get("cur", {})
static func status(id: String) -> String:   # done | active | ready (por recoger) | open | locked
	if done(id): return "done"
	if current().get("id", "") == id: return "ready" if left() <= 0.0 else "active"
	return "open" if L[id]["req"].all(func(q): return done(q)) else "locked"
static func left() -> float: var c := current(); return 0.0 if c.is_empty() else Foundry.remain(c)
static func missing(id: String) -> Array:   # lo que impide empezar
	var o: Array = []; var x: Dictionary = L[id]
	for q in x["req"]: if not done(q): o.append("Investigar antes: " + String(L[q]["name"]))
	if int(Profile.d["cr"]) < int(x["cr"]): o.append("Faltan %d créditos" % (int(x["cr"]) - int(Profile.d["cr"])))
	for m in x["cost"]: var f := int(x["cost"][m]) - int(Profile.d["mats"].get(m, 0)); if f > 0: o.append("Faltan %d × %s" % [f, m])
	return o
static func start(id: String) -> bool:
	if status(id) != "open" or not current().is_empty() or not missing(id).is_empty(): return false
	Profile.d["cr"] = int(Profile.d["cr"]) - int(L[id]["cr"]); Crafting.pay(L[id]["cost"])
	_r()["cur"] = {"id": id, "t0": Profile.now(), "dur": Foundry.scaled(float(L[id]["time"]) * (1.0 - float(Ship.fx().get("ltime", 0.0))))}; Profile.save(); return true
## Completa el proyecto en curso si ya ha pasado el tiempo.
static func claim() -> String:
	var c := current()
	if c.is_empty() or left() > 0.0: return ""
	var id: String = c["id"]; _r()["done"].append(id); _r()["cur"] = {}; Track.add("research"); Profile.save(); return id
static func fx() -> Dictionary:
	var o := {}
	for id in _r()["done"]: if L.has(id): for k in L[id].get("fx", {}): o[k] = float(o.get(k, 0.0)) + float(L[id]["fx"][k])
	var sf := Ship.fx(); for k in sf: if k != "ltime" and k != "ship": o[k] = float(o.get(k, 0.0)) + float(sf[k])   # bonificaciones de la nave
	return o
## Recetas que abre un proyecto.
static func unlocks(id: String) -> Array: return Crafting.RECIPES.filter(func(r): return r.get("lab", "") == id)
