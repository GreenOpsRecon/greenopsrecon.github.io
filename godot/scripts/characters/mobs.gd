class_name Mobs
extends RefCounted
## Criaturas propias de las zonas 2-6 (modelos y clips: tools/objfactory/mobs.py). Las misiones piden un ROL (alien = cuerpo a cuerpo, mech = tirador, golem = pesado)
## y cada zona lo convierte en su especie: Enemy.setup -> Mobs.pick(). La zona 1 conserva los tres tipos de la Colmena.
const BY_ZONE := {1: {"alien": "mantis", "mech": "mush", "golem": "boar"}, 2: {"alien": "worm", "mech": "anub", "golem": "scarab"}, 3: {"alien": "wolf", "mech": "wisp", "golem": "yeti"},
	4: {"alien": "salam", "mech": "boiler", "golem": "tort"}, 5: {"alien": "manta", "mech": "eye", "golem": "astro"}}
## Ficha: papel, botín propio [material, probabilidad], texto del códice y diferencias con los ataques base de su rol (BASE). `atk` sustituye o añade ataques.
const T := {
	"mantis": {"name": "Mantis de Zarza", "role": "alien", "hp": 68.0, "speed": 4.6, "aggro": 11.0, "dmg": 12.0, "h": 1.8, "walk": 1.7, "run": 2.5, "col": Color(0.6, 1, 0.35), "drop": ["Resina Antigua", 0.35], "d": "Espera quieta entre las hojas y ataca con dos tajos seguidos. Si la ves plegar los brazos, apártate.",
		"atk": {"claw": {"adv": [0.34, 0.56, 10.0]}, "claw2": {"adv": [0.34, 0.56, 10.0], "dur": 0.85}}},
	"mush": {"name": "Escupesporas", "role": "mech", "hp": 92.0, "speed": 2.7, "aggro": 12.0, "dmg": 10.0, "h": 1.85, "walk": 1.0, "run": 1.2, "col": Color(0.65, 1, 0.4), "drop": ["Espora Urticante", 0.4], "d": "Lanza nubes de esporas que se quedan flotando. No te pares dentro.",
		"atk": {"shoot": {"ev": [{"t": 0.42, "k": "rain", "n": 2, "r": 1.7, "m": 0.9, "linger": 2.6}], "cd": 3.0}}},
	"boar": {"name": "Jabalí de Espino", "role": "golem", "hp": 290.0, "speed": 2.6, "aggro": 11.0, "dmg": 19.0, "h": 1.6, "walk": 2.0, "run": 2.4, "col": Color(0.6, 1, 0.4), "drop": ["Colmillo de Espino", 0.5], "d": "Una tonelada de músculo, musgo y mal genio. Embiste en línea recta: hazte a un lado.",
		"atk": {"charge": {"clip": "swipe", "dur": 1.5, "ev": [{"t": 0.56, "k": "melee", "reach": 1.2, "r": 2.3, "m": 1.4}], "adv": [0.24, 0.58, 15.0], "far": 10.0, "cd": 5.0, "track": 0.24}, "cannon": {"ev": [{"t": 0.5, "k": "fan", "n": 4, "spread": 0.7, "m": 0.6}], "cd": 5.0, "bsize": 1.5}}},
	"worm": {"name": "Gusano de Duna", "role": "alien", "hp": 74.0, "speed": 4.3, "aggro": 11.0, "dmg": 13.0, "h": 1.8, "walk": 1.8, "run": 2.4, "col": Color(1, 0.7, 0.3), "drop": ["Caparazón de Arena", 0.35], "d": "Nada bajo la arena y sale justo donde estás. El suelo tiembla un instante antes.",
		"atk": {"pounce": {"far": 10.0, "cd": 3.4}}},
	"anub": {"name": "Centinela Funerario", "role": "mech", "hp": 98.0, "speed": 3.0, "aggro": 13.0, "dmg": 11.0, "h": 1.75, "walk": 1.6, "run": 2.0, "col": Color(0.25, 1, 0.9), "drop": ["Lámina Ceremonial", 0.4], "d": "Estatua de guardia con un báculo que traza rayos en el suelo. Se mueve solo cuando le conviene.",
		"atk": {"ray": {"clip": "shoot", "ev": [{"t": 0.36, "k": "beams", "n": 1, "len": 11.0, "m": 1.3, "aim": true}], "far": 11.0, "cd": 5.5, "track": 0.34}}},
	"scarab": {"name": "Escarabajo Solar", "role": "golem", "hp": 300.0, "speed": 2.2, "aggro": 11.0, "dmg": 20.0, "h": 1.6, "walk": 1.8, "run": 2.0, "armor": 0.65, "col": Color(1, 0.8, 0.3), "drop": ["Élitro Solar", 0.5], "d": "Su caparazón guarda el sol del mediodía y lo devuelve en abanico cuando abre los élitros.",
		"atk": {"cannon": {"ev": [{"t": 0.5, "k": "fan", "n": 5, "spread": 0.9, "m": 0.7}], "bsize": 1.8, "bspd": 10.0}}},
	"wolf": {"name": "Lobo de Escarcha", "role": "alien", "hp": 66.0, "speed": 5.1, "aggro": 13.0, "dmg": 12.0, "h": 1.85, "walk": 1.5, "run": 2.6, "col": Color(0.5, 0.92, 1), "drop": ["Tendón Glacial", 0.35], "d": "Caza en manada y muerde a la carrera. Su aliento ralentiza.",
		"atk": {"pounce": {"far": 9.0, "cd": 3.0}, "claw": {"adv": [0.34, 0.56, 10.0]}}},
	"wisp": {"name": "Vigía Boreal", "role": "mech", "hp": 84.0, "speed": 3.6, "aggro": 13.0, "dmg": 10.0, "h": 1.85, "walk": 2.0, "run": 2.4, "col": Color(0.5, 1, 0.9), "drop": ["Alma de Escarcha", 0.4], "d": "Una máscara de hielo con seis esquirlas en órbita. Cuando se alinean, dispara en abanico.",
		"atk": {"shoot": {"ev": [{"t": 0.36, "k": "fan", "n": 3, "spread": 0.5, "m": 0.6}, {"t": 0.6, "k": "fan", "n": 3, "spread": 0.8, "m": 0.6}], "bsize": 1.2, "cd": 2.9}}},
	"yeti": {"name": "Yeti Glacial", "role": "golem", "hp": 330.0, "speed": 2.4, "aggro": 11.0, "dmg": 22.0, "h": 1.65, "walk": 1.9, "run": 2.2, "col": Color(0.6, 0.93, 1), "drop": ["Pelaje Boreal", 0.5], "d": "Golpea el hielo con los dos puños y lo agrieta en línea hacia ti. También ruge, y su rugido congela.",
		"atk": {"smash": {"ev": [{"t": 0.58, "k": "land", "reach": 1.6, "r": 3.2, "m": 1.4}, {"t": 0.62, "k": "beams", "n": 3, "len": 7.0, "m": 0.7, "aim": true, "spread": 0.9}]}, "cannon": {"ev": [{"t": 0.46, "k": "fan", "n": 3, "spread": 0.6, "m": 0.5}, {"t": 0.54, "k": "fan", "n": 3, "spread": 0.6, "m": 0.5}, {"t": 0.62, "k": "fan", "n": 3, "spread": 0.6, "m": 0.5}], "far": 8.0, "bsize": 1.4}}},
	"salam": {"name": "Salamandra de Brasa", "role": "alien", "hp": 72.0, "speed": 4.5, "aggro": 11.0, "dmg": 12.0, "h": 1.9, "walk": 1.4, "run": 2.0, "col": Color(1, 0.55, 0.15), "drop": ["Escoria Viva", 0.35], "d": "Corre pegada al suelo con el lomo en llamas y escupe brasas antes de saltar.",
		"atk": {"spit": {"clip": "claw2", "ev": [{"t": 0.5, "k": "fan", "n": 3, "spread": 0.45, "m": 0.6}], "far": 8.0, "cd": 4.5, "track": 0.45, "bsize": 1.3, "bspd": 11.0}}},
	"boiler": {"name": "Caldera Andante", "role": "mech", "hp": 112.0, "speed": 2.6, "aggro": 13.0, "dmg": 12.0, "h": 1.8, "walk": 1.4, "run": 1.7, "col": Color(1, 0.6, 0.2), "drop": ["Válvula Candente", 0.4], "d": "Horno con patas. Lanza carbones en parábola que siguen ardiendo donde caen.",
		"atk": {"shoot": {"ev": [{"t": 0.36, "k": "rain", "n": 1, "r": 1.7, "m": 1.0, "linger": 2.2}, {"t": 0.62, "k": "rain", "n": 2, "r": 1.6, "m": 0.9}], "cd": 3.4}}},
	"tort": {"name": "Tortuga Volcán", "role": "golem", "hp": 380.0, "speed": 1.8, "aggro": 11.0, "dmg": 22.0, "h": 1.6, "walk": 1.4, "run": 1.5, "armor": 0.75, "col": Color(1, 0.5, 0.15), "drop": ["Caparazón Volcánico", 0.5], "d": "Lleva un volcán a cuestas. Lenta, pero su erupción cubre el suelo de lava.",
		"atk": {"cannon": {"ev": [{"t": 0.48, "k": "rain", "n": 4, "r": 1.8, "m": 1.0, "linger": 3.0}], "far": 14.0, "cd": 5.5}}},
	"manta": {"name": "Manta del Vacío", "role": "alien", "hp": 70.0, "speed": 5.0, "aggro": 13.0, "dmg": 13.0, "h": 1.9, "walk": 2.4, "run": 3.0, "col": Color(0.55, 0.9, 1), "drop": ["Pluma Astral", 0.35], "d": "Planea en círculos entre las islas y cae en picado. Su cola corta el aire.",
		"atk": {"pounce": {"far": 11.0, "cd": 3.0}}},
	"eye": {"name": "Ojo Prismático", "role": "mech", "hp": 90.0, "speed": 3.4, "aggro": 15.0, "dmg": 11.0, "h": 1.8, "walk": 2.0, "run": 2.4, "col": Color(0.55, 0.95, 1), "drop": ["Iris Prismático", 0.4], "d": "Descompone la luz en tres rayos. Si la pupila se cierra, ya te ha elegido.",
		"atk": {"ray": {"clip": "shoot", "ev": [{"t": 0.36, "k": "beams", "n": 3, "len": 12.0, "m": 1.1, "aim": true, "spread": 1.0}], "far": 12.0, "cd": 5.0, "track": 0.34}}},
	"astro": {"name": "Coloso Celeste", "role": "golem", "hp": 330.0, "speed": 2.3, "aggro": 12.0, "dmg": 22.0, "h": 1.6, "walk": 1.8, "run": 2.0, "col": Color(1, 0.65, 0.95), "drop": ["Fragmento Celeste", 0.5], "d": "Mármol que nadie sujeta: la estrella del pecho mantiene unidas las piezas.",
		"atk": {"smash": {"ev": [{"t": 0.58, "k": "land", "reach": 1.6, "r": 3.2, "m": 1.4}, {"t": 0.61, "k": "nova", "n": 6, "m": 0.5}], "bsize": 1.6, "bspd": 7.0}, "cannon": {"bsize": 2.6, "bspd": 14.0}}},
}
## Ataques base por rol. w = se sortea de cerca · far = distancia máxima a la que se usa de lejos.
const BASE := {
	"alien": {"claw": {"clip": "claw", "ev": [{"t": 0.5, "k": "melee", "reach": 1.3, "r": 1.9, "m": 1.0}], "adv": [0.36, 0.56, 8.0], "cd": 0.5, "track": 0.5, "w": 0.55, "then": "claw2"},
		"claw2": {"clip": "claw2", "ev": [{"t": 0.5, "k": "melee", "reach": 1.3, "r": 1.9, "m": 0.8}], "adv": [0.36, 0.58, 7.0], "cd": 0.5, "track": 0.5, "w": 0.45},
		"pounce": {"clip": "pounce", "ev": [{"t": 0.72, "k": "land", "r": 2.2, "m": 1.4}], "jump": [0.28, 0.7], "far": 8.0, "cd": 4.0, "track": 0.26}},
	"mech": {"shoot": {"clip": "shoot", "ev": [{"t": 0.36, "k": "shot", "m": 0.8}, {"t": 0.5, "k": "shot", "m": 0.8}, {"t": 0.64, "k": "shot", "m": 0.8}], "far": 11.0, "cd": 2.6, "track": 0.34, "bsize": 1.3, "bspd": 13.0},
		"punch": {"clip": "punch", "ev": [{"t": 0.5, "k": "melee", "reach": 1.2, "r": 1.7, "m": 1.1}], "adv": [0.36, 0.54, 7.0], "w": 1.0, "cd": 0.9, "track": 0.45}},
	"golem": {"swipe": {"clip": "swipe", "ev": [{"t": 0.52, "k": "melee", "reach": 1.7, "r": 2.5, "m": 1.0}], "adv": [0.45, 0.62, 4.0], "w": 0.6, "cd": 0.8, "track": 0.5},
		"smash": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "reach": 1.6, "r": 3.4, "m": 1.5}], "adv": [0.45, 0.6, 3.0], "w": 0.4, "cd": 2.0, "track": 0.5},
		"cannon": {"clip": "cannon", "ev": [{"t": 0.5, "k": "shot", "m": 1.3}], "far": 13.0, "cd": 3.2, "track": 0.48, "bsize": 2.3, "bspd": 12.0}}}
## Ataques que gana cualquiera de ellos (o de los tipos de la zona 1) cuando es GUARDIÁN: rugido con anillo de proyectiles, lluvia y abanico. ph = fase mínima.
const GUARD := {
	"alien": {"g_rain": {"clip": "alert", "ev": [{"t": 0.5, "k": "rain", "n": 5, "r": 2.1, "m": 1.0}], "far": 15.0, "cd": 6.0, "track": 0.4}, "g_nova": {"clip": "alert", "ev": [{"t": 0.55, "k": "nova", "n": 10, "m": 0.7}], "far": 14.0, "w": 0.3, "ph": 2, "cd": 7.0, "track": 0.4, "bsize": 1.8, "bspd": 8.0}},
	"mech": {"g_fan": {"clip": "shoot", "ev": [{"t": 0.36, "k": "fan", "n": 5, "spread": 1.1, "m": 0.6}, {"t": 0.62, "k": "fan", "n": 6, "spread": 1.4, "m": 0.6}], "far": 13.0, "cd": 4.5, "track": 0.34, "bsize": 1.6, "bspd": 9.0}, "g_nova": {"clip": "shoot", "ev": [{"t": 0.42, "k": "nova", "n": 12, "m": 0.7}], "far": 14.0, "w": 0.5, "ph": 2, "cd": 6.0, "track": 0.3, "bsize": 1.8, "bspd": 7.5}},
	"golem": {"g_line": {"clip": "smash", "ev": [{"t": 0.58, "k": "rain", "n": 7, "r": 1.9, "m": 1.1, "line": true}], "far": 15.0, "cd": 5.5, "track": 0.5}, "g_nova": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "reach": 0.5, "r": 3.6, "m": 1.3}, {"t": 0.62, "k": "nova", "n": 10, "m": 0.6}], "w": 0.35, "ph": 2, "cd": 6.0, "track": 0.5, "bsize": 2.0, "bspd": 7.5}}}
## Guardianes con cuerpo propio: el de la última mazmorra de cada planeta (tools/objfactory/mobs.py, rol "guard"). Mismo formato que los jefes de Enemy.DEF; cada uno tiene su manera de pelear.
const GK := {
	"fund": {"name": "Fundidor Ígneo", "hp": 280.0, "speed": 2.2, "aggro": 14.0, "dmg": 20.0, "h": 1.6, "walk": 1.9, "run": 1.9, "armor": 0.75, "fam": "golem", "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.52, "k": "melee", "reach": 1.9, "r": 2.8, "m": 1.0}], "adv": [0.36, 0.56, 5.0], "w": 0.6, "cd": 0.9, "track": 0.45},
		"hammer": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "reach": 1.9, "r": 3.2, "m": 1.5}, {"t": 0.64, "k": "rain", "n": 5, "r": 1.6, "m": 0.9, "line": true}], "adv": [0.42, 0.56, 3.0], "w": 0.4, "cd": 2.4, "track": 0.48, "col": Color(1, 0.55, 0.15)},
		"pour": {"clip": "cannon", "ev": [{"t": 0.5, "k": "rain", "n": 3, "r": 2.1, "m": 1.0, "linger": 4.0}], "far": 14.0, "cd": 5.5, "track": 0.45, "col": Color(1, 0.6, 0.15)},
		"embers": {"clip": "cannon", "ev": [{"t": 0.44, "k": "fan", "n": 4, "spread": 0.8, "m": 0.55}, {"t": 0.6, "k": "fan", "n": 5, "spread": 1.2, "m": 0.55}], "far": 13.0, "ph": 2, "cd": 5.0, "track": 0.42, "col": Color(1, 0.7, 0.25), "bsize": 1.6, "bspd": 9.0}}},
	"ent": {"name": "Ent Profanado", "hp": 300.0, "speed": 2.1, "aggro": 14.0, "dmg": 20.0, "h": 1.6, "walk": 1.6, "run": 1.6, "armor": 0.75, "fam": "golem", "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.52, "k": "melee", "reach": 2.2, "r": 3.1, "m": 1.0}], "adv": [0.38, 0.56, 4.0], "w": 0.55, "cd": 0.9, "track": 0.45},
		"roots": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "reach": 1.4, "r": 2.8, "m": 1.3}, {"t": 0.63, "k": "beams", "n": 5, "len": 9.0, "m": 0.9, "aim": true, "spread": 1.8}], "w": 0.45, "far": 9.0, "cd": 3.4, "track": 0.48, "col": Color(0.6, 1, 0.35)},
		"spores": {"clip": "cannon", "ev": [{"t": 0.48, "k": "rain", "n": 5, "r": 1.9, "m": 0.8, "linger": 3.5}], "far": 15.0, "cd": 6.0, "track": 0.4, "col": Color(0.75, 0.5, 0.95)},
		"seeds": {"clip": "cannon", "ev": [{"t": 0.42, "k": "nova", "n": 9, "m": 0.55}, {"t": 0.62, "k": "nova", "n": 9, "m": 0.55}], "far": 14.0, "ph": 2, "cd": 6.5, "track": 0.4, "col": Color(0.6, 1, 0.4), "bsize": 1.7, "bspd": 6.5}}},
	"rey": {"name": "Señor de las Aguas", "hp": 350.0, "speed": 2.9, "aggro": 15.0, "dmg": 22.0, "h": 1.55, "walk": 2.2, "run": 2.2, "armor": 0.65, "fam": "mech", "atk": {
		"trident": {"clip": "swipe", "ev": [{"t": 0.52, "k": "melee", "reach": 2.8, "r": 2.1, "m": 1.1}], "adv": [0.36, 0.56, 8.0], "w": 0.6, "cd": 0.8, "track": 0.46},
		"tide": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "reach": 1.4, "r": 2.9, "m": 1.3}, {"t": 0.62, "k": "nova", "n": 12, "m": 0.55}], "w": 0.4, "cd": 3.2, "track": 0.45, "col": Color(0.35, 0.95, 1), "bsize": 1.8, "bspd": 7.0},
		"geyser": {"clip": "cannon", "ev": [{"t": 0.44, "k": "rain", "n": 6, "r": 1.8, "m": 1.0, "line": true}, {"t": 0.62, "k": "rain", "n": 3, "r": 2.0, "m": 0.9}], "far": 15.0, "cd": 5.0, "track": 0.4, "col": Color(0.4, 0.95, 1)},
		"whirl": {"clip": "cannon", "dur": 2.0, "ev": [{"t": 0.30, "k": "spiral", "n": 3, "m": 0.5}, {"t": 0.36, "k": "spiral", "n": 3, "m": 0.5}, {"t": 0.42, "k": "spiral", "n": 3, "m": 0.5}, {"t": 0.48, "k": "spiral", "n": 3, "m": 0.5}, {"t": 0.54, "k": "spiral", "n": 3, "m": 0.5}, {"t": 0.60, "k": "spiral", "n": 3, "m": 0.5}, {"t": 0.66, "k": "spiral", "n": 3, "m": 0.5}], "far": 15.0, "ph": 2, "cd": 7.0, "track": 0.3, "col": Color(0.45, 1, 0.95), "bsize": 1.6, "bspd": 8.0}}},
	"campa": {"name": "Campanero de Hielo", "hp": 406.0, "speed": 2.2, "aggro": 15.0, "dmg": 24.0, "h": 1.6, "walk": 1.8, "run": 1.8, "armor": 0.8, "fam": "golem", "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.52, "k": "melee", "reach": 2.3, "r": 2.8, "m": 1.0}], "adv": [0.38, 0.56, 5.0], "w": 0.6, "cd": 0.9, "track": 0.45},
		"mace": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "reach": 2.0, "r": 3.6, "m": 1.5}, {"t": 0.64, "k": "beams", "n": 6, "len": 7.0, "m": 0.7}], "adv": [0.42, 0.56, 3.0], "w": 0.4, "cd": 2.6, "track": 0.48, "col": Color(0.55, 0.95, 1)},
		"toll": {"clip": "cannon", "dur": 1.8, "ev": [{"t": 0.3, "k": "nova", "n": 10, "m": 0.55}, {"t": 0.5, "k": "nova", "n": 12, "m": 0.55}, {"t": 0.7, "k": "nova", "n": 14, "m": 0.55}], "far": 15.0, "w": 0.2, "cd": 6.5, "track": 0.25, "col": Color(0.5, 1, 0.8), "bsize": 1.8, "bspd": 6.5},
		"icicles": {"clip": "cannon", "ev": [{"t": 0.42, "k": "rain", "n": 5, "r": 1.7, "m": 0.9}, {"t": 0.6, "k": "rain", "n": 6, "r": 1.7, "m": 0.9}], "far": 16.0, "ph": 2, "cd": 5.5, "track": 0.4, "col": Color(0.7, 0.95, 1)}}},
	"molde": {"name": "Molde 0003", "hp": 440.0, "speed": 3.4, "aggro": 16.0, "dmg": 26.0, "h": 1.5, "walk": 2.2, "run": 2.6, "armor": 0.6, "fam": "alien", "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.52, "k": "melee", "reach": 1.9, "r": 2.6, "m": 1.0}], "adv": [0.34, 0.56, 9.0], "w": 0.7, "cd": 0.6, "track": 0.46},
		"dash": {"clip": "swipe", "dur": 1.2, "ev": [{"t": 0.52, "k": "melee", "reach": 1.8, "r": 2.6, "m": 1.3}, {"t": 0.6, "k": "fan", "n": 3, "spread": 0.5, "m": 0.5}], "adv": [0.26, 0.54, 17.0], "far": 10.0, "cd": 4.0, "track": 0.26, "col": Color(1, 0.6, 0.2), "bsize": 1.5, "bspd": 10.0},
		"leap": {"clip": "smash", "ev": [{"t": 0.58, "k": "land", "r": 3.4, "m": 1.5}], "jump": [0.26, 0.57], "far": 11.0, "w": 0.3, "cd": 5.0, "track": 0.26},
		"cast": {"clip": "cannon", "ev": [{"t": 0.46, "k": "rain", "n": 4, "r": 1.9, "m": 1.0, "linger": 3.0}, {"t": 0.6, "k": "beams", "n": 4, "len": 10.0, "m": 0.9}], "far": 14.0, "ph": 2, "cd": 6.0, "track": 0.4, "col": Color(1, 0.5, 0.15)}}},
	"reloj": {"name": "Relojero Ciego", "hp": 500.0, "speed": 3.2, "aggro": 17.0, "dmg": 28.0, "h": 1.55, "walk": 2.4, "run": 2.4, "armor": 0.65, "fam": "mech", "atk": {
		"swipe": {"clip": "swipe", "ev": [{"t": 0.46, "k": "melee", "reach": 2.0, "r": 2.7, "m": 0.8}, {"t": 0.6, "k": "melee", "reach": 2.0, "r": 2.7, "m": 0.8}], "adv": [0.34, 0.6, 6.0], "w": 0.8, "cd": 0.7, "track": 0.42},
		"skip": {"clip": "swipe", "dur": 1.2, "ev": [{"t": 0.1, "k": "blink"}, {"t": 0.52, "k": "melee", "reach": 2.0, "r": 2.8, "m": 1.1}], "far": 17.0, "w": 0.25, "cd": 5.0, "track": 0.4},
		"hands": {"clip": "smash", "ev": [{"t": 0.5, "k": "beams", "n": 3, "len": 12.0, "m": 1.0}, {"t": 0.68, "k": "beams", "n": 6, "len": 12.0, "m": 0.9}], "far": 13.0, "w": 0.3, "cd": 5.5, "track": 0.3, "col": Color(0.65, 0.75, 1)},
		"hours": {"clip": "cannon", "ev": [{"t": 0.4, "k": "nova", "n": 12, "m": 0.5}, {"t": 0.58, "k": "rain", "n": 6, "r": 1.8, "m": 0.9}], "far": 16.0, "ph": 2, "cd": 6.5, "track": 0.35, "col": Color(1, 0.6, 0.9), "bsize": 1.7, "bspd": 7.0}}}}
static var _c := {}
static func has(k: String) -> bool: return T.has(k)
## Especie que ocupa un rol en una zona (los nombres que no son un rol se devuelven igual).
static func pick(role: String, zone: int) -> String: return BY_ZONE.get(zone, {}).get(role, role)
static func role_of(k: String) -> String: return T[k]["role"] if T.has(k) else (k if BASE.has(k) else "")
static func zone_of(k: String) -> int:
	for z in BY_ZONE: if k in BY_ZONE[z].values(): return z
	return 0
## Datos completos de una criatura con el formato de Enemy.DEF.
static func def(k: String) -> Dictionary:
	if _c.has(k): return _c[k]
	var t: Dictionary = T[k]; var d: Dictionary = t.duplicate(true); d["fam"] = t["role"]; var at: Dictionary = BASE[t["role"]].duplicate(true)
	for a in t["atk"]: at[a] = at.get(a, {}); at[a].merge(t["atk"][a], true)
	for a in at: if not at[a].has("col"): at[a]["col"] = t["col"]
	d["atk"] = at; d["near"] = 2.9 if t["role"] == "golem" else 2.2
	if not d.has("armor"): d["armor"] = 0.55 if t["role"] == "golem" else 0.0
	if t["role"] == "golem" and not d.has("light"): d["light"] = 0.62
	_c[k] = d; return d
## Versión guardián: vida, daño y armadura de jefe y los ataques de GUARD.
static func guardian(d0: Dictionary, role: String) -> Dictionary:
	var d := d0.duplicate(true); d["armor"] = maxf(0.6, float(d["armor"])); var c: Color = d.get("col", Color(1, 0.6, 0.3))
	for a in d["atk"]:   # los tipos de la zona 1 no traen peso ni alcance: se deducen
		var q: Dictionary = d["atk"][a]
		if not q.has("w") and not q.has("far"): q["far" if a in ["pounce", "shoot", "cannon"] else "w"] = 12.0 if a in ["pounce", "shoot", "cannon"] else 0.5
	for a in GUARD[role]: var g: Dictionary = GUARD[role][a].duplicate(true); g["col"] = c; d["atk"][a] = g
	return d
## Materiales que sueltan las criaturas nuevas: material -> especie.
static func dropper(m: String) -> String:
	for k in T: if T[k]["drop"][0] == m: return k
	return ""
