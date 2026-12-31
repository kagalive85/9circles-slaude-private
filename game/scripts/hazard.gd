class_name Hazard extends Node3D
## Telegraphed area attacks. ring: marked circle, then a blow. wave: expanding ring to jump or dash. pool: lingering harm.
var mode := "ring"; var r := 2.; var t := 0.; var total := 1.; var dmg := 20.; var spd := 9.; var col := Color(1., .2, .06); var hit := false; var dec: Decal; var ringm: MeshInstance3D; var tick := 0.; var snd := "slam"
static var tex: GradientTexture2D
static func ring(p: Vector3, rad: float, delay: float, dm: float, c := Color(1., .2, .06), s := "slam") -> Hazard: return _mk("ring", p, rad, delay, dm, c, s)
static func wave(p: Vector3, rad: float, dm: float, speed := 10., c := Color(1., .3, .1)) -> Hazard: var h := _mk("wave", p, .5, rad / speed, dm, c, ""); h.spd = speed; return h
static func pool(p: Vector3, rad: float, time: float, dm: float, c := Color(.55, .8, .6)) -> Hazard: return _mk("pool", p, rad, time, dm, c, "")
static func _mk(m: String, p: Vector3, rad: float, tm: float, dm: float, c: Color, s: String) -> Hazard:
	var h := Hazard.new(); h.mode = m; h.r = rad; h.total = tm; h.t = tm; h.dmg = dm; h.col = c; h.snd = s; h.position = Vector3(p.x, maxf(p.y, 0.) + .05, p.z); Fx.world.add_child(h); return h
func _ready() -> void:
	if tex == null:
		tex = GradientTexture2D.new(); tex.fill = GradientTexture2D.FILL_RADIAL; tex.fill_from = Vector2(.5, .5); tex.fill_to = Vector2(1., .5); tex.width = 256; tex.height = 256
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, .12)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.80, Color(1, 1, 1, .22)); g.add_point(.92, Color(1, 1, 1, 1)); g.add_point(.97, Color(1, 1, 1, .9)); tex.gradient = g
	if mode == "wave":
		ringm = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = .93; tm.outer_radius = 1.; tm.rings = 64; tm.ring_segments = 8; ringm.mesh = tm; ringm.material_override = Mats.emissive(col, 5.); ringm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ringm.position.y = .18; add_child(ringm)
	else: dec = Decal.new(); dec.texture_albedo = tex; dec.texture_emission = tex; dec.modulate = col; dec.emission_energy = 3.; dec.albedo_mix = .4; dec.size = Vector3(r * 2, 1.4, r * 2); dec.cull_mask = 1; add_child(dec)
func _flat() -> float: var p := Game.player.global_position - global_position; return Vector2(p.x, p.z).length()
func _physics_process(d: float) -> void:
	t -= d; var pl := Game.player
	match mode:
		"ring":
			var u := 1. - t / total; dec.size = Vector3(r * 2, 1.4, r * 2) * Vector3(lerpf(.5, 1., minf(1., u * 2.)), 1, lerpf(.5, 1., minf(1., u * 2.))); dec.emission_energy = 1.5 + 8. * u * u * (1. if fmod(t, .16) > .06 else .5)
			if t <= 0.:
				if _flat() < r and pl.global_position.y < 1.4: pl.hurt(dmg, global_position)
				if snd != "": Sfx.at(snd, global_position, 0.)
				Fx.shake(clampf(1. - _flat() / 14., 0, 1) * .4); Fx.burst(global_position + Vector3.UP * .3, col, r * .35); queue_free()
		"wave":
			r += spd * d; ringm.scale = Vector3(r, 2.2, r)
			if not hit and absf(_flat() - r) < .55 and pl.global_position.y < .45: hit = true; pl.hurt(dmg, global_position)
			if t <= 0.: queue_free()
		"pool":
			tick -= d; dec.emission_energy = .8 * minf(1., t); dec.modulate.a = minf(1., t)
			if tick <= 0. and _flat() < r and pl.global_position.y < .5: tick = .5; pl.hurt(dmg * .5, global_position)
			if t <= 0.: queue_free()
