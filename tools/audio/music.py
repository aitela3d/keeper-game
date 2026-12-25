"""Четыре спокойных варианта музыки. Всё сочинено и синтезировано здесь, петли без шва."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import *
TAU = 2 * np.pi
N = {'C': 0, 'Db': 1, 'D': 2, 'Eb': 3, 'E': 4, 'F': 5, 'Gb': 6, 'F#': 6, 'G': 7, 'Ab': 8, 'G#': 8, 'A': 9, 'Bb': 10, 'B': 11}
def hz(s): return 440 * 2 ** ((N[s[:-1]] + 12 * (int(s[-1]) + 1) - 69) / 12)
def env(n, a, r):
    e = np.ones(n); na, nr = min(n, int(a * SR)), min(n, int(r * SR)); e[:na] *= np.sin(np.linspace(0, np.pi / 2, na)) ** 2; e[-nr:] *= np.cos(np.linspace(0, np.pi / 2, nr)) ** 2; return e
def pan(x, p): return np.stack([x * np.cos((p + 1) * np.pi / 4), x * np.sin((p + 1) * np.pi / 4)], 1)

def felt(f, v=.6, sec=7.0):
    """Пианино с войлоком: мягкий молоточек, быстро гаснущие верха."""
    t = np.arange(int(sec * SR)) / SR; x = np.zeros(len(t)); B = .00035
    for k in range(1, 13):
        fk = f * k * np.sqrt(1 + B * k * k)
        if fk > 5200: break
        a = k ** -1.25 * np.exp(-fk / (900 + 1700 * v)); d = (1.05 + .42 * k) * (f / 262) ** .45
        for det, w in ((-.35, .5), (.4, .5)): x += w * a * np.sin(TAU * (fk + det * k ** .3 * .35) * t + k * 1.7 + det) * (.72 * np.exp(-t * d) + .28 * np.exp(-t * d * .28))
    th = filt(rng.standard_normal(int(.12 * SR)), 60, 480) * np.exp(-np.arange(int(.12 * SR)) / SR * 38); x *= 1 - np.exp(-t / .006); x[:len(th)] += th * .05 * v
    return x * env(len(x), .002, 1.5) * v
def warm(f, sec, a=3.0, r=3.5, bright=900, seed=0):
    """Тёплая подложка: три чуть расстроенных голоса."""
    n = int(sec * SR); t = np.arange(n) / SR; q = np.random.default_rng(seed); x = np.zeros(n)
    for c in (-3.2, .4, 3.9):
        ff = f * 2 ** (c / 1200); vib = .0018 * np.sin(TAU * q.uniform(.12, .3) * t + q.uniform(0, 6)); ph = np.cumsum(ff * (1 + vib)) / SR
        for k in range(1, 18):
            if ff * k > 4200: break
            x += np.sin(TAU * ph * k + q.uniform(0, 6)) / k * np.exp(-ff * k / bright) * (1 + .25 * np.sin(TAU * q.uniform(.05, .16) * t + q.uniform(0, 6)))
    return x * env(n, a, r)
def reed(f, sec, v=1.0, a=.09, r=.16):
    """Язычок гармоники: два голоса дают медленное биение."""
    n = int(sec * SR); t = np.arange(n) / SR; x = np.zeros(n); sw = v * (1 + .10 * np.sin(TAU * .7 * t + f))
    for c in (-4.5, 4.5):
        ff = f * 2 ** (c / 1200)
        for k in range(1, 20):
            if ff * k > 5000: break
            x += np.sin(TAU * ff * k * t + k * k * .7 + c) * k ** -.95 * np.exp(-ff * k / 2100) * (1.25 if k % 2 else .8)
    return x * sw * env(n, a, r)
def string(f, v=.6, sec=4.5, pos=.19):
    """Щипок нейлоновой струны."""
    t = np.arange(int(sec * SR)) / SR; x = np.zeros(len(t))
    for k in range(1, 22):
        fk = f * k * np.sqrt(1 + .00006 * k * k)
        if fk > 6000: break
        x += np.sin(TAU * fk * t + k) * abs(np.sin(np.pi * k * pos)) / k ** 1.1 * np.exp(-fk / (1300 + 1500 * v)) * np.exp(-t * (.85 + .34 * k) * (f / 165) ** .5)
    p = filt(rng.standard_normal(int(.03 * SR)), 300, 2200) * np.linspace(1, 0, int(.03 * SR)) ** 2; x[:len(p)] += p * .03; body = filt(x, 85, 260) * .5
    return (x + body) * v * env(len(x), .003, 1.0)
def bow(f, sec, v=.6, a=.7, r=1.1):
    """Низкий смычок: медленная атака, вибрато появляется не сразу."""
    n = int(sec * SR); t = np.arange(n) / SR; vib = .0035 * np.minimum(1, t / 1.6) * np.sin(TAU * 4.9 * t); ph = np.cumsum(f * (1 + vib)) / SR; x = np.zeros(n)
    for k in range(1, 26):
        fk = f * k
        if fk > 4500: break
        body = .5 + 1.2 * np.exp(-((fk - 230) / 90) ** 2) + .9 * np.exp(-((fk - 480) / 160) ** 2) + .4 * np.exp(-((fk - 1150) / 400) ** 2); x += np.sin(TAU * ph * k + k * 1.3) / k * body * np.exp(-fk / 1500)
    x += filt(rng.standard_normal(n), 900, 2600) * .010; return x * v * env(n, a, r) * (1 + .12 * np.sin(TAU * .31 * t))
def glass(f, sec, a=2.0):
    n = int(sec * SR); t = np.arange(n) / SR; x = np.sin(TAU * f * t) + .22 * np.sin(TAU * f * 2.003 * t) * np.exp(-t * .4) + .10 * np.sin(TAU * f * 3.01 * t) * np.exp(-t * .8); return x * env(n, a, sec * .6) * (1 + .3 * np.sin(TAU * .9 * t + f))
def finish(name, dry, wet_send, sec_rv, hi, wet, rms=.075):
    ir = room(sec_rv, hi, 17); w = np.stack([conv(wet_send[:, c], np.resize(ir[:, c], len(wet_send)) * (np.arange(len(wet_send)) < len(ir)), True) for c in (0, 1)], 1)
    x = dry + w * wet; x = filt(x, 38, 9000, 1, loop=True); save(name, level(soft(level(x, None, rms) * 1.0, .8) , .8), 160000)

def m1():
    """1. Тихая вода: редкое пианино, ре минор с дорийской шестой ступенью."""
    beat = 60 / 52; bars = 32; L = bars * 4 * beat; D, W = empty(L, 2), empty(L, 2); q = np.random.default_rng(5)
    ch = [(['D2', 'A2'], ['F3', 'A3', 'C4', 'E4']), (['Bb1', 'F2'], ['D3', 'A3', 'D4', 'F4']), (['F2', 'C3'], ['A3', 'C4', 'E4', 'G4']), (['C2', 'G2'], ['E3', 'G3', 'D4', 'E4']),
          (['G1', 'D2'], ['F3', 'Bb3', 'D4', 'A4']), (['D2', 'A2'], ['F3', 'A3', 'D4', 'E4']), (['Bb1', 'F2'], ['D3', 'F3', 'A3', 'C4']), (['A1', 'E2'], ['D3', 'G3', 'A3', 'E4'])]
    tune = {0: [(2, 'A4', 2), ], 2: [(1, 'G4', 1), (2.5, 'E4', 1)], 4: [(2, 'C5', 2)], 6: [(1.5, 'A4', 1), (3, 'G4', 1)], 8: [(2, 'D5', 2)], 9: [(1, 'C5', 1)], 10: [(2, 'A4', 2)], 12: [(2, 'F4', 1), (3, 'G4', 1)], 14: [(1, 'E4', 2)],
            16: [(2, 'A4', 1), (3, 'C5', 1)], 18: [(2, 'E5', 2)], 20: [(1, 'D5', 1), (2.5, 'C5', 1)], 22: [(2, 'G4', 2)], 24: [(2, 'F5', 1), (3, 'E5', 1)], 25: [(2, 'D5', 1)], 26: [(1, 'A4', 2)], 28: [(2, 'C5', 1), (3, 'A4', 1)], 30: [(2, 'E4', 2)]}
    for b in range(bars):
        lo, up = ch[(b // 2) % 8]; t0 = b * 4 * beat
        def note(s, at, v, p):
            x = pan(felt(hz(s), v), p); tt = (t0 + at * beat + q.uniform(-.018, .022)) % L; ring(D, x, tt, .8); ring(W, x, tt, 1)
        if b % 2 == 0:
            note(lo[0], 0, .50, -.25); note(lo[1], .52, .36, -.2); order = [0, 2, 1, 3] if (b // 2) % 2 else [0, 1, 2, 3]
            for i, k in enumerate(order[:3 + (b % 4 == 0)]): note(up[k], 1 + i * .75, .30 + .06 * q.random(), -.1 + .1 * k)
        else:
            note(lo[1], .02, .28, -.2); note(up[int(q.integers(0, 3))], 1.5, .26, .05)
            if q.random() < .6: note(up[int(q.integers(1, 4))], 2.75, .22, .1)
        for (at, s, _) in tune.get(b, []): note(s, at, .46, .22)
        if b % 2 == 0:
            for i, s in enumerate([lo[1]] + up[:3]): x = pan(warm(hz(s), 8 * beat + 3.5, 3.5, 4, 620, b * 9 + i), -.6 + .4 * i); ring(D, x, t0, .030); ring(W, x, t0, .045)
    finish('music1', D, W, 4.2, 3600, .55)

def m2():
    """2. Старый приёмник: вальс гармоники, слышный будто из тёплого лампового динамика."""
    beat = 60 / 84; bars = 48; L = bars * 3 * beat; D, W = empty(L), empty(L, 2); q = np.random.default_rng(6)
    prog = ['Am', 'Am', 'Dm', 'Dm', 'G', 'G', 'C', 'C', 'F', 'F', 'Dm', 'Dm', 'E', 'E', 'Am', 'E']
    C = {'Am': ('A2', ['E3', 'A3', 'C4']), 'Dm': ('D3', ['F3', 'A3', 'D4']), 'G': ('G2', ['D3', 'G3', 'B3']), 'C': ('C3', ['E3', 'G3', 'C4']), 'F': ('F2', ['F3', 'A3', 'C4']), 'E': ('E2', ['E3', 'G#3', 'B3'])}
    A = [(0, 'E4', 2), (2, 'A4', 1), (3, 'C5', 3), (6, 'D5', 2), (8, 'C5', 1), (9, 'A4', 3), (12, 'B4', 2), (14, 'D5', 1), (15, 'G4', 3), (18, 'E4', 2), (20, 'G4', 1), (21, 'C5', 3), (24, 'A4', 2), (26, 'C5', 1), (27, 'F4', 3), (30, 'D4', 1), (31, 'F4', 1), (32, 'A4', 1), (33, 'D5', 3), (36, 'B4', 2), (38, 'A4', 1), (39, 'G#4', 3), (42, 'A4', 4.5)]
    B = [(0, 'C5', 3), (3, 'E5', 2), (5, 'D5', 1), (6, 'F5', 3), (9, 'D5', 3), (12, 'D5', 2), (14, 'C5', 1), (15, 'B4', 3), (18, 'C5', 2), (20, 'D5', 1), (21, 'E5', 3), (24, 'C5', 3), (27, 'A4', 3), (30, 'A4', 2), (32, 'F4', 1), (33, 'D4', 3), (36, 'E4', 2), (38, 'G#4', 1), (39, 'B4', 3), (42, 'A4', 4.5)]
    for b in range(bars):
        lo, up = C[prog[b % 16]]; t0 = b * 3 * beat; ring(D, reed(hz(lo), beat * 2.6, .55, .12, .5), t0, .8)
        for k in (1, 2):
            if b % 16 == 15 and k == 2: continue
            for s in up: ring(D, reed(hz(s), beat * .62, .20, .05, .2), (t0 + k * beat + q.uniform(-.01, .02)) % L, .8)
    for part, tune in ((0, A), (2, B)):
        for (at, s, d) in tune: ring(D, reed(hz(s), d * beat * .96, .62, .10, .22), part * 48 * beat + at * beat + q.uniform(0, .02), .85)
    for i, s in enumerate(['A3', 'C4', 'D4', 'A3', 'B3', 'G3', 'C4', 'G3', 'A3', 'C4', 'A3', 'F3', 'B3', 'G#3', 'A3', 'E3']):   # середина без мелодии, один подголосок
        ring(D, reed(hz(s), beat * 2.8, .34, .3, .6), 48 * beat + i * 3 * beat, .85)
    n = len(D); t = np.arange(n) / SR; wow = .0016 * np.sin(TAU * round(.46 * L) / L * t) + .0007 * np.sin(TAU * round(1.3 * L) / L * t); x = np.interp((np.arange(n) + wow * SR) % n, np.arange(n + 1), np.append(D, D[0]))
    x = filt(x, 170, 3000, 2, loop=True); x = soft(x / x.std() * .33, 1.4); hum = filt(noise(n, -.3, 77), 300, 3400, loop=True) * .0045; ck = np.zeros(n)
    for _ in range(int(L * 1.6)): ck[int(q.integers(n))] += q.uniform(-1, 1) * .22 * q.random() ** 2
    x = x + hum + filt(ck, 500, 4000, loop=True); s = np.stack([x, np.roll(x, 90)], 1); finish('music2', s * .9, s, 2.0, 2600, .22, .070)

def m3():
    """3. Дальний свет: без ритма, длинные аккорды и редкие стеклянные ноты."""
    step = 11.5; ch = [['E2', 'B2', 'G#3', 'B3', 'F#4'], ['C#2'.replace('C#', 'Db'), 'Ab2', 'E3', 'B3', 'Eb4'], ['A1', 'E2', 'Db3', 'G#3', 'B3'], ['B1', 'F#2', 'E3', 'A3', 'Db4'], ['G#1', 'Eb2', 'B2', 'F#3', 'B3'], ['A1', 'E2', 'B2', 'Db3', 'G#3'], ['F#1', 'Db2', 'A2', 'E3', 'G#3'], ['B1', 'F#2', 'B2', 'E3', 'F#3'],
                       ['E2', 'B2', 'F#3', 'G#3', 'Eb4'], ['A1', 'E2', 'Db3', 'E3', 'B3'], ['Db2', 'Ab2', 'E3', 'F#3', 'B3'], ['B1', 'F#2', 'Eb3', 'A3', 'Db4']]
    L = step * len(ch); D, W = empty(L, 2), empty(L, 2); q = np.random.default_rng(8)
    for i, c in enumerate(ch):
        for k, s in enumerate(c): x = pan(warm(hz(s), step + 7.5, 5.0, 6.5, 420 + 170 * (k > 1), i * 7 + k), [-.1, .3, -.55, .55, 0][k]); ring(D, x, i * step, .11 if k < 2 else .075); ring(W, x, i * step, .16)
        for s, at in zip(q.permutation(['E5', 'F#5', 'B5', 'G#5', 'Db6', 'B4'])[:2 + i % 2], (2.5 + q.uniform(0, 1.5), 6.0 + q.uniform(0, 1.5), 9.0)): x = pan(glass(hz(s), 6.5, 1.1), q.uniform(-.7, .7)); ring(D, x, (i * step + at) % L, .018); ring(W, x, (i * step + at) % L, .075)
    finish('music3', D, W, 7.0, 3000, .9, .072)

def m4():
    """4. Долгая вахта: перебор струн в ми миноре, под ним низкий смычок."""
    beat = 60 / 66; bars = 36; bl = 4 * beat; L = bars * bl; D, W = empty(L, 2), empty(L, 2); q = np.random.default_rng(9)
    C = {'Em': ['E2', 'B2', 'E3', 'G3', 'B3', 'F#4'], 'C': ['C3', 'G3', 'B3', 'E4', 'G3', 'B3'], 'G': ['G2', 'D3', 'G3', 'B3', 'D4', 'A3'], 'D': ['D3', 'A3', 'D4', 'F#4', 'A3', 'E4'], 'Am': ['A2', 'E3', 'A3', 'C4', 'E4', 'B3'], 'B': ['B2', 'F#3', 'A3', 'B3', 'E4', 'Eb4']}
    prog = ['Em', 'Em', 'C', 'G', 'Am', 'Em', 'C', 'B', 'Em', 'D', 'C', 'G']; low = {'Em': 'E2', 'C': 'C2', 'G': 'G2', 'D': 'D2', 'Am': 'A2', 'B': 'B1'}
    tune = [(12, 'B3', 6), (14, 'G3', 2), (14.5, 'A3', 2), (15, 'B3', 4), (16, 'C4', 5), (17.25, 'B3', 3), (18, 'G3', 4), (19, 'F#3', 4), (20, 'E3', 4), (21, 'F#3', 4), (22, 'G3', 5), (23.25, 'D3', 3), (28, 'E4', 4), (29, 'B3', 4), (30, 'G3', 4), (31, 'A3', 3), (32, 'B3', 6), (34, 'G3', 4), (35, 'D3', 3)]
    for b in range(bars):
        c = prog[b % 12]; n = C[c]; t0 = b * bl
        for i, k in enumerate([0, 2, 3, 4, 1, 3, 5 if b % 2 else 4, 2]):
            if (b % 12 == 11 and i > 4) or q.random() < .06: continue
            x = pan(string(hz(n[k]), (.62 if i == 0 else .40) * q.uniform(.85, 1.1)), -.22); tt = (t0 + i * beat / 2 + q.uniform(-.012, .016)) % L; ring(D, x, tt, .8); ring(W, x, tt, .6)
        if b % 12 < 11: x = pan(bow(hz(low[c]), bl * 1.12, .30, 1.0, 1.3), .25); ring(D, x, t0, .42); ring(W, x, t0, .5)
    for (b, s, d) in tune: x = pan(bow(hz(s), d * beat * 1.05, .42, .5, .9), .35); ring(D, x, b * bl, .40); ring(W, x, b * bl, .65)
    finish('music4', D, W, 3.4, 3200, .42)

def deep():
    """Особый момент: большое рядом или шторм. Низкий смычок, медленный пульс, без угрозы."""
    beat = 60 / 48; bars = 16; bl = 4 * beat; L = bars * bl; D, W = empty(L, 2), empty(L, 2); q = np.random.default_rng(21)
    ch = [('D2', ['A2', 'D3', 'F3', 'E4']), ('D2', ['A2', 'E3', 'G3', 'D4']), ('Bb1', ['F2', 'D3', 'A3', 'C4']), ('G1', ['D2', 'Bb2', 'F3', 'A3'])]
    for b in range(bars):
        lo, up = ch[(b // 2) % 4]; t0 = b * bl
        for at, v in ((0, .8), (2.5, .4)): x = pan(felt(hz(lo), v, 6.0), -.05); ring(D, x, (t0 + at * beat) % L, .55); ring(W, x, (t0 + at * beat) % L, .9)
        if b % 2 == 0:
            x = pan(bow(hz(lo) * 2, 2 * bl * 1.1, .42, 2.4, 2.8), .2); ring(D, x, t0, .45); ring(W, x, t0, .7)
            for i, n in enumerate(up): x = pan(warm(hz(n), 2 * bl + 5, 4.5, 5.5, 360 + 90 * i, b * 5 + i), -.6 + .4 * i); ring(D, x, t0, .075); ring(W, x, t0, .13)
    for (b, n, d) in ((3, 'A3', 5), (5, 'C4', 3), (6, 'A3', 5), (9, 'F3', 4), (11, 'G3', 5), (13, 'D4', 4), (14, 'C4', 3), (15, 'A3', 4)): x = pan(bow(hz(n), d * beat, .34, 1.1, 1.5), -.3); ring(D, x, b * bl, .32); ring(W, x, b * bl, .8)
    finish('mood_deep', D, W, 6.0, 2400, .85, .070)

def light():
    """Особый момент: редкое событие над водой. Стекло и тёплые мажорные подложки."""
    step = 9.0; ch = [['D2', 'A2', 'F#3', 'A3', 'E4'], ['G2', 'D3', 'F#3', 'B3', 'D4'], ['B1', 'F#2', 'D3', 'A3', 'E4'], ['A1', 'E2', 'Db3', 'E3', 'B3'], ['G1', 'D2', 'B2', 'F#3', 'A3'], ['D2', 'A2', 'E3', 'F#3', 'Db4'], ['E2', 'B2', 'G3', 'D4', 'F#4'], ['A1', 'E2', 'D3', 'E3', 'B3']]
    L = step * len(ch); D, W = empty(L, 2), empty(L, 2); q = np.random.default_rng(22)
    for i, c in enumerate(ch):
        for k, n in enumerate(c): x = pan(warm(hz(n), step + 6.5, 4.0, 5.5, 520 + 230 * (k > 1), i * 11 + k), [-.1, .3, -.6, .6, 0][k]); ring(D, x, i * step, .10 if k < 2 else .07); ring(W, x, i * step, .15)
        for j, n in enumerate(q.permutation(['A4', 'D5', 'E5', 'F#5', 'A5', 'B5', 'Db6'])[:5]): t = i * step + .8 + j * 1.55 + q.uniform(-.2, .3); x = pan(glass(hz(n), 5.0, .35), q.uniform(-.8, .8)); ring(D, x, t % L, .022); ring(W, x, t % L, .085)
        x = pan(felt(hz(c[2]) * 2, .34), .1); ring(D, x, (i * step + .4) % L, .5); ring(W, x, (i * step + .4) % L, .9)
    finish('mood_light', D, W, 7.5, 3800, .95, .068)

for a in sys.argv[sys.argv.index('--') + 1:]: globals()[a]()
