"""Расчёт собственных текстур: морская рябь (спектр волн, 64 кадра по кругу), пена, шумы, облака."""
import os, sys
import numpy as np, OpenImageIO as oiio
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = ROOT + '/assets/textures/gen/'
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1207)

def save(name, a):
    a = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    o = oiio.ImageOutput.create(OUT + name)
    spec = oiio.ImageSpec(a.shape[1], a.shape[0], a.shape[2] if a.ndim == 3 else 1, oiio.UINT8)
    spec.attribute('oiio:UnassociatedAlpha', 1)   # четвёртый канал хранит данные, а не прозрачность
    assert o.open(OUT + name, spec), o.geterror()
    o.write_image(a); o.close(); print(name, a.shape)

def fbm(n, beta, lo=1, hi=None):
    """Бесшовный шум со спектром k^-beta, среднее 0, разброс 1."""
    k = np.fft.fftfreq(n) * n
    kk = np.hypot(*np.meshgrid(k, k)); kk[0, 0] = 1
    f = np.fft.fft2(rng.standard_normal((n, n))) * kk ** (-beta) * (kk >= lo)
    if hi: f = f * np.exp(-(kk / hi) ** 2)
    f[0, 0] = 0
    r = np.real(np.fft.ifft2(f)); return (r - r.mean()) / r.std()

def norm(a, s=2.6):
    return np.clip(a / s * 0.5 + 0.5, 0, 1)

def sample(a, x, y):
    n = a.shape[0]; x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int); fx = x - x0; fy = y - y0
    g = lambda i, j: a[(y0 + j) % n, (x0 + i) % n]
    return (g(0, 0) * (1 - fx) + g(1, 0) * fx) * (1 - fy) + (g(0, 1) * (1 - fx) + g(1, 1) * fx) * fy

def worley(n, cells):
    """Расстояния до двух ближайших точек, бесшовно."""
    pts = rng.random((cells, cells, 2)); s = n / cells
    yy, xx = np.mgrid[0:n, 0:n]; cx, cy = (xx // s).astype(int), (yy // s).astype(int)
    f1 = np.full((n, n), 1e9); f2 = f1.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            p = pts[(cy + dy) % cells, (cx + dx) % cells]
            d = np.hypot((cx + dx + p[..., 0]) - xx / s, (cy + dy + p[..., 1]) - yy / s)
            f2 = np.where(d < f1, f1, np.minimum(f2, d)); f1 = np.minimum(f1, d)
    return f1, f2

def ocean():
    N, L, T, F = 256, 24.0, 8.0, 64
    k1 = np.fft.fftfreq(N, L / N) * 2 * np.pi
    kx, ky = np.meshgrid(k1, k1); k = np.hypot(kx, ky); k[0, 0] = 1
    wind = np.array([0.86, 0.5]); cosw = (kx * wind[0] + ky * wind[1]) / k
    U = 8.5; Lp = U * U / 9.81
    P = np.exp(-1 / (k * Lp) ** 2) / k ** 3.7 * (0.16 + 0.84 * np.maximum(cosw, 0) ** 2) * np.where(cosw < 0, 0.25, 1)
    P *= np.exp(-(k * 0.075) ** 2) * (1 - np.exp(-(k / 0.75) ** 4)); P[0, 0] = 0
    h0 = (rng.standard_normal((N, N)) + 1j * rng.standard_normal((N, N))) * np.sqrt(P / 2)
    h0m = np.conj(np.roll(np.flip(h0, (0, 1)), 1, (0, 1)))
    w0 = 2 * np.pi / T; w = np.round(np.sqrt(9.81 * k) / w0) * w0
    fr = []
    for i in range(F):
        t = i / F * T
        h = h0 * np.exp(1j * w * t) + h0m * np.exp(-1j * w * t)
        g = lambda f: np.real(np.fft.ifft2(f))
        ux, uy = kx / k, ky / k
        fr.append([g(1j * kx * h), g(1j * ky * h), g(h), g(kx * ux * h), g(ky * uy * h), g(kx * uy * h)])
    a = np.array(fr); s = np.sqrt((a[:, 0] ** 2 + a[:, 1] ** 2).mean())
    a *= 0.17 / s                      # средний наклон ряби
    lam = 1.15
    J = (1 + lam * a[:, 3]) * (1 + lam * a[:, 4]) - (lam * a[:, 5]) ** 2
    print('наклон max', np.abs(a[:, :2]).max().round(2), 'высота разброс', a[:, 2].std().round(3), 'якобиан', J.min().round(2), J.mean().round(2))
    foam = np.clip((0.95 - J) / 0.8, 0, 1)
    # Пена держится несколько кадров после гребня.
    acc = foam.copy()
    for _ in range(2):
        for i in range(F): acc[i] = np.maximum(foam[i], acc[i - 1] * 0.93)
    img = np.zeros((N * 8, N * 8, 4))
    for i in range(F):
        y, x = divmod(i, 8)
        c = np.stack([a[i, 0] / 1.6 + 0.5, a[i, 1] / 1.6 + 0.5, a[i, 2] / 0.8 + 0.5, acc[i]], -1)
        img[y * N:(y + 1) * N, x * N:(x + 1) * N] = c
    save('waves.png', img)

def foam():
    n = 1024
    wx, wy = fbm(n, 1.9, 2, 60), fbm(n, 1.9, 2, 60)
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    out = np.zeros((n, n))
    for cells, amp, warp, width in ((9, 1.0, 26, .30), (21, .72, 15, .34), (48, .45, 7, .42)):
        f1, f2 = worley(n, cells)
        e = np.clip(1 - (f2 - f1) / width, 0, 1) ** 1.6
        out = np.maximum(out, amp * sample(e, xx + wx * warp, yy + wy * warp) * (0.55 + 0.45 * norm(fbm(n, 1.6, 2))))
    bub = 1 - np.clip(worley(n, 150)[0] / .55, 0, 1)
    web = np.clip(out + 0.10 * (bub - .4) * (out > .15), 0, 1)
    soft = norm(fbm(n, 1.7, 2))
    save('foam.png', np.stack([web, soft, bub], -1))

def noises():
    n = 512
    a, b = fbm(n, 1.75, 1), fbm(n, 1.25, 4)
    ridge = 1 - np.abs(fbm(n, 1.7, 2, 90)) / 1.7
    speck = fbm(n, 0.6, 20)
    save('noise.png', np.stack([norm(a), norm(b), np.clip(ridge, 0, 1), norm(speck)], -1))
    # Вертикальные потёки: мелко по горизонтали, длинно по вертикали.
    k = np.fft.fftfreq(n) * n; kx, ky = np.meshgrid(k, k)
    def streak(sx, sy, b):
        f = np.fft.fft2(rng.standard_normal((n, n))) * np.exp(-(ky / sy) ** 2) * np.maximum(np.abs(kx), 1) ** (-b) * np.exp(-(kx / sx) ** 2)
        f[:, 0] = 0; r = np.real(np.fft.ifft2(f)); return (r - r.mean()) / r.std()
    save('streaks.png', np.stack([norm(streak(120, 3, .35)), norm(streak(60, 1.6, .5)), norm(streak(200, 9, .2))], -1))

def clouds():
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    wx, wy = fbm(n, 2.2, 1, 24), fbm(n, 2.2, 1, 24)
    f1, _ = worley(n, 7); f1b, _ = worley(n, 17)
    billow = (1 - np.clip(f1, 0, 1)) * .65 + (1 - np.clip(f1b, 0, 1)) * .35
    b = sample(billow, xx + wx * 38, yy + wy * 38); b = (b - b.mean()) / b.std()
    c = b * .55 + fbm(n, 1.9, 1) * .8
    save('clouds.png', np.stack([norm(c), norm(fbm(n, 1.6, 2)), norm(fbm(n, 2.3, 1))], -1))

for f in sys.argv[1:] or ['ocean', 'foam', 'noises', 'clouds']:
    globals()[f]()
