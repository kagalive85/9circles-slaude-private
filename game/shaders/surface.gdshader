shader_type spatial;
// Architecture: dominant-axis world projection, wainscot band, decay layer, damp, mould and grime.
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D a_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D a_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_col : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D b_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform float a_scale = 0.4;
uniform float b_scale = 0.4;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 b_tint : source_color = vec4(1.0);
uniform float band = 0.0;      // metres of layer B below this height (tiled wainscot)
uniform float decay = 0.0;     // noise-driven reveal of layer B
uniform float grime = 0.5;
uniform float wet = 0.0;
uniform float rough_mul = 1.0;
uniform float metal_mul = 0.0;
uniform float nrm = 1.0;
uniform float base_y = 0.0;
uniform float height = 5.0;
uniform float frost = 0.0;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 n = normalize(wn), an = abs(n);
	vec2 uv; vec3 T, B;
	if (an.y > an.x && an.y > an.z) { uv = wp.xz; T = vec3(1, 0, 0); B = vec3(0, 0, -1); }
	else if (an.x > an.z) { uv = vec2(wp.z * -sign(n.x), -wp.y); T = vec3(0, 0, -sign(n.x)); B = vec3(0, 1, 0); }
	else { uv = vec2(wp.x * sign(n.z), -wp.y); T = vec3(sign(n.z), 0, 0); B = vec3(0, 1, 0); }
	float h = wp.y - base_y;
	vec4 m1 = texture(noise_t, uv * 0.061 + wp.yy * 0.013), m2 = texture(noise_t, uv * 0.33), m3 = texture(noise_t, uv * 0.023 + 0.37);
	vec3 ca = texture(a_col, uv * a_scale).rgb * tint.rgb, na = texture(a_nrm, uv * a_scale).xyz, ra = texture(a_arm, uv * a_scale).rgb;
	vec3 cb = texture(b_col, uv * b_scale).rgb * b_tint.rgb, nb = texture(b_nrm, uv * b_scale).xyz, rb = texture(b_arm, uv * b_scale).rgb;
	float k = 0.0;
	if (band > 0.0) k = 1.0 - smoothstep(band - 0.004, band + 0.004, h);
	float dn = m1.r * 0.62 + m2.g * 0.22 + ra.g * 0.16;
	float dk = decay > 0.0 ? smoothstep(1.0 - decay, 1.0 - decay + 0.035, dn) : 0.0;
	float edge = decay > 0.0 ? smoothstep(1.0 - decay - 0.06, 1.0 - decay, dn) * (1.0 - dk) : 0.0;
	k = max(k, dk * step(band, h + 0.001));
	vec3 c = mix(ca, cb, k), nm = mix(na, nb, k), r = mix(ra, rb, k);
	c *= 1.0 - edge * 0.35;
	float up = step(0.7, n.y);
	// rising damp, ceiling stains, soot
	float low = (1.0 - smoothstep(0.0, 1.1, h + m1.b * 0.7 - 0.3)) * (1.0 - an.y);
	float top = smoothstep(height - 1.4, height, h + m1.g * 1.2 - 0.6) * (1.0 - up);
	float g = clamp((low * 0.75 + top * 0.6 + smoothstep(0.52, 0.86, m3.r) * 0.65 + (1.0 - r.r) * 0.6) * grime * 0.85, 0.0, 0.9);
	c *= mix(vec3(1.0), vec3(0.40, 0.36, 0.29), g);
	float run = smoothstep(0.60, 0.80, texture(noise_t, vec2(uv.x * 0.9, uv.y * 0.035)).a) * (1.0 - an.y) * grime;
	c *= 1.0 - run * 0.35;
	float w = clamp(wet * smoothstep(0.42, 0.60, m1.g * 0.7 + m2.r * 0.3 + (1.0 - r.g) * 0.12) + wet * run * 0.7, 0.0, 1.0);
	float pud = w * up;
	c *= 1.0 - w * 0.42;
	float fr = frost * smoothstep(0.35, 0.75, m1.r * 0.6 + m2.b * 0.4 + n.y * 0.25);
	c = mix(c, vec3(0.72, 0.79, 0.86), fr * 0.75);
	vec3 t = nm * 2.0 - 1.0; t.xy *= nrm * (1.0 - pud * 0.92);
	vec3 wnm = normalize(T * t.x + B * t.y + n * max(t.z, 0.15));
	NORMAL = normalize((VIEW_MATRIX * vec4(wnm, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = clamp(mix(mix(r.g * rough_mul + g * 0.18, 0.05 + 0.1 * r.g, w), 0.5, fr * 0.6), 0.03, 1.0);
	METALLIC = r.b * metal_mul * (1.0 - g * 0.6);
	AO = r.r; AO_LIGHT_AFFECT = 0.35; SPECULAR = 0.5;
}
