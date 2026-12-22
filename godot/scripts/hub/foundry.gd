class_name Foundry
extends RefCounted
## Cola de fabricación persistente (Profile.d["fab"]): cada trabajo guarda cuándo empezó y cuánto dura en tiempo real, así que sigue avanzando con el juego cerrado.
## Los objetos básicos (time 0) se entregan al momento. Cancelar devuelve todo lo pagado.
const BASE_SLOTS := 2
const TEST_SPEED := 20.0     # en modo pruebas los tiempos se dividen entre esto
static func jobs() -> Array: Profile.load_p(); return Profile.d["fab"]
static func slots() -> int: return BASE_SLOTS + int(Research.fx().get("slot", 0))
static func scaled(t: float) -> float: return ceilf(t / TEST_SPEED) if Profile.test() else t
static func time_of(r: Dictionary) -> float: return scaled(float(r.get("time", 0)) * (1.0 - float(Research.fx().get("ftime", 0.0))))
## Segundos que faltan; si el reloj del sistema retrocede nunca supera la duración original.
static func remain(j: Dictionary) -> float: return clampf(float(j["t0"]) + float(j["dur"]) - Profile.now(), 0.0, float(j["dur"]))
static func busy(id: String) -> bool: return jobs().any(func(j): return j["id"] == id)
static func ready() -> int: return jobs().filter(func(j): return remain(j) <= 0.0).size()
static func free_slot() -> bool: return jobs().size() < slots()
## Motivos por los que no se puede empezar ([] = se puede).
static func why(r: Dictionary) -> Array:
	var o := Crafting.missing(r)
	if r["kind"] != "item" and r["kind"] != "comp" and busy(r["id"]): o.append("Ya está en la cola")
	if float(r.get("time", 0)) > 0.0 and not free_slot(): o.append("Cola llena (%d/%d)" % [jobs().size(), slots()])
	return o
## Devuelve "now" (entregado al momento), "queue" (en cola) o "" (no se puede).
static func start(r: Dictionary) -> String:
	if not why(r).is_empty(): return ""
	if time_of(r) <= 0.0: return "now" if Crafting.craft(r) else ""
	Crafting.pay(r["cost"]); Profile.d["cr"] = int(Profile.d["cr"]) - int(r.get("cr", 0))
	jobs().append({"id": r["id"], "t0": Profile.now(), "dur": time_of(r)}); Profile.save(); return "queue"
## Recoge el trabajo i si ha terminado; devuelve el id del objeto.
static func claim(i: int) -> String:
	if i < 0 or i >= jobs().size() or remain(jobs()[i]) > 0.0: return ""
	var id: String = jobs()[i]["id"]; jobs().remove_at(i); Crafting.give(Crafting.get_r(id)); Profile.save(); return id
static func cancel(i: int) -> void:
	if i < 0 or i >= jobs().size(): return
	var r := Crafting.get_r(jobs()[i]["id"]); jobs().remove_at(i)
	for m in r["cost"]: Profile.d["mats"][m] = int(Profile.d["mats"].get(m, 0)) + int(r["cost"][m])
	Profile.d["cr"] = int(Profile.d["cr"]) + int(r.get("cr", 0)); Profile.save()
## Acelerar con polvo de éter: 1 por cada 6 s pendientes.
static func rush_cost(j: Dictionary) -> int: return int(ceil(remain(j) / 6.0))
static func rush(i: int) -> bool:
	if i < 0 or i >= jobs().size(): return false
	var c := rush_cost(jobs()[i])
	if int(Profile.d["dust"]) < c: return false
	Profile.d["dust"] = int(Profile.d["dust"]) - c; jobs()[i]["dur"] = 0.0; Profile.save(); return true
static func fmt(s: float) -> String:
	var t := int(ceil(s))
	return "%d h %02d min" % [t / 3600, t / 60 % 60] if t >= 3600 else ("%d min %02d s" % [t / 60, t % 60] if t >= 60 else "%d s" % t)
