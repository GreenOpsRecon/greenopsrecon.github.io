class_name ShipDummy
extends Enemy
## Maniquí de la sala de entrenamiento: para el combate es un enemigo más (golpes, habilidades, estados), pero no se mueve, no pega y no muere. El dibujo es el del objeto colocado: se sacude al recibir.
var g: Node; var sprs: Array = []; var _sh := 0.0; var _dir := Vector2.RIGHT
static func make(game: Node, w: Vector2, sp: Array) -> ShipDummy:
	var o := ShipDummy.new(); o.g = game; o.sprs = sp; o.kind = "maniqui"; o.role = "golem"; o.world = w; o.home = w; o.map = game.player.map; o.grid = game.player.map.dgrid; o.player = game.player; o.D = {"armor": 1.0, "h": 1.0, "name": "Maniquí"}; o.M = {}; o.max_hp = 1.0e9; o.hp = 1.0e9; o.face = Vector2(0, 1); o.hpy = -96.0
	o.spr = Sprite2D.new(); o.add_child(o.spr); o.base = Node2D.new(); o.add_child(o.base); o.tele = Telegraph.new(); o.add_child(o.tele); o.shadow = Polygon2D.new(); o.add_child(o.shadow); o.hpbar = HpBar.new(); o.hpbar.visible = false; o.add_child(o.hpbar); o.add_to_group("enemies"); o.position = Iso.to_px(w.x, w.y); return o
func _physics_process(dt: float) -> void:
	if ShipTrain.free_cd and is_instance_valid(player) and player.world.distance_to(world) < 9.0: player.cmb.skill_cd = 0.0; player.cmb.air_cd = 0.0; player.cmb.heavy_cd = 0.0; player.cmb.ult = 100.0
	slow_t = maxf(0.0, slow_t - dt); vuln_t = maxf(0.0, vuln_t - dt)
	if burn_t > 0.0:
		burn_t -= dt; _bt -= dt
		if _bt <= 0.0: _bt = 0.5; _count(burn_dps * 0.5); Fx.pop(map.sorter, world, str(int(burn_dps * 0.5)), Color(1, 0.6, 0.25))
	if _sh > 0.0 or flash > 0.0:
		_sh = maxf(0.0, _sh - dt * 4.0); flash = maxf(0.0, flash - dt); var k := _dir * sin(_sh * 26.0) * 5.0 * _sh; var c := Color(1.9, 1.7, 1.5) if flash > 0.0 else Color.WHITE
		for s in sprs: if is_instance_valid(s): s.position = s.get_meta("p0", s.position) + k; s.modulate = c
func take_damage(amount: float, kdir: Vector2, _kb := 5.0, _stagger := 0.35, crit := false, _up := 0.0) -> void:
	if vuln_t > 0.0: amount *= 1.0 + vuln_k
	flash = 0.09; _sh = 1.0; _dir = (Iso.to_px(kdir.x, kdir.y) - Iso.to_px(0, 0)).normalized() if kdir != Vector2.ZERO else Vector2.RIGHT
	for s in sprs: if is_instance_valid(s) and not s.has_meta("p0"): s.set_meta("p0", s.position)
	if crit: Fx.pop(map.sorter, world + Vector2(0, -0.4), "¡CRÍTICO! %d%s" % [int(amount), _tag], Color(1, 0.75, 0.2))
	else: Fx.pop(map.sorter, world, str(int(amount)) + _tag, _tcol)
	_count(amount)
func _count(a: float) -> void: ShipTrain.hit(g, a)
func launch(_k: Vector2, _b: float, _u: float) -> bool: return false
func expose(_s: float) -> void: pass
func parried() -> void: pass
func blink_to(_c: Vector2, _d: float, _b := Vector2.ZERO) -> bool: return false
func _set_state(_s: St) -> void: pass
func _move(_v: Vector2, _d: float, _f := false) -> void: pass
func _die(_k: Vector2) -> void: pass
func apply_diff(_m: Dictionary) -> void: pass
