"""Льдины и сосульки. Цвет вершины: R затенение, G что это (0 снег, 1 лёд на сломе, .5 каша вокруг льдины), B тон."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils import noise as mn
import kit
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
def floe(name, R, thick, na, seed, ridge=0.0):
    reset(); rnd = random.Random(seed); p = Part('body'); p.recalc = False; p.use('ice'); o = Vector((seed * 7.3, seed * 3.1, 0))
    corners = sorted(rnd.random() * TAU for _ in range(6 + seed % 3)); cr = [R * (.78 + .34 * rnd.random()) for _ in corners]
    def rim(a):
        # Обломанный край: прямые сколы между углами и мелкая неровность.
        a %= TAU; k = max([i for i, c in enumerate(corners) if c <= a], default=len(corners) - 1); a0, a1 = corners[k], corners[(k + 1) % len(corners)]; span = (a1 - a0) % TAU or TAU; t = ((a - a0) % TAU) / span
        A, B = polar(cr[k], a0), polar(cr[(k + 1) % len(corners)], a1); d = polar(1, a); n = B - A; den = d.x * n.y - d.y * n.x; r = (A.x * n.y - A.y * n.x) / den if abs(den) > 1e-4 else R
        r = min(max(r, R * .55), R * 1.2) if span < 2.6 else cr[k] + (cr[(k + 1) % len(corners)] - cr[k]) * t
        return r * (1 + .05 * mn.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, seed))) + .03 * mn.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, seed))))
    A = [TAU * i / na for i in range(na)]; rr = [rim(a) for a in A]
    def top(q): x = q / R + o; return thick * (.80 + .34 * mn.noise(x * 1.3) + .14 * mn.noise(x * 4.1)) + ridge * max(0, 1 - abs(mn.noise(x * 1.1 + Vector((5, 1, 0)))) * 5) * (.6 + .5 * mn.noise(x * 7))
    # кольца: (доля радиуса, высота или None для поверхности, вид, тон)
    rings = [(f, None, 0) for f in (.12, .26, .40, .54, .67, .79, .89, .96)] + [(1.0, 'lip', 0), (1.012, 'side', 1), (.995, 'wet', 1), (.965, 'low', 1), (.86, 'deep', 1)]
    I = []; cv = p._v(Vector((0, 0, top(Vector((0, 0, 0))))))
    for f, h, _ in rings:
        row = []
        for a, r in zip(A, rr):
            q = polar(r * f, a); t = top(q) * (1 - .22 * ss(.8, 1, f)); j = 1 + .03 * mn.noise(Vector((q.x * 2.1, q.y * 2.1, 3 + seed)))
            z = {None: t, 'lip': t - .05 * thick, 'side': t * .52, 'wet': .02, 'low': -.35 * thick, 'deep': -1.5 * thick}[h]; row.append(p._v(Vector((q.x * j, q.y * j, z))))
        I.append(row)
    for k in range(na): p.face((cv, I[0][k], I[0][(k + 1) % na]), 0, .5)
    for i in range(len(rings) - 1):
        for k in range(na): p.face((I[i][k], I[i + 1][k], I[i + 1][(k + 1) % na], I[i][(k + 1) % na]), 1.0 if rings[i + 1][2] else 0.0, rnd.random() * .3 + .35)
    # каша из снега и мелкого льда вокруг
    J = [[p._v(Vector((*polar(r * f + w, a).xy, z))) for a, r in zip(A, rr)] for f, w, z in ((.98, 0, .05), (1.0, .28 + .05 * R, .03), (1.0, .62 + .11 * R, -.02))]
    for i in range(2):
        for k in range(na): p.face((J[i][k], J[i + 1][k], J[i + 1][(k + 1) % na], J[i][(k + 1) % na]), .5, 1.0 - .5 * i)
    # пара обломков рядом и сверху
    for _ in range(3 + seed % 3):
        a = rnd.random() * TAU; q = polar(rim(a) * (.3 + .55 * rnd.random()), a); s = R * (.05 + .06 * rnd.random()); ang = rnd.random() * TAU; c = q + Vector((0, 0, top(q) + s * .1)); pts = [p._v(c + Vector((s * math.cos(ang + TAU * i / 5) * (.7 + .6 * rnd.random()), s * math.sin(ang + TAU * i / 5) * (.7 + .6 * rnd.random()), -s * .3))) for i in range(5)]; tp = [p._v(c + Vector((s * .6 * math.cos(ang + TAU * i / 5 + .2), s * .6 * math.sin(ang + TAU * i / 5 + .2), s * (.45 + .35 * rnd.random())))) for i in range(5)]
        for i in range(5): p.face((pts[i], pts[(i + 1) % 5], tp[(i + 1) % 5], tp[i]), 1.0, .6)
        p.face(tuple(tp), 0, .5)
    p.build(angle=40); bake(rays=16, dist=.6); export(f'assets/models/ice/{name}.glb')
def icicle():
    reset(); p = Part('body'); p.recalc = False; p.use('ice'); n = 6; P = [(.026, 0), (.022, -.18), (.017, -.45), (.009, -.78), (.0015, -1.0)]; I = [[p._v(Vector((*(polar(r * (1 + .25 * mn.noise(Vector((i * 2.7, k * 1.3, 0)))), TAU * k / n).xy), z))) for k in range(n)] for i, (r, z) in enumerate(P)]
    for i in range(len(P) - 1):
        for k in range(n): p.face((I[i][k], I[i + 1][k], I[i + 1][(k + 1) % n], I[i][(k + 1) % n]), 1.0, .5)
    p.build(angle=80); export('assets/models/ice/icicle.glb')
os.makedirs(ROOT + '/assets/models/ice', exist_ok=True)
floe('floe1', 1.5, .26, 30, 1); floe('floe2', 2.6, .34, 36, 2); floe('floe3', 5.2, .5, 48, 3, .5); floe('floe4', 8.5, .7, 60, 4, 1.1); icicle()
