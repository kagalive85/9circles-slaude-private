extends Node
## Sound: pooled 3D and flat effects, crossfading score, ambience beds, and voice with subtitles.
signal subtitle(who: String, text: String, time: float)
var c := {}; var mus: Array[AudioStreamPlayer] = []; var mi := 0; var cur := ""; var amb: AudioStreamPlayer; var vo: AudioStreamPlayer; var q: Array = []; var last := {}; var vo_id := ""; var duck := 0.
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b in [["Music", "Master"], ["SFX", "Master"], ["World", "SFX"], ["Voice", "Master"]]:
		var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, b[0]); AudioServer.set_bus_send(i, b[1])
	var rv := AudioEffectReverb.new(); rv.room_size = .62; rv.damping = .55; rv.wet = .20; rv.dry = .95; rv.predelay_msec = 24; AudioServer.add_bus_effect(AudioServer.get_bus_index("World"), rv)
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20500; AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), lp)
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -.6; AudioServer.add_bus_effect(0, lim)
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Music"; add_child(p); mus.append(p)
	amb = AudioStreamPlayer.new(); amb.bus = "SFX"; add_child(amb); vo = AudioStreamPlayer.new(); vo.bus = "Voice"; add_child(vo); vo.finished.connect(_next); volumes()
func volumes() -> void:
	for p in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"], ["Voice", "voice"]]: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(p[0]), linear_to_db(maxf(.0001, Game.opt[p[1]])))
func _process(d: float) -> void:
	duck = move_toward(duck, 1. if vo.playing else 0., d * 2.); AudioServer.set_bus_volume_db(1, linear_to_db(maxf(.0001, Game.opt.music * (1. - duck * .45))))
	var low := Game.player.hp / Game.player.max_hp if is_instance_valid(Game.player) and Game.player.active else 1.
	(AudioServer.get_bus_effect(AudioServer.get_bus_index("SFX"), 0) as AudioEffectLowPassFilter).cutoff_hz = lerpf(1400., 20500., smoothstep(0., .3, low))
func get_s(n: String, dir := "sfx") -> AudioStream:
	var p := "res://audio/%s/%s.ogg" % [dir, n]
	if not c.has(p): c[p] = load(p) if ResourceLoader.exists(p) else null
	return c[p]
func _gate(n: String, ms := 35) -> bool:
	var t := Time.get_ticks_msec()
	if t - last.get(n, -999) < ms: return false
	last[n] = t; return true
func at(n: String, p: Vector3, db := 0., pitch := 1., dist := 34.) -> AudioStreamPlayer3D:
	var s := get_s(n)
	if s == null or not _gate(n) or not is_instance_valid(Fx.world): return null
	var a := AudioStreamPlayer3D.new(); a.stream = s; a.volume_db = db + 2.; a.pitch_scale = pitch * randf_range(.93, 1.07); a.max_distance = dist; a.unit_size = 5.; a.attenuation_filter_cutoff_hz = 6500; a.bus = "World"; a.position = p; Fx.world.add_child(a); a.play(); a.finished.connect(a.queue_free); return a
func ui(n: String, db := 0., pitch := 1.) -> void:
	var s := get_s(n)
	if s == null or not _gate(n): return
	var a := AudioStreamPlayer.new(); a.stream = s; a.volume_db = db; a.pitch_scale = pitch; a.bus = "SFX"; add_child(a); a.play(); a.finished.connect(a.queue_free)
func music(n: String, t := 2.5, db := -4.) -> void:
	if n == cur: return
	cur = n; var o := mus[mi]; mi = 1 - mi; var p := mus[mi]; var tw := create_tween().set_parallel(); tw.tween_property(o, "volume_db", -60., t); tw.chain().tween_callback(func(): if o != mus[mi]: o.stop())
	if n == "": return
	var s := get_s(n, "music"); if s is AudioStreamOggVorbis: s.loop = true
	p.stream = s; p.volume_db = -40.; p.play(); create_tween().tween_property(p, "volume_db", db, t * .7)
func bed(n: String, db := -9.) -> void:
	var s := get_s(n); if s is AudioStreamOggVorbis: s.loop = true
	amb.stream = s; amb.volume_db = db; if s: amb.play()
func loop_at(n: String, parent: Node3D, p: Vector3, db := -8., dist := 14.) -> AudioStreamPlayer3D:
	var s := get_s(n).duplicate() as AudioStreamOggVorbis; s.loop = true; var a := AudioStreamPlayer3D.new(); a.stream = s; a.volume_db = db; a.max_distance = dist; a.unit_size = 3.; a.bus = "World"; a.position = p; a.autoplay = true; parent.add_child(a); return a
## Queue a spoken line. once: only the first time per save.
func say(id: String, once := false, urgent := false) -> void:
	if once:
		if Game.save.heard.has(id): return
		Game.save.heard[id] = 1
	if urgent: q.clear(); vo.stop(); q.append(id); _next(); return
	if q.size() > 5 or id == vo_id or id in q: return
	q.append(id)
	if not vo.playing: _next()
func hush() -> void: q.clear(); vo.stop(); vo_id = ""; subtitle.emit("", "", 0.)
func _next() -> void:
	if q.is_empty(): vo_id = ""; return
	vo_id = q.pop_front(); var s := get_s(vo_id, "voice"); var d: Dictionary = Data.say(vo_id)
	if s == null: _next(); return
	vo.stream = s; vo.play(); subtitle.emit(Data.WHO.get(d.who, ""), d.text, s.get_length())
func talking() -> bool: return vo.playing or q.size() > 0
func whisper() -> void:
	var a := at("../voice/w_%d" % randi_range(1, 8), Game.player.global_position + Vector3(randf_range(-2, 2), .5, randf_range(-2, 2)), -5., 1., 9.)
	if a: a.unit_size = 1.6
