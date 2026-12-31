class_name Chambers
## Room templates for Circle I and the upper house. Each returns a finished Kit.
const LIMBO := ["waiting", "ward", "gallery", "baths", "records", "garden", "chapel", "refectory"]
const NAMES := {"waiting": "The Waiting Room", "ward": "The Long Ward", "gallery": "Hall of Benefactors", "baths": "Hydrotherapy", "records": "Unfiled Records", "garden": "The Winter Garden", "chapel": "Chapel of Ease", "refectory": "The Refectory", "court": "The Seventh Courtyard", "registry": "The Registry", "dispensary": "Dispensary Hatch", "jars": "Specimen Store"}

static func skin(k: Kit, wall: String, floor_: String, o := {}) -> void:
	k.M_FLOOR = Mats.surface(floor_, o.get("fs", .45), {"grime": o.get("fg", .7), "wet": o.get("wet", .55), "tint": o.get("ft", Color(.8, .8, .78)), "height": k.h, "rough_mul": o.get("fr", .85)})
	k.M_WALL = Mats.surface(wall, o.get("ws", .35), {"b": o.get("wb", "long_white_tiles"), "b_scale": o.get("wbs", .55), "band": o.get("band", 1.36), "decay": o.get("decay", .36), "grime": o.get("wg", .9), "wet": .3, "tint": o.get("wt", Color(.78, .80, .74)), "b_tint": o.get("wbt", Color(.72, .78, .74)), "height": k.h})
	k.M_CEIL = Mats.surface("damaged_plaster", .3, {"b": "cracked_concrete_wall", "decay": .3, "grime": 1.0, "tint": Color(.62, .61, .56), "height": 50.})
	k.M_TRIM = Mats.surface("worn_plaster_wall", .6, {"grime": .8, "tint": Color(.70, .68, .61), "height": 50.}); k.M_WOOD = Mats.surface("dark_wood", .8, {"grime": .4, "tint": Color(.62, .47, .38), "rough_mul": .7, "height": 50.})

static func far(k: Kit, tags: Array) -> Array:
	var o := []; var n := tags.size()
	for i in n: o.append([k.w * .5 + (i - (n - 1) * .5) * minf(4.2, (k.w - 2.) / maxf(n, 1)), Door.W, Door.H, 0.])
	return o
static func put_doors(k: Kit, tags: Array) -> void:
	var n := tags.size()
	for i in n: k.door_far((i - (n - 1) * .5) * minf(4.2, (k.w - 2.) / maxf(n, 1)), tags[i])
static func wins(k: Kit, n: int, ww := 1.7, hh := 2.6, sill := 1.5) -> Array:
	var o := []
	for i in n: o.append([k.l * (i + .5) / n, ww, hh, sill])
	return o
static func put_wins(k: Kit, side: float, n: int, lit := 3, ww := 1.7, hh := 2.6, sill := 1.5, e := 5.) -> void:
	# side -1 left wall, +1 right
	for i in n: k.window(Vector3(side * k.w * .5, sill, -k.l * (i + .5) / n), Vector3(-side, 0, 0), ww, hh, i % 2 == 0 and i / 2 < lit, e)

static func bench(k: Kit, p: Vector3, rot := 0., L := 3.0) -> void:
	for i in 5: k.box(k.M_WOOD, p + Basis(Vector3.UP, rot) * Vector3(0, .45, -.2 + i * .1), Vector3(L, .03, .085), false, rot, .008)
	for i in 3: k.box(k.M_WOOD, p + Basis(Vector3.UP, rot) * Vector3(0, .62 + i * .15, .28 + i * .02), Vector3(L, .10, .025), false, rot, .008)
	for s: float in [-1., 0., 1.]:
		var q := p + Basis(Vector3.UP, rot) * Vector3(s * (L * .5 - .15), 0, 0); k.box(Mats.pbr("rusty_metal_02", 1., Color(.35, .35, .35), .7), q + Basis(Vector3.UP, rot) * Vector3(0, .22, .02), Vector3(.05, .44, .44), false, rot, .01); k.box(Mats.pbr("rusty_metal_02", 1., Color(.35, .35, .35), .7), q + Basis(Vector3.UP, rot) * Vector3(0, .7, .29), Vector3(.05, .56, .04), false, rot, .01)
	k.collide(p + Vector3.UP * .32, Vector3(L, .64, .6), rot)

static func bed(k: Kit, p: Vector3, rot: float, occupied := false) -> void:
	k.prop("old_bed_frame", p, rot); var b := Basis(Vector3.UP, rot); var lin := Mats.surface("denim_fabric", 1.5, {"tint": Color(2.3, 1.55, 1.02), "grime": .75, "height": 90.})
	var bb: AABB = Kit.bcache["old_bed_frame"]; var L := maxf(bb.size.z, bb.size.x); var W := minf(bb.size.z, bb.size.x); var along := Vector3(0, 0, 1) if bb.size.z > bb.size.x else Vector3(1, 0, 0); var ac := Vector3(1, 0, 0) if bb.size.z > bb.size.x else Vector3(0, 0, 1)
	k.box(lin, p + b * (Vector3.UP * .5), b * Vector3.ZERO + (along * (L * .92) + ac * (W * .86) + Vector3.UP * .16), false, rot, .05); k.box(lin, p + b * (Vector3.UP * .62 + along * L * .34), along * .38 + ac * W * .62 + Vector3.UP * .11, false, rot, .045)
	if occupied:   # a sheeted shape
		for i in 5: k.box(lin, p + b * (Vector3.UP * (.64 + [.0, .05, .04, .02, .03][i]) + along * L * (.18 - i * .13)), along * L * .16 + ac * [.42, .46, .40, .32, .28][i] + Vector3.UP * [.2, .28, .24, .17, .2][i], false, rot + k.rng.randf_range(-.03, .03), .06)
		if k.rng.randf() < .7: k.stain(p + b * (Vector3.UP * .9 + along * .2), .8)

static func tub(k: Kit, p: Vector3, rot: float, fill: Color) -> void:
	var b := Basis(Vector3.UP, rot); var m := Mats.surface("marble_01", .8, {"grime": .8, "tint": Color(.85, .85, .8), "rough_mul": .45, "height": 90.}); var N := 24; var s := k.S(m)
	var prof := [[-.12, .12], [-.02, .2], [.03, .38], [.06, .55], [.10, .60], [.10, .635], [.03, .64], [-.02, .60], [-.05, .45], [-.12, .25], [-.36, .22]]; N = 36
	var pt := func(j: int, i: int) -> Vector3: var a := TAU * i / N; return Vector3(cos(a) * (.36 + prof[j][0]), prof[j][1], sin(a) * (.78 + prof[j][0]))
	var nm := func(j: int, i: int) -> Vector3: var u: Vector3 = pt.call(mini(j + 1, prof.size() - 1), i) - pt.call(maxi(j - 1, 0), i); var a := TAU * i / N; return (u.cross(Vector3(-sin(a) * .36, 0, cos(a) * .78)) * 1.).normalized()
	for j in prof.size() - 1:
		for i in N:
			for q in [[j, i], [j, i + 1], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j + 1, i]]: s.set_normal(b * nm.call(q[0], q[1])); s.set_uv(Vector2.ZERO); s.add_vertex(p + b * pt.call(q[0], q[1]))
	var w := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = .37; cy.bottom_radius = .37; cy.height = .01; w.mesh = cy; w.scale = Vector3(1, 1, 2.1); w.position = p + Vector3.UP * .5; w.rotation.y = rot; w.material_override = Mats.simple(fill, .03, .0); k.add_child(w)
	for x: float in [-.28, .28]:
		for z: float in [-.6, .6]: k.box(Mats.simple(Color(.3, .2, .1), .4, 1.), p + b * Vector3(x, .07, z), Vector3(.07, .14, .07), false, rot, .01)
	k.collide(p + Vector3.UP * .33, Vector3(.95, .66, 1.8), rot)

static func curtain(k: Kit, a: Vector3, b: Vector3, hh := 2.3) -> void:
	var m := Mats.surface("denim_fabric", 1.2, {"tint": Color(1.7, 1.32, .92), "grime": .9, "height": 90.}); var n := 30
	for i in n:
		var f := func(t: float) -> Vector3: return a.lerp(b, t) + (b - a).cross(Vector3.UP).normalized() * sin(t * 47.) * .07
		var p: Vector3 = f.call(float(i) / n); var q: Vector3 = f.call(float(i + 1) / n)
		k.quad(m, p + Vector3.UP * .12, p + Vector3.UP * hh, q + Vector3.UP * hh, q + Vector3.UP * .12); k.quad(m, q + Vector3.UP * .12, q + Vector3.UP * hh, p + Vector3.UP * hh, p + Vector3.UP * .12)
	k.box(Mats.simple(Color(.4, .4, .38), .3, 1.), (a + b) * .5 + Vector3.UP * (hh + .02), Vector3(a.distance_to(b), .025, .025), false, atan2(-(b - a).z, (b - a).x))

static func fir(k: Kit, p: Vector3, hh: float) -> void:
	var bark := Mats.pbr("dark_wood", .7, Color(.22, .17, .14), 0., 1.); var nd := Mats.simple(Color(.018, .030, .022), .95); var sn := Mats.surface("snow_02", .5, {"grime": 0., "rough_mul": .8, "tint": Color(.8, .86, .95)}); var r := k.rng
	k.box(bark, p + Vector3.UP * hh * .5, Vector3(hh * .022, hh, hh * .022), false, r.randf() * 3.)
	var tiers := int(hh * 2.0)
	for t in tiers:
		var u := float(t) / tiers; var y := hh * (.14 + .85 * u); var R := hh * .23 * (1. - u) * r.randf_range(.8, 1.15) + .15; var n := 9 - int(u * 4)
		for i in n:
			var a := TAU * i / n + t * 1.7 + r.randf() * .4; var d := Vector3(cos(a), 0, sin(a)); var sd := Vector3(-d.z, 0, d.x); var c := p + Vector3.UP * y; var tip := c + d * R - Vector3.UP * R * r.randf_range(.35, .6); var mid := c + d * R * .55 - Vector3.UP * R * .12; var ww := R * .28
			for up in 2:
				var m := (sn if up == 0 and r.randf() < .8 else nd); var o := Vector3.UP * (.05 if up == 0 else 0.)
				var L := [c + o, mid + sd * ww + o - Vector3.UP * ww * .4, tip + o, mid - sd * ww + o - Vector3.UP * ww * .4]
				if up == 0: k.quad(m, L[0], L[3], mid + o + Vector3.UP * .04, mid + o + Vector3.UP * .04); k.quad(m, L[0], mid + o + Vector3.UP * .05, L[2], L[1]); k.quad(m, L[0], L[3], L[2], mid + o + Vector3.UP * .05)
				else: k.quad(m, L[1], L[2], L[3], L[0])
	k.collide(p + Vector3.UP * 2., Vector3(.5, 4., .5))

static func make(id: String, seed_: int, tags := []) -> Kit:
	var k := Kit.new(seed_); var r := k.rng; k.name = id
	match id:
		"waiting":
			k.w = r.randf_range(13, 16); k.l = r.randf_range(22, 28); k.h = 5.6; skin(k, "worn_plaster_wall", "old_mosaic_floor", {"fs": .5})
			k.shell([], far(k, tags), wins(k, 4), [], "coffer"); put_wins(k, -1, 4, 2); put_doors(k, tags)
			for i in int(k.l / 3.4) - 1:
				for s: float in [-1., 1.]:
					if r.randf() < .82: bench(k, Vector3(s * k.w * .24, 0, -4. - i * 3.1), PI + r.randf_range(-.06, .06) * (6. if r.randf() < .15 else 1.), k.w * .30)
			for i in 3: k.on_wall("wall_clock", Vector3(k.w * .5, 3.2, -k.l * (.25 + i * .25)), Vector3(-1, 0, 0), 1.6)
			k.plaque("PLEASE WAIT TO BE FORGIVEN", Vector3(k.w * .5 - .02, 2.35, -k.l * .5), Vector3(-1, 0, 0), Vector2(5, .5)); k.prop("vintage_grandfather_clock_01", Vector3(-k.w * .5 + .4, 0, -k.l + 1.), PI * .5); k.prop("wheelchair_01", Vector3(r.randf_range(-2, 2), 0, -k.l * .6), r.randf() * 6.)
			for i in 2: k.lamp(Vector3(0, 3.6, -k.l * (.3 + i * .42)), Color(1., .76, .46), 4.2, 12., "Chandelier_02", .08, 1.0)
			k.mist(.13)
		"ward":
			k.w = 10.5; k.l = r.randf_range(26, 32); k.h = 4.8; skin(k, "damaged_plaster", "old_linoleum_flooring_01", {"fs": .4, "wt": Color(.70, .78, .72)})
			var n := int(k.l / 4.4); k.shell([], far(k, tags), wins(k, n), wins(k, n), "beams"); put_wins(k, -1, n, 2, 1.7, 2.6, 1.5, 7.); put_wins(k, 1, n, 0); put_doors(k, tags)
			for i in n:
				for s: float in [-1., 1.]:
					var z := -k.l * (i + .5) / n
					if z > -3.5 or z < -k.l + 3.: continue
					bed(k, Vector3(s * (k.w * .5 - 1.35), 0, z + 1.1), s * PI * .5, r.randf() < .45)
					if r.randf() < .5: curtain(k, Vector3(s * (k.w * .5 - .1), 0, z - .9), Vector3(s * (k.w * .5 - 2.4), 0, z - .9))
					if r.randf() < .6: k.prop("painted_wooden_nightstand", Vector3(s * (k.w * .5 - .4), 0, z + .1), -s * PI * .5)
			k.prop("wheelchair_01", Vector3(.8, 0, -k.l * .45), 2.2); k.prop("standing_chalkboard_01", Vector3(3.6, 0, -k.l + 2.2), -.5); k.prop("vintage_suitcase", Vector3(-.9, 0, -k.l * .3), .8); k.prop("vintage_crutches_01", Vector3(-1.2, 0, -k.l * .7), .6, 1., false)
			for i in 3: k.lamp(Vector3(0, 3.5, -k.l * (.18 + i * .32)), Color(.92, .86, .62), 3.4, 9.5, "hanging_industrial_lamp", .5 if i == 1 else .06, .9)
			k.mist(.10, .8)
		"gallery":
			k.w = 9.; k.l = r.randf_range(26, 30); k.h = 4.6; skin(k, "decrepit_wallpaper", "herringbone_parquet", {"fs": .5, "wb": "dark_wood", "wbs": .7, "wbt": Color(.42, .30, .24), "wt": Color(.62, .55, .48), "wet": .3, "decay": .2, "fr": .7})
			k.shell([], far(k, tags), [], wins(k, 3, 1.6, 2.4, 1.6), "vault"); put_wins(k, 1, 3, 2, 1.6, 2.4, 1.6, 8.); put_doors(k, tags)
			for i in 5:
				var z := -4. - i * (k.l - 8.) / 4.; var s := -1. if i % 2 == 0 else 1.
				k.box(k.M_TRIM, Vector3(s * (k.w * .5 - .75), .45, z), Vector3(.8, .9, .8), true, 0, .04); var st := k.prop(["marble_bust_01", "gothic_statue", "horse_statue_01", "marble_bust_01", "bull_head"][i], Vector3(s * (k.w * .5 - .75), .9, z), -s * PI * .5, 1.35 if i != 1 else 1., false); st.add_to_group("watchers")
				if r.randf() < .8: k.on_wall(["hanging_picture_frame_01", "fancy_picture_frame_01", "hanging_picture_frame_02"][i % 3], Vector3(-s * k.w * .5, 1.75, z), Vector3(s, 0, 0), 1.7)
			for i in 3: k.lamp(Vector3(0, 4.3, -k.l * (.2 + i * .3)), Color(1., .68, .36), 3.6, 9., "lantern_chandelier_01", .14, 1.1)
			k.mist(.12, .9)
		"baths":
			k.w = 13.; k.l = 21.; k.h = 5.2; skin(k, "dirty_tiles", "worn_tile_floor", {"ws": .5, "wb": "cracked_concrete_wall", "band": 0., "decay": .34, "wet": 1.0, "fs": .5, "wt": Color(.66, .80, .76), "fr": .5})
			k.shell([], far(k, tags), wins(k, 3, 1.4, 1.6, 2.6), [], "vault"); put_wins(k, -1, 3, 2, 1.4, 1.6, 2.6, 8.); put_doors(k, tags)
			for i in 4:
				for s: float in [-1., 1.]: tub(k, Vector3(s * 3.5, 0, -4.5 - i * 3.6), PI * .5 + r.randf_range(-.05, .05), [Color(.05, .07, .06), Color(.12, .008, .006), Color(.03, .035, .03)][r.randi() % 3])
			for s: float in [-1., 1.]:
				for i in 3: k.column(Vector3(s * 1.45, 0, -4. - i * 6.2), .2)
			for y in 3: k.box(Mats.pbr("rusty_metal_02", 1., Color(.6, .5, .45), .8), Vector3(k.w * .5 - .16, 2.2 + y * .28, -k.l * .5), Vector3(.12, .12, k.l - .5), false, 0, .02)
			for i in 2: k.lamp(Vector3(0, 3.7, -k.l * (.3 + i * .4)), Color(.70, .95, .82), 4.0, 11., "caged_hanging_light", .45 if i == 0 else .1, 1.6)
			k.mist(.34, 1.3, Color(.62, .74, .72))
		"records":
			k.w = 15.; k.l = 23.; k.h = 5.; skin(k, "painted_plaster_wall" if false else "worn_plaster_wall", "old_wooden_floor_01", {"fs": .5, "wt": Color(.62, .60, .50), "wb": "dark_wood", "wbt": Color(.5, .38, .3), "wet": .25})
			k.shell([], far(k, tags), [], [], "beams"); put_doors(k, tags)
			for i in 5:
				for j in 3:
					if r.randf() < .84: k.prop("wooden_bookshelf_worn", Vector3(-4.6 + j * 4.6 + r.randf_range(-.3, .3), 0, -4. - i * 3.5), r.randf_range(-.06, .06) + (PI if r.randf() < .5 else 0.), 1.25)
			for i in 26: k.box(Mats.surface("worn_plaster_wall", 2., {"tint": Color(.86, .80, .64), "grime": .4, "height": 90.}), Vector3(r.randf_range(-6.5, 6.5), .012 + i * .0004, -r.randf_range(2, k.l - 2)), Vector3(.21, .004, .3), false, r.randf() * 6.)
			k.prop("metal_office_desk", Vector3(4.6, 0, -k.l + 2.6), .3); k.prop("book_encyclopedia_set_01", Vector3(-5.8, 0, -2.4), 1.2, 1., false)
			for i in 3: k.lamp(Vector3([-3., 3.2, 0.][i], 3.2, -k.l * [.25, .5, .78][i]), Color(1., .66, .32), 3.8, 9., "hanging_industrial_lamp", [.06, .5, .1][i], 1.4)
			k.mist(.09)
		"garden":
			k.w = 17.; k.l = 24.; k.h = 6.; skin(k, "castle_brick_07", "monastery_stone_floor", {"ws": .4, "band": 0., "decay": 0., "wet": .8, "fs": .4, "wt": Color(.6, .62, .62)})
			k.shell([], far(k, tags), wins(k, 5, 2.6, 4.0, .9), wins(k, 5, 2.6, 4.0, .9), "none"); put_wins(k, -1, 5, 3, 2.6, 4.0, .9, 9.); put_wins(k, 1, 5, 0, 2.6, 4., .9); put_doors(k, tags)
			var iron := Mats.pbr("rusty_metal_02", .8, Color(.32, .36, .34), .8)
			for i in 9: for s: float in [-1., 1.]:
				var a := Vector3(s * k.w * .5, k.h, -k.l * i / 8.); var b := Vector3(0, k.h + 3.4, -k.l * i / 8.); k._rib(iron, a, b, a)
			for s: float in [-1., 1.]:
				var g := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(sqrt(pow(k.w * .5, 2) + 11.6), k.l); g.mesh = q; g.position = Vector3(s * k.w * .25, k.h + 1.7, -k.l * .5); g.basis = Basis(Vector3(s * -k.w * .5, 3.4, 0).normalized(), Vector3(0, 0, 1), Vector3(s * -k.w * .5, 3.4, 0).normalized().cross(Vector3(0, 0, 1))); var fm := k.frosted(Color(.42, .55, .85), .22).duplicate() as ShaderMaterial; var sh := (fm.shader as Shader).duplicate() as Shader; sh.code = sh.code.replace("shader_type spatial;", "shader_type spatial; render_mode cull_disabled;"); fm.shader = sh; g.material_override = fm; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; k.add_child(g)
			for i in 6:
				var p := Vector3((-1. if i % 2 else 1.) * r.randf_range(3.2, 5.5), 0, -4. - i * 2.9); k.box(k.M_TRIM, p + Vector3.UP * .28, Vector3(1.9, .56, 1.9), true, 0, .04); k.box(Mats.surface("snow_02", .6, {"grime": .6, "tint": Color(.5, .48, .45)}), p + Vector3.UP * .55, Vector3(1.7, .1, 1.7), false)
				k.prop(["dead_tree_trunk_02", "potted_plant_04", "tree_stump_01", "pine_roots", "dead_tree_trunk", "potted_plant_04"][i], p + Vector3.UP * .58, r.randf() * 6., [1., 1.6, 1., .7, .8, 1.5][i], false)
			k.prop("stone_fire_pit", Vector3(0, 0, -k.l * .5), 0., 1.3); k.lamp(Vector3(0, .75, -k.l * .5), Color(1., .45, .15), 5., 10., "", .5)
			k.lamp(Vector3(4, 4.4, -k.l + 3.), Color(1., .8, .5), 2.6, 8., "caged_hanging_light", .1, 1.4); k.mist(.2, 1.2); Fx.snow(k, Vector3(0, 8, -k.l * .5), Vector3(k.w * .5, .5, k.l * .5), 500)
		"chapel":
			k.w = 12.; k.l = 26.; k.h = 6.; skin(k, "castle_brick_07", "monastery_stone_floor", {"ws": .35, "band": 0., "decay": 0., "fs": .42, "wt": Color(.72, .69, .63), "wet": .5})
			k.shell([], far(k, tags), wins(k, 4, 1.3, 3.4, 2.0), wins(k, 4, 1.3, 3.4, 2.0), "vault"); put_wins(k, -1, 4, 2, 1.3, 3.4, 2., 10.); put_wins(k, 1, 4, 0, 1.3, 3.4, 2.); put_doors(k, tags)
			for i in 5: for s: float in [-1., 1.]: bench(k, Vector3(s * 2.9, 0, -4.4 - i * 2.8), PI, 3.6)
			for i in 4: for s: float in [-1., 1.]: k.column(Vector3(s * 5.3, 0, -3.2 - i * 6.2), .26)
			k.box(k.M_TRIM, Vector3(0, .5, -k.l + 3.6), Vector3(2.6, 1., .9), true, 0, .05)
			for i in 9: k.prop("brass_candleholders" if i % 3 == 0 else "wooden_candlestick", Vector3(-1.1 + i * .27, 1.0, -k.l + 3.6 + r.randf_range(-.2, .2)), r.randf() * 6., 1., false); Fx.candle(k, Vector3(-1.1 + i * .27, 1.38, -k.l + 3.6))
			k.lamp(Vector3(0, 1.9, -k.l + 4.), Color(1., .55, .22), 5., 11., "", .35); k.lamp(Vector3(0, 4.6, -8.), Color(1., .7, .4), 3.2, 11., "lantern_chandelier_01", .1, 2.)
			k.plaque("HE IS NOT IN", Vector3(0, 3.9, -k.l + .06), Vector3(0, 0, 1), Vector2(3., .4), Color(.8, .7, .5), Color(.1, .05, .03)); k.mist(.16)
		"refectory":
			k.w = 15.; k.l = 24.; k.h = 5.2; skin(k, "worn_plaster_wall", "herringbone_parquet", {"fs": .5, "wt": Color(.74, .64, .50), "wb": "dark_wood", "wbt": Color(.45, .33, .26), "wbs": .7, "decay": .3, "wet": .35})
			k.shell([], far(k, tags), [], wins(k, 4), "coffer"); put_wins(k, 1, 4, 2, 1.7, 2.6, 1.5, 6.); put_doors(k, tags)
			for i in 3: for s: float in [-1., 1.]:
				var p := Vector3(s * 3.4, 0, -5. - i * 5.6); k.prop("dining_table", p, r.randf_range(-.05, .05) + PI * .5, 1.25)
				for c in 3: for t: float in [-1., 1.]:
					if r.randf() < .7: k.prop("painted_wooden_chair_01", p + Vector3(t * 1.15 + r.randf_range(-.1, .1), 0, -1.1 + c * 1.1), t * PI * .5 + r.randf_range(-.4, .4), 1., false)
				k.prop("tea_set_01", p + Vector3(0, .95, r.randf_range(-.6, .6)), r.randf() * 6., 1., false)
			k.prop("GothicCabinet_01", Vector3(-k.w * .5 + .4, 0, -k.l * .5), PI * .5, 1.); k.prop("vintage_grandfather_clock_01", Vector3(-k.w * .5 + .4, 0, -4.), PI * .5)
			for i in 2: k.lamp(Vector3(0, 3.5, -k.l * (.28 + i * .42)), Color(1., .7, .38), 4.4, 12., "Chandelier_02", .1, .9)
			k.mist(.1)
		"dispensary":
			k.w = 9.; k.l = 13.; k.h = 4.2; skin(k, "worn_plaster_wall", "old_mosaic_floor", {"wt": Color(.72, .80, .74)}); k.shell([], far(k, tags), wins(k, 2), [], "beams"); put_wins(k, -1, 2, 1); put_doors(k, tags)
			k.box(k.M_WOOD, Vector3(k.w * .5 - .9, .55, -6.5), Vector3(.7, 1.1, 5.), true, 0, .03); k.prop("vintage_cabinet_01", Vector3(k.w * .5 - .3, 0, -4.4), -PI * .5); k.prop("chemistry_set", Vector3(k.w * .5 - .9, 1.1, -5.2), -PI * .5, 1., false); k.prop("medical_box", Vector3(k.w * .5 - .9, 1.1, -7.9), -1.2, 1., false); k.prop("vintage_microscope", Vector3(k.w * .5 - .9, 1.1, -8.4), -1.2, 1., false)
			k.plaque("DISPENSARY", Vector3(k.w * .5 - .03, 2.6, -6.5), Vector3(-1, 0, 0), Vector2(2.6, .45), Color(.93, .9, .8), Color(.06, .2, .14)); k.lamp(Vector3(1.6, 2.7, -6.5), Color(1., .8, .52), 4., 9., "hanging_industrial_lamp", .05, .9); k.anchors.shop = Vector3(k.w * .5 - 1.7, 0, -6.5); k.mist(.05)
		"jars":
			k.w = 10.; k.l = 16.; k.h = 4.; skin(k, "dirty_tiles", "worn_tile_floor", {"ws": .5, "band": 0., "wb": "cracked_concrete_wall", "decay": .3, "wet": .9, "wt": Color(.6, .72, .66)}); k.shell([], far(k, tags), [], [], "beams"); put_doors(k, tags)
			for s: float in [-1., 1.]:
				for i in 4: k.prop("worn_metal_rack", Vector3(s * (k.w * .5 - .5), 0, -3. - i * 3.1), s * -PI * .5, 1.1)
				for i in 16: Fx.jar(k, Vector3(s * (k.w * .5 - .5 + r.randf_range(-.1, .1)), [.55, 1.05, 1.55][i % 3], -2.2 - i * .75), r.randf_range(.7, 1.1), i % 5 == 0)
			k.anchors.jar = Vector3(0, 1.05, -k.l * .6); k.box(k.M_TRIM, Vector3(0, .5, -k.l * .6), Vector3(.8, 1., .8), true, 0, .04); k.lamp(Vector3(0, 3., -k.l * .28), Color(.6, .95, .8), 2.2, 7., "caged_hanging_light", .5, .5); k.mist(.2, 1., Color(.5, .7, .62))
		"court":
			k.w = 46.; k.l = 46.; k.h = 9.; k.M_FLOOR = Mats.surface("snow_02", .28, {"grime": .12, "tint": Color(.72, .79, .92), "rough_mul": .85, "b": "monastery_stone_floor", "decay": .26, "b_scale": .35}); k.M_WALL = Mats.surface("castle_brick_07", .3, {"grime": .6, "frost": .9, "tint": Color(.42, .44, .5), "height": 9.}); k.M_TRIM = Mats.surface("castle_brick_07", .5, {"frost": 1.3, "tint": Color(.5, .52, .58), "height": 90.}); k.M_WOOD = Mats.surface("dark_wood", .8, {"frost": .5, "tint": Color(.4, .34, .3)}); k.M_CEIL = k.M_TRIM
			k.box(k.M_FLOOR, Vector3(0, -.25, -k.l * .5), Vector3(k.w + 4, .5, k.l + 4)); var x := k.w * .5
			for ring in 3:   # Dante's castle: wall behind wall behind wall
				var o := ring * 7.; var hh := 7. + ring * 4.
				k.wall(Vector3(-x - o, 0, -k.l - o), Vector3(x + o, 0, -k.l - o), far(k, tags) if ring == 0 else [], false, k.M_WALL, hh); k.wall(Vector3(x + o, 0, o), Vector3(-x - o, 0, o), [], false, k.M_WALL, hh); k.wall(Vector3(-x - o, 0, o), Vector3(-x - o, 0, -k.l - o), [], false, k.M_WALL, hh); k.wall(Vector3(x + o, 0, -k.l - o), Vector3(x + o, 0, o), [], false, k.M_WALL, hh)
				for i in int((k.w + o * 2) / 1.6):
					if i % 2: k.box(k.M_TRIM, Vector3(-x - o + i * 1.6, hh + .5, -k.l - o - .2), Vector3(1.1, 1., .5), false); k.box(k.M_TRIM, Vector3(-x - o - .2, hh + .5, o - i * 1.6), Vector3(.5, 1., 1.1), false); k.box(k.M_TRIM, Vector3(x + o + .2, hh + .5, o - i * 1.6), Vector3(.5, 1., 1.1), false)
				if ring: for c in [Vector3(-x - o, 0, -k.l - o), Vector3(x + o, 0, -k.l - o)]: k.box(k.M_WALL, c + Vector3.UP * (hh + 5) * .5, Vector3(5, hh + 5, 5), false)
			put_doors(k, tags)
			for i in 15:
				var a := TAU * i / 15. + r.randf() * .3; var R := r.randf_range(13, 21); fir(k, Vector3(cos(a) * R, 0, -k.l * .5 + sin(a) * R), r.randf_range(5, 9))
			for i in 7: var a := TAU * i / 7.; k.prop(["boulder_01", "rock_07", "gothic_statue"][i % 3], Vector3(cos(a) * 9., 0, -k.l * .5 + sin(a) * 9.), a, [1., 2., 1.5][i % 3])
			for i in 5: bed(k, Vector3(r.randf_range(-10, 10), 0, -k.l * .5 + r.randf_range(-10, 10)), r.randf() * 6., r.randf() < .5)
			var m := DirectionalLight3D.new(); m.light_color = Color(.55, .68, 1.); m.light_energy = .55; m.rotation = Vector3(-.62, .7, 0); m.shadow_enabled = true; m.directional_shadow_max_distance = 60; m.light_volumetric_fog_energy = 1.6; m.light_angular_distance = 1.; k.add_child(m)
			for s: float in [-1., 1.]: k.lamp(Vector3(s * 5., 3.1, -k.l + .6), Color(1., .55, .22), 5., 13., "wooden_lantern_01", .3); k.lamp(Vector3(s * 12., 2.2, -k.l * .5), Color(1., .5, .2), 4., 11., "wooden_lantern_01", .35)
			k.mist(.20, 1.6, Color(.55, .64, .8)); Fx.snow(k, Vector3(0, 12, -k.l * .5), Vector3(24, .5, 24), 2600); k.anchors.center = Vector3(0, 0, -k.l * .55)
		"registry":
			k.w = 32.; k.l = 42.; k.h = 10.; skin(k, "castle_brick_07", "marble_01", {"ws": .3, "band": 0., "decay": 0., "fs": .3, "wet": .7, "wt": Color(.58, .55, .5), "ft": Color(.42, .40, .38), "fr": .6})
			k.shell([], far(k, tags), wins(k, 5, 2., 5., 3.6), wins(k, 5, 2., 5., 3.6), "vault"); put_wins(k, -1, 5, 3, 2., 5., 3.6, 14.); put_wins(k, 1, 5, 0, 2., 5., 3.6); put_doors(k, tags)
			for i in 5: for s: float in [-1., 1.]: k.column(Vector3(s * 9.5, 0, -5. - i * 7.6), .55)
			k.box(k.M_TRIM, Vector3(0, .15, -k.l + 6.), Vector3(12, .3, 6), true, 0, .05); k.anchors.desk = Vector3(0, .3, -k.l + 8.); k.anchors.center = Vector3(0, 0, -k.l * .5)
			var pap := Mats.surface("worn_plaster_wall", 2., {"tint": Color(.86, .80, .64), "grime": .4, "height": 90.})
			for i in 150: var p := Vector3(r.randf_range(-14, 14), r.randf_range(5., 11.), -r.randf_range(2, 40)); k.box(pap, p, Vector3(.16, .26, .004), false, r.randf() * 6.); k.box(Mats.simple(Color(.05, .04, .03)), p + Vector3.UP * 1.6, Vector3(.004, 3., .004), false)
			for i in 14: var s := -1. if i % 2 else 1.; k.prop("wooden_bookshelf_worn", Vector3(s * 14.6, 0, -4. - (i / 2) * 5.2), -s * PI * .5, 1.7)
			for i in 4: k.lamp(Vector3([-5., 5., -5., 5.][i], 5.6, [-10., -10., -26., -26.][i]), Color(1., .58, .26), 6., 15., "Chandelier_02", .15, 5.)
			var ds := SpotLight3D.new(); ds.light_color = Color(1., .74, .44); ds.light_energy = 16.; ds.spot_range = 20.; ds.spot_angle = 30.; ds.light_volumetric_fog_energy = 1.6; k.add_child(ds); ds.look_at_from_position(Vector3(0, 9.4, -k.l + 13.), Vector3(0, 1.4, -k.l + 6.2), Vector3.UP); k._shadow(ds)
			for s: float in [-1., 1.]: k.box(k.M_WOOD, Vector3(s * 3.1, .95, -k.l + 8.4), Vector3(3.4, 1.3, .8), true, 0, .04); k.lamp(Vector3(s * 4.2, 2.2, -k.l + 8.2), Color(1., .56, .22), 4., 9., "", .25); for i in 5: k.prop("wooden_candlestick", Vector3(s * (3.6 + i * .28), 1.6, -k.l + 8.4), 0., 1., false); Fx.candle(k, Vector3(s * (3.6 + i * .28), 1.98, -k.l + 8.4))
			k.mist(.15, 1.4, Color(.66, .58, .48))
	if not (id in ["court"]): k.gore_scatter({"ward": 9, "baths": 8, "refectory": 8, "dispensary": 1, "registry": 10}.get(id, 6))
	if not (id in ["court"]): Fx.dust(k, Vector3(k.w, k.h, k.l))
	k.finish(); return k
