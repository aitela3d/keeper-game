"""Мастерская: стеллажи для находок и улучшения верстака. Координаты комнаты, Z вверх. bench_N показывает игра по мере покупки."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
reset(); D = math.radians; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); rnd = random.Random(8)
ROWS = [.36, .78, 1.20, 1.62, 2.04]
s = Part('shelves')
# левая стена: 16 мест в ряд, y от 2.43 до -2.37 (в игре z = -y)
for zz in ROWS:
    for k in range(2):
        y0, y1 = (-2.40, .02) if k == 0 else (.03, 2.44); s.use('planks', .5); s.box((-2.60, (y0 + y1) / 2, zz - .018), (.34, y1 - y0, .032), None, .006, tone=rnd.uniform(.25, .6)); s.box((-2.436, (y0 + y1) / 2, zz + .008), (.014, y1 - y0, .030), None, .004, tone=rnd.uniform(.3, .6))
for y in (-2.40, -1.20, .025, 1.24, 2.44):
    for x in (-2.75, -2.445): s.use('iron', .4); s.box((x, y, 1.12), (.030, .030, 2.24), None, .004)
    for zz in ROWS: s.box((-2.60, y, zz - .045), (.33, .022, .022), None, .003); s.bolt((-2.429, y, zz - .045), X, .009, .007)
# стена у входа: 5 мест в ряд
for zz in ROWS: s.use('planks', .5); s.box((-1.42, -2.50, zz - .018), (1.56, .32, .032), None, .006, tone=rnd.uniform(.25, .6)); s.box((-1.42, -2.345, zz + .008), (1.56, .014, .030), None, .004)
for x in (-2.19, -.65):
    for y in (-2.65, -2.355): s.use('iron', .4); s.box((x, y, 1.12), (.030, .030, 2.24), None, .004)
    for zz in ROWS: s.box((x, -2.50, zz - .045), (.022, .31, .022), None, .003)
s.build()
# Два рожка над полками, чтобы находки было видно
b = Part('rack_lamps')
for y in (-1.20, 1.24):
    q = Vector((-2.44, y, 2.20)); b.use('brass', .6); b.lathe([(0, 0), (.035, 0), (.038, .008), (.012, .02), (0, .02)], 16, q, X, edges={1: 1}); b.tube([q, q + X * .16 + Z * .10, q + X * .34 + Z * .10, q + X * .42 + Z * .02], .010, 8)
    c = q + X * .42 - Z * .13; b.use('enamel', .6); b.lathe([(.02, .15), (.045, .14), (.055, .10), (.15, .02), (.155, .0), (.148, .0), (.05, .09), (.02, .13)], 26, c, edges={3: 1, 4: 1}); b.use('lampbulb'); b.lathe([(0, -.012), (.022, .0), (.032, .025), (.022, .06), (0, .08)], 14, c)
b.build()
T = .905
# 1. Новые тиски: синяя сталь, медные губки
v = Part('bench_1'); c = Vector((.78, .74, T)); v.use('casepaint', .7); v.lathe([(0, 0), (.095, 0), (.100, .008), (.100, .030), (.075, .045), (.060, .075), (0, .075)], 28, c, edges={1: 1, 3: 1})
v.box(c + Z * .115, (.11, .22, .085), None, .014); v.box(c + Vector((0, .075, .185)), (.150, .075, .075), None, .010); v.box(c + Vector((0, -.080, .185)), (.150, .070, .075), None, .010); v.use('copperpipe', .7)
for y in (.034, -.040): v.box(c + Vector((0, y, .200)), (.152, .010, .042), None, .002)
v.use('steel', .8); v.cyl(c + Vector((0, -.26, .125)), c + Vector((0, .02, .125)), .020, seg=18); v.lathe([(0, -.02), (.030, -.02), (.033, -.012), (.033, .018), (0, .022)], 18, c + Vector((0, -.27, .125)), Y, edges={1: 1, 3: 1}); v.cyl(c + Vector((-.12, -.275, .125)), c + Vector((.12, -.275, .125)), .0085, seg=10)
for sx in (-1, 1): v.lathe([(0, -.012), (.013, -.008), (.013, .008), (0, .012)], 12, c + Vector((sx * .12, -.275, .125)), X)
for k in range(4): a = D(45 + 90 * k); v.bolt(c + polar(.082, a, .030), Z, .010, .010)
v.build()
# 2. Точильный круг с мотором
g = Part('bench_2'); c = Vector((.62, 1.34, T)); g.use('blackpaint', .6); g.box(c + Z * .016, (.34, .18, .032), None, .008); g.box(c + Z * .075, (.10, .12, .10), None, .012); m = c + Z * .165; g.lathe([(0, -.085), (.052, -.085), (.066, -.070), (.066, .070), (.052, .085), (0, .085)], 28, m, X, edges={1: 1, 2: .6, 3: .6, 4: 1}); g.use('steel', .7); g.cyl(m - X * .20, m + X * .20, .011, seg=12)
for sx, mat, r in ((-1, 'roomstone', .088), (1, 'mortar', .082)):
    w = m + X * sx * .148; g.use(mat, .6); g.lathe([(.012, -.015), (r - .003, -.015), (r, -.012), (r, .012), (r - .003, .015), (.012, .015)], 40, w, X, close=True, edges={1: .6, 4: .6}); g.use('blackpaint', .5)
    pts = [(math.cos(D(a)) * (r + .016), math.sin(D(a)) * (r + .016)) for a in range(20, 221, 20)]
    for i in range(len(pts) - 1):
        (y0, z0), (y1, z1) = pts[i], pts[i + 1]; q = [w + Vector((sg * .026, y, z)) for sg, y, z in ((-1, y0, z0), (1, y0, z0), (1, y1, z1), (-1, y1, z1))]; g.face([g._v(p) for p in q], .3); g.face([g._v(p) for p in q[::-1]], .3)
    g.use('brass', .6); g.lathe([(0, .0), (.022, .0), (.022, .012), (0, .016)], 14, w + X * sx * .016, X * sx, edges={1: 1, 2: 1}); g.use('iron', .4); g.box(w + Vector((0, -r - .022, -.03)), (.05, .036, .008), None, .002)
g.use('rubber', .3); g.tube([m + Vector((0, .066, -.02)), m + Vector((.02, .13, -.10)), c + Vector((.05, .20, .01)), c + Vector((.1, .24, -.05)), c + Vector((.1, .25, -.5))], .008, 7); g.build()
# 3. Горн: каменный короб, жаровня, медный колпак, мехи
f = Part('bench_3'); c = Vector((1.62, 2.28, 0)); f.use('roomstone', .4)
for zz in range(4):
    for i in range(3): f.box(c + Vector((-.27 + i * .27 + (.04 if zz % 2 else -.04) * (i - 1), -.0, .10 + zz * .185)), (.262, .56, .178), None, .018, tone=rnd.uniform(.3, .7))
f.use('iron', .5); f.box(c + Z * .775, (.84, .62, .05), None, .010); f.use('blackpaint', .3); f.lathe([(0, -.05), (.12, -.05), (.20, .02), (.23, .035), (.23, .05), (.20, .045), (.11, -.02), (0, -.02)], 30, c + Z * .80, edges={3: 1, 4: 1})
f.use('gpudark', .3)
for k in range(46): a = rnd.uniform(0, TAU); r = .17 * math.sqrt(rnd.random()); q = c + polar(r, a, .815 + rnd.uniform(0, .035) - r * .08); f.box(q, (rnd.uniform(.03, .055),) * 3, (rnd.uniform(0, 3), rnd.uniform(0, 3), 0), .006, tone=rnd.random())
f.use('copper', .6); hood = [(.30, 1.42), (.29, 1.46), (.17, 1.74), (.12, 1.86), (.115, 3.055)]; f.lathe(hood, 28, (c.x, c.y, 0), edges={0: 1, 3: 1}); f.lathe([(r - .008, z) for r, z in hood][::-1], 28, (c.x, c.y, 0)); f.use('brass', .5); f.lathe([(.296, 1.405), (.315, 1.405), (.318, 1.43), (.300, 1.44)], 28, (c.x, c.y, 0), close=True, edges={1: 1})
f.use('planks', .4); f.box(c + Vector((-.60, .05, .62)), (.30, .22, .025), (0, D(-10), 0), .006); f.box(c + Vector((-.60, .05, .46)), (.30, .22, .025), (0, D(10), 0), .006); f.use('leather', .4); f.box(c + Vector((-.61, .05, .54)), (.24, .19, .15), None, .03); f.use('steel', .5); f.cyl(c + Vector((-.45, .05, .54)), c + Vector((-.30, .02, .66)), .018, seg=12)
f.use('iron', .5)
for k in range(3): f.cyl(c + Vector((.30 + k * .05, -.33, .80)), c + Vector((.33 + k * .05, -.34, .18)), .008, seg=8)
f.build()
e = Part('bench_3_coals'); e.use('forgecoal')
for k in range(26): a = rnd.uniform(0, TAU); r = .11 * math.sqrt(rnd.random()); e.box(c + polar(r, a, .838 + rnd.uniform(0, .02)), (rnd.uniform(.022, .042),) * 3, (rnd.uniform(0, 3), rnd.uniform(0, 3), 0), .005)
e.build()
# 4. Сверлильный станок у правой стены
m = Part('bench_4'); c = Vector((2.36, 1.12, 0)); m.use('casepaint', .7); m.box(c + Z * .035, (.46, .56, .07), None, .014); m.use('steel', .8); m.cyl(c + Vector((.10, 0, .07)), c + Vector((.10, 0, 1.86)), .042, seg=24); m.use('casepaint', .6)
m.box(c + Vector((-.03, 0, .86)), (.42, .36, .035), None, .008); m.lathe([(.043, -.05), (.066, -.05), (.066, .05), (.043, .05)], 22, c + Vector((.10, 0, .84)), close=True, edges={1: 1, 2: 1}); m.box(c + Vector((-.06, 0, 1.60)), (.44, .19, .24), None, .030); m.box(c + Vector((-.02, 0, 1.79)), (.56, .24, .11), None, .026)
m.use('blackpaint', .5); m.lathe([(0, -.11), (.07, -.11), (.082, -.10), (.082, .10), (.07, .11), (0, .11)], 26, c + Vector((.26, 0, 1.62)), Z, edges={1: 1, 3: 1}); m.use('steel', .8); m.lathe([(0, 0), (.004, .02), (.006, .10), (.018, .115), (.026, .14), (.026, .19), (.020, .20), (.020, .32), (0, .32)], 18, c + Vector((-.17, 0, 1.18)), edges={3: 1, 5: 1})
h = c + Vector((-.17, -.12, 1.56)); m.use('brass', .6); m.lathe([(0, -.02), (.034, -.02), (.036, .0), (.034, .02), (0, .02)], 18, h, Y, edges={1: 1, 3: 1})
for k in range(3): a = TAU * k / 3 + .4; q = Vector((math.cos(a), 0, math.sin(a))); m.use('steel', .7); m.cyl(h, h + q * .19, .007, seg=8); m.use('gpudark', .4); m.lathe([(0, -.016), (.014, -.012), (.016, 0), (.014, .012), (0, .016)], 12, h + q * .195, q)
m.use('dialface', .8); m.lathe([(.045, .002), (0, .002)], 22, c + Vector((-.06, -.098, 1.66)), -Y); m.use('brass', .5); m.lathe([(.044, 0), (.052, 0), (.052, .010), (.044, .010)], 22, c + Vector((-.06, -.095, 1.66)), -Y, close=True, edges={1: 1, 2: 1}); m.build()
# Бухта каната теперь лежит в дальнем левом углу
bake(rays=20, dist=.35); export('assets/models/upg_shop.glb')
