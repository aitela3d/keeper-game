"""Голоса ночного существа 1. Запуск: tools/blender/bl.sh docs/secret/src/night_voices.py"""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../tools/audio'))
from voice import *
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import night_cries; night_cries.night(); night_cries.night_far()
def throat(sec, f0, rough, seed):
    """Низкий голос: связки с дрожью, пропущенные через две полости."""
    n = int(sec * SR); t = np.arange(n) / SR; r = np.random.default_rng(seed); j = filt(r.standard_normal(n), None, 14); j /= np.abs(j).max(); ph = np.cumsum(f0(t / sec) * (1 + .05 * j)) / SR
    x = sum(np.sin(TAU * ph * k + k * 1.1) / k ** .9 for k in range(1, 26)); x *= 1 + rough * np.sin(TAU * 27 * t + 3 * j); return filt(x, 30, 260) + .7 * (filt(x, 330, 420, 3)) + .25 * filt(x, 700, 1000, 3)
# Дыхание: влажный выдох и гул под ним
for i in range(3):
    x = shaped(3.0, lambda f, tt: (bump(f, 210 + 60 * i, .8) + bump(f, 640 + 120 * i, .35) * .5 + bump(f, 1900, .5) * .07) * np.exp(-((tt - 1.0) / .62) ** 2), 100 + i); t = np.arange(len(x)) / SR
    x = x / x.std() * .3 + throat(len(x) / SR + .001, lambda u: 41 + 6 * np.sin(np.pi * u), .5, 110 + i)[:len(x)] * .10 * np.exp(-((t - 1.1) / .7) ** 2); out('night_breath_%d' % (i + 1), x, .8, .5)
for i in range(2):
    n = 1.5; x = throat(n, lambda u: 96 * np.exp(-u * .9) + 34 + 12 * i, .8, 120 + i); t = np.arange(len(x)) / SR; x *= np.minimum(1, t / .05) * np.exp(-t * 2.0); x += filt(noise(len(x), 0, 130 + i), 250, 1500) * np.exp(-t * 3) * .25 * np.abs(x).max(); out('night_hurt_%d' % (i + 1), x)
x = throat(4.2, lambda u: 88 * np.exp(-u * 1.5) + 24, .6, 140); t = np.arange(len(x)) / SR; x *= np.minimum(1, t / .15) * np.exp(-t * .75); x /= np.abs(x).max()
for k in range(5): b = load('40-cc0-water-splash-slime-sfx/x/bubble_0%d.ogg' % (1 + k % 3), .4); put(x, b / np.abs(b).max(), 1.7 + k * .42, .28)
out('night_death', x)
