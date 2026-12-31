extends Node
## Particles, decals, gore, light flashes, the lens and camera trauma.
var lens: ColorRect; var lens_mat: ShaderMaterial; var world: Node3D
var hurt := 0.0; var trauma := 0.0; var decals: Array[Node] = []; var pm := {}
var time_t := 0.0; var fade_tw: Tween; var fade_v := 1.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var cl := CanvasLayer.new(); cl.layer = 1; add_child(cl); lens = ColorRect.new(); lens.set_anchors_preset(Control.PRESET_FULL_RECT); lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lens_mat = ShaderMaterial.new(); lens_mat.shader = load("res://shaders/screen.gdshader"); lens_mat.set_shader_parameter("noise_t", Mats.noise); lens.material = lens_mat; cl.add_child(lens)
func _process(d: float) -> void:
	hurt = move_toward(hurt, 0., d * 1.3); trauma = move_toward(trauma, 0., d * 1.5)
	lens_mat.set_shader_parameter("hurt", hurt); lens_mat.set_shader_parameter("fade", fade_v)
	if time_t > 0.: time_t -= d / maxf(Engine.time_scale, .01); if time_t <= 0.: Engine.time_scale = 1.
func expire(n: Node, s: float) -> void:
	if n.is_inside_tree(): var tw := n.create_tween(); tw.tween_interval(s); tw.tween_callback(n.queue_free)
	else: n.ready.connect(func(): expire(n, s), CONNECT_ONE_SHOT)
func lens_set(k: String, v) -> void: lens_mat.set_shader_parameter(k, v)
func fade(to: float, t := .8, c := Color.BLACK) -> Signal:
	if fade_tw: fade_tw.kill()
	lens_set("fade_col", c); fade_tw = create_tween(); fade_tw.tween_property(self, "fade_v", to, t); return fade_tw.finished
func shake(a: float) -> void: trauma = minf(1., trauma + a * Game.opt.shake)
func slowmo(s: float, t: float) -> void: Engine.time_scale = s; time_t = t

func decal(parent: Node, p: Vector3, n: Vector3, t: String, size := 1., pool := true) -> void:
	var d := Decal.new(); d.texture_albedo = load("res://assets/fx/%s.png" % t)
	if t.begins_with("blood"): d.texture_normal = load("res://assets/fx/%s_n.png" % t); var o := _orm(); d.texture_orm = o; d.albedo_mix = .96
	d.size = Vector3(size, .5, size); var up := n.normalized(); var f := Vector3.FORWARD if absf(up.y) > .9 else Vector3.UP; var x := f.cross(up).normalized(); d.basis = Basis(x, up, x.cross(up)); d.position = p; d.cull_mask = 1
	d.distance_fade_enabled = true; d.distance_fade_begin = 22; d.distance_fade_length = 6; d.upper_fade = .1; d.lower_fade = .1
	parent.add_child(d)
	if absf(up.y) > .9: d.rotate_object_local(Vector3.UP, randf() * TAU)
	if pool:
		decals.append(d)
		if decals.size() > 70:
			var q = decals.pop_front()
			if is_instance_valid(q): q.queue_free()
var _o: Texture2D
func _orm() -> Texture2D:
	if _o == null: var im := Image.create(4, 4, false, Image.FORMAT_RGB8); im.fill(Color(1, .16, 0)); _o = ImageTexture.create_from_image(im)
	return _o

func _mat(t: String, add: bool, c: Color, lit := false, e := 1.0) -> StandardMaterial3D:
	var k := "%s%s%s%s%s" % [t, add, c, lit, e]
	if pm.has(k): return pm[k]
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = load("res://assets/fx/%s.png" % t); m.albedo_color = c; m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true
	if add: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if not lit: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c.r * e, c.g * e, c.b * e, c.a); m.proximity_fade_enabled = t.begins_with("smoke"); m.proximity_fade_distance = .6; m.disable_receive_shadows = not lit
	pm[k] = m; return m
## o: n, life, speed, spread, grav, size, end, damp, box, once, stretch
func emit(parent: Node, p: Vector3, dir: Vector3, mat: Material, o := {}) -> GPUParticles3D:
	var g := GPUParticles3D.new(); g.amount = maxi(1, int(o.get("n", 16) * Game.opt.particles)); g.lifetime = o.get("life", .8); g.one_shot = o.get("once", true); g.explosiveness = .95 if g.one_shot else 0.; g.randomness = .5
	var m := ParticleProcessMaterial.new(); m.direction = dir; m.spread = o.get("spread", 35.); var s: float = o.get("speed", 3.); m.initial_velocity_min = s * .35; m.initial_velocity_max = s; m.gravity = Vector3(0, o.get("grav", -9.), 0); m.damping_min = o.get("damp", 0.); m.damping_max = m.damping_min * 1.5
	m.angle_min = -180; m.angle_max = 180; m.scale_min = .5; m.scale_max = 1.3; var c := Curve.new(); c.add_point(Vector2(0, o.get("start", 1.))); c.add_point(Vector2(1, o.get("end", .0))); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
	var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(.7, Color(1, 1, 1, .8)); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt
	if o.has("box"): m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = o.box
	if o.has("turb"): m.turbulence_enabled = true; m.turbulence_noise_strength = o.turb; m.turbulence_noise_scale = 3.
	g.process_material = m; var q := QuadMesh.new(); var z: float = o.get("size", .1); q.size = Vector2(z, z * o.get("stretch", 1.)); q.material = mat; g.draw_pass_1 = q
	if o.has("stretch"): m.particle_flag_align_y = true; g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	g.position = p; g.visibility_aabb = AABB(Vector3.ONE * -12, Vector3.ONE * 24); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(g); g.emitting = true
	if g.one_shot: expire(g, g.lifetime * 1.4)
	return g
func flash(p: Vector3, c: Color, e: float, r := 6., t := .09) -> void:
	if not world: return
	var o := OmniLight3D.new(); o.light_color = c; o.light_energy = e * (1. if Game.opt.flash else .35); o.omni_range = r; o.position = p; world.add_child(o); var tw := o.create_tween(); tw.tween_property(o, "light_energy", 0., t); tw.tween_callback(o.queue_free)

func blood(p: Vector3, n: Vector3, big := false) -> void:
	emit(world, p, n, _mat("smoke_0", false, Color(.16, .006, .004, .85), true), {"n": 26 if big else 10, "speed": 5. if big else 3., "size": .34 if big else .2, "end": 2.2, "start": .5, "life": .6, "grav": -5., "damp": 3.})
	emit(world, p, n, _mat("dot", false, Color(.13, .004, .003, 1.), true), {"n": 40 if big else 14, "speed": 8. if big else 5., "size": .028, "stretch": 3., "life": .8, "end": .6, "spread": 55.})
	var sp := world.get_world_3d().direct_space_state
	for i in (4 if big else 1):
		var d := (n * -1. + Vector3(randf_range(-.8, .8), randf_range(-.9, .3), randf_range(-.8, .8))).normalized(); var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + d * 3.6, 1))
		if h: decal(world, h.position, h.normal, "blood_%d" % (randi() % 4 if h.normal.y > .5 else randi_range(3, 5)), randf_range(.7, 2.0) * (1.4 if big else .8))
func impact(p: Vector3, n: Vector3) -> void:
	decal(world, p, n, "hole_%d" % (randi() % 2), .16); emit(world, p, n, _mat("smoke_1", false, Color(.5, .47, .42, .5), true), {"n": 6, "speed": 1.6, "size": .3, "end": 2.6, "start": .4, "life": .9, "grav": .3, "damp": 2.}); emit(world, p, n, _mat("dot", true, Color(1., .6, .25), false, 5.), {"n": 7, "speed": 7., "size": .014, "stretch": 5., "life": .35, "spread": 50.}); emit(world, p, n, _mat("dot", false, Color(.4, .38, .34), true), {"n": 8, "speed": 4., "size": .025, "life": .7, "end": .8})
	Sfx.at("stone_%d" % (randi() % 4), p, -6.)
func gibs(p: Vector3, n: int, force := 5.) -> void:
	blood(p, Vector3.UP, true)
	for i in int(n * minf(1., Game.opt.particles)):
		var b := RigidBody3D.new(); b.collision_layer = 0; b.collision_mask = 1; var m := MeshInstance3D.new(); var s := SphereMesh.new(); var z := randf_range(.03, .085); s.radius = z; s.height = z * 2; s.radial_segments = 8; s.rings = 5; m.mesh = s; m.scale = Vector3(randf_range(.6, 1.7), randf_range(.5, 1.), 1); m.material_override = _meat(i % 4 == 0); var c := CollisionShape3D.new(); var q := SphereShape3D.new(); q.radius = z * .8; c.shape = q
		b.add_child(m); b.add_child(c); b.position = p + Vector3(randf_range(-.15, .15), randf_range(-.1, .2), randf_range(-.15, .15)); world.add_child(b); b.linear_velocity = Vector3(randf_range(-1, 1), randf_range(.3, 1.4), randf_range(-1, 1)) * force; b.angular_velocity = Vector3(randf(), randf(), randf()) * 14.
		expire(b, randf_range(5, 9))
func _meat(bone := false) -> StandardMaterial3D: return Mats.simple(Color(.5, .42, .3) if bone else Color(.24, .02, .016), .4 if bone else .16)
func muzzle(parent: Node3D, p: Vector3, c := Color(1., .72, .4), s := .3) -> void:
	emit(parent, p, Vector3.FORWARD, _mat("muzzle", true, c, false, 6.), {"n": 2, "speed": .2, "size": s, "life": .055, "end": 1.1, "grav": 0.}); emit(parent, p, Vector3.FORWARD, _mat("dot", true, Color(1., .6, .25), false, 5.), {"n": 7, "speed": 6., "size": .006, "stretch": 6., "life": .2, "spread": 16.})
func smoke(p: Vector3, dir: Vector3, s := .35, n := 5) -> void: emit(world, p, dir, _mat("smoke_2", false, Color(.62, .6, .58, .16), true), {"n": n, "speed": 1.3, "size": s, "start": .35, "end": 2.6, "life": 1.5, "grav": .35, "damp": 1.4, "spread": 14.})
func burst(p: Vector3, c: Color, s := 1.) -> void:
	emit(world, p, Vector3.UP, _mat("glow", true, c, false, 4.), {"n": 14, "speed": 5. * s, "size": .5 * s, "life": .4, "spread": 180., "grav": 0., "damp": 6.}); emit(world, p, Vector3.UP, _mat("smoke_1", false, Color(.2, .18, .17, .5), true), {"n": 16, "speed": 3. * s, "size": 1.1 * s, "start": .4, "end": 2.4, "life": 1.7, "spread": 180., "grav": .6, "damp": 2.5}); emit(world, p, Vector3.UP, _mat("dot", true, Color(1., .5, .18), false, 6.), {"n": 40, "speed": 10. * s, "size": .02, "stretch": 5., "life": .9, "spread": 180.}); flash(p, c, 14. * s, 11. * s, .35)
func slam(p: Vector3, r: float, c: Color) -> void:   # ground blow: dust thrown outwards, a few sparks, a brief light
	emit(world, p, Vector3.UP, _mat("smoke_1", false, Color(.30, .27, .24, .42), true), {"n": 18, "speed": r * 1.7, "size": .7, "start": .4, "end": 2.2, "life": 1.1, "spread": 88., "grav": .5, "damp": 4.}); emit(world, p, Vector3.UP, _mat("dot", true, c, false, 4.), {"n": 26, "speed": 7., "size": .022, "stretch": 4., "life": .7, "spread": 70.}); flash(p + Vector3.UP * .4, c, 3.5, r * 2.2, .22)
func fire(parent: Node3D, p: Vector3, s := 1., life := -1.) -> GPUParticles3D:
	var g := emit(parent, p, Vector3.UP, _mat("smoke_0", true, Color(1., .36, .09, .55), false, 3.2), {"n": 22, "once": false, "speed": 1.5 * s, "size": .5 * s, "start": .9, "life": .75, "grav": 1.5, "spread": 14., "box": Vector3(.22, .05, .22) * s})
	if life > 0: expire(g, life)
	return g
func arc(a: Vector3, b: Vector3, c := Color(.55, .8, 1.)) -> void:
	var im := ImmediateMesh.new(); var m := MeshInstance3D.new(); m.mesh = im; m.material_override = Mats.emissive(c, 12.); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(m); var s := (b - a).cross(Vector3.UP).normalized()
	for j in 3:
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := maxi(6, int(a.distance_to(b) * 3)); var ww := .012 if j == 0 else .005
		for i in n + 1: var t := float(i) / n; var p := a.lerp(b, t) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * .16 * sin(t * PI) * (1. + j); im.surface_set_normal(Vector3.UP); im.surface_add_vertex(p + s * ww); im.surface_set_normal(Vector3.UP); im.surface_add_vertex(p - s * ww + Vector3.UP * ww)
		im.surface_end()
	flash(b, c, 6., 6., .12); expire(m, .07)
func tracer(a: Vector3, b: Vector3) -> void:
	if a.distance_to(b) < 3.: return
	var m := MeshInstance3D.new(); var x := BoxMesh.new(); x.size = Vector3(.008, .008, minf(5., a.distance_to(b) * .5)); m.mesh = x; m.material_override = Mats.emissive(Color(1., .75, .45), 5.); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; world.add_child(m); m.look_at_from_position(a.lerp(b, .3), b, Vector3.UP if absf((b - a).normalized().y) < .98 else Vector3.RIGHT); var tw := m.create_tween(); tw.tween_property(m, "position", b, a.distance_to(b) / 260.); tw.tween_callback(m.queue_free)
func dust(parent: Node3D, z: Vector3) -> void: emit(parent, Vector3(0, z.y * .4, -z.z * .5), Vector3.UP, _mat("dot", false, Color(.9, .85, .75, .35), true), {"n": 260, "once": false, "speed": .07, "spread": 180., "size": .014, "life": 14., "grav": -.004, "end": 1., "box": Vector3(z.x * .5, z.y * .4, z.z * .5), "turb": .08}).visibility_aabb = AABB(-z, z * 2)
func snow(parent: Node3D, p: Vector3, ext: Vector3, n: int) -> void:
	var g := emit(parent, p, Vector3(.3, -1, .1), _mat("dot", false, Color(.85, .9, 1., .85), true), {"n": n, "once": false, "speed": 1.6, "spread": 20., "size": .035, "life": 9., "grav": -.12, "end": 1., "box": ext, "turb": .35}); g.visibility_aabb = AABB(Vector3(-ext.x, -16, -ext.z) * 1.3, Vector3(ext.x * 2, 20, ext.z * 2) * 1.3); g.preprocess = 9.
func candle(parent: Node3D, p: Vector3) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(.07, .15); m.mesh = q; var t := _mat("glow", true, Color(1., .55, .2), false, 3.).duplicate(); t.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; m.material_override = t; m.position = p; parent.add_child(m)
func jar(parent: Node3D, p: Vector3, s := 1., glow := false, c := Color(.35, .9, .7)) -> Node3D:
	var n := Node3D.new(); n.position = p; n.scale = Vector3.ONE * s; parent.add_child(n)
	for i in 3:
		var m := MeshInstance3D.new(); var y := CylinderMesh.new(); y.top_radius = [.11, .09, .115][i]; y.bottom_radius = [.11, .1, .115][i]; y.height = [.34, .28, .03][i]; y.radial_segments = 20; m.mesh = y; m.position.y = [.17, .15, .35][i]; m.material_override = [Mats.glass(Color(.6, .75, .7, .18)), (Mats.emissive(c * .5, 1.6) if glow else Mats.simple(Color(.10, .13, .07), .1)), Mats.simple(Color(.4, .28, .1), .35, 1.)][i]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(m)
	if glow: var l := OmniLight3D.new(); l.light_color = c; l.light_energy = .7; l.omni_range = 2.4; l.position.y = .2; n.add_child(l)
	return n
