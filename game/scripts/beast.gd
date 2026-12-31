class_name Beast extends CharacterBody3D
## Pfennig the avalanche dog, or Groschen the tamed Truant.
var id := "pfennig"; var creature: Creature; var agent: NavigationAgent3D; var tgt: Enemy; var cd := 0.; var dig := 18.; var hp := 100.; var down := 0.; var anim := ""; var repath := 0.; var home := false; var idle_t := 0.; var bite := 0.
static func make(n: String, p: Vector3, hq := false) -> Beast: var b := Beast.new(); b.id = n; b.position = p; b.home = hq; Fx.world.add_child(b); return b
func _ready() -> void:
	collision_layer = 0; collision_mask = 1; creature = Creature.new(); add_child(creature); creature.setup("pfennig" if id == "pfennig" else "truant", {"eye": Color(1., .7, .3) if id == "pfennig" else Color(.4, .9, .6), "blood": .2, "desat": .45, "wet": .35}); if id == "groschen": creature.scale = Vector3.ONE * .92
	var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = .3; c.shape = s; c.position.y = .32; add_child(c); agent = NavigationAgent3D.new(); agent.path_desired_distance = .6; add_child(agent)
	if home: add_to_group("use"); anim = "sit"; creature.play("sit")
func prompt() -> String: return "Scratch " + Data.BEASTS[id].name + " behind what is left of his ears" if id == "pfennig" else "Offer Groschen the back of your hand"
func use_point() -> Vector3: return global_position + Vector3.UP * .5
func interact(_p) -> void: creature.play("howl" if randf() < .5 else "bark"); anim = ""; idle_t = 2.5; Sfx.at("truant_idle_0", global_position, -2., 1.25); Sfx.say("beast_1", false)
func pan(a: String, sp := 1.) -> void: if a != anim: anim = a; creature.play(a, sp)
func go(p: Vector3, sp: float, dt: float) -> void:
	repath -= dt
	if repath <= 0.: repath = .2; agent.target_position = p
	var nx := agent.get_next_path_position() if not agent.is_navigation_finished() else p; var v := nx - global_position; v.y = 0.; var w := v.normalized() * sp; velocity.x = move_toward(velocity.x, w.x, dt * 30.); velocity.z = move_toward(velocity.z, w.z, dt * 30.)
	if v.length() > .05: rotation.y = lerp_angle(rotation.y, atan2(-v.x, -v.z), minf(1., dt * 9.))
func _physics_process(dt: float) -> void:
	velocity.y -= 20. * dt; cd -= dt; dig -= dt; idle_t -= dt; bite -= dt; var pl := Game.player; var q := global_position.distance_to(pl.global_position)
	if home:
		velocity.x = 0.; velocity.z = 0.
		if idle_t <= 0. and anim != "sit": pan("sit")
		if q < 4.: rotation.y = lerp_angle(rotation.y, atan2(global_position.x - pl.global_position.x, global_position.z - pl.global_position.z), dt * 2.)
		move_and_slide(); return
	if q > 26.: global_position = pl.global_position + Vector3(1, .2, 1); reset_physics_interpolation()
	if not is_instance_valid(tgt) or tgt.st == "dead":
		tgt = null; var bd := 15.
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.phantom and id == "pfennig": continue
			var l: float = e.global_position.distance_to(pl.global_position)
			if l < bd: bd = l; tgt = e
	if bite > 0.: velocity.x = move_toward(velocity.x, 0, dt * 14.); velocity.z = move_toward(velocity.z, 0, dt * 14.)
	elif tgt and cd <= 0.:
		go(tgt.global_position, 7.6, dt); pan("run", 1.1)
		if global_position.distance_to(tgt.global_position) < 1.5 + tgt.creature.radius:
			cd = 1.7; bite = .6; anim = "attack"; creature.play("attack", 1.5); var f := tgt.global_position - global_position; f.y = 0.; velocity = f.normalized() * 4. + Vector3.UP * 2.; Sfx.at("truant_attack_%d" % (randi() % 2), global_position, 0., 1.2)
			var dm: float = Data.BEASTS[id].dmg * (1. + .5 * Game.aff("kennel")) * (1.5 if Game.tier("kennel") >= 3 else 1.) * (1. + .1 * Game.run.get("depth", 0)); tgt.hurt(dm, {"type": "Lead", "pos": tgt.global_position + Vector3.UP * .8, "dir": f.normalized(), "stagger": 2., "beast": true})
			if id == "pfennig" and is_instance_valid(tgt): tgt.pinned = 1.1
	elif q > 3.6: go(pl.global_position, 6.8 if q > 7. else 3.4, dt); pan("run" if q > 7. else "trot")
	else:
		velocity.x = move_toward(velocity.x, 0, dt * 14.); velocity.z = move_toward(velocity.z, 0, dt * 14.); pan("idle")
		if id == "pfennig" and dig <= 0. and get_tree().get_nodes_in_group("enemies").size() > 0: dig = 26.; creature.play("sneak", 2.); anim = ""; bite = 1.2; Pickup.drop("health" if pl.hp < pl.max_hp * .6 else "ammo", global_position - global_basis.z * .5); Sfx.at("snow_1", global_position)
	move_and_slide()
