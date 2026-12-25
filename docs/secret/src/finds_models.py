"""Модели 20 странных находок и 10 предметов истории -> docs/secret/models/*.glb. Запуск: tools/blender/bl.sh docs/secret/src/finds_models.py [имена]"""
import sys, os, math; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../tools/blender'))
import finds, kit
from finds import *
finds.OUT = 'docs/secret/models'; MAKE.clear()

def cup(p, r, h, c=(0, 0, 0), t=.010, mat='enamel', rim='drumrust'):
    c = Vector(c); p.use(mat, .5); p.lathe([(0, 0), (r * .86, 0), (r * .94, .006), (r, .03), (r, h - .008), (r * 1.03, h - .004), (r * 1.03, h), (r - t, h), (r - t, .02), (r * .7, .012), (0, .012)], 44, c, edges={1: .6, 4: 1, 5: 1, 6: 1})
    p.use(rim, .4); ring(p, c + Z * (h - .001), Z, r * 1.015, .0045, 44, 7)
def sheet(p, w, h, c=(0, 0, 0), curl=.02, t=.002, nu=24, nv=16, seed=1, wave=.006, roll=0.0):
    """Лист бумаги, лежит в плоскости XY, края чуть завёрнуты."""
    c = Vector(c); q = lambda u, v, dz: c + Vector(((u - .5) * w, (v - .5) * h, curl * (abs(2 * u - 1) ** 3 + .7 * abs(2 * v - 1) ** 4) + wave * math.sin(u * 7 + seed) * math.cos(v * 5 + seed * 2) + dz + .004))
    p.grid(lambda u, v: q(u, v, t), nu, nv); p.grid(lambda u, v: q(u, v, 0), nu, nv, flip=True)
    for u0 in (0, 1): p.grid(lambda u, v: q(u0, v, t * u), 1, nv, edge=.8, flip=u0 == 1)
    for v0 in (0, 1): p.grid(lambda u, v: q(u, v0, t * v), nu, 1, edge=.8, flip=v0 == 1)
    return lambda u, v: q(u, v, t)
def frame(p, w, h, d, b, c=(0, 0, 0), mat='bench', bevel=.008):
    c = Vector(c); p.use(mat, .5)
    for s in (-1, 1): p.box(c + X * s * (w / 2 - b / 2), (b, d, h), None, bevel); p.box(c + Z * s * (h / 2 - b / 2), (w - 2 * b, d * .96, b), None, bevel)

# --- Странное
@thing
def s_mug(p):
    cup(p, .115, .235); c = Vector((0, 0, 0)); p.use('enamel', .4); P = [Vector((.100, 0, .19)), Vector((.055, 0, .200)), Vector((.022, 0, .165)), Vector((.020, 0, .105)), Vector((.050, 0, .065)), Vector((.100, 0, .070))]; Q = []
    for i in range(25): t = i / 24 * 5; j = min(4, int(t)); f = t - j; p0, p1, p2, p3 = P[max(j - 1, 0)], P[j], P[j + 1], P[min(j + 2, 5)]; Q.append(p1 + .5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0))))
    p.tube(Q, .0115, 10); p.use('drumrust', .5); [p.lathe([(.013, 0), (.011, .003), (0, .004)], 10, (.106, 0, z), -X) for z in (.19, .07)]
@thing
def s_glove(p):
    p.use('leather', .4); pillow(p, (0, 0, .05), (.20, .24, .085), 2.8, 36, 14); rng = random.Random(3)
    for k in range(6):
        x = -.092 + k * .0368; L = [.15, .20, .225, .225, .20, .15][k]; b = Vector((x, .085, .05)); a = D(-16 + 6.4 * k); d = Vector((math.sin(a), math.cos(a), 0)); P = [b, b + d * L * .45 + Z * .012, b + d * L * .8 + Z * .002, b + d * L - Z * .012]; p.tube(P + [P[-1] + d * .010 - Z * .003], [.026, .0235, .021, .017, .006], 12)
        [ring(p, b + d * L * f + Z * .008, d, .0232, .0022, 16, 5) for f in (.42, .47)]
    d = Vector((-.80, .55, 0)).normalized(); b = Vector((-.075, -.03, .05)); p.tube([b, b + d * .07 + Z * .01, b + d * .12, b + d * .142 - Z * .006], [.032, .027, .022, .006], 12)
    p.lathe([(.092, 0), (.108, .06), (.118, .13), (.112, .13), (.100, .06), (.080, .0)], 36, (0, -.10, .05), -Y, edges={2: 1}); p.use('brass', .5); p.box((0, -.155, .148), (.05, .03, .006), None, .002); p.use('canvas', .5); [ring(p, (0, -.10 - y, .05), Y, .097 + y * .17, .0035, 36, 6) for y in (.03, .115)]
@thing
def s_key(p):
    p.use('brass', .5); p.cyl((-.10, 0, .03), (.27, 0, .03), .013, seg=18); ring(p, (-.165, 0, .03), Z, .062, .014, 40, 10); ring(p, (-.165, 0, .03), Z, .026, .008, 24, 8); [p.tube([Vector((-.165, 0, .03)) + polar(.030, a), Vector((-.165, 0, .03)) + polar(.056, a)], .007, 8) for a in (0, TAU / 3, 2 * TAU / 3)]
    [p.lathe([(.013, -.010), (.023, -.006), (.023, .006), (.013, .010)], 24, (x, 0, .03), X, edges={0: 1, 2: 1}) for x in (-.085, -.055, .20)]; p.lathe([(.013, 0), (.017, .004), (.017, .016), (.010, .024), (0, .025)], 18, (.268, 0, .03), X); p.box((.236, .044, .03), (.055, .070, .013), None, .003); p.use('canvas', .5); ring(p, (-.232, 0, .012), Y, .030, .004, 18, 6)
@thing
def s_clock(p):
    p.use('bench', .5); pillow(p, (0, .02, .22), (.40, .15, .42), 7, 48, 16); p.box((0, .02, .012), (.46, .20, .030), None, .008); p.box((0, .02, .438), (.32, .13, .022), None, .006); p.use('brass', .5); p.lathe([(.162, 0), (.170, .006), (.170, .016), (.156, .024), (.150, .016), (.150, 0)], 56, (0, -.056, .235), -Y, close=True, edges={1: 1, 2: 1, 3: 1}); p.use('dialface', .5); p.lathe([(.151, .006), (0, .007)], 52, (0, -.056, .235), -Y); c = Vector((0, -.066, .235)); p.use('engrave', .3)
    for k in range(13): a = TAU * k / 13; d = Vector((math.sin(a), 0, math.cos(a))); p.box(c + d * .124, (.007 if k else .013, .003, .032 if k else .038), (0, a, 0), .001)
    for k in range(65):
        if k % 5: a = TAU * k / 65; p.box(c + Vector((math.sin(a), 0, math.cos(a))) * .137, (.0022, .003, .008), (0, a, 0), .0005)
    p.use('gpudark', .3)
    for a, L, w in ((TAU * 12.0 / 13, .082, .011), (TAU * 6.5 / 13, .118, .007)): d = Vector((math.sin(a), 0, math.cos(a))); p.box(c - Y * .004 + d * L * .42, (w, .003, L * 1.16), (0, a, 0), .001)
    p.use('brass', .6); p.lathe([(.010, 0), (.009, .008), (0, .010)], 14, c, -Y); [p.lathe([(.022, 0), (.026, .010), (.016, .022), (.022, .034), (0, .036)], 16, (sx * .19, sy * .06 + .02, -.030), Z) for sx in (-1, 1) for sy in (-1, 1)]
@thing
def s_step(p):
    p.use('planks', .5); [p.box((s * .24, 0, .27), (.045, .075, .54), (0, D(-3) * s, 0), .010) for s in (-1, 1)]; p.use('bench', .5); p.box((0, 0, .30), (.46, .115, .036), None, .008); p.use('iron', .5)
    for s in (-1, 1): p.box((s * .232, 0, .278), (.075, .080, .010), None, .002); p.bolt((s * .262, 0, .30), X * s, .011, .010); p.lathe([(.0, 0), (.036, 0), (.040, .010), (.030, .034), (0, .036)], 18, (s * .254, 0, -.012), Z); p.lathe([(.024, 0), (.030, .008), (.020, .022), (0, .026)], 14, (s * .226, 0, .538), Z)
@thing
def s_book(p):
    p.use('leather', .35)
    for s, a in ((-1, D(4)), (1, D(-10))): p.box((s * .155, 0, .014 + (.027 if s > 0 else .010)), (.300, .42, .014), (0, a, 0), .005); p.use('brass', .5); [p.box((s * .284, y, .014 + (.056 if s > 0 else .020)), (.045, .045, .014), (0, a, D(45) * 0), .003) for y in (-.19, .19)]; p.use('leather', .35)
    p.tube([(0, y / 10 * .21, .014) for y in range(-10, 11)], .024, 12); [ring(p, (0, y, .014), Y, .025, .006, 18, 6) for y in (-.14, -.05, .05, .14)]; p.use('paper', .5); f = lambda u, v, o: Vector((.012 + .27 * u, (v - .5) * .39, .040 + .125 * math.sin(math.pi * u * .62) + .012 * math.sin(v * 6) * u + o)); p.grid(lambda u, v: f(u, v, .0015), 22, 14); p.grid(lambda u, v: f(u, v, 0), 22, 14, flip=True)
    p.use('engrave', .2)
    for k in range(9):
        w = .20 if k < 8 else .09; P = [f(.12 + w / .27 * i / 14, .88 - k * .085, .0032) for i in range(15)]; p.tube([q + Y * .002 * math.sin(i * 2.7 + k) for i, q in enumerate(P)], .0016, 4)
@thing
def s_stone(p):
    p.use('mortar', .5); rng = random.Random(8); n = [Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))).normalized() for _ in range(18)]; w = [rng.uniform(.80, 1.0) for _ in n]
    def f(u, v): a = TAU * u; b = math.pi * (v - .5); d = Vector((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b))); r = min([w_ / max(.05, d.dot(q)) for q, w_ in zip(n, w)] + [1.18]); r = r * .9 + .1 + .015 * math.sin(d.x * 17 + d.z * 11) * math.sin(d.y * 14); return Vector((d.x * .24 * r, d.y * .18 * r, .14 + d.z * .135 * r))
    p.grid(f, 60, 34); p.use('canvas', .5); p.box((0, 0, .003), (.62, .50, .008), (0, 0, .2), .002); p.box((.05, .02, .010), (.50, .56, .006), (0, 0, -.5), .002)
def flask(p, R, H, neck, fill, cork=True, mat='bottle'):
    p.use(mat, .5); p.lathe([(0, .010), (R * .80, .006), (R * .97, .020), (R, .05), (R, H * .62), (R * .86, H * .74), (neck * 1.15, H * .84), (neck, H * .88), (neck, H * .97), (neck * 1.28, H * .975), (neck * 1.28, H), (neck * .8, H)], 48)
    if cork: p.use('bone', .3); p.lathe([(neck * .78, H * .93), (neck * .86, H + .028), (neck * .7, H + .034), (0, H + .034)], 20, edges={1: 1})
@thing
def s_storm(p):
    p.use('x_storm', .5); p.lathe([(0, .016), (.086, .016), (.093, .040), (.094, .13)], 44); p.grid(lambda u, v: Vector((.094 * v * math.cos(TAU * u), .094 * v * math.sin(TAU * u), .13 + .030 * v * math.sin(TAU * u * 2 + 5 * v) + .022 * math.sin(9 * v + TAU * u))), 44, 10)
    p.use('x_cloud', .5); rng = random.Random(5)
    for k in range(13): a = rng.uniform(0, TAU); r = rng.uniform(0, .052); s = rng.uniform(.026, .044); pillow(p, (r * math.cos(a), r * math.sin(a), .245 + rng.uniform(-.012, .016)), (s * 2, s * 2, s * 1.25), 2, 14, 9)
    p.use('x_bolt', .5); p.tube([(.01, 0, .232), (-.012, .008, .212), (.012, -.004, .200), (-.006, .004, .178), (.010, 0, .150)], [.0030, .0026, .0024, .0020, .0008], 5); p.use('planks', .4); p.box((.028, -.02, .150), (.045, .016, .011), (.1, -.35, .5), .003); p.cyl((.028, -.02, .152), (.040, -.02, .190), .0018, seg=6); p.use('paper', .5); p.box((.046, -.016, .172), (.018, .0015, .022), (0, .3, .5), .0005)
    flask(p, .105, .40, .032, 0)
@thing
def s_phone(p):
    p.use('gpudark', .4); P = [Vector((-.20, 0, .10)), Vector((-.15, 0, .135)), Vector((-.06, 0, .150)), Vector((.06, 0, .150)), Vector((.15, 0, .135)), Vector((.20, 0, .10))]; p.tube(P, [.030, .026, .0235, .0235, .026, .030], 16)
    for s in (-1, 1): p.lathe([(.030, .02), (.046, .006), (.062, -.008), (.066, -.030), (.062, -.040), (.052, -.042), (0, -.036)], 34, (s * .20, 0, .10), Vector((s * .28, 0, 1)), edges={3: 1, 4: 1}); p.use('engrave', .2); q = Vector((s * .20, 0, .10)) - Vector((s * .28, 0, 1)).normalized() * .0375; [p.lathe([(.0042, 0), (0, .001)], 8, q + Vector((math.cos(a) * r, math.sin(a) * r, 0)) - Vector((s * .28, 0, 0)) * math.cos(a) * r, -Vector((s * .28, 0, 1))) for r in (.015, .031) for a in [TAU * k / (6 if r < .02 else 11) for k in range(6 if r < .02 else 11)]]; p.use('gpudark', .4)
    p.use('rubber', .4); pts = [Vector((-.23, 0, .06)), Vector((-.33, .05, .02)), Vector((-.24, .17, .015)), Vector((-.02, .20, .015)), Vector((.16, .14, .015)), Vector((.24, .20, .015))]; C = []
    for i in range(181):
        t = i / 180 * 5; j = min(4, int(t)); f = t - j; p0, p1, p2, p3 = pts[max(j - 1, 0)], pts[j], pts[j + 1], pts[min(j + 2, 5)]; q = p1 + .5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0))); a = TAU * i / 6; C.append(q + Vector((0, 0, .008)) + Vector((math.cos(a) * .4, math.cos(a) * .6, math.sin(a))) * .013)
    p.tube(C, .0040, 5); p.use('copperpipe', .5); [p.tube([C[-1], C[-1] + Vector((.03, .008 * k, .004 * k))], .0014, 5) for k in (-1, 0, 1)]
@thing
def s_kettle(p):
    H = math.pi; p.use('enamel', .45); O = [(0, 0), (.10, 0), (.128, .012), (.140, .05), (.136, .10), (.108, .155), (.066, .178), (.060, .182)]; I = [(max(0, r - .008), z + .006) for r, z in O]; p.lathe(O, 30, arc=H, edges={2: .3}); p.use('gpudark', .5); p.lathe(I, 30, arc=H); p.use('drumrust', .5)
    for a in (0, H):
        d = polar(1, a); rows = [(p._v(d * r + Z * z), p._v(d * r2 + Z * z2)) for (r, z), (r2, z2) in zip(O, I)]; [p.face((rows[i][0], rows[i + 1][0], rows[i + 1][1], rows[i][1]), 1.0) for i in range(len(rows) - 1)]
    p.use('enamel', .4); p.lathe([(.064, .180), (.060, .192), (.030, .204), (0, .206)], 22, arc=H); p.use('bench', .5); p.lathe([(0, .204), (.010, .208), (.018, .222), (.012, .236), (0, .238)], 14, arc=H); p.use('enamel', .4); p.tube([(0, .115, .075), (0, .170, .105), (0, .205, .160), (0, .235, .178)], [.026, .020, .015, .013], 14); p.use('iron', .5); ring(p, (0, 0, .165), X, .118, .006, 24, 8, a0=math.pi * .5, a1=math.pi * 1.0); p.use('bench', .5); ring(p, (0, 0, .165), X, .118, .011, 12, 10, a0=math.pi * .62, a1=math.pi * .86)
@thing
def s_snow(p):
    p.use('x_snow', .5); p.grid(lambda u, v: Vector((.088 * v * math.cos(TAU * u), .088 * v * math.sin(TAU * u), .115 - .035 * v * v + .012 * math.sin(3 * TAU * u) * v + .010 * math.sin(11 * v))), 40, 12); p.lathe([(0, .014), (.080, .014), (.088, .030), (.088, .080)], 40); rng = random.Random(2)
    for _ in range(46): a = rng.uniform(0, TAU); r = rng.uniform(0, .075); s = rng.uniform(.0022, .0048); p.lathe([(0, -s), (s, 0), (0, s)], 6, (r * math.cos(a), r * math.sin(a), rng.uniform(.13, .235)), (rng.uniform(-1, 1), 1, 1))
    p.use('glass', .5); p.lathe([(0, .004), (.086, .004), (.096, .014), (.098, .04), (.098, .215), (.090, .238), (.078, .246), (.078, .262)], 46); p.use('drumrust', .5); p.lathe([(.084, .248), (.087, .250), (.087, .282), (.082, .288), (0, .289)], 40, edges={0: 1, 2: 1}); [p.box(polar(.0872, TAU * k / 32, .266), (.004, .005, .026), (0, 0, TAU * k / 32), .001) for k in range(32)]
@thing
def s_mirror(p):
    c = Vector((0, 0, .36)); q = lambda a, r: c + Vector((r * .72 * math.cos(a), 0, r * math.sin(a))); p.use('brass', .5); p.tube([q(TAU * i / 60, .315) for i in range(60)], .024, 12, closed=True); p.tube([q(TAU * i / 60, .288) - Y * .012 for i in range(60)], .008, 8, closed=True)
    for k in range(20): a = TAU * k / 20; p.lathe([(0, 0), (.011, .004), (.009, .012), (0, .016)], 12, q(a, .315) - Y * .022, -Y)
    for s in (-1, 1): p.tube([q(math.pi / 2 + s * .12, .33), q(math.pi / 2 + s * .22, .375), q(math.pi / 2 + s * .08, .40), q(math.pi / 2 + s * .02, .372)], [.012, .010, .008, .005], 9)
    p.use('x_mirror', .5); n = 56; m = p._v(c - Y * .004); v = [p._v(q(TAU * i / n, .292) - Y * .004) for i in range(n)]; [p.face((m, v[i], v[(i + 1) % n])) for i in range(n)]; p.use('planks', .4); m = p._v(c + Y * .010); v = [p._v(q(TAU * i / n, .31) + Y * .010) for i in range(n)]; [p.face((m, v[(i + 1) % n], v[i])) for i in range(n)]; p.use('bench', .5); p.box((0, .11, .30), (.05, .020, .62), (D(20), 0, 0), .006); [p.box((s * .11, .0, .018), (.07, .10, .036), None, .010) for s in (-1, 1)]
@thing
def s_dark(p):
    p.use('blackpaint', .5); p.lathe([(0, 0), (.100, 0), (.108, .008), (.108, .035), (.094, .050), (.060, .058), (0, .058)], 40, edges={1: 1, 2: 1, 3: 1}); p.lathe([(.074, .275), (.092, .280), (.092, .292), (.062, .325), (.040, .345), (.040, .365), (.050, .370), (.044, .382), (0, .384)], 36, edges={1: 1, 5: 1, 6: 1}); [p.tube([polar(.086, a, .05), polar(.098, a, .16), polar(.086, a, .285)], .0045, 7) for a in [TAU * k / 6 for k in range(6)]]; ring(p, (0, 0, .165), Z, .099, .0035, 40, 6)
    p.use('x_void', .5); p.lathe([(0, .075), (.018, .080), (.034, .110), (.036, .140), (.024, .185), (.010, .225), (0, .262)], 26); p.use('glass', .5); p.lathe([(.060, .058), (.076, .09), (.080, .16), (.074, .23), (.062, .275)], 36); p.use('iron', .5); P = [Vector((math.sin(a) * .135, 0, .30 + math.cos(a) * .165)) for a in [D(x) for x in range(-100, 101, 10)]]; p.tube(P, .0045, 7); p.use('brass', .5); p.lathe([(.012, 0), (.016, .004), (.016, .012), (0, .014)], 16, (.107, 0, .024), X)
@thing
def s_chair(p):
    p.use('bench', .5); p.box((0, 0, .45), (.42, .40, .030), None, .012); rng = random.Random(1)
    for k in range(5): a = TAU * k / 5 + .32; b = polar(.165, a, .438); e = polar(.225, a, 0); p.lathe([(.014, 0), (.017, .02), (.013, .10), (.019, .24), (.014, .34), (.018, .44)], 14, e, b - e)
    for k in range(5): a = TAU * k / 5 + .32; a2 = a + TAU / 5; p.cyl(polar(.200, a, .17), polar(.200, a2, .17), .0085, seg=10)
    [p.cyl((s * .17, .17, .45), (s * .185, .215, .92), .016, .013, 14) for s in (-1, 1)]; [p.box((0, .185 + .045 * (z - .45) / .47, z), (.33, .020, .055), (D(-5), 0, 0), .007) for z in (.62, .75, .88)]
@thing
def s_compass(p):
    p.use('brass', .5); p.lathe([(0, 0), (.115, 0), (.128, .008), (.132, .020), (.132, .045), (.126, .052), (.116, .052), (.112, .036), (0, .035)], 56, edges={1: .5, 4: 1, 5: 1, 6: 1}); p.use('dialface', .5); p.lathe([(.112, .037), (0, .038)], 48); p.use('engrave', .2)
    for k in range(48): a = TAU * k / 48; p.box(polar(.100, a, .0385), (.014 if k % 4 == 0 else .007, .0018, .0012), (0, 0, a), .0002)
    p.use('floatred', .5); rows = [(-.012, .010, 0), (.012, .010, 0), (0, .086, 0)]; [p.face([p._v((x, y, .046)) for x, y, _ in rows], .5)]; p.face([p._v((x, y, .0445)) for x, y, _ in rows][::-1], .5); p.use('gpudark', .4); p.face([p._v((-x, -y, .046)) for x, y, _ in rows], .5); p.face([p._v((-x, -y, .0445)) for x, y, _ in rows][::-1], .5); p.use('brass', .7); p.lathe([(.016, .040), (.014, .050), (0, .053)], 18); p.use('glass', .5); p.lathe([(.116, .052), (.08, .060), (0, .063)], 40)
    p.use('brass', .5); q = Vector((0, .128, .026)); p.cyl(q - X * .03, q + X * .03, .009, seg=12); R = Matrix.Rotation(D(68), 3, 'X'); p.lathe([(0, 0), (.118, 0), (.130, .006), (.130, .018), (.120, .018), (.112, .010), (0, .009)], 50, q + R @ Vector((0, .130, 0)), R @ Z, edges={1: 1, 2: 1, 3: 1}); ring(p, (0, -.158, .026), Z, .026, .006, 24, 8)
@thing
def s_door(p):
    H, W = 1.75, .74; frame(p, W + .16, H + .10, .13, .08, (0, 0, H / 2), 'bench', .010); p.use('wainscot', .5); p.box((0, -.012, H / 2 - .01), (W, .042, H - .07), None, .006)
    for z, h in ((.42, .52), (1.18, .74)):
        for s in (-1, 1):
            for y in (-1, 1): p.use('wainscot', .35); p.box((s * .17, -.012 + y * .0215, z), (.245, .010, h), None, .004); p.use('wainscot', .6); p.box((s * .17, -.012 + y * .027, z), (.175, .010, h - .08), None, .005)
    p.use('brass', .5); [(p.box((.305, -.012 + s * .024, .86), (.045, .006, .17), None, .002), p.lathe([(.010, 0), (.010, .026), (.026, .034), (.031, .048), (.024, .062), (0, .066)], 24, (.305, -.012 + s * .026, .90), Y * s), p.lathe([(.005, 0), (0, .001)], 10, (.305, -.012 + s * .0275, .82), Y * s)) for s in (-1, 1)]; p.use('iron', .5); [p.cyl((-W / 2 - .004, -.045, z - .05), (-W / 2 - .004, -.045, z + .05), .011, seg=12) for z in (.25, .88, 1.5)]; p.use('casepaint', .5); p.box((0, .0, -.035), (W + .24, .24, .035), None, .008); p.use('brass', .6); p.box((0, -.036, 1.36), (.09, .005, .05), None, .002)
@thing
def s_window(p):
    H, W = .92, .78; frame(p, W, H, .10, .06, (0, 0, H / 2), 'wainscot'); p.use('wainscot', .5); p.box((0, 0, H / 2), (.034, .060, H - .12), None, .005); p.box((0, 0, H * .56), (W - .12, .058, .034), None, .005); p.box((0, -.03, -.018), (W + .10, .19, .034), None, .008); p.use('x_rain', .5); p.grid(lambda u, v: Vector(((u - .5) * (W - .11), .004, .055 + v * (H - .11))), 2, 2); p.use('gpudark', .3); p.grid(lambda u, v: Vector(((u - .5) * (W - .11), .012, .055 + v * (H - .11))), 2, 2, flip=True); p.use('brass', .5); p.box((.028, -.036, H * .5), (.014, .012, .075), None, .003); p.tube([(.028, -.044, H * .5), (.028, -.058, H * .5), (.028, -.060, H * .5 - .045)], .0055, 8)
@thing
def s_fish(p):      # половина готова, дальше шпангоуты и каркас
    prof = lambda t: (.030 + .150 * math.sin(math.pi * min(1, t * 1.02 + .02)) ** .8, .018 + .066 * math.sin(math.pi * min(1, t + .04)) ** .9); Lx = lambda t: -.52 + 1.0 * t; c = Z * .22
    def f(u, v): t = v * .52; h, w = prof(t); a = TAU * u; return c + Vector((Lx(t), w * math.cos(a), h * math.sin(a) * (1 if v > 0 else .3)))
    p.use('patina', .5); p.grid(f, 40, 26); p.use('brass', .5); [p.rivet(f(k / 20, .955), f(k / 20, .955) - c - X * Lx(.5), .006) for k in range(20)]; e = c + Vector((Lx(.115), -.036, .030)); p.use('brass', .5); ring(p, e, Y, .024, .006, 24, 8); p.use('radarglass', .5); p.lathe([(.022, 0), (.012, .008), (0, .010)], 18, e, -Y); e2 = Vector((e.x, .036, e.z)); p.use('brass', .5); ring(p, e2, Y, .024, .006, 24, 8); p.use('radarglass', .5); p.lathe([(.022, 0), (.012, .008), (0, .010)], 18, e2, Y)
    p.use('steel', .5)
    for k in range(9): t = .54 + k * .048; h, w = prof(t); P = [c + Vector((Lx(t), w * math.cos(TAU * i / 26), h * math.sin(TAU * i / 26))) for i in range(26)]; p.tube(P, .0045, 6, closed=True)
    p.tube([c + X * Lx(.40), c + X * Lx(1.0)], .011, 10)
    for a in (math.pi / 2, -math.pi / 2, 0, math.pi): p.tube([c + Vector((Lx(t), prof(t)[1] * math.cos(a), prof(t)[0] * math.sin(a))) for t in [.5 + .048 * i for i in range(10)]], .004, 6)
    e = c + X * Lx(1.0)
    for s in (-1, 1): p.tube([e, e + Vector((.07, 0, s * .06)), e + Vector((.14, 0, s * .17))], .005, 6); p.tube([e, e + Vector((.09, 0, s * .02)), e + Vector((.12, 0, s * .10)), e + Vector((.14, 0, s * .17))], .003, 5)
    p.use('patina', .4); p.grid(lambda u, v: c + Vector((-.16 + .20 * u, .004 * (1 - v), prof(.36 + .2 * u)[0] + .12 * v * math.sin(math.pi * (.1 + .85 * u)))), 14, 5); p.use('bench', .5); p.box((-.2, 0, .035), (.05, .20, .05), None, .008); p.box((.22, 0, .035), (.05, .20, .05), None, .008); p.use('steel', .5); p.cyl((.22, 0, .05), (.22, 0, .215), .006, seg=8); p.cyl((-.2, 0, .05), (-.2, 0, .08), .006, seg=8)
@thing
def s_water(p): p.use('x_water', .5); pillow(p, (0, 0, .36), (.70, .70, .70), 14, 64, 40)
@thing
def s_horizon(p):
    p.use('x_horizon', .5); w = .46; P = []
    for i in range(150): t = i / 149; a = TAU * 4.2 * t; r = .035 + .012 * a / TAU * 2.0; P.append(Vector((0, r * math.cos(a), .115 + r * math.sin(a))))
    e = P[-1]; d = (P[-1] - P[-2]).normalized(); P += [e + d * .018 * k + Z * .0009 * k * k for k in range(1, 9)]
    A = [p._v(q - X * w) for q in P]; B = [p._v(q + X * w) for q in P]; [p.face((A[i], A[i + 1], B[i + 1], B[i]), 1.0) for i in range(len(P) - 1)]; p.use('rope', .5); [ring(p, (s * .24, 0, .115), X, .142, .0075, 40, 7) for s in (-1, 1)]; [p.tube([(s * .24, -.02, .262), (s * .24 + .03, -.05, .285), (s * .24 + .05, -.09, .268)], .006, 6) for s in (-1, 1)]

# --- Предметы истории
@thing
def h_duck(p):
    p.use('x_duck', .5); pillow(p, (0, 0, .125), (.34, .24, .20), 2.3, 44, 24); pillow(p, (-.095, 0, .270), (.17, .155, .165), 2.1, 36, 22); p.tube([(.11, 0, .165), (.16, 0, .205), (.195, 0, .235)], [.060, .036, .008], 16); [pillow(p, (.035, s * .112, .145), (.20, .040, .115), 2.4, 24, 14, (0, D(-14), 0)) for s in (-1, 1)]; p.use('floatred', .4); pillow(p, (-.190, 0, .258), (.080, .085, .030), 2.3, 20, 10); p.use('engrave', .2); [p.lathe([(0, -.006), (.013, 0), (0, .006)], 14, (-.140, s * .062, .300), Y) for s in (-1, 1)]
    p.use('rope', .5); ring(p, (-.080, 0, .208), Vector((.25, 0, 1)), .074, .0045, 36, 6); p.tube([(-.10, -.072, .205), (-.105, -.105, .185), (-.10, -.128, .150)], .0035, 6); p.use('paper', .5); p.box((-.095, -.136, .110), (.095, .003, .062), (D(-8), 0, D(4)), .001); p.use('engrave', .2); [p.box((-.098, -.1385, .122 - .014 * k), (.066 if k < 2 else .036, .0015, .004), (D(-8), 0, D(4)), .0003) for k in range(3)]
@thing
def h_dots(p):
    p.use('paper', .5); q = sheet(p, .34, .46, curl=.022, seed=2); p.use('engrave', .1); rng = random.Random(11)
    for r in range(11):
        u = .12
        while u < .88:
            if rng.random() < .34: u += .035; continue
            L = .030 if rng.random() < .35 else 0
            a, b = q(u, .88 - r * .073), q(u + L / .34, .88 - r * .073); (p.lathe([(.0052, 0), (.004, .0012), (0, .0014)], 10, a, Z) if L == 0 else p.tube([a, b], .0036, 5)); u += .045 + L / .34
    p.use('floatred', .4); p.lathe([(0, 0), (.026, 0), (.028, .004), (.022, .007), (0, .006)], 22, q(.80, .07), Z)
@thing
def h_mug(p):
    cup(p, .100, .205); p.use('enamel', .4); P = [Vector((.096, 0, .165)), Vector((.150, 0, .175)), Vector((.180, 0, .135)), Vector((.165, 0, .075)), Vector((.096, 0, .055))]; Q = []
    for i in range(21): t = i / 20 * 4; j = min(3, int(t)); f = t - j; p0, p1, p2, p3 = P[max(j - 1, 0)], P[j], P[j + 1], P[min(j + 2, 4)]; Q.append(p1 + .5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0))))
    p.tube(Q, .010, 10); p.use('x_tea', .5); p.lathe([(.090, .150), (0, .150)], 36)
@thing
def h_map(p):
    p.use('paper', .55); q = sheet(p, .62, .44, curl=.045, seed=4, nu=36, wave=.010); p.use('engrave', .1)
    for k in range(1, 8): p.tube([q(k / 8, .06 + .88 * i / 20) for i in range(21)], .0008, 4)
    for k in range(1, 6): p.tube([q(.05 + .90 * i / 28, k / 6) for i in range(29)], .0008, 4)
    for (u, v), r in (((.36, .42), .020), ((.70, .66), .020)): p.tube([q(u + r / .62 * math.cos(TAU * i / 20), v + r / .44 * math.sin(TAU * i / 20)) for i in range(20)], .0018, 5, closed=True); p.lathe([(.005, 0), (0, .002)], 10, q(u, v), Z)
    p.use('floatred', .4); [p.tube([q(.40 + .26 * (i + d) / 12, .47 + .15 * (i + d) / 12) for d in (0, .55)], .0020, 5) for i in range(12)]; p.use('brass', .5); [p.lathe([(.012, 0), (.012, .003), (.004, .010), (0, .011)], 12, q(u, v), Z) for u in (.03, .97) for v in (.04, .96)]
@thing
def h_log(p):
    p.use('leather', .3); p.box((0, 0, .008), (.30, .42, .012), None, .004); p.box((.004, .002, .074), (.30, .42, .012), (0, D(-2.5), 0), .004); p.use('paper', .5); p.box((.006, 0, .040), (.278, .398, .054), None, .003); p.use('leather', .3); p.tube([(-.146, y / 10 * .208, .041) for y in range(-10, 11)], .034, 12); p.use('brass', .5); [p.box((.136, s * .19, .078), (.032, .046, .010), (0, D(-2.5), 0), .002) for s in (-1, 1)]; p.use('canvas', .4); p.tube([(.02, .20, .062), (.025, .245, .058), (.040, .285, .010)], .005, 5); p.use('paper', .7); p.box((.0, .06, .0825), (.17, .080, .003), (0, D(-2.5), 0), .001); p.use('engrave', .1); [p.box((.0, .075 - k * .024, .0846), (.12 - .05 * k, .005, .001), (0, D(-2.5), 0), .0003) for k in range(2)]
def snapshot(p, inner, seed):
    p.use('paper', .75); q = sheet(p, .40, .30, curl=.018, seed=seed, wave=.003); p.use(inner, .5); f = lambda u, v: q(.06 + .88 * u, .08 + .84 * v) + Z * .0016; p.grid(f, 20, 14); return q
@thing
def h_photo(p): snapshot(p, 'x_photo_a', 6)
@thing
def h_now(p): snapshot(p, 'x_photo_b', 9)
@thing
def h_plate(p):
    p.use('enamel', .5); p.box((0, 0, .012), (.46, .26, .014), None, .006); p.use('engrave', .1); [p.box((0, s * .112, .0197), (.42, .004, .0015), None, .0004) for s in (-1, 1)]; [p.box((s * .210, 0, .0197), (.004, .228, .0015), None, .0004) for s in (-1, 1)]; p.use('drumrust', .5); [p.bolt((sx * .195, sy * .097, .018), Z, .010, .007) for sx in (-1, 1) for sy in (-1, 1)]; p.use('x_plate', .5); p.grid(lambda u, v: Vector(((u - .5) * .37, (v - .5) * .19, .0205)), 2, 2)
@thing
def h_fan(p):
    c = Vector((0, 0, .045)); p.use('gpudark', .5); R = .215; frame(p, .47, .47, .062, .020, (0, 0, 0), 'gpudark', .004); n0 = 0
    p.v = [Vector((v.x, v.z, v.y + .045)) for v in p.v]; p.f = [f[::-1] for f in p.f]
    p.lathe([(R, -.030), (R + .010, -.030), (R + .010, .030), (R, .030)], 56, c, close=True, edges={0: 1, 2: 1})
    for sx in (-1, 1):
        for sy in (-1, 1): p.box((sx * .185, sy * .185, .045), (.085, .085, .055), None, .004); p.use('steel', .5); p.lathe([(.013, .0285), (.012, .031), (0, .031)], 14, (sx * .205, sy * .205, .045)); p.use('gpudark', .5)
    p.use('gpudark', .4); p.lathe([(0, -.020), (.064, -.020), (.066, -.016), (.066, .016), (.060, .022), (0, .024)], 40, c, edges={1: 1, 3: 1}); p.use('fanblade', .5)
    for k in range(9):
        A = TAU * k / 9
        def bl(u, v, o): r = .064 + (R - .070) * v; a = A + (u - .5) * (.62 + .10 * v) + .42 * v * v; return c + Vector((r * math.cos(a), r * math.sin(a), (.5 - u) * .034 + o))
        p.grid(lambda u, v: bl(u, v, .0012), 8, 12); p.grid(lambda u, v: bl(u, v, -.0012), 8, 12, flip=True)
    p.use('engrave', .1); [p.tube([Vector((.21, .16 - .010 * k, .040)), Vector((.27, .14 - .012 * k, .020)), Vector((.33, .10 - .016 * k, .012)), Vector((.36, .02 - .010 * k, .010))], .0035, 6) for k in range(3)]; p.use('enamel', .4); p.box((.362, .000, .012), (.036, .030, .014), None, .002)
@thing
def h_button(p):
    p.use('brass', .5); p.lathe([(0, 0), (.090, 0), (.100, .006), (.100, .020), (.086, .032), (.070, .034), (.070, .024), (0, .024)], 52, edges={1: 1, 2: 1, 3: 1, 5: 1}); p.use('floatred', .4); p.lathe([(.064, .020), (.064, .052), (.056, .064), (.030, .070), (0, .071)], 46, edges={1: .6}); p.use('steel', .5); [p.bolt(polar(.085, TAU * k / 4 + .4, .031), Z, .007, .005) for k in range(4)]; p.use('copperpipe', .5); [p.tube([(.05, .010 * s, .004), (.10, .02 * s, .003), (.145, .03 * s + .008, .010), (.17, .02 * s, .006)], .0032, 6) for s in (-1, 1)]

if __name__ == '__main__':
    names = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for n in names or list(MAKE): one(n, MAKE[n], .4, 18)
