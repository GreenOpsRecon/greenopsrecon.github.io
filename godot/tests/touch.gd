extends SceneTree
## Botones táctiles: iconos de cada clase, recargas visibles y reparto de toques.  -- [PREFIJO de capturas]
var bad := 0
func ck(n: String, ok: bool) -> void: print("OK    " if ok else "FALLO ", n); if not ok: bad += 1
func _init() -> void:
	var a := OS.get_cmdline_user_args(); Input.emulate_touch_from_mouse = true
	var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); for i in 6: await process_frame
	for w in WeaponDefs.BASE: Profile.d["weapons"][w] = true
	var q := Arsenal.eq(); q["prim"] = "sword"; q["sec"] = "pistol"; q["mel"] = "scythe"; m.set_class("sword"); Profile.d["items"] = {"inyector": 3, "estim": 1}
	ck("en la nave solo saltar y esquivar", m.tbtns.map(func(b): return b.prop) == ["want_jump", "want_dodge"])
	for i in 20: await process_frame
	if a.size(): root.get_texture().get_image().save_png(a[0] + "_nave.png")
	m.load_map("z1", true); for i in 5: await process_frame
	ck("en misión, los ocho", m.tbtns.size() == 8)
	for c in WeaponDefs.BASE:
		m.set_class(c, true); await process_frame; var ok := true
		for b: TouchBtn in m.tbtns: ok = ok and ItemIcon.item_tex(b.icon()) != null
		ck("iconos " + c, ok)
	var bt := func(p: String) -> TouchBtn: return m.tbtns.filter(func(b): return b.prop == p)[0]
	for c in ["sword", "pistol"]:
		m.set_class(c, true); await process_frame; var p: Player = m.player; var sk: TouchBtn = bt.call("want_skill"); p.inv = 99.0
		ck(c + ": habilidad lista", sk.state()[3]); var e := InputEventScreenTouch.new(); e.index = 1; e.pressed = true; e.position = sk.get_global_rect().get_center(); m._input(e)
		await physics_frame; await physics_frame; ck(c + ": el toque lanza la habilidad y empieza la recarga", p.cmb.skill_cd > 1.0 and not sk.state()[3] and sk.state()[0] > 0.8 and sk.down); e.pressed = false; m._input(e); ck(c + ": al soltar se apaga", not sk.down)
		p.cmb.ult = 62.0; p.cmb.heavy_cd = 0.7; p.cmb.dodge_cd = 0.3; ck(c + ": ultimate al 62 %", is_equal_approx(bt.call("want_ult").state()[2], 0.62)); ck(c + ": pesado recargando", not bt.call("heavy_held").state()[3])
		if a.size(): p.cmb.skill_cd *= 0.6; await process_frame; await process_frame; root.get_texture().get_image().save_png("%s_%s.png" % [a[0], c])
		p.cmb.ult = 100.0; p.cmb.skill_cd = 0.0; for i in 40: await process_frame
		if a.size(): root.get_texture().get_image().save_png("%s_%s2.png" % [a[0], c])
	print("TODO OK" if bad == 0 else "%d FALLOS" % bad); quit()
