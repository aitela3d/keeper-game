"""Ищет швы на моделях: края сетки сошлись в одной точке, а свет или цвет по разные стороны разный.
Запуск: tools/py.sh tools/assets/seams.py [assets/models/имя.glb …]. Углы круче 38° задуманы как рёбра и не считаются."""
import sys, os, json, struct, glob, numpy as np
CT = {5120: 'i1', 5121: 'u1', 5122: 'i2', 5123: 'u2', 5125: 'u4', 5126: 'f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def load(path):
    b = open(path, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20 + n]); B = b[20 + n + 8:]
    def acc(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = np.dtype(CT[a['componentType']]); c = NC[a['type']]; o = v.get('byteOffset', 0) + a.get('byteOffset', 0); s = v.get('byteStride') or t.itemsize * c
        r = np.lib.stride_tricks.as_strided(np.frombuffer(B, t, offset=o, count=(s * (a['count'] - 1)) // t.itemsize + c), (a['count'], c), (s, t.itemsize)).astype(float)
        return r / np.iinfo(t).max if a.get('normalized') else r
    for nd in g['nodes']:
        if 'mesh' not in nd: continue
        for p in g['meshes'][nd['mesh']]['primitives']:
            at = p['attributes']
            if 'NORMAL' not in at: continue
            m = g['materials'][p['material']]['name'] if 'material' in p else '-'
            yield nd.get('name', '?'), m, acc(at['POSITION']), acc(at['NORMAL']), acc(at['COLOR_0']) if 'COLOR_0' in at else None, acc(p['indices'])[:, 0].astype(int).reshape(-1, 3)
def check(P, N, C, I):
    e = np.sort(np.concatenate([I[:, [0, 1]], I[:, [1, 2]], I[:, [2, 0]]]), 1); u, n = np.unique(e, axis=0, return_counts=True); b = u[n == 1]
    if not len(b): return []
    q = np.unique(np.round(P / 1e-4), axis=0, return_inverse=True)[1].ravel(); k = q[b]; f = k[:, 0] > k[:, 1]; b[f] = b[f][:, ::-1]; k = np.sort(k, 1); o = np.lexsort((k[:, 1], k[:, 0])); b, k = b[o], k[o]
    m = np.nonzero((k[1:] == k[:-1]).all(1) & (k[1:, 0] != k[1:, 1]))[0]; A, D = b[m], b[m + 1]; L = np.linalg.norm(P[A[:, 0]] - P[A[:, 1]], axis=1)
    ang = np.degrees(np.arccos(np.clip((N[A] * N[D]).sum(2), -1, 1))).max(1); bad = (ang > 4) & (ang < 37); out = []
    if bad.any(): out.append((L[bad].sum(), 'свет', np.median(ang[bad]), P[A[bad][0, 0]]))
    if C is not None:
        d = np.abs(C[A] - C[D])[:, :, 0].max(1); cb = (d > .06) & (ang < 4)
        if cb.any(): out.append((L[cb].sum(), 'тень', np.median(d[cb]) * 100, P[A[cb][0, 0]]))
    return out
rows = []
for f in sys.argv[1:] or sorted(glob.glob('assets/models/*.glb')):
    for name, mat, P, N, C, I in load(f):
        for L, w, a, at in check(P, N, C, I):
            if L > .08: rows.append((L, os.path.basename(f), name, mat, w, a, at))
for r in sorted(rows, key=lambda r: -r[0]): print('%6.2f м  %-16s %-18s %-12s %s %.0f  у %s' % (*r[:6], ' '.join('%.2f' % v for v in r[6])))
print('всего', len(rows))
