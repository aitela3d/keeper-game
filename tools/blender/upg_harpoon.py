"""Детали улучшений гарпуна в системе люльки: Y вперёд, Z вверх. Имя: ветка_уровень, игра включает их по мере покупки."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
reset(); D = math.radians; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); dc = Vector((0, -.70, -.05)); RD, WD = .225, .36
def ring(p, y, r0, r1, w, ax=Y, c=(0, 0, 0), seg=28, bev=.006):
    p.lathe([(r0, -w / 2), (r1 - bev, -w / 2), (r1, -w / 2 + bev), (r1, w / 2 - bev), (r1 - bev, w / 2), (r0, w / 2)], seg, Vector(c) + (ax * y if ax == Y else Vector()), ax, close=True, edges={1: 1, 3: 1})
def bolts(p, y, r, n, ax=Y, s=.009):
    for k in range(n): a = TAU * k / n; q = Vector((math.cos(a), 0, math.sin(a))); p.bolt(q * r + Y * y, q, s, s)

# --- Ствол (едет вместе с откатом)
b = Part('barrel_1'); b.use('brass', .7); ring(b, 1.365, .040, .076, .075); b.lathe([(.056, 1.40), (.074, 1.405), (.080, 1.425), (.074, 1.44), (.040, 1.44)], 28, axis=Y, edges={1: 1, 3: 1}); b.use('steel', .7); ring(b, 1.10, .045, .060, .16); ring(b, .60, .060, .072, .05); b.build()
b = Part('barrel_2'); b.use('blackpaint', .6); b.lathe([(.040, 1.43), (.060, 1.43), (.062, 1.45), (.055, 1.47), (.052, 1.72), (.060, 1.73), (.062, 1.79), (.054, 1.80), (.034, 1.80), (.032, 1.6)], 28, axis=Y, edges={1: 1, 5: 1, 6: 1, 7: 1}); b.use('brass', .5); ring(b, 1.46, .05, .068, .03); ring(b, 1.76, .05, .067, .022); bolts(b, 1.46, .067, 8, s=.007); b.build()
b = Part('barrel_3'); b.use('blackpaint', .5)
for sx in (-1, 1):
    x = sx * .128; b.cyl((x, -.02, .030), (x, .56, .030), .030, seg=18); b.use('steel', .7); b.cyl((x, .56, .030), (x, .80, .030), .015, seg=14); b.use('brass', .5)
    for yy in (-.03, .55): b.lathe([(.0, -.018), (.030, -.018), (.036, -.010), (.036, .010), (.030, .018), (0, .018)], 18, (x, yy, .030), Y, edges={1: 1, 3: 1})
    b.use('blackpaint', .5); b.box((sx * .098, .80, .022), (.10, .034, .05), None, .007); b.box((sx * .10, .02, .02), (.06, .03, .045), None, .006)
b.build()
b = Part('barrel_4'); b.use('iron', .6)
for y in (.42, .50, .58, .66, .74): ring(b, y, .06, .092, .048, bev=.010); bolts(b, y, .091, 10, s=.007)
b.use('blackpaint', .5); b.lathe([(.07, .39), (.081, .40), (.081, .76), (.07, .77)], 28, axis=Y, edges={0: 1, 2: 1})
for sx in (-1, 1): b.box((sx * .078, .58, .050), (.026, .40, .026), None, .006)
b.build()
b = Part('barrel_5'); b.use('blackpaint', .5)           # дульный тормоз с окнами и щит справа
for k in range(5): ring(b, 1.835 + k * .042, .036, .086 - .003 * k, .022)
for k in range(4): a = TAU * k / 4 + D(45); b.box(Vector((.068 * math.cos(a), 1.92, .068 * math.sin(a))), (.022, .21, .022), Matrix.Rotation(-a, 3, 'Y'), .005)
b.use('brass', .6); ring(b, 1.815, .04, .078, .02); ring(b, 2.03, .036, .080, .018); b.build()
s = Part('barrel_5_shield'); s.use('blackpaint', .5)
def sh(u, v, off): a = D(12 + 52 * u); r = .62; return (r * math.sin(a) + .02, .16 + r * math.cos(a) * .55 + off, -.34 + .70 * v)
for off, fl in ((0, False), (.012, True)): s.grid(lambda u, v, off=off: sh(u, v, off), 12, 8, flip=fl)
s.use('iron', .5); s.tube([sh(u / 12, 1, .006) for u in range(13)], .010, 8); s.tube([sh(u / 12, 0, .006) for u in range(13)], .010, 8); s.tube([sh(1, v / 8, .006) for v in range(9)], .010, 8); s.tube([sh(0, v / 8, .006) for v in range(9)], .010, 8)
for u in (.08, .36, .64, .92):
    for v in (.08, .5, .92): s.rivet(sh(u, v, .0), (0, -1, 0), .012); s.rivet(sh(u, v, .012), (0, 1, 0), .012)
s.tube([(.13, .16, -.02), (.26, .36, 0), sh(.45, .5, 0)], .014, 8); s.build()

# --- Лебёдка
w = Part('winch_1'); w.use('brass', .6); gear(w, (-.200, -.225, -.09), X, .062, .028, 16, .016)
for (x, y, z) in ((-.235, -.12, .150), (-.262, -.335, .095), (.10, -.44, -.075), (.222, -.70, .035)): w.cyl((x, y, z - .03), (x, y, z), .006, seg=8); w.lathe([(0, -.004), (.018, 0), (.020, .02), (.012, .034), (0, .036)], 14, (x, y, z), edges={0: .6, 2: .8})
w.build()
w = Part('winch_2'); w.use('casepaint', .5); c = Vector((-.10, -.47, -.17)); w.lathe([(0, -.14), (.066, -.14), (.076, -.13), (.076, .11), (.066, .125), (.03, .13), (0, .13)], 22, c, Y, edges={1: 1, 3: 1})
for k in range(8): a = TAU * k / 8; w.box(c + Vector((.078 * math.cos(a), -.01, .078 * math.sin(a))), (.012, .19, .018), Matrix.Rotation(-a, 3, 'Y'), .003)
w.use('brass', .5); w.lathe([(.077, -.012), (.082, -.012), (.082, .012), (.077, .012)], 22, c + Y * .10, Y, close=True, edges={0: 1, 2: 1}); w.use('rubber', .3); w.tube([c + Vector((-.03, .12, .03)), c + Vector((-.05, .22, .07)), c + Vector((-.02, .36, .06)), c + Vector((.02, .52, .05))], .012, 8); w.build()
w = Part('winch_3', dc); w.use('bronze', .7); gear(w, dc + X * (WD / 2 + .085), X, .178, .040, 34, .04); w.use('bronze', .5)
for k in range(5): a = TAU * k / 5; w.box(dc + X * (WD / 2 + .085) + Vector((0, .085 * math.cos(a), .085 * math.sin(a))), (.034, .11, .022), Matrix.Rotation(a, 3, 'X'), .005)
w.build()
w = Part('winch_3_fixed'); w.use('bronze', .6); gear(w, (WD / 2 + .085, -.47, .035), X, .074, .036, 14, .02); w.use('iron', .5); w.cyl((.10, -.47, .035), (WD / 2 + .115, -.47, .035), .014, seg=12); w.build()
w = Part('winch_4'); w.use('copperpipe', .6)
for sx in (-1, 1): w.tube([Vector((sx * .10, -.545 + t * .0032, -.17)) + Vector((.094 * math.cos(t * .45), 0, .094 * math.sin(t * .45))) for t in range(71)], .0085, 8)
w.tube([(.10, -.32, -.076), (.16, -.24, -.03), (.165, -.10, .0), (.15, .10, -.02)], .009, 8); w.tube([(-.10, -.32, -.076), (-.03, -.27, -.13), (.03, -.27, -.13), (.10, -.32, -.076)], .009, 8)
w.use('brass', .5); w.lathe([(0, 0), (.045, 0), (.050, .006), (.050, .085), (.042, .095), (.016, .10), (.016, .115), (0, .118)], 20, (.165, .12, -.02), Z, edges={1: 1, 3: 1}); w.build()
w = Part('winch_5', dc); w.use('blackpaint', .5); hx = WD / 2 + .145; c = dc + X * hx; w.tube([c + Vector((0, .27 * math.cos(a), .27 * math.sin(a))) for a in [TAU * i / 56 for i in range(56)]], .024, 12, closed=True)
for k in range(6): a = TAU * k / 6; q = Vector((0, math.cos(a), math.sin(a))); w.tube([c + q * .04, c + q * .15 + X * .014, c + q * .262], [.020, .014, .018], 9)
w.use('brass', .6); w.lathe([(0, -.05), (.045, -.05), (.052, -.04), (.052, .035), (.045, .045), (0, .045)], 22, c, X, edges={1: 1, 3: 1}); w.build()
w = Part('winch_5_fixed'); w.use('blackpaint', .5)
for sx in (-1, 1): w.box((sx * .222, -.72, -.05), (.030, .20, .34), None, .012); w.box((sx * .222, -.60, .115), (.030, .30, .05), (D(-12), 0, 0), .010)
w.box((0, -.90, .10), (.47, .035, .05), None, .010); w.use('iron', .5)
for sx in (-1, 1):
    for zz in (-.16, -.05, .06): w.bolt((sx * .238, -.80, zz), X * sx, .012, .012)
w.build()

# --- Трос на барабане (виден только текущий) и ролики
def coil(name, mat, R0, rr, wob, layers=1, strands=0):
    p = Part(name, dc); p.use(mat, .5); turns = int((WD - .05) / (rr * 2.02)); S = 24
    for L in range(layers):
        pts = []
        for i in range(turns * S + 1):
            a = TAU * i / S; f = i / (turns * S); f = f if L % 2 == 0 else 1 - f
            pts.append(dc + X * (-(WD - .05) / 2 + (WD - .05) * f) + Vector((0, math.cos(a), math.sin(a))) * (R0 + L * rr * 1.8 + wob * math.sin(a * 2.7 + L) + wob * .7 * math.sin(a * .37)))
        p.tube(pts, rr, 7, twist=.6)
    p.build()
coil('rope_1', 'rope', .162, .0115, .003); coil('rope_2', 'rope', .166, .0150, .002); coil('rope_3', 'steel', .162, .0100, .001, 2); coil('rope_4', 'ropewire', .172, .0165, .002); coil('rope_5', 'ropewire', .182, .0235, .003)
r = Part('rope_2_roller'); r.use('brass', .5); r.lathe([(0, -.045), (.030, -.045), (.030, -.036), (.018, -.028), (.018, .028), (.030, .036), (.030, .045), (0, .045)], 18, (0, .46, .245), X, edges={1: 1, 2: 1, 5: 1, 6: 1}); r.use('iron', .5)
for sx in (-1, 1): r.box((sx * .055, .46, .225), (.012, .045, .085), None, .004)
r.build()
r = Part('rope_4_roller'); r.use('bronze', .6)
for sx in (-1, 1): r.lathe([(0, -.05), (.034, -.05), (.034, -.040), (.020, -.03), (.020, .03), (.034, .040), (.034, .05), (0, .05)], 18, (sx * .055, .54, .215), Z, edges={1: 1, 2: 1, 5: 1, 6: 1})
r.use('iron', .5); r.box((0, .54, .158), (.21, .09, .014), None, .004); r.build()
r = Part('rope_5_roller'); r.use('iron', .5)
for sx in (-1, 1): r.box((sx * .046, 1.30, -.125), (.014, .11, .17), None, .010)
r.use('bronze', .6); r.lathe([(0, -.034), (.070, -.034), (.074, -.026), (.050, -.010), (.050, .010), (.074, .026), (.070, .034), (0, .034)], 26, (0, 1.30, -.155), X, edges={1: 1, 5: 1}); r.use('iron', .4); r.cyl((-.066, 1.30, -.155), (.066, 1.30, -.155), .014, seg=12); r.build()

# --- Наконечники: виден только текущий, сидят на том же древке, что и простой
o = (0, 1.30, 0)
def blade(p, prof, th, n=2):
    """Плоские перья крестом: prof (вынос, y) от острия назад."""
    for k in range(n):
        a = math.pi * k / n; s_ = Vector((math.cos(a), 0, math.sin(a))); nn = Vector((-math.sin(a), 0, math.cos(a)))
        A = [s_ * x + Y * y for x, y in prof] + [-s_ * x + Y * y for x, y in prof[::-1] if x > 1e-6]; m = len(A); cen = Y * (sum(v.y for v in A) / m)
        sharp = lambda v: th if abs(v.dot(s_)) < .03 else th * .18
        up = [p._v(v + nn * sharp(v)) for v in A]; dn = [p._v(v - nn * sharp(v)) for v in A]; c1, c2 = p._v(cen + nn * th * 1.2), p._v(cen - nn * th * 1.2)
        for i in range(m): j = (i + 1) % m; p.face((up[i], up[j], c1), 0); p.face((dn[j], dn[i], c2), 0); p.face((up[i], dn[i], dn[j], up[j]), 1)
def collar(p, y, r, w, mat='brass'): p.use(mat, .6); ring(p, y, .012, r, w, seg=16, bev=.003)
t = Part('tip_1', o); t.use('steel', .95); blade(t, [(0, 2.01), (.030, 1.90), (.062, 1.77), (.020, 1.81), (.016, 1.70)], .010); collar(t, 1.705, .027, .035); collar(t, 1.66, .022, .012); t.build()
t = Part('tip_2', o); t.use('steel', .8); blade(t, [(0, 2.03), (.034, 1.90), (.068, 1.79), (.020, 1.83), (.018, 1.74), (.074, 1.60), (.020, 1.66), (.016, 1.58)], .011); collar(t, 1.56, .028, .04); t.build()
t = Part('tip_3', o); t.use('iron', .2); t.lathe([(0, 2.06), (.010, 2.03), (.026, 1.95), (.030, 1.86), (.024, 1.76), (.020, 1.55)][::-1], 18, axis=Y); t.use('steel', .7); blade(t, [(.020, 1.97), (.058, 1.86), (.084, 1.75), (.030, 1.80), (.026, 1.70)], .012, 2); collar(t, 1.60, .034, .05); collar(t, 1.53, .026, .02); t.build()
t = Part('tip_4', o); t.use('iron', .3); t.lathe([(.018, 1.50), (.030, 1.52), (.034, 1.62), (.030, 1.80), (.032, 1.88), (.022, 1.97), (0, 2.09)], 20, axis=Y, edges={0: 1})
for k in range(4):
    a = TAU * k / 4 + D(45); q = Vector((math.cos(a), 0, math.sin(a))); t.use('steel', .7); P = [q * .028 + Y * 1.86, q * .070 + Y * 1.80, q * .115 + Y * 1.71, q * .142 + Y * 1.62]; t.tube(P, [.012, .012, .010, .003], 8); t.use('brass', .5); t.cyl(q * .034 + Y * 1.86 - Vector((-q.z, 0, q.x)) * .02, q * .034 + Y * 1.86 + Vector((-q.z, 0, q.x)) * .02, .009, seg=10)
collar(t, 1.66, .040, .03); collar(t, 1.55, .036, .025); t.build()
t = Part('tip_5', o); t.use('blackpaint', .4); t.lathe([(.020, 1.42), (.046, 1.45), (.054, 1.49), (.054, 1.74), (.048, 1.79), (.040, 1.80), (.036, 1.90), (.020, 2.04), (0, 2.15)], 24, axis=Y, edges={1: 1, 3: 1, 4: 1})
t.use('steel', .8); blade(t, [(.012, 2.10), (.040, 1.98), (.064, 1.88), (.030, 1.91)], .010, 2)
for k in range(4):
    a = TAU * k / 4 + D(45); q = Vector((math.cos(a), 0, math.sin(a))); P = [q * .050 + Y * 1.72, q * .115 + Y * 1.64, q * .170 + Y * 1.51, q * .190 + Y * 1.38]; t.use('steel', .6); t.tube(P, [.016, .016, .013, .004], 9)
    t.use('bronze', .6); t.lathe([(0, -.022), (.014, -.022), (.014, .022), (0, .022)], 12, q * .054 + Y * 1.72, Vector((-q.z, 0, q.x)), edges={1: 1})
collar(t, 1.56, .060, .03, 'bronze'); collar(t, 1.66, .060, .03, 'bronze'); collar(t, 1.44, .040, .03); t.build()

# --- Прицелы: виден только текущий
def tel(name, r, L, zc, rings, obj):
    p = Part(name); y0 = -.46; p.use('brass', .6); p.lathe([(r * .70, 0), (r * 1.10, .0), (r * 1.18, .012), (r * 1.18, .045), (r, .055), (r, L * .62), (r * obj, L * .74), (r * obj, L - .03), (r * obj * 1.08, L - .025), (r * obj * 1.08, L), (r * obj * .90, L), (r * obj * .86, L - .03)], 26, (0, y0, zc), Y, edges={1: 1, 2: 1, 3: .8, 7: 1, 8: 1, 9: 1})
    p.use('foggyglass'); p.lathe([(0, L - .022), (r * obj * .88, L - .022)], 24, (0, y0, zc), Y); p.lathe([(r * .75, .006), (0, .006)], 20, (0, y0, zc), Y); p.use('blackpaint', .5)
    for yy in rings: ring(p, yy, r * .96, r * 1.35, .030, c=(0, 0, zc)); p.box((0, yy, (zc + .20) / 2 + .0), (.028, .026, zc - .20), None, .005)
    return p
p = Part('sight_1'); p.use('brass', .8); p.lathe([(.036, -.007), (.047, -.007), (.047, .007), (.036, .007)], 28, (0, -.46, .165), Y, close=True, edges={0: .5, 1: 1, 2: .5}); p.use('enamel', .9); p.lathe([(0, -.010), (.008, -.007), (.011, 0), (.008, .007), (0, .010)], 14, (0, 1.27, .118), Z); p.use('brass', .6)
for sx in (-1, 1): p.box((sx * .030, 1.27, .100), (.006, .034, .056), None, .002)
p.build()
p = tel('sight_2', .026, .42, .262, (-.36, -.16), 1.18); p.build()
p = tel('sight_3', .034, .54, .278, (-.36, -.10), 1.45); p.use('brass', .7); p.lathe([(0, 0), (.014, 0), (.016, .004), (.016, .020), (0, .022)], 14, (0, -.24, .312), Z, edges={1: 1, 2: 1}); p.lathe([(0, 0), (.014, 0), (.016, .004), (.016, .020), (0, .022)], 14, (.034, -.24, .278), X, edges={1: 1, 2: 1}); p.build()
p = tel('sight_4', .032, .40, .285, (-.36, -.14), 1.25); p.use('blackpaint', .6); p.lathe([(0, -.34), (.036, -.34), (.042, -.33), (.042, -.27), (.030, -.26), (.030, .26), (.042, .27), (.042, .33), (.036, .34), (0, .34)], 22, (.0, .02, .330), X, edges={1: 1, 3: 1, 6: 1, 8: 1}); p.use('foggyglass')
for sx in (-1, 1): p.lathe([(0, 0), (.026, 0)], 18, (sx * .30, .060, .330), Y)
p.use('brass', .5)
for sx in (-1, 1): p.lathe([(.024, 0), (.032, 0), (.032, .024), (.024, .024)], 18, (sx * .30, .042, .330), Y, close=True, edges={1: 1, 2: 1})
p.box((0, .02, .262), (.06, .05, .11), None, .008); p.build()
p = tel('sight_5', .038, .60, .292, (-.36, -.06), 1.55); p.use('casepaint', .6); p.box((.150, -.36, .262), (.150, .16, .130), None, .012); p.use('blackpaint', .4)
for (x, z, r) in ((.118, .276, .030), (.186, .284, .022), (.186, .236, .016)): p.lathe([(r * .8, .006), (r, .006), (r * 1.1, 0), (r * 1.1, -.006), (0, -.006)], 20, (x, -.443, z), (0, -1, 0), edges={0: .6, 1: 1})
p.use('dialface', .8)
for (x, z, r) in ((.118, .276, .030), (.186, .284, .022), (.186, .236, .016)): p.lathe([(r * .82, .0), (0, .0)], 18, (x, -.4425, z), (0, 1, 0))
p.use('lampbulb'); p.lathe([(0, 0), (.007, .0), (.006, .008), (0, .010)], 10, (.098, -.441, .222), (0, -1, 0)); p.use('copperpipe', .5); p.tube([(.20, -.29, .24), (.20, -.20, .20), (.16, -.12, .12), (.13, .0, .06)], .007, 7); p.build()
bake(rays=22, dist=.25); export('assets/models/upg_harpoon.glb')
