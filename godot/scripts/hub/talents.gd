class_name Talents
extends RefCounted
## Talentos por clase de arma: 3 caminos de 3 pasos que cambian CÓMO se pelea (la lógica de cada uno está en TalentFx, por su clave).
## Los pasos de un camino se abren en orden y cuestan 1, 2 y 3 puntos. Hay 9 como mucho: un camino entero y medio de otro. Se pueden reasignar gratis en la nave.
## Guardado: Profile.d["tal"] = {clase: [pasos del camino 1, del 2, del 3]}.
const NAME := {"sword": "Espadas", "pistol": "Pistolas", "scythe": "Guadañas", "spear": "Lanzas", "whip": "Látigos", "dagger": "Dagas"}
const COST := [1, 2, 3]; const MAX_PTS := 9
const DEF := {
	"sword": [
		{"n": "Duelista", "d": "Parar y responder.", "c": Color(1, 0.85, 0.42), "t": [
			["parrywave", "Filo de respuesta", "La ventana de la parada dura la mitad más y cada parada lanza una onda cortante.", "k_parry"],
			["parryreset", "Represalia", "Parar deja lista la habilidad al momento.", "k_rapido"],
			["filo", "Postura de acero", "Tras una parada, durante 5 s todos tus tajos lanzan una onda.", "k_echo"]]},
		{"n": "Tormenta", "d": "Combos largos que llenan la pantalla.", "c": Color(0.35, 0.9, 1), "t": [
			["finwave", "Filo viajero", "El último golpe del combo suelta una onda que atraviesa a los enemigos.", "k_cometa"],
			["skill2", "Doble tormenta", "La habilidad guarda dos usos.", "k_doble"],
			["orbit", "Ejército de filos", "Cada 12 enemigos golpeados, cuatro espadas de luz giran a tu alrededor durante 6 s.", "s_sword"]]},
		{"n": "Cometa", "d": "Pelear desde el aire.", "c": Color(0.7, 0.6, 1), "t": [
			["airpull", "Caída imantada", "El golpe aéreo arrastra a los enemigos cercanos al centro.", "k_pull"],
			["bounce", "Rebote", "Al caer sales disparado hacia arriba: puedes encadenar hasta tres golpes aéreos.", "k_rebote"],
			["airfissure", "Meteoro", "El golpe aéreo abre grietas en cuatro direcciones que lanzan por los aires.", "k_quake"]]}],
	"pistol": [
		{"n": "Artillero", "d": "El megadisparo manda.", "c": Color(1, 0.65, 0.3), "t": [
			["movecharge", "Carga en marcha", "Cargas el megadisparo sin apenas frenar.", "k_marcha"],
			["chgfield", "Rastro ardiente", "El megadisparo deja el suelo en llamas durante 4 s.", "k_field"],
			["echochg", "Doble descarga", "El megadisparo sale dos veces.", "k_twice"]]},
		{"n": "Pistolero", "d": "Esquivar es atacar.", "c": Color(0.35, 0.9, 1), "t": [
			["dodgeshot", "Fuego en rodada", "Al esquivar disparas tres veces al enemigo más cercano.", "a_dodge"],
			["pierce", "Balas de estela", "Durante 2 s después de esquivar, tus disparos atraviesan a los enemigos.", "k_echo"],
			["gunkata", "Danza de plomo", "La esquiva perfecta dispara en todas direcciones.", "s_pistol"]]},
		{"n": "Ingeniero", "d": "Que trabajen las máquinas.", "c": Color(0.5, 1, 0.55), "t": [
			["ricochet", "Rebote inteligente", "Los disparos que aciertan saltan a otro enemigo cercano.", "k_rebote"],
			["turret", "Torreta", "La habilidad deja una torreta que dispara durante 8 s.", "k_torreta"],
			["turret2", "Batería", "Puedes tener dos torretas, y explotan al agotarse.", "k_doble"]]}],
	"scythe": [
		{"n": "Segador", "d": "Las almas pelean por ti.", "c": Color(0.45, 0.95, 1), "t": [
			["soul", "Cosecha de almas", "Cada baja libera un alma que persigue al enemigo más cercano.", "k_alma"],
			["chgheal", "Festín", "El golpe cargado te cura por cada enemigo que toca.", "m_leech"],
			["moon", "Luna de sangre", "Al bajar del 30 % de vida, 6 s de furia: no te pueden dar en el primero y todos tus golpes curan. Una vez cada 45 s.", "k_luna"]]},
		{"n": "Vórtice", "d": "Juntarlos y segar.", "c": Color(0.75, 0.55, 1), "t": [
			["skillpull", "Gravedad", "La habilidad atrae a los enemigos hacia ti.", "k_pull"],
			["chgwell", "Pozo oscuro", "El golpe cargado abre un pozo que atrae, frena y daña durante 4 s.", "k_field"],
			["boomer", "Luna de ida y vuelta", "La onda de la habilidad regresa a tus manos y vuelve a cortar.", "k_twice"]]},
		{"n": "Espectro", "d": "Atravesar el combate.", "c": Color(0.5, 0.7, 1), "t": [
			["dodgecut", "Paso umbral", "Al esquivar cortas todo lo que atraviesas.", "k_velo"],
			["perfsoul", "Deuda de almas", "La esquiva perfecta invoca tres almas vengativas.", "k_alma"],
			["echo", "Siega fantasma", "Los remates y el golpe cargado se repiten solos medio segundo después.", "k_clone"]]}],
	"spear": [
		{"n": "Vanguardia", "d": "Una línea que nadie cruza.", "c": Color(0.35, 1, 0.86), "t": [
			["finwave", "Punta de luz", "El último golpe del combo dispara una lanza de energía.", "k_punta"],
			["chgstun", "Empalar", "El golpe cargado deja aturdidos a los enemigos que no son jefes.", "k_atar"],
			["chgfissure", "Muro de lanzas", "El golpe cargado hace brotar una hilera de lanzas del suelo.", "s_spear"]]},
		{"n": "Dragón", "d": "Saltar, y volver a saltar.", "c": Color(1, 0.7, 0.35), "t": [
			["djump", "Doble salto", "Puedes saltar otra vez en el aire.", "k_vuelo"],
			["airline", "Lluvia de lanzas", "El golpe aéreo clava una hilera de lanzas delante de ti.", "k_caida"],
			["airstorm", "Ira del dragón", "El golpe aéreo hace caer un rayo sobre cada enemigo cercano.", "k_tormenta"]]},
		{"n": "Tempestad", "d": "Controlar el terreno.", "c": Color(0.5, 0.75, 1), "t": [
			["skillfield", "Pararrayos", "La habilidad deja un campo eléctrico durante 5 s.", "k_field"],
			["parrychain", "Respuesta galvánica", "Parar descarga un rayo sobre todos los enemigos cercanos y los aturde.", "k_parry"],
			["storm", "Tormenta errante", "Tras la habilidad, una tormenta te acompaña 8 s y fulmina a quien se acerque.", "k_tormenta"]]}],
	"whip": [
		{"n": "Domador", "d": "Traerlos hacia ti.", "c": Color(1, 0.8, 0.4), "t": [
			["chgpull", "Lazo", "El golpe cargado arrastra a los enemigos hasta ti.", "k_lazo"],
			["bind", "Atadura", "Los que arrastras quedan atados: no se mueven durante 1,4 s.", "k_atar"],
			["knot", "Nudo explosivo", "Poco después de arrastrarlos, el nudo estalla.", "k_aire"]]},
		{"n": "Compás", "d": "No perder el ritmo.", "c": Color(1, 0.5, 0.8), "t": [
			["tempo", "Ritmo", "Cada golpe que acierta sube el ritmo (hasta 10) y acelera tus ataques. Se pierde si te dan o si paras 3 s.", "k_ritmo"],
			["temporing", "Contratiempo", "Con el ritmo al máximo, el último golpe del combo lanza ondas en círculo.", "k_echo"],
			["tempofree", "Crescendo", "Con el ritmo al máximo, la habilidad no gasta recarga (consume el ritmo).", "k_reloj"]]},
		{"n": "Ponzoña", "d": "Que caigan solos.", "c": Color(0.55, 1, 0.4), "t": [
			["finpoison", "Piel tóxica", "El último golpe del combo envenena durante 5 s.", "k_veneno"],
			["contagion", "Contagio", "Un enemigo que muere envenenado contagia a los de alrededor.", "k_plaga"],
			["dodgecloud", "Nube tóxica", "Al esquivar dejas una nube de veneno.", "k_field"]]}],
	"dagger": [
		{"n": "Asesino", "d": "Por la espalda.", "c": Color(1, 0.45, 0.45), "t": [
			["backstab", "Puñalada", "Los golpes por la espalda hacen un 60 % más de daño.", "k_espalda"],
			["blinkback", "Paso sombrío", "La esquiva perfecta te lleva a la espalda del atacante.", "k_velo"],
			["killreset", "Cadena mortal", "Cada baja recarga la esquiva y quita 2 s a la habilidad.", "k_rapido"]]},
		{"n": "Ilusionista", "d": "Nunca donde creen.", "c": Color(0.4, 0.95, 1), "t": [
			["clone", "Señuelo", "Al esquivar dejas una copia que atrae a los enemigos durante 2,5 s.", "k_clone"],
			["cloneboom", "Copia inestable", "La copia estalla al desaparecer.", "k_aire"],
			["echo", "Danza doble", "Una sombra repite tus remates y tus golpes cargados.", "k_twice"]]},
		{"n": "Plaga", "d": "Tocar y dejar que actúe.", "c": Color(0.55, 1, 0.4), "t": [
			["finpoison", "Filos tóxicos", "El último golpe del combo envenena durante 5 s.", "k_veneno"],
			["contagion", "Contagio", "Un enemigo que muere envenenado contagia a los de alrededor.", "k_plaga"],
			["skillcloud", "Niebla mortal", "La habilidad deja una nube de veneno durante 5 s.", "k_field"]]}]}

## Armas raras que transforman un talento de su clase: arma -> [clave, nombre, qué cambia]. Sin tenerlo aprendido, el arma ya lo lleva puesto en su versión normal; aprendido, pasa a la transformada (TalentFx.mut).
const RES := {
	"sword_nebula": ["orbit", "Enjambre nebular", "Las espadas aparecen cada 8 golpes y, al terminar, salen disparadas contra los enemigos."],
	"sword_seraph": ["filo", "Juicio en pie", "La esquiva perfecta también activa la postura, y cada tajo suelta tres ondas en abanico."],
	"pistol_king": ["turret", "Guardia real", "La torreta se despega del suelo y te sigue."],
	"pistol_magma": ["chgfield", "Erupción", "El rastro ardiente estalla al apagarse y lanza a los enemigos por los aires."],
	"scythe_root": ["soul", "Almas de savia", "Cada alma que alcanza a un enemigo te cura un 3 % de vida."],
	"scythe_halo": ["echo", "Halo partido", "El eco golpea dos veces, y la segunda en círculo a tu alrededor."],
	"spear_levi": ["storm", "Marea negra", "La tormenta que te acompaña arrastra a los enemigos y los congela."],
	"spear_wing": ["djump", "Siete alas", "Un tercer salto, y cada salto en el aire deja caer un rayo debajo de ti."],
	"whip_scorp": ["finpoison", "Aguijón", "El golpe cargado hace estallar el veneno de los envenenados."],
	"whip_spore": ["contagion", "Micelio", "Quien muere envenenado deja además una nube de esporas durante 5 s."],
	"dagger_queen": ["clone", "Reina doble", "El señuelo también pelea: apuñala a todo el que se le acerca."],
	"dagger_chrono": ["killreset", "Contratiempo", "Cada baja congela casi del todo a los enemigos cercanos durante 1,5 s."]}
## Datos del talento por su clave: [clave, nombre, descripción, icono] ([] si no es de la clase).
static func step(cls: String, k: String) -> Array:
	for w in DEF.get(cls, []): for t in w["t"]: if t[0] == k: return t
	return []
static func knows(cls: String, k: String) -> bool: return active(cls).has(k)
## Texto para las fichas: qué talento toca el arma y en qué estado está ("" = no toca ninguno).
static func res_txt(wid: String) -> String:
	if not RES.has(wid): return ""
	var r: Array = RES[wid]; var cls := WeaponDefs.cls_of(wid); var t := step(cls, r[0])
	return "RESONANCIA · %s\nTrae puesto el talento «%s»: %s\n%s «%s»: %s" % [r[1], t[1], t[2], "✔ Lo tienes aprendido, así que ahora es" if knows(cls, r[0]) else "Si además lo aprendes, se convierte en", r[1], r[2]]

static func res_short(wid: String) -> String: return "" if not RES.has(wid) else " Resonancia: trae el talento «%s» y, si lo aprendes, lo convierte en «%s»." % [step(WeaponDefs.cls_of(wid), RES[wid][0])[1], RES[wid][1]]
static func got(cls: String) -> Array:
	Profile.load_p(); var a: Array = Profile.d["tal"].get(cls, [0, 0, 0]); return a.map(func(x): return clampi(int(x), 0, 3)) if a.size() == 3 else [0, 0, 0]
## Rango de la clase: suma la experiencia de todas sus armas.
static func xp(cls: String) -> int: Profile.load_p(); return Profile.d["wxp"].keys().reduce(func(a, id): return a + (int(Profile.d["wxp"][id]) if not Arsenal.SUITS.has(id) and WeaponDefs.cls_of(id) == cls else 0), 0)
static func rank(cls: String) -> int: return mini(7, int(sqrt(xp(cls) / 60.0)))
static func points(cls: String) -> int: return MAX_PTS if Profile.test() else rank(cls) + (1 if Profile.level() >= 10 else 0) + (1 if Profile.level() >= 20 else 0)
static func spent(cls: String) -> int: return got(cls).reduce(func(a, n): return a + [0, 1, 3, 6][n], 0)
static func avail(cls: String) -> int: return maxi(0, points(cls) - spent(cls))
static func can(cls: String, path: int) -> bool: var n: int = got(cls)[path]; return n < 3 and avail(cls) >= COST[n]
static func buy(cls: String, path: int) -> bool:
	if not can(cls, path): return false
	var a := got(cls); a[path] += 1; Profile.d["tal"][cls] = a; Profile.save(); return true
static func reset(cls: String) -> void: Profile.d["tal"].erase(cls); Profile.save()
## Claves activas de la clase: {clave: true}.
static func active(cls: String) -> Dictionary:
	var o := {}
	if DEF.has(cls):
		var a := got(cls)
		for i in 3: for k in int(a[i]): o[DEF[cls][i]["t"][k][0]] = true
	return o
## Algún arma equipada tiene puntos para dar un paso.
static func pending() -> bool:
	for s in Arsenal.WSLOTS:
		var w: String = Arsenal.eq()[s]
		if w != "" and range(3).any(func(i): return can(WeaponDefs.cls_of(w), i)): return true
	return false
