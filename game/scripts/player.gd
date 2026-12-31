class_name Player extends CharacterBody3D
signal died
signal hit_landed(kill: bool, crit: bool)
signal hurt_from(dir: Vector3)
var hp := 100.; var max_hp := 100.; var armour := 0.; var active := false; var frozen := false
var head: Node3D; var cam: Camera3D; var vm: Viewmodel; var lamp: SpotLight3D; var fill: OmniLight3D; var lamp_on := true
var yaw := 0.; var pitch := 0.; var dashes := 2.; var dash_max := 2; var dash_t := 0.; var dash_v := Vector3.ZERO; var iframe := 0.; var slide_t := 0.; var coyote := 0.; var jump_buf := 0.; var bob := 0.; var eye := 1.62; var land_v := 0.; var step_d := 0.; var focus_t: Node; var foc := 0.; var rite_t := 0.; var last_safe := Vector3.ZERO; var beat := 0.; var recoil := Vector2.ZERO; var since_hit := 99.; var speed_mul := 1.; var storm_t := 0.; var regen_arm := 0.; var phial_t := 0.

func _ready() -> void:
	Game.player = self; collision_layer = 2; collision_mask = 1; floor_snap_length = .35; floor_max_angle = deg_to_rad(50); add_to_group("player")
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = .34; s.height = 1.72; c.shape = s; c.position.y = .87; add_child(c)
	head = Node3D.new(); head.top_level = true; head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(head); cam = Camera3D.new(); cam.near = .02; cam.far = 140.; head.add_child(cam); cam.make_current()
	var at := CameraAttributesPractical.new(); at.dof_blur_far_enabled = false; cam.attributes = at
	lamp = SpotLight3D.new(); lamp.light_color = Color(1., .85, .64); lamp.light_projector = load("res://assets/fx/lamp_cookie.png"); lamp.shadow_enabled = true; lamp.shadow_bias = .03; lamp.position = Vector3(-.28, -.30, .05); lamp.light_volumetric_fog_energy = .7; lamp.spot_attenuation = .9; cam.add_child(lamp)
	fill = OmniLight3D.new(); fill.light_color = Color(1., .72, .45); fill.omni_range = 3.4; fill.light_energy = .32; fill.position = Vector3(-.35, -.35, -.35); cam.add_child(fill)
	vm = Viewmodel.new(); vm.player = self; cam.add_child(vm); refresh()
func refresh() -> void:
	max_hp = 100. + Game.worn("hp") + 20. * Game.aff("vigil") + (20. if Game.tier("dispensary") >= 2 else 0.); hp = minf(hp, max_hp); dash_max = 2 + Game.aff("sleepwalk"); speed_mul = 1. + Game.worn("speed")
	var b := (1.3 if Game.tier("boiler") >= 1 else 1.) * (.5 if Game.aff("blind") else 1.); lamp.light_energy = 7.5 * b; lamp.spot_range = 22. * b * (1. + Game.worn("lamp")); lamp.spot_angle = 33. * (1.12 if b > 1 else 1.)
func reset() -> void:
	refresh(); hp = max_hp; armour = Game.worn("armour"); dashes = dash_max; velocity = Vector3.ZERO; recoil = Vector2.ZERO; vm.load_out()
func place(p: Vector3, y := 0.) -> void: global_position = p; reset_physics_interpolation(); yaw = y; pitch = 0.; velocity = Vector3.ZERO; last_safe = p; head.global_position = p + Vector3.UP * eye
func ctl() -> bool: return active and not frozen and hp > 0. and not get_tree().paused
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and ctl() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = .0021 * Game.opt.sens * (cam.fov / 90.); yaw -= e.relative.x * s; pitch = clampf(pitch - e.relative.y * s * (-1. if Game.opt.invert else 1.), -1.5, 1.5); vm.sway -= e.relative * .00045
	if not ctl(): return
	if e.is_action_pressed("jump"): jump_buf = .12
	if e.is_action_pressed("dash"): dash()
	if e.is_action_pressed("lamp"): lamp_on = not lamp_on; Sfx.ui("lamp", -4.)
	if e.is_action_pressed("use"): use()
	if e.is_action_pressed("phial"): phial()
	if e.is_action_pressed("grenade"): vm.grenade()
func dash() -> void:
	if dashes < 1. or dash_t > 0.: return
	dashes -= 1.; var i := Input.get_vector("left", "right", "fwd", "back"); var d := Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y) if i != Vector2.ZERO else -Basis(Vector3.UP, yaw).z
	dash_v = d.normalized() * 17.; dash_t = .19; iframe = .26; Sfx.ui("dash", -5.); vm.kick(Vector3(-i.x * .02, -.02, .03), Vector3(.05, 0, -i.x * .12))
	if Game.aff("smother"): Burn.make(global_position, 1.6, 3., 14.)
	if Game.aff("arrhyth"):
		for x in get_tree().get_nodes_in_group("enemies"):
			if Geometry3D.get_closest_point_to_segment(x.global_position, global_position, global_position + d * 3.4).distance_to(x.global_position) < 1.5: x.hurt(28. * Game.aff("arrhyth"), {"type": "Galvanic", "pos": x.creature.joint("spine_02"), "dir": d, "stagger": 1.5}); Fx.arc(global_position + Vector3.UP, x.global_position + Vector3.UP)
func use() -> void:
	if rite_t > 0.: return
	var k := rite_target()
	if k: last_rites(k); return
	if is_instance_valid(focus_t): focus_t.interact(self)
func rite_target() -> Enemy:
	var b: Enemy = null; var bd := 3.4
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kneeling() and not e.phantom:
			var d: Vector3 = e.global_position - global_position; var l := d.length()
			if l < bd * (1.6 if e.big else 1.) and d.normalized().dot(-Basis(Vector3.UP, yaw).z) > .4: b = e; bd = l
	return b
func last_rites(e: Enemy) -> void:
	rite_t = .55; iframe = 1.; frozen = true; vm.rite(); Fx.slowmo(.35, .28); var to := e.global_position + (global_position - e.global_position).normalized() * (1.25 if not e.big else 2.4); to.y = global_position.y; var tw := create_tween().set_parallel(); tw.tween_property(self, "global_position", to, .12); var d := e.global_position - to; tw.tween_property(self, "yaw", yaw + wrapf(atan2(-d.x, -d.z) - yaw, -PI, PI), .12); tw.tween_property(self, "pitch", -.12, .12)
	await get_tree().create_timer(.17, true, false, true).timeout
	if is_instance_valid(e): e.rite(); heal(16. + 10. * Game.aff("gargle")); vm.grant(.22); Game.stat("finish"); Fx.shake(.45); Fx.hurt = .12
	frozen = false; Game.delirious(-.08)
func heal(n: float) -> void: hp = minf(max_hp, hp + n)
func phial() -> void:
	if phial_t > 0. or Game.run.get("phials", 0) < 1 or hp >= max_hp: return
	Game.run.phials -= 1; phial_t = 1.; vm.drink(); Sfx.ui("heal"); await get_tree().create_timer(.45).timeout; heal(55. * (.5 if "hunger" in Game.save.penance else 1.)); Game.delirious(-4. if Game.tier("dispensary") >= 3 else .15)
func hurt(n: float, from: Vector3, by := "") -> void:
	if not active or iframe > 0. or hp <= 0.: return
	n *= Game.DIFF[Game.opt.difficulty].dmg * (1. + .2 * Game.aff("septic")); since_hit = 0.; Game.run["hit"] = true
	if randf() < Game.worn("block"): Sfx.ui("knock"); return
	var a := minf(armour, n * .6); armour -= a; n -= a; hp -= n; iframe = .16; Fx.hurt = minf(1., Fx.hurt + .25 + n * .018); Fx.shake(.18 + n * .012); hurt_from.emit(from - global_position); Sfx.ui("flesh_%d" % (randi() % 4), -3., .8); Game.delirious(n * .011); recoil += Vector2(randf_range(-.02, .02), .02)
	if hp < max_hp * .3 and randf() < .25: Sfx.say("low_%d" % randi_range(1, 2))
	if hp <= 0.:
		if Game.run.get("cheat", 0) > 0: Game.run.cheat -= 1; hp = max_hp * .5; iframe = 2.; Fx.burst(global_position + Vector3.UP, Color(1, .8, .5), 1.4); Sfx.ui("gong"); return
		if Game.lie(4) and not Game.run.has("lied"): Game.run.lied = 1; hp = 24.; iframe = 4.; Game.main.false_death(); return
		hp = 0.; active = false; died.emit()
func _physics_process(d: float) -> void:
	dash_t -= d; iframe -= d; coyote -= d; jump_buf -= d; rite_t -= d; phial_t -= d; since_hit += d; dashes = minf(dash_max, dashes + d * (1. / 1.15) * (1. + Game.worn("dash")))
	var i := Input.get_vector("left", "right", "fwd", "back") if ctl() else Vector2.ZERO; var w := Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y); var g := is_on_floor()
	if g: coyote = .11
	if dash_t > 0.: velocity = dash_v * (.55 + dash_t * 2.6)
	else:
		var sp := 6.1 * speed_mul * (.62 if vm.aiming else 1.)
		if ctl() and Input.is_action_pressed("slide") and g and slide_t <= 0. and velocity.length() > 5.: slide_t = .62; velocity += w * 4.5
		if slide_t > 0.: slide_t -= d; velocity.x = move_toward(velocity.x, w.x * 4., d * 9.); velocity.z = move_toward(velocity.z, w.z * 4., d * 9.)
		else: var ac := 62. if g else 20.; velocity.x = move_toward(velocity.x, w.x * sp, d * ac * maxf(.25, absf(w.x * sp - velocity.x) / 6.)); velocity.z = move_toward(velocity.z, w.z * sp, d * ac * maxf(.25, absf(w.z * sp - velocity.z) / 6.))
		if not g: velocity.y -= d * (15. if velocity.y > 0 else 23.)
		if jump_buf > 0. and coyote > 0. and ctl(): velocity.y = 6.0; jump_buf = 0.; coyote = 0.; slide_t = 0.; Sfx.ui("step_1", -6.)
	var vy := velocity.y; move_and_slide()
	if is_on_floor() and not g and vy < -4.: land_v = vy * .016; Sfx.ui("land", -5.)
	if global_position.y < -8.: place(last_safe, yaw)
	var hs := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and dash_t <= 0. and slide_t <= 0.:
		step_d += hs * d
		if step_d > 2.15: step_d = 0.; Sfx.ui(("snow_%d" if Game.main and Game.main.outdoors else "step_%d") % (randi() % 4), -13. + hs * .5)
	if active: _passives(d)
func _passives(d: float) -> void:
	if Game.aff("storm"):
		storm_t += d
		if storm_t > 4. / Game.aff("storm"):
			storm_t = 0.; var es := get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.phantom)
			if es.size(): var e = es.pick_random(); Fx.arc(e.global_position + Vector3.UP * 5., e.global_position + Vector3.UP); e.hurt(60., {"type": "Galvanic", "pos": e.global_position + Vector3.UP, "dir": Vector3.DOWN, "stagger": 1.})
	if hp < max_hp * .33:
		beat -= d
		if beat <= 0.: beat = .82; Sfx.ui("heart", 0.)
	if not Game.run.is_empty():   # the deeper, the less certain; a lit lamp slows it
		var fl: float = minf(2.3, Game.run.get("depth", 0) * .30); Game.delirious(((.030 if lamp_on else .06) if Game.run.delirium < fl else (-.010 if lamp_on else .02)) * d)
func _process(d: float) -> void:
	var p := get_global_transform_interpolated().origin; var hs := Vector2(velocity.x, velocity.z).length(); land_v = lerpf(land_v, 0., d * 9.); eye = lerpf(eye, .95 if slide_t > 0. else 1.62, d * 12.)
	if is_on_floor(): bob += hs * d * 1.46
	recoil = recoil.lerp(Vector2.ZERO, d * 7.)
	var b := Vector3(cos(bob) * .022, -absf(sin(bob)) * .035, 0) * clampf(hs / 6., 0, 1); var t := Fx.trauma * Fx.trauma; var tm := Time.get_ticks_msec() * .001; var de: float = Game.run.get("delirium", 0.) * Game.opt.distort if active else 0.
	head.global_position = p + Vector3.UP * (eye + land_v) + Basis(Vector3.UP, yaw) * b; head.rotation = Vector3(0, yaw, 0); cam.rotation = Vector3(pitch + recoil.y + t * .05 * sin(tm * 47.) , recoil.x + t * .05 * sin(tm * 41. + 2.), t * .06 * sin(tm * 37. + 4.) - (Basis(Vector3.UP, -yaw) * velocity).x * .0022 + sin(tm * .7) * .008 * maxf(0., de - 1.))
	foc = move_toward(foc, 1. if vm.aiming else 0., d * 6.); cam.fov = lerpf(Game.opt.fov, Game.opt.fov * (.42 if vm.cur == "rifle" else .72), smoothstep(0, 1, foc)) + (6. if dash_t > 0. else 0.)
	Fx.lens_set("dash", clampf(dash_t * 5., 0., 1.) * .8); Fx.lens_set("low", clampf(1. - hp / max_hp / .35, 0., 1.) if active else 0.); Fx.lens_set("delirium", maxf(0., de - .6) / 3.4)
	var gut := 1.
	if "dark" in Game.save.penance: gut = .35 if fmod(tm, 9.) < .8 and sin(tm * 40.) > 0. else .8
	lamp.visible = lamp_on; fill.visible = lamp_on; lamp.light_energy = lerpf(lamp.light_energy, 7.5 * (1.3 if Game.tier("boiler") >= 1 else 1.) * (.5 if Game.aff("blind") else 1.) * gut * (1. + .05 * sin(tm * 9.) * sin(tm * 3.7)), .4)
	if active: _focus()
func _focus() -> void:
	var o := cam.global_position; var f := -cam.global_basis.z; var best = null; var bs := .86
	for n in get_tree().get_nodes_in_group("use"):
		if not n.is_inside_tree(): continue
		var at: Vector3 = n.use_point() if n.has_method("use_point") else n.global_position; var v := at - o; var l := v.length(); var s := v.normalized().dot(f)
		if l < (3.4 if n.has_method("use_point") else 2.8) and s > bs: bs = s; best = n
	focus_t = best
func in_lamp(p: Vector3, reach := 1.) -> bool:
	if not lamp_on: return false
	var v := p - lamp.global_position; return v.length() < 11. * reach and v.normalized().dot(-lamp.global_basis.z) > cos(deg_to_rad(lamp.spot_angle * .85))
