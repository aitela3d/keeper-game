shader_type sky;
render_mode use_half_res_pass;
#include "sky_common.gdshaderinc"

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec2 cloud_offset = vec2(0.0);
uniform float cloud_contrast = 0.25;
uniform float disc = 0.0;
uniform vec3 disc_color = vec3(1.0);
uniform float stars = 0.0;
uniform vec4 flash = vec4(0.0, 0.1, -1.0, 0.0);
uniform float aurora = 0.0;
uniform float meteors = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// Падающая звезда: раз в несколько секунд в случайном месте короткий тающий след.
vec3 meteor(vec3 d, float slot) {
	float t = TIME * (0.23 + 0.05 * slot) + slot * 7.7;
	float id = floor(t);
	float f = fract(t) / 0.22;
	if (f > 1.0 || hash(vec2(id, slot + 3.0)) > meteors) { return vec3(0.0); }
	float az = (hash(vec2(id, slot)) - 0.5) * 6.28;
	float el = 0.35 + 0.65 * hash(vec2(slot, id + 1.0));
	vec3 a = normalize(vec3(sin(az), el, -cos(az)));
	vec3 side = normalize(cross(a, vec3(0.0, 1.0, 0.0)));
	vec3 run = normalize(side * (hash(vec2(id, slot + 9.0)) - 0.5) * 2.2 - cross(side, a) * 0.8);
	// Считаем по дуге небесной сферы: вдоль следа и поперёк него.
	run = normalize(run - a * dot(run, a));
	float along = f * 0.42 - atan(dot(d, run), dot(d, a));
	float off = abs(dot(d, cross(a, run)));
	float len = 0.16 + 0.10 * hash(vec2(id, slot + 5.0));
	float tail = clamp(1.0 - along / len, 0.0, 1.0) * step(0.0, along) * step(0.0, dot(d, a));
	float body = smoothstep(0.0022, 0.0003, off) * tail * tail + smoothstep(0.0036, 0.0, length(vec2(off, along))) * 0.8;
	return vec3(0.85, 0.90, 1.0) * body * sin(3.14 * f) * 0.9;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col = sky_gradient(d);
	vec3 glow = sky_glow_at(d);
	if (d.y > -0.02) {
		float y = max(d.y, 0.0);
		vec2 p = d.xz / (y + 0.16);
		float a = textureLod(clouds, p * 0.085 + cloud_offset, 0.0).r;
		float b = textureLod(clouds, p * vec2(0.21, 0.24) + cloud_offset * 1.7 + 0.37, 0.0).g;
		float st = textureLod(clouds, vec2(atan(d.x, -d.z) * 0.4774648, y * 3.1) + cloud_offset * 0.6, 0.0).r;
		float c = mix(a * 0.72 + b * 0.28, st, 0.55 * (1.0 - smoothstep(0.10, 0.45, y)));
		float band = smoothstep(0.0, 0.10, y);
		float shade = (c - 0.5) * 2.0 * cloud_contrast * band;
		// Тёмные подбрюшья облаков холоднее, просветы ярче и держат свечение солнца.
		col *= 1.0 + shade * vec3(1.05, 1.0, 0.94);
		float open = smoothstep(0.34, 0.66, c);
		glow *= mix(1.0, mix(0.55, 1.25, open), band);
		float s = dot(d, normalize(sky_sun_dir));
		float sun = smoothstep(0.99983, 0.99994, s) * disc * mix(0.35, 1.0, open);
		col += disc_color * sun;
		if (stars > 0.0) {
			// Звёзды по граням куба: одинаковые у горизонта и над головой.
			vec3 m = abs(d);
			vec2 u = m.x > m.y && m.x > m.z ? d.yz / m.x + sign(d.x) * 5.0 : (m.y > m.z ? d.xz / m.y + 11.0 : d.xy / m.z + sign(d.z) * 17.0);
			float veil = smoothstep(0.04, 0.30, y) * mix(0.10, 1.0, open);
			for (int l = 0; l < 2; l++) {
				vec2 q = u * (l == 0 ? 95.0 : 46.0);
				float n = hash(floor(q));
				vec2 c0 = fract(q) - 0.5 - 0.5 * (vec2(hash(floor(q) + 3.1), hash(floor(q) + 7.7)) - 0.5);
				float lum = l == 0 ? 0.30 : 0.95;
				float tw = 0.8 + 0.2 * sin(TIME * (1.0 + 3.0 * n) + n * 90.0);
				col += mix(vec3(1.0, 0.86, 0.70), vec3(0.72, 0.84, 1.0), fract(n * 57.0)) * stars * lum * tw * step(l == 0 ? 0.955 : 0.982, n) * smoothstep(l == 0 ? 0.24 : 0.14, 0.02, length(c0)) * veil;
			}
			// Слабая полоса далёких звёзд.
			float way = exp(-pow(dot(d, normalize(vec3(0.55, 0.45, 0.70))) / 0.20, 2.0));
			col += vec3(0.010, 0.012, 0.016) * stars * way * veil * (0.4 + 1.2 * b);
			if (meteors > 0.0) {
				col += (meteor(d, 0.0) + meteor(d, 1.0) + meteor(d, 2.0)) * veil;
			}
			if (aurora > 0.0) {
				// Сияние: тусклые зеленовато-серые занавеси на севере.
				float az = atan(d.x, -d.z);
				float fold = textureLod(clouds, vec2(az * 0.22 + TIME * 0.0021, 0.31 + TIME * 0.0008), 1.0).r;
				float ray = textureLod(noise, vec2(az * 2.6 + fold * 1.4, TIME * 0.006), 1.0).r;
				float foot = 0.11 + (fold - 0.5) * 0.20;
				float up = y - foot;
				float sheet = smoothstep(-0.02, 0.13, up) * exp(-max(up, 0.0) * mix(6.5, 2.8, ray)) * smoothstep(0.30, 0.75, fold + ray * 0.35);
				col += mix(vec3(0.026, 0.056, 0.045), vec3(0.036, 0.032, 0.050), smoothstep(0.05, 0.40, up)) * sheet * aurora * 1.5 * mix(0.3, 1.0, open);
			}
		}
	}
	col += glow;
	if (flash.w > 0.001) {
		// Зарница подсвечивает тучи изнутри, самой молнии не видно.
		float near = max(dot(normalize(vec3(d.x, d.y * 0.6, d.z)), normalize(flash.xyz)), 0.0);
		col += vec3(0.62, 0.72, 0.92) * flash.w * (0.10 * pow(near, 3.0) + 0.55 * pow(near, 22.0)) * (0.35 + 1.1 * textureLod(clouds, d.xz * 0.5 + cloud_offset, 1.0).r);
	}
	// Ниже горизонта в отражения и рассеянный свет попадает цвет моря.
	col = mix(col, sea_body * 1.4 + sky_fog * 0.12, smoothstep(-0.03, -0.12, d.y));
	COLOR = col;
}
