class_name Orb extends Node3D
## Hostile projectile: bone (usher), tear (novice, homing), paper and ink (registrar).
var v := Vector3.ZERO; var dmg := 10.; var kind := "bone"; var home := 0.; var life := 6.; var grav := 0.; var fake := false; var src := ""; var body: MeshInstance3D; var delay := 0.
const COL := {"tear": Color(.35, .75, 1.), "ink": Color(.9, .16, .05), "bone": Color(.8, .7, .5), "paper": Color(1., .75, .4)}
static func shoot(k: String, p: Vector3, vel: Vector3, dm: float, o := {}) -> Orb:
	var b := Orb.new(); b.kind = k; b.v = vel; b.dmg = dm; b.home = o.get("home", 0.); b.grav = o.get("grav", 0.); b.fake = o.get("fake", false); b.src = o.get("src", ""); b.delay = o.get("delay", 0.); b.position = p; Fx.world.add_child(b); return b
func _ready() -> void:
	body = MeshInstance3D.new(); body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(body)
	match kind:
		"bone": var c := CapsuleMesh.new(); c.radius = .055; c.height = .26; body.mesh = c; body.material_override = Mats.simple(Color(.72, .64, .48), .4)
		"paper": var q := BoxMesh.new(); q.size = Vector3(.24, .34, .008); body.mesh = q; body.material_override = Mats.emissive(Color(.95, .62, .30), 1.5)
		_: var s := SphereMesh.new(); s.radius = .13 if kind == "tear" else .17; s.height = s.radius * 2.; body.mesh = s; body.material_override = Mats.emissive(COL[kind], 4.)
	if kind in ["tear", "ink"] or randf() < .4: var l := OmniLight3D.new(); l.light_color = COL[kind]; l.light_energy = 1.4 if kind != "bone" else .3; l.omni_range = 4.; add_child(l)
	Fx.emit(self, Vector3.ZERO, Vector3.UP, Fx._mat("glow", true, COL[kind] * .6, false, 1.2), {"n": 8, "once": false, "speed": .15, "size": .22, "life": .45, "spread": 180., "grav": 0.})
func _physics_process(d: float) -> void:
	life -= d; body.rotation += Vector3(7, 4, 2) * d
	if delay > 0.: delay -= d; return
	var pl := Game.player; var tgt := pl.global_position + Vector3.UP * 1.15; v.y -= grav * d
	if home > 0.: v = v.lerp((tgt - global_position).normalized() * v.length(), minf(1., home * d)).normalized() * v.length()
	var n := position + v * d
	if (tgt.distance_to(n) < .55 or Geometry3D.get_closest_point_to_segment(tgt, position, n).distance_to(tgt) < .5) and pl.active:
		if pl.iframe <= 0.:
			if fake: Game.delirious(.12)
			else: pl.hurt(dmg, position)
			pop(); return
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position, n, 1))
	if h or life <= 0.: pop(); return
	position = n
func pop() -> void:
	Sfx.at("orb_hit", global_position, -4.); Fx.flash(global_position, COL[kind], 2.5, 4., .15); Fx.emit(Fx.world, global_position, Vector3.UP, Fx._mat("dot", true, COL[kind], false, 3.), {"n": 12, "speed": 4., "size": .025, "life": .5, "spread": 180.}); queue_free()
