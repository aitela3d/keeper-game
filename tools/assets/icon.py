"""Иконка из снимка игры: icon.py снимок.png -> assets/icon/icon.png (1024) и набор для macOS."""
import sys, os, numpy as np, OpenImageIO as o
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
b = o.ImageBuf(sys.argv[1]); a = b.get_pixels(o.FLOAT)[..., :3]; x0, y0, s = 675, 0, 1480; a = np.ascontiguousarray(a[y0:y0 + s, x0:x0 + s])
b = o.ImageBuf(o.ImageSpec(s, s, 3, o.FLOAT)); b.set_pixels(o.ROI(), a); K = 824; a = o.ImageBufAlgo.resize(b, roi=o.ROI(0, K, 0, K, 0, 1, 0, 3)).get_pixels(o.FLOAT)
yy, xx = np.mgrid[0:K, 0:K] / K; a = np.clip(a * 1.55, 0, 1) ** .95; lum = a.max(-1, keepdims=True)
glow = np.exp(-(((xx - .515) / .22) ** 2 + ((yy - .125) / .16) ** 2))[..., None]; a = a + glow * np.array([1, .62, .28]) * .34; a = 1 - np.exp(-a * 1.25)
a *= (1 - .35 * np.clip(((xx - .5) ** 2 + (yy - .42) ** 2) * 2.2, 0, 1))[..., None]
u, v = np.abs(xx * 2 - 1), np.abs(yy * 2 - 1); d = (u ** 5 + v ** 5) ** (1 / 5); m = np.clip((1 - d) * K / 2 + .5, 0, 1)
I = np.zeros((1024, 1024, 4), np.float32); p = (1024 - K) // 2; I[p:p + K, p:p + K, :3] = a * m[..., None]; I[p:p + K, p:p + K, 3] = m
f = o.ImageBuf(o.ImageSpec(1024, 1024, 4, o.FLOAT)); f.set_pixels(o.ROI(), I); f.write(R + '/assets/icon/icon.png', o.UINT8)
os.makedirs(R + '/build/icon.iconset', exist_ok=True)
for n in (16, 32, 128, 256, 512):
    for k in (1, 2): o.ImageBufAlgo.resize(f, roi=o.ROI(0, n * k, 0, n * k, 0, 1, 0, 4)).write(R + f'/build/icon.iconset/icon_{n}x{n}{"@2x" if k == 2 else ""}.png', o.UINT8)
