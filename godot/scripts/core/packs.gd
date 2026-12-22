class_name Packs
## Paquetes de los planetas 3-6 (`p_z3.pck` … `p_z6.pck`: arte de la zona y su jefe, tools/build_web.py). En la web se descargan la primera vez que despliegas allí
## (window.eclPack de index.html); en escritorio van junto al ejecutable y en el editor las imágenes ya están en res://.
static func ready_for(z: int) -> bool: return ResourceLoader.exists(Zone.DIRS[z] + "Tilesets/terrain_atlas.png")
static func _mount(n: String) -> bool:
	for p in ["/%s.pck" % n, OS.get_executable_path().get_base_dir().path_join("%s.pck" % n)]:
		if FileAccess.file_exists(p) and ProjectSettings.load_resource_pack(p): return true
	return false
## Deja disponible la zona z (0-5) mostrando el progreso en `ui`. Devuelve false si no se pudo descargar.
static func fetch(z: int, ui: Node) -> bool:
	var n := "p_z%d" % (z + 1); var tree := ui.get_tree()
	if _mount(n) and ready_for(z): return true
	if not OS.has_feature("web"): return false
	var bg := ColorRect.new(); bg.color = Color(0.01, 0.02, 0.05, 0.94); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.z_index = 100; bg.process_mode = Node.PROCESS_MODE_ALWAYS; ui.add_child(bg)
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.add_theme_constant_override("separation", 14); bg.add_child(v)
	var l := UiKit.label(v, "SALTO A " + String(MissionDefs.ZONE_OF[z]).split(" · ")[1].split(",")[0], 26, Color(0.6, 0.95, 1)); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := ProgressBar.new(); b.custom_minimum_size = Vector2(420, 18); b.max_value = 1.0; b.show_percentage = false; v.add_child(b)
	var s := UiKit.label(v, "Descargando el planeta (solo la primera vez)…", 15, Color(0.75, 0.85, 0.95)); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	JavaScriptBridge.eval("window.eclPack && window.eclPack('%s')" % n, true); var p := 0.0
	while p >= 0.0 and p < 2.0:
		await tree.process_frame; var q: Variant = JavaScriptBridge.eval("window.eclPacks && window.eclPacks['%s'] !== undefined ? window.eclPacks['%s'] : -1" % [n, n], true)
		p = float(q) if q != null else -1.0; b.value = clampf(p, 0.0, 1.0)
	var ok := p >= 2.0 and _mount(n) and ready_for(z)
	if not ok: s.text = "No se pudo descargar el planeta. Revisa la conexión e inténtalo de nuevo."; await tree.create_timer(2.6).timeout
	bg.queue_free(); return ok
