"""Рыбы и морская живность: тело по сечениям, лучевые плавники, раскраска по точкам. Длина модели 1, голова к -X, верх +Z.
Цвет вершины хранится корнем из линейного, A: 0-0.45 чешуя, 0.55 плавник, 0.75 гладкая кожа, 1 глаз."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import *
from mathutils import noise as mn
rnd = random.Random(5)
def hx(s): return np.array([((int(s[i:i + 2], 16) / 255) ** 2.2) for i in (1, 3, 5)])
def mix(a, b, k): k = min(1, max(0, k)); return a * (1 - k) + b * k
def ss(a, b, x): k = min(1, max(0, (x - a) / (b - a))) if a != b else float(x > a); return k * k * (3 - 2 * k)
def nz(p, s): return mn.noise(Vector(p) * s)
def curve(rows, t):
    """Плавная кривая через точки (t, значения...)."""
    i = 0
    while i < len(rows) - 2 and rows[i + 1][0] < t: i += 1
    a, b = rows[i], rows[i + 1]; h = b[0] - a[0]; k = min(1, max(0, (t - a[0]) / h)); p = rows[i - 1] if i else a; n = rows[i + 2] if i + 2 < len(rows) else b; o = []
    for c in range(1, len(a)):
        m0 = (b[c] - p[c]) / max(b[0] - p[0], 1e-6) * h; m1 = (n[c] - a[c]) / max(n[0] - a[0], 1e-6) * h
        if i == 0: m0 = (b[c] - a[c]) * 1.6
        o.append((2 * k ** 3 - 3 * k * k + 1) * a[c] + (k ** 3 - 2 * k * k + k) * m0 + (-2 * k ** 3 + 3 * k * k) * b[c] + (k ** 3 - k * k) * m1)
    return o

class Fish(Part):
    def __init__(s, name): super().__init__(name); s.use('fishskin', .5); s.c = {}; s.col = (np.array([.2, .2, .2]), .3)
    def _v(s, p): i = super()._v(p); s.c[i] = s.col; return i
    def paint(s, rng, fn):
        for i in rng: s.c[i] = fn(s.v[i])
    def flat(s, rgb, a=.75): s.col = (np.array(rgb), a); return s

def finish(p, name, rays=20):
    p.build(angle=60); bake(rays=rays, dist=.10); me = bpy.data.objects[name].data; at = me.color_attributes['Col']; n = len(me.loops); li = np.empty(n, np.int32); me.loops.foreach_get('vertex_index', li)
    col = np.empty((n, 4), np.float32); at.data.foreach_get('color', col.ravel()) if False else None; buf = np.empty(n * 4, np.float32); at.data.foreach_get('color', buf); ao = buf.reshape(n, 4)[:, 0]
    rgb = np.array([np.clip(p.c[i][0], 0, 1) for i in range(len(p.v))], np.float32); al = np.array([p.c[i][1] for i in range(len(p.v))], np.float32)
    col[:, :3] = np.sqrt(rgb[li] * (.35 + .65 * ao[:, None])); col[:, 3] = al[li]; at.data.foreach_set('color', col.ravel()); export(f'assets/models/fish/{name}.glb')

def body(p, rows, bl, color, seg=30, n=62, pw=2.15, bend=None, gill=None, mouth=None):
    """rows: (t, верх, низ, полуширина). bl: доля длины без хвостового плавника. color(t, v, p): v от -1 живот до 1 спина."""
    R = []; T = []
    for i in range(n + 1):
        t = (i / n) ** 1.35; up, dn, w = curve(rows, t); up, dn, w = max(up, .0008), max(dn, .0008), max(w, .0008); T.append(t); x = -.5 + bl * t; r = []; zc = bend(t) if bend else 0
        if gill:
            g = (t - gill) / .012
            if -1 < g < 0: up *= 1.0; w *= 1 + .06 * (1 + g); dn *= 1 + .03 * (1 + g)
        for k in range(seg):
            a = TAU * k / seg; ca, sa = math.cos(a), math.sin(a); y = math.copysign(abs(ca) ** (2 / pw), ca) * w; z = zc + math.copysign(abs(sa) ** (2 / pw), sa) * (up if sa > 0 else dn)
            if mouth and t < mouth[0]:      # разрез рта: губы расходятся от щели
                d = (z - zc - mouth[1]) / .012; k2 = (1 - t / mouth[0])
                if abs(d) < 1.6: z += math.copysign(.0045 * k2, d + 1e-6); y *= 1 - .10 * k2 * (1 - abs(d) / 1.6)
            v = p._v((x, y, z)); p.c[v] = color(t, sa, p.v[v]); r.append(v)
        R.append(r)
    for A, B in zip(R, R[1:]):
        for k in range(seg): j = (k + 1) % seg; p.face((A[k], A[j], B[j], B[k]))
    p.face(R[0]); p.face(R[-1][::-1])
    if mouth:
        dark = hx('#1a1210'); m = mouth
        for sd in (-1, 1):
            pts = []
            for i in range(8): t = .004 + m[0] * i / 7; up, dn, w = curve(rows, t); zc = bend(t) if bend else 0; pts.append((-.5 + bl * t, sd * w * .985 * math.sqrt(max(0, 1 - (m[1] / max(up if m[1] > 0 else dn, abs(m[1]) + 1e-4)) ** 2)), zc + m[1]))
            p.flat(dark, .75).tube(pts, .0016, 5)
    return rows

def fin(p, base, tips, ray, col, col2=None, nv=7, a=.55, ragged=.04, wave=0.0):
    """Плавник: base и tips две ломаные функции u -> точка, ray лучей."""
    nu = ray * 2; I = []; col2 = col if col2 is None else col2; r = random.Random(ray * 7 + int(abs(base(0)[0]) * 999))
    j_ = [1 - ragged * (0 if i % 2 == 0 else 1) - ragged * r.random() for i in range(nu + 1)]
    for i in range(nu + 1):
        u = i / nu; A, B = Vector(base(u)), Vector(tips(u)); B = A + (B - A) * j_[i]; row = []
        d = (B - A); side = Vector((0, 1, 0)) if abs(d.normalized().y) < .8 else Vector((0, 0, 1))
        for k in range(nv + 1):
            v = k / nv; q = A + d * v + side * (.0010 * (1 if i % 2 == 0 else -1) * (1 - v) + wave * math.sin(u * 9 + v * 2) * v); c = mix(np.array(col), np.array(col2), v) * (1.12 if i % 2 == 0 else .82); row.append(p._v(q)); p.c[row[-1]] = (c, a)
        I.append(row)
    for i in range(nu):
        for k in range(nv): p.face((I[i][k], I[i + 1][k], I[i + 1][k + 1], I[i][k + 1]))

def poly(pts):
    """Ломаная как функция 0..1, сглаженная."""
    n = len(pts) - 1
    def f(u):
        rows = [(i / n, *pts[i]) for i in range(n + 1)]; return tuple(curve(rows, u)) if n > 1 else tuple(np.array(pts[0]) * (1 - u) + np.array(pts[1]) * u)
    return f

def top(rows, bl, t, side=1, bend=None, sink=.006):
    up, dn, w = curve(rows, t); zc = bend(t) if bend else 0; return (-.5 + bl * t, 0, zc + (up - sink if side > 0 else -dn + sink))
def dorsal(p, rows, bl, t0, t1, hs, col, col2=None, ray=14, side=1, lean=.35, bend=None, **kw):
    """Плавник на спине (side 1) или под брюхом (-1). hs высоты вдоль плавника, lean наклон назад."""
    H = poly([(h, 0, 0) for h in hs]); L = (t1 - t0) * bl
    def b(u): return top(rows, bl, t0 + (t1 - t0) * u, side, bend)
    def e(u): x, _, z = b(u); h = max(H(u)[0], .001); return (x + h * lean, 0, z + side * h)
    fin(p, b, e, ray, col, col2, **kw)
def caudal(p, x, h, pts, col, col2=None, ray=18, zc=0.0, **kw):
    """Хвост: pts (доля высоты -1..1, длина назад) сверху вниз."""
    P = poly([(l, 0, k) for k, l in pts]); fin(p, lambda u: (x - .012, 0, zc + h * (1 - 2 * u)), lambda u: (x + P(u)[0], 0, zc + P(u)[2]), ray, col, col2, **kw)
def paired(p, x, y, z, L, wd, back, down, out, col, col2=None, ray=9, tip=.5, **kw):
    """Парные плавники: корень в (x, ±y, z), длина L, ширина основания wd, направление назад, вниз, в сторону."""
    for sd in (-1, 1):
        d = Vector((back, sd * out, -down)).normalized(); n = Vector((.25, 0, -1)) if down < .6 else Vector((1, 0, 0))
        fin(p, lambda u: Vector((x, sd * y, z)) + n * wd * (u - .5), lambda u: Vector((x, sd * y, z)) + n * wd * (u - .5) * 1.7 + d * L * (1 - tip * abs(u - .25) ** 1.2 * 1.6), ray, col, col2, **kw)
def eye(p, x, y, z, r, iris='#b0a060', both=True, n=None, pupil=.60):
    for sd in ((-1, 1) if both else (1,)):
        c = Vector((x, sd * y, z)); ax = Vector(n) if n else Vector((-.12, sd, .10)); ax.normalize(); q = Vector((0, 0, 1)).rotation_difference(ax)
        for r0, r1, z0, z1, cc in ((1.10, .94, -.30, .16, '#3a352e'), (.94, pupil, .16, .46, iris), (pupil, 0, .46, .60, '#050505')):
            p.flat(hx(cc) * (.30 if cc == iris else 1), 1.0 if cc != '#201c18' else .75); p.lathe([(r * (r0 + (r1 - r0) * i / 3), r * (z0 + (z1 - z0) * (i / 3) ** .8)) for i in range(4)], 18, c, ax)
def barbel(p, a, b, r, col): m = (Vector(a) + Vector(b)) / 2 + Vector((-.01, 0, .004)); p.flat(col).tube([a, m, b], [r, r * .8, r * .3], 6)
def shade(back, side, belly, lo=-.35, hi=.45, extra=None, a=.3):
    b, s, w = hx(back), hx(side), hx(belly)
    def f(t, v, q):
        c = mix(mix(w, s, ss(lo - .35, lo + .3, v)), b, ss(hi - .35, hi + .35, v)) * (.86 + .28 * (.5 + nz(q, 23))); c = mix(c, c * .55, ss(.02, 0, t))
        return (extra(t, v, q, c) if extra else c, a)
    return f
def start(name): reset(); kit.PARTS.clear(); return Fish(name)
only = [a for a in sys.argv[sys.argv.index('--') + 1:]] if '--' in sys.argv else []
MAKE = {}
def species(f): MAKE[f.__name__] = f; return f

@species
def herring(p):
    R = [(0, .006, .008, .004), (.06, .036, .034, .020), (.2, .068, .078, .036), (.42, .078, .100, .040), (.7, .054, .070, .028), (.92, .024, .026, .011), (1, .024, .024, .007)]; B = .84
    body(p, R, B, shade('#2c4650', '#a9aeb0', '#d3d2cc', -.5, .55), gill=.21, mouth=(.055, -.004)); f = hx('#6d716c'); eye(p, -.446, .0190, .012, .0165, '#c9c6b8')
    dorsal(p, R, B, .46, .60, (.02, .085, .05, .025), f, ray=9); dorsal(p, R, B, .76, .90, (.03, .026, .012), f, side=-1, ray=8); caudal(p, .34, .024, [(.115, .165), (.05, .075), (0, .045), (-.05, .075), (-.125, .165)], f, hx('#3e4544')); paired(p, -.30, .030, -.055, .10, .022, 1, .25, .28, f); paired(p, -.06, .015, -.092, .055, .016, 1, .5, .2, f, ray=6)
@species
def mackerel(p):
    def bars(t, v, q, c): w = math.sin(q[0] * 92 + 1.8 * math.sin(v * 5 + q[0] * 30)); return mix(c, hx('#12201f'), ss(.05, .5, w) * ss(.05, .35, v) * ss(.16, .24, t) * .9)
    R = [(0, .004, .006, .004), (.08, .034, .036, .024), (.24, .066, .068, .048), (.45, .076, .080, .053), (.72, .046, .048, .030), (.93, .013, .013, .012), (1, .014, .014, .008)]; B = .86
    body(p, R, B, shade('#38524c', '#a3aaa6', '#dbd9d0', -.4, .35, bars, .16), gill=.23, mouth=(.09, -.004), n=90); f = hx('#4c5452'); eye(p, -.435, .0235, .012, .0145, '#c4bd98')
    dorsal(p, R, B, .30, .44, (.035, .072, .045, .010), f, ray=9); dorsal(p, R, B, .58, .68, (.02, .045, .018), f, ray=8); dorsal(p, R, B, .60, .70, (.02, .042, .016), f, side=-1, ray=8)
    for k in range(5):
        for s in (1, -1): dorsal(p, R, B, .73 + .042 * k, .748 + .042 * k, (.008, .015, .004), f, side=s, ray=2, nv=3, lean=1.2)
    caudal(p, .36, .013, [(.12, .135), (.05, .05), (0, .024), (-.05, .05), (-.12, .135)], f, hx('#2b3130')); paired(p, -.285, .044, .004, .085, .022, 1, .15, .35, f); paired(p, -.24, .020, -.066, .05, .014, 1, .5, .2, f, ray=6)
def codlike(p, B, R, col, f, line, dors, anal, tail, eye_r=.0165, iris='#b8a878', barb=True):
    body(p, R, B, col, gill=.27, mouth=(.10, -.018), n=80); eye(p, -.418, .0385, .030, eye_r, iris)
    for sd in (-1, 1):      # боковая линия
        pts = []
        for i in range(26): t = .27 + .72 * i / 25; up, dn, w = curve(R, t); h = .42 - .42 * ss(.35, .62, t); pts.append((-.5 + B * t, sd * w * math.sqrt(1 - h * h) * 1.0, up * h))
        p.flat(line, .3).tube(pts, .0017, 4)
    for t0, t1, hs in dors: dorsal(p, R, B, t0, t1, hs, f, f * .7, ray=max(5, int((t1 - t0) * 70)))
    for t0, t1, hs in anal: dorsal(p, R, B, t0, t1, hs, f, f * .7, side=-1, ray=max(5, int((t1 - t0) * 70)))
    caudal(p, -.5 + B, .020, tail, f, f * .6); paired(p, -.245, .050, .0, .10, .035, 1, .18, .35, f, f * .7); paired(p, -.27, .026, -.070, .075, .016, 1, .5, .3, f, ray=6)
    if barb: barbel(p, (-.468, 0, -.028), (-.455, 0, -.066), .0032, hx('#8c8066'))
CODR = [(0, .010, .012, .010), (.06, .036, .032, .030), (.18, .072, .070, .054), (.32, .086, .100, .062), (.48, .078, .094, .054), (.72, .048, .054, .032), (.93, .019, .019, .013), (1, .020, .020, .008)]
@species
def cod(p):
    def spots(t, v, q, c): return mix(c, hx('#4c4326'), ss(.05, .32, nz(q, 34)) * ss(-.35, .15, v) * .75)
    codlike(p, .87, CODR, shade('#5f5a3c', '#968c66', '#d9d3c2', -.45, .5, spots), hx('#6f6848'), hx('#d8d2bb'), [(.30, .43, (.03, .075, .05, .01)), (.47, .68, (.04, .062, .035, .01)), (.72, .88, (.03, .045, .028, .01))], [(.52, .70, (.03, .055, .035, .01)), (.73, .88, (.025, .042, .025, .01))], [(.075, .11), (.04, .118), (0, .12), (-.04, .118), (-.075, .11)])
@species
def haddock(p):
    def blot(t, v, q, c): d = math.hypot((q[0] + .215) / .034, (q[2] - .022) / .030); return mix(c, hx('#23262a'), ss(1.1, .6, d))
    codlike(p, .87, [(a, b * .96, c * .94, d * .92) for a, b, c, d in CODR], shade('#4e5560', '#a7a9ab', '#dcdad4', -.4, .5, blot, .24), hx('#5c6068'), hx('#1e2126'), [(.30, .42, (.05, .125, .055, .01)), (.47, .68, (.035, .058, .03, .01)), (.72, .88, (.03, .045, .028, .01))], [(.50, .68, (.03, .05, .03, .01)), (.73, .88, (.025, .042, .025, .01))], [(.085, .125), (.04, .105), (0, .098), (-.04, .105), (-.085, .125)], .021, '#a5a294')
@species
def ling(p):
    def marb(t, v, q, c): return mix(c, hx('#3f3a2a'), ss(-.02, .25, nz((q[0] * .5, q[1], q[2]), 26)) * ss(-.3, .2, v) * .7)
    R = [(0, .008, .009, .010), (.05, .024, .022, .024), (.16, .044, .044, .038), (.3, .050, .056, .040), (.55, .042, .046, .032), (.85, .024, .024, .016), (1, .016, .016, .007)]; B = .92
    f = hx('#6b6348'); body(p, R, B, shade('#5e5a42', '#8f8767', '#d3ccba', -.45, .5, marb, .12), gill=.2, mouth=(.075, -.012), n=90); eye(p, -.434, .0265, .018, .0115)
    dorsal(p, R, B, .27, .38, (.02, .040, .03, .01), f, ray=8); dorsal(p, R, B, .40, .97, (.03, .040, .036, .038, .036, .02), f, hx('#d0c9b4'), ray=44); dorsal(p, R, B, .50, .97, (.025, .033, .032, .032, .02), f, hx('#d0c9b4'), side=-1, ray=36)
    caudal(p, .42, .015, [(.032, .055), (.02, .078), (0, .085), (-.02, .078), (-.032, .055)], f, f * .5, ray=12); paired(p, -.31, .036, .0, .062, .022, 1, .15, .35, f); paired(p, -.33, .018, -.036, .075, .010, 1, .45, .3, f, ray=5); barbel(p, (-.475, 0, -.018), (-.462, 0, -.060), .0026, hx('#8c8066'))
@species
def bass(p):
    R = [(0, .010, .014, .012), (.07, .050, .048, .036), (.2, .118, .096, .062), (.36, .150, .118, .068), (.55, .126, .104, .056), (.78, .058, .056, .030), (.93, .034, .034, .015), (1, .036, .036, .010)]; B = .82
    def m(t, v, q, c): return mix(c, hx('#553028'), ss(.1, .4, nz(q, 14)) * ss(0, .4, v) * .6)
    f = hx('#86584a'); body(p, R, B, shade('#70463a', '#a07264', '#c6b0a0', -.55, .5, m, .42), gill=.31, mouth=(.11, -.016), n=70); eye(p, -.405, .0425, .038, .031, '#3b2c18', pupil=.72)
    n = 13
    for k in range(n):      # колючки спинного плавника
        t = .28 + .30 * k / n; x, _, z = top(R, B, t); hh = .055 * (.55 + .45 * math.sin(math.pi * (k + 1.5) / (n + 1))); p.flat(f * .8, .55).tube([(x, 0, z), (x + .022, 0, z + hh)], [.0028, .0008], 5)
    dorsal(p, R, B, .28, .60, (.035, .050, .046, .040, .028), f, f * .7, ray=13, lean=.4, ragged=.16); dorsal(p, R, B, .61, .82, (.05, .085, .06, .02), f, f * .7, ray=12); dorsal(p, R, B, .64, .78, (.04, .09, .05, .02), f, f * .7, side=-1, ray=9)
    caudal(p, .32, .034, [(.105, .155), (.05, .14), (0, .13), (-.05, .14), (-.105, .155)], f, f * .6); paired(p, -.215, .056, -.02, .145, .06, 1, .2, .4, f, f * .75, ray=13); paired(p, -.19, .026, -.105, .105, .02, 1, .6, .25, f, ray=7)
@species
def garfish(p):
    R = [(0, .0018, .0020, .0022), (.10, .0050, .0060, .0045), (.17, .012, .013, .010), (.25, .0205, .021, .0155), (.42, .025, .026, .018), (.7, .024, .025, .017), (.92, .012, .012, .009), (1, .012, .012, .005)]; B = .93
    f = hx('#5f6b52'); body(p, R, B, shade('#3a5448', '#a3aca4', '#dcdcd4', -.35, .35, None, .2), n=80, gill=.25, seg=20); eye(p, -.319, .0125, .007, .0085, '#c6c4a0')
    p.flat(hx('#5a6a54'), .75).tube([(-.505, 0, -.0045), (-.42, 0, -.0065), (-.35, 0, -.009)], [.0016, .003, .006], 6)
    dorsal(p, R, B, .74, .93, (.02, .048, .022, .014, .010), f, ray=14); dorsal(p, R, B, .72, .93, (.02, .052, .022, .014, .010), f, side=-1, ray=15); caudal(p, .43, .011, [(.045, .055), (.018, .03), (0, .022), (-.02, .032), (-.052, .066)], f, ray=12); paired(p, -.25, .014, .002, .045, .012, 1, .2, .4, f, ray=6)
@species
def eel(p):
    B = .985; R = [(0, .008, .008, .011), (.04, .020, .017, .019), (.12, .029, .031, .026), (.28, .034, .038, .029), (.55, .030, .032, .024), (.85, .016, .016, .011), (1, .0025, .0025, .002)]; w = lambda t: .035 * math.sin(t * 6.0 + .6) * ss(.12, .5, t)
    f = hx('#3c4148'); body(p, R, B, shade('#31373d', '#5b6066', '#b4b1a8', -.5, .3, None, .75), n=100, gill=.13, mouth=(.055, -.004), bend=w); eye(p, -.462, .0165, .014, .0085, '#8d99a0')
    dorsal(p, R, B, .17, .995, (.018, .032, .032, .030, .026, .014), f, hx('#15181b'), ray=64, bend=w); dorsal(p, R, B, .42, .995, (.014, .026, .026, .022, .012), f, hx('#15181b'), side=-1, ray=46, bend=w); paired(p, -.375, .025, .0, .042, .020, 1, .1, .5, f, hx('#15181b'), ray=8)
@species
def lumpfish(p):
    B = .85; R = [(0, .030, .030, .030), (.05, .080, .062, .060), (.2, .165, .118, .110), (.4, .205, .138, .128), (.62, .160, .112, .096), (.85, .062, .056, .042), (1, .034, .034, .016)]
    f = hx('#5a6468'); body(p, R, B, shade('#475258', '#6d7a7c', '#a8886a', -.5, .4, lambda t, v, q, c: c * (.8 + .5 * (.5 + nz(q, 60))), .75), n=60, mouth=(.05, .006), seg=34); eye(p, -.405, .072, .055, .019, '#a89a6e')
    for sd in (-1, 1):      # три ряда костяных бугров
        for v, r0 in ((.62, .013), (.12, .0155), (-.42, .013)):
            for k in range(9):
                t = .22 + .085 * k; up, dn, w = curve(R, t); a = math.asin(v); q = Vector((-.5 + B * t, sd * math.cos(a) * w, math.sin(a) * (up if v > 0 else dn))); nn = Vector((0, sd * math.cos(a) / w, math.sin(a) / (up if v > 0 else dn))); rr = r0 * (1.1 - .55 * t); p.flat(hx('#39444a'), .75).lathe([(rr * 1.3, -.004), (rr, rr * .35), (rr * .45, rr * .95), (0, rr * 1.15)], 9, q, nn)
    for k in range(6): x, _, z = top(R, B, .20 + .07 * k); p.flat(hx('#3d484e'), .75).lathe([(.022, -.012), (.016, .012), (.006, .026), (0, .029)], 9, (x, 0, z))
    dorsal(p, R, B, .66, .88, (.05, .095, .08, .03), f, f * .6, ray=11); dorsal(p, R, B, .68, .88, (.05, .09, .075, .03), f, f * .6, side=-1, ray=10); caudal(p, .35, .032, [(.07, .12), (.04, .145), (0, .15), (-.04, .145), (-.07, .12)], f, f * .55, ray=11); paired(p, -.24, .110, -.045, .13, .13, .9, .25, .45, f, f * .6, ray=17)
    p.flat(hx('#8d7762'), .75).lathe([(.052, -.004), (.058, .004), (.050, .010), (.034, .006), (0, .004)], 20, (-.24, 0, -.122), (0, 0, -1))
@species
def wolffish(p):
    B = .93; R = [(0, .030, .030, .026), (.03, .060, .046, .044), (.1, .086, .070, .058), (.22, .088, .086, .054), (.45, .066, .070, .036), (.75, .038, .038, .019), (.95, .015, .015, .008), (1, .012, .012, .005)]
    def bars(t, v, q, c): return mix(c, hx('#1f2226'), ss(.1, .75, math.sin(t * 58 + 1.3 * nz(q, 12))) * ss(.17, .27, t) * ss(-.55, .1, v) * .8)
    f = hx('#4c5155'); body(p, R, B, shade('#474c4f', '#6c7172', '#a3a199', -.6, .4, bars, .75), n=96, gill=.19, mouth=(.075, -.014)); eye(p, -.442, .049, .047, .0135, '#8f8a70')
    for sd in (-1, 1):
        for k in range(4): x = -.503 + .008 * k; p.flat(hx('#cfc4a4'), 1).lathe([(.0045, 0), (.0035, .011), (0, .018)], 7, (x + .002, sd * (.006 + .009 * k), -.020), (-.35, 0, 1)); p.lathe([(.0045, 0), (.0035, .010), (0, .016)], 7, (x + .003, sd * (.010 + .008 * k), -.002), (-.35, 0, -1))
    dorsal(p, R, B, .15, .96, (.04, .060, .060, .056, .050, .03), f, hx('#2a2d30'), ray=52); dorsal(p, R, B, .45, .96, (.02, .038, .038, .034, .02), f, hx('#2a2d30'), side=-1, ray=32); caudal(p, .43, .012, [(.036, .05), (.02, .066), (0, .07), (-.02, .066), (-.036, .05)], f, f * .5, ray=9); paired(p, -.315, .054, -.03, .105, .085, .9, .3, .45, f, hx('#2a2d30'), ray=15)
@species
def sturgeon(p):
    B = .90; R = [(0, .004, .005, .008), (.05, .015, .013, .021), (.12, .034, .026, .036), (.22, .052, .046, .048), (.4, .058, .056, .052), (.65, .042, .040, .034), (.88, .020, .020, .014), (1, .015, .011, .006)]; w = lambda t: .05 * ss(.88, 1.0, t)
    f = hx('#5a564c'); body(p, R, B, shade('#4c4a42', '#7d7869', '#cbc4b2', -.4, .4, None, .75), n=90, gill=.21, bend=w, pw=2.0); eye(p, -.392, .0365, .020, .0075, '#a08d58')
    def scute(q, nn, s): p.flat(hx('#a39a80'), .75); qq = Vector((0, 0, 1)).rotation_difference(Vector(nn)); p.lathe([(s * 1.25, -s * .3), (s * .9, s * .25), (s * .25, s * .8), (0, s * .9)], 4, q, nn)
    for k in range(13): t = .24 + .043 * k; x, _, z = top(R, B, t, 1, w); scute((x, 0, z), (.35, 0, 1), .0175 * (1.1 - .6 * abs(t - .4)))
    for sd in (-1, 1):
        for k in range(26): t = .235 + .028 * k; up, dn, ww = curve(R, t); scute((-.5 + B * t, sd * ww * .985, w(t) + .006), (.25, sd, .1), .0095 * (1.1 - .7 * t))
        for k in range(10): t = .26 + .042 * k; up, dn, ww = curve(R, t); scute((-.5 + B * t, sd * ww * .66, -dn * .76), (.25, sd, -1), .0105)
        for k in range(2): barbel(p, (-.428, sd * (.006 + .010 * k), -.015), (-.422, sd * (.010 + .012 * k), -.056), .0024, hx('#8f8468'))
    dorsal(p, R, B, .77, .88, (.03, .060, .03, .012), f, ray=12, bend=w); dorsal(p, R, B, .80, .87, (.03, .056, .02), f, side=-1, ray=8, bend=w)
    fin(p, poly([(.31, 0, .012), (.40, 0, .050), (.44, 0, .068)]), poly([(.345, 0, -.075), (.415, 0, .000), (.52, 0, .105)]), 14, f, f * .55); paired(p, -.285, .040, -.034, .115, .035, .9, .15, .75, f, f * .7, ray=11); paired(p, .10, .022, -.034, .065, .020, 1, .3, .5, f, ray=7)
@species
def chimaera(p):
    B = 1.0; R = [(0, .018, .018, .012), (.04, .050, .040, .034), (.12, .082, .066, .052), (.24, .080, .076, .050), (.42, .048, .046, .027), (.65, .019, .018, .010), (.85, .006, .006, .004), (1, .0014, .0014, .0012)]; w = lambda t: -.02 * ss(.4, 1, t)
    def m(t, v, q, c): return mix(c, hx('#3d3430'), ss(.0, .3, nz((q[0] * .4, q[1], q[2]), 22)) * ss(-.3, .1, v) * .7)
    f = hx('#4e4742'); body(p, R, B, shade('#6a5d54', '#a39a90', '#d2cbc2', -.4, .45, m, .75), n=96, gill=.23, bend=w, mouth=(.04, -.022)); eye(p, -.405, .044, .036, .026, '#4f8f78', pupil=.5)
    for sd in (-1, 1):
        for pts in (((-.47, sd * .026, .006), (-.41, sd * .052, -.004), (-.33, sd * .056, .020), (-.30, sd * .052, .046)), ((-.45, sd * .036, -.018), (-.38, sd * .054, -.030), (-.31, sd * .054, -.022))): p.flat(hx('#5f5148'), .75).tube([Vector(q) for q in pts], .0016, 5)
    x, _, z = top(R, B, .235, 1, w); p.flat(hx('#c9bfa6'), 1).tube([(x, 0, z), (x + .05, 0, z + .115)], [.0055, .0012], 7); dorsal(p, R, B, .24, .34, (.10, .070, .02), f, hx('#231f1d'), ray=10, bend=w, lean=.42); dorsal(p, R, B, .38, .74, (.012, .036, .030, .034, .014), f, hx('#231f1d'), ray=26, bend=w)
    dorsal(p, R, B, .76, .97, (.004, .018, .012, .003), f, ray=14, bend=w); dorsal(p, R, B, .70, .97, (.004, .014, .010, .003), f, side=-1, ray=14, bend=w); paired(p, -.255, .046, -.035, .215, .06, .8, .05, .75, f, hx('#231f1d'), ray=20, tip=.75); paired(p, -.10, .026, -.050, .085, .04, .9, .2, .6, f, ray=9)
@species
def grenadier(p):
    B = 1.0; R = [(0, .010, .010, .012), (.05, .046, .032, .034), (.12, .074, .058, .046), (.24, .086, .074, .046), (.42, .052, .050, .027), (.65, .024, .022, .012), (.85, .009, .008, .005), (1, .0015, .0015, .0012)]
    f = hx('#4a4643'); body(p, R, B, shade('#5c5550', '#8f8983', '#a7a19a', -.7, .5, None, .42), n=90, gill=.2, mouth=(.05, -.024)); eye(p, -.418, .0375, .026, .029, '#7e8c94', pupil=.62); dorsal(p, R, B, .24, .31, (.07, .105, .02), f, f * .5, ray=8, lean=.3); dorsal(p, R, B, .42, .98, (.008, .014, .014, .010, .004), f, ray=40); dorsal(p, R, B, .32, .98, (.03, .040, .034, .022, .006), f, f * .5, side=-1, ray=48)
    paired(p, -.27, .044, .01, .095, .022, 1, .1, .4, f, ray=9); paired(p, -.27, .026, -.058, .080, .012, 1, .6, .3, f, ray=5); barbel(p, (-.462, 0, -.026), (-.452, 0, -.055), .0022, hx('#6e6660'))
@species
def tuna(p):
    B = .86; R = [(0, .004, .006, .005), (.07, .044, .044, .034), (.22, .098, .098, .075), (.4, .122, .126, .090), (.62, .094, .096, .064), (.85, .030, .030, .021), (.96, .010, .010, .016), (1, .012, .012, .008)]
    f = hx('#3a4148'); y = hx('#8a7844'); body(p, R, B, shade('#1c2838', '#8f989e', '#cdccc6', -.35, .25, None, .08), n=80, gill=.26, mouth=(.10, -.010)); eye(p, -.425, .036, .012, .0145, '#a8aca4')
    dorsal(p, R, B, .29, .50, (.05, .078, .05, .018), f, ray=12); dorsal(p, R, B, .53, .62, (.05, .110, .02), hx('#7a6a3c'), y, ray=9, lean=.75); dorsal(p, R, B, .56, .65, (.05, .110, .02), hx('#7a6a3c'), y, side=-1, ray=9, lean=.75)
    for k in range(8):
        for s in (1, -1): dorsal(p, R, B, .665 + .036 * k, .683 + .036 * k, (.012, .022, .005), y, side=s, ray=2, nv=3, lean=1.3)
    caudal(p, .36, .012, [(.185, .14), (.09, .055), (0, .022), (-.09, .055), (-.185, .14)], f, f * .6, ray=22); paired(p, -.255, .078, .010, .17, .034, 1, .12, .35, f, ray=11, tip=.9); paired(p, -.22, .035, -.100, .075, .02, 1, .5, .3, f, ray=7)
    for sd in (-1, 1): p.flat(hx('#252d36'), .75).tube([(.27, sd * .012, 0), (.33, sd * .023, 0), (.37, sd * .010, 0)], [.003, .006, .002], 6)
@species
def opah(p):
    B = .84; R = [(0, .020, .018, .012), (.05, .085, .055, .028), (.18, .210, .170, .058), (.38, .285, .270, .076), (.6, .250, .235, .062), (.82, .095, .090, .030), (.95, .038, .038, .015), (1, .038, .038, .010)]
    pts = [Vector((rnd.uniform(-.45, .30), 0, rnd.uniform(-.26, .28))) for _ in range(95)]
    def sp(t, v, q, c): d = min(math.hypot(q[0] - s.x, q[2] - s.z) for s in pts); return mix(c, hx('#c4c1ba'), ss(.017, .009, d) * .6)
    f = hx('#84473a'); body(p, R, B, shade('#424e5a', '#85878c', '#98705f', -.55, .45, sp, .14), n=100, seg=56, gill=.27, mouth=(.05, -.006)); eye(p, -.410, .036, .040, .030, '#c2a350')
    dorsal(p, R, B, .24, .92, (.05, .190, .075, .045, .042, .03), f, f * .75, ray=34, lean=.65); dorsal(p, R, B, .50, .92, (.02, .055, .050, .045, .03), f, f * .75, side=-1, ray=22); caudal(p, .34, .036, [(.155, .15), (.07, .09), (0, .07), (-.07, .09), (-.155, .15)], f, f * .7, ray=18); paired(p, -.19, .066, -.01, .19, .05, 1, -.12, .4, f, f * .75, ray=14, tip=.85); paired(p, -.12, .040, -.235, .19, .035, .85, .55, .2, f, f * .75, ray=12, tip=.85)
@species
def swordfish(p):
    B = .90; R = [(0, .0016, .0014, .0035), (.14, .0050, .0040, .0085), (.29, .011, .009, .014), (.36, .036, .030, .028), (.47, .062, .060, .046), (.6, .062, .062, .045), (.8, .034, .034, .025), (.95, .010, .010, .017), (1, .011, .011, .007)]
    f = hx('#2a2f36'); body(p, R, B, shade('#252b35', '#6f747b', '#b4b0a8', -.4, .25, None, .75), n=100, gill=.47); eye(p, -.170, .0275, .010, .0165, '#6c8496', pupil=.68); p.flat(hx('#4b4f55'), .75).tube([(-.235, 0, -.012), (-.20, 0, -.020), (-.16, 0, -.026)], [.0025, .007, .008], 7)
    dorsal(p, R, B, .47, .56, (.10, .115, .03, .006), f, f * .6, ray=12, lean=.62); dorsal(p, R, B, .86, .89, (.012, .020, .006), f, ray=4); dorsal(p, R, B, .69, .76, (.045, .055, .012), f, side=-1, ray=8, lean=.7); caudal(p, .40, .011, [(.150, .10), (.07, .042), (0, .018), (-.07, .042), (-.150, .10)], f, f * .6, ray=20); paired(p, -.055, .036, -.044, .135, .024, .85, .55, .4, f, ray=10, tip=.85)
    for sd in (-1, 1): p.flat(hx('#1f242b'), .75).tube([(.31, sd * .012, 0), (.36, sd * .027, 0), (.40, sd * .010, 0)], [.003, .005, .002], 6)
@species
def sunfish(p):
    B = .90; R = [(0, .022, .022, .018), (.05, .080, .072, .040), (.2, .185, .180, .075), (.42, .245, .250, .088), (.68, .238, .240, .066), (.9, .205, .205, .036), (1, .180, .180, .016)]
    def m(t, v, q, c): return mix(c, hx('#b9bcbb'), ss(.12, .34, nz(q, 9)) * .55) * (.9 + .25 * (.5 + nz(q, 70)))
    f = hx('#59626a'); body(p, R, B, shade('#4e5861', '#87909a'[:7], '#b9bab6', -.6, .55, m, .75), n=70, seg=48, mouth=(.02, 0)); eye(p, -.395, .050, .035, .0155, '#8a8f8a'); p.flat(hx('#c8c2b0'), .75).lathe([(.017, 0), (.020, .008), (.014, .014), (.006, .006)], 14, (-.495, 0, 0), (-1, 0, 0))
    for s in (1, -1): fin(p, lambda u, s=s: (.18 + .19 * u, 0, s * (.225 - .035 * u)), poly([(.33, 0, s * .52), (.385, 0, s * .50), (.405, 0, s * .33)]), 13, f, f * .8, nv=10)
    fin(p, poly([(.39, 0, .185), (.40, 0, 0), (.39, 0, -.185)]), poly([(.43, 0, .20), (.47, 0, .12), (.485, 0, .02), (.47, 0, -.10), (.43, 0, -.20)]), 16, f, f * .85); paired(p, -.17, .080, .005, .095, .07, .9, -.35, .35, f, f * .8, ray=10)
    for sd in (-1, 1): p.flat(hx('#2a2f33'), .75).lathe([(.017, -.002), (.019, .003), (.012, .001), (0, -.004)], 12, (-.215, sd * .082, .012), (0, sd, 0))
@species
def oarfish(p):
    B = .995; R = [(0, .006, .008, .005), (.018, .020, .018, .009), (.05, .030, .028, .011), (.2, .032, .032, .010), (.6, .026, .026, .008), (.9, .012, .012, .004), (1, .003, .003, .0015)]; w = lambda t: .045 * math.sin(t * 8.5) * ss(.04, .3, t)
    def bars(t, v, q, c): return mix(c, hx('#2c343c'), ss(.72, .95, math.sin(t * 74 + v * 1.6)) * .55) * (.9 + .3 * (.5 + nz(q, 80)))
    f = hx('#84453a'); body(p, R, B, shade('#74808a', '#a5adb3', '#b9bebf', -.5, .5, bars, .12), n=130, seg=16, bend=w, gill=.055, mouth=(.012, .0)); eye(p, -.475, .0095, .010, .0082, '#c9c9bd'); dorsal(p, R, B, .035, .99, (.030, .024, .022, .022, .020, .018, .008), f, f * 1.15, ray=120, nv=4, bend=w)
    for k in range(9): x, _, z = top(R, B, .022 + .004 * k, 1, w); h = .125 - .010 * k; p.flat(f, .55).tube([(x, 0, z), (x + h * .28, 0, z + h * .75), (x + h * .62, 0, z + h)], [.0016, .0010, .0005], 4); p.lathe([(0, -.004), (.0035, 0), (0, .006)], 6, (x + h * .62, 0, z + h))
    for sd in (-1, 1): p.flat(f, .55).tube([(-.445, sd * .008, -.026), (-.36, sd * .03, -.075), (-.27, sd * .035, -.10)], [.0018, .0011, .0007], 5); p.lathe([(0, -.008), (.006, 0), (0, .010)], 7, (-.27, sd * .035, -.10), (1, 0, -.3))
def flatfish(p, B, R, col, f, tail, er, spots):
    """Плоская рыба: оба глаза сверху, бахрома плавников по краям. rows: (t, верх, низ, полуширина)."""
    pts = [(rnd.uniform(-.4, .33), rnd.uniform(-.2, .2), rnd.uniform(.008, .018)) for _ in range(spots[0])]
    def sp(t, v, q, c): d = min([math.hypot(q[0] - a, q[1] - b) / r for a, b, r in pts] or [9]); return mix(c, hx(spots[1]), ss(1.15, .6, d) * ss(-.05, .2, v) * .8)
    body(p, R, B, shade(*col, -.10, .28, sp, .3), n=74, seg=44, gill=.24, pw=2.0)
    for yy, xx in ((.030, -.415), (-.022, -.405)): eye(p, xx, -yy, .026, er, '#8f8552', both=False, n=(-.2, .1, 1)); 
    def edge(sd): return lambda u: (lambda t: (-.5 + B * t, sd * (curve(R, t)[2] - .006), 0))(.10 + .86 * u)
    for sd in (-1, 1):
        H = poly([(.012, 0, 0), (.040, 0, 0), (.060, 0, 0), (.055, 0, 0), (.012, 0, 0)]); b = edge(sd); fin(p, b, lambda u, b=b, sd=sd: (b(u)[0] + H(u)[0] * .5, b(u)[1] + sd * H(u)[0], 0), 46, f, f * .7, nv=4)
    P = poly([(l, k, 0) for k, l in tail]); fin(p, lambda u: (-.512 + B, .022 * (1 - 2 * u), 0), lambda u: (-.5 + B + P(u)[0], P(u)[1], 0), 14, f, f * .6); fin(p, lambda u: (-.24 + .015 * u, -.02 + .04 * u, .026), lambda u: (-.13 + .02 * u, -.045 + .09 * u, .058), 8, f, f * .7)
    p.flat(hx('#241a14'), .75).tube([(-.498, .004, .003), (-.480, .030, .008), (-.462, .046, .008)], .0022, 5)
@species
def flounder(p): flatfish(p, .84, [(0, .008, .008, .012), (.05, .017, .013, .065), (.2, .029, .018, .160), (.42, .034, .020, .218), (.65, .028, .017, .175), (.88, .016, .011, .062), (1, .011, .009, .024)], ('#5d5038', '#6e5f43', '#c9c2b2'), hx('#665740'), [(.062, .13), (.035, .15), (0, .155), (-.035, .15), (-.062, .13)], .0145, (46, '#9a5c34'))
@species
def halibut(p): flatfish(p, .86, [(0, .012, .010, .016), (.05, .022, .018, .050), (.18, .036, .025, .098), (.40, .042, .028, .152), (.62, .034, .023, .128), (.85, .018, .013, .050), (1, .012, .011, .022)], ('#3f4034', '#55543f', '#c4beaf'), hx('#4a4a3a'), [(.095, .14), (.045, .115), (0, .105), (-.045, .115), (-.095, .14)], .0125, (60, '#7f7b63'))
@species
def ray(p):
    """Скат: ромб крыльев, толстая середина, хвост с шипами."""
    f = hx('#5e5340'); under = hx('#c8c1b4'); spot = [(rnd.uniform(-.42, .05), rnd.uniform(-.33, .33), rnd.uniform(.012, .026)) for _ in range(38)]
    prof = [(0, .004), (.08, .055), (.20, .110), (.36, .200), (.50, .325), (.57, .365), (.64, .325), (.78, .185), (.90, .090), (1, .030)]
    def pt(u, v, s): w = curve(prof, u)[0]; y = (v * 2 - 1); x = -.5 + .60 * u + .02 * abs(y) ** 2 * ss(.3, .7, u); th = .046 * math.exp(-(y * w / .070) ** 2) * math.sin(math.pi * min(1, u * .92 + .08)) ** .6 + .007 * (1 - abs(y) ** 3); return Vector((x, y * w, (th if s > 0 else -th * .45) + .030 * (abs(y) ** 2) * ss(.25, .6, u)))
    for s in (1, -1):
        def cc(q):
            if s < 0: return (under * (.9 + .2 * nz(q, 20)), .75)
            d = min(math.hypot(q[0] - a, q[1] - b) / r for a, b, r in spot); c = mix(hx('#5c4f38'), hx('#7a6b4e'), .5 + nz(q, 14)); c = mix(c, hx('#2d261a'), ss(1.25, .9, d) * .8); return (mix(c, hx('#a89a72'), ss(.75, .45, d) * .8), .75)
        r0 = p.grid(lambda u, v: pt(u, v, s), 60, 64, flip=s < 0); p.paint(r0, cc)
    p.flat(f, .75).tube([(.07, 0, .010), (.16, 0, .010), (.32, .02, .008), (.495, .05, .006)], [.026, .019, .011, .003], 10)
    for k in range(14): x = -.10 + .036 * k; p.flat(hx('#b3a784'), 1).lathe([(.006, 0), (.0035, .007), (0, .017)], 6, (x, .0 if x < .16 else .02 * ss(.16, .32, x), .040 * ss(.12, -.05, x) + .015), (.7, 0, 1))
    for x in (.36, .42): fin(p, lambda u: (x + .03 * u, .028, .010), lambda u: (x + .035 + .02 * u, .030, .040), 5, f, f * .7, nv=3)
    for sd in (-1, 1): eye(p, -.335, .036 * sd, .044, .0135, '#a08e52', both=False, n=(-.2, sd * .8, .7)); fin(p, lambda u: (.02 + .07 * u, sd * .035, -.004), lambda u: (.09 + .09 * u, sd * (.10 - .04 * u), -.010), 9, f, f * .7)
@species
def monkfish(p):
    R = [(0, .010, .020, .115), (.05, .040, .040, .185), (.18, .075, .050, .225), (.33, .078, .052, .185), (.5, .058, .046, .095), (.75, .036, .032, .044), (.95, .018, .018, .014), (1, .018, .018, .008)]; B = .88
    def m(t, v, q, c): return mix(c, hx('#2e2419'), ss(.0, .35, nz(q, 16)) * ss(-.1, .2, v) * .75) * (.85 + .35 * (.5 + nz(q, 60)))
    f = hx('#4f402c'); body(p, R, B, shade('#54442f', '#6c5a40', '#c4b8a4', -.2, .25, m, .75), n=84, seg=46, pw=1.9)
    # пасть: тёмный полумесяц, губы, зубы назад
    for zz, s in ((.028, 1), (-.004, -1)):
        lip = [(-.508 + .13 * (abs(y) / .185) ** 2.4, y, zz * (1 - .7 * (abs(y) / .185) ** 3)) for y in np.linspace(-.185, .185, 34)]; p.flat(hx('#40331f'), .75).tube(lip, .0095, 7)
        for i in range(1, 33): q = Vector(lip[i]); L = .020 + .014 * ((i * 7) % 5) / 5; p.flat(hx('#cdc2a0'), 1).lathe([(.0034, 0), (.0024, L * .5), (0, L)], 6, q + Vector((.002, 0, -s * .006)), (.35, 0, -s))
    g = p.grid(lambda u, v: Vector((-.500 + .13 * (abs(v * 2 - 1)) ** 2.4 + .02 * u, (v * 2 - 1) * .178, .024 - .026 * u)), 3, 24); p.paint(g, lambda q: (hx('#120b09'), .75))
    for sd in (-1, 1): eye(p, -.375, .070 * sd, .066, .017, '#a5925a', both=False, n=(-.25, sd * .5, 1)); fin(p, lambda u: (-.17 + .06 * u, sd * (.175 - .05 * u), -.006), lambda u: (-.09 + .14 * u, sd * (.33 - .10 * u), .004), 13, f, f * .55)
    for sd in (-1, 1):      # бахрома по краю головы
        for k in range(16): t = .04 + .021 * k; up, dn, ww = curve(R, t); a = Vector((-.5 + B * t, sd * ww * .98, -.004)); p.flat(f, .55).tube([a, a + Vector((.004, sd * .018, -.004)), a + Vector((.012, sd * .030, .001))], [.0035, .0024, .0008], 5)
    p.flat(hx('#6d5a3e'), .75).tube([(-.452, 0, .040), (-.462, 0, .120), (-.50, .01, .185), (-.545, .02, .205)], [.0035, .0026, .002, .0016], 6); fin(p, lambda u: (-.545, .02 + .004 * u, .205), lambda u: (-.575 + .03 * u, .02 + .03 * u - .015, .172 + .01 * u), 4, hx('#b79f78'), nv=3)
    dorsal(p, R, B, .62, .86, (.03, .055, .045, .015), f, f * .6, ray=11); dorsal(p, R, B, .66, .86, (.02, .040, .032, .012), f, f * .6, side=-1, ray=9); caudal(p, .38, .017, [(.05, .10), (.03, .12), (0, .125), (-.03, .12), (-.05, .10)], f, f * .5, ray=9)
def suckers(p, pts, r0, n, side, col):
    for k in range(n):
        s = .06 + .86 * k / n; i = min(int(s * (len(pts) - 1)), len(pts) - 2); a, b = Vector(pts[i]), Vector(pts[i + 1]); q = a.lerp(b, s * (len(pts) - 1) - i); r = r0 * (1 - s) ** .8 * .42 + .0008; nn = (Vector(side) - (b - a).normalized() * Vector(side).dot((b - a).normalized())).normalized(); ax = (b - a).normalized().cross(nn)
        for sd in (-1, 1): p.flat(col, .75).lathe([(r * 1.15, 0), (r, r * .55), (r * .6, r * .35), (0, r * .1)], 8, q + nn * r0 * (1 - s) ** .75 * .86 + ax * sd * r * 1.05, nn)
@species
def squid(p):
    def m(q): n = nz(q, 46); return (mix(mix(hx('#b89184'), hx('#8a4a40'), ss(-.05, .35, n)), hx('#d8c4b6'), ss(.02, -.05, q[2]) * .6), .75)
    prof = [(0, .30), (.012, .285), (.030, .22), (.050, .12), (.062, 0), (.066, -.12), (.064, -.205), (.058, -.222), (.050, -.224), (.046, -.21)]; r0 = p.lathe([(r, z) for r, z in prof[::-1]], 30, (.18, 0, 0), (1, 0, 0)); p.paint(r0, m)
    for sd in (-1, 1): r = p.grid(lambda u, v: Vector((.485 - .30 * u, sd * (curve([(0, .010), (.2, .020), (.5, .040), (1, .062)], u)[0] - .006 + v * .155 * math.sin(math.pi * min(1, u * 1.02)) ** .75), .004 + .014 * math.sin(u * 5) * v)), 26, 10); p.paint(r, m)
    r = p.lathe([(.030, -.075), (.044, -.06), (.047, -.02), (.040, .02), (.034, .05)], 24, (-.075, 0, 0), (1, 0, 0)); p.paint(r, m)
    for sd in (-1, 1): eye(p, -.085, .038 * sd, .004, .021, '#a9b4ac', both=False, n=(0, sd, .1), pupil=.6)
    for k in range(8):
        a = TAU * (k + .5) / 8; L = .20 + .03 * math.sin(k * 2.1); pts = [Vector((-.13 - L * s, math.cos(a) * (.020 + .030 * math.sin(s * 2.6 + k)), math.sin(a) * (.020 + .026 * math.sin(s * 2.3 + k * 1.7)))) for s in np.linspace(0, 1, 14)]; r = p.tube(pts, [.0115 * (1 - s) ** .7 + .001 for s in np.linspace(0, 1, 14)], 9); p.paint(r, m); suckers(p, pts, .011, 9, -Vector((0, math.cos(a), math.sin(a))), hx('#d9cbbb'))
    for sd in (-1, 1): pts = [Vector((-.13 - .36 * s, sd * (.016 + .05 * math.sin(s * 3.0)), -.012 - .03 * math.sin(s * 4))) for s in np.linspace(0, 1, 22)]; r = p.tube(pts, [.0055 if s < .8 else .0055 + .0085 * math.sin((s - .8) / .2 * math.pi) for s in np.linspace(0, 1, 22)], 8); p.paint(r, m)
@species
def octopus(p):
    def m(q): n = nz(q, 26); return (mix(mix(hx('#7c4a38'), hx('#4b2a22'), ss(-.1, .3, n)), hx('#b79a80'), ss(.25, .45, nz(q, 70)) * .7) * (.85 + .3 * nz(q, 90)), .75)
    r = p.lathe([(.050, -.09), (.066, -.06), (.080, .0), (.096, .07), (.100, .13), (.084, .19), (.050, .225), (0, .238)], 34, (-.02, 0, .115), (.42, 0, 1)); p.paint(r, m)
    for i in r:             # складки и бугры кожи
        q = p.v[i]; p.v[i] = q + (q - Vector((.02, 0, .17))).normalized() * (.010 * nz(q, 26) + .004 * nz(q, 70))
    for sd in (-1, 1): r = p.lathe([(.030, -.01), (.027, .012), (.018, .022), (0, .026)], 16, (-.058, sd * .050, .098), (-.3, sd, .35)); p.paint(r, m); eye(p, -.066, .066 * sd, .108, .0125, '#c0a24c', both=False, n=(-.3, sd, .2), pupil=.45)
    for k in range(8):
        a = TAU * (k + .5) / 8; L = .47; c = 1 if k % 2 else -1; pts = []
        for s in np.linspace(0, 1, 30): rr = .042 + L * s * (1 - .22 * s); aa = a + c * (.9 * s ** 2 + .30 * math.sin(s * 5 + k)); pts.append(Vector((math.cos(aa) * rr - .01, math.sin(aa) * rr, .050 * (1 - s) ** 2 + .022 + .050 * s ** 2 * math.sin(s * 7 + k * 1.9) ** 2)))
        r = p.tube(pts, [.030 * (1 - s) ** .85 + .0018 for s in np.linspace(0, 1, 30)], 11); p.paint(r, m); suckers(p, pts, .029, 20, (0, 0, -1), hx('#cdb39c'))
    r = p.grid(lambda u, v: Vector((-.01 + math.cos(TAU * u) * (.02 + .115 * v), math.sin(TAU * u) * (.02 + .115 * v), .066 - .044 * v + .008 * math.cos(u * TAU * 8))), 64, 6); p.paint(r, m)
@species
def crab(p):
    def m(q): n = nz(q, 30); return (mix(mix(hx('#7a4a36'), hx('#4e3026'), ss(-.1, .3, n)), hx('#b98a5e'), ss(.02, -.03, q[2] - .07)) * (.85 + .4 * (.5 + nz(q, 80))), .75)
    def shell(u, v):
        a = TAU * u; w = .200 + .012 * (abs(math.sin(a * 9)) if math.cos(a) < -.05 else 0); r = v; x = -math.copysign(abs(math.cos(a)) ** .9, math.cos(a)) * .135 * r * (-1); y = math.sin(a) * w * r; return Vector((x, y, .070 + .058 * (1 - r ** 2.6) + .006 * nz((x, y, 0), 28)))
    r = p.grid(shell, 90, 12); p.paint(r, m); r = p.grid(lambda u, v: (lambda q: Vector((q.x * .96, q.y * .96, .070 - .034 * (1 - v ** 2))))(shell(u, v)), 90, 6, flip=True); p.paint(r, lambda q: (hx('#b99a74'), .75))
    for sd in (-1, 1):
        p.flat(hx('#6b3a26')); p.tube([(-.128, sd * .040, .088), (-.150, sd * .046, .104)], [.007, .006], 8); eye(p, -.152, .047 * sd, .108, .0095, '#1b1510', both=False, n=(-.6, sd * .2, .7), pupil=.8)
        for k in range(4):   # ходильные ноги
            a = math.radians(-26 + 27 * k); d = Vector((math.sin(a), sd * math.cos(a), 0)); b = d * .155 + Vector((.02, 0, .062)); P = [b, b + d * .110 + Vector((0, 0, .050)), b + d * .200 + Vector((.012, 0, -.010)), b + d * .262 + Vector((.022, 0, -.082))]
            for i, (rr, r1) in enumerate(((.017, .014), (.013, .0105), (.0095, .0015))): r = p.tube([P[i], P[i].lerp(P[i + 1], .5), P[i + 1]], [rr, (rr + r1) / 2 * 1.12, r1], 9); p.paint(r, m if i < 2 else lambda q: (mix(m(q)[0], hx('#2a1a14'), .6), .75))
        S = Vector((-.095, sd * .125, .066)); E = S + Vector((-.095, sd * .085, .012)); W = E + Vector((-.075, -sd * .070, .004)); k = 1.18 if sd > 0 else .95
        for a, b, r0_, r1_ in ((S, E, .021, .027), (E, W, .027, .024)): r = p.tube([a, a.lerp(b, .5), b], [r0_ * k, r1_ * 1.15 * k, r1_ * k], 11); p.paint(r, m)
        d = Vector((-.55, -sd * .85, 0)).normalized(); n = Vector((d.y, -d.x, 0)) * sd; r = p.tube([W, W + d * .035 * k, W + d * .085 * k, W + d * .115 * k], [.020 * k, .040 * k, .043 * k, .026 * k], 14); p.paint(r, m)
        for s2, L in ((1, .085), (-1, .075)): b = W + d * .095 * k + n * s2 * .020 * k; r = p.tube([b, b + d * L * .45 * k + n * s2 * .012 * k, b + d * L * k - n * s2 * .012 * k], [.021 * k, .015 * k, .003], 10); p.paint(r, lambda q: (hx('#21150f') * (1 + nz(q, 60) * .4), .75))
for name, fn in MAKE.items():
    if only and name not in only: continue
    p = start(name); fn(p); finish(p, name)
