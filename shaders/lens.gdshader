shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_never;
// Старая линза маяка: толстое зеленоватое стекло, соль в углах граней, царапины.
// Лампа видна через каждую призму отдельным бликом, а не ровным свечением.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float power = 0.0;
uniform float bulb = 0.0;
global uniform vec3 sky_mid;
varying vec3 lp;
varying vec3 ln;
varying vec3 eye;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float miss(vec3 from, vec3 dir) {
	return length(from + dir * max(dot(-from, dir), 0.0));
}

void fragment() {
	vec3 v = normalize(lp - eye);
	vec3 n = normalize(ln);
	if (dot(n, v) > 0.0) { n = -n; }
	float face = abs(dot(n, v));
	vec2 uv = vec2(atan(lp.x, lp.z) * 0.62, lp.y);
	vec4 a = texture(noise, uv * 0.9);
	vec4 b = texture(noise, uv * vec2(4.0, 5.3));
	vec4 c = texture(noise, uv * vec2(11.0, 1.7));
	float dust = smoothstep(0.42, 0.78, a.r * 0.65 + b.g * 0.35);
	float rim = COLOR.g;
	float grime = clamp(dust * 0.55 + rim * 0.45 * smoothstep(0.3, 0.7, b.r) + (1.0 - COLOR.r) * 0.5, 0.0, 1.0);
	float scr = smoothstep(0.70, 0.80, c.b) * smoothstep(0.5, 0.7, a.g);
	// Волнистая поверхность литого стекла.
	vec3 wob = (vec3(b.r, a.b, b.b) - 0.5) * 0.22;
	float body = pow(1.0 - face, 2.2);
	if (bulb > 0.5) {
		float core = pow(face, 1.6);
		ALBEDO = vec3(0.10, 0.10, 0.09);
		EMISSION = vec3(1.0, 0.74, 0.42) * power * (0.8 + 7.0 * core) + vec3(0.03) * dust;
		ALPHA = clamp(0.10 + body * 0.5 + dust * 0.10 + power * (0.25 + 0.5 * core), 0.0, 0.95);
		ROUGHNESS = 0.08 + dust * 0.3;
		SPECULAR = 0.6;
	} else {
		vec3 r1 = refract(v, normalize(n + wob), 0.66);
		vec3 r2 = refract(v, normalize(n * 0.8 + wob * 1.8), 0.72);
		float hit = smoothstep(0.17, 0.02, miss(lp, r1)) + 0.45 * smoothstep(0.30, 0.04, miss(lp, r2));
		float wide = exp(-miss(lp, v) * 5.0);
		vec3 warm = vec3(1.0, 0.70, 0.36);
		vec3 glow = warm * power * (hit * 3.4 * (1.0 - grime * 0.6) + wide * 0.42 + grime * 0.30 + rim * 0.35 + 0.05);
		// Издали отдельные призмы сливаются в один тёплый огонь.
		glow += warm * power * 2.4 * smoothstep(3.0, 26.0, length(eye - lp));
		glow += vec3(0.30, 0.42, 0.34) * power * 0.10 * body;
		ALBEDO = mix(vec3(0.030, 0.052, 0.044), vec3(0.42, 0.40, 0.35), grime * 0.75 + scr * 0.4);
		EMISSION = glow + sky_mid * vec3(0.55, 0.75, 0.66) * (0.10 * body + 0.05 * grime);
		ALPHA = clamp(0.20 + body * 0.55 + grime * 0.42 + rim * 0.22 + scr * 0.25 + hit * power * 0.6, 0.0, 0.94);
		ROUGHNESS = clamp(0.07 + grime * 0.55, 0.05, 0.9);
		SPECULAR = 0.75;
	}
}
