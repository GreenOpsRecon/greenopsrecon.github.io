class_name Packs
## Paquetes de recursos que no viajan en el principal (tools/build_web.py): `w_<arma>` (atlas de combate), `m_<arma>` (coreografía propia de una variante), `i_<arma>` (figura del Arsenal), `p_z1`…`p_z6` (arte de cada zona),
## `e_<especie>` (enemigos y jefes). En la web se descargan cuando hacen falta (window.eclPack de index.html); en escritorio van junto al ejecutable
## y en el editor los recursos ya están en res://.
static var _in := {}                 # paquetes disponibles
static var _bg: Array = []           # cola de descarga en segundo plano
static var _tick := 0.0
static var _now := {}                # próxima comprobación de cada paquete urgente (ms)

## Archivo que demuestra que un paquete está montado.
static func _mark(n: String) -> String:
	var k := n.substr(2)
	match n.substr(0, 2):
		"p_": return Zone.DIRS[int(k.substr(1)) - 1] + "Tilesets/terrain_atlas.png"
		"e_": return Enemy.ROOT + k + "/idle.bin"
		"i_": return HeroSprites.ROOT + "Spritesheets/Idle/%s_combat_idle.png" % k
	if n.begins_with("m_"): return "%sown/%s_0.bin" % [HeroMoves.ROOT, k]
	return "%s%s/%s_0.bin" % [HeroMoves.ROOT, k.split("_")[0], k]
static func has(n: String) -> bool:
	if _in.has(n): return true
	var m := _mark(n); var ok := ResourceLoader.exists(m) if not m.ends_with(".bin") else FileAccess.file_exists(m)
	if not ok:
		for p in ["/%s.pck" % n, OS.get_executable_path().get_base_dir().path_join("%s.pck" % n)]:
			if FileAccess.file_exists(p) and ProjectSettings.load_resource_pack(p): ok = true; break
	if ok: _in[n] = true
	return ok
static func missing(l: Array) -> Array: return l.filter(func(n): return not has(n))

## Paquetes de un arma: atlas de su clase y, si tiene modelo propio, el suyo.
static func weapon(wid: String) -> Array:
	if wid == "": return []
	var c := WeaponDefs.cls_of(wid); var sk := HeroSprites.skin_of(wid); var src: String = HeroMoves.data("recolor").get(sk, {}).get("src", sk)
	return ["w_" + c] + ([] if src == c else ["w_" + src]) + (["m_" + sk] if not HeroMoves.own(sk).is_empty() else [])
static func weapons() -> Array:
	var q := Arsenal.eq(); var l: Array = []
	for s in Arsenal.WSLOTS: for n in weapon(q[s]): if not n in l: l.append(n)
	return l + Bots.packs()
## Arte de la zona z (0-5) y sus tres especies; `extra` = guardianes o jefes.
static func zone(z: int, extra: Array = [], art := -1) -> Array:
	var l: Array = ["p_z%d" % ((art if art >= 0 else z) + 1)]
	for r: String in ["alien", "mech", "golem"] + extra: var n := "e_" + (r.substr(1) if r.begins_with("=") else Mobs.pick(r, z)); if not n in l: l.append(n)
	return l
static func open_zone(z: int) -> Array: return zone(z, [ZoneEvents.BOSS["z%d" % (z + 1)][0]])
static func op(od: Dictionary) -> Array:
	var ex: Array = []; for s in od.get("stages", []): if s.has("kind"): ex.append(s["kind"])
	return zone(int(od.get("zone", 1)), ex, 6 if od.get("dun", false) else -1)   # las lunas comparten arte propio (p_z7)

static func _js(n: String) -> float:
	var q: Variant = JavaScriptBridge.eval("window.eclPacks && window.eclPacks['%s'] !== undefined ? window.eclPacks['%s'] : -1" % [n, n], true); return float(q) if q != null else -1.0
static func _ask(n: String) -> void: JavaScriptBridge.eval("window.eclPack && window.eclPack('%s')" % n, true)

## Pide paquetes sin interrumpir la partida (de uno en uno).
static func bg(l: Array) -> void:
	if OS.has_feature("web"): for n in l: if not n in _bg and not has(n): _bg.append(n)
## Lo necesita ya la pantalla: se descarga aunque haya otros en la cola. true cuando está listo; se puede llamar en cada fotograma.
static func now(n: String) -> bool:
	if _in.has(n): return true
	var ms := Time.get_ticks_msec()
	if ms < int(_now.get(n, 0)): return false
	if has(n): return true
	var bad := OS.has_feature("web") and _js(n) < 0.0
	if bad: _ask(n)
	_now[n] = ms + (1500 if bad else 100); return false
## Avanza la cola; devuelve el paquete que acaba de quedar listo ("" si ninguno).
static func poll(dt: float) -> String:
	if _bg.is_empty(): return ""
	_tick -= dt
	if _tick > 0.0: return ""
	_tick = 0.25; var n: String = _bg[0]; var p := _js(n)
	if p >= 2.0: _bg.pop_front(); return n if has(n) else ""
	if p < 0.0:
		if _in.has("?" + n): _bg.pop_front(); _in.erase("?" + n); return ""   # falló una vez: se volverá a pedir cuando haga falta de verdad
		_in["?" + n] = true; _ask(n)
	return ""

## Deja disponibles los paquetes `l` mostrando el progreso. Devuelve false si alguno no se pudo descargar.
static func fetch(l: Array, ui: Node, title: String) -> bool:
	l = missing(l)
	if l.is_empty(): return true
	if not OS.has_feature("web"): push_error("faltan paquetes: %s" % [l]); return false
	var bk := ColorRect.new(); bk.color = Color(0.01, 0.02, 0.05, 0.94); bk.set_anchors_preset(Control.PRESET_FULL_RECT); bk.z_index = 100; bk.process_mode = Node.PROCESS_MODE_ALWAYS; ui.add_child(bk)
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 14); bk.add_child(v)
	var t := UiKit.label(v, title, 26, Color(0.6, 0.95, 1)); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := ProgressBar.new(); b.custom_minimum_size = Vector2(420, 18); b.max_value = 1.0; b.show_percentage = false; v.add_child(b)
	var s := UiKit.label(v, "", 15, Color(0.75, 0.85, 0.95)); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mb := {}; var tot := 0.0; var bad := false
	for n in l:
		var z: Variant = JavaScriptBridge.eval("window.eclSize ? window.eclSize('%s') : 1e6" % n, true); mb[n] = maxf(1.0, float(z) if z != null else 1.0e6) / 1048576.0; tot += mb[n]
		if _js(n) < 0.0: _ask(n)
	while not bad:
		await ui.get_tree().process_frame; var got := 0.0; var left := false
		for n in l:
			var p := _js(n); if p < 0.0: bad = true
			if p < 2.0: left = true
			got += clampf(p, 0.0, 1.0) * mb[n]
		b.value = got / tot; s.text = "Descargando %.0f de %.0f MB (solo la primera vez)" % [got, tot]
		if not left: break
	var ok := not bad and missing(l).is_empty()
	if not ok: s.text = "No se pudo completar la descarga. Revisa la conexión e inténtalo de nuevo."; await ui.get_tree().create_timer(2.6).timeout
	bk.queue_free(); return ok
