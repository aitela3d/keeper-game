// Живое тело: подробная сетка лежит вдоль нескольких цепочек точек и гнётся вместе с ними.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 pts[144];          // xyz место, w толщина
uniform vec4 sides[24];         // куда смотрит правый бок цепочки
uniform vec4 info[24];          // первая точка, число точек, длина в покое, скручивание
uniform float gap = 8.0;           // шаг цепочек в файле модели
uniform float fade = 0.0;
uniform vec3 skin : source_color = vec3(0.10, 0.10, 0.10);
uniform vec3 skin2 : source_color = vec3(0.18, 0.17, 0.16);
uniform vec3 belly : source_color = vec3(0.22, 0.21, 0.20);
uniform vec3 bone : source_color = vec3(0.42, 0.38, 0.30);
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_k = 0.0;
uniform float rough = 0.42;
uniform float grain = 1.0;
uniform float bumps = 1.0;
uniform float film = 0.6;       // мокрая плёнка
uniform float clear = 0.0;      // просвечивает, как медуза
#include "lamp_haze.gdshaderinc"
varying vec3 rest;
varying float around;
varying vec3 wpos;
varying vec3 wnor;

void vertex() {
	int c = clamp(int(round(VERTEX.x / gap)), 0, 23);
	float lx = VERTEX.x - gap * float(c);
	int first = int(info[c].x);
	int count = int(info[c].y);
	float s = VERTEX.y / info[c].z * float(count - 1);
	float t = clamp(s, 0.0, float(count) - 1.001);
	int i = int(floor(t));
	float f = t - float(i);
	vec4 a = pts[first + max(i - 1, 0)];
	vec4 b = pts[first + i];
	vec4 d = pts[first + min(i + 1, count - 1)];
	vec4 e = pts[first + min(i + 2, count - 1)];
	vec4 p = 0.5 * ((2.0 * b) + (d - a) * f + (2.0 * a - 5.0 * b + 4.0 * d - e) * f * f + (3.0 * b - a - 3.0 * d + e) * f * f * f);
	vec3 dir = normalize(0.5 * ((d - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * d - e) * f + 3.0 * (3.0 * b - a - 3.0 * d + e) * f * f).xyz + vec3(0.0, 1e-5, 0.0));
	float tw = info[c].w * t;
	vec3 x = normalize(sides[c].xyz - dir * dot(sides[c].xyz, dir));
	vec3 z = cross(x, dir);
	vec3 x2 = x * cos(tw) + z * sin(tw);
	z = cross(x2, dir);
	around = atan(lx, VERTEX.z) + float(c) * 2.3;
	rest = vec3(lx + float(c) * 1.7, VERTEX.y, VERTEX.z);
	float over = (s - clamp(s, 0.0, float(count) - 1.0)) * info[c].z / float(count - 1);
	VERTEX = p.xyz + (x2 * lx + z * VERTEX.z) * p.w + dir * over;
	NORMAL = normalize(x2 * NORMAL.x + dir * NORMAL.y + z * NORMAL.z);
	wpos = VERTEX;
	wnor = NORMAL;
}

float height(vec2 a, vec2 b) {
	return texture(noise, a).r * 0.6 + texture(noise, b).g * 0.4;
}

void fragment() {
#ifndef CLEAR
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < fade) discard;
#endif
	vec3 q = rest * grain;
	vec2 u1 = vec2(around * 0.35 + q.y * 0.07, q.y * 0.95);
	vec2 u2 = vec2(q.x + q.z * 0.7, q.y) * 1.9;
	vec4 n1 = texture(noise, u1);
	vec4 n2 = texture(noise, u2);
	float feat = COLOR.g;
	float tone = COLOR.b;
	vec3 col = mix(skin, skin2, smoothstep(0.38, 0.70, n1.r * 0.65 + n2.g * 0.35));
	col = mix(col, belly, smoothstep(0.55, 0.95, tone));
	col *= 0.72 + 0.56 * n2.r;
	float is_bone = smoothstep(0.25, 0.45, feat) * (1.0 - smoothstep(0.60, 0.72, feat));
	col = mix(col, bone * (0.6 + 0.7 * n2.b), is_bone);
	float is_glow = smoothstep(0.78, 0.95, feat);
	// Глаз: чёрный и мокрый.
	float is_eye = smoothstep(0.725, 0.74, feat) * (1.0 - smoothstep(0.76, 0.775, feat));
	col = mix(col, vec3(0.006), is_eye);
	col *= mix(0.32, 1.0, COLOR.r);
	vec3 px_ = dFdx(wpos);
	// Поры и складки: наклон поверхности из рисунка шума по соседним точкам экрана.
	float near = clamp(0.010 / max(length(px_), 1e-5), 0.0, 1.0);
	float h = height(u2 * 2.1, u1 * vec2(5.0, 4.0)) * 0.010 * bumps * near + n1.g * 0.02 * bumps;
	vec3 px = dFdx(wpos);
	vec3 py = dFdy(wpos);
	vec3 nn = normalize(wnor);
	if (!FRONT_FACING) nn = -nn;
	vec3 r1 = cross(py, nn);
	vec3 r2 = cross(nn, px);
	float det = dot(px, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	nn = normalize(abs(det) * nn - grad);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = clamp(mix(rough + 0.25 * (n2.r - 0.5), mix(0.34, 0.17, near), film * smoothstep(0.45, 0.75, n1.b)), 0.08, 1.0);
	ROUGHNESS = mix(ROUGHNESS, 0.07, is_eye);
	SPECULAR = mix(0.5, 0.75, film);
	RIM = 0.10 * film;
	RIM_TINT = 0.6;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.4;
	vec3 through = clear * glow * pow(1.0 - abs(dot(nn, normalize(CAMERA_POSITION_WORLD - wpos))), 1.6);
	EMISSION = col * lamp_haze(wpos, nn) + glow * glow_k * is_glow + through * glow_k * 0.35;
#ifdef CLEAR
	float edge = pow(1.0 - abs(dot(nn, normalize(CAMERA_POSITION_WORLD - wpos))), 1.3);
	ALPHA = clamp(mix(1.0, 0.30 + 0.62 * edge + 0.35 * smoothstep(0.55, 0.95, tone) + is_glow, clear) * (1.0 - fade), 0.0, 1.0);
#endif
}
