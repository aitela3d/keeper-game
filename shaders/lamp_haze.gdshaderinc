// Отсвет лампы, рассеянный туманом: мягко ложится на башню, плиту и предметы.
global uniform vec3 lamp_glow;
global uniform vec3 lamp_dir;
vec3 lamp_haze(vec3 p, vec3 n) {
	vec3 to = vec3(0.0, 24.0, 0.0) + lamp_dir * 13.0 - p;
	float d2 = dot(to, to);
	float side = 0.30 + 0.70 * smoothstep(-0.5, 1.0, dot(n, to) / sqrt(d2 + 0.01));
	return lamp_glow * side / (1.0 + d2 / 330.0);
}
