extends SceneTree
## Nave personalizable: reglas de construcción, compra, almacén, puertas, paso, guardado y progresión.   tests/ship.gd
var bad := 0; var n := 0
func ck(t: String, c: bool, x := "") -> void: n += 1; if not c: bad += 1; print("FALLO ", t, " ", x)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	Profile.reset(); Profile.set_test(false); var s := Ship.d(); var l := Ship.lay()
	# --- catálogo
	for i in ShipCat.all(): var o := ShipCat.info(i); for m in o["cost"]: ck("material real", Mats.COL.has(m), i + " " + m)
	for i in ShipCat.all(): if ShipCat.info(i)["req"] != "" and ShipCat.info(i)["req"] != "never": ck("requisito con texto", Ship.ok(ShipCat.info(i)["req"]) or Ship.why(ShipCat.info(i)["req"]) != "", i)
	for i in ShipCat.ROOMS: for k in ShipCat.ROOMS[i]["kit"]: for p in k[0]: ck("equipo de sala", p.ends_with("*") or not ShipCat.info(p).is_empty(), i + " " + p)
	for i in ShipCat.STYLES: ShipCat.cost(ShipCat.STYLES[i][2])
	print("objetos: ", ShipCat.all().size(), "  salas: ", ShipCat.ROOMS.size(), "  estilos: ", ShipCat.STYLES.size())
	# --- nave inicial
	ck("salas iniciales", l["rooms"].size() == 4); ck("objetos iniciales", l["obj"].size() == Ship.START["obj"].size(), "%d de %d" % [l["obj"].size(), Ship.START["obj"].size()])
	for o in Ship.START["obj"]: if Ship.placed(l, o[0]) == 0: print("   falta ", o)
	for o in l["obj"]: ck("objeto inicial válido", Ship.check_obj(l, o["o"], o["r"], o["x"], o["z"], o["q"], o["i"]) == "", str(o) + Ship.check_obj(l, o["o"], o["r"], o["x"], o["z"], o["q"], o["i"]))
	ck("se anda por toda la nave", Ship.reach(l) == "", Ship.reach(l)); ck("tres puertas", Ship.doors(l).size() == 3, str(Ship.doors(l).size())); ck("nivel 1", Ship.level() == 1)
	# --- colocar, mover, quitar, comprar
	ck("sin créditos no se compra", Ship.put(l, "sofa2", 1, 12, 13, 0).begins_with("Faltan"), Ship.put(l, "sofa2", 1, 12, 13, 0))
	Profile.d["cr"] = 60000; for m in Mats.COL: Profile.d["mats"][m] = 99
	var cr := int(Profile.d["cr"]); ck("choca", Ship.put(l, "sofa2", 1, 5, 7, 0).begins_with("Choca")); ck("se sale", Ship.put(l, "sofa2", 1, 14, 14, 0).begins_with("No cabe")); ck("puerta", Ship.put(l, "silla", 1, 15, 5, 0).begins_with("Deja libre"), Ship.put(l, "silla", 1, 15, 5, 0))
	ck("bloqueado por requisito", Ship.put(l, "reactor1", 1, 0, 0, 0) != ""); ck("nada gastado", int(Profile.d["cr"]) == cr)
	ck("compra y coloca", Ship.put(l, "silla", 1, 3, 5, 0) == "" and int(Profile.d["cr"]) == cr - 60); var id: int = l["obj"][-1]["i"]
	ck("mover", Ship.move(l, id, 1, 3, 6, 2) == "" and Ship.obj(l, id)["z"] == 6); Ship.take(l, id); ck("al almacén", Ship.stock(l, "silla") == 1); cr = int(Profile.d["cr"]); ck("recolocar es gratis", Ship.put(l, "silla", 1, 3, 5, 1) == "" and int(Profile.d["cr"]) == cr and Ship.stock(l, "silla") == 0)
	ck("muro: solo al fondo", Ship.put(l, "w_reloj", 1, 3, 5, 0) != ""); ck("muro: bien", Ship.put(l, "w_reloj", 1, 10, 0, 0) == "", Ship.put(l, "w_reloj", 1, 10, 0, 0)); ck("muro: puerta", Ship.put(l, "w_reloj", 2, 0, 5, 1).contains("puerta"), Ship.put(l, "w_reloj", 2, 0, 5, 1))
	# --- salas
	ck("sala suelta no", Ship.put_room(l, "lib", Rect2i(6, 15, 3, 3)).begins_with("Tiene que tocar"), Ship.put_room(l, "lib", Rect2i(6, 15, 3, 3))); ck("solape no", Ship.put_room(l, "lib", Rect2i(12, 9, 3, 3)).begins_with("Se solapa")); ck("fuera del casco", Ship.put_room(l, "lib", Rect2i(17, 9, 3, 3)).begins_with("Fuera del casco"))
	ck("sala bloqueada", Ship.put_room(l, "ene", Rect2i(14, 12, 4, 4)).contains("Forja"), Ship.put_room(l, "ene", Rect2i(14, 12, 4, 4)))
	ck("sala nueva", Ship.put_room(l, "lib", Rect2i(14, 12, 3, 3)) == ""); var rid: int = l["rooms"][-1]["i"]; ck("con puertas", Ship.doors(l).size() >= 4); ck("se llega", Ship.reach(l) == "", Ship.reach(l))
	ck("objeto en sala nueva", Ship.put(l, "sofa2", rid, 8, 10, 0) == "", Ship.check_obj(l, "sofa2", rid, 8, 10, 0)); var nobj: int = l["obj"].size()
	ck("ampliar", Ship.set_room(l, rid, Rect2i(14, 12, 4, 4)) == ""); ck("mover sala con sus objetos", Ship.set_room(l, rid, Rect2i(14, 13, 4, 4)) == "" and l["obj"].size() == nobj, "%d de %d" % [l["obj"].size(), nobj])
	cr = int(Profile.d["cr"]); ck("reducir y volver a ampliar es gratis", Ship.set_room(l, rid, Rect2i(14, 13, 3, 3)) == "" and Ship.set_room(l, rid, Rect2i(14, 13, 4, 4)) == "" and int(Profile.d["cr"]) == cr)
	ck("no se quita la sala de operaciones", Ship.take_room(l, 1) != ""); ck("quitar sala", Ship.take_room(l, rid) == "" and Ship.stock(l, "sofa2") == 1); cr = int(Profile.d["cr"]); ck("volver a ponerla es gratis", Ship.put_room(l, "lib", Rect2i(14, 12, 3, 3)) == "" and int(Profile.d["cr"]) == cr)
	# --- puertas
	var e: Dictionary = Ship.doors(l)[0]; ck("única puerta no se quita", Ship.doors(l).any(func(q): return Ship.set_door(l.duplicate(true), q["key"], 0, -1) != "")); ck("arco abierto", Ship.set_door(l, e["key"], int(e["o"]), 2) == "" and Ship.doors(l)[0]["k"] == 2)
	# --- cerrar el paso
	var t0 := Time.get_ticks_usec(); var r := Ship.reach(l); print("recorrer la nave: ", (Time.get_ticks_usec() - t0) / 1000.0, " ms"); ck("sigue transitable", r == "")
	var cut := ""; for x in 12: cut = Ship.put(l, "separador", 1, mini(x * 4, 12), 6, 0) if cut == "" and x < 4 else cut
	ck("no deja cerrar el paso", cut != "", cut); ck("transitable tras intentarlo", Ship.reach(l) == "")
	# --- guardado
	Ship.changed(); var a := JSON.stringify(Ship.lay()); Profile.d = {}; Profile.load_p(); ck("persistencia", _norm(JSON.stringify(Ship.lay())) == _norm(a)); l = Ship.lay(); ck("todo válido tras cargar", l["obj"].all(func(o): return Ship.check_obj(l, o["o"], int(o["r"]), int(o["x"]), int(o["z"]), int(o["q"]), int(o["i"]), false) == ""))
	Ship.save_slot(0, "A"); var c0: int = l["obj"].size(); for o in l["obj"].duplicate(): if o["o"] != "nav_mesa": Ship.take(l, int(o["i"]))
	Ship.changed(); ck("vaciar", Ship.lay()["obj"].size() == 1); ck("cargar distribución", Ship.load_slot(0) == "" and Ship.lay()["obj"].size() == c0); l = Ship.lay()
	for i in s["own"]: ck("nada duplicado", Ship.stock(l, i) >= 0, i)
	# --- progresión
	ck("sin trofeos", Ship.trophies().is_empty()); Ship.sync(); Profile.op("d4")["done"] = true; Profile.d["st"]["dun:d4"] = 1; var nw := Ship.sync(); ck("trofeo anunciado", nw.has("Corazón Fundido"), str(nw)); ck("sala de energía", Ship.ok("d4") and nw.any(func(q): return q.contains("energía"))); ck("solo una vez", Ship.sync().is_empty()); ck("un solo trofeo", Ship.owned("tr_d4") == 1 and Ship.buy("tr_d4") != "")
	ck("colocar trofeo", Ship.put(l, "tr_d4", Ship.lay()["rooms"][-1]["i"], 9, 9, 0) == ""); ck("no hay segundo", Ship.put(l, "tr_d4", Ship.lay()["rooms"][-1]["i"], 6, 9, 0) != "")
	ck("reactor solo en su cámara", Ship.check_obj(l, "reactor1", 1, 0, 0, 0).begins_with("Solo funciona"))
	for q in ["c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "c9", "c10", "f1", "f2", "f3", "f4", "f5", "d1", "d2", "d3", "d5", "d6"]: Profile.op(q)["done"] = true
	ck("nivel sube", Ship.level() >= 2, str(Ship.points())); ck("más losas", Ship.max_tiles() > 78 and Ship.hull().size.x > 12); ck("mundo 1", Ship.done_n(0) >= 7 and Ship.ok("z1:7") and Ship.owned("re_z1") == 1, str(Ship.done_n(0)))
	var f0 := Ship.fx().duplicate(); print("bonos: ", f0); ck("bono de sala equipada", f0.has("loot"))
	ck("expedición", Ship.xgo(0, 0) == "" and Ship.xgo(0, 0) != ""); Profile.clock += 99999; ck("vuelve con botín", not Ship.xclaim(0).get("mats", {}).is_empty() and Ship.d()["xp"].is_empty())
	ck("ancestral pide reliquia", Ship.anc_do("a1").contains("Capullo")); l = Ship.lay(); ck("reliquia", Ship.put(l, "re_z1", l["rooms"][-1]["i"], 1, 8, 0) == "", Ship.check_obj(l, "re_z1", l["rooms"][-1]["i"], 1, 8, 0)); ck("tecnología", Ship.anc_do("a1") == "" and Ship.fx()["loot"] > f0["loot"])
	ck("reactor II pide mazmorra", Ship.rea_up() != ""); Profile.op("d9")["done"] = true; ck("reactor II", Ship.rea_up() == "" and Ship.d()["rea"] == 2)
	Profile.set_test(true); ck("modo prueba: todo abierto", ShipCat.all().keys().all(func(i): return ShipCat.info(i)["req"] == "never" or Ship.ok(ShipCat.info(i)["req"]))); ck("nave de muestra", Ship.expand(ShipDemo.lay())["obj"].size() == ShipDemo.lay()["obj"].size(), "%d de %d" % [Ship.expand(ShipDemo.lay())["obj"].size(), ShipDemo.lay()["obj"].size()])
	Profile.reset(); print("%d comprobaciones, %d fallos" % [n, bad]); print("SHIP ", "TODO OK" if bad == 0 else "CON FALLOS"); quit()
func _norm(t: String) -> String: return t.replace(".0", "")
