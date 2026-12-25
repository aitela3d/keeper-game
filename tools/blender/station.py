"""Маяк и платформа по эталонам 01, 03, 10. Высоты: причал 1.5, плита 8, галерея 24."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils import noise as mn
from tower import *
rnd = random.Random(41)
reset()
D = math.radians
def warp(a, z):
    R = 2.9; x, y = math.cos(a) * R, math.sin(a) * R
    k = min([1.0] + [max(0, max(adist(a, o[0]) * R - o[3] - .3, o[1] - .3 - z, z - o[2] - .3) / .5) for o in OPEN]) * min(1, max(0, (z - 8.0) / .6)) * min(1, max(0, (23.3 - z) / .5))
    n = mn.noise_vector(Vector((x * .95, y * .95, z * .95))) * .10 + mn.noise_vector(Vector((x * 2.6, y * 2.6, z * 2.6 + 5))) * .085
    return a + n.x * k / R, z + n.y * k
# --- Кладка башни: каждый камень отдельный
st = Part('tower_out'); st.leakmask(tower_leak); st.recalc = False
st.use('stone')
z = 8.0
while z < 23.3:
    h = rnd.choice((.20, .24, .28, .32, .36)) * rnd.uniform(.94, 1.06)   # правка 25.12: мельче и площе
    if z < 9.1: h = .366
    h = min(h, 23.35 - z) if 23.35 - z > .36 else 23.35 - z
    R = tower_r(z + h / 2); a = rnd.uniform(0, 1); end = a + TAU
    while a < end - 1e-6:
        w = rnd.choice((.26, .34, .42, .52, .66)) * rnd.uniform(.88, 1.12)
        da = w / R
        if a + da > end - .2 / R: da = end - a
        split = h > .33 and rnd.random() < .22
        for zz0, zz1 in (((z, z + h * .52), (z + h * .52, z + h)) if split else ((z, z + h),)):
            am, zm = a + da / 2, (zz0 + zz1) / 2
            if opened(am, zm, .02) or any(adist(am, o[0]) * R < o[3] + da * R / 2 - .06 and zz1 > o[1] + .05 and zz0 < o[2] - .05 for o in OPEN): continue
            cd = crack_d(am, zm); near = cd < .34
            if near and rnd.random() < .10: continue
            if rnd.random() < .006: continue
            jit = rnd.uniform(-.010, .009) - (rnd.uniform(.0, .035) if near else 0); g = rnd.uniform(.003, .007)
            tilt = rnd.uniform(-.02, .02) if near else rnd.uniform(-.005, .005); bev = rnd.uniform(.007, .013)
            tone = min(1, max(0, rnd.gauss(.5, .17) - (.16 if near else 0)))
            nu = 2 if da * R > .45 else 1; nv = 1
            gu = [0, bev / (da * R)] + [bev / (da * R) + (1 - 2 * bev / (da * R)) * i / nu for i in range(1, nu)] + [1 - bev / (da * R), 1]
            hh = zz1 - zz0; gv = [0, bev / hh] + [bev / hh + (1 - 2 * bev / hh) * i / nv for i in range(1, nv)] + [1 - bev / hh, 1]
            I = []
            for i, u in enumerate(gu):
                row = []
                for j, v in enumerate(gv):
                    rim = i in (0, len(gu) - 1) or j in (0, len(gv) - 1)
                    ang, zz = warp(a + g / R + (da - 2 * g / R) * u, zz0 + g + (hh - 2 * g) * v + tilt * (u - .5) * da * R)
                    n = mn.noise(Vector((ang * R * 2.3, zz * 2.3, 3.1))) * .009 + mn.noise(Vector((ang * R * 6, zz * 6, 9.1))) * .004
                    rr = tower_r(zz if zm > 9.1 else 8.5) + jit + (n if not rim else -.013 + n * .5)
                    row.append(st._v((rr * math.cos(ang), rr * math.sin(ang), zz)))
                I.append(row)
            for i in range(len(gu) - 1):
                for j in range(len(gv) - 1):
                    rim = i in (0, len(gu) - 2) or j in (0, len(gv) - 2)
                    st.face((I[i][j], I[i + 1][j], I[i + 1][j + 1], I[i][j + 1]), 1.0 if rim else 0.0, tone)
        a += da
    z += h
# Раствор позади камней
st.use('mortar', .3)
NA, NZ = 120, 78
def core(u, v, back=.019):
    a = u * TAU; z = 8.0 + v * 15.4; r = tower_r(z) - back - (.05 if crack_d(a, z) < .16 else 0); return (r * math.cos(a), r * math.sin(a), z)
# Края вырезов стоят точно по проёмам: иначе раствор вылезает в окно тёмной полосой.
eu = [((o[0] + sg * math.asin(min(.99, (o[3] + .014) / (tower_r((o[1] + o[2]) / 2) - .019)))) / TAU) % 1 for o in OPEN for sg in (-1, 1)]
ev = [(zz - 8.0) / 15.4 for o in OPEN for zz in (o[1] - .014, o[2] + .014)]
CU, CV = axis(NA, eu, .0022), axis(NZ, ev, .0035)
st.grid(lambda u, v: core(CU[round(u * (len(CU) - 1))], CV[round(v * (len(CV) - 1))]), len(CU) - 1, len(CV) - 1, skip=lambda i, j: opened((CU[i] + CU[i + 1]) / 2 * TAU, 8 + (CV[j] + CV[j + 1]) / 2 * 15.4, .02))
st.build()

tr = Part('tower_frames')
# Ржавые потёки только снаружи: на рамах внутри башни они растягивались полосами.
tr.leakmask(lambda p: tower_leak(p) * min(1, max(0, (math.hypot(p.x, p.y) - tower_r(p.z) + .16) / .10)))
def along(r, u): return math.sqrt(max(r * r - u * u, .01))   # где плоскость откоса встречает круглую стену
for (a, z0, z1, w) in OPEN:   # откосы: от наружной кладки до внутренней стены, без просветов
    q = Vector((math.cos(a), math.sin(a), 0)); tt = Vector((-q.y, q.x, 0)); tr.use('stone', .42)
    C = [(-w, z0), (w, z0), (w, z1), (-w, z1)]
    for k in range(4):
        if k == 0 and z0 < 8.01: continue            # у двери вместо нижнего откоса лежит порог
        (u0, za), (u1, zb) = C[k], C[(k + 1) % 4]
        def rv(s_, t_, u0=u0, za=za, u1=u1, zb=zb):
            uu, zz = u0 + (u1 - u0) * s_, za + (zb - za) * s_; r0, r1 = along(tower_r(zz) + .02, uu), along(WELL_R, uu) - .05
            return q * (r0 + (r1 - r0) * t_) + tt * uu + Vector((0, 0, zz))
        tr.grid(rv, 4, 5, flip=False, tone=.42)
    # каменная рамка изнутри закрывает стык стены и откоса
    tr.use('stone', .55); wd = .10 if z0 > 8.01 else .15
    for sg in (-1, 1):
        nb = max(2, round((z1 - z0) / .5)); uc = sg * (w + wd / 2 - .02)
        for k in range(nb):
            hh = (z1 - z0) / nb; R3 = Matrix((tt, q, Vector((0, 0, 1)))).transposed()
            tr.box(q * (along(WELL_R, uc) + .02) + tt * uc + Vector((0, 0, z0 + hh * (k + .5))), (wd, .15, hh - .008), R3, .012, tone=.45 + .2 * math.sin(k * 3 + a))
    for zz, hh in ([(z1 + wd / 2 - .02, wd)] + ([(z0 - wd / 2 + .02, wd)] if z0 > 8.01 else [])):
        nb = 2 if w < .4 else 3; ang = (w + wd) / WELL_R
        for k in range(nb):
            am = a - ang + 2 * ang * (k + .5) / nb; q2 = polar(1, am); R3 = Matrix((Vector((-q2.y, q2.x, 0)), q2, Vector((0, 0, 1)))).transposed()
            tr.box(q2 * (WELL_R + .015) + Vector((0, 0, zz)), (2 * ang * WELL_R / nb - .006, .16, hh), R3, .012, tone=.5 + .15 * math.cos(k * 2 + a))
# порог входа: плита с фаской выше настила, ничего не мигает
q = polar(1, DOOR_A); tr.use('flag', .5); tr.box(q * 2.72 + Vector((0, 0, 7.985)), (1.36, 1.24, .10), None, .02)
for (a, z0, z1, w) in OPEN:
    q = Vector((math.cos(a), math.sin(a), 0)); tt = Vector((-q.y, q.x, 0)); R3 = Matrix((tt, q, Vector((0, 0, 1)))).transposed()
    ro = tower_r((z0 + z1) / 2) + .02
    tr.use('stone', .62)
    if z0 > 8.01: tr.box(q * (ro + .02) + Vector((0, 0, z0 - .081)), (w * 2 + .34, .26, .15), R3, .02)   # чуть ниже откоса, не вровень
    tr.box(q * (ro - .02) + Vector((0, 0, z1 + .10)), (w * 2 + .36, .2, .22), R3, .025)
    for s in (-1, 1):
        nb = max(2, round((z1 - z0) / .42))
        for k in range(nb):
            hh = (z1 - z0) / nb; ww = .17 if k % 2 else .24
            tr.box(q * (ro - .03) + tt * s * (w + ww / 2 - .015) + Vector((0, 0, z0 + hh * (k + .5))), (ww, .19, hh - .015), R3, .02, tone=rnd.uniform(.4, .75))
    if z0 > 8.01:   # старая рама с выбитыми стёклами
        tr.use('iron', .4); rf = ro - .28
        for u in (-w + .02, 0, w - .02): tr.box(q * rf + tt * u + Vector((0, 0, (z0 + z1) / 2)), (.035, .035, z1 - z0), R3, .006)
        for zz in (z0 + .02, (z0 + z1) / 2, z1 - .02): tr.box(q * rf + Vector((0, 0, zz)), (w * 2, .032, .035), R3, .006)
    else:           # дверь настежь
        tr.use('planks', .4); hinge = q * (ro - .05) - tt * (w - .02); da = D(108); dv = (tt * math.cos(da) + q * math.sin(da)).normalized(); nv = Vector((-dv.y, dv.x, 0))
        RD = Matrix((dv, nv, Vector((0, 0, 1)))).transposed()
        for k in range(6): tr.box(hinge + dv * (.1 + k * .195) + Vector((0, 0, 9.08)), (.185, .055, 2.08), RD, .008, tone=rnd.uniform(.3, .7))
        tr.use('iron', .4)
        for zz in (8.45, 9.7): tr.box(hinge + dv * .58 + nv * .04 + Vector((0, 0, zz)), (1.12, .02, .075), RD, .004)
tr.build()

# --- Плита
sl = Part('slab'); sl.use('concrete', .5)
def slab_leak(p):
    a = math.atan2(p.y, p.x); n = mn.noise(Vector((a * 9, 0, 1.7))) * .5 + .5; r = math.hypot(p.x, p.y)
    return min(1, max(0, (n - .36) * 2.4)) * (1 if r > SLAB_R - .4 else .45 * min(1, max(0, (r - 7) / 3)))
sl.leakmask(slab_leak)
prof = [(0, SLAB_Z0), (3, SLAB_Z0), (6, SLAB_Z0), (8.4, SLAB_Z0), (9.9, SLAB_Z0), (SLAB_R - .12, SLAB_Z0), (SLAB_R, SLAB_Z0 + .14), (SLAB_R, SLAB_Z0 + .5), (SLAB_R, SLAB_Z0 + .86), (SLAB_R + .1, SLAB_Z0 + .92), (SLAB_R + .1, SLAB_Z1 - .07),
        (SLAB_R + .02, SLAB_Z1), (9.6, SLAB_Z1), (8.2, SLAB_Z1), (6.4, SLAB_Z1), (4.8, SLAB_Z1), (3.5, SLAB_Z1), (0, SLAB_Z1)]
n0 = sl.lathe(prof, 112, edges={5: .8, 8: .7, 10: 1.0})
for i in n0:       # сколы по краю
    v = sl.v[i]; r = math.hypot(v.x, v.y)
    if r > SLAB_R - .2:
        a = math.atan2(v.y, v.x); n = mn.noise(Vector((a * 14, v.z * 3, .3))); k = max(0, n - .18) * .55 + mn.noise(Vector((a * 40, v.z * 8, 2))) * .02
        v.x *= 1 - k * .06; v.y *= 1 - k * .06; v.z -= k * .22 if v.z > SLAB_Z1 - .1 else 0
# Железные щиты по торцу
sl.use('rust', .5)
for k in range(26):
    a0 = TAU * k / 26 + .02; a1 = a0 + TAU / 26 - .04
    if rnd.random() < .22: continue
    sag = rnd.uniform(-.03, .03); t = rnd.uniform(.2, .9); rr = SLAB_R + .125
    def pl(u, v, a0=a0, a1=a1, sag=sag): a = a0 + (a1 - a0) * u; return (rr * math.cos(a), rr * math.sin(a), SLAB_Z0 + .93 + sag * (u - .5) + v * .30)
    sl.grid(pl, 4, 1, tone=t)
    for u in (.06, .35, .65, .94):
        a = a0 + (a1 - a0) * u; q = polar(1, a); sl.bolt(q * rr + Vector((0, 0, SLAB_Z0 + 1.08)), q, .026, .024)
# Балки под плитой
sl.use('rust', .35)
for (x, y) in LEGS:
    d = Vector((x, y, 0)).normalized(); s = Vector((-d.y, d.x, 0)); R3 = Matrix((d, s, Vector((0, 0, 1)))).transposed()
    sl.box(d * 5.2 + Vector((0, 0, SLAB_Z0 - .22)), (9.2, .34, .44), R3, .02); sl.box(Vector((x, y, SLAB_Z0 - .2)), (.36, 6.6, .40), R3, .02)
sl.build()

# --- Опоры
lg = Part('legs')
def leg_leak(p): return min(1, max(0, .35 + .8 * mn.noise(Vector((p.x * 1.4, p.y * 1.4, p.z * .22)))))
lg.leakmask(leg_leak); LEG_VS = []
def leg_r(li, a, z, least=0.0):
    """Радиус помятой опоры на высоте z: болты и ракушки сидят на вмятинах, а не висят над ними."""
    pr, vs = LEG_VS[li]; x, y = LEGS[li]; m = len(vs) // len(pr); best = {}
    for j in range(len(pr) - 1):
        if not (pr[j][1] <= z <= pr[j + 1][1] and pr[j + 1][1] > pr[j][1]): continue
        f = (z - pr[j][1]) / (pr[j + 1][1] - pr[j][1])
        for d in range(m):
            p = lg.v[vs[j * m + d]].lerp(lg.v[vs[(j + 1) * m + d]], f); best[d] = (abs((math.atan2(p.y - y, p.x - x) - a + math.pi) % TAU - math.pi), math.hypot(p.x - x, p.y - y))
    if not best: return 2.0
    (d0, r0), (d1, r1) = sorted(best.values())[:2]; return max(least, r0 + (r1 - r0) * d0 / max(d0 + d1, 1e-6))
for li, (x, y) in enumerate(LEGS):
    lg.use('leg', .5 + .12 * (li % 2)); R = 1.9
    R = 2.0; pr = [(R, -3.5), (R, -1), (R, .3), (R, 1.0), (R, 1.62), (R + .05, 1.64), (R + .05, 1.80), (R, 1.82), (R, 2.9), (R, 3.96), (R + .05, 3.98), (R + .05, 4.14), (R, 4.16), (R, 5.0), (R, 5.7), (R + .16, 5.75), (R + .16, 5.97), (R + .02, 5.99), (R + .02, SLAB_Z0)]
    vs = lg.lathe(pr, 40, (x, y, 0), edges={5: .6, 6: .6, 10: .6, 11: .6, 15: .8, 16: .8})
    LEG_VS.append((pr, vs))
    for i in vs:   # вмятины
        v = lg.v[i]; n = mn.noise(Vector((v.x * .9 + li * 5, v.y * .9, v.z * .7))); k = max(0, abs(n) - .22) * .16; v.x -= (v.x - x) * k; v.y -= (v.y - y) * k
    for zz in (1.72, 4.06, 5.86):
        for k in range(22):
            a = TAU * k / 22; q = polar(1, a); lg.bolt(Vector((x, y, zz)) + q * (leg_r(li, (a + math.pi) % TAU - math.pi, zz) - .003), q, .036, .032)
    a0 = rnd.uniform(0, TAU)
    for k in range(3):
        q = polar(1, a0 + k * TAU / 3); s = Vector((-q.y, q.x, 0)); lg.box(Vector((x, y, 3.9)) + q * (R + .01), (.09, .05, 4.4), Matrix((s, q, Vector((0, 0, 1)))).transposed(), .01)
lg.build()
bn = Part('barnacles'); bn.use('barnacle')
for li, (x, y) in enumerate(LEGS):
    for k in range(620):
        a = rnd.uniform(0, TAU); zz = rnd.triangular(-.75, 2.1, .6); cl = mn.noise(Vector((math.cos(a) * 3 + x, math.sin(a) * 3 + y, zz * 2.2)))
        if cl < -.05 + max(0, zz - .4) * .26: continue
        q = polar(1, a); r = rnd.uniform(.04, .13); h = r * rnd.uniform(.7, 1.25); ax = (q + Vector((rnd.uniform(-.35, .35), rnd.uniform(-.35, .35), rnd.uniform(-.3, .5)))).normalized()
        bn.lathe([(r, -.03), (r * .55, h), (r * .25, h * .6)], 5, Vector((x, y, zz)) + q * leg_r(li, (a + math.pi) % TAU - math.pi, zz), ax, tone=rnd.random(), edges={1: .8})
bn.build()

# --- Перила плиты: гнутые, местами оборваны
rl = Part('deck_rail'); rl.use('rust', .5); RR = SLAB_R - .28; NP = 34
gap = D(6.2)
posts = []
for k in range(NP):
    a = TAU * (k + .5) / NP
    if adist(a, LADDER_A) < gap: continue
    bend = Vector((rnd.gauss(0, .05), rnd.gauss(0, .05), 0)); q = polar(1, a)
    if k in (6, 7, 21, 22): bend = q * rnd.uniform(.16, .38) + polar(.1, a + 1.57)
    posts.append((a, q * RR + Vector((0, 0, SLAB_Z1)), q * RR + bend + Vector((0, 0, SLAB_Z1 + 1.08 - bend.length * .35))))
for a, p0, p1 in posts:
    rl.tube([p0 - Vector((0, 0, .02)), p0.lerp(p1, .5) + (p1 - p0) * 0, p1], .032, 7, tone=rnd.random()); q = polar(1, a)
    rl.box(p0 + Vector((0, 0, .012)), (.17, .17, .024), (0, 0, a), .004)
for i, (a, p0, p1) in enumerate(posts):
    b = posts[(i + 1) % len(posts)]
    if adist(b[0], a) > TAU / NP * 1.5: continue
    for lv, miss in ((1.0, (13,)), (.52, (3, 13, 14, 26))):
        s, e = p0.lerp(p1, lv), b[1].lerp(b[2], lv); m = (s + e) / 2; q = Vector((m.x, m.y, 0)).normalized(); m = m + q * .05 + Vector((0, 0, rnd.gauss(0, .02)))
        if i in miss: rl.tube([s, s.lerp(m, .5) - Vector((0, 0, .1)), s.lerp(m, .8) - Vector((0, 0, .42))], .026, 7, tone=.2); continue
        rl.tube([s, m, e], .029, 7, tone=rnd.random())
rl.build()

# --- Галерея
ga = Part('gallery')
ga.leakmask(lambda p: min(1, max(0, .5 + .9 * mn.noise(Vector((math.atan2(p.y, p.x) * 5, 0, 4.4))))))
ga.use('rust', .4)
ga.lathe([(2.78, 23.0), (2.95, 23.22), (3.6, 23.58), (GAL_R - .06, 23.76), (GAL_R + .02, 23.78), (GAL_R + .02, 23.93), (GAL_R - .02, 23.95)], 72, edges={3: .8, 4: .8, 5: 1})
for k in range(20):
    a = TAU * k / 20; q = polar(1, a); s = Vector((-q.y, q.x, 0)); w = .045
    P = [(2.72, 22.55), (2.86, 22.6), (3.5, 23.3), (GAL_R - .1, 23.62), (GAL_R - .1, 23.77), (2.72, 23.77)]
    A = [ga._v(q * r + s * w + Vector((0, 0, zz))) for r, zz in P]; B = [ga._v(q * r - s * w + Vector((0, 0, zz))) for r, zz in P]
    ga.face(A); ga.face(B[::-1])
    for i in range(6): j = (i + 1) % 6; ga.face((A[i], B[i], B[j], A[j]), .7)
# каменный пол плитами неправильной формы
ga.use('mortar', .2); ga.lathe([(DRUM_R - .05, GAL_Z - .03), (3.4, GAL_Z - .03), (GAL_R - .02, GAL_Z - .03)], 72)
ga.use('flag', .5)
rings = [(DRUM_R - .02, 3.02), (3.02, 3.78), (3.78, GAL_R - .03)]
for ri, (r0, r1) in enumerate(rings):
    a = rnd.uniform(0, .5); end = a + TAU
    while a < end - .02:
        da = rnd.uniform(.62, 1.15) / ((r0 + r1) / 2)
        if a + da > end - .16: da = end - a
        g = .013; hh = GAL_Z + rnd.uniform(-.006, .008); tl = (rnd.uniform(-.004, .004), rnd.uniform(-.004, .004)); tn = rnd.gauss(.5, .2)
        base = []
        cor = [(r0, a), (r0, a + da * .5), (r0, a + da), ((r0 + r1) / 2, a + da), (r1, a + da), (r1, a + da * .5), (r1, a), ((r0 + r1) / 2, a)]
        ctr = polar((r0 + r1) / 2, a + da / 2)
        for (r, an) in cor:
            w1 = mn.noise(Vector((r * 3.1, an * 7.7, ri))) * .11; ww = mn.noise(Vector((r * 5.1, an * 5.7, ri + 9))) * .055
            rr = r + (ww if r not in (rings[0][0], rings[2][1]) else 0); base.append(polar(rr, an + w1 / r))
        def ringv(shr, zz): return [ga._v(p + (ctr - p).normalized() * shr + Vector((0, 0, zz + tl[0] * p.x + tl[1] * p.y))) for p in base]
        L0, L1, L2, L3 = ringv(g, hh - .05), ringv(g + .004, hh - .012), ringv(g + .018, hh), ringv(g + .16, hh + rnd.uniform(-.004, .003)); C = ga._v(ctr + Vector((0, 0, hh)))
        for i in range(8):
            j = (i + 1) % 8
            ga.face((L0[i], L0[j], L1[j], L1[i]), .3, tn); ga.face((L1[i], L1[j], L2[j], L2[i]), 1, tn); ga.face((L2[i], L2[j], L3[j], L3[i]), 0, tn); ga.face((L3[i], L3[j], C), 0, tn)
        a += da
# Железный балкончик пушки: вынесен за край, чтобы ствол и трос проходили мимо камня и перил при любом повороте.
GC = Vector((0, 4.95, GAL_Z)); ga.use('iron', .45)
ga.lathe([(0, -.05), (.80, -.05), (.82, -.04), (.82, .006), (.81, .013), (0, .013)], 48, GC, edges={1: .6, 2: 1, 3: 1, 4: 1})
ga.use('rust', .5); ga.tube([GC + polar(.785, D(a), .045) for a in range(-24, 205, 6)], .020, 8)
for a in range(-20, 201, 20): ga.bolt(GC + polar(.70, D(a), .013), Vector((0, 0, 1)), .016, .012)
for sx in (-.42, .42):
    ga.box((sx, 4.90, 23.875), (.10, 1.50, .13), None, .008); ga.box((sx, 4.90, 23.935), (.16, 1.50, .016), None, .003); ga.box((sx, 4.90, 23.815), (.16, 1.50, .016), None, .003)
    ga.tube([Vector((sx, 5.52, 23.80)), Vector((sx, 2.70, 22.28))], .052, 10); ga.box((sx, 2.74, 22.30), (.24, .10, .34), None, .012)
    for bz in (-.11, .11):
        for bx in (-.075, .075): ga.bolt(Vector((sx + bx, 2.79, 22.30 + bz)), Vector((0, 1, 0)), .018, .016)
ga.build()

gr = Part('gallery_rail'); gr.use('blackpaint', .5); RG = GAL_R - .16; N = 15; PH = D(90); GAP = D(20)
def rail_arc(z, dz, r):   # у пушки пролёт выломан, концы погнуты
    pts = [polar(RG, PH + GAP + (TAU - 2 * GAP) * k / 84, z) for k in range(85)]
    pts[0] += polar(.10, PH + GAP) + Vector((0, 0, dz)); pts[-1] += polar(-.05, PH - GAP) + Vector((0, 0, -dz * .6)); return pts
gr.tube(rail_arc(GAL_Z + 1.04, -.07, 0), .047, 12); gr.tube(rail_arc(GAL_Z + .54, .05, 0), .038, 10)
for k in range(1, N):
    p = polar(RG, PH + TAU * k / N, GAL_Z)
    gr.lathe([(.125, -.01), (.125, .05), (.108, .066), (.085, .10), (.085, .15), (.072, .165), (.070, .30), (.060, .47), (.075, .485), (.082, .54), (.075, .595), (.058, .61), (.050, .92), (.064, .945), (.066, .97), (.083, 1.0), (.090, 1.04), (.083, 1.08), (.06, 1.115), (.03, 1.135), (0, 1.14)], 14, p, tone=rnd.random(), edges={1: 1, 2: .6, 7: .7, 13: .7})
    for j in range(4):
        q = polar(1, D(45) + j * D(90)); gr.bolt(p + q * .102 + Vector((0, 0, .05)), (0, 0, 1), .012, .012)
gr.build()

# --- Ржавый пояс, фонарь, купол
dr = Part('drum', (0, 0, GAL_Z))
dr.leakmask(lambda p: min(1, max(0, .45 + mn.noise(Vector((math.atan2(p.y, p.x) * 6, p.z * .3, 7))))))
DZ1 = 25.95; DW = .46
NS = 88
DU = axis(NS, [((EXIT_A + sg * (DW + .01) / DRUM_R) % TAU) / TAU for sg in (-1, 1)], .004); NS = len(DU) - 1   # край стены точно за косяком, без щели
def in_exit(i, j=0): return adist((DU[i] + DU[i + 1]) / 2 * TAU, EXIT_A) * DRUM_R < DW
dr.use('rust', .55)
def dw(r): return lambda u, v: (r * math.cos(DU[round(u * NS)] * TAU), r * math.sin(DU[round(u * NS)] * TAU), GAL_Z + v * (DZ1 - GAL_Z))
dr.grid(dw(DRUM_R), NS, 6, skip=lambda i, j: in_exit(i)); 
dr.recalc = True
for zz in (GAL_Z + .05, GAL_Z + .98, DZ1 - .06):
    a0, a1 = EXIT_A + (DW + .02) / DRUM_R, EXIT_A + TAU - (DW + .02) / DRUM_R
    if zz > DZ1 - .2: a0, a1 = 0, TAU
    dr.lathe([(DRUM_R, zz - .05), (DRUM_R + .022, zz - .046), (DRUM_R + .022, zz + .046), (DRUM_R, zz + .05)], 72, arc=a1 - a0, start=a0, edges={0: 1, 2: 1})
    for k in range(60):
        a = TAU * k / 60
        if a0 > 0 and adist(a, EXIT_A) * DRUM_R < DW + .06: continue
        q = polar(1, a); dr.rivet(q * (DRUM_R + .022) + Vector((0, 0, zz)), q, .017)
for k in range(10):
    a = EXIT_A + D(36) * k + D(18); q = polar(1, a); s = Vector((-q.y, q.x, 0)); R3 = Matrix((s, q, Vector((0, 0, 1)))).transposed()
    dr.box(q * (DRUM_R + .008) + Vector((0, 0, (GAL_Z + DZ1) / 2)), (.10, .03, DZ1 - GAL_Z - .05), R3, .006)
    for j in range(13): dr.rivet(q * (DRUM_R + .023) + s * .03 * (1 if j % 2 else -1) + Vector((0, 0, GAL_Z + .16 + j * .135)), q, .013)
q = polar(1, EXIT_A); s = Vector((-q.y, q.x, 0)); R3 = Matrix((s, q, Vector((0, 0, 1)))).transposed()
for sg in (-1, 1): dr.box(q * (DRUM_R - .0) + s * sg * (DW + .02) + Vector((0, 0, (GAL_Z + DZ1) / 2)), (.09, .12, DZ1 - GAL_Z), R3, .012)
hinge = q * (DRUM_R + .03) + s * DW; dv = (-s * math.cos(D(125)) + q * math.sin(D(125))).normalized(); nv = Vector((-dv.y, dv.x, 0)); RD = Matrix((dv, nv, Vector((0, 0, 1)))).transposed()
dr.box(hinge + dv * .45 + Vector((0, 0, GAL_Z + .95)), (.88, .035, 1.76), RD, .01, tone=.7)
for zz in (.35, .95, 1.55): dr.box(hinge + dv * .45 + nv * .025 + Vector((0, 0, GAL_Z + zz)), (.88, .02, .07), RD, .006)
dr.build()
# изнанка пояса
di = Part('drum_in'); di.recalc = False; di.use('innerpaint', .5)
di.grid(dw(DRUM_R - .05), NS, 6, skip=lambda i, j: in_exit(i), flip=True); di.build()

la = Part('lantern'); LZ0, LZ1, LR = DZ1, 28.15, 2.14; NM = 12
la.leakmask(lambda p: min(1, max(0, .4 + mn.noise(Vector((math.atan2(p.y, p.x) * 7, p.z * .4, 1))))))
la.use('rust', .6)
la.lathe([(LR - .16, LZ0 - .02), (DRUM_R + .06, LZ0 - .02), (DRUM_R + .06, LZ0 + .05), (LR + .05, LZ0 + .10), (LR + .05, LZ0 + .16), (LR - .10, LZ0 + .16)], 60, edges={1: 1, 3: .8, 4: 1})
la.use('blackpaint', .5)
for k in range(NM):
    a = TAU * k / NM; q = polar(1, a); s = Vector((-q.y, q.x, 0)); R3 = Matrix((s, q, Vector((0, 0, 1)))).transposed()
    la.box(q * LR + Vector((0, 0, (LZ0 + LZ1) / 2 + .06)), (.052, .09, LZ1 - LZ0 - .1), R3, .01, tone=rnd.random())
for zz in (LZ0 + .86, LZ0 + 1.52):
    la.lathe([(LR - .02, zz - .018), (LR + .03, zz - .018), (LR + .03, zz + .018), (LR - .02, zz + .018)], NM, start=0, edges={0: .5, 1: .5, 2: .5}, close=True)
la.use('rust', .5)
la.lathe([(LR - .1, LZ1), (LR + .28, LZ1), (LR + .34, LZ1 + .05), (LR + .34, LZ1 + .12), (LR + .2, LZ1 + .17), (LR + .06, LZ1 + .30)], 60, edges={0: .6, 1: 1, 2: 1})
la.use('copper', .5)
dome = [(LR + .08, LZ1 + .28)] + [((LR + .06) * math.cos(t) ** .92, LZ1 + .28 + 1.18 * math.sin(t)) for t in [D(8 + 9.4 * i) for i in range(9)]]
la.lathe(dome, 60); topz = dome[-1][1]
for k in range(NM):
    a = TAU * (k + .5) / NM; la.tube([polar(r + .012, a, zz) for r, zz in dome], .03, 6, tone=.35)
la.use('rust', .5)
la.lathe([(.36, topz - .03), (.36, topz + .06), (.26, topz + .1), (.22, topz + .30), (.33, topz + .34), (.33, topz + .39), (.16, topz + .46), (.10, topz + .52), (.19, topz + .60), (.215, topz + .70), (.19, topz + .80), (.08, topz + .88), (.035, topz + .96), (.018, topz + 1.75), (0, topz + 1.78)], 20, edges={0: .8, 4: .8, 5: .8})
la.build()
lb = Part('lantern_in'); lb.recalc = False; lb.use('innerpaint', .3)
lb.lathe([(r - .06, zz) for r, zz in dome][::1] + [(0, topz - .04)], 40)
for i in range(len(lb.f)): lb.f[i] = lb.f[i][::-1]
lb.build()
gl = Part('lantern_glass'); gl.recalc = False; gl.use('glass')
for k in range(NM):
    a0, a1 = TAU * k / NM, TAU * (k + 1) / NM
    for j, (z0, z1) in enumerate(((LZ0 + .16, LZ0 + .84), (LZ0 + .88, LZ0 + 1.50), (LZ0 + 1.54, LZ1))):
        if (k, j) in ((2, 0), (7, 1), (10, 2), (5, 0)): continue
        P = [polar(LR + .01, a0, z0), polar(LR + .01, a1, z0), polar(LR + .01, a1, z1), polar(LR + .01, a0, z1)]
        if (k, j) in ((3, 1), (8, 0), (11, 1)):   # осколок в углу
            I = [gl._v(P[0]), gl._v(P[1]), gl._v(P[1].lerp(P[2], .62)), gl._v(P[0].lerp(P[2], .38)), gl._v(P[0].lerp(P[3], .8))]
        else: I = [gl._v(p) for p in P]
        gl.face(I)
gl.build()

# --- Линза и лампа
ln = Part('lens', (0, 0, 26.0)); ln.use('brass', .5)
ln.lathe([(.20, 24.6), (.20, 25.55), (.34, 25.62), (.62, 25.70), (.62, 25.80), (.55, 25.84), (.0, 25.84)], 28, edges={2: .6, 3: 1, 4: .7}); ln.lathe([(.0, 27.48), (.5, 27.48), (.56, 27.52), (.56, 27.58), (.3, 27.72), (.12, 27.80), (.0, 27.80)], 28, edges={2: 1, 1: .7})
for k in range(8):
    a = TAU * (k + .5) / 8; ln.box(polar(.565, a, 26.66), (.03, .03, 1.66), (0, 0, a), .005)
ln.build()
lp = Part('lens_glass', (0, 0, 26.66)); lp.use('lensglass'); lp.recalc = True
H = .80; belt = .19; pr = [(.505 + .035 * math.cos(math.pi * .5 * t / 6), 26.66 + belt * t / 6) for t in range(-6, 7)]   # выпуклый пояс напротив лампы
up = []; z = belt + .006; nr = 8
for i in range(nr):     # кольца-призмы: длинная скошенная грань наружу, короткая полка внутрь
    hh = (H - belt) / nr; r = .515 - .135 * ((i + .5) / nr) ** 1.7; up += [(r - .012, 26.66 + z), (r + .022, 26.66 + z + .010), (r - .030, 26.66 + z + hh - .006)]; z += hh
dn = [(r, 2 * 26.66 - zz) for r, zz in up][::-1]
lp.lathe(dn + pr + up, 72, edges={i: 1.0 for i in range(len(dn) + len(pr) + len(up)) if (i < len(dn) and i % 3 != 0) or i >= len(dn) + len(pr) and (i - len(dn) - len(pr)) % 3 != 1}); lp.build(angle=16)
lm = Part('bulb', (0, 0, 26.66)); lm.use('bulbglass')
bp = [(0, 26.395), (.036, 26.40), (.046, 26.43), (.050, 26.47), (.062, 26.52), (.086, 26.58), (.106, 26.64), (.114, 26.70), (.110, 26.76), (.092, 26.815), (.060, 26.852), (.028, 26.868), (0, 26.872)]
lm.lathe(bp, 36); lm.use('bulb'); lm.tube([Vector((.045 * math.cos(t * .9) * (1 - .1 * (t % 2)), .045 * math.sin(t * .9), 26.62 + .10 * t / 26 + .012 * (t % 2))) for t in range(27)], .0045, 6)
lm.use('brass', .5); lm.lathe([(0, 26.28), (.058, 26.28), (.060, 26.30), (.054, 26.31), (.060, 26.32), (.054, 26.33), (.060, 26.34), (.054, 26.35), (.060, 26.36), (.062, 26.40), (.050, 26.43)], 28)
lm.use('iron', .4)
for b in (0, 1, 2): lm.tube([(.02 * math.cos(b * 2.1), .02 * math.sin(b * 2.1), 26.42), (.03 * math.cos(b * 2.1), .03 * math.sin(b * 2.1), 26.62)], .0022, 5)
lm.cyl((0, 0, 25.84), (0, 0, 26.29), .045, seg=20); lm.build()

# --- Лестничный колодец
ws = Part('well'); ws.recalc = False; ws.use('innerplaster', .5)
ROOM_TURN = STAIR_A0 + D(704); ROOM_A = ROOM_TURN % TAU; ROOM_Z = 8.0 + 16 * math.floor((704 / 900) * 80 + .5) / 80
print('ROOM', math.degrees(ROOM_A), ROOM_Z)
HOLES = [(o[0], math.asin(o[3] / WELL_R), o[1], o[2]) for o in OPEN] + [(D(90), math.asin(.5 / WELL_R), 7.9, 10.1), (ROOM_A, math.asin(.5 / WELL_R), ROOM_Z, ROOM_Z + 2.05)]
US = axis(96, [((h[0] + sg * h[1]) % TAU) / TAU for h in HOLES for sg in (-1, 1)], .004)
VS = axis(120, [(z - 8) / 15.95 for h in HOLES for z in (h[2], h[3])], .003)
NA2, NZ2 = len(US) - 1, len(VS) - 1
def wl(u, v): a = US[round(u * NA2)] * TAU; zz = 8 + VS[round(v * NZ2)] * 15.95; k = mn.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, zz * .8))) * .015; return ((WELL_R + k) * math.cos(a), (WELL_R + k) * math.sin(a), zz)
def well_hole(i, j):
    a, zz = (US[i] + US[i + 1]) / 2 * TAU, 8 + (VS[j] + VS[j + 1]) / 2 * 15.95
    return any(adist(a, h[0]) < h[1] and h[2] < zz < h[3] for h in HOLES)
ws.grid(wl, NA2, NZ2, skip=well_hole, flip=True)
ws.use('flag', .4); ws.grid(lambda u, v: polar(.05 + v * (WELL_R + .02), u * TAU, 8.02), 40, 5, flip=True)
ws.build()
# --- Порталы комнат: цельный камень между колодцем и комнатой
po = Part('portals'); po.use('stone', .5)
def portal(axis_, z0, h, near, far, wi=.5):
    """axis_: куда смотрит проём. near..far: от колодца до комнаты."""
    q = Vector(axis_); tt = Vector((-q.y, q.x, 0)); R3 = Matrix((tt, q, Vector((0, 0, 1)))).transposed(); m = (near + far) / 2; L = far - near
    for sg in (-1, 1):
        for k in range(4): po.box(q * m + tt * sg * (wi + .115) + Vector((0, 0, z0 + h * (k + .5) / 4)), (.29, L + .012 * (k % 2), h / 4 - .006), R3, .016, tone=.42 + .2 * ((k * 7 + sg) % 3) / 2)
    po.box(q * m + Vector((0, 0, z0 + h + .14)), (wi * 2 + .60, L + .03, .30), R3, .02, tone=.6)
    po.use('flag', .5); po.box(q * m + Vector((0, 0, z0 - .015)), (wi * 2 + .02, L + .02, .10), R3, .015); po.use('stone', .5)
portal((0, 1, 0), 8.0, 2.08, 1.96, 2.50, .47)
portal((-1, 0, 0), ROOM_Z, 2.05, 1.97, 2.62, .47)
po.build()
# --- Двери комнат: сами открываются, начало координат на петле
ds = Part('door_shop', (.465, 2.26, 8.07)); ds.use('planks', .4); DH = 2.00
for k in range(5): ds.box((.465 - .093 - k * .186, 2.26, 8.07 + DH / 2), (.180, .052, DH), None, .008, tone=(.35, .6, .45, .7, .4)[k])
for k in range(1, 5): ds.box((.465 - k * .186, 2.26, 8.07 + DH / 2), (.012, .034, DH - .004), None, .002, tone=.15)   # шип в пазу: между досками ничего не просвечивает
for zz in (.28, 1.02, 1.74):
    for sd in (-1, 1): ds.use('iron', .4); ds.box((.465 - .43, 2.26 + sd * .031, 8.07 + zz), (.84, .012, .075), None, .004)
    for k in range(5): ds.rivet((.465 - .09 - k * .186, 2.26 - .037, 8.07 + zz), (0, -1, 0), .014); ds.rivet((.465 - .09 - k * .186, 2.26 + .037, 8.07 + zz), (0, 1, 0), .014)
for sd in (-1, 1): ds.use('brass', .5); ds.tube([Vector((-.36, 2.26 + sd * .06, 9.05)) + Vector((.055 * math.cos(b), 0, .055 * math.sin(b))) for b in [TAU * i / 20 for i in range(20)]], .009, 8, closed=True); ds.lathe([(0, .0), (.035, 0), (.035, .012), (.014, .02), (.012, .045), (0, .05)], 16, (-.36, 2.26 + sd * .026, 9.105), (0, sd, 0))
ds.build()
dc = Part('door_card', (-2.30, .465, ROOM_Z + .045)); dc.use('casepaint', .5); z9 = ROOM_Z + .045; DH = 1.97
dc.box((-2.30, 0, z9 + DH / 2), (.045, .925, DH), None, .01)
dc.use('iron', .5)
for sd in (-1, 1):
    for zz in (.06, DH / 2, DH - .06): dc.box((-2.30 + sd * .028, 0, z9 + zz), (.014, .90, .085), None, .004)
    for yy in (-.42, .42): dc.box((-2.30 + sd * .028, yy, z9 + DH / 2), (.012, .07, DH - .06), None, .004)
    for k in range(9):
        for yy in (-.42, .42): dc.rivet((-2.30 + sd * .034, yy, z9 + .12 + k * .215), (sd, 0, 0), .014)
    dc.use('brass', .5); c = Vector((-2.30 + sd * .085, -.22, z9 + 1.02)); dc.tube([c + Vector((0, .13 * math.cos(b), .13 * math.sin(b))) for b in [TAU * i / 32 for i in range(32)]], .013, 9, closed=True)
    for b in range(4): dc.tube([c, c + Vector((0, .13 * math.cos(b * TAU / 4 + .4), .13 * math.sin(b * TAU / 4 + .4)))], .008, 6)
    dc.cyl(c - Vector((sd * .06, 0, 0)), c + Vector((sd * .015, 0, 0)), .022, seg=16); dc.use('iron', .5)
dc.build()
sp = Part('stairs'); NS2 = 80
sp.use('iron', .5)
PROFILE = PROFILE_
def rise(t):   # градусы -> высота
    for (t0, h0), (t1, h1) in zip(PROFILE, PROFILE[1:]):
        if t <= t1: return h0 + (h1 - h0) * (t - t0) / (t1 - t0)
    return 24.0
def turn_at(h, last=False):   # высота -> градусы
    for (t0, h0), (t1, h1) in zip(PROFILE, PROFILE[1:]):
        if h1 > h0 and h <= h1 + 1e-6 and not (last and h >= h1 - 1e-6 and t1 == 680): return t0 + (t1 - t0) * (h - h0) / (h1 - h0)
    return 900
for k in range(NS2):
    zz = 8 + 16 * (k + 1) / NS2; land = abs(zz - 20.6) < .01; tn = rnd.random(); th = .035
    a0 = STAIR_A0 + D(turn_at(zz - .2, last=abs(zz - .2 - 20.6) < .01)); a1 = STAIR_A0 + D(732 if land else turn_at(zz)) + D(1.2)
    arc = [a0 + (a1 - a0) * i / (14 if land else 2) for i in range(15 if land else 3)]; ring = [(.2, a0)] + [(WELL_R - .015, a) for a in arc] + ([(.2, a) for a in arc[::-1][:-1]] if land else [(.2, a1)])
    T = [[sp._v(polar(r, a, zt)) for r, a in ring] for zt in (zz - th, zz)]; n_ = len(ring)
    if land:   # длинная площадка набрана из полос, чтобы край шёл по кругу
        m_ = len(arc)
        for i in range(m_ - 1):
            o0, o1, i0, i1 = 1 + i, 2 + i, (0 if i == 0 else n_ - i), n_ - 1 - i
            sp.face((T[1][i0], T[1][o0], T[1][o1], T[1][i1]), 0, tn); sp.face((T[0][i1], T[0][o1], T[0][o0], T[0][i0]), 0, tn)
        for f_ in (.25, .5, .75, .985): am = a0 + (a1 - a0) * f_; sp.box(polar(1.17, am, 0) + Vector((0, 0, zz - .095)), (1.9, .014, .12), (0, 0, am), .003, tone=tn)
    else: sp.face(T[1], 0, tn); sp.face(T[0][::-1], 0, tn)
    for i in range(n_): j = (i + 1) % n_; sp.face((T[0][i], T[0][j], T[1][j], T[1][i]), 1, tn)
    sp.box(polar(1.17, a0, 0) + Vector((0, 0, zz - .1)) + polar(.012, a0 + 1.57), (1.9, .012, .13), (0, 0, a0), .003, tone=tn)
sp.cyl((0, 0, 8), (0, 0, 24.6), .2, seg=20, tone=.4)
for zz in range(9, 24, 2): sp.lathe([(.2, zz), (.235, zz + .02), (.235, zz + .09), (.2, zz + .11)], 20, edges={0: 1, 1: .5, 2: 1})
hr = [polar(WELL_R - .10, STAIR_A0 + STAIR_TURN * t / 120, .95 + rise(7.5 * t)) for t in range(3, 121)]
def nodoor(p): a = math.atan2(p.y, p.x); return not (adist(a, ROOM_A) * WELL_R < .62 and ROOM_Z - .3 < p.z < ROOM_Z + 2.0) and not any(adist(a, o[0]) * WELL_R < o[3] and o[1] < p.z < o[2] for o in WINDOWS)
seg = []
for p in hr + [None]:
    if p is not None and nodoor(p): seg.append(p)
    else:
        if len(seg) > 2:
            sp.tube(seg, .02, 7, tone=.7); n_ = max(1, round((len(seg) - 3) / 5))
            for i in range(n_ + 1):   # кронштейны держат поручень у стены
                c = seg[1 + round((len(seg) - 3) * i / n_)]; q = polar(1, math.atan2(c.y, c.x)); w = q * (WELL_R + .03 if c.z < 24.0 else DRUM_R - .045) + Vector((0, 0, c.z - .07)); sp.tube([c - Vector((0, 0, .012)), c + q * .035 - Vector((0, 0, .055)), w], .009, 6, tone=.6); sp.lathe([(0, 0), (.034, 0), (.034, .008), (.028, .013), (0, .013)], 12, q * (WELL_R - .012) + Vector((0, 0, c.z - .066)), -q, tone=.5, edges={1: 1, 2: 1})
        seg = []
# пол под фонарём с проёмом
HOLE0, HOLE1 = (STAIR_A0 + STAIR_TURN - D(118)), (STAIR_A0 + STAIR_TURN)
sp.use('iron', .4)
def fl(z, flip): sp.grid(lambda u, v: polar(.18 + v * (DRUM_R - .035 - .18), HOLE1 + u * (TAU - (HOLE1 - HOLE0)), z), 36, 4, flip=flip)
fl(24.0, False); fl(23.95, True)
for a in (HOLE0, HOLE1): sp.box(polar(1.18, a, 23.975), (2.0, .03, .07), (0, 0, a), .006)
# железное кольцо над лестницей: закрывает зазор между верхом каменной стены и ржавым поясом
KR = [(WELL_R + .03, 23.845), (WELL_R - .055, 23.845), (WELL_R - .055, 24.045), (WELL_R - .04, 24.06), (DRUM_R - .035, 24.06), (DRUM_R - .035, 23.99)]
sp.lathe(KR, 40, arc=HOLE1 - HOLE0 + .02, start=HOLE0 - .01, edges={1: 1, 2: .6, 3: .6})
for a in (HOLE0, HOLE1): sp.box(polar((WELL_R - .06 + DRUM_R - .035) / 2, a, 23.955), (DRUM_R - WELL_R + .03, .05, .22), (0, 0, a), .005)
for k in range(13): a = HOLE0 + (HOLE1 - HOLE0) * (k + .5) / 13; sp.bolt(polar(2.19, a, 24.06), (0, 0, 1), .013, .010); sp.rivet(polar(WELL_R - .055, a, 23.94), polar(-1, a), .012)
sp.tube([polar(WELL_R - .1, HOLE0, 24.0), polar(WELL_R - .1, HOLE0, 24.95), polar(.34, HOLE0, 24.95), polar(.34, HOLE0, 24.0)], .02, 7); sp.tube([polar(WELL_R - .1, HOLE0, 24.5), polar(.34, HOLE0, 24.5)], .016, 7)
sp.build()

# --- Железо на стене башни: крюк под круг, основания наружных фонарей. Места те же, что в station.gd (BUOY, WALL_LAMPS).
wi = Part('wall_irons'); wi.use('iron', .5)
def iron(a, z, w, h, r0, r1): q = polar(1, D(a)); wi.box(q * (r0 + r1) / 2 + Vector((0, 0, z)), (r1 - r0, w, h), (0, 0, D(a)), .006); return q
for a, z, r in ((200, 10.35, 3.045), (72, 10.4, 3.055)):
    q = iron(a, z, .17, .30, 2.93, r); s = Vector((-q.y, q.x, 0))
    for sx in (-1, 1): [wi.bolt(q * r + s * .062 * sx + Vector((0, 0, z + dz)), q, .013, .010) for dz in (-.125, .125)]
q = iron(278, 9.86, .09, .16, 2.95, 3.062); wi.tube([q * 3.05 + Vector((0, 0, 9.862)), q * 3.21 + Vector((0, 0, 9.852)), q * 3.245 + Vector((0, 0, 9.872)), q * 3.25 + Vector((0, 0, 9.91))], .013, 9)
for dz in (-.055, .055): wi.bolt(q * 3.062 + Vector((0, 0, 9.86 + dz)), q, .012, .010)
wi.build()

# --- Причал
dk = Part('dock'); X0, X1, Y0, Y1, DZ = -16.9, -9.5, -2.3, 2.3, 1.5
dk.leakmask(lambda p: min(1, max(0, .5 + mn.noise(Vector((p.x * 1.3, p.y * 1.3, 0))))))
dk.use('rust', .4)
for yy in (Y0, -.75, .75, Y1): dk.box(((X0 + X1) / 2, yy, DZ - .16), (X1 - X0, .12, .24), None, .012)
for xx in (X0, X0 + 1.85, X0 + 3.7, X0 + 5.55, X1): dk.box((xx, 0, DZ - .15), (.12, Y1 - Y0, .22), None, .012)
dk.use('grate', .5)
n = int((X1 - X0) / .072)
for k in range(n): dk.box((X0 + .04 + k * .072, 0, DZ - .02), (.012, Y1 - Y0 - .06, .04), None, .002, tone=rnd.uniform(.35, .65))
for k in range(9): dk.box(((X0 + X1) / 2, Y0 + .25 + k * .51, DZ - .012), (X1 - X0 - .06, .014, .022), None, .002)
dk.use('rust', .55)
for (cx, cy, sx, sy) in (((X0 + X1) / 2, Y0 - .02, X1 - X0, .035), (X0 - .02, 0, .035, Y1 - Y0)):
    dk.box((cx, cy, DZ + .17), (sx, sy, .42), None, .008); dk.box((cx, cy, DZ + .39), (sx + .02, .09 if sx > sy else sy, .035) if sx > sy else (.09, sy + .02, .035), None, .006)
    for k in range(9):
        t = -.45 + .9 * k / 8; dk.bolt((cx + (sx * t if sx > sy else -.02), cy + (sy * t if sy > sx else -.02), DZ + .12), (0, -1, 0) if sx > sy else (-1, 0, 0), .02, .018)
dk.use('pile', .5)
for xx in (X0 + .1, X0 + 2.5, X0 + 4.9, X1 - .1):
    for yy in (Y0 + .1, Y1 - .05):
        tp = DZ + rnd.uniform(.45, .85); lean = rnd.uniform(-.05, .05)
        dk.lathe([(.19, -3), (.19, 0), (.18, 1.2), (.175, tp - .04), (.15, tp), (0, tp + .015)], 12, (xx + lean * 0, yy + (.18 if yy > 0 else -.18), 0), (lean * .3, lean * .2, 1), tone=rnd.random(), edges={3: 1})
for k in range(90):
    dk.use('barnacle'); xx = rnd.choice((X0 + .1, X0 + 2.5, X0 + 4.9, X1 - .1)); yy = rnd.choice((Y0 - .08, Y1 + .13)); a = rnd.uniform(0, TAU); q = polar(1, a); r = rnd.uniform(.025, .055)
    dk.lathe([(r, -.02), (r * .6, r * .8), (r * .4, r), (r * .25, r * .5)], 6, Vector((xx, yy, rnd.uniform(-.6, .9))) + q * .185, q, tone=rnd.random(), edges={1: .8})
# Кронштейн лёгкого гарпуна за бортом: ствол поворачивается вдоль причала и не упирается в борт.
BY = 1.20; dk.use('rust', .5); dk.box((-17.38, BY, DZ - .017), (.86, .74, .030), None, .006)
for sy in (-.37, .37): dk.box((-17.38, BY + sy, DZ - .055), (.88, .045, .11), None, .006); dk.tube([Vector((-17.70, BY + sy * .8, DZ - .08)), Vector((-16.99, BY + sy * .8, DZ - .86))], .030, 9)
dk.box((-17.815, BY, DZ - .050), (.045, .78, .12), None, .006); dk.box((-16.985, BY, DZ - .47), (.035, .78, .98), None, .008)
for bz in (-.10, -.26, -.80):
    for by in (-.30, -.10, .10, .30): dk.bolt((-17.0025, BY + by, DZ + bz), (-1, 0, 0), .018, .016)
dk.build()
ls = Part('ladder'); ls.use('rust', .5); A, B = Vector((-13.9, 0, DZ)), Vector((-10.55, 0, SLAB_Z1)); W = .52
for sy in (-W, W):
    d = (B - A).normalized(); L = (B - A).length; u = Vector((-d.z, 0, d.x)); R3 = Matrix((d, Vector((0, 1, 0)), u)).transposed()
    ls.box((A + B) / 2 + Vector((0, sy, 0)), (L + .1, .045, .2), R3, .008)
    top = [A + Vector((.05, sy, .1))] + [A.lerp(B, t) + Vector((-.12, sy, .92)) for t in (.06, .35, .68, .98)] + [B + Vector((.35, sy, .95)), B + Vector((.4, sy, 0))]; ls.tube(top, .024, 7)
    for t in (.3, .62, .9): p = A.lerp(B, t); ls.tube([p + Vector((0, sy, 0)), p + Vector((-.12, sy, .92))], .017, 6)
for k in range(24):
    p = A.lerp(B, (k + .7) / 24); ls.box(p, (.21, W * 2, .028), None, .005, tone=rnd.random())
ls.build()
# цепи и тросы под плитой
ch = Part('chains'); ch.use('rust', .3)
for (a, r, L) in ((D(285), 10.45, 4.6), (D(330), 10.5, 3.2), (D(60), 10.5, 5.0)):
    q = polar(r, a); ch.tube([q + Vector((0, 0, SLAB_Z0 + .3)), q + polar(.12, a, 0) + Vector((0, 0, SLAB_Z0))] + [q + polar(.12, a, 0) + Vector((.02 * math.sin(i), 0, SLAB_Z0 - L * i / 6)) for i in range(1, 7)], .02, 6)
    ch.lathe([(.05, 0), (.09, .06), (.09, .16), (.03, .24), (0, .25)], 8, q + polar(.12, a, 0) + Vector((0, 0, SLAB_Z0 - L - .24)))
ch.build()

bake(rays=20, dist=1.6)
export('assets/models/station.glb')
json_out = {'room_a': math.degrees(ROOM_A), 'room_z': ROOM_Z, 'windows': [[round(math.degrees(w[0]), 2), round(w[1], 3), round(w[2], 3), w[3]] for w in WINDOWS], 'hole': [math.degrees(HOLE0), math.degrees(HOLE1)]}
import json; json.dump(json_out, open(ROOT + '/data/station.json', 'w'))
