class_name RetTerm
extends Term
## Desafíos: diarios, semanales, encargos de facción, contratos, logros y la pista de recompensas progresivas.
var tab := "day"; var _tb := {}; var _l: Container; var _hd: Label; var _tr: VBoxContainer
func _build() -> void:
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); body.add_child(v); _tb = tabs(v, [["day", "DIARIOS"], ["week", "SEMANALES"], ["fac", "ENCARGOS DE FACCIÓN"], ["con", "CONTRATOS"], ["ach", "LOGROS"]], open); var p := panel(v); _hd = head(p, ""); _l = scroll(p); _tr = panel(body, "RECOMPENSAS PROGRESIVAS", 340.0)
	if arg is String: tab = arg
func open(t: String) -> void: tab = t; refresh()
## Fila de desafío (también en Facciones).
static func entry(t: Term, par: Node, g2: String, i: int, c: Color) -> void:
	var q: Array = Challenges.list(g2)[i]; var pr := Challenges.prog(g2, i); var got := Challenges.got(g2, i); _entry(t, par, q[2], "%d / %d" % [pr, q[1]], float(pr) / float(q[1]), q[3], int(q[4]), got, Challenges.can(g2, i), func(): if Challenges.claim(g2, i): t.done("Recompensa recogida"), GOOD if got else c)
static func _entry(t: Term, par: Node, title: String, sub: String, f: float, rw: Dictionary, pts: int, got: bool, can: bool, fn: Callable, c: Color, ic := "") -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(c.r * 0.1, c.g * 0.12, c.b * 0.14, 0.85), Color(c, 0.9 if can else 0.35), 2 if can else 1, 10, 9)); par.add_child(p); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); p.add_child(h)
	if ic != "": h.add_child(ItemIcon.make(ic, 48.0))
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); Term.lab(v, title, 15, Color.WHITE, true); t.bar(v, f, 1.0, c, Vector2(0, 8)); Term.lab(v, sub + (" · %d punto%s" % [pts, "s" if pts > 1 else ""] if pts > 0 else ""), 12, Term.DIM.lightened(0.2))
	var rf := HBoxContainer.new(); h.add_child(rf); UiKit.rewards(rf, rw, 30.0); var b := t.btn(h, "✔" if got else ("RECOGER" if can else "EN CURSO"), Vector2(112, 46), fn, 1 if can else 2, c); b.disabled = not can; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
func refresh() -> void:
	mark(_tb, tab); wipe(_l); tick()
	match tab:
		"day", "week", "fac":
			if tab == "day" and Daily.open(): var bm := int(Daily.st()["best"]); row(_l, "k_reloj", "Simulación del día", "Mejor marca de hoy: %s" % num(bm) if bm > 0 else "Hoy sin jugar: la misma misión para todo el mundo", func(): go.emit("nav", "daily"), {"c": NavTerm.DAY, "h": 54.0, "note": "▶", "note_c": NavTerm.DAY})
			var l := Challenges.list(tab)
			for i in l.size(): entry(self, _l, tab, i, C if tab != "fac" else Factions.L[l[i][3]["rep"].keys()[0]]["col"])
		"con":
			for z in MissionDefs.NZ:
				if not MissionDefs.zone_open(z): continue
				head(_l, String(MissionDefs.ZONE_OF[z]).to_upper(), GOLD)
				for sd in Profile.d["contracts"]: var o := MissionGen.build(int(sd), z); row(_l, "t_ret", o["name"], "%s · nivel %d · %d fases" % [o["mode"], o["rec"], o["stages"].size()], func(): go.emit("nav", "zona:%d" % z), {"c": GOLD, "h": 52.0, "note": "%d créditos ▶" % int(o["reward"]["cr"])})
		"ach":
			for a in Challenges.ACH:
				var k := Challenges.ach_got(a); var mx: bool = k >= a[3].size(); var kk := mini(k, a[3].size() - 1); var goal: int = a[3][kk]; var v := Challenges.ach_val(a)
				_entry(self, _l, "%s %s" % [a[1], "I".repeat(kk + 1) if kk < 3 else "IV"], "%s / %s %s" % [num(mini(v, goal)), num(goal), a[4]], minf(1.0, float(v) / goal), Challenges.ach_rw(a, kk), 0, mx, Challenges.ach_can(a), func(): if Challenges.ach_claim(a): done("Logro: " + String(a[1])), GOOD if mx else C, a[5])
	wipe(_tr); head(_tr, "RECOMPENSAS PROGRESIVAS"); var cp := int(Profile.d["cp"]); var ml := int(Profile.d["mile"]); lab(_tr, "Cada desafío da puntos: diarios y encargos 1, semanales 3. Un premio cada %d puntos." % Challenges.STEP, 13, DIM); var sc := scroll(_tr)
	for i in range(ml, ml + Challenges.TRACK.size()):
		var need := (i + 1) * Challenges.STEP; var ok := cp >= need; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", UiKit.chamfer(Color(0.05, 0.09, 0.08, 0.85), Color(GOLD if ok else C, 0.9 if ok else 0.3), 1, 10, 8)); sc.add_child(p); var v := VBoxContainer.new(); p.add_child(v); lab(v, "Premio %d · %d / %d puntos" % [i + 1, mini(cp, need), need], 13, GOLD if ok else TXT, true); bar(v, clampi(cp - i * Challenges.STEP, 0, Challenges.STEP), Challenges.STEP, GOLD if ok else C, Vector2(0, 6)); var f := HFlowContainer.new(); v.add_child(f); UiKit.rewards(f, Challenges.mile_rw(i), 30.0)
	btn(_tr, "RECOGER PREMIO" if Challenges.miles_ready() > 0 else "SIGUE COMPLETANDO DESAFÍOS", Vector2(0, 50), func(): if not Challenges.claim_mile().is_empty(): done("Premio recogido"), 1, GOLD).disabled = Challenges.miles_ready() <= 0
func tick() -> void: _hd.text = {"day": "SE RENUEVAN EN " + Foundry.fmt(Challenges.left("day")).to_upper(), "week": "SE RENUEVAN EN " + Foundry.fmt(Challenges.left("week")).to_upper(), "fac": "UN PAR POR FACCIÓN CADA DÍA · CAMBIAN EN " + Foundry.fmt(Challenges.left("fac")).to_upper(), "con": "OPERACIONES GENERADAS · AL COMPLETAR UNA APARECE OTRA", "ach": "LOGROS PERMANENTES"}[tab]
