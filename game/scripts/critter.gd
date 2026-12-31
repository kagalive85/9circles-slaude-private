class_name Critter extends Node3D
## A rat that keeps to the skirting and leaves when it is looked at.
var k: Kit; var dir := 1.; var go := 0.; var side := 1.; var t := randf() * 9.
static func add(kit: Kit) -> void:
	var c := Critter.new(); c.k = kit; c.side = [-1., 1.].pick_random(); c.position = Vector3(c.side * (kit.w * .5 - .28), 0, -randf_range(4., kit.l - 3.)); var p := Mats.prop("street_rat"); var b := Mats.bounds(p); var s: float = .27 / maxf(b.size.x, b.size.z); p.scale = Vector3.ONE * s; p.position = -Vector3(b.get_center().x, b.position.y, b.get_center().z) * s; if b.size.x > b.size.z: p.rotation.y = PI * .5; p.position = p.basis * (-Vector3(b.get_center().x, b.position.y, b.get_center().z))
	c.add_child(p); kit.add_child(c)
func _process(d: float) -> void:
	t += d; go -= d; var q := global_position.distance_to(Game.player.global_position)
	if go <= 0. and (q < 5. or randf() < d * .25): go = randf_range(.5, 1.6); dir = signf(position.z - Game.player.global_position.z) if q < 7. else [-1., 1.].pick_random(); if dir == 0.: dir = 1.
	if go > 0.: position.z = clampf(position.z + dir * d * 3.4, -k.l + .5, -1.); position.y = absf(sin(t * 26.)) * .018; rotation.y = 0. if dir > 0. else PI
