"""Находки, сделанные для игры: 11 обломков и 15 деталей оружия -> assets/models/finds/*.glb. Запуск: bl.sh finds.py [имена]"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import *
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); D = math.radians
MAKE = {}
def thing(f): MAKE[f.__name__] = f; return f
def ring(p, c, axis, R, r, seg=48, sub=10, squash=1.0, a0=0.0, a1=TAU):
    """Кольцо или дуга круглого сечения."""
    q = Z.rotation_difference(Vector(axis).normalized()); full = abs(a1 - a0 - TAU) < 1e-6; n = seg if full else seg + 1
    return p.tube([Vector(c) + q @ Vector((R * math.cos(a0 + (a1 - a0) * i / seg), R * squash * math.sin(a0 + (a1 - a0) * i / seg), 0)) for i in range(n)], r, sub, closed=full)
def coil(p, a, b, R, r, turns, sub=8, per=20, ends=True, R1=None):
    """Пружина от a до b, крайние витки прижаты."""
    a, b = Vector(a), Vector(b); ax = (b - a).normalized(); L = (b - a).length; q = Z.rotation_difference(ax); N = int(turns * per); P = []
    for i in range(N + 1):
        t = i / N; h = t
        if ends: e = 1.0 / turns; h = 0 if t < e * .5 else 1 if t > 1 - e * .5 else (t - e * .5) / (1 - e); h = h * (1 - 2 * r / L) + r / L + (t - .5) * .004
        rr = R + ((R1 or R) - R) * t; P.append(a + q @ Vector((rr * math.cos(TAU * t * turns), rr * math.sin(TAU * t * turns), h * L)))
    p.tube(P, r, sub)
def pillow(p, c, s, n=3.2, nu=26, nv=14, rot=None, puff=0.0):
    """Мягкий брусок: подушка, корпус со скруглениями."""
    c = Vector(c); R = Matrix.Identity(3) if rot is None else Matrix.Rotation(rot[2], 3, 'Z') @ Matrix.Rotation(rot[1], 3, 'Y') @ Matrix.Rotation(rot[0], 3, 'X')
    sg = lambda v, e: math.copysign(abs(v) ** e, v)
    def f(u, v):
        a = TAU * u; b = math.pi * (v - .5); e = 2 / n
        q = Vector((sg(math.cos(b), e) * sg(math.cos(a), e) * s[0] / 2, sg(math.cos(b), e) * sg(math.sin(a), e) * s[1] / 2, sg(math.sin(b), e) * s[2] / 2))
        q.z += puff * (1 - (2 * q.x / s[0]) ** 2) * (1 - (2 * q.y / s[1]) ** 2) * (1 if q.z > 0 else 0); return c + R @ q
    p.grid(f, nu, nv)
def chainlink(p, c, along, side, L=.09, w=.052, r=.0105):
    along, side = Vector(along).normalized(), Vector(side).normalized(); P = []
    for i in range(20):
        a = TAU * i / 20; x, y = math.cos(a) * w / 2, math.sin(a) * w / 2 + math.copysign((L - w) / 2, math.sin(a)); P.append(Vector(c) + side * x + along * y)
    p.tube(P, r, 7, closed=True)
def plate_poly(p, pts, axis, t, c=(0, 0, 0), bevel=.004):
    """Выпуклая пластина по контуру в плоскости поперёк axis."""
    q = Z.rotation_difference(Vector(axis).normalized()); c = Vector(c); m = Vector((sum(a for a, _ in pts) / len(pts), sum(b for _, b in pts) / len(pts), 0)); rows = []
    for z, k in ((-t / 2, 1 - bevel / max(.01, max(abs(a - m.x) + abs(b - m.y) for a, b in pts))), (-t / 2 + bevel, 1), (t / 2 - bevel, 1), (t / 2, 1 - bevel / max(.01, max(abs(a - m.x) + abs(b - m.y) for a, b in pts)))):
        rows.append([p._v(c + q @ (m + (Vector((a, b, 0)) - m) * k + Z * z)) for a, b in pts])
    n = len(pts)
    for i, e in ((0, 1), (1, 0), (2, 1)):
        for j in range(n): p.face((rows[i][j], rows[i][(j + 1) % n], rows[i + 1][(j + 1) % n], rows[i + 1][j]), e)
    p.face(rows[0][::-1], .1); p.face(rows[3], .1)
def one(name, fn, dist=.5, rays=20):
    reset(); kit.PARTS.clear(); p = Part(name); fn(p); p.build(); bake(rays=rays, dist=dist); export(f'{OUT}/{name}.glb')
OUT = 'assets/models/finds'

@thing
def chair(p):
    p.use('iron', .5); p.lathe([(0, .10), (.055, .10), (.062, .115), (.034, .15), (.030, .33), (.045, .36), (.045, .40), (0, .40)], 20, edges={1: 1, 5: 1})
    for k in range(5):
        a = TAU * k / 5 + .3; d = polar(1, a); p.tube([d * .03 + Z * .125, d * .14 + Z * .115, d * .25 + Z * .075, d * .30 + Z * .055], [.026, .022, .017, .015], 10); p.lathe([(.0, 0), (.022, .004), (.026, .022), (.018, .044), (0, .048)], 12, d * .30, Z)
        p.bolt(d * .16 + Z * .127, Z + d * .3, .009, .008)
    p.use('bench', .5); p.lathe([(0, .40), (.20, .40), (.235, .412), (.24, .43), (.235, .448), (.2, .455), (0, .455)], 40, edges={1: 1, 4: 1})
    p.use('leather', .5); pillow(p, (0, 0, .475), (.44, .44, .085), 2.6, 40, 14, puff=.012)
    p.use('brass', .6)
    for k in range(30): a = TAU * k / 30; p.rivet(polar(.226, a, .462), polar(1, a), .0065)
    p.use('bench', .55)
    arc = lambda r, z, a0, a1, n: [polar(r * (1 + .02 * math.sin(3 * (a0 + (a1 - a0) * i / n))), a0 + (a1 - a0) * i / n, z(i / n)) for i in range(n + 1)]
    top = arc(.275, lambda t: .70 + .16 * math.sin(math.pi * t) ** 1.3, D(-28), D(208), 30); p.tube([Vector((q.x, q.y + .01, q.z)) for q in top], [.021 + .012 * math.sin(math.pi * i / 30) for i in range(31)], 12)
    for i in range(1, 30, 2):
        q = top[i]; b = Vector((q.x * .78, q.y * .78, .445)); m = (Vector(q) + b) / 2; p.tube([b, m * .99 + Vector((0, 0, .0)), Vector((q.x, q.y + .01, q.z))], [.0085, .012, .0085], 8)
    p.use('leather', .45); pillow(p, (0, .20, .665), (.30, .055, .16), 2.8, 26, 12, (D(-10), 0, 0))
@thing
def camera(p):      # крупнее настоящего, чтобы читалась на плоту
    p.use('leather', .25); pillow(p, (0, 0, .095), (.300, .088, .146), 9, 44, 14)
    p.use('steel', .55); pillow(p, (0, 0, .172), (.304, .092, .034), 7, 44, 10); pillow(p, (0, 0, .020), (.304, .092, .026), 7, 44, 10); p.box((0, 0, .200), (.120, .074, .038), None, .010); p.box((0, 0, .221), (.040, .040, .010), None, .003)
    p.use('gpudark', .4); p.lathe([(.062, 0), (.064, .006), (.064, .016), (.056, .018), (.056, .026)], 40, (0, -.044, .092), -Y, edges={1: 1, 2: 1})
    p.use('steel', .6); p.lathe([(.056, 0), (.058, .003), (.058, .014), (.050, .016), (.050, .030), (.053, .032), (.053, .046), (.047, .050), (.043, .050), (.040, .040), (.030, .034)], 44, (0, -.066, .092), -Y, edges={1: 1, 4: 1, 5: 1, 6: 1, 7: 1})
    for k in range(36): a = TAU * k / 36; p.box(Vector((0, -.107, .092)) + Vector((math.cos(a) * .0535, 0, math.sin(a) * .0535)), (.003, .011, .0045), (0, -a, 0), .0008)
    p.use('radarglass', .5); p.lathe([(.034, .034), (.028, .040), (.016, .0445), (0, .046)], 30, (0, -.066, .092), -Y)
    p.use('gpudark', .3); p.box((0, -.040, .204), (.034, .008, .018), None, .002); p.box((-.085, -.0465, .172), (.030, .004, .014), None, .001); p.box((.09, -.0465, .172), (.020, .004, .012), None, .001)
    p.use('steel', .7)
    for x, r, h in ((-.115, .019, .020), (.108, .021, .014), (.066, .012, .012)):
        p.lathe([(r * .9, 0), (r, .002), (r, h - .003), (r * .9, h), (0, h)], 28, (x, 0, .188), Z, edges={0: 1, 2: 1})
        for k in range(22): a = TAU * k / 22; p.box(Vector((x + math.cos(a) * r, math.sin(a) * r, .188 + h / 2)), (.002, .0028, h * .7), (0, 0, a), .0005)
    p.lathe([(.005, 0), (.007, .010), (.004, .016), (0, .017)], 14, (.108, 0, .202), Z); p.box((.150, 0, .200), (.050, .010, .005), (0, 0, D(-20)), .002)
    for s in (-1, 1): ring(p, (s * .156, 0, .160), Y, .011, .0022, 16, 6)
    p.use('leather', .6); S = []
    for i in range(41): t = i / 40; S.append(Vector((-.156 + .312 * t + .06 * math.sin(TAU * t), .075 * math.sin(math.pi * t) + .035 * math.sin(3 * math.pi * t), .160 - .150 * math.sin(math.pi * min(1, t * 1.0)) ** .6)))
    for i in range(40): a, b = S[i], S[i + 1]; p.tube([a, b], .0055, 6)
@thing
def tv(p):
    p.use('bench', .5); pillow(p, (0, .02, .36), (.70, .42, .50), 9, 56, 20); p.use('gpudark', .5); pillow(p, (0, .24, .37), (.46, .18, .36), 5, 30, 12)
    p.use('casepaint', .4); pillow(p, (-.075, -.185, .375), (.50, .05, .42), 8, 48, 14)
    p.use('radarglass', .5)
    def scr(u, v): a = (u - .5) * 2; b = (v - .5) * 2; sx = a * math.sqrt(1 - .16 * b * b); sy = b * math.sqrt(1 - .16 * a * a); return Vector((-.075 + sx * .225, -.212 - .034 * (1 - a * a) * (1 - b * b) ** .7 - .004, .375 + sy * .178))
    p.grid(scr, 26, 20)
    p.use('gpudark', .35); P = []
    for i in range(48):
        a = TAU * i / 48; c, s = math.cos(a), math.sin(a); k = 1 / max(abs(c), abs(s)) if max(abs(c), abs(s)) > .01 else 1; u, v = c * k, s * k; r = .16; P.append(Vector((-.075 + u * math.sqrt(1 - .16 * v * v) * .228, -.212, .375 + v * math.sqrt(1 - .16 * u * u) * .181)))
    p.tube(P, .010, 8, closed=True)
    p.use('brass', .5); p.box((.262, -.200, .375), (.110, .012, .42), None, .004); p.use('gpudark', .3)
    for k in range(12): p.box((.262, -.209, .200 + k * .0145), (.086, .005, .006), None, .001)
    p.use('enamel', .4)
    for z, r in ((.530, .034), (.445, .034), (.392, .012)):
        p.lathe([(r, 0), (r, .010), (r * .82, .024), (r * .5, .028), (0, .028)], 26, (.262, -.206, z), -Y, edges={1: 1, 2: 1}); p.use('brass', .6); p.lathe([(r * .42, 0), (r * .42, .004), (0, .005)], 16, (.262, -.234, z), -Y); p.box((.262, -.236, z + r * .55), (.004, .004, r * .7), None, .001); p.use('enamel', .4)
    p.use('bench', .6)
    for sx in (-1, 1):
        for sy in (-1, 1): p.cyl((sx * .27, sy * .13 + .02, .125), (sx * .31, sy * .16 + .02, 0), .019, .010, 12)
    p.use('gpudark', .5); p.lathe([(.05, 0), (.046, .018), (.02, .030), (0, .030)], 22, (.08, .04, .608), Z); p.use('steel', .7)
    for s, L in ((-1, .46), (1, .34)): e = Vector((.08 + s * L * .62, .05, .63 + L * .78)); b = Vector((.08, .04, .632)); p.tube([b, b.lerp(e, .5), e], [.0045, .0035, .0025], 7); p.lathe([(0, 0), (.006, .004), (.006, .008), (0, .012)], 8, e, e - b)
@thing
def helm(p):
    p.use('bench', .5); prof = [(.300, -.020), (.300, .020), (.308, .028), (.372, .028), (.380, .020), (.380, -.020), (.372, -.028), (.308, -.028)]; p.lathe(prof, 72, axis=Y, close=True, edges={1: 1, 2: .2, 3: 1, 5: 1, 7: 1}); p.use('brass', .5)
    for s in (-1, 1): p.lathe([(.326, .0275 * s), (.327, .0305 * s), (.353, .0305 * s), (.354, .0275 * s)], 72, axis=Y)
    p.lathe([(0, -.058), (.040, -.056), (.062, -.046), (.084, -.036), (.090, -.028), (.090, .028), (.084, .036), (.062, .046), (.040, .056), (0, .058)], 40, axis=Y, edges={3: 1, 5: 1})
    for k in range(8):
        a = TAU * k / 8; d = Vector((math.cos(a), 0, math.sin(a))); p.use('bench', .55)
        p.lathe([(.019, .085), (.019, .100), (.026, .110), (.018, .122), (.015, .135), (.023, .180), (.024, .215), (.016, .262), (.024, .276), (.020, .290), (.020, .385), (.026, .395), (.017, .408), (.015, .425), (.024, .470), (.023, .510), (.012, .535), (0, .540)], 16, (0, 0, 0), d, edges={2: .8, 8: .8, 11: .8})
        p.use('brass', .6)
        for s in (-1, 1): p.bolt(d * .340 + Y * .030 * s, Y * s, .0065, .004); p.bolt(polar(.072, a + .39) * 0 + Vector((math.cos(a + .39) * .073, .040 * s, math.sin(a + .39) * .073)), Y * s, .006, .005)
    p.use('rope', .5); ring(p, (0, 0, .340), X, .046, .0075, 20, 8); [ring(p, (dx, 0, .340), X, .045, .0072, 20, 8) for dx in (-.014, .014, -.028, .028)]
@thing
def bell(p):
    p.use('bronze', .5); p.lathe([(0, .435), (.060, .432), (.090, .418), (.106, .392), (.110, .350), (.118, .280), (.134, .200), (.160, .125), (.196, .062), (.218, .030), (.222, .012), (.214, 0), (.196, .004), (.178, .050), (.145, .115), (.118, .200), (.104, .290), (.094, .380), (.05, .405), (0, .410)], 64, edges={9: 1, 10: 1, 11: 1})
    for z, r in ((.345, .112), (.330, .113), (.105, .172), (.090, .180), (.075, .188)): ring(p, (0, 0, z), Z, r, .0036, 64, 6)
    p.use('iron', .5); p.lathe([(.042, .43), (.045, .45), (.026, .47), (.024, .50), (0, .50)], 20); ring(p, (0, 0, .520), Y, .032, .010, 26, 10); p.tube([(0, 0, .40), (0, 0, .22), (.006, .0, .03)], [.008, .009, .011], 10); p.lathe([(0, 0), (.022, .008), (.030, .030), (.022, .054), (0, .062)], 18, (.006, 0, -.02), Z)
    p.use('rope', .5); P = [Vector((.006 + .020 * math.sin(i * .9), .012 * math.cos(i * 1.3), -.022 - .022 * i)) for i in range(12)]; p.tube(P, .0085, 8); p.lathe([(0, 0), (.017, .004), (.020, .022), (.012, .040), (0, .044)], 14, P[-1] - Z * .03, Z)
    p.use('bench', .5); p.box((0, 0, .560), (.44, .062, .070), None, .012); p.use('iron', .4)
    for s in (-1, 1): p.box((s * .19, 0, .560), (.030, .070, .078), None, .004); p.bolt((s * .19, -.036, .575), -Y, .009, .007); p.bolt((s * .19, -.036, .545), -Y, .009, .007)
@thing
def anchor(p):
    p.use('rust', .5); H = 1.25; p.tube([(0, 0, .05), (0, 0, .40), (0, 0, .90), (0, 0, H)], [.052, .045, .038, .034], 12)
    P = [Vector((math.sin(D(a)) * .52, 0, .56 - math.cos(D(a)) * .52)) for a in range(-66, 67, 6)]; n = len(P); p.tube(P, [.026 + .030 * math.cos(math.pi * (i / (n - 1) - .5)) for i in range(n)], 12)
    for s in (-1, 1):
        tip = Vector((s * math.sin(D(66)) * .52, 0, .56 - math.cos(D(66)) * .52)); d = Vector((s * math.cos(D(66)), 0, math.sin(D(66)))); nrm = Vector((-s * math.sin(D(66)), 0, math.cos(D(66))))
        for k, (h, w) in enumerate(((-.16, .012), (-.10, .10), (-.02, .125), (.06, .085), (.15, .006))):
            row = [p._v(tip + d * h + Y * w * e + nrm * o) for e, o in ((-1, .010), (0, .032), (1, .010), (1, -.006), (0, -.012), (-1, -.006))]
            if k: [p.face((old[i], old[(i + 1) % 6], row[(i + 1) % 6], row[i]), .5) for i in range(6)]
            old = row
    p.box((0, 0, .055), (.13, .10, .10), None, .022)
    p.use('iron', .5); p.tube([(0, -.56, H - .13), (0, -.3, H - .13), (0, .3, H - .13), (0, .56, H - .13)], [.024, .030, .030, .024], 12)
    for s in (-1, 1): p.lathe([(0, -.042), (.030, -.030), (.042, 0), (.030, .030), (0, .042)], 18, (0, s * .59, H - .13), Y)
    p.lathe([(.044, -.028), (.050, -.022), (.050, .022), (.044, .028)], 18, (0, 0, H - .13), Y); ring(p, (0, 0, H + .055), X, .075, .016, 34, 10); p.use('ropewire', .5); q = Vector((0, .02, H + .13))
    for i in range(7): d = Vector((.25 * i / 6, .5, .28 - .22 * i)); d.normalize(); q2 = q + d * .078; chainlink(p, (q + q2) / 2, d, X if i % 2 else d.cross(X).normalized(), .115, .066, .0125); q = q2
@thing
def helmet(p):
    p.use('copper', .5); p.lathe([(.158, .155), (.170, .175), (.196, .240), (.205, .310), (.196, .385), (.165, .450), (.110, .495), (.05, .515), (0, .520)], 48)
    def cor(u, v): a = TAU * u; r = .165 + .165 * v ** .8; w = 1 + .22 * abs(math.cos(a)) * v; dz = .150 - .150 * v ** 1.7 - .05 * v * math.cos(a) ** 2; return Vector((r * w * math.cos(a), r * (1 - .10 * v) * math.sin(a), dz + .012))
    p.grid(cor, 56, 12); p.use('brass', .5); p.lathe([(.158, .138), (.178, .138), (.182, .144), (.182, .172), (.176, .180), (.158, .180)], 48, edges={1: 1, 3: 1})
    rim = [cor(i / 56, 1.0) for i in range(56)]; p.tube(rim, .0095, 8, closed=True)
    for i in range(12): a = (i + .5) / 12; q = cor(a, .86); p.bolt(q + Z * .004, Vector((math.cos(TAU * a) * .5, math.sin(TAU * a) * .5, 1)), .012, .014)
    for d, r in ((Vector((0, -1, .02)), .076), (Vector((-.93, -.36, .05)), .058), (Vector((.93, -.36, .05)), .058), (Vector((0, -.62, .78)), .050)):
        d.normalize(); c = Vector((0, 0, .310)) + d * (.182 if d.z < .5 else .176); p.use('brass', .55); p.lathe([(r * 1.25, -.02), (r * 1.25, .022), (r * 1.18, .034), (r * 1.02, .038), (r * .96, .030), (r * .96, .010)], 34, c, d, edges={1: 1, 2: 1, 3: 1})
        p.use('radarglass', .5); p.lathe([(r * .96, .012), (r * .5, .016), (0, .017)], 26, c, d); p.use('brass', .6); s = d.cross(Z).normalized(); u = s.cross(d).normalized()
        for k in range(8): a = TAU * k / 8; p.bolt(c + d * .034 + (s * math.cos(a) + u * math.sin(a)) * r * 1.11, d, .0065, .006)
        if d.z < .5:
            for o in (-.5, 0, .5): w = math.sqrt(1 - o * o) * r; p.tube([c + d * .036 + u * o * r - s * w, c + d * .056 + u * o * r - s * w * .6, c + d * .056 + u * o * r + s * w * .6, c + d * .036 + u * o * r + s * w], .0042, 6); p.tube([c + d * .036 + s * o * r - u * w, c + d * .060 + s * o * r - u * w * .6, c + d * .060 + s * o * r + u * w * .6, c + d * .036 + s * o * r + u * w], .0042, 6)
    p.use('brass', .5); p.cyl((.12, .16, .33), (.17, .235, .345), .024, seg=18); p.lathe([(.034, 0), (.034, .016), (.026, .020), (.026, .034), (0, .036)], 6, (.17, .235, .345), Vector((.5, .75, .1)), edges={0: 1, 1: 1}); p.cyl((-.19, -.06, .235), (-.235, -.09, .225), .018, seg=16); p.lathe([(.026, 0), (.028, .004), (.028, .016), (.022, .020), (0, .021)], 14, (-.235, -.09, .225), Vector((-.8, -.5, -.1)), edges={1: 1, 2: 1})
    for s in (-1, 1): ring(p, (s * .10, -.24, .075), Vector((0, -1, .4)), .020, .005, 18, 7)
@thing
def propeller(p):
    p.use('bronze', .5); p.lathe([(0, -.16), (.075, -.155), (.105, -.13), (.118, -.05), (.112, .06), (.088, .13), (.055, .19), (.02, .225), (0, .23)], 34, axis=-Y, edges={0: 1, 1: 1}); p.use('drumrust', .5); p.lathe([(0, .0), (.045, 0), (.045, -.02), (0, -.02)], 18, (0, .165, 0), -Y); p.use('bronze', .55)
    for k in range(4):
        A = TAU * k / 4 + .4; e = Vector((math.cos(A), 0, math.sin(A))); t = Vector((-math.sin(A), 0, math.cos(A)))
        def bl(u, v, sd):
            r = .09 + .66 * v; tw = D(62) - D(40) * v; ch = (.10 + .46 * math.sin(math.pi * min(1, v * .86 + .10)) ** .9) * (1 - .92 * max(0, (v - .80) / .20) ** 2.2); s = (u - .5) * ch + .10 * v * v
            th = (.034 * (1 - v) + .006) * math.sqrt(max(0, 1 - (2 * u - 1) ** 2)) * sd; d = t * math.cos(tw) - Y * math.sin(tw); nn = t * math.sin(tw) + Y * math.cos(tw); return e * r + d * s + nn * (th + .03 * (2 * u - 1) ** 2 * ch)
        for sd in (-1, 1): p.grid(lambda u, v: bl(u, v, sd), 14, 22, flip=sd > 0)
    for k in range(6): a = TAU * k / 6; p.bolt(Vector((math.cos(a) * .082, .150, math.sin(a) * .082)), Y, .011, .012)
@thing
def mine(p):
    R = .46; p.use('drumrust', .5); p.lathe([(0, -R)] + [(R * math.cos(D(a)), R * math.sin(D(a))) for a in range(-84, 85, 6)] + [(0, R)], 56); p.use('iron', .45); p.lathe([(R * .995, -.045), (R * 1.018, -.043), (R * 1.018, .043), (R * .995, .045)], 56, edges={0: 1, 1: 0, 2: 1})
    for k in range(28): a = TAU * k / 28; [p.rivet(polar(R * 1.016, a, z), polar(1, a), .010) for z in (-.028, .028)]
    for lat, n, o in ((90, 1, 0), (42, 5, .2), (-34, 5, .85)):
        for k in range(n):
            a = TAU * k / n + o; d = Vector((math.cos(a) * math.cos(D(lat)), math.sin(a) * math.cos(D(lat)), math.sin(D(lat)))); c = d * R * .985
            if lat == 90: c = Vector((.0, .16, R * .93)); d = Vector((0, .3, 1)).normalized()
            p.use('iron', .5); p.lathe([(.058, 0), (.058, .014), (.050, .020), (.040, .022), (.038, .034)], 20, c, d, edges={0: 1, 1: 1}); p.use('patina', .5); p.lathe([(.029, .03), (.029, .115), (.024, .132), (.012, .142), (0, .144)], 18, c, d, edges={1: .6})
            s = d.orthogonal().normalized(); u = d.cross(s); p.use('iron', .6); [p.bolt(c + d * .018 + (s * math.cos(TAU * j / 5) + u * math.sin(TAU * j / 5)) * .049, d, .0065, .005) for j in range(5)]
    p.use('iron', .5); p.lathe([(.12, .428), (.12, .446), (.10, .456), (0, .456)], 32, edges={0: 1, 1: 1})
    for k in range(8): a = TAU * k / 8; p.bolt(polar(.105, a, .448), Z, .010, .010)
    for a in (.9, 4.0): d = polar(1, a) * .80 + Z * .6; ring(p, d.normalized() * (R + .034), d.cross(Z), .036, .010, 24, 8)
    p.use('ropewire', .5); q = Vector((0, 0, -R - .005)); ring(p, q - Z * .03, X, .040, .012, 22, 8); q -= Z * .075
    for i in range(5): d = Vector((.35 * math.sin(i * 1.1), .28 * math.cos(i * 1.7), -1)).normalized(); q2 = q + d * .076; chainlink(p, (q + q2) / 2, d, Y if i % 2 else d.cross(Y).normalized(), .112, .064, .012); q = q2
@thing
def engine(p):
    p.use('patina', .45); p.box((0, 0, .30), (1.10, .34, .34), None, .018); p.box((0, 0, .11), (1.16, .42, .07), None, .012); p.use('patina', .6); p.lathe([(0, -.55), (.17, -.55), (.19, -.53), (.19, .53), (.17, .55), (0, .55)], 28, (0, 0, .17), X, edges={1: 1, 3: 1})
    for k in range(4):
        x = -.40 + k * .265; p.use('patina', .4); p.box((x, 0, .535), (.225, .30, .14), None, .014); p.use('casepaint', .4); p.box((x, 0, .625), (.19, .20, .055), None, .020); p.use('steel', .6); [p.bolt((x + sx * .085, sy * .125, .605), Z, .014, .020) for sx in (-1, 1) for sy in (-1, 1)]; p.lathe([(.016, 0), (.018, .012), (.010, .020), (.010, .034), (0, .036)], 8, (x, 0, .652), Z)
        p.use('drumrust', .5); p.tube([(x, -.15, .55), (x, -.21, .56), (x, -.25, .60), (x, -.255, .66)], .034, 14); p.lathe([(.050, 0), (.050, .014)], 16, (x, -.152, .55), -Y); p.use('copperpipe', .5); p.tube([(x, .10, .655), (x, .17, .67), (x + .03, .215, .60), (x + .03, .215, .46)], .0075, 8); p.use('iron', .5); p.lathe([(.075, 0), (.075, .012), (.066, .018), (0, .018)], 24, (x, -.172, .29), -Y, edges={0: 1, 1: 1}); [p.bolt((x + .062 * math.cos(TAU * j / 6), -.186, .29 + .062 * math.sin(TAU * j / 6)), -Y, .007, .006) for j in range(6)]
    p.use('drumrust', .5); p.tube([(-.50, -.255, .69), (-.1, -.255, .69), (.42, -.255, .69), (.56, -.255, .70), (.62, -.255, .78), (.62, -.255, .92)], .052, 18); p.lathe([(.075, 0), (.075, .018)], 20, (.62, -.255, .905), Z); p.use('iron', .5); p.lathe([(.30, -.045), (.32, -.040), (.32, .040), (.30, .045), (.25, .030), (.09, .024), (.07, .06), (0, .06), (0, -.06), (.07, -.06), (.09, -.024), (.25, -.030)], 56, (-.655, 0, .30), X, close=True, edges={0: 1, 1: 0, 2: 1})
    kit.gear(p, (-.605, 0, .30), X, .305, .022, 72, .20, tone=.5); p.use('brass', .5); p.cyl((-.2, .17, .36), (-.2, .30, .36), .045, seg=20); p.lathe([(.060, 0), (.060, .02), (.030, .03), (.030, .06), (0, .06)], 20, (-.2, .30, .36), Y, edges={0: 1, 1: 1}); p.cyl((.15, .235, .24), (.15, .235, .46), .060, seg=22); p.lathe([(.068, 0), (.068, .018), (.03, .034), (0, .034)], 22, (.15, .235, .46), Z, edges={0: 1, 1: 1}); p.use('iron', .4); p.cyl((.40, .19, .22), (.40, .19, .46), .052, seg=20); p.box((.40, .19, .47), (.13, .11, .02), None, .005)
    p.use('steel', .6); p.cyl((.54, 0, .20), (.72, 0, .20), .045, seg=20); p.lathe([(.10, 0), (.10, .028), (.05, .03)], 26, (.70, 0, .20), X, edges={0: 1, 1: 1}); [p.bolt((.73, .078 * math.cos(TAU * j / 6), .20 + .078 * math.sin(TAU * j / 6)), X, .011, .012) for j in range(6)]
    p.use('rubber', .5); P = [Vector((.60, .20 * math.cos(TAU * i / 40) * (1.1 if math.sin(TAU * i / 40) < 0 else .55), .36 + .20 * math.sin(TAU * i / 40))) for i in range(40)]; p.tube(P, .011, 6, closed=True); p.use('brass', .6); p.box((.18, -.182, .42), (.13, .006, .07), None, .002); p.use('ropewire', .4); [ring(p, (sx * .42, 0, .70), X, .030, .009, 20, 8) for sx in (-1, 1)]
@thing
def boat(p):
    L, W, H = 2.7, 1.02, .46; prf = lambda t: max(0, 1 - abs(2 * t - 1) ** 2.6) ** .75
    def hull(u, v, off=0.0):
        t = u; b = prf(t) * (W / 2) + .012; a = v * math.pi / 2; s = math.sin(a) ** .8; sheer = .16 * (2 * t - 1) ** 2; keel = .10 * abs(2 * t - 1) ** 5
        y = (b - off) * s; z = keel + (H + sheer - keel) * (1 - math.cos(a) ** 1.25) + off * .6 * (1 - s); return Vector(((t - .5) * L * (1 + .035 * v), y, z))
    N = 8
    for sd in (-1, 1):
        for k in range(N):      # доски внахлёст
            p.use('hullpaint' if k > 3 else 'floatred', .4 + .03 * (k * 7 % 5))
            f = lambda u, v, k=k: (lambda q: Vector((q.x, sd * (q.y + .012 * (1 - v)), q.z)))(hull(u, (k + v) / N))
            p.grid(f, 34, 1, flip=sd > 0); q = [p._v(f(i / 34, 0)) for i in range(35)]; q2 = [p._v((lambda w: Vector((w.x, sd * w.y, w.z + .001)))(hull(i / 34, k / N))) for i in range(35)]; [p.face((q[i], q[i + 1], q2[i + 1], q2[i]), .9) for i in range(34)]
        p.use('planks', .4); p.grid(lambda u, v: (lambda q: Vector((q.x * .985, sd * q.y, q.z)))(hull(u, v, .024)), 34, 10, flip=sd < 0)
        p.use('bench', .5); p.tube([(lambda q: Vector((q.x, sd * (q.y + .002), q.z)))(hull(i / 34, 1.0)) for i in range(35)], .026, 8)
        for i in range(3, 32, 4): p.tube([(lambda q: Vector((q.x * .98, sd * q.y, q.z)))(hull(i / 34, j / 8, .032)) for j in range(9)], .012, 6)
        p.use('rope', .5); P = []
        for i in range(49): t = .08 + .84 * i / 48; q = hull(t, .93); P.append(Vector((q.x, sd * (q.y + .022), q.z - .085 * abs(math.sin(math.pi * i / 8)))))
        p.tube(P, .011, 7); p.use('brass', .5); [ring(p, P[i], X, .018, .005, 12, 6) for i in range(0, 49, 8)]
    p.use('bench', .5); p.tube([hull(i / 24, 0) - Z * .018 for i in range(25)], .024, 8)
    for x in (-.62, .05, .70): t = x / L + .5; w = prf(t) * W - .06; p.box((x, 0, .315), (.20, w, .028), None, .006)
    p.use('planks', .5)
    for y in (-.17, 0, .17): p.box((0, y, .085), (1.7, .13, .016), None, .004)
    for s in (-1, 1):
        a = Vector((-1.0, s * .13, .345)); b = Vector((.95, s * .20, .350)); p.use('planks', .55); p.cyl(a, b, .020, .024, 12); d = (b - a).normalized(); pts = [(-.02, 0), (.05, .034), (.24, .052), (.40, .046), (.42, .02), (.42, -.02), (.40, -.046), (.24, -.052), (.05, -.034)]
        rows = [[p._v(a - d * u + Y * w + Z * z) for u, w in pts] for z in (-.008, .008)]; p.face(rows[0][::-1]); p.face(rows[1]); [p.face((rows[0][i], rows[0][(i + 1) % 9], rows[1][(i + 1) % 9], rows[1][i]), .8) for i in range(9)]
        p.use('iron', .5); [ring(p, (x, s * (prf(x / L + .5) * W / 2 - .005), .52), X, .028, .007, 16, 6, a0=math.pi * .9, a1=TAU * 1.05) for x in (-.25, .40)]
    p.use('rope', .5); [ring(p, (1.02, .02, .22 + .02 * k), Z, .085 + .008 * (k % 2), .013, 26, 7) for k in range(4)]

# --- Детали оружия, крупнее настоящих
@thing
def p_spring_s(p):
    p.use('steel', .6); coil(p, (0, 0, .03), (0, 0, .30), .085, .016, 5, 10); p.use('drumrust', .5); [p.lathe([(.04, 0), (.112, 0), (.118, .006), (.118, .022), (.110, .028), (.04, .028)], 36, (0, 0, z), Z, close=True, edges={1: 1, 3: 1}) for z in (0, .30)]; p.use('brass', .5); p.cyl((0, 0, -.02), (0, 0, .36), .020, seg=16); p.lathe([(.036, 0), (.036, .018), (.02, .026)], 6, (0, 0, .328), Z, edges={0: 1, 1: 1})
@thing
def p_spring_l(p):
    p.use('steel', .55); coil(p, (-.36, 0, .07), (.36, 0, .07), .058, .0095, 17, 8); p.use('brass', .5); p.cyl((-.43, 0, .07), (.43, 0, .07), .014, seg=14); [p.lathe([(.02, 0), (.064, 0), (.070, .005), (.070, .018), (.062, .024), (.02, .024)], 30, (s * .375, 0, .07), X * s, close=True, edges={1: 1, 3: 1}) for s in (-1, 1)]; p.use('drumrust', .5); [p.lathe([(.026, 0), (.026, .018), (.012, .024), (0, .024)], 6, (s * .41, 0, .07), X * s, edges={0: 1, 1: 1}) for s in (-1, 1)]
def shaft(p, y0, y1, r, z=.08): p.cyl((y0, 0, z), (y1, 0, z), r, seg=18)
@thing
def p_claw(p):
    p.use('steel', .5); shaft(p, -.30, .06, .022); p.use('drumrust', .5); p.lathe([(.022, 0), (.052, .01), (.060, .03), (.060, .075), (.045, .095), (0, .10)], 28, (.0, 0, .08), X, edges={1: 1, 3: 1}); p.use('brass', .5); p.lathe([(.024, 0), (.034, .003), (.034, .03), (.024, .034)], 22, (-.09, 0, .08), X)
    for k in range(4):
        a = TAU * k / 4 + .785; d = Vector((0, math.cos(a), math.sin(a))); p.use('steel', .6); c = Vector((.05, 0, .08)); P = [c + d * .045, c + d * .120 + X * .03, c + d * .175 + X * .10, c + d * .180 + X * .19, c + d * .140 + X * .27, c + d * .095 + X * .315]; Q = []
        for i in range(26): t = i / 25 * 5; j = min(4, int(t)); f = t - j; p0, p1, p2, p3 = P[max(j - 1, 0)], P[j], P[j + 1], P[min(j + 2, 5)]; Q.append(p1 + .5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0))))
        p.tube(Q, [.020 * (1 - .8 * (i / 25) ** 2.2) + .001 for i in range(26)], 8); p.box(c + d * .165 + X * .16, (.012, .012, .012), None, .003); p.tube([Q[-5], Q[-5] + d * .03 - X * .05], [.010, .001], 6); p.use('brass', .6); p.cyl(c + d * .050 + d.cross(X) * .022, c + d * .050 - d.cross(X) * .022, .010, seg=12)
@thing
def p_piston(p):
    p.use('steel', .55); c = Vector((.12, 0, .11)); p.lathe([(0, .13), (.095, .13), (.103, .122), (.103, .105), (.096, .103), (.096, .092), (.103, .090), (.103, .074), (.096, .072), (.096, .061), (.103, .059), (.103, .043), (.096, .041), (.096, .030), (.103, .028), (.103, -.09), (.097, -.098), (.08, -.098), (.08, 0), (0, 0)], 48, c, X, edges={1: 1, 2: 1, 5: 1, 6: 1, 9: 1, 10: 1, 13: 1, 15: 1})
    p.use('iron', .5); p.box((-.06, 0, .11), (.26, .030, .058), None, .008); p.box((-.06, .018, .11), (.22, .008, .030), None, .003); p.box((-.06, -.018, .11), (.22, .008, .030), None, .003); p.lathe([(.040, -.026), (.070, -.026), (.076, -.020), (.076, .020), (.070, .026), (.040, .026)], 32, (-.23, 0, .11), Y, close=True, edges={1: 1, 3: 1}); p.use('brass', .6); p.lathe([(.032, -.028), (.041, -.028), (.041, .028), (.032, .028)], 28, (-.23, 0, .11), Y, close=True, edges={0: 1, 2: 1}); p.use('steel', .7); p.cyl((.07, -.106, .11), (.07, .106, .11), .024, seg=18); [p.bolt((-.280, 0, .11 + s * .05), -X, .012, .016) for s in (-1, 1)]
@thing
def p_edge(p):
    p.use('steel', .6); shaft(p, -.34, .0, .020); p.use('brass', .5); p.lathe([(.022, 0), (.036, .004), (.036, .05), (.026, .06)], 20, (-.03, 0, .08), X, edges={0: 1, 1: 1}); p.use('steel', .75); c = Vector((0, 0, .08))
    rows = []
    for x, r in ((.02, .024), (.06, .058), (.12, .050), (.30, .020), (.40, .001)): rows.append([p._v(c + X * x + (Y * math.cos(TAU * k / 6 + (.52 if x == .06 else 0) * 0) + Z * math.sin(TAU * k / 6)) * (r if k % 2 == 0 else r * .55)) for k in range(6)])
    for a, b in zip(rows, rows[1:]): [p.face((a[k], a[(k + 1) % 6], b[(k + 1) % 6], b[k]), .9) for k in range(6)]
    p.face(rows[0][::-1], .5); p.use('ropewire', .5); [ring(p, (-.31 + .007 * k, 0, .08), X, .0225, .004, 18, 6) for k in range(5)]
@thing
def p_striker(p):
    p.use('steel', .65); c = Vector((0, 0, .06)); p.lathe([(0, -.26), (.030, -.26), (.034, -.254), (.034, -.20), (.026, -.19), (.020, -.17), (.020, -.02), (.028, 0), (.028, .03), (.016, .045), (.013, .20), (.006, .225), (.005, .262), (0, .266)], 26, c, X, edges={1: 1, 2: 1, 3: .7, 6: .7, 7: 1}); p.use('gpudark', .3)
    for x in (-.14, -.10, -.06): [p.lathe([(.0085, 0), (.0085, .003), (0, .003)], 14, c + X * x + d * .0185, d) for d in (Y, -Y, Z)]
    p.use('steel', .6); coil(p, (.045, 0, .06), (.17, 0, .06), .024, .0038, 8, 7); p.use('brass', .6); p.box((-.225, 0, .098), (.05, .018, .032), None, .004); p.lathe([(.013, -.02), (.024, -.018), (.024, .018), (.013, .02)], 20, c - X * .29, Y, close=True, edges={0: 1, 2: 1})
@thing
def p_drum(p):
    p.use('casepaint', .5)
    for s in (-1, 1):
        c = Vector((0, s * .10, .17)); p.lathe([(.150, -.007), (.166, -.007), (.170, -.002), (.170, .002), (.166, .007), (.150, .007)], 56, c, Y, close=True, edges={1: 1, 3: 1}); p.lathe([(.022, -.012), (.044, -.012), (.044, .012), (.022, .012)], 26, c, Y, close=True, edges={0: 1, 2: 1})
        for k in range(6): a = TAU * k / 6; d = Vector((math.cos(a), 0, math.sin(a))); p.box(c + d * .098, (.115, .009, .020), (0, -a, 0), .003)
    p.use('steel', .6); p.cyl((0, -.15, .17), (0, .15, .17), .016, seg=16); p.use('ropewire', .5); P = []
    for i in range(16 * 18): t = i / 18; P.append(Vector((.112 * math.cos(TAU * t), -.085 + .170 * (t / 16), .17 + .112 * math.sin(TAU * t))))
    p.tube(P, .0055, 6); p.use('drumrust', .5); p.cyl((0, -.092, .17), (0, .092, .17), .105, seg=36, caps=False); P = [P[-1] + Vector((.0, 0, 0)), P[-1] + Vector((.05, .0, -.06)), P[-1] + Vector((.13, .02, -.118)), P[-1] + Vector((.24, .05, -.150))]; p.use('ropewire', .5); p.tube(P, .0055, 6)
@thing
def p_choke(p):
    c = Vector((-.30, 0, .08)); p.use('blackpaint', .5); p.lathe([(.030, 0), (.052, 0), (.056, .005), (.056, .09), (.046, .105), (.042, .12), (.042, .52), (.052, .535), (.058, .56), (.058, .60), (.052, .606), (.034, .606), (.030, .59)], 40, c, X, close=True, edges={1: 1, 3: 1, 6: .7, 8: 1, 10: 1}); p.use('engrave', .3)
    for j in range(7):
        for k in range(6): a = TAU * k / 6 + j * .52; d = Vector((0, math.cos(a), math.sin(a))); p.lathe([(.0095, 0), (.0095, .0012), (0, .0012)], 14, c + X * (.16 + j * .052) + d * .0412, d)
    p.use('steel', .6); [ring(p, c + X * x, X, .0565, .003, 40, 6) for x in (.015, .030, .045, .060, .075)]; p.use('brass', .6); p.box(c + Vector((.57, 0, .066)), (.030, .010, .020), None, .003); p.bolt(c + Vector((.05, 0, .056)), Z, .009, .010)
@thing
def p_strap(p):
    p.use('leather', .5); w = .048
    def path(t):
        a = TAU * 2.6 * t; r = .085 + .070 * t; return Vector((r * math.cos(a), 0, .165 + r * math.sin(a)))
    N = 90; P = [path(i / N) for i in range(N + 1)]; e = P[-1]; d = (P[-1] - P[-2]).normalized(); P += [e + d * .03 * k - Z * .0035 * k * k for k in range(1, 9)]; rows = []
    for i, q in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); n = Vector((t.z, 0, -t.x)); rows.append([p._v(q + Y * y + n * z) for y, z in ((-w, -.003), (-w * .96, .004), (w * .96, .004), (w, -.003), (w * .9, -.005), (-w * .9, -.005))])
    for i in range(len(rows) - 1): [p.face((rows[i][k], rows[i][(k + 1) % 6], rows[i + 1][(k + 1) % 6], rows[i + 1][k]), .8 if k in (0, 2) else 0) for k in range(6)]
    p.face(rows[0][::-1]); p.face(rows[-1]); p.use('brass', .6); q = P[-1]; ring(p, q + Vector((.012, 0, -.004)), Vector((.2, 0, 1)), .056, .0065, 4 * 6, 8, .62); p.tube([q + Vector((-.02, 0, 0)), q + Vector((.055, 0, 0))], .004, 6)
    for i in range(8, N, 9): [p.rivet(P[i] + Y * s * w * .72 + (P[i] - Vector((0, 0, .165))).normalized() * .004, P[i] - Vector((0, 0, .165)), .0055) for s in (-1, 1)]
@thing
def p_magnet(p):
    p.use('steel', .5); shaft(p, -.32, -.02, .021, .10); p.use('drumrust', .5); p.lathe([(.022, 0), (.05, .004), (.05, .05), (.03, .06)], 24, (-.05, 0, .10), X, edges={1: 1, 2: 1})
    def pr(P, mat):
        p.use(mat, .5); rows = []
        for i, q in enumerate(P):
            t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized(); n = t.cross(Z).normalized(); rows.append([p._v(q + n * a + Z * b) for a, b in ((-.034, -.026), (-.028, -.032), (.028, -.032), (.034, -.026), (.034, .026), (.028, .032), (-.028, .032), (-.034, .026))])
        for a, b in zip(rows, rows[1:]): [p.face((a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k]), .8 if k % 2 == 0 else 0) for k in range(8)]
        p.face(rows[0][::-1], .3); p.face(rows[-1], .3)
    arc = [Vector((.115 - .115 * math.sin(math.pi * i / 20), -.115 * math.cos(math.pi * i / 20), .10)) for i in range(21)]; pr([arc[0] + X * .12] + arc + [arc[-1] + X * .12], 'floatred')
    for s in (-1, 1): pr([Vector((.232, s * .115, .10)), Vector((.31, s * .115, .10))], 'steel')
    p.use('steel', .6)
    for q, a in (((.315, .10, .115), .5), ((.315, -.13, .10), 1.9), ((.316, .13, .09), 1.1), ((.315, -.10, .115), .2)): d = Vector((.12, math.cos(a), math.sin(a))); p.cyl(Vector(q) - d * .028, Vector(q) + d * .028, .005, seg=8); p.lathe([(.011, 0), (.011, .005), (0, .006)], 6, Vector(q) + d * .028, d)
@thing
def p_feeder(p):
    p.use('steel', .55); P = []; c = .10
    for i in range(12 * 12 + 1): t = i / 12; a = TAU * t; k = lambda v: math.copysign(abs(v) ** .45, v); P.append(Vector((.105 * k(math.cos(a)), .038 * k(math.sin(a)), .035 + .30 * t / 12)))
    p.tube(P, .0052, 7); p.use('drumrust', .5); p.box((0, 0, .015), (.27, .10, .020), None, .006); p.box((0, 0, .026), (.21, .06, .010), None, .003); p.use('brass', .55); p.box((0, 0, .350), (.25, .088, .016), (0, D(-7), 0), .005); p.box((-.02, .012, .368), (.20, .022, .016), (0, D(-7), 0), .005); p.use('steel', .7); [p.box((0, s * .046, .335), (.20, .005, .045), (0, D(-7), 0), .002) for s in (-1, 1)]
@thing
def p_brake(p):
    c = Vector((-.20, 0, .09)); p.use('blackpaint', .5); p.lathe([(.030, 0), (.046, 0), (.050, .005), (.050, .08), (.044, .088), (.044, .10)], 36, c, X, edges={1: 1, 3: 1})
    for k in range(4): x = .10 + k * .078; p.use('blackpaint', .45 + .05 * k); p.lathe([(.026, 0), (.066, 0), (.074, .006), (.074, .024), (.066, .032), (.026, .032)], 40, c + X * x, X, close=True, edges={1: 1, 3: 1}); p.use('steel', .5); [p.box(c + X * (x + .055) + Vector((0, math.cos(TAU * j / 4) * .048, math.sin(TAU * j / 4) * .048)), (.050, .020, .020), (TAU * j / 4, 0, 0), .004) for j in range(4)]
    p.use('gpudark', .4); p.lathe([(.030, .02), (.030, .38)], 28, c, X); p.use('steel', .6); p.bolt(c + Vector((.04, 0, .050)), Z, .011, .012); p.bolt(c + Vector((.04, -.050, 0)), -Y, .011, .012)
@thing
def p_bone(p):
    p.use('bone', .5); N = 40; rng = random.Random(4); P = [Vector((-.38 + .80 * i / N, .020 * math.sin(i * .16), .09 + .014 * math.sin(i * .11 + 1))) for i in range(N + 1)]; p.tube(P, [.030 + .010 * math.cos(i / N * 9) * (1 - i / N) - .022 * max(0, (i / N - .72) / .28) ** 1.3 + (.012 if i < 3 else 0) - (.0055 if i == N else 0) for i in range(N + 1)], 14)
    for i, s in ((22, 1), (26, -1), (29, 1), (32, -1), (35, 1)): q = P[i]; b = q + Y * s * .012; p.tube([b + X * .02, b + Y * s * .030 - X * .015, b + Y * s * .058 - X * .070], [.017, .012, .001], 8)
    p.use('rope', .5); [ring(p, P[k // 2 + 3] + X * (.010 * (k % 2)), X, .036, .0056, 20, 6) for k in range(12)]; p.tube([P[8] - Z * .03, P[8] + Vector((-.05, .05, -.07)), P[8] + Vector((-.14, .07, -.08)), P[8] + Vector((-.24, .03, -.082))], .0056, 6); p.use('engrave', .3); [p.tube([P[i] + Vector((0, -.022, .018)), P[i] + Vector((.005, 0, .0305)), P[i] + Vector((0, .022, .018))], .0014, 5) for i in range(12, 20)]
@thing
def p_weight(p):
    p.use('brass', .55); c = Vector((0, 0, .13)); p.lathe([(0, -.15), (.055, -.15), (.095, -.135), (.112, -.10), (.112, -.055), (.104, -.050), (.104, -.035), (.112, -.030), (.112, .055), (.104, .060), (.104, .075), (.112, .08), (.112, .11), (.095, .14), (.055, .152), (0, .152)], 52, c, X, edges={1: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1, 9: 1, 10: 1, 13: 1}); p.use('steel', .6); shaft(p, -.26, .26, .018, .13); p.use('iron', .5); p.box((.21, 0, .13), (.034, .10, .10), None, .008); p.box((.21, 0, .055), (.034, .05, .07), None, .006); [p.bolt((.21 - .018, s * .036, .165), -X, .010, .012) for s in (-1, 1)]; p.use('engrave', .3)
    for k in range(5): p.box((-.05 + .025 * k, -.112, .13), (.002, .003, .03 if k % 2 else .05), None, .0005)
@thing
def p_twin(p):
    for s in (-1, 1):
        p.use('blackpaint', .5); a = D(8) * s; p.box((s * .062, 0, .17), (.092, .150, .30), (0, a, 0), .008); p.box((s * .062, -.0, .17), (.098, .020, .26), (0, a, 0), .004); p.box((s * .040, 0, .012), (.104, .166, .020), (0, a, 0), .005); p.use('steel', .5); [p.box((s * .062, y, .17), (.0965, .012, .22), (0, a, 0), .003) for y in (-.045, .045)]
        for k in range(3):
            q = Vector((s * .084 + (.012 if k % 2 else -.012), .0, .300 + k * .021)); p.use('brass', .7); p.lathe([(0, 0), (.0135, 0), (.0135, .004), (.0110, .007), (.0125, .011), (.0125, .095), (.0085, .108), (.0085, .118)], 16, q + Y * .072, -Y, edges={0: 1, 1: 1}); p.use('steel', .6); p.lathe([(.0080, .116), (.0070, .135), (.004, .150), (0, .156)], 14, q + Y * .072, -Y)
    p.use('steel', .55); [p.box((0, -.080 * s, z), (.20, .010, .026), None, .004) for z in (.10, .24) for s in (-1, 1)]; [p.bolt((x, -.086, z), -Y, .009, .008) for x in (-.07, .07) for z in (.10, .24)]

if __name__ == '__main__':
    names = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for n in names or list(MAKE): one(n, MAKE[n])
