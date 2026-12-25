"""Звуки погоды: вой ветра, штормовое море, гром, удары волн, лёд. Запуск: tools/blender/bl.sh tools/audio/weather.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voice import *
r = np.random.default_rng(77)
def gale():
    """Вой в перилах и напор ветра. Поверх настоящая запись шторма."""
    L = 41.8; g = [(r.uniform(0, L), r.uniform(2, 5), r.uniform(.4, 1)) for _ in range(13)]; ch = []
    def gust(tt): return sum(a * np.exp(-(((tt - c + L / 2) % L - L / 2) / w) ** 2) for c, w, a in g)
    for side in (0, 1):
        def m(f, tt, side=side):
            q = np.minimum(gust(tt + side * .3), 1.6); a = 310 + 190 * q; b = 640 + 300 * q
            return bump(f, 160 * (1 + .4 * q), 1.3) * (.55 + .7 * q) + bump(f, a, .10) * 1.5 * q ** 1.6 + bump(f, b, .06) * .9 * np.maximum(0, q - .4) + bump(f, a * 2.98, .05) * .22 * np.maximum(0, q - .6) + bump(f, 3200, 1.0) * .045 * q
        ch.append(shaped(L, m, 160 + side))
    x = np.stack(ch, 1); x /= x.std(); s = load('storm-arwen-2022/storm_arwen_2022.flac', 1, True); k = int(3 * SR); a = len(s) // 4
    s = seam(s[a:a + len(x) + k], 3.0) if len(s) > a + len(x) + k else np.resize(seam(s, 3.0), x.shape); s = filt(s, 90, 6000, loop=True); x += s[:len(x)] / s.std() * .7; save('gale', level(filt(x, 48, 6500, loop=True), .9, .14), 112000)
def storm_sea():
    """Тяжёлые валы: низкий гул, обвалы воды, шипение пены."""
    L = 39.0; W = [load(f'beach-ocean-waves/wave_0{i}_cc0-18363__jasinski__alkaibeach.flac', .46, True) for i in range(1, 5)]; ch = []
    sw = [(r.uniform(0, L), r.uniform(1.6, 3.4), r.uniform(.4, 1)) for _ in range(11)]; q = lambda tt: sum(a * np.exp(-(((tt - c + L / 2) % L - L / 2) / w) ** 2) for c, w, a in sw)
    for side in (0, 1): ch.append(shaped(L, lambda f, tt, side=side: np.maximum(f, 28) ** -.8 * 26 / (1 + (38 / np.maximum(f, 1)) ** 4) / (1 + (f / 420) ** 2) * (.5 + .6 * q(tt + side * .4)) + bump(f, 1500, 1.4) * .10 * q(tt - .8) ** 1.4, 260 + side))
    x = np.stack(ch, 1); x /= x.std()
    for i in range(18): w = W[i % 4]; w = w / w.std() * (np.hanning(len(w)) ** .5)[:, None]; p = r.uniform(.4, 1); ring(x, w * np.array([p, 1.4 - p]), r.uniform(0, L), .55 * r.uniform(.5, 1))
    save('storm_sea', level(filt(x, 30, 5500, loop=True), .92, .17), 128000)
def thunder():
    air = room(4.2, 900, 31, 1)[:, 0]
    for i in range(3):
        n = int(7.5 * SR); t = np.arange(n) / SR; x = np.zeros(n)
        for k in range(9 + 3 * i): a = .15 + 3.6 * r.random() ** 1.6; m = int(r.uniform(.5, 1.6) * SR); b = filt(r.standard_normal(m), 24, r.uniform(70, 230)) * np.hanning(m) ** .7; put(x, norm(b), a, r.uniform(.3, 1) * np.exp(-a * .35))
        x = filt(x, 24, 420); w = conv(x, air)[:n]; x = norm(x) + .8 * norm(w); save('thunder_%d' % (i + 1), level(fade(soft(x * np.exp(-t * .25), 1.2), .15, 2.5), .9))
def hits():
    """Вал бьёт в опору: тупой удар, взлёт воды, осыпание."""
    big = load('battle-at-sea/cannon_miss_1.ogg'); mt = load('75-cc0-breaking-falling-hit-sfx/x/bfh1_metal_hit_04.ogg', .42)
    for i in range(8):   # восемь разных: высота, сила брызг и глухота удара у каждого свои
        x = empty(3.4); t = T(.7); put(x, np.sin(TAU * ((40 + 3 * i % 13) * t + 5 * np.exp(-t * 12))) * np.exp(-t * 6), 0, .9); put(x, norm(filt(big, 45, 2600)), .02, .8); put(x, clip(WS + 'splash_%02d.ogg' % (4, 7, 11, 12, 2, 5, 13, 3)[i], (.5, .54, .58, .62, .46, .66, .52, .7)[i]), .05 + .02 * (i % 4), (.7, .5, .8, .6, .9, .45, .7, .55)[i]); put(x, norm(filt(mt, 50, 700)), 0, .22)
        n = int(2.4 * SR); d = filt(r.standard_normal(n), 900, 6000) * np.minimum(1, np.arange(n) / SR / .35) * np.exp(-np.arange(n) / SR * 1.9); put(x, norm(d), .5, .16); save('wave_hit_%d' % (i + 1), level(fade(soft(x, 1.3), .004, .9), .9))
def ice():
    """Льдины: глухой стук, скрип, далёкий треск."""
    air = room(2.4, 2400, 41, 1)[:, 0]
    for i in range(5):
        x = empty(2.8)
        if i < 3:
            for k in range(2 + i): f = r.uniform(170, 330); t = T(.35); put(x, (np.sin(TAU * f * t) + .6 * np.sin(TAU * f * 2.63 * t) + .3 * np.sin(TAU * f * 4.9 * t)) * np.exp(-t * r.uniform(16, 30)), .1 + .33 * k + .1 * r.random(), r.uniform(.4, 1)); put(x, norm(filt(r.standard_normal(int(.05 * SR)), 900, 5000)) * np.exp(-T(.05) * 90), .1 + .33 * k, .25)
        else:
            n = int(1.6 * SR); t = np.arange(n) / SR; f = 260 + 520 * np.exp(-t * 3.4); saw = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t * 3); put(x, saw, .05, .8); put(x, norm(filt(np.sign(np.sin(TAU * np.cumsum(34 + 20 * np.sin(t * 5 + i)) / SR)) * r.standard_normal(n), 300, 1800)) * np.sin(np.pi * t / 1.6) ** 2, .2, .4)
        w = conv(x, air)[:len(x)]; save('ice_%d' % (i + 1), level(fade(norm(x) * .7 + norm(w) * .5, .002, .8), .8))
for a in sys.argv[sys.argv.index('--') + 1:] or ['gale', 'storm_sea', 'thunder', 'hits', 'ice']: globals()[a]()
