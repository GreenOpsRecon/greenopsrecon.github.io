class_name Player
extends Node2D
## Protagonista: 8 direcciones, idle y ciclo de caminar (sprites 2D billboard).
const DIRS := ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
const WALK := 4.2
const RUN := 7.0
const RADIUS_SPR := 2.2   # altura visual en metros
var grid: ShipGrid
var map: ShipMap
var world := Vector2.ZERO   # (X, Z)
var height := 0.0
var joy := Vector2.ZERO     # joystick tactil (x derecha, y arriba)
var dir := 0
var spr: AnimatedSprite2D

signal died
var hp := 100.0
var maxhp := 100.0
var dead := false
var can_fight := false      # solo en zonas (no en la nave)
var kills := 0
var face := Vector2(0, 1)   # direccion de mirada (mundo)
var dodge_t := -1.0; var dodge_v := Vector2.ZERO
var inv := 0.0; var flash := 0.0; var stun := 0.0
var ovl: ColorRect; var _zt: Tween; var _zb := Vector2.ZERO; var recoil := Vector2.ZERO; var _gcd := 0.0; var _half := 0
var want_skill := false; var want_sword := false; var want_attack := false; var want_dodge := false; var want_jump := false      # pulsaciones del HUD tactil
var heavy_held := false; var block_held := false                                # botones tactiles mantenidos
var move_mult := 1.0; var lock_face := false
var jy := 0.0; var jv := 0.0                                                    # altura y velocidad vertical del salto (m)
var cam: Camera2D
var cmb: PlayerCombat
var sword: Sword
const DODGE_T := 0.28

var spr_base: Node2D        # pivote en los pies: aqui se aplican rebote, escala e inclinacion
var shadow: Polygon2D

func setup(g: ShipGrid, spawn: Vector2) -> void:
	grid = g; world = spawn
	spr = AnimatedSprite2D.new()
	var sf := SpriteFrames.new(); sf.remove_animation("default")
	var tex_h := 0.0
	for d in DIRS:
		for f in ["idle", "walk1", "walk2"]:
			var t: Texture2D = load("res://assets/hero/%s_%s.png" % [d, f])
			tex_h = t.get_height()
			var im: Image = t.get_image(); im.generate_mipmaps(); t = ImageTexture.create_from_image(im)   # mipmaps reales (en movil faltaban y el sprite se veia traslucido)
			var an := "pose_%s_%s" % [d, f]
			sf.add_animation(an); sf.set_animation_speed(an, 1); sf.set_animation_loop(an, false); sf.add_frame(an, t)
	ARM = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hero/arm.json"))
	for d in ARM:
		var tb: Texture2D = load("res://assets/hero/body_%s.png" % d)
		var imb: Image = tb.get_image(); imb.generate_mipmaps()
		sf.add_animation("pose_%s_body" % d); sf.add_frame("pose_%s_body" % d, ImageTexture.create_from_image(imb))
		var ta: Texture2D = load("res://assets/hero/arm_%s.png" % d)
		var ima: Image = ta.get_image(); ima.generate_mipmaps(); arm_tex[d] = ImageTexture.create_from_image(ima)
	spr.sprite_frames = sf
	fx_box = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hero/fx/fx.json"))
	var sc := RADIUS_SPR * Iso.CP * Iso.S / tex_h
	spr.scale = Vector2(sc, sc); spr.centered = true
	spr.offset = Vector2(0, -tex_h / 2.0 + 2)   # pies en el origen
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shadow = Polygon2D.new(); var pts := PackedVector2Array()
	for k in 24: pts.append(Vector2(cos(TAU * k / 24) * 0.45 * Iso.S * Iso.C * 1.4, sin(TAU * k / 24) * 0.45 * Iso.S * Iso.C * 0.75))
	shadow.polygon = pts; shadow.color = Color(0, 0, 0, 0.38); shadow.z_index = -1
	add_child(shadow)
	spr_base = Node2D.new(); add_child(spr_base); spr_base.add_child(spr)
	for k in 2:
		var f := Sprite2D.new(); f.centered = false; f.visible = false; f.z_index = 2; f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		spr_base.add_child(f); if k == 0: fxs = f
		else: fxs2 = f
	arm = Sprite2D.new(); arm.centered = false; arm.visible = false; arm.z_index = 2
	arm.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; spr.add_child(arm)
	spr.play("pose_S_idle"); spr.speed_scale = 0.0
	sword = Sword.new(); add_child(sword); sword.setup(map.sorter); cmb = PlayerCombat.new(self); cmb.sword = sword
	var cl := CanvasLayer.new(); cl.layer = 40; add_child(cl)
	ovl = ColorRect.new(); ovl.color = Color(1, 1, 1, 0); ovl.set_anchors_preset(Control.PRESET_FULL_RECT); ovl.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(ovl)
	_place()

## Fotograma de impacto: destello de pantalla completa (blanco/cian/rojo) que se desvanece.
func screen_flash(a: float, col: Color, dur: float) -> void:
	if ovl == null: return
	ovl.color = Color(col, a); var tw := create_tween(); tw.tween_property(ovl, "color:a", 0.0, dur)

## Golpe de zoom de camara (k = fraccion de zoom) que vuelve al valor base.
func punch(k: float) -> void:
	if cam == null: return
	if _zt == null or not _zt.is_valid(): _zb = cam.zoom
	else: _zt.kill()
	cam.zoom = _zb * (1.0 + k); _zt = create_tween(); _zt.tween_property(cam, "zoom", _zb, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## Imagen residual (estela) del fotograma actual.
func ghost() -> void:
	var g := Sprite2D.new(); var src_ok := fxs.visible and fxs.texture != null
	if src_ok: g.texture = fxs.texture; g.centered = false; g.offset = fxs.offset
	else: g.texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame); g.centered = true; g.offset = spr.offset
	var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; g.material = mat
	g.modulate = Color(0.35, 0.8, 1.0, 0.5); map.sorter.add_child(g)
	g.global_transform = (fxs if src_ok else spr).global_transform; g.z_index = -1
	var tw := g.create_tween(); tw.tween_property(g, "modulate:a", 0.0, 0.26); tw.tween_callback(g.queue_free)

var vel := Vector2.ZERO     # velocidad en el mundo (m/s), con aceleracion
var stride := 0.0           # fase del paso (1.0 = un ciclo completo: izq+der), avanza con la distancia recorrida
var lean := 0.0             # inclinacion suavizada
var squash := 0.0           # impulso de aplastamiento (cambio de direccion / parada)
var t_idle := 0.0
var _dir_prev := 0
var _was_moving := false
const ACCEL := 26.0
const DECEL := 34.0
const STEP_LEN := 1.9       # metros por ciclo completo (dos pasos) al caminar

func _physics_process(dt: float) -> void:
	var k := Input.is_physical_key_pressed
	var ix: float = (1.0 if (k.call(KEY_D) or k.call(KEY_RIGHT)) else 0.0) - (1.0 if (k.call(KEY_A) or k.call(KEY_LEFT)) else 0.0)
	var iy: float = (1.0 if (k.call(KEY_W) or k.call(KEY_UP)) else 0.0) - (1.0 if (k.call(KEY_S) or k.call(KEY_DOWN)) else 0.0)
	var mag := 1.0
	if joy.length() > 0.15: ix = joy.x; iy = joy.y; mag = minf(1.0, joy.length())
	var moving := absf(ix) + absf(iy) > 0.0
	var run: bool = k.call(KEY_SHIFT) or joy.length() > 0.95
	var target := Vector2.ZERO
	if dead:
		fxs.visible = false; fxs2.visible = false; fx_k = 0.0; spr.visible = true
		if arm.visible: arm.visible = false; spr.play("pose_%s_idle" % DIRS[dir])
		spr_base.rotation = lerpf(spr_base.rotation, PI / 2.0, 1.0 - exp(-8.0 * dt)); spr_base.position.y = lerpf(spr_base.position.y, 10.0, 0.2); spr.modulate.a = maxf(0.25, spr.modulate.a - dt * 0.5); return
	var busy := cmb.update(dt, k, Vector2(ix, iy))
	if busy: moving = false
	if moving:
		var m := Iso.screen_to_world(ix, iy)
		target = m * (RUN if run else WALK) * mag * move_mult
		var nd := Iso.dir8(m.x, m.y)
		if not lock_face:
			if nd != dir: squash = 0.5; _dir_prev = dir
			dir = nd; face = m
	# aceleracion / frenado suaves
	var rate := ACCEL if moving else DECEL
	vel = vel.move_toward(target, rate * dt)
	if dodge_t >= 0.0: vel = dodge_v * (1.0 - 0.45 * dodge_t / DODGE_T)
	var spd := vel.length()
	if spd > 0.01:
		var nx: float = world.x + vel.x * dt; var nz: float = world.y + vel.y * dt
		var before := world
		if _free(nx, nz): world = Vector2(nx, nz)
		elif _free(nx, world.y): world.x = nx; vel.y = 0.0
		elif _free(world.x, nz): world.y = nz; vel.x = 0.0
		else: vel = Vector2.ZERO
		stride += world.distance_to(before) / (STEP_LEN * (1.25 if run else 1.0))
	_animate(dt, spd, run, moving)
	recoil = recoil.lerp(Vector2.ZERO, 1.0 - exp(-16.0 * dt)); _gcd -= dt
	if _gcd <= 0.0 and cmb.ghosting(): _gcd = 0.05; ghost()
	var hs := int(stride * 2.0)
	if hs != _half: _half = hs; if run and spd > 3.0 and jy <= 0.02 and cmb.cls != "": Pix.dust(map.sorter, world, 2, 70.0)
	spr.position.y = -jy * Iso.CP * Iso.S       # altura del salto (la sombra queda en el suelo)
	cmb.update_sword(dt, _ps)
	_place()

## Animacion procedural sobre los 3 fotogramas por direccion: ciclo de paso por distancia,
## rebote vertical, estirar/aplastar, inclinacion segun la marcha, respiracion en reposo.
func _animate(dt: float, spd: float, run: bool, moving: bool) -> void:
	var d: String = DIRS[dir]
	body_on = false; shown = d
	if cmb.posing() or cmb.draw_k > 0.5: _fx_pose(dt, d); _was_moving = false; return
	if fx_k > 0.0 or fxs.visible: _hide_fx(dt)
	_ps = cmb.pose(dt); spr.modulate = Color.WHITE
	var sf: float = clampf(spd / RUN, 0.0, 1.0)
	if spd > 0.35:
		var ph := fposmod(stride, 1.0)
		# 4 poses por ciclo: contacto A, paso, contacto B, paso
		var f: String = ["walk1", "idle", "walk2", "idle"][int(ph * 4.0) % 4]
		spr.play("pose_%s_%s" % [d, f]); spr.speed_scale = 0.0
		# rebote: minimo en contacto, maximo en el paso (dos veces por ciclo)
		var bob := absf(sin(ph * TAU)) * (2.6 if not run else 4.2) * (0.5 + 0.5 * sf)
		spr_base.position.y = -bob
		# estirar al subir, aplastar al contacto
		var st := 1.0 + 0.035 * (absf(sin(ph * TAU)) - 0.5) * (1.0 + (0.6 if run else 0.0))
		spr_base.scale = Vector2(1.0 / st, st) * Vector2(1.0 + squash * 0.06, 1.0 - squash * 0.06)
		# inclinacion hacia el avance (en pantalla) y balanceo suave
		var scr := Vector2((vel.x - vel.y) * Iso.C, (vel.x + vel.y) * Iso.C)
		var tl := clampf(scr.x / RUN, -1.0, 1.0) * (0.07 if not run else 0.13)
		lean = lerpf(lean, tl, 1.0 - exp(-12.0 * dt))
		spr_base.rotation = lean + sin(ph * TAU) * 0.018 * (1.0 + (1.0 if run else 0.0))
		spr_base.skew = -lean * 0.35
		shadow.scale = Vector2(1.0 - 0.12 * (bob / 4.0), 1.0 - 0.12 * (bob / 4.0))
		t_idle = 0.0
	else:
		# reposo: pose quieta con respiracion
		t_idle += dt
		spr.play("pose_%s_idle" % d); spr.speed_scale = 0.0
		var br := sin(t_idle * 2.2) * 0.012
		spr_base.position.y = lerpf(spr_base.position.y, 0.0, 1.0 - exp(-16.0 * dt))
		spr_base.scale = spr_base.scale.lerp(Vector2(1.0 - br * 0.5, 1.0 + br), 1.0 - exp(-14.0 * dt))
		lean = lerpf(lean, 0.0, 1.0 - exp(-10.0 * dt))
		spr_base.rotation = lean; spr_base.skew = 0.0
		shadow.scale = shadow.scale.lerp(Vector2.ONE, 1.0 - exp(-10.0 * dt))
		if _was_moving: squash = -0.6   # al parar: pequeno rebote
	_was_moving = spd > 0.35
	squash = lerpf(squash, 0.0, 1.0 - exp(-14.0 * dt))

func _free(x: float, z: float) -> bool:
	return grid.walkable(x, z) and not map.blocked(x, z, grid.height(x, z), 0.25)

func _place() -> void:
	height = grid.height(world.x, world.y)
	position = Iso.to_px(world.x, world.y, height)


var _ps := {}
var ARM: Dictionary = {}          # direccion -> {pivot, fist} (px de textura) del brazo derecho recortado
var arm_tex := {}
var arm: Sprite2D                 # brazo derecho articulado en el hombro (sostiene la espada)
var shown := "S"                  # direccion mostrada (puede girar respecto a dir durante los ataques)
var fxs: Sprite2D; var fxs2: Sprite2D   # fotograma de las hojas (sustituye cuerpo+brazo+espada mientras actua)
static var _fxt := {}              # texturas de fotogramas (compartidas entre escenas, carga perezosa)
const FXK := 0.6                   # factor de reduccion con que se guardan (tools/sheet_cut.py)
var fx_box := {}
func _ftex(n: String) -> Texture2D:
	if not _fxt.has(n):
		var im: Image = (load("res://assets/hero/fx/%s.png" % n) as Texture2D).get_image(); im.generate_mipmaps(); _fxt[n] = ImageTexture.create_from_image(im)
	return _fxt[n]
var fx_k := 0.0                   # mezcla cuerpo base -> fotograma
var body_on := false              # se esta mostrando el cuerpo sin brazo

func take_damage(amount: float, kdir: Vector2, attacker: Node = null) -> void:
	if cmb.take_damage(amount, kdir, attacker):
		dead = true; spr.modulate = Color.WHITE; died.emit()

func hitstop(sec: float) -> void:
	if sec <= 0.0: return
	Engine.time_scale = 0.08
	get_tree().create_timer(sec * 0.08, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func on_kill(_e: Node) -> void:
	kills += 1

## Pose durante ataque / bloqueo / esquiva / salto / golpe: la calcula PlayerCombat sobre el fotograma de la direccion actual.
func _fx_pose(dt: float, d: String) -> void:
	_ps = cmb.pose(dt)
	if (_ps.get("fx", []) as Array).is_empty(): d = DIRS[posmod(dir + int(_ps.get("turn", 0)), 8)]
	shown = d
	var anim_f := "walk1" if (cmb.cur != "" or cmb.charging or cmb.blocking) else "idle"
	body_on = cmb.draw_k > 0.5 and ARM.has(d)
	if body_on: anim_f = "body"
	spr.play("pose_%s_%s" % [d, anim_f]); spr.speed_scale = 0.0
	var fx: Array = _ps.get("fx", [])
	var gl: float = _ps["glow"]
	var mod := Color(1.6, 1.6, 1.6, 1) if flash > 0.0 else Color(1.0 + gl * 0.5, 1.0 + gl * 0.8, 1.0 + gl * 0.9, _ps["al"])
	if fx.size() > 0:
		# fotograma de la hoja: la pose ya viene dibujada; solo un leve desplazamiento de impulso
		fx_k = move_toward(fx_k, 1.0, dt / 0.05)
		spr_base.rotation = float(_ps["rot"]) * 0.6; spr_base.scale = Vector2.ONE.lerp(Vector2(_ps["sx"], _ps["sy"]), 0.75); spr_base.position = (_ps["off"] as Vector2) * 0.8
		spr_base.position += recoil
		_show_fx(d, fx, mod)
		if vel.length() > 0.35 and not fx.is_empty() and (str(fx[0]) in ["aw1", "aw2", "gw", "cprep"] or (cmb.cls == "pistol" and cmb.cur != "")):   # avanzando con la guardia/carga: paso con rebote al ritmo de la zancada
			var ph := fposmod(stride, 1.0)
			spr_base.position.y -= absf(sin(ph * TAU)) * 3.2; spr_base.rotation += sin(ph * TAU) * 0.035
	else:
		_hide_fx(dt)
		spr_base.rotation = _ps["rot"]; spr_base.scale = Vector2(_ps["sx"], _ps["sy"]); spr_base.position = _ps["off"]
		spr.modulate = mod

func _show_fx(d: String, fx: Array, mod: Color) -> void:
	var a := "%s_%s" % [fx[0], d]
	fxs.texture = _ftex(a); fxs.visible = true; fxs.scale = spr.scale / FXK
	var bx: Array = fx_box[a]; fxs.offset = Vector2(bx[0] - 150, bx[1] - 358) * FXK; fxs.position = spr.position
	fxs.modulate = mod
	if str(fx[1]) != "":
		var b := "%s_%s" % [fx[1], d]
		fxs2.texture = _ftex(b); fxs2.visible = true; fxs2.scale = spr.scale / FXK
		var bb: Array = fx_box[b]; fxs2.offset = Vector2(bb[0] - 150, bb[1] - 358) * FXK; fxs2.position = spr.position
		fxs2.modulate = Color(mod, mod.a * float(fx[2]))
	else: fxs2.visible = false
	spr.visible = fx_k < 0.95
	if fx_k >= 0.95: arm.visible = false

func _hide_fx(dt: float) -> void:
	fx_k = move_toward(fx_k, 0.0, dt / 0.1)
	fxs2.visible = false
	spr.visible = true
	if fx_k <= 0.0: fxs.visible = false
	else: fxs.modulate.a = fx_k
