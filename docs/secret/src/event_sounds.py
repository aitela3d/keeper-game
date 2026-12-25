"""Звуки тайных событий. Запуск: tools/blender/bl.sh docs/secret/src/event_sounds.py"""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../tools/audio'))
from voice import *
# Далёкий разговор: слоги и паузы есть, слов нет
for i in range(4):
    r = np.random.default_rng(60 + i); sec = 3.4; n = int(sec * SR); x = np.zeros(n); at = .1; base = (92, 128, 104, 150)[i]
    while at < sec - .5:
        d = r.uniform(.10, .26); m = int(d * SR); f1, f2 = r.uniform(320, 640), r.uniform(850, 1700); f0 = base * (1 + .18 * r.standard_normal()); v = throat(d + .002, lambda u: f0 * (1.08 - .18 * u), .25, int(r.integers(1e6)), 31, ((f1 * .8, f1 * 1.25, 1), (f2 * .85, f2 * 1.15, .55)))[:m]; put(x, norm(v) * np.sin(np.pi * np.linspace(0, 1, len(v))) ** .7, at, r.uniform(.45, 1))
        if r.random() < .4: k = int(.05 * SR); put(x, norm(filt(r.standard_normal(k), 1400, 3000)) * np.hanning(k), at + d, .10)
        at += d + (r.uniform(.02, .07) if r.random() < .78 else r.uniform(.25, .5))
    out('far_talk_%d' % (i + 1), filt(x, 180, 1500), .7, 1.3, 1.8, 1500)
# Стук по борту, три раза
for i in range(2):
    x = empty(2.6)
    for k in range(3): t = T(.4); put(x, (np.sin(TAU * 118 * t) + .5 * np.sin(TAU * 205 * t) + .25 * np.sin(TAU * 390 * t)) * np.exp(-t * 15), .15 + (.52, .60)[i] * k, 1 - .12 * k); put(x, norm(filt(noise(int(.03 * SR), 0, 70 + k), 300, 2000)) * .3, .15 + (.52, .60)[i] * k)
    out('far_knock_%d' % (i + 1), x, .75, 1.0, 1.8, 1700)
# Гудок неизвестного судна
for i in range(2):
    sec = 5.2; n = int(sec * SR); t = np.arange(n) / SR; f = (87.3, 73.4)[i] * (1 - .035 * np.exp(-t * 5)) * (1 - .05 * np.maximum(0, t - 4.2)); ph = np.cumsum(f) / SR; x = sum((np.sin(TAU * ph * k) + .7 * np.sin(TAU * ph * k * 1.498 + 1)) / k ** 1.15 for k in range(1, 14)) * np.minimum(1, t / .35) * np.minimum(1, (sec - t) / 1.1) * (1 + .06 * np.sin(TAU * 5.1 * t)); out('far_horn_%d' % (i + 1), filt(x, 60, 1100), .85, 1.4, 3.0, 1100)
# Колокол под толщей воды
t = T(8.5); x = sum(g * np.sin(TAU * 98 * r * t * (1 + .0006 * np.sin(TAU * (.5 + .2 * k) * t)) + k) * np.exp(-t * d) for k, (r, g, d) in enumerate(((.5, .9, .32), (1, 1, .42), (1.183, .55, .6), (1.506, .4, .8), (2, .45, .9), (2.514, .2, 1.4), (3.01, .14, 2.0)))) * np.minimum(1, t / .025); x += .4 * norm(filt(noise(len(t), 0, 81), 40, 300)) * np.exp(-t * 9); wetten(x, (1.1, 1.6, 2.3), .06); out('deep_bell', x, .95, .8, 2.2, 1300)
