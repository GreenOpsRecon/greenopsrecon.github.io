class_name Zone
## Zonas desplegables: imagen a pantalla completa + suelo caminable definido por un poligono en pixeles.
const ZONES := [{
	"name": "ZONA 1 · PLAZA DEL ECLIPSE", "img": "res://assets/zona1.jpg",
	"desc": "Ruinas flotantes sobre el abismo. Punto de contacto con la Colmena.",
	"iso": {"S": 44.0, "OX": 1280.0, "OY": 850.0},
	"poly": [[470,248],[810,248],[930,300],[1030,370],[1065,420],[990,480],[900,545],[830,600],[600,605],[430,550],[330,520],[240,450],[250,410],[340,330],[430,270]],
	"obst": [[868, 520, 0.9], [958, 470, 0.9]],
	"spawn": [0.0, 0.0],
}]

static func px_to_world(p: Vector2) -> Vector2:
	var a := (p.x - Iso.OX) / (Iso.C * Iso.S)               # X - Z
	var b := (p.y - Iso.OY) / (Iso.C * Iso.T * Iso.S)       # X + Z
	return Vector2((a + b) * 0.5, (b - a) * 0.5)

## Configura Iso para la zona y devuelve {grid, map}. El poligono esta en coordenadas de vista 1288 px (x2 = imagen).
static func build(i: int) -> Dictionary:
	var z: Dictionary = ZONES[i]
	Iso.S = z["iso"]["S"]; Iso.OX = z["iso"]["OX"]; Iso.OY = z["iso"]["OY"]
	var poly := PackedVector2Array()
	for p in z["poly"]: poly.append(Vector2(p[0] * 2.0, p[1] * 2.0))
	var g := ShipGrid.new(); g.cell = 0.2; g.x0 = -40.0; g.z0 = -40.0; g.nx = 400; g.nz = 400
	g.g.resize(g.nx * g.nz)
	for j in g.nz:
		for k in g.nx:
			var w := Vector2(g.x0 + (k + 0.5) * g.cell, g.z0 + (j + 0.5) * g.cell)
			if Geometry2D.is_point_in_polygon(Iso.to_px(w.x, w.y, 0.0), poly): g.g[j * g.nx + k] = 1
	var m := ShipMap.new(); m.build_flat(load(z["img"]))
	for o in z["obst"]:
		var c := px_to_world(Vector2(o[0] * 2.0, o[1] * 2.0))
		m.pieces.append({"X": c.x, "Z": c.y, "wx": o[2] * 2.0, "wz": o[2] * 2.0, "h": 0.0})
	return {"grid": g, "map": m}
