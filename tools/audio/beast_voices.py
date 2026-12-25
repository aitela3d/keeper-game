"""Голоса дневных существ. Запуск: tools/blender/bl.sh tools/audio/beast_voices.py"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from voice import *
import cries; cries.day(); cries.day_far()
# d1: купол отзывается, как большой колокол под водой
for i in range(2):
    t = T(4.2); f = 71 + 6 * i; x = sum(np.sin(TAU * f * r * t * (1 + .002 * np.sin(TAU * 1.3 * t)) + k) * np.exp(-t * d) * g for k, (r, d, g) in enumerate(((1, .8, 1), (2.01, 1.2, .55), (2.74, 1.7, .4), (4.07, 2.4, .22), (5.4, 3.2, .12)))); x *= np.minimum(1, t / .12); wetten(x, (.2, .9), .10); out('d1_call_%d' % (i + 1), x, .7, .5, hi=1400)
x = filt(noise(int(1.2 * SR), 0, 5), 120, 900) * env(int(1.2 * SR), .02, 4); x = norm(x) + .8 * norm(throat(1.2, lambda u: 120 - 60 * u, .3, 6)) * env(len(x), .05, 3); out('d1_hurt', wetten(x, (.05, .2), .5), .75); t = T(3.4); x = sum(np.sin(TAU * np.cumsum(70 * r * np.exp(-t * .16)) / SR) * np.exp(-t * .9 * r ** .5) for r in (1, 2.01, 2.74)); out('d1_death', wetten(x, (.4, .9, 1.5, 2.1, 2.6), .4), .85, .5, hi=1500)
# d2: сиплый выдох через жабры, челюсти
for i in range(2):
    x = norm(breath(1.9, 520 + 90 * i, .7, .55, .38, 20 + i)); x += .35 * norm(throat(len(x) / SR + .001, lambda u: 58 - 14 * u, .9, 22 + i))[:len(x)] * env(len(x), .2, 1.6)
    put(x, clip(MW + 'wood_hit_0%d.ogg' % (3 + i) if os.path.exists(RAW + MW + 'wood_hit_0%d.ogg' % (3 + i)) else WS + 'slime_04.ogg', .6), 1.05, .35); out('d2_call_%d' % (i + 1), x, .8, .3)
x = norm(breath(1.0, 700, .8, .2, .18, 25)) + .7 * norm(throat(1.0, lambda u: 105 - 50 * u, .9, 26))[:int(1.0 * SR) // 512 * 512] * 1 if False else norm(throat(1.0, lambda u: 105 - 50 * u, .9, 26)) * env(int(SR * 1.0), .03, 3.5); out('d2_hurt', x + .4 * norm(filt(noise(len(x), 0, 27), 400, 2200) * env(len(x), .02, 5)), .85)
x = norm(throat(3.0, lambda u: 90 * np.exp(-u * 1.2) + 22, .9, 28)) * env(int(3.0 * SR), .08, 1.0); out('d2_death', wetten(x, (1.0, 1.4, 1.9, 2.3), .35), .85)
# d3: толчок струи и сухие щелчки клюва
for i in range(2):
    x = norm(breath(1.2, 330 + 70 * i, 1.1, .16, .16, 30 + i)); 
    for k in range(4): put(x, filt(clip(WS + 'slime_0%d.ogg' % (1 + k), 1.7), 500, 5000), .55 + .09 * k + .02 * i * k, .30)
    out('d3_call_%d' % (i + 1), x, .7, .25)
x = norm(breath(1.1, 420, 1.2, .12, .15, 34)); [put(x, filt(clip(WS + 'slime_07.ogg', 1.5), 400, 5000), .1 + .05 * k, .5) for k in range(7)]; out('d3_hurt', x, .8); x = norm(breath(3.0, 260, 1.2, .5, .7, 35)); [put(x, filt(clip(WS + 'slime_09.ogg', 1.2 - .04 * k), 300, 4000), .3 + .10 * k * (1 + .12 * k), .4 * .88 ** k) for k in range(11)]; out('d3_death', wetten(x, (1.2, 1.8, 2.4), .4), .85)
# d4: утробное кваканье
for i in range(2): x = norm(throat(1.5, lambda u: 46 + 34 * np.sin(np.pi * u) + 5 * i, 1.0, 40 + i, 19, ((40, 300, 1), (420, 620, .8), (1100, 1500, .2)))) * np.sin(np.pi * np.linspace(0, 1, int(1.5 * SR))) ** .6; out('d4_call_%d' % (i + 1), wetten(x, (.1, 1.0), .2), .85)
x = norm(throat(.9, lambda u: 120 - 70 * u, 1.0, 44, 23)) * env(int(.9 * SR), .02, 3.5); out('d4_hurt', x, .85); x = norm(throat(3.4, lambda u: 80 * np.exp(-u * 1.6) + 18, 1.0, 45, 15)) * env(int(3.4 * SR), .06, .9); out('d4_death', wetten(x, (1.1, 1.5, 2.0, 2.5, 2.9), .4), .85)
# d5: рывок из воды и тяжёлый шлепок
x = norm(breath(1.6, 240, 1.3, .35, .30, 50)); put(x, clip(WS + 'splash_07.ogg', .6), .1, .6); out('d5_call', x, .75, .3); big = load('battle-at-sea/cannon_miss_1.ogg'); x = empty(2.4); put(x, filt(norm(trim(big)), 40, 4000), 0, .9); put(x, clip(WS + 'splash_11.ogg', .55), .0, .8); t = T(.5); put(x, np.sin(TAU * (52 * t + 4 * np.exp(-t * 14))) * np.exp(-t * 8), 0, .7); out('d5_clap', x, .9, .3)
x = norm(throat(1.3, lambda u: 170 - 110 * u ** .6, .4, 52, 11, ((60, 400, 1), (500, 800, .4)))) * env(int(1.3 * SR), .05, 2.2); out('d5_hurt', x, .8, .5); x = norm(throat(4.0, lambda u: 130 * np.exp(-u * 1.7) + 26, .4, 53, 7, ((40, 400, 1), (500, 800, .3)))) * env(int(4.0 * SR), .15, .7); out('d5_death', wetten(x, (1.6, 2.2, 2.9), .3), .85, .5)
