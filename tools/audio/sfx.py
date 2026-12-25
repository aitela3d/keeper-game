"""Звуки действий и окружения."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dsp import *
MW, BG, WS, BF, MI, MC = '100-cc0-metal-and-wood-sfx/x/', '25-cc0-bang-firework-sfx/x/', '40-cc0-water-splash-slime-sfx/x/', '75-cc0-breaking-falling-hit-sfx/x/', 'metal-impact-sounds/', 'mechanical-sounds/'
T = lambda s: np.arange(int(s * SR)) / SR

def effects():
    out = room(1.4, 2600, 5, 1)[:, 0]
    # Выстрел: хлопок, удар железа, выдох пара, раскат над водой
    b = empty(2.6)
    put(b, trim(load(BG + 'cannon_02.ogg', .82)), 0, .85); put(b, filt(trim(load(BG + 'bang_03.ogg', .7)), None, 700), 0, 1.0)
    put(b, filt(trim(load('battle-at-sea/cannon_fire_1.ogg', .9)), 40, 1600), .012, .40); put(b, trim(load(MW + 'metal_slam_01.ogg', .8)), .018, .55)
    t = T(.7); put(b, filt(noise(len(t), 0, 1), 1500, 7000) * np.exp(-t * 7) * np.minimum(1, t / .02), .03, .07)
    put(b, filt(load(MI + 'bong1.wav', .62), None, 1800), .03, .16); t = T(.35); put(b, np.sin(TAU * (62 * t + 30 * (1 - np.exp(-t * 18)) / 18)) * np.exp(-t * 11), 0, .8)
    w = conv(b, out)[:len(b)]; save('shot', level(fade(soft(b * .9 + w * .22, 1.6), .001, .5), .95))
    # Трос уходит: свист с биением, дробь барабана
    for i in range(2):
        t = T(.95); f0 = 2300 * np.exp(-t * 1.1) + 500; ph = np.cumsum(f0) / SR
        x = shaped(.95, lambda f, tt: bump(f, 2300 * np.exp(-tt * 1.1) + 500, .28) * np.minimum(1, tt / .03) * np.exp(-tt * 2.2), 20 + i)[:len(t)]; t = t[:len(x)]
        x = x * (1 + .5 * np.sin(TAU * np.cumsum(44 * np.exp(-t * 1.3) + 9) / SR)) + .05 * np.sin(TAU * ph[:len(x)]) * np.exp(-t * 3)
        c = filt(load(MC + 'lightclunk1.wav', 1.5), 400, 5000); k = 0.0
        while k < .8: put(x, c, k, .5 * np.exp(-k * 2)); k += .022 + k * .06
        save('rope_out_%d' % (i + 1), level(fade(x, .004, .2), .7))
    # Всплески
    big = load('battle-at-sea/cannon_miss_1.ogg', stereo=False)
    for i, (s, p, g) in enumerate([('splash_04.ogg', .8, 1), ('splash_07.ogg', .72, .8), ('splash_11.ogg', .7, .9), ('splash_02.ogg', .7, .9)]):
        b = empty(1.9); put(b, filt(big, 60, 6000), 0, .55 - .08 * i); put(b, trim(load(WS + s, p)), .01, g); t = T(.3); put(b, np.sin(TAU * (75 * t + 3 * np.exp(-t * 20))) * np.exp(-t * 14), .01, .35)
        save('splash_%d' % (i + 1), level(fade(filt(b, 50, 7500), .002, .5), .85))
    # Попадания
    for i, (m, p) in enumerate([('bfh1_metal_hit_02.ogg', .7), ('bfh1_metal_hit_04.ogg', .8), ('bfh1_metal_hit_05.ogg', 1.1)]):
        b = empty(1.6); put(b, trim(load(BF + m, p)), 0, 1); put(b, filt(load(MI + 'bong1.wav', .8 + .17 * i), None, 2400), 0, .30); put(b, trim(load(WS + 'splash_0%d.ogg' % (3 + i), .8)), .05, .45)
        save('hit_metal_%d' % (i + 1), level(fade(b, .001, .4), .85))
    for i in range(3):
        b = empty(1.3); put(b, trim(load(MW + 'wood_hit_0%d.ogg' % (2 + i * 2), .72)), 0, 1); put(b, trim(load(BF + 'bfh1_wood_hit_0%d.ogg' % (i + 1), .8)), .004, .6); put(b, trim(load(WS + 'splash_1%d.ogg' % (1 + i), .8)), .04, .5)
        save('hit_wood_%d' % (i + 1), level(fade(b, .001, .4), .85))
    for i in range(2):
        b = empty(1.4); t = T(.35); put(b, np.sin(TAU * (58 * t + 2 * np.exp(-t * 25))) * np.exp(-t * 9), 0, .9); put(b, filt(trim(load(WS + 'slime_0%d.ogg' % (3 + i * 2), .6)), 60, 2500), .005, .8); put(b, trim(load(WS + 'splash_05.ogg', .7)), .05, .5)
        save('hit_flesh_%d' % (i + 1), level(fade(b, .001, .4), .85))
    # Удар натянувшегося троса
    for i in range(2):
        t = T(1.3); f = 74 * (1 + .10 * np.exp(-t * 9)) * (1 + .06 * i); ph = np.cumsum(f) / SR; x = sum(np.sin(TAU * ph * n * (1 + .0007 * n * n)) * np.exp(-t * (3 + n * 1.3)) * abs(np.sin(n * .5)) / n ** .8 for n in range(1, 15))
        x += filt(noise(len(t), 0, 30 + i), 500, 3000) * np.exp(-t * 45) * .5; save('twang_%d' % (i + 1), level(fade(x, .001, .3), .8))
    def mix(name, parts, sec, hi=6000, wet=.12, pk=.8):
        b = empty(sec)
        for (p, pitch, t, g) in parts: put(b, trim(load(p, pitch)), t, g)
        b = filt(b, 45, hi); b = b + conv(b, out)[:len(b)] * wet; save(name, level(fade(b, .001, sec * .3), pk))
    mix('breech', [(MW + 'metal_close_01.ogg', .8, 0, .9), (MC + 'clank1.wav', .72, .16, .6), (MW + 'metal_hit_03.ogg', .6, .17, 1)], 1.0, 4500)
    mix('click', [(MC + 'lightclunk1.wav', .9, 0, 1)], .3, 4000)
    mix('mount', [(MC + 'lightclunk1.wav', .7, 0, 1), (MW + 'metal_sheet_05.ogg', .6, .09, .5), (MC + 'squeakyclick1.wav', .6, .05, .25)], .9, 3500)
    mix('lever', [(MC + 'squeakyclick2.wav', .5, 0, .35), (MW + 'metal_slam_01.ogg', .72, .20, 1), (MC + 'clank1.wav', .55, .22, .5), (MI + 'bong1.wav', .5, .22, .28)], 2.0, 3800, .22, .9)
    for i in range(2):
        b = empty(2.4); k, g = 0.0, 1.0
        while k < 1.7: put(b, filt(trim(load(MW + ('metal_sheet_0%d.ogg' % (1 + int(rng.integers(6)))), .6 + .15 * rng.random())), 60, 3200 * np.exp(-k * 1.1)), k, g); k += .09 + .22 * rng.random(); g *= .84
        save('chute_%d' % (i + 1), level(fade(b + conv(b, out)[:len(b)] * .3, .002, .6), .7))
    # Негромкий корабельный колокол: находка поднята
    def bell(f, sec=3.2):
        t = T(sec); return sum(a * np.sin(TAU * f * r * t + p) * np.exp(-t * d) for r, a, d, p in [(.5, .35, 1.1, 0), (1, 1, 1.5, 1), (1.19, .45, 2.2, 2), (1.5, .25, 2.8, .5), (2.0, .55, 2.9, 1.7), (2.51, .22, 4.2, .2), (3.01, .15, 5.5, 2.2), (4.1, .08, 8, .9)]) * np.minimum(1, t / .004)
    b = empty(3.2); put(b, bell(523), 0, 1); save('catch', level(fade(filt(b, 100, 3500), .002, 1), .5))
    b = empty(4.0); put(b, bell(523), 0, .8); put(b, bell(698), .34, 1); save('catch_new', level(fade(filt(b, 100, 3800), .002, 1), .55))
    # Стоны старого железа: скрип дерева, пропущенный через звон рельса
    ir = filt(load(MI + 'bong1.wav', .42), None, 1400); tc = load('tree-creaking/tree_creak.flac', .45)
    for i, (a, b_) in enumerate([(0.2, 3.6), (3.4, 7.0), (6.5, 10.2), (10.0, 13.8)]):
        s = filt(cut(tc, a, b_), 40, 900); x = conv(s, ir); x = x / np.abs(x).max() * .8 + np.pad(s / np.abs(s).max(), (0, len(x) - len(s))) * .35; save('groan_%d' % (i + 1), level(fade(x, .15, 1.2), .7))

def tools():
    """Верстак, винтовка, удочка, подъёмник."""
    out = room(1.4, 2600, 5, 1)[:, 0]; hall = room(.7, 3400, 8, 1, .004)[:, 0]
    def fin(name, b, wet=.2, pk=.8, ir=hall, hi=6500, tail=.3): b = filt(b, 45, hi); b = b + conv(b, ir)[:len(b)] * wet; save(name, level(fade(b, .001, tail), pk))
    def clang(f0, sec, d): t = T(sec); return sum(np.sin(TAU * f0 * q * t + n) * np.exp(-t * (d + n * d * .5)) * .8 ** n for n, q in enumerate([1, 1.71, 2.63, 3.9, 5.2, 7.1]))
    # Деталь встала на место: удар, щелчок замка, короткий звон
    b = empty(1.4); put(b, trim(load(MW + 'metal_slam_01.ogg', .95)), 0, .8); put(b, trim(load(MC + 'clank1.wav', .8)), .015, .6); put(b, clang(310, .9, 7), .005, .16); put(b, trim(load(MC + 'lightclunk1.wav', 1.1)), .16, .5); fin('clank', b)
    # Механизм подаёт деталь: ход мотора с разгоном и остановом
    n = int(1.5 * SR); t = np.arange(n) / SR; env = np.minimum(1, t / .25) * np.minimum(1, (1.5 - t) / .35); ph = np.cumsum(70 + 95 * env) / SR
    x = sum(np.sin(TAU * ph * k + k) / k ** 1.1 for k in (1, 2, 3, 5, 8)) * .3 + filt(noise(n, 0, 90), 700, 3500) * .10 * (1 + np.sin(TAU * ph * 1.0)); fin('whirr', x * env, .2, .42, hi=4200, tail=.2)
    # Винтовка: сухой хлопок, удар в плечо, раскат по воде
    b = empty(2.8); put(b, trim(load(BG + 'shot_01.ogg', .80)), 0, 1.0); put(b, filt(trim(load(BG + 'cannon_02.ogg', 1.25)), None, 1400), 0, .6); t = T(.18); put(b, np.sin(TAU * (88 * t + 2.4 * np.exp(-t * 30))) * np.exp(-t * 22), 0, .7); put(b, filt(noise(int(.05 * SR), 0, 91), 1500, 9000) * np.exp(-np.arange(int(.05 * SR)) / SR * 90), 0, .35)
    w = conv(b, out)[:len(b)]; save('rifle', level(fade(soft(b + w * .35, 1.5), .0005, .7), .92))
    b = empty(.8); put(b, trim(load(MC + 'squeakyclick2.wav', .95)), 0, .35); put(b, trim(load(MC + 'lightclunk1.wav', 1.25)), .05, .7); put(b, trim(load(MC + 'clank1.wav', 1.25)), .27, .7); put(b, trim(load(MC + 'lightclunk1.wav', .95)), .34, .8); fin('bolt', b, .12)
    b = empty(1.0); put(b, trim(load(MC + 'lightclunk1.wav', .8)), 0, .7); put(b, trim(load(MW + 'metal_close_01.ogg', 1.3)), .30, .6); put(b, trim(load(MC + 'clank1.wav', 1.1)), .32, .5); fin('magazine', b, .12)
    # Гильза звенит о камень
    for i in range(2):
        b = empty(1.1); k, g = 0.0, 1.0
        for q in range(5): put(b, clang(2350 + 190 * i + 60 * q, .28, 22), k, .5 * g); put(b, filt(noise(int(.01 * SR), 0, 92 + q), 2500, 9000), k, .10 * g); k += .19 * .72 ** q + .03; g *= .62
        fin('shell_%d' % (i + 1), b, .15, .35, hi=9500)
    # Заброс, поплавок, колокольчик на удочке, трещотка катушки, леска под нагрузкой
    t = T(.55); x = shaped(.55, lambda f, tt: bump(f, 700 + 2600 * np.sin(np.pi * np.minimum(1, tt / .42)) , .45) * np.sin(np.pi * np.minimum(1, tt / .5)) ** 2, 93); save('cast', level(fade(x, .01, .1), .5))
    b = empty(.8); put(b, filt(trim(load(WS + 'splash_10.ogg', 1.25)), 200, 6000), .01, .6); t = T(.16); put(b, np.sin(TAU * (260 * t + 180 * t * t * 3)) * np.exp(-t * 26), 0, .6); fin('plop', b, .1, .6, out)
    def small(f, sec=1.1): t = T(sec); return sum(a * np.sin(TAU * f * r * t + p) * np.exp(-t * d) for r, a, d, p in [(1, 1, 5, 0), (2.02, .5, 7, 1), (2.74, .35, 9, 2), (4.1, .2, 13, .4)])
    b = empty(2.2); r = np.random.default_rng(94)
    for i in range(9): put(b, small(1480 * (1 + .004 * (i % 2)), .9), .04 + i * .115 + r.uniform(-.015, .015), (.5 + .5 * r.random()) * (1 - i * .07))
    fin('rod_bell', b, .2, .55, hi=8000, tail=.5)
    n = int(1.0 * SR); x = np.zeros(n); c = filt(trim(load(MC + 'lightclunk1.wav', 1.9)), 600, 8000)[:int(.035 * SR)]; c = fade(c / np.abs(c).max(), .0005, .02)
    for i in range(24): ring(x, c, i / 24, .5 + .12 * (i % 3)); 
    save('reel', level(x, .5))
    L = 2.4; n = int(L * SR); t = np.arange(n) / SR; x = filt(noise(n, 0, 95), 1500, 6500, loop=True) * (.5 + .3 * np.sin(TAU * 7.5 * t)) * .3 + sum(np.sin(TAU * f * t + f) * a for f, a in ((345, .2), (690, .1), (1035, .05))) * (.6 + .4 * np.sin(TAU * 2.5 * t)); save('line', level(x, .4))
    # Подъёмник: мотор и цепь по кругу; улов ссыпался; колокол отправки
    L = 3.0; n = int(L * SR); t = np.arange(n) / SR; x = sum(np.sin(TAU * f * t + p) * a for f, a, p in ((50, .2, 0), (100, .16, 1), (200, .06, 2), (300, .03, 0)))
    c2 = filt(trim(load(MC + 'clank1.wav', 1.05)), 250, 4200); c2 = c2 / np.abs(c2).max()
    for i in range(18): ring(x, c2, i * L / 18, .34 + .1 * (i % 2))
    save('hoist', level(soft(x + filt(noise(n, -.4, 96), 90, 900, loop=True) * .05, 1.1), .6))
    b = empty(1.6); r = np.random.default_rng(97)
    for i in range(14): put(b, clang(r.uniform(1900, 3300), .35, 16), .02 + .055 * i + r.uniform(0, .03), r.uniform(.2, .5))
    fin('coins', b, .2, .45, hi=9000)

def steps():
    """Шаги целиком из живых записей: ботинок по твёрдому полу и нога на железном листе. Синтеза нет, только сведение и отклик стен."""
    OW = 'sound-effects-pack/x/'; FT = OW + 'Footsteps/'; IM = OW + 'Impacts/'; HS = 'metal-footsteps-on-concrete/x/metal_steps_%02d.wav'; FZ = 'fantozzis-footsteps-grasssand-stone/x/Fantozzi-footsteps/ogg/Fantozzi-Stone%s.ogg'
    hall, well = room(.45, 3000, 8, 1, .004)[:, 0], room(1.15, 2200, 9, 1, .010)[:, 0]
    def one(p, pitch=1.0, lo=None, hi=None):
        x = trim(load(p, pitch), .04); x = filt(x, lo, hi) if lo or hi else x; return x / np.abs(x).max()
    def loud(x, want):   # ровная громкость на слух: по самым громким 60 мс, а не по одиночному пику
        w = int(.06 * SR); e = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, 'same').max()); x = x * want / e; k = np.abs(x).max(); return x * min(1, .92 / k)
    boots = ['step1', 'step2', 'step3', 'step4', 'step2', 'step1', 'step4', 'step3']; bp = [.90, .94, .88, .92, .85, .96, .86, .93]
    iron = [('toasterstep1', .84), ('alt-toasterstep4', .80), ('toasterstep3', .88), ('alt-toasterstep3', .78), ('toasterstep2', .92), ('alt-toasterstep1', .82), ('toasterstep1', .76), ('alt-toasterstep2', .74)]
    for i in range(8):
        boot = one(FT + boots[i] + '.wav', bp[i], 45, 5000)
        # Камень под открытым небом: подошва, твёрдый каблук, немного песка
        b = empty(.6); put(b, boot, 0, 1.0); put(b, one(HS % (3 + i * 2), .74, 150, 3200), .002, .30); put(b, one(HS % (4 + i * 2), .82, 250, 3600), .075 + .006 * (i % 3), .15); put(b, one(FZ % ('L1', 'R2', 'L3', 'R1', 'L2', 'R3', 'L1', 'R2')[i], .95, 700, 6500), .012, .10)
        dry = fade(b, .001, .18); save('step_stone_%d' % (i + 1), loud(dry, .15))
        h = empty(1.0); put(h, dry, 0, 1); h = h + conv(h, hall)[:len(h)] * .30; save('step_hall_%d' % (i + 1), loud(fade(h, .001, .3), .15))
        # Железная ступень: живой удар ноги по листу, под ним вес ботинка, вокруг негромкое эхо каменного колодца
        f, k = iron[i]; m = empty(1.7); put(m, one(IM + f + '.wav', k, 60, 5200), 0, 1.0); put(m, filt(boot, None, 900), .001, .75)
        if i % 3 == 1: put(m, one(IM + 'clamour8.wav', .72, 120, 2600), .012, .16)
        m = m + conv(m, well)[:len(m)] * .20; save('step_iron_%d' % (i + 1), loud(fade(m, .001, .7), .15))
        # Решётка причала: лист тоньше, прутья чуть дребезжат, эха нет
        g = empty(.8); put(g, one(IM + ('alt-toasterstep%d' % (1 + i % 4)) + '.wav', (1.06, 1.12, .98, 1.02, 1.16, 1.0, 1.08, 1.13)[i], 140, 7000), 0, .9); put(g, filt(boot, 60, 1200), .001, .55); put(g, one(MC + 'rattle1.wav', (1.0, 1.1, .92, 1.05, .96, 1.14, .9, 1.02)[i], 900, 7000), .035, .07)
        save('step_grate_%d' % (i + 1), loud(fade(g, .001, .3), .14))
    for i, n in enumerate([10, 14, 15, 9]): save('step_wet_%d' % (i + 1), level(fade(filt(trim(load(WS + 'splash_%02d.ogg' % n, 1.05)), 350, 6500), .002, .12)[:int(.35 * SR)], .5))

def doors():
    hall = room(.9, 2800, 8, 1, .004)[:, 0]; tc = load('tree-creaking/tree_creak.flac', 1.35)
    def out(name, b, wet=.3, pk=.8): b = filt(b, 50, 6000); save(name, level(fade(b + conv(b, hall)[:len(b)] * wet, .002, .4), pk))
    b = empty(1.6); put(b, trim(load(MC + 'lightclunk1.wav', .75)), 0, .5); put(b, fade(filt(tc[int(1.2 * SR):int(2.0 * SR)], 200, 4000), .08, .2), .08, .8); out('door_wood_open', b)
    b = empty(1.6); put(b, fade(filt(tc[int(2.6 * SR):int(3.1 * SR)], 200, 3500), .05, .1), 0, .45); put(b, trim(load(MW + 'wood_hit_04.ogg', .62)), .50, 1); put(b, trim(load(MC + 'lightclunk1.wav', .7)), .56, .5); out('door_wood_shut', b)
    b = empty(1.8); put(b, trim(load(MC + 'clank1.wav', .7)), 0, .5); put(b, fade(filt(tc[int(4.0 * SR):int(4.9 * SR)], 350, 5000), .06, .25), .10, .45); put(b, trim(load(MC + 'squeakyclick2.wav', .55)), .12, .4); out('door_iron_open', b, .4)
    b = empty(2.0); put(b, trim(load(MC + 'squeakyclick2.wav', .6)), 0, .25); put(b, trim(load(MW + 'metal_close_01.ogg', .62)), .45, 1); put(b, filt(load(MI + 'bong1.wav', .5), None, 1500), .46, .25); out('door_iron_shut', b, .4)

def ambient(): water(); air(); iron()
def water():
    # Две разные записи моря разной длины перетекают друг в друга, поэтому рисунок не повторяется. Отдельные накаты звучат поверх, в случайные минуты.
    sea('sea', 47.55, 11, 12, .24, 7000); sea('sea_low', 61.3, 23, 7, .17, 4200)
    for i, w in enumerate(waves()):
        w = w.mean(1); w = w / np.abs(w).max() * np.hanning(len(w)) ** .55; save('roll_%d' % (i + 1), level(fade(filt(w, 38, 5200), .3, .8), .8))
    near()
def waves():
    W = []
    for d, h in (('beach-ocean-waves', '18363__jasinski__alkaibeach'), ('water-waves', '11505__transitking__wavesound')):
        for i in range(1, 5): W.append(load(f'{d}/wave_0{i}_cc0-{h}.flac', .62, True))
    return W
def sea(name, L, seed, many, loud, top):
    # Океан: гул зыби, накаты, шипение гребней, поверх записи настоящих волн
    r = np.random.default_rng(seed); ev = [(r.uniform(0, L), r.uniform(5, 13), r.uniform(.3, 1), r.uniform(-1, 1)) for _ in range(int(L / 4))]
    def swell(tt, side, k):
        s = 0
        for (c, w, g, pan) in ev:
            d = (tt - c - k * .7 + L / 2) % L - L / 2; s = s + g * (1 + side * pan * .6) * np.where(d < 0, np.exp(-(d / (w * .22)) ** 2), np.exp(-(d / (w * .42)) ** 2))
        return s
    ch = []
    for side in (-1, 1):
        def m(f, tt, side=side):
            low = np.maximum(f, 25) ** -.75 * 22 / (1 + (60 / np.maximum(f, 1)) ** 4) * (1 / (1 + (f / 520) ** 2)); hiss = bump(f, 1250, 1.3) * .105
            return low * (.42 + .55 * swell(tt, side, 0)) + hiss * (.10 + .75 * swell(tt, side, 1) ** 1.5)
        ch.append(shaped(L, m, 29 + seed + side))
    n = len(ch[0]); x = np.stack(ch, 1); x /= x.std(); W = waves()
    for i in range(many):
        w = W[i % 8]; w = w / w.std(); w = w * (np.hanning(len(w)) ** .6)[:, None]; p = r.uniform(.4, 1); w = np.roll(w, int(i % 2), 1) * np.array([p, 1.4 - p]); ring(x, w, r.uniform(0, L), loud * r.uniform(.4, 1))
    save(name, level(filt(x, 32, top, loop=True), .9, .16), 128000)
def near():
    r = np.random.default_rng(17); W = waves()
    # Плеск у опор
    L2 = 31.0; x = empty(L2, 2); lw = load(WS + 'loop_water_02.ogg', .7, True); lw = seam(lw / lw.std(), 1.0); idx = np.arange(len(x)); k = int(round(len(x) / len(lw))); y = np.stack([np.interp(idx / len(x) * k * len(lw) % len(lw), np.arange(len(lw)), lw[:, c]) for c in (0, 1)], 1); x += y * .5
    S = [load(WS + 'splash_%02d.ogg' % i, .55, True) for i in (4, 5, 11, 12, 2, 7)]
    for i in range(24): s = fade(S[i % 6] / S[i % 6].std(), .05, .5); p = r.uniform(.3, 1); ring(x, filt(s, 50, 3200) * np.array([p, 1.3 - p]), r.uniform(0, L2), .16 * r.uniform(.4, 1.2))
    for i in range(10): w = W[i % 8]; ring(x, w / w.std() * (np.hanning(len(w)) ** .5)[:, None], r.uniform(0, L2), .5)
    save('sea_near', level(filt(x, 45, 6500, loop=True), .9, .13), 128000)
def air():
    r = np.random.default_rng(12)
    # Ветер: ровный напор, порывы, редкий свист в перилах
    L3 = 37.2; ch = []; g = [(r.uniform(0, L3), r.uniform(2.5, 6), r.uniform(.3, 1)) for _ in range(9)]
    def gust(tt): return sum(a * np.exp(-(((tt - c + L3 / 2) % L3 - L3 / 2) / w) ** 2) for c, w, a in g)
    for side in (0, 1):
        def m(f, tt, side=side):
            q = gust(tt + side * .25); return bump(f, 230 * (1 + .5 * q), 1.25) * (.5 + .8 * q) + bump(f, 620 + 260 * q, .16) * .55 * q ** 2 + bump(f, 1180 + 330 * q, .07) * .5 * np.maximum(0, q - .55) + bump(f, 2600, .9) * .05 * q
        ch.append(shaped(L3, m, 60 + side))
    x = np.stack(ch, 1); x /= x.std()   # поверх синтеза настоящая запись, без гула микрофона
    w = load('mild-wind-background-noise/wind_background_noise_2.wav', 1, True); h = len(x) // 2; k = int(2.5 * SR); a = max(0, (len(w) - h - k) // 2); w = seam(w[a:a + h + k], 2.5); w = filt(np.concatenate([w, w, w[:len(x) - 2 * h]]), 110, 5000, loop=True); x += w / w.std() * .55
    save('wind', level(filt(x, 45, 6000, loop=True), .9, .13), 112000)
    # Дождь снаружи и по крыше
    rn = load('amb-rain-loop-1/amb_rain_loop_1.ogg', 1, True)[:int(34 * SR)]; rn = seam(rn / rn.std(), 2.0); save('rain', level(filt(rn, 180, 9000, loop=True), .9, .13), 128000)
    x = filt(rn, 90, 750, loop=True); x /= x.std(); d = filt(trim(load(MW + 'metal_sheet_05.ogg', 1.6)), 300, 2400); d = d[:int(.09 * SR)] / np.abs(d).max(); d = fade(d, .001, .05)
    for i in range(420): p = r.uniform(.2, 1); q = d[:, None] * np.array([p, 1.2 - p]); ring(x, q, r.uniform(0, len(x) / SR), .55 * r.random() ** 2)
    save('rain_roof', level(x, .9, .11), 112000)
def iron():
    r = np.random.default_rng(13)
    # Гул лампы: сеть 50 Гц, медленное биение, дрожь стекла
    t = T(8.0); h = sum(a * np.sin(TAU * f * t + p) for f, a, p in [(50, .5, 0), (100, 1, 1), (100.25, .5, 2), (150, .25, .3), (200, .42, .9), (200.5, .2, 0), (300, .22, 2), (400, .12, 1), (500, .06, 0), (700, .03, 1)])
    h = h * (1 + .06 * np.sin(TAU * .25 * t)) + filt(noise(len(t), 0, 9), 1800, 5200, loop=True) * .05 * (1 + np.sin(TAU * 100 * t)); save('lamp_hum', level(h, .5))
    # Лебёдка: зубья, цепь, низкий ход вала
    n = int(3.2 * SR); x = np.zeros(n); teeth = 40; c = trim(load(MC + 'lightclunk1.wav', .8)); c = filt(c / np.abs(c).max(), 150, 4500); c2 = trim(load(MW + 'metal_hit_03.ogg', .75)); c2 = c2 / np.abs(c2).max()
    for i in range(teeth): ring(x, c, i * 3.2 / teeth + r.uniform(-.002, .002), .5 * r.uniform(.6, 1)); 
    for i in range(10): ring(x, filt(c2, 90, 2500), i * .32 + .01, .34 * r.uniform(.6, 1))
    w = load('chain-winch-sounds/x/winch - Marker 2.wav', 1.0); w = seam(w, .35)[:n]; w = np.pad(w, (0, max(0, n - len(w)))); x += filt(w, 200, 5000, loop=True) / np.abs(w).max() * .8
    t = T(3.2)[:n]; x += sum(np.sin(TAU * f * t + p) * a for f, a, p in [(43.75, .16, 0), (87.5, .11, 1), (131.25, .06, 2)]) * (1 + .3 * np.sin(TAU * 3.125 * t)); x += filt(noise(n, -.5, 12), 80, 600, loop=True) * .05
    save('winch', level(soft(x, 1.2), .85))
    # Натянутый трос и скрип поворота
    tc = load('tree-creaking/tree_creak.flac', .8); a = seam(cut(tc, 1.0, 5.2), .8); b = seam(cut(load('tree-creaking/tree_creak.flac', 1.25), .6, 4.4), .4); b = np.resize(b, len(a)); save('rope_tension', level(soft(filt(a / a.std() + b / b.std() * .4, 90, 2600, loop=True) * .35, 1.5), .8, .16))
    ir = filt(load(MI + 'bong1.wav', .8), None, 2200); a = seam(cut(load('tree-creaking/tree_creak.flac', 1.0), 2.0, 5.6), .6); y = conv(a, np.resize(ir, len(a)) * np.exp(-np.arange(len(a)) / SR * 9), True); save('creak', level(soft(filt(a / a.std() * .6 + y / y.std(), 120, 3000, loop=True) * .3, 1.5), .8, .16))

TAU = 2 * np.pi
for a in sys.argv[sys.argv.index('--') + 1:]: globals()[a]()
