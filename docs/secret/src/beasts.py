"""Ночные существа. beasts.py n1 n2 ..."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../tools/blender'))
from beast import *
F = 'docs/secret/models'
def finger(b, c, L, r0, claw=.10):
    b.skin(c, lambda s: r0 * (1 - .55 * s) * (1 + .28 * g(s, .33, .05) + .24 * g(s, .66, .05)) * math.sqrt(max(0, 1 - max(0, s - .93) / .075)), 22, 9, lambda s, a: .006 * N3(s * 18, math.cos(a), math.sin(a)))
    b.spike(c, (0, 0, L * .94), (0, .02, L + claw), r0 * .42, .5, .4)

def iso(s, a, r, L, k, o=0.0): return N3(r * math.cos(a) * k + o, r * math.sin(a) * k, s * L * k)
def lobe(a, at, w): return math.exp(-(((a - at + math.pi) % TAU - math.pi) / w) ** 2)
UP_, DN_ = -math.pi / 2, math.pi / 2     # спина и грудь на окружности тела

def n1():
    b = Beast('n1', F); T = 12.4
    def rad(f):
        r = .40 + .05 * g(f, .10, .08) + .22 * g(f, .295, .055) + .16 * g(f, .345, .035) + (.19 - .40) * ss(.345, .47, f) + .13 * g(f, .925, .028) + .07 * g(f, .965, .03) - .035 * g(f, .872, .02)
        return r * math.sqrt(min(1, max(0, (1.002 - f) / .035)))
    body = b.chain(T, 19, None); b.chains[body]['r'] = [max(.3, rad(i / 18) + .10) for i in range(19)]
    def disp(f, a):
        fr, bk, sd = math.sin(a), max(0, -math.sin(a)), math.cos(a); r = rad(f)
        d = .040 * iso(f, a, r, T, 2.2) + .016 * iso(f, a, r, T, 7, 5)
        rib = max(0, math.sin(f * 250 - 4.5 * fr)) ** 1.5 * ss(.15, .20, f) * (1 - ss(.325, .345, f))
        d += .042 * rib * ss(.25, .60, abs(sd)) * (1 - .7 * bk)
        d -= .06 * lobe(a, DN_, .28) * g(f, .29, .06) + .09 * max(0, fr) ** 2 * g(f, .185, .03)                                # грудина, впалый живот
        d += .075 * lobe(a, UP_, .20) * (.45 + .55 * math.cos(f * 300) ** 2) * ss(.12, .2, f) * (1 - ss(.86, .90, f))         # позвонки
        for sg in (0, math.pi): d += .10 * lobe(a, sg, .55) * g(f, .352, .018)                                                 # плечи
        for q in (.95, 2.19): d += .055 * lobe(a, q, .16) * g(f, .358, .012) + .030 * lobe(a, q + .15 * math.sin(f * 14), .13) * ss(.38, .45, f) * (1 - ss(.80, .88, f))
        gill = max(0, math.sin(f * 420)) ** 3 * ss(.795, .805, f) * (1 - ss(.850, .860, f)); d -= .040 * gill * ss(.35, .7, abs(sd))
        for sg in (-1, 1): d -= .105 * lobe(a, UP_ + sg * .85, .30) * g(f, .938, .013) - .030 * (lobe(a, UP_ + sg * .62, .30) + lobe(a, UP_ + sg * 1.15, .22)) * g(f, .930, .022)     # пустые глазницы и надбровья
        for sg in (.12, math.pi - .12): d -= .060 * lobe(a, sg, .10) * ss(.952, .962, f); d += .022 * (lobe(a, sg + .24, .10) + lobe(a, sg - .24, .10)) * ss(.955, .965, f)              # щель рта
        d -= .05 * lobe(a, UP_, .35) * g(f, .962, .02)
        d += .008 * math.sin(f * 620 + 4 * iso(f, a, r, T, 3, 9)) * ss(.62, .72, f) * (1 - ss(.86, .9, f)) * max(0, .3 + .7 * fr)
        return d
    b.skin(body, rad, 270, 52, disp, tone=lambda f, a: .45 + .45 * max(0, math.sin(a)) * ss(.2, .4, f))
    for k in range(18):                                                    # зубы вдоль щели, редкие
        sg = 1 if k % 2 else -1; f = .966 + .0033 * (k // 2); x = sg * rad(f) * .97
        b.spike(body, (x * .90, .05, f * T), (x * 1.0, -.035 - .02 * b.rnd.random(), f * T + .02), .011, .5, .4)
    for sg in (-1, 1):
        L = 5.5; arm = b.chain(L, 8)
        ra = lambda s: (.205 - .125 * s + .10 * g(s, .04, .06) + .045 * g(s, .47, .03) - .02 * g(s, .40, .05) + .035 * g(s, .60, .07) + .03 * g(s, .95, .03)) * math.sqrt(min(1, max(0, (1.01 - s) / .03)))
        b.skin(arm, ra, 110, 24, lambda s, a: .022 * iso(s, a, ra(s), L, 4, sg * 7) + .008 * iso(s, a, ra(s), L, 14, 3) + .020 * lobe(a, 1.2 + 3 * s, .3) * (1 - g(s, .47, .06)) + .022 * lobe(a, -1.9 - 2 * s, .22) * ss(.5, .6, s) + .03 * lobe(a, UP_, .5) * g(s, .475, .02))
    for sg in (-1, 1):
        for k in range(3): L = (1.1, 1.3, .95)[k]; finger(b, b.chain(L, 4), L, .042, .16)
    for k in range(8):
        L = (2.2, 1.9, 1.6, 1.8, 1.2, 1.3, 1.0, .9)[k]; c = b.chain(L, 5); rr = lambda s: (.055 - .044 * s) * math.sqrt(min(1, max(0, (1.005 - s) / .02)))
        b.skin(c, rr, 46, 10, lambda s, a: .012 * iso(s, a, rr(s), L, 9, k))
    b.save()

def curve(P):
    """Плавный профиль по точкам (s, r)."""
    def f(s):
        for (a, u), (b, v) in zip(P, P[1:]):
            if s <= b: t = max(0, (s - a) / (b - a)); return u + (v - u) * t * t * (3 - 2 * t)
        return P[-1][1]
    return f
def cap(s, k=.03): return math.sqrt(min(1, max(0, (1.002 - s) / k)))
def tip(s, k=.03): return cap(s, k) * cap(1 - s, k)
def limb(b, L, n, r0, r1, joints=(.5,), ns=90, na=16, hit=None, bony=1.0, seed=0, tone=None):
    """Тонкая конечность: кость, узловатые суставы, жилы."""
    c = b.chain(L, n, hit); rr = lambda s: (r0 + (r1 - r0) * s + sum(.45 * r0 * g(s, j, .022) for j in joints)) * tip(s, .012)
    b.skin(c, rr, ns, na, lambda s, a: bony * (.10 * r0 * iso(s, a, rr(s), L, 1.1 / r0 * .35, seed) + .16 * r0 * lobe(a, 1.1 + 2.2 * s + seed, .30) + .13 * r0 * lobe(a, -1.7 - 1.6 * s, .24) + .05 * r0 * iso(s, a, rr(s), L, 1.4 / r0, seed + 3)), tone=tone or (lambda s, a: .35 + .3 * max(0, math.sin(a)))); return c

def n2():       # горбатое тело на шести длинных ходулях, на спине узлы
    b = Beast('n2', F); L = 3.3; pr = curve([(0, .10), (.08, .34), (.30, .50), (.55, .62), (.70, .46), (.80, .17), (.87, .15), (.93, .27), (.98, .20), (1, .10)]); c = b.chain(L, 10); b.chains[c]['r'] = [max(.25, pr(i / 9) + .12) for i in range(10)]
    def disp(s, a):
        r = pr(s); bk = lobe(a, UP_, .9); d = .035 * iso(s, a, r, L, 1.9) + .013 * iso(s, a, r, L, 8, 5); d += .16 * bk * g(s, .52, .13) + .06 * lobe(a, UP_, .16) * (.4 + .6 * max(0, math.cos(s * 95))) * ss(.1, .2, s) * ss(.9, .82, s)
        d += .030 * max(0, math.sin(s * 105 - 3 * abs(math.cos(a)))) * ss(.25, .32, s) * ss(.68, .60, s) * ss(.2, .6, math.sin(a)); d -= .05 * max(0, math.sin(a)) ** 3 * g(s, .22, .08)
        for q in (.75, math.pi - .75): d -= .05 * lobe(a, q, .30) * g(s, .935, .018); d += .03 * lobe(a, q, .45) * g(s, .955, .012)
        d -= .055 * lobe(a, DN_, .16) * ss(.885, .895, s) * ss(.925, .915, s); return d
    b.skin(c, lambda s: pr(s) * tip(s, .015), 170, 40, disp, tone=lambda s, a: .3 + .35 * max(0, math.sin(a)))
    for q, z, r in ((.62, .945, .042), (math.pi - .62, .945, .042), (.95, .932, .030), (math.pi - .95, .932, .030), (.40, .930, .026), (math.pi - .40, .930, .026)): rr = pr(z) * .93; b.ball(c, (rr * math.cos(q), rr * math.sin(q), z * L), r, .75, .5, 10)
    for k in range(6): q = limb(b, 5.2, 7, .105, .040, (.42, .78), 84, 11, seed=k); [b.spike(q, (.03 * math.cos(t), .03 * math.sin(t), 5.12), (.16 * math.cos(t), .16 * math.sin(t), 5.34), .022, .5, .3) for t in (0, 2.1, 4.2)]
    for k in range(2): limb(b, 3.5, 7, .085, .045, (.45, .97), 80, 14, seed=9 + k)
    for k in range(6): finger(b, b.chain((.62, .74, .56)[k % 3], 3), (.62, .74, .56)[k % 3], .030, .11)
    for k in range(5):                                                      # узлы из сети за спиной
        l = (1.25, .95, 1.4, .8, 1.05)[k]; q = b.chain(l, 3); R = (.34, .27, .38, .24, .30)[k]; pr2 = curve([(0, .05), (.12, .07), (.30, .5), (.62, 1), (.88, .75), (1, .1)])
        net = lambda s, a, k=k: max(abs(math.sin(a * 5 + s * 16 + k)), abs(math.sin(a * 5 - s * 16 + k))) ** 14
        b.skin(q, lambda s: R * pr2(s) * tip(s, .02), 44, 30, lambda s, a, k=k: .16 * R * iso(s, a, R, l, 2.6 / R * .4, 7 * k) + .055 * R * net(s, a), feat=lambda s, a: .5 if net(s, a) > .55 and s > .12 else .05, tone=.6)
    b.save(16, .7)

def n3():       # длинное бледное тело, плывёт лицом вверх
    b = Beast('n3', F); L = 3.6; pr = curve([(0, .20), (.07, .29), (.25, .22), (.45, .30), (.60, .37), (.70, .30), (.765, .115), (.80, .11), (.86, .20), (.93, .235), (.975, .18), (1, .08)]); c = b.chain(L, 10); b.chains[c]['r'] = [max(.22, pr(i / 9) + .12) for i in range(10)]
    def disp(s, a):
        r = pr(s); fr = math.sin(a); sd = math.cos(a); d = .016 * iso(s, a, r, L, 2.2) + .006 * iso(s, a, r, L, 10, 4)
        d += .022 * max(0, math.sin(s * 118 - 4.0 * abs(sd))) ** 1.4 * ss(.40, .46, s) * ss(.655, .62, s) * ss(-.1, .4, fr) * ss(.15, .45, abs(sd)); d -= .055 * max(0, fr) ** 2 * g(s, .27, .07) + .02 * lobe(a, DN_, .12) * ss(.42, .47, s) * ss(.66, .62, s)
        for q in (.75, math.pi - .75): d += .035 * lobe(a, q, .20) * g(s, .675, .010) + .03 * lobe(a, q, .30) * g(s, .10, .03)
        for q in (1.12, math.pi - 1.12): d -= .062 * lobe(a, q, .26) * g(s, .925, .013); d += .014 * lobe(a, q, .5) * g(s, .945, .010)
        d += .030 * lobe(a, DN_, .13) * g(s, .905, .016); d -= .075 * lobe(a, DN_, .26) * g(s, .868, .010) - .012 * lobe(a, DN_, .5) * (g(s, .855, .006) + g(s, .881, .006)); return d
    b.skin(c, lambda s: pr(s) * tip(s, .02), 180, 46, disp, tone=lambda s, a: .35 + .55 * max(0, math.sin(a)), sq=lambda s: (1 + .28 * g(s, .60, .12) + .15 * g(s, .08, .06), 1 - .12 * g(s, .55, .15)))
    for k in range(2):
        l = 3.3; q = b.chain(l, 6); rr = curve([(0, .17), (.10, .16), (.42, .10), (.47, .115), (.55, .105), (.62, .095), (.86, .048), (.90, .055), (1, .02)]); b.skin(q, lambda s: rr(s) * tip(s, .01), 90, 16, lambda s, a, k=k: .012 * iso(s, a, .1, l, 6, k), tone=.5); foot = curve([(0, .05), (.3, .10), (1, .19)])
        b.skin(q, lambda s: foot((s - .90) / .22) * cap((s - .90) / .22, .06), 22, 18, lambda s, a: .02 * math.cos(5 * a) * ss(.98, 1.1, s) * abs(math.cos(a)), 0, .5, .90, 1.12, sq=lambda s: (1, .20))
    for k in range(2):
        l = 3.9; q = limb(b, l, 8, .098, .050, (.46, .82), 110, 16, seed=k + 4, bony=.7); palm = curve([(0, .05), (.25, .13), (1, .15)])
        b.skin(q, lambda s: palm((s - .83) / .08) * tip((s - .82) / .10, .1), 16, 16, None, 0, .6, .83, .915, sq=lambda s: (1, .30))
        for m in range(4): x = -.105 + .07 * m; e = (.80, .95, .92, .74)[m]; b.spike(q, (x, 0, .90 * l), (x * 2.6, .02, .90 * l + e), .032, .1, .6, 8, (0, 0, .03), 9)
    for k in range(9): l = 1.5 + .25 * (k * 5 % 4); q = b.chain(l, 5); b.skin(q, lambda s: (.050 - .044 * s) * tip(s, .02), 34, 8, lambda s, a, k=k: .014 * iso(s, a, .05, l, 9, k), tone=.1)
    b.save(16, .7)

def n4():       # трёхногая вышка с рёберной клеткой наверху, внутри тёплый свет
    b = Beast('n4', F); L = 7.4; pr = curve([(0, .10), (.05, .30), (.12, .34), (.24, .19), (.50, .125), (.80, .10), (.93, .13), (1, .20)]); c = b.chain(L, 14); b.chains[c]['r'] = [max(.24, pr(i / 13) + .12) for i in range(14)]
    b.skin(c, lambda s: pr(s) * tip(s, .01), 230, 26, lambda s, a: .014 * iso(s, a, pr(s), L, 3) + .006 * iso(s, a, pr(s), L, 12, 2) + .035 * lobe(a, UP_, .3) * max(0, math.cos(s * 190)) * ss(.14, .2, s) + .018 * lobe(a, 1.0 + 9 * s, .3) + .014 * lobe(a, 3.4 + 7 * s, .25), tone=.4)
    k_ = b.chain(1.55, 4, [.45, .62, .62, .35])                               # клетка
    b.ball(k_, (0, 0, .78), .27, .97, .5, 26, (1, 1, 1.25)); b.skin(k_, lambda s: .055 * tip(s, .05), 20, 10, None, .1, .4, .0, .42)
    for i in range(9):
        a = TAU * i / 9; P = [b.at(k_, r * math.cos(a + tw), r * math.sin(a + tw), z) for r, z, tw in ((.12, -.05, 0), (.34, .12, .05), (.52, .42, .12), (.57, .80, .18), (.48, 1.14, .25), (.28, 1.42, .30), (.06, 1.56, .35))]
        n0 = len(b.p.f); b.p.tube([P[int(j / 4)].lerp(P[min(6, int(j / 4) + 1)], (j % 4) / 4) for j in range(25)], [.040 * (1 - .45 * abs(j / 24 - .4)) for j in range(25)], 9, tone=.4)
        for f in range(n0, len(b.p.f)): b.p.edge[f] = .42
    for k in range(3): limb(b, 6.4, 7, .125, .050, (.45, .80), 130, 14, hit=[.2, .18, .18, .2, .16, .14, .12], seed=k + 20)
    for k in range(10): l = 1.6 + .35 * (k * 3 % 4); q = b.chain(l, 4); b.skin(q, lambda s: (.070 - .056 * s) * tip(s, .02), 40, 9, lambda s, a, k=k: .022 * iso(s, a, .06, l, 6, k), tone=.2, sq=lambda s: (1.7, .5))
    b.save(16, .7)

def n5():       # складная линейка из восьми плоских звеньев, лицо в середине
    b = Beast('n5', F); l = 1.72
    for k in range(8):
        w = .26 + .05 * math.sin(k * 1.9); q = b.chain(l, 3, [.24, .27, .24]); knob = lambda s: g(s, .03, .035) + g(s, .97, .035)
        def disp(s, a, k=k): d = .018 * iso(s, a, .25, l, 3, k * 5) + .007 * iso(s, a, .25, l, 12, k) + .030 * max(0, math.sin(s * 44)) * ss(.55, .9, abs(math.cos(a))) * (1 - knob(s)) - .040 * lobe(a, DN_, .5) * g(s, .5, .3) - .03 * lobe(a, UP_, .5) * g(s, .5, .3); return d
        def face(s, a):
            d = disp(s, a, 4)
            for q_ in (DN_ - .42, DN_ + .42): d -= .075 * lobe(a, q_, .20) * g(s, .60, .055)
            return d - .085 * lobe(a, DN_, .34) * g(s, .33, .035) + .035 * lobe(a, DN_, .16) * g(s, .48, .06)
        b.skin(q, lambda s: (w * (1 - .35 * math.sin(math.pi * s)) + .05 * knob(s)) * tip(s, .11) * (1.25 if k == 4 else 1), 110 if k == 4 else 60, 60 if k == 4 else 30, face if k == 4 else disp, tone=lambda s, a: .35 + .35 * abs(math.sin(a)), sq=lambda s: (1, .42 + .45 * knob(s)))
        if k == 4: [b.ball(q, (sg * .125, .085, .60 * l), .030, .75, .5, 10) for sg in (-1, 1)]
    for k in range(8): L = (.85, 1.05, 1.0, .72)[k % 4]; finger(b, b.chain(L, 4), L, .052, .13)
    b.save(16, .7)

def n6():       # девять голов на шеях, рты круглые
    b = Beast('n6', F)
    for k in range(9):
        L = (4.9, 4.2, 4.5, 3.7, 4.0, 3.5, 3.2, 3.0, 2.7)[k]; h = .70 / L; z = lambda s: (s - 1) / h + 1      # z 0..1 на голове
        pr = lambda s: (.30 - .16 * ss(0, .55, s)) if z(s) < 0 else curve([(0, .14), (.10, .15), (.34, .215), (.60, .245), (.78, .225), (.92, .145), (1, .02)])(z(s))
        c = b.chain(L, 8, [max(.20, pr(i / 7) + .11) for i in range(8)])
        def disp(s, a, k=k):
            r = pr(s); q = z(s); d = .016 * iso(s, a, r, L, 3.2, 11 * k) + .006 * iso(s, a, r, L, 12, k); d += (.018 * lobe(a, 1.0 + 6 * s + k, .3) + .014 * lobe(a, 3.9 + 5 * s, .3) + .010 * math.sin(s * L * 34)) * ss(.05, -.4, q)
            if q > -.1:
                d -= .185 * math.exp(-((a - DN_) / .44) ** 2 - ((q - .30) / .165) ** 2); d += .026 * math.exp(-((math.hypot((a - DN_) / .60, (q - .30) / .23) - 1) / .22) ** 2)
                for sg in (-1, 1): d -= .072 * lobe(a, DN_ + sg * .56, .27) * g(q, .65, .075); d += .018 * lobe(a, DN_ + sg * .5, .4) * g(q, .77, .05)
                d += .022 * lobe(a, DN_, .15) * g(q, .56, .07)
            return d
        b.skin(c, lambda s: pr(s) * cap(s, .012), 96, 30, disp, tone=lambda s, a: .45 + .40 * max(0, math.sin(a)) * ss(-.1, .1, z(s)) - .45 * math.exp(-((a - DN_) / .46) ** 2 - ((z(s) - .30) / .17) ** 2))
    b.save(14, .6)

def n7():       # общая спина под водой, четыре торса, восемь длинных рук-вёсел
    b = Beast('n7', F); L = 9.6; pr = curve([(0, .03), (.10, .14), (.25, .34), (.5, .42), (.8, .40), (.93, .28), (1, .08)]); c = b.chain(L, 14, None); b.chains[c]['r'] = [max(.2, pr(i / 13) + .08) for i in range(14)]
    b.skin(c, lambda s: pr(s) * tip(s, .015), 130, 20, lambda s, a: .03 * iso(s, a, pr(s), L, 1.8) + .09 * lobe(a, UP_, .2) * max(0, math.cos(s * 170)) + .01 * iso(s, a, pr(s), L, 8, 2), tone=.35)
    for k in range(4):
        l = 2.35; q_ = curve([(0, .30), (.18, .24), (.42, .31), (.60, .36), (.70, .24), (.75, .105), (.79, .10), (.86, .185), (.94, .20), (1, .07)]); t = b.chain(l, 6, [max(.22, q_(i / 5) + .12) for i in range(6)])
        def disp(s, a, k=k):
            r = q_(s); fr = math.sin(a); sd = math.cos(a); d = .018 * iso(s, a, r, l, 2.6, 9 * k) + .006 * iso(s, a, r, l, 11, k); d += .055 * lobe(a, UP_, .18) * (.4 + .6 * max(0, math.cos(s * 75))) * ss(.80, .72, s) + .022 * max(0, math.sin(s * 80 - 3 * abs(sd))) * ss(.28, .34, s) * ss(.64, .58, s) * ss(.1, .4, abs(sd)) - .05 * max(0, fr) ** 2 * g(s, .22, .08)
            for q in (.0, math.pi): d += .07 * lobe(a, q, .5) * g(s, .635, .03)
            d -= .045 * lobe(a, DN_, .75) * g(s, .905, .022) * (1.0 if k else .35); d -= 0 if k else .06 * lobe(a, DN_, .5) * g(s, .855, .012); return d
        b.skin(t, lambda s: q_(s) * tip(s, .02), 92, 32, disp, tone=lambda s, a: .35 + .4 * max(0, math.sin(a)))
    for k in range(8):
        l = 3.7; q = limb(b, l, 6, .080, .048, (.42,), 56, 11, seed=k, bony=.8); pal = curve([(0, .04), (.35, .17), (.8, .20), (1, .12)])
        b.skin(q, lambda s: pal((s - .80) / .22) * tip((s - .80) / .22, .08), 26, 22, lambda s, a: .025 * math.cos(9 * math.acos(max(-1, min(1, math.cos(a))))) * ss(.86, .98, s), 0, .5, .80, 1.02, sq=lambda s: (1, .16))
    b.save(14, .7)

def n8():       # мохнатое тело, четыре рваных крыла, перистые усы, висячие ноги
    b = Beast('n8', F); L = 2.7; pr = curve([(0, .02), (.10, .13), (.35, .24), (.55, .22), (.62, .19), (.75, .31), (.84, .26), (.88, .17), (.94, .20), (1, .06)]); c = b.chain(L, 8, None); b.chains[c]['r'] = [max(.26, pr(i / 7) + .14) for i in range(8)]
    b.skin(c, lambda s: pr(s) * tip(s, .02), 170, 40, lambda s, a: .012 * iso(s, a, pr(s), L, 5) + .030 * max(0, math.sin(s * 62)) * ss(.60, .52, s) + .045 * max(0, N3(math.cos(a) * 7, math.sin(a) * 7, s * 9)) * ss(.58, .68, s) * ss(.92, .84, s), tone=lambda s, a: .5 + .3 * math.sin(s * 62) * ss(.6, .5, s))
    rnd = b.rnd
    for k in range(150): a = rnd.random() * TAU; s = .60 + .30 * rnd.random(); r = pr(s) * .95; q = (r * math.cos(a), r * math.sin(a), s * L); b.spike(c, q, (q[0] * 1.45, q[1] * 1.45, q[2] - .10 - .08 * rnd.random()), .012, .15, .95, 4, seg=2)
    for sg in (-1, 1): b.ball(c, (sg * .145, .06, .945 * L), .085, .75, .5, 16)
    def wing(l, W, seed, sg):
        ch = curve([(0, .30), (.18, .62), (.55, 1.0), (.82, .86), (.95, .52), (1, .16)]); q = b.chain(l, 6, [.55 * W, .7 * W, .8 * W, .75 * W, .6 * W, .3 * W]); lead = curve([(0, 0), (.5, .10), (1, -.38)])
        rag = lambda s, a: (1 - .10 * max(0, N3(s * 9, seed, 0)) - (.24 * max(0, N3(s * 5, seed, 4)) ** .7 + .06 * abs(math.sin(s * 34))) * ss(.1, .9, -sg * math.cos(a)))
        b.skin(q, lambda s: ch(s) * W, 62, 42, lambda s, a: ch(s) * W * (rag(s, a) - 1) + .012 * max(0, math.sin(math.atan2(s * l + .3, sg * math.cos(a) * ch(s) * W + .9 * W) * 34)), tone=lambda s, a: .30 + .28 * g(math.hypot(s - .56, .55 * math.cos(a)), .15, .10) - .25 * g(math.hypot(s - .56, .55 * math.cos(a)), 0, .08) + .22 * iso(s, a, W, l, 2.2, seed) + .25 * ss(.80, .95, s), off=lambda s: (sg * lead(s) * W, 0), sq=lambda s: (1, .020 / max(.05, ch(s) * W)))
        for m in range(4):                                                  # жилки
            P = [b.at(q, sg * W * (.75 - .42 * m) * (.12 + t * (1 if m < 3 else .8)) * ch(t * .97) + sg * lead(t) * W * t, 0, t * l * (.97 - .05 * m)) for t in [j / 14 for j in range(15)]]; n0 = len(b.p.f); b.p.tube(P, [.030 * (1 - .8 * j / 14) for j in range(15)], 6, tone=.2)
            for f in range(n0, len(b.p.f)): b.p.edge[f] = .1
    for sg in (-1, 1): wing(3.9, 1.05, 3 + sg, sg)
    for sg in (-1, 1): wing(2.6, .95, 13 + sg, sg)
    for sg in (-1, 1):
        q = b.chain(1.35, 4); b.skin(q, lambda s: (.022 - .015 * s) * tip(s, .02), 26, 7, tone=.3)
        for m in range(30): z = .15 + 1.15 * m / 30; e = .20 * math.sin(math.pi * (.12 + .85 * m / 30)); [b.spike(q, (0, 0, z), (u * e, .01, z + .10), .008, .15, .7, 4, seg=2) for u in (-1, 1)]
    for k in range(4): limb(b, 1.75, 4, .045, .020, (.40, .72), 46, 9, seed=k)
    b.save(14, .5)

def n9():       # склон: лопатка, плечо и начало руки
    b = Beast('n9', F); b.gap = 30.0; L = 27.0; pr = curve([(0, 2.6), (.16, 4.2), (.34, 5.1), (.50, 5.6), (.62, 4.9), (.74, 3.1), (.88, 2.55), (1, 2.2)]); c = b.chain(L, 10, None); b.chains[c]['r'] = [pr(i / 9) * .96 for i in range(10)]
    def disp(s, a):
        r = pr(s); d = .75 * iso(s, a, r, L, .11) + .26 * iso(s, a, r, L, .36, 4) + .085 * iso(s, a, r, L, 1.1, 8) + .03 * iso(s, a, r, L, 3.2, 2)
        d += .85 * lobe(a, UP_ + .95 - 1.5 * s, .20) * ss(.12, .24, s) * ss(.56, .46, s) + .40 * lobe(a, UP_ + .1, 1.0) * g(s, .28, .10)          # край лопатки наискось
        d += .22 * lobe(a, UP_ + .35, .12) * max(0, math.cos(s * 78)) ** 2 * ss(.02, .06, s) * ss(.36, .28, s)
        d += .80 * lobe(a, UP_ - .15, .70) * g(s, .575, .055) - .55 * lobe(a, UP_ + .2, 1.1) * g(s, .672, .022) + .30 * lobe(a, UP_ - .55, .30) * ss(.66, .72, s) * ss(.93, .86, s); d += .16 * math.sin(s * 210 + 5 * iso(s, a, r, L, .2, 3)) * g(s, .69, .05) + .10 * math.sin(s * 320 + 4 * math.cos(a)) * ss(.76, .82, s) * .5
        for q, w in ((UP_ - .5, .14), (UP_ + .25, .12), (UP_ + 1.0, .16)): d += .16 * lobe(a, q + .25 * math.sin(s * 9 + q * 3), w) * ss(.60, .70, s)
        return d
    b.skin(c, lambda s: pr(s) * tip(s, .02), 210, 108, disp, tone=lambda s, a: .38 + .55 * iso(s, a, pr(s), L, .22, 6) + .3 * iso(s, a, pr(s), L, .8, 1), sq=lambda s: (.92, 1.0))
    rnd = b.rnd
    for k in range(300):                                                    # ракушки пятнами
        s = rnd.uniform(.08, .95); a = UP_ + rnd.gauss(0, .85); r = pr(s) + disp(s, a)
        if iso(s, a, 5, L, .16, 20) < .05: continue
        q = Vector((r * .92 * math.cos(a), r * math.sin(a), s * L)); o = Vector((math.cos(a), math.sin(a), 0)); h = rnd.uniform(.05, .13); b.spike(c, q - o * .05, q + o * h, h * .8, .46, .4, 6, seg=2)
    for k in range(14): l = 2.5 + 2.2 * rnd.random(); q = b.chain(l, 4); b.skin(q, lambda s: (.16 - .11 * s) * tip(s, .02), 40, 10, lambda s, a, k=k: .05 * iso(s, a, .15, l, 3, k), tone=.05, sq=lambda s: (1.9, .35))
    b.save(16, 3.0)

def n10():      # верх головы до глаз
    b = Beast('n10', F); b.gap = 30.0; L = 17.0; pr = lambda s: (7.6 + .9 * ss(0, .3, s) if s < .42 else 8.5 * math.sqrt(max(0, 1 - ((s - .42) / .582) ** 2.35))) + .001; c = b.chain(L, 7, None); b.chains[c]['r'] = [max(1.5, pr(i / 6) * .95) for i in range(7)]; EX, EZ = .40, .47
    def disp(s, a):
        r = pr(s); fr = math.sin(a); d = .55 * iso(s, a, r, L, .10) + .20 * iso(s, a, r, L, .34, 4) + .07 * iso(s, a, r, L, 1.1, 8) + .028 * iso(s, a, r, L, 3.0, 2); d += .16 * math.sin(s * 95 + 3 * iso(s, a, r, L, .15, 5) + 1.6 * math.cos(2 * a)) * ss(.55, .64, s) * ss(.86, .78, s) * ss(0, .5, fr)
        for sg in (-1, 1):
            q = DN_ + sg * EX; e = math.hypot(((a - q + math.pi) % TAU - math.pi) / .185, (s - EZ) / .066); d -= 2.3 * math.exp(-e ** 3 * .30); d += .30 * math.exp(-((e - 1.75) / .25) ** 2) + 1.25 * lobe(a, q, .34) * g(s, EZ + .118, .030) + .10 * math.sin(e * 15) * ss(1.6, 1.9, e) * ss(3.4, 2.2, e)
        d += .95 * lobe(a, DN_, .24) * ss(.56, .42, s); d -= .30 * lobe(a, DN_, .22) * g(s, .60, .05)
        for sg in (-1, 1): d -= .55 * lobe(a, DN_ + sg * 1.05, .28) * g(s, .50, .09)
        return d
    b.skin(c, lambda s: pr(s) * cap(s, .02), 180, 132, disp, tone=lambda s, a: .34 + .55 * iso(s, a, pr(s), L, .2, 6) + .25 * iso(s, a, pr(s), L, .7, 1), sq=lambda s: (.93, 1.03))
    for sg in (-1, 1):                                                      # глаза: отдельный шар, зрачок к +Y
        e = b.chain(2.4, 3, [1.0, 1.25, 1.0]); R = 1.22; p = b.p; n, m = 48, 44; I = []
        for i in range(m + 1):
            th = math.pi * i / m; I.append([p._v(b.at(e, R * math.sin(th) * math.cos(TAU * k / n), R * math.cos(th) * (1.05 if th < .75 else 1), 1.2 + R * math.sin(th) * math.sin(TAU * k / n))) for k in range(n)])
        for i in range(m):
            th = math.pi * (i + .5) / m
            for k in range(n): ph = TAU * (k + .5) / n; pup = th < .36; iris = th < .80; p.face((I[i][k], I[i][(k + 1) % n], I[i + 1][(k + 1) % n], I[i + 1][k]), .75 if pup else (.97 if iris else .0), .2 + .5 * abs(math.sin(ph * 17 + th * 9)) if iris else .95)
    for sg in (-1, 1):
        for up in (1, -1):                                                  # веки: четвертинки сферы, поворот задаёт игра
            e = b.chain(2.4, 3); p = b.p; n, m = 30, 16; R = 1.34; I = [[p._v(b.at(e, (R + .05 * N3(k * .4, i * .5, up)) * math.cos(math.pi * k / n), (R + .05 * math.sin(i * 1.9)) * math.sin(math.pi * k / n) * math.cos(.5 * math.pi * i / m), 1.2 + up * R * math.sin(math.pi * k / n) * math.sin(.5 * math.pi * i / m))) for k in range(n + 1)] for i in range(m + 1)]
            for i in range(m):
                for k in range(n): f = (I[i][k], I[i][k + 1], I[i + 1][k + 1], I[i + 1][k]); p.face(f if up > 0 else f[::-1], .0, .35 + .3 * (i % 2))
    rnd = b.rnd
    for k in range(160):
        s = rnd.uniform(.30, .97); a = rnd.random() * TAU; r = pr(s) + disp(s, a)
        if iso(s, a, 6, L, .16, 20) < .05 or (math.sin(a) > .6 and s < .62): continue
        q = Vector((r * .93 * math.cos(a), r * 1.03 * math.sin(a), s * L)); o = Vector((math.cos(a), math.sin(a), .6 * s)).normalized(); h = rnd.uniform(.06, .15); b.spike(c, q - o * .05, q + o * h, h * .75, .5, .4, 7, seg=3)
    for k in range(14): l = 6.0 + 5.0 * rnd.random(); q = b.chain(l, 5); b.skin(q, lambda s: (.11 - .07 * s) * tip(s, .02), 60, 10, lambda s, a, k=k: .07 * iso(s, a, .2, l, 2, k), tone=.05, sq=lambda s: (1.9, .35))
    b.save(16, 3.5)

if __name__ == '__main__':
    for a in sys.argv[sys.argv.index('--') + 1:]: globals()[a]()
