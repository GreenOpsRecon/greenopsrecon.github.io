class_name Events
extends RefCounted
## Eventos temporales: cambian cada 6 horas (UTC) de forma determinista, sin servidor. Afectan de verdad a las operaciones del sector indicado.
## fx: count (enemigos), elite (prob. extra), loot, dust, xp, rep (multiplicadores), vein (prob. de veta), el = {elemento: bono de daño}
const PERIOD := 21600
const L := [
	{"id": "eter", "name": "LLUVIA DE ÉTER", "text": "Tormenta de éter: el doble de polvo y +40 % de vetas.", "col": Color(0.8, 0.6, 1), "ic": "polvo", "fx": {"dust": 2.0, "vein": 0.4}},
	{"id": "marea", "name": "MAREA DE LA COLMENA", "text": "Hordas más densas (+35 %) y +30 % de botín.", "col": Color(0.6, 1, 0.45), "ic": "m_alien", "fx": {"count": 1.35, "loot": 1.3}},
	{"id": "elites", "name": "CACERÍA DE ÉLITES", "text": "Abundan las unidades de élite. +40 % de XP.", "col": Color(1, 0.6, 0.35), "ic": "m_boss", "fx": {"elite": 0.18, "xp": 1.4}},
	{"id": "solar", "name": "LLAMARADA SOLAR", "text": "El daño de fuego y de rayo aumenta un 25 %.", "col": Color(1, 0.7, 0.25), "ic": "m_fire", "fx": {"el": {"fuego": 0.25, "rayo": 0.25}}},
	{"id": "eclipse", "name": "ECLIPSE PROFUNDO", "text": "El daño arcano, de sombra y de hielo aumenta un 25 %.", "col": Color(0.6, 0.5, 1), "ic": "m_dark", "fx": {"el": {"arcano": 0.25, "sombra": 0.25, "hielo": 0.25}}},
	{"id": "tregua", "name": "ALIANZA TEMPORAL", "text": "Las facciones pagan el doble de reputación.", "col": Color(0.4, 0.9, 1), "ic": "t_fac", "fx": {"rep": 2.0}}]
static var force := -1     # pruebas
static func _rng(i: int) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = 7919 * i + 13; return r
## Evento activo {…, zone: 0-5, left: segundos que quedan}
static func now() -> Dictionary:
	var t := Profile.now(); var i := int(t / PERIOD); var r := _rng(i); var k := r.randi() % L.size(); var z := r.randi() % MissionDefs.NZ
	if i > 0 and _rng(i - 1).randi() % L.size() == k: k = (k + 1) % L.size()
	var e: Dictionary = L[force if force >= 0 else k].duplicate(true); e["zone"] = z; e["left"] = PERIOD - fmod(t, PERIOD); return e
## Efectos si el evento cae en esa zona ({} si no).
static func fx(zone: int) -> Dictionary: var e := now(); return e["fx"] if int(e["zone"]) == zone else {}
