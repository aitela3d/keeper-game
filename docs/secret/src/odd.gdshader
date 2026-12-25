shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Необычные поверхности странных находок. mode выбирает рисунок.
uniform int mode = 0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pic : source_color, filter_linear_mipmap_anisotropic;
instance uniform float fade = 0.0;
instance uniform float wet_now = 0.0;
global uniform float wave_time;
varying vec3 rest;
varying vec3 wpos;
varying vec3 wnor;
void vertex() {
	rest = VERTEX;
	if (mode == 0) VERTEX.y += (0.012 * sin(VERTEX.x * 60.0 + wave_time * 3.1) + 0.010 * sin(VERTEX.z * 71.0 - wave_time * 2.6)) * smoothstep(0.11, 0.13, VERTEX.y);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < fade) discard;
	vec3 view = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 nn = normalize(wnor);
	vec4 n = texture(noise, rest.xz * 6.0 + rest.y * 3.0 + vec2(wave_time * 0.04, 0.0));
	vec3 col = vec3(0.2);
	vec3 glow = vec3(0.0);
	float rough = 0.5;
	if (mode == 0) {            // море в бутылке
		float crest = smoothstep(0.128, 0.150, rest.y + 0.02 * n.r);
		col = mix(vec3(0.010, 0.045, 0.050), vec3(0.45, 0.50, 0.50), crest * smoothstep(0.45, 0.7, n.g));
		rough = 0.15;
	} else if (mode == 1) {     // туча
		col = vec3(0.075, 0.080, 0.090) * (0.6 + 0.9 * n.r);
		glow = vec3(0.35, 0.40, 0.5) * 0.35 * step(0.965, fract(sin(floor(wave_time * 7.0)) * 91.7));
		rough = 1.0;
	} else if (mode == 2) {     // молния: редкие вспышки
		float on = step(0.93, fract(sin(floor(wave_time * 7.0)) * 91.7)) + 0.03;
		col = vec3(0.3);
		glow = vec3(0.75, 0.82, 1.0) * 5.0 * on;
	} else if (mode == 3) {     // тёплый снег
		col = vec3(0.50, 0.50, 0.49) * (0.80 + 0.2 * n.r);
		glow = vec3(0.30, 0.17, 0.08) * 0.35 * (0.8 + 0.2 * sin(wave_time * 0.9));
		rough = 0.9;
	} else if (mode == 4) {     // отражение, которое догоняет
		float lag = 0.34 * sin(wave_time * 0.37) + 0.12 * sin(wave_time * 0.91);
		vec3 r = reflect(-view, nn);
		float c = cos(lag), s = sin(lag);
		r = vec3(r.x * c - r.z * s, r.y, r.x * s + r.z * c);
		float h = r.y + 0.05 * lag;
		vec3 sky = mix(vec3(0.30, 0.34, 0.37), vec3(0.17, 0.21, 0.25), smoothstep(0.0, 0.7, h));
		vec3 sea = mix(vec3(0.05, 0.09, 0.10), vec3(0.16, 0.21, 0.23), smoothstep(-0.35, 0.0, h) * (0.7 + 0.6 * texture(noise, vec2(r.x * 1.4, h * 9.0) + wave_time * 0.01).g));
		vec3 img = mix(sea, sky, smoothstep(-0.012, 0.012, h));
		float spot = smoothstep(0.56, 0.78, texture(noise, rest.xy * 3.0).r) * 0.75 + smoothstep(0.24, 0.30, length((rest.xy - vec2(0.0, 0.36)) * vec2(1.39, 1.0))) * 0.4;
		col = mix(vec3(0.02), vec3(0.09, 0.075, 0.055), clamp(spot, 0.0, 1.0));
		glow = img * (1.0 - clamp(spot, 0.0, 1.0)) * 0.55;
		rough = 0.12;
	} else if (mode == 5) {     // тьма вместо пламени
		col = vec3(0.0);
		rough = 1.0;
	} else if (mode == 6) {     // чужой дождь за стеклом
		vec2 p = vec2(rest.x, rest.y);
		float back = texture(noise, p * vec2(0.55, 0.4) + 0.2).r;
		vec3 far = mix(vec3(0.045, 0.060, 0.075), vec3(0.16, 0.19, 0.21), smoothstep(0.25, 0.85, p.y + 0.35 * (back - 0.5)));
		vec2 lamp = p - vec2(0.17, 0.44);
		far += vec3(0.95, 0.60, 0.28) * 0.55 * exp(-dot(lamp, lamp) * 150.0) + vec3(0.9, 0.62, 0.34) * 0.10 * exp(-dot(lamp, lamp) * 14.0);
		vec2 g = vec2(p.x * 46.0, 0.0);
		float id = hash(vec2(floor(g.x), 3.0));
		float y = p.y * (1.6 + id) + wave_time * (0.16 + 0.34 * id) + id * 7.0;
		float head = fract(y);
		float w = abs(fract(g.x) - 0.5 + 0.22 * sin(p.y * 23.0 + id * 30.0));
		float run = smoothstep(0.20, 0.05, w) * step(0.45, id) * smoothstep(0.0, 0.06, head) * smoothstep(0.75, 0.06, head);
		vec2 dcell = floor(p * 60.0);
		vec2 dp = fract(p * 60.0) - 0.5 - 0.3 * (vec2(hash(dcell), hash(dcell + 9.0)) - 0.5);
		float drop = smoothstep(0.26, 0.12, length(dp)) * step(0.62, hash(dcell + 4.0));
		far *= 1.0 - 0.25 * drop;
		far += vec3(0.20, 0.23, 0.25) * (run * 0.55 + drop * 0.35);
		float slant = texture(noise, vec2(p.x * 9.0 + p.y * 1.2, p.y * 0.5 + wave_time * 1.7)).g;
		far += vec3(0.12) * smoothstep(0.62, 0.85, slant);
		col = vec3(0.01);
		glow = far * 0.75;
		rough = 0.08;
	} else if (mode == 7) {     // небо и вода, свёрнутые в рулон
		float x = rest.x / 0.46 + 0.02 * sin(rest.y * 40.0 + rest.z * 30.0);
		vec3 sky = mix(vec3(0.62, 0.40, 0.24), vec3(0.16, 0.22, 0.30), smoothstep(0.0, 0.75, x));
		vec3 sea = mix(vec3(0.30, 0.22, 0.16), vec3(0.012, 0.040, 0.050), smoothstep(0.0, -0.55, x));
		sea *= 0.75 + 0.6 * texture(noise, vec2(rest.x * 9.0, rest.y * 1.4 + rest.z * 1.7) + wave_time * 0.012).g;
		col = mix(sea, sky, smoothstep(-0.006, 0.006, x));
		glow = col * 0.30 + vec3(1.0, 0.72, 0.42) * 0.9 * exp(-abs(x) * 70.0);
		rough = mix(0.12, 0.9, step(0.0, x));
	} else if (mode == 8) {     // резиновая утка
		col = mix(vec3(0.42, 0.27, 0.035), vec3(0.20, 0.13, 0.03), smoothstep(0.45, 0.8, n.r) * 0.7);
		rough = 0.42;
	} else if (mode == 9) {     // чай, ещё тёплый
		col = vec3(0.055, 0.020, 0.007);
		glow = vec3(0.05, 0.02, 0.008) * smoothstep(0.5, 0.8, texture(noise, rest.xz * 5.0 + wave_time * 0.02).r);
		rough = 0.05;
	} else if (mode == 10 || mode == 11 || mode == 12) {    // снимок или надпись
		vec2 uv = mode == 12 ? vec2(rest.x / 0.37, rest.z / 0.19) + 0.5 : vec2(rest.x / 0.352, rest.z / 0.252) + 0.5;
		vec4 t = texture(pic, uv);
		if (mode == 12) {
			if (t.r > 0.5) discard;
			col = vec3(0.012);
		} else {
			float l = dot(t.rgb, vec3(0.3, 0.6, 0.1));
			col = mix(vec3(l) * vec3(1.02, 0.93, 0.78), t.rgb, mode == 11 ? 0.75 : 0.15) * 0.9 + 0.012;
			col = mix(col, vec3(0.30, 0.25, 0.17), 0.22 * smoothstep(0.62, 0.85, texture(noise, uv * 1.7).r) + 0.5 * smoothstep(0.40, 0.52, max(abs(uv.x - 0.5), abs(uv.y - 0.5))));
		}
		rough = 0.35;
	}
	ALBEDO = col;
	EMISSION = glow;
	ROUGHNESS = rough;
	SPECULAR = mode == 5 ? 0.0 : 0.5;
}
