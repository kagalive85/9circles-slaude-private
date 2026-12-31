shader_type spatial;
// Skin, muscle and cloth of the damned. CUSTOM0 carries the rest position, so wounds stay put while limbs move.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D albedo_t : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_t : filter_linear_mipmap, repeat_enable;
uniform sampler2D weave_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float desat = 0.0;
uniform float use_tex = 1.0;
uniform int kind = 0;           // 0 skin, 1 cloth, 2 muscle, 3 bone, 4 iron, 5 sac
uniform float rough = 0.5;
uniform float blood = 0.35;
uniform float wetness = 0.3;
uniform float detail = 9.0;
uniform vec4 wounds[12];
uniform int wound_n = 0;
uniform float dissolve = 0.0;
uniform float hit_flash = 0.0;
uniform float burn = 0.0;
uniform float ghost = 0.0;      // hallucinations: wrong in lamplight
uniform vec4 glow_col : source_color = vec4(1.0, 0.35, 0.08, 1.0);
uniform float weak = 0.0;
varying vec3 rp; varying float gore;
void vertex() { rp = CUSTOM0.xyz; gore = COLOR.r; if (ghost > 0.0) { float t = TIME * 13.0; VERTEX += NORMAL * ghost * 0.02 * sin(t + rp.y * 40.0) * step(0.93, fract(t * 0.13 + rp.y * 0.3)); } }
vec3 tri(vec3 p, vec3 n) { vec3 w = pow(abs(n) + 0.01, vec3(4.0)); w /= w.x + w.y + w.z; return texture(noise_t, p.yz).rgb * w.x + texture(noise_t, p.xz).rgb * w.y + texture(noise_t, p.xy).rgb * w.z; }
void fragment() {
	vec3 on = normalize(cross(dFdx(rp), dFdy(rp)) + vec3(1e-6));
	vec3 nz = tri(rp * 1.7, on), nf = tri(rp * detail, on);
	float dw = 9.0;
	for (int i = 0; i < wound_n; i++) { float r = wounds[i].w * (0.72 + 0.6 * nf.r); dw = min(dw, (distance(rp, wounds[i].xyz) - r) / max(wounds[i].w, 0.01)); }
	bool inside = !FRONT_FACING;
	if (dw < 0.0 && (kind == 1 || dw < -0.42)) discard;
	if (dissolve > 0.0) { float d = nz.r * 0.7 + nf.g * 0.3; if (d < dissolve * 1.1) discard; EMISSION = glow_col.rgb * smoothstep(dissolve * 1.1 + 0.05, dissolve * 1.1, d) * 5.0; }
	vec3 c = mix(vec3(1.0), texture(albedo_t, UV).rgb, use_tex);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))), desat) * tint.rgb;
	float ro = rough, sub = 0.0, me = 0.0; float bump = 0.0;
	if (kind == 0) {
		float vein = smoothstep(0.82, 0.93, nz.b + nf.b * 0.08); c = mix(c, vec3(0.13, 0.10, 0.17), vein * 0.5);
		c *= mix(vec3(1.0), vec3(0.62, 0.55, 0.42), smoothstep(0.45, 0.8, nz.g)); c = mix(c, vec3(0.28, 0.05, 0.05), smoothstep(0.62, 0.85, nz.r) * 0.45);
		ro = mix(0.62, 0.30, wetness * nf.g); sub = 0.35; bump = 0.5;
	} else if (kind == 1) { c *= 0.75 + 0.35 * nf.r; c = mix(c, c * vec3(0.42, 0.36, 0.26), smoothstep(0.35, 0.8, nz.g) * 0.8); ro = 0.94; bump = 0.25; }
	else if (kind == 2) { float s = nf.b; c = mix(vec3(0.085, 0.012, 0.010), vec3(0.24, 0.050, 0.038), s); c = mix(c, vec3(0.46, 0.37, 0.28), smoothstep(0.62, 0.85, nz.b + nf.g * 0.12) * 0.75); c *= 0.6 + 0.6 * nz.g; ro = mix(0.28, 0.6, nf.r); sub = 0.3; bump = 0.9; }
	else if (kind == 3) { c = mix(vec3(0.62, 0.53, 0.38), vec3(0.20, 0.10, 0.05), smoothstep(0.4, 0.75, nf.g)); ro = 0.32; bump = 0.3; }
	else if (kind == 4) { c = mix(vec3(0.07), vec3(0.20, 0.08, 0.03), nf.r); ro = 0.4; me = 0.8; bump = 0.4; }
	else { c = mix(vec3(0.42, 0.20, 0.16), vec3(0.56, 0.42, 0.24), nz.r); ro = 0.18; sub = 0.8; bump = 0.6; EMISSION += vec3(0.17, 0.035, 0.010) * weak * (0.35 + 0.3 * sin(TIME * 3.1 + rp.y * 6.0)) * (1.0 - nf.b * 0.6); }
	float sp = smoothstep(0.80 - blood * 0.5, 0.86 - blood * 0.5, nz.r * 0.6 + nf.r * 0.4);
	vec3 bl = mix(vec3(0.10, 0.006, 0.005), vec3(0.22, 0.014, 0.010), nf.g);
	if (kind != 3) { c = mix(c, bl, sp * 0.85); ro = mix(ro, 0.22, sp * 0.8); }
	float g = max(gore, smoothstep(0.55, 0.0, dw)); if (inside && kind != 1) g = 1.0;
	g = smoothstep(0.25, 0.7, g + nf.r * 0.35 - 0.12) * float(kind != 3);
	vec3 meat = mix(vec3(0.16, 0.010, 0.008), vec3(0.45, 0.06, 0.045), nf.b); meat = mix(meat, vec3(0.66, 0.56, 0.42), smoothstep(0.86, 0.94, nf.g) * 0.8);
	c = mix(c, meat, g); ro = mix(ro, 0.14 + 0.2 * nf.r, g); bump = mix(bump, 1.1, g);
	vec3 vp = VERTEX; vec3 dpx = dFdx(vp), dpy = dFdy(vp); float hh = (nf.r + nf.b * 0.6) * bump * 0.006; float dhx = dFdx(hh), dhy = dFdy(hh);
	vec3 N = normalize(NORMAL); if (inside) N = -N;
	vec3 r1 = cross(dpy, N), r2 = cross(N, dpx); float det = dot(dpx, r1);
	vec3 gr = sign(det) * (dhx * r1 + dhy * r2); vec3 bn = normalize(abs(det) * N - gr); float fade = clamp(1.0 - length(vp) / 14.0, 0.0, 1.0);
	NORMAL = normalize(mix(N, bn, fade));
	c = mix(c, vec3(0.02, 0.015, 0.012), burn * smoothstep(0.2, 0.7, nz.g + burn * 0.3)); EMISSION += vec3(1.0, 0.25, 0.04) * burn * smoothstep(0.72, 0.9, nf.b + 0.15 * sin(TIME * 7.0 + rp.y * 20.0)) * 2.0;
	ALBEDO = c; ROUGHNESS = ro; METALLIC = me; SPECULAR = 0.5; SSS_STRENGTH = sub * (1.0 - g * 0.4);
	EMISSION += vec3(1.0, 0.55, 0.4) * hit_flash * 0.25;
	if (ghost > 0.0) { float f = pow(1.0 - abs(dot(N, VIEW)), 2.0); ALBEDO *= 0.25; EMISSION += vec3(0.09, 0.11, 0.13) * f * ghost; }
}
