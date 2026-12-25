shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Трос: лента к камере, тоньше точки экрана не становится.
uniform vec3 p0;
uniform vec3 p1;
uniform float sag = 0.0;
uniform float wob = 0.0;
uniform float waves = 3.0;
uniform float width = 0.019;
uniform vec3 tone = vec3(1.0);
global uniform float wave_time;
varying float along;
varying float side;

vec3 at(float t) {
	vec3 p = mix(p0, p1, t);
	float e = sin(t * PI);
	vec3 d = normalize(p1 - p0 + vec3(0.0001));
	vec3 s = normalize(cross(d, vec3(0.0, 1.0, 0.0001)));
	p.y -= sag * 4.0 * t * (1.0 - t);
	p += (s * sin(t * waves * TAU - wave_time * 31.0) + vec3(0.0, 1.0, 0.0) * cos(t * waves * 5.1 - wave_time * 27.0) * 0.6) * wob * e;
	return p;
}

void vertex() {
	float t = UV.x;
	vec3 p = at(t);
	vec3 d = normalize(at(min(t + 0.01, 1.0)) - at(max(t - 0.01, 0.0)));
	vec3 v = CAMERA_POSITION_WORLD - p;
	float dist = length(v);
	vec3 s = normalize(cross(d, v / dist));
	float px = dist * 1.15 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	float w = max(width * 0.5, px);
	along = t * length(p1 - p0);
	side = UV.y * 2.0 - 1.0;
	VERTEX = p + s * side * w;
	NORMAL = normalize(v);
	BINORMAL = s;
	TANGENT = d;
}

void fragment() {
	float twist = 0.5 + 0.5 * sin(along * 210.0 + side * 2.4);
	ALBEDO = mix(vec3(0.035, 0.032, 0.030), vec3(0.17, 0.155, 0.14), twist * (1.0 - side * side * 0.6)) * tone;
	ROUGHNESS = 0.42;
	METALLIC = 0.35;
}
