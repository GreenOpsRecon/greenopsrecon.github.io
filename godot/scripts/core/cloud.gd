class_name Cloud
extends Node
## Guardado en la nube (solo web). La red la lleva window.eclCloud (tools/web/index.html): un documento privado por cuenta y partida. Aquí se decide qué partida manda:
## si solo ha cambiado un lado gana ese; si han cambiado los dos se pregunta (SettingsMenu, página «cf»). Nada se pierde: la sustituida queda en .prev (aquí) o en <partida>_prev (nube).
static var js: JavaScriptObject = null
static var info := {"st": "off"}     # st: wait|ok|off|err|ro|full · conf · pend · at
static var ask := {}                 # partida de la nube que espera respuesta: {d, lv, ops, arm, at, dev, rev}
static var bad := ""                 # la copia de la nube no se puede leer (es de una versión más nueva)
static var _ok := false; static var _late := false; static var _keep := false; static var _sent := ""; static var _seen := -1
var g: Node; var _t := 0.0; var _tp := 0.0

static func on() -> bool: return js != null
static func slot() -> String: return "prueba" if Profile.SB else "partida"
## Huella del contenido: igual antes y después de pasar por JSON, y sin lo que cambia solo por abrir el juego.
static func sig() -> String:
	var o := Profile.d.duplicate(); for k in ["news", "test", "at"]: o.erase(k)
	return JSON.stringify(JSON.parse_string(JSON.stringify(o))).md5_text()
## Partida sin nada que perder: sin experiencia ni operaciones (o, al arrancar, recién creada).
static func empty() -> bool:
	return (not Profile.SB and int(Profile.d["xp"]) == 0 and Profile.summary(Profile.d)["ops"] == 0)
## Con la partida local ya leída y antes de dibujar la nave (al arrancar o al cambiar entre la normal y la de prueba). Devuelve el resumen si ha cargado la de la nube.
static func begin() -> String:
	if not OS.has_feature("web") or Profile.QA: return ""
	if js == null: js = JavaScriptBridge.get_interface("eclCloud")
	if js == null: return ""
	_ok = false; _late = false; _sent = ""; ask = {}; bad = ""; return _decide(true)
static func _decide(auto: bool) -> String:
	Profile.flush(true); var r: Variant = JSON.parse_string(str(js.decide(slot(), sig(), Profile.born or empty())))
	if not r is Dictionary: return ""
	match String(r["v"]):
		"push", "same", "idle": _ok = true; ask = {}
		"take", "ask":
			var q := Profile.peek(String(r["code"]))
			if q.has("err"): bad = q["err"]; _ok = false; return ""
			q["at"] = int(float(r["at"]) / 1000.0); q["dev"] = r["dev"]; q["rev"] = r["rev"]; q["new"] = r["v"] == "take"; _ok = false
			if auto and q["new"]: Profile.restore(q["d"]); took(q["rev"]); return Profile.sum_txt(Profile.summary(q["d"]).merged({"at": 0}, true))
			ask = q
		_: _late = true
	return ""
## La partida de aquí es ya la de la nube.
static func took(rev: String) -> void: js.took(slot(), rev, sig()); _ok = true; _keep = false; ask = {}; _sent = sig(); _seen = Profile._last
## Respuesta a «¿con cuál sigues?»: la de este dispositivo.
static func mine() -> void: ask = {}; _ok = true; _keep = true; send(true, true)
static func theirs(gm: Node) -> void: var q := ask; ask = {}; gm.use_save(q["d"]); took(q["rev"])
## La siguiente subida guarda antes la que hubiera en la nube (partida nueva o recuperada con código).
static func keep() -> void: _keep = true
static func send(now := false, force := false) -> void:
	if js == null or not _ok: return
	Profile.flush(true); _seen = Profile._last; var s := sig()
	if s != _sent or force:
		var m := Profile.summary(Profile.d); m["at"] = 0
		js.put(slot(), s, Profile.code(), Profile.sum_txt(m), empty(), _keep, force); _sent = s; _keep = false
	if now: js.now()
static func poll() -> void:
	if js == null: return
	var r: Variant = JSON.parse_string(str(js.info(slot()))); if r is Dictionary: info = r
static func prev() -> Dictionary:
	if js == null: return {}
	var r: Variant = JSON.parse_string(str(js.prev(slot()))); if not r is Dictionary or not r.has("code"): return {}
	var q := Profile.peek(String(r["code"])); return {} if q.has("err") else q
static func ago(ms: float) -> String:
	var s := int(Time.get_unix_time_from_system() - ms / 1000.0)
	return "hace un momento" if s < 60 else "hace %d min" % (s / 60) if s < 3600 else "hace %d h" % (s / 3600) if s < 86400 else "hace %d días" % (s / 86400) if s < 172800 * 30 else "hace mucho"
## Texto corto del estado y su color.
static func status() -> Array:
	if bad != "": return ["La copia de la nube es de una versión más nueva. Recarga la página.", Color(1, 0.6, 0.45)]
	if not ask.is_empty(): return ["Hay dos partidas distintas: elige con cuál sigues", Color(1, 0.8, 0.4)]
	match String(info["st"]):
		"ok":
			if bool(info.get("pend", false)): return ["Guardando…", Color(1, 0.85, 0.4)]
			return ["Guardada " + ago(float(info["at"])) if float(info.get("at", 0)) > 0.0 else "Lista: se guardará al avanzar", Color(0.45, 1, 0.7)]
		"wait": return ["Conectando…", Color(1, 0.85, 0.4)]
		"err": return ["Sin conexión: se guardará al volver", Color(1, 0.7, 0.4)]
		"ro": return ["Tu cuenta no puede guardar en este enlace", Color(0.7, 0.85, 0.9)]
		"full": return ["La nube está llena", Color(1, 0.6, 0.45)]
	return ["No disponible: entra con tu cuenta de Claude", Color(0.7, 0.85, 0.9)]

func _process(dt: float) -> void:   # el nodo se para con el juego en pausa: nunca pregunta encima de otra ventana
	if js == null: return
	_t -= dt; _tp -= dt
	if _t <= 0.0:
		_t = 1.0; var a := status(); poll()
		if _late and info["st"] == "ok": _late = false; _decide(false)
		if _ok and bool(info.get("conf", false)): _decide(false)
		if status() != a: g.gear.queue_redraw()
		if not ask.is_empty() and not ask.has("later") and g.mode == "ship" and g.menu == null and not g.busy: g.open_settings(); if g.menu is SettingsMenu: g.menu._build("cf")
	if _tp <= 0.0:
		_tp = 3.0 if g.mode == "ship" else 10.0
		if Profile._last != _seen: send()
