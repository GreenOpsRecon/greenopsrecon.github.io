class_name Zone
## Mapas desplegables. Las zonas abiertas (z1, z2), el mapa propio de cada operación (c1…, f1…) y las mazmorras (d1…d6) están en zones/ops
## (tools/zonefactory/opgen.py) y se construyen con Forest usando el arte de su zona + el tema de color y los props comunes.
const ZONES := [
	{"id": "z1", "name": "ZONA 1 · PLAZA DEL ECLIPSE", "desc": "Ruinas invadidas por la corrupción alienígena: río de icor con dos puentes, plaza del monolito, puesto avanzado, laboratorio y cráter. Rompe los tres sellos de biomasa y desafía a la REINA DE LA COLMENA en su trono."},
	{"id": "z2", "name": "ZONA 2 · BOSQUE DE LAS RUINAS", "desc": "Bosque antiguo a ambos lados del río: templo, claros, campamentos y ruinas olvidadas. Neutraliza los tres nudos de raíz y desafía al COLOSO DE RAÍZ en su santuario."}]
const DIRS := ["res://zones/Zone_01_Corruption/", "res://zones/Zone_02_Forest/"]

## Construye el mapa `id` y deja Iso y MissionDefs listos para él.
static func build(id: String) -> Dictionary:
	var ix: Dictionary = MissionDefs.maps()[id]; MissionDefs.cur_map = id; var b := "res://zones/ops/" + id
	return Forest.build({"dir": DIRS[int(ix["zone"])], "layout": b + ".json", "collision": b + ".bin"})
