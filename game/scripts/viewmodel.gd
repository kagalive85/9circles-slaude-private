class_name Viewmodel extends Node3D
## First-person hands and weapons. Everything is procedural: springs, reload choreography, moving parts.
var player: Player; var slots: Array[String] = []; var idx := 0; var cur := ""; var ammo := {}; var stock := {}; var guns := {}; var W := {}
var rig: Node3D; var gun: Node3D; var hr: Node3D; var hl: Node3D; var hands := {}; var lantern: Node3D; var saw: Node3D
var cd := 0.; var reloading := 0.; var rl_total := 1.; var aiming := false; var sway := Vector2.ZERO; var sw := Vector2.ZERO; var kp := Vector3.ZERO; var kr := Vector3.ZERO; var kpv := Vector3.ZERO; var krv := Vector3.ZERO; var draw_t := 0.; var spin := 0.; var melee_t := 0.; var drink_t := 0.; var trig := false; var shots := 0; var parts := {}; var rest := {}; var fired := 0.; var rl_marks: Array = []; var swap_to := -1; var hum: AudioStreamPlayer
const VS := .42   # drawn small and close so that it never clips through walls
# hip position, aim position, right hand [pos, rot], left hand [pose, pos, rot] or lamp
const POSE := {
	"pistol": {"hip": Vector3(.17, -.17, -.40), "ads": Vector3(0, -.085, -.36), "r": [Vector3(.012, -.035, .015), Vector3(.42, .38, 0)], "l": []},
	"widow": {"hip": Vector3(.17, -.19, -.42), "ads": Vector3(0, -.1, -.38), "r": [Vector3(.012, -.03, .03), Vector3(.42, .38, 0)], "l": []},
	"lancet": {"hip": Vector3(.17, -.20, -.40), "ads": Vector3(.05, -.14, -.36), "r": [Vector3(.012, -.045, .02), Vector3(.42, .38, 0)], "l": []},
	"censer": {"hip": Vector3(.18, -.20, -.40), "ads": Vector3(0, -.12, -.36), "r": [Vector3(.012, -.035, .045), Vector3(.42, .38, 0)], "l": []},
	"absolution": {"hip": Vector3(.15, -.17, -.34), "ads": Vector3(0, -.074, -.28), "r": [Vector3(.014, -.022, .09), Vector3(.42, .38, 0)], "l": ["support", Vector3(-.012, -.022, -.17), Vector3(.05, -.35, 1.25)]},
	"prayerwheel": {"hip": Vector3(.15, -.17, -.33), "ads": Vector3(0, -.09, -.24), "r": [Vector3(.014, -.022, .08), Vector3(.42, .38, 0)], "l": ["support", Vector3(-.012, -.028, -.13), Vector3(.05, -.35, 1.25)]},
	"rifle": {"hip": Vector3(.15, -.165, -.25), "ads": Vector3(0, -.101, -.20), "r": [Vector3(.014, -.02, .03), Vector3(.42, .38, 0)], "l": ["support", Vector3(-.012, -.02, -.25), Vector3(.05, -.35, 1.25)]}}
func _ready() -> void:
	scale = Vector3.ONE * VS; rig = Node3D.new(); add_child(rig)
	for n in ["hand_r_grip", "hand_l_support", "hand_l_lamp", "hand_l_grip"]:
		var h: Node3D = load("res://assets/weapons/%s.glb" % n).instantiate(); hands[n] = h; rig.add_child(h); h.visible = false; dress(h)
	hr = hands.hand_r_grip; lantern = Mats.prop("Lantern_01"); var b := Mats.bounds(lantern); var s := .26 / b.size.y; lantern.scale = Vector3.ONE * s; lantern.position = Vector3(-.0, -b.end.y * s - .01, -.02) - Vector3(b.get_center().x, 0, b.get_center().z) * s; hands.hand_l_lamp.add_child(lantern)
	var gl := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .022; sm.height = .06; gl.mesh = sm; gl.material_override = Mats.emissive(Color(1., .55, .2), 7.); gl.position = Vector3(0, -.165, -.02); gl.name = "flame"; hands.hand_l_lamp.add_child(gl)
	saw = load("res://assets/weapons/bonesaw.glb").instantiate(); dress(saw); rig.add_child(saw); saw.visible = false
	for q in [[Vector3(-.5, .45, .1), Color(1., .78, .52), .6], [Vector3(.6, .5, -.9), Color(.55, .70, 1.), .6]]:   # a key and a rim that touch only the hands and guns
		var l := OmniLight3D.new(); l.position = q[0]; l.light_color = q[1]; l.light_energy = q[2]; l.omni_range = 2.; l.light_cull_mask = 2; l.light_volumetric_fog_energy = 0.; add_child(l)
	hum = AudioStreamPlayer.new(); hum.bus = "SFX"; add_child(hum)
static func dress(n: Node) -> void:
	for m in Mats.meshes(n):
		m.layers = 3; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.extra_cull_margin = 1.
		for s in m.mesh.get_surface_count():
			var o := m.mesh.surface_get_material(s); var k := o.resource_name if o else ""; var x: Material = null
			match k:
				"steel": x = Mats.pbr("metal_plate", 5., Color(.30, .30, .31), .95, .75)
				"bluing": x = Mats.pbr("metal_plate", 5., Color(.10, .11, .14), .95, .6)
				"brass": x = Mats.pbr("metal_plate", 4., Color(.72, .48, .19), .95, .65)
				"copper": x = Mats.pbr("metal_plate", 4., Color(.70, .33, .18), .95, .65)
				"wood": x = Mats.pbr("dark_wood", 3.5, Color(.75, .52, .40), 0., .62)
				"leather": x = Mats.pbr("fabric_leather_02", 7., Color(.30, .20, .15), 0., .85)
				"cloth": x = Mats.pbr("denim_fabric", 5., Color(.21, .155, .12), 0., 1.)
				"ivory": x = Mats.pbr("marble_01", 3., Color(.80, .70, .52), 0., .6)
				"rubber": x = Mats.simple(Color(.03, .03, .03), .7)
				"glass": x = Mats.glass(Color(.6, .8, .95, .16))
				"glow": x = Mats.emissive(Color(.45, .75, 1.), 5.)
			if x: m.set_surface_override_material(s, x)
static func build_gun(id: String) -> Node3D:
	var md: String = Data.WEAPONS[id].model; var g := Node3D.new()
	if md.begins_with("props:"):
		var p := Mats.prop(md.substr(6)); g.add_child(p)
		for x in p.find_children("*", "Node3D", true, false):   # the scans ship with spare parts laid out beside them
			var nm := String(x.name)
			if nm.ends_with("_b") or nm.ends_with("empty") or "bullet" in nm or nm.ends_with("scope"): x.visible = false
			if nm.ends_with("magazine_loaded"): x.position = Vector3(-.004, 0, 0)
		for m in Mats.meshes(p): m.layers = 3; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 1.
		if id == "pistol": p.rotation.y = GUNROT.pistol; p.position = GUNPOS.pistol
		else: p.rotation.y = GUNROT.rifle; p.position = GUNPOS.rifle
	else: var p: Node3D = load("res://assets/weapons/%s.glb" % md).instantiate(); dress(p); g.add_child(p)
	return g
const GUNROT := {"pistol": PI * .5, "rifle": PI * .5}
const GUNPOS := {"pistol": Vector3(0, .012, -.02), "rifle": Vector3(0, .02, -.36)}
func load_out() -> void:
	for g in guns.values(): g.queue_free()
	guns.clear(); slots.clear(); ammo.clear(); stock.clear()
	for w in Game.save.load: slots.append(w)
	for w in slots:
		var d: Dictionary = Data.WEAPONS[w]; ammo[w] = d.mag; stock[w] = d.reserve if d.reserve < 0 else int(d.reserve * (1.5 if Game.tier("armoury") >= 2 else 1.)); var g := build_gun(w); rig.add_child(g); g.visible = false; guns[w] = g
	idx = 0; equip(mini(1, slots.size() - 1))
func equip(i: int) -> void:
	if slots.is_empty(): return
	idx = posmod(i, slots.size()); cur = slots[idx]; W = Data.WEAPONS[cur]; reloading = 0.; aiming = false; draw_t = .32; cd = maxf(cd, .25); spin = 0.
	for k in guns: guns[k].visible = k == cur
	gun = guns[cur]; parts.clear(); rest.clear()
	for m in gun.find_children("*", "Node3D", true, false): parts[String(m.name)] = m; rest[String(m.name)] = m.transform
	for k in hands: hands[k].visible = false
	hr.visible = true; var P: Dictionary = POSE[cur]; hl = hands.hand_l_support if P.l.size() else hands.hand_l_lamp; hl.visible = true; Sfx.ui("cock", -10., 1.2)
func kick(p: Vector3, r: Vector3) -> void: kpv += p * 60.; krv += r * 60.
func busy() -> bool: return reloading > 0. or melee_t > 0. or drink_t > 0. or draw_t > .15
func tmul() -> float: return 1. + .12 * int(Game.save.temper.get(cur, 0))
func _unhandled_input(e: InputEvent) -> void:
	if not player.ctl(): return
	for i in 3: if e.is_action_pressed("w%d" % (i + 1)) and i < slots.size() and i != idx: equip(i)
	if e.is_action_pressed("next"): equip(idx + 1)
	if e.is_action_pressed("prev"): equip(idx - 1)
	if e.is_action_pressed("reload"): reload()
	if e.is_action_pressed("melee"): melee()
func reload() -> void:
	if cur == "" or reloading > 0. or melee_t > 0. or ammo[cur] >= W.mag or stock[cur] == 0: return
	rl_total = W.reload / (1. + .2 * Game.aff("psalm")); reloading = rl_total; aiming = false; rl_marks = [["break_open" if cur in ["absolution", "censer", "widow"] else "mag_out", .15], ["shell_in" if cur in ["absolution", "censer", "widow"] else "mag_in", .55], ["bolt" if cur == "rifle" else "cock", .82]]
	if Game.lie(1) and randf() < .15: Sfx.say("w_7")
	if Game.aff("conduct"):
		for x in get_tree().get_nodes_in_group("enemies"):
			if x.global_position.distance_to(player.global_position) < 5.: Fx.arc(global_position, x.global_position + Vector3.UP); x.hurt(30. * Game.aff("conduct") * (1. - float(ammo[cur]) / W.mag), {"type": "Galvanic", "pos": x.global_position + Vector3.UP, "dir": Vector3.UP, "stagger": 2.})
func grant(f: float) -> void:
	for w in slots:
		var d: Dictionary = Data.WEAPONS[w]
		if d.reserve > 0: stock[w] = mini(int(d.reserve * 2), stock[w] + ceili(d.reserve * f))
func melee() -> void:
	if melee_t > 0. or drink_t > 0.: return
	melee_t = .55; reloading = 0.; Sfx.ui("melee_swing"); await get_tree().create_timer(.16).timeout; var o := player.cam.global_position; var f := -player.cam.global_basis.z
	for e in get_tree().get_nodes_in_group("enemies"):
		var h: Dictionary = {}
		for a: float in [0., .22, -.22]: if h.is_empty(): h = e.creature.ray(o, f.rotated(Vector3.UP, a), 2.7, .25)
		if h.size(): e.hurt(42. * Game.dmg_mul("Lead"), {"type": "Lead", "pos": h.pos, "dir": f, "region": h.region, "bone": h.bone, "stagger": 2.2, "melee": true}); Fx.shake(.2); Fx.slowmo(.2, .05); kick(Vector3(0, 0, .02), Vector3.ZERO)
func rite() -> void: melee_t = .6; Sfx.ui("melee_swing", 0., .8)
func drink() -> void: drink_t = .9
func grenade() -> void:
	if Game.run.get("nades", 0) < 1: return
	Game.run.nades -= 1; var b := Bomb.new(); b.velocity = -player.cam.global_basis.z * 15. + Vector3.UP * 3. + player.velocity * .4; b.position = player.cam.global_position - player.cam.global_basis.z * .5; b.stick = true; Fx.world.add_child(b); kick(Vector3(0, -.05, -.05), Vector3(-.2, 0, 0)); Sfx.ui("dash", -8., 1.3)
func fire(alt := false) -> void:
	if ammo[cur] < 1: Sfx.ui("dry", -4.); cd = .25; reload(); return
	var both: bool = alt and W.alt == "both" and ammo[cur] >= 2; var n := 2 if both else 1; var last: bool = ammo[cur] == n; ammo[cur] -= n; shots += 1; fired = 1.; cd = 60. / W.rpm / (1. + .12 * Game.aff("tremor")) * (.42 if alt and W.alt == "fan" else 1.)
	Sfx.ui("%s_%d" % [W.sound, randi() % 3], (-2. if W.kind != "arc" else -9.) + (2. if both else 0.), .9 if both else 1.)
	var r: float = W.recoil * (1.5 if both else 1.) * (.6 if aiming else 1.); player.recoil += Vector2(randf_range(-.0035, .0035) * r, .0062 * r); kick(Vector3(0, .004 * r, .010 * r), Vector3(.022 * r, randf_range(-.006, .006) * r, randf_range(-.01, .01) * r)); Fx.shake(.018 * r); spin += 1.
	var mz := gun.global_transform * (Vector3(0, .03 + (.02 if cur in ["pistol", "rifle"] else 0.), -W.len)); var c := Color(.55, .75, 1.) if W.kind == "arc" else Color(1., .68, .36)
	if W.kind != "arc": Fx.muzzle(gun, Vector3(0, .035, -W.len - .02), c, .16 + .02 * r); Fx.flash(player.cam.global_position - player.cam.global_basis.z * .7, c, 3. + r * .55, 10., .07); Fx.smoke(mz, -player.cam.global_basis.z, .1 + .02 * r, 3)
	var o := player.cam.global_position; var f := -player.cam.global_basis.z; var dm: float = W.dmg * tmul() * Game.dmg_mul(W.type) * (3. if last and Game.aff("hollow") else 1.)
	match W.kind:
		"lob": var b := Bomb.new(); b.dmg = dm; b.radius = W.radius; b.burn = true; b.velocity = f * 27. + Vector3.UP * 2.2; b.position = o + f * .6; Fx.world.add_child(b)
		"arc": _arc(o, f, mz, dm * (3.5 if alt and W.alt == "discharge" else 1.), W.chain + (2 if alt else 0))
		_:
			var sp: float = deg_to_rad(W.spread * (.35 if aiming and W.pellets == 1 else 1.) * (2.6 if alt and W.alt == "fan" else 1.)) * (1. + Vector2(player.velocity.x, player.velocity.z).length() * .04)
			for i in W.pellets * n:
				var a := randf() * TAU; var q := sqrt(randf()) * sp; var dir := (f + player.cam.global_basis.x * cos(a) * tan(q) + player.cam.global_basis.y * sin(a) * tan(q)).normalized(); _bullet(o, dir, mz, dm, i == 0 or i % 4 == 0, W.get("pierce", 1))
	if ammo[cur] == 0 and stock[cur] != 0: get_tree().create_timer(.3).timeout.connect(func(): if ammo.get(cur, 1) == 0: reload())
func _bullet(o: Vector3, d: Vector3, mz: Vector3, dm: float, tr: bool, pierce: int) -> void:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 90., 1)); var far: float = o.distance_to(h.position) if h else 90.; var L := []
	for e in get_tree().get_nodes_in_group("enemies"):
		var x: Dictionary = e.creature.ray(o, d, far)
		if x.size(): x["e"] = e; L.append(x)
	L.sort_custom(func(a, b): return a.t < b.t); var end: Vector3 = h.position if h else o + d * 60.
	for i in mini(pierce, L.size()):
		var x: Dictionary = L[i]; strike(x.e, dm * (1. if i == 0 else .6), x, d)
		if i == pierce - 1: end = x.pos
	if tr: Fx.tracer(mz, end)
	if h and L.size() < pierce: Fx.impact(h.position, h.normal)
func strike(e: Enemy, dm: float, x: Dictionary, d: Vector3) -> void:
	var crit: bool = x.region in ["head", "sacs"]; var m := 1.
	if crit: m = (W.get("crit", 1.8) if x.region == "head" else 2.) + .25 * Game.aff("tooth") + Game.worn("crit") + (.15 if Game.run.get("soul", "") == "tau" else 0.)
	elif x.region != "torso": m = .85
	var alive := e.hp > 0.; e.hurt(dm * m, {"type": W.type, "pos": x.pos, "dir": d, "region": x.region, "bone": x.bone, "stagger": W.get("stagger", 1.), "crit": crit, "gun": cur}); hit_fx(e, alive, crit)
	if Game.aff("ricochet"):
		for o in get_tree().get_nodes_in_group("enemies"):
			if o != e and o.global_position.distance_to(e.global_position) < 7.: Fx.tracer(x.pos, o.global_position + Vector3.UP); o.hurt(dm * .4 * Game.aff("ricochet"), {"type": W.type, "pos": o.global_position + Vector3.UP, "dir": Vector3.UP}); break
	if Game.aff("static") and shots % 6 == 0:
		var n := 0
		for o in get_tree().get_nodes_in_group("enemies"):
			if o != e and n < 2 and o.global_position.distance_to(e.global_position) < 8.: n += 1; Fx.arc(x.pos, o.global_position + Vector3.UP); o.hurt(24. * Game.aff("static"), {"type": "Galvanic", "pos": o.global_position + Vector3.UP, "dir": Vector3.UP})
func hit_fx(e: Enemy, alive: bool, crit: bool) -> void:
	var k := alive and e.hp <= 0.; player.hit_landed.emit(k, crit)
	if k and crit: player.heal(4. * Game.aff("transfuse"))
	if k and randf() < .2 * Game.aff("magpie"): ammo[cur] = mini(W.mag, ammo[cur] + 3)
func _arc(o: Vector3, f: Vector3, mz: Vector3, dm: float, ch: int) -> void:
	var best: Enemy = null; var bs := .90
	for e in get_tree().get_nodes_in_group("enemies"):
		var v: Vector3 = e.creature.joint("spine_02") - o; var s := v.normalized().dot(f)
		if v.length() < W.range and s > bs and e.sees(o): bs = s; best = e
	if best == null:
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + f * 7., 1)); Fx.arc(mz, h.position if h else o + f * 5. + Vector3(randf(), randf(), randf()) * .6); return
	var from := mz; var seen := []; var t := best
	for i in ch:
		var p := t.creature.joint("spine_02"); Fx.arc(from, p); var al := t.hp > 0.; t.hurt(dm * pow(.75, i), {"type": "Galvanic", "pos": p, "dir": f, "region": "torso", "bone": t.creature.fb("spine_02"), "stagger": .5, "soft": true}); hit_fx(t, al, false); seen.append(t); from = p; var nx: Enemy = null; var nd := 6.5
		for e in get_tree().get_nodes_in_group("enemies"): var q: float = e.global_position.distance_to(t.global_position); if not (e in seen) and q < nd: nd = q; nx = e
		if nx == null: break
		t = nx
func _process(d: float) -> void:
	if gun == null: return
	cd -= d; draw_t = maxf(0., draw_t - d); melee_t = maxf(0., melee_t - d); drink_t = maxf(0., drink_t - d); fired = move_toward(fired, 0., d * 7.)
	var ok := player.ctl() and draw_t < .1 and melee_t <= 0. and drink_t <= 0.
	aiming = ok and reloading <= 0. and Input.is_action_pressed("aim") and W.alt == "focus"
	if ok and reloading <= 0. and cd <= 0.:
		if Input.is_action_pressed("fire") and (W.auto or not trig): trig = true; fire()
		elif Input.is_action_pressed("aim") and W.alt != "focus" and (W.alt != "both" or not trig): trig = true; fire(true)
	if not Input.is_action_pressed("fire") and not (Input.is_action_pressed("aim") and W.alt == "both"): trig = false
	if reloading > 0.:
		reloading -= d; var u := 1. - reloading / rl_total
		while rl_marks.size() and u > rl_marks[0][1]: Sfx.ui(rl_marks[0][0], -5.); rl_marks.pop_front()
		if reloading <= 0.:
			var need: int = W.mag - ammo[cur]; var got := need if stock[cur] < 0 else mini(need, stock[cur]); ammo[cur] += got
			if stock[cur] > 0: stock[cur] -= got
	_pose(d)
func _pose(d: float) -> void:
	kpv += (-kp * 260. - kpv * 22.) * d; krv += (-kr * 220. - krv * 19.) * d; kp += kpv * d; kr += krv * d; sway = sway.lerp(Vector2.ZERO, d * 8.); sw = sw.lerp(sway.limit_length(.06), d * 14.)
	var P: Dictionary = POSE[cur]; var hs := clampf(Vector2(player.velocity.x, player.velocity.z).length() / 6., 0., 1.); var b := player.bob; var tm := Time.get_ticks_msec() * .001; var a := smoothstep(0, 1, player.foc); var pos: Vector3 = (P.hip as Vector3).lerp(P.ads, a); var rot := Vector3.ZERO; var k := 1. - a * .8
	pos += Vector3(cos(b) * .010 * hs, -absf(sin(b)) * .012 * hs + sin(tm * 1.3) * .003, 0) * k + Vector3(sw.x * .5, -sw.y * .5, 0); rot += Vector3(sw.y * 1.2, sw.x * 1.6, sw.x * 1.0) + Vector3(0, 0, cos(b) * .012 * hs) * k
	var dr := smoothstep(0., 1., draw_t / .32); pos += Vector3(0, -.22, .05) * dr; rot.x -= dr * .9
	if player.slide_t > 0.: rot.z += .25; pos.y -= .02
	var u := 1. - reloading / rl_total if reloading > 0. else 1.; var tilt := sin(clampf(u, 0, 1) * PI) if reloading > 0. else 0.; rot += Vector3(.35, -.12, -.42) * smoothstep(0, .5, tilt); pos += Vector3(-.03, .035, .02) * smoothstep(0, .5, tilt)
	var mt := melee_t / .55; var dn := smoothstep(0., .25, mt) * smoothstep(1.1, .8, mt) if melee_t > 0. else 0.; var dk := sin((1. - drink_t / .9) * PI) if drink_t > 0. else 0.; pos += Vector3(.10, -.30, .05) * maxf(dn, dk * .8)
	gun.position = pos + kp; gun.rotation = rot + kr; hr.visible = melee_t <= 0.; var R: Array = P.r; hr.transform = gun.transform * Transform3D(Basis.from_euler(R[1]), R[0])
	if P.l.size():
		var off := Vector3.ZERO
		if reloading > 0.: off = Vector3(-.05, -.24, .10) * smoothstep(.08, .25, u) * smoothstep(.86, .62, u) + Vector3(0, .0, .05) * smoothstep(.6, .75, u) * smoothstep(1., .85, u)
		hl.transform = gun.transform * Transform3D(Basis.from_euler(P.l[2]), P.l[1] + off)
	else:
		var lr := 0.
		if reloading > 0.: lr = smoothstep(.1, .3, u) * smoothstep(.9, .7, u)
		hl.position = Vector3(-.235, -.15, -.40).lerp(Vector3(-.02, -.19, -.36), lr) + Vector3(cos(b + .6) * .012 * hs, -absf(sin(b + .6)) * .016 * hs + sin(tm * 1.1) * .004, 0) + Vector3(sw.x, -sw.y, 0) * .7 + Vector3(0, -.3, 0) * maxf(dr, 0. if melee_t <= 0. else dn * .3); hl.rotation = Vector3(.18, -.22 + sw.x * 2., sin(b) * .05 * hs); lantern.rotation = Vector3(-.18 + sw.y * 3., 0, sin(b) * .10 * hs + sw.x * 4.); hl.get_node("flame").visible = player.lamp_on
	saw.visible = melee_t > 0.
	if saw.visible: var s := 1. - mt; saw.position = Vector3(.30 - s * .55, -.10 + sin(s * PI) * .06, -.42 - sin(s * PI) * .12); saw.rotation = Vector3(.1, .9 - s * 2.0, -.9); hr.visible = true; hr.transform = saw.transform * Transform3D(Basis.from_euler(Vector3(.1, 0, 0)), Vector3(.01, -.005, .075))
	_parts(u)
func _part(n: String, off := Vector3.ZERO, r := Vector3.ZERO) -> void:
	if parts.has(n): parts[n].transform = rest[n] * Transform3D(Basis.from_euler(r), off)
func _parts(u: float) -> void:
	var op := smoothstep(.08, .22, u) * smoothstep(.88, .76, u) if reloading > 0. else 0.
	match cur:
		"pistol": _part("service_pistol_slide_a", Vector3(-.03 * fired, 0, 0)); _part("service_pistol_magazine_loaded", Vector3(-.03, -.2, 0) * op)
		"rifle": _part("bolt_action_rifle_7_62_bolt_a", Vector3(-.09 * maxf(op, sin(clampf(1. - cd / .8, 0., 1.) * PI) if cd > 0. and reloading <= 0. else 0.), 0, 0))
		"absolution": _part("barrels", Vector3.ZERO, Vector3(-.62 * op, 0, 0)); _part("hammers", Vector3.ZERO, Vector3(.4 * fired, 0, 0))
		"censer": _part("barrel", Vector3.ZERO, Vector3(-.7 * op, 0, 0)); _part("shell", Vector3(0, -.02, .10) * op); _part("thurible", Vector3.ZERO, Vector3(sw.y * 6. + kr.x * 2., 0, sw.x * 8.)); _part("hammer", Vector3.ZERO, Vector3(.4 * fired, 0, 0))
		"widow": _part("cylinder", Vector3(-.03 * op, 0, 0), Vector3(0, 0, spin * TAU / 6. + op * 5.)); _part("hammer", Vector3.ZERO, Vector3(-.5 * fired, 0, 0))
		"prayerwheel": _part("mag", Vector3(-.16, -.06, 0) * op, Vector3(spin * .19, 0, 0)); _part("bolt", Vector3(0, 0, .05 * maxf(fired, op)))
		"lancet":
			if parts.has("core"): parts.core.visible = fired > .1 or randf() < .15
			_part("cells", Vector3(0, .12, 0) * op)
