class_name CombatData
## Datos de combate de la espada «Filo del Eclipse». Todo configurable aqui (la logica esta en player_combat.gd).
## d = duracion (s) · hits = momentos del impacto (fraccion de d) · dmg = dano por impacto · shape = cone|line|circle
## r = alcance (m) · arc = arco (rad) · kb = empuje · stg = aturdimiento al enemigo (s) · lunge = impulso al iniciar
## a0/a1 = barrido de la hoja (grados respecto a la mirada) · wp = fraccion de preparacion (anticipacion)
## pose: tipo de animacion corporal · shake/stop = sacudida de camara / hit-stop en impacto
const ATK := {
	"l1": {"name": "Tajo horizontal", "d": 0.30, "hits": [0.42], "dmg": [14.0], "shape": "cone", "r": 2.5, "arc": 2.4, "kb": 4.0, "stg": 0.30, "lunge": 5.0, "a0": -95, "a1": 80, "wp": 0.34, "pose": "slash", "shake": 1.5, "stop": 0.03, "col": Color(0.6, 1, 1)},
	"l2": {"name": "Tajo inverso", "d": 0.29, "hits": [0.42], "dmg": [15.0], "shape": "cone", "r": 2.5, "arc": 2.4, "kb": 4.5, "stg": 0.30, "lunge": 5.5, "a0": 85, "a1": -90, "wp": 0.32, "pose": "slash_r", "shake": 1.5, "stop": 0.03, "col": Color(0.6, 1, 1)},
	"l3": {"name": "Tajo ascendente", "d": 0.34, "hits": [0.45], "dmg": [17.0], "shape": "cone", "r": 2.7, "arc": 2.0, "kb": 6.0, "stg": 0.40, "lunge": 5.0, "a0": 70, "a1": -150, "wp": 0.34, "pose": "rise", "shake": 2.0, "stop": 0.04, "col": Color(0.7, 1, 0.95)},
	"l4": {"name": "Giro de espada", "d": 0.49, "hits": [0.30, 0.66], "dmg": [12.0, 16.0], "shape": "circle", "r": 2.8, "arc": 6.28, "kb": 6.0, "stg": 0.35, "lunge": 2.0, "a0": -90, "a1": 630, "wp": 0.18, "pose": "spin", "shake": 2.5, "stop": 0.04, "col": Color(0.55, 0.95, 1)},
	"l5": {"name": "Tajo final", "d": 0.52, "hits": [0.52], "dmg": [30.0], "shape": "cone", "r": 3.1, "arc": 3.0, "kb": 9.0, "stg": 0.65, "lunge": 7.0, "a0": -165, "a1": 45, "wp": 0.42, "pose": "finisher", "shake": 4.5, "stop": 0.09, "col": Color(1, 0.85, 0.4)},
	"h_over": {"name": "Golpe cargado cenital", "d": 0.67, "hits": [0.58], "dmg": [38.0], "shape": "cone", "r": 2.9, "arc": 1.8, "kb": 8.0, "stg": 0.85, "lunge": 3.0, "a0": -170, "a1": 40, "wp": 0.55, "pose": "overhead", "shake": 5.0, "stop": 0.10, "col": Color(1, 0.8, 0.45)},
	"h_horiz": {"name": "Tajo pesado", "d": 0.55, "hits": [0.52], "dmg": [30.0], "shape": "cone", "r": 3.1, "arc": 3.7, "kb": 8.0, "stg": 0.65, "lunge": 4.0, "a0": -130, "a1": 110, "wp": 0.46, "pose": "slash", "shake": 4.0, "stop": 0.08, "col": Color(1, 0.8, 0.45)},
	"h_thrust": {"name": "Estocada", "d": 0.44, "hits": [0.46], "dmg": [26.0], "shape": "line", "r": 4.2, "arc": 0.0, "width": 1.6, "kb": 7.0, "stg": 0.50, "lunge": 9.0, "a0": 0, "a1": 0, "wp": 0.40, "pose": "thrust", "shake": 3.0, "stop": 0.06, "col": Color(0.75, 1, 1)},
	"h_charged": {"name": "Remate cargado", "d": 0.80, "hits": [0.62], "dmg": [58.0], "shape": "circle", "r": 3.7, "arc": 6.28, "kb": 12.0, "stg": 1.1, "lunge": 2.0, "a0": -170, "a1": 40, "wp": 0.58, "pose": "overhead", "shake": 8.0, "stop": 0.14, "col": Color(1, 0.7, 0.3), "ring": true},
	"dash_atk": {"name": "Ataque de carrera", "d": 0.35, "hits": [0.36], "dmg": [22.0], "shape": "line", "r": 3.6, "arc": 0.0, "width": 1.7, "kb": 6.0, "stg": 0.45, "lunge": 11.0, "a0": 0, "a1": 0, "wp": 0.20, "pose": "thrust", "shake": 2.5, "stop": 0.05, "col": Color(0.6, 1, 1)},
	"air_slam": {"name": "Golpe aereo", "d": 0.34, "hits": [], "dmg": [30.0], "shape": "circle", "r": 3.4, "arc": 6.28, "kb": 9.0, "stg": 0.8, "lunge": 0.0, "a0": -160, "a1": 70, "wp": 0.2, "pose": "dive", "shake": 6.0, "stop": 0.10, "col": Color(1, 0.8, 0.4), "ring": true},
	"counter": {"name": "Contraataque", "d": 0.39, "hits": [0.40], "dmg": [34.0], "shape": "cone", "r": 3.2, "arc": 3.2, "kb": 9.0, "stg": 1.0, "lunge": 6.0, "a0": -140, "a1": 60, "wp": 0.34, "pose": "finisher", "shake": 5.0, "stop": 0.12, "col": Color(1, 0.95, 0.6)},
}
## Ultimates (una por clase; se cargan con daño y se lanzan con G / boton ULT). d = duracion del clip `<clase>_ultimate`; push = [fraccion, velocidad]
## impulsos de desplazamiento; iframes = invulnerabilidad. Los impactos coinciden con el fotograma de la animacion.
const ULT := {
	"u_sword": {"name": "Cascada del Eclipse", "d": 2.1, "hits": [0.19, 0.6], "dmg": [45.0, 130.0], "shape": "circle", "r": 4.6, "arc": 6.28, "kb": 11.0, "stg": 1.0, "lunge": 6.0, "a0": -90, "a1": 630, "wp": 0.1, "pose": "spin", "shake": 9.0, "stop": 0.12, "col": Color(1, 0.85, 0.4), "ring": true, "push": [[0.12, 9.0], [0.5, 7.0]], "iframes": 2.0},
	"u_pistol": {"name": "Lluvia Orbital", "d": 2.8, "hits": [0.39, 0.45, 0.51, 0.57, 0.63, 0.69, 0.74], "dmg": [26.0, 26.0, 26.0, 26.0, 26.0, 26.0, 40.0], "shape": "circle", "r": 7.0, "arc": 6.28, "kb": 5.0, "stg": 0.5, "lunge": 0.0, "a0": 0, "a1": 360, "wp": 0.1, "pose": "spin", "shake": 4.0, "stop": 0.02, "col": Color(0.6, 1, 1), "ring": true, "push": [[0.15, -5.0]], "iframes": 2.4},
	"u_scythe": {"name": "Cosecha Eterna", "d": 2.7, "hits": [0.19, 0.3, 0.41, 0.52, 0.68], "dmg": [24.0, 24.0, 24.0, 24.0, 150.0], "shape": "circle", "r": 5.0, "arc": 6.28, "kb": 8.0, "stg": 0.9, "lunge": 2.0, "a0": -90, "a1": 630, "wp": 0.1, "pose": "spin", "shake": 9.0, "stop": 0.1, "col": Color(0.7, 0.6, 1), "ring": true, "push": [[0.1, 5.0]], "iframes": 2.4},
	"u_spear": {"name": "Rompecielos", "d": 3.1, "hits": [0.54], "dmg": [170.0], "shape": "line", "r": 9.5, "arc": 0.0, "width": 3.0, "kb": 12.0, "stg": 1.4, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.1, "pose": "thrust", "shake": 11.0, "stop": 0.16, "col": Color(0.7, 1, 1), "ring": true, "push": [[0.28, 13.0]], "iframes": 2.6},
	"u_whip": {"name": "Espiral Aurora", "d": 3.1, "hits": [0.42, 0.52, 0.61, 0.73], "dmg": [32.0, 32.0, 32.0, 120.0], "shape": "circle", "r": 6.0, "arc": 6.28, "kb": 7.0, "stg": 0.8, "lunge": 0.0, "a0": 0, "a1": 720, "wp": 0.1, "pose": "spin", "shake": 8.0, "stop": 0.08, "col": Color(1, 0.6, 0.9), "ring": true, "push": [[0.1, 4.0]], "iframes": 2.6},
	"u_dagger": {"name": "Torbellino Eclipse", "d": 3.3, "hits": [0.33, 0.37, 0.41, 0.45, 0.49, 0.53, 0.57, 0.70], "dmg": [20.0, 20.0, 20.0, 20.0, 20.0, 20.0, 20.0, 140.0], "shape": "circle", "r": 5.0, "arc": 6.28, "kb": 5.0, "stg": 0.7, "lunge": 0.0, "a0": 0, "a1": 1440, "wp": 0.1, "pose": "spin", "shake": 7.0, "stop": 0.05, "col": Color(0.6, 1, 1), "ring": true, "push": [[0.2, 7.0], [0.31, 8.0], [0.37, 7.0], [0.43, 7.0], [0.49, 7.0], [0.56, 6.0], [0.66, 9.0]], "iframes": 2.8},
}
## Tiempos del combo ligero/pesado de la espada con los clips acrobáticos propios (sobrescriben ATK en la clase espada).
const SWORD_OV := {
	"l1": {"d": 0.50, "hits": [0.46], "dmg": [18.0]}, "l2": {"d": 0.46, "hits": [0.42], "dmg": [19.0]}, "l3": {"d": 0.66, "hits": [0.70], "dmg": [22.0]},
	"l4": {"d": 0.90, "hits": [0.42, 0.62], "dmg": [16.0, 20.0]}, "l5": {"d": 0.90, "hits": [0.50], "dmg": [40.0]},
}
## Arbol de combos: ataque actual -> siguiente segun L (ligero) o H (pesado). Raiz: L -> l1, H -> h_horiz.
const TREE := {
	"l1": {"L": "l2", "H": "h_thrust"},
	"l2": {"L": "l3", "H": "h_horiz"},
	"l3": {"L": "l4", "H": "h_over"},
	"l4": {"L": "l5", "H": "h_horiz"},
	"l5": {"L": "l1", "H": "h_charged"},
	"h_horiz": {"L": "l3", "H": "h_over"}, "h_thrust": {"L": "l4", "H": "h_horiz"}, "h_over": {"L": "l1", "H": "h_charged"},
	"dash_atk": {"L": "l2", "H": "h_horiz"}, "counter": {"L": "l1", "H": "h_over"},
}

## Pistolas de plasma: "gun" = {n proyectiles, spread (rad, TAU = radial), lat (separacion lateral), spd, beam}. Mismo formato que ATK para reutilizar la maquina de estados.
const GUN := {
	"p1": {"name": "Disparo", "d": 0.20, "hits": [0.30], "dmg": [9.0], "gun": {"n": 1}, "pose": "gun", "kb": 1.5, "stg": 0.12, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.3, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 0.0, "stop": 0.0, "col": Color(0.5, 0.95, 1)},
	"p2": {"name": "Disparo doble", "d": 0.24, "hits": [0.30], "dmg": [8.0], "gun": {"n": 2, "lat": 0.28}, "pose": "gun", "kb": 2.0, "stg": 0.15, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.3, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 0.5, "stop": 0.0, "col": Color(0.5, 0.95, 1)},
	"p3": {"name": "Ráfaga final", "d": 0.46, "hits": [0.22, 0.42, 0.62], "dmg": [8.0, 8.0, 11.0], "gun": {"n": 2, "lat": 0.3, "spread": 0.16}, "pose": "gun", "kb": 2.5, "stg": 0.2, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.2, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 1.0, "stop": 0.0, "col": Color(0.6, 1, 1)},
	"pshort": {"name": "Disparo cargado", "d": 0.28, "hits": [0.3], "dmg": [26.0], "gun": {"n": 1, "big": true}, "pose": "gun", "kb": 6.0, "stg": 0.5, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.3, "shape": "line", "r": 14.0, "arc": 0.0, "shake": 2.0, "stop": 0.04, "col": Color(0.7, 1, 1)},
	"pmega": {"name": "Megadisparo", "d": 0.70, "hits": [0.32], "dmg": [62.0], "gun": {"beam": true}, "pose": "gun", "kb": 12.0, "stg": 1.0, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.3, "shape": "line", "r": 11.0, "arc": 0.0, "width": 2.4, "shake": 8.0, "stop": 0.12, "col": Color(0.7, 1, 1)},
	"p360": {"name": "Ráfaga 360°", "d": 0.80, "hits": [0.34, 0.56], "dmg": [11.0, 13.0], "gun": {"n": 12, "spread": 6.2832}, "pose": "gun", "kb": 4.0, "stg": 0.3, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.3, "shape": "circle", "r": 12.0, "arc": 6.28, "shake": 3.0, "stop": 0.03, "col": Color(0.6, 1, 1)},
	"pcounter": {"name": "Contraataque", "d": 0.40, "hits": [0.40], "dmg": [14.0], "gun": {"n": 5, "spread": 0.9}, "pose": "gun", "kb": 8.0, "stg": 0.9, "lunge": 0.0, "a0": 0, "a1": 0, "wp": 0.3, "shape": "line", "r": 12.0, "arc": 0.0, "shake": 4.0, "stop": 0.08, "col": Color(1, 0.95, 0.6)},
}
const GTREE := {"p1": {"L": "p2"}, "p2": {"L": "p3"}, "p3": {"L": "p1"}}
## Nombres de fotograma por clase (logico -> hoja de pistolas)
const PMAP := {"guard": "pguard", "gw": "pgw", "aw1": "paw1", "aw2": "paw2", "sequip": "pequip", "jmp": "pjmp", "fall": "proll", "slam": "pland", "cprep": "gcharge", "land": "pland",
	"dash": "pjmp", "roll": "proll", "parry": "pparry", "counter": "pcounter", "sconj": "pconj", "sman": "pman"}
const PANIM := {
	"p1": [[0.0, "g1"]], "p2": [[0.0, "g2"]], "p3": [[0.0, "g2"], [0.35, "g3"]],
	"pshort": [[0.0, "gaim"]], "pmega": [[0.0, "gaim"], [0.30, "gmega"]],
	"p360": [[0.0, "p360a"], [0.25, "p360b"], [0.70, "p360c"]],
	"pcounter": [[0.0, "pparry"], [0.34, "pcounter"]],
	"summon": [[0.0, "pconj"], [0.42, "pman"], [0.76, "pequip"]], "sheathe": [[0.0, "pequip"], [0.5, "pman"]],
	"dodge": [[0.0, "pjmp"], [0.30, "proll"], [0.78, "pland"]],
}
## Armas de cuerpo a cuerpo nuevas: se derivan de los ataques de la espada con multiplicadores (duracion, alcance, arco, dano, empuje, aturdimiento, impulso).
## `line` = los ataques en cono pasan a ser estocadas en linea de ese ancho (lanza). Los clips de animacion de cada arma son propios (hojas `<arma>_*`).
const WMOD := {
	"scythe": {"d": 1.25, "r": 1.30, "arc": 1.35, "dmg": 1.40, "kb": 1.4, "stg": 1.2, "lunge": 0.7},
	"spear": {"d": 0.88, "r": 1.50, "arc": 1.0, "dmg": 0.95, "kb": 1.0, "stg": 0.9, "lunge": 1.3, "line": 1.5},
	"dagger": {"d": 1.0, "r": 0.78, "arc": 1.0, "dmg": 1.0, "kb": 0.7, "stg": 0.8, "lunge": 1.15},
	"whip": {"d": 0.80, "r": 1.90, "arc": 0.60, "dmg": 0.72, "kb": 0.5, "stg": 0.7, "lunge": 0.25},
}
## Dagas: combo mas rapido y ligero que el de la espada (duraciones y daños propios; el resto sale de WMOD["dagger"]).
const DAGGER_OV := {
	"l1": {"d": 0.40, "hits": [0.46], "dmg": [10.0]}, "l2": {"d": 0.40, "hits": [0.44], "dmg": [11.0]}, "l3": {"d": 0.56, "hits": [0.44], "dmg": [13.0]},
	"l4": {"d": 0.80, "hits": [0.40, 0.62], "dmg": [10.0, 12.0]}, "l5": {"d": 0.70, "hits": [0.46], "dmg": [26.0]},
}
static var _vc := {}
## Ataque `id` de la clase `cls` (espada = datos base; GUN = pistolas).
static func atk(cls: String, id: String) -> Dictionary:
	if GUN.has(id): return GUN[id]
	if ULT.has(id): return ULT[id]
	if cls == "sword" and SWORD_OV.has(id):
		var k := "sw" + id
		if not _vc.has(k): var o: Dictionary = ATK[id].duplicate(true); o.merge(SWORD_OV[id], true); _vc[k] = o
		return _vc[k]
	if not WMOD.has(cls): return ATK[id]
	var key := cls + id
	if _vc.has(key): return _vc[key]
	var m: Dictionary = WMOD[cls]; var a: Dictionary = ATK[id].duplicate(true)
	a["d"] = float(a["d"]) * float(m["d"]); a["r"] = float(a["r"]) * float(m["r"]); a["arc"] = minf(float(a["arc"]) * float(m["arc"]), 6.28) if a["shape"] != "circle" else a["arc"]
	a["kb"] = float(a["kb"]) * float(m["kb"]); a["stg"] = float(a["stg"]) * float(m["stg"]); a["lunge"] = float(a["lunge"]) * float(m["lunge"])
	a["dmg"] = a["dmg"].map(func(x): return float(x) * float(m["dmg"]))
	if m.has("line") and a["shape"] == "cone": a["shape"] = "line"; a["width"] = float(m["line"]); a["arc"] = 0.0
	if cls == "dagger" and DAGGER_OV.has(id): a.merge(DAGGER_OV[id], true)
	_vc[key] = a; return a

const CRIT_CHANCE := 0.15
const CRIT_MULT := 1.8

## Secuencias de fotogramas (hojas del protagonista, 8 direcciones): [fraccion del ataque, fotograma]. Entre dos se funde (CROSS).
const CROSS := 0.12
const ANIM := {
	"l1": [[0.0, "guard"], [0.30, "a1"]],
	"l2": [[0.0, "a1"], [0.28, "a2"]],
	"l3": [[0.0, "a2"], [0.34, "a3"]],
	"l4": [[0.0, "sprep"], [0.26, "sring"], [0.70, "sfin"]],
	"l5": [[0.0, "a3"], [0.40, "sfin"]],
	"h_over": [[0.0, "sprep"], [0.45, "a3"]],
	"h_horiz": [[0.0, "sprep"], [0.42, "a2"]],
	"h_thrust": [[0.0, "guard"], [0.40, "counter"]],
	"h_charged": [[0.0, "crel"], [0.46, "cwave"]],
	"summon": [[0.0, "sconj"], [0.42, "sman"], [0.76, "sequip"]],
	"sheathe": [[0.0, "sequip"], [0.5, "sman"]],
	"dash_atk": [[0.0, "dash"], [0.30, "a1"]],
	"counter": [[0.0, "parry"], [0.38, "counter"]],
	"dodge": [[0.0, "dash"], [0.30, "roll"], [0.78, "land"]],
}
