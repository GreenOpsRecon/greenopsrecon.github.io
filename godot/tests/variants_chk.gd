extends SceneTree
# Comprueba que cada variante tiene hojas propias y se usan al equiparla (tests/variants_chk.gd)
var fails := 0
func ok(c: bool, m: String) -> void:
	if not c: fails += 1; print("FALLO: ", m)
func _init() -> void:
	var hs := HeroSprites.new()
	for id in WeaponDefs.VARIANTS:
		ok(HeroSprites.skin_of(id) == id, id + ": sin hojas propias")
		for clip in ["combat_idle", "run", "hit_reaction", "forward_roll", "skill_cast"]:
			ok(hs.ensure(id + "_" + clip), id + "_" + clip + " no carga")
	for clip in ["combat_idle", "melee_attack_1", "melee_attack_2", "melee_attack_3", "heavy_attack", "charged_attack", "run_attack", "air_attack", "block", "ultimate", "walk_forward", "sprint"]:
		ok(hs.ensure("dagger_" + clip), "dagger_" + clip + " no carga")
	ok(HeroSprites.skin_of("sword") == "sword" and HeroSprites.skin_of("scythe") == "scythe", "armas base conservan su aspecto")
	Profile.d = {}; Profile.load_p(); var m: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	m.set_class("scythe_void"); ok(m.player.cmb.skin == "scythe_void" and m.player.cmb.cls == "scythe", "equipar variante fija skin y clase base")
	m.set_class("scythe"); ok(m.player.cmb.skin == "", "arma base: sin skin")
	print("---- ", "TODO OK" if fails == 0 else "FALLOS %d" % fails); quit()
