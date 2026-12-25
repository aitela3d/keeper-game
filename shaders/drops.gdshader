shader_type canvas_item;
// Капля на объективе, чуть не в фокусе: неровный край, перевёрнутая картина внутри, без яркого блика.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise : repeat_enable, filter_linear;
varying flat vec4 info;

void vertex() {
	info = INSTANCE_CUSTOM;
}

void fragment() {
	// info: сила, бежит ли, случайное число
	vec2 c = (UV - 0.5) * 2.0;
	float up = clamp(-c.y, 0.0, 1.0);
	// Бегущая сужается к хвосту, сидящая просто неровная.
	vec2 p = vec2(c.x * (1.0 + info.y * up * 1.5), c.y);
	vec2 dir = p / max(length(p), 1e-3);
	float edge = texture(noise, dir * 0.045 + vec2(info.z, info.z * 7.3)).r - 0.5;
	float bump = texture(noise, c * 0.10 + vec2(info.z * 3.1, info.z)).r - 0.5;
	float r = length(p) * (1.18 + edge * 0.62);
	float body = smoothstep(1.0, 0.80, r) * smoothstep(1.0, 0.9, max(abs(c.x), abs(c.y)));
	// Капля работает как крошечная широкоугольная линза: внутри вся картина вверх ногами, море сверху, небо снизу.
	vec2 bend = (c + vec2(bump, -bump) * 0.8) * (0.30 + 0.70 * r * r);
	vec3 back = textureLod(screen, clamp(SCREEN_UV - bend * vec2(0.17, 0.34), vec2(0.004), vec2(0.996)), 3.2).rgb;
	// К краю стекло воды темнеет, у нижней кромки собирается свет неба.
	float rim = smoothstep(0.52, 0.98, r);
	back *= 1.0 - 0.42 * rim * smoothstep(0.55, -0.45, c.y);
	back *= 1.0 + 0.30 * rim * smoothstep(0.1, 0.8, c.y);
	float glint = smoothstep(0.20, 0.0, length((c - vec2(-0.30, -0.36)) * vec2(1.0, 1.5)));
	back += back * 0.28 * glint;
	COLOR = vec4(back, body * info.x * 0.93);
}
