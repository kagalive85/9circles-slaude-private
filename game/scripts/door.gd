class_name Door extends Node3D
## Paned double doors with an enamel sign that names what waits beyond.
signal opened(door: Door)
var tag := {}
var locked := true
var leaves: Array[Node3D] = []
var bulb: OmniLight3D
var label: Label3D
const W := 1.9; const H := 2.75
func build(k: Kit) -> void:
	var wood := Mats.pbr("dark_wood", .9, Color(.55, .42, .34), 0., .8); var brass := Mats.simple(Color(.55, .38, .15), .3, 1.); var F := k.M_WOOD
	var o := position
	for s: float in [-1., 1.]:
		k.box(F, o + Vector3(s * (W * .5 + .1), H * .5, .02), Vector3(.2, H + .1, .16), false, 0, .02)
		var leaf := Node3D.new(); leaf.position = Vector3(s * W * .5, 0, -.1); add_child(leaf); leaves.append(leaf)
		var parts := [[Vector3(-s * W * .25, H * .5, 0), Vector3(W * .5 - .01, H - .02, .045), wood], [Vector3(-s * W * .25, .62, .03), Vector3(.62, .8, .03), wood], [Vector3(-s * W * .25, 1.32, .03), Vector3(.62, .34, .03), wood], [Vector3(-s * W * .25, 2.1, .025), Vector3(.62, .95, .012), k.frosted(Color(.5, .55, .6), .06)], [Vector3(-s * (W * .5 - .1), 1.12, .06), Vector3(.045, .32, .02), brass], [Vector3(-s * (W * .5 - .1), 1.12, .10), Vector3(.03, .03, .1), brass], [Vector3(-s * W * .25, .16, .03), Vector3(.8, .22, .008), brass]]
		for p in parts:
			var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = p[1]; m.mesh = b; m.material_override = p[2]; m.position = p[0]; leaf.add_child(m)
	k.box(F, o + Vector3(0, H + .13, .02), Vector3(W + .44, .26, .2), false, 0, .02)
	k.collide(o + Vector3(0, H * .5, -.1), Vector3(W, H, .15)); k.box(Mats.simple(Color(0, 0, 0)), o + Vector3(0, H * .5, -.45), Vector3(W + .3, H + .3, .05), false)
	if tag.has("title"):
		k.plaque(tag.title, o + Vector3(0, H + .62, .06), Vector3(0, 0, 1), Vector2(1.9, .42), Color(.93, .9, .8), tag.get("color", Color(.07, .12, .2)))
		if tag.has("sub"): k.plaque(tag.sub, o + Vector3(0, H + .32, .13), Vector3(0, 0, 1), Vector2(1.5, .2), Color(.1, .08, .06), Color(.8, .76, .66))
	bulb = OmniLight3D.new(); bulb.position = Vector3(0, H + 1.0, .5); bulb.omni_range = 4.5; bulb.light_energy = .8; bulb.light_color = Color(1., .16, .08); add_child(bulb)
func _ready() -> void: add_to_group("use")
func use_point() -> Vector3: return global_position + Vector3.UP * 1.3
func unlock() -> void:
	locked = false; bulb.light_color = Color(1., .78, .45); bulb.light_energy = 1.8; if is_inside_tree(): Sfx.at("lock", global_position)
func prompt() -> String: return "Locked" if locked else "Go through: " + String(tag.get("title", "door")).capitalize()
func interact(_p) -> void:
	if locked: Sfx.at("dry", global_position); return
	locked = true; Sfx.at("door_open", global_position)
	for i in 2: create_tween().tween_property(leaves[i], "rotation:y", (1. if i == 0 else -1.) * 1.35, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	opened.emit(self)
