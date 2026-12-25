"""Голоса ночных существ 2–10. Запуск: tools/blender/bl.sh docs/secret/src/night_voices2.py"""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../tools/audio'))
from voice import *
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import night_cries; night_cries.night()
WHISPER = ((250, 700, 1), (1100, 1700, .8), (2300, 3000, .35))
# n2: перебирает и пришёптывает, как старик над коробкой
for i in range(3):
    x = empty(2.6); r = np.random.default_rng(200 + i)
    for k in range(7 + i): s = .12 + .10 * r.random(); n = int(s * SR); put(x, norm(filt(r.standard_normal(n), 500 + 300 * r.random(), 1800 + 900 * r.random(), 3)) * np.sin(np.pi * np.linspace(0, 1, n)) ** 1.2, .15 + .27 * k + .06 * r.random(), .5 + .4 * r.random())
    x += .30 * norm(throat(2.6, lambda u: 66 + 9 * np.sin(TAU * 1.6 * u + i), .7, 203 + i))[:len(x)] * np.sin(np.pi * np.linspace(0, 1, len(x))); out('n2_call_%d' % (i + 1), x, .7, .4)
for i in range(3): x = empty(.35); put(x, filt(clip(WS + 'splash_0%d.ogg' % (1 + i), 1.5), 200, 5000), 0, .7); put(x, filt(clip(MW + 'wood_hit_01.ogg' if os.path.exists(RAW + MW + 'wood_hit_01.ogg') else WS + 'slime_02.ogg', 1.4), 300, 4000), .0, .25); out('n2_step_%d' % (i + 1), x, .6, .12, .3, 5000)
x = norm(throat(1.0, lambda u: 210 - 130 * u, .9, 210, 31)) * env(SR, .02, 3.2); out('n2_hurt', x, .85); x = norm(throat(3.2, lambda u: 180 * np.exp(-u * 1.8) + 30, .9, 211, 21)) * env(int(3.2 * SR), .05, .9); [put(x, clip(MW + 'metal_hit_0%d.ogg' % (1 + k % 3) if os.path.exists(RAW + MW + 'metal_hit_0%d.ogg' % (1 + k % 3)) else WS + 'slime_05.ogg', .8), 1.0 + .22 * k, .18) for k in range(6)]; out('n2_death', x, .85)
# n3: напевает под нос, лёжа на воде
for i, tune in enumerate(((0, 3, 2, 0, -2), (0, -2, 0, 3, 5), (3, 2, 0, -2, 0))):
    L = 5.2; n = int(L * SR); t = np.arange(n) / SR; st = np.interp(t, np.linspace(.2, L - .8, 5), tune); f = 98 * 2 ** (st / 12) * (1 + .010 * np.sin(TAU * 4.3 * t)); ph = np.cumsum(f) / SR; x = sum(np.sin(TAU * ph * k + k) / k ** 1.7 for k in range(1, 9)) * np.sin(np.pi * np.linspace(0, 1, n)) ** .5 * (.75 + .25 * np.sin(TAU * .9 * t)); out('n3_call_%d' % (i + 1), filt(x, 70, 700) + .05 * filt(noise(n, 0, 300 + i), 300, 1200) * np.sin(np.pi * t / L), .6, .6, hi=1600)
for i in range(2): x = empty(.9); put(x, clip(WS + 'splash_0%d.ogg' % (5 + i), .72), 0, .8); out('n3_stroke_%d' % (i + 1), x, .6, .2, .5, 5000)
x = norm(throat(1.4, lambda u: 98 * 2 ** (-u * .8), .15, 310, 5, ((70, 700, 1), (800, 1100, .3)))) * env(int(1.4 * SR), .04, 2); out('n3_hurt', x, .8, .5); x = norm(throat(4.4, lambda u: 98 * 2 ** (-u * 1.9), .12, 311, 5, ((40, 600, 1), (700, 1000, .2)))) * env(int(4.4 * SR), .1, .6); out('n3_death', wetten(x, (2.0, 2.5, 3.1, 3.7), .3), .85, .6)
# n4: гул и скрип, как у старой лампы
for i in range(2):
    n = int(3.6 * SR); t = np.arange(n) / SR; x = .5 * sum(np.sin(TAU * 50 * k * t + k) / k for k in (1, 2, 3, 6)) * np.sin(np.pi * t / 3.6) ** .7; g = filt(noise(n, 0, 400 + i), 500, 900, 4) * (np.sin(TAU * (3 + 2 * t) * t) > .3) ; x = norm(x) + .5 * norm(filt(g, 300, 2000)) * np.exp(-((t - 1.7) / .7) ** 2); out('n4_call_%d' % (i + 1), x, .7, .6)
x = norm(filt(noise(SR, 0, 410), 900, 3200) * env(SR, .005, 9)) + .8 * norm(throat(1.0, lambda u: 60 + 90 * u, .3, 411, 50)) * env(SR, .02, 3); out('n4_hurt', x, .8, .5); n = int(4.2 * SR); t = np.arange(n) / SR; x = sum(np.sin(TAU * np.cumsum(50 * k * np.exp(-t * .5)) / SR) / k for k in (1, 2, 3, 5)) * np.exp(-t * .7); wood = load('tree-creaking/' + sorted(os.listdir(RAW + 'tree-creaking'))[0], .55) if os.path.isdir(RAW + 'tree-creaking') else noise(n, 0, 2); put(x, norm(wood[:int(3 * SR)]), .4, .9); out('n4_death', x, .85, .5)
# n5: сухие щелчки суставов по очереди
def cracks(sec, times, g0=1.0, seed=0, pitch=1.0):
    x = empty(sec); r = np.random.default_rng(seed)
    for k, s in enumerate(times): n = int(.09 * SR); c = filt(r.standard_normal(n), 350 * pitch, 2600 * pitch, 2) * np.exp(-np.arange(n) / SR * 70); c = norm(c) + .5 * np.sin(TAU * 190 * pitch * (1 + .2 * r.random()) * np.arange(n) / SR) * np.exp(-np.arange(n) / SR * 45); put(x, c, s, g0 * (.5 + .5 * r.random()))
    return x
for i in range(2): out('n5_call_%d' % (i + 1), cracks(2.4, .1 + np.cumsum(.05 + .22 * np.random.default_rng(500 + i).random(12) ** 2), 1, 502 + i, .9) + .22 * norm(throat(2.4, lambda u: 52 + 8 * np.sin(np.pi * u), .8, 504 + i)) * np.sin(np.pi * np.linspace(0, 1, int(2.4 * SR))), .75, .4, hi=5000)
for i in range(2): x = cracks(.8, (0, .06, .15), .8, 510 + i, .8); put(x, clip(WS + 'splash_0%d.ogg' % (8 + i), .8), .02, .5); out('n5_step_%d' % (i + 1), x, .65, .2, .5, 5000)
x = cracks(.9, .02 + np.arange(9) * .035, 1, 515); x += .7 * norm(throat(.9, lambda u: 150 - 60 * u, 1, 516)) * env(len(x), .02, 4); out('n5_hurt', x, .85, .3, hi=5000); s = .1 + np.cumsum(.03 * 1.13 ** np.arange(18)); x = cracks(4.0, s[s < 3.6], 1, 517, .8) + .5 * norm(throat(4.0, lambda u: 100 * np.exp(-u * 1.6) + 24, 1, 518)) * env(int(4.0 * SR), .1, .9); out('n5_death', x, .85, .4, hi=4500)
# n6: девять голосов, аккорд расползается
def choir(sec, notes, drift, seed, fall=0.0):
    n = int(sec * SR); t = np.arange(n) / SR; u = t / sec; r = np.random.default_rng(seed); x = np.zeros(n)
    for i, m in enumerate(notes):
        a = .25 + .10 * i; f = 110 * 2 ** ((m + drift * (r.random() - .5) * u - fall * u ** 1.5 * (.6 + .8 * r.random())) / 12) * (1 + .007 * np.sin(TAU * (4.4 + r.random()) * t + r.random() * 6)); ph = np.cumsum(f) / SR + r.random(); v = sum(np.sin(TAU * ph * k) / k ** 1.1 for k in range(1, 16)); v = filt(v, 350, 620, 2) + .45 * filt(v, 850, 1150, 3) + .10 * filt(v, 2300, 2900, 3); x += norm(v) * np.minimum(1, np.maximum(0, t - a) / .9) * np.minimum(1, (sec - t) / 1.3)
    return x + .4 * filt(noise(n, 0, seed + 1), 400, 1500) * np.sin(np.pi * u) * .3
for i, c in enumerate(((0, 3, 7, 12, 14, 15, 19), (-2, 1, 5, 8, 12, 13, 17), (0, 5, 6, 10, 12, 15, 18))): out('n6_call_%d' % (i + 1), choir(6.0, c, 1.6, 600 + i), .75, .7, hi=3400)
x = choir(1.7, (3, 4, 9, 15), 6, 610, 5)[int(.7 * SR):]; out('n6_hurt', x, .8, .5); out('n6_death', choir(6.0, (0, 3, 6, 12, 13, 18), 3, 611, 16), .85, .7, hi=3000)
# n7: общий выдох на гребок, скрип и плеск
wood = load('tree-creaking/' + sorted(os.listdir(RAW + 'tree-creaking'))[0], .8)
for i in range(3):
    x = norm(breath(1.9, 260 + 20 * i, .8, .45, .30, 700 + i)); v = sum(norm(throat(len(x) / SR + .001, lambda u, k=k: (74 + 7 * k) * (1 - .18 * u), .5, 703 + i * 5 + k)[:len(x)]) for k in range(3)); x += .30 * norm(v) * np.exp(-((np.arange(len(x)) / SR - .5) / .32) ** 2); a = int((.5 + i * 1.3) * SR); put(x, norm(wood[a:a + int(.9 * SR)]) * np.hanning(int(.9 * SR)), .1, .35); put(x, clip(WS + 'splash_0%d.ogg' % (3 + i), .7), .55, .35); out('n7_call_%d' % (i + 1), x, .7, .35)
x = sum(norm(throat(1.2, lambda u, k=k: (120 + 22 * k) * (1 - .4 * u), .8, 720 + k)) for k in range(3)) * env(int(1.2 * SR), .03, 3); out('n7_hurt', x, .85); x = sum(norm(throat(3.8, lambda u, k=k: (105 + 18 * k) * np.exp(-u * (1.1 + .3 * k)) + 20, .7, 725 + k)) for k in range(4)) * env(int(3.8 * SR), .08, .8); out('n7_death', wetten(x, (1.0, 1.6, 2.0, 2.6, 3.0), .3), .85, .5)
# n8: шорох больших крыльев
for i in range(2):
    n = int(2.8 * SR); t = np.arange(n) / SR; fl = np.maximum(0, np.sin(TAU * (1.35 + .12 * t) * t)) ** 2.2; x = (filt(noise(n, 0, 800 + i), 90, 480) + .5 * filt(noise(n, 0, 802 + i), 1200, 4200) * .6) * fl * np.sin(np.pi * t / 2.8) ** .5; h = sum(np.sin(TAU * np.cumsum(320 * k + 40 * np.sin(TAU * 6 * t)) / SR) / k for k in (1, 2, 3)) * (np.sin(TAU * 23 * t) > 0) * np.exp(-((t - 1.6) / .35) ** 2); out('n8_call_%d' % (i + 1), norm(x) + .16 * norm(filt(h, 250, 1800)), .8, .3, hi=5000)
n = int(.9 * SR); t = np.arange(n) / SR; x = sum(np.sin(TAU * np.cumsum((900 - 500 * t) * k) / SR) / k for k in (1, 2, 3)) * (np.sin(TAU * 41 * t) > -.2) * env(n, .01, 5); out('n8_hurt', filt(x, 300, 2600) + .4 * norm(filt(noise(n, 0, 810), 300, 3000) * env(n, .01, 7)), .75, .4); n = int(3.4 * SR); t = np.arange(n) / SR; x = norm(filt(noise(n, 0, 811), 100, 2600) * np.maximum(0, np.sin(TAU * (3.5 - .6 * t) * t)) * np.exp(-t * .6)) + .4 * norm(filt(sum(np.sin(TAU * np.cumsum(620 * np.exp(-t * .7) * k) / SR) / k for k in (1, 2, 3)) * (np.sin(TAU * 29 * t) > 0), 200, 1800) * np.exp(-t * .9)); out('n8_death', x, .85, .4)
# n9: земля ворочается
low = load('low-rumbling/' + sorted(os.listdir(RAW + 'low-rumbling'))[0], .6)
def deep(sec, f0, seed, g=.8): x = norm(throat(sec, f0, .7, seed, 9, ((22, 120, 1), (140, 240, .8), (330, 480, .3)))) * np.sin(np.pi * np.linspace(0, 1, int(sec * SR))) ** .8; y = np.resize(low, len(x)); return x + g * norm(y) * np.sin(np.pi * np.linspace(0, 1, len(x)))
for i in range(2): out('n9_call_%d' % (i + 1), deep(6.0, lambda u: 31 + 9 * np.sin(np.pi * u) + 3 * i, 900 + i), .9, .5, 2.2, 1300)
x = deep(6.5, lambda u: 27 + 6 * u, 905, 1.2); sea = load('battle-at-sea/cannon_miss_1.ogg', .5); put(x, filt(norm(sea), 40, 1800), 1.2, .7); put(x, filt(norm(sea), 40, 1400), 2.6, .5); out('n9_turn', x, .95, .5, 2.2, 2400); out('n9_hurt', deep(2.4, lambda u: 58 - 22 * u, 906, .6), .9, .5, hi=1600); out('n9_death', wetten(deep(8.0, lambda u: 44 * np.exp(-u * .9) + 14, 907, 1.0), np.arange(3, 7.4, .5), .4, pitch=.35), .95, .6, 2.6, 1500)
# n10: очень медленное дыхание и тихий звон, будто гудит сама вода
for i in range(2):
    sec = 7.0; n = int(sec * SR); t = np.arange(n) / SR; b = breath(sec, 95 + 12 * i, .9, 2.8, 1.5, 1000 + i); b = np.resize(b, n); x = norm(b) + .55 * norm(sum(np.sin(TAU * 29 * k * t * (1 + .0015 * np.sin(TAU * .3 * t)) + k * i) / k for k in (1, 2, 3, 5, 7))) * np.sin(np.pi * t / sec); x += .10 * norm(np.sin(TAU * 523 * t) + np.sin(TAU * 527.3 * t) + .5 * np.sin(TAU * 784 * t)) * np.exp(-((t - 4.4) / 1.3) ** 2); out('n10_call_%d' % (i + 1), x, .9, .6, 2.4, 1500)
out('n10_hurt', deep(3.0, lambda u: 74 - 40 * u ** .7, 1010, .5), .95, .6, hi=1700); out('n10_death', wetten(deep(9.0, lambda u: 52 * np.exp(-u * 1.3) + 12, 1011, .9), np.arange(3.5, 8.4, .45), .4, pitch=.3), .95, .7, 2.8, 1400)
