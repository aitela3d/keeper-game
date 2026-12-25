"""Набор для моделей: простые тела с фасками, трубы, точёные детали, затенение и износ в цвете вершин.
Цвет вершины: R затенение, G износ граней, B тон детали, A маска потёков."""
import bpy, math, random, os
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TAU = math.tau

class Part:
    """Одна сетка с материалами-слотами. Все add_* возвращают номера созданных вершин."""
    def __init__(self, name, origin=(0, 0, 0)):
        self.name = name; self.origin = Vector(origin)
        self.v = []; self.f = []; self.m = []; self.edge = []; self.tone = []; self.leak = {}
        self.mats = []; self.mat = 'iron'; self.t = 0.5; self.xf = Matrix.Identity(4)
        self.rng = random.Random(name)
    def use(self, mat, tone=None):
        self.mat = mat
        if tone is not None: self.t = tone
        return self
    def _v(self, p):
        self.v.append(self.xf @ Vector(p)); return len(self.v) - 1
    def face(self, idx, edge=0.0, tone=None):
        if self.mat not in self.mats: self.mats.append(self.mat)
        self.f.append(tuple(idx)); self.m.append(self.mats.index(self.mat)); self.edge.append(edge); self.tone.append(self.t if tone is None else tone)
    def box(self, c, s, rot=None, bevel=0.01, tone=None):
        """Брусок с фасками. c центр, s размеры, rot матрица 3x3 или углы."""
        hx, hy, hz = s[0] / 2, s[1] / 2, s[2] / 2; b = min(bevel, hx * .9, hy * .9, hz * .9)
        R = Matrix.Identity(3) if rot is None else (rot if isinstance(rot, Matrix) else Matrix.Rotation(rot[2], 3, 'Z') @ Matrix.Rotation(rot[1], 3, 'Y') @ Matrix.Rotation(rot[0], 3, 'X'))
        c = Vector(c); n0 = len(self.v); I = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    for ax in range(3):
                        p = Vector((sx * (hx - (0 if ax == 0 else b)), sy * (hy - (0 if ax == 1 else b)), sz * (hz - (0 if ax == 2 else b))))
                        I[sx, sy, sz, ax] = self._v(c + R @ p)
        t = self.t if tone is None else tone
        for ax in range(3):
            o = [i for i in range(3) if i != ax]
            for s1 in (-1, 1):
                q = []
                for a, bb in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    k = [0, 0, 0]; k[ax] = s1; k[o[0]] = a; k[o[1]] = bb; q.append(I[(*k, ax)])
                if (s1 > 0) == (ax == 1): q.reverse()
                self.face(q, 0.0, t)
        for ax in range(3):
            o = [i for i in range(3) if i != ax]
            for a in (-1, 1):
                for bb in (-1, 1):
                    k1 = [0, 0, 0]; k2 = [0, 0, 0]
                    k1[ax] = -1; k2[ax] = 1
                    for k in (k1, k2): k[o[0]] = a; k[o[1]] = bb
                    self.face((I[(*k1, o[0])], I[(*k2, o[0])], I[(*k2, o[1])], I[(*k1, o[1])]), 1.0, t)
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1): self.face([I[sx, sy, sz, i] for i in range(3)], 1.0, t)
        return range(n0, len(self.v))
    def lathe(self, prof, seg=24, c=(0, 0, 0), axis=(0, 0, 1), arc=TAU, start=0.0, close=False, tone=None, edges=None):
        """Точёная деталь. prof: точки (радиус, высота) снаружи снизу вверх."""
        q = Vector((0, 0, 1)).rotation_difference(Vector(axis).normalized()); c = Vector(c); n0 = len(self.v)
        full = abs(arc - TAU) < 1e-6; cols = seg if full else seg + 1; rows = []
        for r, z in prof:
            if r < 1e-6: rows.append([self._v(c + q @ Vector((0, 0, z)))] * cols)
            else: rows.append([self._v(c + q @ Vector((r * math.cos(start + arc * i / seg), r * math.sin(start + arc * i / seg), z))) for i in range(cols)])
        pairs = list(zip(range(len(prof) - 1), range(1, len(prof)))) + ([(len(prof) - 1, 0)] if close else [])
        for a, b in pairs:
            d = math.hypot(prof[a][0] - prof[b][0], prof[a][1] - prof[b][1])
            e = 1.0 if d < 0.022 else 0.0
            if edges: e = edges.get(a, e)
            for i in range(seg):
                j = (i + 1) % cols
                q4 = [rows[a][i], rows[a][j], rows[b][j], rows[b][i]]
                u = []
                for x in q4:
                    if x not in u: u.append(x)
                if len(u) > 2: self.face(u, e, tone)
        return range(n0, len(self.v))
    def cyl(self, p0, p1, r0, r1=None, seg=16, bevel=0.006, tone=None, caps=True):
        p0, p1 = Vector(p0), Vector(p1); r1 = r0 if r1 is None else r1; L = (p1 - p0).length; b = min(bevel, r0 * .5, r1 * .5, L * .3)
        pr = [(r0, b), (r1, L - b)]
        if caps: pr = [(0, 0), (r0 - b, 0)] + pr + [(r1 - b, L), (0, L)]
        return self.lathe(pr, seg, p0, p1 - p0, tone=tone, edges={1: 1.0, 3: 1.0, 0: 0.0, 4: 0.0} if caps else None)
    def tube(self, pts, r, seg=8, tone=None, closed=False, twist=0.0, caps=True):
        """Труба вдоль ломаной. r число или список."""
        P = [Vector(p) for p in pts]; n = len(P); n0 = len(self.v); up = None; rows = []
        for i in range(n):
            a = P[(i - 1) % n] if (i > 0 or closed) else P[i]; b = P[(i + 1) % n] if (i < n - 1 or closed) else P[i]
            t = (b - a).normalized()
            if up is None:
                up = Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0))
            s = t.cross(up).normalized(); up = s.cross(t).normalized(); rr = r[i] if hasattr(r, '__len__') else r
            rows.append([self._v(P[i] + (s * math.cos(TAU * k / seg + twist * i) + up * math.sin(TAU * k / seg + twist * i)) * rr) for k in range(seg)])
        for i in range(n if closed else n - 1):
            A, B = rows[i], rows[(i + 1) % n]
            for k in range(seg): self.face((A[k], B[k], B[(k + 1) % seg], A[(k + 1) % seg]), 0.0, tone)
        if caps and not closed: self.face(rows[0], 0.4, tone); self.face(rows[-1][::-1], 0.4, tone)
        return range(n0, len(self.v))
    def bolt(self, p, n, r=0.014, h=0.012, tone=None):
        self.lathe([(r * 1.35, 0), (r * 1.35, h * .3), (r, h * .3), (r * .94, h), (0, h)], 6, p, n, tone=tone, edges={2: .8, 3: .5})
    def rivet(self, p, n, r=0.012, tone=None):
        self.lathe([(r, 0), (r * .8, r * .5), (0, r * .75)], 7, p, n, tone=tone, edges={0: .5, 1: .9})
    def grid(self, fn, nu, nv, edge=0.0, tone=None, skip=None, flip=False):
        n0 = len(self.v); P = [[Vector(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]; same = lambda a, b: (a - b).length < 1e-5
        # Сомкнутая сетка сшивается, иначе на стыке виден шов. Ряд, сошедшийся в точку, становится одной точкой.
        loop = nu > 2 and all(same(a, b) for a, b in zip(P[0], P[nu])); pole = [all(same(P[i][j], P[0][j]) for i in range(nu + 1)) for j in range(nv + 1)]; I = []
        for i in range(nu + 1): I.append([I[0][j] if i and (pole[j] or loop and i == nu) else self._v(P[i][j]) for j in range(nv + 1)])
        for i in range(nu):
            for j in range(nv):
                if skip and skip(i, j): continue
                q = [k for n, k in enumerate((I[i][j], I[i + 1][j], I[i + 1][j + 1], I[i][j + 1])) if not (n == 1 and pole[j] or n == 2 and pole[j + 1])]
                if len(set(q)) > 2: self.face(q[::-1] if flip else q, edge, tone)
        return range(n0, len(self.v))
    def leakmask(self, fn):
        """fn(точка) -> сила потёка 0..1, вызывается при сборке."""
        self.leak_fn = fn
    def build(self, parent=None, angle=38, collection=None):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata([p - self.origin for p in self.v], [], self.f); me.validate(clean_customdata=False)
        for m in self.mats: me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        ob = bpy.data.objects.new(self.name, me); (collection or bpy.context.scene.collection).objects.link(ob)
        if len(me.polygons) != len(self.f): raise RuntimeError(f'{self.name}: потеряны грани {len(self.f)} -> {len(me.polygons)}')
        me.polygons.foreach_set('material_index', self.m)
        me.polygons.foreach_set('use_smooth', [True] * len(self.f))
        import bmesh
        bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=[f for f in bm.faces]) if getattr(self, 'recalc', True) else None
        bm.to_mesh(me); bm.free()
        me.set_sharp_from_angle(angle=math.radians(angle))
        ob.location = self.origin - (parent.matrix_world.translation if parent else Vector())
        if parent: ob.parent = parent
        ob['part'] = True; PARTS[self.name] = self; bpy.context.view_layer.update()
        return ob

PARTS = {}

def empty(name, loc, parent=None):
    o = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(o)
    o.location = Vector(loc) - (parent.matrix_world.translation if parent else Vector())
    if parent: o.parent = parent
    bpy.context.view_layer.update(); return o

def bake(rays=28, dist=1.2, only=None, others=True):
    """Затенение лучами по всей сцене и запись цвета вершин."""
    obs = [o for o in bpy.data.objects if o.type == 'MESH']
    V, F, off = [], [], 0
    for o in obs:
        mw = o.matrix_world; V += [mw @ v.co for v in o.data.vertices]; F += [[i + off for i in p.vertices] for p in o.data.polygons]; off = len(V)
    bvh = BVHTree.FromPolygons(V, F)
    dirs = []
    for i in range(rays):
        z = math.sqrt((i + .5) / rays); a = i * 2.39996; r = math.sqrt(1 - z * z); dirs.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    for o in obs:
        if only and o.name not in only: continue
        me = o.data; mw = o.matrix_world; n = len(me.vertices); ao = np.ones(n, np.float32); part = PARTS.get(o.name)
        lk = np.zeros(n, np.float32); fn = getattr(part, 'leak_fn', None) if part else None
        for v in me.vertices:
            p = mw @ v.co; nn = v.normal; q = Vector((0, 0, 1)).rotation_difference(nn); s = 0.0
            for d in dirs:
                h = bvh.ray_cast(p + nn * 0.006, q @ d, dist)
                if h[3] is not None: s += 1 - (h[3] / dist) ** .7
            ao[v.index] = 1 - s / rays
            if fn: lk[v.index] = fn(p)
        at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); nl = len(me.loops)
        li = np.empty(nl, np.int32); me.loops.foreach_get('vertex_index', li)
        col = np.ones((nl, 4), np.float32); col[:, 0] = ao[li]
        if part:
            tot = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('loop_total', tot)
            col[:, 1] = np.repeat(np.array(part.edge, np.float32), tot); col[:, 2] = np.repeat(np.array(part.tone, np.float32), tot)
        col[:, 3] = lk[li]
        at.data.foreach_set('color', col.ravel()); me.color_attributes.active_color = at

def export(path, names=None):
    out = ROOT + '/' + path; os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True, export_animations=False, export_vertex_color='ACTIVE',
                              export_active_vertex_color_when_no_material=True, export_all_vertex_colors=False, export_materials='EXPORT', export_texcoords=False, export_extras=True)
    tot = 0
    for o in bpy.data.objects:
        if o.type == 'MESH': tot += sum(len(p.vertices) - 2 for p in o.data.polygons)
    print('MODEL', path, 'треугольников', tot, 'объектов', len(bpy.data.objects))

def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def polar(r, a, z=0.0): return Vector((r * math.cos(a), r * math.sin(a), z))

Z_ = Vector((0, 0, 1))
def gear(p, c, axis, r, w, teeth, hub=.035, spokes=0, tone=.5):
    """Шестерня с настоящими зубьями."""
    ax = Vector(axis).normalized(); q = Z_.rotation_difference(ax); c = Vector(c); d = r * TAU / teeth
    rim = []
    for i in range(teeth):
        a = TAU * i / teeth
        for da, rr in ((-.30, r * .88), (-.16, r), (.16, r), (.30, r * .88)): rim.append((rr, a + da * TAU / teeth))
    lo, hi = [], []
    for rr, a in rim:
        lo.append(p._v(c + q @ Vector((rr * math.cos(a), rr * math.sin(a), -w / 2)))); hi.append(p._v(c + q @ Vector((rr * math.cos(a), rr * math.sin(a), w / 2))))
    n = len(rim); inner = r * .74
    for i in range(n): j = (i + 1) % n; p.face((lo[i], lo[j], hi[j], hi[i]), .8 if i % 4 == 1 else .25, tone)
    for ring, zz, fl in ((lo, -w / 2, True), (hi, w / 2, False)):
        ir = [p._v(c + q @ Vector((inner * math.cos(a), inner * math.sin(a), zz))) for _, a in rim]
        ir2 = [p._v(c + q @ Vector((inner * .97 * math.cos(a), inner * .97 * math.sin(a), zz * .55))) for _, a in rim]
        ir3 = [p._v(c + q @ Vector((hub * math.cos(a), hub * math.sin(a), zz * .55))) for _, a in rim]
        for i in range(n):
            j = (i + 1) % n
            for A, B, e in ((ring, ir, .1), (ir, ir2, .5), (ir2, ir3, 0)): p.face((A[i], B[i], B[j], A[j]), e, tone)
    p.lathe([(0, -w * .8), (hub * 1.5, -w * .8), (hub * 1.6, -w * .7), (hub * 1.6, w * .7), (hub * 1.5, w * .8), (0, w * .8)], 16, c, ax, tone=tone, edges={1: 1, 3: 1})
