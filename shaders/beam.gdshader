shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Луч лампы в тумане: по каждому лучу зрения собирается свет внутри конуса.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 origin;
uniform vec3 dir = vec3(0.0, 0.0, -1.0);
uniform float strength = 1.0;
uniform float extinction = 0.02;
uniform float r0 = 0.42;
uniform float spread = 0.150;
uniform float reach = 145.0;
uniform float far_clip = 320.0;
uniform vec3 tint = vec3(1.0, 0.62, 0.23);
global uniform float wave_time;
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 rd = normalize(wp - ro);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene = length(v.xyz / v.w);
	vec3 o = ro - origin;
	float oz = dot(o, dir);
	float dz = dot(rd, dir);
	vec3 op = o - dir * oz;
	vec3 dp = rd - dir * dz;
	float ra = r0 + spread * oz;
	float a = dot(dp, dp) - spread * spread * dz * dz;
	float b = dot(op, dp) - ra * spread * dz;
	float c = dot(op, op) - ra * ra;
	float t0 = 0.0;
	float t1 = min(scene, far_clip);
	float q = b * b - a * c;
	if (abs(a) > 1e-5) {
		if (q < 0.0 && a > 0.0) discard;
		float s = sqrt(max(q, 0.0));
		float x0 = (-b - s) / a;
		float x1 = (-b + s) / a;
		if (a > 0.0) { t0 = max(t0, x0); t1 = min(t1, x1); }
		else if (c > 0.0) {
			float n = min(x0, x1);
			float f = max(x0, x1);
			if (dz > 0.0) t0 = max(t0, f); else t1 = min(t1, n);
		}
	}
	// Обрезка по длине луча.
	if (abs(dz) > 1e-5) {
		float za = -oz / dz;
		float zb = (reach - oz) / dz;
		t0 = max(t0, min(za, zb));
		t1 = min(t1, max(za, zb));
	}
	if (t1 <= t0) discard;
	float jit = fract(52.9829189 * fract(dot(FRAGCOORD.xy + fract(TIME * 7.0) * 61.0, vec2(0.06711056, 0.00583715))));
	const int N = 7;
	float step_len = (t1 - t0) / float(N);
	float sum = 0.0;
	for (int i = 0; i < N; i++) {
		float t = t0 + (float(i) + jit) * step_len;
		vec3 p = o + rd * t;
		float z = max(dot(p, dir), 0.0);
		float rr = r0 + spread * z;
		float x = length(p - dir * z) / rr;
		float core = exp(-x * x * 3.4) * smoothstep(1.0, 0.55, x);
		vec3 wpos = p + origin;
		vec2 nn = texture(noise, wpos.xz / 34.0 + wpos.y * 0.03 + wave_time * vec2(0.013, 0.008)).rg;
		float fog = 0.62 + 0.95 * smoothstep(0.30, 0.80, nn.x * 0.65 + nn.y * 0.35);
		float fall = 1.0 / (rr * rr * 0.30 + 0.70);
		sum += core * fog * fall * exp(-z * extinction) * exp(-t * extinction * 0.35) * smoothstep(0.6, 6.0, t) * smoothstep(reach, reach * 0.55, z);
	}
	float along = dot(rd, dir);
	float facing = (0.95 + 0.9 * pow(max(-along, 0.0), 6.0)) * mix(1.0, 0.052 / max(strength, 0.8), smoothstep(0.30, 0.97, along));
	ALBEDO = tint * sum * step_len * strength * facing * 0.42;
}
