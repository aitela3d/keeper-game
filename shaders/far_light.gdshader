shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Далёкий огонь в тумане и его дорожка на воде.
uniform vec3 color = vec3(1.0, 0.66, 0.34);
uniform float power = 0.0;
uniform float haze = 1.0;
uniform bool trail = false;
uniform float core = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
global uniform float wave_time;

void vertex() {
	if (!trail) {
		vec3 c = MODEL_MATRIX[3].xyz;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2], vec4(c, 1.0));
	}
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float s;
	if (trail) {
		// Дорожка: тонкие рваные блики, к смотрителю редеют. На экране они одной толщины на любом расстоянии.
		float d = mix(340.0, 105.0, UV.y);
		float y = 900.0 / d;
		float n = texture(noise, vec2(UV.x * 0.10, y + wave_time * 0.035)).r;
		float n2 = texture(noise, vec2(UV.x * 0.16 + 0.4, y * 1.7 - wave_time * 0.05)).g;
		float w = 0.35 + 0.65 * texture(noise, vec2(0.7, y * 0.6 + wave_time * 0.02)).b;
		s = exp(-q.x * q.x * 9.0 / (w * w)) * smoothstep(0.30, 0.62, n * 0.5 + n2 * 0.5) * pow(1.0 - UV.y, 1.6) * smoothstep(0.0, 0.08, UV.y) * 0.16;
	} else {
		float edge = smoothstep(1.0, 0.55, r);
		s = smoothstep(0.030, 0.010, r) * 2.2 * core + mix(0.085 * exp(-r * r * 14.0), 0.20 * exp(-r * r * 220.0) + 0.050 * exp(-r * 8.0) * haze, core) * edge;
	}
	ALBEDO = color * s * power;
}
