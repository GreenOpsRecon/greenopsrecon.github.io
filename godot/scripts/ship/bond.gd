class_name Bond
extends RefCounted
## Relación con la tripulación. La confianza sube hablando (una vez tras cada misión), con regalos, cumpliendo misiones en su planeta y con su misión personal.
## Cada nivel trae una conversación y un premio: 1 regalo, 2 misión personal (operación b1-b6 con mapa propio), 3 vínculo (mejora permanente + estela; exige su misión) y 4 traje propio y doble ayuda en combate (Aid).
## Guardado en Profile.d["bond"][id] = {p: puntos, t: última charla, g: último regalo (contador de misiones), s: conversaciones vistas}.
const IDS := ["iria", "nenu", "zahra", "brim", "bruno", "sexta"]
const NEED := [0, 15, 40, 80, 140]; const LV := ["Contacto", "Compañía", "Amistad", "Confianza", "Familia"]
const TALK := 3; const GIFT := 5; const FAV := 9; const PLANET := 2; const OWN := 20
const L := {
	"iria": {"fav": ["Datos del Nido", "Cristal de Éter"], "fx": {"dmg": 0.05}, "fxn": "Instrucción de la Guardia", "gift": {"cr": 700, "items": {"barrera": 3}}, "say": "Buen gesto. La Guardia no olvida.", "ok": "Es justo lo que pide mi gente. ¿Cómo lo sabías?",
		"c": [["Los nombres de la lista", [["Llevo una lista. Al principio era de tareas. Ahora es de nombres.", 3], ["Cada mañana la leo entera. Si dejo de leerla, se van del todo.", 3]], ["¿Tú qué harías con una lista así?", ["Seguir leyéndola.", "Sí. Alguien tiene que hacerlo. Gracias por no decirme que lo supere.", 1], ["Dejar sitio para nombres nuevos.", "...Tienes un hueco en ella, Eclipse. En la de los vivos.", 1]]],
			["Las placas", [["He localizado la última posición de mi escuadrón. No está en el nido. Está en las afueras.", 2], ["Llegaron más lejos de lo que pensaba. Quiero sus placas de vuelta. Yo no puedo dejar el puesto.", 3], ["No es una orden. Es un favor. El primero que pido.", 0]]],
			["Cuatro placas", [["Las cuatro. Limpias. Has quitado hasta el barro.", 3], ["El sargento Olmo grabó algo detrás de la suya: «Diles que casi».", 3], ["Casi. Qué idiota. Te he puesto en mi frecuencia privada. Úsala.", 1]]],
			["Relevo", [["Me han ofrecido un despacho. Con ventana. Lejos de todo esto.", 0], ["He dicho que no. Ya tengo sitio: el camarote de la izquierda, y ronca Bruno al lado.", 1], ["Este uniforme era para el siguiente capitán. Póntelo tú.", 1]]]]},
	"nenu": {"fav": ["Fragmento de Cristal", "Datos del Nido"], "fx": {"skcd": 0.06}, "fxn": "Notas al margen", "gift": {"dust": 90, "mats": {"Cristal de Éter": 3}}, "say": "Oh, para mí. Lo archivaré en «cosas bonitas».", "ok": "¿Sabes lo que es esto? ¡Claro que lo sabes! ¡Siéntate, te lo cuento!",
		"c": [["La niña de la biblioteca", [["Crecí en una biblioteca con goteras. Aprendí a leer moviendo los libros para que no se mojaran.", 1], ["Por eso hablo rápido. Siempre creo que va a llover.", 0]], ["¿Tú recuerdas tu primer libro?", ["No recuerdo nada.", "Entonces te presto el mío. Tiene manchas, pero acaba bien.", 1], ["Creo que era este.", "¿El manual de la cápsula? Pobrecito. Eso hay que arreglarlo.", 1]]],
			["La página arrancada", [["Hay un muro en el bosque al que le falta una página. Una losa entera, arrancada con cuidado.", 2], ["Quien lo hizo no quería destruirla. Quería que alguien la buscara.", 3], ["He seguido el rastro de los glifos. Necesito tus manos y, seamos sinceros, tu arma.", 1]]],
			["Lo que decía la losa", [["La he leído tres veces. No habla de guardianes. Habla de una cocinera.", 1], ["Un constructor dejó escrita su receta de pan para cuando todo acabara. Eso es lo que escondían.", 3], ["He horneado. Está horrible. Es lo más valioso que tengo.", 1]]],
			["Tu página", [["He empezado un libro nuevo. En la primera página no pone «guardián» ni «séptimo».", 0], ["Pone: «Eclipse. Le gusta mirar por la ventana y siempre vuelve».", 1], ["La capa de las archiveras se hereda. Toma. Pesa un poco, son los bolsillos.", 1]]]]},
	"zahra": {"fav": ["Vidrio de Duna", "Componente Tecnológico"], "fx": {"spd": 0.05}, "fxn": "Trucos de duna", "gift": {"cr": 1600}, "say": "Se revende bien. ¡Es broma! Creo.", "ok": "¡Qué ojo! Esto no lo vendo ni loca.",
		"c": [["Reglas de Sahir", [["Tres reglas de Sahir: bebe antes de tener sed, no te fíes de una duna quieta y cobra primero.", 1], ["La cuarta me la inventé yo: si alguien vuelve a por ti, ya no es un cliente.", 0]], ["¿Tú volverías a por mí?", ["Ya lo he hecho.", "Ya. Por eso no te he pasado la factura. Todavía.", 1], ["¿Cuánto pagas?", "¡Ja! Así se habla. Estás aprendiendo demasiado rápido.", 1]]],
			["El barco de mi madre", [["La Emperatriz se tragó el barco de mi madre. Siempre dije que no quedó nada.", 3], ["Mentí. Quedó la caja del timón. Está enterrada en un sitio al que no me atrevo a ir.", 3], ["No la quiero para venderla. ¿Ves? Ya estoy sudando. Ve tú, anda.", 0]]],
			["La Cucharilla", [["El barco se llamaba «La Cucharilla». Porque de pequeña yo no sabía decir «carabela».", 1], ["Dentro de la caja estaba mi primer dibujo. Hay un sol, un barco y dos personas. Y un camello mal hecho.", 3], ["Es un camello estupendo. Repítelo. Gracias.", 1]]],
			["Socios", [["He hecho cuentas. Me debes una barbaridad y yo te debo la vida. Sale a cero.", 1], ["Así que socios. Mitad y mitad. Bueno, sesenta y cuarenta. Bueno, mitad y mitad.", 1], ["Esto lo cosí con velas de La Cucharilla. No lo manches.", 0]]]]},
	"brim": {"fav": ["Zafiro Boreal", "Espécimen Vivo"], "fx": {"hp": 0.05, "regen": 0.4}, "fxn": "Revisión médica", "gift": {"items": {"inyector": 5}}, "say": "Gracias. Lo pondré junto al café.", "ok": "¿Para mí? Hacía seis años que nadie... Perdona. Se me ha empañado la capucha.",
		"c": [["Seis años", [["En la Boreal hablaba con el hidrófono. Me contestaba, más o menos.", 0], ["Lo difícil no era el frío. Era no saber si seguía siendo martes.", 3]], ["¿A ti te pesa el silencio?", ["A veces.", "Entonces dejaré el canal abierto. No hace falta decir nada.", 1], ["Prefiero el ruido de aquí.", "Yo también. Ayer Bruno cantó. Fue espantoso. Lo grabé.", 1]]],
			["Los que faltan", [["Éramos nueve en la Boreal. Cinco están en criosueño. Los otros tres salieron a buscar ayuda.", 3], ["Hoy he captado una baliza. Es la suya. Sigue emitiendo después de seis años.", 3], ["No sé qué vas a encontrar. Ve preparado para las dos cosas. Yo no lo estoy.", 3]]],
			["Nueve tazas", [["Vivos. Los tres. Se refugiaron bajo el hielo y criaron setas. Setas, Eclipse.", 1], ["Dicen que cada noche encendían la baliza por si yo miraba. Y yo no miraba. Yo escuchaba.", 3], ["Hoy he sacado nueve tazas. Y una más. La tuya lleva tu nombre.", 1]]],
			["Fuera de servicio", [["He firmado mi relevo. Primera firma en seis años que no es un parte de bajas.", 1], ["Me quedo a bordo. Alguien tiene que vigilar que comas algo que no sea un inyector.", 0], ["Este abrigo aguanta cincuenta bajo cero. Y te queda mejor que a mí, qué rabia.", 1]]]]},
	"bruno": {"fav": ["Rubí Volcánico", "Núcleo Biomecánico"], "fx": {"dr": 0.05}, "fxn": "Soldadura de confianza", "gift": {"mats": {"Aleación Estelar": 2, "Núcleo Tecnológico": 1}}, "say": "¡Metal es metal! Se agradece.", "ok": "¡POR MI YUNQUE! ¡Mira cómo brilla! ¡Le voy a poner nombre!",
		"c": [["Aprendiz", [["Mi maestra me hizo barrer la forja tres años antes de dejarme tocar un martillo.", 1], ["«Primero aprende dónde cae la ceniza», decía. Todavía barro cuando me pongo triste.", 3]], ["¿Tú qué haces cuando te pones triste?", ["Entreno.", "¡Eso es barrer con otra escoba! Me gusta.", 1], ["Vengo a verte.", "...Se me ha metido hollín en el ojo. En el bueno.", 3]]],
			["Doña Contundencia", [["¿Sabes por qué no uso mi martillo bueno? Porque no lo tengo. Me lo dejé en Pyraxis.", 3], ["Se llama Doña Contundencia. Era de mi maestra. La forja se la quedó, y ahora la lleva puesta un gólem.", 2], ["Tráemela, chico. Y si el gólem se queja, dile que va de mi parte.", 1]]],
			["El golpe justo", [["¡Doña Contundencia! ¡Ven aquí, preciosa! ¿Te han tratado bien? ¡Te han puesto un MANGO NUEVO!", 1], ["Hay una frase en la cabeza del martillo. La grabó mi maestra: «Para quien sepa cuándo no golpear».", 3], ["Llevo cuarenta años pensando que se refería al metal.", 0]]],
			["La escoba", [["He pensado en mi aprendiz. En si voy a tener uno.", 0], ["Y resulta que llevo meses enseñándote sin darme cuenta. Barres fatal, pero golpeas de maravilla.", 1], ["Este mandil pasa de maestro a maestro. Va a juego con las quemaduras.", 1]]]]},
	"sexta": {"fav": ["Perla del Vacío", "Resina Antigua"], "fx": {"ultc": 0.12}, "fxn": "Riego lento", "gift": {"dust": 150, "mats": {"Célula de Éter": 1}}, "say": "Lo plantaré. Quizá crezca. Las cosas sorprenden.", "ok": "Este es de mi jardín. Lo reconozco. Ha vuelto a casa contigo.",
		"c": [["Regar", [["Los constructores me dieron una sola orden: «riega». No dijeron hasta cuándo.", 0], ["A los mil años le puse nombre a cada flor. A los cinco mil, ellas me pusieron uno a mí.", 1]], ["¿Tú sabes quién te puso el tuyo?", ["ORÁCULO, creo.", "Una nave que pone nombres. Entonces no es solo una nave.", 1], ["Lo elegí yo.", "Eso explica por qué te queda tan bien.", 1]]],
			["La última semilla", [["Hay una semilla que nunca planté. Está en un claro que se mueve. La guardaba para el último día.", 3], ["He decidido que no va a haber último día. Quiero plantarla aquí.", 1], ["Los guardianes creen que la estoy robando. Es posible que tengan razón.", 0]]],
			["Brote", [["Ha brotado. En la maceta junto al motor. Le gusta el ruido.", 1], ["Es azul. En todo Aetheris no hay nada azul. Los constructores lo habían prohibido.", 3], ["Le he puesto tu nombre. Come mucho y crece de noche.", 1]]],
			["Sin instrucciones", [["Hoy no he regado. Lo he hecho a propósito. No ha pasado nada.", 1], ["Once mil años, y nadie me había dicho que podía sentarme.", 3], ["Tejí esto con pétalos que no se marchitan. Es para alguien que siempre vuelve.", 1]]]]}}
## Misiones personales: operaciones con mapa propio (semilla fija de MapGen) y frases de su protagonista en cada fase.
const OPS := [
	{"id": "b1", "bond": "iria", "zone": 0, "seed": 41017, "name": "LAS PLACAS DEL ESCUADRÓN", "mode": "MISIÓN PERSONAL", "rec": 4, "par": 420, "req": [], "spots": [], "desc": "El escuadrón de Iria no cayó en el nido: intentó salir. Sigue su rastro, recupera las cuatro placas y acaba con lo que los detuvo.", "lore": "Cuatro placas, cuatro nombres. Iria las ha colgado junto a la puerta de su camarote.",
		"stages": [{"k": "expedition", "route": ["rest1", "bridge", "glade"], "r": 4.0}, {"k": "gather", "at": ["ruins", "rest2", "nw_ruin", "arena"], "t": 3.0, "guards": 2}, {"k": "boss", "at": "arena", "escort": 3, "hp": 3.4, "kind": "alien", "name": "EL ÚLTIMO CAZADOR"}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 7:00"}, {"t": "elites", "n": 1, "text": "Derrota 1 unidad de élite"}], "reward": {"xp": 420, "cr": 900, "mats": {"Datos del Nido": 4, "Cristal de Éter": 3}},
		"say": [["Mi gente pasó por ahí. Fíjate en las marcas de las piedras: Olmo siempre raspaba tres.", 3], ["Placas. Son pequeñas y brillan. Tráemelas todas, por favor.", 3], ["Eso es lo que los siguió. No lo dejes ir.", 2], ["Las cuatro. Vuelve a casa, Eclipse. Volved.", 1]]},
	{"id": "b2", "bond": "nenu", "zone": 1, "seed": 52034, "name": "LA PÁGINA ARRANCADA", "mode": "MISIÓN PERSONAL", "rec": 6, "par": 480, "req": [], "spots": [], "desc": "Alguien escondió una losa del primer muro y dejó pistas para encontrarla. Descifra los glifos, calma las anomalías que la protegen y llévatela entera.", "lore": "Harina, agua, sal y paciencia. Nenúfar sigue ajustando el horno.",
		"stages": [{"k": "hack", "at": ["ruins", "glade", "nw_ruin"], "t": 4.0, "guards": 2, "alarm": true}, {"k": "anomaly", "at": ["rest1:3,3", "bridge:-3,3", "rest2:3,-3"], "t": 12.0}, {"k": "kill", "n": 16, "at": "arena", "r": 22, "cap": 6}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 8:00"}, {"t": "stealth", "text": "Sin activar la alarma"}], "reward": {"xp": 520, "cr": 1100, "mats": {"Cristal de Éter": 6, "Célula de Éter": 1}},
		"say": [["¡Los glifos forman una frase! Dicen: «frío, frío». ¿Es... un juego?", 1], ["«Caliente». ¡Se está acercando! Digo, tú te estás acercando.", 1], ["El bosque se ha enterado. ¡Protege la losa! ¡Y tus rodillas!", 3], ["¡La tienes! No la dobles. Es de piedra, pero no la dobles.", 1]]},
	{"id": "b3", "bond": "zahra", "zone": 2, "seed": 63051, "name": "LA CUCHARILLA", "mode": "MISIÓN PERSONAL", "rec": 9, "par": 540, "req": [], "spots": [], "desc": "Bajo la arena duerme lo que queda del barco de la madre de Zahra. Desentierra las piezas, saca la caja del timón y escóltala hasta la salida.", "lore": "Un sol, un barco, dos personas y un camello estupendo.",
		"stages": [{"k": "gather", "at": ["ruins", "arena", "nw_ruin"], "t": 6.0, "guards": 2}, {"k": "evac", "at": "glade", "to": "entry", "hp": 620, "guards": 3}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 9:00"}, {"t": "veins", "n": 5, "text": "Extrae 5 vetas"}], "reward": {"xp": 700, "cr": 2400, "mats": {"Aleación Estelar": 2, "Vidrio de Duna": 6}},
		"say": [["Esas tablas... las barnizaba yo. Fatal. Tú sácalas con cuidado, ¿vale?", 3], ["¡La caja del timón! Que nadie la toque. ¡QUE NADIE LA TOQUE!", 2], ["Ya está. Corre. Y no la abras. Bueno, da igual. Ábrela conmigo.", 1]]},
	{"id": "b4", "bond": "brim", "zone": 3, "seed": 74068, "name": "LA BALIZA QUE SIGUE ENCENDIDA", "mode": "MISIÓN PERSONAL", "rec": 11, "par": 480, "req": [], "spots": [], "desc": "Tres miembros de la Boreal salieron a por ayuda hace seis años. Su baliza aún emite. Encuéntralos, aguanta con ellos y tráelos.", "lore": "Nueve tazas en la mesa. Diez, con la tuya.",
		"stages": [{"k": "expedition", "route": ["rest1", "glade", "bridge"], "r": 4.0}, {"k": "rescue", "at": ["ruins:-4,0", "ruins:4,3", "ruins:0,-5"], "t": 5.0, "guards": 2, "secs": 30, "hp": 340}, {"k": "defend", "at": "arena", "waves": 2, "hp": 700}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 8:00"}, {"t": "core", "text": "La baliza por encima del 50 %"}], "reward": {"xp": 820, "cr": 1700, "mats": {"Zafiro Boreal": 6, "Aleación Estelar": 2}, "items": {}},
		"say": [["La señal viene de ahí. Tres pitidos y una pausa. Era nuestra broma.", 3], ["Hay calor bajo el hielo. Hay... Eclipse, HAY CALOR.", 1], ["La baliza os guiará a los cuatro hasta la nave. ¡Que no se apague ahora!", 2], ["Ya pongo el agua a hervir. ¿Cuántas tazas? Dímelo tú.", 1]]},
	{"id": "b5", "bond": "bruno", "zone": 4, "seed": 85085, "name": "DOÑA CONTUNDENCIA", "mode": "MISIÓN PERSONAL", "rec": 13, "par": 480, "req": [], "spots": [], "desc": "Un gólem de la forja lleva puesto el martillo de la maestra de Bruno. Corta sus fraguas de apoyo y quítaselo. Con educación, si puede ser.", "lore": "«Para quien sepa cuándo no golpear».",
		"stages": [{"k": "sabotage", "at": ["rest1", "ruins", "rest2"], "t": 5.0, "guards": 2}, {"k": "boss", "at": "arena", "escort": 3, "hp": 4.6, "kind": "golem", "name": "EL LADRÓN DE MARTILLOS"}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 8:00"}, {"t": "elites", "n": 2, "text": "Derrota 2 unidades de élite"}], "reward": {"xp": 950, "cr": 2000, "mats": {"Hoja Energética": 2, "Rubí Volcánico": 6}},
		"say": [["Primero las fraguas. Sin calor, ese bruto pega como mi sobrino.", 0], ["¡AHÍ ESTÁ! ¡Suelta a la señora, saco de tuercas!", 2], ["¡La tengo en pantalla! ¡Ni un rasguño! ¡Ven, que te abrazo! ¡A las dos!", 1]]},
	{"id": "b6", "bond": "sexta", "zone": 5, "seed": 96102, "name": "LA ÚLTIMA SEMILLA", "mode": "MISIÓN PERSONAL", "rec": 15, "par": 540, "req": [], "spots": [], "desc": "Sexta escondió una semilla para el último día del jardín. Ha decidido que no habrá último día. Reúne el agua de tres fuentes, despiértala y protégela mientras brota.", "lore": "Es azul. Le gusta el ruido de los motores.",
		"stages": [{"k": "gather", "at": ["glade", "ruins", "nw_ruin"], "t": 5.0, "guards": 2}, {"k": "defend", "at": "arena", "waves": 3, "hp": 800}, {"k": "extract", "at": "entry"}],
		"opt": [{"t": "time", "text": "Completa en menos de 9:00"}, {"t": "core", "text": "El brote por encima del 50 %"}], "reward": {"xp": 1100, "cr": 2300, "mats": {"Perla del Vacío": 6, "Célula de Éter": 2}},
		"say": [["Tres fuentes. El agua de una sola la haría crecer triste.", 0], ["Está despertando. Tiene miedo. Quédate cerca: te conoce por los pasos.", 3], ["Ya puede viajar. Nunca he visto otro cielo. Ella tampoco. Vamos las dos.", 1]]}]

static func _b(id: String) -> Dictionary:
	Profile.load_p(); var d: Dictionary = Profile.d["bond"]
	if not d.has(id): d[id] = {"p": 0, "t": -1, "g": -1, "s": 0}
	return d[id]
static func known(id: String) -> bool: return Profile.test() or Profile.d["radio"].has("h%d" % IDS.find(id))
static func pts(id: String) -> int: return int(_b(id)["p"])
static func op_of(id: String) -> Dictionary: return OPS[IDS.find(id)]
static func own_done(id: String) -> bool: return Profile.done(op_of(id)["id"])
## Nivel: por puntos, pero cada conversación abre el siguiente y el 3 exige su misión personal.
static func lv(id: String) -> int: Profile.load_p(); return int(_b(id)["s"]) if IDS.has(id) else 0
static func can_up(id: String) -> bool: var l := lv(id); return known(id) and l < 4 and pts(id) >= NEED[l + 1] and (l != 2 or own_done(id))
## Progreso hacia el siguiente nivel: [hecho, total]
static func span(id: String) -> Array: var l := lv(id); return [1, 1] if l >= 4 else [clampi(pts(id) - NEED[l], 0, NEED[l + 1] - NEED[l]), NEED[l + 1] - NEED[l]]
static func _give(id: String, n: int) -> void: var b := _b(id); b["p"] = mini(NEED[4], int(b["p"]) + n); Profile.touch()
static func can_talk(id: String) -> bool: return known(id) and int(_b(id)["t"]) != Track.n("op")
static func talk(id: String) -> int:
	if not can_talk(id): return 0
	_b(id)["t"] = Track.n("op"); _give(id, TALK); return TALK
static func can_gift(id: String) -> bool: return known(id) and lv(id) < 4 and int(_b(id)["g"]) != Track.n("op")
static func gift_n(m: String) -> int: return [6, 4, 2, 1][Mats.rar(m)]
## Materiales que se le pueden regalar ahora: sus dos favoritos y los que más te sobran.
static func gifts(id: String) -> Array:
	var f: Array = L[id]["fav"]; var o: Array = Mats.COL.keys().filter(func(m): return not m in f and not Mats.is_trophy(m) and not m in Profile.d["lock"] and int(Profile.d["mats"].get(m, 0)) >= gift_n(m) * 3)
	o.sort_custom(func(a, b): return int(Profile.d["mats"][a]) > int(Profile.d["mats"][b])); return f + o.slice(0, 6)
static func gift(id: String, m: String) -> int:
	if not can_gift(id) or int(Profile.d["mats"].get(m, 0)) < gift_n(m): return 0
	Profile.d["mats"][m] = int(Profile.d["mats"][m]) - gift_n(m); _b(id)["g"] = Track.n("op"); var n := FAV if m in L[id]["fav"] else GIFT; _give(id, n); Profile.save(); return n
## Conversación pendiente vista: sube de nivel y entrega el premio.
static func up(id: String) -> void:
	if not can_up(id): return
	var b := _b(id); b["s"] = lv(id) + 1; if int(b["s"]) == 1: Profile.grant(L[id]["gift"])
	Profile.save()
static func fx() -> Dictionary:
	var o := {}
	for id in IDS: if lv(id) >= 3: for k in L[id]["fx"]: o[k] = float(o.get(k, 0.0)) + float(L[id]["fx"][k])
	return o
static func op_done(op: Dictionary) -> void:
	if op.has("bond"): if Profile.op(op["id"])["n"] == 1: _give(op["bond"], OWN); return
	elif not op.has("rules"): var i := int(op.get("zone", 1)); if i < 6 and known(IDS[i]): _give(IDS[i], PLANET)
static func own_open(id: String) -> bool: return lv(id) >= 2
## Algo que hacer con alguien (punto rojo del menú): conversación nueva o su misión recién abierta.
static func pending(id := "") -> bool: return can_up(id) if id != "" else IDS.any(can_up)
static func lv_txt(id: String, l: int) -> String:
	var q: Dictionary = L[id]
	match l:
		1: return "Un regalo suyo: " + (", ".join(q["gift"].get("items", {}).keys().map(func(i): return "%s ×%d" % [Items.info("item:" + i)["name"], q["gift"]["items"][i]]) + q["gift"].get("mats", {}).keys().map(func(m): return "%s ×%d" % [m, q["gift"]["mats"][m]]) + (["%s créditos" % Term.num(q["gift"]["cr"])] if q["gift"].has("cr") else []) + (["%d de polvo" % int(q["gift"]["dust"])] if q["gift"].has("dust") else [])))
		2: return "Su misión personal: «%s»" % Items.nice(String(op_of(id)["name"]))
		3: return "%s: %s. Además, la estela «%s»" % [q["fxn"], ", ".join(q["fx"].keys().map(func(k): return Mods.fx_text(k, float(q["fx"][k])))), Cosm.TRAIL[_cosm(id, 3)]["name"]]
	return "Los colores «%s», y acude dos veces en tu ayuda si es quien te cubre" % Arsenal.LOOKS[_cosm(id, 4)]["name"]
static func _cosm(id: String, l: int) -> String: return Cosm.all().filter(func(k): return Cosm.need(k) == ["bond", id, l])[0]
