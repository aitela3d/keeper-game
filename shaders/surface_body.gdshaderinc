// Общий материал игры: основа, облупленная краска, ржавчина, потёки, прилив, мокрость.

uniform sampler2D alb : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D alb2 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nor2 : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D streaks : repeat_enable, filter_linear_mipmap_anisotropic;

uniform vec3 tint = vec3(0.3);          // итоговый средний цвет основы, линейный
uniform vec3 mean1 = vec3(0.3);
uniform vec3 tint2 = vec3(0.16, 0.06, 0.03);
uniform vec3 mean2 = vec3(0.2);
uniform vec3 primer = vec3(0.45, 0.44, 0.40);
uniform vec3 leak_color = vec3(0.20, 0.066, 0.024);
uniform float sat = 0.6;                // сколько собственного цвета оставить у текстуры
uniform float detail = 1.0;             // контраст рисунка текстуры
uniform float scale = 0.5;
uniform float scale2 = 0.6;
uniform float mask_scale = 0.35;
uniform float rust = 0.4;               // доля второго слоя
uniform float rust_soft = 0.10;
uniform float edge_k = 0.35;
uniform float leak_k = 0.0;             // потёки красят основу
uniform float leak_up = 1.0;            // потёки на горизонтальных местах
uniform float leak_rust = 0.0;          // потёки усиливают ржавчину
uniform float primer_k = 0.0;
uniform float rough = 0.8;
uniform float rough2 = 0.85;
uniform float rough_map = 0.6;
uniform float metal = 0.0;
uniform float metal2 = 0.0;
uniform float spec = 0.5;
uniform float bump = 1.0;
uniform float bump2 = 1.0;
uniform float tone_k = 0.35;
uniform float wet_k = 1.0;              // доля уличной мокрости
uniform float porous = 0.45;
uniform float puddle = 0.0;
uniform float damp = 0.0;               // сырость пола под крышей: блестит, но без кругов
uniform float tide = 0.0;
uniform float moss = 0.0;
uniform float local_space = 0.0;
uniform float turn = 0.0;               // волокно идёт вдоль оси z
uniform float wrap = 0.0;               // рисунок обёрнут вокруг башни: столько повторов на круг
uniform float cylinder = 0.0;           // потёки идут вокруг башни
uniform float glow = 0.0;
uniform float wear = 0.0;               // сдвиг доли ржавчины: у находок по состоянию
global uniform float care;              // насколько маяк отремонтирован, 0..1
uniform float care_k = 0.0;
#ifdef ITEM
instance uniform float fade = 0.0;
instance uniform float wet_now = 0.0;
#endif

global uniform float wetness;
global uniform float rain_amount;
global uniform float snow_cover;
global uniform float wave_time;

#include "lamp_haze.gdshaderinc"
#include "rainfall.gdshaderinc"

varying vec3 tp;
varying vec3 tn;
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tp = mix(wp, VERTEX, local_space);
	tn = mix(wn, NORMAL, local_space);
}

vec3 weights(vec3 n) {
	vec3 w = pow(abs(n), vec3(5.0));
	w = max(w - 0.05, 0.0);
	return w / (w.x + w.y + w.z);
}

// Проекции с нулевым весом пропускаются: на ровной стене остаётся одна из трёх.
vec4 tri(sampler2D t, vec3 p, vec3 w, vec3 dx, vec3 dy) {
	vec4 r = vec4(0.0);
	if (w.x > 0.0) { r += textureGrad(t, p.zy, dx.zy, dy.zy) * w.x; }
	if (w.y > 0.0) { r += textureGrad(t, p.xz, dx.xz, dy.xz) * w.y; }
	if (w.z > 0.0) { r += textureGrad(t, p.xy, dx.xy, dy.xy) * w.z; }
	return r;
}

vec3 tri_bump(sampler2D t, vec3 p, vec3 w, vec3 dx, vec3 dy, float k) {
	vec3 r = vec3(0.0);
	if (w.x > 0.0) { vec2 a = textureGrad(t, p.zy, dx.zy, dy.zy).xy * 2.0 - 1.0; r += vec3(0.0, a.y, a.x) * w.x; }
	if (w.y > 0.0) { vec2 b = textureGrad(t, p.xz, dx.xz, dy.xz).xy * 2.0 - 1.0; r += vec3(b.x, 0.0, b.y) * w.y; }
	if (w.z > 0.0) { vec2 c = textureGrad(t, p.xy, dx.xy, dy.xy).xy * 2.0 - 1.0; r += vec3(c.x, c.y, 0.0) * w.z; }
	return r * k;
}

void fragment() {
	vec3 n = normalize(tn);
	if (!FRONT_FACING) n = -n;
	vec3 w = weights(n);
	vec3 dx = dFdx(tp);
	vec3 dy = dFdy(tp);
	float ao = COLOR.r;
	float edge = COLOR.g;
	float tone = COLOR.b;
	float leak = COLOR.a;

	vec3 p1 = tp * scale + tone * 7.31;
	vec3 a1;
	vec3 r1;
	vec3 b1;
	if (wrap > 0.5) {
		// Угол разрывается на обороте, поэтому его приращение считаем из координат.
		float q2 = max(dot(tp.xz, tp.xz), 0.01);
		vec2 uv = vec2(-atan(tp.z, tp.x) / TAU * wrap, -tp.y * scale);
		vec2 ux = vec2(-(tp.x * dx.z - tp.z * dx.x) / q2 / TAU * wrap, -dx.y * scale);
		vec2 uy = vec2(-(tp.x * dy.z - tp.z * dy.x) / q2 / TAU * wrap, -dy.y * scale);
		a1 = textureGrad(alb, uv, ux, uy).rgb;
		r1 = textureGrad(arm, uv, ux, uy).rgb;
		vec2 nb = (textureGrad(nor, uv, ux, uy).xy * 2.0 - 1.0) * bump;
		b1 = vec3(tp.z, 0.0, -tp.x) / sqrt(q2) * nb.x + vec3(0.0, nb.y, 0.0);
	} else if (turn > 0.5) {
		vec3 q1 = p1.zyx;
		vec3 qx = dx.zyx * scale;
		vec3 qy = dy.zyx * scale;
		a1 = tri(alb, q1, w.zyx, qx, qy).rgb;
		r1 = tri(arm, q1, w.zyx, qx, qy).rgb;
		b1 = tri_bump(nor, q1, w.zyx, qx, qy, bump).zyx;
	} else {
		a1 = tri(alb, p1, w, dx * scale, dy * scale).rgb;
		r1 = tri(arm, p1, w, dx * scale, dy * scale).rgb;
		b1 = tri_bump(nor, p1, w, dx * scale, dy * scale, bump);
	}
	a1 = mix(vec3(dot(a1, vec3(0.3, 0.6, 0.1)) / dot(mean1, vec3(0.3, 0.6, 0.1))), a1 / mean1, sat);
	a1 = mix(vec3(1.0), a1, detail);
	vec3 base = tint * a1 * (1.0 + (tone - 0.5) * 2.0 * tone_k);

	vec4 nz = tri(noise, tp * mask_scale + tone * 3.0, w, dx * mask_scale, dy * mask_scale);
	vec4 nf = tri(noise, tp * mask_scale * 5.3 + 0.37, w, dx * mask_scale * 5.3, dy * mask_scale * 5.3);
	float h = cylinder > 0.5 ? atan(tp.z, tp.x) * 3.0 : dot(tp.xz, vec2(1.0, 0.83));
	vec3 st = texture(streaks, vec2(h * 0.31, tp.y * 0.045 + tone * 0.2)).rgb;

	// Второй слой проступает по краям, в щелях и под потёками.
	float m = nz.r * 0.55 + nz.g * 0.25 + nf.g * 0.20;
	m += edge * edge_k * (0.45 + 0.9 * nf.r) + (1.0 - ao) * 0.18 + leak * leak_rust * (0.3 + st.r) * 0.6;
	float th = 1.0 - (rust > 0.001 ? rust + wear : 0.0) + care * care_k;
	float k = smoothstep(th - rust_soft, th + rust_soft, m);
	k = mix(k, k * (0.75 + 0.5 * nf.a), 0.5);
	k = clamp(k, 0.0, 1.0);
	vec3 col = base;
	float ro = mix(rough, clamp(rough * r1.g * 1.7, 0.05, 1.0), rough_map);
	float me = metal;
	vec3 bn = b1;
	if (rust > 0.001 && k > 0.001 || primer_k > 0.0) {
		vec3 p2 = tp * scale2 + 0.61;
		vec3 a2 = tri(alb2, p2, w, dx * scale2, dy * scale2).rgb / mean2;
		vec3 c2 = tint2 * a2 * mix(0.55, 1.35, nf.r);
		float band = smoothstep(th - rust_soft - 0.045, th - rust_soft * 0.6, m) * (1.0 - k);
		col = mix(col, primer * (0.8 + 0.4 * nf.b), band * primer_k * smoothstep(0.42, 0.62, nz.b));
		col = mix(col, c2, k);
		ro = mix(ro, rough2, k);
		me = mix(me, metal2, k);
		bn = mix(bn, tri_bump(nor2, p2, w, dx * scale2, dy * scale2, bump2), k * 0.8);
	}

	// Ржавые потёки поверх камня и бетона.
	if (leak_k > 0.0) {
		float run = smoothstep(0.14, 0.58, leak * (0.10 + st.r * 1.25 + st.b * 0.35));
		float deep = 0.0;
		if (cylinder > 0.5) {
			// Отдельные струи: широкие полосы с тонкой бахромой, книзу редеют и обрываются на разной высоте.
			float band = texture(streaks, vec2(h * 0.066, tp.y * 0.012)).g * 0.78 + texture(streaks, vec2(h * 0.27, tp.y * 0.03)).r * 0.22;
			float cut = mix(0.92, 0.285, pow(leak, 0.55));
			run = smoothstep(cut - 0.02, cut + 0.13, band) * smoothstep(0.02, 0.10, leak);
			deep = smoothstep(cut + 0.08, cut + 0.30, band);
		}
		if (cylinder > 0.5) {
			// Рисунок струй идёт по кругу башни. На гранях вдоль радиуса он растягивается, там струй нет.
			run *= 1.0 - smoothstep(0.45, 0.80, abs(dot(n.xz, normalize(vec2(-tp.z, tp.x) + 1e-5))));
		}
		run *= mix(1.0, leak_up, clamp(n.y * 1.5, 0.0, 1.0));
		run = clamp(run * leak_k * (1.0 - care * min(care_k * 1.6, 0.8)) * (0.65 + 0.6 * nz.g), 0.0, 1.0);
		vec3 lc = leak_color * mix(0.55, 1.5, st.g * 0.6 + nf.r * 0.4) * mix(1.0, 0.42, deep);
		col = mix(col, lc, run * 0.88);
		col *= 1.0 - 0.35 * smoothstep(0.5, 0.85, st.b) * smoothstep(0.05, 0.4, leak) * leak_k;
	}
	// Подтёки грязи и соль.
	float dirt = smoothstep(0.52, 0.80, st.g * 0.6 + nz.r * 0.5) * (1.0 - abs(n.y)) * 0.32;
	col *= 1.0 - dirt;
	col *= mix(0.55, 1.0, ao);
	if (cylinder > 0.5) {
		col *= mix(1.0, 0.38, smoothstep(-0.4, -0.9, n.y));
	}
	if (moss > 0.0) {
		float ms = smoothstep(0.62, 0.85, nz.r + (1.0 - ao) * 0.55 + max(n.y, 0.0) * 0.06 * (1.0 + (1.0 - leak_up) * 3.5)) * moss;
		col = mix(col, vec3(0.045, 0.055, 0.020) * (0.6 + nf.g), ms * 0.85);
		ro = mix(ro, 0.95, ms);
	}

	float wet = clamp(wetness * wet_k, 0.0, 1.0);
	float sky_over = 1.0;
	if (wet > 0.01) {
		sky_over = open_sky(wp, tn);
		wet *= max(sky_over, damp);
	}
#ifdef ITEM
	wet = max(wet, wet_now);
#endif
	if (tide > 0.0) {
		float level = 1.75 + (nz.r - 0.5) * 1.1;
		float t = (1.0 - smoothstep(level - 0.7, level + 0.35, wp.y)) * tide;
		col = mix(col, mix(vec3(0.030, 0.030, 0.022), vec3(0.018, 0.026, 0.017), nf.r), t * 0.86);
		float salt = smoothstep(level - 0.1, level + 0.5, wp.y) * (1.0 - smoothstep(level + 0.6, level + 2.2, wp.y));
		col = mix(col, vec3(0.42, 0.42, 0.40), salt * smoothstep(0.5, 0.8, nf.g) * 0.28 * tide);
		float shell = smoothstep(0.56, 0.74, nf.a * 0.7 + nf.g * 0.4) * t * smoothstep(-0.6, 0.4, wp.y);
		col = mix(col, vec3(0.20, 0.19, 0.16) * (0.5 + nf.r), shell * 0.7);
		bn += (nf.arg - 0.5) * shell * 0.9;
		wet = max(wet, t);
		ro = mix(ro, 0.55, t);
	}
	float up = clamp(n.y, 0.0, 1.0);
	float pool = 0.0;
	if (puddle > 0.0) {
		pool = smoothstep(0.50, 0.30, nz.r * 0.85 + nf.g * 0.15 + (1.0 - wet) * 0.30 - (1.0 - ao) * 0.30) * up * puddle * smoothstep(0.35, 0.85, wet + 0.18) * (1.0 - edge * 0.7);
	}
	float film = wet * mix(0.55, 1.0, up);
	col *= mix(1.0, 1.0 - porous, film);
	ro = mix(ro, ro * 0.34, film * 0.9);
	ro = mix(ro, 0.13, pool);
	bn *= 1.0 - pool * 0.96;
	// Круги видно только на ровном полу под открытым небом.
	if (rain_amount > 0.01 && puddle > 0.0 && up > 0.6 && sky_over > 0.5) {
		bn.xz += drop_rings(wp.xz, 0.42, 0.085, wave_time, 0.22 + 0.38 * rain_amount) * rain_amount * (0.16 + 0.5 * pool);
	}

	// Снег: ложится на всё, что смотрит вверх под открытым небом, в щелях держится дольше.
	if (snow_cover > 0.01 && wet_k > 0.5) {
		vec3 wn = local_space > 0.5 ? normalize((MODEL_MATRIX * vec4(n + bn * 0.5, 0.0)).xyz) : normalize(n + bn * 0.5);
		float open_air = max(smoothstep(3.05, 3.35, length(wp.xz)), step(26.0, wp.y)) * mix(1.0, 0.45, (1.0 - smoothstep(9.6, 11.4, length(wp.xz))) * (1.0 - step(6.0, wp.y)));
#ifndef ITEM
		open_air *= smoothstep(0.35, 0.9, ao);
#endif
		float lie = smoothstep(0.30, 0.85, wn.y) * open_air;
		float drift = nz.r * 0.6 + nf.g * 0.4 + (1.0 - ao) * 0.2 - edge * 0.12;
		float sn = smoothstep(1.02 - snow_cover * 0.80, 1.16 - snow_cover * 0.72, drift + lie * 0.42) * lie;
		// Иней на стенах с ветреной стороны.
		sn = max(sn, smoothstep(0.62, 0.95, nz.r * 0.5 + nf.r * 0.5 + 0.25 * dot(wn.xz, vec2(-0.86, -0.5))) * 0.55 * snow_cover * open_air);
		sn *= 1.0 - pool * 0.7;
		col = mix(col, vec3(0.62, 0.655, 0.69) * (0.86 + 0.22 * nf.b), sn);
		ro = mix(ro, 0.92, sn);
		me *= 1.0 - sn;
		bn = mix(bn, (nf.arg - 0.5) * 0.25, sn);
	}

	vec3 nn = normalize(n + bn);
	vec3 world_n = local_space > 0.5 ? normalize((MODEL_MATRIX * vec4(nn, 0.0)).xyz) : nn;
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	ALBEDO = clamp(col, 0.0, 0.9);
	ROUGHNESS = clamp(ro, 0.10, 1.0);
	METALLIC = me * (1.0 - pool);
	SPECULAR = mix(mix(spec, 0.62, film), 0.62, pool);
	AO = mix(ao, 1.0, 0.15) * mix(1.0, r1.r, 0.5);
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = col * glow + col * lamp_haze(wp, world_n);
#ifdef ITEM
	if (fade > 0.001 && fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) < fade) discard;
#endif
}
