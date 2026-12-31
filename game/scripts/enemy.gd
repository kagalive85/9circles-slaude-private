class_name Enemy extends CharacterBody3D
## One of the damned. State machine: rise, chase, windup, strike, recover, flinch, kneel, dead.
signal died(e: Enemy)
var id := ""; var d := {}; var hp := 1.; var maxhp := 1.; var big := false; var phantom := false; var creature: Creature; var agent: NavigationAgent3D
var st := "rise"; var t := 0.; var cd := 0.; var stag := 0.; var burn_t := 0.; var burn_k := 0.; var slow := 0.; var lamp_t := 0.; var limb := {}; var move_i := 0; var atk := "attack"; var struck := false; var repath := 0.; var strafe := 1.; var cry := 0.; var flash := 0.; var lead := Vector3.ZERO; var anim := ""; var last_pos := Vector3.ZERO; var stuck := 0.; var elite := false; var pinned := 0.; var knock := Vector3.ZERO; var walk_only := false; var fire_fx: GPUParticles3D; var reach_mul := 1.; var shape: CollisionShape3D
static func make(n: String, p: Vector3, o := {}) -> Enemy:
	var e: Enemy = Boss.new() if n in ["visitor", "registrar"] else Enemy.new(); e.id = n; e.phantom = o.get("phantom", false); e.elite = o.get("elite", false); e.position = p; Fx.world.add_child(e); return e
func _ready() -> void:
	d = Data.ENEMIES[id]; big = id in ["visitor", "registrar"]; var depth: int = Game.run.get("depth", 0)
	maxhp = d.hp * Game.DIFF[Game.opt.difficulty].hp * (1. + (depth * .07 if not big else 0.)) * (2.1 if elite else 1.); if phantom: maxhp = 40.
	hp = maxhp; collision_layer = 4; collision_mask = 1; add_to_group("enemies"); creature = Creature.new(); add_child(creature); creature.setup(id, {"eye": Color(1., .25, .05)})
	shape = CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = creature.radius; s.height = maxf(creature.height * .95, creature.radius * 2.); shape.shape = s; shape.position.y = s.height * .5 + .02; add_child(shape); floor_snap_length = .4
	agent = NavigationAgent3D.new(); agent.path_desired_distance = .7; agent.target_desired_distance = .6; agent.path_max_distance = 2.; add_child(agent)
	rotation.y = randf() * TAU; strafe = [-1., 1.].pick_random(); cd = randf_range(.4, 1.6); cry = randf_range(1, 6)
	if elite: creature.scale = Vector3.ONE * 1.16; reach_mul = 1.15; creature.par("tint", Color(.72, .36, .30))
	if phantom:
		creature.par("ghost", 1.)
		for m in Mats.meshes(creature): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not big: begin_rise()
func begin_rise() -> void:
	st = "rise"; t = creature.play("rise", 1.5) if creature.ap.has_animation("rise") else .7
	t = minf(t, 1.8); face(Game.player.global_position, 99.); creature.par("dissolve", .9); var tw := create_tween(); tw.tween_method(func(v): creature.par("dissolve", v), .9, 0., .7); Fx.smoke(global_position + Vector3.UP * .2, Vector3.UP, .9, 6); snd("idle")
func snd(k: String, db := 0.) -> void: Sfx.at("%s_%s_%d" % [id, k, randi() % 2], global_position + Vector3.UP * creature.height * .7, db, .86 if elite else 1.)
func kneeling() -> bool: return st == "kneel"
func dead() -> bool: return st == "dead"
func pan(a: String, sp := 1.) -> void:
	if anim != a or creature.ap.current_animation != a: anim = a; creature.play(a, sp)
	else: creature.ap.speed_scale = 1.
func face(p: Vector3, dt: float, rate := 8.) -> void:
	var v := p - global_position; rotation.y = lerp_angle(rotation.y, atan2(-v.x, -v.z), minf(1., dt * rate))
func dist() -> float: var v := Game.player.global_position - global_position; return Vector2(v.x, v.z).length()
func sees(o: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, global_position + Vector3.UP * creature.height * .7, 1)).is_empty()
func speed(run := true) -> float:
	var s: float = d.run if run else d.spd
	return s * (1.2 if "haste" in Game.save.penance else 1.) * (.45 if slow > 0. else 1.) * (.45 if limb.get("legs", 0) else 1.) * (1.12 if elite else 1.)
func move(target: Vector3, sp: float, dt: float, look := true) -> void:
	repath -= dt
	if repath <= 0.: repath = randf_range(.18, .32); agent.target_position = target
	var nx := agent.get_next_path_position() if not agent.is_navigation_finished() else target; var v := nx - global_position; v.y = 0.
	if v.length() < .1: v = target - global_position; v.y = 0.
	var dir := v.normalized(); var sep := Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self:
			var q: Vector3 = global_position - e.global_position; q.y = 0.; var l := q.length(); var need: float = creature.radius + e.creature.radius + .45
			if l < need and l > .01: sep += q / l * (1. - l / need)
	var w := (dir + sep * 1.4).limit_length(1.) * sp; velocity.x = move_toward(velocity.x, w.x, dt * 24.); velocity.z = move_toward(velocity.z, w.z, dt * 24.)
	if look: face(global_position + dir, dt, 7.)
func halt(dt: float) -> void: velocity.x = move_toward(velocity.x, 0., dt * 26.); velocity.z = move_toward(velocity.z, 0., dt * 26.)
func attackers(ranged: bool) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and e.st in ["windup", "strike"] and (e.d.reach > 8.) == ranged: n += 1
	return n
func token() -> bool: return attackers(d.reach > 8.) < [1, 2, 3][Game.opt.difficulty] + (1 if Game.run.get("depth", 0) > 4 else 0)
func _physics_process(dt: float) -> void:
	if st == "dead": return
	t -= dt; cd -= dt; slow -= dt; pinned -= dt; flash = move_toward(flash, 0., dt * 7.); creature.par("hit_flash", flash)
	if st != "kneel": stag = maxf(0., stag - dt * d.stag * .05)
	if burn_t > 0.:
		burn_t -= dt; burn_k -= dt; creature.par("burn", clampf(burn_t, 0., 1.))
		if burn_k <= 0.: burn_k = .5; hurt(6. * (2. if Game.aff("pyrexia") else 1.) * (1. + maxhp * .001), {"type": "Phosphorus", "pos": global_position + Vector3.UP, "dir": Vector3.UP, "dot": true})
		if st == "dead": return
		if burn_t <= 0. and is_instance_valid(fire_fx): fire_fx.queue_free()
	if phantom: _phantom(dt)
	if not is_inside_tree() or st == "dead": return
	cry -= dt
	if cry <= 0. and st == "chase": cry = randf_range(4, 9); snd("idle", -4.)
	if not Game.player.active: halt(dt); pan("idle")
	elif pinned > 0. and not big: halt(dt); pan("stagger")
	else: think(dt)
	if knock.length() > .05: velocity += knock; knock = Vector3.ZERO
	if not is_on_floor(): velocity.y -= 22. * dt
	var pd := global_position - Game.player.global_position; pd.y = 0.
	if pd.length() < creature.radius + .42 and pd.length() > .01: velocity += pd.normalized() * 60. * dt
	move_and_slide()
	if global_position.y < -6.: global_position = last_pos + Vector3.UP
	elif is_on_floor(): last_pos = global_position
func think(dt: float) -> void:
	var p := Game.player.global_position; var q := dist()
	match st:
		"rise": halt(dt); if t <= 0.: st = "chase"
		"chase": _chase(dt, p, q)
		"windup":
			halt(dt); face(p, dt, 5. if t > .15 else 1.)
			if t <= 0.: strike()
		"strike": _strike(dt, p, q)
		"recover": halt(dt); face(p, dt, 2.); if t <= 0.: st = "chase"; anim = ""
		"flinch": halt(dt); if t <= 0.: st = "chase"; anim = ""
		"kneel": halt(dt); pan("stagger"); if t <= 0.: st = "chase"; stag = 0.; anim = ""; creature.par("weak", 0.)
func _chase(dt: float, p: Vector3, q: float) -> void:
	var ai: String = d.ai; var sight := q < 26. and sees(Game.player.cam.global_position)
	if (global_position - lead).length() < .4 * dt: stuck += dt
	else: stuck = 0.
	lead = global_position
	match ai:
		"ranged", "caster":
			var want := 11. if ai == "ranged" else 13.
			if not sight or q > 19.: move(p, speed(), dt); pan("run" if speed() > 2.8 else "walk")
			elif q < 5.: var away := global_position + (global_position - p).normalized() * 4.; move(away, speed(), dt, false); face(p, dt); pan("walk", 1.4)
			else:
				var side := (p - global_position).normalized().cross(Vector3.UP) * strafe; move(global_position + side * 2.5 + (p - global_position).normalized() * (q - want) * .4, speed(false), dt, false); face(p, dt); pan("walk")
				if stuck > .5: strafe *= -1.; stuck = 0.
			if sight and cd <= 0. and token(): wind("cast" if ai == "caster" else "attack", d.windup)
		"hound":
			if cd > 0. and q < 9.: var a := (global_position - p).normalized().rotated(Vector3.UP, strafe * .7) * 6.; move(p + a, speed() * .7, dt); pan("run")
			else:
				move(p, speed(), dt); pan("run")
				if q < 4.6 and sight and token(): wind("leap", d.windup)
		"crawler":
			var zig := (p - global_position).normalized().cross(Vector3.UP) * sin(Time.get_ticks_msec() * .004 + get_instance_id() % 7) * minf(q * .4, 2.4); move(p + zig, speed(q > 6.), dt); pan("crawl", 1.5)
			if q < 4.2 and cd <= 0. and sight and token(): wind("leap", d.windup)
		"burster":
			move(p, speed(q > 5.), dt); pan("walk", 1.2)
			if q < d.reach and cd <= 0. and token(): wind("attack2", d.windup)
		_:
			var circle := cd > .3 and q < 4.5 or (q < 3.6 and not token())
			if circle: var s := (p - global_position).normalized().cross(Vector3.UP) * strafe; move(global_position + s * 2. + (p - global_position).normalized() * (q - 3.) * .6, speed(false), dt, false); face(p, dt); pan("walk")
			else: var run := q > 4. and not walk_only; move(p, speed(run), dt); pan("run" if run else "walk")
			if q < d.reach * 1.25 * reach_mul and cd <= 0. and token(): wind(["attack", "attack2", "attack3"].pick_random() if ai == "melee" else ["attack", "attack2"].pick_random(), d.windup)
## Anticipation: the strike clip plays slowly up to its blow, then snaps through it.
func wind(a: String, w: float) -> void:
	if not creature.ap.has_animation(a): a = "attack"
	atk = a; st = "windup"; w = w / (1.15 if "haste" in Game.save.penance else 1.); t = w; struck = false; anim = a; var L := creature.ap.get_animation(a).length; creature.play(a, L * .33 / w, 0.); snd("attack", -1.)
	if not phantom: Fx.flash(creature.joint("head"), Color(1., .16, .05), 1.6, 2.6, w)
func strike() -> void:
	st = "strike"; var L := creature.ap.get_animation(atk).length; creature.ap.play(atk, -1, clampf(L * .66 / .62, .9, 3.)); t = .62; var p := Game.player.global_position; var f := (p - global_position); f.y = 0.; var q := f.length(); f = f.normalized()
	match d.ai:
		"melee": velocity = f * minf(6.5, q * 3.4)
		"brute": velocity = f * minf(8., q * 3.); Sfx.at("whoosh", global_position)
		"burster": velocity = f * 2.
		"hound", "crawler": velocity = f * clampf(q * 2.4, 6., 11.) + Vector3.UP * 3.6; Sfx.at("whoosh", global_position)
		"ranged": _throw()
		"caster": _cast()
func _throw() -> void:
	var o := creature.joint("hand_r"); var pl := Game.player; var sp := 17.; var tg := pl.global_position + Vector3.UP * 1.2; tg += Vector3(pl.velocity.x, 0, pl.velocity.z) * o.distance_to(tg) / sp * .7; var v := (tg - o).normalized(); Sfx.at("spit", o)
	for i in 3 if elite or Game.run.get("depth", 0) > 3 else 1: Orb.shoot("bone", o, v.rotated(Vector3.UP, (i - (1 if elite or Game.run.get("depth", 0) > 3 else 0)) * .13) * sp, d.dmg, {"fake": phantom, "src": id})
	struck = true
func _cast() -> void:
	Sfx.at("cast", global_position); struck = true; move_i += 1; var n := 5 if elite else 3
	if move_i % 3 == 0:
		Hazard.ring(Game.player.global_position, 2.2, 1.15, d.dmg * 1.4, Color(.3, .7, 1.), "water")
	else:
		for i in n: var a := (i - (n - 1) * .5) * .55; Orb.shoot("tear", creature.joint("head") + Vector3(sin(a + rotation.y) * -.9, .5, cos(a) * .2), (-global_basis.z).rotated(Vector3.UP, a) * 6.2 + Vector3.UP * 1.2, d.dmg, {"home": 1.35, "fake": phantom, "delay": i * .14, "src": id})
func _strike(dt: float, p: Vector3, q: float) -> void:
	var gone := .62 - t; halt(dt * .35)
	if d.ai in ["melee", "brute", "hound", "crawler", "burster"] and not struck and gone > .10 and gone < .42:
		var f := (p - global_position).normalized(); var ok: bool = q < (d.reach if not d.ai in ["hound", "crawler"] else 1.4) * reach_mul and f.dot(-global_basis.z) > .45 and absf(p.y - global_position.y) < 1.7
		if ok: struck = true; land()
	if t <= 0.: finish_strike()
func land() -> void:
	if phantom:
		Game.delirious(.18); Sfx.ui("whoosh", -6.); reveal(false)
		if Game.aff("hysteria"): _hysteria()
		return
	var arms: float = 1. - .3 * limb.get("arms", 0); Game.player.hurt(d.dmg * arms * (1.4 if elite else 1.), global_position, id); if d.ai == "brute": Fx.shake(.4); Sfx.at("slam", global_position)
	if d.ai == "burster": Hazard.pool(Game.player.global_position, 1.8, 4., 8.)
func finish_strike() -> void: st = "recover"; t = randf_range(.45, .8) if d.ai != "hound" else .2; cd = d.cd * randf_range(.8, 1.3) * [1.4, 1., .75][Game.opt.difficulty]; anim = ""; strafe *= [-1., 1.].pick_random(); pan("idle")
func _phantom(dt: float) -> void:
	var rv := 1. + Game.worn("reveal")
	if Game.player.in_lamp(global_position + Vector3.UP, rv): lamp_t += dt * rv; creature.par("ghost", 1. + sin(lamp_t * 60.) * .5)
	else: lamp_t = maxf(0., lamp_t - dt * .5)
	if lamp_t > .9: reveal(true)
func reveal(by_lamp: bool) -> void:
	if st == "dead": return
	st = "dead"; remove_from_group("enemies"); died.emit(self); Sfx.at("zap" if by_lamp else "whoosh", global_position, -6., .6); var tw := create_tween(); tw.tween_method(func(v): creature.par("dissolve", v), 0., 1., .5); tw.tween_callback(queue_free)
	if by_lamp: Game.stat("reveal"); Game.delirious(-.12); Game.main.lie_seen(); if Game.aff("candour"): Pickup.drop("grain", global_position, 8 * Game.aff("candour"))
func _hysteria() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.phantom and e.global_position.distance_to(global_position) < 5.: e.hurt(60., {"type": "Chrism", "pos": e.global_position + Vector3.UP, "dir": Vector3.UP, "stagger": 1.5})
func ignite(time := 4.) -> void:
	if phantom or st == "dead": return
	if burn_t <= 0.: fire_fx = Fx.fire(creature, Vector3.UP * creature.height * .5, 1.1 * creature.height / 1.8); Sfx.at("ignite", global_position, -6.)
	burn_t = maxf(burn_t, time)
## i: type, pos, dir, region, bone, stagger, crit, gun, melee, blast, dot, soft, beast
func hurt(n: float, i := {}) -> void:
	if st == "dead": return
	var dot: bool = i.get("dot", false); var type: String = i.get("type", "Lead"); var reg: String = i.get("region", "torso"); var pl := Game.player
	if phantom: lamp_t += .45; Fx.smoke(i.pos, -i.dir, .25, 3); if lamp_t > .9: reveal(true)
	if phantom: return
	if Game.aff("execut") and hp < maxhp * .34: n *= 1. + .35 * Game.aff("execut")
	if burn_t > 0. and not dot: n *= 1. + .35 * Game.aff("matchgirl")
	if pl.hp < pl.max_hp * .5: n *= 1. + .3 * Game.aff("stigma")
	if pl.in_lamp(global_position + Vector3.UP): n *= 1. + .15 * Game.aff("lantern") + Game.worn("lampdmg")
	if type == "Chrism" and big: n *= 1.2
	if st == "kneel" and not dot: n *= 1.5
	n = shield(n, i); hp -= n; Game.run["dealt"] = Game.run.get("dealt", 0.) + n
	if not dot:
		if type == "Galvanic": slow = .5
		if type == "Phosphorus" or randf() < .15 * Game.aff("fever") * (.3 if i.get("soft") else 1.): ignite()
		flash = maxf(flash, .55 if not i.get("soft") else .2); Game.main.damage_number(i.pos, n, i.get("crit", false))
		if i.has("bone") and not i.get("soft", false): creature.wound(i.pos, i.bone, clampf(.028 + n * .0005, .03, .10) * (1.6 if big else 1.)); Fx.blood(i.pos, -i.dir, n > 80.); Sfx.at("flesh_%d" % (randi() % 4), i.pos, -3.)
		if reg != "torso" and reg != "head" and reg != "sacs": _limb(reg, n)
		elif reg == "sacs": _sacs(n)
		var s: float = n * i.get("stagger", 1.) * (1.5 if type == "Salt" else 1.) * (1. + .3 * Game.aff("brine")) * (1. + Game.worn("stagger"))
		if i.get("melee") and st == "windup": s += d.stag * (.8 if not big else .12); Sfx.at("parrying", i.pos, 3.); Fx.slowmo(.18, .14); Fx.burst(i.pos, Color(1., .8, .5), .35); st = "flinch"; t = .7; creature.play("hit", 1.)
		if st != "kneel": stag += s
		if hp > 0. and stag >= d.stag and st != "kneel": kneel()
		elif hp > 0. and not big and st != "kneel" and (n > maxhp * .16 or randf() < .22) and not (d.ai == "brute" and n < 70.) and st != "rise" and not i.get("soft"): st = "flinch"; t = .34; anim = ""; creature.play("hit" if randf() < .5 else "hit2", 1.6); snd("hurt", -3.); knock = i.dir * minf(n * .03, 3.5) * Vector3(1, 0, 1)
	if hp <= 0.: die(i, n)
func shield(n: float, _i: Dictionary) -> float: return n
func _sacs(_n: float) -> void: pass
func _limb(reg: String, n: float) -> void:
	limb[reg] = limb.get(reg, 0.) + n
	if limb[reg] > maxhp * (.34 if not big else .11) and not creature.severed.has(reg) and not (big and reg.begins_with("leg")):
		creature.sever(reg); stag += d.stag * .35
		if reg.begins_with("arm"): limb["arms"] = limb.get("arms", 0) + 1
		else: limb["legs"] = limb.get("legs", 0) + 1; walk_only = true
func kneel() -> void:
	st = "kneel"; t = 4.2 if not big else 5.; stag = 0.; anim = ""; snd("hurt"); Sfx.at("gong" if big else "bell_desk", global_position, -4.); pan("stagger"); creature.par("weak", .6); if Game.aff("crust"): Game.player.armour += 6. * Game.aff("crust")
func rite() -> void:
	var p := creature.joint("neck_01")
	if big: Fx.blood(p, Vector3.UP, true); st = "recover"; t = 1.2; creature.play("hit"); creature.par("weak", 0.); hurt(maxhp * .10, {"type": "Chrism", "pos": p, "dir": -global_basis.z, "stagger": 0.}); Sfx.at("gib_0", p, 4.); return
	if Game.aff("pillar"):
		Fx.burst(global_position + Vector3.UP, Color(.95, .92, .8), 1.); Sfx.at("break_glass", p)
		for e in get_tree().get_nodes_in_group("enemies"): if e != self and e.global_position.distance_to(global_position) < 4.5: e.hurt(70. * Game.aff("pillar"), {"type": "Salt", "pos": e.global_position + Vector3.UP, "dir": (e.global_position - global_position).normalized(), "stagger": 2.})
	creature.sever("head"); die({"type": "Chrism", "pos": p, "dir": -global_basis.z, "region": "head", "rite": true}, 60.)
func die(i: Dictionary, n: float) -> void:
	st = "dead"; remove_from_group("enemies"); shape.set_deferred("disabled", true); died.emit(self); Game.run.kills += 1; Game.stat("kills"); snd("death"); var p: Vector3 = i.get("pos", global_position + Vector3.UP); creature.par("weak", 0.); creature.par("hit_flash", 0.)
	if i.get("gun", "") == "rifle": Game.stat("rifle")
	if i.get("beast"): Game.stat("beast")
	if burn_t > 0. and Game.aff("pyrexia"):
		for e in get_tree().get_nodes_in_group("enemies"): if e.global_position.distance_to(global_position) < 4.: e.ignite()
	drops(i)
	if d.ai == "burster": burst()
	if i.get("blast") and n > maxhp * .4 or d.ai == "burster": Fx.gibs(global_position + Vector3.UP * .9, 26, 8.); Sfx.at("gib_1", p, 4.); queue_free(); return
	if i.get("region") == "head" and i.get("crit") and randf() < .7: creature.sever("head")
	creature.play("death" if randf() < .5 or not creature.ap.has_animation("death2") else "death2", 1.35); var dv: Vector3 = i.get("dir", Vector3.ZERO); var to := global_position + Vector3(dv.x, 0, dv.z) * clampf(n * .008, 0., 1.1)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .3, to + Vector3.UP * .3, 1)); var tw := create_tween()
	if h.is_empty(): tw.tween_property(self, "global_position", Vector3(to.x, 0., to.z) if global_position.y < .6 else to, .4).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.6); tw.tween_callback(func(): Fx.decal(Fx.world, global_position + Vector3.UP * .05, Vector3.UP, "blood_%d" % (randi() % 4), 2.2)); tw.tween_method(func(v): creature.par("dissolve", v), 0., 1., 2.4); tw.tween_callback(queue_free)
func burst() -> void:
	Hazard.ring(global_position, 3.4, .55, 26., Color(.6, .95, .7), "water"); var gp := global_position; get_tree().create_timer(.55).timeout.connect(func(): if is_instance_valid(Fx.world) and Fx.world.is_inside_tree(): Hazard.pool(gp, 3., 5., 9.))
func drops(i: Dictionary) -> void:
	var p := global_position; var g := int(d.grain * (2.5 if elite else 1.) * Game.DIFF[Game.opt.difficulty].loot)
	for k in clampi(int(g / 4.), 1, 14): Pickup.drop("grain", p, maxi(1, int(ceil(g / clampf(g / 4., 1., 14.)))))
	if randf() < (.38 if not i.get("rite") else .75): Pickup.drop("ammo", p)
	if randf() < (.13 if Game.player.hp > Game.player.max_hp * .5 else .3): Pickup.drop("health", p)
	if big or elite or randf() < .16 + (.12 if creature.severed.size() else 0.): Pickup.drop("mat", p, (2 if elite else 1), d.drop)
