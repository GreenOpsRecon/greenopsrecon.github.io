class_name Story
extends RefCounted
## Modo historia: seis capítulos (uno por planeta) con escenas en la nave al despertar, a mitad de cada capítulo y al vencer a cada jefe final.
## El siguiente paso sale siempre del árbol real de operaciones (lo necesario para llegar a MissionDefs.FINAL). Lo visto se guarda en Profile.d["story"].
const CH := ["LA CANCIÓN DE LA COLMENA", "LA CELDA VERDE", "LA TUMBA VACÍA", "SEIS DEDOS BAJO EL HIELO", "PIEZA 0001", "EL ÚLTIMO JARDÍN"]
const MID := ["c4", "f6", "s5", "n5", "p6", "a4"]   # operación principal tras la que llega la escena central del capítulo
## Escenas en orden: id, operación que la dispara ("" = desde el principio), planeta de fondo, título, subtítulo y diálogo.
const S := [
	{"id": "pro", "op": "", "z": 0, "t": "PROJECT ECLIPSE", "s": "Capítulo 1 · La canción de la Colmena", "l": [
		["oraculo", "Cápsula siete, abierta. Respira despacio: llevas mucho tiempo sin hacerlo."], ["oraculo", "Soy ORÁCULO, la inteligencia de esta nave. Tú eres Eclipse. Del resto no queda registro."],
		["oraculo", "Una plaga llamada la Colmena ha tomado seis mundos. En cada uno hay un sello. Juntos mantienen cerrada una puerta que nadie debería abrir."],
		["iria", "¿Hay alguien en esa nave? Comandante Iria Sol, desde la Plaza del Eclipse. He perdido a mi escuadrón. Necesito ayuda ya."], ["oraculo", "El primer sello está justo ahí. Ve al Arsenal y elige un arma. Te marco el camino."]]},
	{"id": "mid0", "op": "c4", "z": 0, "t": "LAS AGUJAS CALLAN", "s": "Capítulo 1 · La canción de la Colmena", "l": [
		["iria", "Esas agujas no eran antenas. Eran gargantas. La Colmena canta, y todo el que escucha acaba obedeciendo."], ["oraculo", "La canción empezó a sonar hace once mil años. El mismo día en que se cerró tu cápsula."],
		["iria", "¿Y lo dices ahora?"], ["oraculo", "Acabo de encontrar la fecha. Sugiero visitar el cráter del este."]]},
	{"id": "fin0", "op": "c12", "z": 0, "t": "SILENCIO EN LA PLAZA", "s": "Primer sello recuperado", "l": [
		["iria", "Se acabó. La plaza está en silencio. Esta noche enterraré a los míos. Gracias, Eclipse."], ["oraculo", "Dentro del sello hay un mapa con seis mundos. El segundo punto parpadea."], ["oraculo", "Es un bosque. Según mis datos, ahí no debería crecer nada."]]},
	{"id": "in1", "op": "c12", "z": 1, "t": "CAPÍTULO 2", "s": "La celda verde", "l": [
		["nenu", "¡Por fin alguien con motores! Archivista Nenúfar. Estudio unas ruinas más antiguas que cualquier pueblo conocido."], ["nenu", "Quienes las levantaron tenían seis dedos en cada mano. Y dejaron instrucciones por todas partes."],
		["oraculo", "El segundo sello está en el centro del bosque y la Colmena ha echado raíces encima. Prepárate bien: aquí pegan más fuerte."]]},
	{"id": "mid1", "op": "f6", "z": 1, "t": "EL PRIMER MURO", "s": "Capítulo 2 · La celda verde", "l": [
		["nenu", "He traducido el primer muro. No pone «templo». Pone «guardianes en pruebas»."], ["nenu", "La Colmena no nació sola, Eclipse. Alguien la fabricó. Y después la dejó aquí."], ["oraculo", "Traducción discutible. Sigamos hacia el Corazón."], ["nenu", "Tu nave se ha puesto nerviosa. ¿Las naves se ponen nerviosas?"]]},
	{"id": "fin1", "op": "f17", "z": 1, "t": "LA CELDA SE ABRE", "s": "Segundo sello recuperado", "l": [
		["nenu", "El Coloso no impedía que entráramos. Impedía que algo saliera. Y llevaba siglos haciéndolo solo."], ["oraculo", "El mapa señala ahora Sahir. Un mar de arena con muchos barcos y ningún puerto."], ["nenu", "Yo sigo leyendo. Si encuentro tu nombre en un muro, te llamo."]]},
	{"id": "in2", "op": "f17", "z": 2, "t": "CAPÍTULO 3", "s": "La tumba vacía", "l": [
		["zahra", "¡Eh, la nave bonita! Zahra Veleta, chatarrera. Si vienes por el sello, ponte a la cola: la Emperatriz lleva años sentada encima."], ["zahra", "Conozco cada pecio de Sahir porque los he desguazado yo. A casi todos los derribó ella."], ["oraculo", "Tercer sello localizado en la Fosa Real. Una tormenta la cubre. Habrá que apagarla."]]},
	{"id": "mid2", "op": "s5", "z": 2, "t": "LOS MURALES", "s": "Capítulo 3 · La tumba vacía", "l": [
		["zahra", "He visto los murales. Hay una cola de reyes esperando ante una tumba. Y la tumba está vacía."], ["nenu", "Zahra, mándame esas fotos. La figura del final lleva tu armadura, Eclipse."], ["oraculo", "Una coincidencia de diseño."], ["zahra", "Claro. Y yo devuelvo todo lo que encuentro."]]},
	{"id": "fin2", "op": "s8", "z": 2, "t": "LA FOSA REAL", "s": "Tercer sello recuperado", "l": [
		["zahra", "Por mi madre. Ya puede descansar. Y yo también, un rato."], ["zahra", "La tumba tenía una placa con un número. Un siete. ¿Te dice algo?"], ["oraculo", "La escarcha del aguijón viene de Nivara. Pongo rumbo. Hablaremos del número en otro momento."]]},
	{"id": "in3", "op": "s8", "z": 3, "t": "CAPÍTULO 4", "s": "Seis dedos bajo el hielo", "l": [
		["brim", "Aquí la doctora Brim, estación Boreal. Queda una persona de guardia. Hola."], ["brim", "El cuarto sello está bajo el lago. Lo sé porque algo lleva seis años dando vueltas a su alrededor sin cansarse."], ["oraculo", "El frío conserva muy bien las cosas. También los archivos. Cuidado con lo que leéis."]]},
	{"id": "mid3", "op": "n5", "z": 3, "t": "EL DIARIO CONGELADO", "s": "Capítulo 4 · Seis dedos bajo el hielo", "l": [
		["brim", "He descongelado un diario de los constructores. Habla de siete guardianes: seis para los sellos y uno para la puerta."], ["brim", "El séptimo se negó. Escribieron: «Que duerma. Ya cambiará de idea»."], ["oraculo", "Doctora, ese archivo no estaba autorizado."], ["brim", "Aquí la única que autoriza soy yo. Piénsalo, Eclipse."]]},
	{"id": "fin3", "op": "n8", "z": 3, "t": "EL LAGO SE CALIENTA", "s": "Cuarto sello recuperado", "l": [
		["brim", "Por fin hay silencio. No sabía que pudiera sonar tan bien."], ["oraculo", "El calor del lago sube desde otro mundo. Pyraxis."], ["brim", "Ahí fabricaban a los guardianes. Si queda alguna respuesta, estará fundida en metal."]]},
	{"id": "in4", "op": "n8", "z": 4, "t": "CAPÍTULO 5", "s": "Pieza 0001", "l": [
		["bruno", "¡Por mi yunque, visita! Bruno Tungsteno, maestro forjador. Pasa, pasa, que solo quema un poco."], ["bruno", "Esta forja trabaja sola desde hace once mil años. Nueve mil novecientos noventa y nueve moldes, todos con la misma silueta."],
		["oraculo", "El quinto sello está en la caldera del norte. No hace falta mirar los moldes."], ["bruno", "Cuando una máquina dice eso, me entran unas ganas de mirar..."]]},
	{"id": "mid4", "op": "p6", "z": 4, "t": "TU TALLA", "s": "Capítulo 5 · Pieza 0001", "l": [
		["bruno", "El prototipo lleva grabado un 0001. He medido el hueco del molde. Es tu talla, Eclipse. Al milímetro."], ["nenu", "Entonces la Colmena no conquista mundos. Busca. Cada criatura es un intento fallido de repetirte."], ["oraculo", "No tengo comentarios."], ["bruno", "Nunca había oído a una nave tragar saliva."]]},
	{"id": "fin4", "op": "p8", "z": 4, "t": "LA FORJA SE APAGA", "s": "Quinto sello recuperado", "l": [
		["bruno", "¡Al yunque con la pieza 0001! Y la forja, apagada. Casi me da pena. Casi."], ["oraculo", "Queda un sello, en Aetheris. Allí vivieron los constructores."], ["oraculo", "Cuando lleguemos te harán una oferta. Escúchala entera antes de responder."]]},
	{"id": "in5", "op": "p8", "z": 5, "t": "CAPÍTULO 6", "s": "El último jardín", "l": [
		["sexta", "Soy Sexta, la jardinera. Los constructores se fueron y yo seguí regando. Nadie me dijo que parara."], ["sexta", "El Serafín guarda el último sello. Cuenta los días que faltan para que vuelvas."], ["oraculo", "Seis sellos cierran la puerta desde fuera. Alguien tenía que sostenerla desde dentro. Para eso servía el séptimo."]]},
	{"id": "mid5", "op": "a4", "z": 5, "t": "LA SILLA NÚMERO SIETE", "s": "Capítulo 6 · El último jardín", "l": [
		["sexta", "En la biblioteca hay una silla con tu número. La tela está nueva: nunca llegaste a sentarte."], ["nenu", "Lo encontré, Eclipse. Está en el último muro. Dice: «El séptimo pidió olvidar»."], ["oraculo", "Cuando caiga el Serafín te lo contaré todo. Te lo prometo."]]},
	{"id": "fin5", "op": "a8", "z": 5, "t": "SEIS SELLOS", "s": "La puerta se cierra", "l": [
		["sexta", "El Serafín descansa. Por primera vez en once mil años, nadie cuenta los días."], ["oraculo", "Me pediste olvidar. No querías cumplir una condena que no elegiste. Borré el registro y guardé el secreto."],
		["oraculo", "Con los seis sellos en la nave, la puerta aguanta sola. Nadie tiene que quedarse dentro."], ["iria", "Y si un día tiembla, aquí hay un equipo entero para sujetarla. Guardia del Alba, a tu lado."], ["zahra", "Yo cobro por adelantado."], ["oraculo", "Detecto planetas nuevos encendiéndose en el vacío. ¿Descansamos, Eclipse, o seguimos?"]]}]

static func seen(id: String) -> bool: return Profile.d["story"].has(id)
static func mark(id: String) -> void: Profile.d["story"][id] = 1; Profile.save()
static func ready(s: Dictionary) -> bool: return s["op"] == "" or Profile.done(s["op"])
## Siguiente escena pendiente ({} = ninguna).
static func pending() -> Dictionary:
	for s in S: if ready(s) and not seen(s["id"]): return s
	return {}
## Capítulo en curso (6 = historia terminada).
static func chapter() -> int:
	for z in MissionDefs.NZ: if not Profile.done(MissionDefs.FINAL[z]): return z
	return MissionDefs.NZ
## Siguiente operación principal ({} = historia terminada). Primero la que dispara la escena central, luego por nivel.
static func next() -> Dictionary:
	var z := chapter(); if z >= MissionDefs.NZ: return {}
	var l := mains(z).filter(func(o): return MissionDefs.status(o) == "open")
	l.sort_custom(func(a, b): return int(a["rec"]) < int(b["rec"]) if a["rec"] != b["rec"] else a["id"].substr(1).to_int() < b["id"].substr(1).to_int())
	return l[0] if not l.is_empty() else {}
static func mains(z: int) -> Array: return MissionDefs.zone_ops(z).filter(func(o): return NavTerm.is_main(o["id"]))
## [hechas, total] del capítulo.
static func prog(z: int) -> Array: var l := mains(z); return [l.filter(func(o): return Profile.done(o["id"])).size(), l.size()]
## Qué hace falta para abrir un planeta.
static func lock_txt(z: int) -> String: return "Recupera antes el sello de %s: completa «%s»." % [Items.nice(place(z - 1)), Items.nice(String(MissionDefs.get_op(MissionDefs.FINAL[z - 1])["name"]))]
static func place(z: int) -> String: return String(MissionDefs.ZONE_OF[z]).split(" · ")[1].split(",")[0]
