class_name Station extends Node3D
## Anything in the world that can be used.
var text := ""; var cb: Callable; var up := 1.; var who: Creature; var turn := false; var on := true; var base := 0.; var once := false
static func add(k: Node3D, p: Vector3, t: String, f: Callable, up_ := 1., once_ := false) -> Station: var s := Station.new(); s.position = p; s.text = t; s.cb = f; s.up = up_; s.once = once_; k.add_child(s); return s
func _ready() -> void: add_to_group("use")
func use_point() -> Vector3: return global_position + Vector3.UP * up
func prompt() -> String: return text
func interact(_p) -> void:
	if not on: return
	if once: set_on(false)
	cb.call()
func set_on(b: bool) -> void:
	on = b
	if b: add_to_group("use")
	else: remove_from_group("use")
func person(n: String, o := {}, anim := "idle", rot := 0.) -> Station:
	who = Creature.new(); add_child(who); o.merge({"blood": 0., "desat": .22, "wet": .05}); who.setup(n, o); who.play(anim); who.rotation.y = rot; base = rot; up = 1.5; turn = true; return self
func _process(d: float) -> void:
	if who and turn and is_instance_valid(Game.player):
		var v := Game.player.global_position - global_position; var want := base
		if v.length() < 3.6: want = atan2(-v.x, -v.z) - global_rotation.y
		who.rotation.y = lerp_angle(who.rotation.y, want, d * 2.5)
