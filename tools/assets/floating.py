"""Ищет висящее в воздухе: куски сцены, которые ни к чему не прикасаются. Запуск: py.sh floating.py папка [зазор=0.02]
Файлы делает `godot --headless --fixed-fps 60 --path . -- auto=solid out=папка stage=N`."""
import sys, struct, os, numpy as np
folder = sys.argv[1]; H = float(sys.argv[2]) if len(sys.argv) > 2 else .02
def read(p):
    d = open(p, 'rb').read(); i = 0; out = []
    while i < len(d):
        n, = struct.unpack_from('<I', d, i); i += 4; name = d[i:i + n].decode(); i += n; k, = struct.unpack_from('<I', d, i); i += 4
        out.append((name, np.frombuffer(d, '<f4', k * 3, i).reshape(-1, 3, 3).astype(np.float64))); i += k * 12
    # Невидимые сетки для теней и полотнища моря и луча не опора.
    return [(n, t) for n, t in out if not n.endswith('_shadow') and len(t) and np.abs(t).max() < 1000 and (t.max((0, 1)) - t.min((0, 1))).max() < 60]
def find(par, x):
    while True:
        y = par[x]
        if (y == x).all(): return x
        x = par[y]
def union(par, a, b):
    """Объединяет много пар сразу: метка всегда спускается к меньшей."""
    while len(a):
        a, b = find(par, a), find(par, b); m = a != b; a, b = a[m], b[m]
        if not len(a): break
        np.minimum.at(par, np.maximum(a, b), np.minimum(a, b))
def parts(meshes):
    """Связные куски: вершины, сваренные с точностью до 0,2 мм внутри одной сетки."""
    T = np.concatenate([m[1] for m in meshes]); mesh = np.repeat(np.arange(len(meshes)), [len(m[1]) for m in meshes])
    key = np.round(T.reshape(-1, 3) / 2e-4).astype(np.int64); key = np.concatenate([key, np.repeat(mesh, 3)[:, None]], 1)
    o = np.lexsort(key.T); s = key[o]; new = np.concatenate([[True], (s[1:] != s[:-1]).any(1)]); vid = np.empty(len(o), np.int64); vid[o] = np.cumsum(new) - 1; vid = vid.reshape(-1, 3)
    par = np.arange(vid.max() + 1); union(par, vid[:, 0], vid[:, 1]); union(par, vid[:, 0], vid[:, 2]); lab = find(par, vid[:, 0]); _, lab = np.unique(lab, return_inverse=True); return T, mesh, lab
def sample(T, lab, h):
    """Точки по поверхности с шагом не больше h. Узкие треугольники делятся вдоль и поперёк отдельно."""
    e = np.stack([np.sqrt(((T[:, (i + 1) % 3] - T[:, (i + 2) % 3]) ** 2).sum(1)) for i in range(3)], 1); s = e.argmin(1); r = np.arange(len(T)); A, B, C = T[r, s], T[r, (s + 1) % 3], T[r, (s + 2) % 3]
    grid = lambda x: np.where(x < 8, np.maximum(1, x), np.ceil(x / 8) * 8).astype(int)   # соседние размеры считаются вместе
    n = grid(np.ceil(e.max(1) / h)) * 100000 + grid(np.ceil(e.min(1) / h)); cells = []; o = np.argsort(n); ns = n[o]; cut = np.nonzero(np.diff(ns))[0] + 1
    for idx in np.split(o, cut):
        nu, nv = n[idx[0]] // 100000, n[idx[0]] % 100000; u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1), indexing='ij'); u, v = u.ravel()[None, :, None], v.ravel()[None, :, None]; step = max(1, 3000000 // u.size)
        for c in range(0, len(idx), step):
            i = idx[c:c + step]; p = A[i][:, None] * (1 - u) + u * (B[i][:, None] * (1 - v) + C[i][:, None] * v); q = np.floor(p / h).astype(np.int64) + (1 << 19)
            key = ((q[..., 0] << 40) | (q[..., 1] << 20) | q[..., 2]).ravel(); L = np.repeat(lab[i], u.size); cells.append(uniq(key, L))
    return uniq(np.concatenate([c[0] for c in cells]), np.concatenate([c[1] for c in cells]))
def uniq(k, l): o = np.lexsort((l, k)); k, l = k[o], l[o]; m = np.concatenate([[True], (k[1:] != k[:-1]) | (l[1:] != l[:-1])]); return k[m], l[m]
def sample_points(T):
    """По семь точек на треугольник: для приблизительного зазора."""
    w = np.array([[1, 0, 0], [0, 1, 0], [0, 0, 1], [.5, .5, 0], [0, .5, .5], [.5, 0, .5], [1 / 3, 1 / 3, 1 / 3]]); return np.einsum('ki,nij->nkj', w, T).reshape(-1, 3)
def groups(T, lab, h):
    k, l = sample(T, lab, h); par = np.arange(lab.max() + 1); m = k[1:] == k[:-1]; union(par, l[1:][m], l[:-1][m]); first = np.concatenate([[True], ~m]); k, l = k[first], l[first]
    for d in [(a, b, c) for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1) if (a, b, c) > (0, 0, 0)]:
        q = k + (d[0] << 40) + (d[1] << 20) + d[2]; i = np.minimum(np.searchsorted(k, q), len(k) - 1); m = k[i] == q; union(par, l[m], l[i[m]])
    return find(par, np.arange(len(par)))
for f in sorted(os.listdir(folder)):
    if not f.endswith('.bin'): continue
    ms = read(folder + '/' + f); T, mesh, lab = parts(ms); g = groups(T, lab, H)[lab]; area = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) / 2
    ids, inv = np.unique(g, return_inverse=True); A = np.bincount(inv, area); big = A.argmax(); print('== %s: сеток %d, кусков %d, групп %d, главная %.0f м2' % (f, len(ms), lab.max() + 1, len(ids), A[big])); rows = []
    P = sample_points(T); own = np.repeat(inv, 7)
    for k in np.nonzero(np.arange(len(ids)) != big)[0]:
        m = inv == k; p = T[m].reshape(-1, 3); a, b = p.min(0), p.max(0); q = P[own == k][::max(1, int((own == k).sum() // 600))]; near = (own != k) & (P > a - 1.2).all(1) & (P < b + 1.2).all(1); R = P[near]; gap, way = 9.0, ''
        for c in range(0, len(R), 20000):
            d = np.linalg.norm(q[:, None] - R[None, c:c + 20000], axis=2); i, j = np.unravel_index(d.argmin(), d.shape)
            if d[i, j] < gap: gap, w = d[i, j], R[c + j] - q[i]; way = 'xyz'[np.abs(w).argmax()] + ('+' if w[np.abs(w).argmax()] > 0 else '-')
        rows.append((A[k], gap * 100, way, ' '.join('%.2f' % v for v in (a + b) / 2), 'x'.join('%.2f' % v for v in b - a), ', '.join(sorted({ms[i][0][-46:] for i in np.unique(mesh[m])})[:3])))
    seen = {}
    for r in sorted(rows, reverse=True):
        key = (round(r[0], 3), r[5]); seen[key] = seen.get(key, 0) + 1
        if seen[key] <= 2: print('  %.3f м2  зазор ~%.0f см %s  центр %s  размер %s  %s' % r)
    for key, n in seen.items():
        if n > 2: print('  и ещё %d таких же: %.3f м2 %s' % (n - 2, *key))
