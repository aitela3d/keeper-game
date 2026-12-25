// Море. FINE: самая чёткая рябь вдали, PLAIN: без кругов от дождя и отражения опор.
#include "sky_common.gdshaderinc"
#include "rainfall.gdshaderinc"

global uniform float wave_time;
global uniform float rain_amount;
global uniform float sea_state;
global uniform vec3 lamp_glow;
global uniform vec3 lamp_dir;

const int WAVES = 8;
uniform vec4 waves[8];      // направление xz, амплитуда, длина волны
uniform vec4 wave_ext[8];   // скорость фазы, сдвиг, крутизна
uniform vec4 touches[10];    // что стоит в воде: x, z, радиус, сила пены
uniform int touch_count = 0;
uniform vec4 legs[4];       // опоры: x, z, радиус
#ifdef FINE
uniform sampler2DArray ripple : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D foam_tex : repeat_enable, filter_linear_mipmap_anisotropic;
#define SHARP 0.0
#else
uniform sampler2DArray ripple : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_tex : repeat_enable, filter_linear_mipmap;
// Без анизотропии даль мылится: берём слой на ступень чётче.
#define SHARP -1.1
#endif
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 slab;          // радиус плиты, низ, верх
uniform vec3 tower;         // радиус, низ, верх
uniform float foam_amount = 1.0;
uniform float lift = 0.0;            // всё море разом
uniform vec4 shadow_at = vec4(0.0);  // тень в глубине: x, z, полудлина, сила
uniform vec3 shadow_dir = vec3(1.0, 0.0, 9.0);
uniform vec4 deep[12];               // огни в глубине: x, z, размер, сила
uniform int deep_count = 0;
uniform vec3 deep_color = vec3(0.0);
global uniform float plankton;

varying vec2 rest;
varying float crest;

vec3 gerstner(vec2 p, float dist, out float jac) {
	vec3 o = vec3(0.0);
	jac = 0.0;
	for (int i = 0; i < WAVES; i++) {
		vec4 w = waves[i];
		float k = TAU / w.w;
		float a = w.z * (1.0 - smoothstep(w.w * 18.0, w.w * 60.0, dist));
		float ph = k * dot(w.xy, p) - wave_ext[i].x * wave_time + wave_ext[i].y;
		float q = wave_ext[i].z;
		o.y += a * sin(ph);
		o.xz += w.xy * (q * a * cos(ph));
		jac += q * a * k * sin(ph);
	}
	return o;
}

float lift_of(float h) { return clamp(h * 0.55 + 0.6, 0.0, 1.4); }

void vertex() {
	rest = VERTEX.xz;
	float jac;
	vec3 o = gerstner(rest, length(rest), jac);
	VERTEX += o + vec3(0.0, lift, 0.0);
	crest = jac;
}

vec4 ripple_at(vec2 uv, float speed) {
	float f = fract(wave_time * speed / 8.0) * 64.0;
	float f0 = floor(f);
	return mix(texture(ripple, vec3(uv, f0), SHARP), texture(ripple, vec3(uv, mod(f0 + 1.0, 64.0)), SHARP), f - f0);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 vdir = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float dist = length(VERTEX);

	// Наклон крупной волны считается в каждой точке, без граней сетки.
	vec2 slope = vec2(0.0);
	float jac = 0.0;
	float height = 0.0;
	for (int i = 0; i < WAVES; i++) {
		vec4 w = waves[i];
		float k = TAU / w.w;
		float a = w.z * (1.0 - smoothstep(w.w * 18.0, w.w * 60.0, dist));
		float ph = k * dot(w.xy, rest) - wave_ext[i].x * wave_time + wave_ext[i].y;
		slope += w.xy * (k * a * cos(ph));
		jac += wave_ext[i].z * a * k * sin(ph);
		height += a * sin(ph);
	}
	slope /= max(1.0 - jac, 0.35);

	// Рябь: три масштаба одного рассчитанного моря, повёрнутые друг к другу.
	vec4 r1 = ripple_at(rest / 24.0, 1.0);
	vec2 u2 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * rest;
	vec4 r2 = ripple_at(u2 / 6.7 + 0.31, 1.9);
	vec4 r3 = ripple_at(mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * rest / 83.0, 0.55);
	vec2 s1 = (r1.xy - 0.5) * 1.6;
	vec2 s2 = (r2.xy - 0.5) * 1.6;
	s2 = vec2(0.8 * s2.x + 0.6 * s2.y, -0.6 * s2.x + 0.8 * s2.y);
	vec2 s3 = (r3.xy - 0.5) * 1.6;
	float gust = textureLod(noise, rest / 210.0 + wave_time * vec2(0.006, 0.003), 0.0).r;
	float rough_sea = mix(0.75, 1.25, gust) * mix(0.8, 1.15, clamp(sea_state - 0.5, 0.0, 1.0));
	// В штиль рябь почти исчезает, остаётся зеркало.
	rough_sea *= mix(0.07, 1.0, smoothstep(0.0, 0.55, sea_state));
	slope += (s1 * 1.55 + s2 * 0.60 * exp(-dist * 0.012) + s3 * 1.45) * rough_sea;
#ifndef PLAIN
	if (rain_amount > 0.01 && dist < 60.0) {
		slope += (drop_rings(world.xz, 0.62, 0.15, wave_time, 0.75) + drop_rings(world.zx + 31.7, 0.47, 0.11, wave_time, 0.75)) * 0.42 * rain_amount * (1.0 - smoothstep(18.0, 55.0, dist));
	}
#endif
	// Ночью блик лампы и луны лежал крупными пятнами. Мелкая рябь дробит его на тонкие штрихи.
	float day = smoothstep(0.012, 0.16, dot(sky_mid, vec3(0.3333)));
	vec2 fine = vec2(0.0);
	if (day < 0.99 && dist < 110.0) {
		vec4 r4 = ripple_at(mat2(vec2(0.62, -0.78), vec2(0.78, 0.62)) * rest / 3.4, 2.0);
		fine = (r4.xy - 0.5) * 1.6;
		fine = vec2(0.62 * fine.x - 0.78 * fine.y, 0.78 * fine.x + 0.62 * fine.y) * 0.95 * rough_sea * (1.0 - day) * (1.0 - smoothstep(20.0, 110.0, dist));
	}
	slope += fine;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));

	// Отражение. Вдали неразличимая рябь поднимает взгляд от горизонта, иначе море превращается в зеркало.
	float far = 1.0 - exp(-dist * 0.010);
	float nv = max(dot(n, vdir), 0.0);
	nv = max(nv, 0.04) + 0.12 + far * 0.22;
	float fres = 0.02 + 0.98 * pow(1.0 - clamp(nv, 0.0, 1.0), 5.0);
	vec3 rd = reflect(-vdir, n);
	rd.y = abs(rd.y) + far * 0.10;
	rd = normalize(rd);
	vec3 refl = sky_gradient(rd) + sky_glow_at(rd) * mix(1.0, 0.6, far);

	// Плита и башня отражаются по точной геометрии.
	float hit = 0.0;
#ifndef PLAIN
	// Дальше отражение башни теряется в тумане, считать его незачем.
	if (rd.y > 0.01 && dot(world.xz, world.xz) < 8100.0) {
		vec3 p = world + rd * ((slab.y - world.y) / rd.y);
		hit = 1.0 - smoothstep(slab.x - 0.8, slab.x + 0.8, length(p.xz));
		float a = dot(rd.xz, rd.xz);
		float b = dot(world.xz, rd.xz);
		float t = -b / max(a, 1e-4);
		if (t > 0.0) {
			vec3 q = world + rd * t;
			float inside = 1.0 - smoothstep(tower.x - 0.5, tower.x + 0.7, length(q.xz));
			hit = max(hit, inside * step(tower.y, q.y) * (1.0 - smoothstep(tower.z - 1.0, tower.z + 1.0, q.y)));
		}
		for (int i = 0; i < 4; i++) {
			vec2 o = world.xz - legs[i].xy;
			float tl = -dot(o, rd.xz) / max(a, 1e-4);
			if (tl > 0.0) {
				float dd = length(o + rd.xz * tl);
				float yl = world.y + rd.y * tl;
				hit = max(hit, (1.0 - smoothstep(legs[i].z - 0.2, legs[i].z + 0.4, dd)) * step(yl, slab.y));
			}
		}
	}
#endif
	refl *= 0.72;
	refl = mix(refl, sky_fog * vec3(0.16, 0.14, 0.13), hit * 0.85);

	// Плита закрывает небо над водой.
	float under = 1.0 - smoothstep(slab.x - 5.0, slab.x + 5.0, length(world.xz));
	float shade = 1.0 - 0.55 * under;

	// Толща воды: светлее на гребнях, где волна тонкая.
	float rise = clamp(height * 0.55 + 0.35, 0.0, 1.6);
	float face = clamp(1.0 - dot(slope, normalize(sky_sun_dir.xz + 1e-3)) * 1.15 - 0.35 * dot(slope, vec2(0.86, 0.5)), 0.35, 1.9);
	vec3 body = sea_body * (0.44 + 0.42 * rise) * mix(1.0, face, 0.9) * shade;
	float thin = smoothstep(0.15, 1.1, height + jac * 1.2) * pow(1.0 - nv, 2.0);
	body += sea_body * vec3(0.7, 1.5, 1.35) * thin * 0.9;

	// Пена: гребни, рябь, опоры.
	float legs_foam = 0.0;
	vec2 drift = vec2(0.86, 0.5);
	for (int i = 0; i < 4; i++) {
		vec2 o = world.xz - legs[i].xy;
		float along = dot(o, drift);
		float d = length(o - drift * clamp(along, 0.0, 6.0) * 0.6) - legs[i].z;
		legs_foam = max(legs_foam, exp(-max(d, 0.0) * 0.75));
	}
	float dark = 0.0;
	for (int i = 0; i < touch_count; i++) {
		vec2 o = world.xz - touches[i].xy;
		float along = dot(o, drift);
		float d = length(o - drift * clamp(along, 0.0, touches[i].z * 3.0) * 0.7) - touches[i].z;
		legs_foam = max(legs_foam, touches[i].w * exp(-max(d, 0.0) * 1.9));
		dark = max(dark, exp(-max(length(o) - touches[i].z, 0.0) * 1.3 / max(touches[i].z, 0.3)));
	}
	shade *= 1.0 - 0.55 * dark;
	vec2 swim = vec2(sin(rest.y * 0.23 + wave_time * 0.16), cos(rest.x * 0.21 - wave_time * 0.13));
	float ring = length(world.xz - drift * 4.0 + swim * 1.6);
	float patchy = textureLod(noise, rest / 46.0 - wave_time * 0.003, 0.0).r;
	float swirl = (1.0 - smoothstep(12.0, 27.0, ring + (patchy - 0.5) * 18.0));
	vec3 fa = texture(foam_tex, (rest + swim * 1.1) / 27.0 + wave_time * vec2(0.0016, 0.0009), SHARP).rgb;
	vec3 fb = texture(foam_tex, (rest.yx + swim) / 9.5 - wave_time * vec2(0.0026, -0.0018), SHARP).rgb;
	float cover = clamp(legs_foam * 0.95 + swirl * mix(0.42, 0.78, smoothstep(0.3, 0.75, patchy)), 0.0, 1.0);
	float cap = smoothstep(0.30, 0.62, jac * 0.9 + (r1.a + r3.a * 0.8) * 0.42 + (gust - 0.5) * 0.5 + (sea_state - 1.0) * 0.18);
	float web = fa.r * 0.86 + fb.r * 0.22 * (0.4 + fa.g) + fb.b * 0.05;
	float lace = smoothstep(1.04 - cover, 1.30 - cover, web) * smoothstep(0.02, 0.2, cover);
	// Гребень рвётся узкими полосами поперёк ветра.
	vec2 wd = vec2(0.8645, 0.5026);
	vec2 cr = vec2(dot(rest, wd), dot(rest, vec2(-wd.y, wd.x)));
	float tear = texture(foam_tex, vec2(cr.x / 4.6, cr.y / 17.0) + wave_time * vec2(-0.012, 0.002), SHARP).r;
	float white = smoothstep(0.78, 1.12, cap * 0.86 + tear * 0.52 + fb.r * 0.14 - 0.12 + (r2.a - 0.3) * 0.25) * smoothstep(0.34, 0.8, cap);
	float trail = smoothstep(0.55, 1.2, (r1.a * 0.9 + jac * 0.6) + web * 0.35) * 0.35;
	float foam = clamp(max(lace * 0.92, max(white, trail)) * foam_amount, 0.0, 1.0) * (1.0 - far * 0.55);
	// Вблизи пена не сплошная: сетка пузырей с дырами, по краям рвётся на нити.
	float bright = 1.0;
	float close = 1.0 - smoothstep(26.0, 80.0, dist);
	if (foam > 0.004 && close > 0.0) {
		vec2 fr = mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83)) * (rest + swim * 0.8);
		vec3 fc = texture(foam_tex, fr / 4.3 + wave_time * vec2(0.004, -0.003), SHARP).rgb;
		vec3 fd = texture(foam_tex, fr.yx / 1.45 - wave_time * vec2(0.006, 0.002), SHARP).rgb;
		float net = fc.r * 0.80 + fd.r * 0.34 + (fc.g - 0.5) * 0.35;
		foam *= mix(1.0, smoothstep(0.66 - foam * 0.62, 1.02 - foam * 0.62, net), close);
		bright = mix(1.0, 0.55 + 0.75 * smoothstep(0.15, 0.85, net), close);
	}
	// Ночью пену освещают небо и рассеянный свет лампы, поэтому она серая и неяркая.
	bright *= mix(0.8, 1.0, day);
	body = mix(body, sea_body * vec3(1.7, 2.5, 2.35), clamp(cover * 0.55 * smoothstep(0.15, 0.9, web + cover * 0.4), 0.0, 1.0) * shade);

	if (shadow_at.w > 0.001) {
		// Огромное тело: сужается к хвосту, края размыты толщей воды.
		vec2 o = world.xz - shadow_at.xy - slope * 2.0;
		float along = dot(o, shadow_dir.xy) / shadow_at.z;
		float wide = shadow_dir.z * (along > 0.0 ? sqrt(max(1.0 - along * along, 0.0)) : mix(1.0, 0.16, smoothstep(0.0, -0.85, along)) * smoothstep(-1.0, -0.96, along));
		float fluke = 0.75 * shadow_dir.z * exp(-pow((along + 0.93) / 0.045, 2.0));
		float fin = 1.0 * shadow_dir.z * exp(-pow((along - 0.42 + abs(dot(o, vec2(-shadow_dir.y, shadow_dir.x))) * 0.012) / 0.05, 2.0));
		float side = abs(dot(o, vec2(-shadow_dir.y, shadow_dir.x)));
		float w = max(wide, max(fluke, wide + fin));
		float s = smoothstep(w + 2.6, w - 2.2, side) * step(abs(along), 1.02) * shadow_at.w;
		body *= 1.0 - 0.88 * s;
		refl *= 1.0 - 0.45 * s;
	}
	if (deep_count > 0) {
		vec3 g = vec3(0.0);
		for (int i = 0; i < deep_count; i++) {
			float d = length(world.xz - deep[i].xy - slope * 1.6) / deep[i].z;
			g += deep_color * deep[i].w * (exp(-d * d * 1.6) + 0.16 * exp(-d * 0.75));
		}
		body += g * (0.55 + 0.45 * lift_of(height));
	}

	vec3 amb = (sky_mid * 0.55 + sky_top * 0.30) * shade;
	vec3 col = mix(body, refl * mix(1.0, shade, 0.5), fres);
	col = mix(col, amb * vec3(0.93, 0.96, 0.95) * bright, foam * 0.86);

	if (plankton > 0.001) {
		// Планктон светится, где воду тревожат: на гребнях, у опор, вокруг всего, что плывёт.
		float stir = clamp(max(white * 1.1, max(lace * 0.55, trail * 0.7)) + legs_foam * 0.40 + smoothstep(0.05, 0.55, jac + (r1.a - 0.4) * 0.5) * 0.55, 0.0, 1.0);
		float grain = smoothstep(0.52, 0.80, texture(noise, rest * 0.55 + wave_time * 0.012).g * 0.6 + r2.a * 0.5);
		col += vec3(0.020, 0.170, 0.205) * plankton * (stir * (0.55 + 2.0 * grain) + 0.07 * rise) * (1.0 - far * 0.6);
	}

	// Пятно луча: гребни и пена ловят тёплый свет, впадины остаются чёрными.
	if (lamp_glow.r > 0.002) {
		vec3 lp = world - vec3(0.0, 26.66, 0.0);
		float lz = dot(lp, lamp_dir);
		if (lz > 0.0) {
			float rr = 0.42 + 0.19 * lz;
			float x = length(lp - lamp_dir * lz) / rr;
			float spot = exp(-x * x * 2.4) * exp(-lz * 0.012) * 26.0 / (rr + 6.0);
			vec3 tl = -normalize(lp);
			float facing = smoothstep(0.30, 1.0, dot(n, tl));
			facing *= facing;
			float glint = pow(max(dot(n, normalize(tl + vdir)), 0.0), 140.0);
			col += lamp_glow * spot * (facing * max(sea_body, vec3(0.0067, 0.0115, 0.0183)) * vec3(4.4, 2.3, 1.2) * (0.15 + rise * 1.2) + vec3(0.20) * glint + vec3(0.40) * foam * (0.4 + facing));
		}
	}

	// У самого горизонта вода растворяется в тумане, без резкой линии.
	float edge = smoothstep(0.050, 0.004, vdir.y);
	col = mix(col, sky_fog, edge * 0.85);

	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(mix(vec3(0.022, 0.040, 0.042), vec3(0.013, 0.0095, 0.0065), smoothstep(0.02, 0.2, lamp_glow.r)), mix(vec3(0.20, 0.25, 0.30), vec3(0.62), day) * bright, foam * 0.8) * (1.0 - edge);
	SPECULAR = mix(mix(0.18, 0.22, day), 0.1 * day, foam) * (1.0 - edge * 0.8);
	ROUGHNESS = mix(mix(mix(0.33, 0.24, day), 0.42, far), 0.8, foam);
	EMISSION = col;
}
