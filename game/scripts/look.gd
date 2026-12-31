class_name Look
## Environment and quality presets.
static func env(o := {}) -> Environment:
	var e := Environment.new(); var q: int = Game.opt.quality
	e.background_mode = Environment.BG_COLOR; e.background_color = o.get("bg", Color(0, 0, 0))
	if o.has("sky"): var s := Sky.new(); var p := PanoramaSkyMaterial.new(); p.panorama = load("res://assets/sky/%s.hdr" % o.sky); p.energy_multiplier = o.get("sky_e", .3); s.sky_material = p; e.sky = s; e.background_mode = Environment.BG_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = o.get("amb", Color(.34, .40, .52)); e.ambient_light_energy = o.get("amb_e", .13); e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED if not o.has("sky") else Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = o.get("exp", 2.1) * Game.opt.bright
	e.glow_enabled = true; e.glow_intensity = .55; e.glow_bloom = .04; e.glow_hdr_threshold = 1.1; e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; e.set_glow_level(1, .5); e.set_glow_level(3, .8); e.set_glow_level(5, .5)
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = o.get("fog", .018); e.volumetric_fog_albedo = o.get("fogc", Color(.72, .76, .82)); e.volumetric_fog_length = 52.; e.volumetric_fog_anisotropy = .35; e.volumetric_fog_ambient_inject = .12; e.volumetric_fog_temporal_reprojection_enabled = true
	e.ssao_enabled = true; e.ssao_radius = 1.2; e.ssao_intensity = 2.6; e.ssao_power = 1.6
	e.ssil_enabled = q >= 2; e.ssil_intensity = 1.1; e.ssil_radius = 4.; e.ssr_enabled = q >= 1; e.ssr_max_steps = [24, 32, 48, 72][q]; e.ssr_fade_in = .1
	e.sdfgi_enabled = q >= 2 and o.get("gi", true); e.sdfgi_use_occlusion = true; e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = .18; e.sdfgi_energy = 1.1; e.sdfgi_bounce_feedback = .45; e.sdfgi_read_sky_light = o.has("sky")
	return e
static func apply(vp: Viewport) -> void:
	var o := Game.opt; var q: int = o.quality
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if o.scale < 1. else Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = o.scale; vp.use_taa = o.scale >= 1.; vp.fsr_sharpness = .35; vp.mesh_lod_threshold = [3., 2., 1., .6][q]
	vp.positional_shadow_atlas_size = [2048, 4096, 4096, 8192][q]; vp.positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4; vp.positional_shadow_atlas_quad_1 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	RenderingServer.environment_set_volumetric_fog_volume_size([64, 80, 112, 160][q], [48, 64, 80, 128][q]); RenderingServer.environment_glow_set_use_bicubic_upscale(q > 0)
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][q], q < 3, .5, 2, 50, 300)
	RenderingServer.sub_surface_scattering_set_quality([RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_LOW, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM, RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH][q])
	o.particles = [.4, .7, 1., 1.3][q]; Fx.lens_set("grain", .035 * o.grain); Fx.lens_set("distort", o.distort); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if o.vsync else DisplayServer.VSYNC_DISABLED)
