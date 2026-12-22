class_name Zone
## Zonas desplegables: 0 = zona 1 (Plaza del Eclipse, corrupción alienígena), 1 = zona 2 (bosque), 2 = cueva del bosque. Todas se construyen con Forest.
const ZONES := [{
	"name": "ZONA 1 · PLAZA DEL ECLIPSE", "img": "res://zones/Zone_01_Corruption/Terrain/preview.jpg", "forest": true, "dir": "res://zones/Zone_01_Corruption/",
	"desc": "Ruinas invadidas por la corrupción alienígena: biomasa viva, agujas de la Colmena, río de icor tóxico, un puesto avanzado humano y la boca del nido.",
	"iso": {"S": 44.0, "OX": 5400.0, "OY": 1100.0},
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

## Configura Iso para la zona y devuelve {grid, map, ...} (todas las zonas son mapas de baldosas: ver Forest).
static func build(i: int) -> Dictionary:
	return Forest.build(ZONES[i])
