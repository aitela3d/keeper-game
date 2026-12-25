shader_type fog;
// Низовой туман: стелется по воде и медленно плывёт клочьями.
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float amount = 0.01;
uniform vec3 tint = vec3(0.3);
global uniform float wave_time;

void fog() {
	vec2 p = WORLD_POSITION.xz;
	float a = texture(noise, p / 190.0 + wave_time * vec2(0.0031, 0.0016)).r;
	float b = texture(noise, p / 71.0 - wave_time * vec2(0.0042, -0.0011) + WORLD_POSITION.y * 0.02).g;
	float n = smoothstep(0.42, 0.78, a * 0.62 + b * 0.38);
	float h = exp(-max(WORLD_POSITION.y - 0.5, 0.0) / mix(2.0, 6.5, a));
	float edge = 1.0 - smoothstep(110.0, 148.0, length(p));
	DENSITY = amount * h * (0.18 + 1.6 * n) * edge;
	ALBEDO = vec3(0.9);
	EMISSION = tint * 0.0;
}
