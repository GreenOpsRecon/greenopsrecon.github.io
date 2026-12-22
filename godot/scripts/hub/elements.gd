class_name El
extends RefCounted
## Elementos de daño y tabla de debilidades/resistencias por familia de enemigo. Las armas tienen un elemento base (WeaponDefs `el`, físico si no lo indica)
## y los mods/acoples añaden daño elemental extra (`e_<elemento>` = fracción del golpe). Se aplica en Player.strike.
const LIST := ["fuego", "rayo", "hielo", "arcano", "sombra", "fisico"]
const NAME := {"fisico": "Físico", "fuego": "Fuego", "rayo": "Rayo", "hielo": "Hielo", "arcano": "Arcano", "sombra": "Sombra"}
const COL := {"fisico": Color(0.85, 0.9, 0.95), "fuego": Color(1, 0.55, 0.2), "rayo": Color(1, 0.93, 0.4), "hielo": Color(0.6, 0.92, 1), "arcano": Color(0.95, 0.5, 1), "sombra": Color(0.62, 0.48, 1)}
const ICON := {"fisico": "m_dmg", "fuego": "m_fire", "rayo": "m_shock", "hielo": "m_frost", "arcano": "m_arc", "sombra": "m_dark"}
const FAM := {"alien": "Acechadores", "mech": "Centinelas", "golem": "Gólems"}
## + = débil a ese elemento · − = resistente
const RES := {"alien": {"fuego": 0.5, "hielo": 0.25, "arcano": -0.25, "sombra": -0.25}, "mech": {"rayo": 0.5, "sombra": 0.25, "fuego": -0.25, "hielo": -0.25}, "golem": {"arcano": 0.5, "hielo": 0.25, "rayo": -0.25, "fisico": -0.1}}
static func res(fam: String, el: String) -> float: return float(RES.get(fam, {}).get(el, 0.0))
## Multiplicador total de un golpe: elemento base del arma + elementos añadidos. ev = bono por elemento del evento temporal. ms = estadísticas (e_*, el = potencia elemental, weak = aprovecha debilidades).
static func mult(fam: String, base: String, ms: Dictionary, ev := {}) -> float:
	var w := 1.0 + float(ms.get("weak", 0.0)); var r := res(fam, base); var k := (1.0 + (r * w if r > 0.0 else r)) * (1.0 + (0.5 * float(ms.get("el", 0.0)) if base != "fisico" else 0.0) + float(ev.get(base, 0.0)))
	for e in LIST:
		var f := float(ms.get("e_" + e, 0.0))
		if f > 0.0: r = res(fam, e); k += f * (1.0 + float(ms.get("el", 0.0)) + float(ev.get(e, 0.0))) * (1.0 + (r * w if r > 0.0 else r))
	return k
## Elemento dominante del golpe (color del número de daño).
static func main(base: String, ms: Dictionary) -> String:
	var b := base; var v := 0.0 if base == "fisico" else 0.35
	for e in LIST: if float(ms.get("e_" + e, 0.0)) > v: v = float(ms["e_" + e]); b = e
	return b
