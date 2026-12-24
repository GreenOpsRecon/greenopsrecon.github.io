class_name Zone
## Mapas desplegables. Las zonas abiertas (z1-z6), el mapa propio de cada operación (c*, f*, s*, n*, p*, a*) y las 18 lunas (d1…d18, cada una con su mazmorra) están en zones/ops
## (tools/zonefactory/opgen.py) y se construyen con Forest usando el arte de su zona + el tema de color y los props comunes.
const ZONES := [
	{"id": "z1", "name": "ZONA 1 · PLAZA DEL ECLIPSE", "desc": "Ruinas invadidas por la corrupción alienígena: río de icor con dos puentes, plaza del monolito, puesto avanzado, laboratorio y cráter. Rompe los tres sellos de biomasa y desafía a la REINA DE LA COLMENA en su trono."},
	{"id": "z2", "name": "ZONA 2 · BOSQUE DE LAS RUINAS", "desc": "Bosque antiguo a ambos lados del río: templo, claros, campamentos y ruinas olvidadas. Neutraliza los tres nudos de raíz y desafía al COLOSO DE RAÍZ en su santuario."},
	{"id": "z3", "name": "ZONA 3 · SAHIR, MAR DE DUNAS", "desc": "Planeta desértico: cañones de arenisca, osamentas colosales, pecios semienterrados y oasis turquesa. Apaga los tres faros de arena y desafía a la EMPERATRIZ ESCORPIÓN en su fosa."},
	{"id": "z4", "name": "ZONA 4 · NIVARA, CAMPOS DE ESCARCHA", "desc": "Luna helada: lagos que se pueden cruzar a pie, grietas de agua negra, estaciones polares y titanes congelados. Funde los tres sellos de hielo y desafía al LEVIATÁN GLACIAL."},
	{"id": "z5", "name": "ZONA 5 · PYRAXIS, ARCHIPIÉLAGO ÍGNEO", "desc": "Mundo forja: islas de basalto en un mar de lava unidas por puentes de hierro, fundiciones y volcanes. Enfría las tres válvulas y desafía al COLOSO DE MAGMA."},
	{"id": "z6", "name": "ZONA 6 · AETHERIS, JARDÍN SUSPENDIDO", "desc": "Islas flotantes sobre el vacío: hongos luminosos, árboles en flor y ruinas de mármol y oro. Alinea los tres astrolabios y desafía al SERAFÍN DEL VACÍO."}]
const DIRS := ["res://zones/Zone_01_Corruption/", "res://zones/Zone_02_Forest/", "res://zones/Zone_03_Sahir/", "res://zones/Zone_04_Nivara/", "res://zones/Zone_05_Pyraxis/", "res://zones/Zone_06_Aetheris/", "res://zones/Zone_07_Moons/"]   # la 7.ª es el arte lunar, común a las 18 lunas (d1-d18)
## Carpeta de arte del mapa: la de su planeta o, en las lunas, la lunar (`art` del índice).
static func art(ix: Dictionary) -> int: return int(ix.get("art", ix["zone"]))

## Construye el mapa `id` y deja Iso y MissionDefs listos para él.
static func build(id: String) -> Dictionary:
	var ix: Dictionary = MissionDefs.maps()[id]; MissionDefs.cur_map = id; var b := "res://zones/ops/" + id
	if id.begins_with("r"): var q := MapGen.of(id).full(); q["dir"] = DIRS[int(ix["zone"])]; return Forest.build(q)   # contrato: mapa generado de su semilla
	return Forest.build({"dir": DIRS[art(ix)], "layout": b + ".json", "collision": b + ".bin"})
