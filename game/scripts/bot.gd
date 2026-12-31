extends Node
## Automated play for testing: --  bot_run | bot_tut | bot_shots
var main; var job := ""; var t := 0.; var shots := 0; var last := -2; var log_t := 0.; var stuck := 0.; var seen := {}; var ended := false; var dir := "user://"
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; Game.demo = true; Game.save = Game.fresh(); var a := OS.get_cmdline_user_args(); if a.size() > 1: dir = a[1]
	await get_tree().process_frame
	match job:
		"bot_run":
			Game.save.tutorial = true; Game.save.beast = "pfennig"; Game.save.beasts = ["pfennig"]; Game.save.build.kennel = 1; Game.save.weapons = Data.WEAPONS.keys(); Game.save.load = ["pistol", "prayerwheel", "absolution"]; Game.save.load = Array(a[2].split(",")) if a.size() > 2 else Game.save.load; await main.to_hq(); print("BOT hq ok"); main.descend()
		"bot_shot": Game.opt.quality = int(a[3]) if a.size() > 3 else 1; Game.opt.scale = 1.; Look.apply(get_viewport()); _shot(a[2])
		"bot_null": print("BOT null walk"); buttons(null); print("BOT survived"); get_tree().quit()
		"bot_die": _die()
		"bot_tut": main.new_game(); await get_tree().create_timer(2.).timeout; main.skip = true
func press(a: String, on := true) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)
func buttons(n: Node, out := []) -> Array:
	if n is Button and not n.disabled: out.append(n)
	for c in n.get_children(): buttons(c, out)
	return out
func _process(d: float) -> void:
	if not is_instance_valid(main) or not is_instance_valid(main.player): return
	t += d; log_t += d
	if Time.get_ticks_msec() > 70000: print("BOT TIMEUP t=%d mode=%s" % [t, main.mode], " obj=", main.hud.obj, "/", main.hud.obj_sub, " fps=", int(Engine.get_process_frames() / 100.)); get_tree().quit(2); return
	var p: Player = main.player
	if job == "bot_shot" and OS.has_environment("TICK"): print("TICK ", Time.get_ticks_msec(), " t=", snappedf(t, .01), " draws=", Engine.get_frames_drawn())
	if job == "bot_tut" or job == "bot_run": _play(p, d)
func _play(p: Player, d: float) -> void:
	if main.menus.open():
		var bs := buttons(main.menus.cur); var want := bs.filter(func(b): return b.text in ["Admit to this", "Wake in bed nine"]); if want.size():
			if want[0].text == "Wake in bed nine": print("BOT RESULTS kills=", Game.run.kills, " time=", int(Game.run.time), " haul=", Game.run.haul, " aff=", Game.run.aff, " low=", seen.get("low", 0)); ended = true; get_tree().quit(); return
			want.pick_random().pressed.emit()
		return
	if not p.active: return
	var depth := int(Game.run.get("depth", -1))
	if depth != last and main.mode == "run": last = depth; stuck = 0.; print("BOT t=%d depth=%d room=%s kind=%s delirium=%.1f hp=%d grain=%d" % [t, depth, Game.run.room, main.descent.tag.kind, Game.run.delirium, p.hp, Game.run.grain])
	stuck += d; if stuck > 260.: print("BOT STUCK depth=", depth, " mode=", main.mode, " obj=", main.hud.obj_sub, " alive=", main.descent.alive if main.descent else -1, " en=", get_tree().get_nodes_in_group("enemies").map(func(e): return [e.id, e.st, e.global_position, e.phantom])); get_tree().quit(1); return
	if p.hp < 40.: seen["low"] = seen.get("low", 0) + 1; p.hp = 100.
	var e: Enemy = null; var bd := 99.
	for x in get_tree().get_nodes_in_group("enemies"): var q: float = x.global_position.distance_to(p.global_position) + (0. if x.sees(p.cam.global_position) else 30.); if q < bd: bd = q; e = x
	if e and p.vm.process_mode != PROCESS_MODE_DISABLED or e and e.phantom:
		var v := e.creature.joint("spine_02" if not e.phantom else "spine_01") - p.cam.global_position; p.yaw = atan2(-v.x, -v.z); p.pitch = atan2(v.y, Vector2(v.x, v.z).length())
		if e.phantom: p.lamp_on = true
		press("fire", fmod(t, .25) < .15 or p.vm.W.get("auto", false)); press("fwd", bd > 5.); press("right", fmod(t, 3.) < 1.2); press("left", fmod(t, 3.) > 1.8)
		if p.rite_target(): p.use()
		if randf() < d * .5: p.dash()
		if randf() < d * .3: p.vm.melee()
		if randf() < d * .15: p.vm.equip(p.vm.idx + 1)
		if randf() < d * .08: p.vm.grenade()
		return
	for k in ["fire", "fwd", "left", "right"]: press(k, false)
	if fmod(t, .6) > d: return
	for s in get_tree().get_nodes_in_group("use"):
		if s is Station and s.on and main.mode in ["run", "tutorial"] and s.text not in ["Look over the counter"]: p.global_position = s.global_position + Vector3(0, .1, 1.); s.interact(p); return
	if main.descent and main.mode == "run" and depth in [4, 8] and is_instance_valid(main.descent.boss) and not main.descent.boss.awake and not main.descent.clear: p.global_position = main.descent.boss.global_position * Vector3(1, 0, 1) + Vector3(0, .1, 12.); return
	for x in main.kit.doors: if not x.locked and main.mode in ["run", "tutorial"]: x.interact(p); return

func snap(n: String) -> void:   # drawing is off while waiting (see _shot); draw only the last frames. Needs --fixed-fps
	get_viewport().disable_3d = false; for i in 9: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/s_%s.png" % [dir, n]); print("BOT snap ", n, " tris=%.2fM draws=%d vram=%d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
func hold(s: float) -> void: await get_tree().create_timer(s).timeout
func room(id: String, dep: int, kind := "aff") -> void:
	Game.run = {}; Game.begin(); Game.run.beast = ""; main.mode = "run"; main.player.vm.visible = true; main.player.vm.process_mode = PROCESS_MODE_INHERIT; main.player.lamp_on = true; main.player.reset(); var q := Descent.new(); q.main = main; main.descent = q; main.add_child(q); q.step = dep - 1; q.enter({"kind": kind, "room": id}); q.waves = []; q.set_process(false); main.hud.banner_t = 0.; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func foes(l: Array) -> void:
	var i := 0
	for n in l: var e := Enemy.make(n, Vector3(-1.5 + i * 1.5, .1, -4.6 - (i % 2) * .7), {}); e.set_physics_process(false); e.face(main.player.global_position, 99.); e.creature.play(["idle", "walk", "attack"][i % 3], .5); i += 1
func _shot(n: String) -> void:
	get_viewport().disable_3d = true
	var p: Player = main.player; Game.save.weapons = Data.WEAPONS.keys(); Game.save.build = {"armoury": 2, "dispensary": 2, "kennel": 1, "records": 1, "chapel": 1, "boiler": 1}; Game.save.beasts = ["pfennig"]; Game.save.beast = "pfennig"; Game.save.souls = ["tau"]; Game.save.bank = {"scruple": 240, "wire": 5, "ticket": 12}; Game.save.lore = ["l01", "l07", "l21", "l08"]; var w := n.split("-")
	match w[0]:
		"title": Game.save.tutorial = true; main.to_title(); await hold(4.); await snap(n)
		"pro": main.new_game(); await hold(float(w[1])); await snap(n)
		"tut": main.tutorial(); await hold(3.); await snap(n)
		"hq":
			main.to_hq(); await hold(4.5); if w.size() > 1: p.place(Vector3(float(w[1]) - 10., .1, -float(w[2])), float(w[3])); await hold(1.)
			await snap(n)
		"menu":
			main.to_hq(); await hold(4.); Game.run = {"aff": {}, "reroll": 0, "grain": 90, "depth": 2, "kills": 31, "time": 611., "delirium": 0., "soul": "", "room": "ward"}
			match w[1]:
				"forge": main.menus.building("armoury")
				"gear": main.menus.building("dispensary")
				"aff": main.menus.afflict(3, 0)
				"lift": main.menus.lift()
				"journal": main.menus.journal()
				"opt": main.menus.options(main.menus.pause)
				"pause": main.menus.pause()
				"dead": main.menus.results(false, {"scruple": 41, "wire": 3, "ticket": 2}, func(): pass)
			await hold(.8); await snap(n)
		"gun":
			Game.save.load = [w[1]]; room(w[2] if w.size() > 2 else "ward", 1); p.vm.equip(0); await hold(1.6); foes(w[3].split(",") if w.size() > 3 else ["unadmitted", "orderly", "novice"]); await hold(1.8)
			var act: String = w[4] if w.size() > 4 else ""
			match act:
				"fire": p.vm.fire(); await get_tree().process_frame
				"reload": p.vm.ammo[p.vm.cur] = 0; p.vm.reload(); await hold(p.vm.W.reload * .45)
				"ads": p.foc = 1.; p.vm.aiming = true; Input.action_press("aim"); await hold(.6)
				"melee": p.vm.melee(); await hold(.2)
			await snap(n)
		"guns":
			Game.save.load = Data.WEAPONS.keys(); room("dispensary", 3, "shop"); main.hud.show_hud = false; Sfx.hush(); main.hud.visible = false; await hold(1.4)
			var act2: String = w[1] if w.size() > 1 else ""
			for g in (w[2].split(",") if w.size() > 2 else PackedStringArray(Data.WEAPONS.keys())):
				p.vm.equip(p.vm.slots.find(g)); await hold(.7)
				if act2 == "reload": p.vm.ammo[g] = 0; p.vm.reload(); await hold(p.vm.W.reload * .45); p.vm.set_process(false)
				if act2 == "ads": p.vm.set_process(false); p.foc = 1.; p.set_process(false); p.cam.fov = 66; p.vm._pose(.01)
				await snap(n + "_" + g); p.vm.set_process(true); get_viewport().disable_3d = true
		"hunt": Game.save.load = ["absolution"]; room("court", 4, "hunt"); await hold(1.); p.place(Vector3(0, .1, -18.5), 0.); await hold(1.5); main.descent._wake_visitor(); main.descent.boss.set_physics_process(false); main.descent.boss.creature.play("attack", .5); await hold(1.2); await snap(n)
		"boss": Game.save.load = ["widow"]; room("registry", 8, "boss"); await hold(1.); p.place(Vector3(0, .1, -26.), 0.); await hold(1.5); main.descent.boss.wake(); main.descent._bar(main.descent.boss, "The Registrar", "Minos, as was. Admissions."); await hold(1.6); await snap(n)
	get_tree().quit()

func ok(n: String, c: bool) -> void: print("BOT ", "PASS " if c else "FAIL ", n, "" if c else "  t=%.1f mode=%s active=%s hp=%.0f slots=%d menu=%s run=%s" % [t, main.mode, main.player.active, main.player.hp, main.player.vm.slots.size(), main.menus.open(), str(Game.run).left(260)])
func _die() -> void:
	var p: Player = main.player; var M: Menus = main.menus; Game.save.tutorial = true; Game.save.bank = {"scruple": 9999}; for k in Data.MATS: Game.save.bank[k] = 99
	await main.to_hq(); ok("hq", main.mode == "hq" and p.active)
	for b in Data.BUILDINGS:
		for i in 3:
			main.open_station(b); for x in buttons(M.cur): if x.text in ["Build", "Improve"]: x.pressed.emit(); break
			await hold(.2)
		M.close()
	ok("all buildings tier 3 " + str(Game.save.build), Game.save.build.values().all(func(v): return v == 3)); ok("pfennig", Game.save.beast == "pfennig")
	for k in 6: main.open_station("armoury"); for x in buttons(M.cur): if x.text == "Forge": x.pressed.emit(); break
	ok("all weapons forged", Game.save.weapons.size() == 7); M._carry("censer", 3); ok("three carried " + str(Game.save.load), Game.save.load.size() == 3); M._wear("charm_nib", "charm", false, false); ok("gear worn", Game.worn("cheat") == 1.); M._toggle_pen("crowd"); M._toggle_pen("lies"); M._toggle_pen("dark"); ok("penance", is_equal_approx(Game.pen(), 1.6))
	Game.save.lore = Data.LORE.keys(); Game.save.souls = ["tau", "leocadia"]; Game.save.soul = "leocadia"; for i in 4: M.jtab = i; M.journal(); await hold(.1)
	M.options(M.pause); await hold(.1); M.rebinding = "use"; var e := InputEventKey.new(); e.pressed = true; e.physical_keycode = KEY_T; M._input(e); await hold(.2); ok("rebinding", Game.key("use") == "T"); Game.opt.keys = {}; Game.bind(); M.pause(); await hold(.1); M.close(); ok("menus close and unpause", not get_tree().paused and not M.open())
	Game.demo = false; Game.store(); Game.save = {}; Game.load_all(); ok("save round trip", Game.save.weapons.size() == 7 and int(Game.save.build.boiler) == 3); Game.demo = true; DirAccess.remove_absolute(Game.PATH)
	main.descend(); await hold(7.); ok("in run, three weapons, two afflictions", main.mode == "run" and p.vm.slots.size() == 3 and Game.run.aff.size() >= 1 and Game.run.cheat == 1 + Game.aff("resurrect")); Game.run.cheat = 1
	p.iframe = 0.; p.armour = 0.; Game.run.delirium = 0.; p.hurt(9999., Vector3.ZERO); ok("cheat death", p.hp > 0. and p.active); p.iframe = 0.; Game.run.delirium = 4.; p.hurt(9999., Vector3.ZERO); await hold(8.5); ok("false death", p.active and not p.frozen and Game.run.has("lied")); p.phial(); await hold(1.); ok("phial", Game.run.phials == 2); for a in Data.AFFLICTIONS: Game.add_aff(a)
	p.vm.grenade(); p.dash(); await hold(6.); main.descent.blackout(p, true); await hold(4.); M.shop([{"n": "x", "c": 0, "t": "y", "f": func(): pass}]); await hold(.1); M.close(); p.iframe = 0.; p.armour = 0.; Game.run.delirium = 0.; Game.run.cheat = 0; Game.run.lied = 1; p.hurt(99999., Vector3.ZERO); await hold(4.); ok("death certificate", M.open()); var bs := buttons(M.cur) if M.cur else []; if bs.size(): bs[-1].pressed.emit()
	await hold(5.); ok("home again", main.mode == "hq" and p.active and p.hp > 0. and Game.run.is_empty()); main.to_title(); await hold(1.); ok("title", main.mode == "title" and M.open()); get_tree().quit()
