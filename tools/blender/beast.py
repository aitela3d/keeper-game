"""Тела существ в покое: каждая цепочка стоит вертикально на своём месте (шаг 8 м), сгибает её уже игра.
Цвет вершины: R затенение, G что это (0 кожа, .5 кость или панцирь, 1 светится), B тон (1 брюхо)."""
import sys, os, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from mathutils import noise as mn
import kit
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a)))) if a != b else float(x > a)
g = lambda x, c, w: math.exp(-((x - c) / w) ** 2)
N3 = lambda x, y, z: mn.noise(Vector((x, y, z)))

class Beast:
    def __init__(self, name, folder='assets/models/creatures'):
        reset(); self.name, self.folder = name, folder; self.p = Part('body'); self.p.recalc = False; self.p.use('beast'); self.gap = 8.0; self.chains = []; self.rnd = random.Random(name)
    def chain(self, L, points, hit=None):
        """Новая цепочка. hit: радиусы для попаданий по точкам."""
        self.chains.append({'len': L, 'n': points, 'r': hit or []}); return len(self.chains) - 1
    def at(self, c, x, y, z): return Vector((self.gap * c + x, y, z))
    def skin(self, c, rad, ns, na, disp=None, feat=0.0, tone=0.5, s0=0.0, s1=1.0, off=None, sq=None):
        """Труба вдоль цепочки. rad(s), disp(s, a) в метрах, a: 0 правый бок, pi/2 перед (+Y), -pi/2 спина."""
        L = self.chains[c]['len']; p = self.p; I = []
        for i in range(ns + 1):
            s = s0 + (s1 - s0) * i / ns; r = rad(s); o = off(s) if off else (0, 0); q = sq(s) if sq else (1, 1); row = []
            for k in range(na):
                a = TAU * k / na; rr = max(.0005, r + (disp(s, a) if disp else 0) * min(1, r / .02)); row.append(p._v(self.at(c, o[0] + rr * math.cos(a) * q[0], o[1] + rr * math.sin(a) * q[1], s * L)))
            I.append(row)
        f = feat if callable(feat) else (lambda s, a: feat); t = tone if callable(tone) else (lambda s, a: tone)
        for i in range(ns):
            s = s0 + (s1 - s0) * (i + .5) / ns
            for k in range(na):
                a = TAU * (k + .5) / na; p.face((I[i][k], I[i][(k + 1) % na], I[i + 1][(k + 1) % na], I[i + 1][k]), f(s, a), t(s, a))
        return I
    def ball(self, c, pos, r, feat=0.0, tone=.5, n=14, sx=(1, 1, 1)):
        p = self.p; I = []
        for i in range(n // 2 + 1):
            ph = math.pi * i / (n // 2); I.append([p._v(self.at(c, pos[0] + r * sx[0] * math.sin(ph) * math.cos(TAU * k / n), pos[1] + r * sx[1] * math.sin(ph) * math.sin(TAU * k / n), pos[2] + r * sx[2] * math.cos(ph))) for k in range(n)])
        for i in range(n // 2):
            for k in range(n): p.face((I[i][k], I[i + 1][k], I[i + 1][(k + 1) % n], I[i][(k + 1) % n]), feat, tone)
    def spike(self, c, a, b, r, feat=.5, tone=.5, n=6, bend=(0, 0, 0), seg=5):
        a, b, bend = Vector(a), Vector(b), Vector(bend); P = [self.at(c, *(a.lerp(b, i / seg) + bend * math.sin(math.pi * .5 * i / seg) * (i / seg))) for i in range(seg + 1)]
        self.p.edge_keep = True; n0 = len(self.p.f); self.p.tube(P, [r * (1 - (i / seg) ** 1.3) + r * .03 for i in range(seg + 1)], n, tone=tone)
        for i in range(n0, len(self.p.f)): self.p.edge[i] = feat; self.p.tone[i] = tone
    def fin(self, c, pts_root, pts_tip, rays=10, th=.008, feat=.12, tone=.4, wave=.0):
        """Плавник: перепонка между двумя линиями с лучами."""
        p = self.p; n = len(pts_root) - 1; m = 6; mk = lambda sgn: [[None] * (m + 1) for _ in range(n + 1)]; A, B = mk(1), mk(-1)
        R = [Vector(q) for q in pts_root]; T_ = [Vector(q) for q in pts_tip]
        for i in range(n + 1):
            tang = (R[min(i + 1, n)] - R[max(i - 1, 0)]).normalized(); up = (T_[i] - R[i]); nor = tang.cross(up).normalized() if up.length > 1e-5 else Vector((1, 0, 0))
            for j in range(m + 1):
                v = j / m; q = R[i].lerp(T_[i], v); w = th * (1 - .85 * v) * (1.0 if i % 2 == 0 else .35) + nor.length * 0; q = q + nor * wave * math.sin(i * 1.7 + v * 2) * v
                A[i][j] = p._v(self.at(c, *(q + nor * w))); B[i][j] = p._v(self.at(c, *(q - nor * w)))
        for i in range(n):
            for j in range(m): p.face((A[i][j], A[i + 1][j], A[i + 1][j + 1], A[i][j + 1]), feat, tone); p.face((B[i][j], B[i][j + 1], B[i + 1][j + 1], B[i + 1][j]), feat, tone)
    def save(self, rays=20, dist=.7):
        p = self.p; ob = p.build(angle=70); bake(rays=rays, dist=dist); export(f'{self.folder}/{self.name}.glb')
        json.dump({'gap': self.gap, 'chains': self.chains}, open(f'{ROOT}/{self.folder}/{self.name}.json', 'w'))
