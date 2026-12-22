extends SceneTree
# Comprueba que cada variante tiene hojas propias y se usan al equiparla (tests/variants_chk.gd)
var fails := 0
func ok(c: bool, m: String) -> void:
	if not c: fails += 1; print("FALLO: ", m)
func _init() -> void:
	var hs := HeroSprites.new()
	for id in WeaponDefs.VARIANTS:
		ok(HeroSprites.skin_of(id) == id, id + ": sin hojas propias")
		ok(hs.ensure(id + "_combat_idle"), id + "_combat_idle no carga"); var hm := HeroMoves.new(); hm.ensure(WeaponDefs.cls_of(id), id)
		ok(hm.ok and hm.skin == id and hm.layer("l1", 0, 0, true)[1].size.x > 4.0, id + ": atlas propio del arma")
	ok(HeroSprites.skin_of("sword") == "sword" and HeroSprites.skin_of("scythe") == "scythe", "armas base conservan su aspecto")
	Profile.d = {}; Profile.load_p(); var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.set_class("scythe_void"); ok(m.player.cmb.skin == "scythe_void" and m.player.cmb.cls == "scythe", "equipar variante fija skin y clase base")
	m.set_class("scythe"); ok(m.player.cmb.skin == "", "arma base: sin skin")
	print("---- ", "TODO OK" if fails == 0 else "FALLOS %d" % fails); quit()
