extends Node3D
## Owns the current place, the player, the interface and the order of events.
var player: Player; var hud: Hud; var menus: Menus; var world: Node3D; var env: WorldEnvironment; var mode := ""; var descent: Descent; var sweep := false; var outdoors := false; var env_o := {}; var kit: Kit; var tcam: Camera3D; var t := 0.; var skip := false; var rec := 0; var lied := false; var seq := 0
func _ready() -> void:
	Game.main = self; env = WorldEnvironment.new(); add_child(env); var cl := CanvasLayer.new(); cl.layer = 5; add_child(cl); hud = Hud.new(); hud.main = self; cl.add_child(hud); var c2 := CanvasLayer.new(); c2.layer = 8; add_child(c2); menus = Menus.new(); menus.main = self; menus.process_mode = PROCESS_MODE_ALWAYS; c2.add_child(menus)
	world = Node3D.new(); add_child(world); Fx.world = world; player = Player.new(); add_child(player); hud.bind(player); player.died.connect(_died); player.vm.visible = false; Look.apply(get_viewport()); get_tree().set_auto_accept_quit(true)
	var a := OS.get_cmdline_user_args()
	if a.size() and a[0].begins_with("bot"): var b: Node = load("res://scripts/bot.gd").new(); b.main = self; b.job = a[0]; add_child(b); return
	to_title()
func build(k: Kit, o := {}) -> Kit:
	var old := world; world = Node3D.new(); add_child(world); Fx.world = world; Fx.decals.clear(); old.get_parent().remove_child(old); old.queue_free(); kit = k; world.add_child(k); outdoors = o.get("out", false)
	env_o = {"sky": "kloppenheim_07_puresky", "sky_e": .12, "fog": .02, "amb_e": .24, "gi": false} if outdoors else {"amb_e": o.get("amb", .15)}; refresh_env(); return k
func refresh_env() -> void: env.environment = Look.env(env_o)
func calm() -> void: seq += 1; Engine.time_scale = 1.; get_tree().paused = false; Game.run = {}; hud.boss_name = ""; hud.obj = ""; hud.letter = 0.; hud.hint_t = 0.; player.active = false; player.frozen = false; Fx.lens_set("delirium", 0.); Fx.lens_set("low", 0.); if is_instance_valid(descent): descent.queue_free()
# ---- title
func to_title() -> void:
	calm(); mode = "title"; Sfx.hush(); hud.show_hud = false; player.vm.visible = false; if menus.open(): menus.close()
	build(Chambers.make("ward", 5, [{"title": "WARD I"}]), {"amb": .2}); tcam = Camera3D.new(); tcam.fov = 62; world.add_child(tcam); tcam.position = Vector3(1.2, 1.5, -2.); tcam.make_current(); player.lamp_on = false; var v := Creature.new(); v.position = Vector3(1.5, 0, -14.5); world.add_child(v); v.setup("visitor"); v.rotation.y = PI + .2; v.play("idle", .6); kit.anchors["v"] = v; Sfx.music("menu"); Sfx.bed("amb_ward", -14.); Fx.fade_v = 1.; Fx.fade(0., 3.); menus.title()
func _process(d: float) -> void:
	t += d
	if mode == "title" and is_instance_valid(tcam): tcam.position = Vector3(1.2 + sin(t * .11) * .35, 1.5 + sin(t * .17) * .05, -2. - (1. - cos(t * .05)) * 1.6); tcam.look_at(Vector3(1.0, 1.9, -14.)); tcam.rotation.z = sin(t * .13) * .012
	if get_tree().paused and mode != "title": return
	if mode == "hq" and Game.player.global_position.y < -3.: player.place(kit.anchors.bed)
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("perf"): hud.perf = not hud.perf
	if menus.open():
		if e.is_action_pressed("ui_cancel") and menus.esc_ok: menus.close()
		return
	if e.is_action_pressed("ui_cancel"): menus.pause() if mode in ["hq", "run", "tutorial"] and player.hp > 0. else set("skip", true)
	elif e.is_action_pressed("journal") and mode in ["hq", "run"]: menus.journal()
	elif e.is_action_pressed("jump") and mode == "cut": skip = true
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and mode in ["run", "tutorial"] and is_instance_valid(menus) and not menus.open() and player.active and not Game.demo: menus.pause()
# ---- arrival
func wait(s: float) -> bool:   # false if the player asked to move on, or the scene has changed
	var id := seq; var u := 0.
	while u < s:
		await get_tree().process_frame; u += get_process_delta_time()
		if skip or seq != id: return false
	return true
func hush_wait(maxs := 40.) -> bool:
	var id := seq; var u := 0.
	while (Sfx.talking() or u < .3) and u < maxs:
		await get_tree().process_frame; u += get_process_delta_time()
		if skip or seq != id: return false
	return true
func new_game() -> void:
	menus.close(); calm(); mode = "cut"; skip = false; await Fx.fade(1., .8); Sfx.music("prologue", 2.); Sfx.bed("amb_snow"); build(Places.prologue(), {"out": true}); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; hud.letter = 1.; hud.tip("Skip:  %s" % Game.key("jump"), 5.); var c := Camera3D.new(); c.fov = 55; world.add_child(c); c.position = Vector3(1., 1.5, 4.); c.make_current(); var l := SpotLight3D.new(); l.light_color = Color(1., .82, .58); l.light_energy = 6.; l.spot_range = 22; l.spot_angle = 32; l.shadow_enabled = true; l.position = Vector3(-.4, -.5, 0); c.add_child(l); c.look_at(Vector3(0, 6, -78)); Fx.fade(0., 3.); var id := seq
	var shots := [[Vector3(1., 1.5, 4.), Vector3(-.6, 1.7, -14.), Vector3(0, 4., -78), Vector3(0, 6., -78), 9.5, "pro_1"], [Vector3(-9., 1., -24.), Vector3(-6., 1.4, -30.), Vector3(4, 9., -78), Vector3(0, 8., -78), 11., "pro_2"], [Vector3(4.4, 1.6, -52.), Vector3(2., 1.7, -58.), Vector3(-6, 11, -78), Vector3(-10.9, 7.4, -78), 11., "pro_3"], [Vector3(0., 1.7, -62.), Vector3(0, 1.9, -69.), Vector3(0, 6, -78), Vector3(0, 4., -78), 7., "pro_4"], [Vector3(0, 2., -69.), Vector3(0, 2.3, -74.5), Vector3(0, 3., -78), Vector3(0, 2.2, -79), 8., "pro_5"]]
	for i in shots.size():
		var s: Array = shots[i]; Sfx.say(s[5], false, true); var u := 0.; var T: float = s[4]
		while (u < T or Sfx.talking()) and not skip and seq == id:
			await get_tree().process_frame; u += get_process_delta_time(); var k := smoothstep(0., 1., minf(1., u / T)); if not is_instance_valid(c): return
			c.position = s[0].lerp(s[1], k) + Vector3(0, absf(sin(u * 3.2)) * .035, 0); c.look_at((s[2] as Vector3).lerp(s[3], k)); c.rotation.z = sin(u * 1.6) * .006
			if i == 4 and u > 3. and kit.anchors.has("door"): var d: Door = kit.anchors.door; kit.anchors.erase("door"); d.interact(null)
		if seq != id: return
		if skip: break
		if i < 4: await Fx.fade(1., .35); Fx.fade(0., .5)
	Sfx.hush(); await Fx.fade(1., .8); if seq == id: tutorial()
func tutorial() -> void:
	seq += 1; var id := seq; mode = "tutorial"; skip = false; hud.letter = 0.; Sfx.music("explore_0", 3.); Sfx.bed("amb_hq"); build(Places.reception()); player.reset(); Game.run = {}; player.vm.visible = false; player.vm.process_mode = PROCESS_MODE_DISABLED; player.lamp_on = false; player.place(Vector3(0, .1, -1.6)); player.active = true; player.cam.make_current(); hud.show_hud = true; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Fx.fade(0., 1.6); Sfx.say("tut_move"); hud.objective("Reception", "Read the register on the desk"); hud.tip("%s %s %s %s to walk.  Mouse to look.  %s to use." % [Game.key("fwd"), Game.key("left"), Game.key("back"), Game.key("right"), Game.key("use")], 12.)
	Game.run = {"depth": 0, "aff": {}, "grain": 0, "haul": {}, "delirium": 0., "phials": 1, "kills": 0, "cheat": 9, "time": 0., "hit": false, "nades": 0, "soul": "", "beast": "", "seen": [], "reroll": 0}; Sfx.at("bell_desk", Vector3(3, 1, -9)); var st := {"n": 0}; Station.add(kit, kit.anchors.register, "Read the register", func(): st.n = 1, 1.2, true)
	while st.n < 1: if not await _still(id): return
	Sfx.ui("paper"); Sfx.say("tut_register"); Sfx.say("tut_tannoy"); await hush_wait(); if seq != id: return
	# the lamp
	var lp := Mats.prop("Lantern_01"); var b := Mats.bounds(lp); lp.scale = Vector3.ONE * .3 / b.size.y; lp.position = kit.anchors.lamp; kit.add_child(lp); var ll := OmniLight3D.new(); ll.light_color = Color(1., .7, .35); ll.light_energy = 2.; ll.omni_range = 4.; ll.position = kit.anchors.lamp + Vector3.UP * .3; kit.add_child(ll); Sfx.at("lamp", kit.anchors.lamp); hud.objective("Reception", "Take the lamp from the desk"); Station.add(kit, kit.anchors.lamp * Vector3(1, 0, 1), "Take the miner's lamp", func(): st.n = 2, 1.3, true)
	while st.n < 2: if not await _still(id): return
	lp.queue_free(); ll.queue_free(); player.lamp_on = true; Sfx.ui("lamp"); Sfx.say("tut_lamp"); Sfx.say("tut_lamp2"); hud.tip("%s lights and shutters the lamp." % Game.key("lamp"), 7.); await hush_wait(); if seq != id: return
	hud.objective("Reception", "Something is standing by the lift. Hold the lamp on it"); hud.tip("False things cast no shadow. Lamplight undoes them.", 10.); var ph := Enemy.make("orderly", Vector3(1., .1, -17.), {"phantom": true}); ph.set_physics_process(true); ph.d = ph.d.duplicate(); ph.d.run = 1.; ph.d.spd = .8; ph.died.connect(func(_e): st.n = 3); Sfx.at("sting_0", ph.global_position, -4.)
	while st.n < 3: if not await _still(id): return
	await wait(1.); if seq != id: return
	hud.objective("Reception", "There is a drawer open behind the desk"); var gm := Viewmodel.build_gun("pistol"); gm.position = kit.anchors.gun + Vector3.UP * .05; gm.rotation = Vector3(0, 1.2, PI * .5); kit.add_child(gm); Station.add(kit, kit.anchors.gun * Vector3(1, 0, 1), "Take your own pistol", func(): st.n = 4, 1.2, true); var gl := OmniLight3D.new(); gl.light_color = Color(1., .8, .5); gl.light_energy = 1.2; gl.omni_range = 2.; gl.position = kit.anchors.gun + Vector3.UP * .5; kit.add_child(gl)
	while st.n < 4: if not await _still(id): return
	gm.queue_free(); gl.queue_free(); player.vm.process_mode = PROCESS_MODE_INHERIT; player.vm.visible = true; player.vm.load_out(); player.vm.equip(0); player.vm.slots.assign(["pistol"]); Sfx.say("tut_gun"); await hush_wait(); if seq != id: return
	Sfx.say("tut_first"); Sfx.music("combat_0", 1.5); hud.objective("Reception", "He is not listening"); hud.tip("Left mouse fires.  Right mouse aims.  %s reloads.  Aim for the head." % Game.key("reload"), 10.); if not await _tfight(["unadmitted"], id): return
	Sfx.say("tut_after"); await hush_wait(); if seq != id: return
	Sfx.say("tut_dash"); hud.tip("%s dashes. Nothing can touch you while you dash. The slots under your health show how many are left." % Game.key("dash"), 11.); hud.objective("Reception", "More of them"); if not await _tfight(["unadmitted", "bedridden"], id): return
	Sfx.say("tut_rite"); player.vm.slots.assign(["pistol", "absolution"]); player.vm.ammo["absolution"] = 2; player.vm.equip(1); Game.toast.emit("Absolution", "Found under the counter. %s and %s change weapons." % [Game.key("w1"), Game.key("w2")], UI.BRASS); hud.tip("Hurt them enough and they kneel. Then press %s, close by, for Last Rites. It heals you and finds ammunition." % Game.key("use"), 13.); hud.objective("Reception", "Finish one properly"); if not await _tfight(["unadmitted", "unadmitted", "orderly"], id): return
	Sfx.music("explore_0"); Sfx.say("tut_lift"); hud.objective("Reception", "The lift has arrived"); Sfx.at("lift", Vector3(0, 1, -25)); kit.doors[0].unlock(); kit.doors[0].opened.connect(func(_d): st.n = 9); hud.tip("%s strikes with the bone saw. Strike as they swing, to stagger them." % Game.key("melee"), 10.)
	while st.n < 9: if not await _still(id): return
	mode = "cut"; skip = false; player.frozen = true; await Fx.fade(1., .8); Sfx.ui("lift"); Sfx.music("", 1.); await wait(3.4); Fx.shake(1.); Sfx.ui("explode", -4., .6); Sfx.ui("sting_1"); await wait(1.8); Sfx.ui("heart"); await wait(1.); Sfx.ui("heart"); await wait(1.6); if seq != id: return
	Game.save.tutorial = true; Game.store(); to_hq(true)
func _still(id: int) -> bool: await get_tree().process_frame; return seq == id
func _tfight(l: Array, id: int) -> bool:
	var n := {"left": l.size()}
	for i in l.size():
		var e := Enemy.make(l[i], Vector3(-2.5 + i * 2.5, .1, -19. + i), {}); e.maxhp *= .8; e.hp = e.maxhp; e.died.connect(func(_x): n.left -= 1)
		if l.size() == 3: e.d = e.d.duplicate(); e.d.stag *= .55
	while n.left > 0: if not await _still(id): return false
	return await wait(1.) or seq == id
# ---- home
func to_hq(first := false) -> void:
	if menus.open(): menus.on_close = Callable(); menus.close()
	Fx.fade_v = maxf(Fx.fade_v, .01); await Fx.fade(1., .6); calm(); var id := seq; mode = "hq"; Sfx.music("hq", 3.); Sfx.bed("amb_hq", -12.); build(Places.hq(self), {"amb": .2}); player.reset(); player.vm.visible = false; player.vm.process_mode = PROCESS_MODE_DISABLED; player.lamp_on = false; player.place(kit.anchors.bed, -PI * .5); player.cam.make_current(); hud.show_hud = false; hud.objective("The Infirmary", "The lift is at the far end"); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; _beast()
	player.active = true; player.frozen = true; Fx.lens_set("low", 1.); var tw := create_tween().set_parallel(); player.eye = .7; Fx.fade(0., 2.4); tw.tween_method(func(v): player.eye = v, .7, 1.62, 2.2); await get_tree().create_timer(1.9).timeout; if seq != id: return
	player.frozen = false; hud.show_hud = true
	if first or not Game.save.heard.has("hq_first"): Sfx.say("hq_wake", true); Sfx.say("hq_first", true); hud.tip("Speak with Knell, Perpetua and Mina. Spend what you bring back. The lift goes down.", 14.)
	elif Game.save.beaten and not Game.save.heard.has("p1_hq"): Sfx.say("p1_hq", true)
	elif randf() < .6: Sfx.say("hq_perp_%d" % randi_range(1, 4))
func _beast() -> void: if Game.save.beast != "" and kit.anchors.has("beast"): var b := Beast.make(Game.save.beast, kit.anchors.beast, true); b.name = "beast"
func built(b: String) -> void:   # rebuild the room around her, without moving her
	if b == "kennel" and Game.tier("kennel") == 1 and not ("pfennig" in Game.save.beasts): Game.save.beasts.append("pfennig"); Game.save.beast = "pfennig"; Game.store(); Sfx.say("hq_pfennig", true)
	elif not Game.save.heard.has("hq_build"): Sfx.say("hq_build", true)
	if mode != "hq": return
	Fx.fade_v = 1.; var p := player.global_position; var y := player.yaw; build(Places.hq(self), {"amb": .2}); player.global_position = p; player.reset_physics_interpolation(); player.yaw = y; player.refresh(); _beast(); Fx.fade(0., .8)
func open_station(b: String) -> void:
	var who: String = Data.BUILDINGS[b].who
	if who != "":
		var pre: String = {"knell": "hq_knell_", "perpetua": "hq_perp_", "mina": "hq_mina_"}[who]; var n := int(Game.save.heard.get("talk_" + who, 0)) % 4 + 1
		if not Sfx.talking(): Sfx.say(pre + str(n)); Game.save.heard["talk_" + who] = n
	menus.building(b)
func open_lift() -> void: menus.lift()
func open_journal() -> void: menus.journal()
func open_cases() -> void: menus.jtab = 3; menus.journal()
func gramophone() -> void: rec = (rec + 1) % 4; Sfx.ui("tick"); Sfx.music(["hq", "gramophone", "menu", "explore_0"][rec], 1.5)
# ---- down
## Behind the black screen: build every creature once and draw it with the main effects, so nothing compiles mid-fight.
var warm := false
func prewarm() -> void:
	if warm: return
	warm = true; var l := []; var f := -player.cam.global_basis.z; var o := player.cam.global_position + f * 5.; var i := 0
	for n in Data.ENEMIES: var c := Creature.new(); world.add_child(c); c.global_position = o + Vector3((i % 5) - 2., -1.4, -(i / 5) * 2.); c.setup(n); l.append(c); i += 1; await get_tree().process_frame
	Fx.blood(o, Vector3.UP, true); Fx.burst(o, Color.WHITE, .5); Fx.slam(o, 1., Color.WHITE); Fx.impact(o + Vector3.DOWN, Vector3.UP); Fx.arc(o, o + Vector3.UP); Fx.gibs(o, 4); Fx.smoke(o, Vector3.UP); Hazard.ring(o + Vector3.DOWN, 1., .1, 0.); var b := Orb.shoot("tear", o, Vector3.UP, 0.); var p := Orb.shoot("paper", o, Vector3.UP, 0.); l.append_array([b, p])
	for k in 4: await get_tree().process_frame
	for c in l: if is_instance_valid(c): c.queue_free()
func descend() -> void:
	calm(); mode = "cut"; player.frozen = true; await Fx.fade(1., .7); Sfx.ui("lift", -3.); await get_tree().create_timer(2.6).timeout; Sfx.ui("bell_desk"); mode = "run"; player.frozen = false; player.vm.visible = true; player.vm.process_mode = PROCESS_MODE_INHERIT; player.lamp_on = true; player.cam.make_current(); descent = Descent.new(); descent.main = self; add_child(descent); descent.start()
func _died() -> void:
	if mode == "tutorial": player.hp = player.max_hp; player.active = true; return
	hud.boss_name = ""; Fx.slowmo(.3, 1.4); Sfx.ui("tinnitus", -6.); Sfx.ui("bell", -2., .7); Sfx.music("", 1.5); create_tween().tween_property(player, "eye", .35, .8); await Fx.fade(1., 1.5); finish(false)
func abandon() -> void: player.active = false; await Fx.fade(1., .6); finish(false)
func finish(won: bool) -> void:
	if Game.run.is_empty(): return
	if is_instance_valid(descent): descent.set_process(false); descent.closing = true
	player.active = false; hud.show_hud = false; if won: await Fx.fade(1., 1.2)
	var got := Game.finish(won); Sfx.ui("stamp"); menus.results(won, got, to_hq)
## At delirium four the house may kill you once, to see what you do.
func false_death() -> void:
	player.frozen = true; hud.show_hud = false; Fx.fade(1., .5); Sfx.music("", .4); Sfx.ui("bell", 0., .6); await get_tree().create_timer(1.3).timeout; Sfx.say("false_death", false, true); hud.say_banner("CERTIFICATE OF DEATH", "Varga-Reisz, O.", 4.); await get_tree().create_timer(5.).timeout
	if mode != "run": return
	for e in get_tree().get_nodes_in_group("enemies"): if e.global_position.distance_to(player.global_position) < 5.: e.knock = (e.global_position - player.global_position).normalized() * 9.
	player.frozen = false; player.active = true; player.iframe = 2.5; player.heal(20.); hud.show_hud = true; Fx.fade(0., .3); Sfx.ui("sting_2"); Sfx.music("combat_1", 1.); Game.delirious(-1.5)
func lie_seen() -> void: if randf() < .5: hud.tip("It was not there.", 2.5)
func damage_number(p: Vector3, n: float, crit: bool) -> void: hud.number(p, n, crit)
