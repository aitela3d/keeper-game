"""Прибор у витрины, рубильник, бумага. Запуск: tools/blender/bl.sh tools/audio/watch.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voice import *
def tone(f, sec, parts): t = T(sec); return sum(a * np.sin(TAU * f * r * t + p) * np.exp(-t * d) for r, a, d, p in parts)
def click(seed, lo, hi, d, sec=.09): t = T(sec); return norm(filt(noise(len(t), 0, seed), lo, hi)) * np.exp(-t * d)
def fin(name, x, wet, pk, hi=6000): air = room(1.1, 2600, 51, 1)[:, 0]; x = filt(x, 60, hi); x = x + conv(x, air)[:len(x)] * wet; save(name, level(fade(x, .0008, .4), pk))
B = [(1, 1, 2.6, 0), (2.01, .45, 4.2, 1), (2.76, .5, 5.5, 2), (5.4, .16, 11, .5)]
x = empty(3.4)
for k, a in ((0, 1), (.21, .75)): put(x, tone(1180, 2.6, B), .02 + k, a * .8); put(x, click(5 + int(k * 10), 1500, 5000, 160), .02 + k, .25)
fin('watch_bell', x, .35, .6)
# кнопка: ход, упор, храповик счётчика, оседание стрелки
x = empty(1.8); put(x, click(11, 300, 2600, 70), .01, .5); t = T(.35); put(x, np.sin(TAU * (92 * t + 2.2 * np.exp(-t * 40))) * np.exp(-t * 17), .075, 1); put(x, click(12, 500, 4200, 60), .075, .8)
for k in range(6): put(x, click(20 + k, 1400, 5200, 210, .04), .20 + .047 * k + .002 * (k % 2), .34 + .04 * k); put(x, tone(640 + 30 * k, .08, [(1, 1, 60, 0)]), .20 + .047 * k, .10)
put(x, click(31, 250, 1700, 40), .56, .55); put(x, tone(1180, 1.1, B), .60, .10); fin('watch_press', x, .22, .85)
x = empty(.5); put(x, click(41, 1200, 5200, 150), .01, .8); put(x, tone(900, .08, [(1, 1, 70, 0), (2.7, .5, 90, 0)]), .01, .35); put(x, click(42, 1800, 6000, 220), .038, .4); fin('relay', x, .3, .6)
# рубильник: медь входит в губки, фарфор, короткая искра
x = empty(1.1); put(x, click(51, 500, 5200, 45), .01, .9); put(x, tone(410, .4, [(1, 1, 18, 0), (2.4, .6, 24, 1), (3.9, .4, 32, 2)]), .012, .6); put(x, click(52, 2500, 9000, 26, .16), .02, .35); put(x, click(53, 200, 900, 30), .03, .6); fin('knife', x, .25, .9, 8000)
for i in range(2):
    n = int(.9 * SR); t = np.arange(n) / SR; r = np.random.default_rng(70 + i); g = sum(np.exp(-((t - r.uniform(.08, .7)) / r.uniform(.01, .05)) ** 2) * r.uniform(.3, 1) for _ in range(16)); fin('paper_%d' % (i + 1), filt(r.standard_normal(n), 1300, 7500) * g * np.sin(np.pi * t / .9) ** .5, .10, .5, 9000)
# новость о ранге и достижении: корабельный колокол вдалеке, мягко
S = [(1, 1, 1.5, 0), (2.0, .55, 2.2, 1), (3.01, .30, 3.4, 2), (4.2, .12, 6, .5), (.5, .35, 1.1, .2)]
x = empty(3.2); put(x, tone(587, 3.0, S), .02, .9); put(x, click(61, 700, 2600, 90), .02, .12); fin('deed', x, .5, .5, 3200)
x = empty(4.2); put(x, tone(440, 3.6, S), .02, .9); put(x, tone(587, 3.4, S), .42, 1.0); put(x, tone(880, 3.0, S), .46, .35); put(x, click(62, 700, 2600, 90), .02, .12); fin('rank', x, .5, .55, 3200)
