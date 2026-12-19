class_name Zone
## Zonas desplegables: imagen a pantalla completa + suelo caminable definido por un poligono en pixeles.
const ZONES := [{
	"name": "ZONA 1 · PLAZA DEL ECLIPSE", "img": "res://assets/zona1.jpg",
	"desc": "Ruinas flotantes sobre el abismo. Punto de contacto con la Colmena.",
	"iso": {"S": 44.0, "OX": 1280.0, "OY": 850.0},
	"poly": [[470,248],[810,248],[930,300],[1030,370],[1065,420],[990,480],[900,545],[830,600],[600,605],[430,550],[330,520],[240,450],[250,410],[340,330],[430,270]],
	"poly_px": [[[700,1000],[850,1090],[810,1190],[560,1300],[480,1320],[400,1350],[260,1440],[0,1449],[0,1380],[150,1330],[300,1262],[255,1235],[600,1110],[650,1060]]],
	"obst": [[868, 520, 0.9], [958, 470, 0.9]],
	"spawn_px": [1280, 850],
	"exits": [{"px": [60, 1420], "r": 2.4, "to": 1, "spawn_px": [300, 340]}],
}, {
	"name": "ZONA 2 · SENDEROS DEL ABISMO", "img": "res://assets/zona2.jpg", "mask": "res://assets/zona2_mask.png",
	"desc": "Caminos sobre barrancos y cascadas violetas. Puentes de raíces antiguas.",
	"iso": {"S": 44.0, "OX": 1288.0, "OY": 724.0},
	"obst": [],
	"spawn_px": [300, 340],
	"exits": [{"px": [160, 262], "r": 2.4, "to": 0, "spawn_px": [420, 1260]}],
}]

static func px_to_world(p: Vector2) -> Vector2:
	var a := (p.x - Iso.OX) / (Iso.C * Iso.S)               # X - Z
	var b := (p.y - Iso.OY) / (Iso.C * Iso.T * Iso.S)       # X + Z
	return Vector2((a + b) * 0.5, (b - a) * 0.5)

## Configura Iso para la zona y devuelve {grid, map}. El poligono esta en coordenadas de vista 1288 px (x2 = imagen).
static func build(i: int) -> Dictionary:
	var z: Dictionary = ZONES[i]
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
	for o in z["obst"]:
		var c := px_to_world(Vector2(o[0] * 2.0, o[1] * 2.0))
		m.pieces.append({"X": c.x, "Z": c.y, "wx": o[2] * 2.0, "wz": o[2] * 2.0, "h": 0.0})
	var exits: Array = []
	for e in z["exits"]:
		var w := px_to_world(Vector2(e["px"][0], e["px"][1]))
		exits.append({"w": w, "r": e["r"], "to": e["to"], "spawn_px": e["spawn_px"]})
		var mk := ExitMark.new(); mk.position = Iso.to_px(w.x, w.y, 0.0); m.sorter.add_child(mk)
	return {"grid": g, "map": m, "exits": exits}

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
