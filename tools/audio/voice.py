"""Общие кирпичики голосов существ."""
from dsp import *
TAU = 2 * np.pi; WS = '40-cc0-water-splash-slime-sfx/x/'; MW = '100-cc0-metal-and-wood-sfx/x/'; AIR = room(2.8, 1500, 91, 1)[:, 0]
T = lambda s: np.arange(int(s * SR)) / SR
def throat(sec, f0, rough, seed, trem=27, forms=((30, 260, 1), (330, 420, .7), (700, 1000, .25))):
    """Голос: связки с дрожью через несколько полостей. f0(u) в герцах, u от 0 до 1."""
    n = int(sec * SR); t = np.arange(n) / SR; r = np.random.default_rng(seed); j = filt(r.standard_normal(n), None, 14); j /= np.abs(j).max(); ph = np.cumsum(f0(t / sec) * (1 + .05 * j)) / SR
    x = sum(np.sin(TAU * ph * k + k * 1.1) / k ** .9 for k in range(1, 26)); x *= 1 + rough * np.sin(TAU * trem * t + 3 * j); return sum(filt(x, a, b, 3) * g for a, b, g in forms)
def env(n, a, d): t = np.arange(n) / SR; return np.minimum(1, t / a) * np.exp(-t * d)
def breath(sec, c, w, mid, width, seed): return shaped(sec, lambda f, tt: (bump(f, c, w) + bump(f, c * 2.9, w * .5) * .4 + bump(f, c * 8, .5) * .06) * np.exp(-((tt - mid) / width) ** 2), seed)
def norm(x): return x / max(1e-9, np.abs(x).max())
def wetten(x, times, g=.3, kind='bubble_0%d.ogg', pitch=.5, mod=3):
    for i, s in enumerate(times): b = load(WS + kind % (1 + i % mod), pitch * (1 + .12 * (i % 3))); put(x, norm(b), s, g)
    return x
def clip(p, pitch): return norm(trim(load(p, pitch)))
# Живой голос поверх прежнего призвука. Имя файла -> (функция, доля призвука, громкость на слух в дБ). Заполняют cries.py и тайный набор.
CRY = {}
FAR = room(4.5, 1100, 77, 1, .05)[:, 0]
def weigh(f): return (12194 ** 2 * f ** 4) / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2)) * 1.2589 / np.sqrt(1 + (110 / np.maximum(f, 1)) ** 6)
def heard(x, win=.4):
    """Громкость самого громкого места так, как её слышно из динамиков ноутбука."""
    y = np.fft.irfft(np.fft.rfft(x) * weigh(np.fft.rfftfreq(len(x), 1 / SR)), len(x)) ** 2; n = min(int(win * SR), len(y) - 1); c = np.cumsum(np.concatenate([[0], y])); return 10 * np.log10(((c[n:] - c[:-n]) / n).max() + 1e-12)
def loud(x, db):
    """Доводит до нужной громкости на слух. Пики мягко прижимаются, а не срезаются."""
    x = x / np.abs(x).max()
    for k in range(6): x = np.tanh(x * 10 ** ((db - heard(x)) / 20) / .9) * .9
    return x
def take(p, a=0.0, b=None, pitch=.5, bend=None, lo=60, hi=6000):
    """Кусок живой записи, замедленный в 1/pitch раз. bend(u): как плывёт скорость вдоль крика."""
    x = load(p); x = x[int(a * SR):int(b * SR) if b else None]; x = fade(filt(x, lo, hi), .02, .08); u = np.linspace(0, 1, 4000); r = pitch * (bend(u) if bend else np.ones(4000))
    n = int(len(x) / SR * np.mean(1 / r) * SR); t = np.cumsum(np.concatenate([[0], (1 / r[1:] + 1 / r[:-1]) / 2])); pos = np.interp(np.linspace(0, t[-1], n), t, u) * (len(x) - 1); return norm(np.interp(pos, np.arange(len(x)), x))
def lay(sec, *rows):
    """Слои крика: (звук, начало, сила)."""
    x = empty(sec)
    for y, s, g in rows: n = int((sec - s) * SR); put(x, y if len(y) <= n else fade(y[:n], .002, 1.2), s, g)
    return x
def swell(x, a=.35, b=.6): n = len(x); t = np.arange(n) / SR; T = n / SR; return x * np.minimum(1, t / a) ** 1.5 * np.minimum(1, (T - t) / b) ** 1.2
def rattle(sec, f0, seed, forms=((420, 700, 1), (1050, 1500, .8), (2300, 2900, .35))):
    """Горловой треск: редкие толчки связок, каждый звенит в горле."""
    n = int(sec * SR); r = np.random.default_rng(seed); t = np.arange(n) / SR; ph = np.cumsum(f0(t / sec) * (1 + .25 * norm(filt(r.standard_normal(n), None, 9)))) / SR; x = np.zeros(n); k = np.nonzero(np.diff(np.floor(ph)))[0]; x[k] = .6 + .4 * r.random(len(k)); return norm(sum(filt(x, a, b, 2) * g for a, b, g in forms))
def out(name, x, pk=.85, wet=.35, tail=1.6, hi=3800):
    row = CRY.get(name)
    if row: y, own, db = row[0](), row[1], row[2]; n = max(len(x), len(y)); x = norm(np.pad(x, (0, n - len(x)))) * own + norm(np.pad(y, (0, n - len(y)))); tail, hi, wet = max(tail, 2.2), max(hi, 4200), row[3] if len(row) > 3 else max(wet, .45)
    x = np.concatenate([x, np.zeros(int(tail * SR))]); w = conv(x, AIR)[:len(x)]; x = x / np.abs(x).max() + w / np.abs(w).max() * wet; x = fade(filt(soft(x, 1.3), 32, hi), min(.02, .1 * tail), min(1.0, .8 * tail))
    save(name, loud(x, row[2]) if row else level(x, pk))
def distant(name, x, db=-19):
    """Тот же голос издалека: почти без верха, больше эха, чем самого крика."""
    x = np.concatenate([swell(x, .8, 1.2), np.zeros(int(3.5 * SR))]); w = conv(filt(x, 90, 1500), FAR)[:len(x)]; save(name, loud(fade(filt(norm(x) * .45 + norm(w), 80, 1700), .05, 1.8), db), 80000)
