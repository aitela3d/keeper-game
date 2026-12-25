"""Отделка за монеты: стены башни из кирпича, меди и досок, мебель мастерской. Запуск: tools/blender/bl.sh tools/blender/looks.py [walls|home]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils import noise as mn
from tower import *
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
what = sys.argv[-1] if sys.argv[-1] in ('walls', 'home') else 'walls'
H0, H1 = 8.0, 23.36
def free(a, z, pad=0.0):
    r = tower_r(z); return not any(adist(a, o[0]) * r < o[3] + pad and o[1] - pad < z < o[2] + pad for o in OPEN)

def walls():
    reset(); rnd = random.Random(5)
    edges = [((o[0] + sg * (o[3] + .02) / tower_r((o[1] + o[2]) / 2)) % TAU) / TAU for o in OPEN for sg in (-1, 1)]; zed = [(z - H0) / (H1 - H0) for o in OPEN for z in (o[1] - .02, o[2] + .02)]
    # 1. Ровная стена: кирпич и гонт рисует материал, завёрнутый вокруг башни
    U, V = axis(104, edges, .003), axis(70, zed, .004); nu, nv = len(U) - 1, len(V) - 1
    s = Part('tower_shell'); s.recalc = False; s.leakmask(tower_leak); s.use('brick_old', .5)
    def sh(u, v):
        a = U[round(u * nu)] * TAU; z = H0 + V[round(v * nv)] * (H1 - H0); r = tower_r(z) + .012 + .010 * mn.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, z * .9))); return (r * math.cos(a), r * math.sin(a), z)
    s.grid(sh, nu, nv, skip=lambda i, j: not free((U[i] + U[i + 1]) / 2 * TAU, H0 + (V[j] + V[j + 1]) / 2 * (H1 - H0), .015)); s.build()
    # 2. Листы: нижний край каждого ряда лежит поверх предыдущего, швы вразбежку
    BZ = 1.28; NP = 16; s = Part('tower_sheets'); s.recalc = False; s.leakmask(tower_leak); s.use('sheet', .5)
    bands = [H0 + BZ * k for k in range(int((H1 - H0) / BZ) + 1)]; V = axis(36, zed + [(b - H0) / (H1 - H0) for b in bands] + [(b - .012 - H0) / (H1 - H0) for b in bands[1:]], .0045); U = axis(NP * 6, edges, .003); nu, nv = len(U) - 1, len(V) - 1
    tones = {}
    def band(z): return max(0, min(len(bands) - 1, int((z - H0 + .006) / BZ)))
    def st(u, v):
        a = U[round(u * nu)] * TAU; z = H0 + V[round(v * nv)] * (H1 - H0); b = band(z + .001); f = (z - bands[b]) / BZ; k = ((a / TAU * NP + .5 * (b % 2)) % 1)
        r = tower_r(z) + .020 - .015 * f + .012 * math.sin(k * math.pi) ** .5 * (.6 + .8 * abs(mn.noise(Vector((math.floor(a / TAU * NP + .5 * (b % 2)) * 3.1, b * 1.7, .3))))) + .006 * mn.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, z * 3)))
        return (r * math.cos(a), r * math.sin(a), z)
    I = [[s._v(st(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv):
            a, z = (U[i] + U[i + 1]) / 2 * TAU, H0 + (V[j] + V[j + 1]) / 2 * (H1 - H0)
            if not free(a, z, .015): continue
            b = band(z); key = (b, int((a / TAU * NP + .5 * (b % 2)) % NP)); tones.setdefault(key, min(1, max(0, rnd.gauss(.5, .2)))); s.face((I[i][j], I[i + 1][j], I[i + 1][j + 1], I[i][j + 1]), .5 if V[j + 1] - V[j] < .002 else 0, tones[key])
    for b, z0 in enumerate(bands):   # стоячие фальцы
        for k in range(NP):
            a = (k - .5 * (b % 2)) / NP * TAU; n = 5; zz = [z0 + .01 + (min(BZ, H1 - z0) - .03) * t / n for t in range(n + 1)]
            for z_a, z_b in zip(zz, zz[1:]):
                if not (free(a, z_a, .05) and free(a, z_b, .05)) or z_b - z_a < .02: continue
                q = polar(1, a); t = Vector((-q.y, q.x, 0)); f0, f1 = [(z - z0) / BZ for z in (z_a, z_b)]; r0, r1 = tower_r(z_a) + .012 - .015 * f0, tower_r(z_b) + .012 - .015 * f1; W = .011; HH = .034
                P = [[s._v(q * (r + h) + t * w + Z * z) for w, h in ((-W, 0), (-W, HH - .005), (-W + .005, HH), (W - .005, HH), (W, HH - .005), (W, 0))] for r, z in ((r0, z_a), (r1, z_b))]
                for m in range(5): s.face((P[0][m], P[1][m], P[1][m + 1], P[0][m + 1]), 1.0 if m in (1, 3) else .4, .5)
                if z_a == zz[0]: s.face(P[0], .6, .5)
            for u_ in (.18, .39, .61, .82):   # заклёпки по нижнему краю листа
                aa = a + u_ / NP * TAU
                if free(aa, z0 + .05, .06) and 0 < b and z0 + .07 < H1: q = polar(1, aa); s.lathe([(.013, 0), (.009, .007), (0, .009)], 5, q * (tower_r(z0 + .05) + .024) + Z * (z0 + .05), q, tone=.6, edges={0: .8, 1: .9})
    s.build()
    # 3. Вертикальная доска с железными обручами
    s = Part('tower_boards'); s.recalc = False; s.leakmask(tower_leak); NB = 112; s.use('boards', .5); zc = sorted(set([o[1] - .02 for o in OPEN] + [o[2] + .02 for o in OPEN]))
    for k in range(NB):
        a = (k + .5) / NB * TAU; w = TAU / NB * .5 - .0011; off = rnd.uniform(-.006, .010); cuts = [H0]
        z = H0 + rnd.uniform(1.6, 4.6)
        while z < H1 - .8: cuts.append(z); z += rnd.uniform(3.2, 5.4)
        cuts.append(H1)
        for z0, z1 in zip(cuts, cuts[1:]):
            tone = min(1, max(0, rnd.gauss(.5, .2))); tilt = rnd.uniform(-.002, .002); lines = sorted(set([z0 + .003, z1 - .003] + [c for c in zc if z0 + .02 < c < z1 - .02 and not (free(a, c - .05) and free(a, c + .05))] + [z0 + (z1 - z0) * t / 4 for t in (1, 2, 3)]))
            for za, zb in zip(lines, lines[1:]):
                if not free(a, (za + zb) / 2, .03): continue
                P = []
                for z in (za, zb):
                    r = tower_r(z) + .018 + off + tilt * (z - z0); rr = [(a - w, r - .030), (a - w, r - .006), (a - w * .86, r), (a + w * .86, r), (a + w, r - .006), (a + w, r - .030)]; P.append([s._v(polar(q, b, z)) for b, q in rr])
                for m in range(5): s.face((P[0][m], P[0][m + 1], P[1][m + 1], P[1][m]), 1.0 if m in (1, 3) else (0 if m == 2 else .5), tone)
    s.use('mortar', .1); s.grid(lambda u, v: polar(tower_r(H0 + V2[round(v * (len(V2) - 1))] * (H1 - H0)) - .006, U2[round(u * (len(U2) - 1))] * TAU, H0 + V2[round(v * (len(V2) - 1))] * (H1 - H0)), (len((U2 := axis(64, edges, .003))) - 1), (len((V2 := axis(24, zed, .004))) - 1), skip=lambda i, j: not free((U2[i] + U2[i + 1]) / 2 * TAU, H0 + (V2[j] + V2[j + 1]) / 2 * (H1 - H0), .015))
    s.use('hoop', .5)
    for zh in (9.35, 12.1, 14.9, 17.7, 20.4, 22.6):
        n = 72
        for k in range(n):
            a0, a1 = k / n * TAU, (k + 1) / n * TAU
            if not all(free(a_, z_, .20) for a_ in (a0, a1) for z_ in (zh, zh + .09)): continue
            P = [[s._v(polar(tower_r(zh) + .030 + d, a_, zh + h)) for d, h in ((-.02, 0), (.010, 0), (.014, .006), (.014, .084), (.010, .09), (-.02, .09))] for a_ in (a0, a1)]
            for m in range(5): s.face((P[0][m], P[1][m], P[1][m + 1], P[0][m + 1]), 1.0 if m in (1, 3) else 0, .5)
            if k % 9 == 4: q = polar(1, (a0 + a1) / 2); s.bolt(q * (tower_r(zh) + .044) + Z * (zh + .045), q, .016, .014)
    s.build()
    # Галерея и плита рядом только ради затенения
    g = Part('zz_shade'); g.lathe([(2.6, 0), (4.6, 0), (4.6, .3)], 48, (0, 0, 23.42)); g.lathe([(2.9, -.1), (10.6, -.1), (10.6, 0)], 48, (0, 0, 8.0)); g.build()
    names = ['tower_shell', 'tower_sheets', 'tower_boards']; objs = {n: bpy.data.objects[n] for n in names}
    for n in names:   # каждую стену затеняем отдельно, иначе они закрывают друг друга
        for m in names:
            if m != n: bpy.context.scene.collection.objects.unlink(objs[m])
        hidden = [(m, objs[m]) for m in names if m != n]; saved = bpy.data.objects
        bake2(n); 
        for m, o in hidden: bpy.context.scene.collection.objects.link(o)
    bpy.data.objects.remove(bpy.data.objects['zz_shade']); export('assets/models/walls.glb')

def bake2(n):
    """Затенение одной стены: остальные стены на время переименованы в пустые сетки."""
    other = [o for o in bpy.data.objects if o.type == 'MESH' and o.name in ('tower_shell', 'tower_sheets', 'tower_boards') and o.name != n]; keep = [(o, o.data) for o in other]; empty_me = bpy.data.meshes.new('пусто')
    for o in other: o.data = empty_me
    bake(rays=20, dist=1.6, only=[n])
    for o, d in keep: o.data = d

def home():
    exec(open(ROOT + '/tools/blender/looks_home.py').read(), globals())
globals()[what]()
