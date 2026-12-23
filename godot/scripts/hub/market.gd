class_name Market
extends RefCounted
## Mercado de la nave: catálogo fijo + 6 ofertas que rotan cada día (UTC) con existencias limitadas. Claves de artículo: "mat:", "item:", "bp:", "mod:", "cos:" + id.
const FIXED := [   # [clave, cantidad, créditos, polvo, nivel requerido]
	["item:inyector", 1, 90, 0, 1], ["item:estim", 1, 260, 10, 2], ["item:barrera", 1, 180, 0, 4], ["item:carga", 1, 200, 0, 4], ["mat:Quitina Abisal", 3, 120, 0, 1], ["mat:Resina Antigua", 3, 120, 0, 1], ["mat:Componente Tecnológico", 2, 160, 0, 2], ["mat:Icor Cristalizado", 2, 180, 0, 2], ["mat:Fragmento de Cristal", 2, 180, 0, 2],
	["bp:Plano: Espada de Plasma", 1, 1200, 0, 3], ["bp:Plano: Pistolas de Plasma", 1, 1200, 0, 3], ["bp:Plano: Dagas Gemelas", 1, 1500, 0, 5], ["bp:Plano: Lente de Puntería", 1, 1800, 60, 6], ["bp:Plano: Hoja de Colmena", 1, 700, 0, 2], ["cos:esmeralda", 1, 1800, 80, 3], ["cos:nebular", 1, 5000, 400, 10]]
const POOL := [["mat:Datos del Nido", 1, 300, 0], ["mat:Cristal de Éter", 2, 320, 0], ["mat:Núcleo Biomecánico", 1, 340, 0], ["mat:Ámbar de Colmena", 2, 300, 0], ["mat:Obsidiana Umbral", 2, 320, 0], ["mat:Cuarzo Resonante", 2, 320, 0], ["mat:Hierro Ígneo", 2, 340, 0], ["mat:Escarcha Eterna", 2, 340, 0], ["mat:Savia Estelar", 2, 340, 0],
	["mat:Aleación Estelar", 1, 520, 20], ["mat:Núcleo Tecnológico", 1, 480, 20], ["mat:Hoja Energética", 1, 700, 40], ["mat:Fibra Umbral", 1, 560, 30], ["item:estim", 3, 600, 0], ["item:catalizador", 1, 5200, 350]]
static func price_mod(id: String) -> Array: var r := int(Mods.DEF[id]["rar"]); return [[350, 0], [650, 30], [1400, 90], [3600, 260]][r]
static func day() -> int: return int(Profile.now() / 86400.0)
static func left() -> float: return 86400.0 - fmod(Profile.now(), 86400.0)
static func _m() -> Dictionary:
	Profile.load_p(); var m: Dictionary = Profile.d["mk"]
	if int(m.get("day", -1)) != day(): m = {"day": day(), "got": {}}; Profile.d["mk"] = m
	return m
## Ofertas de hoy: [clave, cantidad, créditos, polvo, existencias, descuento %]
static func offers() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = day() * 104729 + 7; var o: Array = []; var p := POOL.duplicate(); var ids := Mods.DEF.keys().filter(func(m): return not "aguja" in Mods.DEF[m]["src"]); ids.sort()
	for i in 6:
		var q: Array
		if i < 4: var k := r.randi() % p.size(); q = p[k].duplicate(); p.remove_at(k)
		else: var id: String = ids[r.randi() % ids.size()]; var c := price_mod(id); q = ["mod:" + id, 1, c[0], c[1]]
		var off: int = [0, 0, 10, 20, 30][r.randi() % 5]; q[2] = int(int(q[2]) * (100 - off) / 100.0); o.append(q + [3 if String(q[0]).begins_with("mat:") else 1, off])
	return o
static func stock(i: int) -> int: return int(offers()[i][4]) - int(_m()["got"].get(str(i), 0))
static func buy_offer(i: int) -> bool:
	var q: Array = offers()[i]
	if stock(i) <= 0 or not pay_give(q[0], int(q[1]), int(q[2]), int(q[3])): return false
	_m()["got"][str(i)] = int(_m()["got"].get(str(i), 0)) + 1; Profile.save(); return true
static func buy_fixed(i: int) -> bool: var q: Array = FIXED[i]; return Profile.level() >= int(q[4]) and pay_give(q[0], int(q[1]), int(q[2]), int(q[3]))
## Ya no tiene sentido comprarlo (plano o apariencia que ya tienes).
static func owned(k: String) -> bool:
	var id := k.substr(k.find(":") + 1)
	if k.begins_with("bp:"): return id in Profile.d["bps"] or Crafting.owned(Crafting.by_bp(id))
	return k.begins_with("cos:") and id in Profile.d["cos"]
static func pay_give(k: String, n: int, cr: int, dust: int) -> bool:
	Profile.load_p()
	if owned(k) or int(Profile.d["cr"]) < cr or int(Profile.d["dust"]) < dust: return false
	Profile.d["cr"] = int(Profile.d["cr"]) - cr; Profile.d["dust"] = int(Profile.d["dust"]) - dust; Track.add("buy"); Profile.grant(as_grant(k, n)); return true
static func as_grant(k: String, n: int) -> Dictionary:
	var id := k.substr(k.find(":") + 1)
	match k.get_slice(":", 0):
		"mat": return {"mats": {id: n}}
		"item": return {"items": {id: n}}
		"bp": return {"bps": [id]}
		"mod": return {"mods": [id]}
		"cos": return {"cos": [id]}
	return {}
## Venta de excedentes: precio por unidad según la rareza.
static func sell_price(m: String) -> int: return [8, 18, 45, 160][Mats.rar(m)]
static func sell(m: String, n: int) -> int:
	n = mini(n, int(Profile.d["mats"].get(m, 0)))
	if n <= 0 or m in Profile.d["lock"]: return 0
	Profile.d["mats"][m] = int(Profile.d["mats"][m]) - n; Profile.d["cr"] = int(Profile.d["cr"]) + n * sell_price(m); Profile.save(); return n * sell_price(m)
