// Дождь: есть ли над точкой небо и куда упала капля.
global uniform vec3 gale;
global uniform vec2 rooms_on;           // видна ли комната с витриной, мастерская

float in_box(vec3 p, vec3 c, vec3 h) {
	vec3 a = abs(p - c) - h;
	return step(max(a.x, max(a.y, a.z)), 0.0);
}

// 1 под открытым небом, 0 под крышей. Маяк круглый: плита, над ней галерея, над ней купол. Косой дождь задувает под край.
float open_sky(vec3 p, vec3 n) {
	vec2 q = p.xz + n.xz * 0.25;
	bool low = p.y < 23.7;
	vec2 from = q - gale.xy * ((low ? 23.8 : 27.4) - p.y);
	float rim = low ? 4.6 : 2.45;
	float o = p.y > 27.4 ? 1.0 : smoothstep(rim - 0.25, rim + 0.25, length(from));
	// Внутри башни сухо при любом ветре.
	o *= low ? smoothstep(3.10, 3.35, length(p.xz)) : 1.0;
	o *= 1.0 - rooms_on.x * in_box(p, vec3(-5.72, 22.2, 0.0), vec3(4.7, 1.95, 4.7));
	o *= 1.0 - rooms_on.y * in_box(p, vec3(0.0, 9.6, -5.05), vec3(3.8, 1.75, 3.7));
	return o;
}

// Можно ли капле или снежинке быть в этой точке: ни под куполом, ни под галереей, ни под плитой.
bool in_open_air(vec3 p) {
	if (p.y < 6.4 && length(p.xz - gale.xy * (6.4 - p.y)) < 10.9) { return false; }
	return open_sky(p, vec3(0.0)) > 0.5;
}

vec4 drop_hash(vec3 p) {
	vec4 q = fract(p.xyzx * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// Круги от капель. В каждой клетке свои часы, и каждый раз капля падает в новое место или не падает вовсе.
vec2 drop_rings(vec2 p, float cell, float size, float time, float chance) {
	vec2 g = p / cell;
	vec2 id = floor(g);
	vec4 h = drop_hash(vec3(id, 7.0));
	float t = time * (0.45 + 0.65 * h.x) + h.y * 17.0;
	vec4 k = drop_hash(vec3(id, floor(t) + 19.0));
	float f = fract(t) * (2.2 + 1.2 * k.w);
	if (k.z > chance || f > 1.0) { return vec2(0.0); }
	vec2 d = (g - id - 0.22 - 0.56 * k.xy) * cell;
	float r = length(d);
	float x = r / size - f * (0.7 + 0.3 * k.w);
	float ring = sin(x * 16.0) * smoothstep(0.26, 0.0, abs(x)) * (1.0 - f) * (1.0 - f);
	return d / max(r, 0.004) * ring;
}
