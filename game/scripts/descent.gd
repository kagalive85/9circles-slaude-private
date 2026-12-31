class_name Descent extends Node
## One run through the First Ward: the order of rooms, waves, rewards, the hunt, the boss, and the lies told along the way.
var main; var step := -1; var kit: Kit; var alive := 0; var waves: Array = []; var clear := false; var tag := {}; var lie_t := 14.; var chat_t := 25.; var bag: Array = []; var fight_t := 0.; var beast: Beast; var boss: Boss; var wave_gap := 0.; var closing := false; var tan := 1; var watchers: Array = []; var soul_l: OmniLight3D; var scares := 0
const PLAN := ["fight", "fight", "fight", "rest", "hunt", "fight", "elite", "rest", "boss"]
const REWARD := {"aff": ["AFFLICTION", "a new complaint", Color(.30, .06, .05)], "rare": ["GRAVE AFFLICTION", "a serious one", Color(.45, .05, .03)], "grain": ["GRAINS", "small change", Color(.35, .24, .06)], "mat": ["MATERIALS", "for the infirmary", Color(.05, .24, .19)], "lore": ["TESTIMONY", "somebody wrote it down", Color(.22, .20, .14)], "heal": ["CONVALESCENCE", "rest, and iodine", Color(.06, .22, .13)], "shop": ["DISPENSARY", "grains accepted", Color(.06, .20, .14)], "jars": ["SPECIMEN STORE", "somebody is still in there", Color(.05, .20, .26)], "hunt": ["THE COURTYARD", "something is waiting to be visited", Color(.12, .14, .30)], "boss": ["THE REGISTRY", "have your papers ready", Color(.30, .03, .02)]}
func start() -> void:
	Game.begin(); main.player.reset(); bag = Chambers.LIMBO.duplicate(); bag.erase("waiting"); bag.shuffle(); step = -1; await enter({"kind": "aff", "room": "waiting"})
func tags_for(next: int) -> Array:
	if next >= PLAN.size(): return []
	var k: String = PLAN[next]
	if k == "hunt": return [_t("hunt", "court")]
	if k == "boss": return [_t("boss", "registry")]
	if k == "rest":
		var o := [_t("shop", "dispensary")]
		if next == 3 and Game.save.souls.size() < Data.SOULS.size(): o.append(_t("jars", "jars"))
		else: o.append(_t("heal", _room()))
		return o
	var main_: String = "aff" if k == "fight" else "rare"; var pool := ["aff", "grain", "mat", "lore", "heal"] if k == "fight" else ["mat", "aff"]; pool.shuffle(); var o := [_t(main_, _room()), _t(pool[0], _room())]   # there is always a chart to choose
	if randf() < .45 and pool.size() > 2: o.append(_t(pool[1], _room()))
	o.shuffle()
	return o
func _room() -> String:
	if bag.is_empty(): bag = Chambers.LIMBO.duplicate(); bag.shuffle()
	return bag.pop_front()
func _t(k: String, room: String) -> Dictionary:
	var r: Array = REWARD[k]; var o := {"kind": k, "room": room, "title": r[0], "sub": r[1], "color": r[2]}
	if k == "aff": o["grade"] = 0 if randf() < .7 else 1; if Game.tier("records") >= 2: o.sub = ["common or better", "uncommon or better"][o.grade]
	return o
func enter(t: Dictionary) -> void:
	step += 1; tag = t; Game.run.depth = step; Game.run.delirium = maxf(Game.run.delirium, minf(2.4, step * .32)); Game.run.room = t.room; Game.run.reroll = 0; Game.run["hit"] = false; clear = false; closing = false; alive = 0; waves = []; main.sweep = false; watchers = []; boss = null
	kit = main.build(Chambers.make(t.room, randi(), tags_for(step + 1)), {"out": t.room == "court"}); for d in kit.doors: d.opened.connect(_leave)
	main.player.place(Vector3(0, .1, -1.1)); 
	if step == 0: await main.prewarm(); if not is_inside_tree(): return
	main.player.active = true; main.hud.show_hud = true; watchers = get_tree().get_nodes_in_group("watchers")
	if Game.run.beast != "": beast = Beast.make(Game.run.beast, Vector3(1.2, .2, -1.4))
	if t.room != "court": for i in randi_range(0, 3): Critter.add(kit)
	if step in [2, 5, 6] and randf() < .75: _glimpse()
	_soul_light(); main.hud.objective(Chambers.NAMES[t.room], ["First Ward", "First Ward", "First Ward", "A pause", "The Hunt", "Lower First Ward", "Lower First Ward", "A last pause", "The end of the queue"][mini(step, 8)]); Fx.fade(0., 1.1); main.hud.say_banner(Chambers.NAMES[t.room].to_upper(), "Circle I. Limbo.   Chamber %d of %d" % [step + 1, PLAN.size()], 3.6)
	match PLAN[step] if t.kind not in ["heal"] else "calm":
		"rest": _rest()
		"calm": _rest()
		"hunt": _hunt()
		"boss": _boss()
		_: _fight()
	if step == 0: Sfx.say("limbo_in", true)
	elif step == 1: Sfx.say("limbo_tan1", true)
	elif t.room == "garden": Sfx.say("limbo_snow", true)
	elif randf() < .55 and PLAN[step] in ["fight", "elite"]: tan = tan % 5 + 1; Sfx.say(["limbo_tan%d" % maxi(2, tan), "limbo_ott%d" % tan].pick_random())
func _soul_light() -> void:
	if is_instance_valid(soul_l): soul_l.queue_free()
	if Game.run.soul == "": return
	soul_l = OmniLight3D.new(); soul_l.light_color = Data.SOULS[Game.run.soul].col; soul_l.light_energy = .5; soul_l.omni_range = 2.5; soul_l.position = Vector3(-.25, -.2, -.4); main.player.cam.add_child(soul_l)
# ---- fights
func _fight() -> void:
	Sfx.bed("amb_ward"); Sfx.music("combat_%d" % (step % 2)); var elite: bool = PLAN[step] == "elite"; var pool := ["unadmitted", "unadmitted", "unadmitted", "bedridden"]; if step >= 1: pool += ["usher", "truant"]
	if step >= 2: pool += ["novice", "orderly", "bedridden"]
	if step >= 5: pool += ["dropsical", "orderly", "usher", "novice", "truant"]
	var n := 4 + int(step * .55); if "crowd" in Game.save.penance: n = int(ceil(n * 1.34))
	for w in 2 + int(step >= 2) + int(step >= 5):
		var l := []; for i in n: l.append(pool.pick_random())
		if l.count("novice") > 2: l[l.find("novice")] = "unadmitted"
		waves.append(l)
	if elite: waves[-1] = [["orderly", "novice", "usher"].pick_random() + "!", "unadmitted", "bedridden", "unadmitted"]
	wave_gap = 1.6
func _spawn(l: Array) -> void:
	main.hud.objective(Chambers.NAMES[Game.run.room], "%d left in the queue" % (l.size() + waves.map(func(w): return w.size()).reduce(func(a, b): return a + b, 0)))
	for i in l.size():
		var n: String = l[i]; var el := n.ends_with("!"); n = n.trim_suffix("!"); var p := spot(); _met(n); get_tree().create_timer(i * .28).timeout.connect(func(): if is_instance_valid(kit) and kit.is_inside_tree() and not closing: var e := Enemy.make(n, p, {"elite": el}); e.died.connect(_dead); if el: main.hud.say_banner(Data.ENEMIES[n].name.to_upper(), "senior staff", 3.))
	alive += l.size()
	if Game.lie(2): for i in randi_range(1, int(Game.run.delirium)): Enemy.make(["unadmitted", "usher", "orderly"].pick_random(), spot(), {"phantom": true})
func _met(n: String) -> void:
	if not Game.save.heard.has("met_" + n): Game.save.heard["met_" + n] = 1; if n not in ["visitor", "registrar"]: main.hud.tip(Data.ENEMIES[n].name + ".  " + {"unadmitted": "Shoot the head. When one kneels, finish it.", "orderly": "Slow, heavy, hard to stagger. Strike with the saw as it swings.", "usher": "Throws its own spine. Keep moving sideways.", "novice": "Her tears follow you. Break line of sight.", "bedridden": "Low and fast. It leaps.", "dropsical": "Do not be near it when it dies.", "truant": "Circles, then bites. Wait for the leap."}.get(n, ""), 7.)
func spot(near := 7.) -> Vector3:
	var pl: Vector3 = main.player.global_position; var best := Vector3.ZERO; var map: RID = kit.get_world_3d().navigation_map
	for i in 14: var s: Vector3 = NavigationServer3D.map_get_closest_point(map, kit.spawns.pick_random()); if s.length() > .1 and s.y < 1.: best = s; if s.distance_to(pl) > near and s.distance_to(pl) < 24.: break
	return best + Vector3.UP * .06
func _dead(e: Enemy) -> void:
	if e.phantom: return
	alive -= 1; var left: int = alive + waves.map(func(w): return w.size()).reduce(func(a, b): return a + b, 0); if left > 0: main.hud.objective(Chambers.NAMES[Game.run.room], "%d left in the queue" % left)
	if alive <= 0 and waves.is_empty() and not clear and PLAN[step] in ["fight", "elite"]: _clear()
func _clear() -> void:
	clear = true; main.sweep = true; Fx.slowmo(.3, .5); Sfx.music("explore_%d" % (step % 2)); Sfx.ui("gong", -4.); Game.delirious(-.1)
	if not Game.run.hit: Game.stat("clean"); Game.toast.emit("Clean cuffs", "Not touched once.  +15 grains", UI.BRASS); Game.run.grain += 15
	if randf() < .3: Sfx.say(["kill_1", "kill_2"].pick_random())
	_reward(tag.kind, Vector3(0, 0, -kit.l + 5.5))
	if randf() < .3 or step == 0: Pickup.drop("lore", spot(2.))
func _reward(k: String, p: Vector3) -> void:
	p = NavigationServer3D.map_get_closest_point(kit.get_world_3d().navigation_map, p); main.hud.objective(Chambers.NAMES[Game.run.room], "Take what is owed to you")
	match k:
		"aff", "rare", "hunt":
			var j := Fx.jar(kit, p + Vector3.UP * .9, 1.4, true, Color(1., .35, .12) if k != "aff" else Color(1., .7, .35)); var c := MeshInstance3D.new(); var y := CylinderMesh.new(); y.top_radius = .2; y.bottom_radius = .3; y.height = .9; c.mesh = y; c.position = p + Vector3.UP * .45; c.material_override = kit.M_TRIM; kit.add_child(c); Station.add(kit, p, "Open the chart", func(): j.queue_free(); main.menus.afflict(3, 2 if k == "rare" and randf() < .5 else 1 if k != "aff" else tag.get("grade", 0), _open), 1.1, true); return
		"grain": for i in 14: Pickup.drop("grain", p, 4 + step)
		"mat": for i in 3: Pickup.drop("mat", p, 1, ["ticket", "wire", "iron", "salt", "veil", "vertebra", "fang"].pick_random())
		"lore": Pickup.drop("lore", p); Pickup.drop("lore", p)
		"heal": for i in 3: Pickup.drop("health", p)
	_open()
func _open() -> void:
	for d in kit.doors: d.unlock()
	main.hud.objective("Choose a door", "The signs say what is behind them. Usually.")
	if Game.lie(3) and kit.doors.size() > 1 and randf() < .5: Sfx.say("limbo_ott3")
func _leave(d: Door) -> void:
	if closing: return
	closing = true; Sfx.ui("door_shut", -6.); await Fx.fade(1., .55); await get_tree().create_timer(.15).timeout; if is_instance_valid(self) and not Game.run.is_empty(): enter(d.tag)
# ---- quiet rooms
func _rest() -> void:
	Sfx.bed("amb_ward"); Sfx.music("explore_%d" % (step % 2)); clear = true; Game.delirious(-.8)
	if tag.kind == "shop":
		var pl: Player = main.player; var st := [{"n": "Laudanum phial", "c": 35, "t": "One more swallow.", "f": func(): Game.run.phials += 1}, {"n": "Iodine and a hard look", "c": 25, "t": "Restores 60 health.", "f": func(): pl.heal(60.)}, {"n": "Case of cartridges", "c": 20, "t": "Fills every weapon.", "f": func(): pl.vm.grant(1.)}, {"n": "Stick grenades, two", "c": 20, "t": "From somebody's war.", "f": func(): Game.run.nades += 2}, {"n": "Smelling salts", "c": 25, "t": "Clears delirium.", "f": func(): Game.delirious(-4.)}, {"n": "A fresh complaint", "c": 60, "t": "Choose one affliction, uncommon or better.", "menu": true, "f": func(): main.menus.afflict(3, 1)}, {"n": "Something in a sealed envelope", "c": 30, "t": "Testimony.", "f": func(): Pickup.drop("lore", pl.global_position)}]
		for q in st: q.c = int(q.c * (1.5 + .45 * step) / 5.) * 5
		Station.add(kit, kit.anchors.shop + Vector3(.7, 0, 0), "Look over the counter", func(): main.menus.shop(st), 1.2)
	elif tag.kind == "jars":
		var left := Data.SOULS.keys().filter(func(x): return not (x in Game.save.souls)); var id: String = left[0] if left.size() else ""
		if id != "": var c: Color = Data.SOULS[id].col; var j := Fx.jar(kit, kit.anchors.jar, 1.5, true, c); Sfx.loop_at("sob_far", kit, kit.anchors.jar, -6.); Station.add(kit, kit.anchors.jar + Vector3.DOWN * 1., "Break the seal", func(): j.queue_free(); Sfx.ui("break_glass"); Fx.burst(kit.anchors.jar, c, .5); Game.save.souls.append(id); Game.save.soul = id; Game.run.soul = id; Game.store(); _soul_light(); Sfx.say(id.left(3) + "_free", false, true); Game.toast.emit(Data.SOULS[id].name, Data.SOULS[id].text, c), 1.2, true)
	else: for i in 2: Pickup.drop("health", Vector3(0, .2, -kit.l * .5))
	Pickup.drop("lore", spot(2.)); _open()
# ---- the hunt
func _hunt() -> void:
	Sfx.bed("amb_snow"); Sfx.music("explore_1"); Sfx.say("hunt_1", true); main.hud.objective("The Seventh Courtyard", "Something is sitting in the snow"); boss = Enemy.make("visitor", kit.anchors.center + Vector3.UP * .1); boss.creature.play("pray" if boss.creature.ap.has_animation("pray") else "idle"); boss.died.connect(_hunt_won); _met("visitor")
func _wake_visitor() -> void:
	boss.wake(); Sfx.at("visitor_scream", boss.global_position, 8., 1., 100.); Fx.shake(.7); Sfx.music("hunt", .8); _bar(boss, "The Long Visitor", "it only wants to hold your hand"); boss.start("scream"); if Game.run.soul == "tau" or not Game.save.heard.has("hunt_2"): Sfx.say("hunt_2", true)
	main.hud.tip("Shoot the sacs on its back. Break its arms. Jump or dash through the ring.", 9.)
func _bar(b: Boss, a: String, s: String) -> void: main.hud.boss = b; main.hud.boss_name = a; main.hud.boss_sub = s; main.hud.boss_v = 1.
func _hunt_won(_e: Enemy) -> void:
	main.hud.boss_name = ""; clear = true; main.sweep = true; Sfx.say("hunt_3"); Sfx.music("explore_1", 4.); main.hud.say_banner("THE LONG VISITOR", "has gone home", 5.); Game.delirious(-1.5); await get_tree().create_timer(2.2).timeout; if is_instance_valid(kit) and not closing: Pickup.drop("mat", main.player.global_position, 1, "hand"); _reward("hunt", kit.anchors.center)
# ---- the Registrar
func _boss() -> void:
	Sfx.bed("amb_hq"); Sfx.music("boss_intro", 1.); main.hud.objective("The Registry", "Have your papers ready"); boss = Enemy.make("registrar", kit.anchors.desk + Vector3(0, .1, -1.4)); boss.center = kit.anchors.center; boss.phase.connect(func(n): Sfx.music("boss_2" if n >= 2 else "boss", 1.)); boss.died.connect(_boss_won); _met("registrar")
func _boss_intro() -> void:
	var pl: Player = main.player; clear = true; pl.frozen = true; pl.velocity = Vector3.ZERO; main.hud.show_hud = false; create_tween().tween_property(main.hud, "letter", 1., .7); var c := Camera3D.new(); c.fov = 58; kit.add_child(c); c.global_position = pl.cam.global_position; c.look_at(boss.creature.joint("head")); c.make_current(); boss.creature.play("work" if boss.creature.ap.has_animation("work") else "talk"); var tw := create_tween(); tw.tween_property(c, "global_position", boss.global_position + Vector3(1.6, 2.2, 6.4), 6.5).set_trans(Tween.TRANS_SINE); Sfx.say("boss_1", false, true); Sfx.say("boss_2"); Sfx.say("boss_3"); var t := 0.
	while Sfx.talking() and t < 26. and is_instance_valid(boss):
		await get_tree().process_frame; if not is_inside_tree() or not is_instance_valid(c): return
		t += get_process_delta_time(); if t > .5: c.look_at(boss.creature.joint("head").lerp(boss.global_position + Vector3.UP * 2.4, .4)); if Input.is_action_just_pressed("jump") and t > .6: Sfx.hush()
	pl.cam.make_current(); c.queue_free(); pl.frozen = false; main.hud.show_hud = true; create_tween().tween_property(main.hud, "letter", 0., .5); boss.creature.play("scream"); Sfx.at("registrar_scream", boss.global_position, 8., 1., 100.); Fx.shake(.7); boss.wake(); Sfx.music("boss", .6); _bar(boss, "The Registrar", "Minos, as was. Admissions.")
func _boss_won(_e: Enemy) -> void:
	main.hud.boss_name = ""; Sfx.music("", 2.); main.sweep = true; Sfx.say("boss_die", false, true); main.hud.say_banner("ADMITTED", "The Registrar has closed his book", 6.); Game.delirious(-4.); await get_tree().create_timer(5.).timeout; Sfx.say("boss_after"); Sfx.say("boss_ott"); if not is_inside_tree(): return
	Station.add(kit, kit.anchors.desk + Vector3(0, 0, 1.), "Sign out", func(): main.finish(true), 1., true); main.hud.objective("The Registry", "The book is open. There is a space for you")
# ---- all the time
func _process(dt: float) -> void:
	if Game.run.is_empty() or get_tree().paused or not is_instance_valid(kit): return
	var pl: Player = main.player
	if not pl.active: return
	Game.run.time += dt; wave_gap -= dt
	if waves.size() and alive <= (1 if waves.size() < 3 else 0) and wave_gap <= 0. and not closing: wave_gap = 2.5; _spawn(waves.pop_front())
	if is_instance_valid(boss) and not boss.awake:
		var q := boss.global_position.distance_to(pl.global_position)
		if boss.id == "visitor" and (q < 15. or pl.vm.shots > 0 and pl.vm.fired > .5): _wake_visitor()
		elif boss.id == "registrar" and pl.global_position.z < -13. and not clear: _boss_intro()
	lie_t -= dt
	if lie_t <= 0.: lie_t = randf_range(26., 44.) - Game.run.delirium * 5.; _lie(pl)
	chat_t -= dt
	if chat_t <= 0.: chat_t = randf_range(34., 60.); _chatter(pl)
	if Game.lie(2):   # the statues only move when nobody is looking
		for w in watchers: if is_instance_valid(w) and not pl.cam.is_position_in_frustum(w.global_position + Vector3.UP): var v: Vector3 = pl.global_position - w.global_position; w.rotation.y = atan2(v.x, v.z)
func _chatter(pl: Player) -> void:
	if Sfx.talking(): return
	var es := get_tree().get_nodes_in_group("enemies")
	if Game.run.soul == "tau":
		for e in es: if not e.phantom and e.global_position.distance_to(pl.global_position) < 7. and pl.cam.is_position_behind(e.global_position): Sfx.say("tau_1"); return
		Sfx.say(["tau_2", "tau_3", "tau_4", "tau_5"].pick_random())
	elif Game.run.soul == "leocadia": Sfx.say("leo_2" if es.any(func(e): return e.phantom) else ["leo_1", "leo_3", "leo_4"].pick_random())
	elif Game.run.beast != "" and randf() < .3: Sfx.say("beast_1")
func _lie(pl: Player) -> void:
	var L := int(Game.run.delirium); var fight := get_tree().get_nodes_in_group("enemies").size() > 0
	if L < 1:
		if not fight: Sfx.at(["knock", "cough_far", "sob_far", "hum_far", "creak_0", "creak_1"].pick_random(), pl.global_position + Vector3(randf_range(-9, 9), 1, randf_range(-9, 9)), -5.)
		return
	match randi_range(1, mini(4, L + (1 if not fight and scares < 3 else 0))):
		1:
			Sfx.whisper(); if randf() < .5: Sfx.at("step_%d" % (randi() % 4), pl.global_position + pl.cam.global_basis.z * 2.2, 2.)
		2:
			var a := Enemy.make(["usher", "novice", "orderly"].pick_random(), NavigationServer3D.map_get_closest_point(kit.get_world_3d().navigation_map, pl.global_position + pl.cam.global_basis.z * Vector3(1, 0, 1) * 6.) + Vector3.UP * .05, {"phantom": true}); a.snd("idle", -6.)
		3: blackout(pl, not fight)
		4: Sfx.at(["registrar_scream", "visitor_scream"].pick_random(), pl.global_position + pl.cam.global_basis.z * 3., 2.); Game.toast.emit("The First Ward", "Everybody here is already dead.  Including you.", UI.MERC); Fx.shake(.4)
## The Doctor, at the far door, watching. He is never there when you arrive.
func _glimpse() -> void:
	var c := Creature.new(); kit.add_child(c); c.setup("quenstedt", {"blood": 0.}); c.position = Vector3(0, 0, -kit.l + 1.2); c.rotation.y = PI; c.play("idle", .6); var pl: Player = main.player; var u := 0.
	while is_instance_valid(c) and c.is_inside_tree():
		await get_tree().process_frame; if not is_instance_valid(c) or not c.is_inside_tree(): return
		if pl.global_position.distance_to(c.global_position) < 12. or pl.in_lamp(c.global_position + Vector3.UP * 1.4, 1.7): u += get_process_delta_time()
		if u > .7 or Game.run.get("kills", 0) > 60:
			Sfx.at("buzz", c.global_position, -4.); Sfx.at("hum_far", c.global_position); c.queue_free(); var b: OmniLight3D = kit.doors[0].bulb if kit.doors.size() else null
			if b: var e := b.light_energy; b.light_energy = 0.; b.create_tween().tween_property(b, "light_energy", e, .1).set_delay(.4)
			return
## The lights go. For a moment there is somebody very close.
func blackout(pl: Player, face: bool) -> void:
	scares += 1; var ls := kit.find_children("*", "Light3D", true, false).filter(func(x): return x.visible); Sfx.ui("buzz", -4.); for l in ls: l.visible = false
	var was := pl.lamp_on; pl.lamp_on = false; await get_tree().create_timer(randf_range(.9, 1.6)).timeout; if not is_instance_valid(kit) or not kit.is_inside_tree(): pl.lamp_on = was; return
	if face:
		var c := Creature.new(); kit.add_child(c); c.setup(["usher", "novice", "unadmitted", "orderly", "quenstedt"].pick_random(), {}); var f := -pl.cam.global_basis.z; f.y = 0.; f = f.normalized(); c.global_position = pl.global_position + f * 1.05 + Vector3.DOWN * maxf(0., c.joint("head").y - c.global_position.y - 1.58); c.look_at(pl.global_position * Vector3(1, 0, 1) + Vector3(0, c.global_position.y, 0)); c.play("scream", 1.4, .2)
		for m in Mats.meshes(c): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := OmniLight3D.new(); s.light_color = Color(1., .75, .55); s.light_energy = 3.; s.omni_range = 3.; pl.cam.add_child(s); s.position = Vector3(0, -.35, -.3); Sfx.ui("sting_%d" % (randi() % 3), 2.); Sfx.ui("unadmitted_attack_0", 2., .7); Fx.shake(.8); Fx.hurt = .5; await get_tree().create_timer(.42).timeout; c.queue_free(); s.queue_free(); await get_tree().create_timer(.35).timeout
	for l in ls: if is_instance_valid(l): l.visible = true
	pl.lamp_on = was
