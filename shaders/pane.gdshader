shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_never;
// Старое стекло: соль, потёки, капли, царапины.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D streaks : repeat_enable, filter_linear_mipmap;
uniform float haze = 0.4;
uniform float scratch = 0.0;
global uniform vec3 sky_mid;
global uniform vec3 sky_top;
global uniform float rain_amount;
global uniform float wave_time;
varying vec3 lp;

void vertex() { lp = VERTEX; }

vec4 pane_hash(vec2 p) {
	vec4 q = fract(p.xyxy * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

void fragment() {
	vec2 uv = vec2(lp.x + lp.z * 0.73, lp.y);
	vec4 n = texture(noise, uv * 0.55);
	vec4 f = texture(noise, uv * 3.1);
	vec3 s = texture(streaks, vec2(uv.x * 0.8, uv.y * 0.12)).rgb;
	float salt = smoothstep(0.35, 0.85, n.r * 0.6 + s.r * 0.35 + f.g * 0.2);
	float run = 0.0;
	if (haze > 0.2) {
		// Капли на стекле: разные, где густо, где пусто. Изредка одна сползает и оставляет дорожку.
		for (int l = 0; l < 2; l++) {
			vec2 q = uv * (l == 0 ? 17.0 : 31.0) + n.gb * 1.7 + float(l) * 5.3;
			vec4 h = pane_hash(floor(q) + float(l) * 41.0);
			vec2 d = fract(q) - 0.25 - 0.5 * h.xy;
			float size = mix(0.05, 0.20, h.z * h.z);
			float here = step(h.w, 0.16 + 0.5 * smoothstep(0.42, 0.7, n.b)) * (0.35 + 0.65 * rain_amount);
			run += smoothstep(size, size * 0.45, length(d * vec2(1.0, 0.82 + 0.3 * h.y)) + (f.r - 0.5) * 0.05) * here * 0.8;
		}
		float lane = floor(uv.x * 6.0 + n.g * 0.7);
		vec4 w = pane_hash(vec2(lane, 3.0));
		float go = wave_time * (0.020 + 0.035 * w.x) + w.y * 9.0;
		vec4 again = pane_hash(vec2(lane, floor(go) + 60.0));
		float y = 1.0 - fract(uv.y * 0.42 + 0.5) - fract(go) * 1.6 + 0.3;
		float x = fract(uv.x * 6.0 + n.g * 0.7) - 0.3 - 0.4 * again.x + (texture(noise, vec2(again.y, uv.y * 0.7)).r - 0.5) * 0.5;
		run += smoothstep(0.07, 0.02, abs(x)) * smoothstep(0.0, 0.03, y) * smoothstep(0.55, 0.0, y) * step(again.z, 0.35 * rain_amount) * 0.7;
		run += smoothstep(0.6, 0.85, s.b) * 0.25;
	}
	// Тонкие царапины: короткие, в разные стороны.
	vec4 sc = texture(noise, vec2(uv.x * 0.9 + uv.y * 0.5, uv.y * 0.06 - uv.x * 0.04));
	float line = smoothstep(0.012, 0.0, abs(sc.r - 0.5)) * smoothstep(0.55, 0.8, n.b) * scratch * 0.35;
	vec3 day = sky_mid * 0.6 + sky_top * 0.3;
	ALBEDO = vec3(haze > 0.2 ? 0.5 : 0.16);
	EMISSION = haze > 0.2 ? day * (0.75 + 0.5 * run) * 0.55 : vec3(0.0);
	ROUGHNESS = 0.12 + salt * 0.4;
	SPECULAR = 0.6;
	ALPHA = clamp(haze * (0.55 + salt * 0.8) + run * 0.3 + line * 0.5 + scratch * salt * 0.22 + 0.03, 0.0, 0.92);
}
