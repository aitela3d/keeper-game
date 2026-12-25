shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Рыба: цвет по точкам, чешуя и слизь считаются здесь. Цвет вершины: корень из цвета, A род поверхности.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float fade = 0.0;
instance uniform float wet_now = 0.0;
instance uniform float swim = 0.0;      // размах изгиба тела
#include "lamp_haze.gdshaderinc"
global uniform float wave_time;
varying vec3 rest;
varying vec3 rnor;
varying vec3 wpos;
varying vec3 wnor;

void vertex() {
	rest = VERTEX;
	rnor = NORMAL;
	float k = smoothstep(-0.35, 0.5, VERTEX.x);
	float a = VERTEX.x * 6.5 - wave_time * 9.0;
	VERTEX.z += swim * (0.15 + k * k) * sin(a);
	NORMAL.x -= NORMAL.z * swim * (0.15 + k * k) * 6.5 * cos(a);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnor = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Черепица чешуек: высота и край.
vec2 scales(vec2 p) {
	p *= vec2(104.0, 122.0);
	float row = floor(p.y);
	float best = 0.0;
	float rim = 0.0;
	for (int i = 0; i < 2; i++) {
		float r = row + float(i);
		vec2 c = vec2(floor(p.x + 0.5 * mod(r, 2.0)) + 0.5 - 0.5 * mod(r, 2.0), r + 0.5);
		vec2 d = (p - c) * vec2(1.0, 0.75);
		float l = length(d);
		float h = (1.0 - smoothstep(0.35, 0.62, l)) * (0.6 + 0.4 * (p.x - c.x));
		if (h > best) { best = h; rim = smoothstep(0.32, 0.52, l); }
	}
	return vec2(best, rim);
}

void fragment() {
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < fade) discard;
	vec3 col = COLOR.rgb * COLOR.rgb;
	col = mix(vec3(dot(col, vec3(0.3, 0.6, 0.1))), col, 0.80);
	float kind = COLOR.a;
	vec3 nn = normalize(wnor);
	if (!FRONT_FACING) nn = -nn;
	vec3 view = normalize(CAMERA_POSITION_WORLD - wpos);
	float up = smoothstep(0.55, 0.85, abs(rnor.y));
	vec2 uv = mix(rest.xy, rest.xz, up);
	vec4 n1 = texture(noise, uv * 3.1);
	vec4 n2 = texture(noise, uv * 13.0 + 0.3);
	float scaly = 1.0 - smoothstep(0.44, 0.52, kind);
	float fin = smoothstep(0.50, 0.54, kind) * (1.0 - smoothstep(0.58, 0.64, kind));
	float is_eye = smoothstep(0.90, 0.97, kind);
	// Чешуя видна вблизи, дальше сливается в ровный блеск.
	float px = length(fwidth(uv)) * 112.0;
	float seen = scaly * (1.0 - smoothstep(0.35, 0.9, px));
	vec2 sc = seen > 0.01 ? scales(uv) : vec2(0.5, 0.0);
	col *= 0.82 + 0.36 * n1.r;
	col *= mix(1.0, 0.84 + 0.24 * sc.x, seen);
	float facing = abs(dot(nn, view));
	vec3 sheen = vec3(0.92, 0.98, 1.04) + 0.12 * cos(vec3(0.0, 2.1, 4.2) + facing * 7.0 + n1.g * 4.0);
	col *= mix(vec3(1.0), sheen, scaly * 0.8);
	float h = (sc.x * 0.0009 * seen + n2.r * mix(0.0016, 0.0004, fin) * (1.0 - is_eye) + n1.g * 0.004 * (1.0 - scaly) * (1.0 - is_eye) * (1.0 - fin)) * length(MODEL_MATRIX[0].xyz);
	vec3 gx = dFdx(wpos);
	vec3 gy = dFdy(wpos);
	vec3 r1 = cross(gy, nn);
	vec3 r2 = cross(nn, gx);
	float det = dot(gx, r1);
	nn = normalize(abs(det) * nn - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = col;
	float slime = smoothstep(0.35, 0.75, n1.b);
	ROUGHNESS = mix(mix(0.44, 0.28, slime), mix(0.46, 0.34, slime), scaly);
	ROUGHNESS = mix(ROUGHNESS, 0.5, fin);
	ROUGHNESS = mix(ROUGHNESS, 0.14, is_eye);
	METALLIC = 0.26 * scaly * smoothstep(0.10, 0.40, dot(col, vec3(0.33)));
	SPECULAR = mix(0.6, 0.8, is_eye);
	BACKLIGHT = col * fin * 0.7;
	EMISSION = col * lamp_haze(wpos, nn);
}
