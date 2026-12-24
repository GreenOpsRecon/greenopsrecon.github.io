class_name Crafting
extends RefCounted
## Recetas de la fundición y botín de materiales/planos. DATOS + reglas; la cola con tiempo está en hub/foundry.gd y el menú en ui/hub/foundry_term.gd.
## kind: weapon | gear | item (consumible) | comp (componente: va a los materiales). slot del equipo: coraza | arma (acople) | acc | traje | dron.
## rar = rareza (0-3) · time = segundos de fabricación (0 = al momento) · cr = créditos · bp = plano · lab = investigación · lvl = nivel · req = arma base.
## fx: mismas claves que los mods (dmg, hp, dr, spd, regen, crit, e_fuego…).
const WEAPONS := {"sword": "Espada de Plasma", "pistol": "Pistolas de Plasma", "scythe": "Guadaña del Eclipse", "spear": "Lanza del Eclipse", "whip": "Látigo de Plasma", "dagger": "Dagas Gemelas"}
const RECIPES := [
	{"id": "sword", "rar": 1, "time": 120, "cr": 300, "kind": "weapon", "name": "Espada de Plasma", "desc": "Desbloquea el arma en la Armería: cuerpo a cuerpo, combo de 5 golpes y carga giratoria.", "cost": {"Quitina Abisal": 6, "Resina Antigua": 4, "Componente Tecnológico": 3}, "bp": "Plano: Espada de Plasma"},
	{"id": "pistol", "rar": 1, "time": 120, "cr": 300, "kind": "weapon", "name": "Pistolas de Plasma", "desc": "Desbloquea el arma en la Armería: a distancia, disparos dobles, megadisparo y ráfaga 360°.", "cost": {"Componente Tecnológico": 6, "Icor Cristalizado": 4, "Quitina Abisal": 4}, "bp": "Plano: Pistolas de Plasma"},
	{"id": "scythe", "rar": 1, "time": 120, "cr": 300, "kind": "weapon", "name": "Guadaña del Eclipse", "desc": "Desbloquea el arma en la Armería: pesada a dos manos, arcos amplios y gran empuje.", "cost": {"Núcleo Biomecánico": 3, "Quitina Abisal": 6, "Fragmento de Cristal": 3, "Resina Antigua": 4}, "bp": "Plano: Guadaña del Eclipse"},
	{"id": "spear", "rar": 1, "time": 120, "cr": 300, "kind": "weapon", "name": "Lanza del Eclipse", "desc": "Desbloquea el arma en la Armería: estocadas de gran alcance y embestida cargada.", "cost": {"Núcleo Biomecánico": 2, "Fragmento de Cristal": 5, "Icor Cristalizado": 3}, "bp": "Plano: Lanza del Eclipse"},
	{"id": "whip", "rar": 1, "time": 120, "cr": 300, "kind": "weapon", "name": "Látigo de Plasma", "desc": "Desbloquea el arma en la Armería: chasquidos rápidos de largo alcance y barrido giratorio.", "cost": {"Quitina Abisal": 6, "Icor Cristalizado": 5, "Cristal de Éter": 1}, "bp": "Plano: Látigo de Plasma"},
	{"id": "dagger", "rar": 1, "time": 120, "cr": 300, "kind": "weapon", "name": "Dagas Gemelas", "desc": "Desbloquea el arma en la Armería: dos hojas veloces, combo acrobático de 5 golpes, torbellino cargado y ultimate de turbina.", "cost": {"Quitina Abisal": 6, "Icor Cristalizado": 3, "Componente Tecnológico": 4}, "bp": "Plano: Dagas Gemelas"},
	{"id": "dagger_umbra", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "dagger", "name": "Colmillos Umbra", "desc": "", "cost": {"Obsidiana Umbral": 4, "Ámbar de Colmena": 3, "Fragmento de Cristal": 4, "Sello de la Cripta": 1, "Fibra Umbral": 1}, "bp": "Plano: Colmillos Umbra"},
	{"id": "dagger_ember", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "dagger", "name": "Dagas Ígneas", "desc": "", "cost": {"Hierro Ígneo": 4, "Quitina Abisal": 4, "Resina Antigua": 4, "Corazón Fundido": 1, "Aleación Estelar": 1}, "bp": "Plano: Dagas Ígneas"},
	{"id": "dagger_frost", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "dagger", "name": "Dagas de Escarcha", "desc": "", "cost": {"Escarcha Eterna": 5, "Fragmento de Cristal": 5, "Corona de la Reina": 1, "Esquirla Glacial": 1, "Placa Criogénica": 1}, "bp": "Plano: Dagas de Escarcha"},
	{"id": "sword_solar", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "sword", "name": "Espada Solar", "desc": "", "cost": {"Hierro Ígneo": 5, "Quitina Abisal": 5, "Resina Antigua": 4, "Corazón Fundido": 1, "Aleación Estelar": 1}, "bp": "Plano: Espada Solar"},
	{"id": "sword_umbra", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "sword", "name": "Filo Umbral", "desc": "", "cost": {"Obsidiana Umbral": 5, "Corona de la Reina": 1, "Cristal de Éter": 3, "Sello de la Cripta": 1, "Fibra Umbral": 1}, "bp": "Plano: Filo Umbral"},
	{"id": "pistol_arc", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "pistol", "name": "Pistolas de Arco", "desc": "", "cost": {"Cuarzo Resonante": 5, "Componente Tecnológico": 6, "Icor Cristalizado": 3, "Prisma Resonante": 1, "Matriz Resonante": 1}, "bp": "Plano: Pistolas de Arco"},
	{"id": "pistol_inc", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "pistol", "name": "Pistolas Incendiarias", "desc": "", "cost": {"Hierro Ígneo": 4, "Componente Tecnológico": 5, "Resina Antigua": 4, "Corazón Fundido": 1, "Núcleo Tecnológico": 1}, "bp": "Plano: Pistolas Incendiarias"},
	{"id": "scythe_blood", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "scythe", "name": "Guadaña Sanguina", "desc": "", "cost": {"Ámbar de Colmena": 5, "Núcleo Biomecánico": 3, "Resina Antigua": 4, "Corona de la Reina": 1, "Glándula del Nido": 1, "Servomotor Biónico": 1}, "bp": "Plano: Guadaña Sanguina"},
	{"id": "scythe_void", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "scythe", "name": "Guadaña del Vacío", "desc": "", "cost": {"Obsidiana Umbral": 6, "Cristal de Éter": 4, "Corona de la Reina": 1, "Corazón de Raíz": 1, "Sello de la Cripta": 1, "Célula de Éter": 1}, "bp": "Plano: Guadaña del Vacío"},
	{"id": "spear_storm", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "spear", "name": "Lanza Tormenta", "desc": "", "cost": {"Cuarzo Resonante": 6, "Escarcha Eterna": 2, "Componente Tecnológico": 5, "Prisma Resonante": 1, "Aleación Estelar": 1}, "bp": "Plano: Lanza Tormenta"},
	{"id": "spear_thorn", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "spear", "name": "Lanza de Espinas", "desc": "", "cost": {"Savia Estelar": 5, "Quitina Abisal": 5, "Corazón de Raíz": 1, "Semilla Ancestral": 1, "Servomotor Biónico": 1}, "bp": "Plano: Lanza de Espinas"},
	{"id": "whip_venom", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "whip", "name": "Látigo Venenoso", "desc": "", "cost": {"Ámbar de Colmena": 4, "Savia Estelar": 3, "Icor Cristalizado": 4, "Glándula del Nido": 1, "Fibra Umbral": 1}, "bp": "Plano: Látigo Venenoso"},
	{"id": "whip_aurora", "rar": 2, "time": 420, "cr": 900, "kind": "weapon", "variant": true, "req": "whip", "name": "Látigo Aurora", "desc": "", "cost": {"Cuarzo Resonante": 4, "Escarcha Eterna": 4, "Corazón de Raíz": 1, "Esquirla Glacial": 1, "Matriz Resonante": 1}, "bp": "Plano: Látigo Aurora"},
	{"id": "inyector", "rar": 0, "time": 0, "kind": "item", "name": "Inyector de Reparación", "desc": "Consumible [H] en misión: restaura el 60 % de la vida.", "cost": {"Resina Antigua": 2, "Quitina Abisal": 2}, "bp": ""},
	{"id": "estim", "rar": 1, "time": 0, "kind": "item", "name": "Estimulante de Éter", "desc": "Consumible [T] en misión: +35 % de daño y +15 % de velocidad durante 30 s.", "cost": {"Cristal de Éter": 2, "Fragmento de Cristal": 1}, "bp": "Plano: Estimulante de Éter"},
	{"id": "hoja", "rar": 0, "time": 60, "cr": 100, "kind": "gear", "slot": "arma", "tier": 1, "name": "Hoja de Colmena", "desc": "Arma: +10 % de daño.", "cost": {"Quitina Abisal": 6, "Componente Tecnológico": 3}, "bp": "Plano: Hoja de Colmena", "fx": {"dmg": 0.10}},
	{"id": "canon", "rar": 2, "time": 300, "cr": 500, "kind": "gear", "slot": "arma", "tier": 2, "name": "Cañón de Plasma Orgánico", "desc": "Arma: +22 % de daño.", "cost": {"Núcleo Biomecánico": 3, "Hierro Ígneo": 4, "Datos del Nido": 2}, "bp": "Plano: Cañón de Plasma Orgánico", "fx": {"dmg": 0.22}},
	{"id": "coraza", "rar": 1, "time": 120, "cr": 200, "kind": "gear", "slot": "coraza", "tier": 1, "name": "Coraza de Corteza", "desc": "Coraza: +15 % de vida y −8 % de daño recibido.", "cost": {"Icor Cristalizado": 4, "Quitina Abisal": 8, "Núcleo Biomecánico": 1}, "bp": "Plano: Coraza de Corteza", "fx": {"hp": 0.15, "dr": 0.08}},
	{"id": "blindaje", "rar": 2, "time": 300, "cr": 600, "kind": "gear", "slot": "coraza", "tier": 2, "name": "Blindaje de Convoy", "desc": "Coraza: +28 % de vida y −14 % de daño recibido.", "cost": {"Componente Tecnológico": 5, "Escarcha Eterna": 4, "Núcleo Biomecánico": 2}, "bp": "Plano: Blindaje de Convoy", "fx": {"hp": 0.28, "dr": 0.14}},
	{"id": "nucleo", "rar": 1, "time": 180, "cr": 350, "kind": "gear", "slot": "acc", "tier": 1, "name": "Núcleo Reactivo", "desc": "Accesorio: regenera 1,2 PV por segundo.", "cost": {"Núcleo Biomecánico": 2, "Savia Estelar": 3, "Cristal de Éter": 3}, "bp": "Plano: Núcleo Reactivo", "fx": {"regen": 1.2}},
	{"id": "jaula", "rar": 1, "time": 180, "cr": 350, "kind": "gear", "slot": "acc", "tier": 1, "name": "Módulo de Contención", "desc": "Accesorio: +10 % de velocidad de movimiento.", "cost": {"Espécimen Vivo": 1, "Cuarzo Resonante": 3, "Cristal de Éter": 2}, "bp": "Plano: Jaula de Contención", "fx": {"spd": 0.10}},
	{"id": "estabil", "rar": 1, "time": 180, "cr": 350, "kind": "gear", "slot": "acc", "tier": 1, "name": "Estabilizador de Éter", "desc": "Accesorio: la ultimate se carga un 25 % más rápido.", "cost": {"Cristal de Éter": 4, "Cuarzo Resonante": 3, "Obsidiana Umbral": 3}, "bp": "Plano: Estabilizador de Éter", "fx": {"ultc": 0.25}},
	{"id": "catalizador", "rar": 3, "time": 600, "cr": 1500, "kind": "item", "name": "Catalizador", "desc": "Se instala en la mesa de mods: +50 % de capacidad permanente para un arma o para el traje. También lo sueltan los jefes finales.", "cost": {"Corona de la Reina": 1, "Corazón de Raíz": 1, "Cristal de Éter": 4}, "bp": ""},
	# ---- Espada Nebular: plano, hoja, núcleo y aleación salen de sitios distintos
	{"id": "sword_nebula", "rar": 3, "time": 900, "cr": 2500, "kind": "weapon", "variant": true, "req": "sword", "lab": "mat3", "lvl": 8, "name": "Espada Nebular", "desc": "", "cost": {"Hoja Energética": 1, "Núcleo Tecnológico": 2, "Aleación Estelar": 3, "Célula de Éter": 1, "Corona de la Reina": 1}, "bp": "Plano: Espada Nebular"},
	# armas de jefe y de planeta: piden mineral de su zona, material de su fauna y el trofeo del jefe o guardián
	{"id": "dagger_queen", "rar": 3, "time": 720, "cr": 2900, "kind": "weapon", "variant": true, "req": "dagger", "lvl": 6, "name": "Colmillos de la Reina", "desc": "", "cost": {"Corona de la Reina": 2, "Glándula del Nido": 1, "Icor Cristalizado": 8, "Ámbar de Colmena": 4, "Hoja Energética": 1}, "bp": "Plano: Colmillos de la Reina"},
	{"id": "scythe_root", "rar": 3, "time": 840, "cr": 3300, "kind": "weapon", "variant": true, "req": "scythe", "lvl": 8, "name": "Segadora de Raíz", "desc": "", "cost": {"Corazón de Raíz": 2, "Semilla Ancestral": 1, "Savia Estelar": 6, "Colmillo de Espino": 4, "Hoja Energética": 1}, "bp": "Plano: Segadora de Raíz"},
	{"id": "sword_dune", "rar": 2, "time": 660, "cr": 1800, "kind": "weapon", "variant": true, "req": "sword", "lvl": 7, "name": "Cimitarra de Vidrio", "desc": "", "cost": {"Vidrio de Duna": 8, "Caparazón de Arena": 8, "Hierro Ígneo": 3, "Hoja Energética": 1}, "bp": "Plano: Cimitarra de Vidrio"},
	{"id": "dagger_nomad", "rar": 2, "time": 660, "cr": 2050, "kind": "weapon", "variant": true, "req": "dagger", "lvl": 8, "name": "Dagas del Nómada", "desc": "", "cost": {"Caparazón de Arena": 10, "Lámina Ceremonial": 3, "Vidrio de Duna": 4, "Fibra Umbral": 1}, "bp": "Plano: Dagas del Nómada"},
	{"id": "scythe_tomb", "rar": 2, "time": 660, "cr": 2300, "kind": "weapon", "variant": true, "req": "scythe", "lvl": 9, "name": "Guadaña Funeraria", "desc": "", "cost": {"Oro Funerario": 7, "Máscara Sepulcral": 1, "Lámina Ceremonial": 4, "Vidrio de Duna": 4, "Matriz Resonante": 1}, "bp": "Plano: Guadaña Funeraria"},
	{"id": "spear_topaz", "rar": 2, "time": 660, "cr": 2300, "kind": "weapon", "variant": true, "req": "spear", "lvl": 9, "name": "Lanza de Topacio", "desc": "", "cost": {"Topacio Solar": 7, "Garra Excavadora": 1, "Élitro Solar": 3, "Caparazón de Arena": 6, "Aleación Estelar": 2}, "bp": "Plano: Lanza de Topacio"},
	{"id": "pistol_king", "rar": 2, "time": 660, "cr": 2300, "kind": "weapon", "variant": true, "req": "pistol", "lvl": 9, "name": "Pistolas Reales", "desc": "", "cost": {"Turquesa Real": 7, "Cáliz de los Reyes": 1, "Élitro Solar": 3, "Componente Tecnológico": 6, "Núcleo Tecnológico": 2}, "bp": "Plano: Pistolas Reales"},
	{"id": "whip_scorp", "rar": 3, "time": 960, "cr": 2700, "kind": "weapon", "variant": true, "req": "whip", "lvl": 10, "name": "Cola de la Emperatriz", "desc": "", "cost": {"Aguijón Imperial": 2, "Vidrio de Duna": 8, "Caparazón de Arena": 10, "Topacio Solar": 3, "Oro Funerario": 3, "Servomotor Biónico": 2}, "bp": "Plano: Cola de la Emperatriz"},
	{"id": "sword_boreal", "rar": 2, "time": 780, "cr": 2400, "kind": "weapon", "variant": true, "req": "sword", "lvl": 9, "name": "Mandoble Boreal", "desc": "", "cost": {"Zafiro Boreal": 8, "Tendón Glacial": 8, "Escarcha Eterna": 4, "Placa Criogénica": 1}, "bp": "Plano: Mandoble Boreal"},
	{"id": "whip_frost", "rar": 2, "time": 780, "cr": 2650, "kind": "weapon", "variant": true, "req": "whip", "lvl": 10, "name": "Látigo Glaciar", "desc": "", "cost": {"Tendón Glacial": 12, "Pelaje Boreal": 3, "Zafiro Boreal": 5, "Placa Criogénica": 1}, "bp": "Plano: Látigo Glaciar"},
	{"id": "scythe_abyss", "rar": 2, "time": 780, "cr": 2900, "kind": "weapon", "variant": true, "req": "scythe", "lvl": 11, "name": "Guadaña Abisal", "desc": "", "cost": {"Cobalto Abisal": 8, "Ojo del Abismo": 1, "Alma de Escarcha": 3, "Zafiro Boreal": 4, "Célula de Éter": 1}, "bp": "Plano: Guadaña Abisal"},
	{"id": "pistol_titan", "rar": 2, "time": 780, "cr": 2900, "kind": "weapon", "variant": true, "req": "pistol", "lvl": 11, "name": "Cañones de Titán", "desc": "", "cost": {"Titanio Boreal": 8, "Núcleo Titánico": 1, "Pelaje Boreal": 3, "Tendón Glacial": 6, "Núcleo Tecnológico": 2}, "bp": "Plano: Cañones de Titán"},
	{"id": "dagger_bell", "rar": 2, "time": 780, "cr": 2900, "kind": "weapon", "variant": true, "req": "dagger", "lvl": 11, "name": "Dagas del Campanero", "desc": "", "cost": {"Cristal de Aurora": 8, "Campana Helada": 1, "Alma de Escarcha": 3, "Zafiro Boreal": 4, "Matriz Resonante": 1}, "bp": "Plano: Dagas del Campanero"},
	{"id": "spear_levi", "rar": 3, "time": 1080, "cr": 3300, "kind": "weapon", "variant": true, "req": "spear", "lvl": 12, "name": "Arpón del Leviatán", "desc": "", "cost": {"Colmillo del Leviatán": 2, "Zafiro Boreal": 8, "Cobalto Abisal": 4, "Titanio Boreal": 4, "Alma de Escarcha": 3, "Placa Criogénica": 2}, "bp": "Plano: Arpón del Leviatán"},
	{"id": "sword_forge", "rar": 2, "time": 900, "cr": 3200, "kind": "weapon", "variant": true, "req": "sword", "lvl": 11, "name": "Hoja de Escoria", "desc": "", "cost": {"Rubí Volcánico": 8, "Escoria Viva": 10, "Obsidiana Umbral": 5, "Hoja Energética": 2}, "bp": "Plano: Hoja de Escoria"},
	{"id": "spear_slag", "rar": 2, "time": 900, "cr": 3450, "kind": "weapon", "variant": true, "req": "spear", "lvl": 12, "name": "Lanza del Desfiladero", "desc": "", "cost": {"Escoria Viva": 12, "Válvula Candente": 4, "Rubí Volcánico": 5, "Aleación Estelar": 2}, "bp": "Plano: Lanza del Desfiladero"},
	{"id": "scythe_anvil", "rar": 2, "time": 900, "cr": 3700, "kind": "weapon", "variant": true, "req": "scythe", "lvl": 13, "name": "Guadaña del Yunque", "desc": "", "cost": {"Acero Primordial": 8, "Yunque Eterno": 1, "Válvula Candente": 3, "Rubí Volcánico": 4, "Servomotor Biónico": 2}, "bp": "Plano: Guadaña del Yunque"},
	{"id": "whip_lava", "rar": 2, "time": 900, "cr": 3700, "kind": "weapon", "variant": true, "req": "whip", "lvl": 13, "name": "Látigo de Lava", "desc": "", "cost": {"Azufre Vivo": 8, "Brasa Inmortal": 1, "Caparazón Volcánico": 3, "Escoria Viva": 8, "Matriz Resonante": 2}, "bp": "Plano: Látigo de Lava"},
	{"id": "dagger_mold", "rar": 2, "time": 900, "cr": 3700, "kind": "weapon", "variant": true, "req": "dagger", "lvl": 13, "name": "Dagas del Molde", "desc": "", "cost": {"Iridio Fundido": 8, "Engranaje Maestro": 1, "Caparazón Volcánico": 3, "Rubí Volcánico": 4, "Hoja Energética": 2}, "bp": "Plano: Dagas del Molde"},
	{"id": "pistol_magma", "rar": 3, "time": 1200, "cr": 4100, "kind": "weapon", "variant": true, "req": "pistol", "lvl": 14, "name": "Cañones del Coloso", "desc": "", "cost": {"Núcleo de Magma": 2, "Rubí Volcánico": 8, "Acero Primordial": 4, "Azufre Vivo": 4, "Caparazón Volcánico": 3, "Núcleo Tecnológico": 3}, "bp": "Plano: Cañones del Coloso"},
	{"id": "spear_wing", "rar": 3, "time": 1020, "cr": 4200, "kind": "weapon", "variant": true, "req": "spear", "lvl": 13, "name": "Lanza de las Siete Vistas", "desc": "", "cost": {"Perla del Vacío": 8, "Pluma Astral": 10, "Savia Estelar": 5, "Célula de Éter": 2}, "bp": "Plano: Lanza de las Siete Vistas"},
	{"id": "pistol_prism", "rar": 3, "time": 1020, "cr": 4450, "kind": "weapon", "variant": true, "req": "pistol", "lvl": 14, "name": "Pistolas Prisma", "desc": "", "cost": {"Pluma Astral": 12, "Iris Prismático": 4, "Perla del Vacío": 5, "Matriz Resonante": 2}, "bp": "Plano: Pistolas Prisma"},
	{"id": "scythe_halo", "rar": 3, "time": 1020, "cr": 4700, "kind": "weapon", "variant": true, "req": "scythe", "lvl": 15, "name": "Guadaña del Halo", "desc": "", "cost": {"Lágrima Astral": 8, "Sigilo del Vacío": 1, "Fragmento Celeste": 3, "Perla del Vacío": 4, "Célula de Éter": 2}, "bp": "Plano: Guadaña del Halo"},
	{"id": "whip_spore", "rar": 3, "time": 1020, "cr": 4700, "kind": "weapon", "variant": true, "req": "whip", "lvl": 15, "name": "Látigo del Micelio", "desc": "", "cost": {"Espora Luminosa": 8, "Micelio Madre": 1, "Iris Prismático": 3, "Pluma Astral": 8, "Fibra Umbral": 2}, "bp": "Plano: Látigo del Micelio"},
	{"id": "dagger_chrono", "rar": 3, "time": 1020, "cr": 4700, "kind": "weapon", "variant": true, "req": "dagger", "lvl": 15, "name": "Dagas del Relojero", "desc": "", "cost": {"Cronita": 8, "Péndulo Eterno": 1, "Fragmento Celeste": 3, "Perla del Vacío": 4, "Servomotor Biónico": 2}, "bp": "Plano: Dagas del Relojero"},
	{"id": "sword_seraph", "rar": 3, "time": 1320, "cr": 5100, "kind": "weapon", "variant": true, "req": "sword", "lvl": 16, "name": "Juicio del Serafín", "desc": "", "cost": {"Halo Quebrado": 2, "Perla del Vacío": 10, "Lágrima Astral": 5, "Cronita": 5, "Fragmento Celeste": 4, "Hoja Energética": 3, "Célula de Éter": 3}, "bp": "Plano: Juicio del Serafín"},
	{"id": "sword_katana", "rar": 2, "time": 540, "cr": 1700, "kind": "weapon", "variant": true, "req": "sword", "lvl": 7, "name": "Filo del Silencio", "desc": "", "cost": {"Cristal de Éter": 8, "Escarcha Eterna": 5, "Obsidiana Umbral": 6, "Hoja Energética": 2, "Fibra Umbral": 1}, "bp": "Plano: Filo del Silencio"},
	{"id": "pistol_shot", "rar": 2, "time": 480, "cr": 1500, "kind": "weapon", "variant": true, "req": "pistol", "lvl": 6, "name": "Recortadas del Umbral", "desc": "", "cost": {"Componente Tecnológico": 10, "Obsidiana Umbral": 6, "Resina Antigua": 6, "Núcleo Tecnológico": 1}, "bp": "Plano: Recortadas del Umbral"},
	{"id": "spear_glaive", "rar": 2, "time": 660, "cr": 2300, "kind": "weapon", "variant": true, "req": "spear", "lvl": 9, "name": "Guja Lunar", "desc": "", "cost": {"Turquesa Real": 6, "Vidrio de Duna": 8, "Lámina Ceremonial": 4, "Matriz Resonante": 1}, "bp": "Plano: Guja Lunar"},
	{"id": "dagger_ring", "rar": 2, "time": 660, "cr": 2300, "kind": "weapon", "variant": true, "req": "dagger", "lvl": 9, "name": "Chakrams Gemelos", "desc": "", "cost": {"Topacio Solar": 6, "Oro Funerario": 4, "Élitro Solar": 3, "Aleación Estelar": 2}, "bp": "Plano: Chakrams Gemelos"},
	{"id": "scythe_axe", "rar": 2, "time": 780, "cr": 2900, "kind": "weapon", "variant": true, "req": "scythe", "lvl": 11, "name": "Hacha del Titán", "desc": "", "cost": {"Titanio Boreal": 10, "Pelaje Boreal": 4, "Tendón Glacial": 8, "Hoja Energética": 2}, "bp": "Plano: Hacha del Titán"},
	{"id": "sword_saw", "rar": 2, "time": 900, "cr": 3700, "kind": "weapon", "variant": true, "req": "sword", "lvl": 13, "name": "Devoradora", "desc": "", "cost": {"Escoria Viva": 10, "Acero Primordial": 6, "Válvula Candente": 3, "Servomotor Biónico": 2}, "bp": "Plano: Devoradora"},
	{"id": "whip_meteor", "rar": 2, "time": 900, "cr": 3700, "kind": "weapon", "variant": true, "req": "whip", "lvl": 13, "name": "Lucero del Ancla", "desc": "", "cost": {"Iridio Fundido": 8, "Azufre Vivo": 6, "Caparazón Volcánico": 3, "Aleación Estelar": 3}, "bp": "Plano: Lucero del Ancla"},
	{"id": "spear_staff", "rar": 3, "time": 1020, "cr": 4600, "kind": "weapon", "variant": true, "req": "spear", "lvl": 15, "name": "Báculo Astral", "desc": "", "cost": {"Perla del Vacío": 6, "Iris Prismático": 4, "Lágrima Astral": 4, "Célula de Éter": 2}, "bp": "Plano: Báculo Astral"},
	{"id": "dagger_claw", "rar": 3, "time": 1020, "cr": 4600, "kind": "weapon", "variant": true, "req": "dagger", "lvl": 15, "name": "Garras Astrales", "desc": "", "cost": {"Pluma Astral": 10, "Fragmento Celeste": 3, "Cronita": 4, "Fibra Umbral": 2}, "bp": "Plano: Garras Astrales"},
	# ---- componentes (el resultado va a los materiales)
	{"id": "aleacion", "rar": 2, "time": 0, "kind": "comp", "name": "Aleación Estelar", "cost": {"Componente Tecnológico": 3, "Hierro Ígneo": 2, "Quitina Abisal": 3}, "bp": ""},
	{"id": "nucleotec", "rar": 2, "time": 0, "kind": "comp", "name": "Núcleo Tecnológico", "cost": {"Componente Tecnológico": 5, "Fragmento de Cristal": 2, "Datos del Nido": 1}, "bp": ""},
	{"id": "hojaen", "rar": 2, "time": 90, "kind": "comp", "lab": "mat1", "name": "Hoja Energética", "cost": {"Cristal de Éter": 3, "Fragmento de Cristal": 4, "Icor Cristalizado": 3}, "bp": ""},
	{"id": "fibra", "rar": 2, "time": 60, "kind": "comp", "lab": "mat1", "name": "Fibra Umbral", "cost": {"Obsidiana Umbral": 2, "Resina Antigua": 4}, "bp": ""},
	{"id": "matriz", "rar": 2, "time": 90, "kind": "comp", "lab": "mat2", "name": "Matriz Resonante", "cost": {"Cuarzo Resonante": 3, "Cristal de Éter": 2}, "bp": ""},
	{"id": "celula", "rar": 2, "time": 90, "kind": "comp", "lab": "mat2", "name": "Célula de Éter", "cost": {"Cristal de Éter": 4, "Savia Estelar": 1}, "bp": ""},
	{"id": "bioservo", "rar": 2, "time": 90, "kind": "comp", "lab": "mat2", "name": "Servomotor Biónico", "cost": {"Núcleo Biomecánico": 2, "Componente Tecnológico": 3, "Ámbar de Colmena": 1}, "bp": ""},
	{"id": "placacrio", "rar": 2, "time": 90, "kind": "comp", "lab": "mat2", "name": "Placa Criogénica", "cost": {"Escarcha Eterna": 3, "Componente Tecnológico": 3}, "bp": ""},
	# piezas de la Biofábrica: aparecen en la fundición cuando la máquina llega a la nave
	{"id": "chasis", "rar": 2, "time": 0, "kind": "comp", "bot": true, "name": "Chasis Lunar", "cost": {"Regolito Plateado": 6, "Componente Tecnológico": 4}, "bp": ""},
	{"id": "articulacion", "rar": 2, "time": 0, "kind": "comp", "bot": true, "name": "Articulación Magnética", "cost": {"Regolito Plateado": 4, "Núcleo Biomecánico": 1}, "bp": ""},
	{"id": "celhelio", "rar": 2, "time": 0, "kind": "comp", "bot": true, "name": "Célula de Helio", "cost": {"Helio-3": 3, "Cristal de Éter": 1}, "bp": ""},
	{"id": "modtiro", "rar": 2, "time": 0, "kind": "comp", "bot": true, "name": "Módulo de Tiro", "cost": {"Ámbar de Colmena": 4, "Datos del Nido": 2}, "bp": ""},
	{"id": "modfilo", "rar": 2, "time": 0, "kind": "comp", "bot": true, "name": "Módulo de Filo", "cost": {"Obsidiana Umbral": 4, "Datos del Nido": 2}, "bp": ""},
	{"id": "modmedico", "rar": 2, "time": 0, "kind": "comp", "bot": true, "name": "Módulo Médico", "cost": {"Cuarzo Resonante": 4, "Datos del Nido": 2}, "bp": ""},
	{"id": "modescudo", "rar": 2, "time": 0, "kind": "comp", "bot": true, "name": "Módulo de Escudo", "cost": {"Hierro Ígneo": 4, "Datos del Nido": 2}, "bp": ""},
	# ---- armaduras y acoples elementales
	{"id": "manto", "rar": 2, "time": 360, "cr": 900, "kind": "gear", "slot": "coraza", "tier": 2, "lab": "cor1", "name": "Manto Umbral", "desc": "Armadura ligera: +16 % de vida, +7 % de velocidad, +5 % de crítico y −6 % de daño recibido.", "cost": {"Fibra Umbral": 2, "Sello de la Cripta": 1, "Resina Antigua": 6}, "bp": "Plano: Manto Umbral", "fx": {"hp": 0.16, "spd": 0.07, "crit": 0.05, "dr": 0.06}},
	{"id": "egida", "rar": 3, "time": 600, "cr": 1800, "kind": "gear", "slot": "coraza", "tier": 3, "lab": "cor2", "lvl": 6, "name": "Égida Glacial", "desc": "Armadura pesada: +42 % de vida, −18 % de daño recibido y +8 % de daño de hielo.", "cost": {"Placa Criogénica": 2, "Esquirla Glacial": 1, "Aleación Estelar": 2}, "bp": "Plano: Égida Glacial", "fx": {"hp": 0.42, "dr": 0.18, "e_hielo": 0.08}},
	{"id": "armazon", "rar": 3, "time": 600, "cr": 1800, "kind": "gear", "slot": "coraza", "tier": 3, "lab": "cor2", "lvl": 6, "name": "Armazón de la Colmena", "desc": "Armadura viva: +30 % de vida, −12 % de daño recibido, 1 PV/s y devuelve el 40 % del daño cuerpo a cuerpo.", "cost": {"Servomotor Biónico": 2, "Semilla Ancestral": 1, "Corona de la Reina": 1, "Quitina Abisal": 10}, "bp": "Plano: Armazón de la Colmena", "fx": {"hp": 0.30, "dr": 0.12, "regen": 1.0, "thorn": 0.4}},
	{"id": "reactor", "rar": 2, "time": 300, "cr": 800, "kind": "gear", "slot": "arma", "tier": 2, "lab": "arm1", "name": "Reactor Ígneo", "desc": "Acople: +10 % de daño y añade un 18 % de daño de fuego.", "cost": {"Corazón Fundido": 1, "Hierro Ígneo": 4, "Núcleo Tecnológico": 1}, "bp": "Plano: Reactor Ígneo", "fx": {"dmg": 0.10, "e_fuego": 0.18}},
	{"id": "bobina", "rar": 2, "time": 300, "cr": 800, "kind": "gear", "slot": "arma", "tier": 2, "lab": "arm1", "name": "Bobina de Tormenta", "desc": "Acople: +10 % de daño y añade un 18 % de daño de rayo.", "cost": {"Prisma Resonante": 1, "Cuarzo Resonante": 4, "Aleación Estelar": 1}, "bp": "Plano: Bobina de Tormenta", "fx": {"dmg": 0.10, "e_rayo": 0.18}},
	{"id": "prismaarc", "rar": 3, "time": 480, "cr": 1500, "kind": "gear", "slot": "arma", "tier": 3, "lab": "arm2", "name": "Prisma Arcano", "desc": "Acople: +14 % de daño, añade un 20 % de daño arcano y +8 % de potencia elemental.", "cost": {"Matriz Resonante": 2, "Célula de Éter": 1, "Corazón de Raíz": 1}, "bp": "Plano: Prisma Arcano", "fx": {"dmg": 0.14, "e_arcano": 0.20, "el": 0.08}},
	{"id": "runa", "rar": 3, "time": 480, "cr": 1500, "kind": "gear", "slot": "arma", "tier": 3, "lab": "arm2", "name": "Runa Umbral", "desc": "Acople: +14 % de daño, añade un 18 % de daño de sombra y roba el 1,5 % del daño como vida.", "cost": {"Fibra Umbral": 2, "Sello de la Cripta": 1, "Obsidiana Umbral": 4}, "bp": "Plano: Runa Umbral", "fx": {"dmg": 0.14, "e_sombra": 0.18, "leech": 0.015}},
	# ---- accesorios
	{"id": "insignia", "rar": 2, "time": 240, "cr": 600, "kind": "gear", "slot": "acc", "tier": 1, "lab": "dis2", "name": "Insignia del Alba", "desc": "Accesorio: +12 % de daño a jefes y élites.", "cost": {"Aleación Estelar": 1, "Datos del Nido": 2, "Hierro Ígneo": 2}, "bp": "Plano: Insignia del Alba", "fx": {"v_boss": 0.12}},
	{"id": "lente", "rar": 2, "time": 240, "cr": 600, "kind": "gear", "slot": "acc", "tier": 1, "lab": "dis2", "name": "Lente de Puntería", "desc": "Accesorio: +5 % de crítico y +15 % de daño crítico.", "cost": {"Fragmento de Cristal": 5, "Prisma Resonante": 1}, "bp": "Plano: Lente de Puntería", "fx": {"crit": 0.05, "cdmg": 0.15}},
	{"id": "colector", "rar": 2, "time": 240, "cr": 600, "kind": "gear", "slot": "acc", "tier": 1, "lab": "dis2", "name": "Colector Solar", "desc": "Accesorio: +12 % de botín y +2 m de radio de recogida.", "cost": {"Núcleo Tecnológico": 1, "Icor Cristalizado": 4}, "bp": "Plano: Colector Solar", "fx": {"loot": 0.12, "mag": 2.0}},
	{"id": "resonador", "rar": 2, "time": 240, "cr": 600, "kind": "gear", "slot": "acc", "tier": 1, "lab": "dis2", "name": "Resonador", "desc": "Accesorio: la habilidad se recarga un 15 % antes y pega un 15 % más.", "cost": {"Matriz Resonante": 1, "Cuarzo Resonante": 3}, "bp": "Plano: Resonador", "fx": {"skcd": 0.15, "skd": 0.15}},
	# ---- equipo de los planetas 3-6: cada pieza pide mineral y trofeos de su mundo
	{"id": "caparazon", "rar": 3, "time": 600, "cr": 2000, "kind": "gear", "slot": "coraza", "tier": 3, "lab": "cor2", "lvl": 7, "name": "Caparazón del Desierto", "desc": "Armadura pesada: +36 % de vida, −16 % de daño recibido y devuelve el 30 % del daño cuerpo a cuerpo.", "cost": {"Caparazón de Arena": 10, "Aguijón Imperial": 1, "Oro Funerario": 4, "Aleación Estelar": 2}, "bp": "Plano: Caparazón del Desierto", "fx": {"hp": 0.36, "dr": 0.16, "thorn": 0.3}},
	{"id": "aguijoncar", "rar": 3, "time": 420, "cr": 1600, "kind": "gear", "slot": "acc", "tier": 2, "lab": "dis2", "lvl": 7, "name": "Aguijón Cargado", "desc": "Accesorio: +7 % de crítico y +25 % de daño crítico.", "cost": {"Vidrio de Duna": 6, "Aguijón Imperial": 1, "Máscara Sepulcral": 1}, "bp": "Plano: Aguijón Cargado", "fx": {"crit": 0.07, "cdmg": 0.25}},
	{"id": "lentebor", "rar": 3, "time": 540, "cr": 2200, "kind": "gear", "slot": "arma", "tier": 3, "lab": "arm2", "lvl": 9, "name": "Lente Boreal", "desc": "Acople: +16 % de daño, añade un 24 % de daño de hielo y +4 % de crítico.", "cost": {"Zafiro Boreal": 6, "Colmillo del Leviatán": 1, "Matriz Resonante": 1}, "bp": "Plano: Lente Boreal", "fx": {"dmg": 0.16, "e_hielo": 0.24, "crit": 0.04}},
	{"id": "corabis", "rar": 3, "time": 720, "cr": 2600, "kind": "gear", "slot": "coraza", "tier": 3, "lab": "cor2", "lvl": 10, "name": "Coraza del Abismo", "desc": "Armadura pesada: +46 % de vida, −20 % de daño recibido y 1,2 PV/s.", "cost": {"Tendón Glacial": 10, "Cobalto Abisal": 5, "Ojo del Abismo": 1, "Placa Criogénica": 2}, "bp": "Plano: Coraza del Abismo", "fx": {"hp": 0.46, "dr": 0.2, "regen": 1.2}},
	{"id": "corforja", "rar": 3, "time": 600, "cr": 2800, "kind": "gear", "slot": "arma", "tier": 3, "lab": "arm2", "lvl": 11, "name": "Corazón de Forja", "desc": "Acople: +20 % de daño, añade un 24 % de daño de fuego.", "cost": {"Rubí Volcánico": 6, "Núcleo de Magma": 1, "Acero Primordial": 4}, "bp": "Plano: Corazón de Forja", "fx": {"dmg": 0.2, "e_fuego": 0.24}},
	{"id": "piston", "rar": 3, "time": 480, "cr": 2400, "kind": "gear", "slot": "acc", "tier": 2, "lab": "dis2", "lvl": 11, "name": "Pistón Primordial", "desc": "Accesorio: +8 % de daño y +16 % de daño a jefes y élites.", "cost": {"Acero Primordial": 5, "Yunque Eterno": 1, "Escoria Viva": 8}, "bp": "Plano: Pistón Primordial", "fx": {"dmg": 0.08, "v_boss": 0.16}},
	{"id": "prismaser", "rar": 3, "time": 720, "cr": 3600, "kind": "gear", "slot": "arma", "tier": 3, "lab": "arm2", "lvl": 13, "name": "Prisma Seráfico", "desc": "Acople: +22 % de daño, añade un 26 % de daño arcano y +10 % de potencia elemental.", "cost": {"Perla del Vacío": 6, "Halo Quebrado": 1, "Lágrima Astral": 3}, "bp": "Plano: Prisma Seráfico", "fx": {"dmg": 0.22, "e_arcano": 0.26, "el": 0.1}},
	{"id": "alaseter", "rar": 3, "time": 720, "cr": 3600, "kind": "gear", "slot": "coraza", "tier": 3, "lab": "cor2", "lvl": 13, "name": "Alas de Éter", "desc": "Armadura ligera: +30 % de vida, +12 % de velocidad, −12 % de daño recibido y +5 % de crítico.", "cost": {"Pluma Astral": 12, "Halo Quebrado": 1, "Célula de Éter": 2}, "bp": "Plano: Alas de Éter", "fx": {"hp": 0.3, "spd": 0.12, "dr": 0.12, "crit": 0.05}},
	{"id": "reloj", "rar": 3, "time": 600, "cr": 3200, "kind": "gear", "slot": "acc", "tier": 2, "lab": "dis2", "lvl": 14, "name": "Reloj de Estrellas", "desc": "Accesorio: la habilidad se recarga un 22 % antes y la ultimate se carga un 25 % más rápido.", "cost": {"Lágrima Astral": 4, "Sigilo del Vacío": 1, "Perla del Vacío": 4}, "bp": "Plano: Reloj de Estrellas", "fx": {"skcd": 0.22, "ultc": 0.25}},
	{"id": "broca", "rar": 3, "time": 420, "cr": 1700, "kind": "gear", "slot": "arma", "tier": 2, "lab": "arm2", "lvl": 8, "name": "Broca Solar", "desc": "Acople: +13 % de daño, añade un 18 % de daño de fuego y +4 % de crítico.", "cost": {"Topacio Solar": 5, "Garra Excavadora": 1, "Vidrio de Duna": 4}, "bp": "Plano: Broca Solar", "fx": {"dmg": 0.13, "e_fuego": 0.18, "crit": 0.04}},
	{"id": "anfora", "rar": 3, "time": 420, "cr": 1800, "kind": "gear", "slot": "acc", "tier": 2, "lab": "dis2", "lvl": 8, "name": "Ánfora Real", "desc": "Accesorio: robas el 1,5 % del daño como vida y +10 % de vida.", "cost": {"Turquesa Real": 5, "Cáliz de los Reyes": 1, "Oro Funerario": 2}, "bp": "Plano: Ánfora Real", "fx": {"leech": 0.015, "hp": 0.1}},
	{"id": "exotitan", "rar": 3, "time": 780, "cr": 2900, "kind": "gear", "slot": "coraza", "tier": 3, "lab": "cor2", "lvl": 11, "name": "Exotraje de Titán", "desc": "Armadura pesada: +52 % de vida, −22 % de daño recibido y devuelve el 25 % del daño cuerpo a cuerpo.", "cost": {"Titanio Boreal": 6, "Núcleo Titánico": 1, "Tendón Glacial": 8, "Aleación Estelar": 3}, "bp": "Plano: Exotraje de Titán", "fx": {"hp": 0.52, "dr": 0.22, "thorn": 0.25}},
	{"id": "carillon", "rar": 3, "time": 480, "cr": 2300, "kind": "gear", "slot": "acc", "tier": 2, "lab": "dis2", "lvl": 10, "name": "Carillón Boreal", "desc": "Accesorio: la habilidad se recarga un 16 % antes y pega un 20 % más.", "cost": {"Cristal de Aurora": 5, "Campana Helada": 1, "Zafiro Boreal": 3}, "bp": "Plano: Carillón Boreal", "fx": {"skcd": 0.16, "skd": 0.2}},
	{"id": "sulfuro", "rar": 3, "time": 600, "cr": 2900, "kind": "gear", "slot": "arma", "tier": 3, "lab": "arm2", "lvl": 12, "name": "Acople Sulfúrico", "desc": "Acople: +18 % de daño, añade un 14 % de daño de fuego y un 14 % de sombra.", "cost": {"Azufre Vivo": 6, "Brasa Inmortal": 1, "Rubí Volcánico": 3}, "bp": "Plano: Acople Sulfúrico", "fx": {"dmg": 0.18, "e_fuego": 0.14, "e_sombra": 0.14}},
	{"id": "volante", "rar": 3, "time": 540, "cr": 2700, "kind": "gear", "slot": "acc", "tier": 2, "lab": "dis2", "lvl": 12, "name": "Volante Maestro", "desc": "Accesorio: +6 % de daño, +5 % de crítico y la ultimate se carga un 18 % más rápido.", "cost": {"Iridio Fundido": 5, "Engranaje Maestro": 1, "Acero Primordial": 3}, "bp": "Plano: Volante Maestro", "fx": {"dmg": 0.06, "crit": 0.05, "ultc": 0.18}},
	{"id": "mantomic", "rar": 3, "time": 720, "cr": 3700, "kind": "gear", "slot": "coraza", "tier": 3, "lab": "cor2", "lvl": 14, "name": "Manto de Micelio", "desc": "Armadura viva: +38 % de vida, −14 % de daño recibido, 2 PV/s y robas el 1 % del daño como vida.", "cost": {"Espora Luminosa": 8, "Micelio Madre": 1, "Pluma Astral": 8}, "bp": "Plano: Manto de Micelio", "fx": {"hp": 0.38, "dr": 0.14, "regen": 2.0, "leech": 0.01}},
	{"id": "cronometro", "rar": 3, "time": 600, "cr": 3600, "kind": "gear", "slot": "acc", "tier": 2, "lab": "dis2", "lvl": 15, "name": "Cronómetro Astral", "desc": "Accesorio: +8 % de velocidad, la habilidad se recarga un 14 % antes y +25 % de daño crítico.", "cost": {"Cronita": 6, "Péndulo Eterno": 1, "Lágrima Astral": 3}, "bp": "Plano: Cronómetro Astral", "fx": {"spd": 0.08, "skcd": 0.14, "cdmg": 0.25}},
	# ---- trajes (clases) y compañeros
	{"id": "traje_bastion", "rar": 3, "time": 900, "cr": 2000, "kind": "gear", "slot": "traje", "name": "Traje Bastión", "desc": "Clase TANQUE.", "cost": {"Aleación Estelar": 3, "Placa Criogénica": 1, "Glándula del Nido": 1, "Núcleo Biomecánico": 4}, "bp": "Plano: Traje Bastión"},
	{"id": "traje_espectro", "rar": 3, "time": 900, "cr": 2000, "kind": "gear", "slot": "traje", "name": "Traje Espectro", "desc": "Clase ASESINO.", "cost": {"Fibra Umbral": 3, "Sello de la Cripta": 1, "Célula de Éter": 1, "Obsidiana Umbral": 5}, "bp": "Plano: Traje Espectro"},
	{"id": "traje_arcanista", "rar": 3, "time": 900, "cr": 2000, "kind": "gear", "slot": "traje", "name": "Traje Arcanista", "desc": "Clase ELEMENTAL.", "cost": {"Matriz Resonante": 2, "Célula de Éter": 2, "Semilla Ancestral": 1, "Cristal de Éter": 6}, "bp": "Plano: Traje Arcanista"},
	{"id": "dron_ataque", "rar": 2, "time": 420, "cr": 800, "kind": "gear", "slot": "dron", "tier": 1, "lab": "apo1", "name": "Dron Centinela", "desc": "Compañero: dispara al enemigo más cercano.", "cost": {"Núcleo Tecnológico": 1, "Aleación Estelar": 1, "Componente Tecnológico": 6}, "bp": "Plano: Dron Centinela"},
	{"id": "dron_medico", "rar": 2, "time": 420, "cr": 800, "kind": "gear", "slot": "dron", "tier": 1, "lab": "apo1", "name": "Dron Médico", "desc": "Compañero: repara tu traje mientras combates.", "cost": {"Núcleo Tecnológico": 1, "Célula de Éter": 1, "Icor Cristalizado": 5}, "bp": "Plano: Dron Médico"},
	{"id": "dron_sonda", "rar": 2, "time": 420, "cr": 800, "kind": "gear", "slot": "dron", "tier": 1, "lab": "apo1", "name": "Dron Sonda", "desc": "Compañero: +18 % de botín, +4 m de recogida y descargas que ralentizan.", "cost": {"Núcleo Tecnológico": 1, "Matriz Resonante": 1, "Datos del Nido": 3}, "bp": "Plano: Dron Sonda", "fx": {"loot": 0.18, "mag": 4.0}},
	# ---- dispositivos de un solo uso
	{"id": "barrera", "rar": 1, "time": 0, "kind": "item", "lab": "dis1", "name": "Barrera Portátil", "desc": "Consumible [Y] en misión: escudo que absorbe daño igual al 50 % de tu vida durante 12 s.", "cost": {"Fragmento de Cristal": 2, "Componente Tecnológico": 2}, "bp": ""},
	{"id": "carga", "rar": 1, "time": 0, "kind": "item", "lab": "dis1", "name": "Carga de Pulso", "desc": "Consumible [U] en misión: explosión de 5 m que daña y lanza por los aires.", "cost": {"Icor Cristalizado": 2, "Componente Tecnológico": 1}, "bp": ""},
]
## Planos propios de cada lugar: solo caen allí (élites y jefe final).
const BP_SRC := {"d1": ["Plano: Guadaña Sanguina", "Plano: Látigo Venenoso", "Plano: Armazón de la Colmena"], "d2": ["Plano: Filo Umbral", "Plano: Guadaña del Vacío", "Plano: Colmillos Umbra", "Plano: Manto Umbral", "Plano: Runa Umbral"], "d3": ["Plano: Pistolas de Arco", "Plano: Lanza Tormenta", "Plano: Estabilizador de Éter", "Plano: Bobina de Tormenta", "Plano: Resonador"],
	"d4": ["Plano: Espada Solar", "Plano: Pistolas Incendiarias", "Plano: Dagas Ígneas", "Plano: Cañón de Plasma Orgánico", "Plano: Reactor Ígneo"], "d5": ["Plano: Dagas de Escarcha", "Plano: Látigo Aurora", "Plano: Blindaje de Convoy", "Plano: Égida Glacial"], "d6": ["Plano: Lanza de Espinas", "Plano: Núcleo Reactivo", "Plano: Jaula de Contención"],
	"d7": ["Plano: Guadaña Funeraria", "Plano: Aguijón Cargado", "Plano: Caparazón del Desierto", "Plano: Runa Umbral", "Plano: Insignia del Alba"], "d8": ["Plano: Guadaña Abisal", "Plano: Coraza del Abismo", "Plano: Lente Boreal", "Plano: Égida Glacial"], "d9": ["Plano: Guadaña del Yunque", "Plano: Pistón Primordial", "Plano: Corazón de Forja", "Plano: Reactor Ígneo"], "d10": ["Plano: Guadaña del Halo", "Plano: Reloj de Estrellas", "Plano: Prisma Seráfico", "Plano: Alas de Éter", "Plano: Prisma Arcano"],
	"d11": ["Plano: Lanza de Topacio", "Plano: Broca Solar", "Plano: Aguijón Cargado"], "d12": ["Plano: Pistolas Reales", "Plano: Ánfora Real", "Plano: Caparazón del Desierto"], "d13": ["Plano: Cañones de Titán", "Plano: Exotraje de Titán", "Plano: Coraza del Abismo"], "d14": ["Plano: Dagas del Campanero", "Plano: Carillón Boreal", "Plano: Lente Boreal"],
	"d15": ["Plano: Látigo de Lava", "Plano: Acople Sulfúrico", "Plano: Corazón de Forja"], "d16": ["Plano: Dagas del Molde", "Plano: Volante Maestro", "Plano: Pistón Primordial"], "d17": ["Plano: Látigo del Micelio", "Plano: Manto de Micelio", "Plano: Alas de Éter"], "d18": ["Plano: Dagas del Relojero", "Plano: Cronómetro Astral", "Plano: Reloj de Estrellas"]}
## Planos que pueden caer en cualquier lugar (por tipo de enemigo) y donde encontrarlos (se muestra en la forja)
const POOLS := {"normal": ["Plano: Estimulante de Éter", "Plano: Hoja de Colmena"], "elite": ["Plano: Coraza de Corteza", "Plano: Pistolas de Plasma", "Plano: Látigo de Plasma", "Plano: Dagas Gemelas"], "boss": ["Plano: Lanza del Eclipse", "Plano: Guadaña del Eclipse", "Plano: Espada de Plasma"]}
const SOURCES := {"normal": "enemigos normales (raro)", "elite": "unidades de élite", "boss": "jefes y objetivos de caza"}

static func get_r(id: String) -> Dictionary:
	for r in RECIPES: if r["id"] == id: return r
	return {}
static func by_bp(b: String) -> Dictionary:
	for r in RECIPES: if r["bp"] == b: return r
	return {}
static func have_bp(r: Dictionary) -> bool: return r["bp"] == "" or r["bp"] in Profile.d["bps"]
static func owned(r: Dictionary) -> bool:
	if r.is_empty(): return false
	if r["kind"] == "weapon": return bool(Profile.d["weapons"].get(r["id"], false))
	return r["kind"] == "gear" and bool(Profile.d["gear"].get(r["id"], false))
## Ids del equipo de una ranura (coraza | arma | acc | traje | dron).
static func of_slot(s: String) -> Array: return RECIPES.filter(func(r): return r.get("slot", "") == s).map(func(r): return r["id"])
## Un plano de arma ya no cae si esa arma esta fabricada/elegida.
static func bp_useful(b: String) -> bool:
	for r in RECIPES: if r["bp"] == b and r["kind"] == "weapon" and owned(r): return false
	return true
static func can_afford(r: Dictionary) -> bool:
	for m in r["cost"]: if int(Profile.d["mats"].get(m, 0)) < int(r["cost"][m]): return false
	return int(Profile.d["cr"]) >= int(r.get("cr", 0))
## Las variantes exigen tener ya el arma base de su clase.
static func req_ok(r: Dictionary) -> bool: return not r.has("req") or bool(Profile.d["weapons"].get(r["req"], false))
## Todo lo que falta para fabricar (vacío = se puede). Lo comprueba el sistema, no el menú.
static func missing(r: Dictionary) -> Array:
	Profile.load_p(); var o: Array = []
	if owned(r): return ["Ya fabricado"]
	if not have_bp(r): o.append("Falta el plano · " + source_of(r["bp"]))
	if r.has("lab") and not Research.done(r["lab"]): o.append("Investigación: " + String(Research.L[r["lab"]]["name"]))
	if not req_ok(r): o.append("Requiere " + String(get_r(r["req"])["name"]))
	if Profile.level() < int(r.get("lvl", 1)): o.append("Nivel %d" % int(r["lvl"]))
	if int(Profile.d["cr"]) < int(r.get("cr", 0)): o.append("Faltan %d créditos" % (int(r["cr"]) - int(Profile.d["cr"])))
	for m in r["cost"]: var f := int(r["cost"][m]) - int(Profile.d["mats"].get(m, 0)); if f > 0: o.append("Faltan %d × %s" % [f, m])
	return o
static func can_craft(r: Dictionary) -> bool: return missing(r).is_empty()
static func pay(cost: Dictionary) -> void:
	for m in cost: Profile.d["mats"][m] = int(Profile.d["mats"][m]) - int(cost[m])
## Entrega el objeto terminado (inventario, armas o equipo).
static func give(r: Dictionary) -> void:
	match String(r["kind"]):
		"item": Profile.d["items"][r["id"]] = int(Profile.d["items"].get(r["id"], 0)) + 1
		"comp": Profile.d["mats"][r["name"]] = int(Profile.d["mats"].get(r["name"], 0)) + 1; Profile.d["seen"][r["name"]] = true
		"weapon": Profile.d["weapons"][r["id"]] = true
		_: Profile.d["gear"][r["id"]] = true; Arsenal.auto(r)
	Track.add("craft"); Track.add("craft:" + String(r["kind"]))
## Fabricación directa: consume los materiales y entrega el objeto al momento (Foundry gestiona las que llevan tiempo).
static func craft(r: Dictionary) -> bool:
	if not can_craft(r): return false
	pay(r["cost"]); Profile.d["cr"] = int(Profile.d["cr"]) - int(r.get("cr", 0)); give(r); Profile.save(); return true
## Todas las fuentes de un plano (texto corto).
static func source_of(bp: String) -> String: var l := sources(bp); return l[0] if not l.is_empty() else "recompensa de operación"
static func sources(bp: String) -> Array:
	var o: Array = []
	for s in BP_SRC: if bp in BP_SRC[s]: o.append("élites y guardián de " + String(Mats.SRC[s]["name"]))
	for q in MissionDefs.OPS: if bp in q["reward"].get("bps", []): o.append("primera victoria en «%s»" % Items.nice(String(q["name"])))
	for i in Loot.ops_with("bp:" + bp): o.append("premio raro de «%s»" % Items.nice(String(MissionDefs.get_op(i)["name"])))
	for k in POOLS: if bp in POOLS[k]: o.append(SOURCES[k])
	for f in Factions.L: for q in Factions.L[f]["shop"]: if q[0] == "bp:" + bp: o.append("%s (rango %d)" % [Factions.L[f]["name"], q[4]])
	for q in Market.FIXED: if q[0] == "bp:" + bp: o.append("Mercado (nivel %d)" % q[4])
	return o
## Bonos del equipo puesto (ranuras de Arsenal).
static func bonus() -> Dictionary: Profile.load_p(); return Arsenal.gear_fx()

## Botín al morir un enemigo según el LUGAR (Mats.src): materiales propios, mineral, trofeo de jefe, planos, mods, polvo de éter, créditos y orbes de vida.
## exclude = planos ya obtenidos en esta partida · mult escala los materiales · la estadística de mod "loot" (Recolector) sube todas las probabilidades.
static func roll(e: Enemy, tier: int, exclude: Array = [], mult := 1.0) -> Dictionary:
	var r := {"mats": {}, "bps": [], "mods": [], "dust": 0, "cr": 0, "hp": 0, "items": {}}; var here := Mats.here(); var src := Mats.src
	var ev := Events.fx(int(MissionDefs.dungeon(src)["zone"]) if src.begins_with("d") else int(src.substr(1)) - 1); var lk := (1.0 + (float(e.player.ms.get("loot", 0.0)) if e.player != null else 0.0)) * float(ev.get("loot", 1.0)); var tm := (1.0 + 0.15 * tier) * lk
	var main: Array = {"alien": [here["alien"], 0.35], "mech": ["Componente Tecnológico", 0.4], "golem": ["Núcleo Biomecánico", 0.55]}[e.fam()]
	var big: bool = e.elite or e.boss or e.fam() == "golem"
	if randf() < float(main[1]) * tm * (3.0 if e.boss else 1.0) * mult: r["mats"][main[0]] = 1 + (1 if e.boss else 0)
	if randf() < (0.3 if big else 0.10) * tm * mult: _m(r, here["ore"], 1)
	if e.D.has("drop") and e.D["drop"][0] != main[0] and randf() < float(e.D["drop"][1]) * tm * mult: _m(r, e.D["drop"][0], 1 + (2 if e.boss else 0))   # material propio de la especie
	if big and randf() < 0.22 * lk * mult: _m(r, "Datos del Nido", 1)
	if src.begins_with("d") and randf() < (0.5 if big else 0.2) * tm * mult: _m(r, "Regolito Plateado", 1 + randi() % 2)
	if e.boss:
		_m(r, here["ore"], 3 + randi() % 2); _m(r, "Cristal de Éter", 1 + randi() % 2)
		if e.final_boss and here.has("boss"): _m(r, here["boss"], 1)
		if e.final_boss and src.begins_with("d"): _m(r, "Núcleo Cognitivo", 1 + (1 if randf() < 0.12 * tier else 0))
		if e.final_boss and randf() < 0.2 * lk: r["items"]["catalizador"] = 1
	# planos
	var pool := "boss" if e.boss else ("elite" if big else "normal")
	if randf() < {"boss": 1.0, "elite": 0.12, "normal": 0.02}[pool] * (1.0 + 0.1 * tier) * lk:
		var local: Array = BP_SRC.get(src, []) if pool != "normal" else []; var cand := _cand(local, exclude)
		if cand.is_empty():
			for k in (["elite", "normal"] if pool == "elite" else [pool]): cand.append_array(_cand(POOLS[k], exclude))
		if not cand.is_empty(): r["bps"].append(cand[randi() % cand.size()])
		elif e.boss: r["mods"].append(Mods.roll(src, true))   # sin planos pendientes: un mod más
	# mods y mejoras
	if randf() < ({"boss": 1.0, "elite": 0.14, "normal": 0.03}[pool]) * lk: r["mods"].append(Mods.roll(src, e.boss))
	if e.boss: r["dust"] = 90 + randi() % 60; r["cr"] = 200 + randi() % 150
	else:
		if randf() < (0.6 if big else 0.16) * lk: r["dust"] = randi_range(12, 22) if big else randi_range(4, 9)
		if randf() < 0.25: r["cr"] = randi_range(6, 18) * (3 if big else 1)
		if randf() < 0.07: r["hp"] = 15
	r["dust"] = int(int(r["dust"]) * float(ev.get("dust", 1.0)))
	return r
## Cofre de mazmorra: mineral del lugar, éter, polvo, créditos y buenas probabilidades de plano local o mod.
static func chest(tier: int, exclude: Array = []) -> Dictionary:
	var src := Mats.src; var r := {"mats": {Mats.ore(): 1 + randi() % 2, "Cristal de Éter": 1}, "bps": [], "mods": [], "dust": randi_range(25, 45), "cr": randi_range(60, 130) * (1 + tier), "hp": 25, "items": {}}
	if randf() < 0.4: _m(r, "Datos del Nido", 1)
	if src.begins_with("d"): _m(r, "Helio-3", 1 + randi() % 2); _m(r, "Regolito Plateado", 1)
	if randf() < 0.30 + 0.05 * tier: var c := _cand(BP_SRC.get(src, POOLS["elite"]), exclude); if not c.is_empty(): r["bps"].append(c[randi() % c.size()])
	if randf() < 0.5 + 0.05 * tier: r["mods"].append(Mods.roll(src, false))
	return r
static func _m(r: Dictionary, m: String, n: int) -> void: r["mats"][m] = int(r["mats"].get(m, 0)) + n
static func _cand(l: Array, exclude: Array) -> Array: return l.filter(func(b): return not (b in Profile.d["bps"]) and not (b in exclude) and bp_useful(b))
