"""Улучшения маяка и платформы в мировых координатах Blender. Имя: что_уровень."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
reset(); D = math.radians; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); rnd = random.Random(5); LZ = 26.66
def frame(a): q = polar(1, a); return q, Vector((-q.y, q.x, 0)), Matrix((Vector((-q.y, q.x, 0)), q, Z)).transposed()
def torus(p, c, R, r, seg=48, n=10, ax=Z):
    q = Z.rotation_difference(ax); p.tube([Vector(c) + q @ Vector((R * math.cos(a), R * math.sin(a), 0)) for a in [TAU * i / seg for i in range(seg)]], r, n, closed=True)
def lamp_post(p, base, h, arm=.0, a=0.0, bulb='nightbulb'):
    """Фонарь на стойке: труба, колпак, защитная решётка, лампа."""
    b = Vector(base); p.use('blackpaint', .5); p.lathe([(0, 0), (.10, 0), (.10, .02), (.05, .05), (.035, .12), (.030, h - .1), (.040, h - .08), (.040, h), (0, h)], 14, b, edges={1: 1, 6: .6}); t = b + Z * h
    if arm: e = t + polar(arm, a); p.tube([t - Z * .04, t + Z * .10 + polar(arm * .35, a), e + Z * .10, e + Z * .02], .016, 8); t = e - Z * .20
    p.use('copper', .5); p.lathe([(.02, .24), (.05, .22), (.055, .17), (.17, .11), (.175, .095), (.04, .12)], 22, t, edges={3: 1, 4: 1}); p.use('iron', .4)
    for k in range(6): q = polar(.075, TAU * k / 6); p.tube([t + q + Z * .11, t + q * 1.15 + Z * .02, t + q * .75 - Z * .06], .0045, 5)
    torus(p, t + Z * .03, .086, .0045, 20, 5); p.use(bulb, .5); p.lathe([(0, -.045), (.035, -.03), (.045, .01), (.038, .06), (.02, .10), (0, .11)], 14, t); return t

# --- Лампа
p = Part('lamp_1'); p.use('brass', .8); p.lathe([(.60, 25.80), (.70, 25.80), (.72, 25.82), (.72, 25.90), (.70, 25.92), (.60, 25.92)], 40, edges={1: 1, 3: 1})
for k in range(8): p.bolt(polar(.66, TAU * k / 8, 25.92), Z, .016, .016)
p.use('bulb'); p.tube([Vector((.030 * math.cos(t * 1.3), .030 * math.sin(t * 1.3), 26.60 + .16 * t / 40)) for t in range(41)], .005, 6); p.build()
p = Part('lamp_2'); p.use('bulbglass'); p.lathe([(0, 26.36), (.06, 26.37), (.075, 26.42), (.10, 26.50), (.150, 26.60), (.168, 26.70), (.155, 26.80), (.11, 26.88), (.05, 26.925), (0, 26.93)], 36); p.build()
p = Part('lamp_3'); p.use('copperpipe', .8); p.lathe([(.30, 27.98), (.80, 27.90), (1.30, 27.72), (1.62, 27.50), (1.64, 27.50), (1.66, 27.53), (1.32, 27.76), (.80, 27.945), (.30, 28.02)], 64, edges={3: 1, 4: 1, 5: 1})
p.use('brass', .5); torus(p, (0, 0, 27.50), 1.645, .022, 64, 8)
for k in range(6): a = TAU * k / 6; p.tube([polar(1.64, a, 27.51), polar(1.78, a, 27.9), polar(1.90, a, 28.3), polar(2.16, a, 28.42)], .012, 7)
p.use('bulb'); p.tube([Vector((.055 * math.cos(-t * 1.1), .055 * math.sin(-t * 1.1), 26.60 + .16 * t / 40)) for t in range(41)], .005, 6); p.build()
p = Part('lamp_4', (0, 0, LZ)); p.use('brass', .7)
for zz in (25.98, 27.36): p.lathe([(.93, zz - .03), (1.00, zz - .03), (1.02, zz - .015), (1.02, zz + .015), (1.00, zz + .03), (.93, zz + .03)], 48, close=True, edges={1: 1, 3: 1})
for k in range(12): a = TAU * k / 12; p.box(polar(.975, a, LZ), (.035, .028, 1.36), (0, 0, a), .006)
for k in range(8):      # спицы от нижнего кольца лампы и от верха линзы: клетка не висит
    a = TAU * (k + .5) / 8; p.box(polar(.80, a, 25.935), (.36, .026, .034), (0, 0, a), .006); p.box(polar(.75, a, 27.375), (.44, .022, .030), (0, 0, a), .006)
for k in range(4):      # четыре круглые линзы: из них выходит большой луч
    a = TAU * k / 4; q = polar(1, a); c = q * .99 + Z * LZ; p.use('brass', .7); p.lathe([(.40, -.03), (.44, -.03), (.45, -.015), (.45, .03), (.40, .035)], 40, c, q, close=True, edges={1: 1, 3: 1}); p.use('lensglass')
    prof = [(0, .085)] + [(r, .085 - .06 * (r / .15) ** 2) for r in (.05, .10, .15)]
    for i in range(4): r0 = .155 + i * .06; prof += [(r0, .062), (r0 + .055, .018)]
    p.lathe(prof + [(.40, .0), (0, .0)], 40, c, q)
p.build()
p = Part('lamp_5'); p.use('copper', .6); p.lathe([(.42, 30.00), (.52, 29.98), (.56, 30.02), (.56, 30.30), (.46, 30.42), (.36, 30.46)], 36, edges={1: 1, 3: 1}); p.use('blackpaint', .4)
for k in range(4): a = TAU * (k + .5) / 4; p.box(polar(.33, a, 30.12), (.42, .022, .05), (0, 0, a), .005)
for k in range(12): a = TAU * k / 12; q, s, R3 = frame(a); p.box(q * .565 + Z * 30.16, (.09, .02, .20), R3, .006)
p.use('iron', .6)
for sg in (-1, 1): p.cyl((sg * .05, .0, LZ + sg * .06 + .02), (sg * .20, .0, LZ + sg * .62), .018, seg=10)
p.use('bulb'); p.lathe([(0, -.03), (.028, -.02), (.036, 0), (.028, .02), (0, .03)], 14, (0, 0, LZ + .02)); p.build()
p = Part('lamp_6', (0, 0, LZ)); p.use('bronze', .8)
for zz in (25.84, 27.50): p.lathe([(1.24, zz - .025), (1.32, zz - .025), (1.34, zz), (1.32, zz + .025), (1.24, zz + .025)], 56, close=True, edges={1: 1, 2: 1})
for k in range(8): a = TAU * k / 8; p.box(polar(.98, a, 25.84), (.58, .034, .040), (0, 0, a), .008)     # спицы к кольцу лампы
for k in range(16):
    a = TAU * k / 16; q, s, R3 = frame(a); p.use('bronze', .8); p.box(q * 1.28 + Z * LZ, (.022, .030, 1.62), R3, .005)
    if k % 2: continue
    p.use('lensglass')
    for j in range(9): zz = 25.96 + j * .165; w = .42; P = [q * 1.27 - s * w * .5, q * 1.27 + s * w * .5]; A = [p._v(P[0] + Z * zz), p._v(P[1] + Z * zz), p._v(P[1] + q * .06 + Z * (zz + .05)), p._v(P[0] + q * .06 + Z * (zz + .05)), p._v(P[1] + Z * (zz + .15)), p._v(P[0] + Z * (zz + .15))]; p.face((A[0], A[1], A[2], A[3]), 1); p.face((A[3], A[2], A[4], A[5]), 0); p.face((A[5], A[4], A[1], A[0]), 0)
p.build()
# --- Линза
p = Part('lens_1'); p.use('brass', .95)
for zz, r in ((25.855, .575), (27.465, .575)): p.lathe([(r - .06, zz - .02), (r, zz - .02), (r + .012, zz - .01), (r + .012, zz + .01), (r, zz + .02), (r - .06, zz + .02)], 48, edges={1: 1, 3: 1})
p.build()
p = Part('lens_2'); p.use('lensglass')
for i in range(4): r0, z0 = .66 + i * .045, 25.76 - i * .085; p.lathe([(r0, z0), (r0 + .05, z0 - .02), (r0 + .015, z0 - .075)], 64, close=True, edges={0: 1, 1: 1})
p.use('brass', .6); torus(p, (0, 0, 25.42), .83, .014, 56, 8)
for k in range(8): a = TAU * (k + .5) / 8; p.tube([polar(.62, a, 25.78), polar(.83, a, 25.43)], .010, 6)
p.build()
p = Part('lens_3'); p.use('brass', .7)
for k in range(4): a = TAU * k / 4 + D(45); q = polar(1, a); c = q * .74 + Z * 26.02; p.cyl(q * .56 + Z * 26.02, q * .76 + Z * 26.02, .010, seg=10); torus(p, c, .062, .008, 24, 7, q); p.lathe([(0, -.012), (.016, -.012), (.016, .016), (0, .018)], 12, c, q, edges={1: 1, 2: 1}); [p.tube([c, c + (q.cross(Z) * math.cos(b) + Z * math.sin(b)) * .062], .005, 5) for b in (0, 2.1, 4.2)]
p.build()
p = Part('lens_4', (0, 0, 27.8)); p.use('brass', .7)
for zz in (27.60, 28.06): p.lathe([(.30, zz - .015), (.385, zz - .015), (.395, zz), (.385, zz + .015), (.30, zz + .015)], 40, close=True, edges={1: 1, 2: 1})
p.use('lensglass'); pr = []
for i in range(6): z0 = 27.625 + i * .070; pr += [(.345, z0), (.375, z0 + .012), (.340, z0 + .062)]
p.lathe(pr, 56, edges={i: 1 for i in range(18) if i % 3 != 1}); p.build()

# --- Генератор на плите
def genset(p, c, a, new=0.0):
    q, s, R3 = frame(a); c = Vector(c); W = lambda x, y, z: c + s * x + q * y + Z * z
    p.use('rust' if not new else 'blackpaint', .4)
    for sg in (-1, 1): p.box(W(0, sg * .34, .07), (2.3, .11, .13), R3, .012)
    for x in (-.95, .0, .95): p.box(W(x, 0, .07), (.10, .62, .09), R3, .01)
    p.use('casepaint', .4 + new * .3); p.box(W(-.35, 0, .48), (.95, .50, .66), R3, .04)
    for k in range(4): p.box(W(-.70 + k * .235, 0, .88), (.17, .36, .16), R3, .02); p.lathe([(0, 0), (.035, 0), (.035, .05), (.02, .07), (0, .07)], 10, W(-.70 + k * .235, .06, .96), edges={1: 1})
    p.use('iron', .4)
    for sg in (-1, 1):   # лапы: мотор и генератор стоят на раме
        for x in (-.72, .02): p.box(W(x, sg * .27, .155), (.10, .17, .07), R3, .008)
        p.box(W(-.94, sg * .20, .15), (.07, .07, .11), R3, .006); p.box(W(-.87, sg * .16, .72), (.14, .035, .035), R3, .004)
        for x in (.42, .82): p.box(W(x, sg * .235, .20), (.07, .20, .17), R3, .008)
    for k in range(9): p.box(W(-.94, -.20 + k * .05, .50), (.05, .020, .56), R3, .004)
    p.box(W(-.94, 0, .80), (.09, .52, .06), R3, .01); p.box(W(-.94, 0, .20), (.09, .52, .06), R3, .01)
    ax = s; p.use('casepaint', .3 + new * .3); p.lathe([(0, -.42), (.20, -.42), (.27, -.38), (.28, -.34), (.28, .30), (.26, .34), (.18, .38), (0, .38)], 32, W(.62, 0, .46), ax, edges={2: 1, 4: 1})
    p.use('iron', .4)
    for k in range(18): b = TAU * k / 18; p.box(W(.60, 0, .46) + (q * math.cos(b) + Z * math.sin(b)) * .285, (.58, .014, .022), Matrix((s, q * -math.sin(b) + Z * math.cos(b), q * math.cos(b) + Z * math.sin(b))).transposed(), .003)
    p.box(W(.62, 0, .82), (.30, .22, .14), R3, .015); p.use('rust', .3); p.tube([W(-.5, -.24, .80), W(-.45, -.34, .86), W(-.42, -.36, 1.10), W(-.42, -.36, 1.75), W(-.42, -.42, 1.84)], .038, 10)
GA = D(133); GC = polar(6.9, GA, 8.0)
p = Part('generator_0'); genset(p, GC, GA); q, s, _ = frame(GA); p.use('rubber', .3); e = GC + s * .62 + Z * .85; p.tube([e, e + s * .3 - Z * .3, e + s * .5 - Z * .82, polar(5.2, D(120), 8.03), polar(3.9, D(112), 8.03), polar(3.05, D(110), 8.06), polar(2.95, D(110), 9.2), polar(2.92, D(110), 12)], .026, 8); p.build()
p = Part('generator_1'); q, s, R3 = frame(GA); W = lambda x, y, z: GC + s * x + q * y + Z * z; p.use('brass', .8)
for k in range(4): p.lathe([(0, 0), (.055, 0), (.060, .008), (.060, .040), (.05, .05), (0, .05)], 16, W(-.70 + k * .235, -.02, .965), edges={1: 1, 3: 1})
p.use('copperpipe', .7); p.tube([W(-.78, .27, .55)] + [W(-.78 + .24 * k, .30, .82 + (.05 if k % 2 else 0)) for k in range(5)] + [W(.25, .28, .60)], .013, 8)
p.use('blackpaint', .5); p.lathe([(0, -.03), (.19, -.03), (.20, -.02), (.20, .02), (.19, .03), (0, .03)], 28, W(.14, 0, .46), s, edges={1: 1, 3: 1}); p.use('dialface', .8); p.lathe([(0, .0), (.05, .0), (.055, -.008), (.055, -.03), (0, -.03)], 20, W(.62, -.118, .83), -q, edges={1: 1}); p.build()
p = Part('generator_2'); p.use('copperpipe', .9)
for k in range(13): torus(p, W(.36 + k * .042, 0, .46), .305, .017, 40, 8, s)
p.use('brass', .6)
for b in (0.6, 2.2, 3.8, 5.4): p.box(W(.61, 0, .46) + (q * math.cos(b) + Z * math.sin(b)) * .328, (.60, .03, .03), Matrix((s, q * -math.sin(b) + Z * math.cos(b), q * math.cos(b) + Z * math.sin(b))).transposed(), .006)
p.build()
p = Part('generator_2_lamps')
for k, a in enumerate((D(198), D(162), D(112), D(62), D(12), D(322), D(272), D(232))): lamp_post(p, polar(9.95, a, 8.0), 2.3, .34, a + math.pi)
p.build()
def garland(p, pts, sag, step):
    """Провод с лампами между опорами: провисает, лампы висят вниз."""
    for A, B in zip(pts, pts[1:]):
        L = (B - A).length; n = max(2, round(L / step)); at = lambda t: A.lerp(B, t) - Z * sag * 4 * t * (1 - t); p.use('rubber', .3); p.tube([at(i / 10) for i in range(11)], .007, 5)
        for i in range(1, n):
            q = at(i / n); p.use('blackpaint', .4); p.lathe([(0, .0), (.014, .0), (.016, -.035), (.011, -.045), (0, -.045)], 8, q); p.use('nightbulb'); p.lathe([(0, -.045), (.012, -.05), (.026, -.075), (.024, -.095), (.012, -.112), (0, -.115)], 8, q)
POSTS = [polar(9.95, D(a), 8.0) + Z * 2.36 for a in (62, 112, 162, 198, 232, 272, 322, 372)]
p = Part('generator_3_lights'); garland(p, POSTS, .42, .85); p.build()
p = Part('generator_4_lights'); garland(p, [polar(4.66, D(a), 23.86) for a in range(0, 361, 24)], .10, .62); p.build()
p = Part('generator_3'); GC3 = polar(6.7, D(108), 8.0); genset(p, GC3, D(108), 1.0); q3, s3, _ = frame(D(108)); p.use('rubber', .3); p.tube([GC3 - s3 * 1.0 + Z * .3, GC3 - s3 * 1.3 + Z * .03, W(1.2, .1, .03), W(.9, 0, .5)], .024, 8); p.build()
p = Part('generator_4'); AM = D(120.5); q, s, R3 = frame(AM); C4 = polar(6.75, AM, 8.0); W4 = lambda x, y, z: C4 + s * x + q * y + Z * z; p.use('copper', .5)
for k in range(24): p.box(W4(-2.82 + k * .245, 0, 2.556 + .016 * (k % 2)), (.25, 2.1, .02), R3 @ Matrix.Rotation(D(7), 3, 'X'), .004)
p.use('blackpaint', .5)
for x in (-2.8, 0, 2.8):
    for y in (-.95, .95): p.box(W4(x, y, 1.25), (.07, .07, 2.5), R3, .008); p.box(W4(x, y, .015), (.2, .2, .03), R3, .006)
for y in (-.95, .95): p.box(W4(0, y, 2.50 + y * .12), (5.8, .07, .09), R3, .01)
p.use('casepaint', .6); p.box(W4(2.55, -.6, 1.05), (.10, .85, 1.3), R3, .015); p.use('iron', .4)
for k in range(3): p.lathe([(0, 0), (.06, 0), (.065, -.006), (.065, -.02), (0, -.02)], 18, W4(2.49, -.86 + k * .26, 1.45), -s, edges={1: 1}); p.box(W4(2.485, -.86 + k * .26, 1.0), (.02, .035, .17), R3, .005)
p.use('nightbulb')
for k in range(3): p.lathe([(0, .0), (.018, 0), (.016, .02), (0, .026)], 10, W4(2.49, -.86 + k * .26, 1.24), -s)
p.use('iron', .4)
for (g, a) in ((GC, GA), (GC3, D(108))): qq, ss, _ = frame(a); c = g + ss * -.42 - qq * .42 + Z * 1.55; p.lathe([(.04, -.32), (.10, -.27), (.10, .27), (.04, .32)], 20, c, edges={1: 1, 2: 1})
p.build()

# --- Прожекторы у перил
for i, a in enumerate((D(128), D(52), D(162), D(18))):
    q, s, R3 = frame(a); b = polar(4.12, a, 24.0); p = Part(f'searchlights_{i + 1}'); p.use('blackpaint', .5)
    p.lathe([(0, 0), (.17, 0), (.17, .025), (.08, .06), (.055, .12), (.050, .92), (.075, .95), (.075, 1.02), (0, 1.02)], 20, b, edges={1: 1, 6: 1, 7: 1})
    for k in range(6): p.bolt(b + polar(.135, TAU * k / 6, .025), Z, .012, .012)
    p.build(); h = Part(f'searchlights_{i + 1}_head', b + Z * 1.32); c = b + Z * 1.32; h.use('blackpaint', .5)
    for sg in (-1, 1): h.box(c + s * sg * .235 - Z * .12, (.028, .06, .32), R3, .008); h.lathe([(0, -.02), (.04, -.02), (.04, .02), (0, .02)], 14, c + s * sg * .245, s, edges={1: 1, 2: 1})
    h.box(c - Z * .27, (.50, .07, .035), R3, .008); h.use('casepaint', .5)
    h.lathe([(0, -.26), (.07, -.255), (.13, -.21), (.17, -.12), (.200, .0), (.205, .15), (.215, .155), (.215, .19), (.19, .19), (.185, .14), (.165, .0), (.10, -.12), (0, -.16)], 32, c, q, edges={5: 1, 6: 1, 7: 1, 8: 1}); h.use('blackpaint', .4)
    for k in range(5): h.lathe([(.10 + k * .018, 0), (.125 + k * .018, .003), (.125 + k * .018, .010), (.10 + k * .018, .013)], 28, c - q * (.235 - k * .032), q, edges={0: 1, 2: 1})
    h.use('searchglass'); h.lathe([(0, .158), (.185, .158)], 28, c, q); h.build()

# --- Радар: экран слева от пушки, мачта сзади
p = Part('radar_1'); c = Vector((-1.22, 4.02, 24.0)); fw = Vector((.30, -.95, 0)).normalized(); sd = Vector((-fw.y, fw.x, 0)); up = (Z * .86 - fw * .50).normalized(); nn = sd.cross(up).normalized() if sd.cross(up).dot(fw) > 0 else up.cross(sd).normalized(); R3 = Matrix((sd, nn, up)).transposed()
p.use('blackpaint', .5); p.lathe([(0, 0), (.15, 0), (.15, .02), (.06, .06), (.05, .75), (.09, .80), (0, .80)], 18, c, edges={1: 1}); m = c + Z * .98
p.use('casepaint', .5); p.box(m - nn * .14, (.44, .30, .42), R3, .03); p.use('blackpaint', .4); p.lathe([(.142, .0), (.168, .0), (.172, .008), (.168, .022), (.150, .024), (.142, .008)], 36, m + nn * .008 + up * .02, nn, close=True, edges={0: .6, 2: 1, 3: 1})
p.use('brass', .6)
for k in range(4): p.lathe([(0, 0), (.016, 0), (.018, .004), (.016, .020), (0, .022)], 12, m + nn * .010 - up * .175 + sd * (-.12 + k * .08), nn, edges={1: 1, 3: 1})
p.use('rubber', .3); p.tube([m - nn * .28 - up * .1, m - nn * .36 - Z * .4, c + Vector((-.2, .0, .03)), polar(2.6, D(108), 24.03), polar(2.36, D(108), 24.2)], .014, 7); p.build()
p = Part('radar_screen', m + nn * .012 + up * .02); p.recalc = False; p.use('radarscreen'); cc = m + nn * .014 + up * .02; N = 40; cen = p._v(cc); I = [p._v(cc + (sd * math.cos(TAU * i / N) + up * math.sin(TAU * i / N)) * .150) for i in range(N)]
for i in range(N): p.face((cen, I[i], I[(i + 1) % N])); p.face((cen, I[(i + 1) % N], I[i])) if False else None
p.build()
print('SCREEN', [round(v, 4) for v in cc], [round(v, 4) for v in sd], [round(v, 4) for v in up])
MA = D(248); mb = polar(4.30, MA, 23.9)
def mast(p, z0, z1, r): p.use('rust', .5); p.cyl(mb + Z * (z0 - 23.9), mb + Z * (z1 - 23.9), r, r * .8, 12, .006)
p = Part('radar_1_mast'); mast(p, 23.9, 27.6, .055); p.use('iron', .5); q, s, R3 = frame(MA)
for zz in (24.45, 25.0): p.box(mb + Z * (zz - 23.9) - q * .03, (.20, .16, .05), R3, .008)
for k in range(7): p.box(mb + Z * (.9 + k * .38), (.30, .025, .025), R3, .005)
p.tube([mb + Z * 3.0, polar(2.5, D(248), 25.9)], .014, 6); p.build()
def antenna(name, z, w, h):
    o_ = mb + Z * (z - 23.9); p = Part(name, o_); p.use('iron', .6); p.lathe([(0, 0), (.09, 0), (.10, .02), (.10, .13), (.07, .16), (0, .16)], 18, o_, edges={1: 1, 3: 1})
    for j in range(5): zz = .22 + h * j / 4; bend = .10 * (1 - ((j - 2) / 2) ** 2); p.tube([o_ + Vector((x, .10 - .20 * (x / w * 2) ** 2 * .5 - bend, zz)) for x in [(-.5 + i / 10) * w for i in range(11)]], .011, 6)
    for i in range(9): x = (-.5 + i / 8) * w; p.tube([o_ + Vector((x, .10 - .10 * (x / w * 2) ** 2 - .10 * (1 - ((j - 2) / 2) ** 2), .22 + h * j / 4)) for j in range(5)], .008, 5)
    p.tube([o_ + Z * .16, o_ + Vector((0, .0, .22 + h * .5))], .022, 8); p.tube([o_ + Vector((0, .0, .22)), o_ + Vector((0, .42, .22 + h * .4))], .012, 6); p.box(o_ + Vector((0, .44, .22 + h * .42)), (.10, .06, .07), None, .008); p.build()
antenna('radar_1_ant', 27.6, 1.1, .30)
p = Part('radar_2'); mast(p, 27.5, 29.3, .045); p.use('iron', .5)
for a in (0, 2.1, 4.2): p.tube([mb + Z * 5.2, mb + Z * 3.2 + polar(.5, a), mb + Z * 1.2 + polar(.08, a)], .008, 5)
p.build(); antenna('radar_2_ant', 29.3, 1.75, .48)
p = Part('radar_3', mb + Z * 3.9); c = mb + Z * 3.9 + polar(.35, MA); p.use('casepaint', .6); p.lathe([(0, .0), (.16, .02), (.30, .08), (.42, .18), (.43, .18), (.31, .06), (.17, -.005), (0, -.03)], 32, c, (polar(1, MA) + Z * .15).normalized(), edges={3: 1}); p.use('iron', .5); p.tube([mb + Z * 3.9, c], .025, 8)
for a in (0.3, 2.4, 4.5): e = c + polar(.42, MA) + Z * .06; b2 = c + (Z * math.cos(a) + polar(1, MA + math.pi / 2) * math.sin(a)) * .33 + polar(.10, MA); p.tube([b2, e], .008, 5)
p.lathe([(0, -.03), (.03, -.03), (.03, .03), (0, .03)], 12, c + polar(.42, MA) + Z * .06, polar(1, MA), edges={1: 1, 2: 1}); p.build()
p = Part('radar_4'); p.use('casepaint', .5); b2 = m + sd * -.34 - Z * .1; p.box(b2 - nn * .10, (.22, .22, .34), R3, .02); p.use('dialface', .8)
for k in range(2): p.lathe([(0, .002), (.055, .002), (.062, .010), (.068, .010), (.068, -.004)], 22, b2 + nn * .012 + up * (.08 - .15 * k), nn, edges={2: 1, 3: 1})
p.use('nightbulb')
for k in range(3): p.lathe([(0, 0), (.010, .0), (.008, .010), (0, .012)], 10, m + nn * .012 + up * .182 + sd * (-.06 + k * .06), nn)
p.use('bronze', .6); w4 = polar(4.75, D(262), 24.0); torus(p, w4 + Z * .9, .34, .05, 32, 10, polar(1, D(262) + math.pi / 2)); p.use('rubber', .4)
for k in range(5): torus(p, w4 + Z * .9 + polar(-.10 + .05 * k, D(262) + math.pi / 2), .27, .024, 28, 7, polar(1, D(262) + math.pi / 2))
p.use('iron', .5)
for sg in (-1, 1): p.box(w4 + Z * .55 + polar(.17 * sg, D(262) + math.pi / 2), (.05, .10, .9), frame(D(262))[2], .008)
p.tube([w4 + Z * .62, w4 + polar(.3, D(262)) + Z * -.5, w4 + polar(.35, D(262)) + Z * -24.5], .020, 7); p.build()

# --- Причал
X0, X1, Y0, Y1, DZ = -16.9, -9.5, -2.3, 2.3, 1.5
p = Part('dock_1'); p.use('planks', .55)
for k in range(13):
    x = X0 + .13 + k * .215; L = Y1 - Y0 - .22; p.box((x, rnd.uniform(-.02, .02), DZ + .022), (.205, L + rnd.uniform(-.05, .05), .038), (0, 0, rnd.uniform(-.006, .006)), .006, tone=rnd.uniform(.3, .8))
    p.use('iron', .4); [p.bolt((x, y, DZ + .040), Z, .011, .006) for y in (-1.9, 0, 1.9)]; p.use('planks', .55)
p.build()
p = Part('dock_2')
for (x, y, a) in ((X0 + .22, Y0 + .2, D(45)), (X0 + .22, Y1 - .2, D(-45)), (-13.4, Y1 - .2, D(-90))): lamp_post(p, (x, y, DZ), 2.35, .30, a)
p.use('rust', .5)
for (a, b) in (((X0 + .25, Y1 - .12), (X1 + .3, Y1 - .12)), ((X0 + 3.6, Y0 + .12), (X1 + .3, Y0 + .12))):
    n = 6
    for k in range(n + 1): x = a[0] + (b[0] - a[0]) * k / n; p.cyl((x, a[1], DZ), (x, a[1], DZ + 1.02), .022, seg=10)
    for zz in (.55, 1.02): p.tube([(a[0] + (b[0] - a[0]) * t / 12, a[1], DZ + zz + .008 * math.sin(t * 2)) for t in range(13)], .024, 9)
p.build()
p = Part('dock_3'); p.use('leg', .5)
for x in (X0 - .05, X0 + 2.45, X0 + 4.9):
    for y in (Y0 - .42, Y1 + .42): p.lathe([(.26, -4), (.26, .0), (.26, 1.1), (.29, 1.12), (.29, 1.26), (.26, 1.28), (.26, 1.72), (.22, 1.80), (0, 1.82)], 22, (x, y, 0), edges={2: .6, 3: 1, 4: 1, 6: 1}); p.box((x, y - math.copysign(.30, y), 1.18), (.16, .55, .14), None, .012)
p.use('rust', .5)
for y in (Y0 - .42, Y1 + .42):
    for k in range(2): x = X0 - .05 + k * 2.5; p.tube([(x, y, 1.0), (x + 2.45, y, -.6)], .045, 9); p.tube([(x, y, -.6), (x + 2.45, y, 1.0)], .045, 9)
p.build()
p = Part('dock_4'); EX0, EX1, EY0, EY1 = -16.9, -13.1, 2.45, 5.6; p.use('rust', .5)
for y in (EY0 + .06, (EY0 + EY1) / 2, EY1 - .06): p.box(((EX0 + EX1) / 2, y, DZ - .15), (EX1 - EX0, .14, .24), None, .012)
for x in (EX0 + .06, EX1 - .06): p.box((x, (EY0 + EY1) / 2, DZ - .15), (.14, EY1 - EY0, .24), None, .012)
p.use('planks', .6)
for k in range(18): x = EX0 + .11 + k * .211; p.box((x, (EY0 + EY1) / 2, DZ + .02), (.202, EY1 - EY0 - .02 + rnd.uniform(-.03, .03), .042), None, .006, tone=rnd.uniform(.3, .8))
p.use('leg', .5)
for x in (EX0 + .1, EX1 - .1): p.lathe([(.24, -4), (.24, 1.1), (.27, 1.12), (.27, 1.26), (.24, 1.28), (.24, 1.36)], 20, (x, EY1 - .1, 0), edges={1: .6, 2: 1, 3: 1})
p.use('blackpaint', .5)
for (x, y) in ((EX0 + .35, EY1 - .3), (EX1 - .35, EY1 - .3)): p.lathe([(0, 0), (.16, 0), (.16, .03), (.09, .06), (.085, .24), (.13, .28), (.13, .34), (.09, .38), (0, .39)], 20, (x, y, DZ + .04), edges={1: 1, 5: 1, 6: 1})
p.use('rope', .5); p.tube([Vector((EX0 + .35, EY1 - .3, DZ + .16)) + Vector((.115 * math.cos(t * .5), .115 * math.sin(t * .5), .003 * t)) for t in range(48)], .018, 7)
for k in range(5): torus(p, (EX1 - .7, EY0 + .7, DZ + .07 + k * .042), .34 - .01 * (k % 2), .024, 30, 7)
lamp_post(p, (EX0 + .25, EY1 - .9, DZ + .04), 2.5, .36, 0); lamp_post(p, (EX1 - .2, EY1 - .9, DZ + .04), 2.5, .36, math.pi); p.build()
bake(rays=18, dist=.6); export('assets/models/upg_light.glb')
