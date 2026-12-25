"""Ищет сквозные щели: из сотен точек на лестнице, у лампы и в комнатах смотрит во все стороны и ловит лучи,
которые ушли сквозь стену мимо окон и дверей. Запуск: tools/blender/bl.sh tools/blender/holes.py папка [well|card|shop]
Папку делает `godot --headless --fixed-fps 60 --path . -- auto=solid out=папка stage=3 [look=N]`."""
import sys, os, math, json, random, struct, collections
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tower import OPEN, PROFILE_, STAIR_A0, EXIT_A, WELL_R, DRUM_R, GAL_Z
A = sys.argv[sys.argv.index('--') + 1:]; folder = A[0]; places = A[1:] or ['well', 'card', 'shop']
D = math.radians
def read(p):
    d = open(p, 'rb').read(); i = 0
    while i < len(d):
        n, = struct.unpack_from('<I', d, i); i += 4; name = d[i:i + n].decode(); i += n; k, = struct.unpack_from('<I', d, i); i += 4
        t = np.frombuffer(d, '<f4', k * 3, i).reshape(-1, 3, 3); i += k * 12
        if not name.endswith('_shadow') and len(t) and np.abs(t).max() < 1000: yield name, t
def rise(t):
    for (t0, h0), (t1, h1) in zip(PROFILE_, PROFILE_[1:]):
        if t <= t1: return h0 + (h1 - h0) * (t - t0) / (t1 - t0)
def sphere(n):
    o = random.random() * 9
    for i in range(n): y = 1 - 2 * (i + .5) / n; r = math.sqrt(1 - y * y); a = i * 2.39996 + o; yield Vector((r * math.cos(a), y, r * math.sin(a)))
def turn(a, b): return abs((a - b + math.pi) % math.tau - math.pi)
random.seed(4); bad = 0
for place in places:
    names, T, who = [], [], []
    panes = []
    for n, t in read('%s/%s.bin' % (folder, place)):
        if n.endswith('_glass') or 'glass' in n.split('/')[-1]: panes.append(t); continue
        who += [len(names)] * len(t); names.append(n); T.append(t)
    P = np.concatenate(panes); glass = BVHTree.FromPolygons(P.reshape(-1, 3).tolist(), np.arange(len(P) * 3).reshape(-1, 3).tolist(), all_triangles=True)
    T = np.concatenate(T); N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); tree = BVHTree.FromPolygons(T.reshape(-1, 3).tolist(), np.arange(len(T) * 3).reshape(-1, 3).tolist(), all_triangles=True)
    def look(e, d):
        """Первая грань. В башне изнанка не считается стеной: сквозь неё видно чужой слой."""
        far = 0.0; p = e
        for _ in range(24):
            q, _n, i, s = tree.ray_cast(p, d, 80)
            if i is None: return None, None
            far += s
            if place != 'well' or N[i] @ np.array(d) > 0: return i, e + d * far
            p = q + d * 1e-3; far += 1e-3
        return None, None
    eyes = []
    if place == 'well':
        eyes = [Vector((r * math.cos(STAIR_A0 + D(t)), rise(t) + 1.7, -r * math.sin(STAIR_A0 + D(t)))) for t in range(0, 900, 15) for r in (.75, 1.75)]
        eyes += [Vector((r * math.cos(D(a)), 25.7, -r * math.sin(D(a)))) for a in range(20, 256, 20) for r in (.9, 1.75)] + [Vector((r * math.cos(D(a)), 25.0, -r * math.sin(D(a)))) for a in range(20, 256, 40) for r in (1.2,)]
    else:
        room = [n for n in names if n.endswith({'card': 'card_room', 'shop': 'workshop'}[place] + '/room')]; mid = T[[i for i, w in enumerate(who) if names[w] in room]].reshape(-1, 3); lo, hi = mid.min(0), mid.max(0); top = T[[i for i, w in enumerate(who) if names[w] == room[0][:-4] + 'trim']].reshape(-1, 3)[:, 1].max(); c = (lo + hi) / 2; k = .36 if place == 'shop' else .24   # средняя комната круглая
        eyes = [Vector((c[0] + x * (hi[0] - lo[0]) * k, lo[1] + h, c[2] + z * (hi[2] - lo[2]) * k)) for x in (-1, 0, 1) for z in (-1, 0, 1) for h in (1.7, 1.0)]
    out = collections.defaultdict(list); rays = 0
    for e in eyes:
        for d in sphere(900 if place == 'well' else 2500):
            i, q = look(e, d); rays += 1
            if place == 'well':
                # где луч пересекает стену колодца
                a, b, k = d.x ** 2 + d.z ** 2, e.x * d.x + e.z * d.z, e.x ** 2 + e.z ** 2 - (DRUM_R + .02) ** 2
                if a < 1e-6: continue
                s = (-b + math.sqrt(b * b - a * k)) / a; w = e + d * s
                if q is not None and (q - e).length < s + .02: continue
                g = math.atan2(-w.z, w.x); h = w.y
                if h > 25.9 or h < 8.0: continue                                    # стёкла фонаря и настил
                if any(turn(g, o[0]) * DRUM_R < o[3] + .20 and o[1] - .2 < h < o[2] + .2 for o in OPEN): continue
                if turn(g, EXIT_A) * DRUM_R < .56 and h > GAL_Z - .05: continue
                if turn(g, math.pi / 2) * DRUM_R < .72 and h < 10.3 or turn(g, math.pi) * DRUM_R < .72 and 20.4 < h < 23.0: continue
                key = (round(math.degrees(g) / 12) * 12 % 360, round(h * 2) / 2)
            else:
                if q is not None and all(lo[j] - .6 < q[j] < (top if j == 1 else hi[j]) + .6 for j in range(3)): continue
                if q is not None and math.hypot(q.x, q.z) < 2.4: continue                # через дверь виден колодец
                if glass.ray_cast(e, d, 80)[2] is not None: continue                     # окно
                key = (round(math.degrees(math.atan2(-(d.z), d.x)) / 12) * 12 % 360, round(math.degrees(math.asin(d.y)) / 10) * 10)
            out[key].append((names[who[i]].split('/')[-1] if i is not None else 'небо', e, d))
    print('== %s: точек %d, лучей %d, сквозь стену %d' % (place, len(eyes), rays, sum(map(len, out.values()))))
    bad += len(out)
    for key, v in sorted(out.items(), key=lambda x: -len(x[1]))[:14]:
        print('  угол %3d, %s %5.1f: лучей %3d, видно %s, глаз %.2f %.2f %.2f, взгляд %.2f %.2f %.2f' % (key[0], 'высота' if place == 'well' else 'наклон', key[1], len(v), dict(collections.Counter(x[0] for x in v).most_common(3)), *max(v, key=lambda x: x[0] == 'небо')[1], *max(v, key=lambda x: x[0] == 'небо')[2]))
print('мест со щелями:', bad)
