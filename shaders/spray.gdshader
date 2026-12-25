shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Брызги и дым берут яркость у неба: днём светлые, ночью тёмные.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int mode = 0;
uniform float strength = 0.6;
uniform vec3 tint = vec3(1.0);
global uniform vec3 sky_mid;
global uniform vec3 sky_top;
varying float life;
varying float seed;

void vertex() {
	mat4 mv = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float a = INSTANCE_CUSTOM.x;
	mv = mv * mat4(vec4(cos(a), -sin(a), 0.0, 0.0), vec4(sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	mv = mv * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = mv;
	life = INSTANCE_CUSTOM.y;
	seed = float(INSTANCE_ID % 97) * 0.137;
}

void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float n = texture(noise, UV * (mode == 0 ? 0.7 : 0.35) + seed).g;
	float body = smoothstep(1.0, 0.25, r + (n - 0.5) * 1.3);
	if (mode == 0) {
		// Капля: вытянутая, с мягким краем.
		body = smoothstep(1.0, 0.35, length(c * vec2(2.9, 2.0)) + (n - 0.5) * 0.35);
	} else if (mode == 1) {
		// Водяная пыль: крупные мягкие клочья без зерна.
		float m = 0.65 * textureLod(noise, UV * 0.11 + seed, 2.0).g + 0.35 * textureLod(noise, UV * 0.27 + seed * 1.7, 2.0).g;
		body = smoothstep(1.0, 0.0, r) * smoothstep(0.25, 0.80, m + 0.30 * (1.0 - r));
	}
	if (mode == 2) {
		// Тёмная взвесь: мягкая, рвётся на клочья к концу жизни.
		float m = 0.6 * texture(noise, UV * 0.16 + seed + life * 0.04).g + 0.4 * n;
		body = smoothstep(1.0, 0.0, r) * smoothstep(0.18 + 0.30 * life, 0.95, m + 0.35 * (1.0 - r));
	}
	float fade = smoothstep(0.0, 0.08, life) * (1.0 - smoothstep(0.35, 1.0, life));
	vec3 light = sky_mid * 0.75 + sky_top * 0.35;
	if (mode == 2) {
		ALBEDO = vec3(0.004, 0.005, 0.007) + light * 0.02;
	} else {
		ALBEDO = light * tint;
	}
	ALPHA = clamp(body * fade * strength, 0.0, 1.0);
}
