class_name Story
extends RefCounted
## Modo historia: seis capítulos (uno por planeta) con escenas en la nave al despertar, a mitad de cada capítulo y al vencer a cada jefe final.
## El siguiente paso sale siempre del árbol real de operaciones (lo necesario para llegar a MissionDefs.FINAL). Lo visto se guarda en Profile.d["story"].
const CH := ["LA CANCIÓN DE LA COLMENA", "LA CELDA VERDE", "LA TUMBA VACÍA", "SEIS DEDOS BAJO EL HIELO", "PIEZA 0001", "EL ÚLTIMO JARDÍN"]
const MID := ["c4", "f6", "s5", "n5", "p6", "a4"]   # operación principal tras la que llega la escena central del capítulo
## Escenas en orden: id, operación que la dispara ("" = desde el principio), planeta de fondo, título, subtítulo y diálogo.
const S := [
	{"id": "pro", "m": "00030", "op": "", "z": 0, "t": "PROJECT ECLIPSE", "s": "Capítulo 1 · La canción de la Colmena", "l": [
		["oraculo", "Cápsula siete, abierta. Respira despacio: llevas mucho tiempo sin hacerlo."], ["oraculo", "Soy ORÁCULO, la inteligencia de esta nave. Tú eres Eclipse. Del resto no queda registro."],
		["oraculo", "Una plaga llamada la Colmena ha tomado seis mundos. En cada uno hay un sello. Juntos mantienen cerrada una puerta que nadie debería abrir."],
		["iria", "¿Hay alguien en esa nave? Comandante Iria Sol, desde la Plaza del Eclipse. He perdido a mi escuadrón. Necesito ayuda ya."], ["oraculo", "El primer sello está justo ahí. Ve al Arsenal y elige un arma. Te marco el camino."]]},
	{"id": "mid0", "m": "3020", "op": "c4", "z": 0, "t": "LAS AGUJAS CALLAN", "s": "Capítulo 1 · La canción de la Colmena", "l": [
		["iria", "Esas agujas no eran antenas. Eran gargantas. La Colmena canta, y todo el que escucha acaba obedeciendo."], ["oraculo", "La canción empezó a sonar hace once mil años. El mismo día en que se cerró tu cápsula."],
		["iria", "¿Y lo dices ahora?"], ["oraculo", "Acabo de encontrar la fecha. Sugiero visitar el cráter del este."]]},
	{"id": "fin0", "m": "3000", "op": "c12", "z": 0, "t": "SILENCIO EN LA PLAZA", "s": "Primer sello recuperado", "l": [
		["iria", "Se acabó. La plaza está en silencio. Esta noche enterraré a los míos. Gracias, Eclipse."], ["oraculo", "La aguja que dejaste en pie ha bajado la voz. Ya no llama a nadie. Cuenta hacia atrás.", 0, "0b"], ["oraculo", "Dentro del sello hay un mapa con seis mundos. El segundo punto parpadea."], ["oraculo", "Es un bosque. Según mis datos, ahí no debería crecer nada."]]},
	{"id": "in1", "m": "100", "op": "c12", "z": 1, "t": "CAPÍTULO 2", "s": "La celda verde", "l": [
		["nenu", "¡Por fin alguien con motores! Archivista Nenúfar. Estudio unas ruinas más antiguas que cualquier pueblo conocido."], ["nenu", "Quienes las levantaron tenían seis dedos en cada mano. Y dejaron instrucciones por todas partes."],
		["oraculo", "El segundo sello está en el centro del bosque y la Colmena ha echado raíces encima. Prepárate bien: aquí pegan más fuerte."]]},
	{"id": "mid1", "m": "0321", "op": "f6", "z": 1, "t": "EL PRIMER MURO", "s": "Capítulo 2 · La celda verde", "l": [
		["nenu", "He traducido el primer muro. No pone «templo». Pone «guardianes en pruebas»."], ["nenu", "La Colmena no nació sola, Eclipse. Alguien la fabricó. Y después la dejó aquí."], ["oraculo", "Traducción discutible. Sigamos hacia el Corazón."], ["nenu", "Tu nave se ha puesto nerviosa. ¿Las naves se ponen nerviosas?"]]},
	{"id": "fin1", "m": "3001", "op": "f17", "z": 1, "t": "LA CELDA SE ABRE", "s": "Segundo sello recuperado", "l": [
		["nenu", "El Coloso no impedía que entráramos. Impedía que algo saliera. Y llevaba siglos haciéndolo solo."], ["nenu", "Desde que publicamos el muro me escriben de medio sector. La gente quiere saber quién nos fabricó.", 1, "1a"], ["oraculo", "El mapa señala ahora Sahir. Un mar de arena con muchos barcos y ningún puerto."], ["nenu", "Yo sigo leyendo. Si encuentro tu nombre en un muro, te llamo."]]},
	{"id": "in2", "m": "110", "op": "f17", "z": 2, "t": "CAPÍTULO 3", "s": "La tumba vacía", "l": [
		["zahra", "¡Eh, la nave bonita! Zahra Veleta, chatarrera. Si vienes por el sello, ponte a la cola: la Emperatriz lleva años sentada encima."], ["zahra", "Conozco cada pecio de Sahir porque los he desguazado yo. A casi todos los derribó ella."], ["oraculo", "Tercer sello localizado en la Fosa Real. Una tormenta la cubre. Habrá que apagarla."]]},
	{"id": "mid2", "m": "33201", "op": "s5", "z": 2, "t": "LOS MURALES", "s": "Capítulo 3 · La tumba vacía", "l": [
		["zahra", "He visto los murales. Hay una cola de reyes esperando ante una tumba. Y la tumba está vacía."], ["nenu", "Zahra, mándame esas fotos. La figura del final lleva tu armadura, Eclipse. Este muro tampoco pienso enseñárselo a nadie.", 3, "1b"], ["nenu", "Zahra, mándame esas fotos. La figura del final lleva tu armadura, Eclipse.", 3, "1a"], ["oraculo", "Una coincidencia de diseño."], ["zahra", "Claro. Y yo devuelvo todo lo que encuentro."]]},
	{"id": "fin2", "m": "130", "op": "s8", "z": 2, "t": "LA FOSA REAL", "s": "Tercer sello recuperado", "l": [
		["zahra", "Por mi madre. Ya puede descansar. Y yo también, un rato."], ["zahra", "La tumba tenía una placa con un número. Un siete. ¿Te dice algo?"], ["oraculo", "La escarcha del aguijón viene de Nivara. Pongo rumbo. Hablaremos del número en otro momento."]]},
	{"id": "in3", "m": "3003", "op": "s8", "z": 3, "t": "CAPÍTULO 4", "s": "Seis dedos bajo el hielo", "l": [
		["brim", "Aquí la doctora Brim, estación Boreal. Queda una persona de guardia. Hola."], ["brim", "Las medicinas de Sahir llegaron anoche. No sé cómo se dan las gracias por eso. Gracias.", 1, "2a"], ["brim", "El cuarto sello está bajo el lago. Lo sé porque algo lleva seis años dando vueltas a su alrededor sin cansarse."], ["oraculo", "El frío conserva muy bien las cosas. También los archivos. Cuidado con lo que leéis."]]},
	{"id": "mid3", "m": "0322", "op": "n5", "z": 3, "t": "EL DIARIO CONGELADO", "s": "Capítulo 4 · Seis dedos bajo el hielo", "l": [
		["brim", "He descongelado un diario de los constructores. Habla de siete guardianes: seis para los sellos y uno para la puerta."], ["brim", "El séptimo se negó. Escribieron: «Que duerma. Ya cambiará de idea»."], ["oraculo", "Doctora, ese archivo no estaba autorizado."], ["brim", "Aquí la única que autoriza soy yo. Piénsalo, Eclipse."]]},
	{"id": "fin3", "m": "1003", "op": "n8", "z": 3, "t": "EL LAGO SE CALIENTA", "s": "Cuarto sello recuperado", "l": [
		["brim", "Por fin hay silencio. No sabía que pudiera sonar tan bien."], ["oraculo", "El calor del lago sube desde otro mundo. Pyraxis."], ["brim", "Mi equipo ya está de pie. Hoy hay cola para el café y me ha dado la risa.", 1, "3a"], ["brim", "Ahí fabricaban a los guardianes. Si queda alguna respuesta, estará fundida en metal."]]},
	{"id": "in4", "m": "1121", "op": "n8", "z": 4, "t": "CAPÍTULO 5", "s": "Pieza 0001", "l": [
		["bruno", "¡Por mi yunque, visita! Bruno Tungsteno, maestro forjador. Pasa, pasa, que solo quema un poco."], ["bruno", "Esta forja trabaja sola desde hace once mil años. Nueve mil novecientos noventa y nueve moldes, todos con la misma silueta."],
		["oraculo", "El quinto sello está en la caldera del norte. No hace falta mirar los moldes."], ["bruno", "Cuando una máquina dice eso, me entran unas ganas de mirar..."]]},
	{"id": "mid4", "m": "3301", "op": "p6", "z": 4, "t": "TU TALLA", "s": "Capítulo 5 · Pieza 0001", "l": [
		["bruno", "El prototipo lleva grabado un 0001. He medido el hueco del molde. Es tu talla, Eclipse. Al milímetro."], ["nenu", "Entonces la Colmena no conquista mundos. Busca. Cada criatura es un intento fallido de repetirte."], ["oraculo", "No tengo comentarios."], ["bruno", "Nunca había oído a una nave tragar saliva."]]},
	{"id": "fin4", "m": "1003", "op": "p8", "z": 4, "t": "LA FORJA SE APAGA", "s": "Quinto sello recuperado", "l": [
		["bruno", "¡Al yunque con la pieza 0001! Y la forja, apagada. Casi me da pena. Casi."], ["oraculo", "Queda un sello, en Aetheris. Allí vivieron los constructores."], ["bruno", "Los moldes que salvaste ya hacen arados. ¡Arados! Con esa puntería.", 1, "4b"], ["oraculo", "Cuando lleguemos te harán una oferta. Escúchala entera antes de responder."]]},
	{"id": "in5", "m": "033", "op": "p8", "z": 5, "t": "CAPÍTULO 6", "s": "El último jardín", "l": [
		["sexta", "Soy Sexta, la jardinera. Los constructores se fueron y yo seguí regando. Nadie me dijo que parara."], ["sexta", "El Serafín guarda el último sello. Cuenta los días que faltan para que vuelvas."], ["oraculo", "Seis sellos cierran la puerta desde fuera. Alguien tenía que sostenerla desde dentro. Para eso servía el séptimo."]]},
	{"id": "mid5", "m": "3313", "op": "a4", "z": 5, "t": "LA SILLA NÚMERO SIETE", "s": "Capítulo 6 · El último jardín", "l": [
		["sexta", "En la biblioteca hay una silla con tu número. La tela está nueva: nunca llegaste a sentarte."], ["nenu", "Lo encontré, Eclipse. Está en el último muro. Dice: «El séptimo pidió olvidar»."], ["iria", "Da igual lo que ponga ese muro. Aquí nadie te conoce por un número.", 1], ["oraculo", "Cuando caiga el Serafín te lo contaré todo. Te lo prometo."]]},
	{"id": "fin5", "m": "13", "op": "a8", "z": 5, "t": "SEIS SELLOS", "s": "La puerta se cierra", "l": [
		["sexta", "El Serafín descansa. Por primera vez en once mil años, nadie cuenta los días."], ["oraculo", "Me pediste olvidar. No querías cumplir una condena que no elegiste. Borré el registro y guardé el secreto."]]}]

## Decisiones: una por planeta (en la escena central) y la última al cerrar la historia. Cada opción cambia quién acude en tu ayuda en las misiones de ese planeta (Aid), el premio y frases y final de la historia.
## q = pregunta (la hace `who`), a = opciones {t: texto, r: respuesta, h: ayuda (Aid.DEF), rw: premio}. Lo elegido se guarda en Profile.d["choice"] = {"0": "a"…}. Las frases con cuarto valor "1a" solo salen si en el planeta 2 elegiste la primera opción.
const ASK := {
	"mid0": {"z": 0, "who": "iria", "q": "Queda una aguja en pie, junto a la plaza. Tú mandas: ¿la derribamos?", "a": [
		{"t": "Derríbala. Que no vuelva a cantarle a nadie.", "h": "salva", "rw": {"cr": 900, "rep": {"alba": 80}}, "r": [["iria", "Artillería, fuego. ... Eso ha sentado muy bien. Si te ves en apuros en la plaza, llámanos: apuntaremos igual de bien.", 1]]},
		{"t": "Déjala. Quiero escuchar lo que dice.", "h": "eco", "rw": {"mats": {"Datos del Nido": 4}, "rep": {"archivo": 80}}, "r": [["iria", "Espero que sepas lo que haces. Pondré guardia alrededor.", 2], ["oraculo", "Puedo tocar su nota al revés. Si la Colmena te rodea en la plaza, la haré callar.", 0]]}]},
	"mid1": {"z": 1, "who": "nenu", "q": "Este muro cambia la historia de seis mundos. ¿Lo publico o lo guardamos?", "a": [
		{"t": "Publícalo. Todo el mundo merece saberlo.", "h": "glifo", "rw": {"cr": 600, "rep": {"archivo": 100}}, "r": [["nenu", "¡Sí! Digo... sí. Y los glifos de los guardianes también. Cuando te cerquen en el bosque, te leeré sus puntos débiles.", 1]]},
		{"t": "Guárdalo. Aún no sabemos quién escucha.", "h": "escudo", "rw": {"mats": {"Cristal de Éter": 5}}, "r": [["nenu", "Un secreto más para la estantería. De acuerdo. Pero pesa.", 3], ["oraculo", "Agradezco la prudencia. En el bosque te cubriré con el protocolo de la cápsula.", 1]]}]},
	"mid2": {"z": 2, "who": "zahra", "q": "En la tumba había un cargamento sellado: medicinas para Nivara. Valen una fortuna. ¿Qué hacemos?", "a": [
		{"t": "Que lleguen a Nivara. Hay alguien esperándolas.", "h": "cura", "rw": {"mats": {"Célula de Éter": 1}, "items": {"inyector": 3}}, "r": [["zahra", "Sabía que dirías eso. Ya había puesto rumbo. No se lo cuentes a nadie, que tengo una reputación.", 1], ["brim", "¿Hola? Me llega un manifiesto de carga. Quien seáis: si os hacéis daño en Sahir, os mando mi botiquín.", 1]]},
		{"t": "Véndelas. Necesitamos los recursos.", "h": "carga", "rw": {"cr": 3200, "mats": {"Aleación Estelar": 2}}, "r": [["zahra", "Negocios son negocios. Te guardo tu parte... y si te rodean, te dejo caer un contenedor encima. Encima de ellos, digo.", 2]]}]},
	"mid3": {"z": 3, "who": "brim", "q": "Mi equipo sigue en criosueño bajo el laboratorio. Despertarlos ahora es arriesgado. ¿Tú qué harías?", "a": [
		{"t": "Despiértalos. Llevan demasiado tiempo solos.", "h": "hielo", "rw": {"cr": 1200, "mats": {"Núcleo Tecnológico": 2}}, "r": [["brim", "Cuatro latidos. Cinco. ¡Cinco! Dicen que tienen frío y que quién ha tocado sus cosas.", 1], ["brim", "Quieren ayudar. Si te acorralan en Nivara, congelarán el suelo que pisan ellos, no el tuyo.", 1]]},
		{"t": "Que duerman hasta que haya paz.", "h": "vela", "rw": {"mats": {"Cristal de Éter": 6, "Datos del Nido": 3}}, "r": [["brim", "Tienes razón. Seguiré de guardia yo sola. Se me da bien.", 3], ["brim", "Y también velaré por ti: si tus constantes caen, no te suelto hasta que suban.", 0]]}]},
	"mid4": {"z": 4, "who": "bruno", "q": "Cuando caiga el Coloso, la forja obedecerá a quien le hable. ¿Qué le decimos?", "a": [
		{"t": "Que se apague. No quiero más copias.", "h": "yunque", "rw": {"cr": 1500, "mats": {"Hoja Energética": 2}}, "r": [["bruno", "¡Bien dicho! Le quito el corazón y me quedo el martillo. Si te aprietan en Pyraxis, ¡golpeo yo!", 1]]},
		{"t": "Que trabaje para nosotros.", "h": "copias", "rw": {"mats": {"Núcleo Biomecánico": 4, "Aleación Estelar": 2}}, "r": [["bruno", "Hmm. Una herramienta no tiene la culpa de quién la usa. Vale.", 0], ["oraculo", "Hay nueve mil novecientos noventa y nueve moldes con tu silueta. Algunos lucharán a tu lado.", 3]]}]},
	"mid5": {"z": 5, "who": "sexta", "q": "La silla sigue ahí, con tu número. ¿Qué hago con ella?", "a": [
		{"t": "Quémala. No voy a sentarme nunca.", "h": "jardin", "rw": {"cr": 2000, "mats": {"Célula de Éter": 2}}, "r": [["sexta", "Con sus cenizas crecerá algo mejor. El jardín está de tu parte, visitante: aquí las raíces sujetan a quien te haga daño.", 1]]},
		{"t": "Déjala. Quiero recordar quién era.", "h": "siete", "rw": {"mats": {"Cristal de Éter": 8, "Hoja Energética": 1}}, "r": [["sexta", "Entonces le quitaré el polvo. Los recuerdos también se riegan.", 0], ["oraculo", "Te devolveré uno cuando lo necesites. El de cómo peleabas.", 3]]}]},
	"fin5": {"z": 6, "who": "oraculo", "q": "Con los seis sellos en la nave, la puerta es tuya. Nadie te obliga a nada. ¿Qué hacemos con ella?", "a": [
		{"t": "Cerrarla para siempre y vivir.", "s": "Final «Siete sillas vacías»", "n": "SIETE SILLAS VACÍAS", "rw": {"cr": 5000, "dust": 300}, "r": [["oraculo", "Sellos alineados. La puerta aguanta sola. Nadie tiene que quedarse dentro, ni hoy ni nunca.", 1], ["sexta", "Once mil años esperando a que alguien se levantara de la mesa. Qué ruido tan bonito.", 1]]},
		{"t": "Vigilarla entre todos, por turnos.", "s": "Final «La guardia de los siete»", "n": "LA GUARDIA DE LOS SIETE", "rw": {"cr": 5000, "dust": 300}, "r": [["iria", "Siete guardianes, siete turnos. El primero es mío. Y esta vez nadie monta guardia a solas.", 1], ["zahra", "Yo cobro por adelantado.", 1], ["oraculo", "He añadido vuestros nombres a la lista. El séptimo hueco ya no pone un número. Pone «Eclipse».", 1]]},
		{"t": "Abrirla. Quiero ver qué hay al otro lado.", "s": "Final «La puerta abierta»", "n": "LA PUERTA ABIERTA", "rw": {"cr": 5000, "dust": 300}, "r": [["oraculo", "Eclipse, eso no estaba en ningún plan. ... Abriendo.", 3], ["nenu", "No hay oscuridad. Hay... una escalera. Y al final, una aguja que no sale en ningún mapa.", 3], ["oraculo", "Los constructores no huyeron del enemigo. Subieron. Podemos seguirlos cuando quieras.", 0]]}],
		"e": [["iria", "En la plaza han plantado un árbol donde estaba la última aguja. Lleva los nombres de mi escuadrón.", 1, "0a"], ["oraculo", "La aguja de la plaza ha terminado de contar. Su última nota ha sido una despedida.", 0, "0b"],
			["nenu", "El muro ya se estudia en las escuelas de seis mundos. He suspendido a un alumno mío. Estoy muy orgullosa.", 1, "1a"], ["nenu", "Hoy he publicado el muro. Ya no escucha nadie malo. ¿Ves? Sé guardar un secreto... un rato.", 1, "1b"],
			["brim", "Gracias a tus medicinas, Nivara vuelve a tener un pueblo. Hay niños. Hacen muchísimo ruido.", 1, "2a"], ["zahra", "Con lo de las medicinas compré un barco. Y luego otro cargamento, y lo mandé a Nivara. ¿Contento? Pues ya está.", 1, "2b"],
			["brim", "Mi equipo ha reabierto la Boreal. Han votado: sigo haciendo el café yo.", 1, "3a"], ["brim", "Los he despertado esta mañana. Les he dicho que hay paz. Qué bien suena dicho en voz alta.", 1, "3b"],
			["bruno", "La forja está fría como una cueva. Duermo la siesta dentro. ¡Nadie me molesta!", 1, "4a"], ["bruno", "La forja ya no hace guardianes: hace puentes. Todos con tu silueta en la barandilla, eso sí.", 1, "4b"],
			["sexta", "Donde ardió la silla ha salido una flor que no conozco. Once mil años, y todavía hay sorpresas.", 1, "5a"], ["sexta", "He puesto la silla en tu nave, junto a las demás. Ahora es solo una silla.", 1, "5b"],
			["oraculo", "Detecto planetas nuevos encendiéndose en el vacío. ¿Descansamos, Eclipse, o seguimos?", 1]]}}
static func choice(z: int) -> String: Profile.load_p(); return String(Profile.d["choice"].get(str(z), ""))
static func option(z: int) -> Dictionary:   # la opción elegida ({} = aún ninguna)
	for k in ASK: if int(ASK[k]["z"]) == z and choice(z) != "": return ASK[k]["a"]["abc".find(choice(z))]
	return {}
static func ending() -> String: return String(option(6).get("n", ""))
## Guarda la decisión de una escena; el premio solo se cobra la primera vez.
static func choose(id: String, i: int) -> void:
	var k := str(ASK[id]["z"]); var first: bool = not Profile.d["choice"].has(k); Profile.d["choice"][k] = "abc"[i]; if first: Profile.grant(ASK[id]["a"][i]["rw"])
	Profile.save()
## Diálogo de una escena: [[quién, texto, gesto]…], solo con las frases que tocan según lo decidido. Si trae decisión añade ["?"] (o la respuesta, si ya se tomó).
static func rows(s: Dictionary) -> Array:
	var o: Array = []; var l: Array = s["l"]
	for i in l.size(): if _fits(l[i]): o.append([l[i][0], l[i][1], int(l[i][2]) if l[i].size() > 2 else int(String(s.get("m", "")).substr(i, 1))])
	if ASK.has(s["id"]):
		if choice(ASK[s["id"]]["z"]) == "" or Profile.test(): o.append(["?", s["id"]])
		else: o.append_array(reply(s["id"]))
	return o
static func _fits(q: Array) -> bool: return q.size() < 4 or choice(int(q[3][0])) == q[3][1]
static func reply(id: String) -> Array:
	var a: Dictionary = ASK[id]; var p := option(a["z"]); var o: Array = p["r"].duplicate(); o.append_array(a.get("e", []).filter(_fits)); if p.has("n"): o.append(["#", p["n"], "Fin de la historia · gracias por jugar"])
	return o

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
