class_name Kit extends Node3D
## Builds rooms from code: walls with openings, profiled trims, doors, windows, fixtures and dressed props.
var st := {}                      # material -> SurfaceTool
var body: StaticBody3D
var shadow_lights := 0
var rng := RandomNumberGenerator.new()
var w := 14.0; var l := 22.0; var h := 5.0
var doors: Array[Door] = []
var exits: Array[Transform3D] = []
var spawns: Array[Vector3] = []
var anchors := {}
var M_WALL: Material; var M_FLOOR: Material; var M_CEIL: Material; var M_TRIM: Material; var M_WOOD: Material
var max_shadow := 5; var nav: NavigationRegion3D
func _ready() -> void:
	if nav: nav.bake_navigation_mesh(false)
static var bcache := {}

func _init(seed_ := 1) -> void:
	rng.seed = seed_; body = StaticBody3D.new(); body.collision_layer = 1; add_child(body); add_to_group("room")

func S(m: Material) -> SurfaceTool:
	if not st.has(m): st[m] = SurfaceTool.new(); st[m].begin(Mesh.PRIMITIVE_TRIANGLES)
	return st[m]

func quad(m: Material, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var s := S(m); var n := (c - a).cross(b - a).normalized()
	for p in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [c, Vector2(1, 1)], [a, Vector2(0, 0)], [c, Vector2(1, 1)], [d, Vector2(0, 1)]]:
		s.set_normal(n); s.set_uv(p[1]); s.add_vertex(p[0])

func box(m: Material, c: Vector3, z: Vector3, solid := true, rot := 0.0, bev := 0.0) -> void:
	var e := z * .5; var b := Basis(Vector3.UP, rot)
	var P := func(x: float, y: float, q: float) -> Vector3: return c + b * Vector3(x, y, q)
	if bev > 0.0 and minf(z.x, minf(z.y, z.z)) > bev * 2.2:
		var i := e - Vector3.ONE * bev
		for s: float in [-1., 1.]:
			var f := func(p: Array) -> void:
				if s > 0: quad(m, p[0], p[1], p[2], p[3])
				else: quad(m, p[3], p[2], p[1], p[0])
			f.call([P.call(-i.x, s * e.y, i.z), P.call(-i.x, s * e.y, -i.z), P.call(i.x, s * e.y, -i.z), P.call(i.x, s * e.y, i.z)])
			f.call([P.call(s * e.x, -i.y, i.z), P.call(s * e.x, i.y, i.z), P.call(s * e.x, i.y, -i.z), P.call(s * e.x, -i.y, -i.z)])
			f.call([P.call(-i.x, -i.y, s * e.z), P.call(-i.x, i.y, s * e.z), P.call(i.x, i.y, s * e.z), P.call(i.x, -i.y, s * e.z)])
			for t: float in [-1., 1.]:
				var g := func(p: Array) -> void:
					var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]); var mid: Vector3 = (p[0] + p[2]) * .5 - c
					if n.dot(mid) > 0: quad(m, p[0], p[1], p[2], p[3])
					else: quad(m, p[3], p[2], p[1], p[0])
				g.call([P.call(-i.x, s * e.y, t * i.z), P.call(i.x, s * e.y, t * i.z), P.call(i.x, s * i.y, t * e.z), P.call(-i.x, s * i.y, t * e.z)])
				g.call([P.call(s * e.x, t * i.y, -i.z), P.call(s * e.x, t * i.y, i.z), P.call(s * i.x, t * e.y, i.z), P.call(s * i.x, t * e.y, -i.z)])
				g.call([P.call(s * e.x, -i.y, t * i.z), P.call(s * e.x, i.y, t * i.z), P.call(s * i.x, i.y, t * e.z), P.call(s * i.x, -i.y, t * e.z)])
	else:
		quad(m, P.call(-e.x, e.y, e.z), P.call(-e.x, e.y, -e.z), P.call(e.x, e.y, -e.z), P.call(e.x, e.y, e.z))
		quad(m, P.call(-e.x, -e.y, -e.z), P.call(-e.x, -e.y, e.z), P.call(e.x, -e.y, e.z), P.call(e.x, -e.y, -e.z))
		quad(m, P.call(-e.x, -e.y, e.z), P.call(-e.x, e.y, e.z), P.call(e.x, e.y, e.z), P.call(e.x, -e.y, e.z))
		quad(m, P.call(e.x, -e.y, -e.z), P.call(e.x, e.y, -e.z), P.call(-e.x, e.y, -e.z), P.call(-e.x, -e.y, -e.z))
		quad(m, P.call(e.x, -e.y, e.z), P.call(e.x, e.y, e.z), P.call(e.x, e.y, -e.z), P.call(e.x, -e.y, -e.z))
		quad(m, P.call(-e.x, -e.y, -e.z), P.call(-e.x, e.y, -e.z), P.call(-e.x, e.y, e.z), P.call(-e.x, -e.y, e.z))
	if solid: collide(c, z, rot)

func collide(c: Vector3, z: Vector3, rot := 0.0) -> void:
	var cs := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = z; cs.shape = s; cs.position = c; cs.rotation.y = rot; body.add_child(cs)

## Sweep a 2D profile (x = out from the wall, y = up) along a to b; inward is the room side.
func sweep(m: Material, prof: Array, a: Vector3, b: Vector3, inward: Vector3) -> void:
	for i in prof.size() - 1:
		var p: Vector2 = prof[i]; var q: Vector2 = prof[i + 1]
		var v := [a + inward * p.x + Vector3.UP * p.y, b + inward * p.x + Vector3.UP * p.y, b + inward * q.x + Vector3.UP * q.y, a + inward * q.x + Vector3.UP * q.y]
		var n: Vector3 = (v[2] - v[0]).cross(v[1] - v[0]); var want := inward * absf(q.y - p.y) + Vector3.UP * signf(p.x - q.x) * absf(p.x - q.x)
		if n.dot(want) >= 0: quad(m, v[0], v[1], v[2], v[3])
		else: quad(m, v[3], v[2], v[1], v[0])

const CORNICE := [Vector2(0, -.42), Vector2(.03, -.42), Vector2(.05, -.36), Vector2(.05, -.30), Vector2(.10, -.24), Vector2(.17, -.12), Vector2(.19, -.10), Vector2(.19, -.05), Vector2(.25, -.02), Vector2(.25, 0)]
const SKIRT := [Vector2(0, .26), Vector2(.02, .25), Vector2(.035, .21), Vector2(.035, .03), Vector2(.05, .02), Vector2(.05, 0)]
const RAIL := [Vector2(0, 1.42), Vector2(.02, 1.42), Vector2(.045, 1.39), Vector2(.045, 1.36), Vector2(.02, 1.33), Vector2(0, 1.33)]

## Wall from a to b. openings: [centre along wall, width, height, sill]
func wall(a: Vector3, b: Vector3, openings := [], trims := true, m: Material = null, hh := 0.0) -> void:
	if m == null: m = M_WALL
	if hh == 0.0: hh = h
	var d := (b - a).normalized(); var L := a.distance_to(b); var inn := Vector3(-d.z, 0, d.x); var th := .4; var rot := atan2(-d.z, d.x)
	openings.sort_custom(func(x, y): return x[0] < y[0]); var at := 0.0
	var seg := func(s0: float, s1: float, y0: float, y1: float) -> void:
		if s1 - s0 > .01 and y1 - y0 > .01: box(m, a + d * (s0 + s1) * .5 - inn * th * .5 + Vector3.UP * (y0 + y1) * .5, Vector3(s1 - s0, y1 - y0, th), true, rot)
	for o in openings:
		seg.call(at, o[0] - o[1] * .5, 0., hh); seg.call(o[0] - o[1] * .5, o[0] + o[1] * .5, o[2] + o[3], hh); seg.call(o[0] - o[1] * .5, o[0] + o[1] * .5, 0., o[3])
		if trims: _run(a, d, inn, at, o[0] - o[1] * .5 - (.0 if o[3] > 0 else .14), true)
		if trims and o[3] > 1.4: _run(a, d, inn, o[0] - o[1] * .5, o[0] + o[1] * .5, true)
		at = o[0] + o[1] * .5 + (.0 if o[3] > 0 else .14)
		if o[3] == 0.0: at -= .14; seg.call(at, at, 0, 0); at += .14
	var tail := at
	if openings.size() and openings[-1][3] == 0.0: tail -= .14
	seg.call(tail, L, 0., hh)
	if trims: _run(a, d, inn, at, L, true); sweep(M_TRIM, _up(CORNICE, hh), a, b, inn)
func _up(p: Array, y: float) -> Array: return p.map(func(v): return v + Vector2(0, y))
func _run(a: Vector3, d: Vector3, inn: Vector3, s0: float, s1: float, rail: bool) -> void:
	if s1 - s0 < .05: return
	sweep(M_WOOD, SKIRT, a + d * s0, a + d * s1, inn)
	if rail: sweep(M_WOOD, RAIL, a + d * s0, a + d * s1, inn)

## A closed rectangular room; origin at the entrance threshold, running down -Z.
func shell(o_back := [], o_far := [], o_left := [], o_right := [], ceil_kind := "beams", trims := true) -> void:
	var x := w * .5
	box(M_FLOOR, Vector3(0, -.25, -l * .5), Vector3(w + .8, .5, l + .8))
	wall(Vector3(-x, 0, -l), Vector3(x, 0, -l), o_far, trims); wall(Vector3(x, 0, 0), Vector3(-x, 0, 0), o_back, trims)
	wall(Vector3(-x, 0, 0), Vector3(-x, 0, -l), o_left, trims); wall(Vector3(x, 0, -l), Vector3(x, 0, 0), o_right, trims)
	match ceil_kind:
		"beams":
			box(M_CEIL, Vector3(0, h + .2, -l * .5), Vector3(w + .8, .4, l + .8))
			var n := int(l / 3.6)
			for i in n: box(M_WOOD, Vector3(0, h - .16, -l * (i + .5) / n), Vector3(w, .32, .28), false, 0, .02)
		"coffer":
			box(M_CEIL, Vector3(0, h + .2, -l * .5), Vector3(w + .8, .4, l + .8))
			for i in int(l / 3.) + 1: box(M_TRIM, Vector3(0, h - .12, -l * i / int(l / 3.)), Vector3(w, .24, .3), false, 0, .03)
			for i in int(w / 3.) + 1: box(M_TRIM, Vector3(-x + w * i / int(w / 3.), h - .11, -l * .5), Vector3(.3, .22, l), false, 0, .03)
		"vault":
			var N := 14
			for i in N:
				var a0 := PI * i / N; var a1 := PI * (i + 1) / N; var rise := minf(w * .32, 3.2)
				quad(M_CEIL, Vector3(cos(a0) * x, h + sin(a0) * rise, 0), Vector3(cos(a0) * x, h + sin(a0) * rise, -l), Vector3(cos(a1) * x, h + sin(a1) * rise, -l), Vector3(cos(a1) * x, h + sin(a1) * rise, 0))
				for zz: float in [0., -l]:
					var p := [Vector3(cos(a0) * x, h + sin(a0) * rise, zz), Vector3(cos(a1) * x, h + sin(a1) * rise, zz), Vector3(cos(a1) * x, h, zz), Vector3(cos(a0) * x, h, zz)]
					if zz < 0: quad(M_WALL, p[0], p[1], p[2], p[3])
					else: quad(M_WALL, p[3], p[2], p[1], p[0])
			collide(Vector3(0, h + 3.4, -l * .5), Vector3(w, .3, l)); var n := int(l / 4.5)
			for i in n + 1:
				var z := -l * i / n
				for k in N:
					var a0 := PI * k / N; var a1 := PI * (k + 1) / N; var rise := minf(w * .32, 3.2); var q := Vector3((cos(a0) + cos(a1)) * .5 * x, h + (sin(a0) + sin(a1)) * .5 * rise, z)
					_rib(M_TRIM, Vector3(cos(a0) * x, h + sin(a0) * rise, z), Vector3(cos(a1) * x, h + sin(a1) * rise, z), q)
		"none": pass
	anchors.start = Vector3(0, .05, -1.6)
func _rib(m: Material, a: Vector3, b: Vector3, _q: Vector3) -> void:
	var c := Vector3(0, h, a.z); var ia := a + (c - a).normalized() * .22; var ib := b + (c - b).normalized() * .22; var z := Vector3(0, 0, .2)
	quad(m, ia + z, ia - z, ib - z, ib + z); quad(m, a + z, ia + z, ib + z, b + z); quad(m, b - z, ib - z, ia - z, a - z)

func column(p: Vector3, r := .28, hh := 0.0, m: Material = null) -> void:
	if hh == 0.0: hh = h
	if m == null: m = M_TRIM
	box(m, p + Vector3(0, .14, 0), Vector3(r * 3, .28, r * 3), false, 0, .03); box(m, p + Vector3(0, hh - .16, 0), Vector3(r * 3.1, .32, r * 3.1), false, 0, .04); box(m, p + Vector3(0, hh - .42, 0), Vector3(r * 2.5, .2, r * 2.5), false, 0, .04)
	var N := 16; var s := S(m)
	for i in N:
		var a := TAU * i / N; var b := TAU * (i + 1) / N; var A := Vector3(cos(a), 0, sin(a)); var B := Vector3(cos(b), 0, sin(b))
		for v in [[A, .28, 1.], [B, .28, 1.], [B, hh - .5, .84], [A, .28, 1.], [B, hh - .5, .84], [A, hh - .5, .84]]:
			s.set_normal(v[0]); s.set_uv(Vector2.ZERO); s.add_vertex(p + v[0] * r * v[2] + Vector3.UP * v[1])
	collide(p + Vector3.UP * hh * .5, Vector3(r * 2, hh, r * 2))

func window(p: Vector3, facing: Vector3, ww := 1.7, hh := 2.6, light := true, energy := 5.0, col := Color(.52, .66, 1.)) -> void:
	# p is the sill centre on the inner wall face
	var r := Vector3.UP.cross(facing).normalized(); var rot := atan2(-r.z, r.x); var c := p + Vector3.UP * hh * .5 - facing * .2
	for i in 4: box(M_WOOD, c + r * (i / 3. - .5) * (ww - .06), Vector3(.06 if i in [0, 3] else .035, hh, .08), false, rot)
	for i in 6: box(M_WOOD, c + Vector3.UP * (i / 5. - .5) * (hh - .06), Vector3(ww, .06 if i in [0, 5] else .035, .075), false, rot)
	box(M_TRIM, p + facing * .06 - Vector3.UP * .04, Vector3(ww + .3, .08, .28), false, rot, .015)
	for s: float in [-1., 1.]: box(M_TRIM, p + r * s * (ww * .5 + .07) + Vector3.UP * hh * .5 + facing * .02, Vector3(.14, hh + .1, .07), false, rot, .015)
	box(M_TRIM, p + Vector3.UP * (hh + .1) + facing * .03, Vector3(ww + .4, .2, .1), false, rot, .02)
	var g := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(ww, hh); g.mesh = q; g.position = c - facing * .02; g.basis = Basis(r, Vector3.UP, facing); g.material_override = frosted(col, 0.35 if light else .08); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
	collide(c, Vector3(ww, hh, .1), rot)
	if light:
		var s := SpotLight3D.new(); s.light_color = col; s.light_energy = energy; s.spot_range = 16; s.spot_angle = 24; s.spot_attenuation = .6; s.light_projector = load("res://assets/fx/window_cookie.png"); s.light_volumetric_fog_energy = 3.0; s.position = p + Vector3.UP * (hh + 1.6) - facing * 2.6
		add_child(s); s.look_at_from_position(s.position, p + facing * 3.4, Vector3.UP); _shadow(s)
func frosted(c: Color, e: float) -> ShaderMaterial:
	var k := "fr%s%s" % [c, e]
	if Mats.cache.has(k): return Mats.cache[k]
	var sh := Shader.new(); sh.code = "shader_type spatial; uniform sampler2D n:repeat_enable; uniform vec4 c:source_color; uniform float e; void fragment(){ vec2 g=fract(UV*vec2(3.0,5.0)); float ed=max(abs(g.x-.5),abs(g.y-.5))*2.0; float a=texture(n,UV*2.3).r; float b=texture(n,UV*9.0).g; float f=clamp(.42+.35*a+.25*b+smoothstep(.45,1.0,ed+.3*a)*.5,0.0,1.0); float dirt=smoothstep(.2,1.0,UV.y+.35*a); ALBEDO=mix(vec3(.05,.06,.075),vec3(.46,.50,.54),f*.6)*(1.0-.45*dirt); ROUGHNESS=mix(.35,.85,f); EMISSION=c.rgb*e*(.18+f*.62)*(1.0-.6*dirt); }"
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("n", Mats.noise); m.set_shader_parameter("c", c); m.set_shader_parameter("e", e); Mats.cache[k] = m
	return m

func _shadow(li: Light3D) -> void:
	if shadow_lights < max_shadow: li.shadow_enabled = true; li.shadow_bias = .04; li.shadow_blur = 1.3; shadow_lights += 1
	li.distance_fade_enabled = true; li.distance_fade_begin = 32; li.distance_fade_length = 8

func lamp(p: Vector3, col := Color(1., .74, .42), e := 3.0, rad := 9.0, fixture := "caged_hanging_light", flick := .1, drop := 0.0) -> OmniLight3D:
	if fixture != "":
		var f := Mats.prop(fixture); var b := Mats.bounds(f); f.position = p - Vector3(b.get_center().x, 0, b.get_center().z) + Vector3(0, -b.position.y - .05, 0); add_child(f)
		if drop > 0: box(Mats.simple(Color(.03, .03, .03)), p + Vector3(0, b.size.y + drop * .5 - .05, 0), Vector3(.012, drop, .012), false)
		for m in Mats.meshes(f): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var o := Flicker.new(); o.light_color = col; o.light_energy = e; o.base = e; o.amount = flick; o.omni_range = rad; o.omni_attenuation = 1.25; o.position = p + Vector3(0, -.06, 0); o.light_volumetric_fog_energy = 1.4; o.light_size = .05; add_child(o); _shadow(o)
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .035; sm.height = .07; s.mesh = sm; s.material_override = Mats.emissive(col, 9.); s.position = p + Vector3(0, .03, 0); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s); o.bulb = s
	return o

func prop(n: String, p: Vector3, rot := 0.0, sc := 1.0, solid := true, tilt := Vector3.ZERO) -> Node3D:
	var x := Mats.prop(n); x.name = n
	if not bcache.has(n): bcache[n] = Mats.bounds(x)
	var b: AABB = bcache[n]; x.scale = Vector3.ONE * sc; x.rotation = Vector3(tilt.x, rot, tilt.z); var c := b.get_center(); c.y = b.position.y if tilt == Vector3.ZERO else c.y
	x.position = p - x.basis * c; add_child(x)
	if tilt != Vector3.ZERO: x.position.y += absf(b.size.y * sc * .28)
	for m in Mats.meshes(x): m.visibility_range_end = 34.; m.lod_bias = .7
	if solid: collide(p + Vector3.UP * b.size.y * sc * .5, b.size * sc * Vector3(.92, 1, .92), rot)
	x.add_to_group("props"); return x
func on_wall(n: String, p: Vector3, facing: Vector3, sc := 1.0) -> Node3D:
	var x := prop(n, p, atan2(facing.x, facing.z), sc, false); var b: AABB = bcache[n]; x.position += facing * b.size.z * .5 * sc; return x

func stain(p: Vector3, size := 2.0, normal := Vector3.UP, kind := -1) -> void:
	Fx.decal(self, p, normal, "blood_%d" % (kind if kind >= 0 else rng.randi() % 4), size, false)
func gore_scatter(n: int) -> void:
	for i in n: stain(Vector3(rng.randf_range(-w, w) * .42, 0, -rng.randf_range(.1, .95) * l), rng.randf_range(1., 3.4))
	for i in n / 2 as int: var s := -1. if rng.randf() < .5 else 1.; stain(Vector3(s * w * .5, rng.randf_range(.8, 2.0), -rng.randf_range(.1, .9) * l), rng.randf_range(1.4, 2.6), Vector3(-s, 0, 0), rng.randi_range(4, 5))

func plaque(t: String, p: Vector3, facing: Vector3, size := Vector2(1.6, .36), fg := Color(.92, .9, .82), bg := Color(.07, .13, .22)) -> void:
	var r := Vector3.UP.cross(facing).normalized(); var rot := atan2(-r.z, r.x)
	var mb := Mats.simple(bg, .22, .1); box(Mats.simple(Color(.75, .72, .64), .3, .1), p, Vector3(size.x + .05, size.y + .05, .03), false, rot); box(mb, p + facing * .008, Vector3(size.x, size.y, .03), false, rot, .004)
	var tl := Label3D.new(); tl.text = t; tl.font = Data.f_sign; tl.font_size = 96; tl.pixel_size = size.y / 150.; tl.modulate = fg; tl.outline_size = 0; tl.shaded = true; tl.position = p + facing * .028; tl.basis = Basis(r, Vector3.UP, facing); tl.double_sided = false; add_child(tl)
	var ww := tl.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * tl.pixel_size
	if ww > size.x * .92: tl.pixel_size *= size.x * .92 / ww

func mist(density := .25, hh := 1.2, col := Color(.62, .68, .74), area := Vector3.ZERO) -> void:
	var f := FogVolume.new(); f.size = (Vector3(w, hh * 2, l) if area == Vector3.ZERO else area); f.position = Vector3(0, hh * .35, -l * .5)
	var sh := Shader.new(); sh.code = "shader_type fog; uniform sampler2D n:repeat_enable,filter_linear_mipmap; uniform float d; uniform vec4 c:source_color; void fog(){ vec2 p=WORLD_POSITION.xz; float a=texture(n,p*.045+vec2(TIME*.006,TIME*.004)).r; float b=texture(n,p*.11-vec2(TIME*.009,0)).g; float k=1.0-smoothstep(0.0,%.2f,WORLD_POSITION.y+(a-.5)*1.6); DENSITY=clamp(d*k*smoothstep(.28,.75,a*.65+b*.35),0.0,1.0); ALBEDO=c.rgb; }" % (hh + .4)
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("n", Mats.noise); m.set_shader_parameter("d", density); m.set_shader_parameter("c", col); f.material = m; add_child(f)

func door_far(x: float, tag := {}) -> Door:
	var d := Door.new(); d.tag = tag; d.position = Vector3(x, 0, -l + .02); add_child(d); d.build(self); doors.append(d); return d

func finish(do_nav := true) -> void:
	for m in st:
		var s: SurfaceTool = st[m]; s.index(); s.generate_tangents(); var mi := MeshInstance3D.new(); mi.mesh = s.commit(); mi.material_override = m; mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(mi)
	st.clear()
	if do_nav:
		var r := NavigationRegion3D.new(); var nm := NavigationMesh.new(); nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS; nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN; nm.geometry_source_group_name = "navsrc"; body.add_to_group("navsrc")
		nm.agent_radius = .5; nm.agent_height = 1.75; nm.cell_size = .25; nm.cell_height = .25; nm.agent_max_climb = .5; nm.filter_baking_aabb = AABB(Vector3(-w * .5 - 1, -1, -l - 1), Vector3(w + 2, 3.2, l + 2)); r.navigation_mesh = nm; add_child(r); self.nav = r
	for i in 40: spawns.append(Vector3(rng.randf_range(-.42, .42) * w, .1, -rng.randf_range(.35, .93) * l))
	collide(Vector3(0, h * .5, .7), Vector3(w, h, .3))

class Flicker extends OmniLight3D:
	var base := 3.; var amount := .1; var t := randf() * 50.; var bulb: Node3D; var dead := 0.; var dying := false
	func _process(d: float) -> void:
		t += d; var n := sin(t * 11.3) * sin(t * 7.1 + 1.) * sin(t * 2.7)
		if dead > 0.: dead -= d; light_energy = base * (.02 if fmod(t, .13) < .1 else .7); bulb.visible = light_energy > base * .3; return
		if bulb and not bulb.visible: bulb.visible = true
		if amount > .3 and randf() < d * .35: dead = randf_range(.08, .7)
		light_energy = base * (1. + n * amount)
