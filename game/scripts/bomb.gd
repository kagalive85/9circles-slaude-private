class_name Bomb extends Node3D
var velocity := Vector3.ZERO; var dmg := 150.; var radius := 4.8; var burn := false; var stick := false; var life := 1.7; var hostile := false; var body: Node3D
func _ready() -> void:
	if stick: body = Mats.prop("stick_grenade"); var b := Mats.bounds(body); body.position = -b.get_center()
	else: body = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .06; s.height = .12; body.mesh = s; body.material_override = Mats.emissive(Color(1., .5, .2), 8.)
	add_child(body)
	if burn: Fx.fire(self, Vector3.ZERO, .4); var l := OmniLight3D.new(); l.light_color = Color(1, .5, .2); l.light_energy = 2.; l.omni_range = 6.; add_child(l)
func _physics_process(d: float) -> void:
	velocity.y -= 14. * d; var n := position + velocity * d; var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position, n, 1)); life -= d
	if h:
		if not stick: position = h.position + h.normal * .1; boom(); return
		velocity = velocity.bounce(h.normal) * .38; n = h.position + h.normal * .05; Sfx.at("metal_0", n, -8.)
	position = n
	if stick: body.rotate_x(d * velocity.length() * 1.2)
	else:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(position) < e.creature.height * .8 and e.creature.ray(position - velocity * d, velocity.normalized(), velocity.length() * d + .3, .1).size(): boom(); return
	if life <= 0. and stick or life < -4.: boom()
func boom() -> void:
	set_physics_process(false); blast(position, radius, dmg, "Phosphorus" if burn else "Lead", burn); queue_free()
static func blast(p: Vector3, r: float, dm: float, type := "Lead", fire := false) -> void:
	Fx.burst(p, Color(1., .55, .22), r / 4.); Sfx.at("explode", p, 4., 1., 60.); var pl := Game.player; Fx.shake(clampf(1. - pl.global_position.distance_to(p) / 16., 0, 1) * .7)
	for e in pl.get_tree().get_nodes_in_group("enemies"):
		var c: Vector3 = e.global_position + Vector3.UP * e.creature.height * .5; var q: float = c.distance_to(p) - e.creature.radius
		if q < r: e.hurt(dm * (1. - .6 * maxf(0., q) / r), {"type": type, "pos": c, "dir": (c - p).normalized(), "region": "torso", "bone": e.creature.fb("spine_02"), "stagger": 2., "blast": true})
	if pl.global_position.distance_to(p) < r * .55: pl.hurt(14., p)
	if fire: Burn.make(p, r * .6, 4.5, 16.)
