// Общий цвет неба: им красится само небо, туман у горизонта и отражение в воде.
global uniform vec3 sky_top;
global uniform vec3 sky_mid;
global uniform vec3 sky_fog;
global uniform vec3 sky_glow;
global uniform vec3 sky_sun_dir;
global uniform vec3 sea_body;
global uniform float fog_far;

vec3 sky_glow_at(vec3 d) {
	float s = max(dot(d, normalize(sky_sun_dir)), 0.0);
	// Туман у горизонта гасит узкое свечение, остаётся только общее рассеяние.
	return sky_glow * (0.035 * pow(s, 8.0) + (0.16 * pow(s, 45.0) + 0.42 * pow(s, 260.0)) * smoothstep(-0.01, 0.105, d.y));
}

vec3 sky_gradient(vec3 d) {
	float y = max(d.y, 0.0);
	vec3 c = mix(sky_mid, sky_top, smoothstep(0.12, 0.75, y));
	c = mix(sky_fog, c, smoothstep(-0.02, 0.36, y));
	return c;
}
