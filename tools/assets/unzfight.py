"""Мерцание поверхностей. Находит детали, лежащие в одной плоскости, и раздвигает их на 2 мм.
unzfight.py [--fix] набор ...   Наборы ниже: первая модель чинится, остальные только соседи. Без имён проверяет все.
Запускать после каждой сборки моделей в Blender."""
import sys, os, json, struct, numpy as np
from collections import defaultdict
TOL, GAP = 0.0012, 0.0021
T = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
N = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def at(x=0, y=0, z=0, turn=0.0):
    c, s = np.cos(turn), np.sin(turn); M = np.eye(4); M[:3, :3] = [[c, 0, s], [0, 1, 0], [-s, 0, c]]; M[:3, 3] = [x, y, z]; return M
SHOP, CARD, O = at(0, 8.055, -5.05), at(-5.72, 20.6, 0, np.pi / 2), at()
SETS = {
    'station': [('station', O)], 'workshop': [('workshop', SHOP), ('station', O)], 'card_room': [('card_room', CARD), ('station', O)],
    'harpoon': [('harpoon', O)], 'lightgun': [('lightgun', O)], 'rifle': [('rifle', O)], 'rod': [('rod', O)], 'lever': [('lever', O)], 'watch': [('watch', O)],
    'dock_gear': [('dock_gear', O)], 'upg_light': [('upg_light', O), ('station', O)], 'upg_shop': [('upg_shop', SHOP), ('workshop', SHOP)], 'upg_harpoon': [('upg_harpoon', O), ('harpoon', O)],
    'rack': [('rack', O)], 'board': [('board', O)], 'home': [('home', O)], 'raft': [('raft', O)], 'walls': [('walls', O)],
}
# Прячется, пока видна комната, или никогда не видно вместе.
APART = {'workshop': ('tower_out', 'gallery'), 'card_room': ('tower_out', 'gallery'), 'upg_shop': ()}
# Детали, которые игра ставит на место сама. В файле они лежат в одной точке, сравнивать их там нельзя: так однажды развалилась удочка.
def rod_place(n):
    p = n.split('_'); M = np.diag([1.65, 1.0, 1.65, 1.0])           # числа из src/world/rod.gd: SEG, THICK, место катушки
    if p[0] == 'rod' and p[-1].isdigit(): M[1, 3] = .27 * int(p[2])
    if p[0] == 'reel': M[1, 1] = 1.65; M[:3, 3] = 0, .44, .108 + .009 * int(p[1])
    return M
PLACE = {'rod': rod_place}
# Подвижные и сменные узлы: проверяются только сами с собой.
LOOSE = {'rod': ('float', 'rod_bell', '_crank'), 'walls': ('tower_',), 'upg_light': ('_head', '_ant'), 'dock_gear': ('lift_platform', 'crane_hook')}
# Показывается только текущая ступень (Gear.SINGLE), остальные улучшения копятся и видны вместе.
SINGLE = {'upg_harpoon': ('rope', 'tip', 'sight'), 'rifle': ('barrel', 'bolt', 'sight', 'stock', 'magazine'), 'rod': ('rod', 'reel')}
def swaps(title, a, b):
    if a == b: return False
    if any(w in n for w in LOOSE.get(title, ()) for n in (a, b)): return True
    # Табличка на двух языках: видна одна надпись.
    if {a[:4], b[:4]} == {'t_ru', 't_en'}: return True
    p, q = a.split('_'), b.split('_')
    return p[0] == q[0] and p[0] in SINGLE.get(title, ()) and len(p) > 1 and len(q) > 1 and p[1] != q[1]
class Glb:
    def __init__(s, name, M):
        s.path = f'assets/models/{name}.glb'; b = open(s.path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
        s.j = json.loads(b[20:20 + n]); s.bin = bytearray(b[28 + n:28 + n + struct.unpack('<I', b[20 + n:24 + n])[0]]); s.name = name; s.parts = []; s.moved = 0
        for i in s.j['scenes'][s.j.get('scene', 0)]['nodes']: s.walk(i, M)
    def acc(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); k = N[a['type']]; t = np.dtype(T[a['componentType']]); st = v.get('byteStride', 0) or t.itemsize * k
        return np.lib.stride_tricks.as_strided(np.frombuffer(s.bin, t, (a['count'] - 1) * st // t.itemsize + k, o), (a['count'], k), (st, t.itemsize), writeable=True)
    def walk(s, i, P):
        x = s.j['nodes'][i]; L = np.eye(4)
        if 'matrix' in x: L = np.array(x['matrix']).reshape(4, 4).T
        else:
            a, b, c, d = x.get('rotation', [0, 0, 0, 1])
            L[:3, :3] = np.array([[1 - 2 * (b * b + c * c), 2 * (a * b - c * d), 2 * (a * c + b * d)], [2 * (a * b + c * d), 1 - 2 * (a * a + c * c), 2 * (b * c - a * d)], [2 * (a * c - b * d), 2 * (b * c + a * d), 1 - 2 * (a * a + b * b)]]) * np.array(x.get('scale', [1, 1, 1])); L[:3, 3] = x.get('translation', [0, 0, 0])
        W = P @ L
        if s.name in PLACE: W = W @ PLACE[s.name](x.get('name', '?'))
        if 'mesh' in x:
            for p in s.j['meshes'][x['mesh']]['primitives']:
                assert s.j['accessors'][p['attributes']['POSITION']]['componentType'] == 5126
                s.parts.append((x.get('name', '?'), s.j['materials'][p['material']]['name'] if 'material' in p else '?', p['attributes']['POSITION'], s.acc(p['indices']).astype(np.int64).reshape(-1, 3), W))
        for c in x.get('children', []): s.walk(c, W)
    def save(s):
        for i, a in enumerate(s.j['accessors']):
            if 'min' in a and a['type'] == 'VEC3' and a['componentType'] == 5126: v = s.acc(i); a['min'], a['max'] = [float(q) for q in v.min(0)], [float(q) for q in v.max(0)]
        t = json.dumps(s.j, separators=(',', ':'), ensure_ascii=False).encode(); t += b' ' * (-len(t) % 4); b = bytes(s.bin)
        open(s.path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(b)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(b), b'BIN\0') + b)
def islands(V, F):
    """Связные куски: вершины с одним местом считаются одной. Возвращает номер куска на треугольник и замкнут ли он."""
    _, w = np.unique(np.round(V, 5), axis=0, return_inverse=True); w = w.ravel(); f = w[F]; lab = np.arange(w.max() + 1)
    while True:
        m = lab[f].min(1); new = lab.copy(); np.minimum.at(new, f.ravel(), np.repeat(m, 3)); new = new[new]
        if (new == lab).all(): break
        lab = new
    tri = lab[f[:, 0]]; e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); own = np.tile(tri, 3)
    u, inv, cnt = np.unique(e, axis=0, return_inverse=True, return_counts=True); edge = np.zeros(lab.max() + 1, bool); edge[own[cnt[inv.ravel()] == 1]] = True
    return tri, lab[w], ~edge
def overlap(P, Q):
    c = lambda a, b: a[0] * b[1] - a[1] * b[0]
    if c(Q[1] - Q[0], Q[2] - Q[0]) < 0: Q = Q[::-1]
    out = list(P)
    for i in range(3):
        a, e = Q[i], Q[(i + 1) % 3] - Q[i]; res = []; s = [c(e, p - a) for p in out]
        for k in range(len(out)):
            q = (k + 1) % len(out)
            if s[k] >= 0: res.append(out[k])
            if s[k] * s[q] < 0: res.append(out[k] + (out[q] - out[k]) * (s[k] / (s[k] - s[q])))
        out = res
        if len(out) < 3: return 0.0
    o = np.array(out); return .5 * abs(np.dot(o[:, 0], np.roll(o[:, 1], -1)) - np.dot(o[:, 1], np.roll(o[:, 0], -1)))
def scan(files, title):
    """Пары кусков, которые мерцают: [площадь, направление, где]"""
    tr, isl, info = [], [], []
    for g in files:
        for k, (node, mat, pos, F, W) in enumerate(g.parts):
            if g is not files[0] and node in APART.get(title, ()): continue
            V = g.acc(pos).astype(np.float64) @ W[:3, :3].T + W[:3, 3]; tri, vert, shut = islands(V, F); ids, r = np.unique(tri, return_inverse=True); base = len(info)
            t = V[F]; ar = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) / 2; size = np.bincount(r.ravel(), ar)
            for q, i in enumerate(ids): info.append((g, k, i, vert, bool(shut[i]), size[q]))
            tr.append(t); isl.append(base + r.ravel())
    t, isl = np.concatenate(tr), np.concatenate(isl); n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]); a = np.linalg.norm(n, axis=1); ok = a > 1e-6; t, isl, n = t[ok], isl[ok], n[ok] / a[ok, None]
    big = np.where(np.abs(n[:, 0]) > .05, n[:, 0], np.where(np.abs(n[:, 1]) > .05, n[:, 1], n[:, 2])); sn = n * np.where(big < 0, -1, 1)[:, None]; mid = t.mean(1); d = (mid * sn).sum(1); lo, hi = t.min(1), t.max(1); pairs = set()
    for shift in (0, .5):
        # Плоскости раскладываются по корзинам дважды со сдвигом, чтобы пара не потерялась на границе.
        key = np.column_stack([np.floor(sn * 30 + shift), np.floor(d / .012 + shift)]).astype(np.int64); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); order = np.argsort(inv, kind='stable'); cut = np.flatnonzero(np.diff(inv[order])) + 1
        for grp in np.split(order, cut):
            if len(grp) < 2: continue
            grp = grp[np.argsort(lo[grp, 0])]
            for q in range(len(grp) - 1):
                i = grp[q]; js = grp[q + 1:]; js = js[:np.searchsorted(lo[js, 0], hi[i, 0] + TOL)]
                if not len(js): continue
                js = js[(isl[js] != isl[i]) & (lo[js, 1] < hi[i, 1] + TOL) & (hi[js, 1] > lo[i, 1] - TOL) & (lo[js, 2] < hi[i, 2] + TOL) & (hi[js, 2] > lo[i, 2] - TOL)]
                if not len(js): continue
                js = js[(np.abs(sn[js] @ sn[i]) > .9998) & (np.abs((t[js] - t[i, 0]) @ sn[i]).max(1) < TOL)]
                pairs.update((min(i, j), max(i, j)) for j in js)
    out = {}
    for i, j in pairs:
        if swaps(title, *(info[isl[q]][0].parts[info[isl[q]][1]][0] for q in (i, j))): continue
        same = n[i] @ n[j] > 0; ci, cj = info[isl[i]][4], info[isl[j]][4]
        if not same and ci and cj: continue        # два тела просто стоят друг на друге, стык не виден
        if info[isl[i]][0] is not files[0] and info[isl[j]][0] is not files[0]: continue
        ax = [q for q in range(3) if q != np.argmax(np.abs(sn[i]))]; s = overlap(t[i][:, ax], t[j][:, ax])
        if s < 1e-8: continue
        k = (min(isl[i], isl[j]), max(isl[i], isl[j])); v = n[i] if ci or not cj else n[j]; r = out.setdefault((k, tuple(np.round(v * 8))), [0, v, mid[i]]); r[0] += s
    return {k: r for k, r in out.items() if r[0] > 6e-6}, info      # мельче 6 мм² не видно
def run(title, fix):
    files = [Glb(a, M) for a, M in SETS[title]]; first = None
    for step in range(9):
        out, info = scan(files, title); total = sum(r[0] for r in out.values())
        if first is None: first = (len(out), total, sorted(((r[0], info[k[0][0]], info[k[0][1]], r[2]) for k, r in out.items()), key=lambda x: -x[0])[:7])
        if not fix or not out: break
        push = defaultdict(list)
        for (k, _), (s, v, _) in out.items():
            a, b = info[k[0]], info[k[1]]; who = k[0] if (a[5], k[0]) <= (b[5], k[1]) else k[1]
            if info[who][0] is not files[0]: who = k[0] if who == k[1] else k[1]
            push[who].append((s, v))
        for who, vs in push.items():
            g, k, lab, vert, _, _ = info[who]; use = []
            for s, v in sorted(vs, key=lambda x: -x[0]):
                if all(abs(v @ u) < .5 for u in use): use.append(v)
            # Дальше четвёртого шага качается на месте: цепочка соседей не должна уползать.
            W = g.parts[k][4]; mv = np.linalg.inv(W[:3, :3]) @ (sum(use) * GAP * (1 + .35 * min(step, 3)) * (1 if step < 4 else (-.6, .75)[step % 2])); V = g.acc(g.parts[k][2]); V[vert == lab] += mv.astype(np.float32); g.moved += 1
    print('%-12s было пар %4d, %.3f м²  ->  осталось %d, %.4f м²%s' % (title, first[0], first[1], len(out), total, ', сдвинуто %d' % files[0].moved if fix else ''), flush=True)
    for s, a, b, w in first[2]: print('      %.3f м² у %s: %s | %s' % (s, np.round(w, 1), '/'.join(a[0].parts[a[1]][:2]), '/'.join(b[0].parts[b[1]][:2])))
    if fix and files[0].moved: files[0].save()
if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    for name in args or SETS: run(name, '--fix' in sys.argv)
