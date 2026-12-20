class_name Zone
## Zonas desplegables: imagen a pantalla completa + suelo caminable definido por un poligono en pixeles.
const ARCH := {"outer":[[1698,1015],[1700,972],[1800,844],[1820,848],[1842,834],[1865,836],[1900,850],[1930,870],[1956,892],[1956,965],[1945,1020],[1928,1068],[1910,1068],[1770,1195],[1740,1198],[1705,1150],[1700,1120]],"hole":[[1781,1202],[1788,1150],[1781,1100],[1768,1070],[1766,1000],[1775,950],[1798,908],[1830,885],[1865,880],[1890,898],[1896,935],[1896,1070],[1918,1078]],"a":[1782,1195],"b":[1910,1068]}
const ZONES := [{
	"name": "ZONA 1 · MAPA 1 · PLAZA DEL ECLIPSE", "img": "res://assets/zona1.jpg",
	"desc": "Ruinas flotantes sobre el abismo. Punto de contacto con la Colmena.",
	"iso": {"S": 44.0, "OX": 1280.0, "OY": 850.0},
	"poly": [[470,248],[810,248],[930,300],[1030,370],[1065,420],[990,480],[900,545],[830,600],[600,605],[430,550],[330,520],[240,450],[250,410],[340,330],[430,270]],
	"poly_px": [[[700,1000],[850,1090],[810,1190],[560,1300],[480,1320],[400,1350],[260,1440],[0,1449],[0,1380],[150,1330],[300,1262],[255,1235],[600,1110],[650,1060]]],
	"obst": [[865, 575, 0.7], [961, 525, 0.7]], "arches": [ARCH],
	"spawn_px": [1280, 850],
	"enemies": [[960, 700], [1560, 690], [700, 920], [2000, 920], [980, 1090]],
	"exits": [{"px": [60, 1420], "r": 2.4, "to": 1, "spawn_px": [2146, 405]}],
}, {
	"name": "ZONA 1 · MAPA 2 · SENDEROS DEL ABISMO", "img": "res://assets/zona2.jpg", "mask": "res://assets/zona2_mask.png",
	"desc": "Caminos sobre barrancos y cascadas violetas. Puentes de raíces antiguas.",
	"iso": {"S": 44.0, "OX": 1288.0, "OY": 724.0},
	"obst": [],
	"spawn_px": [2146, 405],
	"exits": [{"px": [2282, 342], "r": 2.4, "to": 0, "spawn_px": [420, 1260]}, {"px": [160, 262], "r": 2.4, "to": 2, "spawn_px": [2267, 1288]}],
	"enemies": [[522, 911], [1286, 862], [1825, 1008], [2128, 1275], [2315, 861], [956, 1067]],
}, {
	"name": "ZONA 1 · MAPA 3 · ÁRBOL ANCESTRAL", "img": "res://assets/zona3.jpg",
	"desc": "Plaza ritual bajo las raíces del gran árbol. Dos pasarelas de piedra.",
	"iso": {"S": 44.0, "OX": 1280.0, "OY": 860.0},
	"poly_px": [[[721,644],[1056,612],[1417,605],[1674,554],[1829,605],[2009,670],[2151,773],[2099,927],[2009,1043],[1855,1121],[1662,1211],[1404,1249],[1198,1249],[979,1198],[670,1108],[528,1030],[444,902],[451,773],[580,696]],[[1803,1133],[1932,1095],[2293,1269],[2499,1327],[2563,1404],[2447,1417],[2267,1352],[2009,1275],[1803,1224]],[[644,1108],[773,1133],[721,1211],[515,1314],[322,1404],[39,1449],[0,1404],[232,1301],[438,1211]]],
	"obst": [[865, 575, 0.7], [961, 525, 0.7]], "arches": [ARCH],
	"spawn_px": [2267, 1288],
	"exits": [{"px": [2486, 1352], "r": 2.4, "to": 1, "spawn_px": [300, 340]}, {"px": [103, 1410], "r": 2.4, "to": 3, "spawn_px": [2120, 380]}],
	"enemies": [[1257, 1184], [920, 987], [1950, 781], [1329, 747], [473, 903], [1638, 1142]],
}, {
	"name": "ZONA 1 · MAPA 4 · EXTRACCIÓN", "img": "res://assets/zona4.jpg",
	"desc": "Plataforma de extracción con torre de control. Fin de la Zona 1.",
	"iso": {"S": 44.0, "OX": 1390.0, "OY": 830.0},
	"poly_px": [[[2083,830],[2060,905],[1991,975],[1880,1035],[1736,1081],[1570,1110],[1390,1120],[1210,1110],[1044,1081],[900,1035],[789,975],[720,905],[697,830],[720,755],[789,685],[900,625],[1044,579],[1210,550],[1390,540],[1570,550],[1736,579],[1880,625],[1991,685],[2060,755]],[[1800,480],[2000,380],[2200,314],[2330,286],[2340,340],[2210,376],[2010,450],[1820,544]],[[1700,620],[1790,520],[1830,470],[1930,500],[1930,660],[1860,680]]],
	"obst": [[690, 540, 0.8]],
	"spawn_px": [2120, 380], "extract_px": [1390, 830], "enemies": [[1882, 853], [1677, 1077], [1052, 796], [763, 899], [1159, 1086], [1621, 611]],
	"exits": [{"px": [2310, 316], "r": 2.4, "to": 2, "spawn_px": [515, 1288]}],
}, {
	"name": "ZONA 2 · BOSQUE DE LAS RUINAS", "img": "res://zones/Zone_02_Forest/Terrain/preview.jpg", "forest": true,
	"desc": "Bosque antiguo de ruinas olvidadas: sendero de entrada, río con puente, monolito del Eclipse, claro secreto y la entrada sellada de una cueva.",
	"iso": {"S": 44.0, "OX": 5400.0, "OY": 1100.0},
}, {
	"name": "ZONA 2 · INTERIOR DE LA CUEVA", "img": "res://zones/Zone_02_Forest/Terrain/preview.jpg", "forest": true,
	"desc": "Cavernas bajo el bosque: cámaras de cristal, lago subterráneo, sala de ruinas y arena rúnica.",
	"iso": {"S": 44.0, "OX": 3400.0, "OY": 1100.0}, "w": 6800.0, "h": 4850.0,
	"layout": "res://zones/Zone_02_Forest/Terrain/cave_layout.json", "collision": "res://zones/Zone_02_Forest/Terrain/cave_collision.bin",
}]
static func px_to_world(p: Vector2) -> Vector2:
	var a := (p.x - Iso.OX) / (Iso.C * Iso.S)               # X - Z
	var b := (p.y - Iso.OY) / (Iso.C * Iso.T * Iso.S)       # X + Z
	return Vector2((a + b) * 0.5, (b - a) * 0.5)

## Configura Iso para la zona y devuelve {grid, map}. El poligono esta en coordenadas de vista 1288 px (x2 = imagen).
static func build(i: int) -> Dictionary:
	var z: Dictionary = ZONES[i]
	if z.get("forest", false): return Forest.build(z)
	Iso.S = z["iso"]["S"]; Iso.OX = z["iso"]["OX"]; Iso.OY = z["iso"]["OY"]
	var polys: Array = []
	if z.has("poly"):
		var poly := PackedVector2Array()
		for p in z["poly"]: poly.append(Vector2(p[0] * 2.0, p[1] * 2.0))
		polys.append(poly)
	for q in z.get("poly_px", []):
		var poly := PackedVector2Array()
		for p in q: poly.append(Vector2(p[0], p[1]))
		polys.append(poly)
	var mask: Image = null
	if z.has("mask"): mask = (load(z["mask"]) as Texture2D).get_image()
	var g := ShipGrid.new(); g.cell = 0.2; g.x0 = -45.0; g.z0 = -45.0; g.nx = 450; g.nz = 450
	g.g.resize(g.nx * g.nz)
	for j in g.nz:
		for k in g.nx:
			var px := Iso.to_px(g.x0 + (k + 0.5) * g.cell, g.z0 + (j + 0.5) * g.cell, 0.0)
			var ok := false
			if mask:
				var ix := int(px.x); var iy := int(px.y)
				ok = ix >= 0 and iy >= 0 and ix < mask.get_width() and iy < mask.get_height() and mask.get_pixel(ix, iy).r > 0.5
			else:
				for poly in polys:
					if Geometry2D.is_point_in_polygon(px, poly): ok = true; break
			if ok: g.g[j * g.nx + k] = 1
	var m := ShipMap.new(); m.build_flat(load(z["img"]))
	for ar in z.get("arches", []):
		m.add_overlay(load(z["img"]), ar["outer"], ar["hole"], Vector2(ar["a"][0], ar["a"][1]), Vector2(ar["b"][0], ar["b"][1]))
	for o in z["obst"]:
		var c := px_to_world(Vector2(o[0] * 2.0, o[1] * 2.0))
		m.pieces.append({"X": c.x, "Z": c.y, "wx": o[2] * 2.0, "wz": o[2] * 2.0, "h": 0.0})
	var exits: Array = []
	for e in z["exits"]:
		var w := px_to_world(Vector2(e["px"][0], e["px"][1]))
		exits.append({"w": w, "r": e["r"], "to": e["to"], "spawn_px": e["spawn_px"]})
		var mk := ExitMark.new(); mk.position = Iso.to_px(w.x, w.y, 0.0); m.sorter.add_child(mk)
	var en: Array = []
	for e in z.get("enemies", []): en.append(px_to_world(Vector2(e[0], e[1])))
	var ex: Variant = null
	if z.has("extract_px"):
		ex = px_to_world(Vector2(z["extract_px"][0], z["extract_px"][1]))
		var pad := ExtractPad.new(); pad.position = Iso.to_px(ex.x, ex.y, 0.0); m.sorter.add_child(pad); pad.z_index = -1
	return {"grid": g, "map": m, "exits": exits, "enemies": en, "extract": ex}

## Plataforma de extraccion: anillos concentricos y haz de luz.
class ExtractPad extends Node2D:
	var t := 0.0
	func _process(dt: float) -> void:
		t += dt; queue_redraw()
	func _draw() -> void:
		var c := Color(0.4, 1.0, 0.7)
		for k in 2:
			var r := 2.4 - k * 0.9
			var pts := PackedVector2Array()
			for i in 41:
				var an := TAU * i / 40.0
				pts.append(Vector2(cos(an) - sin(an), (cos(an) + sin(an)) * Iso.T) * r * Iso.C * Iso.S)
			draw_polyline(pts, Color(c, 0.9 - 0.3 * k), 3.0)
		for k in 3:
			var ph := fposmod(t * 0.5 + k / 3.0, 1.0)
			draw_line(Vector2(0, 0), Vector2(0, -160 * ph), Color(c, 0.5 * (1.0 - ph)), 6.0)

## Marca pulsante en la salida hacia otra zona.
class ExitMark extends Node2D:
	var t := 0.0
	func _process(dt: float) -> void:
		t += dt; queue_redraw()
	func _draw() -> void:
		var c := Color(0.4, 0.95, 1.0)
		for k in 3:
			var ph := fposmod(t * 0.7 + k / 3.0, 1.0)
			draw_arc(Vector2(0, -8), 20.0 + ph * 60.0, 0, TAU, 32, Color(c, 0.8 * (1.0 - ph)), 3.0)
		draw_line(Vector2(0, 0), Vector2(0, -110), Color(c, 0.4), 4.0)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -90 + sin(t * 4.0) * 6), Vector2(-14, -120 + sin(t * 4.0) * 6), Vector2(14, -120 + sin(t * 4.0) * 6)]), Color(c, 0.9))
