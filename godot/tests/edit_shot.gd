extends SceneTree
# Capturas del editor de la nave: xvfb … -s tests/edit_shot.gd -- carpeta [muestra] [touch]
var out := ""; var m: Node; var n := 0
func _init() -> void: _go.call_deferred()
func shot(nm: String) -> void:
	for i in 14: await process_frame
	root.get_texture().get_image().save_png("%s/e%d_%s.png" % [out, n, nm]); n += 1
func _go() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; Profile.test(); Profile._fill(); Profile.d["ship"] = {}; Ship.d()
	if "muestra" in a: Ship.d()["lay"] = Ship.expand(ShipDemo.lay())
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 8: await process_frame
	if m.menu: m.menu.queue_free(); m.menu = null
	m.radio.on = false; m.busy = false; m.open_build(); var e: ShipEdit = m.editor
	if e == null: print("no abre: menu ", m.menu, " armas ", Profile.d["weapons"].size(), " modo ", m.mode); quit(); return
	create_timer(60.0).timeout.connect(quit)
	if "touch" in a: e.touch = true
	await shot("inicio"); e._cats("mob"); e._choose("sofa3"); e._aim(Iso.to_px(26.5, 24.2)); await shot("sofa"); e._aim(Iso.to_px(24.0, 20.2)); await shot("choca")
	e.cancel(); e._cats("hab"); e._choose("r:lib"); e._aim(Iso.to_px(31, 27)); await shot("sala"); e.cancel(); e.sel = {"k": "room", "i": 1}; e.tab = "st"; e._info(); await shot("ficha")
	e.sel = {"k": "door", "key": "1-2"}; e._info(); await shot("puerta"); e._cats("luz"); e.sel = {"k": "obj", "i": Ship.lay()["obj"].filter(func(o): return o["o"] == "lampara_pie")[0]["i"]}; e._info(); await shot("lampara"); e._slots_win(); await shot("ranuras")
	e._shut(); e._cats("esp"); e.sel = {}; e.look = ""; e._fit_all(); e._info(); await shot("nave"); e.leave(); for i in 5: await process_frame
	print("editor OK"); quit()
