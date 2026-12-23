class_name Pickup
extends Node2D
## Botín en el suelo: salta del enemigo, flota y vuela hacia el jugador cuando está cerca (mod Imán de Botín = más radio).
## kind: mat | bp | mod | item | dust | cr | hp. Lo recogido va a `sink` (la misión lo guarda hasta extraer; en despliegue libre va al perfil).
static var sink := Callable()       # func(drop: Dictionary) con el formato de Profile.grant
static var feed := Callable()       # func(texto, color, clave de icono)
var p: Player; var kind := "mat"; var id := ""; var n := 1; var world := Vector2.ZERO; var vel := Vector2.ZERO
var h := 0.4; var vh := 3.5; var t := randf() * 3.0; var age := 0.0; var fly := 0.0; var tex: Texture2D; var got := false

static func color_of(k: String, i: String) -> Color:
	match k:
		"mat": return Mats.color(i)
		"bp": return Color(1, 0.85, 0.4)
		"mod": return Mods.RCOL[int(Mods.DEF[i]["rar"])]
		"item": return Color(1, 0.6, 0.95)
		"dust": return Color(0.7, 0.6, 1)
		"cr": return Color(1, 0.85, 0.35)
	return Color(0.45, 1, 0.55)
static func icon_of(k: String, i: String) -> String:
	return Mats.ICON.get(i, "quitina") if k == "mat" else ({"bp": String(Crafting.by_bp(i).get("id", "plano")) if k == "bp" else "", "mod": "m_" + String(Mods.DEF[i]["ic"]) if k == "mod" else "", "item": i, "dust": "polvo", "cr": "credito", "hp": "vida"}[k] as String)

## Reparte un botín (Crafting.roll) en objetos alrededor de `w`.
static func burst(pl: Player, w: Vector2, r: Dictionary) -> void:
	var l: Array = []
	for m in r.get("mats", {}): l.append(["mat", m, int(r["mats"][m])])
	for b in r.get("bps", []): l.append(["bp", b, 1])
	for m in r.get("mods", []): l.append(["mod", m, 1])
	for i in r.get("items", {}): l.append(["item", i, int(r["items"][i])])
	for k in ["dust", "cr", "hp"]: if int(r.get(k, 0)) > 0: l.append([k, "", int(r[k])])
	for q in l.size():
		var o := Pickup.new(); o.p = pl; o.kind = l[q][0]; o.id = l[q][1]; o.n = l[q][2]; o.world = w; o.vel = Vector2.from_angle(TAU * q / l.size() + randf()) * randf_range(1.4, 2.8)
		o.tex = ItemIcon.item_tex(icon_of(o.kind, o.id)); pl.map.sorter.add_child(o); o.add_to_group("pickups"); o._place()

## Recoge todo lo que quede en el suelo (fin de misión o salida de la zona): nunca se pierde botín ya soltado.
static func collect_all(tree: SceneTree) -> void:
	for o in tree.get_nodes_in_group("pickups"): o.take(true)

func _place() -> void: position = Iso.to_px(world.x, world.y, 0.0)
func _process(dt: float) -> void:
	t += dt; age += dt
	if vh != 0.0 or h > 0.4:
		h += vh * dt; vh -= 12.0 * dt
		if h <= 0.4 and vh < 0.0: h = 0.4; vh = 0.0
	if vel.length() > 0.05:
		var q := world + vel * dt; vel = vel.move_toward(Vector2.ZERO, 5.0 * dt)
		if p.grid.walkable(q.x, q.y): world = q
		else: vel = Vector2.ZERO
	if age > 0.45 and not p.dead:
		var d := p.world.distance_to(world)
		if d < 2.6 + float(p.ms.get("mag", 0.0)) or fly > 0.0:
			fly = minf(fly + dt * 40.0, 24.0); world = world.move_toward(p.world, maxf(fly, 6.0) * dt)
			if d < 0.6: take()
	_place(); queue_redraw()

func take(quiet := false) -> void:
	if got: return
	got = true; remove_from_group("pickups")
	var r := {}
	match kind:
		"mat": r = {"mats": {id: n}}
		"bp": r = {"bps": [id]}
		"mod": r = {"mods": [id]}
		"item": r = {"items": {id: n}}
		"hp":
			if not p.dead: p.hp = minf(p.maxhp, p.hp + n)
		_: r = {kind: n}
	if not r.is_empty() and sink.is_valid(): sink.call(r)
	if feed.is_valid() and kind != "hp": feed.call(label(kind, id, n), color_of(kind, id), icon_of(kind, id))
	if not quiet: Sfx.play(p, "coge2" if kind in ["bp", "mod", "item"] else ("heal" if kind == "hp" else "coge"), -12.0)
	queue_free()

static func label(k: String, i: String, c: int) -> String:
	match k:
		"mat": return "+%d %s" % [c, i]
		"bp": return i
		"mod": return "Mod: " + String(Mods.DEF[i]["name"])
		"item": return "+%d %s" % [c, String(Crafting.get_r(i).get("name", i))]
		"dust": return "+%d polvo de éter" % c
		"cr": return "+%d créditos" % c
	return "+%d vida" % c

func _draw() -> void:
	var c := color_of(kind, id); var y := -h * Iso.CP * Iso.S - 6.0 - 4.0 * sin(t * 3.0); var rare := kind in ["bp", "mod", "item"]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5)); draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.35)); draw_arc(Vector2.ZERO, 15.0 + 2.0 * sin(t * 4.0), 0, TAU, 20, Color(c, 0.55), 2.0); draw_set_transform(Vector2.ZERO)
	if rare:
		draw_colored_polygon(PackedVector2Array([Vector2(-7, 0), Vector2(7, 0), Vector2(3, -120), Vector2(-3, -120)]), Color(c, 0.20 + 0.08 * sin(t * 5.0)))
	if kind == "bp": draw_rect(Rect2(-19, y - 39, 38, 38), Color(0.05, 0.2, 0.42)); draw_rect(Rect2(-19, y - 39, 38, 38), Color(0.6, 0.88, 1), false, 2.0)
	if tex: var s := 40.0 if rare else 32.0; draw_texture_rect(tex, Rect2(-s / 2.0, y - s, s, s), false)
