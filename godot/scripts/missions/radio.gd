class_name Radio
extends CanvasLayer
## Voz de los personajes: mensajes de radio con retrato durante las misiones (no paran el juego) y escenas cortas antes de cada jefe (paran el juego, con cámara y diálogo; se saltan).
## Lo oído se guarda en Profile.d["radio"] para no repetir presentaciones ni escenas largas.
const WHO := {"iria": ["Comandante Iria Sol", Color(1, 0.62, 0.28)], "nenu": ["Archivista Nenúfar", Color(0.76, 0.56, 1)], "zahra": ["Zahra Veleta", Color(1, 0.78, 0.32)], "brim": ["Doctora Oksana Brim", Color(0.5, 0.85, 1)],
	"bruno": ["Maestro Bruno Tungsteno", Color(1, 0.5, 0.3)], "sexta": ["Sexta, la Jardinera", Color(1, 0.72, 0.92)], "oraculo": ["ORÁCULO", Color(0.35, 0.95, 1)], "": ["", Color(1, 0.4, 0.35)]}
const HOST := ["iria", "nenu", "zahra", "brim", "bruno", "sexta"]
const HELLO := [
	[["iria", "Aquí la comandante Iria Sol, Guardia del Alba. Si me oyes, no estás solo. Perdí a un escuadrón en esa plaza: hoy no pierdo a nadie más."]],
	[["nenu", "¿Hola? Archivista Nenúfar. Perdona el ruido: estoy entre raíces y papeles. Este bosque es un libro, y alguien le ha arrancado páginas."]],
	[["zahra", "¡Eh, el de la nave bonita! Zahra Veleta, chatarrera de Sahir. Yo te guío; tú no pises donde la arena respira. ¿Trato?"]],
	[["brim", "Doctora Brim, estación Boreal. Última en su puesto. Tengo café, calefacción para uno y un monstruo bajo el suelo. Me alegra oír una voz."]],
	[["bruno", "¡Por mi yunque! Bruno Tungsteno al habla. He venido a ver la forja más grande jamás construida. Y a apagarla, claro. Qué lástima."]],
	[["sexta", "Visitante. Soy Sexta, jardinera de Aetheris. Llevo once mil años regando. Disculpa el desorden: los guardianes ya no me obedecen."]]]
## Frases por planeta y tipo de etapa.
const L := [
	{"kill": ["Contactos por todos lados. Corta su número y no te dejes rodear.", "La plaza es suya hasta que tú digas lo contrario."], "tech": ["Necesito esos sistemas. Yo vigilo la red, tú vigila tu espalda.", "Si salta la alarma, no te escondas: que vengan."], "take": ["Coge lo que puedas y sigue moviéndote.", "Eso que brilla es icor. No lo toques con las manos."], "guard": ["Hay gente que depende de esto. Aguanta la posición.", "Nadie se queda atrás. Es una orden y es una promesa."], "walk": ["Reconocimiento. Ojos abiertos, pasos cortos.", "Mi escuadrón pasó por ahí. Si encuentras una placa, guárdala."], "hold": ["Van a venir en oleadas. Respira entre una y otra.", "Aguanta. He contado los segundos peores: siempre se acaban."], "extract": ["Buen trabajo. A la extracción, ya.", "Transporte en camino. No me hagas esperar mirando el radar."], "low": ["¡Te están machacando! Retrocede y cúrate."], "alarm": ["¡Alarma! Ya saben dónde estás."], "win": ["Objetivo abatido. Apunto tu nombre en la lista buena."]},
	{"kill": ["Los centinelas protegen algo. Preferiría preguntarles, pero no parecen habladores.", "Cuidado con las setas grandes. Las pequeñas también son ellas."], "tech": ["Esos glifos son una cerradura. Déjame leerlos mientras tú haces ruido.", "Fascinante. No, no lo apagues todavía. Vale, ahora sí."], "take": ["Una muestra pequeña, por favor. El bosque se acuerda de quien roba.", "Ese cristal canta. ¿Lo oyes? ¿No? Mejor."], "guard": ["Protégelo un poco más, casi termino de copiarlo.", "Si se rompe, perdemos mil años de historia. Sin presión."], "walk": ["Sigue el camino de losas. Los constructores nunca ponían una de más.", "Aquí el tiempo hace pliegues. Si te ves a ti mismo, no saludes."], "hold": ["El bosque entero viene hacia ti. Qué honor. Qué horror.", "Las raíces se mueven con cada oleada. Tomo notas."], "extract": ["Tengo lo que necesitaba. Vuelve antes de que el claro cambie de sitio.", "Sal por donde entraste. Si sigue ahí."], "low": ["Estás perdiendo mucha sangre, y eso atrae cosas."], "alarm": ["Oh. Creo que hemos despertado a alguien."], "win": ["Descansa, guardián. Contaré bien tu historia."]},
	{"kill": ["Los gusanos notan los pasos. Tú sigue moviéndote.", "Dale fuerte al caparazón, que luego lo vendo."], "tech": ["Eso lo arranqué yo una vez. Me explotó. Hazlo mejor.", "Cajas negras, bolsillos llenos. Venga, engánchate."], "take": ["¡Vidrio de duna! Mitad para ti, mitad para mí. Vale, todo tuyo.", "Cárgalo bien, que el viento también roba."], "guard": ["Ese trasto vale más que mi barco. ¡Que no lo toquen!", "Aguanta, que el sol ya baja y a los bichos les da pereza."], "walk": ["Ve de sombra en sombra, como hacía mi abuela.", "¿Ves ese pecio? Ahí nací. Más o menos."], "hold": ["Se levanta tormenta, y viene con dientes.", "Cuenta conmigo: una oleada, dos oleadas... yo desde aquí, eh."], "extract": ["Ya está, ¡fuera, fuera, fuera!", "Te dejo la luz puesta. Corre."], "low": ["¡Oye, que se te sale el relleno! ¡Cúrate!"], "alarm": ["¡Eso ha sonado hasta en las dunas del sur!"], "win": ["¡Lo has tumbado! Esto lo cuento yo como si hubiera estado."]},
	{"kill": ["Cazan en manada. Rompe la manada primero.", "Si se te duermen los dedos, sigue golpeando. Receta médica."], "tech": ["Es mi antiguo laboratorio. La contraseña era el nombre de mi gato.", "Despacio con los sensores. Son lo único que aún me contesta."], "take": ["Zafiro boreal. Guarda el frío durante siglos. Como yo.", "Toma la muestra y no la acerques a la cara."], "guard": ["Esa baliza es el único calor en cien kilómetros. Cuídala.", "Mis compañeros siguen ahí abajo. Por favor."], "walk": ["Pisa donde el hielo es blanco. El azul es fino.", "Si oyes un canto bajo tus pies, no te pares."], "hold": ["Baja la temperatura y sube el número. Lo siento.", "He calculado tus opciones. Prefiero no decírtelas. ¡Ánimo!"], "extract": ["Vuelve a la nave. Te dejo café puesto.", "Misión cumplida. Lo anoto en el diario: hoy, buenas noticias."], "low": ["Tus constantes caen. Cúrate, no quiero volver a hablar sola."], "alarm": ["El eco ha cambiado. Te han oído."], "win": ["Silencio en el hidrófono. Por primera vez en años."]},
	{"kill": ["¡Al rojo vivo y a martillazos! Y aléjate cuando mueran, que revientan.", "Mal temple, peor carácter. Rómpelos."], "tech": ["Válvula, presión, chispa. Si pita, bien. Si calla, corre.", "¡Qué maquinaria! Rómpela con respeto."], "take": ["¡Rubí volcánico! Se me llenan los ojos de hollín.", "Con esto te forjo algo que dará miedo."], "guard": ["Como toquen esa máquina bajo yo mismo. Con el martillo grande.", "Aguanta la línea, que el metal bueno necesita su tiempo."], "walk": ["El puente aguanta. Lo forjó alguien con seis dedos, pero aguanta.", "No mires la lava. La lava te mira a ti."], "hold": ["¡Más carbón a la caldera! Digo... ¡más enemigos!", "Tú eres el yunque: que se rompan ellos."], "extract": ["¡A enfriar! Vuelve antes de que suba la marea de fuego.", "Buen trabajo de forja. Recoge y a casa."], "low": ["¡Tienes más grietas que mi primera espada! ¡Repárate!"], "alarm": ["¡Eso es la sirena de la fundición! ¡Viene el turno entero!"], "win": ["¡Partido en dos! Un golpe así se enseña."]},
	{"kill": ["Fueron mis hermanos. Hazlo rápido, por favor.", "Parpadean porque tienen miedo. Yo también."], "tech": ["Mi código abre esa puerta. El tuyo, la rompe. Ambos sirven.", "Escucho la maquinaria del cielo. Te saluda."], "take": ["Coge la perla. El vacío hará otra dentro de un siglo.", "No pises las azules. Bueno. Ya da igual."], "guard": ["Protege ese brote. Es el último de su especie. Como yo.", "Once mil años esperando ayuda, y llegas a tiempo."], "walk": ["El jardín cambia de forma, pero siempre lleva al centro.", "Si caes, cae mirando hacia arriba. Es más bonito."], "hold": ["Llegan todos a la vez. Hoy es el último día del calendario.", "Las flores se cierran. Tú sigue abierto."], "extract": ["Ve. Yo recojo los pétalos.", "La luz ha vuelto a este rincón. Gracias, visitante."], "low": ["Te apagas. No te apagues."], "alarm": ["Han dado la nota de alarma. Yo misma la afiné."], "win": ["Ya puede dejar de contar los días."]}]
const KIND := {"kill": "kill", "delve": "kill", "capture": "kill", "hack": "tech", "sabotage": "tech", "terms": "guard", "interrupt": "tech", "gather": "take", "rescue": "guard", "evac": "guard", "defend": "hold", "survive": "hold", "zone": "hold", "expedition": "walk", "anomaly": "walk", "extract": "extract"}
## Escenas antes de los jefes finales ("" = habla el jefe).
const SCENE := {
	"queen": [["iria", "Ese es el corazón del nido. Ahí abajo se quedó mi escuadrón."], ["", "Una más... Todas las voces vuelven a mí. ¿Con cuál quieres que te hable?"], ["iria", "Con ninguna. Eclipse, apaga esa canción."]],
	"root": [["nenu", "Ya entiendo el último glifo. Este bosque no es un templo. Es una celda."], ["", "RAÍZ... GUARDA... PUERTA. NADIE... SALE."], ["oraculo", "Dato relevante: habla de ti, Eclipse. No de lo que hay dentro."]],
	"scorp": [["zahra", "La Emperatriz. Se tragó el barco de mi madre conmigo mirando."], ["", "Guardo una tumba, pequeña ladrona. Está vacía. Está esperando."], ["zahra", "¿Esperando a quién? ... Oye, ¿por qué te mira a ti?"]],
	"levi": [["brim", "Seis años escuchándolo dar vueltas. Creo que me hacía compañía."], ["", "FRÍO. MAPA. MANO DE SEIS DEDOS. ¿ERES TÚ QUIEN VUELVE?"], ["brim", "No va a parar. Haz que descanse. Y perdona si lloro por el canal."]],
	"magma": [["bruno", "¡Mírale el molde en el pecho! Pieza cero cero cero uno."], ["", "MOLDE... VACÍO. TÚ... ENCAJAS."], ["bruno", "Ni caso, chico. Tú eres mucho mejor aleación. ¡Al yunque con él!"]],
	"seraph": [["sexta", "El Serafín cuenta los días desde que se fueron los constructores. Hoy ha llegado a cero."], ["", "Cápsula siete. Llegas puntual. El eclipse necesita un guardián."], ["oraculo", "Eclipse... Hay algo que debí decirte cuando despertaste. Gana primero."], ["sexta", "Elige tú, visitante. Nadie nos dejó elegir a nosotros."]]}
const TITLE := {"queen": "Madre del enjambre", "root": "El carcelero del bosque", "scorp": "Guardiana de la tumba vacía", "levi": "El que da vueltas bajo el hielo", "magma": "Pieza 0001", "seraph": "El que cuenta los días"}
## Frase de los guardianes de mazmorra al verte.
const GUARD := {"d1": "Shhh. Acaban de dormirse. Los has despertado a todos.", "d2": "La cripta ya está completa. Haremos sitio.", "d3": "Tu latido desafina.", "d4": "Falta un ingrediente en la mezcla.", "d5": "Nadie ha pasado. Nadie pasa.", "d6": "Fui bosque. Fui sombra. Seré tu techo.",
	"d7": "Di tu nombre. Lo tallaré debajo del mío.", "d8": "Te he visto caer desde que entraste.", "d9": "Pieza defectuosa detectada. A la colada.", "d10": "El vacío me manda a preguntar tu nombre.", "d11": "No te veo. Te noto cavar en mi arena.", "d12": "Bebe con los reyes. Todos aceptaron.",
	"d13": "Reactor en línea. Protocolo: aplastar.", "d14": "Una campanada por cada intruso. Queda una.", "d15": "Llevo ardiendo desde antes del sol.", "d16": "Yo iba a ser tú.", "d17": "Respira hondo. Ya formas parte de nosotros.", "d18": "Llegas exactamente cuando te toca morir."}
var g: Node; var q: Array = []; var t := 0.0; var gap := 2.5; var card: PanelContainer; var pic: Face; var nm: Label; var tx: Label; var cur: Array = []; var _lowt := 0.0; var _used := {}
var sc: Array = []; var si := 0; var on := false; var root: Control; var top: ColorRect; var bot: ColorRect; var ttl: Label; var sub: Label; var boss: Enemy; var _h: Label; var _skip: Button; var _cam0 := Vector2.ZERO; var _tw: Tween; var _hold := 0.0; var done := Callable()

## Gesto de cada frase: por tipo de aviso, y uno por línea (0 normal, 1 alegre, 2 serio, 3 preocupado) en las escenas de jefe.
const KM := {"kill": 2, "take": 1, "guard": 3, "hold": 2, "extract": 1, "low": 3, "alarm": 2, "win": 1}
const SM := {"queen": "302", "root": "300", "scorp": "203", "levi": "303", "magma": "101", "seraph": "0033"}
const HM := [3, 1, 1, 3, 1, 0]
func _init(game: Node) -> void: g = game; layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.theme = Term.theme_(); add_child(root)
	top = _bar(0.0); bot = _bar(1.0)
	card = PanelContainer.new(); card.mouse_filter = Control.MOUSE_FILTER_IGNORE; card.visible = false; root.add_child(card); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; card.add_child(h)
	pic = Face.new(); h.add_child(pic)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v); nm = Term.lab(v, "", 15, Color.WHITE, true); tx = Term.lab(v, "", 17, Color.WHITE); pic.tx = tx
	ttl = _big(46, Color(1, 0.86, 0.5)); sub = _big(20, Color(0.92, 0.95, 1)); _h = _big(14, Color(0.7, 0.85, 0.95))
	_skip = UiKit.button(root, "SALTAR ▶", Vector2(120, 48), func(): _end()); _skip.visible = false; _skip.focus_mode = Control.FOCUS_NONE
func _bar(_a: float) -> ColorRect: var c := ColorRect.new(); c.color = Color(0, 0, 0, 0.92); c.visible = false; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(c); return c
func _big(s: int, c: Color) -> Label: var l := Label.new(); UiKit.fsz(l, s); l.add_theme_color_override("font_color", c); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 10); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.visible = false; root.add_child(l); return l

# ------------------------------------------------------------------ radio
func heard(k: String) -> bool: return Profile.d["radio"].has(k)
func hear(k: String) -> void: if not heard(k): Profile.d["radio"][k] = 1; Profile.touch()
## Encola una frase; `now` tira lo pendiente (avisos urgentes).
func say(who: String, text: String, now := false, mood := 0) -> void:
	if now: q.clear(); if not on: t = minf(t, 0.15); gap = 0.0
	if q.size() < 3: q.append([who, text, mood])
func line(z: int, k: String, now := false) -> void:
	var l: Array = L[z][k]; var u := "%d%s" % [z, k]; var n: int = int(_used.get(u, randi() % l.size())); _used[u] = (n + 1) % l.size(); say(HOST[z], l[n], now, KM.get(k, 0))
func stage(m: Mission) -> void:
	var z := clampi(int(m.op.get("zone", 1)), 0, 5); var k: String = m.stage["k"]
	if k == "tut": return
	if m.op.has("say"): var r: Array = m.op["say"][m.si]; say(m.op["bond"], r[0], true, r[1]); return   # misión personal: habla su protagonista
	if not m.op.has("rules") and (m.si == 0 or m.op["stages"][0]["k"] == "tut" and m.si == 1):
		if not heard("h%d" % z):
			if not Story.seen("in%d" % z if z else "pro"): for r in HELLO[z]: say(r[0], r[1], false, HM[z])   # ya se ha presentado en la escena de la nave
			hear("h%d" % z)
	if KIND.has(k): line(z, KIND[k])
func alarm(z: int) -> void: line(z, "alarm", true)
func clear() -> void:
	asking = false; sc = []; q.clear(); cur = []; card.visible = false
	if opts: opts.queue_free(); opts = null
	if on: _end()
func _show(r: Array) -> void:
	cur = r; var w: Array = WHO[r[0]]; nm.text = w[0] if r[0] != "" else String(boss.get_meta("nm", "")) ; nm.add_theme_color_override("font_color", w[1]); tx.text = r[1]; pic.visible = r[0] != ""; if r[0] != "": pic.put(r[0], int(r[2]) if r.size() > 2 else 0)
	tx.visible_characters = 0
	card.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.02, 0.06, 0.10, 0.90), w[1], 2, 14, 10)); card.visible = true; _lay(); Sfx.play(self, "radio" if r[0] != "" else "jefe_m", -10.0 if r[0] != "" else -4.0)
func _lay() -> void:
	var s := root.get_viewport_rect().size; var w := minf(640.0 if on else 440.0, s.x - 40.0); pic.custom_minimum_size = Vector2.ONE * 96.0; tx.custom_minimum_size.x = w - 44.0 - (pic.custom_minimum_size.x + 12.0 if pic.visible else 0.0); card.custom_minimum_size = Vector2(w, 0); card.size = Vector2(w, 0)
	card.position = Vector2((s.x - w) / 2.0, s.y - 150.0 if on else 84.0).floor()
	if on:
		top.position = Vector2.ZERO; top.size = Vector2(s.x, 84); bot.size = Vector2(s.x, 170); bot.position = Vector2(0, s.y - 170); _skip.position = Vector2(s.x - 140, 18); _h.size.x = s.x; _h.position = Vector2(0, s.y - 28)
		ttl.size.x = s.x; sub.size.x = s.x; ttl.position = Vector2(0, s.y - 290); sub.position = Vector2(0, s.y - 226)
func _process(dt: float) -> void:
	if card.visible: card.size.y = 0.0   # alto justo del texto
	if on: _scene(dt); return
	var free: bool = g.mode == "zone" and g.menu == null and not g.busy
	if not cur.is_empty():
		card.visible = free; tx.visible_characters += maxi(1, int(dt * 55.0)) if tx.visible_characters >= 0 and tx.visible_characters < tx.text.length() else 0; t -= dt
		if t <= 0.0: cur = []; card.visible = false; gap = 0.8
	elif free and not q.is_empty() and not (g.mission and g.mission.stage.get("k", "") == "tut"):
		gap -= dt
		if gap <= 0.0: var r: Array = q.pop_front(); _show(r); t = 1.8 + r[1].length() * 0.055
	_lowt -= dt
	if free and g.mission and g.player and g.player.hp > 0.0 and g.player.hp < g.player.maxhp * 0.25 and _lowt <= 0.0 and g.mission.stage.get("k", "") != "tut": _lowt = 60.0; line(clampi(int(g.mission.op.get("zone", 1)), 0, 5), "low", true)

# ------------------------------------------------------------------ escena de jefe
## Para el juego, lleva la cámara al jefe, presenta su nombre y deja hablar a los personajes. La segunda vez solo sale el nombre.
func scene(b: Enemy, name_: String, id: String, end := Callable()) -> void:
	if on: return
	tl = {}
	q.clear(); cur = []; card.visible = false; on = true; boss = b; b.set_meta("nm", name_); done = end; si = -1; _hold = 0.0; var key := "b" + id; sc = [] if heard(key) else (range(SCENE[id].size()).map(func(i): return SCENE[id][i] + [int(SM[id][i])]) if SCENE.has(id) else ([["", GUARD[id]]] if GUARD.has(id) else [])); hear(key)
	ttl.text = name_; sub.text = TITLE.get(id, "Guardián de " + Items.nice(String(MissionDefs.dungeon(id).get("name", ""))) if id.begins_with("d") else "")
	get_tree().paused = true; g.ui.visible = false; Input.flush_buffered_events(); b.dir = 0; b._set_state(Enemy.St.ALERT)
	for n: Control in [top, bot, ttl, sub, _skip]: n.visible = true
	ttl.modulate.a = 0.0; sub.modulate.a = 0.0; _lay(); g.cam.process_mode = Node.PROCESS_MODE_ALWAYS; _cam0 = g.cam.position; Sfx.play(self, "rugido", -2.0, 0.9)
	_tw = create_tween(); _tw.tween_property(g.cam, "position", b.global_position - g.player.global_position + Vector2(0, -70), 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT); _tw.tween_interval(0.75 if b.fight else 0.01); _tw.tween_property(ttl, "modulate:a", 1.0, 0.25); _tw.parallel().tween_property(sub, "modulate:a", 1.0, 0.4)
func _press() -> bool:
	for k: Key in [KEY_SPACE, KEY_E, KEY_J, KEY_ENTER]: if Input.is_physical_key_pressed(k): return true
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _skip.is_hovered()
func _scene(dt: float) -> void:
	_hold += dt
	if not tl.is_empty(): _bt += dt; bk.queue_redraw()
	elif not is_instance_valid(boss): _end(); return
	else:
		boss.t += dt; boss._anim(dt)
		if boss.st == Enemy.St.ALERT and boss.t > 0.95: boss._set_state(Enemy.St.IDLE)
	var pr := _press(); var hit := pr and not _was; _was = pr
	if asking:
		var n0 := tx.text.length(); if tx.visible_characters < n0: tx.visible_characters = mini(n0, int(_hold * 42.0))
		return
	if Input.is_physical_key_pressed(KEY_ESCAPE): _end(); return
	if si < 0:   # nombre del jefe
		if _hold > (2.3 if sc.is_empty() else 2.6) + (1.0 if is_instance_valid(boss) and boss.fight else 0.0) or (hit and _hold > 0.9): _adv()
		return
	var n := tx.text.length()
	if tx.visible_characters < n: tx.visible_characters = n if hit else mini(n, int(_hold * 42.0))
	elif hit or _hold > n / 42.0 + (2.6 if sc[si][0] != "#" else 6.0): _adv()
## Escena de la historia en la nave: planeta de fondo, título y diálogo ({z, t, s, l}). `end` al terminar o saltar.
var tl := {}; var bk: Control
func tale(s: Dictionary, end := Callable()) -> void:
	if on: return
	q.clear(); cur = []; card.visible = false; on = true; boss = null; tl = s; done = end; si = -1; _hold = 0.0; _was = true; sc = Story.rows(s); ttl.text = s["t"]; sub.text = s["s"]
	if bk == null:
		bk = Control.new(); bk.set_anchors_preset(Control.PRESET_FULL_RECT); bk.mouse_filter = Control.MOUSE_FILTER_STOP; bk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; bk.draw.connect(_sky); root.add_child(bk); root.move_child(bk, 0)
	get_tree().paused = true; g.ui.visible = false; Input.flush_buffered_events()
	for n: Control in [bk, top, bot, ttl, sub, _skip]: n.visible = true
	bk.modulate.a = 0.0; ttl.modulate.a = 0.0; sub.modulate.a = 0.0; _lay(); Sfx.play(self, "portal", -8.0, 0.8)
	_tw = create_tween(); _tw.tween_property(bk, "modulate:a", 1.0, 0.5); _tw.tween_property(ttl, "modulate:a", 1.0, 0.4); _tw.parallel().tween_property(sub, "modulate:a", 1.0, 0.6)
var _bt := 0.0
func _sky() -> void:
	var s := bk.size; var P: Dictionary = NavTerm.PL[tl["z"]]; var q0 := NavTerm.space(P["n"]); var w := float(q0["w"]); var h := float(q0["h"]); var d := minf(s.x, s.y) * 0.62 + _bt * 3.0; var i := int(_bt * 7.0) % int(q0["frames"]); var c := Vector2(s.x * 0.5, s.y * 0.40)
	bk.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.014, 0.03)); bk.draw_texture_rect(load("res://assets/ship/space/nebula.png"), Rect2(-s * 0.1 + Vector2(sin(_bt * 0.05) * 20.0, 0), s * 1.25), false, Color(1, 1, 1, 0.55))
	for k in 120: var sx := fposmod(sin(k * 12.9898) * 43758.5453, 1.0); var sy := fposmod(sin(k * 78.233) * 24634.6345, 1.0); var r := 1.0 + fposmod(k * 0.37, 1.4); bk.draw_rect(Rect2(fposmod(sx * s.x - _bt * r * 5.0, s.x), sy * s.y, r, r), Color(0.8, 0.92, 1, 0.45 + 0.35 * sin(_bt * 1.6 + k)))
	var dk := Vector2(w, h) / h * d; bk.draw_circle(c, d * 0.56, Color(P["alt"], 0.07)); bk.draw_circle(c, d * 0.52, Color(P["alt"], 0.09)); bk.draw_texture_rect_region(q0["tex"], Rect2(c - dk / 2.0, dk), Rect2((i % int(q0["cols"])) * w, (i / int(q0["cols"])) * h, w, h), P["tint"])
var _was := true
func _adv() -> void:
	si += 1; _hold = 0.0; ttl.visible = false; sub.visible = false; _skip.visible = true
	if si >= sc.size(): _end(); return
	if sc[si][0] == "#":   # rótulo del final
		card.visible = false; cur = []; ttl.text = sc[si][1]; sub.text = sc[si][2]; ttl.visible = true; sub.visible = true; ttl.modulate.a = 1.0; sub.modulate.a = 1.0; tx.text = ttl.text; tx.visible_characters = tx.text.length(); Sfx.play(self, "gana", -6.0); return
	if sc[si][0] == "?": _ask(sc[si][1]); return
	_h.text = "%s · Continuar" % ("Toca la pantalla" if DisplayServer.is_touchscreen_available() else Pad.k("E")); _h.visible = true; _show(sc[si])
## Decisión: la pregunta en la ficha y un botón por opción. No se puede saltar.
var opts: VBoxContainer; var asking := false
func _ask(id: String) -> void:
	var a: Dictionary = Story.ASK[id]; asking = true; _show([a["who"], a["q"], 3]); _skip.visible = false; _h.visible = false
	opts = VBoxContainer.new(); opts.add_theme_constant_override("separation", 10); root.add_child(opts); var s := root.get_viewport_rect().size; var w := minf(680.0, s.x - 40.0)
	for i in a["a"].size():
		var o: Dictionary = a["a"][i]; var b := UiKit.button(opts, "", Vector2(w, 74), pick_opt.bind(id, i)); b.set_meta("i", i); var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 0); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v)
		for q in [[o["t"], 18, Color.WHITE, true], [o["s"] if o.has("s") else "%s te ayudará en %s · %s" % [Radio.WHO[Aid.DEF[o["h"]]["who"]][0], Items.nice(Story.place(a["z"])), Aid.DEF[o["h"]]["n"]], 13, WHO[Aid.DEF[o["h"]]["who"]][1] if o.has("h") else Color(1, 0.86, 0.5), false]]: var l := Term.lab(v, q[0], q[1], q[2], q[3]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opts.position = Vector2((s.x - w) / 2.0, s.y - 176.0 - 84.0 * a["a"].size()).floor(); opts.modulate.a = 0.0; create_tween().tween_property(opts, "modulate:a", 1.0, 0.35)
	if Pad.on or not DisplayServer.is_touchscreen_available(): (opts.get_child(0) as Button).grab_focus()
func pick_opt(id: String, i: int) -> void:
	if not asking or _hold < 0.4: return
	asking = false; opts.queue_free(); opts = null; Story.choose(id, i); sc = sc.slice(0, si + 1) + Story.reply(id); Sfx.play(self, "ui_ok", -6.0); _was = true; _adv()
func _end() -> void:
	if not on or asking: return
	for i in range(si + 1, sc.size()): if sc[i][0] == "?": si = i - 1; _was = true; _adv(); return   # saltar lleva a la decisión
	on = false; cur = []; card.visible = false; if _tw: _tw.kill()
	for n: Control in [top, bot, ttl, sub, _skip, _h]: n.visible = false
	g.ui.visible = true
	if is_instance_valid(boss) and boss.st == Enemy.St.IDLE: boss._set_state(Enemy.St.ALERT)
	if tl.is_empty() and is_instance_valid(g.cam): g.cam.position = _cam0; g.cam.process_mode = Node.PROCESS_MODE_INHERIT
	if bk: bk.visible = false
	tl = {}
	if g.menu == null: get_tree().paused = false
	if done.is_valid(): done.call()
