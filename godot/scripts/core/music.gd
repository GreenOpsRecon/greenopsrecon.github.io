class_name Music
## Banda sonora (tools/audio/music.py): cada tema es un bucle y casi todos llevan una segunda capa de combate sincronizada que entra y sale según lo que pase.
## En la web la reproduce el navegador (window.eclMus de tools/web/index.html: descarga y descodifica sin parar el juego); en escritorio, AudioStreamSynchronized.
const DIR := "res://assets/music/"
static var cur := ""; static var comb := 0.0; static var _node: AudioStreamPlayer; static var _tw: Tween; static var _len := {}

static func theme(tree: SceneTree, id: String) -> void:
	if id == cur or Sfx.mudo: return
	cur = id; comb = 0.0
	if OS.has_feature("web"): JavaScriptBridge.eval("window.eclMus && window.eclMus('%s')" % id, true); volume(); return
	if is_instance_valid(_node): var o := _node; var tw := tree.create_tween(); tw.tween_property(o, "volume_db", -60.0, 1.4); tw.tween_callback(o.queue_free)
	_node = null
	if id == "": return
	var s := AudioStreamSynchronized.new(); s.stream_count = 0
	for f in [id, id + "_c"]:
		if FileAccess.file_exists(DIR + f + ".mp3"): var m := AudioStreamMP3.new(); m.data = FileAccess.get_file_as_bytes(DIR + f + ".mp3"); s.stream_count += 1; s.set_sync_stream(s.stream_count - 1, m)
	if s.stream_count == 0: return
	if s.stream_count > 1: s.set_sync_stream_volume(1, -60.0)
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + id + ".json")); _len = j
	_node = AudioStreamPlayer.new(); _node.stream = s; _node.bus = "Musica"; _node.volume_db = -60.0; _node.process_mode = Node.PROCESS_MODE_ALWAYS; tree.root.add_child(_node); _node.play(float(j["pad"])); tree.create_tween().tween_property(_node, "volume_db", -6.0, 1.6)
## k = 0-1, presencia de la capa de combate. Se llama en cada fotograma.
static func tick(dt: float, k: float) -> void:
	if cur == "" or Sfx.mudo: return
	var c := move_toward(comb, k, dt * (0.9 if k > comb else 0.3))
	if OS.has_feature("web"):
		if absf(c - comb) > 0.0001 and (int(c * 20.0) != int(comb * 20.0) or c == k): JavaScriptBridge.eval("window.eclMusC && window.eclMusC(%.2f)" % c, true)
		comb = c; return
	comb = c
	if not is_instance_valid(_node): return
	var s: AudioStreamSynchronized = _node.stream
	if s.stream_count > 1: s.set_sync_stream_volume(1, linear_to_db(maxf(0.001, sqrt(c))))
	if _node.get_playback_position() >= float(_len["len"]) + float(_len["pad"]): _node.seek(_node.get_playback_position() - float(_len["len"]))
static func volume() -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("window.eclMusV && window.eclMusV(%.3f)" % (float(Opt.v("mus")) * 0.5), true)
