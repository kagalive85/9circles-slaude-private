extends Node3D
var args := {}
func _ready() -> void:
	Game.demo = true; Fx.world = self; Fx.fade_v = 0.; Game.opt.scale = float(args.get("scale", "1")); Game.opt.quality = int(args.get("q", "2")); Look.apply(get_viewport())
	var id: String = args.get("room", "waiting"); var k := Chambers.make(id, int(args.get("seed", "7")), [{"title": "AFFLICTION", "sub": "WARD II"}, {"title": "DISPENSARY"}]); add_child(k)
	var we := WorldEnvironment.new(); we.environment = Look.env({"sky": "kloppenheim_07_puresky", "sky_e": .12, "fog": .02, "amb_e": .22} if id == "court" else {}); add_child(we)
	var c := Camera3D.new(); add_child(c); c.fov = 75; c.position = Vector3(float(args.get("x", "1.2")), 1.7, float(args.get("z", "-1.5"))); c.look_at(Vector3(float(args.get("tx", "-1")), float(args.get("ty", "1.6")), float(args.get("tz", str(-k.l * .7))))); c.make_current()
	var lamp := SpotLight3D.new(); lamp.light_color = Color(1., .86, .66); lamp.light_energy = 5.; lamp.spot_range = 20; lamp.spot_angle = 34; lamp.light_projector = load("res://assets/fx/lamp_cookie.png"); lamp.shadow_enabled = true; lamp.position = Vector3(.25, -.3, 0); c.add_child(lamp)
	if args.has("foe"):
		var i := 0
		for n in args.foe.split(","): var cr := Creature.new(); cr.position = Vector3(-1.2 + i * 1.5, 0, -5.2 - i * .3); add_child(cr); cr.setup(n); cr.rotation.y = PI + .15; cr.play(args.get("anim", "idle")); i += 1
	for i in int(args.get("frames", "14")): await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(args.get("out", "/tmp/s.png")); print("SHOT tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " vram=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, "MB"); get_tree().quit()
