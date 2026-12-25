shader_type spatial;
render_mode unshaded, cull_disabled;
// Экран радара: бледно-янтарный люминофор, метки гаснут за лучом. Без зелёного свечения.
uniform vec3 center = vec3(0.0);
uniform vec3 side = vec3(1.0, 0.0, 0.0);
uniform vec3 up = vec3(0.0, 1.0, 0.0);
uniform vec4 blips[16];                 // xy место 0..1, z сила, w размер
uniform int count = 0;
uniform float sweep = 0.0;
uniform float heading = 0.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	vec2 q = vec2(dot(p - center, side), dot(p - center, up)) / 0.150;
	float r = length(q);
	float a = atan(q.x, q.y);
	float behind = fract((sweep - a) / TAU);
	float after = exp(-behind * 5.0);
	vec3 amber = vec3(0.95, 0.66, 0.30);
	float v = 0.012 + 0.05 * after;
	float px = fwidth(r) * 1.2;
	for (int i = 1; i < 4; i++) { v += 0.10 * smoothstep(px, 0.0, abs(r - float(i) * 0.25)); }
	v += 0.05 * smoothstep(px, 0.0, min(abs(q.x), abs(q.y)));
	v += 0.30 * smoothstep(0.03, 0.0, abs(sin(a - heading)) * r) * step(0.0, cos(a - heading)) * step(r, 0.96) * 0.35;
	for (int i = 0; i < count; i++) {
		vec2 b = blips[i].xy;
		float ba = atan(b.x, b.y);
		float lit = exp(-fract((sweep - ba) / TAU) * 3.2);
		v += blips[i].z * (0.12 + lit) * smoothstep(blips[i].w, blips[i].w * 0.35, distance(q, b));
	}
	v *= smoothstep(1.0, 0.94, r);
	ALBEDO = vec3(0.010, 0.012, 0.011) + amber * v * 0.85;
}
