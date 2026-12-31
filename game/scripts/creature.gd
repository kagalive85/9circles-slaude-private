class_name Creature extends Node3D
## A rigged monster or person: model, flesh materials, wounds, severable limbs and analytic hit tests.
static var lib := {}
var id := ""; var model: Node3D; var skel: Skeleton3D; var ap: AnimationPlayer; var mats: Array[ShaderMaterial] = []; var wounds: Array[Vector4] = []; var severed := {}; var caps: Array = []; var height := 1.8; var radius := .35; var smats := {}
const KIND := {"skin": 0, "muscle": 2, "bone": 3, "iron": 4, "sac": 5, "teeth": 3, "gown": 1, "leather": 1, "wood": 1, "hair": 1, "eyes": 1}
# hit capsules: bone a, bone b, radius, region, damage multiplier
const HUMAN := [["head", "", .125, "head", 2.], ["neck_01", "head", .07, "head", 1.5], ["spine_02", "neck_01", .19, "torso", 1.], ["pelvis", "spine_02", .18, "torso", 1.], ["upperarm_l", "lowerarm_l", .07, "arm_l", .8], ["lowerarm_l", "hand_l", .06, "arm_l", .8], ["hand_l", "middle_02_l", .06, "arm_l", .8], ["upperarm_r", "lowerarm_r", .07, "arm_r", .8], ["lowerarm_r", "hand_r", .06, "arm_r", .8], ["hand_r", "middle_02_r", .06, "arm_r", .8], ["thigh_l", "calf_l", .10, "leg_l", .8], ["calf_l", "foot_l", .075, "leg_l", .8], ["thigh_r", "calf_r", .10, "leg_r", .8], ["calf_r", "foot_r", .075, "leg_r", .8]]
const DOG := [["head", "nose", .13, "head", 1.8], ["spine_4", "head", .13, "torso", 1.], ["hips", "spine_3", .2, "torso", 1.], ["front_leg_upper_l", "front_leg_ankle_l", .07, "leg_l", .8], ["front_leg_upper_r", "front_leg_ankle_r", .07, "leg_r", .8], ["back_leg_upper_l", "back_leg_ankle_l", .08, "leg_l", .8], ["back_leg_upper_r", "back_leg_ankle_r", .08, "leg_r", .8]]
const JOINT := {"head": "neck_01", "arm_l": "upperarm_l", "arm_r": "upperarm_r", "leg_l": "calf_l", "leg_r": "calf_r"}

static func prepare(n: String) -> Dictionary:
	if lib.has(n): return lib[n]
	var ps: PackedScene = load("res://assets/creatures/%s.glb" % n); var src := ps.instantiate(); var out := {"scene": ps, "mesh": {}}
	for m in Mats.meshes(src):   # bake the rest position into CUSTOM0 so wounds and rot follow the body
		var old: Mesh = m.mesh; var am := ArrayMesh.new()
		for s in old.get_surface_count():
			var a := old.surface_get_arrays(s); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var c := PackedFloat32Array(); c.resize(v.size() * 3)
			for i in v.size(): c[i * 3] = v[i].x; c[i * 3 + 1] = v[i].y; c[i * 3 + 2] = v[i].z
			a[Mesh.ARRAY_CUSTOM0] = c; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); am.surface_set_material(s, old.surface_get_material(s))
		out.mesh[str(src.get_path_to(m))] = am
	src.free(); lib[n] = out; return out

func setup(n: String, o := {}) -> void:
	id = n; var L := prepare(n); model = L.scene.instantiate(); add_child(model); model.rotation.y = PI
	skel = model.find_children("*", "Skeleton3D", true, false)[0]; ap = model.find_children("*", "AnimationPlayer", true, false)[0]; ap.playback_default_blend_time = .18
	var d: Dictionary = Data.ENEMIES.get(n, {}); var dog := n in ["pfennig", "truant"]
	for a in ap.get_animation_list():
		if a in ["idle", "walk", "run", "trot", "crawl", "stagger", "windup", "pray", "talk", "work", "air", "sit", "sleep", "sneak"]: ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	for m in Mats.meshes(model):
		m.mesh = L.mesh[str(model.get_path_to(m))]; m.extra_cull_margin = 1.5; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for s in m.mesh.get_surface_count():
			var sm := m.mesh.surface_get_material(s) as BaseMaterial3D; var mn := sm.resource_name if sm else "skin"; var k: int = 1 if mn.begins_with("cloth") else KIND.get(mn, 0); var x := ShaderMaterial.new()
			if mn == "glow": m.set_surface_override_material(s, Mats.emissive(o.get("eye", Color(1., .32, .06)), 6.)); continue
			x.shader = Mats.flesh; x.set_shader_parameter("noise_t", Mats.noise); x.set_shader_parameter("kind", k); var t: Texture2D = sm.albedo_texture if sm else null
			x.set_shader_parameter("use_tex", 1. if t else 0.); if t: x.set_shader_parameter("albedo_t", t)
			var tint: Color = d.get("tint", Color.WHITE)
			if mn == "gown": tint = d.get("gown", o.get("gown", Color(.12, .13, .17)))
			elif mn.begins_with("cloth"): tint = d.get("cloth", o.get("cloth", Color(.75, .72, .68)))
			elif mn == "leather": tint = Color(.10, .05, .03)
			elif mn == "wood": tint = Color(.16, .08, .04)
			elif mn == "hair": tint = Color(.5, .4, .35)
			x.set_shader_parameter("tint", tint); x.set_shader_parameter("desat", d.get("desat", o.get("desat", .35)) if mn != "eyes" else 0.); x.set_shader_parameter("blood", o.get("blood", .0 if mn in ["eyes", "teeth"] else (.42 if d else 0.))); x.set_shader_parameter("wetness", o.get("wet", .5 if d else .1)); x.set_shader_parameter("detail", 7. / maxf(1., (2. if n in ["visitor", "registrar"] else 1.)))
			if mn == "sac": x.set_shader_parameter("weak", 1.)
			m.set_surface_override_material(s, x); mats.append(x); smats[m.name] = x
	var big: float = {"visitor": 1.75, "registrar": 1.7, "dropsical": 1.35, "orderly": 1.15}.get(n, 1.)
	for c in (DOG if dog else HUMAN):
		var a := skel.find_bone(c[0]); if a < 0: continue
		caps.append([a, skel.find_bone(c[1]) if c[1] != "" else -1, c[2] * big, c[3], c[4]])
	if n == "visitor": caps.append([skel.find_bone("spine_02"), skel.find_bone("neck_01"), .36, "sacs", 2.2, Vector3(0, 0, -.42)])
	height = {"visitor": 3.4, "registrar": 4.2, "bedridden": .8, "pfennig": .8, "truant": .9, "usher": 2.3}.get(n, 1.8); radius = {"visitor": .7, "registrar": .8, "dropsical": .5}.get(n, .36)

func play(a: String, speed := 1., from := -1.) -> float:
	if not ap.has_animation(a): a = "attack" if a.begins_with("attack") else "idle"
	ap.play(a, .16, speed)
	if from >= 0: ap.seek(from)
	return ap.get_animation(a).length / speed
func bone_pos(b: int) -> Vector3: return skel.global_transform * skel.get_bone_global_pose(b).origin
const DOGB := {"spine_02": "spine_3", "spine_03": "spine_4", "spine_01": "hips", "neck_01": "spine_4", "hand_r": "nose", "hand_l": "nose"}
func fb(n: String) -> int: var b := skel.find_bone(n); return b if b >= 0 else skel.find_bone(DOGB.get(n, "hips"))
func joint(n: String) -> Vector3: var b := fb(n); return bone_pos(b) if b >= 0 else global_position + Vector3.UP
func par(k: String, v) -> void:
	for m in mats: m.set_shader_parameter(k, v)
## Ray against bone capsules. Returns {} or {t, pos, region, mul, bone}
func ray(o: Vector3, d: Vector3, far: float, fat := 0.) -> Dictionary:
	var c := global_position + Vector3.UP * height * .5; var tc := (c - o).dot(d)
	if tc < -2. or tc > far + 3. or (o + d * tc).distance_to(c) > height * .75 + 1.4: return {}
	var best := {}
	for k in caps:
		if severed.has(k[3]) and k[3] != "sacs": continue
		if k[3] == "sacs" and severed.has("sacs"): continue
		var a := bone_pos(k[0]); var b: Vector3
		if k[1] >= 0: b = bone_pos(k[1])
		else: b = a + (skel.global_basis * skel.get_bone_global_pose(k[0]).basis.y).normalized() * k[2] * 1.3
		if k.size() > 5: var off: Vector3 = -global_basis.z * k[5].z; a += off; b += off
		var pts := Geometry3D.get_closest_points_between_segments(o, o + d * far, a, b); var r: float = k[2] + fat
		if pts[0].distance_to(pts[1]) < r:
			var t := (pts[0] - o).dot(d) - sqrt(maxf(0., r * r - pts[0].distance_squared_to(pts[1])))
			if best.is_empty() or t < best.t: best = {"t": t, "pos": o + d * t, "region": k[3], "mul": k[4], "bone": k[0]}
	return best
func wound(p: Vector3, bone: int, r: float) -> void:
	if bone < 0: return
	var loc := skel.global_transform.affine_inverse() * p; var rest := skel.get_bone_global_rest(bone) * (skel.get_bone_global_pose(bone).affine_inverse() * loc)
	if wounds.size() >= 12: wounds.remove_at(0)
	wounds.append(Vector4(rest.x, rest.y, rest.z, r)); var a := wounds.duplicate(); a.resize(12); par("wounds", a); par("wound_n", wounds.size())
func sever(region: String) -> void:
	if severed.has(region): return
	severed[region] = true
	if region == "sacs":
		if smats.has("sacs"): smats.sacs.set_shader_parameter("dissolve", 1.)
		Fx.gibs(joint("spine_03"), 16, 7.); return
	var jn: String = JOINT.get(region, ""); var b := skel.find_bone(jn)
	if b < 0: return
	var p := bone_pos(b); wound(p, skel.get_bone_parent(b), .09 * maxf(1., height / 2.)); Fx.gibs(p, 9, 6.); Sfx.at("gib_%d" % (randi() % 4), p, 3.); Game.stat("sever")
func _process(_d: float) -> void:
	for r in severed:
		if JOINT.has(r): var b := skel.find_bone(JOINT[r]); if b >= 0: skel.set_bone_pose_scale(b, Vector3.ONE * .001)
