class_name Hud extends Control
## Drawn head-up display. It is part of the house, so at high delirium it lies as well.
var main; var show_hud := false; var sub_who := ""; var sub_t := ""; var sub_time := 0.; var hitm := 0.; var hit_c := Color.WHITE; var hurts: Array = []; var nums: Array = []; var toasts: Array = []; var boss: Enemy; var boss_name := ""; var boss_sub := ""; var obj := ""; var obj_sub := ""; var obj_t := 0.; var banner := ""; var banner_sub := ""; var banner_t := 0.; var hp_v := 1.; var ghost := 1.; var ammo_lie := 0; var lie_t := 0.; var hp_lie := 0.; var perf := false; var tm := 0.; var boss_v := 1.; var hint := ""; var hint_t := 0.; var ft: PackedFloat32Array = []; var letter := 0.
func _ready() -> void:
	UI.full(self); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS
	Sfx.subtitle.connect(func(w, t, s): sub_who = w; sub_t = t; sub_time = s + .4 if t != "" else 0.); Game.toast.connect(func(a, b, c): toasts.append({"a": a, "b": b, "c": c, "t": 5.5}); if toasts.size() > 3: toasts.pop_front())
func bind(p: Player) -> void:
	p.hit_landed.connect(func(k, c): hitm = 1. if not k else 1.6; hit_c = UI.MERC if k else (UI.BRASS if c else Color(.95, .93, .88)); Sfx.ui("tick", -10. if not c else -5., 1.9 if c else 1.4)); p.hurt_from.connect(func(d): hurts.append({"d": d, "t": 1.}))
func number(p: Vector3, n: float, crit: bool) -> void:
	if nums.size() > 18: nums.pop_front()
	nums.append({"p": p + Vector3(randf_range(-.15, .15), .1, 0), "n": int(ceil(n)), "t": 1., "c": crit, "x": randf_range(-26, 26)})
func say_banner(a: String, b := "", t := 4.) -> void: banner = a; banner_sub = b; banner_t = t
func objective(a: String, b := "") -> void:
	if a != obj: obj_t = 1.
	obj = a; obj_sub = b
func tip(t: String, s := 8.) -> void: hint = t; hint_t = s
func _process(d: float) -> void:
	var rd := d / maxf(.01, Engine.time_scale); tm += rd; hitm = move_toward(hitm, 0., rd * 4.5); sub_time -= rd; banner_t -= rd; obj_t = move_toward(obj_t, 0., rd * .6); hint_t -= rd; lie_t -= rd
	for a in [hurts, nums]: for x in a: x.t -= rd * (1.1 if a == nums else .8)
	hurts = hurts.filter(func(x): return x.t > 0.); nums = nums.filter(func(x): return x.t > 0.)
	for x in toasts: x.t -= rd
	toasts = toasts.filter(func(x): return x.t > 0.); ft.append(d * 1000.); if ft.size() > 180: ft.remove_at(0)
	if lie_t <= 0.: lie_t = randf_range(2., 9.); ammo_lie = randi_range(-3, 4) if Game.lie(1) and randf() < .3 else 0; hp_lie = randf_range(-.4, .3) if Game.lie(3) and randf() < .35 else 0.
	if is_instance_valid(Game.player): var q: float = Game.player.hp / Game.player.max_hp; hp_v = lerpf(hp_v, q, rd * 12.); ghost = maxf(hp_v, move_toward(ghost, hp_v, rd * .35))
	if is_instance_valid(boss): boss_v = lerpf(boss_v, boss.hp / boss.maxhp, rd * 6.)
	queue_redraw()
func txt(f: Font, p: Vector2, t: String, s: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1., shadow := true) -> void:
	if shadow: draw_string(f, p + Vector2(1.5, 2), t, al, w, s, Color(0, 0, 0, c.a * .75))
	draw_string(f, p, t, al, w, s, c)
func wid(f: Font, t: String, s: int) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
func plate(r: Rect2, bg := UI.ENAMEL, a := .92) -> void: draw_rect(r.grow(3), Color(0, 0, 0, .35 * a)); draw_rect(r, Color(bg, a)); draw_rect(r.grow(-4), Color(UI.PALE, .55 * a), false, 1.5)
func _draw() -> void:
	if main.menus.open() and main.mode != "title": return
	var z := size; var p: Player = Game.player
	if letter > 0.: draw_rect(Rect2(0, 0, z.x, z.y * .11 * letter), Color.BLACK); draw_rect(Rect2(0, z.y * (1. - .11 * letter), z.x, z.y * .12), Color.BLACK)
	if show_hud and is_instance_valid(p) and p.active:
		if p.vm.visible: _vitals(z, p); _weapon(z, p)
		_cross(z, p); _top(z)
	for n in nums:
		if show_hud and is_instance_valid(p) and not p.cam.is_position_behind(n.p): var s := p.cam.unproject_position(n.p); var a: float = minf(1., n.t * 2.2); txt(Data.f_note, s + Vector2(n.x, -50. * (1. - n.t)), str(n.n), 44 if n.c else 30, Color(UI.BRASS if n.c else UI.PALE, a))
	if is_instance_valid(boss) and show_hud and boss_name != "": _boss(z)
	if sub_time > 0. and Game.opt.subs and sub_t != "": _subs(z)
	if banner_t > 0.: var a := clampf(banner_t, 0, 1) * clampf((4.2 - banner_t) * 3., 0, 1); var w := wid(Data.f_sign, banner, 76); draw_rect(Rect2(z.x * .5 - w * .5 - 60, z.y * .25 - 78, w + 120, 104 + (34 if banner_sub != "" else 0)), Color(0, 0, 0, .35 * a)); txt(Data.f_sign, Vector2(0, z.y * .25), banner, 76, Color(UI.BONE, a), HORIZONTAL_ALIGNMENT_CENTER, z.x); txt(Data.f_ital, Vector2(0, z.y * .25 + 40), banner_sub, 27, Color(UI.BRASS, a), HORIZONTAL_ALIGNMENT_CENTER, z.x)
	var y := z.y * .30
	for t in toasts:
		var a: float = smoothstep(0, .5, t.t); var sl: float = smoothstep(5.5, 5.1, t.t); var r := Rect2(z.x - 470. * sl * maxf(a, .5), y, 440, 86); draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, .4 * a)); draw_texture_rect(load("res://assets/fx/paper.png"), r, false, Color(1, .97, .9, a)); draw_rect(Rect2(r.position, Vector2(7, r.size.y)), Color(t.c, a)); draw_string(Data.f_bold, r.position + Vector2(24, 34), t.a, 0, 400, 23, Color(UI.INK, a)); draw_string(Data.f_ital, r.position + Vector2(24, 64), t.b, 0, 404, 19, Color(UI.INK, a * .85)); y += 98
	if hint_t > 0.: var a := clampf(hint_t, 0, 1); var w := wid(Data.f_text, hint, 27) + 56; var r := Rect2(z.x * .5 - w * .5, z.y * .68, w, 54); plate(r, UI.ENAMEL, a * .9); txt(Data.f_text, r.position + Vector2(28, 36), hint, 27, Color(UI.BONE, a))
	if perf:
		var av := 0.
		for f in ft: av += f
		av /= maxf(1., ft.size()); var srt := Array(ft); srt.sort(); txt(Data.f_text, Vector2(20, 30), "%d fps   avg %.1f ms   worst 1%% %.1f ms   draws %d   tris %.2fM   vram %d MB" % [Engine.get_frames_per_second(), av, srt[-2] if srt.size() > 2 else 0., RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576], 20, Color(.6, 1, .7))
func _vitals(z: Vector2, p: Player) -> void:   # a mercury thermometer
	var o := Vector2(64, z.y - 78); var L := 330.; var q := clampf(hp_v + hp_lie, .02, 1.); var low := q < .3; var red := UI.MERC.lightened(.18 * absf(sin(tm * 6.)) if low else 0.)
	draw_rect(Rect2(o + Vector2(8, -13), Vector2(L + 12, 26)), Color(0, 0, 0, .45)); draw_rect(Rect2(o + Vector2(10, -11), Vector2(L + 8, 22)), Color(.75, .82, .85, .16)); draw_rect(Rect2(o + Vector2(10, -4), Vector2(L * clampf(ghost, 0, 1), 8)), Color(.9, .75, .55, .5)); draw_rect(Rect2(o + Vector2(0, -5), Vector2(10 + L * q, 10)), red); draw_rect(Rect2(o + Vector2(10, -4), Vector2(L * q, 2.5)), Color(1, .75, .65, .55))
	draw_circle(o, 21, Color(0, 0, 0, .5)); draw_circle(o, 18, red); draw_circle(o + Vector2(-6, -6), 5, Color(1, .8, .7, .55)); draw_arc(o, 20, 0, TAU, 32, Color(.85, .9, .92, .5), 2., true); draw_rect(Rect2(o + Vector2(10, -11), Vector2(L + 8, 22)), Color(.85, .9, .92, .45), false, 1.5)
	for i in 11: draw_line(o + Vector2(10 + L * i / 10., 11), o + Vector2(10 + L * i / 10., 19 if i % 5 == 0 else 15), Color(UI.PALE, .7), 1.5)
	txt(Data.f_sign, o + Vector2(12, -20), str(maxi(1, int(ceil(p.max_hp * q)))), 40, UI.BONE); if p.armour > .5: txt(Data.f_text, o + Vector2(82, -22), "+%d" % int(p.armour), 24, Color(.65, .78, .95))
	for i in p.dash_max: var c := o + Vector2(24 + i * 34, 38); var f := clampf(p.dashes - i, 0, 1); draw_rect(Rect2(c, Vector2(27, 6)), Color(0, 0, 0, .5)); draw_rect(Rect2(c, Vector2(27 * f, 6)), UI.BONE if f >= 1. else Color(UI.PALE, .4))
	var x := o + Vector2(L + 48, 0); _phial(x, UI.MERC, int(Game.run.get("phials", 0)), "phial"); _phial(x + Vector2(64, 0), UI.BRASS, int(Game.run.get("nades", 0)), "grenade")
	var e := Vector2(64, z.y - 172); var dl: float = Game.run.get("delirium", 0.)   # the pupil: how much of what you see is so
	if not Game.run.is_empty():
		var bl := 1. if fmod(tm, 5.3) > .12 else .1; var pts := PackedVector2Array(); for i in 25: var a := PI * i / 24.; pts.append(e + Vector2(-cos(a) * 25, -sin(a) * 14 * bl))
		for i in 25: var a := PI * i / 24.; pts.append(e + Vector2(cos(a) * 25, sin(a) * 14 * bl))
		if bl < .5: draw_line(e - Vector2(25, 0), e + Vector2(25, 0), UI.PALE, 2.)
		else: draw_colored_polygon(pts, Color(.88, .85, .78, .9)); var lk := Vector2(sin(tm * .9), 0) * 4. * (1. if dl > 1. else .3); draw_circle(e + lk, 12.5, Color(.30, .38, .40).lerp(UI.MERC, dl / 5.)); draw_circle(e + lk, 3.5 + dl * 2.1, Color(.01, .01, .02)); draw_circle(e + lk + Vector2(-3, -4), 2., Color(1, 1, 1, .7))
		txt(Data.f_ital, e + Vector2(38, 7), ["Lucid", "Unsettled", "Seeing things", "Misled", "Delirious"][clampi(int(dl), 0, 4)], 23, Color(UI.PALE, .85))
func _phial(p: Vector2, c: Color, n: int, k: String) -> void:
	draw_rect(Rect2(p + Vector2(-9, -14), Vector2(18, 30)), Color(0, 0, 0, .5)); draw_rect(Rect2(p + Vector2(-8, -5 if n else 14), Vector2(16, 20 if n else 1)), Color(c, .9)); draw_rect(Rect2(p + Vector2(-9, -14), Vector2(18, 30)), Color(.85, .9, .92, .55), false, 1.5); draw_rect(Rect2(p + Vector2(-5, -20), Vector2(10, 6)), Color(.4, .28, .15)); txt(Data.f_sign, p + Vector2(14, 16), str(n), 26, UI.BONE); txt(Data.f_sign, p + Vector2(-20, 42), Game.key(k), 18, Color(UI.PALE, .55), HORIZONTAL_ALIGNMENT_CENTER, 40)
func _weapon(z: Vector2, p: Player) -> void:
	var v := p.vm; if v.cur == "": return
	var a: int = v.ammo[v.cur]; var sh := clampi(a + (ammo_lie if a > 0 else 0), 0, 99); var s: int = v.stock[v.cur]; var r := z.x - 64; var y := z.y - 70; var col := UI.MERC.lightened(.2) if a == 0 else UI.BONE; var tc: Color = Data.TYPE_COL[v.W.type]
	txt(Data.f_sign, Vector2(r - 300, y + 16), str(sh), 96, col, HORIZONTAL_ALIGNMENT_RIGHT, 200); draw_line(Vector2(r - 88, y + 14), Vector2(r - 70, y - 50), Color(UI.PALE, .5), 2.); txt(Data.f_sign, Vector2(r - 62, y + 14), "∞" if s < 0 else str(s), 44, Color(UI.PALE, .85) if s != 0 else UI.MERC)
	draw_rect(Rect2(r - 300, y + 30, 300, 2), Color(tc, .9)); txt(Data.f_ital, Vector2(r - 300, y + 56), v.W.name, 24, Color(UI.PALE, .9), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	for i in v.slots.size(): var on := i == v.idx; txt(Data.f_sign, Vector2(r - 296 + i * 26, y + 56), str(i + 1), 24, UI.BRASS if on else Color(UI.PALE, .35))
	if v.reloading > 0.: var u := 1. - v.reloading / v.rl_total; draw_arc(z * .5, 26, -PI * .5, -PI * .5 + TAU * u, 40, Color(UI.BONE, .8), 3., true)
func _cross(z: Vector2, p: Player) -> void:
	var c := z * .5; var v := p.vm; var sp: float = 7. + (v.W.get("spread", 1.) * 5. if v.W else 0.) * (1. - p.foc * .8) + v.fired * 9.; var k := Color(UI.BONE, .85 * (1. - p.foc * .5))
	draw_circle(c, 1.8, k); for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]: draw_line(c + d * sp, c + d * (sp + 8), Color(0, 0, 0, .5), 4.); draw_line(c + d * sp, c + d * (sp + 8), k, 2.)
	if hitm > 0.: for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * (6 + 6 * hitm), c + d * (13 + 8 * hitm), Color(hit_c, minf(1., hitm)), 2.5, true)
	for h in hurts: var l := Basis(Vector3.UP, -p.yaw) * (h.d as Vector3); var a := atan2(l.x, -l.z) - PI * .5; draw_arc(c, 150, a - .28, a + .28, 20, Color(UI.MERC, h.t * .85), 9., true)
	var rt := p.rite_target(); var t := ""
	if rt: t = "Last Rites"; var u := .5 + .5 * sin(tm * 8.); draw_arc(c, 44 + u * 5, 0, TAU, 48, Color(UI.BRASS, .8), 2.5, true)
	elif is_instance_valid(p.focus_t): t = p.focus_t.prompt()
	if t != "": var kk := Game.key("use"); var w := wid(Data.f_text, t, 29) + 58; var q := Vector2(c.x - w * .5, z.y * .60); draw_rect(Rect2(q + Vector2(-14, -4), Vector2(w + 28, 48)), Color(0, 0, 0, .5)); draw_rect(Rect2(q + Vector2(0, 4), Vector2(34, 32)), UI.BONE); draw_string(Data.f_sign, q + Vector2(0, 31), kk, 1, 34, 27 if kk.length() < 3 else 16, UI.INK); txt(Data.f_text, q + Vector2(48, 31), t, 29, UI.BONE)
func _top(z: Vector2) -> void:
	if obj != "": var hl := obj_t; txt(Data.f_sign, Vector2(64, 74), obj.to_upper(), 34, UI.BONE.lerp(UI.BRASS, hl)); txt(Data.f_ital, Vector2(64, 104), obj_sub, 22, Color(UI.PALE, .8)); draw_rect(Rect2(46, 46, 4, 62), UI.MERC)
	if not Game.run.is_empty() and main.mode == "run": txt(Data.f_sign, Vector2(z.x - 364, 78), str(int(Game.run.grain)), 42, UI.BRASS, HORIZONTAL_ALIGNMENT_RIGHT, 300); txt(Data.f_ital, Vector2(z.x - 364, 104), "grains", 20, Color(UI.PALE, .7), HORIZONTAL_ALIGNMENT_RIGHT, 300)
func _boss(z: Vector2) -> void:
	var w := 860.; var x := z.x * .5 - w * .5; var y := 92.; txt(Data.f_sign, Vector2(x, y - 14), boss_name.to_upper(), 42, UI.BONE, HORIZONTAL_ALIGNMENT_CENTER, w); draw_rect(Rect2(x - 3, y - 3, w + 6, 16), Color(0, 0, 0, .7)); draw_rect(Rect2(x, y, w * clampf(boss_v, 0, 1), 10), UI.MERC); draw_rect(Rect2(x, y, w, 10), Color(UI.PALE, .5), false, 1.5); draw_rect(Rect2(x, y + 15, w * clampf(boss.stag / boss.d.stag if not boss.kneeling() else 1., 0, 1), 4), UI.BRASS); txt(Data.f_ital, Vector2(x, y + 44), boss_sub, 21, Color(UI.PALE, .75), HORIZONTAL_ALIGNMENT_CENTER, w)
	for f: float in ([.68, .34] if boss.id == "registrar" else [.45]): draw_line(Vector2(x + w * f, y - 3), Vector2(x + w * f, y + 13), UI.BONE, 2.)
func _subs(z: Vector2) -> void:
	var f := Data.f_text; var s := 31; var mw := minf(1180., z.x * .7); var ts := f.get_multiline_string_size(sub_t, HORIZONTAL_ALIGNMENT_CENTER, mw, s); var y := z.y * .865 - ts.y; var x := z.x * .5 - mw * .5; var bw := minf(mw, ts.x) + 56; draw_rect(Rect2(z.x * .5 - bw * .5, y - 44 - (26 if sub_who != "" else 0), bw, ts.y + 26 + (26 if sub_who != "" else 0)), Color(0, 0, 0, .55))
	if sub_who != "": txt(Data.f_sign, Vector2(x, y - 34), sub_who, 24, UI.BRASS, HORIZONTAL_ALIGNMENT_CENTER, mw)
	draw_multiline_string(f, Vector2(x + 1, y + 1), sub_t, HORIZONTAL_ALIGNMENT_CENTER, mw, s, -1, Color(0, 0, 0, .8)); draw_multiline_string(f, Vector2(x, y), sub_t, HORIZONTAL_ALIGNMENT_CENTER, mw, s, -1, UI.BONE)
