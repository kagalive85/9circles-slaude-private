shader_type canvas_item;
// The lens: grade, halation, grain, fringe, vignette, and everything delirium does to an eye.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise_t : filter_linear, repeat_enable;
uniform float delirium = 0.0;
uniform float hurt = 0.0;
uniform float low = 0.0;
uniform float grain = 0.035;
uniform float fringe = 1.0;
uniform float distort = 1.0;
uniform float fade = 0.0;
uniform vec4 fade_col : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec3 shadow_tint = vec3(0.93, 1.0, 1.05);
uniform vec3 light_tint = vec3(1.05, 1.0, 0.92);
uniform float sat = 0.82;
uniform float exposure = 1.0;
uniform float letter = 0.0;
uniform float dash = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV, c = uv - 0.5; float r = dot(c, c); float d = delirium * distort;
	vec2 fl = texture(noise_t, uv * 0.6 + TIME * 0.021).rg - 0.5;
	uv += fl * d * 0.030 * smoothstep(0.02, 0.45, r + d * 0.12);
	uv = 0.5 + (uv - 0.5) * (1.0 - d * 0.045 * r * (1.0 + 0.7 * sin(TIME * 0.9)));
	float ca = (0.0011 + hurt * 0.006 + d * 0.0045 + dash * 0.004) * fringe * r * 4.0; vec2 dir = normalize(c + 1e-5) * ca;
	vec3 col = vec3(textureLod(scr, uv + dir, 0.0).r, textureLod(scr, uv, 0.0).g, textureLod(scr, uv - dir, 0.0).b);
	if (dash > 0.01) { vec3 b = vec3(0.0); for (int i = 1; i < 7; i++) b += textureLod(scr, 0.5 + (uv - 0.5) * (1.0 - float(i) * 0.012 * dash), 0.0).rgb; col = mix(col, b / 6.0, dash * smoothstep(0.02, 0.2, r)); }
	vec3 hal = textureLod(scr, uv, 4.5).rgb; float hl = max(max(hal.r, hal.g), hal.b); col += vec3(0.95, 0.30, 0.10) * smoothstep(0.45, 1.2, hl) * 0.14;
	col *= exposure;
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722));
	col = mix(vec3(l), col, sat * (1.0 - low * 0.55)); col *= mix(shadow_tint, light_tint, smoothstep(0.02, 0.6, l));
	col = mix(col, col * col * (3.0 - 2.0 * col), 0.22);
	float v = smoothstep(0.75, 0.12, r * (1.0 + low * 0.9 + d * 0.5)); col *= mix(0.45, 1.0, v);
	float vb = texture(noise_t, uv * 1.4).b; float ed = smoothstep(0.10, 0.42, r + (vb - 0.5) * 0.22); col = mix(col, vec3(0.16, 0.004, 0.002) * (0.4 + l), clamp(ed * (hurt * 0.85 + low * (0.40 + 0.22 * sin(TIME * 5.2))), 0.0, 0.92));
	float g = h(floor(FRAGCOORD.xy / 1.4) + fract(TIME * 7.13) * 91.7) - 0.5; col += g * grain * (1.0 - smoothstep(0.0, 0.9, l) * 0.6);
	float bar = letter * 0.115; if (UV.y < bar || UV.y > 1.0 - bar) col = vec3(0.0);
	COLOR = vec4(mix(col, fade_col.rgb, fade), 1.0);
}
