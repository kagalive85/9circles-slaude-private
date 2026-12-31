class_name Menus extends Control
## Every paper screen: title, options, afflictions, stations, journal, results.
var main; var cur: Control; var on_close: Callable; var esc_ok := true; var rebinding := ""
func _ready() -> void: UI.full(self); process_mode = PROCESS_MODE_ALWAYS; mouse_filter = MOUSE_FILTER_IGNORE
func open() -> bool: return is_instance_valid(cur)
func show_(c: Control, esc := true, closed := Callable()) -> void:
	if is_instance_valid(cur): cur.queue_free()
	cur = c; esc_ok = esc; on_close = closed; add_child(c); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; get_tree().paused = true; c.modulate.a = 0.; create_tween().tween_property(c, "modulate:a", 1., .16)
func close() -> void:
	if not is_instance_valid(cur): return
	cur.queue_free(); cur = null; get_tree().paused = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var f := on_close; on_close = Callable()
	if f.is_valid(): f.call()
func _input(e: InputEvent) -> void:
	if rebinding != "" and e is InputEventKey and e.pressed:
		if e.physical_keycode != KEY_ESCAPE:
			for k in Game.KEYS:   # swap, so that no key is ever bound twice
				if k != rebinding and int(Game.opt.keys.get(k, Game.KEYS[k])) == e.physical_keycode: Game.opt.keys[k] = int(Game.opt.keys.get(rebinding, Game.KEYS[rebinding]))
			Game.opt.keys[rebinding] = e.physical_keycode
		rebinding = ""; Game.bind(); Game.store_opt(); get_viewport().set_input_as_handled(); options(opt_back, "keys")
# ---- frame: dark wash, title, one or two paper columns
func frame(title: String, sub: String, body: Control, foot: Array = []) -> Control:
	var r := Control.new(); UI.full(r); r.add_child(UI.dim(.80)); var m := MarginContainer.new(); UI.full(m); m.add_theme_constant_override("margin_left", 110); m.add_theme_constant_override("margin_right", 110); m.add_theme_constant_override("margin_top", 58); m.add_theme_constant_override("margin_bottom", 44); r.add_child(m); var v := UI.v(12); m.add_child(v)
	v.add_child(UI.label(title.to_upper(), Data.f_sign, 74, UI.BONE)); if sub != "": v.add_child(UI.label(sub, Data.f_ital, 26, UI.BRASS, 0, true))
	v.add_child(UI.rule(Color(UI.PALE, .4), 2)); body.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(body); var h := UI.h(16); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h)
	var sl := UI.label("", Data.f_ital, 24, UI.PALE, 0, true); sl.name = "sub"; h.add_child(sl)   # speech goes on while the papers are open
	var put := func(w: String, t: String, _s: float): sl.text = ("%s:  %s" % [w.capitalize(), t]) if t != "" and Game.opt.subs else ""
	put.call(main.hud.sub_who, main.hud.sub_t if main.hud.sub_time > 0. else "", 0.); Sfx.subtitle.connect(put); r.tree_exiting.connect(func(): Sfx.subtitle.disconnect(put))
	for b in foot: h.add_child(b)
	return r
func bank_line() -> String:
	var a := ["%d scruples" % int(Game.save.bank.get("scruple", 0))]
	for k in Data.MATS: if int(Game.save.bank.get(k, 0)) > 0: a.append("%s %d" % [Data.MATS[k][0], Game.save.bank[k]])
	return "   ·   ".join(a)
# ---- title
func title() -> void:
	var r := Control.new(); UI.full(r); var g := TextureRect.new(); var gt := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0, 0, 0, .88)); gr.set_color(1, Color(0, 0, 0, 0)); gt.gradient = gr; g.texture = gt; UI.full(g); g.anchor_right = .62; g.stretch_mode = TextureRect.STRETCH_SCALE; g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.add_child(g)
	var m := MarginContainer.new(); UI.full(m); m.add_theme_constant_override("margin_left", 130); m.add_theme_constant_override("margin_top", 110); m.add_theme_constant_override("margin_bottom", 70); r.add_child(m); var v := UI.v(6); m.add_child(v)
	v.add_child(UI.label("Scruple", Data.f_script, 210, UI.BONE)); v.add_child(UI.label("THE NINTH WARD", Data.f_sign, 58, UI.MERC.lightened(.12))); v.add_child(UI.label("scruple, n.  1. An apothecary's weight of twenty grains.  2. A small sharp stone in the shoe of the soul.", Data.f_ital, 23, Color(UI.PALE, .8))); v.add_child(UI.gap(46))
	var o := {"bare": true, "align": HORIZONTAL_ALIGNMENT_LEFT, "size": 44, "w": 460}; var L := func(t, f): var b := UI.btn(t, f, o); b.size_flags_horizontal = SIZE_SHRINK_BEGIN; v.add_child(b)
	if Game.save.tutorial: L.call("Return to bed nine", main.to_hq); L.call("Arrive again", func(): confirm("Begin again?", "The register will be wiped. Scruples, weapons, buildings and testimony are lost. Settings are kept.", func(): Game.save = Game.fresh(); Game.store(); main.new_game(), title))
	else: L.call("Arrive", main.new_game); L.call("Skip the arrival", func(): Game.save.tutorial = true; Game.store(); main.to_hq())
	L.call("Settings", func(): options(title)); L.call("Credits", credits); L.call("Leave, while you can", func(): get_tree().quit())
	v.add_child(UI.gap(1)); var f := UI.label("Stage one: arrival, the infirmary, and the First Ward.   %s difficulty." % Game.DIFF[Game.opt.difficulty].n, Data.f_ital, 20, Color(UI.PALE, .6)); f.size_flags_vertical = SIZE_EXPAND | SIZE_SHRINK_END; v.add_child(f); show_(r, false); get_tree().paused = false
func confirm(t: String, s: String, yes: Callable, no: Callable) -> void:
	var p := UI.paper(Vector2(760, 0)); var v := UI.v(16); p.add_child(v); v.add_child(UI.label(t, Data.f_bold, 40)); v.add_child(UI.label(s, Data.f_text, 26, UI.INK, 0, true)); var h := UI.h(); h.alignment = BoxContainer.ALIGNMENT_END; v.add_child(h); h.add_child(UI.btn("Yes", yes, {"w": 190})); h.add_child(UI.btn("No", no, {"w": 190})); var r := UI.full(Control.new()); r.add_child(UI.dim(.7)); r.add_child(UI.centre(p)); show_(r, false)
func credits() -> void: var l := UI.label(FileAccess.get_file_as_string("res://data/credits.txt"), Data.f_text, 23, UI.INK, 0, true); var p := UI.paper(); p.add_child(UI.scroll(l, Vector2(0, 600))); show_(frame("Credits", "With thanks to people who give their work away.", p, [UI.btn("Back", title, {"w": 220})]), false)
# ---- pause and options
func pause() -> void:
	var p := UI.paper(Vector2(560, 0), 40); var v := UI.v(12); p.add_child(v); v.add_child(UI.label("The clocks have stopped.", Data.f_bold, 38)); v.add_child(UI.rule())
	if not Game.run.is_empty():
		v.add_child(UI.label("Afflictions", Data.f_ital, 24)); var t := ""
		for k in Game.run.aff: t += "%s%s\n" % [Data.AFFLICTIONS[k][0], (" x%d" % Game.run.aff[k]) if Game.run.aff[k] > 1 else ""]
		v.add_child(UI.scroll(UI.label(t if t != "" else "None yet.", Data.f_text, 23, UI.INK, 0, true), Vector2(480, 190)))
	v.add_child(UI.btn("Resume", close)); v.add_child(UI.btn("Journal", func(): journal(pause))); v.add_child(UI.btn("Settings", func(): options(pause)))
	if not Game.run.is_empty(): v.add_child(UI.btn("Abandon the descent", func(): confirm("Turn back?", "You will wake in bed nine and keep part of your haul, as if you had died. There is some feeling that you have.", func(): close(); main.abandon(), pause)))
	v.add_child(UI.btn("Leave for the title page", func(): confirm("Leave?", "Progress in the infirmary is saved. A descent in progress is not.", main.to_title, pause))); var r := UI.full(Control.new()); r.add_child(UI.dim(.62)); r.add_child(UI.centre(p)); show_(r)
var opt_back: Callable
func options(back: Callable, tab := "") -> void:
	opt_back = back; var o := Game.opt; var h := UI.h(26); var A := UI.v(9); var B := UI.v(9); var pa := UI.paper(); pa.size_flags_horizontal = SIZE_EXPAND_FILL; var pb := UI.paper(); pb.size_flags_horizontal = SIZE_EXPAND_FILL; pa.add_child(UI.scroll(A, Vector2(0, 640))); pb.add_child(UI.scroll(B, Vector2(0, 640))); h.add_child(pa); h.add_child(pb)
	var head := func(p, t): p.add_child(UI.label(t, Data.f_bold, 29)); p.add_child(UI.rule())
	var row := func(p, t, c): var x := UI.h(); var l := UI.label(t, Data.f_text, 24); l.size_flags_horizontal = SIZE_EXPAND_FILL; x.add_child(l); x.add_child(c); p.add_child(x)
	var sl := func(p, t, k, a, b, s): var x := HSlider.new(); x.min_value = a; x.max_value = b; x.step = s; x.value = o[k]; x.custom_minimum_size = Vector2(230, 30); x.focus_mode = FOCUS_NONE; var n := UI.label(str(snappedf(o[k], .01)), Data.f_text, 22); n.custom_minimum_size.x = 56; x.value_changed.connect(func(q): o[k] = q; n.text = str(snappedf(q, .01)); apply_opt()); var hh := UI.h(8); hh.add_child(x); hh.add_child(n); row.call(p, t, hh)
	var ck := func(p, t, k): row.call(p, t, UI.btn("On" if o[k] else "Off", func(): o[k] = not o[k]; apply_opt(); options(back), {"w": 120, "size": 22}))
	var ch := func(p, t, k, names, vals): row.call(p, t, UI.btn(names[maxi(0, vals.find(o[k]))], func(): o[k] = vals[(vals.find(o[k]) + 1) % vals.size()]; apply_opt(); options(back), {"w": 230, "size": 22}))
	head.call(A, "Sight"); ch.call(A, "Quality", "quality", ["Low", "Medium", "High", "Extreme"], [0, 1, 2, 3]); ch.call(A, "Upscaling (FSR 2)", "scale", ["Native", "Quality 67%", "Balanced 59%", "Performance 50%"], [1., .67, .59, .5]); ck.call(A, "Vertical sync", "vsync"); sl.call(A, "Brightness", "bright", .6, 1.8, .05); sl.call(A, "Field of view", "fov", 70, 110, 1); sl.call(A, "Film grain", "grain", 0, 2, .1); sl.call(A, "Delirium distortion", "distort", 0, 1, .1); sl.call(A, "Camera shake", "shake", 0, 1.5, .1); ck.call(A, "Muzzle and lightning flashes", "flash")
	head.call(A, "Hearing"); for q in [["Master", "master"], ["Music", "music"], ["Voices", "voice"], ["Effects", "sfx"]]: sl.call(A, q[0], q[1], 0, 1, .05)
	ck.call(A, "Subtitles", "subs"); head.call(B, "Conduct"); ch.call(B, "Difficulty", "difficulty", ["Convalescent", "Committed", "Incurable"], [0, 1, 2]); sl.call(B, "Mouse sensitivity", "sens", .2, 3., .05); ck.call(B, "Invert vertical look", "invert"); head.call(B, "Keys")
	for k in Game.KEYS: row.call(B, Game.KEYNAME[k], UI.btn("press a key" if rebinding == k else Game.key(k), func(): rebinding = k; options(back, "keys"), {"w": 180, "size": 21}))
	show_(frame("Settings", "High is meant for an RTX 3060 Ti. If it drags, lower upscaling first, then quality.", h, [UI.btn("Reset keys", func(): o.keys = {}; Game.bind(); options(back), {"w": 220}), UI.btn("Back", _opt_back.bind(back), {"w": 220})]), false)
	if tab == "keys": var s: ScrollContainer = B.get_parent(); await get_tree().process_frame; if is_instance_valid(s): s.scroll_vertical = 200 + Game.KEYS.keys().find(rebinding) * 30 if rebinding != "" else 240
func apply_opt() -> void: Look.apply(main.get_viewport()); Sfx.volumes(); Game.store_opt(); main.refresh_env()
# ---- afflictions
func afflict(n := 3, min_r := 0, done := Callable()) -> void:
	n += 1 if Game.tier("records") >= 1 else 0; if Game.aff("blind"): min_r = maxi(min_r, 1 if randf() < .5 else 0)
	var set_ := Game.roll(n, min_r); if set_.is_empty(): done.call(); return
	var h := UI.h(26); h.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in set_:
		var a: Array = Data.AFFLICTIONS[k]; var col: Color = Data.TYPE_COL[a[4]]; var p := UI.paper(Vector2(350, 500), 28, Color(1, .985, .95)); var v := UI.v(12); p.add_child(v); v.add_child(UI.label("CHART %03d" % (hash(k) % 611), Data.f_sign, 22, Color(UI.INK, .6))); v.add_child(UI.rule(col.darkened(.15), 9)); v.add_child(UI.label(a[0], Data.f_bold, 38, UI.INK, 0, true)); v.add_child(UI.label(["Common", "Uncommon", "Grave"][a[2]] + " · " + a[4], Data.f_ital, 23, UI.MERC if a[2] == 2 else Color(UI.INK, .7))); var tx := UI.label(a[1], Data.f_text, 28, UI.INK, 0, true); tx.size_flags_vertical = SIZE_EXPAND_FILL; v.add_child(tx)
		var c := Game.aff(k); v.add_child(UI.label("Held %d of %d" % [c, a[3]], Data.f_note, 30, Color(UI.INK, .75))); v.add_child(UI.btn("Admit to this", func(): Game.add_aff(k); Sfx.ui("stamp"); close(); if done.is_valid(): done.call(), {"stamp": true})); h.add_child(p)
		p.mouse_entered.connect(func(): p.self_modulate = Color(1.12, 1.1, 1.05)); p.mouse_exited.connect(func(): p.self_modulate = Color.WHITE)
	var f := []
	if Game.tier("records") >= 3 and Game.run.reroll < 1: f.append(UI.btn("Ask for a second opinion", func(): Game.run.reroll += 1; afflict(n - 1, min_r, done), {"w": 380}))
	show_(frame("Diagnosis", "Choose what is wrong with you.", h, f), false)
# ---- people and buildings
func building(b: String) -> void:
	var B: Dictionary = Data.BUILDINGS[b]; var t := Game.tier(b); var h := UI.h(26); var left := UI.paper(Vector2(560, 0)); var v := UI.v(12); left.add_child(v); h.add_child(left); v.add_child(UI.label(B.name, Data.f_bold, 38)); v.add_child(UI.rule())
	for i in 3:
		var got := i < t; v.add_child(UI.label(["I", "II", "III"][i] + ".  " + B.tiers[i], Data.f_text if got else Data.f_ital, 25, UI.INK if got else Color(UI.INK, .6), 0, true))
		if i == t: v.add_child(UI.label("Cost: " + Data.cost_text(B.cost[i]), Data.f_note, 31, UI.MERC, 0, true)); v.add_child(UI.btn("Build" if t == 0 else "Improve", func(): if Game.pay(B.cost[i]): Game.save.build[b] = i + 1; Game.store(); Sfx.ui("build"); main.built(b); building(b), {"off": not Game.has(B.cost[i]), "stamp": true}))
	v.add_child(UI.gap(8)); v.add_child(UI.rule()); v.add_child(UI.label("In the drawer", Data.f_ital, 23)); v.add_child(UI.label(bank_line(), Data.f_text, 21, UI.INK, 0, true)); var right := UI.paper(); right.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(right); var w := UI.v(14); right.add_child(UI.scroll(w, Vector2(0, 600))); var sub := ""
	match b:
		"armoury": _forge(w); sub = "Knell. Gunsmith, Ninth Carinthian Rifles."
		"dispensary": _gear(w); sub = "Sister Perpetua Oyelaran. Nights."
		"records": _souls(w); sub = "Wilhelmina Aschenbrand. Records."
		"kennel": _beasts(w); sub = "Something is under the straw, digging."
		"chapel": _penance(w); sub = "Nobody is in."
		"boiler": w.add_child(UI.label("The boiler was never lit. The pipes were warm when Knell opened them, and they lead down. What he has built here only borrows.", Data.f_text, 27, UI.INK, 0, true)); w.add_child(UI.label("“Something down there is keeping US warm.”", Data.f_hand, 24, Color(UI.INK, .8), 0, true)); sub = "Heat, and light, and a little certainty."
	show_(frame(B.name, sub, h, [UI.btn("Step away", close, {"w": 240})]))
func _item(w: Control, name_: String, sub: String, text: String, b: Array) -> void:
	var x := UI.h(18); var v := UI.v(2); v.size_flags_horizontal = SIZE_EXPAND_FILL; x.add_child(v); v.add_child(UI.label(name_, Data.f_bold, 28)); if sub != "": v.add_child(UI.label(sub, Data.f_ital, 21, Color(UI.INK, .72), 0, true))
	v.add_child(UI.label(text, Data.f_text, 23, UI.INK, 0, true)); var bv := UI.v(6); for q in b: bv.add_child(q)
	x.add_child(bv); w.add_child(x); w.add_child(UI.rule(Color(UI.INK, .25), 1))
func _forge(w: Control) -> void:
	var cap := 3 if Game.tier("armoury") >= 3 else 2; w.add_child(UI.label("Weapons carried: %d of %d. The Service No. 9 always comes along." % [Game.save.load.size(), cap], Data.f_ital, 23, UI.INK, 0, true))
	for k in Data.WEAPONS:
		var d: Dictionary = Data.WEAPONS[k]; var own: bool = k in Game.save.weapons; var g := int(Game.save.temper.get(k, 0)); var bs := []
		if not own: bs.append(UI.btn("Forge", func(): if Game.pay(Data.FORGE[k]): Game.save.weapons.append(k); Game.store(); Sfx.ui("build"); main.built("armoury"); building("armoury"), {"size": 24, "w": 230, "off": not Game.has(Data.FORGE[k])}))
		else:
			var on: bool = k in Game.save.load
			if k != "pistol": bs.append(UI.btn("Carried" if on else "Carry", func(): _carry(k, cap), {"size": 24, "w": 230}))
			var mx: int = [0, 1, 3, 4][Game.tier("armoury")]
			if g < 4: bs.append(UI.btn("Temper" if g < mx else "Armoury too small", func(): if Game.pay(Data.TEMPER[g]): Game.save.temper[k] = g + 1; Game.store(); Sfx.ui("build"); building("armoury"), {"size": 24, "w": 230, "off": g >= mx or not Game.has(Data.TEMPER[g])}))
		var extra := "\nForge: " + Data.cost_text(Data.FORGE[k]) if not own else ("\nNext temper: " + Data.cost_text(Data.TEMPER[g]) if g < 4 else "\nFully tempered.")
		_item(w, d.name + ("  +%d" % g if g else ""), d.sub, "%s\n%s · %d damage%s · %d a minute · magazine %d%s" % [d.desc, d.type, int(d.dmg * (1. + .12 * g)), (" x%d" % d.pellets) if d.pellets > 1 else "", d.rpm, d.mag, extra], bs)
func _carry(k: String, cap: int) -> void:
	var l: Array = Game.save.load
	if k in l: l.erase(k)
	else:
		if l.size() >= cap: l.remove_at(1)
		l.append(k)
	Game.store(); main.player.vm.load_out(); building("armoury")
func _gear(w: Control) -> void:
	for slot in ["coat", "charm", "lens"]:
		w.add_child(UI.label({"coat": "Coats", "charm": "Charms", "lens": "Lamp chimneys"}[slot], Data.f_sign, 32, UI.MERC))
		for k in Data.GEAR:
			var g: Array = Data.GEAR[k]
			if g[0] != slot: continue
			var own: bool = k in Game.save.gear; var on: bool = Game.save.worn.get(slot, "") == k
			_item(w, g[1], "" if own else Data.cost_text(g[3]), g[2], [UI.btn("Worn" if on else ("Wear" if own else "Sew"), func(): _wear(k, slot, own, on), {"size": 24, "w": 180, "off": not own and not Game.has(g[3])})])
func _wear(k: String, slot: String, own: bool, on: bool) -> void:
	if not own:
		if not Game.pay(Data.GEAR[k][3]): return
		Game.save.gear.append(k); Sfx.ui("build")
	if on: Game.save.worn.erase(slot)
	else: Game.save.worn[slot] = k
	Game.store(); main.player.refresh(); building("dispensary")
func _souls(w: Control) -> void:
	w.add_child(UI.label("Souls recovered from the Specimen Store ride in your lamp. One at a time; they bicker.", Data.f_ital, 23, UI.INK, 0, true))
	for k in Data.SOULS:
		var s: Dictionary = Data.SOULS[k]
		if k in Game.save.souls: _item(w, s.name, s.sub, s.text, [UI.btn("In the lamp" if Game.save.soul == k else "Carry", func(): Game.save.soul = "" if Game.save.soul == k else k; Game.store(); building("records"), {"size": 24, "w": 200})])
		else: _item(w, "An empty jar", "Not yet recovered", "Look for the Specimen Store behind a door on the way down.", [])
	w.add_child(UI.btn("Read the files", func(): journal(func(): building("records")), {"w": 300}))
func _beasts(w: Control) -> void:
	if Game.tier("kennel") < 1: w.add_child(UI.label("Under the crates, something is breathing. Knell says it has been digging at the same patch of floor for nine years. He says that if there were straw it might lie down.", Data.f_text, 27, UI.INK, 0, true)); return
	for k in Data.BEASTS:
		var b: Dictionary = Data.BEASTS[k]; var own: bool = k in Game.save.beasts
		if own: _item(w, b.name, b.sub, b.text, [UI.btn("At heel" if Game.save.beast == k else "Call", func(): Game.save.beast = "" if Game.save.beast == k else k; Game.store(); main.built("kennel"); building("kennel"), {"size": 24, "w": 200})])
		else: _item(w, b.name, b.sub, b.text + "\nCost: " + Data.cost_text(b.cost) + ("" if Game.tier("kennel") >= 2 else "\nNeeds a better kennel."), [UI.btn("Tame", func(): if Game.pay(b.cost): Game.save.beasts.append(k); Game.save.beast = k; Game.store(); main.built("kennel"); building("kennel"), {"size": 24, "w": 200, "off": Game.tier("kennel") < 2 or not Game.has(b.cost)})])
func _penance(w: Control) -> void:
	w.add_child(UI.label("Penances make the descent harder, and pay in scruples. They last until you lift them.", Data.f_ital, 23, UI.INK, 0, true))
	for k in Data.PENANCES: var p: Array = Data.PENANCES[k]; var on: bool = k in Game.save.penance; _item(w, p[0], "+%d%% scruples" % int(p[2] * 100), p[1], [UI.btn("Taken" if on else "Take", func(): _toggle_pen(k), {"size": 24, "w": 180})])
func _toggle_pen(k: String) -> void:
	if k in Game.save.penance: Game.save.penance.erase(k)
	else: Game.save.penance.append(k)
	Game.store(); building("chapel")
func _opt_back(back: Callable) -> void:
	Game.store_opt()
	if main.mode == "title": title()
	else: back.call()
func _back(back: Callable) -> void:
	if back.is_valid(): back.call()
	else: close()
# ---- the lift
func lift() -> void:
	var h := UI.h(26); var a := UI.paper(Vector2(620, 0)); var v := UI.v(8); a.add_child(v); h.add_child(a); v.add_child(UI.label("Wards", Data.f_bold, 34)); v.add_child(UI.rule()); var wards := ["The Waiting Room", "Hydrotherapy", "The Refectory", "The Endowment", "The Marsh Wing", "The Crematorium", "The Sella", "The Archive", "Cocytus"]
	for i in 9: v.add_child(UI.label("%s   %s" % [["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"][i], wards[i]] + ("" if i == 0 else "   (sealed)"), Data.f_text if i == 0 else Data.f_ital, 26, UI.INK if i == 0 else Color(UI.INK, .42)))
	v.add_child(UI.gap(4)); v.add_child(UI.label("Difficulty: %s.  Penance: x%.2f scruples." % [Game.DIFF[Game.opt.difficulty].n, Game.pen()], Data.f_ital, 23)); v.add_child(UI.btn("Change difficulty", func(): Game.opt.difficulty = (int(Game.opt.difficulty) + 1) % 3; Game.store_opt(); lift(), {"size": 24}))
	var b := UI.paper(); b.size_flags_horizontal = SIZE_EXPAND_FILL; var w := UI.v(10); b.add_child(w); h.add_child(b); w.add_child(UI.label("You are carrying", Data.f_bold, 34)); w.add_child(UI.rule())
	for k in Game.save.load: w.add_child(UI.label("%s   +%d" % [Data.WEAPONS[k].name, int(Game.save.temper.get(k, 0))], Data.f_text, 28)); w.add_child(UI.label(Data.WEAPONS[k].sub, Data.f_ital, 21, Color(UI.INK, .7)))
	for s in Game.save.worn.values(): w.add_child(UI.label(Data.GEAR[s][1] + ". " + Data.GEAR[s][2], Data.f_text, 24, UI.INK, 0, true))
	w.add_child(UI.label("Beside you: " + (Data.BEASTS[Game.save.beast].name if Game.save.beast != "" else "nobody"), Data.f_text, 25)); w.add_child(UI.label("In the lamp: " + (Data.SOULS[Game.save.soul].name if Game.save.soul != "" else "a flame"), Data.f_text, 25)); w.add_child(UI.label("Phials: %d.  Grenades: 2." % Game.tier("dispensary"), Data.f_text, 25))
	show_(frame("The Lift", "Nine buttons. The ninth is worn smooth.", h, [UI.btn("Not yet", close, {"w": 220}), UI.btn("Descend to the First Ward", func(): on_close = Callable(); close(); main.descend(), {"w": 420, "stamp": true})]))
# ---- shop in the dispensary hatch
func shop(stock: Array) -> void:
	var p := UI.paper(); var w := UI.v(12); p.add_child(UI.scroll(w, Vector2(0, 560)))
	for s in stock: _item(w, s.n, "%d grains" % s.c if not s.get("sold") else "Dispensed", s.t, [UI.btn("Take", func(): if Game.run.grain >= s.c: Game.run.grain -= s.c; s.sold = true; Sfx.ui("scruple"); s.f.call(); Game.changed.emit(); if cur and not s.get("menu"): shop(stock), {"size": 26, "w": 200, "off": s.get("sold", false) or Game.run.grain < s.c})])
	show_(frame("Dispensary Hatch", "There is nobody behind the counter. The till is honest.   You have %d grains." % Game.run.grain, p, [UI.btn("Step away", close, {"w": 240})]))
# ---- journal
var jtab := 0
func journal(back := Callable()) -> void:
	var h := UI.h(22); var tabs := UI.v(8); tabs.custom_minimum_size.x = 270; h.add_child(tabs); var names := ["My account", "Testimony", "The damned", "Cases"]
	for i in 4: tabs.add_child(UI.btn(names[i], func(): jtab = i; journal(back), {"dark": i != jtab, "size": 28}))
	var p := UI.paper(); p.size_flags_horizontal = SIZE_EXPAND_FILL; h.add_child(p); var w := UI.v(12); p.add_child(UI.scroll(w, Vector2(0, 640)))
	match jtab:
		0:
			w.add_child(UI.label("Some of what I have written here is not so. Testimony found below may oblige me to correct it.", Data.f_ital, 24, Color(UI.INK, .75), 0, true))
			for k in Data.JOURNAL:
				var j: Array = Data.JOURNAL[k]; var fx: bool = k in Game.save.fixed; w.add_child(UI.label(j[0], Data.f_bold, 32)); var t := RichTextLabel.new(); t.bbcode_enabled = true; t.fit_content = true; t.add_theme_font_override("normal_font", Data.f_note); t.add_theme_font_size_override("normal_font_size", 34); t.add_theme_color_override("default_color", UI.INK); t.text = ("[s]%s[/s]" % j[1] if fx else j[1]); w.add_child(t)
				if fx: w.add_child(UI.label(j[2], Data.f_note, 35, UI.MERC, 0, true))
				elif Game.can_fix(k): w.add_child(UI.btn("Strike it out, and write what happened", func(): Game.save.fixed.append(k); Game.bank("scruple", 60); Game.store(); Sfx.ui("paper"); Game.toast.emit("Corrected: " + j[0], "60 scruples. It hurts less than expected.", UI.MERC); journal(back), {"w": 520, "size": 26}))
				w.add_child(UI.rule(Color(UI.INK, .3), 1))
		1:
			w.add_child(UI.label("%d of %d recovered" % [Game.save.lore.size(), Data.LORE.size()], Data.f_ital, 24))
			for k in Data.LORE: if k in Game.save.lore: var l: Array = Data.LORE[k]; w.add_child(UI.label(l[0], Data.f_bold, 30)); w.add_child(UI.label(l[1], Data.f_ital, 22, UI.MERC)); w.add_child(UI.label(l[2], Data.f_text, 25, UI.INK, 0, true)); w.add_child(UI.rule(Color(UI.INK, .3), 1))
		2:
			for k in Data.ENEMIES: if Game.save.heard.has("met_" + k): var e: Dictionary = Data.ENEMIES[k]; w.add_child(UI.label(e.name, Data.f_bold, 30)); w.add_child(UI.label(e.lore, Data.f_text, 25, UI.INK, 0, true)); w.add_child(UI.label("Leaves: %s" % Data.MATS[e.drop][0], Data.f_ital, 22, UI.MERC)); w.add_child(UI.rule(Color(UI.INK, .3), 1))
			if w.get_child_count() == 0: w.add_child(UI.label("You have not met any of them yet.", Data.f_ital, 26))
		3:
			for k in Data.CASES: var c: Array = Data.CASES[k]; var done: bool = k in Game.save.cases; var n := mini(c[3], int(Game.save.stats.get(c[2], 0))); w.add_child(UI.label(c[0] + ("   CLOSED" if done else ""), Data.f_bold, 28, UI.MERC if done else UI.INK)); w.add_child(UI.label("%s   %d / %d   ·   %d scruples" % [c[1], n, c[3], c[4]], Data.f_text, 24, UI.INK, 0, true)); w.add_child(UI.bar(float(n) / c[3], 420.)); w.add_child(UI.gap(4))
	show_(frame("Journal of O. Varga-Reisz", "", h, [UI.btn("Close", _back.bind(back), {"w": 220})]))
# ---- after
func results(won: bool, got: Dictionary, done: Callable) -> void:
	var p := UI.paper(Vector2(900, 0), 44); var v := UI.v(12); p.add_child(v); v.add_child(UI.label("CERTIFICATE OF " + ("DISCHARGE" if won else "DEATH"), Data.f_sign, 58, UI.MERC if not won else UI.INK, HORIZONTAL_ALIGNMENT_CENTER)); v.add_child(UI.rule()); v.add_child(UI.label("Varga-Reisz, Ottoline. " + ("The First Ward is closed. The second lift is waiting, and somebody below has started to hum." if won else "Expired in %s. Returned to bed nine. Cause: %s." % [Chambers.NAMES.get(Game.run.get("room", ""), "the First Ward"), ["not looking behind her", "arithmetic", "a waiting list", "somebody else's name", "carrying on"].pick_random()]), Data.f_text, 29, UI.INK, 0, true))
	v.add_child(UI.label("Chambers passed %d    Damned laid to rest %d    Time %d:%02d" % [Game.run.get("depth", 0) + (1 if won else 0), Game.run.get("kills", 0), int(Game.run.time) / 60, int(Game.run.time) % 60], Data.f_ital, 26)); v.add_child(UI.rule()); v.add_child(UI.label("Carried home" if won else "What was still in your pockets", Data.f_bold, 28))
	for k in got: if got[k] > 0: v.add_child(UI.label("%d   %s" % [got[k], "scruples" if k == "scruple" else Data.MATS[k][0]], Data.f_text, 27))
	v.add_child(UI.label("O. V-R." if won else "Sr. P. Oyelaran", Data.f_script, 64, Color(UI.INK, .85), HORIZONTAL_ALIGNMENT_RIGHT)); v.add_child(UI.btn("Wake in bed nine", func(): close(); done.call(), {"stamp": true})); var r := UI.full(Control.new()); r.add_child(UI.dim(.86)); r.add_child(UI.centre(p)); show_(r, false)
