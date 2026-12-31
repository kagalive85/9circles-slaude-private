class_name Boss extends Enemy
## The Long Visitor (hunt) and The Registrar (three phases).
signal phase(n: int)
var ph := 1; var mv := ""; var seq := 0.; var sub := 0; var home := Vector3.ZERO; var sac_hp := 1.; var enraged := false; var lastm := ""; var awake := false; var dash_to := Vector3.ZERO; var inv := false; var center := Vector3.ZERO
func _ready() -> void:
	super(); home = global_position; sac_hp = maxhp * .22; st = "sleep"; creature.play("idle"); rotation.y = PI; collision_mask = 1
func wake() -> void: awake = true; st = "chase"; cd = 1.2
func shield(n: float, _i: Dictionary) -> float: return 0. if inv or not awake else n
func _sacs(n: float) -> void:
	sac_hp -= n
	if sac_hp <= 0. and not creature.severed.has("sacs"): creature.sever("sacs"); Sfx.at("visitor_scream", global_position, 4.); hp -= maxhp * .10; stag = d.stag; Game.haul("sac", 1); Game.toast.emit("The sacs are torn", "It drops the hands it was given.", Color(.9, .3, .2))
func token() -> bool: return true
func think(dt: float) -> void:
	if st == "sleep": halt(dt); return
	if st == "move": seq += dt; call("_" + mv, dt); return
	super(dt)
func start(m: String) -> void: mv = m; lastm = m; st = "move"; seq = 0.; sub = 0; struck = false; anim = ""
func done(c := 1.) -> void: st = "recover"; t = .55 * c; cd = d.cd * c * (.6 if enraged or ph >= 3 else 1.) * [1.4, 1., .75][Game.opt.difficulty]; anim = ""
func pick(o: Array) -> String: o = o.filter(func(x): return x != lastm); return o.pick_random()
func _chase(dt: float, p: Vector3, q: float) -> void:
	if id == "visitor":
		if not enraged and hp < maxhp * .45: enraged = true; start("scream"); return
		var run := q > 9. or enraged; move(p, speed(run), dt); pan("run" if run else "walk", .8)
		if cd <= 0.:
			if q < d.reach: start(pick(["sweep", "slam", "flurry"] if enraged else ["sweep", "slam"]))
			elif q < 17. and sees(Game.player.cam.global_position): start(pick(["pounce", "reach", "pounce", "scream"]))
	else:
		var want := 3 if hp < maxhp * .34 else 2 if hp < maxhp * .68 else 1
		if want > ph: ph = want; phase.emit(ph); start("turn"); return
		if ph < 3:
			halt(dt); face(p, dt, 3.); pan("idle")
			if cd <= 0.: start(pick(["papers", "stamps", "ink", "stamps"] if ph == 1 else ["papers", "stamps", "ink", "queue", "spiral"]))
		else:
			move(p, speed(q > 7.), dt); pan("run" if q > 7. else "walk", .8)
			if cd <= 0.:
				if q < d.reach: start(pick(["sweep", "slam", "flurry"]))
				else: start(pick(["pounce", "spiral", "papers", "stamps"]))
# ---- shared blows
func blow(r: float, arc_: float, dm: float) -> void:
	var v := Game.player.global_position - global_position; v.y = 0.
	if v.length() < r and v.normalized().dot(-global_basis.z) > arc_: Game.player.hurt(dm, global_position, id)
func swing(a: String, w: float) -> void: anim = a; var L := creature.ap.get_animation(a).length if creature.ap.has_animation(a) else 1.; creature.play(a, L * .36 / w, 0.); snd("attack", 2.); Fx.flash(creature.joint("head"), Color(1., .16, .05), 4., 6., w)
func snap(a: String) -> void: if creature.ap.has_animation(a): creature.ap.play(a, -1, 1.35)
func _sweep(dt: float) -> void:
	halt(dt)
	if sub == 0: sub = 1; swing("attack", .72)
	if seq < .72: face(Game.player.global_position, dt, 4.)
	elif sub == 1: sub = 2; snap("attack"); Sfx.at("whoosh", global_position, 4., .7); velocity = -global_basis.z * 5.
	elif sub == 2 and seq > .86: sub = 3; blow(d.reach, .1, d.dmg)
	elif seq > 1.45: done()
func _slam(dt: float) -> void:
	halt(dt)
	if sub == 0: sub = 1; swing("attack2", .9); var c := global_position - global_basis.z * 3.; Hazard.ring(c, 3.4, .95, d.dmg * 1.2)
	elif sub == 1 and seq > .9: sub = 2; snap("attack2"); Fx.shake(.5); if ph >= 3 or enraged: Hazard.wave(global_position - global_basis.z * 2., 16., d.dmg * .7)
	elif seq > 1.8: done(1.2)
func _flurry(dt: float) -> void:
	halt(dt); face(Game.player.global_position, dt, 3.); var k := int(seq / .55)
	if k < 4 and k >= sub: sub = k + 1; creature.play(["attack", "attack2", "attack3", "attack"][k], 2., .0); anim = ""; Sfx.at("whoosh", global_position, 3., .8); velocity = -global_basis.z * 7.5
	elif fmod(seq, .55) > .36 and int(seq / .55) < 4 and lamp_t != k + 1.: lamp_t = k + 1.; blow(d.reach * .85, .2, d.dmg * .6)
	if seq > 2.6: lamp_t = 0.; done(1.4)
func _pounce(dt: float) -> void:
	if sub == 0: sub = 1; swing("jump" if creature.ap.has_animation("jump") else "attack2", .85); dash_to = Game.player.global_position + Game.player.velocity * .35; Hazard.ring(dash_to, 3., 1.25, d.dmg * 1.2)
	if seq < .85: halt(dt); face(dash_to, dt, 9.)
	elif seq < 1.25:
		if sub == 1: sub = 2; Sfx.at("visitor_scream" if id == "visitor" else "registrar_scream", global_position, 2., 1.2); velocity.y = 6.
		var v := dash_to - global_position; v.y = 0.; var k := v / maxf(.05, 1.27 - seq); velocity.x = clampf(k.x, -30, 30); velocity.z = clampf(k.z, -30, 30)
	elif sub == 2: sub = 3; velocity = Vector3.ZERO; creature.play("land", 1.2); Fx.shake(.5)
	elif seq > 2.1: done()
func _reach(dt: float) -> void:   # hands come up through the snow, three times, where you are going
	halt(dt); face(Game.player.global_position, dt, 3.)
	if sub == 0: creature.play("cast", 1.); anim = ""
	if sub < 4 and seq > sub * .5: sub += 1; Hazard.ring(Game.player.global_position + Game.player.velocity * .45, 2.1, .85, d.dmg * .8)
	if seq > 2.6: done()
func _scream(dt: float) -> void:
	halt(dt)
	if sub == 0: sub = 1; creature.play("scream", 1.); Sfx.at("visitor_scream", global_position, 6., 1., 80.); Fx.shake(.6); Game.delirious(.5)
	if sub == 1 and seq > .9: sub = 2; Hazard.wave(global_position, 22., d.dmg * .6, 12.); for i in 2 + int(enraged): _call(["bedridden", "unadmitted"].pick_random(), global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
	if seq > 2.2: done()
func _call(n: String, p: Vector3) -> void:
	if get_tree().get_nodes_in_group("enemies").size() < 9: var m := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, p); Enemy.make(n, m + Vector3.UP * .1)
# ---- the Registrar
func _papers(dt: float) -> void:
	halt(dt); face(Game.player.global_position, dt, 5.)
	if sub == 0: creature.play("cast", 1.2); if randf() < .4: Sfx.say("boss_t1")
	var n := 4 + ph * 2
	if sub < n and seq > .5 + sub * .16:
		sub += 1; var o := creature.joint("hand_r" if sub % 2 else "hand_l"); var tg := Game.player.global_position + Vector3.UP + Game.player.velocity * .3; var v := (tg - o).normalized()
		for k: float in ([-.16, 0., .16] if ph > 1 else [-.07, .07]): Orb.shoot("paper", o, v.rotated(Vector3.UP, k + randf_range(-.03, .03)) * 15., d.dmg * .4)
		Sfx.at("paper", o, 2.)
	if seq > 1.1 + n * .16: done()
func _stamps(dt: float) -> void:
	halt(dt); face(Game.player.global_position, dt, 3.)
	if sub == 0: creature.play("attack2", .8); if randf() < .4: Sfx.say(["boss_t2", "boss_t3"].pick_random())
	var n := 4 + ph * 2
	if sub < n and seq > .3 + sub * .32: sub += 1; var a := randf() * TAU; var off := Vector3(cos(a), 0, sin(a)) * (0. if sub % 2 else randf_range(2., 5.)); Hazard.ring(Game.player.global_position + Game.player.velocity * .3 + off, 2.6, .95, d.dmg * .85, Color(1., .12, .05), "stamp")
	if seq > .9 + n * .32: done()
func _ink(dt: float) -> void:
	halt(dt); face(Game.player.global_position, dt, 6.)
	if sub == 0: creature.play("cast", .9)
	if sub < 3 and seq > .7 + sub * .45:
		sub += 1; var o := creature.joint("head"); for i in 3 + ph: Orb.shoot("ink", o + Vector3(randf_range(-1, 1), .4, 0), ((Game.player.global_position - o).normalized() + Vector3(randf_range(-.35, .35), .25, randf_range(-.35, .35))).normalized() * 9., d.dmg * .5, {"home": .9})
		Sfx.at("spit", o, 3., .7)
	if seq > 2.7: done()
func _spiral(dt: float) -> void:
	halt(dt)
	if sub == 0: creature.play("summon", 1.); Sfx.at("registrar_scream", global_position, 3., 1., 80.)
	if sub < 34 and seq > .7 + sub * .075:
		sub += 1; for k in 3: var a := sub * .23 + k * TAU / 3.; Orb.shoot("paper", global_position + Vector3.UP * 1.25 + Vector3(cos(a), 0, sin(a)) * 1.2, Vector3(cos(a), 0, sin(a)) * 8.5, d.dmg * .4, {"src": "s"})
		if sub % 4 == 0: Sfx.at("paper_1", global_position, 0.)
	if seq > 3.9: done(1.3)
func _queue(dt: float) -> void:
	halt(dt)
	if sub == 0: sub = 1; creature.play("summon", 1.); Sfx.ui("bell_desk"); Sfx.say("limbo_tan2")
	if sub == 1 and seq > .9: sub = 2; for i in 3 + (1 if Game.opt.difficulty > 1 else 0): _call(["unadmitted", "unadmitted", "usher", "bedridden"].pick_random(), center + Vector3(randf_range(-9, 9), 0, randf_range(-6, 8)))
	if seq > 1.9: done()
func _turn(dt: float) -> void:
	halt(dt); inv = true
	if sub == 0: sub = 1; creature.play("scream", .9); Sfx.at("registrar_scream", global_position, 6., .8, 90.); Fx.shake(.8); Sfx.say("boss_p%d" % ph, false, true); Hazard.wave(global_position, 26., d.dmg * .6, 11.); Game.delirious(.5)
	if ph == 3 and seq > 1.6 and sub == 1: sub = 2; dash_to = center; creature.play("jump", 1.); Hazard.ring(center, 4.5, .9, d.dmg * 1.3)
	if sub == 2:
		if seq < 2.45: var v := dash_to - global_position; v.y = 0.; var k := v / maxf(.05, 2.5 - seq); velocity.x = k.x; velocity.z = k.z; if seq < 1.7: velocity.y = 9.
		else: sub = 3; velocity = Vector3.ZERO; creature.play("land"); Fx.shake(.8)
	if seq > 3.: inv = false; done(.6)
func die(i: Dictionary, n: float) -> void:
	inv = true; Fx.slowmo(.25, 1.1); Fx.shake(.8); Sfx.at("%s_scream" % id, global_position, 6., .7, 90.)
	for e in get_tree().get_nodes_in_group("enemies"): if e != self and not e.big: e.hurt(9999., {"type": "Chrism", "pos": e.global_position + Vector3.UP, "dir": Vector3.UP, "stagger": 0.})
	for o in Fx.world.get_children(): if o is Orb or o is Hazard: o.queue_free()
	Game.stat(id); super(i, n)
