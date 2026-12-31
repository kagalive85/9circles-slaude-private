class_name Burn extends Node3D
## A patch of burning floor.
var r := 2.; var t := 4.; var dps := 14.; var k := 0.; var light: OmniLight3D
static func make(p: Vector3, radius: float, time: float, dmg: float) -> void:
	if not is_instance_valid(Fx.world): return
	var b := Burn.new(); b.r = radius; b.t = time; b.dps = dmg * (2. if Game.aff("pyrexia") else 1.); b.position = p; Fx.world.add_child(b)
func _ready() -> void:
	for i in 5: Fx.fire(self, Vector3(cos(i * 1.3), .05, sin(i * 1.3)) * r * .55 * float(i > 0) + Vector3.UP * .1, 1.1, t)
	light = OmniLight3D.new(); light.light_color = Color(1., .42, .12); light.light_energy = 3.5; light.omni_range = r * 3.5; light.position.y = .8; add_child(light); Sfx.at("ignite", global_position)
func _physics_process(d: float) -> void:
	t -= d; k -= d; light.light_energy = 3.5 * minf(1., t) * randf_range(.8, 1.1)
	if t <= 0.: queue_free(); return
	if k <= 0.:
		k = .4
		for e in get_tree().get_nodes_in_group("enemies"):
			if Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length() < r + .3: e.ignite(3.)
