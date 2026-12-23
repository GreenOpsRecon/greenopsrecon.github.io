class_name Styles
extends RefCounted
## Estilo de combate PROPIO de cada variante de arma (las 6 básicas siguen en CombatData): qué hace cada golpe de su coreografía (tools/charfactory/stages/moves_var.py), su mecánica, su habilidad y su ultimate.
## Solo datos: los golpes los reparte CombatData.atk() y los efectos y mecánicas los ejecuta StyleFx.
## Golpe = "FORMA alcance ancho [claves] | cuándo:efecto parte args | ..."
##   FORMA  C cono (ancho = arco en rad) · L línea (ancho en m) · O círculo · G disparo (alcance = nº de proyectiles, ancho = abanico en rad)
##   claves k× daño · up derribo · kb empuje · stg aturdimiento · y en disparos: big, beam, pierce, home, rad (en todas direcciones), ex<r> explota, rg<m> alcance, sp<m/s>, lat<m>
##   cuándo  * cada impacto · l el último · g al tocar el suelo · 0,1,2... ese impacto        parte = fracción del daño total del golpe
## m = montajes con clips propios (HeroMoves._montage): hc cargado · dash carrera · counter contraataque · fin remate (pesado tras 3 ligeros) · ult
const MONT := {"hc": "h*0.9 l1", "dash": "l1*1.1+2.2", "counter": "l2*1.25", "fin": "h*1.1", "ult": "sk l2 h"}
const DEF := {
	# ============================================================ ESPADAS
	"sword_solar": {"pas": ["Cenit", "Cada impacto acumula sol. Con 10, el siguiente golpe pesado estalla como un amanecer y deja el suelo ardiendo."], "max": 10,
		"l": ["C 2.8 2.8", "O 2.8 0 | l:wave .3 crescent .9 13 1.2", "C 2.8 2.0 up5 | g:slam .4 1.6 1.8 4", "O 3.2 0 up5 | l:nova .3 3.4"],
		"h": "O 3.1 0 up6 | l:wave .35 crescent 1.3 14 1.6", "f": "O 3.4 0 up7 | l:nova .5 4 5", "c": "O 3.8 0 up9 | l:rain .5 6 7 pillar",
		"sk": ["Sol clavado", 8.0, "Alzas la hoja y la clavas: un sol arde 5 s donde caes.", "O 3.4 0 k.55 up7 | 0:nova .15 3 | g:field .7 0 3.6 5 zap,slow"], "u": ["Mediodía eterno", "Un sol en miniatura cae sobre el campo y lo quema todo.", "O 4.6 0 k.5 | 0:nova .1 4 | 2:rain .3 8 8 pillar | l:meteor .6 1 4.5 | l:field .3 0 4.5 5 zap"], "m": {"hc": "l1*0.8 l4", "dash": "l2*1.1+2", "counter": "l3*1.3", "ult": "sk l4 h l3"}},
	"sword_umbra": {"pas": ["Reverso", "+50 % de daño por la espalda. Al esquivar dejas una sombra que repite tu siguiente golpe."],
		"l": ["C 2.4 2.4", "L 3.0 1.8", "C 2.5 3.0 up4"], "h": "L 4.6 1.4 up5 | l:blink b 6", "f": "L 4.6 1.6 up6 | l:cuts .5 3 5", "c": "L 5 1.8 up8 | l:blink b 7 | l:cuts .4 5 6",
		"sk": ["Paso umbrío", 5.0, "Atraviesas al objetivo y lo cortas cuatro veces desde su sombra.", "C 2.8 6.28 k.8 up6 | 0:blink b 8 | l:clone"], "u": ["Noche de filos", "Desapareces: diez cortes caen sobre todos los enemigos cercanos.", "O 4 0 k.35 | 0:chill 9 .7 3 | 1:cuts .5 6 9 | 4:cuts .5 6 9 | l:nova .3 5 9"], "m": {"hc": "h*0.85 l3", "dash": "l2*1.1+1.4", "counter": "l1*1.4", "ult": "sk l3 l2 h"}},
	"sword_nebula": {"pas": ["Constelación", "La palma crea estrellas que orbitan contigo (máx. 6). El golpe pesado las lanza todas a la vez."], "max": 6,
		"l": ["L 4.5 1.4 k.7 | l:star 1 | l:wave .3 bolt 1.2 17 1", "C 2.7 2.4", "L 4.5 1.4 k.7 | l:star 1 | l:wave .3 bolt 1.2 17 1", "O 2.9 0 up6 | l:star 1"],
		"h": "C 2.8 1.8 up6 | l:stars .3", "f": "C 3 2 up7 | l:stars .35 | l:nova .4 3.6", "c": "O 3.4 0 up8 | 0:star 3 | l:stars .3",
		"sk": ["Supernova", 8.0, "Flotas, atraes a todos y estallas.", "O 3.8 0 k.5 up7 | 0:pull 7 | 1:pull 7 | l:nova .6 4.6 8 | l:star 2"], "u": ["Colapso estelar", "Un agujero negro lo traga todo y revienta en estrellas.", "O 4 0 k.3 | 0:field .2 3 5 3 pull,slow | 2:pull 9 | l:nova .5 6 9 | l:seek .5 10"], "m": {"hc": "h*0.8 l4", "dash": "l2*1.1+2.4", "counter": "l1*1.5", "ult": "sk h l4"}},
	"sword_dune": {"pas": ["Derviche", "Girar sin parar te acelera hasta un 45 %. Al máximo, cada giro lanza cuchillas de arena. Se pierde si te quedas quieto."], "max": 15,
		"l": ["C 2.6 2.4", "C 2.6 2.4", "O 2.6 0", "C 2.7 2.4", "O 2.4 0 up4", "O 3.0 0 up5 | l:nova .2 3.2"], "h": "O 3.0 0 up5 | l:wave .3 crescent .9 14 1.2 3 .5", "f": "O 3.2 0 up6 | l:torn .5 1.8 3 4", "c": "O 3.4 0 up8 | l:torn .4 2 4 4 2",
		"sk": ["Simún", 6.0, "Cruzas al enemigo y tres giros levantan un tornado de vidrio.", "O 3.2 0 k.7 up6 | l:torn .5 2.2 4 4"], "u": ["Tormenta de vidrio", "Tres tornados recorren el campo mientras no dejas de girar.", "O 4 0 k.6 | 1:torn .25 2.4 6 4 3 | l:nova .3 5 9 | l:wave .2 crescent 1 13 1.4 8 6.28"], "m": {"hc": "l3 l6", "dash": "l5*1.1+1.6", "counter": "l6*1.4", "ult": "sk l5 l6 h"}},
	"sword_boreal": {"pas": ["Punto de congelación", "Cada golpe suma escarcha. A la tercera, el enemigo queda congelado y el siguiente impacto lo quiebra con el doble de daño."],
		"l": ["C 3.3 2.8 kb8", "C 3.3 2.8 kb8", "C 3.2 1.8 up7 | g:slam .4 2 2.2 5 | g:line .15 4"], "h": "O 3.3 0 up6 | g:line .2 5", "f": "O 3.5 0 up7 | l:chill 5 .6 3 | g:slam .4 2 3 7", "c": "C 3.6 2.4 up10 | g:line .3 7 | l:chill 5 .8 3",
		"sk": ["Caída del glaciar", 8.0, "Saltas con el mandoble y abres una falla de hielo.", "O 3.6 0 k.6 up9 | g:line .18 8 | g:chill 5 .85 2.5 | g:wall .2 5 5 slow"], "u": ["Aurora rota", "El cielo se quiebra y cae a trozos sobre el campo helado.", "O 4.4 0 k.4 | 0:field .15 0 6 6 slow | 1:meteor .5 6 2 | l:lines .3 6 6 | l:chill 8 .95 3"], "m": {"hc": "l1*0.8 l3", "dash": "l1*1.2+2.4", "counter": "l2*1.4", "fin": "l2 h", "ult": "h sk l3"}},
	"sword_forge": {"pas": ["Colada", "Los tajos ascendentes dejan charcos de lava. El golpe pesado los hace estallar todos."],
		"l": ["C 2.8 2.0 up5 | l:mine .3 1 6 lava", "C 2.8 2.4", "C 2.8 2.0 up6 | l:mine .3 1 6 lava", "C 3 1.8 up4 | g:slam .4 1.8 2"], "h": "C 3 2.0 up8 | l:blow .5 2.4", "f": "C 3.2 2.2 up8 | l:blow .5 2.6 | l:line .2 4", "c": "C 3.4 2.4 up9 | l:mine .2 3 6 lava | l:line .3 5",
		"sk": ["Colada viva", 7.0, "Arrastras la hoja: un reguero de lava que revienta al final.", "L 4.5 2 k.6 up8 | 0:trail .5 5 lava | l:blow .5 2.4"], "u": ["Volcán", "La hoja abre el suelo en seis direcciones.", "O 4 0 k.45 | 0:mine .2 5 6 lava | l:lines .5 7 6 | l:blow .4 3 | l:meteor .3 4 1.8"], "m": {"hc": "h*0.8 l4", "dash": "l1*1.1+2.4", "counter": "l3*1.4", "ult": "sk l3 l4 h"}},
	"sword_seraph": {"pas": ["Gracia", "Los golpes en vuelo te dan plumas (máx. 7). Con las siete, el siguiente golpe las convierte en espadas de luz que te siguen."], "max": 7,
		"l": ["L 3.6 1.4", "C 2.8 2.2 up6 | l:feather 1", "O 2.8 0 up5 | *:feather 1", "C 3 2 up4 | l:feather 1 | g:slam .4 1.6 2.4 6"], "h": "O 3.2 0 up6 | l:wave .35 crescent 1.4 15 1.6 3 .6", "f": "O 3.4 0 up8 | l:rain .5 4 6 strike", "c": "O 3.6 0 up9 | l:rain .6 7 8 strike | l:heal .03",
		"sk": ["Juicio", 7.0, "Te elevas y caes con una lluvia de espadas de luz.", "O 3.8 0 k.5 up8 | 0:rain .3 5 8 strike | g:slam .3 0 4 8 | l:feather 3"], "u": ["Descenso del serafín", "Siete columnas de luz sentencian el campo y te curan.", "O 5 0 k.45 | 0:rain .3 8 9 pillar | 2:rain .3 8 9 strike | l:nova .4 7 10 | l:heal .25 | l:feather 7"], "m": {"hc": "h*0.85 l4", "dash": "l1*1.1+2.6", "counter": "l2*1.3", "ult": "sk l3 sk"}},
	"sword_katana": {"pas": ["Filo dormido", "Medio segundo sin atacar envaina el Filo: el siguiente golpe es un crítico seguro que corta en línea con +120 % de daño."],
		"l": ["C 3.0 2.6", "C 2.9 2.6", "C 3.2 3.0 up6"], "h": "L 6.0 1.8 up6 k1.15", "f": "L 6.5 2 up7 | l:cuts .5 4 5", "c": "L 8 2.2 up8 | l:line 0 0 | l:echo .5 .5 1",
		"sk": ["Un solo corte", 6.0, "Recorres ocho metros de un paso. El corte llega cuando envainas.", "L 8 2.4 k.35 | l:late 1.0 .55 8 2.6"], "u": ["Mil cortes en silencio", "Todo se detiene. Mil cortes. Envainas.", "O 5 0 k.2 | 0:chill 10 .98 3.5 | 0:cuts .25 7 10 | 1:cuts .25 7 10 | l:late .9 .6 9 18"], "m": {"hc": "h*0.75", "dash": "l1*1.2+2.6", "counter": "l1*1.3", "fin": "h", "ult": "l1 l2 l3 sk"}},
	"sword_saw": {"pas": ["Revoluciones", "Cada diente que muerde sube las revoluciones: más daño y más hemorragia. Al llegar a 100 el motor revienta en llamas y vuelve a cero."], "max": 100,
		"l": ["C 2.6 2.0 kb1", "L 3.0 1.6 kb.6", "C 2.7 1.8 kb1 up4"], "h": "L 3.2 1.8 kb.5 up6", "f": "L 3.4 2 kb.5 up7 | l:nova .3 3", "c": "O 3 0 up8 | l:boom .5 6 1.2",
		"sk": ["Devorar", 7.0, "Empujas la sierra dentro del enemigo y lo arrastras contigo.", "L 3.2 2.2 kb.2 up7 | *:drag 3.4"], "u": ["Carnicería", "La cadena se suelta: cuchillas giratorias en todas direcciones.", "O 3.6 0 k.6 | 0:orbit .3 4 6 | 4:boom .1 8 1.2 6 6.28 | l:nova .3 5 9"], "m": {"hc": "h*0.9 l3", "dash": "l2*1.1+2.2", "counter": "l1*1.4", "ult": "sk l3 l2"}},
	# ============================================================ PISTOLAS
	"pistol_arc": {"pas": ["Conductor", "Los disparos marcan. Los enemigos marcados se pasan la corriente: cada impacto salta a todos los marcados."],
		"l": ["G 1 0 sp30", "G 1 0 sp30", "G 1 0 sp30", "G 1 0 sp30"], "h": "G 1 0 big pierce sp32 up5 | l:chain .3 3", "f": "G 1 0 big pierce sp32 up6 | l:chain .3 4", "c": "G 1 0 beam up8 | l:chain .3 5",
		"sk": ["Puente de tormenta", 6.0, "Dos descargas al suelo: un rayo cae sobre cada enemigo marcado.", "O 3 0 k.35 up6 | 0:markall 9 | l:zapmarks .9"], "u": ["Tormenta perfecta", "Una nube de rayos te sigue 7 s.", "G 6 6.28 rad k.5 | 0:markall 12 | 1:field .5 0 5 7 follow,zap | l:zapmarks .8"], "m": {"hc": "h*0.9", "dash": "l4*1.2+2.2", "counter": "sk*1.4", "ult": "sk l4 h"}},
	"pistol_inc": {"pas": ["Combustión", "Escupes fuego a corta distancia. Quien muere ardiendo explota y prende a los demás."],
		"l": ["C 5 .9 kb1 | *:flame", "C 5 .9 kb1 | *:flame", "C 5.4 .9 kb1.5 up4 | *:flame"], "h": "C 6 .7 up6 | *:flame | l:field .3 3.5 1.6 4 zapno", "f": "C 6 1 up6 | *:flame | l:nova .3 3", "c": "C 7 1.2 up8 | l:flame | l:wall .3 5 5 zapno",
		"sk": ["Cortina de fuego", 6.0, "Barres media circunferencia: un muro de llamas queda ardiendo.", "C 5.6 3.4 k.6 up4 | *:flame | l:arcwall .5 7 5"], "u": ["Infierno portátil", "Un anillo de fuego camina contigo y crece.", "O 5.5 0 k.55 | *:flame | 0:field .3 0 4 6 follow | l:lines .3 6 8 | l:nova .2 6 8"], "m": {"hc": "h*0.9", "dash": "l1*1.2+2.4", "counter": "l3*1.4", "ult": "sk l3 h"}},
	"pistol_king": {"pas": ["Diezmo", "El tambor tiene seis balas: la sexta es de oro. Atraviesa, siempre es crítica y hace el triple de daño."], "max": 6,
		"l": ["G 1 0 big sp30 kb4", "G 1 0 big sp30 kb4", "G 2 .08 big sp30 kb6 up5"], "h": "G 1 0 big pierce sp34 up6", "f": "G 3 .3 big sp32 up6", "c": "G 1 0 beam up9",
		"sk": ["Fuego a discreción", 6.0, "Vacías el tambor: seis balas, un objetivo distinto cada una.", "G 1 0 big home sp28 up5"], "u": ["Edicto real", "Lluvia de oro. Los que queden por debajo del 20 % de vida, caen.", "G 1 0 big home k.6 | 0:rain .3 8 10 strike | l:exec .2 10 | l:nova .2 6 9"], "m": {"hc": "h*0.85", "dash": "l1*1.2+2.2", "counter": "l3*1.4", "fin": "h", "ult": "sk h"}},
	"pistol_titan": {"pas": ["Emplazado", "Sin moverte, cada disparo carga más: hasta +60 % de daño y de radio de explosión. Moverte lo reinicia."], "max": 6,
		"l": ["G 1 0 big ex1.6 sp17 kb6", "G 1 0 big ex1.6 sp17 kb6", "G 2 .12 big ex1.9 sp17 kb9 up6"], "h": "G 1 0 big ex2.6 sp15 kb10 up8", "f": "G 3 .4 big ex1.8 sp16 up7", "c": "G 1 0 beam up10 | l:slam .4 6 3 8",
		"sk": ["Bombardeo", 7.0, "Tres obuses al cielo. Caen donde más duele.", "O .5 0 k.1 | *:meteor .33 1 2.4"], "u": ["Calibre 90", "Fuego de batería: nueve obuses y un cañonazo que parte el campo.", "O 1 0 k.1 | 0:meteor .25 3 2.4 | 1:meteor .25 3 2.4 | 2:meteor .25 3 2.4 | l:beam .5 14 3"], "m": {"hc": "l3*0.8", "dash": "l1*1.2+2", "counter": "l3*1.4", "ult": "sk h l3"}},
	"pistol_magma": {"pas": ["Puño fundido", "Golpeas con los cañones a quemarropa. Cada puñetazo carga magma; el golpe al suelo lo suelta en erupción."], "max": 4,
		"l": ["C 2.6 1.4 kb6 k1.15 | l:muzz", "C 2.6 1.4 kb6 k1.15 | l:muzz", "C 3 2.6 up7 | g:slam .3 1.4 2.4 6 | l:erupt .25"], "h": "L 4 2 up7 kb12 | l:muzz | l:wave .3 boltbig 1.4 20 1.3", "f": "L 4 2.2 up8 | l:muzz | l:lines .25 4 3", "c": "O 3.6 0 up10 | l:lines .4 5 6",
		"sk": ["Salto del coloso", 7.0, "Caes con los dos puños: cráter y anillo de magma.", "O 3.6 0 k.7 up9 | l:field .3 0 3 5 slow | l:wave .25 boltbig .9 12 1 8 6.28"], "u": ["Sol en miniatura", "Aplastas dos cañones uno contra otro: nace un sol que avanza y revienta.", "O 3.6 0 k.35 | 0:lines .15 4 6 | l:sun .7 2.6 4 2.6"], "m": {"hc": "h*0.8 l3", "dash": "l1*1.2+2.6", "counter": "l2*1.5", "ult": "l3 sk h"}},
	"pistol_prism": {"pas": ["Refracción", "Tus haces son instantáneos y lo atraviesan todo. Cada impacto se refracta hacia otro enemigo."],
		"l": ["L 9 .9 kb1.5 | l:ray 9 0", "L 9 .9 kb1.5 | l:ray 9 0", "L 9 .9 kb1.5 | *:ray 9 0", "L 9 1.1 kb3 up5 | l:ray 9 .3"], "h": "L 11 1.4 up6 | l:ray 11 0 1.6", "f": "L 11 1.4 up6 | l:ray 11 .5 1.2 | l:refr .3 3", "c": "L 13 2 up8 | l:ray 13 0 2.6 | l:refr .3 5",
		"sk": ["Espectro", 6.0, "Dos vueltas en el aire con los haces abiertos.", "O 7 0 k.75 up5 | *:rays 7 7"], "u": ["Arcoíris final", "La luz sale en todas direcciones a la vez.", "O 8 0 k.7 | *:rays 9 9 | 1:orbit .15 6 6 | l:nova .3 6 9"], "m": {"hc": "h*0.75", "dash": "l2*1.2+2.4", "counter": "l1*1.5", "ult": "sk l2 sk h"}},
	"pistol_shot": {"pas": ["A quemarropa", "Cuanto más cerca, más daño: hasta el doble pegado al enemigo. La patada recarga con un disparo extra."],
		"l": ["G 6 .55 rg5 sp26 kb4 k.95", "G 6 .55 rg5 sp26 kb4 k.95", "G 9 .7 rg6 sp26 kb7 up6 | 0:kick .4"], "h": "G 10 .6 rg6 sp28 kb10 up7", "f": "G 12 .9 rg6 sp28 kb10 up8", "c": "G 14 .8 rg8 sp30 kb14 up9 | l:slam .4 1.5 2.6 8",
		"sk": ["Retirada explosiva", 6.0, "Descarga doble, mortal hacia atrás y otra descarga al caer. Dejas un regalo en el suelo.", "G 10 .8 rg6 sp28 kb8 up6 | 0:mine .5 2 6 bomb"], "u": ["Muro de plomo", "No queda sitio donde esconderse.", "G 16 6.28 rad rg7 kb8 k.8 | 0:mine .2 6 6 bomb | l:nova .3 5 9"], "m": {"hc": "h*0.8", "dash": "l1*1.2+2.6", "counter": "l3*1.4", "ult": "sk l3 h"}},
	# ============================================================ GUADAÑAS
	"scythe_blood": {"pas": ["Sed", "Cuanta menos vida te queda, más daño haces (hasta +60 %). Los golpes hacen sangrar y la sangre te cura."],
		"l": ["C 3.2 2.8", "O 3.0 0", "C 3.2 3.0", "O 3.4 0 up5"], "h": "O 3.5 0 up6 | l:wave .3 crescent 1.3 12 1.7", "f": "O 3.6 0 up7 | l:heal .03 | l:nova .3 4", "c": "O 4 0 up9 | l:rain .4 5 6 cut | l:heal .04",
		"sk": ["Vals carmesí", 6.0, "Pagas un 8 % de tu vida y bailas: cada corte te devuelve más.", "O 3.6 0 up6 | 0:blood .08 | *:heal .02"], "u": ["Luna sangrienta", "Bajo esta luna, toda la sangre es tuya.", "O 4.6 0 k.65 | 0:field .3 0 5 7 follow | *:heal .03 | l:nova .3 6 9"], "m": {"hc": "l1*0.8 l4", "dash": "l2*1.1+2.4", "counter": "l3*1.5", "ult": "sk l4 h"}},
	"scythe_void": {"pas": ["Horizonte", "Tus golpes tiran de los enemigos hacia el centro. Cuantos más juntos, más daño recibe cada uno (+12 % por vecino)."],
		"l": ["C 4.2 1.6 | 0:pull 5", "C 3.4 2.8", "C 3.4 2.0 up6 | l:pull 5"], "h": "L 5 2 up5 | l:pull 7", "f": "C 3.8 3 up6 | l:pull 6 | l:nova .5 3", "c": "O 3.8 0 up9 | 0:pull 9 | l:nova .4 4 8",
		"sk": ["Agujero negro", 8.0, "Lanzas un agujero negro y luego lo cortas: implosiona.", "C 4 3 k.4 up8 | 0:field .25 4.5 4 1.6 pull,slow | l:slam .8 4 3.4 8"], "u": ["El fin de la luz", "Todo cae hacia tu hoja.", "O 5 0 k.4 | 0:field .2 0 7 3 pull,slow | 1:pull 10 | 3:pull 10 | l:nova .7 6 10"], "m": {"hc": "l1 h", "dash": "l2*1.1+2.4", "counter": "l1*1.5", "fin": "h", "ult": "sk l2 l3 h"}},
	"scythe_root": {"pas": ["Siembra", "Clavar la guadaña planta semillas. Florecen al pisarlas o al segarlas: atan al enemigo y te curan."],
		"l": ["C 3.4 2.8", "O 2.4 0 | g:mine .35 1 9 seed", "C 3.2 2.0 up5", "C 3.4 2.8 | l:blow .3 1.8"], "h": "O 3 0 up6 | g:mine .3 3 9 seed", "f": "O 3.4 0 up6 | l:blow .4 2.2 | l:stun 3", "c": "O 3.8 0 up8 | g:mine .2 5 9 seed | g:lines .3 4 5",
		"sk": ["Bosque súbito", 8.0, "Un círculo de raíces atrapa a todos y florece.", "O 4.4 0 k.5 up3 | g:stun 5 | g:lines .25 4 8 | l:mine .15 5 9 seed | l:heal .06"], "u": ["Raíz madre", "La tierra entera se levanta a segar contigo.", "O 5 0 k.4 | 0:lines .4 7 8 | 1:stun 8 | l:mine .15 8 9 seed | l:blow .5 2.4 | l:heal .15"], "m": {"hc": "l1 h", "dash": "l1*1.1+2.4", "counter": "l3*1.4", "ult": "sk l4 h"}},
	"scythe_tomb": {"pas": ["Sentencia", "Cada golpe dicta sentencia. A la tercera, el tajo vertical ejecuta: triple daño, y muerte segura por debajo del 25 % (jefes no)."],
		"l": ["C 3.4 1.6 up4 | g:slam .25 1.8 1.8", "C 3.5 3.0", "C 3.6 1.8 up7 | g:slam .3 2 2.2 5 | l:exec .25 3.6"], "h": "C 3.8 1.8 up7 | l:exec .25 3.8 | g:line .25 3", "f": "C 4 2 up8 | l:exec .3 4 | g:line .3 5", "c": "C 4.2 2 up9 | l:exec .35 4.4 | g:line .3 6",
		"sk": ["Campana fúnebre", 8.0, "Alzas la hoja y todos quedan sentenciados. Un segundo después, dobla la campana.", "O 4.4 0 k.35 up5 | 0:sent 8 | l:late 1.1 .8 0 6"], "u": ["Juicio final", "Nadie sale de la Necrópolis.", "O 5 0 k.45 | 0:sent 10 | 1:rain .3 8 9 pillar | l:late .6 .7 0 8 | l:exec .3 9"], "m": {"hc": "h*0.8", "dash": "l2*1.1+2.4", "counter": "l1*1.5", "fin": "l2 h", "ult": "sk l3 h"}},
	"scythe_abyss": {"pas": ["Marea", "La marea sube con cada vaivén. En pleamar (cada 4 golpes) una ola arrastra a todos hacia donde siegas."], "max": 4,
		"l": ["C 3.5 3.0 | l:tide .4", "C 3.5 3.0 | l:tide .4", "O 3.5 0 up5 | l:tide .4"], "h": "C 3.8 3.4 up6 kb12 | l:wave .4 crescent 2 10 2.4", "f": "C 4 3.6 up6 | l:wave .3 crescent 1.6 11 2 3 .7", "c": "O 4 0 up8 | l:wave .15 crescent 1.6 10 2 6 6.28",
		"sk": ["Remolino", 7.0, "Un remolino engulle a los enemigos y los escupe hacia arriba.", "O 3.8 0 k.6 up9 | 0:torn .5 3 3.5 1.5 | 0:pull 7"], "u": ["Maremoto", "Cuatro kilómetros de agua caen de golpe.", "O 4.6 0 k.4 | 0:pull 10 | 1:wave .1 crescent 2.4 9 2.6 5 1.4 | l:wave .15 crescent 2.4 9 2.6 8 6.28 | l:nova .3 6 9"], "m": {"hc": "l3*0.8 l1", "dash": "l1*1.1+2.6", "counter": "l2*1.4", "ult": "sk l1 l2 h"}},
	"scythe_anvil": {"pas": ["Compás de forja", "Encadena el siguiente martillazo justo al aterrizar el anterior: cada golpe a compás agranda la onda y el daño (+15 %, máx. 5)."], "max": 5,
		"l": ["C 3.2 1.8 k.8 | g:slam .4 1.9 2.4 4", "C 3.2 1.8 k.8 | g:slam .4 1.9 2.4 4", "C 3.4 2.0 k.8 up7 | g:slam .5 2 3.2 7"], "h": "C 3.6 2 up8 | g:slam .5 2 3.4 8 | g:line .15 4", "f": "O 3.8 0 up8 | g:slam .6 1.5 4 8", "c": "O 4.2 0 up11 | g:lines .3 4 5",
		"sk": ["Tres martillazos", 8.0, "Uno. Dos. Y el tercero, desde el aire.", "C 3.4 2.2 k.6 up8 | *:slam .2 1.8 2.8 4 | l:slam .4 1.8 4.6 9"], "u": ["Martillo del cielo", "El Yunque Eterno te presta su martillo.", "O 4 0 k.4 | *:slam .15 2 3 4 | l:meteor .7 1 5.5 | l:lines .2 6 6"], "m": {"hc": "h*0.85", "dash": "l1*1.2+2.4", "counter": "l2*1.4", "fin": "l3", "ult": "sk h"}},
	"scythe_halo": {"pas": ["Aureola", "Lanzas la guadaña y vuelve sola. Al recogerla ganas la aureola: +35 % de daño durante 4 s."],
		"l": ["C 3.4 2.8", "O .5 0 k.1 | 0:boom .8 7 1.4", "O 3.4 0 up5"], "h": "O .5 0 k.1 | 0:boom .7 10 1.8 1 0 | 0:boom .4 6 1.2 2 1.2", "f": "O .5 0 k.1 | 0:boom .4 8 1.4 3 .8", "c": "O 3.6 0 k.4 up8 | l:boom .2 9 1.5 5 6.28",
		"sk": ["Rueda de sentencia", 7.0, "Molinete y lanzamiento: dos guadañas giran a tu alrededor.", "C 3.4 2.4 k.4 | 0:orbit .4 3 6 | l:boom .5 9 2"], "u": ["Halo roto", "Ocho hojas de luz salen y regresan.", "O 4.4 0 k.4 | 0:orbit .2 5 7 | 1:boom .09 9 1.6 8 6.28 | l:boom .09 9 1.6 8 6.28 | l:nova .3 6 9"], "m": {"hc": "l3*0.8 l1", "dash": "l1*1.1+2.4", "counter": "l3*1.4", "fin": "h", "ult": "sk l3 h"}},
	"scythe_axe": {"pas": ["Tala", "Golpear al mismo enemigo abre la herida: +12 % por golpe (máx. 5). Mientras atacas recibes un 40 % menos de daño."], "max": 5,
		"l": ["C 3.2 2.2 kb7", "C 3.2 2.4 kb7", "C 3.4 2.0 up8 | g:slam .4 2 2.6 6"], "h": "O 3.3 0 up6 kb9", "f": "O 3.4 0 up7 | l:boom .4 6 1.4", "c": "O 3.6 0 up10 | l:slam .4 1.5 3.6 9 | l:line .15 5",
		"sk": ["Salto del titán", 8.0, "Un mortal de tres metros y el hacha por delante.", "O 3.8 0 k.8 up10 | g:line .2 6 | g:slam .3 0 3.8 9"], "u": ["Avalancha", "Giras cuesta abajo hasta partir el suelo.", "O 4 0 k.6 | 0:boom .15 8 1.6 2 3.14 | l:lines .35 7 6 | l:slam .3 0 5 11"], "m": {"hc": "l2*0.8 l3", "dash": "l1*1.15+2.4", "counter": "l2*1.4", "ult": "h sk l3"}},
	# ============================================================ LANZAS
	"spear_storm": {"pas": ["Pararrayos", "Las lanzas que arrojas quedan clavadas (máx. 3) y tienden arcos eléctricos entre ellas."],
		"l": ["L 3.6 1.3 kb1", "L 3.6 1.3 kb1", "L 3.8 1.3 kb1", "C 2.8 2 up6", "L 3 1 k.5 | 0:rod .4 6"], "h": "L 3 1 k.4 | 0:rod .5 9 | 0:wave .3 boltbig 1.3 24 1.1", "f": "L 3 1.2 k.4 | 0:rod .5 7 | l:chain .3 4", "c": "L 4 1.6 up8 | 0:rod .4 9 | l:rain .4 5 7 strike",
		"sk": ["Descarga a tierra", 6.0, "Saltas y clavas un rayo: todas las lanzas responden a la vez.", "O 1.5 0 k.2 | l:rod .3 6 | l:rodzap .7"], "u": ["Cielo abierto", "Una lanza por cada nube.", "O 3 0 k.25 | 0:rod .1 5 | 1:rain .4 8 10 strike | l:rain .4 8 10 strike | l:rodzap .5"], "m": {"hc": "h*0.85", "dash": "l1*1.1+3", "counter": "l3*1.5", "fin": "h", "ult": "sk l3 l4 h"}},
	"spear_thorn": {"pas": ["Zarzal", "Clavar el bastón hace crecer un zarzal que pincha a los enemigos y te cura mientras pisas dentro."],
		"l": ["C 3.6 2.6", "C 3.8 3.2 up3", "O 2.4 0 | g:field .5 .8 2.2 5 thorn", "O 3.6 0 up5"], "h": "O 3 0 up6 | g:field .4 .5 3 6 thorn", "f": "O 3.6 0 up6 | l:field .4 1 2.6 6 thorn | l:stun 2.5", "c": "O 3.8 0 up8 | l:wall .3 5 6 thorn",
		"sk": ["Jardín de espinas", 8.0, "Un muro de zarzas brota delante de ti.", "O 3.4 0 k.45 up6 | g:wall .35 5 7 thorn | l:heal .04"], "u": ["Selva", "En tres segundos hay un bosque. Y tiene hambre.", "O 4.6 0 k.4 | 0:field .4 0 6 8 thorn,follow | 1:lines .3 5 8 | l:stun 7 | l:nova .25 6 8"], "m": {"hc": "l2 h", "dash": "l1*1.1+2.6", "counter": "l4*1.4", "ult": "sk l4 h"}},
	"spear_topaz": {"pas": ["Punta de sol", "Solo la punta quema: los enemigos a la distancia justa (más de 2,6 m) reciben un crítico seguro."],
		"l": ["L 5.2 1.1 kb7", "L 5.2 1.1 kb7", "L 5.8 1.2 kb8 up5"], "h": "L 7 1.4 up6 k1.1", "f": "L 7 1.6 up6 | l:beam .4 9 1.6", "c": "L 8 1.8 up8 | l:beam .5 12 2",
		"sk": ["Rayo solar", 7.0, "Te agachas, apuntas y sueltas el mediodía.", "L 5 1.6 k.3 | 0:beam .9 14 2.2 | l:line .1 6"], "u": ["Lanza del sol", "El hormiguero entero cabe en una punta.", "L 8 2.4 k.4 | 1:beam .3 14 2.4 | l:beam .6 16 3.4 | l:rain .2 6 9 pillar"], "m": {"hc": "h*0.75", "dash": "l1*1.2+2.8", "counter": "l1*1.5", "fin": "l2 h", "ult": "sk l3 h"}},
	"spear_levi": {"pas": ["Presión", "Cada estocada clava el arpón y te acerca a la presa. Los arrastrados quedan helados y reciben un 30 % más."],
		"l": ["L 5 1.4 kb0 | l:hook 1.6", "C 3.6 3.0 up4", "L 2 1 k.3 | 0:boom .7 7 1.1 | 0:hook 1.8"], "h": "C 3.8 2 up7 | l:slam .4 2 2.4 6", "f": "C 4 2.4 up7 | 0:pull 7 | l:nova .4 3.4", "c": "L 7 2 up7 | l:hook 1.6 | l:chill 5 .8 3",
		"sk": ["Arponazo", 6.0, "Arrojas el arpón, tiras de todo lo que atraviesa y lo recibes con un tajo.", "C 4 3 k.6 up7 | 0:boom .3 10 1.6 | 0:reel 11 | l:chill 4 .7 3"], "u": ["Boca del Leviatán", "Dos mandíbulas de agua se cierran bajo tus enemigos.", "C 4.4 6.28 k.4 | 0:pull 11 | 1:jaws .6 4 | l:lines .3 6 6 | l:chill 8 .9 3"], "m": {"hc": "l1 h", "dash": "l1*1.1+2.8", "counter": "l2*1.5", "ult": "sk l2 h"}},
	"spear_slag": {"pas": ["Presión volcánica", "Cada punzada en el suelo sube la presión. A la cuarta, el suelo revienta bajo todos los enemigos cercanos."], "max": 4,
		"l": ["L 3.8 1.5 | l:press .4", "C 3 2 up5", "O 2.8 0 up6 | g:slam .4 .5 2.4 5 | l:press .4"], "h": "O 3 0 up7 | g:slam .5 .6 3 7 | l:press .5", "f": "O 3.4 0 up8 | l:line .25 5 | l:press .5", "c": "O 3.8 0 up10 | l:lines .3 5 5 | l:press .4",
		"sk": ["Pértiga volcánica", 7.0, "Saltas por encima de todos y clavas la lanza en el tapón.", "O 3.6 0 k.6 up9 | g:lines .25 4 6 | l:field .3 0 3 4 zapno"], "u": ["Caldera", "El desfiladero se abre otra vez.", "O 4.4 0 k.4 | 0:lines .2 5 6 | l:rain .4 9 9 pillar | l:field .3 0 5 6 zapno | l:nova .2 6 10"], "m": {"hc": "l2 h", "dash": "l1*1.1+2.8", "counter": "l2*1.4", "ult": "sk l3 h"}},
	"spear_wing": {"pas": ["Corriente ascendente", "Casi todos tus golpes vuelan: en el aire no te pueden dar. Cuatro golpes sin tocar el suelo desatan un picado de plumas."], "max": 4,
		"l": ["C 2.8 2 up6 | 0:fly .3", "L 4 1.3 | 0:fly .2", "O 2.8 0 up5 | 0:fly .3", "O 2.8 0 up5 | 0:fly .3 | g:slam .3 .5 2.4 5"], "h": "C 3.4 2 up7 | 0:fly .4 | l:wave .3 crescent 1 16 1.2 3 .5", "f": "C 3.6 2.4 up8 | 0:fly .4 | l:feathers .5 6", "c": "C 3.8 2.6 up9 | l:feathers .6 9",
		"sk": ["Siete vistas", 6.0, "Subes, caes en picado y vuelves a subir entre plumas.", "O 3.4 0 k.6 up8 | 0:fly .8 | g:slam .3 .3 3 7 | l:feathers .4 7"], "u": ["Vuelo de las siete islas", "Siete picados, siete islas, ningún suelo.", "O 4.2 0 k.45 | 0:fly 2 | 1:cuts .3 7 9 | l:feathers .4 14 | l:nova .3 6 10"], "m": {"hc": "h*0.85", "dash": "l2*1.1+3", "counter": "l3*1.4", "ult": "sk l3 h"}},
	"spear_glaive": {"pas": ["Fases lunares", "Cada giro completo avanza la luna. Con luna llena, durante 6 s, todos tus golpes sueltan medias lunas."], "max": 4,
		"l": ["C 3.6 3.0", "C 3.4 1.8 up4 | l:moon", "O 3.6 0 | l:moon", "O 3.8 0 up5 | l:moon"], "h": "O 3.9 0 up7 | l:moon | l:wave .3 crescent 1.6 13 1.8", "f": "O 4 0 up7 | l:moon | l:wave .15 crescent 1.2 13 1.4 5 2.6", "c": "O 4.2 0 up9 | l:moon | l:wave .12 crescent 1.2 12 1.4 8 6.28",
		"sk": ["Luna creciente", 6.0, "Avanzas girando como un disco, soltando lunas a los lados.", "O 3.8 0 k.8 up6 | *:wave .06 crescent 1 13 1.3 2 3.14 | l:moon"], "u": ["Eclipse lunar", "La luna tapa el sol. Tú eres el borde.", "O 4.8 0 k.55 | 0:fullmoon | *:wave .04 crescent 1.3 12 1.6 4 6.28 | l:nova .4 7 10"], "m": {"hc": "l3*0.8 l4", "dash": "l3*1.1+2.6", "counter": "l1*1.4", "ult": "sk l4 h"}},
	"spear_staff": {"pas": ["Runas", "Cada hechizo del combo es de un elemento. Con las tres runas (fuego, hielo y rayo) el golpe pesado lanza el trío."],
		"l": ["L 1.6 1 k.1 | l:orb .9 fuego", "L 1.6 1 k.1 | l:orb .32 hielo 3", "O 2.6 0 k.5 | l:orb .5 rayo", "O 1.5 0 k.1 | l:rain .4 3 8 strike"], "h": "O 2.8 0 k.6 up6 | l:trio .7", "f": "O 3 0 k.6 up7 | l:trio .8 | l:nova .3 3.4", "c": "O 3.4 0 up8 | l:meteor .5 3 2 | l:trio .4",
		"sk": ["Constelación", 7.0, "Flotas mientras las estrellas caen sobre tus enemigos.", "O 2.8 0 k.2 | l:rain .35 5 9 strike | l:meteor .5 3 2.2 | l:shield .1"], "u": ["Astro caído", "Pides una estrella. Te la dan.", "O 3 0 k.2 | 0:orbit .2 5 7 | 1:rain .3 8 10 strike | l:meteor .9 1 6 | l:chill 8 .8 2.5"], "m": {"hc": "l4 h", "dash": "l3*1.2+2.4", "counter": "l3*1.4", "ult": "sk l4 h"}},
	# ============================================================ LÁTIGOS
	"whip_venom": {"pas": ["Colmillo", "Cada latigazo inyecta una dosis (máx. 5). El golpe pesado las hace estallar todas en una nube tóxica."],
		"l": ["L 4.6 1.2 | l:dose 1", "C 4.6 1.8 | l:dose 1", "C 4.6 1.8 | l:dose 1", "L 5 1.2 up4 | *:dose 1"], "h": "C 5 2.6 up6 | l:tox .35 2.2", "f": "C 5.2 2.8 up6 | l:tox .4 2.6", "c": "O 5 0 up8 | l:dose 3 | l:tox .3 2.6",
		"sk": ["Nido de víboras", 6.0, "El látigo se parte en serpientes que buscan a quien morder.", "O 4.4 0 k.5 up4 | *:dose 1 | l:seek .6 6 tox"], "u": ["Marea verde", "La colmena te prestó su veneno. Se lo devuelves.", "O 5.6 0 k.45 | *:dose 2 | 0:field .3 0 5.5 7 tox | l:seek .4 10 tox | l:tox .3 3"], "m": {"hc": "h*0.85", "dash": "l2*1.1+2.4", "counter": "l1*1.6", "fin": "h", "ult": "sk l4 h"}},
	"whip_aurora": {"pas": ["Danza", "Encadena cada paso justo al terminar el anterior: sube el ritmo (máx. 8), y con él el tamaño de tus espirales y tu velocidad."], "max": 8,
		"l": ["C 5 2.4", "O 4.4 0", "C 5 2.4", "O 4.6 0 up5 | l:wave .3 bolt 1.6 16 1.2 3 .6"], "h": "O 5 0 up6 | l:nova .3 5", "f": "O 5.2 0 up7 | l:field .4 0 4 3 follow", "c": "O 5.4 0 up8 | l:rain .4 6 7 strike",
		"sk": ["Cinta boreal", 6.0, "Tres espirales en el aire te envuelven en luz: escudo y daño alrededor.", "O 5 0 k.75 up5 | 0:shield .12 | l:field .3 0 3.4 4 follow"], "u": ["Aurora danzante", "El cielo baja a bailar contigo.", "O 6 0 k.6 | 0:field .3 0 5 8 follow,zap | 2:rain .25 8 9 strike | l:nova .3 7 9 | l:shield .2"], "m": {"hc": "l2*0.8 h", "dash": "l4*1.1+1.8", "counter": "l2*1.5", "ult": "sk l4 h"}},
	"whip_scorp": {"pas": ["Aguijón", "Picar tres veces seguidas al mismo enemigo lo paraliza y le abre la coraza: +40 % de daño durante 4 s."], "max": 3,
		"l": ["L 5.4 .9 k1.1", "L 5.4 .9 k1.1", "L 5.6 1 k1.1 up5"], "h": "L 6.4 1.2 up7 | l:slam .4 5 1.8 6", "f": "L 6.4 1.4 up7 | l:slam .4 5 2 7 | l:stun 1", "c": "L 7 1.6 up9 | l:slam .5 5.5 2.6 8",
		"sk": ["Ponzoña imperial", 7.0, "Tres picaduras, un mortal y el aguijón cae por encima.", "L 5.8 1.6 up8 | l:slam .4 4.5 2.4 8 | l:tox .2 2.4"], "u": ["La Emperatriz", "Siete vértebras. Siete picaduras. Un final.", "L 7 2.2 k.55 | *:cuts .06 2 7 | l:slam .4 4 4 10 | l:stun 8 | l:tox .2 3"], "m": {"hc": "h*0.8", "dash": "l1*1.1+2.6", "counter": "l2*1.5", "fin": "l2 h", "ult": "sk h l3"}},
	"whip_frost": {"pas": ["Punta glacial", "La punta del látigo congela: los enemigos a más de 3,5 m quedan helados. Los helados que golpeas de cerca se quiebran."],
		"l": ["C 5.8 1.2 kb2", "C 5.8 1.2 kb2", "L 6.2 1.3 up5 | l:line .1 4"], "h": "L 6.6 1.6 up6 | l:line .2 6 | l:chill 6 .7 2.5", "f": "L 6.8 1.8 up7 | l:line .25 7 | l:slam .3 5 2.4", "c": "O 5.8 0 up8 | l:lines .2 5 6 | l:chill 6 .9 3",
		"sk": ["Grieta", 7.0, "Un barrido helado y un chasquido que abre el glaciar.", "O 5.6 0 k.6 up6 | 0:chill 6 .8 3 | l:lines .22 6 5"], "u": ["Cero absoluto", "Durante tres segundos, ni el tiempo se mueve.", "O 6.4 0 k.45 | 0:chill 9 .98 4 | 1:meteor .3 6 1.8 | l:lines .3 7 8 | l:nova .3 7 10"], "m": {"hc": "l1 h", "dash": "l1*1.2+2.6", "counter": "l2*1.5", "ult": "sk l3 h"}},
	"whip_lava": {"pas": ["Cauce", "Tus latigazos dibujan ríos de lava. Mientras pisas tu propia lava, atacas un 25 % más rápido y te curas."],
		"l": ["C 5 2.6 | l:trail .3 4 pool", "C 5 2.6 | l:trail .3 4 pool", "C 5.2 2 up6 | l:slam .4 3 2.2 5 | l:mine .2 1 6 pool"], "h": "O 5 0 up7 | l:trail .4 6 pool | l:slam .3 3 2.6 6", "f": "O 5.2 0 up7 | l:lines .2 5 5", "c": "O 5.6 0 up9 | l:arcwall .4 7 5",
		"sk": ["Río vivo", 7.0, "El río da dos vueltas a tu alrededor y se queda.", "O 5.2 0 k.6 up7 | 0:field .4 0 4 5 zapno | l:wave .25 boltbig 1.2 10 1.4 6 6.28"], "u": ["Delta de fuego", "El río se abre en ocho brazos.", "O 6 0 k.45 | 0:field .2 0 5 7 zapno | 1:lines .25 7 8 | l:arcwall .3 9 6 | l:nova .2 6 10"], "m": {"hc": "l1*0.8 h", "dash": "l1*1.2+2.4", "counter": "l2*1.5", "ult": "sk l3 h"}},
	"whip_spore": {"pas": ["Micelio", "Infectas a quien tocas. Cuando un infectado muere, brota un hongo que lucha por ti 6 s."],
		"l": ["L 4 1.6 k.7 | l:field .3 3 1.6 4 tox", "C 4.8 2.2 | *:infect", "C 4.8 2.4 | *:infect", "O 4.6 0 up5 | *:infect"], "h": "O 4.4 0 up6 | l:infect | l:shroom 1", "f": "O 4.8 0 up6 | l:shroom 1 | l:tox .3 2.4", "c": "O 5 0 up8 | l:infect | l:shroom 2",
		"sk": ["Floración", 8.0, "Alzas el látigo: tres hongos brotan y escupen esporas.", "O 4.8 0 k.5 up4 | *:infect | l:shroom 3"], "u": ["Micelio Madre", "Todo lo que toca, lo recuerda. Todo lo que recuerda, crece.", "O 6 0 k.45 | *:infect | 0:field .3 0 6 8 tox | l:shroom 5 | l:seek .4 8 tox | l:heal .1"], "m": {"hc": "l4*0.8 h", "dash": "l2*1.2+2.4", "counter": "l3*1.5", "ult": "sk l4 h"}},
	"whip_meteor": {"pas": ["Inercia", "La bola gana velocidad con cada vuelta: +12 % de daño por giro (máx. 6). El golpe al suelo la gasta en un cráter."], "max": 6,
		"l": ["O 4.2 0 kb8 | *:spin", "C 4.8 2.8 kb9 | l:spin", "C 4.4 1.8 up7 | l:crater .3 3 2"], "h": "C 5 1.8 up8 | 0:spin | l:crater .4 3.2 2.4", "f": "C 5 2 up9 | l:crater .5 3.2 2.8", "c": "O 5 0 up10 | *:spin | l:crater .4 0 3.6",
		"sk": ["Órbita baja", 8.0, "Tres vueltas a toda velocidad y la bola cae como un meteorito.", "O 4.6 0 k.6 up8 kb8 | *:spin | l:crater .5 3 3.2"], "u": ["Lucero", "La estrella más vieja del Yunque vuelve al suelo.", "O 5.2 0 k.45 | *:spin | 1:meteor .2 4 2 | l:meteor .5 1 5 | l:crater .3 0 4.5"], "m": {"hc": "l1*0.8 l3", "dash": "l2*1.2+2.4", "counter": "l1*1.5", "ult": "sk l1 h"}},
	# ============================================================ DAGAS
	"dagger_umbra": {"pas": ["Sigilo", "Un segundo sin atacar (o una esquiva) te vuelve invisible: los enemigos te pierden y el siguiente golpe hace el doble."],
		"l": ["L 2.8 1.8", "C 2.2 2.6", "L 2.8 1.6 up5"], "h": "C 2.6 2 up6 | 0:blink b 6", "f": "C 2.8 2.4 up7 | 0:blink b 7 | l:cuts .5 3 5", "c": "C 3 6.28 up8 | 0:blink b 9 | l:cuts .5 5 7",
		"sk": ["Tres sombras", 5.0, "Tu sombra se divide: tres cortes en tres sitios a la vez.", "C 2.8 6.28 k.6 up6 | *:cuts .15 3 7 | l:clone | l:stealth"], "u": ["Medianoche sin luna", "Nadie ve de dónde vienen.", "O 3.6 0 k.35 | 0:stealth | 0:cuts .3 6 9 | 2:cuts .3 6 9 | l:clone | l:nova .35 5 9"], "m": {"hc": "l1 h", "dash": "l1*1.1+1.6", "counter": "l3*1.4", "fin": "h", "ult": "sk l3 l1 h"}},
	"dagger_ember": {"pas": ["Brasas clavadas", "Las cuchillas lanzadas se quedan clavadas (máx. 6 por enemigo). Un tajo cuerpo a cuerpo las hace estallar."],
		"l": ["G 2 .1 sp24 fx | l:none", "G 2 .1 sp24 fx", "C 2.4 2.6 k1.1 | l:embers .22", "G 6 1.2 sp22 fx k1.1 up4"], "h": "G 5 .5 sp26 fx up5", "f": "O 2.8 0 up7 | l:embers .3 | l:nova .3 3", "c": "O 3 0 up8 | 0:knives .05 12 | l:embers .3",
		"sk": ["Abanico de brasas", 5.0, "Giras en el aire y siembras el campo de cuchillas al rojo.", "G 8 6.28 rad sp20 fx k.9"], "u": ["Lluvia de fragua", "Cien cuchillas. Una sola explosión.", "G 14 6.28 rad sp20 fx k.6 | 1:rain .2 8 9 strike | l:embers .4 | l:nova .35 6 9"], "m": {"hc": "l3*0.8 l4", "dash": "l3*1.2+2.6", "counter": "l3*1.5", "fin": "l3", "ult": "sk l4 h"}},
	"dagger_frost": {"pas": ["Esgrima", "Cada tercera estocada seguida al mismo enemigo es perfecta: crítico seguro, atraviesa y lo deja helado."], "max": 3,
		"l": ["L 2.8 1.1", "L 2.8 1.1", "L 2.8 1.1", "O 2.4 0", "L 3.4 1.4 up5"], "h": "L 5 1.4 up5 | l:wave .3 bolt 1.6 22 1", "f": "L 5 1.6 up7 | l:chill 4 .7 2.5 | l:cuts .3 3 4", "c": "L 6 1.8 up8 | l:chill 5 .9 3",
		"sk": ["Mortal de escarcha", 5.0, "Tajo ascendente, mortal atrás y un abanico de esquirlas.", "C 2.8 2.4 k.6 up8 | l:wave .12 bolt 1.4 20 1 7 1.4 | l:chill 6 .5 2"], "u": ["Duelo en el lago helado", "Un paso, una estocada, un copo.", "L 3.6 2 k.4 | 0:chill 9 .9 4 | 1:cuts .35 6 8 | 3:cuts .35 6 8 | l:rain .3 6 8 pillar"], "m": {"hc": "h*0.8 l5", "dash": "l1*1.1+2.4", "counter": "l5*1.3", "ult": "sk l4 l5 h"}},
	"dagger_queen": {"pas": ["Presa", "El enemigo más débil queda marcado como presa. Saltas sobre él desde lejos, recibe +35 % y devorarlo te cura un 12 %."],
		"l": ["C 2.3 2.4", "C 2.3 2.4", "C 2.6 2.2 up6 | 0:leap 6"], "h": "C 2.8 2.4 up7 | 0:leap 9", "f": "O 3 0 up7 | 0:leap 8 | l:tox .3 2", "c": "O 3.2 0 up9 | 0:leap 10 | l:seek .4 5",
		"sk": ["Festín", 5.0, "Caes sobre la presa y la destrozas a zarpazos.", "C 2.8 2.8 up8 | 0:leap 11 | *:heal .012"], "u": ["Corona viva", "La Reina todavía tiene enjambre.", "O 3.6 0 k.45 | 0:leap 12 | 1:seek .4 8 | l:seek .4 12 | l:nova .2 5 9"], "m": {"hc": "h*0.9 l2", "dash": "l3*1.1+2.2", "counter": "l1*1.4", "fin": "h", "ult": "sk l3 h"}},
	"dagger_nomad": {"pas": ["Paso de arena", "Cada metro que recorres atacando afila las dagas (hasta +50 %). Rodar deja arena movediza que frena a los enemigos."], "max": 10,
		"l": ["O 2.2 0", "L 3 1.8", "O 2.3 0 up4", "L 3 1.8 up4"], "h": "O 2.6 0 up6 | 0:field .2 0 2 4 slow", "f": "O 2.8 0 up6 | l:torn .5 1.6 3 5", "c": "O 3 0 up8 | l:torn .3 1.8 4 5 2",
		"sk": ["Caravana", 5.0, "Dos cruces y una rueda: nunca estás donde estabas.", "L 3.4 2 k.8 up5 | *:field .1 0 1.8 4 slow | l:clone"], "u": ["Mar de dunas", "El suelo se mueve contigo.", "O 3.6 0 k.5 | 0:field .2 0 6 7 slow,follow | 1:torn .2 2 6 4 3 | l:nova .3 6 9"], "m": {"hc": "l1 h", "dash": "l2*1.1+1.6", "counter": "l3*1.4", "ult": "sk l1 l3 h"}},
	"dagger_bell": {"pas": ["Resonancia", "Todo golpe suena dos veces: medio segundo después, el eco golpea a los que estén alrededor del enemigo."],
		"l": ["C 2.4 2.4", "C 2.4 2.4", "O 3.2 0 up5 | l:toll .4 3.6"], "h": "O 3.4 0 up6 | l:toll .5 4.4", "f": "O 3.6 0 up7 | l:toll .5 5 | l:stun 3", "c": "O 3.8 0 up8 | l:toll .4 6 | l:stun 4",
		"sk": ["Tres campanadas", 6.0, "A la una. A las dos. A las tres.", "O 3.4 0 k.55 up6 | *:toll .2 4.4 | l:stun 4.5"], "u": ["Hora final", "La catedral entera cabe entre dos hojas.", "O 4.6 0 k.4 | *:toll .15 6 | l:toll .4 9 | l:stun 9"], "m": {"hc": "h*0.85", "dash": "l1*1.2+2.4", "counter": "l3*1.4", "fin": "h", "ult": "sk h l3"}},
	"dagger_mold": {"pas": ["Estampado", "Cada 12 impactos, la prensa baja: un molde aplasta al enemigo con un golpe enorme."], "max": 12,
		"l": ["L 2.6 1.3 kb1", "L 2.8 1.4", "L 2.6 1.3 kb1", "C 2.6 2 up5"], "h": "L 2.8 1.5 kb1 up5", "f": "L 2.8 1.6 kb1 up6 | l:stamp .5", "c": "L 3 2 up7 | l:stamp .7",
		"sk": ["Cadena de montaje", 6.0, "Diez pistones por segundo y un remate.", "L 3 1.6 kb.5 up7"], "u": ["Producción en serie", "Turno de noche.", "L 3.2 2 kb.4 k.6 | 0:turret | 9:stamp .15 | l:stamp .4 | l:lines .15 4 4"], "m": {"hc": "h*0.9 l4", "dash": "l2*1.1+2.6", "counter": "l1*1.6", "ult": "sk h l4"}},
	"dagger_chrono": {"pas": ["Contratiempo", "El 25 % de tu daño se repite 1,5 s más tarde. Y si te hieren, una esquiva inmediata te devuelve la vida perdida."],
		"l": ["C 2.3 2.2", "C 2.3 2.2", "O 2.5 0", "O 2.5 0", "L 3.2 1.5 up5"], "h": "O 3 0 up6 | l:chill 4 .6 1.5", "f": "O 3.2 0 up7 | l:chill 5 .8 2 | l:echo .4 .4 2", "c": "O 3.4 0 up8 | l:chill 6 .9 2.5 | l:echo .3 .4 2",
		"sk": ["Parar el reloj", 7.0, "El tiempo se detiene alrededor. Tú no.", "O 2.8 0 k.8 up6 | 0:freeze 6 2.6"], "u": ["Medianoche", "Doce campanadas. En la duodécima, todo lo que pasó vuelve a pasar.", "O 3.8 0 k.4 | 0:freeze 10 4 | l:twelve .7 | l:nova .2 6 9"], "m": {"hc": "l3 h", "dash": "l1*1.1+2.6", "counter": "l5*1.4", "fin": "h", "ult": "sk l4 l5 h"}},
	"dagger_claw": {"pas": ["Desgarro", "Los enemigos en el aire reciben +60 %. Cada zarpazo abre una herida que sangra más cuanto más la abres."], "max": 5,
		"l": ["C 2.4 2.4", "C 2.4 2 up6", "C 2.4 2.4 up5", "C 2.8 2 up4 | g:slam .4 1.4 2 5"], "h": "C 2.6 2.2 up9 | 0:rush 4", "f": "C 2.8 2.4 up9 | 0:rush 5 | l:cuts .4 2 4", "c": "O 3 0 up10 | 0:rush 6 | l:cuts .5 4 5",
		"sk": ["Trepar y desgarrar", 5.0, "Te lanzas, lo subes contigo y lo abres en el aire.", "C 2.8 2.6 up8 | 0:rush 7"], "u": ["Bestia astral", "Cinco garras de luz caen sobre cada enemigo.", "C 3.4 6.28 k.45 | 0:rush 9 | 1:cuts .3 6 8 | l:cuts .3 6 8 | l:nova .3 5 10"], "m": {"hc": "l1 h", "dash": "l1*1.1+2.8", "counter": "l3*1.3", "ult": "sk l3 l4 h"}},
	"dagger_ring": {"pas": ["Rebote", "Los chakrams rebotan entre enemigos y vuelven. Recogerlos en marcha acorta la recarga de la habilidad."],
		"l": ["O .5 0 k.1 | 0:ring .9 1", "O .5 0 k.1 | 0:ring .9 1", "O 2.6 0", "O .5 0 k.1 | 0:ring .5 2"], "h": "O 2.8 0 k.5 up5 | l:ring .4 2", "f": "O 3 0 k.5 up6 | l:ring .35 3", "c": "O 3.2 0 k.5 up8 | l:ring .25 5",
		"sk": ["Sistema binario", 6.0, "Saltas girando y lanzas los dos aros en espiral.", "O 3 0 k.4 up5 | 0:orbit .4 4 5 | l:ring .3 4"], "u": ["Corona solar", "Ocho aros. Ocho órbitas. Un centro.", "O 3.8 0 k.35 | 0:orbit .3 6 8 | l:ring .12 8 | l:nova .3 6 9"], "m": {"hc": "l3 h", "dash": "l3*1.2+2.6", "counter": "l3*1.5", "ult": "sk l3 h"}},
}
## Potencia que enseñan los menús: el combo suelto no cuenta la mecánica del arma, que es justo lo que BAL compensa.
static func shown(w: String) -> float: return 1.0 / float(BAL.get(w, 1.0))
## Ajuste fino del daño por arma, medido con tests/balance.gd.
const BAL := {"dagger_bell": 0.5, "dagger_chrono": 0.63, "dagger_ember": 0.59, "dagger_frost": 0.71, "dagger_nomad": 0.71, "dagger_queen": 1.21, "dagger_ring": 0.81, "dagger_umbra": 0.54, "pistol_arc": 0.38, "pistol_inc": 0.43, "pistol_king": 0.38, "pistol_magma": 0.6, "pistol_prism": 0.27, "pistol_shot": 0.48, "pistol_titan": 0.48, "scythe_abyss": 0.55, "scythe_blood": 0.82, "scythe_halo": 0.64, "scythe_root": 0.78, "scythe_tomb": 0.79, "spear_glaive": 0.68, "spear_levi": 0.44, "spear_slag": 0.5, "spear_staff": 0.31, "spear_storm": 0.65, "spear_topaz": 0.54, "spear_wing": 0.55, "sword_dune": 0.63, "sword_forge": 0.75, "sword_katana": 0.83, "sword_nebula": 0.36, "sword_saw": 1.3, "sword_seraph": 0.24, "sword_solar": 0.8, "sword_umbra": 0.75, "whip_aurora": 0.69, "whip_frost": 0.74, "whip_lava": 0.81, "whip_scorp": 1.6}
static func has(w: String) -> bool: return DEF.has(w)
static func mont(w: String) -> Dictionary: return MONT.merged(DEF[w].get("m", {}), true) if DEF.has(w) else {}
## Texto del golpe `id` (ids de CombatData) del arma `w`.
static func spec(w: String, id: String) -> String:
	var D: Dictionary = DEF[w]; var l: Array = D["l"]
	match id:
		"h_horiz", "h_thrust", "pshort": return D["h"]
		"h_over": return D["f"]
		"h_charged", "pmega": return D["c"]
		"dash_atk", "pdash": return D.get("d", _bare(l[0]) if l[0].contains("k.1") == false else _bare(l[2]))
		"counter", "pcounter": return D.get("x", _cnt(D, l))
		"skill", "p360": return D["sk"][3]
	if id.begins_with("u_"): return D["u"][2]
	return l[clampi(int(id.substr(1)) - 1, 0, l.size() - 1)]
## Contraataque: el alcance del ligero cuyo clip usa (si ese golpe solo lanza algo, un círculo corto).
static func _cnt(D: Dictionary, l: Array) -> String:
	var m := String(D.get("m", {}).get("counter", MONT["counter"])); var s: String = _bare(l[clampi(int(m.substr(1, 1)) - 1, 0, l.size() - 1)]) if m.begins_with("l") else ""
	return "O 3 0 up6" if s == "" or " k.1" in s or s.begins_with("O .") else s
static func _bare(s: String) -> String: return s.get_slice(" | ", 0)
## Árbol de encadenados: ligeros en orden (el pesado tras dos o más se vuelve remate) y vuelta al principio.
static var _tr := {}
static func tree(w: String) -> Dictionary:
	if _tr.has(w): return _tr[w]
	var n := combo(w); var o := {"h_horiz": {"L": "l2", "H": "h_over"}, "h_over": {"L": "l1", "H": "h_horiz"}, "h_charged": {"L": "l1", "H": "h_horiz"}, "dash_atk": {"L": "l2", "H": "h_horiz"}, "counter": {"L": "l1", "H": "h_over"}, "skill": {"L": "l1", "H": "h_horiz"}}
	for i in range(1, n + 1): o["l%d" % i] = {"L": "l%d" % (i % n + 1), "H": "h_over" if i >= mini(3, n) else "h_horiz"}
	_tr[w] = o; return o
static func combo(w: String) -> int: return DEF[w]["l"].size()

# ---------------------------------------------------------------- lectura de los golpes
## Efectos cuyo primer argumento NO es daño.
const FREE := ["blink", "clone", "chill", "star", "pull", "feather", "heal", "shield", "stun", "markall", "sent", "muzz", "blood", "infect", "shroom", "dose", "spin", "hook", "reel", "fly", "moon", "fullmoon", "leap", "turret", "freeze", "rush", "drag", "stealth", "none", "tide_", "ray", "rays", "flame", "exec"]
static var _pc := {}
## "C 2.8 2 k.5 up6 | l:nova .3 3" -> {shape, r, arc, width, k, up?, kb?, stg?, gun?, ops: [[cuando, efecto, [args]]]}
static func parse(s: String) -> Dictionary:
	if _pc.has(s): return _pc[s]
	var L := s.split(" | "); var h := L[0].split(" ", false); var o := {"k": 1.0, "ops": [], "shape": {"C": "cone", "L": "line", "O": "circle", "G": "line"}[h[0]], "r": float(h[1]), "arc": 6.28 if h[0] == "O" else (float(h[2]) if h[0] == "C" else 0.0), "width": float(h[2])}
	if h[0] == "G": o["gun"] = {"n": int(h[1]), "spread": float(h[2])}; o["r"] = 14.0; o["width"] = 2.4
	for q in h.slice(3):
		if q in ["big", "beam", "pierce", "home", "fx"]: o["gun"][q] = true
		elif q == "rad": o["gun"]["spread"] = TAU
		elif q.begins_with("ex"): o["gun"]["ex"] = float(q.substr(2))
		elif q.begins_with("rg"): o["gun"]["rg"] = float(q.substr(2))
		elif q.begins_with("sp"): o["gun"]["sp"] = float(q.substr(2))
		elif q.begins_with("lat"): o["gun"]["lat"] = float(q.substr(3))
		elif q.begins_with("up"): o["up"] = float(q.substr(2))
		elif q.begins_with("kb"): o["kb"] = float(q.substr(2))
		elif q.begins_with("stg"): o["stg"] = float(q.substr(3))
		elif q.begins_with("k"): o["k"] = float(q.substr(1))
	for i in range(1, L.size()):
		var w := L[i].get_slice(":", 0); var t := L[i].get_slice(":", 1).split(" ", false); var a: Array = Array(t.slice(1)).map(func(x): return float(x) if x.is_valid_float() else x)
		o["ops"].append([int(w) if w.is_valid_int() else w, t[0], a])
	_pc[s] = o; return o
## Cuánto daño aporta un efecto a un solo enemigo, en fracción del golpe (para que todos los golpes sumen lo que les toca).
static func cost(op: Array, hits: int, grounds: int) -> float:
	if op[1] in FREE or op[2].is_empty() or not op[2][0] is float: return 0.0
	var k := float(op[2][0]) * (hits if op[0] is String and op[0] == "*" else (maxi(1, grounds) if op[0] is String and op[0] == "g" else 1)); var a: Array = op[2]
	match op[1]:
		"wave": k *= 1.0 if a.size() < 6 else (1.6 if a.size() > 6 and float(a[6]) > 3.0 else minf(2.0, float(a[5]) * 0.6))
		"boom": k *= 1.0 if a.size() < 4 else (1.6 if a.size() > 4 and float(a[4]) > 3.0 else minf(2.0, float(a[3]) * 0.7))
		"stars", "blow", "embers": k *= 1.6
		"field", "torn", "orbit", "mine", "trail", "wall", "arcwall": k *= 0.6
		"zapmarks", "rodzap", "twelve": k *= 1.0
	return 0.75 * k
