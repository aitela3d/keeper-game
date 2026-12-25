"""Дневные существа, похожие на глубоководных. bl.sh beasts_day.py d1 d2 ...
Обхват: a=0 правый бок, pi/2 брюхо, -pi/2 спина. Цепочка тела идёт от хвоста к голове."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from beast import *
UP_, DN_ = -math.pi / 2, math.pi / 2
def iso(s, a, r, L, k, o=0.0): return N3(r * math.cos(a) * k + o, r * math.sin(a) * k, s * L * k)
def lobe(a, at, w): return math.exp(-(((a - at + math.pi) % TAU - math.pi) / w) ** 2)
def cap(s, k=.03): return math.sqrt(min(1, max(0, (1.002 - s) / k)))
def curve(P):
    """Плавный профиль по точкам (s, r)."""
    def f(s):
        for (a, u), (b, v) in zip(P, P[1:]):
            if s <= b: t = (s - a) / (b - a); t = max(0, t); return u + (v - u) * t * t * (3 - 2 * t)
        return P[-1][1]
    return f

def d1():       # медуза-колокол: купол, четыре бахромчатых рукава, двенадцать нитей
    b = Beast('d1'); L = 1.9; c = b.chain(L, 4, [1.35, 1.5, 1.25, .6]); pr = curve([(0, 1.42), (.10, 1.55), (.30, 1.56), (.62, 1.28), (.86, .72), (1, 0)])
    b.skin(c, lambda s: .92 * math.sqrt(max(.001, 1 - ((s - .52) / .20) ** 2)), 18, 48, lambda s, a: .10 * math.cos(4 * a), .5, .5, s0=.33, s1=.71)
    for k in range(4): a = TAU * k / 4 + .4; [b.ball(c, (.52 * math.cos(a + d), .52 * math.sin(a + d), 1.12 + .10 * math.cos(d * 3)), .16, .97, .5, 12) for d in (-.42, -.21, 0, .21, .42)]
    for k in range(4):
        q = b.chain(3.1, 7, [.22, .24, .22, .18, .14, .1, .06]); rr = lambda s: .17 * (1 - .72 * s) * cap(s, .05)
        b.skin(q, rr, 74, 26, lambda s, a: .13 * (1 - .5 * s) * max(0, math.sin(4 * a + 9 * s)) ** 2 * (.6 + .5 * math.sin(s * 66 + 5 * a)) + .02 * iso(s, a, .2, 3, 6, k), tone=lambda s, a: .5 + .5 * max(0, math.sin(4 * a + 9 * s)) ** 2)
    for k in range(12): b.skin(b.chain(3.6 + .5 * (k % 3), 6), lambda s: (.024 - .016 * s) * cap(s) * (1 + .5 * max(0, math.sin(s * 90))), 60, 6, tone=.8)
    b.p.use('beast_out')
    b.skin(c, lambda s: pr(s) if s < .999 else .001, 60, 96, lambda s, a: -.10 * ss(.10, 0, s) * abs(math.cos(8 * a)) ** .6 + .035 * math.cos(16 * a) * ss(.75, .15, s) + .02 * iso(s, a, 1.4, L, 1.3), tone=lambda s, a: .30 + .65 * abs(math.cos(8 * a)) ** 14 * ss(.95, .5, s) + .3 * ss(.06, 0, s), feat=lambda s, a: .0)
    b.save(16, .6)

def d2():       # плащеносная акула: угорь с воротником жабр
    b = Beast('d2'); L = 5.8; pr = curve([(0, .035), (.12, .10), (.30, .20), (.55, .31), (.74, .365), (.84, .35), (.92, .30), (.975, .20), (1, .07)]); c = b.chain(L, 14); b.chains[c]['r'] = [max(.16, pr(i / 13) + .08) for i in range(14)]
    def disp(s, a):
        d = .014 * iso(s, a, pr(s), L, 3) + .006 * iso(s, a, pr(s), L, 11, 4); d -= .010 * lobe(a, .15, .10) + .010 * lobe(a, math.pi - .15, .10) if s < .78 else 0
        for g_ in range(6): sg = .795 + .0165 * g_; d += .085 * math.exp(-((s - sg) / .0042) ** 2) * (1 - .75 * lobe(a, UP_, .55)) * (1 + .18 * math.sin(a * 17 + g_)); d -= .045 * math.exp(-((s - sg - .0085) / .005) ** 2)
        d -= .055 * (lobe(a, .42, .13) + lobe(a, math.pi - .42, .13)) * ss(.915, .935, s) * (1 - ss(.990, 1, s)) - .030 * (lobe(a, .10, .16) + lobe(a, math.pi - .10, .16)) * ss(.92, .94, s); d -= .040 * lobe(a, DN_, 1.0) * ss(.97, 1, s); return d
    b.skin(c, lambda s: pr(s) * cap(s, .012), 300, 40, disp, tone=lambda s, a: .35 + .5 * max(0, math.sin(a)) + .35 * (.79 < s < .895) * (1 - lobe(a, UP_, .7)), sq=lambda s: (1 - .45 * ss(.45, 0, s), 1 + .30 * ss(.45, 0, s)))
    for sd in (-1, 1):
        b.ball(c, (sd * .245, -.12, .938 * L), .042, .75, .5, 12)
        for k in range(16): s = .925 + .0042 * k; r = pr(s) * .93; a = .42 if sd > 0 else math.pi - .42; q = (r * math.cos(a), r * math.sin(a), s * L); b.spike(c, q, (q[0] * 1.03 + sd * .008, q[1] - (.05 if k % 2 else -.045), q[2] + .012), .010, .5, .3, 5, seg=3)
        for f_, z0, z1, ln in ((.12, .66, .74, .52), (.16, .30, .37, .34)):
            n = 12; b.fin(c, [(sd * pr(z0 + (z1 - z0) * i / n) * .80, f_, (z0 + (z1 - z0) * i / n) * L) for i in range(n + 1)], [(sd * (pr(z0) + ln * math.sin(math.pi * (.15 + .75 * i / n))), f_ + .10, (z0 + (z1 - z0) * i / n) * L - .30 * (1 - i / n) - .12) for i in range(n + 1)], th=.018, wave=.012)
    n = 14; b.fin(c, [(0, -pr(.14 + .13 * i / n) * 1.1, (.14 + .13 * i / n) * L) for i in range(n + 1)], [(0, -pr(.14 + .13 * i / n) - .30 * math.sin(math.pi * (.2 + .7 * (1 - i / n))), (.14 + .13 * i / n) * L - .20) for i in range(n + 1)], th=.016, wave=.01)
    for sg in (-1, 1): b.fin(c, [(0, sg * pr(.12 * i / n) * 1.0, .12 * i / n * L) for i in range(n + 1)], [(0, sg * (pr(.12 * i / n) + (.26 if sg < 0 else .16) * math.sin(math.pi * (.08 + .86 * (1 - i / n)))), .12 * i / n * L - .42 * (1 - i / n)) for i in range(n + 1)], th=.012, wave=.01)
    b.save()

def d3():       # глубинный кальмар: плавники, глаза, восемь рук, два ловчих щупальца
    b = Beast('d3'); L = 3.6; pr = curve([(0, .01), (.05, .10), (.25, .33), (.55, .47), (.76, .50), (.80, .48), (.815, .30), (.88, .37), (.94, .34), (1, .24)]); c = b.chain(L, 8); b.chains[c]['r'] = [max(.14, pr(i / 7) + .10) for i in range(8)]
    b.skin(c, pr, 170, 48, lambda s, a: .018 * iso(s, a, pr(s), L, 2.4) + .007 * iso(s, a, pr(s), L, 9, 2) + .030 * lobe(a, UP_, .10) * ss(.05, .2, s) * ss(.80, .76, s) - .02 * lobe(a, DN_, .5) * g(s, .80, .03), tone=lambda s, a: .30 + .45 * max(0, math.sin(a)) + .25 * (iso(s, a, .5, L, 6, 8) > .18))
    for sd in (-1, 1):
        n = 22; R = [(sd * pr(.03 + .36 * i / n) * .85, -.05, (.03 + .36 * i / n) * L) for i in range(n + 1)]; b.fin(c, R, [(sd * (pr(.03 + .36 * i / n) + .78 * math.sin(math.pi * min(1, .04 + .96 * i / n)) ** .8), -.05 + .05 * math.sin(i * .8), (.03 + .30 * i / n) * L + .10) for i in range(n + 1)], th=.030, wave=.03, tone=.45)
        b.ball(c, (sd * .335, -.02, .885 * L), .150, .1, .9, 16, (.55, 1, 1)); b.ball(c, (sd * .385, -.02, .885 * L), .105, .75, .5, 16, (.55, 1, 1))
    b.skin(c, lambda s: .10 + .03 * math.sin((s - .78) * 20), 12, 16, None, 0, .6, .78, .90, off=lambda s: (0, .40))
    for k in range(8): q = b.chain(2.5, 6, [.14, .13, .11, .09, .07, .05]); rr = lambda s: (.105 - .092 * s) * cap(s); b.skin(q, rr, 80, 12, lambda s, a: .022 * (1 - s) * (lobe(a, DN_ - .45, .28) + lobe(a, DN_ + .45, .28)) * max(0, math.sin(s * 170)) + .008 * iso(s, a, .1, 2.5, 6, k), tone=lambda s, a: .3 + .65 * lobe(a, DN_, .8))
    for k in range(2): q = b.chain(5.4, 9, [.09] * 7 + [.13, .12]); rr = lambda s: (.050 - .022 * s + .085 * g(s, .93, .045)) * cap(s, .02); b.skin(q, rr, 150, 12, lambda s, a: .030 * lobe(a, DN_, .9) * max(0, math.sin(s * 400)) * ss(.84, .88, s), tone=lambda s, a: .35 + .6 * lobe(a, DN_, .9) * ss(.8, .88, s), sq=lambda s: (1 + .8 * g(s, .93, .05), 1))
    b.save()

def d4():       # удильщик: шар с пастью, нижняя челюсть отдельно, удочка с огоньком
    b = Beast('d4'); L = 2.5; pr = curve([(0, .06), (.10, .17), (.22, .30), (.45, .86), (.66, 1.04), (.84, .94), (.95, .76), (1, .66)]); c = b.chain(L, 8); b.chains[c]['r'] = [max(.2, pr(i / 7) + .05) for i in range(8)]
    wart = lambda s, a, r: max(0, iso(s, a, r, L, 5.5, 3) - .28) * .30
    def disp(s, a): d = .045 * iso(s, a, pr(s), L, 1.6) + .016 * iso(s, a, pr(s), L, 7, 2) + wart(s, a, pr(s)); d -= .55 * ss(.72, 1, s) * ss(-.05, .75, math.sin(a)) * pr(s); d += .10 * (lobe(a, UP_ + .75, .30) + lobe(a, UP_ - .75, .30)) * g(s, .86, .05) + .08 * lobe(a, UP_, .25) * g(s, .80, .10); return d
    b.skin(c, pr, 130, 72, disp, tone=lambda s, a: .25 + .45 * max(0, math.sin(a)))
    b.skin(c, lambda s: pr(1) * (.10 + .86 * ((s - .55) / .45) ** .6), 26, 40, lambda s, a: -.5 * ss(.8, 1, s) * ss(-.05, .75, math.sin(a)) * .62 + .03 * iso(s, a, .6, L, 4, 9), 0, .98, .56, 1.0)
    for k in range(17): a = math.pi + math.pi * (k + .5) / 17; r = pr(.985) * .93; h = .17 + .16 * abs(math.sin(k * 2.4)); q = (r * math.cos(a), r * math.sin(a), .985 * L); b.spike(c, q, (q[0] * .82, q[1] * .90 + h * 1.15, q[2] + .10), .022, .5, .3, 6, (0, 0, .05), 5)
    for sd in (-1, 1): b.ball(c, (sd * .52, -.66, .865 * L), .085, .75, .5, 14); b.ball(c, (sd * .505, -.645, .855 * L), .105, .1, .4, 14)
    J = b.chain(1.25, 4, [.4, .5, .5, .45]); jr = curve([(0, .72), (.4, .84), (.8, .80), (1, .70)])       # челюсть: нижняя половина чаши
    I = b.skin(J, jr, 40, 44, lambda s, a: .035 * iso(s, a, .8, 1.2, 3, 6) + wart(s, a, .8) * .7 - .82 * jr(s) * ss(.10, -.45, math.sin(a)), tone=lambda s, a: .35 + .5 * max(0, math.sin(a)))
    b.skin(J, lambda s: jr(s) * .90, 30, 36, lambda s, a: -.80 * jr(s) * ss(.10, -.45, math.sin(a)), 0, .98)
    for k in range(17): a = math.pi * (k + .5) / 17; r = .72; h = .20 + .17 * abs(math.sin(k * 1.9 + 1)); q = (r * math.cos(a) * .98, r * math.sin(a) * .88 + .02, .97 * 1.25); b.spike(J, q, (q[0] * .92, q[1] - h * 1.1, q[2] + .06), .022, .5, .3, 6, (0, 0, .05), 5)
    R = b.chain(2.1, 7, [0.05, .05, .05, .05, .05, .06, .14]); b.skin(R, lambda s: (.045 - .026 * s) * (1 + .25 * max(0, math.sin(s * 60))), 60, 10, tone=.4); b.ball(R, (0, 0, 2.14), .105, .97, .5, 18); [b.spike(R, (0, 0, 2.16), (.24 * math.cos(TAU * k / 7), .24 * math.sin(TAU * k / 7), 2.24 + .10 * math.sin(k * 2)), .008, .2, .7, 5, (.0, .0, .08)) for k in range(7)]
    for sd in (-1, 1): F = b.chain(.85, 3, [.1, .16, .1]); n = 14; b.fin(F, [(-.16 + .32 * i / n, 0, .02) for i in range(n + 1)], [(-.36 + .72 * i / n, .03 * math.sin(i), .55 + .28 * math.sin(math.pi * (.15 + .7 * i / n))) for i in range(n + 1)], th=.022, wave=.02)
    n = 14; b.fin(c, [(0, -pr(.10 + .20 * i / n) * .96, (.10 + .20 * i / n) * L) for i in range(n + 1)], [(0, -pr(.10 + .20 * i / n) - .34 * math.sin(math.pi * (.2 + .65 * (1 - i / n))), (.10 + .16 * i / n) * L - .10) for i in range(n + 1)], th=.02, wave=.015); b.fin(c, [(0, -.15 + .30 * i / n, .10) for i in range(n + 1)], [(0, -.42 + .84 * i / n, -.42 - .10 * math.sin(math.pi * i / n)) for i in range(n + 1)], th=.02, wave=.02)
    b.save()

def d5():       # чёрный скат: крылья отдельными цепочками, хвост плетью
    b = Beast('d5'); L = 6.6; pr = curve([(0, .012), (.35, .035), (.48, .07), (.56, .22), (.70, .46), (.84, .50), (.94, .42), (1, .22)]); c = b.chain(L, 12); b.chains[c]['r'] = [.06 if i < 6 else pr(i / 11) + .10 for i in range(12)]
    b.skin(c, lambda s: pr(s) * cap(s, .02), 190, 36, lambda s, a: .02 * iso(s, a, pr(s), L, 1.8) + .05 * lobe(a, UP_, .35) * ss(.55, .7, s) * ss(1, .9, s) - .02 * max(0, math.sin(s * 330)) * lobe(a, DN_, .8) * ss(.80, .81, s) * ss(.92, .91, s), tone=lambda s, a: .15 + .8 * ss(.2, .7, math.sin(a)), sq=lambda s: (1 + .55 * ss(.5, .7, s), 1 - .30 * ss(.5, .7, s)))
    for sd in (-1, 1): b.ball(c, (sd * .60, -.05, .955 * L), .055, .75, .5, 12)
    ch = curve([(0, 1.62), (.25, 1.35), (.55, .82), (.80, .40), (.94, .18), (1, .03)]); th = curve([(0, .21), (.4, .11), (1, .010)]); sw = curve([(0, -.05), (.5, -.22), (1, -1.05)])
    for sd in (-1, 1): W = b.chain(3.9, 8, [.5, .5, .42, .34, .26, .2, .14, .1]); b.skin(W, lambda s: ch(s) * .62, 80, 34, lambda s, a: .010 * iso(s, a, 1, 3.9, 2, sd) * (1 - s), tone=lambda s, a: .15 + .8 * ss(.1, .5, math.sin(a)) * (1 - .6 * ss(.8, .95, abs(math.cos(a)))), off=lambda s, sd=sd: (-sd * sw(s), 0), sq=lambda s: (1, th(s) / max(.02, ch(s) * .62)))
    for sd in (-1, 1): H = b.chain(.85, 4, [.12, .12, .10, .08]); b.skin(H, lambda s: (.17 - .08 * s) * cap(s, .1), 26, 16, lambda s, a: .01 * iso(s, a, .15, .8, 8), tone=.3, sq=lambda s: (.35, 1.25))
    b.save()
if __name__ == '__main__':
    for a in sys.argv[sys.argv.index('--') + 1:]: globals()[a]()
