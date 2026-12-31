extends Node
## Shared materials and cached asset loading.
var cache := {}
var noise: Texture2D
var surf: Shader
var flesh: Shader

func _enter_tree() -> void:
	noise = load("res://assets/fx/noise.png"); surf = load("res://shaders/surface.gdshader"); flesh = load("res://shaders/flesh.gdshader")

func tex(set_name: String, k: String) -> Texture2D:
	return load("res://assets/tex/%s/%s.jpg" % [set_name, k])

## o: tint, b (second set), b_scale, band, decay, grime, wet, rough_mul, metal_mul, nrm, height, frost
func surface(a: String, scale := .4, o := {}) -> ShaderMaterial:
	var key := "s%s%s%s" % [a, scale, o]
	if cache.has(key): return cache[key]
	var m := ShaderMaterial.new(); m.shader = surf
	m.set_shader_parameter("noise_t", noise)
	var b: String = o.get("b", a)
	for p in [["a", a], ["b", b]]:
		m.set_shader_parameter(p[0] + "_col", tex(p[1], "albedo")); m.set_shader_parameter(p[0] + "_nrm", tex(p[1], "normal")); m.set_shader_parameter(p[0] + "_arm", tex(p[1], "arm"))
	m.set_shader_parameter("a_scale", scale); m.set_shader_parameter("b_scale", o.get("b_scale", scale))
	for k in o:
		if k != "b" and k != "b_scale": m.set_shader_parameter(k, o[k])
	cache[key] = m
	return m

func emissive(c: Color, e: float) -> StandardMaterial3D:
	var key := "e%s%s" % [c, e]
	if cache.has(key): return cache[key]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	cache[key] = m
	return m

func simple(c: Color, rough := .5, metal := 0.) -> StandardMaterial3D:
	var key := "c%s%s%s" % [c, rough, metal]
	if cache.has(key): return cache[key]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	cache[key] = m
	return m

func pbr(set_name: String, uv: float, tint := Color.WHITE, metal := 0., rough := 1., tri := true) -> StandardMaterial3D:
	var key := "p%s%s%s%s%s%s" % [set_name, uv, tint, metal, rough, tri]
	if cache.has(key): return cache[key]
	var m := StandardMaterial3D.new(); m.albedo_texture = tex(set_name, "albedo"); m.albedo_color = tint; m.normal_enabled = true; m.normal_texture = tex(set_name, "normal")
	m.roughness_texture = tex(set_name, "arm"); m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN; m.roughness = rough; m.metallic = metal
	m.uv1_triplanar = tri; m.uv1_scale = Vector3.ONE * uv
	cache[key] = m
	return m

func glass(c := Color(.55, .65, .75, .25)) -> StandardMaterial3D:
	var m := simple(c, .08, .0); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func prop(n: String) -> Node3D:
	var p := "res://assets/props/%s/%s.gltf" % [n, n]
	if not ResourceLoader.exists(p): push_warning("missing prop " + n); return Node3D.new()
	return (load(p) as PackedScene).instantiate()

static func meshes(n: Node, out: Array[MeshInstance3D] = []) -> Array[MeshInstance3D]:
	if n is MeshInstance3D: out.append(n)
	for c in n.get_children(): meshes(c, out)
	return out

static func bounds(n: Node3D) -> AABB:
	var box := AABB(); var first := true
	for m in meshes(n):
		var x := Transform3D.IDENTITY; var p: Node = m
		while p != n and p is Node3D: x = (p as Node3D).transform * x; p = p.get_parent()
		var b := x * m.get_aabb()
		box = b if first else box.merge(b); first = false
	return box
