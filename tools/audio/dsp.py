"""Обработка звука на numpy. Запуск только внутри Blender (модуль aud читает и пишет ogg): tools/blender/bl.sh."""
import os, numpy as np, aud
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RAW, OUT, SR = ROOT + '/raw/audio/', ROOT + '/assets/audio/', 44100
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def load(p, pitch=1.0, stereo=False):
    s = aud.Sound(RAW + p); d = np.asarray(s.data(), np.float64); r = float(s.specs[0])
    if d.ndim == 1: d = d[:, None]
    n = int(len(d) * SR / r / pitch); x = np.arange(n) * r * pitch / SR
    d = np.stack([np.interp(x, np.arange(len(d)), d[:, c]) for c in range(d.shape[1])], 1)
    if stereo: return d if d.shape[1] == 2 else np.repeat(d, 2, 1)
    return d.mean(1)
def trim(x, th=.01):
    k = np.nonzero(np.abs(x) > th * np.abs(x).max())[0]; return x[max(0, k[0] - 40):]
def filt(x, lo=None, hi=None, order=2, loop=False):
    """Мягкий частотный фильтр. loop: кольцевой, без шва."""
    n = len(x) if loop else len(x) + 4096; f = np.fft.rfftfreq(n, 1 / SR); g = np.ones_like(f)
    if lo: g *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** (2 * order))
    if hi: g *= 1 / np.sqrt(1 + (f / hi) ** (2 * order))
    ax = 0; X = np.fft.rfft(x, n, axis=ax); g = g if x.ndim == 1 else g[:, None]
    return np.fft.irfft(X * g, n, axis=ax)[:len(x)]
def fade(x, a=.002, b=.03):
    x = x.copy(); na, nb = max(1, int(a * SR)), max(1, int(b * SR)); w = np.ones(len(x)); w[:na] = np.linspace(0, 1, na); w[-nb:] *= np.linspace(1, 0, nb) ** 1.5
    return x * (w if x.ndim == 1 else w[:, None])
def cut(x, a, b): return fade(x[int(a * SR):int(b * SR)], .004, .06)
def put(buf, x, t, g=1.0):
    i = int(t * SR); n = min(len(x), len(buf) - i)
    if n > 0: buf[i:i + n] += x[:n] * g
def ring(buf, x, t, g=1.0):
    """Кладёт звук в кольцевой буфер: хвост переходит в начало."""
    i = (int(t * SR) + np.arange(len(x))) % len(buf); np.add.at(buf, i, x * g)
def empty(sec, ch=1): return np.zeros(int(sec * SR)) if ch == 1 else np.zeros((int(sec * SR), 2))
def conv(x, ir, loop=False):
    n = len(x) if loop else len(x) + len(ir); return np.fft.irfft(np.fft.rfft(x, n, axis=0) * np.fft.rfft(ir, n, axis=0), n, axis=0)
def noise(n, slope=0.0, seed=None):
    r = np.random.default_rng(seed) if seed is not None else rng; f = np.fft.rfftfreq(n, 1 / SR); f[0] = f[1]
    X = (r.standard_normal(len(f)) + 1j * r.standard_normal(len(f))) * f ** slope; x = np.fft.irfft(X, n); return x / x.std()
def shaped(sec, mask, seed=0):
    """Шум, чей спектр меняется во времени. mask(f, t) -> усиление; кольцевой."""
    hop, nf = 512, 2048; frames = int(round(sec * SR / hop)); n = frames * hop; r = np.random.default_rng(seed)
    src = r.standard_normal(n); w = np.hanning(nf + 1)[:nf]; f = np.fft.rfftfreq(nf, 1 / SR); out = np.zeros(n)
    ix = (np.arange(frames)[:, None] * hop + np.arange(nf)[None]) % n; M = mask(f[None], (np.arange(frames) * hop / SR)[:, None])
    y = np.fft.irfft(np.fft.rfft(src[ix] * w, axis=1) * M, nf, axis=1) * w; np.add.at(out, ix.ravel(), y.ravel()); return out / 1.5
def bump(f, c, w): return np.exp(-(np.log2(np.maximum(f, 1.0) / c) / w) ** 2)
def seam(x, sec):
    """Превращает запись в петлю: конец плавно переходит в начало."""
    k = int(sec * SR); a, b = x[:-k].copy(), x[-k:]; t = np.linspace(0, np.pi / 2, k); c, s = np.cos(t), np.sin(t)
    if x.ndim == 2: c, s = c[:, None], s[:, None]
    a[:k] = a[:k] * s + b * c; return a
def room(sec=2.0, hi=4000, seed=3, ch=2, pre=.012):
    n = int(sec * SR); r = np.random.default_rng(seed); t = np.arange(n) / SR
    ir = r.standard_normal((n, ch)) * np.exp(-t * 6.9 / sec)[:, None] * np.minimum(1, t / pre)[:, None]
    lo = filt(ir, 90, hi, 1); lo2 = filt(ir, 90, hi * .35, 1); k = np.minimum(1, t / (sec * .5))[:, None]; ir = lo * (1 - k) + lo2 * k * 1.6
    return ir / np.sqrt((ir ** 2).sum(0))
def soft(x, d=1.0): return np.tanh(x * d) / np.tanh(d)
def level(x, peak=None, rms=None):
    if rms: x = x * rms / max(1e-9, np.sqrt((x ** 2).mean()))
    if peak: x = x * min(1e9, peak / max(1e-9, np.abs(x).max())) if not rms else x * min(1, peak / max(1e-9, np.abs(x).max()))
    return x
def save(name, x, bitrate=112000):
    x = np.asarray(x, np.float32); x = x[:, None] if x.ndim == 1 else x
    aud.Sound.buffer(np.ascontiguousarray(x), SR).write(OUT + name + '.ogg', rate=SR, channels=x.shape[1], format=aud.FORMAT_S16, container=aud.CONTAINER_OGG, codec=aud.CODEC_VORBIS, bitrate=bitrate)
    m = np.abs(x).max(); q = np.sqrt((x ** 2).mean()); X = np.abs(np.fft.rfft(x.mean(1))) ** 2; f = np.fft.rfftfreq(len(x), 1 / SR)
    j = np.abs(x[0] - x[-1]).max(); print(f'{name:14} {len(x) / SR:6.2f}с пик {m:.2f} громкость {20 * np.log10(q + 1e-9):6.1f} дБ центр {(X * f).sum() / X.sum():5.0f} Гц шов {j:.3f}')
