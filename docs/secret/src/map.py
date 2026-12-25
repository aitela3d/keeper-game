"""Карта на стене: двенадцать листов писем и чернила поверх. Запуск: tools/py.sh docs/secret/src/map.py"""
import numpy as np, OpenImageIO as oiio, os
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))); OUT = ROOT + '/docs/secret/models/'
W, H = 1920, 1344; r = np.random.default_rng(5); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
def blur(a, s):
    k = int(s * 3) * 2 + 1; g = np.exp(-((np.arange(k) - k // 2) / s) ** 2 / 2); g /= g.sum(); a = np.apply_along_axis(lambda v: np.convolve(np.pad(v, k // 2, 'wrap'), g, 'valid'), 1, a); return np.apply_along_axis(lambda v: np.convolve(np.pad(v, k // 2, 'wrap'), g, 'valid'), 0, a)
def smooth(cell, seed, h=H, w=W):
    q = np.random.default_rng(seed); gh, gw = h // cell + 3, w // cell + 3; g = q.random((gh, gw)); Y, X = np.mgrid[0:h, 0:w] / cell; i, j = Y.astype(int), X.astype(int); f, e = Y - i, X - j; f, e = f * f * (3 - 2 * f), e * e * (3 - 2 * e)
    return ((g[i, j] * (1 - e) + g[i, j + 1] * e) * (1 - f) + (g[i + 1, j] * (1 - e) + g[i + 1, j + 1] * e) * f).astype(np.float32)
fbm = lambda c, s: (smooth(c, s) + .5 * smooth(c // 2, s + 1) + .25 * smooth(c // 4, s + 2)) / 1.75
A, B = np.array([.335 * W, .64 * H]), np.array([.665 * W, .36 * H])   # два кружка, симметричны относительно середины
ink = np.zeros((H, W), np.float32); wob = (smooth(26, 90) - .5) * 1.6
def add(d, w, k=1.0):
    global ink
    ink = np.maximum(ink, np.clip(w - np.abs(d + wob * .5) + .6, 0, 1) * k)
# глубины: поле совпадает само с собой при повороте на пол-оборота
n = fbm(300, 11); n = (n + n[::-1, ::-1]) / 2; da = np.hypot(xx - A[0], yy - A[1]); db = np.hypot(xx - B[0], yy - B[1]); deep = n - .20 * np.exp(-(da / 210) ** 2) - .20 * np.exp(-(db / 210) ** 2)
gy, gx = np.gradient(deep); gm = np.hypot(gx, gy) + 1e-5
for lv in np.arange(.22, .80, .058): add((deep - lv) / gm, 1.1, .74)
for k in range(1, 8): add(yy - H * k / 8 - 9 * np.sin(xx / W * np.pi), .8, .55)
for k in range(1, 11): add(xx - W * k / 11, .8, .55)
for q in (34, 46): add(np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)) - q, 1.2, .8)
band = (np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)) > 35) & (np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)) < 45); ink = np.maximum(ink, band * ((((xx // 58) + (yy // 58)) % 2) * .75))
ang = np.arctan2(yy - A[1], xx - A[0]); add(da - 26, 2.6); ink = np.maximum(ink, np.clip(6.5 - da, 0, 1)); add(da - 190, 1.2, np.where(np.sin(ang * 48) > 0, .85, 0)); add(da - 330, 1.0, np.where(np.sin(ang * 90) > .3, .55, 0))
# роза ветров
c = np.array([.80 * W, .77 * H]); d0 = np.hypot(xx - c[0], yy - c[1]); a0 = np.arctan2(yy - c[1], xx - c[0]); add(d0 - 92, 1.0, .8); add(d0 - 84, .7, .7)
star = 88 / (1 + 5.2 * np.abs(np.sin(a0 * 2))); half = np.sin(a0 * 4) > 0; ink = np.maximum(ink, np.clip(star - d0, 0, 1) * np.where(half, .85, .18)); add(star - d0, 1.0, .8)
# строки незнакомых знаков, которые остались от писем
def glyph(x, y, s, g):
    for k in range(3): 
        t = g.integers(4); ox = x + (k - 1) * s * .42
        if t == 0: add(np.hypot(xx - ox, yy - y) - s * .20, 1.0, .8 * (np.hypot(xx - ox, yy - y) < s))
        elif t == 1: add(np.where(np.abs(yy - y) < s * .5, xx - ox, 99), 1.1, .8)
        elif t == 2: add(np.where(np.abs(xx - ox) < s * .24, yy - y - s * .2, 99), 1.1, .8)
        else: ink[int(y - 2):int(y + 3), int(ox - 2):int(ox + 3)] = .8
g = np.random.default_rng(21)
for (x0, y0, nx, ny) in ((90, 110, 9, 4), (1330, 1180, 13, 3), (1420, 90, 11, 3), (100, 1130, 8, 4), (880, 90, 6, 2)):
    for j in range(ny):
        for i in range(nx - g.integers(3)): glyph(x0 + i * 34, y0 + j * 34, 18, g)
paper = np.stack([np.full((H, W), v, np.float32) for v in (.66, .585, .455)], 2); st = fbm(150, 31); paper *= (1 - .16 * np.clip((st - .52) * 6, 0, 1) - .10 * np.clip(1 - np.abs(st - .52) * 60, 0, 1))[:, :, None] * (1 + .05 * (smooth(7, 40) - .5) + .05 * (smooth(3, 41) - .5))[:, :, None]
CW, CH, NX, NY = 512, 480, 4, 3; atlas = np.zeros((CH * NY, CW * NX, 4), np.float32); cw, ch = W / NX, H / NY; e1, e2, e3 = (fbm(110, 61) - .5) * 46, (fbm(110, 71) - .5) * 46, (smooth(9, 81) - .5) * 9
for j in range(NY):
    for i in range(NX):
        k = j * NX + i; t = np.random.default_rng(100 + k); tone = np.array([1, 1, 1]) * t.uniform(.90, 1.06) * np.array([1, t.uniform(.97, 1.02), t.uniform(.90, 1.04)])
        X, Y = xx + e1 + e3, yy + e2 + e3; L, Rr, Tt, Bb = i * cw - 9, (i + 1) * cw + 9, j * ch - 9, (j + 1) * ch + 9
        L = -99 if i == 0 else L; Rr = W + 99 if i == NX - 1 else Rr; Tt = -99 if j == 0 else Tt; Bb = H + 99 if j == NY - 1 else Bb
        edge = np.minimum(np.minimum(X - L, Rr - X), np.minimum(Y - Tt, Bb - Y)); edge = np.minimum(edge, np.minimum(np.minimum(xx - 3, W - 4 - xx), np.minimum(yy - 3, H - 4 - yy)) + e3 * .4 + 2)
        col = paper * tone; lines = np.clip(1 - np.abs((yy - Tt) % (ch / 3) - ch / 6) / 2.2, 0, 1); col = col * (1 - .10 * lines[:, :, None]); col = col + np.clip(1 - np.abs(edge - 3) / 4, 0, 1)[:, :, None] * .10
        col = col * (1 - ink[:, :, None]) + np.array([.125, .115, .120]) * ink[:, :, None]; a = np.clip(edge + .5, 0, 1)
        x0, y0 = int((i + .5) * cw - CW / 2), int((j + .5) * ch - CH / 2)
        for v in range(CH):
            y = y0 + v
            if 0 <= y < H: s0, s1 = max(0, x0), min(W, x0 + CW); atlas[j * CH + v, i * CW + s0 - x0:i * CW + s1 - x0, :3] = col[y, s0:s1]; atlas[j * CH + v, i * CW + s0 - x0:i * CW + s1 - x0, 3] = a[y, s0:s1]
rgb = atlas[:, :, :3]; m = atlas[:, :, 3:]; atlas[:, :, :3] = np.where(m > 0, rgb, np.array([.68, .62, .50]))
def save(name, a): o = oiio.ImageOutput.create(OUT + name); o.open(OUT + name, oiio.ImageSpec(a.shape[1], a.shape[0], a.shape[2], 'uint8')); o.write_image(a.astype(np.float32)); o.close(); print(name, a.shape)
save('map.png', atlas)
# чернила: R второй кружок, G пунктир, B сплошная линия
over = np.zeros((H // 2, W // 2, 3), np.float32); X, Y = xx[::2, ::2], yy[::2, ::2]; w2 = wob[::2, ::2] * 2; d = np.hypot(X - B[0], Y - B[1]) + w2; an = np.arctan2(Y - B[1], X - B[0])
over[:, :, 0] = np.maximum(np.maximum(np.clip(4 - np.abs(d - 26), 0, 1), np.clip(8 - d, 0, 1)), np.clip(2.4 - np.abs(d - 190), 0, 1) * (np.sin(an * 48) > 0))
u = (B - A) / np.hypot(*(B - A)); s = (X - A[0]) * u[0] + (Y - A[1]) * u[1]; o = np.abs((X - A[0]) * -u[1] + (Y - A[1]) * u[0] + w2 * 1.4); inside = (s > 44) & (s < np.hypot(*(B - A)) - 44)
over[:, :, 1] = np.clip(3.6 - o, 0, 1) * inside * ((s % 34) < 20); over[:, :, 2] = np.clip(4.2 - o, 0, 1) * inside; save('map_ink.png', over)
