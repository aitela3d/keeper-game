"""Живые голоса ночных чудищ поверх прежнего призвука. Подключается из night_voices.py и night_voices2.py."""
from voice import *
from cries import *
def murmur(p, a, b, pitch, seed, sec=2.6):
    """Бормотание: живой голос, порезанный на неровные слоги."""
    r = np.random.default_rng(seed); x = np.resize(take(p, a, b, pitch), int(sec * SR)); g = np.zeros(len(x)); t = .1
    while t < sec - .3: d = .10 + .22 * r.random(); n = int(d * SR); put(g, np.hanning(n) ** .7 * (.4 + .6 * r.random()), t); t += d * (.75 + .9 * r.random())
    return norm(x * g)
def rows(names, fn):
    for i, n in enumerate(names): CRY[n] = (lambda i=i: fn[0](i),) + fn[1:]
def night():
    # 1: протяжный вдох и далёкий стон на выдохе
    A = ((BEAR, .30, .16), (PEN % 1, .155, -.14), (BEAR, .235, -.16))
    rows(['night_breath_%d' % k for k in (1, 2, 3)], (lambda i: lay(5.4, (swell(take(GHOST, .3, 2.6, .9), .9, .6), 0, .30), (swell(take(A[i][0], 0, None, A[i][1], arch(A[i][2])), .7, 1.1), 1.0, 1), (swell(take(A[i][0], 0, None, A[i][1] * .667, arch(A[i][2])), .9, 1.0), 1.2, .45)), .35, -13))
    rows(['night_hurt_1', 'night_hurt_2'], (lambda i: take(BEAR2, 0, None, (.62, .52)[i], sink(.4)), .5, -12)); CRY['night_death'] = (lambda: swell(take(BEAR, 0, None, .22, sink(.62)), .15, 1.4), .5, -12)
    # 2: старческое бормотание
    rows(['n2_call_%d' % k for k in (1, 2, 3)], (lambda i: murmur(CAMEL2, .5 + 2 * i, 2.6 + 2 * i, (.74, .66, .80)[i], 40 + i), .45, -14)); CRY['n2_hurt'] = (lambda: take(CAMEL, 2.4, 3.3, .95, sink(.35)), .5, -12); CRY['n2_death'] = (lambda: swell(take(CAMEL2, 6.0, 8.0, .62, sink(.6)), .05, 1.2), .6, -13)
    # 3: мурлыканье переходит в тоскливый зов
    rows(['n3_call_%d' % k for k in (1, 2, 3)], (lambda i: swell(take(CC % 'howl', 0, None, (.135, .115, .15)[i], arch((.12, -.12, .2)[i])), 1.0, 1.4), 1.0, -14)); CRY['n3_hurt'] = (lambda: take(CC % 'howl', 0, None, .42, sink(.4)), .7, -12); CRY['n3_death'] = (lambda: swell(take(CC % 'howl', 0, None, .14, sink(.6)), .2, 1.4), .8, -13)
    # 4: ржавый рог в тумане и скрип
    WOOD = 'tree-creaking/' + sorted(os.listdir(RAW + 'tree-creaking'))[0]
    rows(['n4_call_1', 'n4_call_2'], (lambda i: lay(5.0, (swell(take(SHEEP, .12, None, (.17, .145)[i], arch((.08, -.1)[i])), .8, 1.0), .2, 1), (swell(norm(take(WOOD, 1 + 2 * i, 2.8 + 2 * i, .55)), .3, .5), 1.0, .55)), .5, -14)); CRY['n4_hurt'] = (lambda: take(SHEEP, .1, None, .5, sink(.3)), .7, -12); CRY['n4_death'] = (lambda: swell(take(SHEEP, .1, None, .15, sink(.6)), .1, 1.4), .8, -13)
    # 5: горловой треск, как у захлопнутой глотки
    rows(['n5_call_1', 'n5_call_2'], (lambda i: lay(3.4, (swell(rattle(2.7, lambda u: 34 - 16 * u + 6 * np.sin(5 * u + i), 60 + i), .15, .8), .1, 1), (swell(take(CAMEL2, 1 + i, 2.6 + i, .56, sink(.2)), .3, .9), .2, .4)), .8, -13, .16)); CRY['n5_hurt'] = (lambda: rattle(.9, lambda u: 70 - 30 * u, 63), .8, -12, .16); CRY['n5_death'] = (lambda: swell(rattle(4.2, lambda u: 42 * np.exp(-u * 2.2) + 4, 64), .05, 1.0), .7, -13, .2)
    # 6: к аккорду добавляются живые глотки
    C = ((1, 1.189, 1.498, 2.12), (.89, 1.06, 1.587, 1.888), (1, 1.335, 1.414, 1.782))
    rows(['n6_call_%d' % k for k in (1, 2, 3)], (lambda i: lay(6.4, *[(swell(take((PEACOCK, PEN % 1, BEAR, PEN % 2)[k], 0, None, (.19, .30, .33, .32)[k] * c * .72, arch(.05 * (k - 1.5))), .9, 1.2), .2 + .35 * k, .8) for k, c in enumerate(C[i])]), 1.0, -13)); CRY['n6_hurt'] = (lambda: lay(2.0, *[(take((PEACOCK, PEN % 1)[k % 2], 0, None, .5 * c, sink(.4)), 0, .7) for k, c in enumerate(C[1])]), 1.0, -12); CRY['n6_death'] = (lambda: lay(6.0, *[(swell(take((PEACOCK, PEN % 1, BEAR, PEN % 2)[k], 0, None, .2 * c, sink(.55)), .2, 1.5), .15 * k, .8) for k, c in enumerate(C[1])]), .9, -13)
    # 7: общий хриплый выдох на гребок
    rows(['n7_call_%d' % k for k in (1, 2, 3)], (lambda i: lay(3.0, *[(swell(take(ANIMAL % 'Voice 2' if k == 1 else ANIMAL % 'Voice 1', 0, None, (.60, .47, .72)[k] * (1 - .05 * i), sink(.25)), .15, .4), .22 + (.0, .06, .5)[k], (1, .9, .45)[k]) for k in range(3)]), .4, -13)); CRY['n7_hurt'] = (lambda: lay(1.6, (take(ANIMAL % 'Voice 1', 0, None, .95, sink(.3)), 0, 1), (take(ANIMAL % 'Voice 2', 0, None, .8, sink(.4)), .05, .9)), .5, -12); CRY['n7_death'] = (lambda: lay(5.0, *[(swell(take(ANIMAL % ('Voice', 'Voice 2', 'Voice 1')[k], 0, None, (.42, .30, .36)[k], sink(.55)), .1, 1.0), .3 * k, .9) for k in range(3)]), .6, -13)
    # 8: сухой крик над головой
    rows(['n8_call_1', 'n8_call_2'], (lambda i: (lambda x: lay(3.4, (x * (.55 + .45 * np.sin(TAU * 21 * np.arange(len(x)) / SR)), .7, 1)))(swell(take(PEACOCK, 0, None, (.50, .42)[i], sink(.3)), .3, .6)), .8, -13)); CRY['n8_hurt'] = (lambda: take(PEACOCK, .1, .8, .82, sink(.3)), .6, -13); CRY['n8_death'] = (lambda: swell(take(PEACOCK, 0, None, .34, sink(.6)), .1, 1.2), .6, -13)
    # 9: огромный зверь вздыхает во сне
    rows(['n9_call_1', 'n9_call_2'], (lambda i: lay(7.2, (swell(take(ROAR, .2, 4.4, (.62, .54)[i], arch(.1), 60, 4000), .9, 1.8), 0, 1), (swell(take(BEAR2, 0, None, (.20, .17)[i], sink(.2)), 1.0, 1.8), .6, .75)), .45, -12)); CRY['n9_turn'] = (lambda: lay(8.0, (swell(take(WOOD, 0, 4.0, .5), .5, 1.0), .2, .5), (swell(take(BEAR2, 0, None, .15, arch(.2)), 1.2, 2.0), 1.0, .8)), .9, -13); CRY['n9_hurt'] = (lambda: take(ROAR, .1, 2.4, .85, sink(.3)), .5, -11); CRY['n9_death'] = (lambda: lay(9.0, (swell(take(ROAR, .1, 5.5, .60, sink(.5)), .2, 2.2), 0, 1), (swell(take(BEAR2, 0, None, .13, sink(.5)), .5, 2.0), .5, .7)), .5, -11)
    # 10: вдох и выдох чего-то, для чего море мелкое
    rows(['n10_call_1', 'n10_call_2'], (lambda i: lay(8.6, (swell(take(DONKEY, .1, 1.45, (.170, .150)[i], arch(.12)), 1.4, 2.0), .2, 1), (swell(take(PEACOCK, 0, None, (.115, .10)[i], arch(-.15)), 2.0, 2.4), .6, .4)), .5, -12)); CRY['n10_hurt'] = (lambda: take(DONKEY, .5, 1.45, .26, sink(.4)), .5, -11); CRY['n10_death'] = (lambda: lay(9.5, (swell(take(DONKEY, .1, 1.45, .16, sink(.6)), .3, 2.5), 0, 1), (swell(take(PEACOCK, 0, None, .10, sink(.5)), 1.0, 2.5), .5, .5)), .5, -11)
def night_far():
    WOOD = 'tree-creaking/' + sorted(os.listdir(RAW + 'tree-creaking'))[0]
    distant('night_far_1', take(BEAR, 0, None, .22, arch(.18))); distant('n2_far_1', murmur(CAMEL2, 1, 4, .55, 77, 5.0)); distant('n3_far_1', take(CC % 'howl', 0, None, .12, arch(.2))); distant('n4_far_1', take(SHEEP, .1, None, .14, arch(.1))); distant('n5_far_1', lay(5.5, (take(CAMEL2, 2, 3.4, .34, sink(.3)), 0, 1), (rattle(4.0, lambda u: 15 - 7 * u, 78), .5, .35)))
    distant('n6_far_1', lay(6, *[(take(PEACOCK, 0, None, .16 * c, arch(.06)), .3 * k, .8) for k, c in enumerate((1, 1.189, 1.498, 2.0))])); distant('n7_far_1', lay(6, *[(take(ANIMAL % 'Voice 1', 0, None, .42, sink(.2)), 2.0 * k, 1 - .15 * k) for k in range(3)])); distant('n8_far_1', take(PEACOCK, 0, None, .32, sink(.25))); distant('n9_far_1', take(BEAR2, 0, None, .15, arch(.15)), -17); distant('n10_far_1', take(DONKEY, .1, 1.45, .14, arch(.15)), -17)
