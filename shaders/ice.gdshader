shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
// Льдины плывут и качаются на той же волне, что и море, всё считается здесь. hang: сосульки, они растут вместе со снегом.
#include "lamp_haze.gdshaderinc"
global uniform float wave_time;
global uniform float snow_cover;
global uniform vec3 sky_mid;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 waves[8];
uniform vec4 wave_ext[8];
uniform bool hang = false;
uniform float amount = 0.0;
uniform float span = 150.0;
uniform float size = 3.0;
varying vec3 lp;
varying vec3 wp;
varying vec3 wn;
varying float gone;
varying float seed;

void vertex() {
	lp = VERTEX;
	seed = INSTANCE_CUSTOM.x;
	if (hang) {
		float g = smoothstep(seed * 0.55, seed * 0.55 + 0.45, snow_cover);
		VERTEX *= vec3(0.4 + 0.6 * g, g, 0.4 + 0.6 * g);
		gone = step(g, 0.02);
		wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	} else {
		// Течение несёт льдины вдоль ветра, поле замкнуто само на себя.
		vec2 c = MODEL_MATRIX[3].xz + vec2(0.8645, 0.5026) * wave_time * INSTANCE_CUSTOM.y;
		c = mod(c + span, 2.0 * span) - span;
		float far = max(abs(c.x), abs(c.y));
		gone = 1.0 - smoothstep(seed * 0.7, seed * 0.7 + 0.3, amount) * (1.0 - smoothstep(span - 22.0, span - 2.0, far)) * smoothstep(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.z + 5.0, length(c));
		vec3 o = vec3(0.0);
		vec2 tilt = vec2(0.0);
		for (int i = 0; i < 8; i++) {
			vec4 w = waves[i];
			float k = TAU / w.w;
			float a = w.z * exp(-pow(size * 2.0 / w.w, 2.0) * 2.2);
			float ph = k * dot(w.xy, c) - wave_ext[i].x * wave_time + wave_ext[i].y;
			o.y += a * sin(ph);
			o.xz += w.xy * wave_ext[i].z * a * cos(ph);
			tilt += w.xy * k * a * cos(ph);
		}
		vec3 up = normalize(vec3(-tilt.x, 1.0, -tilt.y));
		vec3 p = mat3(MODEL_MATRIX) * VERTEX;
		vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
		vec3 rx = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
		mat3 lean = mat3(rx, up, cross(rx, up));
		wp = lean * p + vec3(c.x + o.x, o.y, c.y + o.z);
		wn = lean * n;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
		NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * wn);
	}
}

void fragment() {
	float dith = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (gone > 0.001 && dith < gone) { discard; }
	vec3 n = normalize(wn);
	vec2 q = lp.xz + seed * 3.7;
	vec4 a = texture(noise, q * 0.16);
	vec4 b = texture(noise, q * 0.9 + lp.y * 0.5);
	vec4 e = texture(noise, vec2(q.x + q.y, lp.y * 3.0) * 0.55);
	float ice = smoothstep(0.62, 0.95, COLOR.g);
	float slush = 1.0 - abs(COLOR.g - 0.5) * 2.0;
	vec3 snow = vec3(0.50, 0.545, 0.58) * (0.70 + 0.42 * a.r + 0.16 * b.g);
	float bare = smoothstep(0.50, 0.66, a.g * 0.7 + b.r * 0.3) * (1.0 - ice);
	vec3 deep = mix(vec3(0.20, 0.31, 0.335), vec3(0.36, 0.45, 0.47), e.r);
	vec3 col = mix(mix(snow, deep * 1.15, bare * 0.6), deep, ice);
	// Ниже воды лёд уходит в зелёную темноту.
	float under = smoothstep(0.10, -0.35, lp.y) * (hang ? 0.0 : 1.0);
	col = mix(col, vec3(0.030, 0.075, 0.078), under * ice);
	if (slush > 0.5 && !hang) {
		// Каша вокруг льдины: мелкие куски, к краю всё реже.
		vec4 f = texture(noise, q * 2.3);
		float th = mix(0.36, 0.68, smoothstep(1.0, 0.45, COLOR.b));
		if (f.r * 0.45 + b.g * 0.35 + a.b * 0.20 < th) { discard; }
		col = mix(snow, deep, 0.35 + 0.4 * f.g) * 0.86;
	}
	float wet = hang ? 0.5 : ice * smoothstep(0.35, 0.05, lp.y);
	ALBEDO = col * mix(0.62, 1.0, COLOR.r);
	ROUGHNESS = mix(0.92, hang ? 0.16 : 0.34, max(ice, bare * 0.7));
	SPECULAR = mix(0.25, 0.55, ice);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + (b.arg - 0.5) * mix(0.35, 0.22, ice)), 0.0)).xyz);
	// Лёд пропускает свет неба насквозь.
	EMISSION = sky_mid * vec3(0.30, 0.42, 0.44) * ice * (hang ? 0.35 : 0.22) * (1.0 - under) + col * lamp_haze(wp, n);
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = mix(ROUGHNESS, 0.2, wet * 0.6);
}
