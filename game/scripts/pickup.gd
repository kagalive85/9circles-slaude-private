class_name Pickup extends Node3D
var kind := "grain"; var n := 1; var mat := ""; var v := Vector3.ZERO; var t := 0.; var body: Node3D
const COL := {"grain": Color(1., .72, .28), "ammo": Color(.75, .7, .6), "health": Color(1., .2, .1), "mat": Color(.4, .9, .7), "lore": Color(.95, .9, .7), "armour": Color(.5, .65, 1.)}
static func drop(k: String, p: Vector3, c := 1, m := "") -> Pickup:
	var x := Pickup.new(); x.kind = k; x.n = c; x.mat = m; x.position = p + Vector3.UP * .6; x.v = Vector3(randf_range(-1.6, 1.6), randf_range(2., 3.6), randf_range(-1.6, 1.6)); Fx.world.add_child(x); return x
func _ready() -> void:
	match kind:
		"health", "ammo", "armour":
			body = Node3D.new(); var pr := Mats.prop({"health": "medical_box", "ammo": "wooden_military_crate", "armour": "old_military_crate"}[kind]); var bb := Mats.bounds(pr); var z: float = .34 / maxf(bb.size.x, bb.size.z); pr.scale = Vector3.ONE * z; pr.position = Vector3(-bb.get_center().x, -bb.position.y, -bb.get_center().z) * z; body.add_child(pr); var gl := _mesh(Vector3(.05, .02, .05), Mats.emissive(COL[kind], 3.)); gl.position.y = bb.size.y * z + .01; body.add_child(gl)
		"lore": body = _mesh(Vector3(.22, .012, .3), Mats.emissive(Color(.95, .85, .6), .9))
		"mat": body = Fx.jar(self, Vector3.ZERO, .5, true, Color(.3, .9, .7)); remove_child(body)
		_: var m := MeshInstance3D.new(); var s := PrismMesh.new(); s.size = Vector3(.07, .09, .05); m.mesh = s; m.material_override = Mats.emissive(COL.grain, 3.5); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body = m
	add_child(body)
	if kind != "grain": var l := OmniLight3D.new(); l.light_color = COL[kind]; l.light_energy = .8; l.omni_range = 2.2; l.position.y = .3; add_child(l)
func _mesh(z: Vector3, m: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = z; i.mesh = b; i.material_override = m; return i
func wanted() -> bool:
	var p := Game.player
	match kind:
		"health": return p.hp < p.max_hp
		"ammo":
			for w in p.vm.slots:
				var r: int = Data.WEAPONS[w].reserve
				if r > 0 and p.vm.stock[w] < r * 2: return true
			return false
	return true
func _physics_process(d: float) -> void:
	t += d; body.rotation.y += d * 1.4; var p := Game.player.global_position + Vector3.UP * .8; var q := p.distance_to(position)
	if t > .5 and q < (6. if kind == "grain" else 2.4) + (30. if Game.main and Game.main.get("sweep") and kind != "lore" else 0.) and Game.player.active and wanted():
		position = position.move_toward(p, d * (6. + t * 6.)); v = Vector3.ZERO
		if q < .7: take()
		return
	v.y -= 11. * d; var nx := position + v * d
	if nx.y < .14: nx.y = .14; v = Vector3(v.x * .5, -v.y * .3, v.z * .5)
	elif v.length() > .1:
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position, nx, 1))
		if h: v = v.bounce(h.normal) * .4; nx = position
	position = nx
func take() -> void:
	var p := Game.player
	match kind:
		"grain": Game.run.grain += int(ceil(n * (1. + .3 * Game.aff("greed")))); Sfx.ui("tick", -12., 1.6); Game.changed.emit()
		"ammo": p.vm.grant(.3); Sfx.ui("mag_in", -6.); if Game.run.nades < 3 and randf() < .4: Game.run.nades += 1
		"health": p.heal(24. * n); Sfx.ui("heal", -5.)
		"armour": p.armour += 20.; Sfx.ui("pickup", -4.)
		"mat": Game.haul(mat, n); Sfx.ui("pickup"); Game.toast.emit(Data.MATS[mat][0], Data.MATS[mat][1], Color(.4, .8, .66))
		"lore":
			var id := Game.find_lore(); Sfx.ui("paper")
			if id != "": Game.toast.emit("Testimony: " + Data.LORE[id][0], "Read it in the journal  [%s]" % Game.key("journal"), Color(.9, .84, .66))
			else: Game.run.grain += 40
	queue_free()
