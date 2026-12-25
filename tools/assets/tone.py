"""Обратный тонмаппер: какой линейный цвет сцены даёт нужный цвет экрана. tone.py '#a8b9ca' ..."""
import sys, os
import numpy as np, OpenImageIO as oiio
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
NPY = ROOT + '/tools/assets/tone.npy'
def lut():
    if os.path.exists(NPY): return np.load(NPY)
    a = oiio.ImageBuf(ROOT + '/docs/shots/tmp/calib.png').get_pixels(oiio.FLOAT)[..., :3]
    h, w = a.shape[:2]; ys = ((np.arange(96) + .5) * h / 96).astype(int); xs = (w / 2 + ((np.arange(144) + .5) / 144 - .5) * 1.5 * h).astype(int)
    t = a[ys][:, xs].reshape(24, 24, 24, 3); np.save(NPY, t); return t
T = lut(); G = T.transpose(2, 1, 0, 3)   # [r][g][b]
def fwd(lin):
    p = np.clip((np.log2(np.maximum(lin, 2 ** -9)) + 9) / 12 * 23, 0, 22.999); i = p.astype(int); f = p - i; o = 0
    for c in range(8):
        d = [(c >> k) & 1 for k in range(3)]
        o = o + np.prod([f[k] if d[k] else 1 - f[k] for k in range(3)]) * G[i[0] + d[0], i[1] + d[1], i[2] + d[2]]
    return o
def inv(rgb):
    rgb = np.asarray(rgb, float); d = ((G - rgb) ** 2).sum(-1); i = np.unravel_index(d.argmin(), d.shape)
    x = np.array(i, float) / 23 * 12 - 9
    for _ in range(60):
        r = fwd(2 ** x) - rgb; J = np.array([(fwd(2 ** (x + e)) - fwd(2 ** (x - e))) / .1 for e in np.eye(3) * .05]).T
        x -= np.linalg.lstsq(J + np.eye(3) * 1e-4, r, rcond=None)[0] * .7; x = np.clip(x, -9, 3)
    return 2 ** x
if __name__ == '__main__':
    for s in sys.argv[1:]:
        c = np.array([int(s.lstrip('#')[i:i + 2], 16) for i in (0, 2, 4)]) / 255; l = inv(c)
        print(s, 'сцена', l.round(4), 'проверка', (fwd(l) * 255).round().astype(int))
